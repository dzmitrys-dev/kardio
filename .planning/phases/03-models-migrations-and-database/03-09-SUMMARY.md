---
phase: 03-models-migrations-and-database
plan: 09
subsystem: database
tags: [blood, db, migrations, dbcmd, parser, drift, corrupt-ledger, rollback, diff, gap-closure]
status: complete
date: 2026-12-28
requires:
  - phase: 03
    provides: "dbcmd migration ledger, db_status/db_migrate/db_rollback/db_diff, compute_drift (03-04)"
provides:
  - "Depth-zero db_parse_create_table: CHECK, VARCHAR(255), DECIMAL(10,2) and composite PRIMARY KEY migrations parse without truncation"
  - "db_status ok derived from drift.is_empty(), agreeing with db_status_exit_code"
  - "Typed CliError errors for corrupt ledger (kardio::db::corrupt_ledger) and non-UTF-8 files (kardio::db::corrupt_file); only absent files mean empty state"
  - "Numeric db_rollback --to with kardio::db::invalid_version / kardio::db::unknown_target, and verify-all-before-mutate db_migrate/db_rollback"
  - "Deduped db_diff on qualified table.column entries, with db_diff_with_files merging db_diff_typed into changed"
affects: [03-10, 03-13, phase-04]
actuals:
  tokens: 10338
  tasks: 3
  commits: 3
plan_head_before: 65247105c1a3324c6d815e0939577b970c77f345
plan_head_after: 54fc18f
tech-stack:
  added: []
  patterns:
    - "db_read_text_result -> Result<Option<str>, CliError>: absence is .Ok(.None), non-UTF-8 is a typed CliError, so callers never mistake corrupt input for empty state"
    - "Verify-all-before-mutate: collect checksums, parses and down files into a plan, apply to a fresh state copy, then assign and persist once"
    - "Numeric version parsing via db_parse_version_u64: digit-only strings, padded or unpadded, compared as u64"
key-files:
  created: []
  modified:
    - src/cli/dbcmd.blood
    - src/cli/dbcmd_tests.blood
key-decisions:
  - "db_parse_version_u64 accepts both zero-padded (0001) and unpadded (9, 10) digit strings and compares numerically, so --to 9 rolls back 10; only non-numeric/empty forms fail with invalid_version (the 9-vs-10 test in the plan requires unpadded forms to parse)"
  - "db_diff keeps its existing 4-argument signature as a wrapper delegating to db_diff_with_files (empty files), so callers that have not loaded migration files keep working; db_squash now uses db_diff_with_files with its already-loaded files"
  - "db_load_ledger / db_load_migration_files / db_load_models / db_validate / db_rollback all route through db_read_text_result, so a corrupt file fails instead of becoming an empty string or an empty ledger"
patterns-established:
  - "Only absence means empty: read failures are typed CliErrors, never silently treated as empty input"
  - "Verify all before mutating: no partial in-memory state survives a checksum failure in db_migrate or db_rollback"
requirements-completed: [MIG-01, MIG-02, MOD-04, MOD-06]
coverage:
  - id: D1
    description: "Nested-paren migrations (CHECK, VARCHAR(255), DECIMAL(10,2), composite PRIMARY KEY) parse fully via db_parse_create_table / db_migration_columns"
    requirement: MIG-01
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db_parse_create_table returns all columns for nested-paren CHECK, VARCHAR, DECIMAL and composite PRIMARY KEY"
        status: pass
    human_judgment: false
  - id: D2
    description: "db_status ok is false exactly when drift is non-empty, and db_status_exit_code returns 1"
    requirement: MOD-06
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db status ok is false exactly when drift is non-empty"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db status drift reports missing and extra columns and exits 1 via compute_drift"
        status: pass
    human_judgment: false
  - id: D3
    description: "Corrupt ledger JSON and non-UTF-8 migration/ledger files fail with typed CliError; absent files return empty state"
    requirement: MIG-02
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db load ledger fails on corrupt JSON and non-UTF-8, absent is empty"
        status: pass
    human_judgment: false
  - id: D4
    description: "db_rollback --to compares numerically (9 vs 10), errors on unknown/invalid targets, and verifies all down files before mutating; db_migrate leaves state unmutated on checksum failure"
    requirement: MOD-04
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db rollback --to compares versions numerically, 9 vs 10"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db rollback verifies all down files before mutating state"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db migrate checksum failure mid-run leaves state unmutated"
        status: pass
    human_judgment: false
  - id: D5
    description: "db_diff dedupes on qualified table.column entries and reports a changed type exactly once via db_diff_with_files"
    requirement: MOD-06
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db diff dedupes on qualified entries and reports changed type once"
        status: pass
    human_judgment: false
duration: 27min
completed: 2026-12-28T09:33:12Z
---

# Phase 03 Plan 09: Migration Parser, Status and Corrupt-Ledger Fixes Summary

**Depth-zero parser, honest `db_status` ok, typed corrupt-ledger errors, numeric rollback, deduped `db_diff` and verify-before-mutate migrate/rollback in `src/cli/dbcmd.blood` — closing CR-04, CR-05, CR-06, WR-05, WR-06 and WR-13.**

