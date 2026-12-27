---
phase: 03
plan: 03
subsystem: database
tags: [db, bridge, transactions, savepoints, outbox, timeouts, postgres, sqlite]
dependency_graph:
  requires:
    - phase: 03
      plan: 01
      provides: multi-error ValidationErrors, DbVal encode/decode fallback
    - phase: 03
      plan: 02
      provides: Db.Memory typed CRUD, validate_new_user, QueryUser
  provides:
    - "kardio.DbBridge service: nested transactions/savepoints, transactional outbox, timeouts, lock-update"
    - "Db.Sqlite and Db.Postgres layers over the shared bridge"
    - "DbConfig parsing of [db] timeout keys (statement/lock/idle/transaction/busy)"
  affects:
    - phase: 03
      plan: 04
      provides: bridge frame stack for migrations; outbox record shape
tech_stack:
  added: []
  patterns:
    - "Manual savepoint frame stack: begin pushes a snapshot; inner rollback restores only the inner frame; outermost commit is the only outbox delivery point"
    - "One Mutex<BridgeState> per layer; dialect layers share bridge helpers and differ only in dialect and timeout setup"
    - "lock_update_with_state shared by Db.Sqlite and Db.Postgres (retry only at lock acquisition; validation failure fails immediately)"
key_files:
  created:
    - src/db.blood
    - src/db_sqlite.blood
    - src/db_postgres.blood
    - src/db_outbox.blood
    - src/db_tests.blood
  modified:
    - src/cli/project.blood
    - templates/kardio.toml
    - src/cli/templates.blood
    - src/cli/templates_tests.blood
    - docs/IMPLEMENTATION-NOTES.md
decisions:
  - "Bridge is a deterministic manual-savepoint state machine, not a call into sql.*: package.blood has no sql dependency, so sql.sqlite.Memory / sql.pg.Pooled / sql.tx / sql.savepoint are unbound in this package (same root cause as the ToVal/FromVal probe in 03-01). Live sql.* wiring deferred until the sql dependency is added."
  - "DbBridge is a separate service layered alongside Db (duplicate Db definitions are rejected); handlers still declare only needs { kardio.Db }."
  - "Timeout defaults: statement 30000, lock 10000, idle 60000, transaction 120000, busy 5000 ms; 0 (disabled) rejected for the prod profile."
  - "state.with cannot propagate fails, so lock-update and statement-timeout checks return plain values from the bridge and the layer converts them to typed DbError/ValidationErrors."
  - "PostgreSQL timeouts are applied via per-session SET statements: pg.Config/PoolConfig expose no timeout fields in the 0.0.25 sig, so none is assumed."
metrics:
  duration: "2026-12-27T23:47Z -> 2026-12-28T00:36Z (~49 min)"
  completed: "2026-12-28"
  tests: "642 passed (was 625), lint findings 0"
status: complete
actuals:
  tokens: 13782
  tasks: 3
  commits: 3
  plan_head_before: b7f60d84555fb8c6b5939c6c8298d0c4f7742997
  plan_head_after: 0963061f3411f69fa1a0449775fb9f3014260685
---

# Phase 03 Plan 03: Db bridge with nested transactions, outbox, timeouts, and lock-update Summary

`kardio.Db` bridge (D-17) over a deterministic savepoint frame stack, with a transaction-local outbox delivered only on the outermost commit (D-18), four timeout kinds ending in typed `DbError`s (D-19), and one-call `lock_update` shared by the SQLite and PostgreSQL layers (D-20). All 17 `src/db_tests.blood` tests pass; the full suite is 642 tests with lint count 0.

## What was built

**Bridge tracer (Task 1, `b49a7a6`)**

- `src/db.blood`: `DbBridge` service (nested transactions, savepoints, outbox, lock-update, statement timeouts), `BridgeState` frame stack (`bridge_begin`/`bridge_commit`/`bridge_rollback`/`bridge_release_savepoint`), `DbConfig` parsing from `[db]` timeout keys, `enforce_timeout` mapping elapsed time past a limit to a typed `DbError` kind, and `bridge_lock_and_load`/`bridge_unlock_user` helpers.
- `src/db_outbox.blood`: `OutboxRecord` with dedupe-key enqueue (first wins), `outbox_deliver` only at the outermost commit, `outbox_discard` on rollback.
- `src/db_sqlite.blood`: `Db.Sqlite` layer implementing both `Db` and `DbBridge` over the bridge helpers, validating refinements before any side effect.
- `src/db_tests.blood`: rollback discards insert + outbox; nested savepoint rollback discards only the inner insert; commit delivers each dedupe key once; validation failure inside a transaction leaves no partial write; out-of-transaction enqueue delivers at once.
- `docs/IMPLEMENTATION-NOTES.md`: probe results recorded — `sql.savepoint` body takes no `Tx` (nested `sql.tx` inside savepoint unproven), `sql.migrate` is up-only, `DialectCaps` has no per-dialect values in the sig.

