---
phase: 02-http-routing-and-channels
plan: 12
subsystem: http
tags: [health, readiness, liveness, drain, shareable-service, http, blood-0.0.24, health-01]

requires:
  - phase: 02-http-routing-and-channels
    plan: 05
    provides: "kardio.Routes/RouteSpec/RouteKind, Request/Response/HttpOutcome, HttpExchange, Http.Memory"
  - phase: 02-http-routing-and-channels
    plan: 07
    provides: "RuntimeState/RuntimeDrain/ListenerSet, HttpExchange.Shard, HttpWorkerHandler, Http.run and drain lifecycle"
  - phase: 02-http-routing-and-channels
    plan: 08
    provides: "Problem bodies/negotiation and RFC 9457 helpers reused by response builders"
  - phase: 02-http-routing-and-channels
    plan: 09
    provides: "Security service/headers and HttpExchange check_head/on_send hooks"
  - phase: 02-http-routing-and-channels
    plan: 02
    provides: "kardio.Crypto ct_equal/std.crypto primitives and Crypto.Memory test layer"
provides:
  - "kardio.Health shareable service (default Health.Memory; Health.Custom(HealthSettings)) with bounded named check registry, duplicate replace-in-place, deterministic per-check timeout evaluation, drain/serving flags, snapshot, and constant-time details predicate"
  - "Built-in /health/live and /health/ready route metadata (builtin: true, reserved ids) auto-registered by Exchange with inline no-store responses and status-only default bodies"
  - "health_details_token_for pure env:/file:/resolved token resolver and constant-time health_token_matches helper for [server] health_details_token configuration"
  - "RuntimeDrain/ListenerSet drain ordering wiring: Health.set_draining(true) before admission stop and listener shutdown, health_observed_draining ordering proof, Health.mark_stopped at drain end"
affects: [02-13, 02-17, 02-19, 02-20]

actuals:
  tokens: 23618
  tasks: 2
  commits: 2
  plan_head_before: 10beaf22831bbf838fd2dfe0f7c9b937a4055f45
  plan_head_after: e9c45aecdf432c8afcbd4aa65df50ea3bc66bb71

tech-stack:
  added: []
  patterns:
    - "kardio.Health is a shareable service with layer-local std.sync.Mutex<HealthState> (draining/serving/checks); snapshot clones the bounded registry under the lock and evaluates checks outside it so concurrent probes do not block state access"
    - "Blood service state cannot store closures, so registered checks are typed descriptors (name, timeout_ms, delay_ms, passing); re-registering a name replaces in place, invalid names and the 64-check cap return false"
    - "Deterministic per-check timeout uses injected std.sys.Clock.sleep/now: delay_ms > timeout_ms is bounded at the timeout deadline (status timeout, clock advances timeout_ms), otherwise delay_ms advances and pass/fail is reported; no wall-clock sleeps in tests"
    - "Reserved built-in RouteSpec metadata (builtin: true, high ids 4294967294/4294967293 below http.NO_ROUTE) is appended by Exchange with an inline Buffer{max_bytes:0} policy so health probes are never worker-offloaded and stay answerable during drain"
    - "Details opt-in via Health.Custom(HealthSettings{details_token}) matched in constant time against X-Health-Token (bounded untrusted input first in std.crypto.ct_eq); wrong/missing token returns the status-only body, never 403"
    - "RuntimeDrain flips Health draining before WorkerBroker.stop_admission and ListenerSet.shutdown_all; ListenerSet records whether Health was draining when shutdown began; run_drain ends with Health.mark_stopped so live stays 200 until serving stops"

