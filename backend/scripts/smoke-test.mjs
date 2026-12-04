import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { createPool } from '../src/config/database.js';
import { hashPassword } from '../src/utils/admin-session.js';

const baseUrl = (process.env.API_BASE_URL || 'http://localhost:3000').replace(
  /\/+$/,
  '',
);

let createdProductId = null;
let createdCategoryId = null;
const tempUserIds = [];

class CookieSession {
  constructor() {
    this.cookie = '';
    this.csrfToken = '';
  }

  async request(method, path, body, expectedStatus = 200) {
    const headers = {};
    if (body) headers['Content-Type'] = 'application/json';
    if (this.cookie) headers.Cookie = this.cookie;
    if (method !== 'GET' && this.csrfToken) {
      headers['X-CSRF-Token'] = this.csrfToken;
    }

    const response = await fetch(`${baseUrl}${path}`, {
      method,
      headers,
      body: body ? JSON.stringify(body) : undefined,
    });

    const setCookie = response.headers.get('set-cookie');
    if (setCookie) {
      this.cookie = setCookie.split(';')[0];
    }

    const text = await response.text();
    let payload = null;
    if (text) {
      try {
        payload = JSON.parse(text);
      } catch {
        payload = { raw: text };
      }
    }

    if (response.status !== expectedStatus) {
      throw new Error(
        `${method} ${path} expected ${expectedStatus}, received ${response.status}: ${text}`,
      );
    }

    return { response, body: payload };
  }
}

function pass(message) {
  console.log(`PASS ${message}`);
}

async function cleanup() {
  let pool;
  try {
    pool = createPool({ max: 1 });

    if (createdProductId) {
      await pool.query(
        'DELETE FROM inventory_transactions WHERE product_id = $1',
        [createdProductId],
      );
      await pool.query('DELETE FROM products WHERE id = $1', [
        createdProductId,
      ]);
    }

    if (createdCategoryId) {
      await pool.query('DELETE FROM categories WHERE id = $1', [
        createdCategoryId,
      ]);
    }

    if (tempUserIds.length > 0) {
      await pool.query('DELETE FROM users WHERE id = ANY($1::bigint[])', [
        tempUserIds,
      ]);
    }
    console.log('PASS isolated smoke-test records removed');
  } catch (error) {
    console.warn(`WARN smoke-test cleanup skipped: ${error.message}`);
  } finally {
    await pool?.end().catch(() => {});
  }
}

