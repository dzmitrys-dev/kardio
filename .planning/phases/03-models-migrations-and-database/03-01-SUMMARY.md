---
phase: 03-models-migrations-and-database
plan: 01
subsystem: database
tags: [validation, db-types, uuid, timestamp, decimal, json, constraint-mapping, 422]
requires:
  - phase: 02-http-routing-and-channels
    provides: "Phase 2 catch arms and extraction boundaries that now carry the multi-error shape"
provides:
  - "ValidationError { field, code, message } and ValidationErrors { errors: Vec<ValidationError> } aggregate in declared field order"
  - "Uuid, Timestamp, Decimal, JsonValue wrappers with parse boundaries and Text/Ext encode/decode"
  - "Constraint-to-ValidationError mapping with stable kardio::db::* codes"
  - "lower_catch_arm ValidationErrors arm rendering every error in a 422 problem body"
affects: [03-models-migrations-and-database, 05-fullstack, 06-login]
actuals:
  tokens: 12307
  tasks: 3
  commits: 2
  plan_head_before: cdb76509c145925fea01eba54db30e4c5264aef0
  plan_head_after: ebbc8c8
tech-stack:
  added: []
  patterns:
    - "Parse boundary returning ValidationError; direct construction of refined wrappers traps"
    - "Collect every field error, then fail once with ValidationErrors (fail_if_errors)"
    - "Text/Ext encode/decode fallback when sql.Val/ToVal/FromVal are unbound in the package"
key-files:
  created:
    - src/db_types.blood
    - src/db_types_tests.blood
  modified:
    - src/types.blood
    - src/validation.blood
    - src/validation_tests.blood
    - src/http/extract.blood
    - src/effects.blood
    - src/cli/templates.blood
    - src/cli/lower.blood
    - src/cli/lower_tests.blood
    - src/cli/parse_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/http_helpers_tests.blood
    - src/http/extract_tests.blood
    - src/http/middleware_tests.blood
    - src/http/runtime_host_tests.blood
    - src/http/session_tests.blood
    - docs/IMPLEMENTATION-NOTES.md
key-decisions:
  - "Task 1 checkpoint auto-selected aggregate-struct: ValidationErrors { errors: Vec<ValidationError> } with ValidationError { field, code, message }; parse boundaries return a single ValidationError; generated ops fail with ValidationErrors; catch arms iterate errors"
  - "ToVal/FromVal probe: sql.Val/ToVal/FromVal are unbound in this package (no sql dependency), so encode/decode helpers use a local DbVal Text/Ext mirror instead of custom impls; recorded in docs/IMPLEMENTATION-NOTES.md"
  - "JsonValue is a checked struct, not a refined type, because JSON validation via std.json.decode_value_bytes is not a total `where` predicate; parse_json is its only construction in db_types.blood"
patterns-established:
  - "Parse boundaries set the exact stable code/kind; struct field defaults (code/kind) only keep existing literals compiling"
  - "Decimal canonicalisation: 1.0 and 1.00 encode identically; Timestamp is canonical UTC YYYY-MM-DDTHH:MM:SSZ so lexical order is instant order"
requirements-completed: [MOD-01, MOD-02, MOD-05]
coverage:
  - id: D1
    description: "Multi-error validation shape: ValidationErrors aggregates every bad field with stable codes, no side effect before all fields are validated"
    requirement: MOD-05
    verification:
      - kind: unit
        ref: "src/validation_tests.blood#validate_email_and_name collects both errors in field order"
        status: pass
      - kind: unit
        ref: "src/validation_tests.blood#validate_email_and_name is pure and does not touch Db state"
        status: pass
    human_judgment: false
  - id: D2
    description: "Uuid, Timestamp, Decimal, JsonValue wrappers parse through validating boundaries and round-trip through Text/Ext encode/decode"
    requirement: MOD-01
    verification:
      - kind: unit
        ref: "src/db_types_tests.blood#parse_uuid accepts the canonical form"
        status: pass
      - kind: unit
        ref: "src/db_types_tests.blood#parse_decimal accepts and canonicalizes numeric input"
        status: pass
      - kind: unit
        ref: "src/db_types_tests.blood#parse_json accepts objects, arrays and scalars"
        status: pass
    human_judgment: false
  - id: D3
    description: "DB constraint violations map to the same ValidationError shape with stable kardio::db::* codes; unknown kinds map to DbError"
    requirement: MOD-05
    verification:
      - kind: unit
        ref: "src/validation_tests.blood#constraint mapping assigns the stable kardio::db codes"
        status: pass
      - kind: unit
        ref: "src/validation_tests.blood#unknown constraint kinds map to DbError, not a field error"
        status: pass
    human_judgment: false
  - id: D4
    description: "Phase 2 catch arms render ValidationErrors as a 422 problem body containing every field, code and message in order"
    requirement: MOD-02
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lowering renders a ValidationErrors catch arm iterating every error"
        status: pass
    human_judgment: false
