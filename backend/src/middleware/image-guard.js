import { isLoopbackIp, secureStringEquals } from '../utils/admin-session.js';
import {
  forbidden,
  imageRateLimited,
  imageUnauthorized,
  imageUploadDisabled,
} from '../utils/errors.js';
import { createIpRateLimiter } from '../utils/rate-limiter.js';

// Mutation guard for image endpoints, evaluated in this order:
//   1. Kill switch (IMAGE_UPLOAD_ENABLED, default false) -> 503
//   2. Authorization -> 403
//      - X-Admin-Key header (timing-safe compare), if configured and provided
//      - Authenticated admin user from session middleware (requireAuth)
//      - Keyless loopback demo ONLY when auth is explicitly disabled in non-prod tests
//   3. Per-IP fixed-window rate limit -> 429
export function createImageMutationGuard(config, authConfig = null) {
  const consumeRateLimit = createIpRateLimiter(config.rateLimitPerMinute ?? 10);

  return function imageMutationGuard(req, res, next) {
    if (!config.enabled) {
      return next(imageUploadDisabled());
    }

    const providedAdminKey = req.get?.('X-Admin-Key') ?? '';
    let authorized = false;

    if (config.adminKey && providedAdminKey) {
      if (!secureStringEquals(providedAdminKey, config.adminKey)) {
        return next(imageUnauthorized());
      }
      authorized = true;
    } else if (req.user) {
      if (req.user.role !== 'admin') {
        return next(forbidden());
      }
      authorized = true;
    }

    if (!authorized) {
      const authDisabledInTest =
        !authConfig || authConfig.requireAuth === false;
      const keylessAllowed =
        authDisabledInTest &&
        !config.isProduction &&
        !config.adminKey &&
        isLoopbackIp(req.ip);
      if (!keylessAllowed) {
        return next(imageUnauthorized());
      }
    }

    const ip = req.ip || req.socket?.remoteAddress || 'unknown';
    if (!consumeRateLimit(ip)) {
      return next(imageRateLimited(config.rateLimitPerMinute ?? 10));
    }

    return next();
  };
}
