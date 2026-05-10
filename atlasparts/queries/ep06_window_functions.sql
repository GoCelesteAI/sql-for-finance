-- =========================================================================
-- SQL for Finance — Episode 6: Window Functions
--
-- Run with:
--   sqlite3 atlasparts.db < ep06_window_functions.sql
--
-- Build the DB first if you don't have it:
--   bash atlasparts/build-db.sh
--
-- Window functions = aggregates and rankings that DO NOT collapse rows.
-- The shape: <aggregate-or-rank>() OVER (PARTITION BY ... ORDER BY ...)
-- =========================================================================

.headers on
.mode column

-- -------------------------------------------------------------------------
-- 1) The simplest window — SUM OVER () for share-of-year
--    Empty parens = "the whole result set" — the year total is attached
--    to every monthly row, so we can compute pct_of_year inline.
-- -------------------------------------------------------------------------

WITH monthly AS (
  SELECT strftime('%Y-%m', g.posting_date) AS month,
         SUM(CAST(g.credit AS REAL))       AS revenue
  FROM   gl_journal       g
  JOIN   chart_of_accounts a USING (account_id)
  WHERE  a.account_type = 'Revenue'
  GROUP  BY month
)
SELECT month,
       ROUND(revenue, 0)                                                  AS revenue,
       ROUND(SUM(revenue) OVER (), 0)                                     AS year_total,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1)                   AS pct_of_year
FROM   monthly
ORDER  BY month;


-- -------------------------------------------------------------------------
-- 2) PARTITION BY — same SUM, different denominators per group
--    Frontier Delivery: 12.1% of Midwest. Oxford Transport: 15.9% of
--    Northeast. Same dollar value, different "share" depending on the
--    partition.
-- -------------------------------------------------------------------------

WITH per_customer AS (
  SELECT c.customer_id, c.customer_name, c.region,
         SUM(CAST(o.order_total AS REAL)) AS revenue
  FROM   customers c JOIN sales_orders o USING (customer_id)
  GROUP  BY c.customer_id, c.customer_name, c.region
)
SELECT region, customer_name,
       ROUND(revenue, 0)                                                  AS revenue,
       ROUND(SUM(revenue) OVER (PARTITION BY region), 0)                  AS region_total,
       ROUND(100.0 * revenue / SUM(revenue) OVER (PARTITION BY region), 1) AS pct_of_region
FROM   per_customer
WHERE  region IN ('Midwest', 'Northeast')
ORDER  BY region, revenue DESC;


-- -------------------------------------------------------------------------
-- 3) ORDER BY inside OVER — running total, LAG, LEAD
--    With ORDER BY in OVER, the default frame is "start through current
--    row" — so SUM() becomes a running total. LAG() looks one row back.
--    LEAD() looks one row forward.
-- -------------------------------------------------------------------------

WITH monthly AS (
  SELECT strftime('%Y-%m', g.posting_date) AS month,
         SUM(CAST(g.credit AS REAL))       AS revenue
  FROM   gl_journal       g
  JOIN   chart_of_accounts a USING (account_id)
  WHERE  a.account_type = 'Revenue'
  GROUP  BY month
)
SELECT month,
       ROUND(revenue, 0)                                              AS revenue,
       ROUND(LAG(revenue)  OVER (ORDER BY month), 0)                  AS prev_month,
       ROUND(LEAD(revenue) OVER (ORDER BY month), 0)                  AS next_month,
       ROUND(revenue - LAG(revenue) OVER (ORDER BY month), 0)         AS change_mom,
       ROUND(SUM(revenue) OVER (ORDER BY month), 0)                   AS cumulative
FROM   monthly
ORDER  BY month;


-- -------------------------------------------------------------------------
-- 4) ROW_NUMBER vs RANK vs DENSE_RANK — three ranking behaviors
--    Watch rows 9 and 10: SKU-10048 and SKU-10098 both sold 581 units.
--    ROW_NUMBER assigns them 9 and 10 (arbitrary tiebreak).
--    RANK gives both 9 and skips to 11.
--    DENSE_RANK gives both 9 and continues to 10.
-- -------------------------------------------------------------------------

WITH product_units AS (
  SELECT product_id,
         CAST(SUM(CAST(quantity AS REAL)) AS INT) AS units_sold
  FROM   sales_order_lines
  GROUP  BY product_id
)
SELECT product_id, units_sold,
       ROW_NUMBER() OVER (ORDER BY units_sold DESC) AS row_num,
       RANK()       OVER (ORDER BY units_sold DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY units_sold DESC) AS dense_rnk
FROM   product_units
ORDER  BY row_num
LIMIT  12;


-- -------------------------------------------------------------------------
-- 5) Top N per group — the canonical window-function pattern
--    ROW_NUMBER inside the partition, then filter on the rank in the outer
--    query. This is how you get "top 3 per region" in one query.
-- -------------------------------------------------------------------------

WITH per_customer AS (
  SELECT c.customer_id, c.customer_name, c.region,
         SUM(CAST(o.order_total AS REAL)) AS revenue
  FROM   customers c JOIN sales_orders o USING (customer_id)
  WHERE  c.region IN ('Midwest', 'Northeast', 'West', 'South')
  GROUP  BY c.customer_id, c.customer_name, c.region
),
ranked AS (
  SELECT region, customer_name, revenue,
         ROW_NUMBER() OVER (PARTITION BY region ORDER BY revenue DESC) AS rn
  FROM   per_customer
)
SELECT region, customer_name, ROUND(revenue, 0) AS revenue, rn
FROM   ranked
WHERE  rn <= 3
ORDER  BY region, rn;


-- -------------------------------------------------------------------------
-- 6) The centerpiece — a 12-month revenue dashboard in one query
--    Revenue, prior month, month-over-month change, running total,
--    and percent-of-year — all in one SELECT, no helper columns.
-- -------------------------------------------------------------------------

WITH monthly AS (
  SELECT strftime('%Y-%m', g.posting_date) AS month,
         SUM(CAST(g.credit AS REAL))       AS revenue
  FROM   gl_journal       g
  JOIN   chart_of_accounts a USING (account_id)
  WHERE  a.account_type = 'Revenue'
  GROUP  BY month
)
SELECT month,
       ROUND(revenue, 0)                                                  AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY month), 0)                       AS prev_month,
       ROUND(revenue - LAG(revenue) OVER (ORDER BY month), 0)             AS change,
       ROUND(SUM(revenue) OVER (ORDER BY month), 0)                       AS cumulative,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1)                   AS pct_of_year
FROM   monthly
ORDER  BY month;


-- -------------------------------------------------------------------------
-- 7) Frame-clause demo — 3-month rolling average
--    ROWS BETWEEN 2 PRECEDING AND CURRENT ROW = current row + 2 prior.
--    The default frame is "everything from the start" (running total);
--    a custom frame lets you build rolling averages, moving sums, etc.
-- -------------------------------------------------------------------------

WITH monthly AS (
  SELECT strftime('%Y-%m', g.posting_date) AS month,
         SUM(CAST(g.credit AS REAL))       AS revenue
  FROM   gl_journal       g
  JOIN   chart_of_accounts a USING (account_id)
  WHERE  a.account_type = 'Revenue'
  GROUP  BY month
)
SELECT month,
       ROUND(revenue, 0)                                                  AS revenue,
       ROUND(AVG(revenue) OVER (
         ORDER BY month
         ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ), 0)                                                              AS rolling_3mo_avg
FROM   monthly
ORDER  BY month;
