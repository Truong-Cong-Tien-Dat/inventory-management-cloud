import { Router } from 'express';
import { z } from 'zod';
import { getMe, login, logout } from '../controllers/auth.controller.js';
import { asyncHandler } from '../middleware/async-handler.js';
import { validate } from '../middleware/validate.js';

const loginSchema = z.object({
  username: z.string().trim().min(1, 'Username is required').max(60),
  password: z.string().min(1, 'Password is required').max(256),
});

const router = Router();

router.post('/auth/login', validate(loginSchema), asyncHandler(login));
router.get('/auth/me', asyncHandler(getMe));
router.post('/auth/logout', asyncHandler(logout));

export default router;
