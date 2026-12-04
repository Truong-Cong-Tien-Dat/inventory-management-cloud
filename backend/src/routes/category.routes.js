import { Router } from 'express';
import {
  createCategory,
  listCategories,
} from '../controllers/category.controller.js';
import { asyncHandler } from '../middleware/async-handler.js';
import { validate } from '../middleware/validate.js';
import { createCategorySchema } from '../validators/category.schema.js';

const router = Router();

const requireAuth = (req, res, next) =>
  req.app.locals.auth.requireAuth(req, res, next);
const requireAdmin = (req, res, next) =>
  req.app.locals.auth.requireRole('admin')(req, res, next);
const requireAnyRole = (req, res, next) =>
  req.app.locals.auth.requireRole('admin', 'staff')(req, res, next);

router.get('/categories', requireAuth, requireAnyRole, asyncHandler(listCategories));
router.post(
  '/categories',
  requireAuth,
  requireAdmin,
  validate(createCategorySchema),
  asyncHandler(createCategory),
);

export default router;