**PostgreSQL and timeout config (Task 2, `7de50ea`)**

- `src/db_postgres.blood`: `Db.Postgres` layer sharing every bridge helper with `Db.Sqlite`, differing only in dialect and timeout setup: per-session `SET statement_timeout` / `lock_timeout` / `idle_in_transaction_session_timeout` (no timeout fields on `pg.Config`/`PoolConfig`), `FOR UPDATE` fragment constant, and advisory-lock fallback.
- `src/cli/project.blood`: `parse_db_config` reads the five `[db]` timeout keys, takes safe defaults, rejects `0` in the `prod` profile, and maps malformed values to `kardio::config::invalid`.
- `templates/kardio.toml` + `src/cli/templates.blood`: the four timeout keys added, byte-identical mirror verified by the drift test.
- `src/db_tests.blood`: config defaults/explicit/prod-zero rejection, timeout expiry ending in typed `DbError` (incl. forced deadline), PG session SQL, PG CRUD and PG outbox parity.

**Lock-update tests (Task 3, `0963061`)**

- SQLite and PostgreSQL: valid typed update succeeds; invalid update leaves no partial write; missing row fails `not_found`.
- Contention: a pre-locked row via direct `BridgeState` manipulation times out at `lock_timeout` after 3 acquisition retries, then succeeds after unlock.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `Db` service could not be redefined in a second file**
- **Found during:** Task 1 probe
- **Issue:** Declaring `pub shareable service Db` in `src/db.blood` is rejected as a duplicate definition (`kardio.Db` already declared in `src/effects.blood`).
- **Fix:** The bridge is a separate `DbBridge` service, layered alongside `Db` by `Db.Sqlite` / `Db.Postgres`. Handlers still declare only `needs { kardio.Db }`.
- **Files modified:** `src/db.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`

**2. [Rule 1 - Bug] `state.with` cannot propagate `fails`**
- **Found during:** Task 1 compilation
- **Issue:** `bridge_lock_update_user` / `bridge_run_statement` raised `fails` inside `state.with`, which does not propagate failures.
- **Fix:** Lock-update became `lock_update_with_state` (lock, load, apply, validate, save, unlock inside the layer, with retries only at acquisition); statement timeout became the boolean `bridge_statement_ok`, with the layer failing the typed `DbError` outside the lock.
- **Files modified:** `src/db.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`

**3. [Rule 2 - Missing critical functionality] Template timeout keys**
- **Found during:** Task 2
- **Issue:** The plan's template mirror additions were not yet in `templates/kardio.toml` / `src/cli/templates.blood`, so generated apps would have no `[db]` timeout keys.
- **Fix:** Added `statement_timeout_ms`, `lock_timeout_ms`, `idle_timeout_ms`, `transaction_timeout_ms` to both mirrors (byte-identical) and asserted them in `src/cli/templates_tests.blood`.
- **Files modified:** `templates/kardio.toml`, `src/cli/templates.blood`, `src/cli/templates_tests.blood`

## Known Stubs

None. The bridge's in-memory store is the deliberate prototype (recorded in `docs/IMPLEMENTATION-NOTES.md`): live `sql.*` wiring is deferred until the `sql` dependency is added, and the deferred gap is explicit in the bridge header comments, not hidden behind empty values.

## Threat Flags

None. No new network endpoints, auth paths, or trust-boundary schema changes; the bridge is a local state machine over the existing `Db` service.

## Verification

- `blood check` — ok
- `blood test` — 642 passed, 0 failed (17 in `src/db_tests.blood`)
- `blood lint --json` — count 0
- Smoke gate: `KARDIO_URL=file://$PWD scripts/smoke-new-app.sh ./kardio-bin` — passed on the first run (new app created, checked, tested, built, served 200/200/404/201/422, stopped cleanly); no `KARDIO_GIT_REV` shift was needed.

## Docs-Impact

Internal bridge prototype plus timeout keys; no CLI command, flag, exit code, or public API surface changed. Updated in lockstep: `docs/IMPLEMENTATION-NOTES.md` (probe results), `templates/kardio.toml` and `src/cli/templates.blood` (timeout keys). `docs/CLI.md`, `docs/SPEC.md`, `README.md`, `site/src/data/status.ts`, `CHANGELOG.md`, and `schemas/` needed no change — no user-visible behavior changed. Per-task commits carry `Docs-Impact: none - ...` bodies.

## Self-Check: PASSED

- `src/db.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`, `src/db_outbox.blood`, `src/db_tests.blood` all exist on disk.
- Commits `b49a7a6`, `7de50ea`, `0963061` are ancestors of HEAD.
- `.planning/STATE.md` and `.planning/ROADMAP.md` were not touched.
