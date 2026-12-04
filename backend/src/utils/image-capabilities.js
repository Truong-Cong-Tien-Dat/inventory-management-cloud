import { isLoopbackIp } from './admin-session.js';

export function resolveImageCapabilities(req) {
  const config = req.app.locals.imageConfig;
  const cloudinary = req.app.locals.cloudinary;
  const authConfig = req.app.locals.authConfig;
  const storageReady =
    config.storage === 'database' || Boolean(cloudinary);
  const available = Boolean(config.enabled && storageReady);

  if (authConfig && authConfig.requireAuth !== false) {
    const user = req.user ?? null;
    const authenticated = Boolean(user);
    const isAdmin = user?.role === 'admin';
    return {
      enabled: available && isAdmin,
      available,
      authRequired: available,
      authenticated,
      storage: config.storage,
    };
  }

  const localRequest = isLoopbackIp(req.ip);
  const keylessLocalAllowed =
    !config.isProduction && !config.adminKey && localRequest;

  return {
    enabled: available && keylessLocalAllowed,
    available,
    authRequired: available && !keylessLocalAllowed,
    authenticated: false,
    storage: config.storage,
  };
}
