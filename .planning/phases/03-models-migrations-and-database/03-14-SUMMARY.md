---
phase: 03-models-migrations-and-database
plan: 14
subsystem: cli
tags: [admin, model-decl, map, json, mod-04, db-02]
requires:
  - phase: 03
    provides: [ModelDecl, gen_effective_fields, build_map_result, ProjectGraph]
provides:
  - "AdminField/AdminResource derivation from the shared ModelDecl (src/cli/admin.blood)"
  - "admin_resources block in kardio map --json for fullstack apps only"
  - "Explicit Phase 10 deferral for full admin panel rendering in docs/SPEC.md 4.12"
affects: [Phase 10 admin panel, map schema consumers]
tech-stack:
  added: []
  patterns:
    - "Derive admin metadata from the same gen_effective_fields source as migration generation"
    - "omit_empty Vec field so api-mode map output omits admin_resources entirely"
key-files:
  created:
    - src/cli/admin.blood
    - src/cli/admin_tests.blood
  modified:
    - src/cli/map.blood
    - src/cli/map_tests.blood
    - src/cli/gen_tests.blood
    - docs/SPEC.md
key-decisions:
  - "AdminResource.label is the model name; AdminField.label is the field name (plan's label wording), with read_only for primary keys and masked for password-ish names"
  - "Named IndexDecl entries and EnumDecl values are merged into effective fields so decl-level metadata is not lost when a field omits enum_values/indexes"
  - "admin_resources is an omit_empty field on MapResult, populated only when graph.config.mode == .Fullstack"
requirements-completed: [MOD-04, MOD-03, DB-02]
actuals:
  tokens: 5258
  tasks: 3
  commits: 3
plan_head_before: fb0655f3fd355336ed93c29d891d1f2491c8a9bc
plan_head_after: 7e4324dfc3beb9e1aa034eedd358bcb5751bf9f7
coverage:
  - id: D1
    description: "AdminResource/AdminField derivation from ModelDecl via gen_effective_fields, preserving composite keys, enums, FKs, indexes, defaults, refinements"
    requirement: MOD-04
    verification:
      - kind: unit
        ref: "src/cli/admin_tests.blood#admin resource derives every MOD-04 field from a refined composite-key model"
        status: pass
      - kind: unit
        ref: "blood test --json src/cli/admin_tests.blood"
        status: pass
    human_judgment: false
  - id: D2
    description: "kardio map --json exposes admin_resources for fullstack apps and omits it for api-mode apps"
    requirement: MOD-04
    verification:
      - kind: unit
        ref: "src/cli/map_tests.blood#fullstack map includes admin_resources derived from ModelDecl"
        status: pass
      - kind: unit
        ref: "src/cli/map_tests.blood#api map omits admin_resources"
        status: pass
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen model admin metadata derives from the generated declaration"
        status: pass
    human_judgment: false
  - id: D3
    description: "docs/SPEC.md 4.12 states Phase 3 is metadata-only and full admin rendering/actions are deferred to Phase 10"
    requirement: MOD-04
    verification:
      - kind: other
        ref: "grep -q Phase 10 docs/SPEC.md && grep -q AdminResource docs/SPEC.md"
        status: pass
    human_judgment: false
metrics:
  duration: 10 min
  completed: 2026-12-28
  status: complete
---

# Phase 3 Plan 14: Admin Auto-Discovery Metadata Summary

**Admin metadata derived from the shared ModelDecl and exposed via `kardio map --json` for fullstack apps only, with the full admin panel explicitly deferred to Phase 10.**

## Performance

- **Duration:** ~10 min
- **Started:** 2026-12-28T13:45:35Z
- **Completed:** 2026-12-28T13:55:32Z
- **Tasks:** 3
- **Files modified:** 6

## Accomplishments

- Created `src/cli/admin.blood`: `AdminField`/`AdminResource` (`@derive(Show, Eq, std.Json)`), `admin_field_for` (masked for password-ish names, read_only for primary keys, label from the field name), `admin_resource_for` using `gen_effective_fields`, and `admin_resources_for_models`.
- Added `admin_resources` to `kardio map --json`: populated from parsed models only when the project mode is fullstack; api-mode output omits the key entirely (omit_empty).
- Documented the Phase 10 deferral in `docs/SPEC.md` §4.12: Phase 3 exposes only shared AdminResource metadata via `kardio map --json`; rendering, actions, dashboards, widgets, and audit UI are Phase 10.
- No admin UI, routes, or actions are generated anywhere in this plan.

## Task Commits

1. **Task 1: AdminResource derivation from ModelDecl** - `f112406` (feat)
2. **Task 2: Admin metadata in kardio map --json** - `41ce19a` (feat)
3. **Task 3: Explicit Phase 10 deferral note in docs/SPEC.md** - `7e4324d` (docs)

## Files Created/Modified

