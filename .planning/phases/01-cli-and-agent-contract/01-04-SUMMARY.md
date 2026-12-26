---
phase: 01-cli-and-agent-contract
plan: 04
subsystem: cli
tags: [blood, kardio-map, kardio-routes, kardio-sync, static-analysis, generated-blocks]

requires:
  - phase: 01-cli-and-agent-contract
    provides: "Plan 01-01 CLI spine (parse_args, CliError, emit_json/render presenter), Plan 01-02 project model/templates/ToolRunner (run_new seeded apps, load_config/find_project_root, ToolScript.Fake), Plan 01-03 declaration parsers and lowering (parse_route/channel/stream/job/model_declarations, marker updater, gen dispatch)"
provides:
  - "`kardio map --json` schema-exact result (app mode, routes, channels, models, jobs, migrations, deterministic graph, summary) plus human renderer"
  - "`kardio routes --json` with per-entry mode metadata and channel middleware preserved from nested groups, plus human renderer"
  - "`kardio sync [--check] [--json]` GENERATED-block updater for the five SKILLS.md blocks with exact drift copy and exit codes"
  - "Static ProjectGraph analysis (own parser primary, D-14) with optional `blood map --json` supplement that degrades gracefully when blood is absent"
  - "`parse_handler_signature` and `parse_test_locations`/`parse_test_names` in parse.blood (latter consumed by Plan 01-06 failure mapping)"
affects: [01-05, 01-06, check, map, routes, sync, test]

actuals:
  tokens: 34902
  tasks: 3
  commits: 4
plan_head_before: 732beab3f880f96890477a3a279df562d13caaff
plan_head_after: 82e65ac

tech-stack:
  added: []
  patterns: ["own static declaration parser as primary analysis source with compiler outline/deps as empty-field supplement only (D-14)", "schema-exact map structs: nullable Option fields without omit_empty, omit_empty only where schema omits (model refinement, sync message/hint)", "GENERATED-marker byte replacement: only bytes between markers change, missing blocks appended, --check never writes (D-10)", "channel middleware retained internally for routes while map channels stay additionalProperties-strict"]

key-files:
  created:
    - src/cli/analysis.blood
    - src/cli/map.blood
    - src/cli/sync.blood
    - src/cli/map_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/sync_tests.blood
  modified:
    - src/cli/parse.blood
    - bin/kardio.blood
    - schemas/map.schema.json
    - blood-lint.json

key-decisions:
  - "Compiler-data decoder accepts both bare-array and wrapper-object `blood map --json` shapes; the live 0.0.23 binary returns wrapper objects (`{outline:[...]}`, `{deps:[...], modules:[...]}`) for path-less runs, verified in probes"
  - "RouteInfo.file is the declaration file (app/routes.blood); handler files are derived as app/actions/<handler>.blood for signature resolution and outline matching"
  - "Map graph includes only schema node kinds (no stream nodes); service/error nodes cover routes+channels(+jobs needs/fails values), edges follow the plan's route/channel enumeration exactly"
  - "render_sync_human lives in sync.blood (not inline in bin) so the exact UI-SPEC copy is unit-testable; bin only maps ok to the exit code"
  - "Migration `applied` is false in Phase 1: static analysis lists migration files only; applied state arrives with the Phase 2/3 db runtime"

patterns-established:
  - " supplement_compiler_data(root, move graph): fills only empty needs/fails/input/output/event fields from the matching outline sig; own non-empty values always win; module deps merge deduped+sorted"
  - "Table/job association by whole-identifier token in handler text (type-name references like app.Health never associate the health_reports table)"
  - "Sync block renderers are pure ProjectGraph -> str functions; compute_synced/run_sync are the only file-touching layer and --check computes in memory"

requirements-completed: [CLI-04, CLI-07, CLI-08, MODE-03]

