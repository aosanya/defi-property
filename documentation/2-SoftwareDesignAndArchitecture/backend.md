# Layer 2 — Backend (Express REST API)

| Detail       | Value                       |
| ------------ | --------------------------- |
| Runtime      | Node.js                     |
| Framework    | Express 4                   |
| Database     | MongoDB via Mongoose        |
| File storage | GridFS (`imageMeta` bucket) |
| Auth         | JWT + bcrypt                |
| Email        | SendGrid                    |
| Port         | `5001`                      |

---

## API Endpoints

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

---

## Server Configuration

- **CORS:** `http://localhost:3000` (credentials enabled)
- **Static files:** `server/uploads/` served as static assets
- **MongoDB:** Connection string via `process.env.MLAB_DB_URL` or `config.localDB`

### Environment Variables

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

---

## Server-side Blockchain Provider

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

---

## Contract Artifact

`server/contracts/Transaction.artifact.js` — hand-maintained ABI + bytecode stub for `Transaction.sol`:

- **ABI** is kept in sync with `contracts/Transaction.sol` manually
- **Bytecode** is loaded from the `TRANSACTION_BYTECODE` env var at runtime, or compiled and placed directly in the file
- If `bytecode` is `null`, `deployTransaction` throws a clear error with compile instructions
- Compile instructions (solcjs or Hardhat) are documented in the file header

---

_Back to: [Architecture](./architecture.md)_
