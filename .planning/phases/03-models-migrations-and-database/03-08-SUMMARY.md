---
phase: 03-models-migrations-and-database
plan: 08
subsystem: database
tags: [blood, db, unique-violation, lock-update, conformance, gap-closure]
status: complete
date: 2026-12-28
requires:
  - phase: 03
    provides: "Db bridge, Db.Memory / Db.Sqlite / Db.Postgres User CRUD, lock_update_with_state"
provides:
  - "bridge_email_taken and single-lock bridge_insert_user_checked / bridge_update_user_checked in src/db.blood"
  - "Db.Postgres and Db.Sqlite insert/update enforcing unique email under one lock acquisition"
  - "lock_update_with_state unlocking on every exit path and enforcing unique email excluding the row"
  - "Db.Memory insert/update/delete performing check, index lookup and mutation in one state.with block"
  - "Conformance duplicate-unique coverage for Db.Memory, Db.Sqlite and Db.Postgres"
affects: [03-09, phase-04]
actuals:
  tokens: 5952
  tasks: 3
  commits: 3
plan_head_before: 5e62e62
plan_head_after: 5651c60
tech-stack:
  added: []
  patterns:
    - "Checked bridge helpers returning Result<T, ValidationErrors> so state.with (which cannot propagate fails) does check-and-write in one lock acquisition"
    - "try/catch around validate + unique check in lock_update_with_state so unlock runs before re-propagating ValidationErrors"
key-files:
  created: []
  modified:
    - src/db.blood
    - src/db_postgres.blood
    - src/db_sqlite.blood
    - src/effects.blood
    - src/db_tests.blood
    - src/effects_tests.blood
    - tests/conformance/conformance_tests.blood
key-decisions:
  - "bridge_email_taken takes Vec<User> (borrowing parameter) and checked helpers clone-free pass s.users, so check and write stay on one BridgeState"
  - "Checked helpers return Result instead of failing, matching the existing state.with cannot-propagate-fails pattern used for lock-update and timeouts"
  - "Db.Memory insert/update/delete use Result-returning state.with blocks instead of two-lock check-then-act, removing stale-index races"
patterns-established:
  - "Single state.with check-and-write: uniqueness check, index lookup and mutation in one lock acquisition, never a separate read-then-write"
  - "Unlock before propagate: every lock_update_with_state exit path (validation, unique, not_found, success) releases the row lock"
requirements-completed: [MOD-05, MOD-07, DB-01, DB-02, DB-03, DX-02]
coverage:
  - id: D1
    description: "Db.Postgres insert/update enforce unique email under one lock acquisition, matching Db.Memory and Db.Sqlite"
    requirement: MOD-05
    verification:
      - kind: unit
        ref: "src/db_tests.blood#db postgres duplicate insert fails with unique_violation and leaves user_count unchanged"
        status: pass
      - kind: unit
        ref: "src/db_tests.blood#db postgres update to another email fails while updating to its own email succeeds"
        status: pass
      - kind: unit
        ref: "tests/conformance/conformance_tests.blood#conformance duplicate unique and missing record failures match on every backend"
        status: pass
    human_judgment: false
  - id: D2
    description: "lock_update_with_state unlocks on every exit path and enforces unique email excluding the updated row"
    requirement: DX-02
    verification:
      - kind: unit
        ref: "src/db_tests.blood#db sqlite lock_update second attempt after validation failure succeeds"
        status: pass
      - kind: unit
        ref: "src/db_tests.blood#db postgres lock_update second attempt after validation failure succeeds"
        status: pass
      - kind: unit
        ref: "src/db_tests.blood#db sqlite lock_update to a duplicate email fails unique_violation and leaves the row unchanged and unlocked"
        status: pass
      - kind: unit
        ref: "src/db_tests.blood#db postgres lock_update to a duplicate email fails unique_violation and leaves the row unchanged and unlocked"
        status: pass
    human_judgment: false
  - id: D3
    description: "Db.Memory insert/update/delete perform check, index lookup and mutation in a single lock acquisition"
    requirement: DB-02
    verification:
      - kind: unit
        ref: "src/effects_tests.blood#db memory duplicate insert and update to duplicate fail unique_violation and leaves count unchanged"
        status: pass
      - kind: unit
        ref: "tests/conformance/conformance_tests.blood#conformance duplicate unique and missing record failures match on every backend"
        status: pass
    human_judgment: false
duration: 8min
completed: 2026-12-28T08:57:59Z
---

# Phase 03 Plan 08: Unique-Email Parity and Lock Leak Fix Summary

**Shared `bridge_email_taken` checked helpers make Db.Postgres enforce unique email, `lock_update_with_state` unlocks on every exit path, and all three backends now do single-lock check-and-write — closing CR-01, CR-03, WR-01 and WR-11.**

## Performance

- **Duration:** ~8 min
- **Started:** 2026-12-28T08:50:29Z
- **Completed:** 2026-12-28T08:57:59Z
- **Tasks:** 3 completed
- **Files modified:** 7

## Accomplishments

