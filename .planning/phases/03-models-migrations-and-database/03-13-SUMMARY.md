---
phase: 03
plan: 13
subsystem: cli / db migrations
tags: [kardio db, sql.migrate, DbMigrateLive, exit codes, built-binary]
status: complete
dependency_graph:
  requires: []
  provides: [run_db_command dispatch, DbMigrateLive Sqlite/Postgres layers, db_validate_exit_code, db_diff_exit_code, built-binary db evidence]
  affects: [bin/kardio.blood, src/cli/dbcmd.blood, src/cli/dbcmd_tests.blood, .planning/gate-evidence/03/db-binary.log]
tech_stack:
  added: []
  patterns: [service DbMigrateLive with Sqlite/Postgres layers, sql.migrate before ledger persistence, exit-code helpers]
key_files:
  created:
    - .planning/gate-evidence/03/db-binary.log
  modified:
    - bin/kardio.blood
    - src/cli/dbcmd.blood
    - src/cli/dbcmd_tests.blood
decisions:
  - "db_pending_sql_migrations is pure: maps only unapplied files, parses version to i64, skips non-numeric/non-positive versions"
  - "db_apply_pending_sql uses needs { sql.Db } fails { CliError }, mapping sql.Error to kardio::db::migration_failed"
  - "Live lane is a DbMigrateLive service with Sqlite/Postgres layers, so plain functions cannot provide sql.sqlite.Open; the sqlite layer finds the project root itself, the postgres layer opens the pool from KARDIO_PG_URL"
  - "run_db_command defaults dialect to sqlite from pc.db; sqlite lane provides Clock.Fixed/SystemFs + sql.sqlite.Open(.kardio/dev.db, busy_ms: 5000); postgres lane guarded by KARDIO_PG_URL via kardio.postgres_open_pool + sql.pg.Pooled"
  - "Status/validate/diff exit codes come from db_status_exit_code / db_validate_exit_code / db_diff_exit_code helpers for both JSON and human output"
metrics:
  duration: "~1.5h"
  completed: 2026-12-28
  tasks: 3
  commits: 3
  plan_head_before: 090f6ac
  plan_head_after: 7223896
  actuals:
    tokens: 6657
    tasks: 3
    commits: 3
---

# Phase 3 Plan 13: Wire `kardio db` Dispatch Summary

`kardio db` now dispatches in the built binary (WR-09, SC3): a `.Db` arm calls
`run_db_command`, which runs the existing `db_*` functions through the live
`sql.migrate` lane before persisting the Kardio ledger. All six subcommands
were proven with the built binary (`blood build kardio.cli.main -o ./kardio-bin`
then `./kardio-bin db ... --json`) in a scratch app, with verbatim exit codes
and JSON recorded in `.planning/gate-evidence/03/db-binary.log`.

## What Was Built

**Task 1 — Dispatch + live `sql.migrate` lane** (`8955644`):
- `run_db_command` and `.Db => run_db_command(pc)?` arm in `bin/kardio.blood`
  for migrate/rollback/status/validate/diff/squash, with JSON and human output.
- `db_pending_sql_migrations` and `db_apply_pending_sql` in `src/cli/dbcmd.blood`
  (pure pending mapping; `sql.migrate` applied via `needs { sql.Db }`).
- `DbMigrateLive` service with `Sqlite`/`Postgres` layers applying
  `sql.migrate` before `db_migrate` persists the ledger; failures map to
  `kardio::db::migration_failed`.
- JSON derives added to `DbMigrateResult`, `DbRollbackResult`,
  `DbValidateResult`, `DbDiffReport`, `DbSquashResult` so `emit_json` works.
- Tests: pending-sql mapping and `sql.migrate` apply under `sql.sqlite.Memory`,
  plus status sequencing (empty clean vs. drifted `ok:false` exit 1).

**Task 2 — Exit-code helpers** (`88f8938`):
- `db_validate_exit_code` / `db_diff_exit_code` in `dbcmd.blood`; `run_db_command`
  uses `db_status_exit_code`, `db_validate_exit_code`, `db_diff_exit_code` for
  JSON and human output.
- Tests assert status `ok:false`+exit 1 on drift, `ok:true`+exit 0 clean,
  validate/diff exit codes (including diff checked before tampering the
  migration file).

**Task 3 — Built-binary proof** (`7223896`):
- Built `kardio-bin`, created a scratch app under `/tmp/opencode/phase03-db-bin/`
  (`kardio.toml`, one `User` model, one migration), ran all six subcommands
  `--json` in order, recorded verbatim exit codes/output in
  `.planning/gate-evidence/03/db-binary.log`, including `sql.migrate applied=1`
  derived from `applied_now`, plus a rollback → re-migrate sequence.
- `src/cli/args_tests.blood` was listed in `files_modified` but needed no change.

## Verification

- `blood check`: ok.
- `blood lint --json`: count 0.
- `blood test --json src/cli/dbcmd_tests.blood src/cli/args_tests.blood`:
  42 passed, 0 failed.
- Built-binary log: all six subcommands exit 0 with expected JSON; `sql.migrate
  applied=1`; rollback then re-migrate reapplies `0001`.
- Full `blood test` was not re-run for this plan; the prior baseline had 4
  pre-existing failures in `src/cli/*` generated/workspace fixture tests
  (unchanged by this plan, which touched only the three files above plus the
  evidence log). Targeted tests were run instead.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Plain-function `provide { sql.sqlite.Open }` rejected by service wiring**
- **Found during:** Task 1
- **Issue:** `blood check` rejected `provide { sql.sqlite.Open }` in plain
  functions (`apply_pending_sqlite` / `apply_pending_postgres`) — layers must
  live in services, and parameterized layers have no `default` for `main`.
- **Fix:** Introduced the `DbMigrateLive` service with parameterless `Sqlite`
  and `Postgres(url)` layers; `run_db_command` provides them around
  `DbMigrateLive.apply_pending`. Also fixed `sql.Error` catch patterns
  (enum struct patterns are rejected) and added `?` to `try` calls.
- **Files modified:** `bin/kardio.blood`, `src/cli/dbcmd.blood`
- **Commit:** `8955644`

No other deviations; no auth gates; no stubs introduced.

## Self-Check: PASSED

Created files exist (`bin/kardio.blood`, `src/cli/dbcmd.blood`,
`src/cli/dbcmd_tests.blood`, `.planning/gate-evidence/03/db-binary.log`);
commits `8955644`, `88f8938`, `7223896` are ancestors of HEAD.