key-files:
  created:
    - src/http/health.blood
    - src/http/health_tests.blood
  modified:
    - src/http/routes.blood
    - src/http/exchange.blood
    - src/http/memory.blood
    - src/http/runtime.blood
    - src/http/runtime_tests.blood
    - src/http/runtime_host_tests.blood
    - src/http/security_tests.blood
    - src/http/middleware_tests.blood
    - src/http/negotiation_tests.blood
    - src/http/extract_tests.blood
    - src/http/telemetry_tests.blood
    - src/http/scope_host_tests.blood
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "Health registry state lives in layer-local Mutex<HealthState> (Health.Memory default, Health.Custom(settings) for a resolved token); checks are typed HealthCheck descriptors because Blood 0.0.24 services cannot store closures"
  - "Per-check timeout is deterministic via injected std.sys.Clock.sleep/now rather than std.tasks.with_timeout: 0.0.24 with_timeout needs std.tasks.Tasks and native Deterministic forks run inline so a timer task cannot preempt a sleeping check; delay_ms > timeout_ms short-circuits at the timeout deadline"
  - "timeout_ms = 0 selects HEALTH_DEFAULT_CHECK_TIMEOUT_MS (1000) and values are capped at HEALTH_MAX_CHECK_TIMEOUT_MS (30000); HEALTH_MAX_CHECKS = 64 bounds the registry"
  - "Built-in route ids use reserved high u64 values below http.NO_ROUTE (HEALTH_LIVE_ROUTE_ID=4294967294, HEALTH_READY_ROUTE_ID=4294967293); RouteSpec.builtin defaults false, built-ins register with inline Buffer{max_bytes:0} policy and responses always carry Cache-Control: no-store"
  - "Default /health/live and /health/ready bodies are status-only JSON ({\"status\":\"ok\"} / {\"status\":\"unavailable\"}); checks are included only when Health.Custom has a valid details_token and X-Health-Token matches in constant time, listing sanitized name/status only"
  - "health_details_token_for accepts a resolved value or env:VAR/file:/path references resolved through injected maps (literal refs, missing/invalid/control tokens fail closed to None); active and skipped check states appear only in opted-in details"
  - "RuntimeDrain synchronizes both RuntimeState and Health: begin_drain/run_drain call Health.set_draining(true) before listener shutdown, ListenerSet.health_observed_draining() records ordering, run_drain calls Health.mark_stopped() after RuntimeState.mark_stopped()"
  - "Built-in health paths/reservation helpers (builtin_route_specs, health_route_reserved, is_builtin_health_route_id) are exported for Plan 02-17 kardio check and routes --json introspection; duplicate user declarations already conflict at Exchange route registration"
  - "Existing HTTP test providers were updated with Health.Memory because HttpExchange/HttpWorkerHandler/Http.Memory/ListenerSet.Memory/RuntimeDrain.Live now require kardio.Health"

patterns-established:
  - "Shareable service layer state via std.sync.Mutex with snapshot-under-lock then evaluate-outside-lock for bounded timeout work"
  - "Built-in route metadata carried by RouteSpec.builtin with reserved high ids and inline body policy for drain-safe probes"
  - "Pure resolver helpers (health_details_token_for) keep startup secret reads out of health layers while tests inject deterministic maps"
  - "Drain ordering assertions via recorded observations in layer state (ListenerSet.health_observed_draining) rather than timing"

requirements-completed: [HEALTH-01]

coverage:
  - id: D1
    description: "kardio.Health shareable registry with bounded named checks, duplicate replace-in-place, deterministic per-check timeout evaluation, drain/serving flags, snapshot and constant-time protected details predicate"
    requirement: "HEALTH-01"
    verification:
      - kind: unit
        ref: "src/http/health_tests.blood#health registry evaluates registered checks and replaces duplicates in place"
        status: pass
      - kind: unit
        ref: "src/http/health_tests.blood#health delayed checks time out deterministically under the test clock"
        status: pass
      - kind: unit
        ref: "src/http/health_tests.blood#health draining and stopped flags flip readiness while liveness stays true"
        status: pass
      - kind: unit
        ref: "src/http/health_tests.blood#health details token resolution requires secret refs or resolved values"
        status: pass
    human_judgment: false
  - id: D2
    description: "Built-in /health/live and /health/ready auto-registered by Exchange with builtin metadata, inline no-store responses, status-only default bodies, protected details and Http.Memory coverage"
    requirement: "HEALTH-01"
    verification:
      - kind: integration
        ref: "src/http/health_tests.blood#http memory serves built-in live and ready routes status-only with no-store"
        status: pass
      - kind: integration
        ref: "src/http/health_tests.blood#http memory detailed diagnostics require configured token and leak no secrets"
        status: pass
      - kind: integration
        ref: "src/http/health_tests.blood#health state is isolated per provide and concurrent probes are deterministic"
        status: pass
    human_judgment: false
  - id: D3
    description: "Runtime drain flips Health readiness before listener shutdown, stays 503 through drain/stop, keeps liveness 200 while serving, and is idempotent"
    requirement: "HEALTH-01"
    verification:
      - kind: integration
        ref: "src/http/runtime_tests.blood#runtime drain flips health readiness before listener shutdown and rejects new work"
        status: pass
      - kind: integration
        ref: "src/http/health_tests.blood#runtime begin_drain flips health readiness before shutdown and drain keeps it not-ready"
        status: pass
    human_judgment: false

