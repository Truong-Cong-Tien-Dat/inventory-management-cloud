import { Router } from 'express';
import { z } from 'zod';
import {
  getMonthlyStats,
  getSummary,
} from '../controllers/dashboard.controller.js';
import { asyncHandler } from '../middleware/async-handler.js';
import { validate } from '../middleware/validate.js';

const monthlyStatsQuerySchema = z
  .object({
    months: z.coerce.number().int().min(1).max(12).default(6),
  })
  .strict();

const router = Router();

const requireAuth = (req, res, next) => req.app.locals.auth.requireAuth(req, res, next);
const requireAdmin = (req, res, next) =>
  req.app.locals.auth.requireRole('admin')(req, res, next);
const requireAnyRole = (req, res, next) =>
  req.app.locals.auth.requireRole('admin', 'staff')(req, res, next);

router.get(
  '/dashboard/summary',
  requireAuth,
  requireAnyRole,
  asyncHandler(getSummary),
);

router.get(
  '/dashboard/monthly-stats',
  requireAuth,
  requireAdmin,
  validate(monthlyStatsQuerySchema, 'query'),
  asyncHandler(getMonthlyStats),
);

export default router;
