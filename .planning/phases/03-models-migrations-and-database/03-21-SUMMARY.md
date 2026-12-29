---
phase: 03
plan: 21
status: complete
subsystem: db
tags: [timeout, transaction, idle, lock, sqlite, postgres, sc9]
requires: []
provides:
  - "DbBridge.run_live_statement with real-clock statement deadline"
  - "bridge_check_deadline expiry to transaction_timeout / idle_timeout"
  - "postgres session timeout sql verified against live lane"
affects: [db, db_sqlite, db_postgres, conformance]
tech_stack:
  added: []
  patterns:
    - "real Clock.now() deadline measurement (Clock.Test step/advance in tests)"
    - "bridge overlay expiry rolls back all frames and releases the handle"
key_files:
  created:
    - ".planning/gate-evidence/03/timeout-2026-12-28.log"
  modified:
    - "src/db.blood"
    - "src/db_sqlite.blood"
    - "src/db_postgres.blood"
    - "src/db_tests.blood"
    - "tests/conformance/pg_conformance_tests.blood"
decisions:
  - "Live transaction deadlines use Clock.now() on the BridgeState overlay (03-19 decision), not a synthetic elapsed_ms."
  - "PG live lane keeps a large statement/lock budget; the 10 ms bound under test is a forced deadline for the slow-query measurement only."
metrics:
  duration: "single session"
  completed: "2026-12-28"
  tasks: 3
actuals:
  tokens: 9974
  tasks: 3
  commits: 3
plan_head_before: 6936090e4f6b0ea1c457289483700f5f1ecf98db
plan_head_after: 54a4c5615a315964e8ebbc2427a5bd125902f422
---

# Phase 03 Plan 21: Live slow-query and forgotten-transaction expiry Summary

Live `Db` timeouts are now enforced against real clock readings, not a
synthetic `elapsed_ms` parameter: `DbBridge.run_live_statement` measures
`std.sys.Clock.now()` around a live `SELECT 1` on the configured
SQLite file path or Postgres URL and fails typed `statement_timeout`;
`bridge_check_deadline` expires forgotten transactions with typed
`transaction_timeout` / `idle_timeout` and rolls back every open frame
so the handle is released.

## Tasks

| # | Task | Commit | Files |
|---|------|--------|-------|
| 1 | Live SQLite slow-query expiry + transaction/idle deadlines on both lanes | 78f5fc3 | src/db.blood, src/db_sqlite.blood, src/db_postgres.blood, src/db_tests.blood |
| 2 | Postgres transaction and idle deadline expiry | bb17328 | src/db_tests.blood |
| 3 | Opt-in PG timeout lane + prod zero-rejection coverage | 54a4c56 | tests/conformance/pg_conformance_tests.blood |

## Verification

- `blood check` — ok.
- `blood test --json src/db_tests.blood tests/conformance/pg_conformance_tests.blood`
  with `KARDIO_PG_URL` set: `picked=42, passed=42, failed=0`.
- `blood lint --json` — `count: 0`.
- Live proof (not hermetic only): file-backed `Db.Sqlite` slow-query,
  forgotten-transaction and idle tests, and the live `Db.Postgres`
  SC9 timeout lane — see `.planning/gate-evidence/03/timeout-2026-12-28.log`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `enforce_timeout` propagation in `check_live_statement`**
- **Found during:** Task 1
- **Issue:** `enforce_timeout` raises `DbError`; the new helper did not
  propagate it, so `blood check` rejected the definition.
- **Fix:** `enforce_timeout(...)?` in `src/db.blood`.
- **Commit:** 78f5fc3

**2. [Rule 1 - Bug] 10 ms server-side `statement_timeout` poisoning the PG test**
- **Found during:** Task 3
- **Issue:** A `statement_ms: 10` config applied `SET statement_timeout = '10'`
  to every live pool query, killing the lane's own queries.
- **Fix:** The live lane keeps a large statement/lock budget; the 10 ms
  bound is applied as a forced deadline only for the slow-query
  measurement. Live tests in `src/db_tests.blood` use the bridge lane
  for PG expiry, avoiding the same trap.
- **Commit:** 54a4c56

### Deferred (pre-existing, not introduced by 03-21)

- `postgres_live_flush_users` live begin/commit flush fails with generic
  `db_error` on a live `Db.Postgres` layer. Reproduced on unmodified
  `6936090` with a temporary debug test, so it is out of scope for
  this plan (see `deferred-items.md`). The SC9 test therefore proves
  handle release via rollback + a live non-transaction insert, not a
  second commit flush. The PG lane is otherwise proven live: slow
  query, forgotten transaction, idle, lock (`FOR UPDATE`).

## Docs-Impact

None — internal timeout enforcement, no CLI/API change. `docs/CLI.md`,
`docs/SPEC.md`, `site/src/data/status.ts`, `README.md` and
`templates/SKILLS.md` need no change; no public surface changed.

## Self-Check: PASSED

All created/modified files exist; commits 78f5fc3, bb17328, 54a4c56 are
ancestors of HEAD; verification above passed with `KARDIO_PG_URL` set.
