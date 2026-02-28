# Authentication

## MVP-AUTH-001 — User Registration

**Route:** `POST /api/auth/user/register`  
**Controller:** `auth.controller.js → userRegistration`

### Flow

1. Client sends `fname`, `lName`, `email`, `phoneNo`, `state`, `city`, `pincode`, `user_type`, `password`
2. `bcrypt.hash(password, 10)` generates a salted hash
3. New `users` document is saved to MongoDB
4. Returns `{ message: "User Added Successfully", id: data._id }`

### Mongoose Model Fields Written

| Field | Source |
|---|---|
| `fname` | `req.body.fname` |
| `lname` | `req.body.lName` |
| `email` | `req.body.email` |
| `phoneNo` | `req.body.phoneNo` |
| `state` | `req.body.state` |
| `city` | `req.body.city` |
| `pincode` | `req.body.pincode` |
| `userType` | `req.body.user_type` |
| `password` | bcrypt hash of `req.body.password` |
| `createdOn` | `new Date()` |

---

## MVP-AUTH-002 — User Login

**Route:** `POST /api/auth/user/login`  
**Controller:** `auth.controller.js → userLogin`

### Login Type Detection

| `emailPhone` value | Login type used |
|---|---|
| Non-numeric string | `email` field lookup |
| Numeric string | `phoneNo` field lookup |

### Flow

1. Detects login type from `req.body.emailPhone`
2. Queries `users` collection for matching document
3. `bcrypt.compare(submittedPassword, storedHash)` validates credentials
4. On match: signs a JWT and returns it
5. On mismatch: returns `401 Invalid Credentials`

---

## MVP-AUTH-003 — JWT Session Management

**Library:** `jsonwebtoken`  
**Secret:** `config.secretKey` (⚠️ must be moved to `process.env.JWT_SECRET` in production)

### Token Payload

```json
{
  "user": {
    "_id": "...",
    "fname": "...",
    "lname": "...",
    "email": "...",
    "isAdmin": false
  }
}
```

The token is returned on login and expected to be sent as a Bearer token on protected routes.

---

## MVP-AUTH-004 — Admin: List All Users

**Route:** `GET /api/auth/admin/userList`  
**Controller:** `auth.controller.js → userList`

Returns all documents from the `users` collection. Requires frontend to enforce `isAdmin` access control from the JWT payload.

---

## MVP-AUTH-005 — Admin: Change Password

**Route:** `PUT /api/auth/admin/changePass`  
**Controller:** `auth.controller.js → changePass`

1. Finds user by `req.body._id`
2. Hashes new password with bcrypt (salt 10)
3. Updates `password` field via `userM.updateOne`
4. Returns `{ message: "Password Changed Successfully" }`

---

## MVP-AUTH-006 — Frontend Wallet Connection

**Libraries:** `ethers` v5, `@walletconnect/web3-provider`

The **"Connect"** button in `Navbar.jsx` triggers wallet connection:

1. `@walletconnect/web3-provider` opens a WalletConnect QR modal (or MetaMask popup)
2. `ethers.providers.Web3Provider` wraps the injected provider
3. `provider.getSigner()` returns a signer for signing transactions
4. Connected wallet address is stored in global state (Jotai atom)

### Why Webpack Polyfills Are Needed

Both `ethers.js` and `@walletconnect/web3-provider` require Node.js modules not available in the browser. See [setup.md — MVP-SETUP-002](./setup.md) for the full polyfill configuration.

---

*Back to: [Task Index](./README.md)*
