---
phase: 03-models-migrations-and-database
plan: 17
status: complete
subsystem: database migrations / CLI
tags: [db rollback, DbMigrateLive, sql.exec_script, numeric ordering, db diff, db squash, WR-06, WR-07, WR-09, CR-03]
dependency_graph:
  requires:
    - phase: 03-15
      provides: live DbMigrateLive.apply_pending / db_pending_sql_migrations and ledger-only db_rollback
  provides:
    - DbMigrateLive.apply_down / db_apply_down_sql executing verified down SQL in reverse numeric order before ledger persist
    - numeric migration ordering and applied dedup (0001 == 1)
    - db_diff_with_files reachable from the diff arm; db_squash using the configured dialect with newline-separated contents and save-before-delete
  affects:
    - bin/kardio.blood db rollback / diff / squash arms
    - src/cli/dbcmd.blood rollback, ordering, diff and squash paths
tech_stack:
  added: []
  patterns:
    - "verify-all-first, then live execution, then ledger persist: db_rollback checksums every targeted down file before calling DbMigrateLive.apply_down, which only then allows db_save_ledger"
    - "down SQL runs via sql.exec_script in descending numeric version order, not sql.migrate (up-only)"
    - "numeric version key (digit-only parse) for file listing, pending mapping, migrate plan and applied dedup; lexicographic only as a non-numeric fallback"
key_files:
  created: []
  modified:
    - src/cli/dbcmd.blood
    - bin/kardio.blood
    - src/cli/dbcmd_tests.blood
decisions:
  - "Task 1: db_apply_down_sql sorts by numeric version descending and executes each down via sql.exec_script; DbMigrateLive gains apply_down on Sqlite, Postgres and a hermetic Memory lane; db_rollback now needs DbMigrateLive and executes before persisting. The bin rollback arm mirrors migrate: postgres requires KARDIO_PG_URL (typed failure, ledger untouched), sqlite provides DbMigrateLive.Sqlite."
  - "Task 2: db_list_files, db_pending_sql_migrations, db_pending_versions and the db_migrate plan sort by parsed numeric version; db_is_applied / db_applied_entry dedup by numeric key (0001 == 1). sorted_strings in output.blood is left untouched — it is a generic helper, not a filename sort."
  - "Task 3: the diff arm calls db_diff_with_files with db_load_migration_files so changed entries reach the binary; db_squash takes the configured dialect; WR-09 joins contents with a trailing newline per file and saves the ledger before deleting superseded files."
requirements-completed: [MIG-01, MIG-02, MOD-06, MOD-04]
coverage:
  - id: D1
    description: "kardio db rollback executes verified down SQL in reverse numeric order through the live lane before persisting the ledger"
    requirement: MIG-01
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db apply down sql executes in reverse numeric version order"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db rollback executes down SQL before persisting ledger: bad down SQL leaves ledger untouched"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db rollback --to rolls back multiple migrations in reverse order through the live lane"
        status: pass
    human_judgment: false
  - id: D2
    description: "Migration ordering and applied dedup are numeric end-to-end (2 before 10, 0002 before 0010, 0001 == 1)"
    requirement: MIG-01
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db pending sql migrations sort numerically and dedup 0001 vs 1"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db load migration files sorts by numeric version, 0002 before 0010"
        status: pass
    human_judgment: false
  - id: D3
    description: "db diff reports changed entries via loaded files and db_squash uses the configured dialect with newline-separated, save-before-delete output"
    requirement: MOD-06
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db diff with loaded files reports changed via the binary arm path and honours dialect"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db squash separates files with newlines and saves the ledger before deleting old files"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db squash accepts the configured postgres dialect"
        status: pass
    human_judgment: false
actuals:
  tokens: 11836
  tasks: 3
  commits: 3
  plan_head_before: 92dc539dea7adf9ae9b3a0ff3a32a8f4ee95980c
  plan_head_after: a4439f7a5789f68ebd8cba61d29ae295c224ab88
