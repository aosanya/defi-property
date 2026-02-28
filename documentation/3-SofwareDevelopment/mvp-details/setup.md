# Setup

## MVP-SETUP-001 — Monorepo Structure

defi-property uses a **single-repository, single `package.json`** approach. Both the React frontend and the Express backend share the same `node_modules`, installed once at the root.

```
defi-property/
├── package.json            # Single install covers frontend + backend
├── config-overrides.js     # Webpack overrides via react-app-rewired
├── tailwind.config.js      # Custom Tailwind theme
├── postcss.config.js       # PostCSS with autoprefixer
├── contracts/              # Solidity smart contracts
├── public/                 # Static assets, PWA manifest, 3D models
├── server/                 # Express backend
└── src/                    # React frontend
```

---

## MVP-SETUP-002 — Webpack Polyfills (`config-overrides.js`)

`react-app-rewired` is used to extend the default CRA webpack config **without ejecting**. This is required because `ethers.js` and `@walletconnect/web3-provider` depend on Node.js core modules that webpack 5 no longer polyfills automatically.

### Polyfill Map

| Node module | Browser polyfill |
|---|---|
| `crypto` | `crypto-browserify` |
| `stream` | `stream-browserify` |
| `assert` | `assert` |
| `http` | `stream-http` |
| `https` | `https-browserify` |
| `os` | `os-browserify` |
| `url` | `url` |
| `process` | `process/browser` |
| `Buffer` | `buffer` |

`config.ignoreWarnings = [/Failed to parse source map/]` suppresses noisy source map warnings from third-party packages.

---

## MVP-SETUP-003 — Tailwind CSS Design System

The full custom theme is defined in `tailwind.config.js`. Content scanning covers `./src/**/*.{js,jsx}`.

### Colour Palettes

| Name | Key hex | Use |
|---|---|---|
| `primary` | `#2660d3` | Buttons, links, active states |
| `secondary` | `#7b848e` | Body text, muted UI |
| `sapphire` | `#173b76` | Headings, navbar text |
| `platinum` | `#e0e2e7` | Borders, input backgrounds |

### Global CSS Components (`src/index.css`)

| Class | Description |
|---|---|
| `.btn` | Primary gradient button (blue, `rounded-xl`, `shadow-luxe`) |
| `.btn-secondary` | Ghost/glass button with `backdrop-blur-md` |
| `.input` | Frosted-glass form input |
| `.card` | White/80 frosted card — hover scale + shadow transition |
| `.glass-card` | White/90 frosted card |
| `.glass-nav` | Sticky navbar — `white/95` + `backdrop-blur-xl` |
| `.glass-section` | Full-section glass gradient panel |
| `.glass-hero` | Hero overlay — deep sapphire gradient + `backdrop-blur-xs` |

### Fonts

Loaded via Google Fonts in `src/index.css`:
- **Inter** (300–700) — primary UI font
- **Nunito Sans** (400, 600, 800) — body copy
- **Montserrat** — fallback

---

## MVP-SETUP-004 — Concurrent Dev Server (`concurrently`)

`concurrently` runs both processes from a single terminal:

```json
"start": "concurrently \"npm:server\" \"npm:client\""
```

| Process | Command | Port |
|---|---|---|
| Backend | `node server/app.js` | `5001` |
| Frontend | `react-app-rewired start` | `3000` |

---

## MVP-SETUP-005 — PostCSS

`postcss.config.js` runs two plugins in order:
1. `tailwindcss` — processes `@tailwind base/components/utilities` directives
2. `autoprefixer` — adds vendor prefixes for cross-browser compatibility

---

*Back to: [Task Index](./README.md)*
