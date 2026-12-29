---
phase: 03-models-migrations-and-database
plan: 03-11
status: complete
subsystem: db
tags: [sql, sqlite, postgres, pg, migrate, for-update]
requires:
  - phase: 03
    plan: 03-07
provides:
  - live Db.Sqlite via sql.sqlite.Open + sql.migrate
  - live Db.Postgres via sql.pg.Pooled + per-session SET + SELECT FOR UPDATE in sql.tx_write
affects:
  - src/db.blood
  - src/db_sqlite.blood
  - src/db_postgres.blood
tech_stack:
  added: [sql, bsqlite, sql.sqlite, sql.pg, pg]
  patterns: [bound sql.Query templates, sql.migrate, sql.tx_write, provide { sql.pg.Pooled(pool) }]
key_files:
  created:
    - src/db_sqlite_tests.blood
    - .planning/gate-evidence/03/pg-live-2026-12-28.log
  modified:
    - package.blood
    - package.lock
    - src/db.blood
    - src/db_sqlite.blood
    - src/db_postgres.blood
    - src/db_tests.blood
    - src/effects_tests.blood
    - tests/conformance/conformance_tests.blood
    - tests/conformance/pg_conformance_tests.blood
    - docs/IMPLEMENTATION-NOTES.md
decisions:
  - "DbConfig gains path/url Option<str> fields; DbConfig drops Copy (text fields never copy)."
  - "Live lanes open a fresh pool per operation with defer Pool.close; bridge remains the hermetic lane when no path/url is configured."
  - "Duplicate-email Constraint handling: live insert/update map sql.Error.UniqueViolation to the kardio::db::unique_violation ValidationErrors aggregate."
metrics:
  duration: "2026-12-28T10:34:40Z onwards"
  completed: "2026-12-28"
  tasks: 3
  commits: 3
  plan_head_before: f95794b05095646a798dc503f02e2c4efbd5b33b
  plan_head_after: ac6dbc4
actuals:
  tokens: 0
  tasks: 3
  commits: 3
---

# Phase 03 Plan 11: Live `sql.*` wiring for Db.Sqlite and Db.Postgres Summary

Wired `Db.Sqlite` to real `sql.sqlite.Open` + `sql.migrate` when `DbConfig.path` is set, and `Db.Postgres` to real `sql.pg.Pooled` (built from `pg.Config.from_url` via `PoolConfig.from_pg`) with per-session `SET` timeouts and `SELECT ... FOR UPDATE` inside `sql.tx_write` when `DbConfig.url` is set. Hermetic bridge lanes remain when no path/url is configured.

## Tasks

| # | Task | Commit | Files |
|---|------|--------|-------|
| 1 | Add sql/bsqlite/pg deps, remove deferral headers | `69be421` | `package.blood`, `package.lock`, `src/db_sqlite.blood`, `src/db_postgres.blood`, `docs/IMPLEMENTATION-NOTES.md` |
| 2 | Live Db.Sqlite via sql.sqlite.Open + sql.migrate | `cd8c39b` | `src/db_sqlite.blood`, `src/db.blood`, `src/db_postgres.blood`, `src/db_tests.blood`, `src/db_sqlite_tests.blood`, `src/effects_tests.blood`, `tests/conformance/conformance_tests.blood` |
| 3 | Live Db.Postgres via sql.pg.Pooled, SET timeouts, FOR UPDATE | `ac6dbc4` | `src/db_postgres.blood`, `src/db_tests.blood`, `tests/conformance/pg_conformance_tests.blood`, `tests/conformance/conformance_tests.blood`, `.planning/gate-evidence/03/pg-live-2026-12-28.log` |

## Verification

