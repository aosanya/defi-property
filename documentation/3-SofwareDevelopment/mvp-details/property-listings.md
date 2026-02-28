# Property Listings

## MVP-PROP-001 — Create Property Listing

**Route:** `POST /api/property/new`  
**Controller:** `property.controller.js → addNewProperty`  
**Middleware:** `multer({ storage: multer.memoryStorage() }).array("propImages")`

### Upload Flow

```
Client (multipart/form-data)
    │
    ├─ Text fields → req.body
    └─ Files → req.files (multer memory buffers)
                    │
                    └─ GridFS write (imageMeta bucket)
                            │
                            └─ filenames → property.images[]
```

### Pre-save Processing

| Step | Detail |
|---|---|
| Slug generation | `helpers.slugGenerator(req.body.title, 'title', 'property')` — unique, collision-safe |
| `cornrPlot` | Cast to boolean |
| `isSociety` | If false, clears `flatNo` and `societyName` |
| `images` | Array of GridFS-stored filenames |
| `imgPath` | Set to `'properties'` |

---

## MVP-PROP-002 — Slug Generation

**Provider:** `server/providers/helper.js → slugGenerator`

### Algorithm

1. Lowercase, trim, replace spaces with `-`, strip special characters (`,"$!^@%*&`)
2. Query the model for a document with that slug
3. If found: append `-1`, `-2`, … until unique
4. Return the unique slug

```
"Modern Villa with Pool" → "modern-villa-with-pool"
(if taken)               → "modern-villa-with-pool-1"
```

---

## MVP-PROP-003 — Retrieve All Listings

**Route:** `GET /api/property/list/`  
**Controller:** `property.controller.js → getFullList`

Returns all documents where `isActive: true`, with `city`, `state`, `type`, and `userId` populated.

---

## MVP-PROP-004 — Retrieve Listings by User

**Route:** `GET /api/property/list/:userId`  
**Controller:** `property.controller.js → getUserList`

Returns active listings belonging to a specific `userId`, with `city`, `state`, and `type` populated.

---

## MVP-PROP-005 — Single Listing by Slug

**Route:** `GET /api/property/single/:propertySlug`  
**Controller:** `property.controller.js → getSingleProperty`

1. Finds property by `slug` with `city`, `state`, `type` populated
2. Fetches matching GridFS file metadata for all filenames in `property.images[]`
3. Returns `{ result: property, files: [gridfsMetadata] }`

---

## MVP-PROP-006 — Filter Listings

**Route:** `GET /api/property/filter`  
**Controller:** `property.controller.js → filterProperties`

Builds a MongoDB query object from optional query parameters:

| Param | MongoDB operator | Example |
|---|---|---|
| `propertyFor` | `$in` (comma-separated) | `?propertyFor=sell,rent` |
| `type` | `$in` | `?type=<ObjectId>` |
| `city` | `$in` | `?city=<ObjectId>` |
| `userId` | exact match | `?userId=<ObjectId>` |
| `notUserId` | `$ne` | `?notUserId=<ObjectId>` |
| `status` | `$in` | `?status=available,sold` |

---

## MVP-PROP-007 — Update Listing Status

**Route:** `POST /api/property/markAsSold/:propertySlug`  
**Controller:** `property.controller.js → markAsSold`

Updates `status` field to any valid enum value: `available`, `sold`, `rented`, `expired`.

---

## MVP-PROP-008 — Stream Images from GridFS

**Route:** `GET /api/property/showGFSImage/:filename`  
**Controller:** `property.controller.js → showGFSImage`

1. `gfs.files.findOne({ filename })` — locates the GridFS file document
2. Content-type check: only `image/jpeg` and `image/png` are served
3. `gfs.createReadStream(file.filename).pipe(res)` — streams bytes directly to the browser

---

## MVP-PROP-009 — Property Type Management

**Routes:** `GET /api/property/type`, `POST /api/property/type`  
**Controller:** `property.controller.js → propertyTypeList`, `addPropertyType`

Manages the `propertyTypes` lookup collection. Valid `type` enum values: `residential`, `commercial`, `agricultural`.

---

*Back to: [Task Index](./README.md)*
