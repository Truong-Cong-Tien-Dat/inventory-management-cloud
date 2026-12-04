-- Optional PostgreSQL image storage for the local/demo product workflow.
-- Existing Cloudinary metadata and images remain untouched.
BEGIN;

CREATE TABLE IF NOT EXISTS product_image_data (
  product_id BIGINT PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  mime_type VARCHAR(20) NOT NULL CHECK (mime_type IN ('image/jpeg', 'image/png', 'image/webp')),
  image_bytes BYTEA NOT NULL CHECK (octet_length(image_bytes) BETWEEN 1 AND 5242880),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMIT;
