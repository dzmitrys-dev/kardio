---
phase: 02-http-routing-and-channels
plan: 03
subsystem: cli
tags: [dx-01, route-grammar, handler-contracts, limits, legacy-patch, diagnostics, map, sync, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02
    provides: "reconciled SPEC/CLI DX-01 arrow grammar, config templates and schema policy"
provides:
  - "DX-01 arrow route/channel/stream grammar with nested group/middleware stacks and declaration-order middleware"
  - "D-19 limits override parser and analyzer resolving group/targeted overrides without route-entry fields"
  - "Handler-sourced route/channel/stream contracts resolved once from app/actions and app/channels"
  - "Order-preserving lowering with stream middleware and GeneratedLimits output"
  - "kardio::route::legacy_signature verified patch plus invalid_pattern/param_mismatch/invalid_limits/handler_without_route checks"
  - "routes --json limits/stream fields and schema-strict map --json with sync stream services"
affects: [02-04, 02-05, 02-13, 02-17, 02-18]

actuals:
  tokens: 42953
  tasks: 3
  commits: 6
plan_head_before: 889f200d5ea3fc0bb40ac21ff78be6fe7f274a91
plan_head_after: 887a1533141ffeff7bb763ffe1cad263e6888e3f

tech-stack:
  added: []
  patterns:
    - "route/channel/stream declarations carry only method/kind, path, handler, file/line, middleware and legacy metadata; signature data resolves from handler modules"
    - "limits blocks parse into LimitBlock records resolved by enclosing scope line span and targeted method/path matching"
    - "legacy declarations keep end-line spans for verified unified-diff patches that preserve indentation and group context"
    - "declaration order is preserved for middleware; only generated route entries sort deterministically by path/method/handler"

key-files:
  created: []
  modified:
    - src/cli/parse.blood
    - src/cli/analysis.blood
    - src/cli/lower.blood
    - src/cli/errors.blood
    - src/cli/checks.blood
    - src/cli/diagnostics.blood
    - src/cli/map.blood
    - src/cli/sync.blood
    - src/cli/templates.blood
    - src/cli/gen.blood
    - src/cli/parse_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/check_tests.blood
    - src/cli/diagnostics_tests.blood
    - src/cli/map_tests.blood
    - src/cli/sync_tests.blood
    - src/cli/new_tests.blood
    - src/cli/templates_tests.blood
    - src/cli/gen_tests.blood

key-decisions:
  - "Route/channel/stream declarations drop input_type/output_type/event_type; analysis resolves contracts once from app/actions/<handler>.blood or app/channels/<handler>.blood"
  - "Limits blocks parse into separate LimitBlock records resolved by group scope spans (outer→inner, inner wins) plus targeted method/path blocks; strict parse rejects invalid entries while the lenient scan feeds kardio::route::invalid_limits"
  - "Legacy route/channel/stream declarations carry legacy/legacy_end_line; verified patches replace only the declaration span with an arrow line and attach only when the handler resolves"
  - "Generated route entries keep method/path/handler/middleware/GeneratedLimits only; templates ROUTES_BLOOD/ROUTES_BLOOD_API were advanced to arrow form to keep generated apps check-clean before Plan 02-04"
  - "routes --json exposes resolved limits and stream needs/fails/middleware while map --json stays schema-strict and omits limits"
  - "Added kardio::route::handler_without_route for orphan handler/module detection required by check tests"

patterns-established:
  - "Handler contract single source: route lines never duplicate parameters, needs or fails; analysis and lowering consume handler files"
  - "Order-preserving middleware accumulation from nested middleware/group blocks; generated entries sort by (path, method, handler) only"
  - "Legacy migration as verified patch diagnostic: make_verified_patch validates diff.apply_unified round-trip and line spans preserve surrounding group/middleware context"
  - "Limits override validation via strict parser issues + lenient checker diagnostics with stable kardio::route::invalid_limits code"

requirements-completed: [DX-01, HTTP-02, HTTP-03]

coverage:
  - id: D1
    description: "DX-01 arrow grammar, nested group/middleware stacks, limits parsing, handler-sourced contracts and order-preserving lowering"
    requirement: "HTTP-02"
    verification:
      - kind: unit
        ref: "src/cli/parse_tests.blood#arrow declarations parse lowercase verbs paths handlers and order"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#limits blocks accumulate outer to inner and targeted overrides win"
        status: pass
      - kind: unit
        ref: "src/cli/routes_tests.blood#fixture routes preserve nested declaration-order middleware and handler contracts"
        status: pass
      - kind: unit
        ref: "src/cli/routes_tests.blood#routes json exposes group prefixes and resolved limits without route signatures"
        status: pass
      - kind: other
        ref: "blood test --json src/cli/parse_tests.blood src/cli/routes_tests.blood -> 21 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D2
    description: "Legacy legacy_signature error with verified patch, route pattern/duplicate/param/orphan/limits checks, and legacy-safe lowering refresh"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/check_tests.blood#legacy route emits verified patch that applies and rechecks clean"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#legacy channel and stream emit legacy signature diagnostics with patches"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#invalid limits overrides emit deterministic route diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/diagnostics_tests.blood#legacy declarations skip lowering refresh until the patch is applied"
        status: pass
      - kind: integration
        ref: "blood test --json src/cli/check_tests.blood src/cli/diagnostics_tests.blood -> 35 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D3
    description: "routes/map/sync outputs and fixtures aligned with handler-sourced contracts, declaration order, group prefixes and limits metadata"
    requirement: "HTTP-03"
    verification:
      - kind: unit
        ref: "src/cli/map_tests.blood#map exposes group prefixes middleware order and handler-sourced contracts"
        status: pass
      - kind: unit
        ref: "src/cli/sync_tests.blood#sync routes block reflects group prefixes channels streams and stream services"
        status: pass
      - kind: integration
        ref: "blood test --json src/cli/map_tests.blood src/cli/sync_tests.blood src/cli/routes_tests.blood src/cli/diagnostics_tests.blood -> 41 passed, 0 failed"
        status: pass
      - kind: other
        ref: "blood check && blood test && blood lint --json -> check ok, 216 passed/0 failed, lint count 0"
        status: pass
    human_judgment: false

duration: 18min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 03: DX-01 Route Grammar and Handler-Sourced Contracts Summary

**DX-01 arrow route grammar with group/middleware stacks, D-19 limits overrides, handler-sourced contracts and patchable legacy-signature diagnostics**

## Performance

- **Duration:** 18 min
- **Started:** 2026-12-27T05:52:05Z
- **Completed:** 2026-12-27T06:10:49Z
- **Tasks:** 3
- **Files modified:** 19

## Accomplishments

- `src/cli/parse.blood` now parses the locked DX-01 arrow grammar (`get/post/put/patch/delete/head/options`, `channel`, `stream` with `=> handler`), nested `group`/`middleware` stacks that accumulate prefixes and declaration-order middleware, empty route/group/middleware edge cases, legacy inline declarations with `legacy`/`legacy_end_line` spans, `LimitOverrides`/`LimitBlock` parsing (scope spans + targeted blocks, strict vs lenient issue reporting), `normalize_route_pattern`, `route_pattern_params`, and handler parameter parsing.
- `src/cli/analysis.blood` resolves every route/stream contract from `app/actions/<handler>.blood` and channel contracts from `app/channels/<handler>.blood` (lifecycle `needs`/`fails` fallback), preserves middleware declaration order, extends `StreamInfo` with middleware/needs/fails, and exposes per-declaration resolved `limits` on `RouteInfo`/`ChannelInfo`/`StreamInfo`.
- `src/cli/lower.blood` emits `GeneratedRoute` entries with declaration-order middleware, stream middleware and `GeneratedLimits`, sorting entries only by `(path, method, handler)` and never emitting route signatures/needs/fails.
- `src/cli/errors.blood`/`src/cli/checks.blood` add `kardio::route::legacy_signature` with contract diffs, hints and verified unified-diff patches that rewrite only the legacy declaration span (preserving indentation and group context); plus `invalid_pattern`, `param_mismatch`, `invalid_limits`, orphan handler/module (`handler_without_route`) checks, duplicate detection across group prefixes, and limits validation (keys, bounds, `body_plan`, Spool positive bound, targeted uniqueness).
- `src/cli/diagnostics.blood` skips route lowering while legacy declarations or invalid limits exist, leaving `app/generated/routes.blood` untouched until the verified patch is applied and rechecked.
- `src/cli/map.blood` adds resolved `limits` to `routes --json` route/channel/stream objects and stream `needs`/`fails`/`middleware`, while `map --json` stays strict; `src/cli/sync.blood` includes grouped paths, channels/streams and stream needs in generated SKILLS blocks.

## Task Commits

Each task was committed atomically:

1. **Task 1: Parse arrow declarations, resolve handler contracts from handler files, and preserve order in lowering (tracer)** - `ae277ec` (feat)
2. **Task 2: Emit legacy-signature error with verified patch and route-pattern/duplicate/handler checks** - `0ccb010` (feat)
3. **Task 3: Align map, routes and sync outputs/tests with order-preserving single-declaration analysis** - `887a153` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/cli/parse.blood` — arrow grammar, group/middleware stacks, limits parser, legacy spans, pattern normalization, handler params
- `src/cli/analysis.blood` — handler/channel contract resolution, declaration-order middleware, stream fields, resolved limits
- `src/cli/lower.blood` — declaration-order middleware + stream middleware + `GeneratedLimits` emission
- `src/cli/errors.blood` — legacy/pattern/param/limits/handler-without-route code constants
- `src/cli/checks.blood` — legacy patch diagnostics, pattern/param/limits/orphan/duplicate checks
- `src/cli/diagnostics.blood` — legacy/invalid-limits lowering skip and lower_routes wiring
- `src/cli/map.blood` — `routes --json` limits and stream contract fields; strict map output preserved
- `src/cli/sync.blood` — stream needs in services block; grouped/channel/stream routes verified
- `src/cli/templates.blood` — arrow `ROUTES_BLOOD`/`ROUTES_BLOOD_API` templates
- `src/cli/gen.blood` — lower_routes call updated to pass parsed limits blocks
- `src/cli/parse_tests.blood` — arrow, group/middleware order, legacy spans, limits, pattern and lowering tests
- `src/cli/routes_tests.blood` — arrow fixture, handler-sourced contract change test, routes limits/group test
- `src/cli/check_tests.blood` — legacy apply+recheck, missing-handler, channel/stream legacy, pattern/duplicate/orphan/param/limits tests
- `src/cli/diagnostics_tests.blood` — legacy lowering skip/refresh test and ignored diagnostic not refreshed assertion
- `src/cli/map_tests.blood` — arrow/channel module fixture, group/handler contract test
- `src/cli/sync_tests.blood` — arrow fixtures and group/channel/stream sync test
- `src/cli/new_tests.blood` — arrow template assertions
- `src/cli/templates_tests.blood` — arrow template assertions
- `src/cli/gen_tests.blood` — arrow health route assertion

## Decisions Made

- Route/channel/stream declaration structs carry only method/kind, path, handler, file/line, middleware and legacy metadata; contracts resolve once from handler modules.
- Limits blocks resolve by enclosing scope line span plus targeted method/path matching (outer→inner, inner wins; targeted wins last); strict parsing rejects invalid entries while the lenient scan feeds `kardio::route::invalid_limits`.
- Legacy migration diagnostics attach a verified patch only when the handler resolves; lowering refresh is skipped while legacy or invalid-limit declarations exist.
- Generated route sorting orders entries by `(path, method, handler)` while preserving per-route declaration-order middleware.
- `routes --json` exposes `limits` and stream `needs`/`fails`/`middleware`; `map --json` remains schema-strict without limits; `sync` services include stream needs.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Advanced route templates to arrow form during Task 1**
- **Found during:** Task 1 (`blood check` / full-suite readiness)
- **Issue:** `run_check` on `run_new` apps (check/mode/tls tests) would emit the new `kardio::route::legacy_signature` error for the existing legacy `ROUTES_BLOOD`/`ROUTES_BLOOD_API`, and `lower_routes`' new limits argument required call-site updates outside the plan file list.
- **Fix:** Converted `ROUTES_BLOOD`/`ROUTES_BLOOD_API` to `get "/health" => health` / `get "/" => index`, updated `new_tests`/`templates_tests`/`gen_tests` assertions (plus `map_tests`/`sync_tests` RouteInfo literal/limits dummy and `gen.blood` lower_routes call), leaving the rest of Plan 02-04's generator/template migration for that plan.
- **Files modified:** `src/cli/templates.blood`, `src/cli/gen.blood`, `src/cli/new_tests.blood`, `src/cli/templates_tests.blood`, `src/cli/gen_tests.blood`, `src/cli/map_tests.blood`, `src/cli/sync_tests.blood`, `src/cli/diagnostics.blood`
- **Verification:** full `blood test` 216 passed; `blood check`, `blood lint --json` count 0
- **Committed in:** `ae277ec`

**2. [Rule 2 - Missing Critical] Added `kardio::route::handler_without_route` orphan handler/module check**
- **Found during:** Task 2 (handler-without-route and orphan-handler acceptance/tests)
- **Issue:** The plan required handler-without-route/orphan handler diagnostics and check tests, but no existing code or stable code constant implemented them.
- **Fix:** Added `CODE_ROUTE_HANDLER_WITHOUT_ROUTE` and checks for unreferenced `app/actions/*.blood` handlers and `app/channels/*.blood` modules; updated three existing check fixtures whose helper action files became orphans under the new rule (added routes or renamed `boom` action file).
- **Files modified:** `src/cli/errors.blood`, `src/cli/checks.blood`, `src/cli/check_tests.blood`
- **Verification:** `blood test --json src/cli/check_tests.blood src/cli/diagnostics_tests.blood` 35 passed; lint 0
- **Committed in:** `0ccb010`

---

**Total deviations:** 2 auto-fixed (1 blocking, 1 missing critical)
**Impact on plan:** No scope creep; both were required to keep generated apps check-clean and satisfy the plan's orphan/handler diagnostic contract.

## Issues Encountered

- Concurrent docs-only commits (`defced2`, `695970a`, `8876188`) landed on `main` between task commits from other sessions; they touched disjoint docs/presentation files and were left untouched. The measured ledger range `889f200..887a153` therefore counts 6 commits (3 task commits + 3 concurrent docs commits).
- Pre-existing untracked `.planning/state.json` and concurrent `presentation.json`/`scripts/check-presentation.mjs` changes were left unstaged during task commits.

## Threat Flags

None — all changes stay within the plan threat model (T-02-09 verified patches, T-02-10 bounded scanner/pattern checks, T-02-11 handler-only contract resolution, T-02-12 linear scans).

## User Setup Required

None - no external service configuration required.

## Verification Evidence

- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, `picked: 216`, `passed: 216`, `failed: 0`, `skipped: 0`, `refused: 0`
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`
- `blood test --json src/cli/parse_tests.blood src/cli/routes_tests.blood` -> `ok: true`, `passed: 21`, `failed: 0`
- `blood test --json src/cli/check_tests.blood src/cli/diagnostics_tests.blood` -> `ok: true`, `passed: 35`, `failed: 0`
- `blood test --json src/cli/map_tests.blood src/cli/sync_tests.blood src/cli/routes_tests.blood src/cli/diagnostics_tests.blood` -> `ok: true`, `passed: 41`, `failed: 0`
- Tracer feedback gate re-ran Task 1 verify (21 passed, check ok, lint 0) before expanding to Tasks 2-3.

## Next Phase Readiness

- Plan 02-04 can migrate `gen.blood` route markers/demo fixtures/templates snapshots to DX-01 arrow syntax; templates already emit arrow route entries and check tests are green.
- Plan 02-05 can consume `GeneratedLimits` with `GeneratedRoute` and extend `lower_routes` with handler metadata; `lower_routes` now accepts parsed `LimitBlock` list.
- Plan 02-17 should document the `routes --json` `limits` shape and reuse the shared limits validation; all other DX-01 contract docs were reconciled in Plan 02-02.

## Self-Check: PASSED

- Key modified files exist: `src/cli/parse.blood`, `src/cli/analysis.blood`, `src/cli/lower.blood`, `src/cli/checks.blood`, `src/cli/map.blood`, `src/cli/sync.blood`
- Task commits verified ancestors of HEAD: `ae277ec`, `0ccb010`, `887a153`
- Re-ran plan verification: `blood check` ok, `blood test` 216 passed/0 failed, `blood lint --json` count 0

---

*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