async function main() {
  const pool = createPool({ max: 1 });
  const token = `${Date.now().toString(36)}_${randomBytes(3).toString('hex')}`;
  const adminUsername = `smoke_admin_${token}`;
  const staffUsername = `smoke_staff_${token}`;
  const adminPassword = randomBytes(12).toString('hex');
  const staffPassword = randomBytes(12).toString('hex');

  try {
    const adminRow = await pool.query(
      `INSERT INTO users (username, full_name, role, password_hash)
       VALUES ($1, 'Smoke Admin', 'admin', $2) RETURNING id`,
      [adminUsername, hashPassword(adminPassword)],
    );
    tempUserIds.push(adminRow.rows[0].id);

    const staffRow = await pool.query(
      `INSERT INTO users (username, full_name, role, password_hash)
       VALUES ($1, 'Smoke Staff', 'staff', $2) RETURNING id`,
      [staffUsername, hashPassword(staffPassword)],
    );
    tempUserIds.push(staffRow.rows[0].id);
  } finally {
    await pool.end();
  }

  const anon = new CookieSession();
  const health = await anon.request('GET', '/api/health');
  assert.equal(health.body.data.status, 'ok');
  pass('health check');

  await anon.request('GET', '/api/products', null, 401);
  pass('unauthenticated API blocked with 401');

  const admin = new CookieSession();
  const adminLogin = await admin.request('POST', '/api/auth/login', {
    username: adminUsername,
    password: adminPassword,
  });
  admin.csrfToken = adminLogin.body.data.csrfToken;
  assert.equal(adminLogin.body.data.user.role, 'admin');

  const categories = await admin.request('GET', '/api/categories');
  let categoryId;
  if (categories.body.data.length > 0) {
    categoryId = categories.body.data[0].id;
  } else {
    const category = await admin.request(
      'POST',
      '/api/categories',
      { name: `Smoke Category ${Date.now()}` },
      201,
    );
    categoryId = category.body.data.id;
    createdCategoryId = categoryId;
  }
  pass('category list/create');

  const sku = `SMOKE-${Date.now().toString(36).toUpperCase()}-${Math.random()
    .toString(36)
    .slice(2, 6)
    .toUpperCase()}`;

  const created = await admin.request(
    'POST',
    '/api/products',
    {
      sku,
      name: `Smoke Product ${sku}`,
      categoryId,
      description: 'Created by scripts/smoke-test.mjs',
      unitPrice: 1234.56,
      reorderLevel: 2,
    },
    201,
  );
  createdProductId = created.body.data.id;
  assert.equal(created.body.data.quantity, 0);
  assert.equal(created.body.data.sku, sku);
  pass('product create with quantity 0 (admin)');

  const staff = new CookieSession();
  const staffLogin = await staff.request('POST', '/api/auth/login', {
    username: staffUsername,
    password: staffPassword,
  });
  staff.csrfToken = staffLogin.body.data.csrfToken;
  assert.equal(staffLogin.body.data.user.role, 'staff');

  await staff.request(
    'POST',
    '/api/products',
    { sku: `${sku}-NOPE`, name: 'Blocked', categoryId, unitPrice: 100 },
    403,
  );
  await staff.request('GET', '/api/dashboard/monthly-stats', null, 403);
  pass('staff blocked from product creation and admin monthly stats');

  const stockIn = await staff.request(
    'POST',
    '/api/inventory/transactions',
    {
      productId: createdProductId,
      type: 'IN',
      quantity: 10,
      note: 'Smoke IN (staff)',
    },
    201,
  );
  assert.equal(stockIn.body.data.product.quantity, 10);
  pass('stock IN (staff)');

  const stockOut = await staff.request(
    'POST',
    '/api/inventory/transactions',
    {
      productId: createdProductId,
      type: 'OUT',
      quantity: 4,
      note: 'Smoke OUT (staff)',
    },
    201,
  );
  assert.equal(stockOut.body.data.product.quantity, 6);
  pass('stock OUT (staff)');

  const search = await staff.request(
    'GET',
    `/api/products?q=${encodeURIComponent(sku)}`,
  );
  assert.equal(search.body.data.length, 1);
  assert.equal(search.body.data[0].quantity, 6);
  pass('product search');

  const oversell = await staff.request(
    'POST',
    '/api/inventory/transactions',
    { productId: createdProductId, type: 'OUT', quantity: 99 },
    409,
  );
  assert.equal(oversell.body.error.code, 'INSUFFICIENT_STOCK');
  pass('insufficient stock rejected');

  const summary = await admin.request('GET', '/api/dashboard/summary');
  assert.ok(summary.body.data.totalActiveProducts >= 1);
  const monthly = await admin.request(
    'GET',
    '/api/dashboard/monthly-stats?months=6',
  );
  assert.equal(monthly.body.data.items.length, 6);
  pass('dashboard summary & admin monthly stats');

  await admin.request('DELETE', `/api/products/${createdProductId}`, null, 200);
  await admin.request('GET', `/api/products/${createdProductId}`, null, 404);
  pass('soft delete and hidden from detail (admin)');

  const history = await staff.request(
    'GET',
    `/api/inventory/transactions?productId=${createdProductId}`,
  );
  assert.equal(history.body.data.length, 2);
  pass('history preserved after soft delete');

  console.log(`Smoke test passed against ${baseUrl}`);
}

try {
  await main();
} finally {
  await cleanup();
}
