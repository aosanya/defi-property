# Layer 1 — Frontend (React SPA)

| Detail       | Value                                                   |
| ------------ | ------------------------------------------------------- |
| Framework    | React 18                                                |
| Styling      | Tailwind CSS (custom theme) + Bootstrap 5               |
| Routing      | React Router v6                                         |
| Animation    | Framer Motion                                           |
| 3D Rendering | Three.js via `@react-three/fiber` + `@react-three/drei` |
| State        | Jotai                                                   |
| Blockchain   | ethers.js + WalletConnect                               |
| Build tool   | react-app-rewired (CRA + webpack overrides)             |
| Dev port     | `3000`                                                  |

---

## Page Routes

| Path               | Component            | Purpose                                                   |
| ------------------ | -------------------- | --------------------------------------------------------- |
| `/`                | `Home.jsx`           | Hero, featured properties, investment guide, blog preview |
| `/properties`      | `Properties.jsx`     | Filterable property grid                                  |
| `/properties/:id`  | `PropertyDetail.jsx` | Full detail, token info, invest CTA                       |
| `/property-3d/:id` | `Property3D.jsx`     | Three.js 3D model viewer                                  |
| `/about`           | `About.jsx`          | Vision, team, stats, partners                             |
| `/blog`            | `Blog.jsx`           | Categorised blog with search                              |
| `/blog/:slug`      | `BlogPost.jsx`       | Individual post                                           |
| `/faq`             | `FAQ.jsx`            | Accordion FAQ                                             |
| `/privacy`         | `Privacy.jsx`        | Privacy policy                                            |
| `*`                | `NotFound.jsx`       | 404 fallback                                              |

---

## Shared Layout

- **`Navbar.jsx`** — Sticky glassmorphism nav, brand logo ("GoldenProp"), wallet "Connect" button, mobile hamburger menu
- **`Footer.jsx`** — Shared site footer

---

## Design System

Tailwind custom theme (`tailwind.config.js`) + global CSS components (`src/index.css`):

| Palette     | Key shade | Usage                      |
| ----------- | --------- | -------------------------- |
| `primary`   | `#2660d3` | Buttons, links, highlights |
| `secondary` | `#7b848e` | Body text, muted UI        |
| `sapphire`  | `#173b76` | Headings, nav text         |
| `platinum`  | `#e0e2e7` | Borders, backgrounds       |

Key component classes: `.btn`, `.btn-secondary`, `.card`, `.glass-card`, `.glass-nav`, `.glass-section`, `.glass-hero`

---

_Back to: [Architecture](./architecture.md)_
