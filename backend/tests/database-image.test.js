import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import supertest from 'supertest';
import { readFile } from 'node:fs/promises';
import sharp from 'sharp';
import { createApp } from '../src/app.js';
import { cleanupTestData, createTestCategory, createTestContext, createTestProduct, uniqueToken } from './helpers.js';

describe('database-backed product images', () => {
  let ctx;
  let category;
  let product;
  let request;
  let first;
  let second;

  beforeAll(async () => {
    first = await readFile(new URL('../../database/seed-assets/products/ELEC-001.jpg', import.meta.url));
    second = await readFile(new URL('../../database/seed-assets/products/ELEC-002.jpg', import.meta.url));
    ctx = createTestContext();
    category = await createTestCategory(ctx.request, uniqueToken('DBIMG'));
    product = await createTestProduct(ctx.request, { categoryId: category.id, token: uniqueToken('DBIMG') });
    request = supertest(createApp({
      pool: ctx.pool,
      imageOptions: { config: { enabled: true, storage: 'database', adminKey: '', isProduction: false } },
      authOptions: { requireAuth: false },
    }));
  });

  afterAll(async () => {
    if (ctx) {
      await cleanupTestData(ctx.pool, { productIds: [product.id], categoryIds: [category.id] });
      await ctx.pool.end();
    }
  });

  it('persists, serves, replaces and removes a product image', async () => {
    const health = await request.get('/api/health').expect(200);
    expect(health.body.data.imageUpload.enabled).toBe(true);

    const uploaded = await request.put(`/api/products/${product.id}/image`)
      .attach('image', first, { filename: 'first.jpg', contentType: 'image/jpeg' }).expect(200);
    expect(uploaded.body.data.imageUrl).toMatch(new RegExp(`/api/products/${product.id}/image\\?v=`));

    const file = await request.get(`/api/products/${product.id}/image`).expect(200);
    expect(file.headers['content-type']).toMatch(/^image\/webp/);
    expect(file.body.subarray(0, 4).toString()).toBe('RIFF');
    expect(file.headers.etag).toBeDefined();
    await request.get(`/api/products/${product.id}/image`)
      .set('If-None-Match', file.headers.etag).expect(304);

    await request.put(`/api/products/${product.id}/image`)
      .attach('image', second, { filename: 'second.jpg', contentType: 'image/jpeg' }).expect(200);
    const replaced = await request.get(`/api/products/${product.id}/image`).expect(200);
    expect(replaced.body).not.toEqual(file.body);
    expect(replaced.headers.etag).not.toBe(file.headers.etag);

    const removed = await request.delete(`/api/products/${product.id}/image`).expect(200);
    expect(removed.body.data.imageUrl).toBeNull();
    await request.get(`/api/products/${product.id}/image`).expect(404);
  });

  it('rejects mismatched MIME and SVG', async () => {
    await request.put(`/api/products/${product.id}/image`)
      .attach('image', first, { filename: 'fake.png', contentType: 'image/png' }).expect(415);
    await request.put(`/api/products/${product.id}/image`)
      .attach('image', Buffer.from('<svg xmlns="http://www.w3.org/2000/svg"/>'),
        { filename: 'vector.svg', contentType: 'image/svg+xml' }).expect(415);
  });

  it('rejects oversized byte and pixel dimensions', async () => {
    await request.put(`/api/products/${product.id}/image`)
      .attach('image', Buffer.concat([first, Buffer.alloc(5 * 1024 * 1024)]),
        { filename: 'huge.jpg', contentType: 'image/jpeg' }).expect(413);
    const wide = await sharp({
      create: { width: 4001, height: 1, channels: 3, background: '#ffffff' },
    }).jpeg().toBuffer();
    const response = await request.put(`/api/products/${product.id}/image`)
      .attach('image', wide, { filename: 'wide.jpg', contentType: 'image/jpeg' }).expect(415);
    expect(response.body.error.code).toBe('IMAGE_DIMENSIONS_EXCEEDED');
  });
});
