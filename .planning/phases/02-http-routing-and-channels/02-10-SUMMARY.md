---
phase: 02-http-routing-and-channels
plan: 10
subsystem: http
tags: [observability, telemetry, redaction, request-id, trace-context, spancontext, w3c-traceparent, json-lines, pretty-sink, exchange, runtime, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 07
    provides: "HttpExchange.Shard hooks, HttpWorkerHandler, WorkerBroker/RuntimeDrain and RequestScopes registry"
  - phase: 02-http-routing-and-channels
    plan: 05
    provides: "kardio.Request/Response/HttpOutcome, Http.Memory and RouteSpec dispatch"
  - phase: 02-http-routing-and-channels
    plan: 02
    provides: "kardio.Crypto CSPRNG/random_token/random_bytes and Crypto.Memory deterministic test layer"
  - phase: 02-http-routing-and-channels
    plan: 09
    provides: "Security service/settings, trusted-proxy CIDR helpers and Exchange check_head/on_send hooks"
provides:
  - "kardio.Telemetry shareable service with typed TelemetryEvent/SpanRecord/CounterEvent/TelemetryField/TelemetrySnapshot, Memory/MemoryBounded/Json/Pretty/None sinks and in-flight request context store"
  - "Source-level redaction allowlist, bounded owned cloning/sanitization, deterministic JSON-lines and ANSI-free pretty sinks, profile sink mapping"
  - "CSPRNG request ID generation/strict sanitization, std.log.SpanContext/TraceId/SpanId child trace helpers, single/duplicate traceparent parsing"
  - "Exchange request_start/request_end auto lifecycle events, X-Request-ID/traceparent response headers, cancellation/drain close events, worker offload/overload and runtime drain telemetry"
affects: [02-11, 02-13, 02-18, 02-19, 02-20, Phase 7 OTLP export, future views/admin/log consumers]

actuals:
  tokens: 35151
  tasks: 2
  commits: 2
  plan_head_before: 9f4da5f20cc513fbf2adbc0a7270f57e44ba0e91
  plan_head_after: 10396ba790934c770e1d819b5a9c72e0c97e6d21

tech-stack:
  added: []
  patterns:
    - "kardio.Telemetry is a shareable service (Mutex-backed sinks + bounded in-flight request context store) so reactor/worker/telemetry calls are thread-safe; custom handler telemetry needs explicit needs { kardio.Telemetry } while runtime lifecycle events use the same provided service automatically"
    - "All telemetry strings are cloned and sanitized into owned storage before enqueue: ASCII control bytes escaped (\\n/\\r/\\t/?), sizes/counts bounded, deny-list field names replaced with [redacted]"
    - "Deterministic sinks: Telemetry.Memory drops oldest at bounded capacity and counts dropped; JSON-lines uses std.json in struct declaration/insertion order; pretty sink emits plain fixed-order lines with no ANSI; profile mapping test->Memory, dev->Pretty, prod->JsonLines"
    - "Request boundary context: check_head builds RequestContext from trusted-only X-Request-ID/traceparent, installs RequestTraceContext keyed by (conn,request_id,start_ns), emits request_start; on_send takes context, echoes X-Request-ID (+ optional traceparent policy), emits request_end/span/counter; on_close emits cancelled (499) or drained (503) request_end plus error span"
    - "W3C trace context uses std.log.SpanContext.parse_traceparent (exactly one header), SpanContext.child for inbound parent spans, TraceId.from_u64s / SpanId.from_u64 with non-zero invariants, hex helpers for telemetry fields"
    - "Worker/broker/runtime instrumentation: HttpWorkerHandler peeks shared context for worker_offload + worker.offloaded; WorkerBroker overload emits worker_overload + worker.overloads; RuntimeDrain.run_drain emits runtime drain_start/drain_stop"

key-files:
  created:
    - src/http/telemetry.blood
    - src/http/telemetry_tests.blood
  modified:
    - src/http/exchange.blood
    - src/http/memory.blood
    - src/http/runtime.blood
    - src/http/runtime_tests.blood
    - src/http/runtime_host_tests.blood
    - src/http/security.blood
    - src/http/security_tests.blood
    - src/http/extract_tests.blood
    - src/http/middleware_tests.blood
    - src/http/negotiation_tests.blood
    - src/http/scope_host_tests.blood
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "In-flight request context lives in the Telemetry service (put/take/peek) and is stored by every layer including Telemetry.None so X-Request-ID echoing and context cleanup work regardless of configured sink"
  - "Request ID generation uses kardio.Crypto.random_bytes(16) hex (deterministic under Crypto.Memory) with a documented clock-hex fallback if CSPRNG fails; inbound IDs require sanitize_request_id charset [A-Za-z0-9._-]{1,128}"
  - "Inbound X-Request-ID/traceparent are accepted only when SecuritySettings.trust_inbound_ids is true or peer_is_trusted_proxy(settings, peer) with a real peer IP; Exchange passes peer_ip=None today (pkg/http check_head has no peer address) so it fails closed and targets opt-in"
  - "Added SecuritySettings.trust_inbound_ids (profile opt-in) and trace_response_header (optional traceparent response policy, default off); both default false to preserve safe defaults"
  - "Duplicate or malformed traceparent headers are treated as absent (parse_traceparent_header requires exactly one header); untrusted inbound IDs/trace always generate a fresh request ID and root SpanContext"
  - "request_end fields use deterministic names: method, path, route_id (when matched), status, duration_ns, outcome (completed/cancelled/drained), optional reason; span named http.request; request counter http.server.requests"
  - "Telemetry.Memory default capacity is 256 records per buffer with drop-oldest and snapshot().dropped; Telemetry.MemoryBounded(n) exposes explicit capacity for deterministic overflow tests"
  - "Exchange on_send emits request_end with duration from injected std.sys.Clock; Memory/JSON/pretty layers never call a wall clock themselves"

patterns-established:
  - "Telemetry boundary: Shareable service + typed owned records + redaction/sanitization at emit time + bounded deterministic sinks; OTLP export later plugs into same ops"
  - "Request context lookup key RequestTraceKey(conn_id, request_id, start_ns) shared across Exchange check_head/on_send/on_close, worker handler and broker overload emission"
  - "Exchange hooks install/consume RequestTraceContext once: check_head installs + request_start; on_send/on_close take + request_end; missing context falls back to a generated X-Request-ID"

requirements-completed: [OBS-01]

coverage:
  - id: D1
    description: "kardio.Telemetry shareable service, typed events/spans/counters, deterministic Memory/MemoryBounded sinks, JSON-lines and pretty sinks, redaction, request/trace ID helpers"
    requirement: "OBS-01"
    verification:
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry memory sink stores events spans counters in deterministic order"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry bounded memory sink drops oldest deterministically and counts drops"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry json sink encodes deterministic json lines redacts and escapes"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry pretty sink renders readable lines without ansi and redacts"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry redaction names fields and values at the source"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry request ids sanitize strictly and generate deterministic hex"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry request context accepts valid trusted inputs and ignores untrusted ones"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry traceparent parsing validates w3c format and ignores duplicates"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry build request trace context honors trusted flag and timestamps"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry sink and request ids are thread safe under deterministic concurrent tasks"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry profile maps to JSON pretty and memory sinks with helpers"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#telemetry json sink round trips encode decode and sanitizes control characters"
        status: pass
    human_judgment: false
  - id: D2
    description: "Exchange/runtime auto request lifecycle telemetry, X-Request-ID echo, trusted-only trace propagation, redaction, cancellation/drain events, worker offload/overload/drain instrumentation"
    requirement: "OBS-01"
    verification:
      - kind: unit
        ref: "src/http/telemetry_tests.blood#http memory auto emits request start end with matching request id header trace and span"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#http memory untrusted inbound request id and traceparent are ignored"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#http memory trusted opt in accepts sanitized inbound ids and inherits trace context"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#http memory lifecycle events never log headers cookies body or handler secrets"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#http memory request end duration and timestamps use injected clock deterministically"
        status: pass
      - kind: unit
        ref: "src/http/telemetry_tests.blood#exchange on_send and on_close emit lifecycle events and clean request context"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#telemetry lifecycle builders expose deterministic request outcome fields"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#worker dispatch offload telemetry carries propagated request context"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#worker broker admits bounded jobs overloads and releases slots once"
        status: pass
      - kind: unit
        ref: "src/http/runtime_host_tests.blood#drain sequence flips readiness before listener shutdown and is idempotent"
        status: pass
      - kind: other
        ref: "blood check -> ok: check; blood test --json -> 356 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0; blood test --engine vm --json src/http/runtime_tests.blood -> 9 passed/0 failed"
        status: pass
    human_judgment: false

duration: 10min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 10: Telemetry Core, Request IDs and Trace Propagation Summary

**kardio.Telemetry shareable observability service with redacted deterministic Memory/JSON-lines/pretty sinks, CSPRNG request IDs + W3C SpanContext trace propagation, and Exchange/runtime auto lifecycle, cancellation/drain and worker/broker telemetry**

## Performance

- **Duration:** 10 min
- **Started:** 2026-12-27T09:35:25Z
- **Completed:** 2026-12-27T09:45:17Z
- **Tasks:** 2 completed
- **Files modified:** 13 (2 created, 11 modified across task commits)

## Accomplishments

- `src/http/telemetry.blood` creates the complete OBS-01 contract: `kardio.Telemetry` (`shareable service`) with `TelemetryEvent`, `SpanRecord`, `CounterEvent`, `TelemetryField`, `TelemetrySnapshot`, `SpanStatus`, `TelemetryLevel`; helper constructors; deterministic `Telemetry.Memory`/`Telemetry.MemoryBounded(n)` ring sinks with `snapshot().dropped`; `Telemetry.Json` JSON-lines stderr sink; `Telemetry.Pretty` ANSI-free human sink; `Telemetry.None` no-op sink; and `telemetry_sink_for_profile` (test Memory / dev Pretty / prod JSON).
- Source-level redaction and sanitization: `redact_name` deny-list (cookie/authorization/token/password/passwd/secret/csrf/session/api key/credential/private key), `redact_fields`/`redact_event`/`redact_span` replace sensitive values with `[redacted]`, escape ASCII control bytes, bound field count/lengths and clone every value into owned storage before enqueue; `TelemetryEvent.message` documented as caller-owned; runtime lifecycle events never log headers, cookies or bodies.
- Request/trace identity: `generate_request_id` (16 CSPRNG bytes via `kardio.Crypto` as 32 hex, deterministic under `Crypto.Memory`, clock-hex fallback), `sanitize_request_id` strict `[A-Za-z0-9._-]{1,128}`, `new_request_context(existing, trace, trusted)` with `std.log.SpanContext.child`, `parse_traceparent_header` requiring exactly one valid W3C `traceparent`, `build_request_trace_context` snapshotting method/path/route/start on injected `std.sys.Clock`, plus hex helpers.
- Exchange/runtime wiring: `check_head` installs the request context and emits `request_start`; `on_send` echoes validated `X-Request-ID` on every response (success/error/404/405/check_head rejection), optionally returns `traceparent` (`SecuritySettings.trace_response_header`), emits `request_end` (`status`, `duration_ns`, `outcome`), records `http.request` span and increments `http.server.requests`; `on_close` emits cancelled (`499`, reason) or drained (`503`, `shutdown`) `request_end` + error span; `HttpWorkerHandler` peeks the shared context for `worker_offload` + `worker.offloaded`; `WorkerBroker` emits `worker_overload` + `worker.overloads`; `RuntimeDrain.run_drain` emits `runtime` `drain_start`/`drain_stop` events.
- `src/http/telemetry_tests.blood` (18 tests) covers deterministic ordering/timestamps, bounded drop-oldest, JSON-lines escaping/order, pretty ANSI-free output, redaction, request ID generate/sanitize, trusted/untrusted context, traceparent duplicate/malformed, concurrent deterministic tasks, profile mapping, auto request lifecycle success/error/404, trusted opt-in inheritance, header/body/handler secret redaction, injected-clock duration, and on_send/on_close context cleanup/cancel/drain. Existing HTTP suites updated to provide `Telemetry.None` + `std.sys.Clock.Fixed`; `runtime_host_tests` covers worker offload/overload and drain telemetry; `runtime_tests` adds a VM-pure lifecycle builder test.

## Task Commits

Each task was committed atomically:

1. **Task 1: kardio.Telemetry shareable service, typed events/spans, deterministic sinks, redaction and ID helpers** - `c1c0e22` (feat)
2. **Task 2: Runtime/exchange request lifecycle telemetry, X-Request-ID and trace propagation wiring** - `10396ba` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/telemetry.blood` — Telemetry types/service, redaction/sanitization, Memory/MemoryBounded/Json/Pretty/None sinks, request/trace ID and SpanContext helpers, lifecycle/worker/drain event builders, stream close reason names
- `src/http/telemetry_tests.blood` — 18 unit tests for sink/redaction/ID/trace/lifecycle/security/concurrency behavior
- `src/http/exchange.blood` — check_head context install + request_start; on_send X-Request-ID/traceparent/request_end/span/counter; on_close cancelled/drained; HttpWorkerHandler context propagation/offload telemetry
- `src/http/memory.blood` — Http.Memory needs `{ Routes, Security, Telemetry, Crypto, std.sys.Clock }`
- `src/http/runtime.blood` — WorkerBroker overload telemetry + needs; RuntimeDrain drain events + Telemetry need; runtime_start_server/Http.run needs Telemetry/Crypto
- `src/http/security.blood` — `SecuritySettings.trust_inbound_ids` (explicit profile inbound ID opt-in) and `trace_response_header` (optional response traceparent policy)
- `src/http/runtime_tests.blood` — VM-pure telemetry lifecycle builder test
- `src/http/runtime_host_tests.blood` — provider updates, overload/drain telemetry assertions, new worker offload context test
- `src/http/extract_tests.blood`, `middleware_tests.blood`, `negotiation_tests.blood`, `scope_host_tests.blood`, `security_tests.blood` — provider updates (`Telemetry.None`, `std.sys.Clock.Fixed`)
- `docs/IMPLEMENTATION-NOTES.md` — Phase 2 observability notes and updated on_send/Exchange provider notes

## Decisions Made

- In-flight `RequestTraceContext` lives on `kardio.Telemetry` (`put_context`/`take_context`/`peek_context`) and is stored by every layer including `Telemetry.None`, so `X-Request-ID` echoing and cleanup work regardless of selected sink.
- Trusted inbound `X-Request-ID`/`traceparent` require either `SecuritySettings.trust_inbound_ids` or `peer_is_trusted_proxy(settings, peer)`; Exchange passes `peer_ip=None` today because pkg/http 0.0.24 exposes no socket peer in `check_head`, so the default is fail-closed and opt-in is explicit.
- Added `SecuritySettings.trace_response_header` (default false) to implement the "set trace response header if policy defines" behavior without changing default responses.
- Request ID generation uses `kardio.Crypto.random_bytes(16)` hex with a clock-hex fallback when CSPRNG errors; inbound IDs pass strict `[A-Za-z0-9._-]{1,128}`.
- Event field vocabulary is fixed and deterministic: lifecycle fields `method`, `path`, `route_id` (when matched), `status`, `duration_ns`, `outcome` (`completed`/`cancelled`/`drained`), optional `reason`; span name `http.request`; counter `http.server.requests`; worker events `worker_offload`/`worker_overload` and counters `worker.offloaded`/`worker.overloads`; runtime events `drain_start`/`drain_stop`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Added security settings for trusted inbound IDs and trace response policy**
- **Found during:** Task 1/2 (trusted-proxy and trace header wiring)
- **Issue:** Plan requires trusting inbound `X-Request-ID`/`traceparent` only from trusted-proxy CIDRs or explicit profile opt-in, and setting a trace response header "if policy defines"; `SecuritySettings` had no opt-in flag or trace response policy field.
- **Fix:** Added `trust_inbound_ids: bool = false` and `trace_response_header: bool = false` to `SecuritySettings` (safe defaults, existing struct literals keep compiling) and wired `inbound_request_context_trusted`/`on_send`.
- **Files modified:** `src/http/security.blood`, `src/http/telemetry.blood`, `src/http/exchange.blood`
- **Verification:** `blood check`, `telemetry_tests.blood` trusted opt-in and untrusted ignore tests, full suite 356 passed
- **Committed in:** `c1c0e22` (settings fields) and `10396ba` (wiring/tests)

**2. [Rule 3 - Blocking] Extended Exchange/runtime service needs and updated HTTP test providers**
- **Found during:** Task 2 (Exchange/runtime telemetry wiring)
- **Issue:** `check_head`/`on_send`/`on_close` need `Crypto` and `std.sys.Clock` (request ID generation + injected timestamps) and `Telemetry`; `HttpWorkerHandler`, `WorkerBroker.Live`, `RuntimeDrain.Live`, `Http.Memory`, `runtime_start_server`, and `Http.run` need `Telemetry`/`Crypto`/`Clock`. All existing HTTP test provider blocks lacked `Telemetry.*` and a clock.
- **Fix:** Added needs to the runtime layers/functions, made every `Telemetry` layer (including `Telemetry.None`) carry the context store, and added `Telemetry.None` + `std.sys.Clock.Fixed` to the 23 affected test provide blocks (plus `Telemetry.Memory` in selected lifecycle tests).
- **Files modified:** `src/http/exchange.blood`, `src/http/memory.blood`, `src/http/runtime.blood`, `src/http/telemetry.blood`, `src/http/extract_tests.blood`, `middleware_tests.blood`, `negotiation_tests.blood`, `scope_host_tests.blood`, `security_tests.blood`, `runtime_host_tests.blood`
- **Verification:** `blood check` ok; full `blood test --json` 356 passed, 0 failed/refused; `blood lint --json` count 0
- **Committed in:** `c1c0e22` (Telemetry layers/contexts) and `10396ba` (needs/provider updates)

**3. [Rule 2 - Missing Critical] Updated implementation notes for the new public telemetry contract**
- **Found during:** Task 2 (AGENTS.md "keep docs in step")
- **Issue:** `docs/IMPLEMENTATION-NOTES.md` still described the pre-02-10 `X-Request-ID: req-<n>` hook and lacked the telemetry contract/limitations.
- **Fix:** Replaced the stale note and added a Phase 2 observability section documenting types, sinks, profile mapping, redaction, ID/trace helpers, Exchange/runtime events and the pkg/http peer-address limitation. `docs/SPEC.md`/`README.md` already describe the target telemetry contract; no change needed there.
- **Files modified:** `docs/IMPLEMENTATION-NOTES.md`
- **Verification:** `blood lint --json` count 0; full suite 356 passed
- **Committed in:** `10396ba` (Task 2 commit)

---

**Total deviations:** 3 auto-fixed (2 blocking, 1 missing critical)
**Impact on plan:** Necessary wiring/configuration for the specified trusted-proxy/opt-in and telemetry lifecycle behavior; no scope creep, and all existing suites remain green.

## Issues Encountered

- `blood test --json` initially failed one new exchange on_close test because raw HTTP request strings in the test had literal newlines; fixed with escaped `\r\n` strings (test-only).
- Kept `runtime_tests.blood` VM-pure by adding only pure lifecycle-builder assertions; native telemetry integration tests live in `telemetry_tests.blood`/`runtime_host_tests.blood`.

## Threat Flags

None — changes stay within the plan threat model T-02-42..T-02-46/T-02-SC: source-level redaction of cookies/Authorization/tokens/passwords/secrets/CSRF/session/API keys, owned sanitized clones with bounded sizes/counts and drop-oldest ring buffers, strict inbound ID charset/length validation, trusted-proxy/opt-in-only inbound IDs+single traceparent (duplicate/malformed ignored), injected clock/RNG determinism and no new dependencies.

## Known Stubs

None in plan files. `Telemetry.Json`/`Telemetry.Pretty` `events()`/`spans()`/`counters()` intentionally return empty (output-only sinks); `Telemetry.None` intentionally discards events/spans/counters while retaining request contexts for `X-Request-ID`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02-11/02-13/02-18/02-19/02-20 can consume `kardio.Telemetry` providers, `SecuritySettings.trust_inbound_ids`/`trace_response_header`, `request_end_event`/`request_span_record` helpers, and the deterministic `Telemetry.Memory`/JSON/pretty sinks. Generated app/server templates will need to provide `Telemetry` (and `Crypto`/`Security`) for `Http.run` when bootstrap wiring lands (Plan 02-13/19).
- Phase 7 OTLP export can plug into the same `Telemetry` service ops (`emit`/`record_span`/`add_counter`) and `RequestTraceContext` hex/traceparent fields without changing the contract.
- Verified: `blood check` -> `ok: check`; `blood test --json` -> 356 passed, 0 failed, 0 skipped, 0 refused; `blood lint --json` -> count 0; `blood test --engine vm --json src/http/runtime_tests.blood` -> 9 passed; plan verify `blood test --json src/http/telemetry_tests.blood src/http/runtime_tests.blood` -> 27 passed.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Key files exist: `src/http/telemetry.blood`, `src/http/telemetry_tests.blood`, `src/http/exchange.blood`, `src/http/runtime.blood`, `src/http/memory.blood`, `src/http/security.blood`, `docs/IMPLEMENTATION-NOTES.md`
- Task commits verified ancestors of HEAD: `c1c0e22`, `10396ba` (2 commits measured from ledger `9f4da5f..10396ba`)
- Re-ran plan verification: `blood test --json src/http/telemetry_tests.blood src/http/runtime_tests.blood` -> 27 passed / 0 failed / 0 refused
