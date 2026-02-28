/**
 * registry.provider.js
 *
 * Thin ethers.js (v5) wrapper around PropertyRegistry.sol.
 * Handles write calls (registerPropertyOnChain) and read / event queries
 * (buildOnChainIndex) used by the reconciliation script.
 *
 * Environment variables (see server/config/config.js):
 *   RPC_URL                   – JSON-RPC endpoint  (default: http://127.0.0.1:8545)
 *   REGISTRY_CONTRACT_ADDRESS – Deployed PropertyRegistry address
 *   REGISTRY_PRIVATE_KEY      – Server-side signer private key (write calls only)
 *
 * Design note (ARCH-BC-005):
 *   The chain is the canonical source of truth. MongoDB's onChainPropertyId is
 *   a reindexable cache. buildOnChainIndex() lets the reconciliation script
 *   rebuild the mapping from on-chain events if the cache is stale or missing.
 */
"use strict";

const { ethers } = require("ethers");
const config = require("../config/config");
const txArtifact = require("../contracts/Transaction.artifact");

// ── ABI (minimal subset used by the server) ───────────────────────────────────
// offchainId is indexed so the reconciliation script can filter by it
// efficiently without fetching the full unfiltered event list. (ARCH-BC-005)
const REGISTRY_ABI = [
  // Write
  "function registerProperty(bytes32 _offchainId, string calldata _address, string calldata _city, string calldata _zip, uint256 _priceWei) external returns (uint256 propertyId)",
  // Authorization (ARCH-BC-006 fix #1, #2)
  "function authorizeTransaction(uint256 propertyId, address txContract) external",
  "function revokeAuthorization(address txContract) external",
  // Events
  "event PropertyRegistered(uint256 indexed propertyId, address indexed seller, bytes32 indexed offchainId)",
  "event TransactionAuthorized(uint256 indexed propertyId, address indexed txContract)",
  "event TransactionRevoked(uint256 indexed propertyId, address indexed txContract)",
];

// ── Internal helpers ──────────────────────────────────────────────────────────

function _provider() {
  return new ethers.providers.JsonRpcProvider(config.rpcUrl);
}

function _readContract() {
  if (!config.registryContractAddress) {
    throw new Error("REGISTRY_CONTRACT_ADDRESS is not configured");
  }
  return new ethers.Contract(
    config.registryContractAddress,
    REGISTRY_ABI,
    _provider(),
  );
}

function _signerContract() {
  if (!config.registryContractAddress) {
    throw new Error("REGISTRY_CONTRACT_ADDRESS is not configured");
  }
  if (!config.registryPrivateKey) {
    throw new Error("REGISTRY_PRIVATE_KEY is not configured");
  }
  const wallet = new ethers.Wallet(config.registryPrivateKey, _provider());
  return new ethers.Contract(
    config.registryContractAddress,
    REGISTRY_ABI,
    wallet,
  );
}

// ── Encoding helpers ──────────────────────────────────────────────────────────

/**
 * Encode a 24-character MongoDB ObjectId hex string into a bytes32 value.
 * The 12-byte ObjectId occupies the rightmost bytes; the leading 20 bytes are zero.
 *
 * Example: "65f3a1b2c3d4e5f60789abcd"
 *       →  "0x000000000000000000000000000000000000000065f3a1b2c3d4e5f60789abcd"
 */
function mongoIdToBytes32(mongoIdHex) {
  return ethers.utils.hexZeroPad("0x" + mongoIdHex.toString(), 32);
}

/**
 * Recover a MongoDB ObjectId hex string from a bytes32 value.
 * Strips '0x' (2 chars) + 20 zero-padding bytes (40 hex chars) → last 24 hex chars.
 */
function bytes32ToMongoId(bytes32Hex) {
  return bytes32Hex.slice(42); // last 24 hex chars = 12 bytes = ObjectId
}

// ── Public API ────────────────────────────────────────────────────────────────

/**
 * Register a property in PropertyRegistry.sol.
 * Waits for the transaction to mine, then extracts propertyId from the
 * PropertyRegistered event in the receipt.
 *
 * @param {string} mongoId  24-char MongoDB ObjectId hex string (doc._id.toString())
 * @param {object} fields   { address, city, zip, price }
 *                          city may be an ObjectId string at MVP — it is stored
 *                          on-chain as provenance only; canonical display data
 *                          lives in MongoDB.
 *                          price is stored as a raw uint256; currency conversion
 *                          (USD → wei / USDC) is deferred to ARCH-BC-004.
 * @returns {Promise<{ propertyId: number, txHash: string }>}
 */