- Added `bridge_email_taken(Vec<User>, email, exclude)` plus `bridge_insert_user_checked` / `bridge_update_user_checked` in `src/db.blood`; Db.Postgres and Db.Sqlite `insert_user`/`update_user` now validate, then check and write inside a single `state.with` block via the checked helpers (no separate pre-check lock, `sqlite_email_taken` removed).
- Rewrote `lock_update_with_state` so validation and the unique-email check (excluding the row) run in a `try` block whose `catch` unlocks before re-propagating `ValidationErrors`; success and `not_found` paths also unlock before returning/failing.
- Rewrote `Db.Memory` insert/update/delete so unique check, index lookup and mutation happen in one `state.with` block (update/delete no longer use a stale index from a second lock).
- Added regression tests: Db.Postgres duplicate insert / update own-vs-other email, second `lock_update` after a validation failure (SQLite + Postgres), duplicate-email `lock_update` leaving the row unchanged and unlocked (SQLite + Postgres), Db.Memory duplicate insert/update, and Db.Postgres in the conformance duplicate-unique test.

## Task Commits

1. **Task 1: Shared unique-email check and Db.Postgres enforcement** — `f4a37cf` (feat)
2. **Task 2: lock_update_with_state unlock on every exit path plus unique check** — `0ad32c8` (fix)
3. **Task 3: Single-lock check-and-write in Db.Memory (WR-01)** — `5651c60` (feat)

**Plan metadata:** this commit (`docs(03-08): complete ... plan`).

## Files Created/Modified

- `src/db.blood` — `bridge_email_taken`, `bridge_insert_user_checked`, `bridge_update_user_checked`; `lock_update_with_state` unconditional unlock + unique check.
- `src/db_postgres.blood` — `insert_user`/`update_user` via checked helpers in one `state.with`.
- `src/db_sqlite.blood` — `insert_user`/`update_user` via checked helpers in one `state.with`; removed `sqlite_email_taken`.
- `src/effects.blood` — `Db.Memory` insert/update/delete single-lock check-and-write.
- `src/db_tests.blood` — Db.Postgres duplicate/own-email tests; second-attempt and duplicate-email `lock_update` tests (SQLite + Postgres).
- `src/effects_tests.blood` — Db.Memory duplicate insert/update-to-duplicate test.
- `tests/conformance/conformance_tests.blood` — duplicate-unique test now also runs against `Db.Postgres`.

## Decisions Made

- Checked helpers return `Result<T, ValidationErrors>` rather than failing, because `state.with` closures cannot propagate `fails` — the same pattern already used for lock-update and statement timeouts. This keeps check and write in one lock acquisition.
- `bridge_email_taken` keeps the plan's `Vec<User>` signature; the parameter borrows, so callers pass `s.users` without a clone (initial `.clone()` was removed after `blood lint` reported `needless_clone` advice).
- `Db.Memory` insert/update return `Result` from the single `state.with` block so the unique check can be reported without a second lock or a sentinel value.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- `blood lint --json` initially reported 2 `needless_clone` advice findings on the checked helpers; removed the `.clone()` calls and re-verified `count: 0`.
- Full `blood test` fails with the same 7 pre-existing failures as a clean baseline checkout at `5e62e62` (680/687 passed, 7 failed — all in `src/cli/*` generated/workspace fixture tests, unrelated to this plan). This run: 687/694 passed, 7 failed, 1 skipped (opt-in PG live lane), with the 7 new tests all passing. `blood check` and `blood lint --json` (`count: 0`) pass.

## Verification

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood test --json src/db_tests.blood` (Task 1) | 19 passed, 0 failed |
| `blood test --json src/db_tests.blood` (Task 2) | 23 passed, 0 failed |
| `blood test --json src/effects_tests.blood src/db_tests.blood tests/conformance/conformance_tests.blood` (Task 3) | 41 passed, 0 failed |
| `blood test` (full) | 687 passed, 7 failed (pre-existing, baseline-identical), 1 skipped |
| `blood lint --json` | `{"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |

Docs impact: none — no CLI command, flag, exit code, output, or public API changed; behaviour now matches the documented unique-email parity in `tests/conformance/SUBSET.md`. No `docs/*`, `templates/*`, `site/*` or `schemas/` change was needed.

## Known Stubs

None.

## Threat Flags

None beyond the mitigations implemented: T-03-21 (`lock_update_with_state` unlock + unique check excluding the row) and T-03-22 (shared `bridge_email_taken` single-lock check in Db.Postgres insert/update). No new network/auth surface added.

## Next Phase Readiness

- CR-01, CR-03, WR-01 and WR-11 are closed for the deterministic bridge layers; unique-email and lock-update behaviour is now parity-tested across all three backends.
- Live `sql`/`pg` wiring (03-07 decision: feasible) remains for the later plans in this phase; the deterministic bridge still stands in for live layers.

## Self-Check: PASSED

- All 7 modified files exist and contain the new helpers/tests (verified by `blood check`/`blood test`).
- Task commits `f4a37cf`, `0ad32c8`, `5651c60` are ancestors of `HEAD`.
- `blood lint --json` reports `count: 0`; targeted test runs pass.
- `STATE.md` and `ROADMAP.md` were intentionally not updated (orchestrator owns those, per dispatch instructions).

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
