-- Complete metadata for PostgreSQL-backed product images without changing rows.
BEGIN;

ALTER TABLE product_image_data
  ADD COLUMN IF NOT EXISTS file_size_bytes INTEGER,
  ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

UPDATE product_image_data
SET file_size_bytes = octet_length(image_bytes)
WHERE file_size_bytes IS NULL;

ALTER TABLE product_image_data
  ALTER COLUMN file_size_bytes SET NOT NULL;

ALTER TABLE product_image_data
  ADD CONSTRAINT product_image_data_size_matches_bytes
  CHECK (file_size_bytes = octet_length(image_bytes));

COMMIT;
