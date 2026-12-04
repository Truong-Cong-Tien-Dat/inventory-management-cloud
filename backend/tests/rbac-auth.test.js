import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { readFile } from 'node:fs/promises';
import supertest from 'supertest';
import { createApp } from '../src/app.js';
import { hashPassword } from '../src/utils/admin-session.js';
import { createPool } from '../src/config/database.js';
import { cleanupTestData, uniqueToken } from './helpers.js';

const TEST_SECRET = '0123456789abcdef0123456789abcdef';
const ADMIN_PASS = 'AdminPass2026!';
const STAFF_PASS = 'StaffPass2026!';

function makeRbacApp(pool, { authOverrides = {}, imageOverrides = {} } = {}) {
  return createApp({
    pool,
    authOptions: {
      isProduction: true,
      sessionSecret: TEST_SECRET,
      sessionTtlMinutes: 60,
      loginRateLimitPerMinute: 20,
      ...authOverrides,
    },
    imageOptions: {
      config: {
        enabled: true,
        storage: 'database',
        isProduction: true,
        adminKey: '',
        rateLimitPerMinute: 50,
        ...imageOverrides,
      },
    },
  });
}

describe('2-role RBAC authentication and monthly dashboard analytics', () => {
  let pool;
  let sampleImage;
  let adminUser;
  let staffUser;
  const userIds = [];
  const productIds = [];
  const categoryIds = [];

  beforeAll(async () => {
    pool = createPool({ max: 10 });
    sampleImage = await readFile(
      new URL('../../database/seed-assets/products/ELEC-001.jpg', import.meta.url),
    );

    const token = uniqueToken('RBAC');
    const adminRes = await pool.query(
      `INSERT INTO users (username, full_name, role, password_hash)
       VALUES ($1, $2, 'admin', $3)
       RETURNING id, username, full_name, role`,
      [`admin_${token}`, 'Admin Test', hashPassword(ADMIN_PASS)],
    );
    adminUser = adminRes.rows[0];
    userIds.push(adminUser.id);

    const staffRes = await pool.query(
      `INSERT INTO users (username, full_name, role, password_hash)
       VALUES ($1, $2, 'staff', $3)
       RETURNING id, username, full_name, role`,
      [`staff_${token}`, 'Nhân viên Test', hashPassword(STAFF_PASS)],
    );
    staffUser = staffRes.rows[0];
    userIds.push(staffUser.id);
  });

  afterAll(async () => {
    if (pool) {
      await cleanupTestData(pool, { productIds, categoryIds });
      if (userIds.length > 0) {
        await pool.query('DELETE FROM users WHERE id = ANY($1::bigint[])', [
          userIds,
        ]);
      }
      await pool.end();
    }
  });

  it('blocks unauthenticated requests with 401 while keeping /api/health and /api/auth/me accessible', async () => {
    const request = supertest(makeRbacApp(pool));

    await request.get('/api/health').expect(200);

    const me = await request.get('/api/auth/me').expect(200);
    expect(me.body.data).toMatchObject({
      authenticated: false,
      user: null,
    });

    await request.get('/api/products').expect(401);
    await request.get('/api/categories').expect(401);
    await request.get('/api/inventory/transactions').expect(401);
    await request.get('/api/dashboard/summary').expect(401);
    await request.get('/api/dashboard/monthly-stats').expect(401);
    await request.post('/api/inventory/transactions').send({}).expect(401);
  });

  it('rejects bad credentials with 401 and throttles repeated login attempts', async () => {
    const request = supertest(
      makeRbacApp(pool, { authOverrides: { loginRateLimitPerMinute: 2 } }),
    );

    const bad = await request
      .post('/api/auth/login')
      .send({ username: adminUser.username, password: 'wrong' })
      .expect(401);
    expect(bad.body.error.code).toBe('AUTH_INVALID_CREDENTIALS');

    await request
      .post('/api/auth/login')
      .send({ username: 'no-such-user', password: 'wrong' })
      .expect(401);

    const throttled = await request
      .post('/api/auth/login')
      .send({ username: adminUser.username, password: ADMIN_PASS })
      .expect(429);
    expect(throttled.body.error.code).toBe('ADMIN_LOGIN_RATE_LIMITED');
  });

  it('fails closed in production when AUTH_SESSION_SECRET is missing', async () => {
    const request = supertest(
      makeRbacApp(pool, { authOverrides: { sessionSecret: '' } }),
    );

    const res = await request
      .post('/api/auth/login')
      .send({ username: adminUser.username, password: ADMIN_PASS })
      .expect(503);
    expect(res.body.error.code).toBe('AUTH_NOT_CONFIGURED');
  });

  it('enforces full admin vs staff RBAC, CSRF, audit user on stock movements, and monthly stats', async () => {
    const app = makeRbacApp(pool);
    const adminAgent = supertest.agent(app);
    const staffAgent = supertest.agent(app);

    // 1. Login as admin (also check Secure flag when HTTPS forwarded).
    const httpsLogin = await supertest(app)
      .post('/api/auth/login')
      .set('X-Forwarded-Proto', 'https')
      .send({ username: adminUser.username.toUpperCase(), password: ADMIN_PASS })
      .expect(200);
    expect(httpsLogin.headers['set-cookie'][0]).toContain('Secure');
    expect(httpsLogin.headers['set-cookie'][0]).toContain('HttpOnly');
    expect(httpsLogin.headers['set-cookie'][0]).toContain('SameSite=Strict');

    const adminLogin = await adminAgent
      .post('/api/auth/login')
      .send({ username: adminUser.username, password: ADMIN_PASS })
      .expect(200);
    const adminCsrf = adminLogin.body.data.csrfToken;
    expect(adminLogin.body.data.user.role).toBe('admin');

    const adminMe = await adminAgent.get('/api/auth/me').expect(200);
    expect(adminMe.body.data.authenticated).toBe(true);
    expect(adminMe.body.data.imageUpload.enabled).toBe(true);

    // CSRF protection blocks mutation without X-CSRF-Token.
    const catNoCsrf = await adminAgent
      .post('/api/categories')
      .send({ name: `Cat-${uniqueToken('CSRF')}` })
      .expect(403);
    expect(catNoCsrf.body.error.code).toBe('IMAGE_CSRF_INVALID');

    // Admin creates category, product, and uploads image.
    const catRes = await adminAgent
      .post('/api/categories')
      .set('X-CSRF-Token', adminCsrf)
      .send({ name: `RBAC Cat ${uniqueToken('RBAC')}` })
      .expect(201);
    const categoryId = catRes.body.data.id;
    categoryIds.push(categoryId);

    const prodRes = await adminAgent
      .post('/api/products')
      .set('X-CSRF-Token', adminCsrf)
      .send({
        sku: `RBAC-${uniqueToken('P')}`,
        name: 'Sản phẩm RBAC Test',
        categoryId,
        unitPrice: 250000,
        reorderLevel: 5,
      })
      .expect(201);
    const productId = prodRes.body.data.id;
    productIds.push(productId);

    await adminAgent
      .put(`/api/products/${productId}/image`)
      .set('X-CSRF-Token', adminCsrf)
      .attach('image', sampleImage, {
        filename: 'photo.jpg',
        contentType: 'image/jpeg',
      })
      .expect(200);

    // 2. Login as staff.
    const staffLogin = await staffAgent
      .post('/api/auth/login')
      .send({ username: staffUser.username, password: STAFF_PASS })
      .expect(200);
    const staffCsrf = staffLogin.body.data.csrfToken;
    expect(staffLogin.body.data.user.role).toBe('staff');

    const staffMe = await staffAgent.get('/api/auth/me').expect(200);
    expect(staffMe.body.data.imageUpload.enabled).toBe(false);

    // Staff can read dashboard summary, categories, products, image, and history.
    await staffAgent.get('/api/dashboard/summary').expect(200);
    await staffAgent.get('/api/categories').expect(200);
    await staffAgent.get('/api/products').expect(200);
    await staffAgent.get(`/api/products/${productId}`).expect(200);
    await staffAgent.get(`/api/products/${productId}/image`).expect(200);
    await staffAgent.get('/api/inventory/transactions').expect(200);

    // Staff is blocked (403 FORBIDDEN) from admin-only endpoints.
    const staffMonthly = await staffAgent
      .get('/api/dashboard/monthly-stats')
      .expect(403);
    expect(staffMonthly.body.error.code).toBe('FORBIDDEN');

    await staffAgent
      .post('/api/categories')
      .set('X-CSRF-Token', staffCsrf)
      .send({ name: 'Staff Forbidden Cat' })
      .expect(403);

    await staffAgent
      .post('/api/products')
      .set('X-CSRF-Token', staffCsrf)
      .send({
        sku: 'STAFF-NOPE',
        name: 'Không được tạo',
        categoryId,
        unitPrice: 1000,
      })
      .expect(403);

    await staffAgent
      .put(`/api/products/${productId}`)
      .set('X-CSRF-Token', staffCsrf)
      .send({
        sku: prodRes.body.data.sku,
        name: 'Không được sửa',
        categoryId,
        unitPrice: 1000,
        reorderLevel: 1,
      })
      .expect(403);

    await staffAgent
      .delete(`/api/products/${productId}`)
      .set('X-CSRF-Token', staffCsrf)
      .expect(403);

    await staffAgent
      .put(`/api/products/${productId}/image`)
      .set('X-CSRF-Token', staffCsrf)
      .attach('image', sampleImage, {
        filename: 'photo.jpg',
        contentType: 'image/jpeg',
      })
      .expect(403);

    await staffAgent
      .delete(`/api/products/${productId}/image`)
      .set('X-CSRF-Token', staffCsrf)
      .expect(403);

    // Staff CAN perform stock IN and stock OUT, recording performedBy.
    const inRes = await staffAgent
      .post('/api/inventory/transactions')
      .set('X-CSRF-Token', staffCsrf)
      .send({ productId, type: 'IN', quantity: 10, note: 'Nhân viên nhập' })
      .expect(201);
    expect(inRes.body.data.transaction.performedBy).toBe('Nhân viên Test');
    expect(inRes.body.data.product.quantity).toBe(10);

    const outRes = await staffAgent
      .post('/api/inventory/transactions')
      .set('X-CSRF-Token', staffCsrf)
      .send({ productId, type: 'OUT', quantity: 4, note: 'Nhân viên xuất' })
      .expect(201);
    expect(outRes.body.data.product.quantity).toBe(6);

    // Admin CAN view monthly-stats and sees current month totals.
    const monthly = await adminAgent
      .get('/api/dashboard/monthly-stats?months=6')
      .expect(200);
    expect(monthly.body.data.months).toBe(6);
    expect(monthly.body.data.items).toHaveLength(6);
    const latest = monthly.body.data.items[5];
    expect(latest.inOrders).toBeGreaterThanOrEqual(1);
    expect(latest.outOrders).toBeGreaterThanOrEqual(1);
    expect(latest.outValue).toBeGreaterThanOrEqual(4 * 250000);

    // Admin deletes image and soft-deletes test product; staff logout clears session.
    await adminAgent
      .delete(`/api/products/${productId}/image`)
      .set('X-CSRF-Token', adminCsrf)
      .expect(200);

    await staffAgent
      .post('/api/auth/logout')
      .set('X-CSRF-Token', staffCsrf)
      .expect(200);
    await staffAgent.get('/api/products').expect(401);
  });
});