duration: 14 min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 12: Health Readiness and Built-in Health Routes Summary

`kardio.Health` shareable check registry plus auto-registered inline `/health/live` and `/health/ready` endpoints with drain-aware 503 readiness, no-store status-only bodies, constant-time protected details, and deterministic clock-bounded check timeouts.

## Performance

- **Duration:** 14 min
- **Started:** 2026-12-27T09:48:00Z
- **Completed:** 2026-12-27T10:02:00Z
- **Tasks:** 2
- **Files modified:** 15 (2 created, 13 modified)

## Accomplishments

- Added `kardio.Health` as a shareable service (`Health.Memory` default, `Health.Custom(HealthSettings)` for resolved config) with a bounded 64-check registry, duplicate replace-in-place, deterministic per-check timeout evaluation via the injected clock, drain/serving flags, `snapshot()`, and a constant-time `details_allowed` predicate.
- Auto-registered built-in `GET /health/live` and `GET /health/ready` routes from `Exchange.routes` using reserved high ids and `RouteSpec.builtin = true`, with inline no-offload policy, `Cache-Control: no-store`, and status-only JSON bodies (`ok`/`unavailable`).
- Wired `RuntimeDrain`/`ListenerSet` so entering drain flips Health readiness false before admission stop and listener shutdown, records the ordering in `ListenerSet.health_observed_draining()`, keeps liveness true while serving, and marks Health stopped at drain end; repeated drain stays 503.
- Added deterministic tests covering registry validation/replacement/cap, delayed/timeout checks under `Clock.Test`, drain/stopped flags, env:/file:/resolved token resolution with constant-time matching, memory-built-in routes, protected details, per-provide isolation, concurrent probes, and runtime drain ordering.
- Full verification passed: `blood check`, full `blood test --json` (365 picked, 365 passed, 0 failed/refused/skipped), and `blood lint --json` (`count: 0`).

## Task Commits

Each task was committed atomically:

1. **Task 1: kardio.Health registry and built-in /health/live + /health/ready routes** - `02f34df` (feat)
2. **Task 2: Wire drain readiness into runtime lifecycle and verify close/drain integration** - `e9c45ae` (feat)

**Plan metadata:** (docs: complete health plan; final commit below)

_Note: TDD tasks may have multiple commits (test → feat or fix → refactor)_

## Files Created/Modified

- `src/http/health.blood` - `kardio.Health` shared service/layers, check registry and deterministic timeout evaluation, details token resolver/constant-time matcher, built-in route specs/ids, live/ready response builders and dispatch helper
- `src/http/health_tests.blood` - registry/timeout/drain/token/details/memory-route/isolation/concurrency/drain-integration tests
- `src/http/routes.blood` - `RouteSpec.builtin: bool = false` metadata field
- `src/http/exchange.blood` - built-in route registration with inline policy, `exchange_route_dispatch` health dispatch, Health dependency in `HttpExchange`/`HttpExchange.Shard`/`HttpWorkerHandler`
- `src/http/memory.blood` - `Http.Memory` Health dependency
- `src/http/runtime.blood` - Health provider wiring, `ListenerSet.health_observed_draining`, `RuntimeDrain` Health drain/stop synchronization
- `src/http/runtime_tests.blood` - runtime drain readiness ordering/integration test
- `src/http/runtime_host_tests.blood`, `src/http/security_tests.blood`, `src/http/middleware_tests.blood`, `src/http/negotiation_tests.blood`, `src/http/extract_tests.blood`, `src/http/telemetry_tests.blood`, `src/http/scope_host_tests.blood` - added `Health.Memory` to existing HTTP test providers
- `docs/IMPLEMENTATION-NOTES.md` - documented Plan 02-12 health surface, timeout semantics, details protection, built-ins and drain wiring

## Decisions Made