duration: 31 min
completed: 2026-12-27
status: complete
---

# Phase 3 Plan 01: Multi-error validation shape and wrapper-type prototype Summary

**ValidationErrors aggregate with stable codes, UUID/timestamp/decimal/JSON wrapper types with parse boundaries and Text/Ext encode/decode fallback, and constraint mapping to the same error shape**

## Performance

- **Duration:** 31 min
- **Started:** 2026-12-27T18:54:35Z
- **Completed:** 2026-12-27T19:25:13Z
- **Tasks:** 3
- **Files modified:** 18 (2 task commits; Task 1 was a checkpoint decision with no code)

## Accomplishments

- Chose `aggregate-struct` for the multi-error shape (Task 1, auto-select): `ValidationError { field, code, message }` plus `ValidationErrors { errors: Vec<ValidationError> }` in declared field order.
- Added `Uuid`, `Timestamp`, `Decimal`, and `JsonValue` wrappers with validating parse boundaries (exact field, stable `kardio::validation::*` code) and encode/decode round-trips; the `ToVal`/`FromVal` probe found `sql.Val` unbound in this package, so a local `DbVal` Text/Ext mirror is used as the fallback and recorded in `docs/IMPLEMENTATION-NOTES.md`.
- Mapped DB constraint kinds (unique, foreign key, not-null, check, primary key) to the same `ValidationError` shape with `kardio::db::*` codes; unknown kinds map to `DbError`, never a fabricated field error.
- Updated the Phase 2 `lower_catch_arm` to render a `ValidationErrors` value as a 422 problem body containing every field, code, and message in order; the single-error arm is unchanged.
- Full gate passes: `blood check` ok, `blood test` 612 passed, `blood lint --json` count 0.

## Task Commits

1. **Task 1: Decide the multi-error ValidationError shape** — checkpoint decision, no code commit; recorded here and in `docs/IMPLEMENTATION-NOTES.md` (auto-selected `aggregate-struct` per dispatch instructions)
2. **Task 2: End-to-end multi-error parse boundary and wrapper-type round-trip** — `190de98` (feat)
3. **Task 3: Constraint-to-ValidationError mapping and Phase 2 catch-arm update** — `ebbc8c8` (feat)

**Plan metadata:** this SUMMARY (docs commit to follow per dispatch: write SUMMARY → commit → narration)

## Files Created/Modified

- `src/types.blood` — `ValidationError.code` (default `kardio::validation::unknown`), `ValidationErrors` aggregate, `DbError.kind` (default `db_error`)
- `src/validation.blood` — `parse_email` sets `invalid_email`; `fail_if_errors` / `validate_email_and_name` multi-error aggregation; `ConstraintKind` → `kardio::db::*` mapping and `collect_constraint_errors`
- `src/db_types.blood` — `Uuid`, `Timestamp`, `Decimal`, `JsonValue` wrappers, `parse_*` boundaries, Text/Ext encode/decode and `DbVal` mirror
- `src/db_types_tests.blood` — wrapper parse/round-trip and invalid-input tests
- `src/validation_tests.blood` — multi-error, purity, and constraint-mapping tests
- `src/http/extract.blood`, `src/effects.blood`, `src/cli/templates.blood`, `src/cli/lower.blood` — every existing `ValidationError`/`DbError` construction and pattern updated to set the exact code/kind or pattern-match it
- `src/http/*_tests.blood`, `src/cli/*_tests.blood` — fixture/assertion updates for the new fields
- `docs/IMPLEMENTATION-NOTES.md` — probe result and multi-error shape record

## Decisions Made

