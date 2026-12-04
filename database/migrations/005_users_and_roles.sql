-- Inventory Management System — User accounts and 2-role RBAC (admin, staff).
-- Applying this file twice is safe: objects are created only when missing.

BEGIN;

CREATE TABLE IF NOT EXISTS users (
  id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  username      VARCHAR(60) NOT NULL,
  full_name     VARCHAR(120) NOT NULL,
  role          VARCHAR(20) NOT NULL,
  password_hash TEXT NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT users_username_unique UNIQUE (username),
  CONSTRAINT users_username_not_blank CHECK (btrim(username) <> ''),
  CONSTRAINT users_full_name_not_blank CHECK (btrim(full_name) <> ''),
  CONSTRAINT users_role_valid CHECK (role IN ('admin', 'staff'))
);

CREATE UNIQUE INDEX IF NOT EXISTS users_username_lower_unique
  ON users (LOWER(username));

DROP TRIGGER IF EXISTS users_set_updated_at ON users;
CREATE TRIGGER users_set_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW
  EXECUTE FUNCTION set_updated_at();

ALTER TABLE inventory_transactions
  ADD COLUMN IF NOT EXISTS created_by_user_id BIGINT NULL REFERENCES users(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS transactions_created_by_user_idx
  ON inventory_transactions (created_by_user_id)
  WHERE created_by_user_id IS NOT NULL;

COMMENT ON TABLE users IS 'Application users with admin or warehouse staff role.';
COMMENT ON COLUMN users.role IS 'admin = full access; staff = view inventory and record IN/OUT movements only.';
COMMENT ON COLUMN inventory_transactions.created_by_user_id IS 'Optional user who recorded this transaction.';

COMMIT;
