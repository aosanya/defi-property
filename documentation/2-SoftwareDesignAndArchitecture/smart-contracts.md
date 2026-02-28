# Layer 3 — Smart Contracts (Ethereum)

Two Solidity contracts form the on-chain layer. Decision rationale: `ARCH-BC-001` in `/workspace/blockchain-gaps.md`.

---

## `PropertyRegistry.sol` — Persistent On-chain Registry

**File:** `contracts/PropertyRegistry.sol`
**Solidity:** `^0.8.20`
**Deployment:** Once per network (not per deal)

Anchors every MongoDB property listing to an immutable on-chain record. Acts as the single source of truth for property existence, asking price, seller wallet, and ownership history.

### Functions

| Function                                                     | Access                     | Description                                                                                                                    |
| ------------------------------------------------------------ | -------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `registerProperty(offchainId, address, city, zip, priceWei)` | Any (whenNotPaused)        | Register a new listing; price > 0, no empty strings, offchainId must be unique and non-zero; returns `propertyId`              |
| `updatePrice(propertyId, newPrice)`                          | Seller only                | Update asking price; blocked if active deal in progress                                                                        |
| `cancelListing(propertyId)`                                  | Seller only                | De-list an active property; blocked if active deal exists; clears `offchainIdToPropertyId` so MongoDB doc can be re-registered |
| `getProperty(propertyId)`                                    | View                       | Return full property struct; reverts on invalid `propertyId`                                                                   |
| `authorizeTransaction(propertyId, txContract)`               | Owner only (whenNotPaused) | Bind a Transaction address to exactly one `propertyId`; one active deal per property at a time                                 |
| `revokeAuthorization(txContract)`                            | Owner only                 | Revoke a previously authorized Transaction contract                                                                            |
| `markSold(propertyId, buyer)`                                | Authorized Transaction     | Marks listing inactive; transfers on-chain title to buyer; clears both authorization mappings                                  |
| `notifyRejected(propertyId)`                                 | Authorized Transaction     | Called on any rejection path; clears authorization without deactivating the listing                                            |
| `transferOwnership(newOwner)`                                | Owner only                 | Transfer contract ownership (non-zero, non-self)                                                                               |
| `setPaused(bool)`                                            | Owner only                 | Emergency stop — pauses `registerProperty` and `authorizeTransaction`; no-op if already in target state                        |

### Events

| Event                   | Indexed fields                       | Emitted when                                                                      |
| ----------------------- | ------------------------------------ | --------------------------------------------------------------------------------- |
| `PropertyRegistered`    | `propertyId`, `seller`, `offchainId` | New listing registered                                                            |
| `PropertyPriceUpdated`  | `propertyId`                         | Price updated                                                                     |
| `PropertySold`          | `propertyId`, `buyer`                | Transaction finalized; on-chain title transferred to buyer                        |
| `PropertyCancelled`     | `propertyId`, `offchainId`           | Seller cancelled listing (`offchainId` emitted before reverse mapping is cleared) |
| `TransactionAuthorized` | `propertyId`, `txContract`           | Transaction contract authorized                                                   |
| `TransactionRevoked`    | `propertyId`, `txContract`           | Transaction contract authorization revoked by owner                               |
| `DealFailed`            | `propertyId`, `txContract`           | Authorized Transaction reported rejection; authorization cleared                  |
| `OwnershipTransferred`  | `previousOwner`, `newOwner`          | Ownership transferred                                                             |
| `PauseToggled`          | —                                    | Registry paused or unpaused                                                       |

### Authorization Model

`authorizedTransactions` maps `address → uint256` (propertyId), not `address → bool`. A Transaction contract can only call `markSold` or `notifyRejected` for the exact `propertyId` it was bound to at authorization time. The reverse mapping `activeTransactionForProperty` (`uint256 → address`) enforces one active deal per property at a time — checked at both `authorizeTransaction` and `cancelListing`. Both mappings are cleared on every outcome (sale or rejection).

### MongoDB ↔ Chain Link

Each listing's MongoDB `_id` (12-byte ObjectId) is encoded as a `bytes32 offchainId` and stored on-chain. The `PropertyRegistered` event emits both `propertyId` and `offchainId` as indexed fields, making the full bidirectional mapping permanently replayable from chain history. See `server/providers/registry.provider.js`.

---

## `Transaction.sol` — Per-deal Escrow

**File:** `contracts/Transaction.sol`
**Solidity:** `^0.8.20`
**Deployment:** Once per deal (references a `propertyId` from the registry)

### Constructor

```solidity
constructor(
    address _registry,        // PropertyRegistry address
    uint256 _propertyId,      // On-chain ID from PropertyRegistry.registerProperty
    uint    _realtorFee,      // Realtor fee in wei (must be < price, must be > 0)
    address payable _realtor, // Realtor wallet (non-zero, distinct from seller and buyer)
    address payable _buyer,   // Buyer wallet (non-zero, distinct from seller and realtor)
    uint    _depositPercent   // Earnest money as % of price (1–100)
)
```

Role overlap guards: seller ≠ realtor, seller ≠ buyer, buyer ≠ realtor. Price is snapshotted from the registry at construction.

### Roles

| Role      | Description                                           |
| --------- | ----------------------------------------------------- |
| `seller`  | Property owner; initiates the contract                |
| `buyer`   | Investor; pays deposit and finalises                  |
| `realtor` | Neutral reviewer; approves closing and receives a fee |

### State Machine