- **aggregate-struct** (Task 1 checkpoint, auto-selected per dispatch): `ValidationErrors { errors: Vec<ValidationError> }`; parse boundaries return a single `ValidationError`; generated ops fail with `ValidationErrors`; catch arms iterate `errors`. Recorded in SUMMARY and IMPLEMENTATION-NOTES.md as required.
- **ToVal/FromVal fallback:** `sql.Val` is unbound without a `sql` dependency in `package.blood` (probe: `blood check` rejected `sql.Val` as unbound). Implemented `Text`/`Ext` encode/decode helpers via a local `DbVal` mirror instead of custom `ToVal`/`FromVal` impls; adding the `sql` dependency is a later-plan decision.
- **`JsonValue` as a checked struct:** JSON validation needs `std.json.decode_value_bytes`, which fails and is therefore not a total `where` predicate; `parse_json` is its only construction in `db_types.blood`. `Uuid`/`Timestamp`/`Decimal` remain refined `str` types whose direct construction traps.
- **Decimal canonicalisation:** `1.0` and `1.00` encode identically as `1`; `Timestamp` is canonical UTC `YYYY-MM-DDTHH:MM:SSZ` so lexical order equals instant order.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `parse_decimal` returned `".5"` instead of `"0.5"`**
- **Found during:** Task 2 (wrapper round-trip tests)
- **Issue:** `normalize_decimal` produced an empty integer part for leading-dot input
- **Fix:** Default an empty integer part to `"0"` in `normalize_decimal`
- **Files modified:** `src/db_types.blood`
- **Verification:** `blood test --json src/db_types_tests.blood` passes
- **Committed in:** `190de98` (part of Task 2 commit)

**2. [Rule 2 - Missing Critical] `where`-totality rejections for Decimal/JsonValue predicates**
- **Found during:** Task 2 (`blood check src/db_types.blood`)
- **Issue:** The compiler rejected `while` loops and `try` in `where` predicates, so `is_decimal_format` and `is_valid_json` could not back refined types directly
- **Fix:** Rewrote `is_decimal_format` with a `for` loop; made `JsonValue` a checked struct constructed only through `parse_json`
- **Files modified:** `src/db_types.blood`
- **Verification:** `blood check` passes; wrapper tests pass
- **Committed in:** `190de98` (part of Task 2 commit)

**3. [Rule 3 - Blocking] `try` wraps exactly one failure type**
- **Found during:** Task 3 (constraint aggregation test)
- **Issue:** `collect_constraint_errors` fails with both `ValidationErrors` and `DbError`; `try` rejected it
- **Fix:** Rewrote the test with explicit `try`/`catch` arms for `ValidationErrors` and `DbError`
- **Files modified:** `src/validation_tests.blood`
- **Verification:** `blood check` and `blood test` pass
- **Committed in:** `ebbc8c8` (part of Task 3 commit)

---

**Total deviations:** 3 auto-fixed (1 bug, 1 missing critical, 1 blocking)
**Impact on plan:** All auto-fixes are necessary for correctness of the locked shape and test suite; no scope creep. The `JsonValue` struct choice is disclosed above rather than presented as a refined type.

## Issues Encountered

- **Blood 0.0.25 vs plan's 0.0.24:** the installed toolchain is 0.0.25 (the plan was written against 0.0.24 sigs). The sig facts used (ToVal/FromVal impls, `sql.Val`, pg parsers) were probed against the 0.0.24 toolchain skill present locally; the runtime gate runs on 0.0.25 and passes. No behavioural difference affected this plan.
- **Pre-existing uncommitted changes:** the working tree contained unrelated changes (`.planning/*`, `docs/SPEC.md`, `src/http/exchange.blood` and others). Task commits staged only the files listed in the plan plus `docs/IMPLEMENTATION-NOTES.md`; those unrelated changes were left untouched. (One unrelated commit, `cdb7650`, landed on `main` during execution; the task commits are on top of it.)

## Docs Impact

- `docs/IMPLEMENTATION-NOTES.md` updated (probe result, multi-error shape) in Task 2.
- No other docs change: no CLI command, flag, exit code, or public API surface changed in this plan beyond the internal error shape; `docs/SPEC.md`, `README.md`, `templates/SKILLS.md`, and `schemas/` needed no change. `site/src/data/status.ts` / `ROADMAP.md` are not updated by this executor (orchestrator-owned).

## Next Phase Readiness

- The multi-error shape and wrapper encoding are locked for model codegen: later plans (03-02 onward) can build generated ops on `ValidationErrors`, `parse_*` boundaries, and the `DbVal` encode/decode behaviour.
- Known debt (disclosed): `JsonValue` is a checked struct, not a refined type — direct construction inside the `kardio` namespace is possible. Enforcing a single construction point is a follow-up if a later plan needs it.
- Ready for Plan 03-02 (codegen / `kardio.Db` bridge).

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Created files verified on disk: `src/db_types.blood`, `src/db_types_tests.blood`, `.planning/phases/03-models-migrations-and-database/03-01-SUMMARY.md`.
- Task commits verified ancestors of HEAD: `190de98` (Task 2), `ebbc8c8` (Task 3).
- Final gate re-run: `blood check` ok; `blood test` 612 passed; `blood lint --json` count 0.
