-- psql entry point for a fresh database.
-- Run with: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/schema.sql
\ir migrations/001_init.sql
\ir migrations/002_product_images.sql
\ir migrations/003_product_image_data.sql
\ir migrations/004_product_image_metadata.sql
\ir migrations/005_users_and_roles.sql
