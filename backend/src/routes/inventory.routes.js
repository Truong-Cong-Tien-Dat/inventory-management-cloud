import { Router } from 'express';
import {
  createTransaction,
  listTransactions,
} from '../controllers/inventory.controller.js';
import { asyncHandler } from '../middleware/async-handler.js';
import { validate } from '../middleware/validate.js';
import {
  createTransactionSchema,
  transactionListQuerySchema,
} from '../validators/inventory.schema.js';

const router = Router();

const requireAuth = (req, res, next) =>
  req.app.locals.auth.requireAuth(req, res, next);
const requireAnyRole = (req, res, next) =>
  req.app.locals.auth.requireRole('admin', 'staff')(req, res, next);

router.post(
  '/inventory/transactions',
  requireAuth,
  requireAnyRole,
  validate(createTransactionSchema),
  asyncHandler(createTransaction),
);

router.get(
  '/inventory/transactions',
  requireAuth,
  requireAnyRole,
  validate(transactionListQuerySchema, 'query'),
  asyncHandler(listTransactions),
);

export default router;
