---
phase: 02-http-routing-and-channels
plan: 17
subsystem: cli
tags: [check, diagnostics, introspection, map, routes, sync, middleware, channels, health, topics, shareability, secret-refs, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 03
    provides: "DX-01 arrow grammar, handler-sourced contracts, limits blocks and route/pattern/duplicate checks"
  - phase: 02-http-routing-and-channels
    plan: 06
    provides: "SecretRef parsing, validate_secret_refs and secret_refs diagnostics"
  - phase: 02-http-routing-and-channels
    plan: 09
    provides: "Middleware Next contract, resolve_middleware_sigs and lowering fallback"
  - phase: 02-http-routing-and-channels
    plan: 12
    provides: "Health built-in route specs and health_route_reserved"
  - phase: 02-http-routing-and-channels
    plan: 14
    provides: "Typed Hub topics, route-derived topic constructors and ProjectGraph.topics"
  - phase: 02-http-routing-and-channels
    plan: 15
    provides: "Channel module contracts, realtime model-spec gate and channel test discovery/widening"
provides:
  - "Complete Phase 2 kardio check rules: middleware resolution/contract/placement, health path reservation, typed Hub topics, worker-reachable shareability, normal-check secret_refs syntax"
  - "Stable diagnostic codes/contracts/hints and verified patches for health_reserved, sql.Db needs replacement, legacy declarations and secret-ref empty entries"
  - "Built-in health routes in ProjectGraph.routes with builtin/route_kind metadata and deterministic (path, method, handler) ordering"
  - "Documented routes --json metadata (builtin, route_kind, limits, channel lifecycle, stream topic) while map --json stays strict schema v1"
  - "Sync blocks with builtin markers and channel/stream kind/topic metadata; deterministic channel model spec discovery tests"
  - "Phase 2 end-to-end static acceptance fixture covering check diagnostics, introspection, sync byte preservation and legacy patch verification"
affects: [02-18, 02-19, 02-20]

actuals:
  tokens: 34431
  tasks: 3
  commits: 3
  plan_head_before: 72ef827c7ec16da074331ca94765d86208b0eb32
  plan_head_after: 08c209600c07e9937dbbba46b4deb61cf2545a38

tech-stack:
  added: []
  patterns:
    - "Phase 2 check diagnostics use existing ContractKind values with deterministic sorted output by (file, line, column, code) and verified patches via make_verified_patch"
    - "Shareability accepts known kardio/std shareable services, app shareable services and plain app services whose layers use only std.sync Mutex/Shared/Atomic/Channel/Semaphore state"
    - "Typed topic validation scans topic_from_key/Hub subscribe/broadcast string literals and matches route-derived channel/stream path patterns; generated constructors pass"
    - "Built-in health routes enter ProjectGraph.routes with builtin=true, route_kind=reply and file=kardio; routes --json documents the shape, map --json stays strict schema v1"
    - "Sync routes blocks mark builtins with (builtin) and channels/streams with kind + generated topic constructor while preserving bytes outside GENERATED markers"

key-files:
  created:
    - src/cli/checks_phase2_tests.blood
  modified:
    - src/cli/errors.blood
    - src/cli/checks.blood
    - src/cli/analysis.blood
    - src/cli/map.blood
    - src/cli/sync.blood
    - src/cli/check_tests.blood
    - src/cli/diagnostics_tests.blood
    - src/cli/map_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/sync_tests.blood
    - src/cli/testcmd_tests.blood
    - src/cli/teststate_tests.blood
    - docs/CLI.md
    - docs/IMPLEMENTATION-NOTES.md
    - site/demo/shop/app/effects.blood

key-decisions:
  - "Built-in /health/live and /health/ready routes are part of ProjectGraph.routes (builtin=true, route_kind=reply, file=kardio, handler health_live/health_ready), sorted with user routes by (path, method, handler); user duplicates stay in the list and are rejected by kardio check with kardio::route::health_reserved."
  - "kardio routes --json adds builtin, route_kind, limits, channel state/client/server event types and stream topic metadata as documented CLI-shape fields, while map --json remains strict against schemas/map.schema.json v1 without builtin/route_kind/limits fields or channel middleware."
  - "New stable diagnostic codes are kardio::middleware::missing, kardio::middleware::invalid_contract, kardio::route::health_reserved, kardio::hub::unknown_topic and kardio::needs::not_shareable; all use existing contract kinds with hints and verified patches where mechanical (health line removal, sql.Db -> kardio.Db, legacy arrow rewrite, empty secret-ref removal)."
  - "Worker-reachable needs accept kardio.Db/Queue/Hub/Crypto/SessionStore/Telemetry/Health, std.sys.Clock/Fs/Net/Random, std.tasks.Tasks, app shareable services and plain app services with thread-safe std.sync state; std.sys.Env/Process, sql.Db, non-shareable/unknown services are rejected."
  - "Normal kardio check runs validate_secret_refs over base and profile [security] tables; literal/invalid refs fail with kardio::config::invalid_secret_ref and redacted messages, while empty dev/test lists and valid env:/file: refs pass."
  - "Task 2 discovery/widening behavior was already implemented by Plan 02-15; this plan added deterministic channel model-spec mapping/selection tests instead of changing testcmd/teststate code."

patterns-established:
  - "Route-derived topic pattern matching accepts :param/*catch-all segments with one non-empty key segment, root for /, and rejects raw wildcards; generated constructors remain the preferred call sites."
  - "Shareability analysis parses app service and layer declarations (namespace-qualified) and aggregates direct layer state field types without executing project code."
  - "Introspection metadata derives once from analysis graph and flows to routes/map/sync; built-in routes use the same graph ordering and never silently override user duplicates."
  - "End-to-end Phase 2 fixture injects each invalid source shape and asserts stable code/severity/contract/hint/patch plus recheck after applying patches."

requirements-completed: [HTTP-02, HTTP-05, HTTP-08, HEALTH-01, RT-01]

coverage:
  - id: D1
    description: "Phase 2 route/limits/secret-ref static checks emit stable diagnostics with sorted output and verified patches"
    requirement: "HTTP-02"
    verification:
      - kind: unit
        ref: "src/cli/check_tests.blood#phase 2 diagnostics keep strict schema v1 sorting and contracts"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 route pattern duplicate across group prefix and invalid limits diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 normal check validates secret refs syntax without echoing literals"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 reserved health routes emit stable diagnostics with verified patch"
        status: pass
      - kind: other
        ref: "blood test --json src/cli/check_tests.blood src/cli/checks_phase2_tests.blood src/cli/diagnostics_tests.blood -> 51 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D2
    description: "Middleware module resolution, run signature/needs/fails contract and placement checks with .Route diagnostics"
    requirement: "HTTP-05"
    verification:
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 middleware missing invalid and misplaced diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 clean multi-feature fixture passes own checks"
        status: pass
      - kind: integration
        ref: "blood test --json src/cli/check_tests.blood src/cli/checks_phase2_tests.blood src/cli/diagnostics_tests.blood -> 51 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D3
    description: "Worker-reachable shareability enforcement and app shareable/thread-safe service acceptance"
    requirement: "HTTP-08"
    verification:
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 shareability accepts shareable and thread-safe services and rejects non-shareable effects"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 shareability checks middleware channel lifecycle and stream needs"
        status: pass
      - kind: unit
        ref: "src/cli/diagnostics_tests.blood#phase 2 diagnostics sort deterministically and needs patch rechecks clean"
        status: pass
    human_judgment: false
  - id: D4
    description: "Built-in health route reservation diagnostics and builtin/route_kind introspection metadata"
    requirement: "HEALTH-01"
    verification:
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 reserved health routes emit stable diagnostics with verified patch"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 end-to-end fixture passes checks and introspection metadata"
        status: pass
      - kind: unit
        ref: "src/cli/routes_tests.blood#generated fullstack routes carry mode and exact shape"
        status: pass
      - kind: unit
        ref: "src/cli/map_tests.blood#generated fullstack map conforms to schema shape with exact values"
        status: pass
    human_judgment: false
  - id: D5
    description: "Channel module/realtime model-spec gate, typed topic validation and deterministic channel test discovery"
    requirement: "RT-01"
    verification:
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 channel realtime model spec gate and channel contract diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 typed topic validation accepts generated and route-derived keys and rejects unknown literals"
        status: pass
      - kind: unit
        ref: "src/cli/testcmd_tests.blood#channel model spec edits select that model test deterministically"
        status: pass
      - kind: unit
        ref: "src/cli/teststate_tests.blood#channel model spec files map to themselves deterministically"
        status: pass
    human_judgment: false
  - id: D6
    description: "End-to-end Phase 2 acceptance fixture: clean checks, injected violations/patches, routes/map strictness, sync byte preservation and docs alignment"
    requirement: "HTTP-02"
    verification:
      - kind: e2e
        ref: "src/cli/checks_phase2_tests.blood#phase2 end-to-end fixture passes checks and introspection metadata"
        status: pass
      - kind: e2e
        ref: "src/cli/checks_phase2_tests.blood#phase2 end-to-end violations yield stable diagnostics and recheck patches"
        status: pass
      - kind: e2e
        ref: "src/cli/checks_phase2_tests.blood#phase2 legacy declaration patch applies and rechecks clean"
        status: pass
      - kind: other
        ref: "blood check && blood test --json -> 490 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0"
        status: pass
    human_judgment: false

duration: 19min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 17: Phase 2 Static Checks and Introspection Summary

**Complete Phase 2 `kardio check` rules (middleware, health reservation, typed topics, shareable worker needs, secret-ref syntax) plus built-in health routes and metadata in `routes --json`/`map`/`sync`, deterministic channel spec selection, and an end-to-end acceptance fixture**

## Performance

- **Duration:** 19 min
- **Started:** 2026-12-27T12:38:30Z
- **Completed:** 2026-12-27T12:57:51Z
- **Tasks:** 3
- **Files modified:** 16 (1 created, 15 modified)

## Accomplishments

- `src/cli/errors.blood`/`checks.blood`: added stable codes `kardio::middleware::missing`, `kardio::middleware::invalid_contract`, `kardio::route::health_reserved`, `kardio::hub::unknown_topic`, `kardio::needs::not_shareable`; middleware modules resolve `app/middleware/<name>.blood` with `namespace app.middleware.<name>` and `run(req, next)`/needs/fails contract checks; misplaced middleware blocks outside `app/routes.blood` are rejected; user declarations of `/health/live`/`/health/ready` emit `.Route` diagnostics with verified line-removal patches.
- Typed topic validation scans `topic_from_key` and `Hub.subscribe`/`Hub.broadcast` string literals across `app/**/*.blood`, matches them against route-derived channel/stream path patterns (`:param`/`*name`, root), rejects wildcards/unknown keys with `.Hub` diagnostics, and accepts generated topic constructors and valid route keys.
- Worker-reachable shareability parses app `service`/`shareable service` and `layer` declarations across `app/**/*.blood`; accepts known shareable kardio/std services, app shareable services, and plain app services whose layer state is `std.sync.Mutex`/`Shared`/`Atomic`/`Channel`/`Semaphore`; rejects `std.sys.Env`, `std.sys.Process`, `sql.Db`, unknown/non-shareable services with `.Needs` contracts, hints, and a verified `sql.Db` -> `kardio.Db` patch when mechanical. `site/demo/shop/app/effects.blood` now declares `app.Orders`/`app.Receipts` as `shareable service`.
- Normal `kardio check` runs `validate_secret_refs`: literals/invalid `env:`/`file:` syntax fail with `kardio::config::invalid_secret_ref` (`.Tls`, hint, no value echo, no patch for literal values), valid refs and empty dev/test lists pass, and empty-string entries carry a verified removal patch.
- `src/cli/analysis.blood`: built-in `/health/live`/`/health/ready` routes enter `ProjectGraph.routes` with `builtin=true`, `route_kind="reply"`, `file="kardio"`, handlers `health_live`/`health_ready`, sorted with user routes by `(path, method, handler)`; `RouteInfo`/`ChannelInfo`/`StreamInfo` carry `route_kind` (`reply`/`sse`/`upgrade`). `src/cli/map.blood` adds `builtin`/`route_kind`/limits/channel lifecycle metadata/topic to `routes --json` while `map --json` remains schema-strict v1 with deterministic ordering and no channel middleware.
- `src/cli/sync.blood`: routes block marks built-in health routes `(builtin)` and lists channel/stream route kind + generated topic constructor; bytes outside GENERATED markers and `--check` drift semantics are unchanged. `testcmd`/`teststate` channel spec discovery/`--changed` widening from Plan 02-15 was verified and covered with deterministic mapping/selection tests.
- New `src/cli/checks_phase2_tests.blood` covers per-rule diagnostics, secret-ref normal check behavior, shareability contexts, realtime channel gate, typed topics, and an end-to-end multi-feature fixture with clean checks, injected violations/patches, `routes --json`/`map --json` assertions, and `sync` byte preservation. `docs/CLI.md` and `docs/IMPLEMENTATION-NOTES.md` document the check scope, limits/map/routes shapes and built-in health marker.

## Task Commits

Each task was committed atomically:

1. **Task 1: Complete Phase 2 static check rules with stable diagnostics and verified patches (tracer)** - `7e4a01e` (feat)
2. **Task 2: Introspection updates for built-in health, route kinds, channels/streams, topics; test discovery/widening** - `e0ed1cb` (feat)
3. **Task 3: Phase 2 check/introspection end-to-end acceptance fixture** - `08c2096` (test)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/cli/checks.blood` — middleware/health/topic/shareability/secret-ref check helpers and `own_checks` wiring
- `src/cli/errors.blood` — new Phase 2 diagnostic code constants
- `src/cli/checks_phase2_tests.blood` — new Phase 2 check/introspection test suite (12 tests)
- `src/cli/check_tests.blood` — Phase 2 strict schema/sorting/contract test
- `src/cli/diagnostics_tests.blood` — Phase 2 sorting and needs patch recheck test
- `src/cli/analysis.blood` — built-in health routes, `route_kind`/`builtin` fields and graph ordering
- `src/cli/map.blood` — documented `routes --json` metadata fields; strict `map --json` preserved
- `src/cli/sync.blood` — builtin markers and channel/stream kind/topic metadata in routes block
- `src/cli/routes_tests.blood` — strict mirror fields and built-in route expectations
- `src/cli/map_tests.blood` — built-in route ordering/summary and strict schema assertions
- `src/cli/sync_tests.blood` — updated routes block expectations for builtins/kind/topic
- `src/cli/testcmd_tests.blood` — deterministic channel model spec selection test
- `src/cli/teststate_tests.blood` — deterministic channel model spec mapping/widening test
- `site/demo/shop/app/effects.blood` — `app.Orders`/`app.Receipts` marked `shareable service`
- `docs/CLI.md` — check scope, D-19 limits semantics, routes --json shape, map strictness, sync notes
- `docs/IMPLEMENTATION-NOTES.md` — Phase 2 check/introspection/secret-ref scope, remaining Phase 3/5 checks

## Decisions Made

- Built-in health routes live in `ProjectGraph.routes` with `builtin: true`, `route_kind: "reply"` and `file: "kardio"`; route sorting is `(path, method, handler)` so user duplicates stay in the graph and diagnostics report them instead of silently merging.
- `routes --json` exposes `builtin`, `route_kind`, effective `limits` (null fields when unset), channel lifecycle types and stream topic; `map --json` stays schema-strict v1 with no new fields and channels without middleware.
- Shareability accepts exact known kardio/std shareable services, app `shareable service` declarations, and plain app services with only thread-safe `std.sync` layer state; it rejects `std.sys.Env`, `std.sys.Process`, `sql.Db`, unknown and non-shareable services.
- Topic validation rejects literal keys that match no declared channel/stream route pattern (including raw `*` wildcards) while passing generated constructors and valid route-derived keys.
- Normal `kardio check` validates `[security] secret_refs` in base and profile tables, never echoing literal values; deploy-only prod secret rules remain for Plan 02-18.
- Channel test discovery/widening from Plan 02-15 already satisfied Task 2; deterministic mapping/selection tests were added without changing testcmd/teststate behavior.

## Deviations from Plan

None - plan executed exactly as written. (Task 2 listed `testcmd.blood`/`teststate.blood` and Task 3 listed `mode_tests.blood`; those already implemented/needed no behavior change, so they were verified and covered by new tests instead.)

## Issues Encountered

- `blood lint` flagged numerous needless clone/clone-in-loop findings in new check helpers and test fixtures; removed redundant copies until `blood lint --json` reported `count: 0`.
- Pre-existing unrelated working-tree edits (`.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, root `ROADMAP.md`, `docs/SPEC.md`, `docs/research/*`, untracked `.planning/state.json`) were left untouched and unstaged; task commits staged only this plan's files.

