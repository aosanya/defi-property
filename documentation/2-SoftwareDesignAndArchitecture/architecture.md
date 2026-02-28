# Architecture

## Contents

| Document                                  | Description                                                      |
| ----------------------------------------- | ---------------------------------------------------------------- |
| [Frontend](./frontend.md)                 | React SPA: routes, layout, design system                         |
| [Backend](./backend.md)                   | Express API: endpoints, config, blockchain provider              |
| [Smart Contracts](./smart-contracts.md)   | PropertyRegistry + Transaction: state machine, functions, events |
| [Data Models](./data-models.md)           | MongoDB schemas, GridFS image storage                            |
| [Design Decisions](./design-decisions.md) | Architecture decisions, rationale, branching model               |

---

## System Overview

defi-property is a **full-stack monorepo** composed of three layers — frontend, backend, and blockchain — all living in a single repository and started with one command.

```
defi-property/
├── src/               # React 18 SPA (port 3000)
├── server/            # Express 4 REST API (port 5001)
├── contracts/         # Solidity smart contract (Ethereum)
└── public/            # Static assets, PWA manifest, 3D models
```

```bash
npm start
# concurrently: "node server/app.js" + "react-app-rewired start"
```

---

## Data Flow

```
User Browser
    │
    ├─ React SPA ──────────────────► Express API (:5001)
    │       │                              │
    │       │                           MongoDB
    │       │                    (users, properties, images)
    │       │                              │
    │       │                     registry.provider.js
    │       │                              │
    │       │                    ┌─────────┴──────────┐
    │       │                    ▼                    ▼
    │       │           PropertyRegistry.sol     (future)
    │       │           (deployed once,
    │       │            persistent registry)
    │       │
    └─ ethers.js / WalletConnect ──► Ethereum Network
                                      │
                              ┌───────┴────────────────┐
                              ▼                        ▼
                     PropertyRegistry.sol       Transaction.sol
                     (listings anchor,          (per-deal escrow,
                      deployed once)             deployed per deal)
```

---

_Back to: [2 — Software Design & Architecture](./README.md)_

| Detail       | Value                                                   |
| ------------ | ------------------------------------------------------- |
| Framework    | React 18                                                |
| Styling      | Tailwind CSS (custom theme) + Bootstrap 5               |
| Routing      | React Router v6                                         |
| Animation    | Framer Motion                                           |
| 3D Rendering | Three.js via `@react-three/fiber` + `@react-three/drei` |
| State        | Jotai                                                   |
| Blockchain   | ethers.js + WalletConnect                               |
| Build tool   | react-app-rewired (CRA + webpack overrides)             |
| Dev port     | `3000`                                                  |

### Page Routes

| Path               | Component            | Purpose                                                   |
| ------------------ | -------------------- | --------------------------------------------------------- |
| `/`                | `Home.jsx`           | Hero, featured properties, investment guide, blog preview |
| `/properties`      | `Properties.jsx`     | Filterable property grid                                  |
| `/properties/:id`  | `PropertyDetail.jsx` | Full detail, token info, invest CTA                       |
| `/property-3d/:id` | `Property3D.jsx`     | Three.js 3D model viewer                                  |
| `/about`           | `About.jsx`          | Vision, team, stats, partners                             |
| `/blog`            | `Blog.jsx`           | Categorised blog with search                              |
| `/blog/:slug`      | `BlogPost.jsx`       | Individual post                                           |
| `/faq`             | `FAQ.jsx`            | Accordion FAQ                                             |
| `/privacy`         | `Privacy.jsx`        | Privacy policy                                            |
| `*`                | `NotFound.jsx`       | 404 fallback                                              |

### Shared Layout

- **`Navbar.jsx`** — Sticky glassmorphism nav, brand logo ("GoldenProp"), wallet "Connect" button, mobile hamburger menu
- **`Footer.jsx`** — Shared site footer

### Design System

Tailwind custom theme (`tailwind.config.js`) + global CSS components (`src/index.css`):

| Palette     | Key shade | Usage                      |
| ----------- | --------- | -------------------------- |
| `primary`   | `#2660d3` | Buttons, links, highlights |
| `secondary` | `#7b848e` | Body text, muted UI        |
| `sapphire`  | `#173b76` | Headings, nav text         |
| `platinum`  | `#e0e2e7` | Borders, backgrounds       |

Key component classes: `.btn`, `.btn-secondary`, `.card`, `.glass-card`, `.glass-nav`, `.glass-section`, `.glass-hero`

---

