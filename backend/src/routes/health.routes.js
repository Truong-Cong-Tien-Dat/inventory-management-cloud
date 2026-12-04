import { Router } from 'express';
import { getCapabilities, getHealth } from '../controllers/health.controller.js';
import { asyncHandler } from '../middleware/async-handler.js';

const router = Router();

router.get('/health', asyncHandler(getHealth));
router.get('/capabilities', asyncHandler(getCapabilities));

export default router;