## Performance

- **Duration:** ~27 min
- **Started:** 2026-12-28T09:06:34Z
- **Completed:** 2026-12-28T09:33:12Z
- **Tasks:** 3 completed
- **Files modified:** 2

## Accomplishments

- Rewrote the body extraction in `db_parse_create_table` to scan from `body_start` tracking parenthesis depth starting at 1, taking the body up to the `)` that returns depth to 0 instead of the first `)`. CHECK, `VARCHAR(255)`, `DECIMAL(10,2)` and composite `PRIMARY KEY (...)` migrations now return every column in declaration order.
- Made `db_status` compute `drift` before constructing the literal and set `ok: drift.is_empty()`, so `ok` agrees with `db_status_exit_code`.
- Introduced `db_read_text_result -> Result<Option<str>, CliError>`: a missing file returns `.Ok(.None)`, a non-UTF-8/unreadable file returns `.Err` with `kardio::db::corrupt_file` naming the path. `db_load_ledger` now fails with `kardio::db::corrupt_ledger` on bad JSON instead of returning a fresh empty ledger; only an absent ledger returns empty state. Updated `db_load_migration_files`, `db_load_models`, `db_rollback` and `db_validate` to the result form.
- Rewrote `db_rollback` with numeric version parsing (`db_parse_version_u64`): `--to` and every applied version are parsed as u64, non-numeric forms fail with `kardio::db::invalid_version`, unknown targets fail with `kardio::db::unknown_target`, and the default (no `--to`) picks the greatest numeric version. All down files and checksums are verified before any mutation, then the new state is assigned and persisted once.
- Rewrote `db_migrate` verify-all-first: every applied checksum is checked and every pending file's checksum/parse collected before mutating, so a checksum failure leaves the caller's state unmutated.
- Deduped `db_diff` on the qualified `table.column` entry string instead of the bare column name, and added `db_diff_with_files` which merges `db_diff_typed` into `DbDiffReport.changed`; `db_diff` delegates to it with no files, and `db_squash` now uses `db_diff_with_files`.
- Added 7 new `dbcmd` tests (nested-paren parser, drift ok, corrupt ledger / non-UTF-8, 9-vs-10 rollback, unknown/invalid targets, verify-before-mutate for rollback and migrate, deduped diff + changed exactly once). Targeted suite: 20 passed, 0 failed (was 13).

## Task Commits

1. **Task 1: Depth-zero closing parenthesis in db_parse_create_table** — `285318d` (feat)
2. **Task 2: db_status ok from drift and typed corrupt-ledger errors** — `30d4244` (feat)
3. **Task 3: Numeric rollback targets, db_diff dedupe, verify-before-mutate** — `54fc18f` (feat)

## Files Created/Modified

- `src/cli/dbcmd.blood` — depth-zero parser; `db_read_text_result` / `db_text_from_result`; typed corrupt-file / corrupt-ledger errors; `ok: drift.is_empty()`; `db_parse_version_u64`; numeric, verify-before-mutate `db_rollback` and `db_migrate`; deduped `db_diff` / `db_diff_with_files`.
- `src/cli/dbcmd_tests.blood` — nested-paren, drift-ok, corrupt-ledger / non-UTF-8, numeric rollback, verify-before-mutate, and deduped-diff tests.

## Decisions Made

