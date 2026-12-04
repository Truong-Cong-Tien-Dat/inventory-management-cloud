import {
  getDashboardSummary,
  getMonthlyStats as fetchMonthlyStats,
} from '../services/dashboard.service.js';

export async function getSummary(req, res) {
  const data = await getDashboardSummary(req.app.locals.pool);
  res.json({ data });
}

export async function getMonthlyStats(req, res) {
  const months = req.validatedQuery?.months ?? 6;
  const data = await fetchMonthlyStats(req.app.locals.pool, months);
  res.json({ data });
}
