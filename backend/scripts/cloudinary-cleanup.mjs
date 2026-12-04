// Phase 7 orphaned-asset cleanup tool (Cloudinary <-> PostgreSQL reconciliation).
//
// Why this exists: DB is the source of truth for product images. Deleting an
// asset from Cloudinary is a best-effort, post-commit step (see
// src/services/image.service.js). If that step fails (network, Cloudinary
// outage), the database stays correct but the asset is "orphaned" — it still
// exists in Cloudinary while no product references it. Storage is finite
// (free tier: 25 credits/month), so orphans must be reconciled eventually.
//
// Workflow (DB-first policy, no broken references ever):
//   upload/replace: upload new -> UPDATE DB -> (best effort) delete old
//   remove:         clear DB metadata -> (best effort) delete asset
//   failure mode:   at most an orphaned asset; a DB row never points to a
//                   deleted asset.
//
// Usage (from backend/, requires CLOUDINARY_* + DATABASE_URL in env):
//   node scripts/cloudinary-cleanup.mjs            # report only (dry run)
//   node scripts/cloudinary-cleanup.mjs --delete   # actually delete orphans
//
// Secrets: prints only public_ids and counts — never credentials.

import { createPool, databaseInfo } from '../src/config/database.js';
import { loadImageConfig, isCloudinaryConfigured } from '../src/config/image.js';
import { createCloudinaryClient } from '../src/config/cloudinary.js';

const shouldDelete = process.argv.includes('--delete');
const config = loadImageConfig();

if (!isCloudinaryConfigured(config)) {
  console.error(
    'Cloudinary is not configured (CLOUDINARY_CLOUD_NAME/API_KEY/API_SECRET). ' +
      'Nothing to reconcile — orphans can only exist once uploads have happened.',
  );
  process.exit(1);
}

const client = createCloudinaryClient(config);
const pool = createPool({ max: 2 });

try {
  const info = databaseInfo();
  console.log(`Database: ${info.host}:${info.port}/${info.database} (TLS: ${info.sslMode})`);

  const { rows } = await pool.query(
    'SELECT image_public_id FROM products WHERE image_public_id IS NOT NULL',
  );
  const referenced = new Set(rows.map((row) => row.image_public_id));
  console.log(`Referenced assets in DB: ${referenced.size}`);

  const orphans = [];
  let nextCursor;
  do {
    const page = await client.api.resources({
      type: 'upload',
      prefix: `${config.cloudinaryFolder}/`,
      max_results: 100,
      next_cursor: nextCursor,
    });
    for (const resource of page.resources ?? []) {
      if (!referenced.has(resource.public_id)) {
        orphans.push(resource.public_id);
      }
    }
    nextCursor = page.next_cursor;
  } while (nextCursor);

  if (orphans.length === 0) {
    console.log('No orphaned assets found. Cloudinary folder matches the database.');
  } else {
    console.log(`Found ${orphans.length} orphaned asset(s):`);
    for (const publicId of orphans) {
      console.log(`  ${publicId}`);
    }

    if (shouldDelete) {
      let deleted = 0;
      for (const publicId of orphans) {
        try {
          await client.uploader.destroy(publicId);
          deleted += 1;
          console.log(`DELETED ${publicId}`);
        } catch (error) {
          console.error(`FAILED ${publicId} (${error?.message ?? 'unknown error'})`);
        }
      }
      console.log(`Cleanup complete: ${deleted}/${orphans.length} deleted.`);
    } else {
      console.log('Dry run: pass --delete to remove these assets.');
    }
  }
} finally {
  await pool.end().catch(() => {});
}