coverage:
  - id: D1
    description: "kardio map --json end-to-end (tracer): schema-exact deterministic result from static analysis"
    requirement: "CLI-07"
    verification:
      - kind: unit
        ref: "src/cli/map_tests.blood (10 tests: strict deny_unknown_fields mirror, generated fullstack/api apps, fixture graph edges, Fake supplement, missing-blood fallback, human renderer, malformed error)"
        status: pass
      - kind: other
        ref: "built binary: kardio map --json in a `kardio new` app -> app.mode fullstack, GET / + GET /health sorted, health tables [], summary 2/0/1/0/1; human mode indented with empty-section copy"
        status: pass
    human_judgment: false
  - id: D2
    description: "kardio routes --json with mode metadata, channel middleware, streams, and human renderer"
    requirement: "CLI-08"
    verification:
      - kind: unit
        ref: "src/cli/routes_tests.blood (6 tests: fullstack/api generated shapes, nested channel middleware [auth, metrics], Fake supplement, human empty sections)"
        status: pass
      - kind: other
        ref: "built binary: routes --json fullstack (2 routes mode fullstack, empty channels/streams) and api app (1 route mode api); human routes output verified"
        status: pass
    human_judgment: false
  - id: D3
    description: "kardio sync [--check] GENERATED-block updater preserving prose with exact drift copy and exit codes"
    requirement: "CLI-04"
    verification:
      - kind: unit
        ref: "src/cli/sync_tests.blood (11 tests: template creation, prose preservation, append, idempotency, --check clean/drift no-write, human copy, api mode, Fake/missing-blood services)"
        status: pass
      - kind: other
        ref: "built binary: fresh app sync --check exit 1 drift JSON+human; sync updated; second sync up-to-date; clean check exit 0; injected /extra route drift exit 1 without writing, then sync exit 0"
        status: pass
    human_judgment: false
  - id: D4
    description: "Map/routes/sync reflect the selected app mode (MODE-03 introspection side)"
    requirement: "MODE-03"
    verification:
      - kind: unit
        ref: "src/cli/map_tests.blood#api generated app reports api mode with one health route; src/cli/routes_tests.blood#api generated routes report api mode per route; src/cli/sync_tests.blood#api mode blocks reflect the selected mode"
        status: pass
    human_judgment: false

duration: 7min
completed: 2026-12-26
status: complete
---

# Phase 1 Plan 04: Map, Routes, and Sync Summary

**`kardio map`/`routes` static introspection over Kardio's own declaration parser (schema-exact deterministic graph, mode-aware route tables with channel middleware) and `kardio sync` updating only the five GENERATED blocks of `SKILLS.md` with prose preservation and exact `--check` drift semantics**

## Performance

- **Duration:** 7 min
- **Started:** 2026-12-26T18:43:29Z
- **Completed:** 2026-12-26T18:50:12Z
- **Tasks:** 3
- **Files modified:** 10 (6 created, 4 modified; SUMMARY.md itself excluded)

## Accomplishments
- `src/cli/parse.blood`: `HandlerSig` + `parse_handler_signature` (multiline and single-line signatures, comment-aware, sorted needs/fails, first-parameter and return types) and `TestLocation` + `parse_test_locations`/`parse_test_names` (namespace-qualified titles with 1-based lines for Plan 01-06)
- `src/cli/analysis.blood`: `ProjectGraph` with `RouteInfo`/`ChannelInfo` (internal middleware)/`StreamInfo`/`MigrationInfo`/`ModuleDep`; `analyze_project` resolves handler signatures, derives `tables`/`jobs` by whole-token occurrence, sorts every collection deterministically, and scans static module deps; `load_compiler_data`/`supplement_compiler_data` consume `blood map --json --outline`/`--deps` as empty-field-only supplement with graceful static fallback (D-14)
- `src/cli/map.blood`: `MapResult` mirroring `schemas/map.schema.json` exactly (no extra top-level keys, channel objects schema-strict without middleware, model `refinement` omitted when absent), deterministic graph nodes/edges (`route:<METHOD>:<path>`, input/output/needs/fails/uses_table/enqueues), `RoutesResult`/`build_routes_result` with per-entry mode and sorted channel middleware, and both human renderers (4-space depth indent, bold labels on TTY, `No <items> declared in <path>.` empty copy, zero ANSI non-TTY, no box-drawing glyphs)
- `src/cli/sync.blood`: five block renderers (routes starts `Mode: <fullstack|api>`), `compute_synced` (template creation when missing, byte-exact replacement between markers, appended sections for missing blocks), `run_sync` (`--check` never writes; drift `ok:false` with `SKILLS.md is out of date` + `Run kardio sync to regenerate the managed sections.`), and `render_sync_human` with the exact UI-SPEC lines
- `bin/kardio.blood`: `Command.Map`/`Command.Routes`/`Command.Sync` dispatch via `find_project_root("")` + `load_config` + `analyze_project` + `supplement_compiler_data` with `ToolRunner.Live`; sync drift maps to exit 1 in both modes
- Repo gates green: `blood check` ok, `blood test` 125 passed / 0 failed, `blood lint --json` count 0

## Task Commits

Each task was committed atomically:

1. **Task 1: Project analysis and `kardio map --json` end-to-end (tracer)** - `ccf19de` (feat)
2. **Task 2: `kardio routes --json` with mode metadata and human renderers for map/routes** - `e975747` (feat)
3. **Task 3: `kardio sync [--check] [--json]` GENERATED-block updater** - `82e65ac` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md only; STATE/ROADMAP owned by the orchestrator per dispatch constraints). Note: measured ledger range `732beab..82e65ac` counts 4 commits because an unrelated concurrent commit `23335f4` (docs: add Kardio logo) landed on main during execution; the three task commits above are this plan's.