duration: 25 min
completed: 2026-12-28T18:21:53Z
status: complete
---

# Phase 3 Plan 17: Live Rollback, Numeric Ordering, Diff/Squash Reachability Summary

**`kardio db rollback` now executes verified down SQL in reverse numeric order through the live `DbMigrateLive` lane before persisting the ledger, migration ordering/dedup are numeric, and `db diff`/`db squash` reach the typed changed path with the configured dialect (CR-03, WR-06, WR-07, WR-09 closed).**

## Performance

- **Duration:** 25 min
- **Started:** 2026-12-28T17:56:52Z
- **Completed:** 2026-12-28T18:21:53Z
- **Tasks:** 3
- **Files modified:** 3

## Accomplishments

- Added `DbMigrateLive.apply_down` and `db_apply_down_sql`: verified down SQL is executed via `sql.exec_script` sorted by numeric version descending (10, 2, 1 — not lexicographic), on the same `sql.Db` lane as `apply_pending`. `db_rollback` is now verify-all-first, then live execution, then ledger persist; a checksum failure or bad down SQL leaves the in-memory state and the on-disk ledger untouched. The bin rollback arm mirrors migrate: Postgres requires `KARDIO_PG_URL` (typed `kardio::db::migration_failed`, ledger untouched), SQLite provides `DbMigrateLive.Sqlite`.
- Fixed migration ordering and dedup: `db_list_files`, `db_pending_sql_migrations`, `db_pending_versions` and the `db_migrate` plan sort by parsed numeric version; `db_is_applied`/`db_applied_entry` dedup by numeric key, so applied `0001` matches file `1`.
- Made `db diff` reachable: the bin arm calls `db_diff_with_files` with `db_load_migration_files`, so `db_diff_typed` `changed` entries are reported. `db_squash` takes the configured dialect instead of hardcoded `sqlite`, joins up/down contents with a trailing newline per file (WR-09), and persists the new ledger before deleting superseded files.

## Task Commits

1. **Task 1: Tracer live rollback lane — verified down SQL before ledger** - `b29c0e3` (feat)
2. **Task 2: Numeric migration ordering and applied dedup (WR-07)** - `1660caf` (feat)
3. **Task 3: Reachable db diff changed and squash dialect + WR-09** - `a4439f7` (feat)

**Plan metadata:** (this SUMMARY commit)

## Files Created/Modified

- `src/cli/dbcmd.blood` - `db_apply_down_sql` + `db_sort_down_desc`, `DbMigrateLive.apply_down` on Sqlite/Postgres/Memory, `db_rollback` verify-execute-persist rework, numeric sort keys and dedup, `db_squash` dialect + `db_join_sql_contents` + save-before-delete.
- `bin/kardio.blood` - rollback arm provides the live lane like migrate (Postgres `KARDIO_PG_URL` required); diff arm uses `db_diff_with_files` with loaded files; squash arm passes `dialect`.
- `src/cli/dbcmd_tests.blood` - `dbt_rollback_memory` helper (all rollback tests now run through the Memory lane), reverse-order down-SQL, bad-down-SQL ledger-untouched, multi-migration reverse rollback, numeric ordering/dedup, diff-changed dialect, squash newline/ledger-order and postgres-dialect tests.

## Decisions Made

