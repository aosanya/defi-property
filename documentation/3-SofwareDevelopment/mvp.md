# MVP Task List

Current version: **0.1.11**

## Status Legend

| Symbol | Meaning                   |
| ------ | ------------------------- |
| ✅     | Completed                 |
| 🚧     | In progress               |
| ❌     | Not started               |
| ⚠️     | Blocked / needs attention |

---

## MVP-SETUP — Project Scaffolding

| ID            | Task                                                 | Status | Notes                                                                  |
| ------------- | ---------------------------------------------------- | ------ | ---------------------------------------------------------------------- |
| MVP-SETUP-001 | Initialise monorepo with single `package.json`       | ✅     | Root-level install covers frontend + backend                           |
| MVP-SETUP-002 | Configure `react-app-rewired` with webpack polyfills | ✅     | `config-overrides.js` — polyfills for ethers.js / WalletConnect        |
| MVP-SETUP-003 | Configure Tailwind CSS with custom design system     | ✅     | `tailwind.config.js` — primary, secondary, sapphire, platinum palettes |
| MVP-SETUP-004 | Set up `concurrently` for single `npm start` command | ✅     | Starts frontend (:3000) and backend (:5001) together                   |
| MVP-SETUP-005 | Configure PostCSS with autoprefixer                  | ✅     | `postcss.config.js`                                                    |

---

## MVP-AUTH — Authentication

| ID           | Task                         | Status | Notes                                                   |
| ------------ | ---------------------------- | ------ | ------------------------------------------------------- |
| MVP-AUTH-001 | User registration endpoint   | ✅     | `POST /api/auth/user/register` — bcrypt hashed password |
| MVP-AUTH-002 | User login by email or phone | ✅     | `POST /api/auth/user/login` — JWT returned on success   |
| MVP-AUTH-003 | JWT session management       | ✅     | Token includes `_id`, name, email, `isAdmin`            |
| MVP-AUTH-004 | Admin: list all users        | ✅     | `GET /api/auth/admin/userList`                          |
| MVP-AUTH-005 | Admin: change user password  | ✅     | `PUT /api/auth/admin/changePass`                        |
| MVP-AUTH-006 | Frontend wallet connection   | ✅     | ethers.js + WalletConnect provider                      |

---

## MVP-PROPERTY — Property Listings

| ID           | Task                                                           | Status | Notes                                        |
| ------------ | -------------------------------------------------------------- | ------ | -------------------------------------------- |
| MVP-PROP-001 | Create property listing (with image upload)                    | ✅     | `POST /api/property/new` — multer + GridFS   |
| MVP-PROP-002 | Auto-generate unique URL slug from title                       | ✅     | `helper.slugGenerator` with collision suffix |
| MVP-PROP-003 | Retrieve all active listings                                   | ✅     | `GET /api/property/list/`                    |
| MVP-PROP-004 | Retrieve listings by user                                      | ✅     | `GET /api/property/list/:userId`             |
| MVP-PROP-005 | Retrieve single listing by slug                                | ✅     | `GET /api/property/single/:slug`             |
| MVP-PROP-006 | Filter listings by type, city, status, user                    | ✅     | `GET /api/property/filter`                   |
| MVP-PROP-007 | Update listing status (sold / rented / expired)                | ✅     | `POST /api/property/markAsSold/:slug`        |
| MVP-PROP-008 | Stream property images from GridFS                             | ✅     | `GET /api/property/showGFSImage/:filename`   |
| MVP-PROP-009 | Property type management (residential/commercial/agricultural) | ✅     | `GET/POST /api/property/type`                |

---

## MVP-FRONTEND — Frontend Pages