- `src/cli/admin.blood` - AdminField/AdminResource derivation from ModelDecl via gen_effective_fields
- `src/cli/admin_tests.blood` - composite-key, enum, FK, index, default, masked/read-only derivation tests
- `src/cli/map.blood` - `admin_resources` block in MapResult (fullstack only)
- `src/cli/map_tests.blood` - MtAdminField/MtAdminResource mirror types plus fullstack/api admin tests
- `src/cli/gen_tests.blood` - check that a generated model declaration yields admin metadata
- `docs/SPEC.md` - one Phase 10 deferral sentence in §4.12 (committed cleanly; pre-existing uncommitted SPEC.md edits in the working tree were left untouched and re-applied after the commit)

## Decisions Made

- `AdminField.label` is the field name and `AdminResource.label` is the model name, matching the plan's label wording for both structs.
- Named `IndexDecl` entries and `EnumDecl` values are merged into effective fields, so a field whose `enum_values`/`indexes` are absent still carries decl-level metadata.
- Password-ish detection is case-insensitive over `password`/`passwd`/`secret`/`token` substrings, satisfying threat T-03-32 (masked, never writable).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed lint findings in admin.blood**
- **Found during:** Task 1 (AdminResource derivation)
- **Issue:** First `blood lint --json` reported 3 `needless_clone` advice findings (count 3, not 0).
- **Fix:** Pass borrows to the helper and clone only inside the struct construction.
- **Files modified:** `src/cli/admin.blood`
- **Verification:** `blood check` passes, `blood test --json src/cli/admin_tests.blood` passes (4/4), `blood lint --json` reports `count: 0`.
- **Committed in:** `f112406` (part of task commit)

**2. [Rule 1 - Bug] Fixed use-after-move in gen_tests admin test**
- **Found during:** Task 2 (admin metadata in map/gen tests)
- **Issue:** `admin_resources_for_models([decl])` moved `decl`, so the later round-trip through `model_declaration_text(decl)` was rejected.
- **Fix:** Pass `decl.clone()` in the first call.
- **Files modified:** `src/cli/gen_tests.blood`
- **Verification:** `blood check` passes, targeted tests pass (47/47).
- **Committed in:** `41ce19a` (part of task commit)

---

**Total deviations:** 2 auto-fixed (2 bug fixes)
**Impact on plan:** Both fixes were necessary for the gates (`blood check`, lint count 0) and are within the plan's scope. No scope creep.

## Verification

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood lint --json` | exit 0 — `{"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |
| `blood test --json src/cli/admin_tests.blood src/cli/map_tests.blood src/cli/gen_tests.blood` | exit 0 — 47 passed, 0 failed |
| `blood test` (full) | exit 1 — 724 passed, 4 failed, 0 skipped (see below) |

Full `blood test` is **not all-green**: the same 4 pre-existing failures noted in the dispatch baseline remain, all in `src/cli/workspace_tests.blood` (workspace/generated fixture tests, untouched by this plan):

- `kardio.cli.generated server entry of the workspace fixture builds` (workspace_tests.blood:179)
- `kardio.cli.generated server template with health_details_token builds in workspace` (workspace_tests.blood:442)
- `kardio.cli.phase 2 acceptance gate routes map deploy templates schemas and coverage` (workspace_tests.blood:327)
- `kardio.cli.workspace fixture app passes check test lint model spec and CLI checks` (workspace_tests.blood:195)

No other failures were introduced by this plan's changes.

## Issues Encountered

- `docs/SPEC.md` had pre-existing uncommitted changes unrelated to §4.12. Task 3 was committed from a clean HEAD checkout so only the deferral sentence was staged; the dirty SPEC.md was then restored with the note re-applied, leaving `git diff docs/SPEC.md` showing only the pre-existing changes. No unrelated file was committed, stashed, or reverted.

## Known Debt / Follow-up

- `schemas/map.schema.json` still has top-level `additionalProperties: false` and does not declare `admin_resources`. The plan's `files_modified` did not include the schema, so it was not edited (per dispatch constraint). The new top-level key is additive and `omit_empty` for api mode, but strict schema validators will reject fullstack `map --json` output until the schema is updated. Update `schemas/map.schema.json` (and `docs/CLI.md` if the CLI contract is restated there) in a follow-up plan.
- No admin UI, routes, actions, dashboards, widgets, CSRF/audit UI, or `app/admin/` config generation exists — deferred to Phase 10 per CONTEXT.md D-03 and the new SPEC §4.12 note.

## Next Phase Readiness

- Phase 10 can consume `AdminResource`/`AdminField` and `admin_resources` from `kardio map --json` as the shared metadata source without re-deriving it from models.
- Plan 03-15 (conformance / two-process PG proof / re-verification) is independent of this plan except for depending on its completion.

## Self-Check: PASSED

Verified: `src/cli/admin.blood`, `src/cli/admin_tests.blood`, `src/cli/map.blood`, `src/cli/map_tests.blood`, `src/cli/gen_tests.blood`, and the committed `docs/SPEC.md` §4.12 note all exist; commits `f112406`, `41ce19a`, and `7e4324d` are ancestors of HEAD; `blood check` and `blood lint --json` pass with 0 findings.

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
