import {
  createHash,
  createHmac,
  randomBytes,
  scryptSync,
  timingSafeEqual,
} from 'node:crypto';

export const ADMIN_SESSION_COOKIE = 'inv_admin_session';
export const USER_SESSION_COOKIE = 'inv_session';

const SCRYPT_PARAMS = { N: 16384, r: 8, p: 1, keylen: 64 };
const SESSION_SUBJECT = 'image-admin';
const USER_SESSION_SUBJECT = 'inventory-user';

export function isLoopbackIp(ip) {
  return ['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(ip);
}

export function secureStringEquals(provided, expected) {
  if (typeof provided !== 'string' || typeof expected !== 'string') {
    return false;
  }
  const providedHash = createHash('sha256').update(provided).digest();
  const expectedHash = createHash('sha256').update(expected).digest();
  return timingSafeEqual(providedHash, expectedHash);
}

export function hashAdminPassword(password) {
  if (typeof password !== 'string' || password.length === 0) {
    throw new Error('Password must be a non-empty string.');
  }
  const salt = randomBytes(16).toString('hex');
  const derived = scryptSync(password, salt, SCRYPT_PARAMS.keylen, {
    N: SCRYPT_PARAMS.N,
    r: SCRYPT_PARAMS.r,
    p: SCRYPT_PARAMS.p,
  }).toString('hex');
  return `scrypt$${salt}$${derived}`;
}

export function verifyAdminPassword(password, storedHash) {
  if (
    typeof password !== 'string' ||
    password.length === 0 ||
    typeof storedHash !== 'string'
  ) {
    return false;
  }

  const parts = storedHash.trim().split('$');
  if (parts.length !== 3 || parts[0] !== 'scrypt') {
    return false;
  }

  const [, saltHex, hashHex] = parts;
  if (
    !/^[0-9a-f]+$/i.test(saltHex) ||
    !/^[0-9a-f]+$/i.test(hashHex) ||
    hashHex.length % 2 !== 0
  ) {
    return false;
  }

  const expected = Buffer.from(hashHex, 'hex');
  if (expected.length === 0) return false;

  try {
    const derived = scryptSync(password, saltHex, expected.length, {
      N: SCRYPT_PARAMS.N,
      r: SCRYPT_PARAMS.r,
      p: SCRYPT_PARAMS.p,
    });
    return (
      derived.length === expected.length && timingSafeEqual(derived, expected)
    );
  } catch {
    return false;
  }
}

export function createSessionToken({
  secret,
  ttlMinutes = 120,
  now = Date.now(),
}) {
  if (typeof secret !== 'string' || secret.length < 16) {
    throw new Error('IMAGE_SESSION_SECRET must be at least 16 characters.');
  }
  const csrf = randomBytes(24).toString('hex');
  const exp = now + ttlMinutes * 60_000;
  const payload = {
    sub: SESSION_SUBJECT,
    iat: now,
    exp,
    csrf,
  };
  const payloadB64 = Buffer.from(JSON.stringify(payload), 'utf8').toString(
    'base64url',
  );
  const sigB64 = createHmac('sha256', secret)
    .update(payloadB64)
    .digest('base64url');

  return {
    token: `${payloadB64}.${sigB64}`,
    csrfToken: csrf,
    expiresAt: new Date(exp).toISOString(),
    maxAgeSeconds: ttlMinutes * 60,
  };
}

export function verifySessionToken(token, secret, now = Date.now()) {
  if (
    typeof token !== 'string' ||
    typeof secret !== 'string' ||
    secret.length < 16
  ) {
    return null;
  }

  const dotIndex = token.indexOf('.');
  if (dotIndex <= 0 || dotIndex !== token.lastIndexOf('.')) {
    return null;
  }

  const payloadB64 = token.slice(0, dotIndex);
  const sigB64 = token.slice(dotIndex + 1);
  if (!payloadB64 || !sigB64) return null;

  const expectedSigB64 = createHmac('sha256', secret)
    .update(payloadB64)
    .digest('base64url');
  const sigBuf = Buffer.from(sigB64, 'utf8');
  const expectedBuf = Buffer.from(expectedSigB64, 'utf8');
  if (
    sigBuf.length !== expectedBuf.length ||
    !timingSafeEqual(sigBuf, expectedBuf)
  ) {
    return null;
  }

  let payload;
  try {
    payload = JSON.parse(
      Buffer.from(payloadB64, 'base64url').toString('utf8'),
    );
  } catch {
    return null;
  }

  if (
    !payload ||
    payload.sub !== SESSION_SUBJECT ||
    typeof payload.exp !== 'number' ||
    !Number.isFinite(payload.exp) ||
    payload.exp <= now ||
    typeof payload.csrf !== 'string' ||
    payload.csrf.length < 32
  ) {
    return null;
  }

  return {
    exp: payload.exp,
    csrf: payload.csrf,
  };
}

export function parseCookies(cookieHeader) {
  const cookies = Object.create(null);
  if (typeof cookieHeader !== 'string' || cookieHeader.trim() === '') {
    return cookies;
  }
  for (const part of cookieHeader.split(';')) {
    const eqIndex = part.indexOf('=');
    if (eqIndex <= 0) continue;
    const name = part.slice(0, eqIndex).trim();
    const rawValue = part.slice(eqIndex + 1).trim();
    if (!name) continue;
    try {
      cookies[name] = decodeURIComponent(rawValue);
    } catch {
      cookies[name] = rawValue;
    }
  }
  return cookies;
}

export function readAdminSession(req, secret) {
  const cookieHeader = req.get?.('cookie') ?? req.headers?.cookie;
  const cookies = parseCookies(cookieHeader);
  const token = cookies[ADMIN_SESSION_COOKIE];
  if (!token) return null;
  return verifySessionToken(token, secret);
}

export function isHttpsRequest(req) {
  return Boolean(
    req.secure || req.get?.('x-forwarded-proto') === 'https',
  );
}

export function buildSessionCookieHeader(req, token, maxAgeSeconds) {
  const parts = [
    `${ADMIN_SESSION_COOKIE}=${encodeURIComponent(token)}`,
    'HttpOnly',
    'Path=/api',
    'SameSite=Strict',
    `Max-Age=${maxAgeSeconds}`,
  ];
  if (isHttpsRequest(req)) {
    parts.push('Secure');
  }
  return parts.join('; ');
}

export const hashPassword = hashAdminPassword;
export const verifyPassword = verifyAdminPassword;

export function createUserSessionToken({
  user,
  secret,
  ttlMinutes = 480,
  now = Date.now(),
}) {
  if (typeof secret !== 'string' || secret.length < 16) {
    throw new Error('AUTH_SESSION_SECRET must be at least 16 characters.');
  }
  const csrf = randomBytes(24).toString('hex');
  const exp = now + ttlMinutes * 60_000;
  const payload = {
    sub: USER_SESSION_SUBJECT,
    uid: Number(user.id),
    role: user.role,
    iat: now,
    exp,
    csrf,
  };
  const payloadB64 = Buffer.from(JSON.stringify(payload), 'utf8').toString(
    'base64url',
  );
  const sigB64 = createHmac('sha256', secret)
    .update(payloadB64)
    .digest('base64url');

  return {
    token: `${payloadB64}.${sigB64}`,
    csrfToken: csrf,
    expiresAt: new Date(exp).toISOString(),
    maxAgeSeconds: ttlMinutes * 60,
  };
}

export function verifyUserSessionToken(token, secret, now = Date.now()) {
  if (
    typeof token !== 'string' ||
    typeof secret !== 'string' ||
    secret.length < 16
  ) {
    return null;
  }

  const dotIndex = token.indexOf('.');
  if (dotIndex <= 0 || dotIndex !== token.lastIndexOf('.')) {
    return null;
  }

  const payloadB64 = token.slice(0, dotIndex);
  const sigB64 = token.slice(dotIndex + 1);
  if (!payloadB64 || !sigB64) return null;

  const expectedSigB64 = createHmac('sha256', secret)
    .update(payloadB64)
    .digest('base64url');
  const sigBuf = Buffer.from(sigB64, 'utf8');
  const expectedBuf = Buffer.from(expectedSigB64, 'utf8');
  if (
    sigBuf.length !== expectedBuf.length ||
    !timingSafeEqual(sigBuf, expectedBuf)
  ) {
    return null;
  }

  let payload;
  try {
    payload = JSON.parse(
      Buffer.from(payloadB64, 'base64url').toString('utf8'),
    );
  } catch {
    return null;
  }

  if (
    !payload ||
    payload.sub !== USER_SESSION_SUBJECT ||
    !Number.isInteger(payload.uid) ||
    payload.uid <= 0 ||
    !['admin', 'staff'].includes(payload.role) ||
    typeof payload.exp !== 'number' ||
    !Number.isFinite(payload.exp) ||
    payload.exp <= now ||
    typeof payload.csrf !== 'string' ||
    payload.csrf.length < 32
  ) {
    return null;
  }

  return {
    userId: payload.uid,
    role: payload.role,
    exp: payload.exp,
    csrf: payload.csrf,
  };
}

export function readUserSession(req, secret) {
  const cookieHeader = req.get?.('cookie') ?? req.headers?.cookie;
  const cookies = parseCookies(cookieHeader);
  const token = cookies[USER_SESSION_COOKIE];
  if (!token) return null;
  return verifyUserSessionToken(token, secret);
}

export function buildUserSessionCookieHeader(req, token, maxAgeSeconds) {
  const parts = [
    `${USER_SESSION_COOKIE}=${encodeURIComponent(token)}`,
    'HttpOnly',
    'Path=/api',
    'SameSite=Strict',
    `Max-Age=${maxAgeSeconds}`,
  ];
  if (isHttpsRequest(req)) {
    parts.push('Secure');
  }
  return parts.join('; ');
}

export function buildClearUserSessionCookieHeader(req) {
  const parts = [
    `${USER_SESSION_COOKIE}=`,
    'HttpOnly',
    'Path=/api',
    'SameSite=Strict',
    'Max-Age=0',
  ];
  if (isHttpsRequest(req)) {
    parts.push('Secure');
  }
  return parts.join('; ');
}

export function buildClearSessionCookieHeader(req) {
  const parts = [
    `${ADMIN_SESSION_COOKIE}=`,
    'HttpOnly',
    'Path=/api',
    'SameSite=Strict',
    'Max-Age=0',
  ];
  if (isHttpsRequest(req)) {
    parts.push('Secure');
  }
  return parts.join('; ');
}
