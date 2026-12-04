import { Router } from 'express';
import {
  createProduct,
  deleteProduct,
  getProduct,
  listProducts,
  updateProduct,
} from '../controllers/product.controller.js';
import { getDatabaseImage, removeImage, uploadImage } from '../controllers/image.controller.js';
import { asyncHandler } from '../middleware/async-handler.js';
import { rejectProductStockFields } from '../middleware/reject-stock-fields.js';
import { validate } from '../middleware/validate.js';
import { idParamSchema } from '../validators/common.schema.js';
import {
  productCreateSchema,
  productListQuerySchema,
  productUpdateSchema,
} from '../validators/product.schema.js';

const router = Router();

const requireAuth = (req, res, next) =>
  req.app.locals.auth.requireAuth(req, res, next);
const requireAdmin = (req, res, next) =>
  req.app.locals.auth.requireRole('admin')(req, res, next);
const requireAnyRole = (req, res, next) =>
  req.app.locals.auth.requireRole('admin', 'staff')(req, res, next);

// Image mutation endpoints allow script access via X-Admin-Key (when configured)
// OR authenticated admin session cookies; kill switch is checked in imageGuard.
const requireImageSessionOrAdminKey = (req, res, next) => {
  const { imageConfig, auth } = req.app.locals;
  if (!imageConfig.enabled) {
    return req.app.locals.imageMutationGuard(req, res, next);
  }
  if (imageConfig.adminKey && req.get('X-Admin-Key')) {
    return next();
  }
  return auth.requireAuth(req, res, (error) => {
    if (error) return next(error);
    return auth.requireRole('admin')(req, res, next);
  });
};

const imageGuard = (req, res, next) =>
  req.app.locals.imageMutationGuard(req, res, next);
const imageUpload = (req, res, next) =>
  req.app.locals.imageUploadMiddleware(req, res, next);

router.get(
  '/products',
  requireAuth,
  requireAnyRole,
  validate(productListQuerySchema, 'query'),
  asyncHandler(listProducts),
);

router.get(
  '/products/:id',
  requireAuth,
  requireAnyRole,
  validate(idParamSchema, 'params'),
  asyncHandler(getProduct),
);

router.get(
  '/products/:id/image/file',
  requireAuth,
  requireAnyRole,
  validate(idParamSchema, 'params'),
  asyncHandler(getDatabaseImage),
);

router.get(
  '/products/:id/image',
  requireAuth,
  requireAnyRole,
  validate(idParamSchema, 'params'),
  asyncHandler(getDatabaseImage),
);

router.post(
  '/products',
  requireAuth,
  requireAdmin,
  rejectProductStockFields,
  validate(productCreateSchema),
  asyncHandler(createProduct),
);

router.put(
  '/products/:id',
  requireAuth,
  requireAdmin,
  validate(idParamSchema, 'params'),
  rejectProductStockFields,
  validate(productUpdateSchema),
  asyncHandler(updateProduct),
);

router.delete(
  '/products/:id',
  requireAuth,
  requireAdmin,
  validate(idParamSchema, 'params'),
  asyncHandler(deleteProduct),
);

router.put(
  '/products/:id/image',
  validate(idParamSchema, 'params'),
  requireImageSessionOrAdminKey,
  imageGuard,
  imageUpload,
  asyncHandler(uploadImage),
);

router.delete(
  '/products/:id/image',
  validate(idParamSchema, 'params'),
  requireImageSessionOrAdminKey,
  imageGuard,
  asyncHandler(removeImage),
);

export default router;
