import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import supertest from 'supertest';
import { createApp } from '../src/app.js';
import {
  cleanupTestData,
  createTestCategory,
  createTestContext,
  createTestProduct,
  uniqueToken,
} from './helpers.js';

const ADMIN_KEY = 'test-admin-key-123';

const BASE_IMAGE_CONFIG = {
  enabled: true,
  adminKey: ADMIN_KEY,
  maxBytes: 64 * 1024,
  rateLimitPerMinute: 100,
  maxPixels: 4000,
  cloudinaryFolder: 'inventory/test',
  storage: 'cloudinary',
  isProduction: false,
};

// --- Test fixtures ----------------------------------------------------------

function jpegBuffer(size = 512) {
  return Buffer.concat([
    Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46]),
    Buffer.alloc(size),
  ]);
}

function pngBuffer(size = 512) {
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    Buffer.alloc(size),
  ]);
}

function webpBuffer(size = 512) {
  return Buffer.concat([
    Buffer.from('RIFF', 'latin1'),
    Buffer.from([0x24, 0x00, 0x00, 0x00]),
    Buffer.from('WEBP', 'latin1'),
    Buffer.alloc(size),
  ]);
}

function svgBuffer() {
  return Buffer.from(
    '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>',
    'utf8',
  );
}

function textBuffer(size = 512) {
  return Buffer.alloc(size, 0x41); // 'AAAA...' — no raster signature
}

// --- Cloudinary SDK mock ----------------------------------------------------

function createMockCloudinary() {
  const calls = { uploads: [], destroys: [] };
  const impl = { upload: null, destroy: null };
  let uploadCount = 0;

  const client = {
    calls,
    impl,
    reset() {
      uploadCount = 0;
    },
    uploader: {
      async upload(dataUri, options) {
        uploadCount += 1;
        calls.uploads.push({ dataUri, options });
        if (impl.upload) return impl.upload(dataUri, options);
        return {
          public_id: `${options.folder}/mock-${uploadCount}`,
          secure_url:
            `https://res.cloudinary.com/demo/image/upload/f_auto,q_auto,w_400/v1/` +
            `${options.folder}/mock-${uploadCount}.jpg`,
          width: 800,
          height: 600,
        };
      },
      async destroy(publicId) {
        calls.destroys.push(publicId);
        if (impl.destroy) return impl.destroy(publicId);
        return { result: 'ok' };
      },
    },
  };
  return client;
}

function makeApp(pool, mock, configOverrides = {}) {
  const app = createApp({
    pool,
    imageOptions: {
      cloudinary: mock,
      config: { ...BASE_IMAGE_CONFIG, ...configOverrides },
    },
    authOptions: { requireAuth: false },
  });
  return supertest(app);
}

// --- Suite -------------------------------------------------------------------

