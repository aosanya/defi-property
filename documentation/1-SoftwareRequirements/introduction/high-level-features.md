# High-Level Features

The following features define the defi-property platform at a high level. Each maps to one or more functional requirements in [requirements.md](../requirements.md).

---

## 1. Fractional Property Investment

Properties are **tokenised into NFTs** priced at **$10 each**, allowing anyone to become a fractional owner of a real estate asset with minimal capital.

- Minimum investment: **$10 per token**
- Returns: monthly rental income distributed proportionally to token holders
- Exit: sell tokens on the platform marketplace at any time

---

## 2. Cryptocurrency Payments

All investments and rental return distributions are handled in **ETH (Ethereum)**. Users connect their wallet via **WalletConnect** or **MetaMask**.

- Dual pricing displayed on all listings: **USD + ETH**
- Wallet connection via the Navbar "Connect" button
- Returns paid directly to the connected wallet

---

## 3. Property Listings (Browse, Filter, Search)

A fully browsable and filterable property marketplace:

- Filter by price range, property type, location, ROI, funding status
- Sort by newest, highest ROI, most funded
- Each card shows: image, price (USD/ETH), ROI, funding %, investor count, token details

---

## 4. Property Detail & Investment UI

Each property has a dedicated detail page with:

- Image gallery
- Full investment metrics (ROI, yield, monthly income, appreciation)
- Token breakdown (total tokens, available, symbol, contract address)
- Financials (gross/net rent, expense split)
- Agent contact information
- Social sharing (Facebook, Twitter, LinkedIn)

---

## 5. Interactive 3D Property Viewer

Selected properties can be explored in an interactive **Three.js 3D model viewer**:

- GLTF model rendering via `@react-three/fiber`
- Auto-rotating camera with orbit controls
- Realistic lighting with accumulative shadows
- Responsive to viewport size

---

## 6. Smart Contract Transactions

A Solidity smart contract (`Transaction.sol`) enforces the full property purchase lifecycle on-chain:

- Multi-party signing: seller → buyer → realtor
- Deposit escrow (minimum 10% of price)
- Finalization deadline (5-minute window after realtor approval)
- Automatic fund distribution on completion or refund on rejection

---

## 7. User Authentication & Profiles

- Registration with email, phone, location
- Login by email or phone number + password
- JWT-based session management
- bcrypt password hashing
- Admin panel for user management

---

## 8. Blog & Educational Content

A built-in blog with:

- Category filtering: Cryptocurrency · Investment · Property · Technology · Market Analysis
- Real-time search by title/excerpt
- Individual post pages with author, date, and read time

---

## 9. Email Communication

SendGrid-powered contact/enquiry emails with dynamic templates, triggered from the platform's contact forms.

---

_Back to: [Requirements Overview](../README.md)_
