# Requirements

## Functional Requirements

### FR-001 — User Authentication

| ID       | Requirement                                                                                                                  | Status         |
| -------- | ---------------------------------------------------------------------------------------------------------------------------- | -------------- |
| FR-001.1 | Users shall be able to register with first name, last name, email, phone number, location (state/city/pincode), and password | ✅ Implemented |
| FR-001.2 | Users shall be able to log in using email or phone number and password                                                       | ✅ Implemented |
| FR-001.3 | Passwords shall be hashed using bcrypt before storage                                                                        | ✅ Implemented |
| FR-001.4 | Authenticated sessions shall use signed JWT tokens containing user ID, name, email, and admin flag                           | ✅ Implemented |
| FR-001.5 | Administrators shall be able to list all users and change any user's password                                                | ✅ Implemented |

---

### FR-002 — Property Listings

| ID       | Requirement                                                                                                                            | Status         |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------- | -------------- |
| FR-002.1 | Authenticated users shall be able to create a property listing with title, type, location, dimensions, price, contact info, and images | ✅ Implemented |
| FR-002.2 | Each listing shall receive an auto-generated unique URL slug derived from the title                                                    | ✅ Implemented |
| FR-002.3 | Listings shall support a `propertyFor` field of `sell` or `rent`                                                                       | ✅ Implemented |
| FR-002.4 | Listings shall support a `status` field: `available`, `sold`, `rented`, `expired`                                                      | ✅ Implemented |
| FR-002.5 | Administrators or owners shall be able to update a listing's status                                                                    | ✅ Implemented |
| FR-002.6 | Property images shall be stored in MongoDB GridFS and served via a dedicated streaming endpoint                                        | ✅ Implemented |

---

### FR-003 — Property Discovery & Filtering

| ID       | Requirement                                                                                                                   | Status         |
| -------- | ----------------------------------------------------------------------------------------------------------------------------- | -------------- |
| FR-003.1 | Users shall be able to browse all active property listings                                                                    | ✅ Implemented |
| FR-003.2 | Users shall be able to filter listings by `propertyFor`, `type`, `city`, `status`, `userId`, and exclusion of a specific user | ✅ Implemented |
| FR-003.3 | Users shall be able to view all listings belonging to a specific user                                                         | ✅ Implemented |
| FR-003.4 | Users shall be able to retrieve a single listing by its URL slug                                                              | ✅ Implemented |

---

### FR-004 — Fractional Investment & Tokenisation

| ID       | Requirement                                                                                                 | Status              |
| -------- | ----------------------------------------------------------------------------------------------------------- | ------------------- |
| FR-004.1 | Properties shall be presented as tokenised assets with a minimum investment of $10 per token                | ✅ Implemented (UI) |
| FR-004.2 | Each property shall display total tokens, available tokens, token price, token symbol, and contract address | ✅ Implemented (UI) |
| FR-004.3 | Properties shall display dual pricing in USD and ETH                                                        | ✅ Implemented (UI) |
| FR-004.4 | Users shall be able to connect a cryptocurrency wallet (MetaMask / WalletConnect)                           | ✅ Implemented      |

---

### FR-005 — Smart Contract Transactions

| ID       | Requirement                                                                                                               | Status         |
| -------- | ------------------------------------------------------------------------------------------------------------------------- | -------------- |
| FR-005.1 | The platform shall provide a Solidity smart contract managing the full property purchase lifecycle                        | ✅ Implemented |
| FR-005.2 | The contract shall require sequential signing by seller, then buyer                                                       | ✅ Implemented |
| FR-005.3 | The buyer shall pay a deposit of between 10% and 100% of the property price at signing                                    | ✅ Implemented |
| FR-005.4 | A realtor shall review and approve or reject closing conditions                                                           | ✅ Implemented |
| FR-005.5 | On approval, the buyer shall have 5 minutes to finalize and pay the remaining balance                                     | ✅ Implemented |
| FR-005.6 | On finalization, the contract shall distribute funds: seller receives `price - realtorFee`, realtor receives `realtorFee` | ✅ Implemented |
| FR-005.7 | On rejection or expiry, the deposit shall be refunded (or partially distributed) appropriately                            | ✅ Implemented |

---

### FR-006 — 3D Property Visualisation

