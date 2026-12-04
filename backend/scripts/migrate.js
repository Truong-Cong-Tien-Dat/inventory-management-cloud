import { existsSync, statSync } from 'node:fs';
import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createPool, databaseInfo } from '../src/config/database.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const LOCK_KEY = 2026110301;

function resolveMigrationsDir() {
  const candidates = [
    process.env.MIGRATIONS_DIR,
    path.resolve(process.cwd(), 'database/migrations'),
    path.resolve(process.cwd(), '../database/migrations'),
    path.resolve(__dirname, '../../database/migrations'),
  ].filter(Boolean);

  for (const candidate of candidates) {
    if (existsSync(candidate) && statSync(candidate).isDirectory()) {
      return candidate;
    }
  }

  throw new Error(
    'Migrations directory not found. Set MIGRATIONS_DIR or run from the project root/backend.',
  );
}

const pool = createPool({ max: 2 });
let client;
let locked = false;

try {
  const info = databaseInfo();
  console.log(
    `Database: ${info.host}:${info.port}/${info.database} (TLS: ${info.sslMode})`,
  );

  const migrationsDir = resolveMigrationsDir();
  const files = (await readdir(migrationsDir))
    .filter((file) => file.endsWith('.sql'))
    .sort();

  if (files.length === 0) {
    throw new Error(`No .sql migration files found in ${migrationsDir}`);
  }

  client = await pool.connect();
  await client.query('SELECT pg_advisory_lock($1::bigint)', [LOCK_KEY]);
  locked = true;

  await client.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      version     TEXT PRIMARY KEY,
      applied_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `);

  // Production safety guard (Phase 7): new migrations are only applied to a
  // production database when ALLOW_PROD_MIGRATE=true is explicitly set, so a
  // routine Render deploy can never silently alter the production schema.
  // Legitimate migrations are not blocked — setting the variable authorizes
  // the run (expected to follow explicit approval + backup + rollback plan).
  const appliedVersions = new Set(
    (
      await client.query('SELECT version FROM schema_migrations')
    ).rows.map((row) => row.version),
  );
  const pending = files.filter((file) => !appliedVersions.has(file));
  const isProduction = (process.env.NODE_ENV || 'development') === 'production';
  const guardSkipped =
    isProduction && pending.length > 0 && process.env.ALLOW_PROD_MIGRATE !== 'true';

  if (guardSkipped) {
    console.log(
      `PRODUCTION GUARD: ${pending.length} pending migration(s) skipped ` +
        '(NODE_ENV=production requires ALLOW_PROD_MIGRATE=true to apply).',
    );
    for (const file of pending) {
      console.log(`PENDING ${file}`);
    }
  }

  let applied = 0;
  let skipped = 0;

  if (guardSkipped) {
    skipped = files.length - pending.length;
    for (const file of files) {
      if (!pending.includes(file)) {
        console.log(`SKIP   ${file}`);
      }
    }
  }

  for (const file of guardSkipped ? [] : files) {
    const existing = await client.query(
      'SELECT 1 FROM schema_migrations WHERE version = $1',
      [file],
    );

    if (existing.rowCount > 0) {
      skipped += 1;
      console.log(`SKIP   ${file}`);
      continue;
    }

    const sql = await readFile(path.join(migrationsDir, file), 'utf8');
    console.log(`APPLY  ${file}`);

    try {
      await client.query(sql);
      await client.query(
        'INSERT INTO schema_migrations (version) VALUES ($1)',
        [file],
      );
    } catch (error) {
      await client.query('ROLLBACK').catch(() => {});
      throw error;
    }

    applied += 1;
  }

  console.log(`Migrations complete. applied=${applied} skipped=${skipped}`);
} catch (error) {
  console.error(`Migration failed [${error.code || 'ERROR'}]: ${error.message}`);
  process.exitCode = 1;
} finally {
  if (client) {
    if (locked) {
      await client
        .query('SELECT pg_advisory_unlock($1::bigint)', [LOCK_KEY])
        .catch(() => {});
    }
    client.release();
  }
  await pool.end().catch(() => {});
}
