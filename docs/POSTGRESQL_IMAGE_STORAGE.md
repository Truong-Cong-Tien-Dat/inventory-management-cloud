# PostgreSQL image storage — Phase 7

## Architecture

Flutter Web selects and previews a local JPEG/PNG/WebP image. Express receives multipart `PUT /api/products/:id/image`, validates the declared MIME and magic bytes, decodes the file with Sharp, rejects images over 5 MB or 4000 pixels per side, resizes to fit 1200×1200 and stores optimized WebP bytes in PostgreSQL. No image is stored permanently on the Render filesystem or encoded as Base64 in `products`. The product form first saves product JSON, then uploads its image; on image failure it remains open and retries against the saved product ID.

Migration `003_product_image_data.sql` creates `product_image_data` with one row per product (`product_id` primary key and foreign key), `image_bytes BYTEA`, `mime_type`, and `updated_at`. Migration `004_product_image_metadata.sql` adds `file_size_bytes` and `created_at`; the size column is constrained to equal `octet_length(image_bytes)`. `products.image_url` is a small relative URL; list/detail JSON never contains binary bytes. The existing Cloudinary columns and optional provider remain for compatibility, but `IMAGE_STORAGE=database` is the default.

## API

| Method | Path | Behavior |
|---|---|---|
| GET | `/api/capabilities` | Uncached (`Cache-Control: no-store`) image capability & admin session state (`enabled`, `available`, `authRequired`, `authenticated`, `storage`, and in-memory `csrfToken` when authenticated). |
| POST | `/api/admin/login` | Verifies admin password against `IMAGE_ADMIN_PASSWORD_HASH` (rate-limited per IP), issues a short-lived `HttpOnly; SameSite=Strict` (`Secure` on HTTPS) signed session cookie, and returns `csrfToken`. |
| POST | `/api/admin/logout` | Clears the admin session cookie (`X-CSRF-Token` required when authenticated). |
| GET | `/api/products/:id/image` | Image bytes for an active product, 404 if absent. WebP after new upload/seed. `ETag`, `Content-Length`, `Content-Type`. Versioned URL uses a one-day immutable cache; unversioned URL revalidates. |
| PUT | `/api/products/:id/image` | Multipart field `image`, one file ≤5 MB; creates or replaces one image. Returns `{data: product}` with versioned `imageUrl`. Requires admin session + `X-CSRF-Token` (or `X-Admin-Key`, or local dev loopback when auth is unset). |
| DELETE | `/api/products/:id/image` | Removes bytes and product image URL atomically, returns updated product. Same authorization rules as `PUT`. |

Legacy `GET /api/products/:id/image/file` remains an alias for URLs from the earlier local implementation. Replacing an image changes `products.updated_at`, producing a new `?v=` URL; ETag also changes. The DB transaction locks the product row before insert/update/delete to serialize concurrent image mutations. Existing inactive products do not serve images.

## Demo seed assets

`database/seed-assets/products/manifest.json` maps 12 SKUs to 12 optimized JPEG files. All are original AI-generated generic illustrations created for this project on 2026-11-29; no third-party photographs or manufacturer logos were used. They illustrate the item category and are not official photographs of named models. The source JPEGs total approximately 400 KB on disk. Run `npm run db:seed-images` after product seed. The script requires a local non-production DB, matches by SKU, locks each product, and skips any product that already has an image (including a user-uploaded image). It can be rerun without duplicates. It does not create or delete products.

## Local configuration

Set `DATABASE_URL` to your **local development** PostgreSQL database, `NODE_ENV=development`, `DATABASE_SSL=disable` (or the verified local TLS mode), `IMAGE_STORAGE=database`, `IMAGE_UPLOAD_ENABLED=true`, and leave `IMAGE_ADMIN_KEY` unset only for loopback-only local demo access. Then run `npm run db:migrate`, `npm run db:seed`, `npm run db:seed-images`, and `npm start` from `backend/`. A remote request cannot use the keyless image mutation path; the guard checks `req.ip` for loopback. Browser requests from a local Flutter dev server use `http://localhost:3000`.

## Render configuration and security

Before production migration or seed: obtain explicit approval, take a database backup/export, verify the target, and plan rollback. The current web bundle must be rebuilt from the same source revision being deployed; `Dockerfile` serves it through Express. Same-origin `/api/products/:id/image` works with existing CSP `img-src 'self'`. No Cloudinary account or keys are needed. Never place `IMAGE_ADMIN_KEY`, `IMAGE_ADMIN_PASSWORD_HASH`, or `IMAGE_SESSION_SECRET` in Flutter Web, local storage, a URL, or source control.

Minimal production admin authentication (implemented):
- Generate `IMAGE_ADMIN_PASSWORD_HASH` locally via `cd backend && npm run admin:hash-password` (uses `scrypt`) and `IMAGE_SESSION_SECRET` via `openssl rand -hex 32`.
- On Render env, set `IMAGE_STORAGE=database`, `IMAGE_ADMIN_PASSWORD_HASH`, `IMAGE_SESSION_SECRET`, optional `IMAGE_SESSION_TTL_MINUTES` (default `120`) and `IMAGE_LOGIN_RATE_LIMIT_PER_MINUTE` (default `5`), and set `IMAGE_UPLOAD_ENABLED=true` only after configuring both auth secrets (if either auth secret is missing, production image mutations fail closed with `403`/`503`).
- The backend issues a short-lived HMAC-signed `HttpOnly; SameSite=Strict; Secure` cookie (`inv_admin_session`), enforces `X-CSRF-Token` on `PUT/DELETE /api/products/:id/image` and `POST /api/admin/logout`, throttles login attempts per IP, and exposes session state via `GET /api/capabilities` (`Cache-Control: no-store`). Keep `IMAGE_UPLOAD_ENABLED` as an emergency kill switch (`false` disables all uploads/logins immediately). Scope is image management only; no registration, Google login, or role system.

## Storage and backup

At 100–300 KB per image, 100/500/1000 products require roughly **10–30 / 50–150 / 100–300 MB of image bytes**, plus PostgreSQL row, index, WAL, and backup overhead. The 12 current dev images use **233,780 bytes** of stored binary data. The actual Render database plan/capacity has not been inspected. Render's Free Postgres offering currently has 1 GB fixed storage, expires after 30 days, and has no managed backups; Free web services have 512 MB RAM. Confirm the actual plan before deployment. [Render free limits](https://render.com/docs/free), [Render pricing](https://render.com/pricing).

Use `pg_dump -Fc` to back up the whole development/production database, including `BYTEA`, and `pg_restore` to restore it to a separate database for rehearsal. The seed assets can recreate only the original demo images; user uploads require a database backup. Monitor `pg_database_size` and image byte totals. Do not rely on Render's ephemeral web-service filesystem for persistence.

## Remaining work

- Production migration, seed, release deployment, and real browser visual testing remain pending explicit approval.
- The optional Cloudinary path retains its earlier concurrency/orphan risks; it is not used for the PostgreSQL default path.
