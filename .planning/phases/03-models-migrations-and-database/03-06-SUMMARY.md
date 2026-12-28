---
phase: 03-models-migrations-and-database
plan: 06
subsystem: database
tags: [codegen, db.blood, Db.Memory, checksums, dynamic-sql, docs]
requires:
  - phase: 03
    plan: 05
    provides: "Page<T>/PageParams, shared conformance suite"
  - phase: 03
    plan: 04
    provides: "Dialect migrations, Kardio ledger, compute_drift"
provides:
  - "gen model/resource emit app/generated/db.blood via lower_db_ops and Db.Memory round-trip tests"
  - "map --json migration checksum/applied; sync migrations block checksum + applied/pending"
  - "kardio check rejects dynamic SQL and sql.* usage"
  - "03-VERIFICATION.md Phase Gate with disclosed debt"
affects: [04-active-record, 05-fullstack]
tech-stack:
  added: []
  patterns:
    - "Refined Email defined in generated app namespace (lower_models); fragments qualify app.Email and omit derives on refined fragments"
    - "Dynamic-SQL check scans non-generated .blood files for sql. calls and SQL-string concatenation"
key-files:
  created:
    - .planning/phases/03-models-migrations-and-database/03-VERIFICATION.md
    - .planning/gate-evidence/03/full-gate.txt
    - .planning/gate-evidence/03/smoke.txt
    - .planning/gate-evidence/03/breaks-deferred.md
  modified:
    - src/cli/gen.blood
    - src/cli/gen_tests.blood
    - src/cli/lower.blood
    - src/cli/lower_tests.blood
    - src/cli/templates.blood
    - src/cli/templates_tests.blood
    - src/cli/map.blood
    - src/cli/map_tests.blood
    - src/cli/sync.blood
    - src/cli/sync_tests.blood
    - src/cli/checks.blood
    - src/cli/check_tests.blood
    - src/cli/dbcmd.blood
    - package.blood
    - schemas/map.schema.json
    - templates/SKILLS.md
    - site/src/data/status.ts
    - README.md
    - CHANGELOG.md
    - ROADMAP.md
    - docs/IMPLEMENTATION-NOTES.md
decisions:
  - "USER_MODEL email is refined Email (parse boundary, unique); lower_models defines Email + has_at in the app namespace so generated models compile standalone."
  - "gen resource scaffolds actions only in Phase 3; views/SEO deferred to Phase 5."
  - "sql/pg/bsqlite recorded as kardio-internal first-party deps; generated apps depend only on kardio. Live sql.* wiring deferred (unbound in this package)."
  - "Smoke rev shifted locally to HEAD ea54bc2 in the generated app only; template pin unchanged (pinned rev predates kardio.Page/PageParams)."
metrics:
  duration: "~55 min"
  completed: "2026-12-28"
  tasks: 3
  files: 21
status: complete
actuals:
  tokens: 38000
  tasks: 3
  commits: 6
plan_head_before: f16a1c788dad0b33064aeaed214442aa6312ed71
plan_head_after: 6c8c1b8
---

# Phase 03 Plan 06: Database Codegen Close-Out Summary

`gen model`/`gen resource` now write a compiling `app/generated/db.blood` (via `lower_db_ops`) plus a `Db.Memory` round-trip test; `map`/`sync` report migration checksums and applied/pending state; `kardio check` rejects dynamic SQL and `sql.*` usage; and the Phase 3 docs and Phase Gate verification describe only what is proven (live PostgreSQL deferred).

## What Was Built

- **Task 1 (tracer):** `gen_plan_model`/`gen_plan_resource` emit `app/generated/db.blood`; generated model tests exercise insert/get/update/delete/query through `provide { Db.Memory, std.sys.Clock.Fixed, std.sys.MemFs }`; dry-run writes nothing. `USER_MODEL` email is refined `Email`; `lower_models` defines `Email`/`has_at` in the app namespace. `gen resource` scaffolds actions only (views removed, Phase 5).
- **Task 2:** `MapMigration` carries `checksum` and real `applied`; `sync` migrations block includes `checksum=` and `status=applied|pending`; new `kardio::db::dynamic_sql` check rejects string-built SQL and `sql.*` calls. `package.blood` documents `sql`/`pg`/`bsqlite` as internal-only.
- **Task 3:** status/CHANGELOG/README/ROADMAP/SKILLS/site docs updated only where proven; `03-VERIFICATION.md` Phase Gate (10-class matrix) and `.planning/gate-evidence/03/` evidence created.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Generated `models.blood`/`db.blood` did not compile**
- **Found during:** Task 1 gate / smoke
- **Issue:** Refined `Email` was emitted with no definition in generated apps; `app.generated` fragments referenced bare `Email` and derived `Show`/`Eq`/`Json` on it.
- **Fix:** `lower_models` emits `has_at` + `pub type Email`; `lower_db_ops` qualifies `app.Email` and omits derives on refined fragments.
- **Files modified:** `src/cli/lower.blood`, `src/cli/lower_tests.blood`
- **Commit:** `c3d5a58`, `895d933`

**2. [Rule 3 - Blocking] `gt_run_blood` detach listed non-existent `db.blood`**
- **Found during:** Task 1 gate
- **Issue:** Listing `app/generated/db.blood` in `unloaded` broke `blood check` when the file did not exist (action/job gens).
- **Fix:** `gt_run_blood` rewrites `package.blood` only when `db.blood` exists.
- **Files modified:** `src/cli/gen_tests.blood`
- **Commit:** `895d933`

**3. [Rule 2 - Missing critical] Map/sync dropped `MigrationInfo.checksum`/`applied`**
- **Found during:** Task 2
- **Issue:** `build_map_result` hardcoded `applied: false`; `sync_migrations_block` printed only `version_name (file)`.
- **Fix:** Propagate checksum/applied through `MapMigration` and the sync block; schema updated.
- **Files modified:** `src/cli/map.blood`, `src/cli/sync.blood`, `schemas/map.schema.json`
- **Commit:** `ea54bc2`

## Smoke Gate

Rebuilt `./kardio-bin`, then created a new app with the rev shifted to local HEAD `ea54bc2` (template pin `ff30f455` predates `kardio.Page`/`PageParams`): `kardio check` 0 errors, `kardio test` 3 passed, served 200/200/404/201/422 with clean SIGTERM exit. Recorded in `.planning/gate-evidence/03/smoke.txt`.

## Gate

`blood check && blood test && blood lint --json`: ok; 687 passed, 1 skipped (opt-in PG lane), lint `count: 0`.

## Known Stubs

None. Generated `Db.*` operations remain typed stubs (insert returns `body.clone()`, get fails `not_found`, query returns an empty page) — this is the pre-existing `lower_db_ops` contract from Plans 03-02/03-05, exercised only via string assertions in `gen_tests`; live backing is the deferred `sql.*` wiring. Disclosed in `03-VERIFICATION.md`.

## Threat Flags

None new: no new network endpoints, auth paths, or schema changes at trust boundaries beyond Task 2's check rejection.

## Self-Check: PASSED

Created files verified; commits `895d933`, `ea54bc2`, `c3d5a58`, `5178187`, `6c8c1b8` are ancestors of HEAD.
