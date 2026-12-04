export async function findUserByUsername(db, username) {
  const { rows } = await db.query(
    `SELECT id, username, full_name, role, password_hash, is_active
     FROM users
     WHERE LOWER(username) = LOWER($1)`,
    [username],
  );
  return rows[0] ?? null;
}

export async function findActiveUserById(db, id) {
  const { rows } = await db.query(
    `SELECT id, username, full_name, role, is_active
     FROM users
     WHERE id = $1 AND is_active = TRUE`,
    [id],
  );
  return rows[0] ?? null;
}
