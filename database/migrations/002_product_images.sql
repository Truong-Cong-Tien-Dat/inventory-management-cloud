-- Inventory Management System — Phase 7.1: product image columns.
-- One optional image per product. Storage lives in Cloudinary; PostgreSQL
-- keeps only the metadata (public Cloudinary URL + public_id for cleanup).
-- Both columns are nullable so every existing product and client keeps working.
-- Applying this file twice is safe: columns are added only when missing.

BEGIN;

ALTER TABLE products
  ADD COLUMN IF NOT EXISTS image_public_id VARCHAR(255) NULL,
  ADD COLUMN IF NOT EXISTS image_url TEXT NULL;

COMMENT ON COLUMN products.image_public_id IS
  'Cloudinary public_id, internal only (used by the API to delete/replace the asset); NULL = no image.';
COMMENT ON COLUMN products.image_url IS
  'Public image URL served by Cloudinary; exposed to clients as imageUrl; NULL = no image.';

COMMIT;