## Threat Flags

None — changes stay within the plan threat model (T-02-78..T-02-82/T-02-SC): deterministic checks fail closed on invalid routes/middleware/channels/topics/shareability, secret-ref diagnostics redact values and never attach patches that echo them, patches are verified via `diff.apply_unified`, map output is schema-strict and deterministic, and no dependencies were added.

## User Setup Required

None - no external service configuration required.

## Verification Evidence

- `blood test --json src/cli/check_tests.blood src/cli/checks_phase2_tests.blood src/cli/diagnostics_tests.blood` -> `ok: true`, picked 51, passed 51, failed 0
- `blood test --json src/cli/map_tests.blood src/cli/routes_tests.blood src/cli/sync_tests.blood src/cli/testcmd_tests.blood src/cli/teststate_tests.blood src/cli/mode_tests.blood` -> `ok: true`, picked 77, passed 77, failed 0
- `blood test --json src/cli/check_tests.blood src/cli/checks_phase2_tests.blood src/cli/diagnostics_tests.blood src/cli/map_tests.blood src/cli/routes_tests.blood src/cli/sync_tests.blood src/cli/testcmd_tests.blood src/cli/teststate_tests.blood` -> `ok: true`, picked 124, passed 124, failed 0, refused 0
- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, picked 490, passed 490, failed 0, skipped 0, refused 0
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`
- `cd site/demo/shop && blood check` -> `ok: check`

## Next Phase Readiness

- Plan 02-18 can build `check --deploy` secret/security/limits policy on `validate_secret_refs`/`validate_secret_refs_list` and the Phase 2 diagnostic shape without changing normal-check behavior.
- Plan 02-19/02-20 can rely on `docs/IMPLEMENTATION-NOTES.md`/`docs/CLI.md` documented check scope, `routes --json`/`map --json` shapes, built-in health markers and remaining Phase 3/5 checks.
- `site/demo/shop` compiles with shareable `app.Orders`/`app.Receipts`; recorded site outputs refresh remains owned by Plan 02-20.

---

*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Created/modified files exist: `src/cli/checks_phase2_tests.blood`, `src/cli/errors.blood`, `src/cli/checks.blood`, `src/cli/analysis.blood`, `src/cli/map.blood`, `src/cli/sync.blood`, `docs/CLI.md`, `docs/IMPLEMENTATION-NOTES.md`, `site/demo/shop/app/effects.blood`
- Task commits verified ancestors of HEAD: `7e4a01e`, `e0ed1cb`, `08c2096`
- Re-ran full gate: `blood check` ok; full suite 490 passed/0 failed/0 refused; `blood lint --json` count 0; demo `blood check` ok
