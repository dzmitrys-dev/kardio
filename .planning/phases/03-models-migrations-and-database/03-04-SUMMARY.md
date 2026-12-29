---
phase: 03-models-migrations-and-database
plan: 04
subsystem: database
tags: [migrations, sqlite, postgres, checksum, drift, db]
requires:
  - phase: 03-02
    provides: Extended ModelDecl/ModelField parsing
  - phase: 03-03
    provides: Db bridge probe — sql.* unbound, sql.migrate up-only
provides:
  - Dialect-aware SQL DDL generator with paired .down.sql
  - Kardio db ledger with SHA-256 up/down checksums
  - db migrate/rollback/status/validate/diff/squash library
  - Shared compute_drift helper used by db status and kardio check
  - check drift diagnostics with exit 1 on drift
affects: [04, generated apps]
actuals:
  tokens: 25026
  tasks: 3
  commits: 3
  plan_head_before: ddfdec02402efdacc387050a27afadf0881b8f51
  plan_head_after: 34ae91f
tech-stack:
  added: []
  patterns:
    - "Model declaration is the single source of truth for schema; SQL is generated, never hand-written"
    - "Kardio-owned ledger (.kardio/db_ledger.json) with up/down checksums; sql.migrate is up-only"
    - "compute_drift shared by db status and kardio check"
key-files:
  created:
    - src/cli/dbcmd.blood
    - src/cli/dbcmd_tests.blood
  modified:
    - src/cli/gen.blood
    - src/cli/args.blood
    - src/cli/checks.blood
    - src/cli/analysis.blood
    - src/cli/gen_tests.blood
    - src/cli/args_tests.blood
    - src/cli/check_tests.blood
    - src/cli/diagnostics_tests.blood
key-decisions:
  - "Live sql.* wiring deferred exactly as in 03-03: sql.* is unbound in this package; dbcmd locks the ledger/down/checksum/drift contract and applies CREATE TABLE by parsing DDL into a tracked live schema"
  - "db_squash removes superseded migration files so a second squash is idempotent"
  - "Drift diagnostics use contract kind .Sql with missing/unexpected entries and a regeneration patch hint"
patterns-established:
  - "Ledger-recorded down_file path + checksum verified before rollback; missing/mismatched down files refuse"
  - "Destructive changes require --force and carry rollback guidance"
requirements-completed: [MIG-01, MIG-02, MOD-06]
coverage:
  - id: D1
    description: "Dialect-aware DDL + paired down SQL generated from ModelDecl"
    requirement: MOD-06
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#dialect-aware DDL emits postgres types, composite keys, FKs, enums and indexes"
        status: pass
    human_judgment: false
  - id: D2
    description: "db migrate/rollback/status with ledger, checksums and drift"
    requirement: MIG-01
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db migrate applies, status shows applied, rollback restores pending and removes the live table"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db status drift reports missing and extra columns and exits 1 via compute_drift"
        status: pass
    human_judgment: false
  - id: D3
    description: "db validate, typed diff, squash with destructive guards"
    requirement: MOD-06
    verification:
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db squash refuses with pending migrations, warns without --force, succeeds with --force"
        status: pass
      - kind: unit
        ref: "src/cli/dbcmd_tests.blood#db diff typed reports changed columns when SQL types narrow"
        status: pass
    human_judgment: false
  - id: D4
    description: "kardio check emits drift diagnostics and exits 1"
    requirement: MIG-02
    verification:
      - kind: unit
        ref: "src/cli/diagnostics_tests.blood#run_check exits 1 on drift and reports it in sorted diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#check drift reports a model column missing from the migration as an error"
        status: pass
    human_judgment: false
duration: 47min
completed: 2026-12-27
status: complete
---

# Phase 3 Plan 4: Dialect-aware migrations, db command family, check drift gate

**Dialect-aware SQL migrations generated from model declarations, a Kardio-ledger `db` command family (migrate/rollback/status/validate/diff/squash), and `kardio check` drift diagnostics that exit 1 — all proven on the deterministic in-memory ledger.**

## Performance

- **Duration:** 47 min
- **Started:** 2026-12-27T22:05:54Z
- **Completed:** 2026-12-27T22:53:11Z
- **Tasks:** 3
- **Files modified:** 10

## Accomplishments

- `gen_migration_content_for` / `gen_down_migration_content_for` generate SQLite and PostgreSQL DDL from the extended `ModelDecl`: NOT NULL, defaults, single/composite primary keys, foreign keys, enum CHECKs, indexes, and `created_at`/`updated_at`; `gen model`/`gen resource` now also emit the paired `NNNN_create_<table>.down.sql`.
- New `src/cli/dbcmd.blood` implements `migrate` (version order, up+down SHA-256 checksums in `.kardio/db_ledger.json`, checksum refusal on hand edits), `rollback` (persisted down SQL loaded from the ledger-recorded path, checksum-verified, reverse order, `--to` support), `status` (CLI.md `db.status` JSON shape, `compute_drift`, exit 1 on drift), `validate`, `diff` (added/removed/typed-changed, destructive flags), and `squash` (pending refusal, `--force` for destructive baselines, rollback guidance, idempotent baseline).
- `kardio check` drift: `ck_drift_diags` reuses `compute_drift`, emits `kardio::db::drift` error diagnostics with `.Sql` contract (missing/unexpected columns) and a regeneration patch; `MigrationInfo` gained `checksum`/`applied`/`down_file`.