## Files Created/Modified
- `src/cli/parse.blood` - `HandlerSig`/`parse_handler_signature`, `TestLocation`/`parse_test_locations`/`parse_test_names`
- `src/cli/analysis.blood` - `ProjectGraph` and info structs, `analyze_project`, `CompilerData`/`load_compiler_data`/`supplement_compiler_data`
- `src/cli/map.blood` - `MapResult` structs, `build_map_result`, `render_map_human`, `RoutesResult` structs, `build_routes_result`, `render_routes_human`
- `src/cli/sync.blood` - `SyncResult`, five block renderers, `compute_synced`, `run_sync`, `render_sync_human`
- `bin/kardio.blood` - `run_map_command`/`run_routes_command`/`run_sync_command` dispatch (replacing the 01-01 stub for map/routes/sync)
- `src/cli/map_tests.blood` - 10 tests (strict schema mirror, generated apps, fixture graph, supplement/fallback, human renderer, malformed error)
- `src/cli/routes_tests.blood` - 6 tests (generated shapes both modes, nested channel middleware, supplement, human renderers)
- `src/cli/sync_tests.blood` - 11 tests (pure block replacement/append/template, prose preservation, idempotency, check clean/drift, human copy, api, Fake supplement)
- `schemas/map.schema.json` - bundled pre-existing `app.mode` enum hunk (see disclosure below)
- `blood-lint.json` - allow `unused_fails` (see Deviations)

### Bundled pre-existing schema hunk (disclosure)

`schemas/map.schema.json` was dirty before this plan with a single phase-aligned hunk adding `"mode": {"enum": ["fullstack", "api"]}` to the `app` object. This plan's emitted `app.mode` is rejected by the committed schema's `additionalProperties: false` without that hunk, so per dispatch constraints the file was committed bundled with Task 1 (`ccf19de`) and the hunk is disclosed here. No other pre-existing dirty files were staged or touched; `schemas/check.schema.json` dirt remains untouched for Plan 01-05.

## Decisions Made
- Compiler supplement decoding accepts both shapes the toolchain actually emits (verified by probes): bare arrays when a path target is given, and wrapper objects (`outline`/`deps`+`modules` keys) for path-less `blood map --json --outline`/`--deps` runs with unknown fields tolerated. Live binary runs therefore supplement for real instead of silently degrading.
- `supplement_compiler_data` takes `move graph` (the checker rejects moving a read-borrow parameter out in the `.None` early return); call sites pass `move graph`. Semantics match the plan signature.
- Job `needs`/`fails` prefer the handler signature parsed from the job declaration file itself (capturing its rows and body context), falling back to sorted declaration rows; channel/stream handler files resolve under `app/actions/<handler>.blood` exactly like routes.
- `sync` human non-check output: updated runs print `SKILLS.md updated.`, unchanged runs print `SKILLS.md is up to date.` (plan specified only the check-mode lines and "a short updated/unchanged line").

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Lint gate] Allowlisted `unused_fails` for the plan-mandated `compute_synced` signature**
- **Found during:** Task 3 (lint gate)
- **Issue:** The mandated `fails { CliError, std.sys.IoError }` on the pure string function `compute_synced` triggers 2 `unused_fails` findings, breaking lint count 0; dropping the clause would break the mandated signature (same situation as 01-01/01-02 allowlists)
- **Fix:** Added `"unused_fails"` to `blood-lint.json` allow; signature unchanged
- **Files modified:** `blood-lint.json`
- **Verification:** `blood lint --json` count 0; signature as planned
- **Committed in:** `82e65ac`

**2. [Rule 1 - Lint] Removed ~200 needless clones across the new files**
- **Found during:** Tasks 1-3 (lint gates: 60 + 105 + 52 findings initially)
- **Issue:** Defensive `.clone()` calls on borrow parameters broke the 0-finding gate in `analysis.blood`, `map.blood`, `sync.blood`, the three new test files, and `bin/kardio.blood`
- **Fix:** Span-driven removal of exactly the lint-flagged clone spans (deduplicated by byte span, verified segment-by-segment), plus dropping `@derive(Copy)` from `TestLocation` (`str` never copies) and converting `sy_sorted_unique` to a `move` parameter as the checker requires
- **Files modified:** `src/cli/analysis.blood`, `src/cli/map.blood`, `src/cli/sync.blood`, `src/cli/map_tests.blood`, `src/cli/routes_tests.blood`, `src/cli/sync_tests.blood`, `bin/kardio.blood`, `src/cli/parse.blood`
- **Verification:** `blood check` ok, `blood lint --json` count 0, all 27 plan tests pass after each pass
- **Committed in:** `ccf19de`, `e975747`, `82e65ac`