- Typed `HealthCheck` descriptors (name/timeout/delay/passing) are used instead of closures because Blood 0.0.24 services cannot store closures; duplicate registration replaces in place and the registry is capped at `HEALTH_MAX_CHECKS = 64`.
- Per-check timeouts use the injected `std.sys.Clock` rather than `std.tasks.with_timeout`: verified 0.0.24 `with_timeout` requires `std.tasks.Tasks` and native `Deterministic` forks run inline, so a timer task cannot preempt a sleeping check. `delay_ms > timeout_ms` is bounded at the timeout deadline (advances virtual time by `timeout_ms` and reports `timeout`); `timeout_ms = 0` selects the 1000 ms default, capped at 30000 ms.
- Built-in routes use reserved high ids below `http.NO_ROUTE` and an inline `Buffer { max_bytes: 0 }` dispatch policy so probes are answered on the reactor during drain rather than via the closing worker broker.
- Details default to status-only; `Health.Custom` with a valid `details_token` plus matching `X-Health-Token` enables sanitized `{name,status}` checks only, compared in constant time. Wrong/missing tokens return the normal status body (no 403) so token existence is not leaked. `health_details_token_for` resolves `env:VAR`/`file:/path` references or a resolved value and rejects literals/control/empty tokens.
- Drain ordering records `Health.is_draining()` at the start of `ListenerSet.shutdown_all`; `run_drain` calls `Health.mark_stopped()` after `RuntimeState.mark_stopped()` so readiness stays 503 through the deadline and liveness stays 200 until serving stops.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Existing HTTP test providers updated for Health dependency**
- **Found during:** Task 1 (Exchange built-in health registration)
- **Issue:** `HttpExchange`, `HttpExchange.Shard`, `HttpWorkerHandler`, and `Http.Memory` now require `kardio.Health` to dispatch built-in health route ids, so all existing `provide` blocks using them failed `missing_provider`.
- **Fix:** Added `Health.Memory` to the affected provider blocks in 7 existing HTTP test files (no behavioral test assertions changed).
- **Files modified:** `src/http/extract_tests.blood`, `src/http/middleware_tests.blood`, `src/http/negotiation_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/scope_host_tests.blood`, `src/http/security_tests.blood`, `src/http/telemetry_tests.blood`
- **Verification:** `blood check` plus targeted and full `blood test --json` pass (365 picked, 365 passed).
- **Committed in:** `02f34df` (Task 1 commit)

**2. [Rule 3 - Blocking] Minimal runtime provider wiring landed in Task 1**
- **Found during:** Task 1 (compile of `Http.run`/`runtime_start_server`)
- **Issue:** `runtime_start_server` provides `HttpExchange.Shard` and `Http.run` provides `HttpWorkerHandler`, both of which now need `Health`; without provider wiring the repo would not compile at the Task 1 commit.
- **Fix:** `runtime_start_server` declares `needs { Health }`, `Http.run` provides `Health.Memory` inside its `provide` frame; drain lifecycle semantics and ordering tests remained in Task 2.
- **Files modified:** `src/http/runtime.blood`
- **Verification:** `blood check`; full test suite.
- **Committed in:** `02f34df` (Task 1) and `e9c45ae` (Task 2)

---

**Total deviations:** 2 auto-fixed (2 blocking)
**Impact on plan:** Both were compile-required integration adjustments; no scope creep, no behavioral regressions.

## Issues Encountered

- `std.tasks.with_timeout` cannot preempt inline native deterministic forks in Blood 0.0.24; resolved with injected-clock deterministic timeout bounds (documented in `docs/IMPLEMENTATION-NOTES.md`).
- `ListenerSet.Memory` / `RuntimeDrain.Live` gained a `Health` dependency in Task 2; their existing provider blocks already included `Health.Memory` from the Task 1 test provider update.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- HEALTH-01 runtime surface is implemented and covered; `kardio check` duplicate-health-path rejection and `kardio routes --json` builtin markers can consume `builtin_route_specs()`, `health_route_reserved()`, and `RouteSpec.builtin` in Plan 02-17.
- Plan 02-13 can map `[server] health_details_token` into `Health.Custom(HealthSettings { details_token })` using `health_details_token_for` during config bootstrap.
- Docs impact: `docs/IMPLEMENTATION-NOTES.md` updated. `docs/SPEC.md` §4.11/§4.4 already described the built-in health contract; `docs/CLI.md`, `README.md`, `templates/SKILLS.md`, and `schemas/` need no change in this plan because CLI/introspection and config parsing land in Plans 02-17/02-13.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Verified created/modified files exist on disk: `src/http/health.blood`, `src/http/health_tests.blood`, `src/http/routes.blood`, `src/http/exchange.blood`, `src/http/memory.blood`, `src/http/runtime.blood`, `src/http/runtime_tests.blood`, `docs/IMPLEMENTATION-NOTES.md`, `02-12-SUMMARY.md`.
- Verified task commits exist as ancestors of HEAD: `02f34df` (Task 1), `e9c45ae` (Task 2); ledger count `10beaf2..e9c45ae` = 2.
- Verified `blood check`, full `blood test --json` (365 passed, 0 failed), and `blood lint --json` (count 0).