- Down SQL runs via `sql.exec_script`, not `sql.migrate`: `sql.migrate` is up-only and would record the down version as applied in the SQL ledger. `db_apply_down_sql` owns the descending sort, so both the service lanes and `db_rollback` get reverse order without duplicating it.
- `DbMigrateLive.Memory` is the hermetic test lane (in-memory SQLite, `DROP TABLE IF EXISTS` succeeds, bad SQL fails typed), so existing rollback tests exercise execution-before-persist without a project-root file database.
- `sorted_strings` in `src/cli/output.blood` was left alone: it is a generic helper used by many callers; the numeric sort lives in `db_list_files` where migration filenames are parsed.
- Docs impact: none — no CLI command, flag, exit code or output shape changed; the fixes are internal correctness for already-documented `db rollback`/`diff`/`squash` behavior. `docs/CLI.md`, `README.md`, `templates/SKILLS.md` and schemas need no change. `STATE.md`/`ROADMAP.md` were not updated (orchestrator-owned per dispatch).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed `db_sort_down_desc` ownership (`move` parameter, `downs.clone()` at the call)**
- **Found during:** Task 1 (`blood check`)
- **Issue:** `downs.sort_by` on a read-borrow parameter failed `cannot_mutate_immutable_borrow` / `view_escapes`; making the parameter `move` then failed at the three live-lane call sites.
- **Fix:** `db_sort_down_desc` takes `move downs`; `db_apply_down_sql` passes `downs.clone()` (keeping the service signature a read borrow). Same pattern as `sorted_strings`.
- **Files modified:** `src/cli/dbcmd.blood`
- **Verification:** `blood check` ok; dbcmd tests 26/26.
- **Committed in:** `b29c0e3` (part of Task 1 commit)

**2. [Rule 1 - Bug] Replaced `let mut` locals with `let`**
- **Found during:** Task 2 (`blood check` load error: `let mut` removed in Blood 0.0.25)
- **Issue:** `let mut all_numeric` and `let mut sorted_plan` failed to parse.
- **Fix:** Plain `let` (locals are mutable until borrowed); `sorted_plan` sorts in place as a local.
- **Files modified:** `src/cli/dbcmd.blood`
- **Verification:** `blood check` ok; dbcmd tests 28/28.
- **Committed in:** `1660caf` (part of Task 2 commit)

**3. [Rule 1 - Bug] Fixed Task 3 dialect test expectation**
- **Found during:** Task 3 (dbcmd test failure, `pg changed: widgets.id,widgets.ratio`)
- **Issue:** The test expected only `widgets.ratio` changed under Postgres, but `parse_fields` auto-adds `id:u64`, and the file uses `INTEGER` for both columns — Postgres expects `BIGINT` for both.
- **Fix:** Asserted `["widgets.id", "widgets.ratio"]` for the Postgres dialect (and `changed.is_empty()` for SQLite), which is the correct dialect proof.
- **Files modified:** `src/cli/dbcmd_tests.blood`
- **Verification:** dbcmd tests 31/31.
- **Committed in:** `a4439f7` (part of Task 3 commit)

---

**Total deviations:** 3 auto-fixed (3 bugs)
**Impact on plan:** All auto-fixes necessary for compilation/test correctness; no scope change. No auth gates. No stubs introduced.

## Issues Encountered

None beyond the deviations above. Final verification: `blood check` ok, `blood test --json src/cli/dbcmd_tests.blood` 31/31 passed, `blood lint --json` count 0, `blood build kardio.cli.main -o /tmp/opencode/kardio-gap-bin` ok.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

CR-03 is closed: rollback executes verified down SQL live (SQLite/Postgres lanes in the bin, Memory lane in tests) before the ledger is persisted. WR-06, WR-07 and WR-09 are fixed in the same files. Remaining Phase 3 gaps (CR-01 live transactions, CR-02 signing key, CR-04 composite-PK generation) are out of this plan's scope and tracked separately. `STATE.md`/`ROADMAP.md` were not updated (orchestrator-owned per dispatch).

## Self-Check: PASSED

Created files exist (SUMMARY.md); commits `b29c0e3`, `1660caf`, `a4439f7` are ancestors of HEAD; `blood check` ok, dbcmd tests 31/31, `blood lint --json` count 0, built binary exists at `/tmp/opencode/kardio-gap-bin`. No `STATE.md`/`ROADMAP.md` modifications; no `@kardio.*` or `@derive(kardio.Table)` added in the plan files.

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
