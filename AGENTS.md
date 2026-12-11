# AGENTS.md

## What this is

SQL Murder Mystery puzzle repo. A SQLite database (`sql-murder-mystery.db`) contains a fictional crime; the task is to solve it with SQL queries.

## Key files

- `sql-murder-mystery.db` — the SQLite database (all tables live here)
- `solution.sql` — full walkthrough SQL with inline comments showing the answer
- `prompt_experienced.pdf` — PDF version of the challenge prompt

## Working with the database

```bash
sqlite3 sql-murder-mystery.db
```

Query tables directly in the SQLite CLI. There is no build, test, lint, or CI pipeline.

## Conventions

- `solution.sql` contains the complete solution with comments explaining each step. Treat it as reference, not a template to modify.
- The database is read-only puzzle content — do not alter `sql-murder-mystery.db`.
