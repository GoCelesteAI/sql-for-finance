-- 04_ar_aging.sql
-- AtlasParts AR aging report as of 2025-12-31.
-- Source: sales_orders joined to customers (for payment terms).
-- Output: bucket, invoices, balance.
-- Buckets: Current, 1-30, 31-60, 61-90, 90+ days past due.
-- Mirror of Ep7 AP aging — substitute table, payment terms come from customers.

.headers on
.mode column

WITH ar_open AS (
  SELECT  s.order_id,
          s.customer_id,
          s.order_date,
          CAST(s.order_total AS REAL)                              AS amount,
          DATE(s.order_date,
               '+' || CAST(SUBSTR(c.payment_terms, 5) AS INT)
                   || ' days')                                     AS due_date
  FROM    sales_orders s
  JOIN    customers     c ON c.customer_id = s.customer_id
  WHERE   s.status         = 'Shipped'
    AND   c.payment_terms LIKE 'Net %'
)
SELECT  CASE
          WHEN julianday('2025-12-31') - julianday(due_date) <=  0 THEN 'Current'
          WHEN julianday('2025-12-31') - julianday(due_date) <= 30 THEN '1-30'
          WHEN julianday('2025-12-31') - julianday(due_date) <= 60 THEN '31-60'
          WHEN julianday('2025-12-31') - julianday(due_date) <= 90 THEN '61-90'
          ELSE                                                          '90+'
        END                                                              AS bucket,
        COUNT(*)                                                         AS invoices,
        ROUND(SUM(amount), 0)                                            AS balance
FROM    ar_open
GROUP BY bucket
ORDER BY MIN(julianday('2025-12-31') - julianday(due_date));
