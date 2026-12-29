---
phase: 03-models-migrations-and-database
plan: 02
subsystem: cli
tags: [models, codegen, db, validation, map]
dependency_graph:
  requires: [03-01]
  provides: [lower_db_ops, extended ModelDecl, Db.Memory CRUD+query, map MOD-04 metadata]
  affects: [src/cli/parse.blood, src/cli/lower.blood, src/cli/map.blood, src/cli/diagnostics.blood, src/cli/codegen.blood, src/effects.blood, src/http/negotiation.blood]
tech_stack:
  added: []
  patterns: [codegen-only lowering, typed query fragments, parse boundaries before side effects, aggregate ValidationErrors]
key_files:
  created: []
  modified:
    - src/cli/parse.blood
    - src/cli/lower.blood
    - src/cli/map.blood
    - src/cli/diagnostics.blood
    - src/cli/codegen.blood
    - src/effects.blood
    - src/actions.blood
    - src/http/negotiation.blood
    - src/cli/parse_tests.blood
    - src/cli/lower_tests.blood
    - src/cli/map_tests.blood
    - src/cli/check_tests.blood
    - src/cli/mode_tests.blood
    - src/cli/tls_tests.blood
    - src/cli/workspace_tests.blood
    - src/effects_tests.blood
    - src/actions_tests.blood
    - tests/fixtures/app_workspace/app/app/actions/create_user.blood
    - tests/fixtures/app_workspace/app/app/generated/routes.blood
    - tests/fixtures/app_workspace/app/.kardio/generated.json
decisions:
  - "Extended ModelField/ModelDecl with defaulted fields (refinement, foreign_key, indexes, enum_values, default, timestamps, relations, indexes, enums) so existing declaration literals keep compiling; composite primary keys are multiple primary_key fields in declaration order."
  - "lower_db_ops emits Db.insert_/get_/update_/delete_/query_ per model with typed fragments (QueryUser for User, <Model>QueryFragment otherwise) and parse-boundary comments; generated bodies use body.clone()/record.clone() so the file compiles."
  - "Db.Memory insert/update validate through a shared validate_new_user collecting email then present-but-empty name errors into ValidationErrors before any state change; query_user uses a typed QueryUser fragment (insertion order, or order_by=name)."
  - "ValidationErrors maps to 422 / validation_error in the canonical fails table (negotiation.blood), alongside ValidationError."
  - "Generated db.blood is treated as unloaded in hermetic check fixtures (ct_detach and mode/tls fixtures), mirroring routes/server/http_helpers."
metrics:
  duration: 43min
  completed: "2026-12-27T20:45:53Z"
status: complete
actuals:
  tokens: 18489
  tasks: 3
  commits: 3
plan_head_before: c572361cd84c224e9ec0f18545fe91e33c7ca1a5
plan_head_after: 9f96459493ce680d9b235a73071f45c45fc11f55
---

# Phase 03 Plan 02: Refined Model Lowering to Generated Db Operations Summary

One model declaration now lowers by codegen only into five typed `Db` operations
(`insert`/`get`/`update`/`delete`/`query`) with parse boundaries before side
effects, full MOD-04 metadata flows into lowering and `map` output from the
same declaration, and `Db.Memory` implements the documented CRUD + query
subset with the same `ValidationErrors`/`DbError` shapes.

## What Was Built

- **Parser** (`src/cli/parse.blood`): `ModelField` gained `refinement`,
  `foreign_key` (`ForeignKey { model, field, on_delete }`), `indexes`,
  `enum_values`, `default`; `ModelDecl` gained `timestamps`, `relations`,
  `indexes`, `enums`. `decl_allowed_base` accepts `Email`, `Uuid`,
  `Timestamp`, `Decimal`, `JsonValue`, `Vec<T>` and PascalCase enum names.
  Field annotations (`refined=`, `foreign_key=Model(field)`, `index=`,
  `unique`, `enum=`, `default=`, `primary_key`), relation lines
  (`belongs_to`/`has_many … via … on_delete=`), index declarations, enum
  declarations and `timestamps` parse, and `model_declaration_text`
  round-trips all of them.
- **Lowering** (`src/cli/lower.blood`): new `lower_db_ops(models)` emits
  `app/generated/db.blood` with one `Db.insert_<snake>` / `get_` / `update_` /
  `delete_` / `query_` per model, typed fragments from model fields,
  `needs { kardio.Db }`, `fails { ValidationErrors, DbError }` (or `DbError`
  for pure lookups), and composite keys keyed by the full tuple in
  declaration order. `lower_models` now emits a MOD-04 metadata comment
  block per model alongside the plain structs.
