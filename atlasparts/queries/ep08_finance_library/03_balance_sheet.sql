-- 03_balance_sheet.sql
-- AtlasParts balance sheet snapshot as of 2025-12-31.
-- Source: gl_journal joined to chart_of_accounts.
-- Output: account_type, account_name, balance.
-- Convention: assets shown debit-natural (positive), liabilities/equity shown credit-natural (positive).

.headers on
.mode column

SELECT  c.account_type,
        c.account_name,
        CASE WHEN c.account_type = 'Asset'
             THEN  ROUND(SUM(CAST(j.debit  AS REAL) - CAST(j.credit AS REAL)), 0)
             ELSE  ROUND(SUM(CAST(j.credit AS REAL) - CAST(j.debit  AS REAL)), 0) END AS balance
FROM    gl_journal       j
JOIN    chart_of_accounts c ON c.account_id = j.account_id
WHERE   c.account_type IN ('Asset', 'Liability', 'Equity')
  AND   j.posting_date <= '2025-12-31'
GROUP BY c.account_id
HAVING  ABS(balance) > 0
ORDER BY c.account_type, c.account_id;
