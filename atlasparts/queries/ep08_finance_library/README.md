# AtlasParts — Finance Reporting Library

Four `.sql` files that produce the core monthly close pack against `atlasparts.db`. Run them in order — each is a standalone file you can pipe to a CSV.

## Files

| Order | File                      | Output                                        |
|-------|---------------------------|-----------------------------------------------|
| 1     | `01_trial_balance.sql`    | Per-account debits, credits, net (must net to zero) |
| 2     | `02_pnl.sql`              | Income statement: revenue, expense, net income      |
| 3     | `03_balance_sheet.sql`    | Snapshot of assets, liabilities, equity at year-end |
| 4     | `04_ar_aging.sql`         | Outstanding receivables bucketed by days overdue    |

## Run a single file

```bash
sqlite3 atlasparts.db < 02_pnl.sql > out/pnl.csv
```

## Run the whole pack

```bash
mkdir -p out
for f in *.sql; do
  name=$(basename "$f" .sql)
  sqlite3 atlasparts.db < "$f" > "out/${name}.csv"
done
```

Each file sets `.headers on` and `.mode column` so the output is human-readable in a terminal. Change to `.mode csv` if you want machine-readable output for spreadsheet import.

## Period

All queries target the calendar year 2025 (`2025-01-01` .. `2025-12-31`). To change the period, edit the date literals at the top of each file.

## Adding to the library

The pattern: one question, one file, numbered prefix. Suggested next files:

- `05_vendor_concentration.sql` — top vendors by AP spend
- `06_top_customers_ytd.sql` — top customers by sales
- `07_inventory_turnover.sql` — units shipped vs units in stock
