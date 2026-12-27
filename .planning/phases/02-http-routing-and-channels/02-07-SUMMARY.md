---
phase: 02-http-routing-and-channels
plan: 07
subsystem: http
tags: [http-runtime, worker-broker, offload-gate, structured-concurrency, cancellation, drain, signals, readiness, pkg-http, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 05
    provides: "kardio HTTP core (Routes/Request/Response/HttpOutcome, HttpExchange, Http.Memory, RequestMeta/BodyState) and DX-01 route lowering"
provides:
  - "ServerSettings/Workers bind parsing (TCP loopback/Unix), worker sizing, pkg/http Config/ServerConfig/OffloadOptions mapping and Http.run startup entry"
  - "Shared WorkerBroker with one http.OffloadGate, per-shard completion lanes/wakes, BrokerWorkerLane (http.WorkerLane), HttpWorkerHandler and per-shard HttpExchange.Shard"
  - "RequestScopes shareable registry keyed by (shard, conn, request), bounded capacity, idempotent cancel/remove/cancel_all/cancel_shard, and run_scoped_status/run_scoped/run_scoped_timed structured scope helpers with sanitized stop outcomes"
  - "RuntimeState drain/readiness flags and ordered phase log, DrainHooks typed lifecycle interface, RuntimeDrain begin_drain/run_drain/wait_drain_finished, signal mapping Int/Term->Drain Hup->Reload"
  - "Exchange on_close scope cancellation/on_send cleanup, broker request-scope wiring, timeout/cancel sanitized outcomes and graceful shutdown wired into Http.run"
affects: [02-08, 02-09, 02-10, 02-11, 02-12, 02-13, 02-14, 02-16, 02-18, 02-19]

actuals:
  tokens: 39677
  tasks: 3
  commits: 3
  plan_head_before: dae01a73b104e432bedec843c483acdca8a89393
  plan_head_after: 02414f892db1b796c137b3005fc09eab9c8c1d89

tech-stack:
  added: []
  patterns:
    - "Shared shareable WorkerBroker over one http.OffloadGate, MPMC work channel, per-shard completion channels/Sink and OffloadWake; linear permit travels into completion until reactor drain (exactly-once slot release)"
    - "Per-shard non-shareable HttpExchange.Shard(shard_id) + BrokerWorkerLane(shard_id) supplied inside each shard task; logical shard id keys RequestScopes to avoid ConnId collision"
    - "RequestScopes.None default keeps Http.Memory/plain HttpExchange free of scope wiring; runtime provides RequestScopes.Memory; Shard layer cancels on_close/removes on_send"
    - "Structured scope helpers use only high-level 0.0.24 APIs: scope/fork/with_timeout/CancelSource/CancelToken/join; a bridge task waits on CancelSource and cancels the scope token"
    - "RuntimeDrain ordered idempotent lifecycle: enter draining -> stop admission/on_drain -> listener shutdown (records observed-draining) -> bounded in-flight/handle wait -> cancel_all scopes -> on_force_close -> broker close -> release handles -> stopped"
    - "VM-pure tests stay in *_tests.blood and host-effect tests live in *_host_tests.blood because Blood 0.0.24 --engine vm refuses Mutex/Shared/Channel/CancelSource/http.call_exchange cones"

key-files:
  created:
    - src/http/runtime.blood
    - src/http/runtime_host_tests.blood
    - src/http/scope.blood
    - src/http/scope_tests.blood
    - src/http/scope_host_tests.blood
  modified:
    - src/http/exchange.blood
    - src/http/runtime_tests.blood

key-decisions:
  - "workers=auto uses std.tasks.Tasks.width() as the logical-core count (HostTelemetry.Live needs a .Ffi cap unavailable to kardio) and sizes only handler workers; shard count is computed separately from bind target/logical cores"
  - "Broker admission checks lane/closed state, then shared OffloadGate, then RequestScopes.register (duplicate/capacity rejection returns 503 Overloaded with the original Request untouched); linear OffloadPermit is released only by completion drain, cancel or broker close"
  - "Registering the request scope before enqueue makes disconnect/overflow/drain cancellation reach queued and running work; worker pre-check skips dispatch with Abort, and run_scoped removes entries on every path"
  - "run_scoped_timed uses a WaitFlag/timer task plus Shared<Atomic<bool>> so timeout=0 deterministically reports TimedOut and timeout vs cancellation remain distinguishable; stop_outcome yields sanitized 503/504 problem JSON"
  - "RuntimeDrain is a shareable service with test-callable begin_drain/run_drain/wait_drain_finished; ListenerSet logs the listener-stop phase and records whether draining was already true before ServerHandle.shutdown"
  - "Unix socket targets bind one reactor shard (http.BoundServer.bind_unix has no SO_REUSEPORT); TCP targets bind one BoundServer per logical core with reuseport=true"
  - "Host-effect broker/scope/drain tests use std.tasks.Tasks = PoolTasks with WaitFlag barriers; deterministic native Deterministic forks run inline and block a CancelSource wait bridge, while VM-pure semantic tests keep Tasks.Deterministic"

patterns-established:
  - "Runtime settings pure helpers (parse_bind/bind_is_loopback/resolve_workers/shard_count_for/settings_error/startup_exit_code/http_config/server_config) keep startup validation testable without ports/network"
  - "Linear worker jobs/completions make slot and buffer lifecycles compile-checked; buffers are zeroized on cancel/drop paths"
  - "Drain ordering is observable through RuntimeState.phase_log and shutdown_observed_draining for Health plan 02-12"
  - "DrainHooks (on_drain/on_force_close) is the typed hook for SSE/WebSocket close/reconnect wiring in Plans 02-14/16"

requirements-completed: [HTTP-01, HTTP-06, HTTP-07, HTTP-08]

coverage:
  - id: D1
    description: "ServerSettings/Workers defaults, bind parsing loopback/Unix, workers-sizing-only resolution, settings validation and non-zero bind-error exit code"
    requirement: "HTTP-01"
    verification:
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime settings defaults bind parsing and worker sizing"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime bind error path reports a non-zero exit code"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#drain deadline is monotonic and saturates"
        status: pass
    human_judgment: false
  - id: D2
    description: "Shared bounded worker broker, OffloadGate 503+Retry-After overload, exactly-once slot release, per-shard completion routing, HttpWorkerHandler parity and queued-work cancellation"
    requirement: "HTTP-07"
    verification:
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#worker broker admits bounded jobs overloads and releases slots once"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#worker broker routes completions to the originating shard lane"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#worker broker close rejects admission and drops queued work without dispatch"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#broker dispatch matches Http.Memory route outcome"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#overload response carries 503 service unavailable and retry-after"
        status: pass
    human_judgment: false
  - id: D3
    description: "RequestScopes registry keyed by shard/conn/request with bounded capacity/idempotent cancel, structured scope cancellation and timeout helpers, sanitized 503/504 stop outcomes"
    requirement: "HTTP-06"
    verification:
      - kind: unit
        ref: "src/http/scope_host_tests.blood#request scopes registry registers cancels removes and bounds capacity"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#request scopes capacity overflow and per-shard cancel are bounded and isolated"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#run scoped status propagates cancellation to child task and sleeping needs call"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#run scoped timed returns timeout and cancellation stops a slow needs call"
        status: pass
      - kind: unit
        ref: "src/http/scope_tests.blood#scope stop outcomes are sanitized problem responses"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#broker disconnect cancels in-flight handler sanitizes outcome and releases scope and slot"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#broker skips queued cancelled work and releases its slot once"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#broker request timeout cancels slow handler with sanitized outcome and releases slot"
        status: pass
      - kind: unit
        ref: "src/http/scope_host_tests.blood#exchange on_close cancels the registered request scope by shard conn and request id"
        status: pass
    human_judgment: false
  - id: D4
    description: "Graceful SIGINT/SIGTERM drain with readiness flip before listener shutdown, in-flight drain_ms wait, deadline scope cancellation, hooks, handle release, signal mapping and idempotent repeat"
    requirement: "HTTP-07"
    verification:
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime signal mapping treats SIGTERM and SIGINT as drain and SIGHUP as reload"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#runtime state exposes reaching readiness drain flags and ordered phases"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#drain sequence flips readiness before listener shutdown and is idempotent"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#drain rejects new admission while in-flight request completes within drain_ms"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#drain deadline cancels running and queued slow work releases slots and force-closes hooks"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#signal watcher injects SIGTERM and SIGINT for drain and SIGHUP for reload"
        status: pass
    human_judgment: false
  - id: D5
    description: "Real socket/SO_REUSEPORT multi-shard smoke and SIGTERM drain under OS signals (manual-only per 02-VALIDATION.md; not automated)"
    requirement: "HTTP-07"
    verification: []
    human_judgment: true
    rationale: "Requires OS loopback/Unix sockets, multiple listening shards and real SIGTERM; automated tests avoid ports/network per plan and cover drain/order/overload through deterministic broker/handle doubles instead."
  - id: D6
    description: "Shareable worker-reachable services and no non-shareable cross-shard capture; full repository gate green on Blood 0.0.24"
    requirement: "HTTP-08"
    verification:
      - kind: other
        ref: "blood check -> ok: check; blood test --json -> 295 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0"
        status: pass
    human_judgment: false

duration: 53min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 07: HTTP Runtime, Worker Broker, Structured Cancellation and Graceful Drain Summary

**Sharded `pkg/http` runtime with a shared bounded worker broker, 503/Retry-After overload shedding, `RequestScopes` disconnect cancellation, sanitized timeout/cancel outcomes and an ordered idempotent SIGINT/SIGTERM drain with readiness state and lifecycle hooks**

## Performance

- **Duration:** 53 min
- **Started:** 2026-12-27T10:12:17+03:00 (after plan 02-05)
- **Completed:** 2026-12-27T11:05:24+03:00
- **Tasks:** 3 completed
- **Files modified:** 7 (5 created, 2 modified)

## Accomplishments

- `src/http/runtime.blood` defines `Workers`, `ServerSettings` matching `templates/kardio.toml`, `parse_bind` (TCP loopback/`localhost`/`unix:`), `bind_is_loopback`, `resolve_workers`/`shard_count_for`, `settings_error`/`startup_exit_code`, `http_config`/`server_config`/`offload_options`, `overload_response`, and the `Http.run` entry (validates settings, binds per-shard `BoundServer` with `reuseport: true` for TCP, launches workers/shard tasks, wires signals and returns `0` on graceful drain / non-zero on startup/bind errors).
- Shared `WorkerBroker` (shareable service + production layer): one `http.OffloadGate`, bounded work channel, per-shard completion channel/Sink/OffloadWake, duplicate admission rejected through `RequestScopes.register`, linear `OffloadPermit` carried into completion for exactly-once slot release, overload returns `http.Overloaded` (503 + `Retry-After`), `stop_admission`, idempotent `close` dropping queued work and cancelling scopes, plus `run_one`/`worker_loop`. `BrokerWorkerLane(shard_id)` implements `http.WorkerLane`; `HttpWorkerHandler` runs the same `Routes.dispatch` pipeline through `HttpExchange` wrappers.
- `src/http/scope.blood` defines `RequestKey`/`RequestKey.for_request`, shareable `RequestScopes` (`register -> Option<CancelSource>`, idempotent `cancel`, `remove`, `cancel_all`, `cancel_shard`, `active_count`, `capacity`, `is_active`) with `Memory` (1024 bound), `Limited(capacity)` and no-op `None` layers; structured helpers `run_scoped_status`, `run_scoped`, `run_scoped_timed` using `scope`/`fork`/`with_timeout`/`CancelSource`/`CancelToken` only; `ScopeStop`/`stop_response`/`stop_outcome` produce sanitized 503/504 `problem+json`.
- `src/http/exchange.blood` registers Reply routes with `BodyPlan.Worker { max_bytes: limits.max_body }` and `max_body`, adds `HttpExchange.Shard(shard_id)` whose `on_close` cancels the request scope and `on_send` removes it, and adds `HttpWorkerHandler` for worker dispatch. Existing `HttpExchange`/`Http.Memory` behavior is preserved.
- `src/http/runtime.blood` lifecycle: `RuntimeState` (`enter_draining`/`set_draining`/`is_draining`/`is_stopped`, ordered phase log, `shutdown_observed_draining`), `DrainHooks` (`on_drain`/`on_force_close`, default no-op) for realtime/SSE/WS plans, `RuntimeDrain` (`begin_drain`, `run_drain`, `wait_drain_finished`, `in_flight`), `signal_action`/`signal_triggers_drain` (Int/Term→Drain, Hup→Reload) and `drain_deadline_ns`. `ListenerSet` owns live server handles (add/shutdown_all/reload_all/wait_done/release_all with idempotent counters) and records observed-draining ordering. `Http.run` now opens signals Int/Term/Hup, maps reload via `ListenerSet.reload_all`, calls `RuntimeDrain.begin_drain`/`run_drain`, and joins shards/workers.
- Tests: VM-pure `runtime_tests.blood` (settings/bind/workers, overload response, route pattern, signal mapping, deadline, bind-error exit) and `scope_tests.blood` (timeout, cancelled sleeping child, sanitized stop outcomes) pass under both native and `--engine vm`. Native host-effect `runtime_host_tests.blood` (11 existing + 5 drain tests = 16 total) covers broker admission/overload/slot release/shard routing/close/parity and drain sequence, in-flight completion, deadline cancellation, hooks/signals/readiness; `scope_host_tests.blood` covers registry/capacity/shards, scope cancellation propagation to children and cancellable needs service, timeout/cancel, broker disconnect/timeout/queued skip and exchange `on_close`.
- Manual verification instructions for the real socket/SO_REUSEPORT/SIGTERM smoke matching `02-VALIDATION.md` are recorded in `src/http/runtime_tests.blood`.

## Task Commits

Each task was committed atomically:

1. **Task 1: Per-shard receivers, shared worker broker, overload 503, and Http.run entry** - `a90c9d0` (feat)
2. **Task 2: Structured request scopes and disconnect cancellation registry** - `bfff85b` (feat)
3. **Task 3: Graceful SIGTERM/SIGINT drain, readiness hook, and start/stop lifecycle tests** - `02414f8` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/runtime.blood` — settings/bind/workers/config mapping, shared `WorkerBroker` + `BrokerWorkerLane`, `ListenerSet`, `StartupCoord`, `RuntimeState`, `DrainHooks`, `RuntimeDrain`, signal mapping/deadline, `Http.run`, shard startup.
- `src/http/scope.blood` — `RequestKey`, `RequestScopes` service/layers, `ScopeStop`, sanitized stop responses, `run_scoped_status`/`run_scoped`/`run_scoped_timed`.
- `src/http/exchange.blood` — Reply `BodyPlan.Worker` policy, `HttpExchange.Shard(shard_id)` with `on_close` cancel/`on_send` cleanup, `HttpWorkerHandler`.
- `src/http/runtime_tests.blood` — VM-pure settings/overload/signal/deadline/bind-error tests plus manual verification note.
- `src/http/runtime_host_tests.blood` — existing memory parity/broker tests plus drain/readiness/hooks/signal watcher host tests.
- `src/http/scope_tests.blood` — VM-pure scope timeout/cancellation/sanitized-outcome tests.
- `src/http/scope_host_tests.blood` — RequestScopes registry/capacity/shard tests, structured scope/cancellable needs tests, broker disconnect/timeout/queued skip and exchange hook tests.

## Decisions Made

- `ServerSettings.workers = auto` resolves to `std.tasks.Tasks.width()` (the logical-core count on `PoolTasks`; `HostTelemetry.Live` requires a `.Ffi` cap not granted to kardio) and sizes only handler worker tasks; listener shard count is always computed separately (`shard_count_for`).
- TCP shards bind with `reuseport: true`; Unix socket targets use one reactor shard because `pkg/http` 0.0.24 `BoundServer.bind_unix`/`Unix.listen` has no SO_REUSEPORT option; this is surfaced explicitly in `shard_count_for` and tested.
- Broker admission rejects duplicates/full registry via `RequestScopes.register` returning `None`, and failure to acquire `OffloadGate` returns `http.Overloaded`; the original `http.Request` is restored untouched on every rejection path. `BrokerCompletion` carries the linear `OffloadPermit` until drain, making slot release exactly-once across success/cancel/close.
- Request scopes are registered before enqueue with key `(shard_id, conn.raw(), request_id)`; `HttpExchange.Shard` cancels them on `on_close` and removes on `on_send`; broker workers remove/close on every outcome path and skip dispatch with `Outcome.Abort` for cancelled queued jobs.
- `run_scoped_timed` uses a WaitFlag timer task plus `Shared<Atomic<bool>>` so `timeout_ms = 0` deterministically reports `TimedOut`; sanitized stop outcomes are `503 request_cancelled` / `504 request_timeout` `application/problem+json` without echoing request data.
- Drain order: `RuntimeState.enter_draining` logs `DRAINING` and stops admission/calls `DrainHooks.on_drain`; `ListenerSet.shutdown_all` records `LISTENERS_STOPPING` and whether draining was already true before `ServerHandle.shutdown`; drain waits for broker in-flight + handle completion up to `drain_ms`; at/after deadline cancels all scopes, calls `on_force_close` when timed out, closes the broker, releases handles and marks `STOPPED`; repeated calls are idempotent.
- Signal mapping follows `pkg/http` `run_on_signals` semantics: SIGINT/SIGTERM drain, SIGHUP reloads listeners (`ListenerSet.reload_all`), other watched signals ignored; `std.sys.Signals.Test` drives deterministic watcher tests.
- Host-effect broker/scope/drain tests use `std.tasks.Tasks = PoolTasks` with WaitFlag barriers; VM-pure semantic tests use `Tasks.Deterministic` under `--engine vm`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Split VM-pure and host-effect test suites for Blood 0.0.24 engine rules**
- **Found during:** Task 1/2 verification (`blood test --engine vm`)
- **Issue:** Blood 0.0.24 `--engine vm` refuses every test whose reachable cone touches host-effect primitives (`std.sync.Mutex`/`Shared`/`Channel`/`Atomic`, `CancelSource`, `http.call_exchange` memory tests). The plan's verify commands require `blood test --engine vm --json src/http/runtime_tests.blood` and `src/http/scope_tests.blood` to return `ok:true`/`failed:0`, which is impossible if host-effect tests share those files.
- **Fix:** Kept only VM-pure tests in `runtime_tests.blood`/`scope_tests.blood`; moved/added host-effect tests to sibling files `runtime_host_tests.blood` and `scope_host_tests.blood` (discovered by the full `blood test`). Both targeted VM commands and full suite pass.
- **Files modified:** `src/http/runtime_tests.blood`, `src/http/scope_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/scope_host_tests.blood`
- **Verification:** Native and `--engine vm` runs of `runtime_tests.blood` = 6 passed/0 failed; `scope_tests.blood` = 3 passed/0 failed on both engines; full `blood test --json` = 295 passed/0 failed/0 refused.
- **Committed in:** `a90c9d0`, `bfff85b`, `02414f8`

**2. [Rule 3 - Blocking] Host broker/scope/drain tests use `PoolTasks` instead of `Tasks.Deterministic`**
- **Found during:** Task 2 broker integration tests
- **Issue:** Natively `std.tasks.Tasks.Deterministic` runs forks inline on the calling thread; a cancellation bridge that waits on `CancelSource.token()` blocks the producer before the body runs (verified deadlock/fork-order probes), so host-effect broker/scope tests deadlocked under Deterministic.
- **Fix:** Host-effect tests that exercise real request dispatch/cancellation/drain provide `std.tasks.Tasks = PoolTasks` and coordinate with WaitFlag barriers/short bounded waits; pure semantic tests remain Deterministic/VM.
- **Files modified:** `src/http/runtime_host_tests.blood`, `src/http/scope_host_tests.blood`
- **Verification:** Host suite rerun repeatedly = `runtime_host_tests.blood` 16 passed/0 failed (×3), `scope_host_tests.blood` 9 passed/0 failed (×3); full `blood test --json` 295 passed/0 failed.
- **Committed in:** `a90c9d0`, `bfff85b`, `02414f8`

**3. [Rule 3 - Verified constraint] Unix socket targets bind one reactor shard (no SO_REUSEPORT in pkg/http bind_unix)**
- **Found during:** Task 1 shard setup
- **Issue:** `http.BoundServer.bind_unix`/`std.sys.Unix.listen` has no SO_REUSEPORT parameter in locked pkg/http 0.0.24; multiple binds on the same Unix path are rejected EADDRINUSE. TCP sharding via per-core `BoundServer.bind(ServerConfig { reuseport: true })` is implemented and compiled.
- **Fix:** `shard_count_for` explicitly returns 1 for `BindTarget.Unix` and logical cores for TCP; runtime uses `server.run_unix()` for Unix and `server.run()` for TCP. No silent fallback: the constraint is encoded in the public pure function and tested (`runtime settings defaults bind parsing and worker sizing`).
- **Files modified:** `src/http/runtime.blood`, `src/http/runtime_tests.blood`
- **Verification:** `runtime_tests.blood` asserts `shard_count_for(loopback, 8) == 8` and `shard_count_for(unix, 8) == 1`; TCP shard binding/reuseport path compiles in `runtime_start_server`/`Http.run`.
- **Committed in:** `a90c9d0`

---

**Total deviations:** 3 auto-fixed/verified constraints (2 blocking test-infrastructure constraints, 1 pkg/http Unix-socket constraint)
**Impact on plan:** No scope creep. Runtime behavior and acceptance checks are intact; physical socket/SO_REUSEPORT/SIGTERM behavior is the documented manual verification from `02-VALIDATION.md`, while all broker/gate/scope/drain logic is deterministic and automated without ports.

## Issues Encountered

- The Blood 0.0.24 test tier refuses host-effect tests under `--engine vm`, and deterministic native forks run inline, which made the first broker/scope integration tests deadlock until the test suites were split and host concurrency tests moved to `PoolTasks`. Both constraints are recorded above; no unresolved failures.
- Real OS signal delivery and SO_REUSEPORT socket behavior cannot be exercised by automated tests per the plan's no-port/no-network rule; manual instructions are recorded in `src/http/runtime_tests.blood` and `02-VALIDATION.md`.

## Threat Flags

None — changes stay within T-02-27..T-02-31/T-02-SC: bounded `OffloadGate`/worker queues and `max_conns` map, per-shard non-shareable exchanges/lanes, `RequestScopes` shard-scoped keys with bounded capacity, sanitized cancel/timeout problem responses, idempotent handle release/drain deadline, and no new packages (only locked pkg/http + std).

## Known Stubs

None in plan files — `HttpExchange` default layer intentionally keeps `on_send`/`on_close` no-ops for the Memory path, while `HttpExchange.Shard` wires scope cancel/cleanup; realtime close/reconnect behavior is the explicitly deferred `DrainHooks` interface for Plans 02-14/16.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02-08 can use `ServerSettings`, `http_config` and existing `Response.problem`; runtime maps overload with `http.Overloaded.to_response`/`write_overloaded_503`.
- Plan 02-09/02-10 can use `HttpExchange.Shard` hooks (`on_send`/`on_close`), `HttpWorkerHandler` request metadata and `RuntimeState`/drain hooks without changing worker dispatch.
- Plan 02-12 Health can consume `RuntimeState.is_draining()`/`is_stopped()` (and `RuntimeDrain.begin_drain()`) to flip `/health/ready` to 503 before listener shutdown.
- Plans 02-13 maps limits via `http_config`/`server_config`/`offload_options`; Plans 02-14/16 provide a custom `DrainHooks` layer (`on_drain` for server-draining signal, `on_force_close` at deadline) and reuse `RequestScopes` (`RequestKey.for_request`, `cancel`, `remove`, `cancel_shard`) and `run_scoped_status`/`run_scoped_timed`.
- Plan 02-19 generated `app/generated/server.blood` can call `kardio.Http.run(settings)` inside host providers (`Routes`, `Tasks=PoolTasks`, `Net`, `Unix`, `Poll`, `Clock`, `Signals`); `RuntimeState`/`RuntimeDrain`/`DrainHooks`/`RequestScopes`/`WorkerBroker`/`ListenerSet` are provided internally by `Http.run`.
- Manual real socket/SO_REUSEPORT/SIGTERM smoke remains documented in `02-VALIDATION.md` and the note at the end of `runtime_tests.blood`.

## Verification Evidence

- `blood check` -> `ok: check`
- `blood test --json src/http/runtime_tests.blood` -> `ok: true`, picked 6, passed 6, failed 0
- `blood test --engine vm --json src/http/runtime_tests.blood` -> `ok: true`, picked 6, passed 6, failed 0
- `blood test --json src/http/scope_tests.blood` -> `ok: true`, picked 3, passed 3, failed 0
- `blood test --engine vm --json src/http/scope_tests.blood` -> `ok: true`, picked 3, passed 3, failed 0
- `blood test --json src/http/runtime_host_tests.blood` -> `ok: true`, picked 16, passed 16, failed 0 (×3 repeats)
- `blood test --json src/http/scope_host_tests.blood` -> `ok: true`, picked 9, passed 9, failed 0 (×3 repeats)
- `blood test --json src/http/scope_tests.blood src/http/runtime_tests.blood` -> `ok: true`, picked 9, passed 9, failed 0
- `blood test --json` -> `ok: true`, picked 295, passed 295, failed 0, skipped 0, refused 0
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Self-Check: PASSED

- Key files exist: `src/http/runtime.blood`, `src/http/scope.blood`, `src/http/exchange.blood`, `src/http/runtime_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/scope_tests.blood`, `src/http/scope_host_tests.blood`
- Task commits verified ancestors of HEAD: `a90c9d0`, `bfff85b`, `02414f8` (3 commits measured from ledger `dae01a7..02414f8`)
- Re-ran full verification after writing SUMMARY: `blood check` ok, full `blood test --json` 295 passed/0 failed/0 refused, `blood lint --json` count 0
