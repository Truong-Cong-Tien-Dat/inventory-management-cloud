import { isAuthConfigured } from '../config/auth.js';
import { findUserByUsername } from '../repositories/user.repository.js';
import {
  buildClearUserSessionCookieHeader,
  buildUserSessionCookieHeader,
  createUserSessionToken,
  readUserSession,
  secureStringEquals,
  verifyPassword,
} from '../utils/admin-session.js';
import {
  adminLoginRateLimited,
  authNotConfigured,
  csrfInvalid,
  invalidCredentials,
} from '../utils/errors.js';
import { resolveImageCapabilities } from '../utils/image-capabilities.js';

function toPublicUser(user) {
  return {
    id: Number(user.id),
    username: user.username,
    fullName: user.fullName ?? user.full_name,
    role: user.role,
  };
}

export async function login(req, res) {
  res.set('Cache-Control', 'no-store');
  const { pool, authConfig, userLoginRateLimiter } = req.app.locals;
  const ip = req.ip || req.socket?.remoteAddress || 'unknown';

  if (userLoginRateLimiter && !userLoginRateLimiter(ip)) {
    throw adminLoginRateLimited(authConfig.loginRateLimitPerMinute ?? 10);
  }

  if (!isAuthConfigured(authConfig)) {
    throw authNotConfigured();
  }

  const { username, password } = req.body;
  const user = await findUserByUsername(pool, username);
  if (
    !user ||
    !user.is_active ||
    !verifyPassword(password, user.password_hash)
  ) {
    throw invalidCredentials();
  }

  const session = createUserSessionToken({
    user: toPublicUser(user),
    secret: authConfig.sessionSecret,
    ttlMinutes: authConfig.sessionTtlMinutes ?? 480,
  });

  res.set(
    'Set-Cookie',
    buildUserSessionCookieHeader(req, session.token, session.maxAgeSeconds),
  );
  res.json({
    data: {
      authenticated: true,
      user: toPublicUser(user),
      expiresAt: session.expiresAt,
      csrfToken: session.csrfToken,
    },
  });
}

export async function getMe(req, res) {
  res.set('Cache-Control', 'no-store');
  const { auth } = req.app.locals;
  const user = await auth.resolveRequestUser(req);
  const imageUpload = resolveImageCapabilities(req);

  if (!user) {
    return res.json({
      data: {
        authenticated: false,
        user: null,
        imageUpload,
      },
    });
  }

  return res.json({
    data: {
      authenticated: true,
      user: toPublicUser(user),
      expiresAt: new Date(user.exp).toISOString(),
      csrfToken: user.csrf,
      imageUpload,
    },
  });
}

export async function logout(req, res) {
  res.set('Cache-Control', 'no-store');
  const { authConfig } = req.app.locals;
  if (isAuthConfigured(authConfig)) {
    const session = readUserSession(req, authConfig.sessionSecret);
    if (session) {
      const providedCsrf = req.get?.('X-CSRF-Token') ?? '';
      if (!providedCsrf || !secureStringEquals(providedCsrf, session.csrf)) {
        throw csrfInvalid();
      }
    }
  }

  res.set('Set-Cookie', buildClearUserSessionCookieHeader(req));
  res.json({
    data: {
      authenticated: false,
      user: null,
    },
  });
}
