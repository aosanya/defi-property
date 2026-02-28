# Stakeholders

## Overview

defi-property serves four distinct user roles, each with different goals and interactions with the platform.

---

## 1. Investor (Retail User)

**Who:** Anyone with a cryptocurrency wallet looking to invest in real estate with low capital.

**Goals:**

- Browse and filter property listings
- Purchase property NFT tokens with ETH
- Receive monthly rental income to their wallet
- Trade or sell tokens on the marketplace
- Track investment performance (ROI, funding %, appreciation)

**Interactions:**

- Frontend SPA (Home, Properties, PropertyDetail, Property3D pages)
- Wallet connection (WalletConnect / MetaMask via ethers.js)
- Smart contract (`buyerSignContractAndPayDeposit`, `buyerFinalizeTransaction`)

---

## 2. Property Owner (Seller)

**Who:** A real estate owner who wants to tokenise and list their property for fractional investment.

**Goals:**

- List a property with full details, dimensions, pricing, and images
- Manage listing status (available → sold / rented / expired)
- Receive sale proceeds distributed by the smart contract

**Interactions:**

- Backend API (`POST /api/property/new`, `POST /api/property/markAsSold/:slug`)
- Smart contract (`sellerSignContract`)
- User account (`userId` reference on all listings)

---

## 3. Realtor

**Who:** A neutral third-party professional who oversees the closing of a property transaction.

**Goals:**

- Review and approve or reject closing conditions
- Receive a pre-agreed fee upon successful transaction finalization

**Interactions:**

- Smart contract (`realtorReviewedClosingConditions(bool accepted)`)
- Fee automatically distributed on `buyerFinalizeTransaction` or `anyWithdrawFromTransaction`

---

## 4. Platform Administrator

**Who:** An internal team member with elevated system access.

**Goals:**

- Manage registered users
- Add/remove property types, states, and cities
- Monitor platform activity

**Interactions:**

- Backend API (`GET /api/auth/admin/userList`, `PUT /api/auth/admin/changePass`)
- `isAdmin: true` flag on the `users` model
- JWT payload includes `isAdmin` for frontend role-based access

---

## Stakeholder Summary

| Stakeholder    | Primary Interface     | Key Smart Contract Functions                                 |
| -------------- | --------------------- | ------------------------------------------------------------ |
| Investor       | Frontend SPA + Wallet | `buyerSignContractAndPayDeposit`, `buyerFinalizeTransaction` |
| Property Owner | Backend API + Wallet  | `sellerSignContract`                                         |
| Realtor        | Wallet                | `realtorReviewedClosingConditions`                           |
| Administrator  | Backend API           | None (off-chain)                                             |

---

_Back to: [Requirements Overview](../README.md)_