async function registerPropertyOnChain(mongoId, { address, city, zip, price }) {
  const contract = _signerContract();
  const offchainId = mongoIdToBytes32(mongoId);
  const priceWei = ethers.BigNumber.from(Math.round(price || 0));

  const tx = await contract.registerProperty(
    offchainId,
    address || "",
    city || "",
    zip || "",
    priceWei,
  );
  const receipt = await tx.wait();

  const iface = new ethers.utils.Interface(REGISTRY_ABI);
  for (const log of receipt.logs) {
    try {
      const parsed = iface.parseLog(log);
      if (parsed.name === "PropertyRegistered") {
        return {
          propertyId: parsed.args.propertyId.toNumber(),
          txHash: receipt.transactionHash,
        };
      }
    } catch (_) {
      /* ignore logs emitted by other contracts */
    }
  }

  throw new Error(
    "PropertyRegistered event not found in receipt — verify REGISTRY_ABI matches deployed contract",
  );
}

/**
 * Fetch all PropertyRegistered events from the chain and return a lookup map of
 * mongoId → { propertyId, txHash, blockNumber }.
 *
 * Used by server/scripts/reconcile-chain-ids.js to backfill onChainPropertyId
 * in MongoDB without querying the chain once per document.
 *
 * @param {number} fromBlock  Earliest block to scan (default 0)
 * @returns {Promise<Object.<string, { propertyId: number, txHash: string, blockNumber: number }>>}
 */
async function buildOnChainIndex(fromBlock = 0) {
  const contract = _readContract();
  const events = await contract.queryFilter(
    contract.filters.PropertyRegistered(),
    fromBlock,
  );

  const index = {};
  for (const e of events) {
    const mongoId = bytes32ToMongoId(e.args.offchainId);
    index[mongoId] = {
      propertyId: e.args.propertyId.toNumber(),
      txHash: e.transactionHash,
      blockNumber: e.blockNumber,
    };
  }
  return index;
}

/**
 * Deploy a new Transaction.sol escrow contract for a specific deal.
 *
 * Constructor argument order (ARCH-BC-006 fix #19, #23):
 *   Transaction(registry, propertyId, realtorFee, realtor, buyer, depositPercent)
 *
 * @param {number} propertyId      On-chain propertyId from PropertyRegistry
 * @param {string} realtorFeeWei   Realtor fee as a decimal string (wei)
 * @param {string} realtorAddress  Realtor wallet address
 * @param {string} buyerAddress    Buyer wallet address
 * @param {number} depositPercent  Earnest money percentage (1–100)
 * @returns {Promise<{ contractAddress: string, txHash: string }>}
 */
async function deployTransaction(
  propertyId,
  realtorFeeWei,
  realtorAddress,
  buyerAddress,
  depositPercent,
) {
  if (!txArtifact.bytecode) {
    throw new Error(
      "Transaction bytecode is not available. " +
        "Compile contracts/Transaction.sol and set TRANSACTION_BYTECODE, " +
        "or update server/contracts/Transaction.artifact.js. " +
        "See comments in that file for instructions.",
    );
  }
  if (!config.registryContractAddress) {
    throw new Error("REGISTRY_CONTRACT_ADDRESS is not configured");
  }
  if (!config.registryPrivateKey) {
    throw new Error("REGISTRY_PRIVATE_KEY is not configured");
  }

  const wallet = new ethers.Wallet(config.registryPrivateKey, _provider());
  const factory = new ethers.ContractFactory(
    txArtifact.abi,
    txArtifact.bytecode,
    wallet,
  );

  const contract = await factory.deploy(
    config.registryContractAddress, // _registry
    propertyId, // _propertyId
    ethers.BigNumber.from(realtorFeeWei), // _realtorFee
    realtorAddress, // _realtor
    buyerAddress, // _buyer
    depositPercent, // _depositPercent  ← 6th arg (ARCH-BC-006 fix #23)
  );

  const receipt = await contract.deployTransaction.wait();

  return {
    contractAddress: contract.address,
    txHash: receipt.transactionHash,
  };
}

/**
 * Grant a deployed Transaction contract the right to call markSold for
 * a specific propertyId on the registry.  Must be called by the server
 * wallet (REGISTRY_PRIVATE_KEY) which is the registry owner.
 *
 * @param {number} propertyId       On-chain propertyId
 * @param {string} txContractAddress Deployed Transaction contract address
 * @returns {Promise<{ txHash: string }>}
 */
async function authorizeTransactionOnChain(propertyId, txContractAddress) {
  const contract = _signerContract();
  const tx = await contract.authorizeTransaction(propertyId, txContractAddress);
  const receipt = await tx.wait();
  return { txHash: receipt.transactionHash };
}

/**
 * Revoke a previously authorized Transaction contract.
 *
 * @param {string} txContractAddress Deployed Transaction contract address
 * @returns {Promise<{ txHash: string }>}
 */
async function revokeTransactionAuthorization(txContractAddress) {
  const contract = _signerContract();
  const tx = await contract.revokeAuthorization(txContractAddress);
  const receipt = await tx.wait();
  return { txHash: receipt.transactionHash };
}

module.exports = {
  registerPropertyOnChain,
  deployTransaction,
  authorizeTransactionOnChain,
  revokeTransactionAuthorization,
  buildOnChainIndex,
  mongoIdToBytes32,
  bytes32ToMongoId,
};
