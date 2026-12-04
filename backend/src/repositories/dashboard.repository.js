export async function getDashboardCounts(db) {
  const { rows } = await db.query(`
    SELECT
      (COUNT(*) FILTER (WHERE is_active))::int AS total_active_products,
      (COALESCE(SUM(quantity) FILTER (WHERE is_active), 0))::int AS total_units_in_stock,
      (COUNT(*) FILTER (
        WHERE is_active AND quantity > 0 AND quantity <= reorder_level
      ))::int AS low_stock_products,
      (COUNT(*) FILTER (
        WHERE is_active AND quantity = 0
      ))::int AS out_of_stock_products,
      COALESCE(SUM(quantity * unit_price) FILTER (WHERE is_active), 0) AS inventory_value
    FROM products
  `);
  return rows[0];
}

export async function getMonthlyInventoryStats(db, months = 6) {
  const { rows } = await db.query(
    `WITH month_series AS (
       SELECT date_trunc('month', NOW()) - (interval '1 month' * gs) AS month_start
       FROM generate_series(0, $1::int - 1) AS gs
     ),
     monthly_agg AS (
       SELECT
         date_trunc('month', t.created_at) AS month_start,
         COUNT(*) FILTER (WHERE t.type = 'IN')::int AS in_orders,
         COUNT(*) FILTER (WHERE t.type = 'OUT')::int AS out_orders,
         COALESCE(SUM(t.quantity) FILTER (WHERE t.type = 'IN'), 0)::int AS in_units,
         COALESCE(SUM(t.quantity) FILTER (WHERE t.type = 'OUT'), 0)::int AS out_units,
         COALESCE(SUM(t.quantity * p.unit_price) FILTER (WHERE t.type = 'IN'), 0) AS in_value,
         COALESCE(SUM(t.quantity * p.unit_price) FILTER (WHERE t.type = 'OUT'), 0) AS out_value
       FROM inventory_transactions t
       JOIN products p ON p.id = t.product_id
       WHERE t.created_at >= date_trunc('month', NOW()) - (interval '1 month' * ($1::int - 1))
       GROUP BY 1
     )
     SELECT
       to_char(ms.month_start, 'YYYY-MM') AS month,
       COALESCE(ma.in_orders, 0)::int AS in_orders,
       COALESCE(ma.out_orders, 0)::int AS out_orders,
       COALESCE(ma.in_units, 0)::int AS in_units,
       COALESCE(ma.out_units, 0)::int AS out_units,
       COALESCE(ma.in_value, 0) AS in_value,
       COALESCE(ma.out_value, 0) AS out_value
     FROM month_series ms
     LEFT JOIN monthly_agg ma ON ma.month_start = ms.month_start
     ORDER BY ms.month_start ASC`,
    [months],
  );
  return rows;
}