describe('product image API (Phase 7.2, mocked Cloudinary)', () => {
  let ctx;
  let mock;
  let category;
  let product;
  let secondProduct;
  const productIds = [];
  const categoryIds = [];

  const upload = (request, id, buffer, name = 'photo.jpg', mime = 'image/jpeg') =>
    request
      .put(`/api/products/${id}/image`)
      .set('X-Admin-Key', ADMIN_KEY)
      .attach('image', buffer, { filename: name, contentType: mime });

  const remove = (request, id) =>
    request.delete(`/api/products/${id}/image`).set('X-Admin-Key', ADMIN_KEY);

  beforeAll(async () => {
    ctx = createTestContext();
    mock = createMockCloudinary();
    category = await createTestCategory(ctx.request, uniqueToken('IMG'));
    categoryIds.push(category.id);
    product = await createTestProduct(ctx.request, {
      categoryId: category.id,
      token: uniqueToken('IMG'),
      suffix: 'A',
    });
    secondProduct = await createTestProduct(ctx.request, {
      categoryId: category.id,
      token: uniqueToken('IMG'),
      suffix: 'B',
    });
    productIds.push(product.id, secondProduct.id);
  });

  beforeEach(() => {
    mock.calls.uploads.length = 0;
    mock.calls.destroys.length = 0;
    mock.impl.upload = null;
    mock.impl.destroy = null;
    mock.reset();
  });

  // Reset image metadata so every test starts from a known state (products
  // and categories persist for the whole suite; image columns do not).
  beforeEach(async () => {
    await ctx.pool.query(
      'UPDATE products SET image_url = NULL, image_public_id = NULL WHERE id = ANY($1::bigint[])',
      [productIds],
    );
  });

  afterAll(async () => {
    await cleanupTestData(ctx.pool, { productIds, categoryIds });
    await ctx.pool.end();
  });

  describe('kill switch (IMAGE_UPLOAD_ENABLED, default false)', () => {
    it('rejects image mutations with 503 when disabled', async () => {
      // createApp with no image config overrides uses env defaults:
      // IMAGE_UPLOAD_ENABLED is unset -> mutations disabled.
      const request = supertest(
        createApp({
          pool: ctx.pool,
          imageOptions: {},
          authOptions: { requireAuth: false },
        }),
      );

      const uploaded = await upload(request, product.id, jpegBuffer()).expect(503);
      expect(uploaded.body.error.code).toBe('IMAGE_UPLOAD_DISABLED');

      const removed = await remove(request, product.id).expect(503);
      expect(removed.body.error.code).toBe('IMAGE_UPLOAD_DISABLED');

      expect(mock.calls.uploads).toHaveLength(0);
    });

    it('exposes the disabled state through the health capability flag', async () => {
      const request = supertest(
        createApp({
          pool: ctx.pool,
          imageOptions: {},
          authOptions: { requireAuth: false },
        }),
      );
      const response = await request.get('/api/health').expect(200);
      expect(response.body.data.imageUpload).toEqual({ enabled: false });
    });

    it('checks the kill switch before authentication', async () => {
      const request = supertest(
        createApp({
          pool: ctx.pool,
          imageOptions: {},
          authOptions: { requireAuth: false },
        }),
      );
      const response = await request
        .put(`/api/products/${product.id}/image`)
        .set('X-Admin-Key', 'wrong-key')
        .attach('image', jpegBuffer(), { filename: 'p.jpg', contentType: 'image/jpeg' })
        .expect(503);
      expect(response.body.error.code).toBe('IMAGE_UPLOAD_DISABLED');
    });

    it('keeps all main product APIs working without Cloudinary config or the kill switch', async () => {
      // No image config overrides: no credentials, IMAGE_UPLOAD_ENABLED unset.
      // The app must start and serve the existing product APIs unchanged.
      const request = supertest(
        createApp({
          pool: ctx.pool,
          imageOptions: {},
          authOptions: { requireAuth: false },
        }),
      );

      const list = await request.get('/api/products').query({ limit: 1 }).expect(200);
      expect(list.body.data).toHaveLength(1);
      expect(list.body.data[0].imageUrl).toBeNull();

      await request.get(`/api/products/${product.id}`).expect(200);
      await request.get('/api/dashboard/summary').expect(200);
      await request.get('/api/categories').expect(200);
      await request.get('/api/health').expect(200);
    });
  });

  describe('admin key authorization (X-Admin-Key)', () => {
    it('rejects a missing admin key with 403', async () => {
      const request = makeApp(ctx.pool, mock);
      const response = await request
        .put(`/api/products/${product.id}/image`)
        .attach('image', jpegBuffer(), { filename: 'p.jpg', contentType: 'image/jpeg' })
        .expect(403);
      expect(response.body.error.code).toBe('IMAGE_UNAUTHORIZED');
      expect(mock.calls.uploads).toHaveLength(0);
    });

    it('rejects a wrong admin key with 403 and never echoes the key', async () => {
      const request = makeApp(ctx.pool, mock);
      const response = await upload(request, product.id, jpegBuffer())
        .set('X-Admin-Key', 'totally-wrong')
        .expect(403);
      expect(response.body.error.code).toBe('IMAGE_UNAUTHORIZED');
      expect(JSON.stringify(response.body)).not.toContain(ADMIN_KEY);
      expect(mock.calls.uploads).toHaveLength(0);
    });

    it('fails closed in production when no admin key is configured', async () => {
      const request = makeApp(ctx.pool, mock, {
        enabled: true,
        adminKey: '',
        isProduction: true,
      });
      const response = await upload(request, product.id, jpegBuffer()).expect(403);
      expect(response.body.error.code).toBe('IMAGE_UNAUTHORIZED');
    });

    it('accepts mutations with the correct admin key', async () => {
      const request = makeApp(ctx.pool, mock);
      const response = await upload(request, product.id, jpegBuffer()).expect(200);
      expect(response.body.data.imageUrl).toContain('res.cloudinary.com');
    });
  });

  describe('upload validation', () => {
    it('requires a multipart file', async () => {
      const request = makeApp(ctx.pool, mock);
      const response = await request
        .put(`/api/products/${product.id}/image`)
        .set('X-Admin-Key', ADMIN_KEY)
        .expect(400);
      expect(response.body.error.code).toBe('IMAGE_REQUIRED');
    });

    it('rejects files above the size limit with 413', async () => {
      const request = makeApp(ctx.pool, mock, { maxBytes: 256 });
      const response = await upload(request, product.id, jpegBuffer(1024)).expect(413);
      expect(response.body.error.code).toBe('IMAGE_TOO_LARGE');
      expect(mock.calls.uploads).toHaveLength(0);
    });

    it('verifies file signatures, not client-declared MIME types', async () => {
      const request = makeApp(ctx.pool, mock);
      // Text bytes disguised as .jpg with a JPEG content type must be rejected.
      const disguised = await upload(request, product.id, textBuffer()).expect(415);
      expect(disguised.body.error.code).toBe('IMAGE_TYPE_NOT_ALLOWED');

      // SVG must always be rejected (XSS risk), regardless of extension.
      const svg = await upload(request, product.id, svgBuffer(), 'photo.svg', 'image/svg+xml')
        .expect(415);
      expect(svg.body.error.code).toBe('IMAGE_TYPE_NOT_ALLOWED');

      expect(mock.calls.uploads).toHaveLength(0);
    });

    it('accepts JPEG, PNG, and WebP by signature', async () => {
      const request = makeApp(ctx.pool, mock);

      await upload(request, product.id, jpegBuffer()).expect(200);
      await upload(request, product.id, pngBuffer(), 'photo.png', 'image/png').expect(200);
      await upload(request, product.id, webpBuffer(), 'photo.webp', 'image/webp').expect(200);

      expect(mock.calls.uploads).toHaveLength(3);
      expect(mock.calls.uploads[0].options.folder).toBe('inventory/test');
    });

    it('rejects images larger than 4000x4000 pixels and deletes the asset', async () => {
      mock.impl.upload = async () => ({
        public_id: 'inventory/test/huge',
        secure_url: 'https://res.cloudinary.com/demo/image/upload/huge.jpg',
        width: 5000,
        height: 5000,
      });

      const request = makeApp(ctx.pool, mock);
      const response = await upload(request, product.id, jpegBuffer()).expect(415);
      expect(response.body.error.code).toBe('IMAGE_DIMENSIONS_EXCEEDED');
      expect(mock.calls.destroys).toEqual(['inventory/test/huge']);

      const detail = await request.get(`/api/products/${product.id}`).expect(200);
      expect(detail.body.data.imageUrl).toBeNull();
    });
  });

  describe('upload / replace consistency (mocked SDK)', () => {
    it('uploads an image and stores metadata in the database', async () => {
      const request = makeApp(ctx.pool, mock);
      const response = await upload(request, secondProduct.id, jpegBuffer()).expect(200);

      const data = response.body.data;
      expect(data.imageUrl).toContain('res.cloudinary.com');
      expect(data.imageUrl).not.toContain('image_public_id');

      // image_public_id is internal and must never reach the client.
      expect(Object.keys(data)).not.toContain('imagePublicId');
      expect(Object.keys(data)).not.toContain('image_public_id');

      const detail = await request.get(`/api/products/${secondProduct.id}`).expect(200);
      expect(detail.body.data.imageUrl).toBe(data.imageUrl);
      expect(mock.calls.destroys).toHaveLength(0);
    });

    it('replaces an existing image and deletes the old asset after the DB commit', async () => {
      // Give the product an existing image first (deterministic mock ids are
      // reset before every test, so the first upload is always mock-1).
      const request = makeApp(ctx.pool, mock);
      const first = await upload(request, secondProduct.id, jpegBuffer()).expect(200);
      const firstUrl = first.body.data.imageUrl;
      expect(mock.calls.uploads[0].dataUri).toMatch(/^data:image\/jpeg;base64,/);
      const oldPublicId = 'inventory/test/mock-1';

      mock.calls.destroys.length = 0;

      const second = await upload(request, secondProduct.id, pngBuffer(), 'photo.png', 'image/png')
        .expect(200);
      expect(second.body.data.imageUrl).not.toBe(firstUrl);
      // Old asset deleted only after the new one is committed.
      expect(mock.calls.destroys).toEqual([oldPublicId]);
    });

    it('returns 502 and leaves the database untouched when Cloudinary fails', async () => {
      mock.impl.upload = async () => {
        throw new Error('cloudinary outage');
      };

      const request = makeApp(ctx.pool, mock);
      const before = await request.get(`/api/products/${product.id}`).expect(200);
      const response = await upload(request, product.id, jpegBuffer()).expect(502);
      expect(response.body.error.code).toBe('IMAGE_PROCESSING_FAILED');

      const after = await request.get(`/api/products/${product.id}`).expect(200);
      expect(after.body.data.imageUrl).toBe(before.body.data.imageUrl);
    });

    it('compensates by deleting the new asset when the database update fails', async () => {
      const proxyPool = {
        query: (sql, values) => {
          if (
            typeof sql === 'string' &&
            /UPDATE products/i.test(sql) &&
            /image_url/i.test(sql)
          ) {
            return Promise.reject(new Error('simulated db failure'));
          }
          return ctx.pool.query(sql, values);
        },
      };

      const request = makeApp(proxyPool, mock);
      const response = await upload(request, product.id, jpegBuffer()).expect(500);
      expect(response.body.error.code).toBe('INTERNAL_ERROR');

      // The just-uploaded asset must be deleted (compensating delete).
      expect(mock.calls.destroys).toEqual(['inventory/test/mock-1']);

      // The real database record is unchanged.
      const detail = await ctx.request.get(`/api/products/${product.id}`).expect(200);
      expect(detail.body.data.imageUrl).toBeNull();
    });

    it('returns 503 IMAGE_NOT_CONFIGURED when Cloudinary is unavailable', async () => {
      const request = makeApp(ctx.pool, null, { enabled: true, adminKey: ADMIN_KEY });
      const response = await upload(request, product.id, jpegBuffer()).expect(503);
      expect(response.body.error.code).toBe('IMAGE_NOT_CONFIGURED');
    });
  });

  describe('remove image (mocked SDK)', () => {
    it('returns 404 IMAGE_NOT_FOUND when the product has no image', async () => {
      const request = makeApp(ctx.pool, mock);
      const response = await remove(request, secondProduct.id).expect(404);
      expect(response.body.error.code).toBe('IMAGE_NOT_FOUND');
    });

    it('clears the metadata first and then deletes the asset', async () => {
      const request = makeApp(ctx.pool, mock);
      await upload(request, secondProduct.id, jpegBuffer()).expect(200);
      mock.calls.destroys.length = 0;

      const response = await remove(request, secondProduct.id).expect(200);
      expect(response.body.data.imageUrl).toBeNull();
      expect(mock.calls.destroys).toHaveLength(1);

      const detail = await request.get(`/api/products/${secondProduct.id}`).expect(200);
      expect(detail.body.data.imageUrl).toBeNull();
    });

    it('still succeeds when the Cloudinary deletion fails (orphan logged)', async () => {
      const request = makeApp(ctx.pool, mock);
      await upload(request, secondProduct.id, jpegBuffer()).expect(200);
      mock.calls.destroys.length = 0;
      mock.impl.destroy = async () => {
        throw new Error('cdn unreachable');
      };

      const response = await remove(request, secondProduct.id).expect(200);
      expect(response.body.data.imageUrl).toBeNull();
      expect(mock.calls.destroys).toHaveLength(1);
    });
  });

  describe('product state requirements', () => {
    it('returns 404 PRODUCT_NOT_FOUND for a missing product', async () => {
      const request = makeApp(ctx.pool, mock);

      const uploaded = await upload(request, 999999999, jpegBuffer()).expect(404);
      expect(uploaded.body.error.code).toBe('PRODUCT_NOT_FOUND');

      const removed = await remove(request, 999999999).expect(404);
      expect(removed.body.error.code).toBe('PRODUCT_NOT_FOUND');
      expect(mock.calls.uploads).toHaveLength(0);
    });

    it('returns 404 PRODUCT_NOT_FOUND for an inactive product', async () => {
      const request = makeApp(ctx.pool, mock);
      await request.delete(`/api/products/${secondProduct.id}`).expect(200);

      const response = await upload(request, secondProduct.id, jpegBuffer()).expect(404);
      expect(response.body.error.code).toBe('PRODUCT_NOT_FOUND');
      expect(mock.calls.uploads).toHaveLength(0);
    });
  });

  describe('rate limiting (per-IP)', () => {
    it('returns 429 IMAGE_RATE_LIMITED above the configured limit', async () => {
      const request = makeApp(ctx.pool, mock, { rateLimitPerMinute: 2 });

      await upload(request, product.id, jpegBuffer()).expect(200);
      await upload(request, product.id, jpegBuffer()).expect(200);

      const third = await upload(request, product.id, jpegBuffer()).expect(429);
      expect(third.body.error.code).toBe('IMAGE_RATE_LIMITED');

      // DELETE counts against the same per-IP budget.
      const deleted = await remove(request, product.id).expect(429);
      expect(deleted.body.error.code).toBe('IMAGE_RATE_LIMITED');
    });
  });
});