```
WaitingSellerSignature
    │  sellerSignContract()
    │
    │  sellerAbortIfUnsigned() ──────────────────────────────────────► Rejected ❌
    │                                          notifyRejected() clears registry
    ▼
WaitingBuyerSignature
    │  buyerSignContractAndPayDeposit()  [deposit: depositPercent%–100% of price]
    │  sets realtorReviewDeadline = now + REALTOR_REVIEW_WINDOW (7 days)
    │
    │  sellerCancelBeforeBuyerSigns() ──────────────────────────────► Rejected ❌
    │                                          notifyRejected() clears registry
    ▼
WaitingRealtorReview
    ├─ realtorReviewedClosingConditions(true)
    │   sets finalizeDeadline = now + FINALIZE_WINDOW (7 days)
    │   ▼
    │  WaitingFinalization
    │   ├─ buyerFinalizeTransaction()  [msg.value + deposit >= price, before deadline]
    │   │   ▼
    │   │  Finalized ✅
    │   │  seller, realtor, buyer credited via pendingWithdrawals
    │   │  PropertyRegistry.markSold() called (on-chain title → buyer)
    │   │  call withdraw() to claim ETH
    │   │
    │   └─ withdrawOrExpire() ─────────────────────────────────────► Rejected ❌
    │      buyer (before deadline): voluntary exit
    │      buyer/seller (after deadline): forced expiry
    │      seller ← deposit - realtorFee  (via pendingWithdrawals)
    │      realtor ← realtorFee           (via pendingWithdrawals)
    │      notifyRejected() clears registry
    │
    ├─ realtorReviewedClosingConditions(false) ─────────────────────► Rejected ❌
    │   buyer ← full deposit (via pendingWithdrawals)
    │   notifyRejected() clears registry
    │
    └─ buyerReclaimIfRealtorStale()  [after realtorReviewDeadline] ─► Rejected ❌
        buyer ← full deposit (via pendingWithdrawals)
        notifyRejected() clears registry
```

> **Pull-payment model:** No ETH is transferred directly. All deal outcomes credit `pendingWithdrawals[recipient]`. Each party calls `withdraw()` independently to claim their ETH. This supports smart-contract wallets (Gnosis Safe, multisigs) that require more than 2300 gas on receipt.

### Constants

| Constant                | Value    | Notes                                                     |
| ----------------------- | -------- | --------------------------------------------------------- |
| `REALTOR_REVIEW_WINDOW` | `7 days` | Realtor must review after buyer deposit or buyer reclaims |
| `FINALIZE_WINDOW`       | `7 days` | Buyer must finalize after realtor approves                |

Full production governance of these values deferred to `ARCH-BC-003`.

### Functions

| Function                                 | Caller         | Description                                                                                                                    |
| ---------------------------------------- | -------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `sellerSignContract()`                   | seller         | Advance to `WaitingBuyerSignature`                                                                                             |
| `sellerAbortIfUnsigned()`                | seller         | Abort from `WaitingSellerSignature`; clears registry authorization                                                             |
| `sellerCancelBeforeBuyerSigns()`         | seller         | Cancel while in `WaitingBuyerSignature`; clears registry authorization                                                         |
| `buyerSignContractAndPayDeposit()`       | buyer payable  | Pay earnest money (depositPercent%–100%); advance to `WaitingRealtorReview`; overpayment above minimum is locked until outcome |
| `realtorReviewedClosingConditions(bool)` | realtor        | Approve (→ `WaitingFinalization`) or reject (→ `Rejected`); event emitted before sub-events                                    |
| `buyerReclaimIfRealtorStale()`           | buyer          | Reclaim deposit after `realtorReviewDeadline`; clears registry authorization                                                   |
| `buyerFinalizeTransaction()`             | buyer payable  | Pay remainder; credits all parties via `pendingWithdrawals`; calls `registry.markSold()` last (strict CEI)                     |
| `withdrawOrExpire()`                     | buyer / seller | Buyer exit before deadline or expiry trigger after; credits seller and realtor via `pendingWithdrawals`                        |
| `withdraw()`                             | any            | Claim ETH from `pendingWithdrawals`; supports smart-contract wallets; emits `Withdrawn` before the external call               |

### Events

| Event                       | Indexed fields            | Emitted when                                                                    |
| --------------------------- | ------------------------- | ------------------------------------------------------------------------------- |
| `SellerSigned`              | `propertyId`              | Seller signs contract                                                           |
| `BuyerDepositPaid`          | `propertyId`, `buyer`     | Buyer pays earnest money                                                        |
| `ClosingConditionsReviewed` | `propertyId`              | Realtor decision emitted before any sub-events                                  |
| `TransactionFinalized`      | `propertyId`, `buyer`     | Deal closes; emitted after all storage effects and `markSold` external call     |
| `TransactionRejected`       | `propertyId`              | Deal ends in any rejection path                                                 |
| `DepositCredited`           | `propertyId`, `recipient` | ETH queued in `pendingWithdrawals`; recipient must call `withdraw()` to claim   |
| `DepositDistributed`        | `propertyId`              | Liquidated damages split between seller and realtor on withdrawal/expiry        |
| `Withdrawn`                 | `recipient`               | Party claims ETH via `withdraw()`; emitted before the external call             |
| `RegistryNotifyFailed`      | `propertyId`              | `notifyRejected()` call to registry reverted; authorization left dirty on-chain |

---

_Back to: [Architecture](./architecture.md)_
