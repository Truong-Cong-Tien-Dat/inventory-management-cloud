import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createPool, databaseInfo } from '../src/config/database.js';
import { loadImageConfig } from '../src/config/image.js';
import { prepareDatabaseImage } from '../src/services/image.service.js';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../');
const assetsDir = path.join(root, 'database/seed-assets/products');
const dryRun = process.argv.includes('--dry-run');
const info = databaseInfo();
const isProdOrRemote =
  process.env.NODE_ENV === 'production' ||
  !['localhost', '127.0.0.1', '::1'].includes(info.host);
if (isProdOrRemote && process.env.ALLOW_PROD_SEED !== 'true') {
  throw new Error(
    'Image seeding on a production or remote database requires ALLOW_PROD_SEED=true.',
  );
}

const manifest = JSON.parse(await readFile(path.join(assetsDir, 'manifest.json'), 'utf8'));
const config = loadImageConfig({ storage: 'database' });
const pool = createPool({ max: 1 });
const totals = { added: 0, skipped: 0, missing: 0, bytes: 0 };
console.log(`Image seed target: ${info.host}:${info.port}/${info.database}${dryRun ? ' (dry run)' : ''}`);

try {
  for (const entry of manifest.images) {
    const filename = path.basename(entry.file);
    if (filename !== entry.file || !/^[A-Z]+-\d{3}\.jpg$/.test(filename)) {
      throw new Error(`Invalid seed filename for ${entry.sku}`);
    }
    const input = await readFile(path.join(assetsDir, filename));
    const prepared = await prepareDatabaseImage(input, config);
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const found = await client.query(
        `SELECT p.id, p.image_url, p.image_public_id, i.product_id AS stored_id
         FROM products p LEFT JOIN product_image_data i ON i.product_id = p.id
         WHERE p.sku = $1 AND p.is_active = TRUE FOR UPDATE OF p`,
        [entry.sku],
      );
      const row = found.rows[0];
      if (!row) {
        totals.missing += 1;
        console.log(`MISSING ${entry.sku}`);
      } else if (row.image_url || row.image_public_id || row.stored_id) {
        totals.skipped += 1;
        console.log(`SKIP    ${entry.sku} (existing image)`);
      } else {
        if (!dryRun) {
          await client.query(
            `INSERT INTO product_image_data
               (product_id, mime_type, image_bytes, file_size_bytes)
             VALUES ($1, $2, $3, $4)`,
            [row.id, prepared.mime, prepared.bytes, prepared.bytes.length],
          );
          await client.query(
            'UPDATE products SET image_url = $2 WHERE id = $1',
            [row.id, `/api/products/${row.id}/image`],
          );
        }
        totals.added += 1;
        totals.bytes += prepared.bytes.length;
        console.log(`${dryRun ? 'WOULD ADD' : 'ADD     '} ${entry.sku} ${prepared.bytes.length} bytes`);
      }
      await client.query(dryRun ? 'ROLLBACK' : 'COMMIT');
    } catch (error) {
      await client.query('ROLLBACK').catch(() => {});
      throw error;
    } finally {
      client.release();
    }
  }
  console.log(`Complete: ${JSON.stringify(totals)}`);
} finally {
  await pool.end();
}
