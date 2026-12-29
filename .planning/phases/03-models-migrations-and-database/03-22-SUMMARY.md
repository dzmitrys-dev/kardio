---
phase: 03-models-migrations-and-database
plan: 22
status: complete
subsystem: database / conformance / verification
tags: [conformance, postgres, lock_update, rollback, signing-key, timeout, CR-01..CR-05]
dependency_graph:
  requires:
    - phase: 03-16
      provides: parse_db_config_text / select_db_layer (CR-05)
    - phase: 03-17
      provides: live DbMigrateLive.apply_down rollback (CR-03)
    - phase: 03-18
      provides: full-tuple composite-PK generation (CR-04)
    - phase: 03-19
      provides: live transaction overlay and lock_update (CR-01)
    - phase: 03-20
      provides: HKDF signing-key derivation, fail-closed (CR-02)
    - phase: 03-21
      provides: real-clock timeout expiry (SC9)
  provides:
    - all 9 Phase 3 success criteria re-verified on live evidence
    - parsed-[db]-config file-backed conformance lane with live rollback
    - live Db.Postgres transaction rollback and commit-flush proof
    - built-binary db rollback --db postgres proof
    - fixed postgres_live_flush_users / postgres_live_flush_model OVERRIDING placement
  affects:
    - tests/conformance/conformance_tests.blood
    - tests/conformance/pg_conformance_tests.blood
    - src/db_postgres.blood
    - .planning/phases/03-models-migrations-and-database/03-VERIFICATION.md
    - README.md, CHANGELOG.md, ROADMAP.md, site/src/data/status.ts
tech_stack:
  added: []
  patterns:
    - "live lane isolation: BLOOD_TEST_COHORT=0 for pg_conformance (commit flush deletes all rows then re-inserts the overlay snapshot, so parallel cohorts race on the shared live users table)"
    - "clean DB precondition for pg conformance: drop users + schema_migrations so sql.migrate is not skipped"
key_files:
  created:
    - ".planning/phases/03-models-migrations-and-database/03-22-SUMMARY.md"
  modified:
    - tests/conformance/conformance_tests.blood
    - tests/conformance/pg_conformance_tests.blood
    - src/db_postgres.blood
    - .planning/gate-evidence/03/conformance-2026-12-28.log
    - .planning/gate-evidence/03/pg-two-process-2026-12-28.log
    - .planning/gate-evidence/03/timeout-2026-12-28.log
    - .planning/phases/03-models-migrations-and-database/03-VERIFICATION.md
    - README.md
    - CHANGELOG.md
    - ROADMAP.md
    - site/src/data/status.ts
decisions:
  - "Task 4 checkpoint:decision auto-selected claim-only-on-live-evidence: 9/9 claimed only because CR-01..CR-05 each have recorded live Db-layer / built-binary proof in the gate-evidence logs. The claim-on-hermetic option was rejected (it repeats the 03-15 bridge-as-live error)."
  - "Live PG conformance runs serially (BLOOD_TEST_COHORT=0) on a clean DB; the plan's plain `blood test` verify would race on the shared live users table. Recorded in pg-two-process log."
  - "MOD-02, MOD-05 and DB-02 re-verified by reference against the existing conformance suite in Task 1 (no new coverage added); stated explicitly in 03-VERIFICATION.md."
metrics:
  duration: "~2h (two sessions)"
  completed: 2026-12-29
  tasks: 4
  commits: 3
  plan_head_before: bfd9cc4
  plan_head_after: 8410956
actuals:
  tokens: 38000
  tasks: 4
  commits: 3
---

# Phase 03 Plan 22: Final Re-Verification Summary

All 9 Phase 3 success criteria re-verified against gap plans 03-16..03-21 with live evidence; CR-01..CR-05 each closed on a real `Db` layer or built-binary run. Phase 3 is now honestly claimable as 9/9.

## Tasks

| Task | Name | Commit | Result |
|---|---|---|---|
| 1 | All-backend conformance against fixed live layers | `5873b64` | New parsed-[db]-config file-backed SQLite conformance test (live rollback + outbox dedupe); conformance 45/45, lint 0 |
| 2 | Live PostgreSQL two-connection lock and rollback proofs | `a42dac6` | Serial PG lane 9/9; built-binary `db rollback --db postgres` proof; `postgres_live_flush_users` OVERRIDING fix |
| 3 | Re-verify all 9 truths and update docs honestly | `8410956` | `03-VERIFICATION.md` re-scored 9/9; README/CHANGELOG/ROADMAP/status updated on live evidence |
| 4 | Decide whether Phase 3 may be claimed passed (9/9) | (decision, no commit) | Auto-selected `claim-only-on-live-evidence`; verify greps all pass |

