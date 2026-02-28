# Data Models

---

## Entity Relationships

```
States ◄── City ◄── users
              │
              └──── property ──► propertyTypes
                        │
                        └──► users (userId)
```

---

## Model Summary

| Model           | Collection      | Key Fields                                                                                                                                                               |
| --------------- | --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `users`         | `users`         | `email` (unique), `phoneNo` (unique), `password` (bcrypt), `isAdmin`, `state`, `city`                                                                                    |
| `property`      | `property`      | `title`, `propertyFor` (sell/rent), `type`, `state`, `city`, `price`, `slug`, `images[]`, `status`, `userId`, `onChainPropertyId` (nullable), `onChainTxHash` (nullable) |
| `propertyTypes` | `propertytypes` | `title`, `type` (residential/commercial/agricultural)                                                                                                                    |
| `States`        | `states`        | `name` (unique), `is_active`                                                                                                                                             |
| `City`          | `cities`        | `name` (unique), `state_id` → States, `is_active`                                                                                                                        |

---

## Image Storage

Property images are stored in **MongoDB GridFS** (`imageMeta` bucket):

- Upload: `multer` memory buffer → GridFS write; filename stored in `property.images[]`
- Retrieval: `GET /api/property/showGFSImage/:filename` streams binary to browser

---

_Back to: [Architecture](./architecture.md)_
