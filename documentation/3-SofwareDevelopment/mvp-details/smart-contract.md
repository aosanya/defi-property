# Smart Contract

## MVP-SC-001 — `Transaction.sol` Overview

**File:** `contracts/Transaction.sol`  
**Solidity:** `>=0.4.25 <0.6.0`

The `Transaction` contract manages a full property purchase lifecycle on-chain with three roles and six states. It holds ETH in escrow and enforces sequential signing before releasing funds.

---

## MVP-SC-002 — `sellerSignContract()`

```solidity
function sellerSignContract() public payable
```

- **Guard:** `require(seller == msg.sender)`
- **Guard:** `require(contractState == WaitingSellerSignature)`
- **Effect:** `contractState → WaitingBuyerSignature`

The seller confirms intent to sell. No ETH is sent at this stage.

---

## MVP-SC-003 — `buyerSignContractAndPayDeposit()`

```solidity
function buyerSignContractAndPayDeposit() public payable
```

- **Guard:** `require(buyer == msg.sender)`
- **Guard:** `require(contractState == WaitingBuyerSignature)`
- **Guard:** `require(msg.value >= price*10/100 && msg.value <= price)`
- **Effect:** `deposit = msg.value`
- **Effect:** `finalizeDeadline = now + 5 minutes`
- **Effect:** `contractState → WaitingRealtorReview`

Buyer sends between **10% and 100%** of the property price. The deposit is held in the contract.

---

## MVP-SC-004 — `realtorReviewedClosingConditions(bool accepted)`

```solidity
function realtorReviewedClosingConditions(bool accepted) public
```

- **Guard:** `require(realtor == msg.sender)`
- **Guard:** `require(contractState == WaitingRealtorReview)`
- **If accepted:** `contractState → WaitingFinalization`
- **If rejected:** `contractState → Rejected` + `buyer.transfer(deposit)`

Realtor either approves the closing or rejects it (full deposit refunded to buyer).

---

## MVP-SC-005 — `buyerFinalizeTransaction()`

```solidity
function buyerFinalizeTransaction() public payable
```

- **Guard:** `require(buyer == msg.sender)`
- **Guard:** `require(contractState == WaitingFinalization)`
- **Guard:** `require(msg.value + deposit == price)`
- **Effect:** `contractState → Finalized`
- **Effect:** `seller.transfer(price - realtorFee)`
- **Effect:** `realtor.transfer(realtorFee)`

Buyer pays the remaining balance. Funds are split and distributed immediately.

---

## MVP-SC-006 — `anyWithdrawFromTransaction()`

```solidity
function anyWithdrawFromTransaction() public
```

- **Guard:** `require(buyer == msg.sender || finalizeDeadline <= now)`
- **Guard:** `require(contractState == WaitingFinalization)`
- **Effect:** `contractState → Rejected`
- **Effect:** `seller.transfer(deposit - realtorFee)`
- **Effect:** `realtor.transfer(realtorFee)`

Allows the buyer to withdraw, or anyone to trigger rejection after the 5-minute deadline. The realtor still receives their fee; the seller keeps the remainder of the deposit.

---

## MVP-SC-007 — Deploy Contract

**Status: ❌ Not yet completed**

### Recommended Toolchain: Hardhat

```bash
npm install --save-dev hardhat
npx hardhat init
```

### Deployment Script (example)

```js
const { ethers } = require("hardhat");

async function main() {
  const Transaction = await ethers.getContractFactory("Transaction");
  const tx = await Transaction.deploy(
    "123 Main St",
    "90210",
    "Los Angeles",
    ethers.utils.parseEther("0.05"), // realtorFee
    ethers.utils.parseEther("0.5"), // price
    realtorAddress,
    sellerAddress,
    buyerAddress,
  );
  await tx.deployed();
  console.log("Deployed to:", tx.address);
}

main();
```

### Recommended Testnet: **Sepolia** (Ethereum)

---

## MVP-SC-008 — Wire Frontend to Deployed Contract

**Status: ❌ Depends on MVP-SC-007**

Once deployed:

1. Export the compiled ABI from `artifacts/contracts/Transaction.sol/Transaction.json`
2. Set the contract address as an env variable or per-listing field
3. In `PropertyDetail.jsx`, instantiate the contract:

```js
const provider = new ethers.providers.Web3Provider(window.ethereum);
const signer = provider.getSigner();
const contract = new ethers.Contract(contractAddress, TransactionABI, signer);
```

4. Wire buttons to call `sellerSignContract()`, `buyerSignContractAndPayDeposit()`, etc.

---

## MVP-SC-009 — NFT Minting Contract (ERC-721 / ERC-1155)

