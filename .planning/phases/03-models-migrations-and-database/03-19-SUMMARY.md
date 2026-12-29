---
phase: 03-models-migrations-and-database
plan: 19
subsystem: db
tags: [sqlite, postgres, transactions, lock_update, outbox]
dependency_graph:
  requires: []
  provides: [live-tx-overlay, for-update-lock-update, wr01-wr12]
  affects: [Db.Sqlite, Db.Postgres, Db]
tech_stack:
  added: []
  patterns: [live-tx-overlay, sql.tx_write, lock_ms-retry]
key_files:
  created: []
  modified:
    - src/db.blood
    - src/db_sqlite.blood
    - src/db_postgres.blood
    - src/db_sqlite_tests.blood
    - src/db_tests.blood
    - src/effects.blood
    - src/effects_tests.blood
    - src/actions_tests.blood
    - src/validation_tests.blood
    - tests/conformance/pg_conformance_tests.blood
    - tests/conformance/conformance_tests.blood
    - tests/fixtures/verify_app/tests/round_trip_tests.blood
decisions:
  - "Live transaction handle is a BridgeState overlay: begin loads live users/models, CRUD routes through the overlay, outermost commit flushes in one live open, rollback discards. A persistent sql.Db handle is impossible in Blood 0.0.25 because sql.sqlite.Open / sql.pg.Pooled close their pool on provide exit, so the overlay is the faithful equivalent."
  - "WR-01 changed the Db service: query_user / user_count now fail typed DbError, propagated at all callers."
metrics:
  duration: ~52min
  completed: 2026-12-28
  tasks: 3
  commits: 3
  plan_head_before: cc60ae3d39c2932487f29cdb2a7bdf87ff370079
  plan_head_after: 5c3590eaaca18344c09c7bec5b227c29ef3b32b2
actuals:
  tokens: 38957
  tasks: 3
  commits: 3
status: complete
---

# Phase 03 Plan 19: Live Transactions and Lock Update Summary

Live transactions and `lock_update` now run on the real `Db.Sqlite`/`Db.Postgres` layers instead of the bridge, with WR-01/WR-02/WR-03/WR-10/WR-11/WR-12 folded in.

## What Was Built

**Task 1 (tracer) — SQLite live transaction overlay.** `BridgeState` gained `users_loaded` / `loaded_models` overlay state. `begin_transaction` loads live users (typed `DbError` on failure, never bridge fallback), CRUD routes through the overlay via `bridge_live_tx_active`, `commit_transaction` flushes users and loaded model tables in one live open and only then delivers the pending outbox, `rollback_transaction` discards the overlay, and nested begin is a savepoint. `lock_update_with_state` was rewritten as one `state.with` block holding the row lock across load/validate/save, retrying bounded by `config.lock_ms` with `lock_timeout`. New tests prove live rollback undoes a live insert, nested savepoint rollback discards only the inner write, and outbox is delivered only after live commit.

**Task 2 — Postgres mirror + FOR UPDATE.** `Db.Postgres` mirrors the overlay (load/flush helpers, `OVERRIDING SYSTEM VALUE` for identity inserts). `lock_update_user` on live rows runs one `sql.tx_write` with `SELECT ... FOR UPDATE`, lock held across load/validate/unique-check/save, retrying bounded by `config.lock_ms` (both `sql.Error.Timeout` and `sql.Error.Busy` treated as lock contention). New `Db`-layer tests prove lock_update succeeds live and blocks with `lock_timeout` while another connection holds `FOR UPDATE`, then succeeds after commit. Verified with `KARDIO_PG_URL=postgres://postgres:postgres@127.0.0.1:5433/postgres?sslmode=disable` (set explicitly; the shell environment had it unset).

**Task 3 — WR-01/11/12/02/03.** `Db.query_user` / `Db.user_count` now fail typed `DbError` on `sql.Error` in both live lanes (service signature changed, all callers propagated with `?`). `insert_model`/`update_model` use `columns.get_cloned(0) ?? "id"`. `sqlite_users_migrations` uses `CREATE TABLE IF NOT EXISTS`. `ensure_model_table` derives `TEXT` types from declaration only, `push_ident`/`quoted_ident` escaping doubles embedded `"`; get/query/update/delete never create tables (missing table → `not_found` / empty page). Tests cover WR-01 (bad path / bad URL), WR-11 (empty columns), WR-12 (idempotency), WR-02 (get before insert), WR-03 (quoted column DDL).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Flush INSERT separator.** The explicit-id flush builders produced `VALUES (???)` because `push_val` does not insert `", "` between parameters (the templates do it explicitly). Fixed by adding separators between `push_val` calls and using `RETURNING id` so `Exec`/`Returning` kinds match.
- **Found during:** Task 1
- **Files modified:** src/db_sqlite.blood
- **Commit:** 41df0b0

**2. [Rule 3 - Blocking] `push_ident` rejects quote-containing identifiers.** It validates and records a `sql.Error` instead of doubling `"` escapes, so `ensure_model_table` DDL now uses `quoted_ident`/`pg_quoted_ident` helpers that double embedded quotes manually.
- **Found during:** Task 3
- **Files modified:** src/db_sqlite.blood, src/db_postgres.blood
- **Commit:** 5c3590e

**3. [Rule 1 - Bug] Postgres lock contention surfaces as `sql.Error.Busy` (55P03), not only `Timeout`.** Both are now mapped to the retryable timeout outcome.
- **Found during:** Task 2
- **Files modified:** src/db_postgres.blood
- **Commit:** 984343b

## Verification

- `blood check` — ok
- Task 1: `blood test --json src/db_sqlite_tests.blood src/db_tests.blood` — 37 passed; `blood lint --json` — count 0
- Task 2: `test -n "$KARDIO_PG_URL"` gated `blood test --json src/db_tests.blood tests/conformance/conformance_tests.blood tests/conformance/pg_conformance_tests.blood` — 43 passed; lint count 0
- Task 3: `blood test --json src/db_sqlite_tests.blood src/db_tests.blood` — 42 passed; PG/conformance lanes — 15 passed; full caller set (effects/actions/validation) — 40 passed; lint count 0

## Known Stubs

None.

## Threat Flags

None — all new surfaces are inside the plan's threat model (T-03-37 transaction routing, T-03-38 lock_update).

## Docs Impact

None — internal live-transaction routing and error handling; no CLI or public API change beyond the internal `Db.query_user`/`user_count` failure contract already covered by the phase verification. `docs/CLI.md`, `docs/SPEC.md`, `site/src/data/status.ts`, `README.md`, and frozen schemas were not changed; generated `app/` and `tests/fixtures/verify_app` snapshots were left untouched except one `?` propagation in the fixture round-trip test.

## Self-Check: PASSED

All three task commits are ancestors of HEAD and every modified file exists on disk.
