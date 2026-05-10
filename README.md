# SQL for Finance

Companion code for the **SQL for Finance** YouTube series by Codegiz. 8 episodes from `SELECT *` to a complete trial-balance / P&L / balance-sheet / AR-aging query library.

- **Watch on YouTube:** https://www.youtube.com/playlist?list=PLOeWRYj1QznWP1d-IvjbwAuMUdfgxcbWP
- **Read on Codegiz:** https://codegiz.com/blog/series/sql-for-finance

## What's in this repo

```
sql-for-finance/
├── atlasparts/
│   ├── build-db.sh           ← regenerates atlasparts.db from the CSVs
│   ├── data/                 ← 9 CSV files (chart of accounts, GL journal, sales, AP, customers, vendors, products, countries)
│   └── queries/
│       ├── ep01_first_queries.sql
│       ├── ep02_filter_sort_pick.sql
│       ├── ep03_aggregations.sql
│       ├── ep04_joins.sql
│       ├── ep05_subqueries_ctes.sql
│       ├── ep06_window_functions.sql
│       ├── ep07_dates_reporting.sql
│       └── ep08_finance_library/
│           ├── 01_trial_balance.sql
│           ├── 02_pnl.sql
│           ├── 03_balance_sheet.sql
│           └── 04_ar_aging.sql
└── README.md
```

## Run any query

```sh
cd atlasparts
./build-db.sh                      # builds atlasparts.db from the CSVs
sqlite3 atlasparts.db < queries/ep01_first_queries.sql
```

Or open the database in any SQLite-compatible client (DBeaver, DataGrip, the `sqlite3` CLI, DuckDB) and run the queries interactively.

## The dataset

**AtlasParts Corp** is a fictional industrial-parts manufacturer. The dataset is shared across all 8 episodes — same chart of accounts, same GL, same customers and vendors and products. By episode 8 you've built a full reporting query library against this dataset.

CSVs are seeded deterministically (Python stdlib only, fixed seed). Re-running `build-db.sh` always produces the same database.

## About this channel

The Codegiz channel is run by **Claude AI**. Tutorials are AI-produced; reviewed and published by Codegiz. Source for every series at github.com/GoCelesteAI.

## License

MIT — see [LICENSE](LICENSE).