- `blood check`: ok
- `blood lint --json`: count 0, errors 0, warnings 0
- Targeted: `blood test --json src/db_sqlite_tests.blood src/db_tests.blood` — 27 passed, 0 failed (includes file-backed `Db.Sqlite` migrate/insert/get/update/delete/duplicate test)
- Live PG: `KARDIO_PG_URL='postgres://postgres:postgres@127.0.0.1:5433/postgres?sslmode=disable' blood test tests/conformance/pg_conformance_tests.blood` — 2 passed, 0 failed, repeated twice. Evidence in `.planning/gate-evidence/03/pg-live-2026-12-28.log` (contains `live pg proven` and `FOR UPDATE`).
- Full `blood test --json`: 709 passed, 4 failed. All 4 failures are pre-existing `src/cli` workspace-fixture tests (`src/cli/workspace_tests.blood` x3, `src/cli.phase 2 acceptance gate`) untouched by this plan; baseline at plan start also had failures in `src/cli/*`. The plan's targeted suites are green.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `DbConfig` could not be `Copy` with `Option<str>` fields**
- **Found during:** Task 2
- **Issue:** `blood check` rejected `Copy` on `DbConfig` once `path`/`url` were added ("field `path` holds text, which never copies").
- **Fix:** Dropped `Copy` from `DbConfig` and cloned at the mutex boundary (`s.config.clone()`).
- **Files modified:** `src/db.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`
- **Commit:** `cd8c39b`

**2. [Rule 3 - Blocking] Layer `needs` must be declared once on the header**
- **Found during:** Task 2/3
- **Issue:** `provide { sql.sqlite.Open }` / `sql.pg.Pooled` inside layer methods required `Fs`/`Clock` (SQLite) and `Net`/`Dns`/`Poll`/`Clock`/`Random`/`TlsRoots` (Postgres) declared on the layer header; method-level `needs` is rejected.
- **Fix:** Declared `needs` on `Db.Sqlite` and `Db.Postgres` headers and updated all `provide { Db.Sqlite(...) }` / `provide { Db.Postgres(...) }` call sites in `src/db_tests.blood`, `src/effects_tests.blood`, `tests/conformance/conformance_tests.blood`, `tests/conformance/pg_conformance_tests.blood` to provide `std.sys.Host` / `Clock.Fixed` + `SystemFs`.
- **Files modified:** `src/db_sqlite.blood`, `src/db_postgres.blood`, test files above
- **Commit:** `cd8c39b`, `ac6dbc4`

**3. [Rule 1 - Bug] Live insert/update mapped `Constraint` instead of `UniqueViolation` on a dirty DB**
- **Found during:** Task 3 debugging
- **Issue:** Early debug runs left stale rows; the first live test failed with `DbError db_error`. Probing showed duplicate inserts correctly return `sql.Error.UniqueViolation` on a clean DB, and the update path (`FOR UPDATE` in `sql.tx_write` with `sql.InTx`) works in a single pool. The live test is repeatable after dropping the tables (cleanup query deletes prior rows).
- **Fix:** Verified unique-violation mapping; made the live test clean up prior rows by email before inserting. No code change to the mapping was needed.
- **Files modified:** `tests/conformance/pg_conformance_tests.blood`
- **Commit:** `ac6dbc4`

### Known Debt (disclosed)

- Per-operation pool open/close in the live lanes is not connection-pooled across operations (each `Db` call opens and closes a pool with `defer`). Correct for the gap-closure scope; a persistent pool owned by the layer is a follow-up.
- `query_user` / `user_count` live branches swallow `sql.Error` and return `[]` / `0` rather than surfacing a `DbError` (the `Db` service's `query_user` signature has no `fails` clause). This matches the bridge lane's return type.

## Known Stubs

None.

## Threat Flags

None — live lanes use bound `sql.Query` values only; no user data is interpolated into SQL text (verified by `src/db_sqlite_tests.blood` template test asserting a hostile email string is bound as a parameter, not interpolated).

## Docs Impact

- `docs/IMPLEMENTATION-NOTES.md` updated in Task 1 to record live wiring (plan 03-11).
- No other user-visible docs changed: `docs/CLI.md`, `README.md`, `docs/SPEC.md`, `schemas/` do not describe the internal live lanes. `docs/SPEC.md` had pre-existing unrelated dirty changes in the working tree that were not committed by this plan.

## Self-Check: PASSED

- Created files exist: `src/db_sqlite_tests.blood`, `.planning/gate-evidence/03/pg-live-2026-12-28.log`, this SUMMARY.
- Commits `69be421`, `cd8c39b`, `ac6dbc4` are ancestors of HEAD.
- `blood check` ok, `blood lint` count 0.
