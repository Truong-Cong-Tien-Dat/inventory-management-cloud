import fs from 'node:fs';
import path from 'node:path';

import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import compression from 'compression';
import morgan from 'morgan';
import { buildCorsOptions } from './config/cors.js';
import { loadAuthConfig } from './config/auth.js';
import { env } from './config/env.js';
import { loadImageConfig } from './config/image.js';
import { createCloudinaryClient } from './config/cloudinary.js';
import { createAuthMiddleware } from './middleware/auth.js';
import { createImageMutationGuard } from './middleware/image-guard.js';
import { createImageUploadMiddleware } from './middleware/image-upload.js';
import { errorHandler } from './middleware/error-handler.js';
import { notFound } from './middleware/not-found.js';
import { createIpRateLimiter } from './utils/rate-limiter.js';
import apiRouter from './routes/index.js';

function buildCspDirectives() {
  // Flutter Web (CanvasKit renderer) needs exactly three external origins:
  // - www.gstatic.com  : canvaskit.js / canvaskit.wasm (script + fetch)
  // - fonts.gstatic.com: Google Fonts binary fetches (font + connect)
  // WebAssembly compilation requires 'wasm-unsafe-eval' — the narrowest
  // script-src token that permits wasm compilation without enabling eval().
  // Everything else stays same-origin locked (API, images, frames).
  return {
    defaultSrc: ["'self'"],
    scriptSrc: [
      "'self'",
      "'unsafe-inline'",
      "'wasm-unsafe-eval'",
      'https://www.gstatic.com',
    ],
    styleSrc: ["'self'", "'unsafe-inline'"],
    imgSrc: ["'self'", 'data:', 'blob:', 'https://res.cloudinary.com'],
    fontSrc: ["'self'", 'data:', 'https://fonts.gstatic.com'],
    connectSrc: [
      "'self'",
      'blob:',
      'https://www.gstatic.com',
      'https://fonts.gstatic.com',
      'https://res.cloudinary.com',
    ],
    workerSrc: ["'self'", 'blob:'],
    objectSrc: ["'none'"],
    baseUri: ["'self'"],
    frameAncestors: ["'none'"],
    formAction: ["'self'"],
  };
}

export function createApp({ pool, imageOptions = {}, authOptions = {} }) {
  if (!pool) {
    throw new Error('createApp requires a PostgreSQL pool');
  }

  const app = express();
  app.locals.pool = pool;

  const authConfig = loadAuthConfig(authOptions);
  app.locals.authConfig = authConfig;
  app.locals.auth = createAuthMiddleware({ pool, authConfig });
  app.locals.userLoginRateLimiter = createIpRateLimiter(
    authConfig.loginRateLimitPerMinute ?? 10,
  );

  // Phase 7: image management. Defaults come from environment variables
  // (IMAGE_UPLOAD_ENABLED defaults to false — mutations disabled everywhere
  // until an administrator opts in). imageOptions.config and imageOptions
  // .cloudinary exist so tests can inject overrides and a mocked SDK client.
  const imageConfig = loadImageConfig(imageOptions.config);
  const cloudinary =
    imageOptions.cloudinary ?? createCloudinaryClient(imageConfig);
  if (imageConfig.enabled && imageConfig.storage === 'cloudinary' && !cloudinary) {
    console.warn(
      '[image] IMAGE_UPLOAD_ENABLED=true but Cloudinary is not configured;' +
        ' image mutations will fail until CLOUDINARY_* variables are set.',
    );
  }
  app.locals.imageConfig = imageConfig;
  app.locals.cloudinary = cloudinary;
  app.locals.imageMutationGuard = createImageMutationGuard(
    imageConfig,
    authConfig,
  );
  app.locals.imageUploadMiddleware = createImageUploadMiddleware(imageConfig);

  app.disable('x-powered-by');
  app.set('trust proxy', env.trustProxy);

  app.use(
    helmet({
      contentSecurityPolicy: {
        directives: buildCspDirectives(),
      },
      crossOriginEmbedderPolicy: false,
    }),
  );
  app.use(cors(buildCorsOptions(env)));
  app.use(compression());
  app.use(express.json({ limit: env.jsonBodyLimit }));

  if (env.requestLogging) {
    app.use(morgan(env.isProduction ? 'combined' : 'dev'));
  }

  app.use('/api', apiRouter);

  // Optional single-service deployment (Render): serve the prebuilt Flutter
  // Web bundle from STATIC_DIR and fall back to index.html for client-side
  // routes. API routes above keep priority; unset STATIC_DIR disables this.
  if (env.staticDir) {
    const indexFile = path.join(env.staticDir, 'index.html');
    if (!fs.existsSync(indexFile)) {
      throw new Error(
        `STATIC_DIR is configured but ${indexFile} does not exist. ` +
          'Build the frontend first (flutter build web --release).',
      );
    }

    const isImmutableAsset = (relativePath) =>
      relativePath.startsWith('canvaskit/');

    app.use(
      express.static(env.staticDir, {
        index: false,
        setHeaders(res, filePath) {
          const relativePath = path.relative(env.staticDir, filePath);
          // Stable filenames change on every build: revalidate via ETag.
          res.setHeader('Cache-Control', 'no-cache');
          if (isImmutableAsset(relativePath)) {
            res.setHeader(
              'Cache-Control',
              'public, max-age=604800, immutable',
            );
          }
        },
      }),
    );

    // SPA fallback: any non-API GET/HEAD serves the Flutter shell so deep
    // links such as /products/12 and /inventory survive a hard refresh.
    app.use((req, res, next) => {
      if (req.method !== 'GET' && req.method !== 'HEAD') return next();
      if (req.path.startsWith('/api')) return next();
      res.sendFile(
        indexFile,
        { headers: { 'Cache-Control': 'no-cache' } },
        (error) => (error ? next(error) : undefined),
      );
    });
  }

  app.use(notFound);
  app.use(errorHandler);

  return app;
}
