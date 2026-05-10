-- SQL for Finance · Episode 7
-- Dates and reporting patterns: strftime, fiscal years, julianday, AP aging
--
-- Run me with:  sqlite3 atlasparts.db < ep07_dates_reporting.sql
--
-- Schema reminder:
--   gl_journal     (journal_id, line_id, posting_date, account_id, debit, credit, ...)
--   sales_orders   (order_id, order_date, customer_id, status, currency, order_total)
--   ap_invoices    (invoice_id, vendor_id, invoice_date, due_date, amount, status)


-- ------------------------------------------------------------------
-- Q1. strftime cheatsheet — same date string, different format codes.
--     Output six representations of one row.
-- ------------------------------------------------------------------
SELECT strftime('%Y',       order_date) AS year,
       strftime('%Y-%m',    order_date) AS month,
       strftime('%Y-%m-%d', order_date) AS full_date,
       strftime('%w',       order_date) AS day_of_week,
       strftime('%j',       order_date) AS day_of_year,
       strftime('%W',       order_date) AS week_of_year
FROM   sales_orders
LIMIT 5;


-- ------------------------------------------------------------------
-- Q2. Day-of-week pattern — reveals the business calendar in the data.
--     Note: 0=Sun, 6=Sat. AtlasParts has zero weekend orders.
-- ------------------------------------------------------------------
SELECT strftime('%w', order_date)               AS dow,
       COUNT(*)                                 AS orders,
       ROUND(SUM(CAST(order_total AS REAL)), 0) AS revenue
FROM   sales_orders
GROUP  BY dow
ORDER  BY dow;


-- ------------------------------------------------------------------
-- Q3. Distinct order days — confirms the weekday-only pattern.
--     261 = exactly the number of weekdays in 2025.
-- ------------------------------------------------------------------
SELECT COUNT(DISTINCT order_date) AS distinct_order_days
FROM   sales_orders;


-- ------------------------------------------------------------------
-- Q4. Quarter math — there is no QUARTER() function in SQLite.
--     Compute it from the month: ((m - 1) / 3) + 1, prepend 'Q'.
-- ------------------------------------------------------------------
SELECT 'Q' || ((CAST(strftime('%m', order_date) AS INT) - 1) / 3 + 1) AS qtr,
       COUNT(*)                                 AS orders,
       ROUND(SUM(CAST(order_total AS REAL)), 0) AS revenue
FROM   sales_orders
GROUP  BY qtr
ORDER  BY qtr;


-- ------------------------------------------------------------------
-- Q5. date() arithmetic — modifier composability.
--     Plus 30 days. Start of month + 1 month - 1 day = end of month.
-- ------------------------------------------------------------------
SELECT date('2025-04-15', '+30 days')                                     AS plus_30,
       date('2025-04-15', 'start of month')                               AS month_start,
       date('2025-04-15', 'start of month', '+1 month', '-1 day')         AS month_end,
       date('2025-04-15', 'start of year', '+1 year', '-1 day')           AS year_end,
       date('now', 'weekday 0')                                           AS next_sunday;


-- ------------------------------------------------------------------
-- Q6. julianday() for day differences — the AP payment terms.
--     Three clean cohorts: net 30, net 45, net 60.
-- ------------------------------------------------------------------
SELECT CAST(julianday(due_date) - julianday(invoice_date) AS INT) AS terms,
       COUNT(*) AS invoices
FROM   ap_invoices
GROUP  BY terms
ORDER  BY terms;


-- ------------------------------------------------------------------
-- Q7. Fiscal-year shift — AtlasParts on a hypothetical April-March FY.
--     fiscal_year:   year + 1 if month >= 4 else year
--     fiscal_period: ((month - 4 + 12) % 12) + 1
-- ------------------------------------------------------------------
SELECT order_date,
       CASE WHEN CAST(strftime('%m', order_date) AS INT) >= 4
            THEN CAST(strftime('%Y', order_date) AS INT) + 1
            ELSE CAST(strftime('%Y', order_date) AS INT)
       END                                                              AS fiscal_year,
       ((CAST(strftime('%m', order_date) AS INT) - 4 + 12) % 12) + 1    AS fiscal_period
FROM   sales_orders
LIMIT  6;


-- ------------------------------------------------------------------
-- Q8. CENTERPIECE — Aged AP report.
--     julianday(report_date) - julianday(due_date) → days overdue
--     CASE WHEN buckets: Current / 1-30 / 31-60 / 61-90 / 90+
--     ORDER BY MIN(...) keeps buckets in order without manual CASE.
-- ------------------------------------------------------------------
SELECT CASE WHEN julianday('2025-12-31') - julianday(due_date) <  0  THEN 'Current'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 30 THEN '1-30 days'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 60 THEN '31-60 days'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 90 THEN '61-90 days'
            ELSE                                                          '90+ days'
       END                                       AS aging_bucket,
       COUNT(*)                                  AS invoices,
       ROUND(SUM(CAST(amount AS REAL)), 0)       AS amount
FROM   ap_invoices
WHERE  status = 'Open'
GROUP  BY aging_bucket
ORDER  BY MIN(julianday('2025-12-31') - julianday(due_date));


-- ------------------------------------------------------------------
-- Q9. Same aging report, sliced by vendor — top 10 worst.
-- ------------------------------------------------------------------
SELECT v.vendor_name,
       ROUND(SUM(CASE WHEN julianday('2025-12-31') - julianday(i.due_date) > 90
                      THEN CAST(i.amount AS REAL) ELSE 0 END), 0) AS over_90,
       ROUND(SUM(CAST(i.amount AS REAL)), 0)                       AS total_open
FROM   ap_invoices i
JOIN   vendors v USING (vendor_id)
WHERE  i.status = 'Open'
GROUP  BY v.vendor_id, v.vendor_name
HAVING over_90 > 0
ORDER  BY over_90 DESC
LIMIT  10;