**Status: ❌ Not yet implemented**

The current UI displays token details (total tokens, available, price, symbol) but no on-chain NFT minting exists. A separate contract implementing **ERC-721** (unique tokens) or **ERC-1155** (fungible fractional tokens) is required to represent fractional property ownership on-chain.

### Recommended Approach

| Standard | Use case                                                        |
| -------- | --------------------------------------------------------------- |
| ERC-1155 | Fractional ownership — multiple tokens per property at $10 each |
| ERC-721  | Unique property deeds — one token = one property                |

Use **OpenZeppelin** contracts as the base:

```bash
npm install @openzeppelin/contracts
```

---

## MVP-SC-010 — Deploy `PropertyRegistry.sol` and Wire Server

**Status: ❌ Not yet completed**  
**Depends on:** MVP-SC-007 (Hardhat toolchain)

`PropertyRegistry.sol` is the persistent on-chain registry that anchors every MongoDB property document to an immutable `propertyId`. It is deployed once per network; `Transaction.sol` is deployed once per deal and references it.

### Deployment Script (Hardhat)

```js
// scripts/deployRegistry.js
const { ethers } = require("hardhat");

async function main() {
  const Registry = await ethers.getContractFactory("PropertyRegistry");
  const registry = await Registry.deploy();
  await registry.deployed();
  console.log("PropertyRegistry deployed to:", registry.address);
}

main();
```

```bash
npx hardhat run scripts/deployRegistry.js --network sepolia
```

### Required `.env` after deployment

```env
REGISTRY_CONTRACT_ADDRESS=0x<deployed address>
REGISTRY_PRIVATE_KEY=0x<server signer private key>
RPC_URL=https://sepolia.infura.io/v3/<project-id>
```

### How the server uses it

When a seller submits `POST /api/property/new`, `addNewProperty` in `property.controller.js` saves the MongoDB document first, then calls `registerPropertyOnChain()` from `server/providers/registry.provider.js`. The provider:

1. Encodes the MongoDB `_id` (24-char hex ObjectId) as a `bytes32 offchainId`
2. Calls `PropertyRegistry.registerProperty(offchainId, address, city, zip, priceWei)`
3. Waits for the transaction to mine
4. Reads `propertyId` from the `PropertyRegistered` event in the receipt
5. Writes `onChainPropertyId` and `onChainTxHash` back to the MongoDB document

If the chain call fails (network unavailable, insufficient gas), the HTTP response is still `200` — the MongoDB listing is saved. Run `npm run reconcile` to backfill missing anchors (see MVP-SC-011).

### ObjectId ↔ bytes32 encoding

A MongoDB ObjectId is 12 bytes (24 hex chars). It is stored in the rightmost 12 bytes of a `bytes32` value; the leading 20 bytes are zero-padded:

```
mongoId  "65f3a1b2c3d4e5f60789abcd"  (24 hex chars, 12 bytes)
bytes32  0x000000000000000000000000000000000000000065f3a1b2c3d4e5f60789abcd
```

This round-trips losslessly via `mongoIdToBytes32` / `bytes32ToMongoId` in `registry.provider.js`.

---

## MVP-SC-011 — On-chain ID Reconciliation Script

**Status: ✅ Implemented**  
**File:** `server/scripts/reconcile-chain-ids.js`

Handles the two-phase commit gap between the chain write and the MongoDB write-back: if the server crashes (or the chain is unreachable) after `registerProperty()` mines but before `findByIdAndUpdate` runs, `onChainPropertyId` will be `null` on the document. This script repairs those gaps.

### Run

```bash
npm run reconcile
# or
node server/scripts/reconcile-chain-ids.js
```

### Algorithm

1. Query MongoDB for all `property` documents where `onChainPropertyId` is `null`.
2. Call `buildOnChainIndex(0)` — replays all `PropertyRegistered` events from block 0 and builds a `mongoId → { propertyId, txHash, blockNumber }` lookup map.
3. For each unanchored document, look up its `_id` in the map and write back `onChainPropertyId` + `onChainTxHash`.

The script is **idempotent** — safe to run any number of times. Documents that were never registered on-chain (e.g. created before the registry was deployed) are reported as still-unanchored and will be registered automatically on the next `POST /property/new`.

### Why the chain is the source of truth

The `PropertyRegistered` event stores both `propertyId` and `offchainId` (the MongoDB `_id`) immutably on-chain. Even if MongoDB were wiped, the full `mongoId ↔ propertyId` mapping could be rebuilt from chain events alone. The MongoDB fields are a **reindexable cache**, not the authority. See `ARCH-BC-005` in `/workspace/blockchain-gaps.md`.

---

_Back to: [Task Index](./README.md)_