| ID       | Requirement                                                                                        | Status         |
| -------- | -------------------------------------------------------------------------------------------------- | -------------- |
| FR-006.1 | Selected properties shall be viewable in an interactive 3D viewer                                  | ✅ Implemented |
| FR-006.2 | The viewer shall support GLTF model loading, orbit controls, auto-rotation, and responsive scaling | ✅ Implemented |

---

### FR-007 — Blog & Educational Content

| ID       | Requirement                                                                 | Status         |
| -------- | --------------------------------------------------------------------------- | -------------- |
| FR-007.1 | The platform shall include a blog with categorised posts                    | ✅ Implemented |
| FR-007.2 | Users shall be able to filter posts by category and search by title/excerpt | ✅ Implemented |
| FR-007.3 | Individual blog posts shall be accessible via a unique slug URL             | ✅ Implemented |

---

### FR-008 — Email Communication

| ID       | Requirement                                                                                        | Status         |
| -------- | -------------------------------------------------------------------------------------------------- | -------------- |
| FR-008.1 | The platform shall send transactional emails via SendGrid dynamic templates                        | ✅ Implemented |
| FR-008.2 | Contact/enquiry emails shall require `toEmail`, `fromEmail`, `name`, `email`, and `message` fields | ✅ Implemented |

---

## Non-Functional Requirements

### NFR-001 — Security

| ID        | Requirement                                                                                    |
| --------- | ---------------------------------------------------------------------------------------------- |
| NFR-001.1 | All passwords must be hashed with bcrypt (minimum 10 salt rounds) before persistence           |
| NFR-001.2 | JWT secret key must be stored as an environment variable in production (not hardcoded)         |
| NFR-001.3 | CORS must restrict API access to the known frontend origin                                     |
| NFR-001.4 | Smart contract functions must validate `msg.sender` against the expected role before execution |

### NFR-002 — Performance

| ID        | Requirement                                                                                      |
| --------- | ------------------------------------------------------------------------------------------------ |
| NFR-002.1 | The frontend shall be optimised for production via `react-app-rewired build` with code splitting |
| NFR-002.2 | 3D model scale shall adapt to viewport width to maintain performance on smaller screens          |
| NFR-002.3 | Property image retrieval shall use GridFS streaming rather than base64 encoding                  |

### NFR-003 — Usability

| ID        | Requirement                                                       |
| --------- | ----------------------------------------------------------------- |
| NFR-003.1 | The UI shall be fully responsive (mobile-first via Tailwind CSS)  |
| NFR-003.2 | Navigation shall collapse to a hamburger menu on mobile viewports |
| NFR-003.3 | Smooth scroll behaviour shall be enabled globally                 |

### NFR-004 — Scalability

| ID        | Requirement                                                                                      |
| --------- | ------------------------------------------------------------------------------------------------ |
| NFR-004.1 | MongoDB shall be usable both locally and via a remote Atlas URI (configurable via `MLAB_DB_URL`) |
| NFR-004.2 | Frontend and backend shall be independently startable for separate deployment                    |

### NFR-005 — Maintainability

| ID        | Requirement                                                                      |
| --------- | -------------------------------------------------------------------------------- |
| NFR-005.1 | The codebase shall use a single `package.json` monorepo structure                |
| NFR-005.2 | Webpack config customisation shall use `react-app-rewired` to avoid ejecting     |
| NFR-005.3 | Slug generation shall be collision-safe via an auto-incrementing suffix strategy |

---

## Open Questions

| #      | Question                                                                                                                                                                            | Priority |
| ------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------- |
| OQ-001 | How are property NFTs actually minted and tracked on-chain? The current implementation shows token details in the UI but does not include an ERC-721/ERC-1155 contract for minting. | High     |
| OQ-002 | How is the MongoDB connection re-enabled in production? The `mongoose.connect()` block is currently commented out in `server/app.js`.                                               | High     |
| OQ-003 | What is the purpose of the `publicKey` base64 URL fetched at startup in `auth.controller.js`? This should be reviewed for security implications.                                    | High     |
| OQ-004 | Is Paytm (`paytmchecksum`) intended for a regional payment gateway? It is installed but not wired up.                                                                               | Medium   |
| OQ-005 | Is Cloudinary intended to replace GridFS for image storage in production?                                                                                                           | Medium   |
| OQ-006 | How will real-time features use `socket.io`? No socket event handlers are currently defined.                                                                                        | Low      |
| OQ-007 | Are blog posts intended to be managed via an API/CMS, or remain hardcoded in the frontend?                                                                                          | Low      |

---

_Back to: [Requirements Overview](./README.md)_
