import { checkHealth } from '../services/health.service.js';
import { resolveImageCapabilities } from '../utils/image-capabilities.js';

export async function getHealth(req, res) {
  const data = await checkHealth(req.app.locals.pool);
  const { auth, authConfig } = req.app.locals;
  if (auth && authConfig?.requireAuth !== false) {
    await auth.resolveRequestUser(req).catch(() => null);
  }
  const { enabled } = resolveImageCapabilities(req);
  data.imageUpload = { enabled };
  res.json({ data });
}

export async function getCapabilities(req, res) {
  res.set('Cache-Control', 'no-store');
  const { auth, authConfig } = req.app.locals;
  let user = null;
  if (auth && authConfig?.requireAuth !== false) {
    user = await auth.resolveRequestUser(req);
  }
  const imageUpload = resolveImageCapabilities(req);
  res.json({
    data: {
      imageUpload,
      authenticated: Boolean(user),
      user: user
        ? {
            id: user.id,
            username: user.username,
            fullName: user.fullName,
            role: user.role,
          }
        : null,
    },
  });
}
