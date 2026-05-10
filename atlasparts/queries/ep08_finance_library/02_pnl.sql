-- 02_pnl.sql
-- AtlasParts P&L for the period 2025-01-01 .. 2025-12-31.
-- Source: gl_journal joined to chart_of_accounts.
-- Output: account_type, account_name, pnl_amount.
-- Convention: revenue presented positive, expenses presented positive.

.headers on
.mode column

WITH activity AS (
  SELECT  c.account_type,
          c.account_id,
          c.account_name,
          ROUND(SUM(CAST(j.credit AS REAL) - CAST(j.debit AS REAL)), 0) AS amount
  FROM    gl_journal       j
  JOIN    chart_of_accounts c ON c.account_id = j.account_id
  WHERE   c.account_type IN ('Revenue', 'Expense')
    AND   j.posting_date BETWEEN '2025-01-01' AND '2025-12-31'
  GROUP BY c.account_id
)
SELECT  account_type,
        account_name,
        CASE WHEN account_type = 'Revenue' THEN  amount
                                           ELSE -amount END AS pnl_amount
FROM    activity
ORDER BY account_type DESC, account_id;