## Layer 2 — Backend (Express REST API)

| Detail       | Value                       |
| ------------ | --------------------------- |
| Runtime      | Node.js                     |
| Framework    | Express 4                   |
| Database     | MongoDB via Mongoose        |
| File storage | GridFS (`imageMeta` bucket) |
| Auth         | JWT + bcrypt                |
| Email        | SendGrid                    |
| Port         | `5001`                      |

### API Endpoints

| Method   | Route                                              | Description                                |
| -------- | -------------------------------------------------- | ------------------------------------------ |
| POST     | `/api/auth/user/login`                             | Login by email or phone + password → JWT   |
| POST     | `/api/auth/user/register`                          | Register new user (bcrypt hashed password) |
| GET      | `/api/auth/admin/userList`                         | List all users                             |
| PUT      | `/api/auth/admin/changePass`                       | Change user password                       |
| GET      | `/api/user/:userId`                                | Get user profile                           |
| GET      | `/api/property/list/`                              | All active listings                        |
| GET      | `/api/property/list/:userId`                       | Listings by owner                          |
| GET      | `/api/property/single/:slug`                       | Single listing by slug + GridFS images     |
| POST     | `/api/property/new`                                | Create listing (multipart with images)     |
| POST     | `/api/property/markAsSold/:slug`                   | Update listing status                      |
| GET      | `/api/property/filter`                             | Filter listings by query params            |
| GET      | `/api/property/showGFSImage/:filename`             | Stream image from GridFS                   |
| GET/POST | `/api/property/type`                               | List or add property types                 |
| GET/POST | `/api/common/state`                                | List or add states                         |
| GET/POST | `/api/common/cities`                               | List or add cities                         |
| GET      | `/api/common/cities/:state_id`                     | Cities by state                            |
| DELETE   | `/api/common/city/:cityId`                         | Remove city                                |
| GET      | `/api/common/checkemail-availability/email/:email` | Check email uniqueness                     |
| POST     | `/api/email/github-pages`                          | Send SendGrid contact email                |

### Server Configuration

- **CORS:** `http://localhost:3000` (credentials enabled)
- **Static files:** `server/uploads/` served as static assets
- **MongoDB:** Connection string via `process.env.MLAB_DB_URL` or `config.localDB`

#### Environment Variables

| Variable                    | Required      | Description                                                                                   |
| --------------------------- | ------------- | --------------------------------------------------------------------------------------------- |
| `JWT_SECRET`                | Yes (prod)    | JWT signing secret                                                                            |
| `MONGODB_URI`               | Yes (prod)    | MongoDB connection string                                                                     |
| `SENDGRID_API_KEY`          | For email     | SendGrid API key                                                                              |
| `SENDGRID_TEMPLATE_ID`      | For email     | Dynamic template ID                                                                           |
| `REGISTRY_CONTRACT_ADDRESS` | After deploy  | Deployed `PropertyRegistry.sol` address                                                       |
| `REGISTRY_PRIVATE_KEY`      | After deploy  | Server-side signer wallet private key                                                         |
| `RPC_URL`                   | After deploy  | JSON-RPC endpoint (default: `http://127.0.0.1:8545`)                                          |
| `TRANSACTION_BYTECODE`      | After compile | Compiled `Transaction.sol` bytecode hex (0x…); see `server/contracts/Transaction.artifact.js` |
| `CLIENT_ORIGIN`             | Production    | Allowed CORS origin (default: `http://localhost:3000`)                                        |

#### Server-side Blockchain Provider

`server/providers/registry.provider.js` — ethers.js (v5) wrapper around `PropertyRegistry.sol`:

| Function                                                                       | Description                                                                                          |
| ------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------- |
| `registerPropertyOnChain(mongoId, fields)`                                     | Submits `registerProperty()` tx; awaits mining; returns `{ propertyId, txHash }`                     |
| `deployTransaction(propertyId, realtorFeeWei, realtor, buyer, depositPercent)` | Deploys `Transaction.sol` via `ContractFactory`; returns `{ contractAddress, txHash }`               |
| `authorizeTransactionOnChain(propertyId, txContractAddress)`                   | Calls `PropertyRegistry.authorizeTransaction` after deploy                                           |
| `revokeTransactionAuthorization(txContractAddress)`                            | Calls `PropertyRegistry.revokeAuthorization`                                                         |
| `buildOnChainIndex(fromBlock)`                                                 | Replays all `PropertyRegistered` events; returns `mongoId → { propertyId, txHash, blockNumber }` map |
| `mongoIdToBytes32(mongoIdHex)`                                                 | Encodes 24-char ObjectId hex → `bytes32`                                                             |
| `bytes32ToMongoId(bytes32Hex)`                                                 | Decodes `bytes32` → 24-char ObjectId hex                                                             |

