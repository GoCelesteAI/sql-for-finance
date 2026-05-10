-- ============================================================================
-- SQL for Finance — Episode 5: Subqueries and CTEs
-- Run with: sqlite3 atlasparts.db < ep05_subqueries_ctes.sql
--
-- Companion code for the YouTube episode. Each numbered query corresponds to
-- a beat in the episode. Use these as starting points for your own work.
-- ============================================================================

.headers on
.mode column
.print ''


-- ----------------------------------------------------------------------------
-- 1. The two-step problem — customers above the average revenue.
--    Subquery in the HAVING clause: inner SELECT returns one number,
--    outer GROUP BY filters against it.
-- ----------------------------------------------------------------------------
.print '── 1. Above-average customers (subquery in HAVING) ──'
SELECT customer_id,
       ROUND(SUM(CAST(order_total AS REAL)),0) AS revenue
FROM   sales_orders
GROUP  BY customer_id
HAVING revenue > (
  SELECT AVG(rev) FROM (
    SELECT SUM(CAST(order_total AS REAL)) AS rev
    FROM   sales_orders
    GROUP  BY customer_id
  )
)
ORDER  BY revenue DESC
LIMIT  10;
.print ''


-- ----------------------------------------------------------------------------
-- 2. The same query refactored as a CTE.
--    WITH per_customer names the stage; outer SELECT references it like a
--    table. Same answer (25 customers), but reads top-to-bottom.
-- ----------------------------------------------------------------------------
.print '── 2. CTE refactor — same query, top-to-bottom ──'
WITH per_customer AS (
  SELECT customer_id,
         SUM(CAST(order_total AS REAL)) AS revenue
  FROM   sales_orders
  GROUP  BY customer_id
),
average AS (
  SELECT AVG(revenue) AS avg_rev FROM per_customer
)
SELECT customer_id, ROUND(revenue, 0) AS revenue
FROM   per_customer, average
WHERE  revenue > avg_rev
ORDER  BY revenue DESC
LIMIT  10;
.print ''


-- ----------------------------------------------------------------------------
-- 3. Subquery in the WHERE clause — single value comparison.
-- ----------------------------------------------------------------------------
.print '── 3. Subquery in WHERE — customers above the avg credit limit ──'
SELECT customer_name,
       CAST(credit_limit AS INTEGER) AS credit_limit
FROM   customers
WHERE  CAST(credit_limit AS REAL) > (
  SELECT AVG(CAST(credit_limit AS REAL)) FROM customers
)
ORDER  BY CAST(credit_limit AS REAL) DESC
LIMIT  10;
.print ''


-- ----------------------------------------------------------------------------
-- 4. Subquery in the FROM clause — derived table.
--    Avg orders per customer + avg order size, computed by wrapping a
--    GROUP BY result and aggregating it again.
-- ----------------------------------------------------------------------------
.print '── 4. Subquery in FROM — avg of an aggregate ──'
SELECT ROUND(AVG(order_count), 1)   AS avg_orders_per_customer,
       ROUND(AVG(avg_order_size),0) AS avg_order_size
FROM (
  SELECT customer_id,
         COUNT(*) AS order_count,
         AVG(CAST(order_total AS REAL)) AS avg_order_size
  FROM   sales_orders
  GROUP  BY customer_id
);
.print ''


-- ----------------------------------------------------------------------------
-- 5. Subquery in the SELECT list — correlated subquery returning one value
--    per row of the outer query. Top product per category.
-- ----------------------------------------------------------------------------
.print '── 5. Correlated subquery — top product per category ──'
WITH product_rev AS (
  SELECT p.category,
         p.product_name,
         SUM(CAST(l.line_total AS REAL)) AS rev
  FROM   sales_order_lines l
  JOIN   products          p USING (product_id)
  WHERE  p.category != ''
  GROUP  BY p.category, p.product_name
)
SELECT category, product_name, ROUND(rev,0) AS revenue
FROM   product_rev pr
WHERE  rev = (
  SELECT MAX(rev)
  FROM   product_rev x
  WHERE  x.category = pr.category
)
ORDER  BY rev DESC;
.print ''


-- ----------------------------------------------------------------------------
-- 6. Category share of revenue — CTE for the totals so the percentage
--    calculation reads clearly.
-- ----------------------------------------------------------------------------
.print '── 6. Category share of revenue (CTE for total) ──'
WITH category_rev AS (
  SELECT p.category,
         SUM(CAST(l.line_total AS REAL)) AS rev
  FROM   sales_order_lines l
  JOIN   products          p USING (product_id)
  WHERE  p.category != ''
  GROUP  BY p.category
),
total_rev AS (
  SELECT SUM(rev) AS total FROM category_rev
)
SELECT category,
       ROUND(rev,0) AS revenue,
       ROUND(100.0 * rev / (SELECT total FROM total_rev), 1) AS pct_of_total
FROM   category_rev
ORDER  BY rev DESC;
.print ''


-- ----------------------------------------------------------------------------
-- 7. THE CENTERPIECE — the four-stage monthly P&L pipeline.
--    Single CTE buckets every gl_journal entry into revenue / COGS / OpEx
--    via SUM(CASE WHEN ...). Outer SELECT computes gross_profit and
--    net_profit from the named columns.
--
--    Reveals the AtlasParts story: losses Jan-Feb, breakeven March,
--    peak November ($188K profit).
-- ----------------------------------------------------------------------------
.print '── 7. CENTERPIECE — Monthly P&L pipeline ──'
WITH monthly AS (
  SELECT strftime('%Y-%m', g.posting_date) AS month,
         SUM(CASE WHEN a.account_type = 'Revenue'
                  THEN CAST(g.credit AS REAL) END)                       AS rev,
         SUM(CASE WHEN CAST(a.account_id AS INTEGER) BETWEEN 5000 AND 5999
                  THEN CAST(g.debit  AS REAL) END)                       AS cogs,
         SUM(CASE WHEN CAST(a.account_id AS INTEGER) >= 6000
                  THEN CAST(g.debit  AS REAL) END)                       AS opex
  FROM   gl_journal       g
  JOIN   chart_of_accounts a USING (account_id)
  GROUP  BY month
)
SELECT month,
       ROUND(rev,            0) AS revenue,
       ROUND(cogs,           0) AS cogs,
       ROUND(rev - cogs,     0) AS gross_profit,
       ROUND(opex,           0) AS opex,
       ROUND(rev - cogs - opex, 0) AS net_profit
FROM   monthly
ORDER  BY month;
.print ''


-- ----------------------------------------------------------------------------
-- 8. Bonus — chained CTEs. Computing each customer's share of total
--    company revenue, ranked. Two CTEs, one outer query, no nesting.
-- ----------------------------------------------------------------------------
.print '── 8. Chained CTEs — customer share of total revenue ──'
WITH customer_rev AS (
  SELECT c.customer_name,
         SUM(CAST(o.order_total AS REAL)) AS revenue
  FROM   customers     c
  JOIN   sales_orders  o USING (customer_id)
  GROUP  BY c.customer_name
),
total_rev AS (
  SELECT SUM(revenue) AS total FROM customer_rev
)
SELECT customer_name,
       ROUND(revenue, 0)                                               AS revenue,
       ROUND(100.0 * revenue / (SELECT total FROM total_rev), 2)       AS pct_of_total
FROM   customer_rev
ORDER  BY revenue DESC
LIMIT  10;
.print ''
