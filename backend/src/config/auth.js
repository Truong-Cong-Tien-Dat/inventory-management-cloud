import { randomBytes } from 'node:crypto';
import './load-env.js';

function parsePositiveInt(value, fallback) {
  if (value === undefined || value === '') return fallback;
  const parsed = Number.parseInt(value, 10);
  if (!Number.isInteger(parsed) || parsed < 1) {
    throw new Error(`Expected a positive integer, received: ${value}`);
  }
  return parsed;
}

const DEV_EPHEMERAL_SECRET = randomBytes(32).toString('hex');

export function loadAuthConfig(overrides = {}) {
  const nodeEnv = process.env.NODE_ENV || 'development';
  const isProduction = nodeEnv === 'production';
  const envSecret =
    process.env.AUTH_SESSION_SECRET || process.env.IMAGE_SESSION_SECRET || '';

  const sessionSecret =
    envSecret || (isProduction ? '' : DEV_EPHEMERAL_SECRET);

  return Object.freeze({
    isProduction,
    requireAuth: true,
    sessionSecret,
    sessionTtlMinutes: parsePositiveInt(
      process.env.AUTH_SESSION_TTL_MINUTES ??
        process.env.IMAGE_SESSION_TTL_MINUTES,
      480,
    ),
    loginRateLimitPerMinute: parsePositiveInt(
      process.env.AUTH_LOGIN_RATE_LIMIT_PER_MINUTE ??
        process.env.IMAGE_LOGIN_RATE_LIMIT_PER_MINUTE,
      10,
    ),
    ...overrides,
  });
}

export function isAuthConfigured(config) {
  return Boolean(config.sessionSecret && config.sessionSecret.length >= 16);
}