Typical post-deal-agreement server call sequence:

```js
const { contractAddress } = await deployTransaction(
  propertyId,
  realtorFeeWei,
  realtorAddress,
  buyerAddress,
  depositPercent,
);
await authorizeTransactionOnChain(propertyId, contractAddress);
```

If `REGISTRY_CONTRACT_ADDRESS` is unset, `addNewProperty` skips chain registration silently — the listing is saved to MongoDB only. Run `npm run reconcile` to backfill.

#### Contract Artifact

`server/contracts/Transaction.artifact.js` — hand-maintained ABI + bytecode stub for `Transaction.sol`:

- **ABI** is kept in sync with `contracts/Transaction.sol` manually
- **Bytecode** is loaded from the `TRANSACTION_BYTECODE` env var at runtime, or compiled and placed directly in the file
- If `bytecode` is `null`, `deployTransaction` throws a clear error with compile instructions
- Compile instructions (solcjs or Hardhat) are documented in the file header

---

## Layer 3 — Smart Contracts (Ethereum)

Two Solidity contracts form the on-chain layer. Decision rationale: `ARCH-BC-001` in `/workspace/blockchain-gaps.md`.

### `PropertyRegistry.sol` — Persistent On-chain Registry

**File:** `contracts/PropertyRegistry.sol`  
**Solidity:** `^0.8.20`  
**Deployment:** Once per network (not per deal)

Anchors every MongoDB property listing to an immutable on-chain record. Acts as the single source of truth for property existence, asking price, seller wallet, and ownership history.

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

**Events:**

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

