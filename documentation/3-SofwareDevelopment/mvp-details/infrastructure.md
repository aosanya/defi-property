# Infrastructure

## MVP-INFRA-001 — Enable MongoDB Connection

**Status: ⚠️ Blocked — connection is commented out**

In `server/app.js`, the MongoDB connection block is currently disabled. It must be uncommented before any API route that uses the database will function.

### Fix

```js
// server/app.js — uncomment this block:
const DB_URL = process.env.MLAB_DB_URL || config.localDB;

mongoose
  .connect(DB_URL)
  .then(() => console.log("MongoDB connected"))
  .catch((err) => console.error("MongoDB connection error:", err));
```

Also uncomment `morgan` logging and `bodyParser` if needed for debugging.

### Local Setup

1. Install MongoDB: `sudo apt install mongodb` or use [MongoDB Atlas](https://cloud.mongodb.com)
2. Start local instance: `mongod --dbpath /data/db`
3. Default URI: `mongodb://localhost/realestatedb`

### Production Setup

Set `MLAB_DB_URL` in `.env` to your MongoDB Atlas connection string:

```
MLAB_DB_URL=mongodb+srv://<user>:<password>@cluster0.mongodb.net/realestatedb
```

---

## MVP-INFRA-002 — Move JWT Secret to Environment Variable

**Status: ⚠️ Security risk — currently hardcoded**

The JWT signing secret is stored in plain text in `server/config/config.js`:

```js
// ⚠️ Current (insecure):
module.exports = {
  secretKey: 'A9f3b7c2D8F4eA1c6B0MZKxQpYH2WmN7R5JdL8sV4uT',
  ...
}
```

### Fix

1. Add to `.env`:

```
JWT_SECRET=<a-long-random-string>
```

2. Update `server/config/config.js`:

```js
module.exports = {
  secretKey: process.env.JWT_SECRET,
  ...
}
```

3. Generate a strong secret:

```bash
node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"
```

---

## MVP-INFRA-003 — Configure SendGrid

**Status: ❌ Not yet set up**

Required for `POST /api/email/github-pages` to send contact emails.

### Steps

1. Create account at [sendgrid.com](https://sendgrid.com)
2. Create a **Dynamic Transactional Template** with placeholders: `{{name}}`, `{{email}}`, `{{message}}`
3. Generate an API Key with **Mail Send** permission
4. Add to `.env`:

```env
SENDGRID_API_KEY=SG.xxxxxxxxxxxx
SENDGRID_TEMPLATE_ID=d-xxxxxxxxxxxx
```

---

## MVP-INFRA-004 — Production Build & Deployment

**Status: ❌ Not yet configured**

### Build

```bash
npm run build
# Outputs optimised static bundle to build/
```

The `build/` directory contains the React SPA. It can be:

- Served by Express as static files (add `app.use(express.static('build'))` to `server/app.js`)
- Deployed to a CDN/static host (Vercel, Netlify, S3 + CloudFront)

### Deployment Options

| Option                       | Frontend                | Backend                |
| ---------------------------- | ----------------------- | ---------------------- |
| **Full-stack on one server** | Express serves `build/` | Same Node.js process   |
| **Split deployment**         | Vercel / Netlify        | Railway / Render / EC2 |
| **Containerised**            | Docker + Nginx          | Docker + Node.js       |

### Required ENV for Production

```env
PORT=5001
MLAB_DB_URL=mongodb+srv://...
JWT_SECRET=<generated>
SENDGRID_API_KEY=SG.xxx
SENDGRID_TEMPLATE_ID=d-xxx
```

---

## MVP-INFRA-005 — Update CORS for Production

**Status: ❌ Currently locked to localhost**

In `server/app.js`:

```js
// Current (development only):
const corsOptions = {
  origin: 'http://localhost:3000',
  ...
};
```

### Fix

Use an environment variable for the allowed origin:

```js
const corsOptions = {
  origin: process.env.CLIENT_ORIGIN || "http://localhost:3000",
  methods: "GET,HEAD,PUT,PATCH,POST,DELETE",
  credentials: true,
  optionsSuccessStatus: 204,
};
```

Add to `.env`:

```env
CLIENT_ORIGIN=https://your-production-domain.com
```

---

## MVP-INFRA-006 — Configure PropertyRegistry Environment Variables

**Status: ❌ Required after MVP-SC-010 deployment**

Once `PropertyRegistry.sol` is deployed, three variables must be set so the server can register new property listings on-chain and run the reconciliation script.

### Variables

| Variable                    | Purpose                                              | Example   |
| --------------------------- | ---------------------------------------------------- | --------- |
| `REGISTRY_CONTRACT_ADDRESS` | Deployed address of `PropertyRegistry.sol`           | `0xABCD…` |
| `REGISTRY_PRIVATE_KEY`      | Private key of the server-side signer wallet         | `0x1234…` |
| `RPC_URL`                   | JSON-RPC endpoint (Hardhat local / Infura / Alchemy) | see below |

### Add to `.env`

```env
# PropertyRegistry on-chain integration (ARCH-BC-005)
REGISTRY_CONTRACT_ADDRESS=0x<deployed address>
REGISTRY_PRIVATE_KEY=0x<server signer private key>
RPC_URL=https://sepolia.infura.io/v3/<project-id>
```

### Network-specific `RPC_URL` values

| Network                   | URL                                          |
| ------------------------- | -------------------------------------------- |
| Hardhat local             | `http://127.0.0.1:8545` (default if unset)   |
| Sepolia testnet (Infura)  | `https://sepolia.infura.io/v3/<id>`          |
| Sepolia testnet (Alchemy) | `https://eth-sepolia.g.alchemy.com/v2/<key>` |
| Ethereum mainnet          | `https://mainnet.infura.io/v3/<id>`          |

### Security note

The signer wallet (`REGISTRY_PRIVATE_KEY`) only needs enough ETH for gas. It should be a **dedicated server wallet** — never a user's personal wallet or the deployer key. Fund it with a small amount (e.g. 0.05 ETH on testnet) and rotate it if compromised.

### Behaviour when unset

If `REGISTRY_CONTRACT_ADDRESS` is not set, `addNewProperty` skips on-chain registration silently and the listing is saved to MongoDB only. Run `npm run reconcile` after setting the variable to backfill all existing documents.

---

_Back to: [Task Index](./README.md)_
