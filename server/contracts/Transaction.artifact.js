/**
 * Transaction.sol compiled artifact.
 *
 * IMPORTANT: The `bytecode` field below must be regenerated whenever
 * Transaction.sol changes.  The ABI array is maintained by hand in sync
 * with the Solidity source.
 *
 * How to compile and update bytecode:
 *   Option A (solcjs — no extra toolchain needed):
 *     npx solcjs --bin --abi \
 *       contracts/Transaction.sol contracts/PropertyRegistry.sol \
 *       --include-path node_modules/ --base-path . \
 *       -o server/contracts/build/
 *     # Then copy the hex from server/contracts/build/*Transaction*.bin
 *     # into the `bytecode` field as "0x<hex>".
 *
 *   Option B (recommended for CI — add Hardhat as a dev dependency):
 *     npm install --save-dev hardhat
 *     npx hardhat compile
 *     # Artifacts land in artifacts/contracts/Transaction.sol/Transaction.json
 *     # Update this file's `bytecode` from that JSON's "bytecode" field.
 *
 * The bytecode can also be supplied at runtime via the
 * TRANSACTION_BYTECODE environment variable, which is convenient for
 * deployment pipelines that compile in a separate CI step.
 */
"use strict";

const ABI = [
  // ── Constructor ─────────────────────────────────────────────────────────────
  "constructor(address _registry, uint256 _propertyId, uint256 _realtorFee, address _realtor, address _buyer, uint256 _depositPercent)",

  // ── State variables ──────────────────────────────────────────────────────────
  "function contractState() external view returns (uint8)",
  "function realtor() external view returns (address)",
  "function seller() external view returns (address)",
  "function buyer() external view returns (address)",
  "function registry() external view returns (address)",
  "function propertyId() external view returns (uint256)",
  "function realtorFee() external view returns (uint256)",
  "function price() external view returns (uint256)",
  "function depositPercent() external view returns (uint256)",
  "function deposit() external view returns (uint256)",
  "function sellerSignDeadline() external view returns (uint256)",
  "function realtorReviewDeadline() external view returns (uint256)",
  "function finalizeDeadline() external view returns (uint256)",
  "function pendingWithdrawals(address) external view returns (uint256)",

  // ── State machine functions ───────────────────────────────────────────────────
  "function sellerSignContract() external",
  "function sellerAbortIfUnsigned() external",
  "function buyerAbortIfSellerStale() external",
  "function sellerCancelBeforeBuyerSigns() external",
  "function buyerSignContractAndPayDeposit() external payable",
  "function buyerReclaimIfRealtorStale() external",
  "function realtorReviewedClosingConditions(bool accepted) external",
  "function buyerFinalizeTransaction() external payable",
  "function withdrawOrExpire() external",
  "function withdraw() external",

  // ── Events ───────────────────────────────────────────────────────────────────
  "event SellerSigned(uint256 indexed propertyId)",
  "event BuyerDepositPaid(uint256 indexed propertyId, address indexed buyer, uint256 depositAmount)",
  "event ClosingConditionsReviewed(uint256 indexed propertyId, bool accepted)",
  "event TransactionFinalized(uint256 indexed propertyId, address indexed buyer, uint256 price)",
  "event TransactionRejected(uint256 indexed propertyId, string reason)",
  "event DepositCredited(uint256 indexed propertyId, address indexed recipient, uint256 amount)",
  "event DepositDistributed(uint256 indexed propertyId, uint256 toSeller, uint256 toRealtor)",
  "event Withdrawn(address indexed recipient, uint256 amount)",
  "event RegistryNotifyFailed(uint256 indexed propertyId, bytes reason)",
];

// Populated from TRANSACTION_BYTECODE env var at runtime, or replaced with the
// compiled hex string after running `npx hardhat compile` (see instructions above).
const BYTECODE = process.env.TRANSACTION_BYTECODE || null;

module.exports = { abi: ABI, bytecode: BYTECODE };
