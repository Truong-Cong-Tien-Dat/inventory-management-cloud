import './load-env.js';

const DEFAULT_MAX_BYTES = 5 * 1024 * 1024; // 5 MB

function parsePositiveInt(value, fallback) {
  if (value === undefined || value === '') return fallback;
  const parsed = Number.parseInt(value, 10);
  if (!Number.isInteger(parsed) || parsed < 1) {
    throw new Error(`Expected a positive integer, received: ${value}`);
  }
  return parsed;
}

// Image feature configuration. The kill switch (IMAGE_UPLOAD_ENABLED) defaults
// to false everywhere, so a deployment without explicit opt-in can never accept
// image mutations. Overrides exist so tests can inject deterministic settings
// without mutating process.env.
export function loadImageConfig(overrides = {}) {
  const nodeEnv = process.env.NODE_ENV || 'development';
  const config = {
    // Disabled by default (also on Render) until an administrator opts in.
    enabled: process.env.IMAGE_UPLOAD_ENABLED === 'true',
    // Server-side only. Never sent to the frontend, never logged.
    adminKey: process.env.IMAGE_ADMIN_KEY || '',
    adminPasswordHash: process.env.IMAGE_ADMIN_PASSWORD_HASH || '',
    sessionSecret: process.env.IMAGE_SESSION_SECRET || '',
    sessionTtlMinutes: parsePositiveInt(
      process.env.IMAGE_SESSION_TTL_MINUTES,
      120,
    ),
    loginRateLimitPerMinute: parsePositiveInt(
      process.env.IMAGE_LOGIN_RATE_LIMIT_PER_MINUTE,
      5,
    ),
    maxBytes: parsePositiveInt(process.env.IMAGE_MAX_BYTES, DEFAULT_MAX_BYTES),
    maxPixels: parsePositiveInt(process.env.IMAGE_MAX_PIXELS, 4000),
    rateLimitPerMinute: parsePositiveInt(
      process.env.IMAGE_RATE_LIMIT_PER_MINUTE,
      10,
    ),
    cloudinaryFolder: process.env.IMAGE_CLOUDINARY_FOLDER || 'inventory/products',
    storage: process.env.IMAGE_STORAGE === 'cloudinary' ? 'cloudinary' : 'database',
    cloudName: process.env.CLOUDINARY_CLOUD_NAME || '',
    apiKey: process.env.CLOUDINARY_API_KEY || '',
    apiSecret: process.env.CLOUDINARY_API_SECRET || '',
    isProduction: nodeEnv === 'production',
  };

  const merged = { ...config, ...overrides };
  return Object.freeze(merged);
}

export function isCloudinaryConfigured(config) {
  return Boolean(config.cloudName && config.apiKey && config.apiSecret);
}

export function isAdminSessionConfigured(config) {
  return Boolean(
    config.adminPasswordHash &&
      config.sessionSecret &&
      config.sessionSecret.length >= 16,
  );
}