**Authorization model (ARCH-BC-006 fix #1):**
`authorizedTransactions` maps `address → uint256` (propertyId), not `address → bool`. A Transaction contract can only call `markSold` for the exact `propertyId` it was bound to at authorization time — it cannot mark any other property as sold.

**MongoDB ↔ Chain link:**  
Each listing's MongoDB `_id` (12-byte ObjectId) is encoded as a `bytes32 offchainId` and stored on-chain. The `PropertyRegistered` event emits both `propertyId` and `offchainId` as indexed fields, making the full bidirectional mapping permanently replayable from chain history. See `server/providers/registry.provider.js`.

---

### `Transaction.sol` — Per-deal Escrow

**File:** `contracts/Transaction.sol`  
**Solidity:** `^0.8.20`  
**Deployment:** Once per deal (references a `propertyId` from the registry)

#### Constructor

```solidity
constructor(
    address _registry,       // PropertyRegistry address
    uint256 _propertyId,     // On-chain ID from PropertyRegistry.registerProperty
    uint    _realtorFee,     // Realtor fee in wei (must be < price)
    address payable _realtor,// Realtor wallet (non-zero)
    address payable _buyer,  // Buyer wallet (non-zero)
    uint    _depositPercent  // Earnest money as % of price (1–100)
)
```

#### Roles

| Role      | Description                                           |
| --------- | ----------------------------------------------------- |
| `seller`  | Property owner; initiates the contract                |
| `buyer`   | Investor; pays deposit and finalises                  |
| `realtor` | Neutral reviewer; approves closing and receives a fee |

#### State Machine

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

#### Constants

| Constant                | Value    | Notes                                                     |
| ----------------------- | -------- | --------------------------------------------------------- |
| `REALTOR_REVIEW_WINDOW` | `7 days` | Realtor must review after buyer deposit or buyer reclaims |
| `FINALIZE_WINDOW`       | `7 days` | Buyer must finalize after realtor approves                |

Full production governance of these values deferred to `ARCH-BC-003`.

#### Functions

| Function                                 | Caller         | Description                                                                                                                         |
| ---------------------------------------- | -------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| `sellerSignContract()`                   | seller         | Advance to `WaitingBuyerSignature`                                                                                                  |
| `sellerAbortIfUnsigned()`                | seller         | Abort from `WaitingSellerSignature`; clears registry authorization                                                                  |
| `sellerCancelBeforeBuyerSigns()`         | seller         | Cancel while in `WaitingBuyerSignature`; clears registry authorization                                                              |
| `buyerSignContractAndPayDeposit()`       | buyer payable  | Pay earnest money (depositPercent%–100%); advance to `WaitingRealtorReview`; overpayment above minimum is locked until deal outcome |
| `realtorReviewedClosingConditions(bool)` | realtor        | Approve (→ `WaitingFinalization`) or reject (→ `Rejected`); event emitted before sub-events                                         |
| `buyerReclaimIfRealtorStale()`           | buyer          | Reclaim deposit after `realtorReviewDeadline`; clears registry authorization                                                        |
| `buyerFinalizeTransaction()`             | buyer payable  | Pay remainder; credits all parties via `pendingWithdrawals`; calls `registry.markSold()` last (strict CEI)                          |
| `withdrawOrExpire()`                     | buyer / seller | Buyer exit before deadline or expiry trigger after; credits seller and realtor via `pendingWithdrawals`                             |
| `withdraw()`                             | any            | Claim ETH from `pendingWithdrawals`; supports smart-contract wallets; emits `Withdrawn` before the call                             |

#### Events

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

## Data Models

### Entity Relationships

```
States ◄── City ◄── users
              │
              └──── property ──► propertyTypes
                        │
                        └──► users (userId)
```

### Model Summary

| Model           | Collection      | Key Fields                                                                                                                                                               |
| --------------- | --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `users`         | `users`         | `email` (unique), `phoneNo` (unique), `password` (bcrypt), `isAdmin`, `state`, `city`                                                                                    |
| `property`      | `property`      | `title`, `propertyFor` (sell/rent), `type`, `state`, `city`, `price`, `slug`, `images[]`, `status`, `userId`, `onChainPropertyId` (nullable), `onChainTxHash` (nullable) |
| `propertyTypes` | `propertytypes` | `title`, `type` (residential/commercial/agricultural)                                                                                                                    |
| `States`        | `states`        | `name` (unique), `is_active`                                                                                                                                             |
| `City`          | `cities`        | `name` (unique), `state_id` → States, `is_active`                                                                                                                        |

### Image Storage

Property images are stored in **MongoDB GridFS** (`imageMeta` bucket):

- Upload: `multer` memory buffer → GridFS write; filename stored in `property.images[]`
- Retrieval: `GET /api/property/showGFSImage/:filename` streams binary to browser

---

## Design Decisions

| Decision                                                                   | Rationale                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| -------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Monorepo**                                                               | Single `package.json` simplifies onboarding; `concurrently` starts both processes                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| **react-app-rewired**                                                      | Avoids CRA eject; allows webpack polyfills for `ethers.js` / `WalletConnect` in-browser                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| **GridFS for images**                                                      | Keeps all data in MongoDB, avoids external storage dependency in development                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| **JWT (stateless auth)**                                                   | No server-side session store needed; scales horizontally                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| **Slug-based URLs**                                                        | Human-readable property URLs; collision-safe via auto-incrementing suffix                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| **Tailwind + glassmorphism**                                               | Consistent, modern design language; utility-first CSS scales with component count                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| **Solidity escrow contract**                                               | Trustless multi-party signing; removes need for centralised escrow service                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| **Split `PropertyRegistry.sol` + `Transaction.sol`** (`ARCH-BC-001`)       | Single on-chain source of truth for listings; `Transaction` is lean (references `propertyId`, no string storage); price updates don't require redeploying escrow contracts                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| **Chain as canonical truth; MongoDB as reindexable cache** (`ARCH-BC-005`) | `PropertyRegistered` events are immutable and replayable — `onChainPropertyId` in MongoDB can always be rebuilt from chain history via `npm run reconcile` even after data loss                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| **Contract security hardening** (`ARCH-BC-006`)                            | Three review passes across both contracts. Key decisions: per-property authorization binding (`address→uint256`), pull-payment pattern replaces `transfer()` for multisig compatibility, `notifyRejected()` clears registry on every rejection path (self-service recovery), `sellerAbortIfUnsigned()` unblocks `WaitingSellerSignature` without admin, on-chain title transfer in `markSold`, `cancelListing` clears reverse offchainId mapping, `authorizeTransaction` gated by `whenNotPaused`, typed `catch` in `_notifyRegistryRejected` emits `RegistryNotifyFailed` on failure, strict CEI enforced throughout |

---

## Branching Model (Recommended)

| Branch              | Purpose                             |
| ------------------- | ----------------------------------- |
| `main`              | Production-ready code               |
| `develop`           | Integration branch for feature work |
| `feature/<name>`    | Individual feature branches         |
| `fix/<name>`        | Bug fix branches                    |
| `release/<version>` | Release preparation                 |

---

_Back to: [Architecture Overview](./README.md)_
