---
phase: 02-http-routing-and-channels
plan: 16
subsystem: http
tags: [websocket, realtime, upgrade, detached-conn, frame-codec, connection-scope, cancellation, worker-multiplexer, poll, channels, hub, drain, pkg-http, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 03
    provides: "DX-01 arrow route/channel/stream parser, handler/channel contract resolution and declaration-order middleware"
  - phase: 02-http-routing-and-channels
    plan: 07
    provides: "ServerSettings/ServerLimits, sharded Exchange/worker broker layers, RequestScopes registry and runtime drain hooks"
  - phase: 02-http-routing-and-channels
    plan: 09
    provides: "Handshake middleware chain boundary, Host/Origin/trusted-proxy and security header/session boundary hooks"
  - phase: 02-http-routing-and-channels
    plan: 13
    provides: "Effective config/ServerLimits mapping (ws_max_frame_bytes/ws_max_message_bytes/ws_max_queue_bytes/sse_heartbeat_ms) and spooling/asset exchange layers"
  - phase: 02-http-routing-and-channels
    plan: 14
    provides: "kardio.Hub minimal typed topic pub/sub, route-derived topics, SSE descriptors/runtime and drain signal patterns"
  - phase: 02-http-routing-and-channels
    plan: 15
    provides: "Channel module contract types (ChannelOutcome/ChannelClose/ChannelError/ChannelCtx/Params), module parser/analysis and companion model-spec gate"
provides:
  - "RFC 6455 upgrade handshake validation (GET/HTTP1.1, Upgrade/Connection tokens, version 13, canonical key via http.websocket_accept_key, Host/Origin allowlists, duplicate rejection, direct-dev TLS 501, drain 503) mapping rejections to normal HTTP problem responses with no 101"
  - "HttpOutcome.Upgrade(UpgradePending) validation in exchange_dispatch_prepared, 101 head construction (Connection/Upgrade/Sec-WebSocket-Accept + session/security headers) and ShardSpoolingAssetsSse.on_upgrade DetachedConn handoff to RealtimeRuntime"
  - "RealtimeRuntime shareable registry with Memory deterministic and Live Poll-driven multiplexer layers (outside request workers), bounded job queue/worker loop, connection/queue caps, buffered first-frame decode, Hub topic subscriptions/drain, heartbeats and slow-consumer close"
  - "Client frame decoder/encoder helpers: masking/fragment/control/UTF-8/close-code validation, frame/message caps (at cap accepted, +1 rejected), sanitized close frames, unmasked server frames and ping/pong"
  - "Per-connection structured scopes in RequestScopes keyed by shard+connection sentinel (RequestKey.for_connection), per-job cancel source propagation, queued event skipping, one-time disconnect cleanup outside cancelled token, idempotent registry/Hub/buffer cleanup"
  - "Generated channel lifecycle adapters via lower_routes_with_channel_modules: typed JSON ClientEvent decode/ServerEvent encode, per-connection state mutex helpers, declared fails catch arms mapped to deterministic close codes (1008/4400/1011), typed error events, recoverable validation re-init, direct replies vs explicit Hub broadcasts"
  - "Drain close/reconnect signaling (kardio.server_draining text frame), upgrade/subscription stop while draining, RuntimeDrain wait + deadline force-close (1012) cleanup, RuntimeDrainHooks combining SSE and realtime, and documented TLS/direct-dev boundary"
  - "Deterministic in-memory WebSocket transport/driver, realtime runtime/handshake/frame/lifecycle/drain tests, VM-pure connection-scope cancellation tests and lowering adapter tests"
affects: [02-17, 02-18, 02-19, 02-20, phase-09-realtime-hub, phase-06-auth]

actuals:
  tokens: 67505
  tasks: 3
  commits: 3
  plan_head_before: 985fa1c36a2c91ab4c7bb113e87448a42377dce3
  plan_head_after: e1be054ad478b12bd40cb66a37275fa5ce9c4a87

tech-stack:
  added: []
  patterns:
    - "Upgrade handshake stays on the reactor Exchange: channel route dispatch returns an upgrade intent, validation runs after middleware in exchange_dispatch_prepared, and unvalidated intents fail closed with 501; DetachedConn ownership transfers through Exchange.on_upgrade"
    - "RealtimeRuntime shareable service: Memory layer for deterministic no-socket tests and Live layer with a dedicated Poll loop task + worker task; idle connections hold no lifecycle job/worker"
    - "RequestScopes connection key sentinel (RequestKey.for_connection) separates connection scopes from per-request scopes; per-job cancel sources propagate connection close/drain cancellation to in-flight cooperative work"
    - "Generated channel adapters lower typed State/ClientEvent/ServerEvent modules to Routes.realtime_connect/handle_event/disconnect with generated state map helpers and declared fails catch arms"
    - "Recoverable handle_event validation failures emit a typed error event, keep the socket, and re-initialize state via connect; fatal/connect/disconnect failures emit error event then close with deterministic code"
    - "Drain shares one DrainHooks layer (RuntimeDrainHooks) for SSE and realtime; RuntimeDrain waits for active realtime connections up to drain_ms then force-closes and closes the runtime loop"

key-files:
  created:
    - src/http/realtime.blood
    - src/http/realtime_transport.blood
    - src/http/realtime_tests.blood
    - src/http/realtime_scope_tests.blood
    - src/cli/lower_tests.blood
  modified:
    - src/http/request.blood
    - src/http/exchange.blood
    - src/http/routes.blood
    - src/http/scope.blood
    - src/http/runtime.blood
    - src/http/middleware.blood
    - src/http/security.blood
    - src/http/session.blood
    - src/http/middleware_tests.blood
    - src/http/runtime_tests.blood
    - src/http/runtime_host_tests.blood
    - src/http/health_tests.blood
    - src/cli/lower.blood
    - src/cli/analysis.blood
    - src/cli/gen.blood
    - src/cli/diagnostics.blood
    - src/cli/routes_tests.blood
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "Handshake validation lives in exchange_dispatch_prepared after the handshake middleware chain: generated channel routes return HttpOutcome.Upgrade(UpgradePending), rejections become HTTP problem replies (400/403/405/426/501/503, no 101), and ShardSpoolingAssetsSse stages/accepts the plan while on_upgrade consumes DetachedConn"
  - "RealtimeRuntime is a shareable service with Memory + Live layers; Live runs a dedicated Poll loop task and worker task outside WorkerBroker so idle sockets never occupy request workers on the Http.run path"
  - "Per-connection scope keys use RequestKey.for_connection (connection sentinel) in RequestScopes; job cancellation uses per-job CancelSource handles cancelled from connection close/drain/queued-job removal so connection close cancels in-flight needs without cancelling the long-lived scope token after normal jobs"
  - "Frame codecs reuse pkg/http ws_decode_frame/ws_encode_frame: masked client frames required, fragment/control/UTF-8/close validation, frame/message caps counted in payload bytes (at cap accepted, +1 -> 1009; invalid UTF-8 -> 1007), server frames unmasked, close reasons sanitized <=123 bytes"
  - "Generated channel adapters live in the Routes layer emitted by lower_routes_with_channel_modules: typed ClientEvent JSON decode, ServerEvent JSON encode, state per connection in Mutex<Vec<(str, State)>>, declared fails mapped to ChannelFailure and deterministic close codes; direct replies stay on the caller socket, Hub fan-out only via explicit topic subscriptions"
  - "Recoverable handle_event failures keep the connection and reinitialize state through connect; decode failures are fatal validation (4400); connect/disconnect failures emit typed error event then close"
  - "Drain: RuntimeDrainHooks combines SseRuntime and RealtimeRuntime; RealtimeRuntime.begin_drain queues kardio.server_draining/reconnect, stops new Hub subscriptions and upgrade staging; RuntimeDrain waits for active realtime connections up to drain_ms then force-closes (1012) and closes the runtime loop; direct-dev TLS handshakes are rejected 501 and documented as unsupported (TLS terminates at proxy)"

patterns-established:
  - "Outcome intents vs validated outcomes: HttpOutcome.Upgrade(UpgradePending) is validated once at the Exchange boundary and unvalidated intents fail closed"
  - "Shareable realtime runtime with deterministic Memory layer + Poll-driven Live layer; tests drive staging/adoption/frames/jobs/drain without ports"
  - "Connection-scoped cancellation: register scope in RequestScopes, per-job cancel sources linked to close/drain, skip queued events, one-time disconnect cleanup outside cancelled scope"
  - "Lowered channel adapters own typed state storage and JSON codecs; runtime only sees RealtimeConnectResult/EventResult/DisconnectResult and ChannelFailure"

requirements-completed: [RT-02, RT-03]

coverage:
  - id: D1
    description: "RFC 6455 handshake validation, Exchange 101 acceptance/rejections with security headers + telemetry, and TLS/drain rejection paths"
    requirement: "RT-02"
    verification:
      - kind: unit
        ref: "src/http/realtime_tests.blood#handshake accepts canonical key upgrade headers and computes accept key"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#handshake rejects wrong method version key origin host and tls"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#handshake exchange accepts upgrade with 101 accept header and rejects without 101"
        status: pass
      - kind: other
        ref: "blood check && blood lint --json (count 0)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Client/server frame codec and limits (masking, fragmentation, control frames, UTF-8, close codes, frame/message caps, unmasked server frames, ping/pong) and deterministic in-memory transport"
    requirement: "RT-03"
    verification:
      - kind: unit
        ref: "src/http/realtime_tests.blood#frames enforce masking fragmentation utf8 control and caps"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime peer ping gets pong and peer close echoes close frame"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime outbound queue cap closes slow consumer with overloaded code"
        status: pass
    human_judgment: false
  - id: D3
    description: "Connection scopes: RequestScopes registration keyed by shard/connection, close/overflow/drain cancellation, queued event skipping, one-time disconnect cleanup and capacity limits"
    requirement: "RT-02"
    verification:
      - kind: unit
        ref: "src/http/realtime_scope_tests.blood#connection scope close cancels in-flight work skips queued events and disconnects once"
        status: pass
      - kind: unit
        ref: "src/http/realtime_scope_tests.blood#connection scope queue cap exact boundary and backpressure rejection"
        status: pass
      - kind: unit
        ref: "src/http/realtime_scope_tests.blood#cancelled connection scope stops in-flight needs call without timing out"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#connection scope registers under shard connection key and close skips queued events"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#connection limit rejects excess staged upgrades"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#slow handle_event is cancelled on peer close and disconnect runs once"
        status: pass
      - kind: other
        ref: "blood test --engine vm --json src/http/realtime_scope_tests.blood src/http/scope_tests.blood -> 7 passed, 0 failed, 0 refused"
        status: pass
    human_judgment: false
  - id: D4
    description: "Channel lifecycle dispatch: connect/handle_event/disconnect state threading, typed direct replies/close/error events, close-code mapping, recoverable re-init, Hub topic fan-out, buffered first-frame decode and generated lowering adapters"
    requirement: "RT-03"
    verification:
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime adopts buffered first frames threads state and dispatches direct replies"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime direct replies stay on the caller socket while hub broadcast fans out"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime close codes error events cleanup and idempotent disconnect"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime recoverable validation failure keeps connection and reinitializes state"
        status: pass
      - kind: unit
        ref: "src/cli/lower_tests.blood#lowering emits channel upgrade handshake dispatch with typed path params"
        status: pass
      - kind: unit
        ref: "src/cli/lower_tests.blood#lowering emits typed channel lifecycle adapters state storage and fail mapping"
        status: pass
      - kind: unit
        ref: "src/cli/lower_tests.blood#lower_routes without parsed modules keeps upgrade intent but emits no adapters"
        status: pass
      - kind: other
        ref: "blood test --json (full suite) -> 474 passed, 0 failed, 0 refused, 0 skipped"
        status: pass
    human_judgment: false
  - id: D5
    description: "Drain close/reconnect signals, upgrade/subscription stop, deadline force-close cleanup, combined SSE+realtime drain hooks and documented TLS/direct-dev boundary"
    requirement: "RT-02"
    verification:
      - kind: unit
        ref: "src/http/realtime_scope_tests.blood#connection scope close codes and drain signal plan"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#drain sends typed drain frame rejects upgrades and force closes at deadline"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#drain force_close cancels in-flight slow handler and flushes cleanup"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime drain hooks signal sse and realtime runtimes together"
        status: pass
      - kind: other
        ref: "docs/IMPLEMENTATION-NOTES.md TLS/direct-dev boundary and drain notes"
        status: pass
    human_judgment: false
  - id: D6
    description: "Real socket behavior: live Poll multiplexer I/O over detached sockets and SIGTERM drain smoke (no ports/network in automated tests)"
    verification: []
    human_judgment: true
    rationale: "Automated tests are deterministic in-memory per VALIDATION (no sockets/ports/network); the Live Poll socket read/write path and OS-level drain smoke remain the deferred manual-only verification row from 02-VALIDATION.md"

duration: 26min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 16: WebSocket Upgrade Handshake, Realtime Multiplexer, Connection Scopes and Channel Lifecycle Dispatch Summary

**Reactor-side RFC 6455 upgrade validation with DetachedConn handoff, Poll-driven worker-free realtime multiplexer, bounded frame/lifecycle runtime with per-connection cancellation scopes, generated typed channel adapters, Hub topic fan-out and drain close/reconnect signals**

## Performance

- **Duration:** 26 min
- **Started:** 2026-12-27T12:10:07Z
- **Completed:** 2026-12-27T12:36:51Z
- **Tasks:** 3
- **Files changed:** 24 files across task commits (5 created, 19 modified)

## Accomplishments

- Added RFC 6455 upgrade validation (`src/http/realtime.blood`): GET/HTTP1.1, `Upgrade: websocket` token, `Connection: Upgrade` without `close`, single `Sec-WebSocket-Version: 13`, canonical 16-byte/24-char base64 key via `http.websocket_accept_key`, Host/Origin allowlists on GET too, duplicate header rejection, `tls = "direct-dev"` 501 and drain 503 — all mapped to normal HTTP problem responses (400/403/405/426/501/503) with no 101. `HttpOutcome.Upgrade(UpgradePending)` is validated once in `exchange_dispatch_prepared` after the handshake middleware chain; `outcome_to_http` builds the 101 head (`Connection: Upgrade`, `Upgrade: websocket`, `Sec-WebSocket-Accept`, session cookie) with security headers/request ID/telemetry from `Exchange.on_send`. `ShardSpoolingAssetsSse.on_upgrade` hands the `DetachedConn` (fd + buffered trailing bytes) to `RealtimeRuntime.adopt_upgrade`; unvalidated upgrades fail closed with 501.
- Implemented the `RealtimeRuntime` shareable runtime with `Memory` (deterministic no-socket tests) and `Live` (Poll-driven multiplexer loop + worker task outside the request worker pool) layers: staging/adoption, per-connection frame decoder seeded with buffered bytes, bounded outbound queue with 1013 overflow close, heartbeat pings/timeouts, Hub topic subscription/drain, bounded lifecycle job queue, connection/queue caps, and drain/force-close cleanup. Idle connections hold no lifecycle job or worker.
- Implemented frame codec helpers over `http.ws_decode_frame`/`ws_encode_frame`: client masking required, fragment order/control interleaving, UTF-8 text validation (fragmented invalid -> 1007), close-code/reason validation, frame/message caps counted in payload bytes (at cap accepted, +1 -> 1009), unmasked server frames, ping/pong and sanitized close frames (<=123 bytes).
- Added per-connection structured scopes: `RequestKey.for_connection` sentinel registers a `CancelSource` in `RequestScopes` keyed by shard+connection identity; per-job cancel sources are cancelled on peer close/protocol error/overflow/drain, queued events/jobs are removed/skipped, `disconnect(state, ...)` runs exactly once (bounded cleanup outside the cancelled token), and registry/scope/Hub/buffer cleanup is idempotent with archived outbound final frames. Recoverable `handle_event` validation failures emit typed error event, keep the connection and reinitialize state through `connect`.
- Extended generated lowering (`lower_routes_with_channel_modules`, used by `gen`/`diagnostics`): channel routes extract typed string path params and return `kardio.realtime_upgrade_request`; generated `Routes.realtime_connect/handle_event/disconnect` adapters decode/encode typed events with `std.json`, hold per-connection state in generated mutex helpers, catch declared `fails` types with deterministic close-code mapping (1008/4400/1011), emit typed `kardio.channel_error` events, and declare the union of channel lifecycle needs. Added `src/cli/lower_tests.blood` acceptance assertions; `routes_tests` asserts channel upgrade dispatch.
- Wired drain: `RuntimeDrainHooks` combines `SseRuntime` + `RealtimeRuntime` in `Http.run`; `begin_drain` queues the typed `kardio.server_draining` close/reconnect text frame (`reconnect:true`), stops new Hub subscriptions/upgrades; `RuntimeDrain.Live` waits for active realtime connections up to `drain_ms`, force-closes remaining connections (1012) and closes the runtime loop; TLS proxy/direct-dev limitation documented in `docs/IMPLEMENTATION-NOTES.md`.
- Added deterministic in-memory transport (`realtime_transport.blood`), 16 realtime runtime/handshake/frame/lifecycle/Hub/close/drain tests and 4 VM-pure connection scope tests (`--engine vm`); targeted suites, VM scope suite, full `blood test --json` (474 passed, 0 failed, 0 refused) and `blood check`/`blood lint --json` (count 0) all green.

## Task Commits

Each task was committed atomically:

1. **Task 1: WebSocket upgrade handshake on Exchange, DetachedConn handoff, frame codecs and in-memory transport** - `9badd0d` (feat)
2. **Task 2: Connection scope, disconnect cancellation propagation, and worker-free idle multiplexing** - `4c93b4b` (test)
3. **Task 3: Drain close/reconnect signals, TLS boundary note, and full realtime acceptance pass** - `e1be054` (docs)

**Plan metadata:** committed separately as docs (SUMMARY.md, STATE.md, ROADMAP.md, REQUIREMENTS.md).

## Files Created/Modified

- `src/http/realtime.blood` — handshake validation/rejection mapping, 101 head, frame codec/limits, typed lifecycle results/failures/error event, pure connection-scope model, `RealtimeRuntime` service with `Memory`/`Live` layers, Poll loop, job worker, Hub fan-out, heartbeat/drain/force-close, `RuntimeDrainHooks`.
- `src/http/realtime_transport.blood` — deterministic in-memory masked frame senders, poll-turn feeder/capture, unmasked server frame decoder and close/text helpers.
- `src/http/realtime_tests.blood` — 16 deterministic runtime tests: handshake accept/reject matrix via `Http.Memory` (101/405/426/400/403, security headers, telemetry), frame limits/masking/fragments/UTF-8/control/close, buffered first frame, state threading, direct reply vs Hub broadcast, close codes/error events/cleanup/idempotency, recoverable re-init, overflow, ping/pong/peer close, slow-handler cancellation, connection caps, drain/force-close, combined drain hooks.
- `src/http/realtime_scope_tests.blood` — 4 VM-pure tests for `RealtimeScopeModel`: close/cancel/skip/disconnect-once, exact queue cap/backpressure, close codes/drain plan, deterministic task cancellation.
- `src/http/request.blood` — `UpgradePending`, `HttpOutcome.Upgrade`, `realtime_upgrade_request`, validated/unvalidated `outcome_to_http_with_limits`.
- `src/http/exchange.blood` — `exchange_validate_upgrade` in `exchange_dispatch_prepared`, `exchange_stage_realtime` (draining/capacity rejection 503), `ShardSpoolingAssetsSse` needs `RealtimeRuntime` and `on_upgrade` adoption, `exchange_stage_sse` Upgrade arm.
- `src/http/routes.blood` — `Routes.realtime_connect`/`realtime_handle_event`/`realtime_disconnect` default ops.
- `src/http/scope.blood` — `CONNECTION_SCOPE_REQUEST_ID` sentinel and `RequestKey.for_connection`.
- `src/http/runtime.blood` — `Http.run` provides `RealtimeRuntime.Live` + `RuntimeDrainHooks`, spawns realtime worker + Poll loop tasks; `RuntimeDrain.Live` waits for realtime connections and force-closes/closes at deadline; `runtime_start_server` needs/uses RealtimeRuntime.
- `src/http/middleware.blood`, `src/http/security.blood`, `src/http/session.blood`, `src/http/middleware_tests.blood` — exhaustive `HttpOutcome.Upgrade` arms (header mutation, CORS, session Set-Cookie on 101, test helper).
- `src/cli/lower.blood` — channel upgrade dispatch adapter, `lower_routes_with_channel_modules`, generated typed lifecycle adapters/state helpers/catch-arm failure mapping/needs union; `lower_routes` wrapper retained.
- `src/cli/analysis.blood` — `resolve_channel_modules` parses module contracts for lowering.
- `src/cli/gen.blood`, `src/cli/diagnostics.blood` — feed parsed channel modules into lowering for generated routes and check drift.
- `src/cli/lower_tests.blood` — new lowering acceptance tests for upgrade dispatch/adapter generation and no-module fallback.
- `src/cli/routes_tests.blood` — channel route upgrade dispatch assertions.
- `src/http/runtime_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/health_tests.blood` — provide `RealtimeRuntime.None` for RuntimeDrain providers.
- `docs/IMPLEMENTATION-NOTES.md` — Plan 02-16 realtime runtime/handshake/frame/scope/lowering/drain notes and TLS/direct-dev boundary.

## Decisions Made

- Handshake validation lives at the Exchange boundary (`exchange_dispatch_prepared`) so middleware runs once first and every exchange layer rejects unvalidated upgrades safely; channel dispatch only produces an intent.
- `RealtimeRuntime` is a shareable service with deterministic `Memory` and Poll-driven `Live` layers; the Live Poll loop and worker tasks run outside the request worker broker and idle sockets hold no lifecycle job.
- Connection scopes use a dedicated `RequestKey.for_connection` sentinel in `RequestScopes`; per-job cancel sources are linked to connection close/drain so `run_scoped_status` never cancels the long-lived connection scope after a normal job (important Blood 0.0.24 behavior).
- Close/error semantics follow D-15: connect/disconnect always emit typed error event then close; handle_event failures keep connection unless fatal; typed decode failure is fatal validation 4400; recoverable handler failure reinitializes state via connect.
- Direct replies and broadcasts remain distinct: replies are frames on the current socket; Hub fan-out happens only through explicit `needs { kardio.Hub }` topic subscriptions via `realtime_topic_key_for`.
- Drain uses a combined `RuntimeDrainHooks`; realtime connections receive `kardio.server_draining` with reconnect metadata, new subscriptions/upgrades stop, and `RuntimeDrain` waits up to `drain_ms` then force-closes (1012) and closes the runtime loop. `tls = "direct-dev"` upgrades reject 501; TLS terminates at the reverse proxy.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Per-job cancellation handles not connection source**
- **Found during:** Task 1/2 runtime lifecycle tests
- **Issue:** `run_scoped_status(source, body)` cancels its source after every job, which cancelled the shared connection `RequestScopes` source after the first lifecycle call and broke subsequent events.
- **Fix:** Jobs get fresh `CancelSource` handles; when a job starts its shared handle is stored in `RealtimeConn.active_job_source`; close/drain cancels the active handle and removes/cancels queued jobs, while the registered connection scope remains for `RequestScopes` accounting/removal.
- **Files modified:** `src/http/realtime.blood`
- **Verification:** realtime_tests lifecycle/queued-event/slow-cancellation/drain tests pass.
- **Committed in:** `9badd0d`

**2. [Rule 3 - Blocking] Close cleanup must clear queued jobs, keep active-job state, and archive outbound frames**
- **Found during:** Task 2/3 close and drain tests
- **Issue:** Closing with queued events left `job_in_flight` set (so disconnect never scheduled), and removing the connection discarded final close/error frames before assertions.
- **Fix:** `rt_begin_close` removes queued jobs for the connection, clears `job_in_flight` only when no active job source exists, schedules one disconnect job, and `rt_finalize_cleanup` archives remaining outbound bytes for `take_outbound` while removing registry/scope/Hub entries.
- **Files modified:** `src/http/realtime.blood`
- **Verification:** close/decode/fatal/recoverable/overflow/drain tests pass.
- **Committed in:** `9badd0d`

**3. [Rule 1 - Lint/constraints] Realtime config/record types adjusted for lint and Blood 0.0.24**
- **Found during:** Task 1/2 lint gate
- **Issue:** `blood lint --json` flagged `large_copy_struct` (RealtimeConfig 80 bytes), unmarked copy structs, needless clones, unused needs/locals, empty catch swallows, manual-for-else and unused `title`; the lint gate requires count 0.
- **Fix:** Packed cap fields to u32 (56-byte Copy config), added Copy where appropriate, removed needless clones/unused needs/locals, used explicit non-swallowing catch results, for-else value loops, and concrete state helpers.
- **Files modified:** `src/http/realtime.blood`, `src/http/realtime_tests.blood`, `src/cli/lower.blood`, `src/cli/lower_tests.blood`, `src/cli/gen.blood`
- **Verification:** `blood lint --json` -> `count: 0`.
- **Committed in:** `9badd0d`

**4. [Rule 3 - Blocking] Drain hooks/runtime wiring and test providers**
- **Found during:** Task 3 runtime drain integration
- **Issue:** `HttpExchange.ShardSpoolingAssetsSse` gained a `RealtimeRuntime` need and `RuntimeDrain.Live` needed realtime awareness; existing test providers only had `SseDrainHooks`/`DrainHooks`.
- **Fix:** `Http.run` provides `RealtimeRuntime.Live` + `RuntimeDrainHooks` and forks realtime worker/loop tasks; `RuntimeDrain.Live` waits for realtime active connections and force-closes/closes; `runtime_tests`/`runtime_host_tests`/`health_tests` providers add `RealtimeRuntime.None`; `runtime_start_server` declares `RealtimeRuntime`.
- **Files modified:** `src/http/runtime.blood`, `src/http/runtime_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/health_tests.blood`, `src/http/realtime.blood`
- **Verification:** full suite 474 passed; `blood check` ok; drain tests pass.
- **Committed in:** `9badd0d`

**5. [Rule 3 - Blocking] `src/http/sse.blood` did not need modification**
- **Found during:** Task 3 drain wiring
- **Issue:** Plan listed `src/http/sse.blood` for a shared drain hook, but `SseRuntime`/`SseDrainHooks` already exist; wrapping both runtimes in `RuntimeDrainHooks` (realtime.blood) avoids touching SSE code and preserves existing SSE tests/providers.
- **Files modified:** `src/http/realtime.blood`, `src/http/runtime.blood` (instead of sse.blood)
- **Verification:** existing SSE drain tests and new combined hooks test pass.
- **Committed in:** `9badd0d`

---

**Total deviations:** 5 auto-fixed/verified constraints (4 blocking, 1 lint/constraints)
**Impact on plan:** No scope creep; realtime upgrade/frame/lifecycle/scope/drain behavior is implemented and deterministically tested, with the live socket Poll I/O path compiled but intentionally covered by the manual-only smoke row (no ports/network in automated validation).

## Issues Encountered

- Task 1's feature commit necessarily carries the shared `realtime.blood` runtime, scope registration, and drain wiring because the same types/files must compile together; Task 2's commit adds the VM-pure scope test suite and Task 3's commit documents the runtime/TLS boundary. All three task commits are atomic on their stated focus and the full suite is green.
- Blood 0.0.24 `CancelSource`/`run_scoped_status` cancels its source on completion, which required per-job cancel sources plus an active-job handle for connection-scope cancellation (documented above).
- Unrelated concurrent edits in the shared working tree (`.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, `ROADMAP.md`, `docs/SPEC.md`, `docs/research/*`, untracked `.planning/state.json`) were left untouched and unstaged.
- Live Poll socket read/write loop and OS signal drain smoke cannot be automated under the no-ports/no-network deterministic validation contract; recorded as the manual-only D6 coverage row.

## Threat Flags

None — changes stay within the plan threat model T-02-72..T-02-77/T-02-SC: handshake validation reuses pkg/http key/codec helpers and enforces Host/Origin/TLS/drain rejection without 101, frame caps/masking/fragments/UTF-8/close codes enforced with deterministic close codes, per-connection scopes cancel in-flight/queued work on close/overflow/drain, close/error frames sanitized with no stack traces or secrets, and no new dependencies were added (pkg/http + stdlib only).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plans 02-17/02-18 can consume `RealtimeRuntime`, `realtime_check_handshake`, `ChannelFailure`/`Realtime*Result` helpers, `RequestKey.for_connection`, and `RuntimeDrainHooks` for routing/check/deploy coverage.
- Plans 02-19/02-20 bootstrap: `Http.run` now requires generated channel adapters (`Routes.realtime_*` default ops preserve no-channel apps) and provides `RealtimeRuntime.Live` + `RuntimeDrainHooks`; ensure generated app providers supply `std.sys.Clock`/`kardio.Hub` for channel lifecycle needs when channels are declared.
- Manual smoke deferred per `02-VALIDATION.md`: real socket upgrade/detach/Poll I/O and SIGTERM drain under OS signals.
- RT-02/RT-03 are declared by this plan (RT-03 also by 02-14); marking complete is gated by `requirements.ready-ids` once sibling summaries exist.

## Verification Evidence

- `blood check` -> `ok: check`
- `blood test --json src/http/realtime_tests.blood src/cli/lower_tests.blood src/cli/routes_tests.blood` -> `ok: true`, picked 31, passed 31, failed 0, refused 0
- `blood test --engine vm --json src/http/realtime_scope_tests.blood` -> `ok: true`, picked 4, passed 4, failed 0, refused 0
- `blood test --json src/http/realtime_scope_tests.blood src/http/realtime_tests.blood` -> `ok: true`, picked 20, passed 20, failed 0, refused 0
- `blood test --json src/http/realtime_tests.blood src/http/realtime_scope_tests.blood src/http/runtime_tests.blood` -> `ok: true`, picked 30, passed 30, failed 0, refused 0
- `blood test --engine vm --json src/http/realtime_scope_tests.blood src/http/scope_tests.blood` -> `ok: true`, picked 7, passed 7, failed 0, refused 0
- `blood test --json` (full suite) -> `ok: true`, picked 474, passed 474, failed 0, skipped 0, refused 0
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Self-Check

- Created files exist on disk: `src/http/realtime.blood`, `src/http/realtime_transport.blood`, `src/http/realtime_tests.blood`, `src/http/realtime_scope_tests.blood`, `src/cli/lower_tests.blood`, `.planning/phases/02-http-routing-and-channels/02-16-SUMMARY.md`
- Task commits verified ancestors of HEAD: `9badd0d`, `4c93b4b`, `e1be054`; commits measured from ledger `985fa1c..e1be054` = 3
- Re-ran targeted suites (31/4/20/30/7 passed), full suite (474 passed, 0 failed, 0 refused), `blood check` ok, `blood lint --json` count 0

## Self-Check: PASSED