**3. [Rule 1 - Test expectation] Corrected two sync test expectations to match verified behavior**
- **Found during:** Task 3 (first sync test run)
- **Issue:** The styled-hint assertion expected the literal `hint: Run...` but `hint_block` bolds `hint:` (ANSI sits between the label and the text); the template-creation assertion wrongly expected services to be non-empty when the fixture handlers declare no needs (block correctly renders `(no services declared)`)
- **Fix:** Assertions only; implementation matched UI-SPEC/plan in both cases
- **Files modified:** `src/cli/sync_tests.blood`
- **Verification:** sync tests 11/11 pass
- **Committed in:** `82e65ac`

---

**Total deviations:** 3 auto-fixed (1 Rule 2 lint-gate, 2 Rule 1 lint/test)
**Impact on plan:** No scope change. All fixes were required by the 0-finding lint gate, the Blood ownership checker, or correct test expectations; the bundled `map.schema.json` hunk is disclosed above per dispatch constraints.

## Known Stubs

| Stub | File | Line | Description |
|------|------|------|-------------|
| Migration `applied` flag | `src/cli/map.blood` | 229 | Always `false` in Phase 1: static analysis lists migration files only; applied state needs the Phase 2/3 database runtime (`kardio db status`) |
| Remaining command dispatch | `bin/kardio.blood` | 300 | `map`/`routes`/`sync` are fully wired; `check`/`test` still emit the intentional 01-01 `kardio::internal::error` stub until plans 01-05/01-06 replace them |

## Issues Encountered
- Live `blood map --json --outline`/`--deps` (path-less) return wrapper objects, not the bare arrays a path-targeted run returns; the decoder handles both (see Decisions). Probed directly against the 0.0.23 binary before writing the loader.
- An unrelated concurrent commit (`23335f4`, logo/docs) landed on main between Task 2 and Task 3 and also committed the previously untracked `docs/assets/` SVGs; left untouched, noted in Task Commits.
- `str` fields never derive `Copy` in Blood 0.0.23 (`invalid_copy: field holds text, which never copies`), so `TestLocation`/`ModuleDep`/`CompilerData` carry `Show, Eq` only.
- Pre-existing dirty files (docs/, README.md, ROADMAP.md, .planning/*, AGENTS.md, CONTRIBUTING.md, untracked state.json/reports/research_notes) were left untouched per dispatch constraints; only this plan's files were staged, explicitly per path.

## Verification

| Check | Result |
|-------|--------|
| `blood test --json src/cli/map_tests.blood src/cli/routes_tests.blood src/cli/sync_tests.blood` | ok, 27 passed / 0 failed |
| `blood check && blood lint --json` | ok, lint `"count":0` |
| `blood test` (full suite) | ok, 125 passed / 0 failed |
| `kardio map --json` (built binary, generated app) | exit 0; exact schema keys incl. `app.mode:"fullstack"`; routes sorted, health `tables:[]`, summary 2/0/1/0/1; human mode indented glyph-free |
| `kardio routes --json` (built binary) | exit 0 fullstack (2 routes, per-route mode) and api app (1 route, mode api); empty channels/streams arrays |
| `kardio sync --check` (built binary) | drift exit 1 with exact JSON message/hint and human headline, nothing written; clean exit 0 `SKILLS.md is up to date.`; second `sync` idempotent `updated:false` |

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Plan 01-05 (`check`) can reuse `analyze_project`/`ProjectGraph` and `parse_handler_signature` for needs/fails contract checks, and `supplement_compiler_data` for compiler cross-checks.
- Plan 01-06 (`test`) can consume `parse_test_locations` to map `blood test --json` choice names onto user test file/line, and `module_deps` for changed-file mapping.
- The remaining `bin/kardio.blood` stubs are `check` and `test` only.

## Self-Check: PASSED

- All 10 created/modified files verified on disk (`src/cli/{analysis,map,sync,map_tests,routes_tests,sync_tests,parse}.blood`, `bin/kardio.blood`, `schemas/map.schema.json`, `blood-lint.json`) plus this SUMMARY.md
- Commits `ccf19de`, `e975747`, `82e65ac` verified ancestors of HEAD; `git rev-list --count 732beab..HEAD` = 4 at SUMMARY write (includes unrelated concurrent `23335f4`, disclosed above)
- `blood check` ok; plan suites 27/27; full suite 125/125; `blood lint --json` count 0; binary smokes (map/routes JSON+human both modes, sync drift/clean/idempotent exits) verified
- Working tree contains only the pre-existing unrelated dirty files listed by the orchestrator; no `STATE.md`/`ROADMAP.md` changes were made by this plan

---
*Phase: 01-cli-and-agent-contract*
*Completed: 2026-12-26*