| ID         | Task                                                                  | Status | Notes                                    |
| ---------- | --------------------------------------------------------------------- | ------ | ---------------------------------------- |
| MVP-FE-001 | Home page (hero, featured properties, investment guide, blog preview) | ✅     | `src/pages/Home.jsx`                     |
| MVP-FE-002 | Properties page with filters and sort                                 | ✅     | `src/pages/Properties.jsx`               |
| MVP-FE-003 | Property detail page with token info and invest CTA                   | ✅     | `src/pages/PropertyDetail.jsx`           |
| MVP-FE-004 | Interactive 3D property viewer                                        | ✅     | `src/pages/Property3D.jsx` + `Scene.jsx` |
| MVP-FE-005 | About page (stats, team, partners)                                    | ✅     | `src/pages/About.jsx`                    |
| MVP-FE-006 | Blog with category filter and search                                  | ✅     | `src/pages/Blog.jsx`                     |
| MVP-FE-007 | Individual blog post page                                             | ✅     | `src/pages/BlogPost.jsx`                 |
| MVP-FE-008 | FAQ page (accordion)                                                  | ✅     | `src/pages/FAQ.jsx`                      |
| MVP-FE-009 | Privacy policy page                                                   | ✅     | `src/pages/Privacy.jsx`                  |
| MVP-FE-010 | 404 Not Found page                                                    | ✅     | `src/pages/NotFound.jsx`                 |
| MVP-FE-011 | Shared Navbar with wallet connect button                              | ✅     | `src/components/layout/Navbar.jsx`       |
| MVP-FE-012 | Shared Footer                                                         | ✅     | `src/components/layout/Footer.jsx`       |

---

## MVP-CONTRACT — Smart Contract

| ID         | Task                                                          | Status | Notes                                                                   |
| ---------- | ------------------------------------------------------------- | ------ | ----------------------------------------------------------------------- |
| MVP-SC-001 | Solidity `Transaction` contract with 3-party signing workflow | ✅     | `contracts/Transaction.sol`                                             |
| MVP-SC-002 | Seller signature function                                     | ✅     | `sellerSignContract()`                                                  |
| MVP-SC-003 | Buyer deposit and signing function                            | ✅     | `buyerSignContractAndPayDeposit()` — 10%–100%                           |
| MVP-SC-004 | Realtor closing conditions review                             | ✅     | `realtorReviewedClosingConditions(bool)`                                |
| MVP-SC-005 | Buyer finalization with fund distribution                     | ✅     | `buyerFinalizeTransaction()`                                            |
| MVP-SC-006 | Withdrawal / rejection handling                               | ✅     | `anyWithdrawFromTransaction()`                                          |
| MVP-SC-007 | Deploy contract to Ethereum mainnet/testnet                   | ❌     | Requires Hardhat/Truffle setup + wallet funding                         |
| MVP-SC-008 | Wire frontend ethers.js calls to deployed contract            | ❌     | Contract address needed post-deploy                                     |
| MVP-SC-009 | ERC-721/ERC-1155 contract for property NFT minting            | ❌     | Not yet implemented — see OQ-001                                        |
| MVP-SC-010 | Deploy `PropertyRegistry.sol` and wire server provider        | ❌     | Requires `REGISTRY_CONTRACT_ADDRESS` + `REGISTRY_PRIVATE_KEY` in `.env` |
| MVP-SC-011 | On-chain ID reconciliation script                             | ✅     | `server/scripts/reconcile-chain-ids.js` — run `npm run reconcile`       |

---

## MVP-INFRA — Infrastructure

| ID            | Task                                                              | Status | Notes                                                          |
| ------------- | ----------------------------------------------------------------- | ------ | -------------------------------------------------------------- |
| MVP-INFRA-001 | Connect MongoDB (uncomment `mongoose.connect` in `server/app.js`) | ⚠️     | Currently commented out                                        |
| MVP-INFRA-002 | Move JWT secret to environment variable                           | ⚠️     | Currently hardcoded in `config.js`                             |
| MVP-INFRA-003 | Configure SendGrid API key and template ID in `.env`              | ❌     | Required for contact emails                                    |
| MVP-INFRA-004 | Production build and deployment pipeline                          | ❌     |                                                                |
| MVP-INFRA-005 | Set production CORS origin                                        | ❌     | Currently locked to `localhost:3000`                           |
| MVP-INFRA-006 | Configure PropertyRegistry env vars after MVP-SC-010 deploy       | ❌     | `REGISTRY_CONTRACT_ADDRESS`, `REGISTRY_PRIVATE_KEY`, `RPC_URL` |

---

_Back to: [Development Overview](./README.md)_
