# 4 — QA

## Overview

This section covers the quality assurance strategy for the defi-property platform — including testing approach, tools, and coverage targets.

---

## Current State

| Area                 | Status         | Notes                                                                        |
| -------------------- | -------------- | ---------------------------------------------------------------------------- |
| Unit tests           | ❌ Not written | `@testing-library/react` and `jest-dom` are installed but no tests exist yet |
| Integration tests    | ❌ Not written | API endpoints have no automated test coverage                                |
| Smart contract tests | ❌ Not written | No Hardhat/Truffle test suite for `Transaction.sol`                          |
| End-to-end tests     | ❌ Not written | No Cypress or Playwright setup                                               |
| Manual testing       | ✅ Ongoing     | UI verified manually during development                                      |

---

## Test Stack (Installed)

| Package                       | Version | Purpose                                             |
| ----------------------------- | ------- | --------------------------------------------------- |
| `@testing-library/react`      | ^13.3.0 | React component rendering and interaction tests     |
| `@testing-library/jest-dom`   | ^5.16.4 | Custom DOM matchers (`toBeInTheDocument`, etc.)     |
| `@testing-library/user-event` | ^13.5.0 | Simulate real user interactions (click, type, etc.) |
| `web-vitals`                  | ^2.1.4  | Core Web Vitals measurement                         |

Run tests with:

```bash
npm test
```

---

## Recommended Testing Strategy

### Frontend — Unit & Component Tests

Priority components to test:

| Component            | What to test                                                     |
| -------------------- | ---------------------------------------------------------------- |
| `Navbar.jsx`         | Renders nav links; "Connect" button visible; mobile menu toggles |
| `Properties.jsx`     | Filter state updates on input; filtered list renders correctly   |
| `PropertyDetail.jsx` | Token details render; social share buttons present               |
| `Blog.jsx`           | Category filter updates visible posts; search filters by title   |
| `Home.jsx`           | Featured properties render; investment steps render              |

Example test structure (`src/pages/Properties.test.jsx`):

```jsx
import { render, screen, fireEvent } from "@testing-library/react";
import { MemoryRouter } from "react-router-dom";
import Properties from "./Properties";

test("renders property listings", () => {
  render(
    <MemoryRouter>
      <Properties />
    </MemoryRouter>,
  );
  expect(screen.getByText(/Modern Villa with Pool/i)).toBeInTheDocument();
});

test("filter panel toggles on button click", () => {
  render(
    <MemoryRouter>
      <Properties />
    </MemoryRouter>,
  );
  fireEvent.click(screen.getByText(/Filters/i));
  expect(screen.getByLabelText(/Price Range/i)).toBeInTheDocument();
});
```

---

### Backend — API Integration Tests

Priority endpoints to test:

| Endpoint                                  | Test Cases                                                                   |
| ----------------------------------------- | ---------------------------------------------------------------------------- |
| `POST /api/auth/user/login`               | Valid credentials → JWT returned; wrong password → 401; missing fields → 400 |
| `POST /api/auth/user/register`            | New user saved; duplicate email → error                                      |
| `POST /api/property/new`                  | Property created with slug; missing required fields → 400                    |
| `GET /api/property/filter`                | Returns correct subset for each filter param                                 |
| `GET /api/common/checkemail-availability` | Returns `true` for existing email, `false` for new                           |

---

### Smart Contract — Unit Tests

The `Transaction.sol` contract should be tested with **Hardhat** or **Truffle**:

| Test                                      | Scenario                                               |
| ----------------------------------------- | ------------------------------------------------------ |
| Deployment                                | Constructor sets correct seller, buyer, realtor, price |
| `sellerSignContract`                      | Only seller can call; state transitions correctly      |
| `buyerSignContractAndPayDeposit`          | Deposit < 10% reverts; deposit stored; deadline set    |
| `realtorReviewedClosingConditions(true)`  | State moves to `WaitingFinalization`                   |
| `realtorReviewedClosingConditions(false)` | State moves to `Rejected`; deposit refunded            |
| `buyerFinalizeTransaction`                | Remaining balance distributed correctly                |
| `anyWithdrawFromTransaction`              | Partial distribution after withdrawal                  |

---

## Coverage Targets

| Layer                    | Target Coverage        |
| ------------------------ | ---------------------- |
| Frontend components      | ≥ 70% line coverage    |
| Backend API routes       | ≥ 80% line coverage    |
| Smart contract functions | 100% function coverage |

---

_Previous: [3 — Software Development](../3-SofwareDevelopment/README.md)_
