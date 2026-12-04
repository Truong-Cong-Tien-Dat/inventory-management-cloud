import readline from 'node:readline/promises';
import { stdin as input, stdout as output } from 'node:process';
import { createPool, databaseInfo } from '../src/config/database.js';
import { hashPassword } from '../src/utils/admin-session.js';

const resetPasswords = process.argv.includes('--reset-passwords');

if (
  process.env.NODE_ENV === 'production' &&
  process.env.ALLOW_PROD_SEED !== 'true'
) {
  console.error(
    '[db:seed-users] Refusing to seed users in production without ALLOW_PROD_SEED=true.',
  );
  process.exit(1);
}

async function resolvePassword(envKey, label) {
  const fromEnv = process.env[envKey]?.trim() ?? '';
  if (fromEnv.length > 0) {
    if (fromEnv.length < 8) {
      throw new Error(`${envKey} must be at least 8 characters.`);
    }
    return fromEnv;
  }

  if (!input.isTTY) {
    throw new Error(
      `Missing ${envKey}. Set ${envKey} in the environment (at least 8 characters) before running db:seed-users non-interactively.`,
    );
  }

  const rl = readline.createInterface({ input, output });
  try {
    const entered = (
      await rl.question(`Enter password for ${label} (min 8 chars): `)
    ).trim();
    if (entered.length < 8) {
      throw new Error(`Password for ${label} must be at least 8 characters.`);
    }
    return entered;
  } finally {
    rl.close();
  }
}

const info = databaseInfo();
console.log(
  `[db:seed-users] Target: ${info.host}:${info.port}/${info.database} (TLS: ${info.sslMode})`,
);

const pool = createPool({ max: 2 });

try {
  const accounts = [
    {
      username: process.env.SEED_ADMIN_USERNAME?.trim() || 'admin',
      fullName: 'Quản trị viên kho',
      role: 'admin',
      envKey: 'SEED_ADMIN_PASSWORD',
    },
    {
      username: process.env.SEED_STAFF_USERNAME?.trim() || 'nhanvien',
      fullName: 'Nhân viên kho xưởng',
      role: 'staff',
      envKey: 'SEED_STAFF_PASSWORD',
    },
  ];

  for (const account of accounts) {
    const existing = await pool.query(
      'SELECT id, username, role FROM users WHERE LOWER(username) = LOWER($1)',
      [account.username],
    );

    if (existing.rowCount > 0 && !resetPasswords) {
      console.log(
        `SKIP    ${account.username} (${existing.rows[0].role}) already exists`,
      );
      continue;
    }

    const password = await resolvePassword(
      account.envKey,
      `${account.username} (${account.role})`,
    );
    const passwordHash = hashPassword(password);

    if (existing.rowCount > 0) {
      await pool.query(
        `UPDATE users
         SET full_name = $2, role = $3, password_hash = $4, is_active = TRUE
         WHERE id = $1`,
        [existing.rows[0].id, account.fullName, account.role, passwordHash],
      );
      console.log(`UPDATE  ${account.username} (${account.role})`);
    } else {
      await pool.query(
        `INSERT INTO users (username, full_name, role, password_hash)
         VALUES ($1, $2, $3, $4)`,
        [account.username, account.fullName, account.role, passwordHash],
      );
      console.log(`CREATE  ${account.username} (${account.role})`);
    }
  }
} finally {
  await pool.end();
}
