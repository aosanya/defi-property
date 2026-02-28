# Frontend Pages

## MVP-FE-011/012 — Shared Layout

All pages are wrapped in a shared layout defined in `src/App.jsx`:

```jsx
<Router>
  <Navbar />
  <main className="flex-grow">
    <Routes>...</Routes>
  </main>
  <Footer />
</Router>
```

### `Navbar.jsx`

- Sticky glassmorphism nav (`.glass-nav`)
- Brand: **GoldenProp** (SVG circle logo + text)
- Links: Home · Properties · About · FAQ · Blog
- **"Connect"** button → wallet connection (WalletConnect / MetaMask)
- Mobile: hamburger toggle, collapses all links into a dropdown

---

## MVP-FE-001 — Home Page (`Home.jsx`)

The primary landing page with five sections:

| Section | Key content |
|---|---|
| **Hero** | Headline, CTA buttons linking to `/properties` |
| **Featured Properties** | 3 hardcoded cards with USD + ETH dual pricing, ROI, funding %, min investment ($10) |
| **Why Choose Us** | Profitability · Liquidity · No Hidden Fees · Hassle-Free Management |
| **How It Works** | 4-step flow: Tokenization → Buy NFTs → Monthly Returns → Flexible Trading |
| **Blog Preview** | Latest 3 posts with category, author, read time |

**Dependencies:** `framer-motion`, `react-icons` (FaWallet, FaStore, FaMoneyBillWave, SiEthereum, FaCoins, etc.)

---

## MVP-FE-002 — Properties Page (`Properties.jsx`)

Filterable property grid with full filter panel.

### Filter Controls

| Filter | Options |
|---|---|
| Price Range | All / Under $500K / $500K–$1M / Over $1M |
| Property Type | All / Villa / Apartment / Commercial / Land |
| Location | Free-text input |
| ROI Range | Min % / Max % number inputs |
| Funding Status | All / Active / Almost Funded / New Listing |
| Sort By | Newest / Highest ROI / Most Funded |

### Property Card Contents

- Image, title, location, property type badge
- USD price + ETH equivalent
- ROI %, monthly income, appreciation %
- Funding progress bar (% funded, investor count)
- Token details (total, available, price per token)
- Features list (e.g. Pool, Smart Home, Terrace)
- Link to `/properties/:id`

---

## MVP-FE-003 — Property Detail (`PropertyDetail.jsx`)

Full detail view for a single property.

| Section | Content |
|---|---|
| Image gallery | Multiple property photos |
| Investment metrics | ROI, monthly income, appreciation %, rental yield, total return |
| Token details | Total tokens, available, token symbol, contract address, blockchain |
| Financials | Gross/net rent, expense breakdown (management 8%, maintenance 5%, insurance 2%, property tax 1.2%) |
| Features list | Amenities (Pool, Smart Home, Wine Cellar, etc.) |
| Agent card | Name, phone, email, photo |
| Social sharing | Facebook, Twitter, LinkedIn (`react-share`) |
| Invest CTA | Connect Wallet / Buy tokens button |

---

## MVP-FE-004 — 3D Property Viewer (`Property3D.jsx` + `Scene.jsx`)

Interactive Three.js viewer for GLTF property models.

| Feature | Implementation |
|---|---|
| Model loading | `useGLTF(path)` from `@react-three/drei` |
| Camera | `PerspectiveCamera` at `[3, 3, 18]` |
| Controls | `OrbitControls` — auto-rotate, pan disabled, max polar angle 75° |
| Lighting | `ambientLight` + `AccumulativeShadows` with `RandomizedLight` |
| Environment | HDRI via `Environment` + `Lightformer` |
| Scale | `Math.min(1.2, Math.max(0.5, window.innerWidth / 1920))` |
| GUI | `Leva` panel for parameter tweaking |
| Overlay | `Overlay.jsx` — on-screen property info overlay |

Shadows are enabled on all meshes via `scene.traverse()`:
```js
scene.traverse((child) => {
  if (child.isMesh) {
    child.castShadow = true;
    child.receiveShadow = true;
  }
});
```

---

## MVP-FE-005 — About Page (`About.jsx`)

| Section | Content |
|---|---|
| Hero | Platform mission statement |
| Stats | $250M+ transactions · 15,000+ investors · 45+ countries · 100% secure |
| Team | 4 team member cards |
| Partners | Bitcoin · Ethereum · Chainlink logos |

---

## MVP-FE-006/007 — Blog (`Blog.jsx` + `BlogPost.jsx`)

### Blog List (`Blog.jsx`)
- Category filter tabs: All · Cryptocurrency · Investment · Property · Technology · Market Analysis
- Real-time search — filters post array by `title` and `excerpt` match on every keystroke
- Post cards: image, category badge, title, excerpt, author, date, read time

### Blog Post (`BlogPost.jsx`)
- Renders individual post content by `slug` URL param
- Resolved from the same posts array

---

## MVP-FE-008 — FAQ (`FAQ.jsx`)

Accordion-style expandable questions. Local `openSections` state controls which items are expanded.

---

## MVP-FE-009 — Privacy Policy (`Privacy.jsx`)

Static privacy policy content page.

---

## MVP-FE-010 — 404 Not Found (`NotFound.jsx`)

Catch-all `<Route path="*" />` fallback page.

---

*Back to: [Task Index](./README.md)*
