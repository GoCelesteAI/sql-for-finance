-- 01_trial_balance.sql
-- AtlasParts trial balance for the period ending 2025-12-31.
-- Source: gl_journal joined to chart_of_accounts.
-- Output: account_type, account_id, account_name, total_dr, total_cr, net_dr_cr.
-- Sanity check: SUM(net_dr_cr) across all rows must equal zero.

.headers on
.mode column

SELECT  c.account_type,
        c.account_id,
        c.account_name,
        ROUND(SUM(CAST(j.debit  AS REAL)), 2)                            AS total_dr,
        ROUND(SUM(CAST(j.credit AS REAL)), 2)                            AS total_cr,
        ROUND(SUM(CAST(j.debit  AS REAL) - CAST(j.credit AS REAL)), 2)   AS net_dr_cr
FROM    gl_journal       j
JOIN    chart_of_accounts c ON c.account_id = j.account_id
WHERE   c.is_active = 'Y'
GROUP BY c.account_id
ORDER BY c.account_type, c.account_id;