## Task Commits

1. **Task 1: End-to-end model to migration** - `cc00311` (feat) — dialect DDL + down SQL, `Db` command parsing, dbcmd migrate/rollback/status + `compute_drift`, 11 dbcmd tests.
2. **Task 2: db validate, db diff, squash/baseline** - `66a0229` (feat) — typed `db_diff_typed` changed detection, validate missing-down test.
3. **Task 3: kardio check drift diagnostics** - `34ae91f` (feat) — `MigrationInfo` extension, `ck_drift_diags`, check/diagnostics drift tests.

## Files Created/Modified

- `src/cli/dbcmd.blood` - db command library: ledger, migrate/rollback/status, validate, diff (incl. typed), squash, `compute_drift`.
- `src/cli/dbcmd_tests.blood` - 13 tests: generate/apply/status/rollback, idempotency, checksum mismatch, rollback persistence/refusal, drift, validate, diff, squash.
- `src/cli/gen.blood` - dialect-aware DDL generator, down SQL, `gen_down_migration_path`.
- `src/cli/args.blood` - `Db` command variant, `db_action`/`db_to`, subcommand validation, help surfaces.
- `src/cli/checks.blood` - `ck_drift_diags` wired into `own_checks`.
- `src/cli/analysis.blood` - `MigrationInfo` with checksum/applied/down_file.
- `src/cli/gen_tests.blood`, `src/cli/args_tests.blood`, `src/cli/check_tests.blood`, `src/cli/diagnostics_tests.blood` - updated/added tests.

## Decisions Made

- Live `sql.*` wiring deferred (as in 03-03): `sql.migrate` is up-only and `sql.*` is unbound in this package, so `db_migrate` parses `CREATE TABLE` into a tracked live schema and the ledger records version/checksums. This keeps the hermetic `provide { ... }` prelude free of Docker/ports/network.
- `db_squash` deletes superseded migration files after writing `0001_baseline.sql`, so a second squash sees only the baseline and produces the same checksum.
- Drift diagnostics use contract kind `.Sql` (schema kinds already existed in `schemas/check.schema.json`; no `schema_version` bump).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `db_parse_drop_table` returned `users;` with the semicolon**
- **Found during:** Task 1 (dbcmd tests)
- **Issue:** Rollback removed the wrong live table and the parse helper test failed.
- **Fix:** Strip a trailing `;` from the parsed table name.
- **Files modified:** `src/cli/dbcmd.blood`
- **Verification:** `db migrate applies, status shows applied, rollback restores pending and removes the live table` passes.

**2. [Rule 1 - Bug] `db_squash` left superseded files behind**
- **Found during:** Task 1 (idempotency test)
- **Issue:** A second squash re-unioned the old migrations with the baseline, changing the checksum.
- **Fix:** Remove non-baseline up/down files after writing the baseline.
- **Files modified:** `src/cli/dbcmd.blood`
- **Verification:** `db squash succeeds on a matching baseline and is idempotent` passes.

**3. [Rule 1 - Bug] Existing help/gen tests needed updating for the new DDL and `db` help entry**
- **Found during:** Task 1 (gen/args tests)
- **Issue:** `NOT NULL` columns, a 5th planned file (`.down.sql`), and the `db` command entry changed expected snapshots.
- **Fix:** Updated expected DDL/counts and the global-help snapshot; shortened the help label to `db <subcommand>` to preserve the 24-column layout.
- **Files modified:** `src/cli/gen_tests.blood`, `src/cli/args_tests.blood`
- **Verification:** `blood test` passes.

---

**Total deviations:** 3 auto-fixed (all Rule 1)
**Impact on plan:** All auto-fixes necessary for correctness; no scope creep.

## Issues Encountered

- Lint gate initially failed (clone-in-loop / empty-catch warnings in `dbcmd`, `checks`, `analysis`); fixed by hoisting clones, propagating errors, and treating non-UTF-8 migration files as a `CliError`. Final `blood lint --json` count is 0.

## Verification

- `blood check` — ok.
- `blood test --json` — 664 passed, 0 failed.
- `blood lint --json` — count 0.
- Smoke gate: rebuilt `kardio-bin` (`blood build kardio.cli.main -o ./kardio-bin`) and ran `KARDIO_URL=file://$PWD scripts/smoke-new-app.sh ./kardio-bin` — ok (new app serves requests and stops cleanly).

## Deferred / Disclosed Debt

- `bin/kardio.blood` dispatch for `.Db` is not wired in this plan (`bin/kardio.blood` is outside `files_modified`); `kardio db migrate|rollback|status|validate|diff|squash` currently parses and renders help but returns "not implemented yet" from dispatch. The dbcmd library and all behaviour are implemented and tested via `blood test`; wiring dispatch is a follow-up.
- Live SQL execution (`sql.migrate`, `PRAGMA table_info`, `information_schema`) is deferred with the 03-03 probe; the ledger/live-schema model in `dbcmd.blood` is the deterministic substitute.

## Next Phase Readiness

- Models generate dialect-aware migrations with down SQL; `kardio check` rejects drift with exit 1. Next phases can consume `compute_drift` and the ledger instead of re-implementing drift.

---

*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-27*