## Verification

- `blood check` — exit 0.
- Conformance: `blood test --json tests/conformance/conformance_tests.blood src/db_tests.blood` — 45/45 passed.
- Live PG (clean DB, `BLOOD_TEST_COHORT=0`, `KARDIO_PG_URL` set): `blood test --json tests/conformance/pg_conformance_tests.blood` — 9/9 passed, including two-connection FOR UPDATE, live rollback, live commit flush, timeout lane.
- Built binary: `db migrate --db postgres --json` → `{"applied_now":["0001"]}`; `db rollback --db postgres --json` → `{"rolled_back":["0001"]}`; table dropped, ledger emptied.
- `blood lint --json` — `count: 0`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `OVERRIDING SYSTEM VALUE` emitted after `VALUES` in both PG flush builders**
- **Found during:** Task 2 (live `Db.Postgres` commit flush)
- **Issue:** `postgres_live_flush_users` and `postgres_live_flush_model` built `INSERT ... VALUES (...) OVERRIDING SYSTEM VALUE RETURNING id`, which PostgreSQL rejects with `syntax error at or near "OVERRIDING"` (`sql.Error.Syntax`). The deferred `postgres_live_flush_users` bug from 03-21 was reproduced and root-caused this way.
- **Fix:** Emit `OVERRIDING SYSTEM VALUE` before `VALUES` in both builders in `src/db_postgres.blood`.
- **Files modified:** `src/db_postgres.blood`
- **Commit:** `a42dac6`

**2. [Rule 3 - Blocking issue] New PG tests flagged `conditional_assert` by lint**
- **Found during:** Task 2
- **Issue:** The two new tests had no unconditional checks, so `blood lint` reported 2 warnings.
- **Fix:** Added the same unconditional shape asserts used by the other PG tests (`postgres_users_migrations`, `postgres_session_sql`).
- **Commit:** `a42dac6`

### Other deviations

- **Serial cohort required:** The plan's Task 2 verify runs `blood test --json tests/conformance/pg_conformance_tests.blood` without `BLOOD_TEST_COHORT=0`. Parallel cohorts race on the shared live `users` table because a `Db.Postgres` commit flush deletes all rows and re-inserts the overlay snapshot; the live lane was run serially (9/9) and this is recorded in the gate log. Without a clean DB (drop `users` + `schema_migrations`), `sql.migrate` is skipped and live tests fail — also recorded.
- **Full-suite gate not fully green:** `blood test` is 767/774. The same 7 failures exist at `bfd9cc4` before 03-22 (771 picked, 764 passed, 7 failed) in generated-app/workspace tests (`src/cli/new_tests.blood`, `src/cli/workspace_tests.blood`, `src/cli/http_helpers_tests.blood`, `src/cli/templates_tests.blood`). Pre-existing and unrelated to CR-01..CR-05; disclosed in `03-VERIFICATION.md` and CHANGELOG. The Task 3 verify's `blood test` therefore does not pass as written — recorded honestly, not hidden.
- **Deferred items recorded, not fixed:** `db rollback` leaves the `sql.migrate` `schema_migrations` row, so re-migrate after rollback reports `applied_now` without recreating the table until `schema_migrations` is cleared (observed Task 2). WR-08, IN-01..IN-05 remain info/non-blocking follow-ups. Deferred phase items: Page view (Phase 5), admin rendering (Phase 10), seeds/factories (Phase 7), upsert/count (Phase 4).

## Known Stubs

None.

## Threat Flags

None new. The docs-status claim gate (T-03-41) was enforced: 9/9 is claimed only on recorded live evidence in the gate-evidence logs.

## Self-Check: PASSED

- All created/modified files exist; commits `5873b64`, `a42dac6`, `8410956` are ancestors of HEAD.
- Gate-evidence logs contain `live pg proven: two-connection FOR UPDATE` and `live pg proven: rollback down SQL executed`; no `not-proven` string.
- `03-VERIFICATION.md` frontmatter: `status: passed`, `score: 9/9`, `gaps_remaining: []`.
