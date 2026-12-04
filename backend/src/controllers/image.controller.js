import * as imageService from '../services/image.service.js';
import { createHash } from 'node:crypto';

// req.app.locals carries the per-app instances wired in createApp:
// pool, imageConfig (frozen config incl. test overrides), cloudinary client
// (real SDK or a test mock). The X-Admin-Key header is read only by the guard
// middleware and is never logged or echoed.
export async function uploadImage(req, res) {
  const { pool, cloudinary, imageConfig } = req.app.locals;
  const data = await imageService.uploadImage(
    pool,
    cloudinary,
    imageConfig,
    req.validatedParams.id,
    req.file,
  );
  res.json({ data });
}

export async function removeImage(req, res) {
  const { pool, cloudinary, imageConfig } = req.app.locals;
  const data = await imageService.removeImage(
    pool,
    cloudinary,
    req.validatedParams.id,
    imageConfig,
  );
  res.json({ data });
}

export async function getDatabaseImage(req, res) {
  const image = await imageService.getDatabaseImage(req.app.locals.pool, req.validatedParams.id);
  const etag = `"${createHash('sha256').update(image.image_bytes).digest('hex')}"`;
  res.set('Content-Type', image.mime_type);
  res.set('Content-Length', String(image.file_size_bytes));
  res.set('ETag', etag);
  res.set('Cache-Control', req.query.v ? 'public, max-age=86400, immutable' : 'no-cache');
  if (req.get('If-None-Match') === etag) return res.status(304).end();
  res.send(image.image_bytes);
}
