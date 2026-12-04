import {
  getDashboardCounts,
  getMonthlyInventoryStats,
} from '../repositories/dashboard.repository.js';
import { listTransactions } from '../repositories/inventory.repository.js';
import { toTransaction } from '../utils/serializers.js';

function toMoney(value) {
  return Number(Number(value ?? 0).toFixed(2));
}

export async function getDashboardSummary(db) {
  const counts = await getDashboardCounts(db);
  const recent = await listTransactions(db, {
    page: 1,
    limit: 10,
    offset: 0,
  });

  return {
    totalActiveProducts: counts.total_active_products,
    totalUnitsInStock: counts.total_units_in_stock,
    lowStockProducts: counts.low_stock_products,
    outOfStockProducts: counts.out_of_stock_products,
    inventoryValue: toMoney(counts.inventory_value),
    recentTransactions: recent.rows.map(toTransaction),
  };
}

export async function getMonthlyStats(db, months = 6) {
  const rows = await getMonthlyInventoryStats(db, months);
  return {
    months,
    items: rows.map((row) => ({
      month: row.month,
      inOrders: Number(row.in_orders),
      outOrders: Number(row.out_orders),
      inUnits: Number(row.in_units),
      outUnits: Number(row.out_units),
      inValue: toMoney(row.in_value),
      outValue: toMoney(row.out_value),
    })),
  };
}