- `db_parse_version_u64` accepts both zero-padded (`0001`) and unpadded (`9`, `10`) digit strings and compares numerically, so `--to 9` rolls back `10`; only non-numeric or empty forms fail with `kardio::db::invalid_version`. The plan's "reject non-zero-padded forms" wording conflicts with its own 9-vs-10 ordering test, so unpadded forms parse numerically while non-numeric forms are rejected.
- Kept the existing 4-argument `db_diff` signature as a wrapper delegating to `db_diff_with_files` (empty files), so existing callers keep working; `db_squash` uses `db_diff_with_files` with its already-loaded files. No caller in this phase needed a signature change.
- `db_read_text_result` converts both `std.Malformed` and `std.sys.IoError` from the read into a `kardio::db::corrupt_file` `CliError`, while absence stays `.Ok(.None)`. `db_load_ledger` distinguishes corrupt JSON (`kardio::db::corrupt_ledger`) from corrupt/non-UTF-8 bytes (`kardio::db::corrupt_file`).
- `VARCHAR(255)` / `DECIMAL(10,2)` parse as the full `sql_type` token (existing space-split behaviour, preserved); the parser fix is body extraction only, so the new test asserts `VARCHAR(255)` / `DECIMAL(10,2)` exactly.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected test expectation for `sql_type` of parenthesised types**
- **Found during:** Task 1
- **Issue:** The new nested-paren test first asserted `sql_type == "VARCHAR"` / `"DECIMAL"`, but the existing depth-aware segment splitting splits on spaces only, so the parsed type is the full `VARCHAR(255)` / `DECIMAL(10,2)` token.
- **Fix:** Updated the test to assert the actual `VARCHAR(255)` / `DECIMAL(10,2)` tokens; column names and count (the plan's criterion) are unchanged.
- **Files modified:** `src/cli/dbcmd_tests.blood`
- **Verification:** `blood test --json src/cli/dbcmd_tests.blood` — 14 passed.
- **Committed in:** `285318d` (part of Task 1 commit)

**2. [Rule 3 - Blocking] Compiler/lint cleanups while wiring the result form**
- **Found during:** Task 2
- **Issue:** `blood check` rejected the unreachable `_ => ?` catch arm in `db_read_text_result`, an unhandled `CliError` in `db_text_from_result`, and the test helper `dbt_migrate_error_code` needed `CliError` in its `fails` clause; `fail e` on a match binder borrowed past scope.
- **Fix:** Removed the unreachable arm, added `fails { CliError }` to the helper, added `CliError` to the test helper, and replaced `fail e` with a field-cloned `CliError` literal.
- **Files modified:** `src/cli/dbcmd.blood`, `src/cli/dbcmd_tests.blood`
- **Verification:** `blood check` ok, targeted tests 16 passed, `blood lint --json` count 0.
- **Committed in:** `30d4244` (part of Task 2 commit)

**3. [Rule 3 - Blocking] Lint / type fixes in the numeric rollback rewrite**
- **Found during:** Task 3
- **Issue:** `blood check`/`blood lint` rejected `let mut`, `u8`/`u64` mismatch in version accumulation, `??` precedence, and three needless `.clone()` calls.
- **Fix:** Used plain `let`, `(ch - 48u8).to_u64()`, parenthesised `(parsed_versions.get_cloned(idx) ?? 0)`, and removed the flagged clones.
- **Files modified:** `src/cli/dbcmd.blood`, `src/cli/dbcmd_tests.blood`
- **Verification:** `blood check` ok, targeted tests 20 passed, `blood lint --json` count 0.
- **Committed in:** `54fc18f` (part of Task 3 commit)

---

**Total deviations:** 3 auto-fixed (1 bug, 2 blocking)
**Impact on plan:** All auto-fixes necessary for correctness/compilation; no scope creep. The two documented interpretation choices (unpadded numeric versions parse; `db_diff` wrapper kept) are recorded under Decisions Made.

## Issues Encountered

- Full `blood test` still fails with the same 7 pre-existing failures as a clean baseline checkout at `6524710` (HEAD~3, verified in a detached worktree: 0/7 passed there, identical failure names). This run: 694 passed, 7 failed, 1 skipped (opt-in PG live lane), picked 701. The 7 new `dbcmd` tests all pass, and `blood check` / `blood lint --json` (`count: 0`) pass. The 7 failures are the known `src/cli/*` generated/workspace fixture tests plus the phase-2 acceptance gate, unrelated to this plan. **Not all-green** — reported honestly; do not claim a clean full suite.
- Docs impact: none — no CLI command, flag, exit code, output shape, or public API changed except `db status` `ok` now agrees with the drift exit code (already documented behaviour). No `docs/*`, `templates/*`, `site/*` or `schemas/` change was needed. Per AGENTS.md, each task commit body states `Docs-Impact: none - <reason>`.

## Verification

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood test --json src/cli/dbcmd_tests.blood` (Task 1) | 14 passed, 0 failed |
| `blood test --json src/cli/dbcmd_tests.blood` (Task 2) | 16 passed, 0 failed |
| `blood test --json src/cli/dbcmd_tests.blood` (Task 3) | 20 passed, 0 failed |
| `blood test` (full) | 694 passed, 7 failed (pre-existing, baseline-identical), 1 skipped |
| `blood lint --json` | `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |

## Known Stubs

None.

## Threat Flags

None beyond the mitigations implemented: T-03-23 (corrupt ledger now fails with `kardio::db::corrupt_ledger`), T-03-24 (depth-zero parser), T-03-25 (`db_status.ok` derived from drift). No new network, auth or file-access surface added; `db_read_text_result` only changes error handling on existing reads.

## Next Phase Readiness

- CR-04, CR-05, CR-06, WR-05, WR-06 and WR-13 are closed for the `dbcmd` library; `db_migrate` / `db_rollback` / `db_diff` / `db_status` integrity behaviour is regression-tested.
- `db_diff`'s 4-argument signature is preserved as a wrapper, so 03-13's dispatch can call `db_diff` as written and use `db_diff_with_files` where it loads migration files.
- The 7 pre-existing full-suite failures remain open (baseline-identical) and are not fixed by this plan.

## Self-Check: PASSED

- `src/cli/dbcmd.blood` and `src/cli/dbcmd_tests.blood` exist with the new helpers/tests (verified by `blood check`/`blood test`).
- Task commits `285318d`, `30d4244`, `54fc18f` are ancestors of `HEAD`.
- `blood lint --json` reports `count: 0`; targeted `dbcmd` tests pass (20/20).
- `STATE.md` and `ROADMAP.md` were intentionally not updated (orchestrator owns those, per dispatch instructions). Only the plan's two files plus this SUMMARY were committed.

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