- **Db.Memory** (`src/effects.blood`): `update_user`, `delete_user`,
  `query_user(QueryUser)` added; `insert_user`/`update_user` fail with
  `ValidationErrors` (email, then present-but-empty name) before any state
  change; not-found fails `DbError`. `QueryUser` is the typed fragment for
  `query_user` (email/name exact filters, `order_by` `id`/`name`;
  no-match returns `[]`).
- **Map** (`src/cli/map.blood`): `MapModelField` carries `foreign_key`,
  `indexes`, `enum_values`, `default` (all `omit_empty`); `MapModel`
  carries `relations` and composite `primary_keys`.
- **Refresh** (`src/cli/diagnostics.blood`, `src/cli/codegen.blood`):
  `dg_refresh_lowering` regenerates `app/generated/db.blood` from
  `lower_db_ops` alongside `models.blood` under manifest protection;
  `is_regenerable` includes `db.blood`.

## Test Report

- `blood check` — ok.
- `blood test` — 625 passed, 0 failed.
- `blood lint --json` — `count: 0`.
- Targeted per-task gates passed: Task 1 `parse/lower/effects` (44 passed),
  Task 2 `parse/lower/map` (55 passed), Task 3 `check/lower/effects` (56
  passed).

New tests cover: refined-email parse + round-trip, FK/enum/default/
timestamps, composite PK + relations, index declarations/JSON/arrays,
standalone enums + `has_many`, `lower_db_ops` five-method emission and
composite-key tuples, full MOD-04 metadata in `lower_models`/`lower_db_ops`,
map metadata exposure including composite `primary_keys`, `Db.Memory`
two-bad-field `ValidationErrors` with unchanged state, update/delete/query
round-trip, query filtering/ordering/no-match, and generated `db.blood`
refresh + hand-edit refusal.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `insert_user` now fails `ValidationErrors`, breaking its callers**
- **Found during:** Task 1 (compile of `src/actions.blood`).
- **Issue:** Changing `insert_user` to fail the multi-error aggregate left
  `create_user` (and the workspace fixture app's `create_user` and its
  generated `routes.blood`) declaring `ValidationError` only.
- **Fix:** `create_user` and the fixture `create_user` now fail
  `ValidationErrors`; the fixture's generated `routes.blood` catch arm was
  regenerated for `ValidationErrors`; `ValidationErrors` was added to the
  canonical 422 mapping in `src/http/negotiation.blood`.
- **Files modified:** `src/actions.blood`, `src/actions_tests.blood`,
  `src/http/negotiation.blood`, `tests/fixtures/app_workspace/...`
- **Commit:** `4fc92cd`, `9f96459`

**2. [Rule 1 - Bug] Generated `db.blood` bodies moved read parameters**
- **Found during:** Task 3 (workspace fixture `blood check`).
- **Issue:** Generated `body`/`record` bodies moved read-borrow parameters.
- **Fix:** Emit `body.clone()` / `record.clone()` in `lower_db_ops`.
- **Files modified:** `src/cli/lower.blood`
- **Commit:** `9f96459`

**3. [Rule 2 - Missing critical functionality] `db.blood` refresh in hermetic fixtures**
- **Found during:** Task 3.
- **Issue:** `db.blood` references `kardio.*` like other generated files;
  hermetic fixtures strip the `kardio` dep, so the file must be `unloaded`
  there (as `routes`/`server`/`http_helpers` already are).
- **Fix:** Added `app/generated/db.blood` to the `unloaded` lists in
  `ct_detach_kardio` and the `mode_tests`/`tls_tests` fixture packages.
- **Files modified:** `src/cli/check_tests.blood`, `src/cli/mode_tests.blood`,
  `src/cli/tls_tests.blood`
- **Commit:** `9f96459`

### Other Notes

- `docs/SPEC.md`, `docs/CLI.md`, `README.md`, `templates/SKILLS.md`,
  `schemas/*`, `site/*` and `CHANGELOG.md` needed no changes: this plan
  changes internal codegen/lowering surface only; `map` output keeps its
  schema shape via `omit_empty`. `Docs-Impact: none` recorded per task.

## Known Stubs

None. Generated `db.blood` `get` bodies fail with a typed `not_found`
`DbError` and `query` bodies return `[]` as the typed-fragment skeleton for
the dialect SQL plans (03-04+); the `Db.Memory` layer provides the working
parity implementation used by tests.

## Threat Flags

None beyond the plan's threat model: generated ops use typed fragments with
bound values only, refined fields go through parse boundaries, and
`db.blood` refresh is manifest-protected like `models.blood`.

## Self-Check: PASSED

All created/modified files verified present and all three task commits
(`4fc92cd`, `787fe1c`, `9f96459`) verified ancestors of HEAD.
