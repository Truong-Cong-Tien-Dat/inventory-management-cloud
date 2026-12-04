import { isAuthConfigured } from '../config/auth.js';
import { findActiveUserById } from '../repositories/user.repository.js';
import {
  readUserSession,
  secureStringEquals,
} from '../utils/admin-session.js';
import {
  authRequired,
  csrfInvalid,
  forbidden,
} from '../utils/errors.js';

const SAFE_METHODS = new Set(['GET', 'HEAD', 'OPTIONS']);

export function createAuthMiddleware({ pool, authConfig }) {
  async function resolveRequestUser(req) {
    if (req._userResolved) {
      return req.user ?? null;
    }
    req._userResolved = true;

    if (!isAuthConfigured(authConfig)) {
      req.user = null;
      return null;
    }

    const session = readUserSession(req, authConfig.sessionSecret);
    if (!session) {
      req.user = null;
      return null;
    }

    const dbUser = await findActiveUserById(pool, session.userId);
    if (!dbUser) {
      req.user = null;
      return null;
    }

    req.user = {
      id: Number(dbUser.id),
      username: dbUser.username,
      fullName: dbUser.full_name,
      role: dbUser.role,
      csrf: session.csrf,
      exp: session.exp,
    };
    return req.user;
  }

  async function requireAuth(req, res, next) {
    if (authConfig.requireAuth === false) {
      return next();
    }

    try {
      const user = await resolveRequestUser(req);
      if (!user) {
        return next(authRequired());
      }

      if (!SAFE_METHODS.has(req.method)) {
        const providedCsrf = req.get?.('X-CSRF-Token') ?? '';
        if (!providedCsrf || !secureStringEquals(providedCsrf, user.csrf)) {
          return next(csrfInvalid());
        }
      }

      return next();
    } catch (error) {
      return next(error);
    }
  }

  function requireRole(...allowedRoles) {
    return function roleGuard(req, res, next) {
      if (authConfig.requireAuth === false) {
        return next();
      }
      if (!req.user) {
        return next(authRequired());
      }
      if (!allowedRoles.includes(req.user.role)) {
        return next(forbidden());
      }
      return next();
    };
  }

  return {
    resolveRequestUser,
    requireAuth,
    requireRole,
  };
}
