---
phase: 02-http-routing-and-channels
reviewed: 2026-12-27T15:40:00Z
depth: standard
files_reviewed: 54
files_reviewed_list:
  - .github/actions/setup-blood/action.yml
  - AGENTS.md
  - docs/CLI.md
  - docs/IMPLEMENTATION-NOTES.md
  - docs/SPEC.md
  - templates/kardio.toml
  - src/effects.blood
  - src/types.blood
  - src/http/assets.blood
  - src/http/bootstrap.blood
  - src/http/channel.blood
  - src/http/crypto.blood
  - src/http/exchange.blood
  - src/http/extract.blood
  - src/http/health.blood
  - src/http/hub.blood
  - src/http/limits.blood
  - src/http/memory.blood
  - src/http/middleware.blood
  - src/http/negotiation.blood
  - src/http/realtime.blood
  - src/http/realtime_transport.blood
  - src/http/request.blood
  - src/http/routes.blood
  - src/http/runtime.blood
  - src/http/scope.blood
  - src/http/security.blood
  - src/http/session.blood
  - src/http/sse.blood
  - src/http/startup.blood
  - src/http/telemetry.blood
  - src/http/upload.blood
  - src/cli/args.blood
  - src/cli/checks.blood
  - src/cli/codegen.blood
  - src/cli/diagnostics.blood
  - src/cli/errors.blood
  - src/cli/gen.blood
  - src/cli/lower.blood
  - src/cli/parse.blood
  - src/cli/project.blood
  - src/cli/sync.blood
  - src/cli/templates.blood
  - src/cli/teststate.blood
  - src/cli/tls.blood
  - src/cli/tools.blood
  - bin/kardio.blood
  - tests/fixtures/app_workspace/app/app/generated/routes.blood
  - tests/fixtures/app_workspace/app/app/generated/server.blood
  - tests/fixtures/app_workspace/app/app/channels/room.blood
  - tests/fixtures/app_workspace/app/app/views/index.blood
  - tests/fixtures/app_workspace/app/app/actions/index.blood
  - tests/fixtures/app_workspace/app/app/actions/create_user.blood
  - tests/fixtures/app_workspace/app/kardio.toml
findings:
  critical: 3
  warning: 18
  info: 3
  total: 24
  necessity: 0
status: issues_found
---

# Phase 02: Code Review Report

**Reviewed:** 2026-12-27T15:40:00Z
**Depth:** standard
**Files Reviewed:** 54
**Status:** issues_found

## Summary

Reviewed the Phase 02 HTTP framework runtime (`src/http/*`), CLI/config/route lowering and validation (`src/cli/*`, `bin/kardio.blood`), generated app templates/fixtures, and the Phase 2 specification/notes. The core architecture (explicit effects, in-memory test layers, session/CSRF boundaries, CSP/Host/Origin checks, body/multipart limits, WebSocket/SSE channels) is substantial and mostly fail-closed. The review found 24 actionable issues: 3 blockers (production WebSocket transport data loss, session revocation bypass after rotation, and cross-shard SSE descriptor key collisions), 18 warnings (including zero-limit semantics, spool path collisions, generated-channel cleanup loss, dead security configuration, and route/asset edge cases), and 3 info items. No necessity findings were identified (the necessity rubric was read and applied; `necessity: 0`).

The most urgent fixes are in `src/http/realtime.blood` (production `RealtimeRuntime.Live` write path and poller), `src/http/session.blood` (rotation + revocation), and `src/http/sse.blood` (stream key shard qualification). The generated-channel state-loss issue in `src/cli/lower.blood` also affects the user-visible channel lifecycle contract.

## Narrative Findings (AI reviewer)

The findings below are from direct adversarial review of the implementation and its generated output; fixture and test files confirm the runtime shapes.

## Critical Issues

### CR-01: Live WebSocket flush drops partially sent bytes and treats backpressure as a fatal I/O error

**File:** `src/http/realtime.blood:2986-3005`
**Classification:** BLOCKER
**Issue:** `rt_io_flush` removes the entire outbound queue with `rt_take_outbound_inner`, passes the buffer to `std.sys.Net.send_from(..., 0)`, and ignores the returned byte count (`let sent: Option<u64>` is only matched for `Some(_)`/`None`). On a non-blocking accepted socket, `send_from` may write only a prefix (and can fail with `IoKind.WouldBlock` when the socket buffer is full; `std.sys.Net.send_from` returns the partial count, as documented in Blood's `traps.md`). The unsent suffix has already been removed from `RealtimeConn.outbound` and is silently lost, and any `WouldBlock` is treated as `IoError` and closes the connection. Large frames, broadcasts, or slow clients therefore corrupt WebSocket framing or get disconnected instead of being retried.
**Fix:** Keep the outbound buffer in `RealtimeConn` and track a sent offset (or re-queue the unsent suffix). Loop/retry on partial `send_from` returns, treat `WouldBlock` as "wait for writable", and only close on genuine persistent I/O errors. Add a partial-write/backpressure test around `RealtimeRuntime.Live`.

### CR-02: `Session.rotate()` followed by `Session.revoke()` leaves the previous session valid

**File:** `src/http/session.blood:1048-1068`, `src/http/session.blood:2093-2116` (items set by `src/http/session.blood:777-788`, `src/http/session.blood:2002-2011`)
**Classification:** BLOCKER
**Issue:** Both stores track the old identifier in `draft.old_id`, but the revoked branches only invalidate the *current* identifier. In `memory_finish` (`1048-1068`) a revoked draft removes only `draft.session_id` from `s.entries`; the `old_id` entry created by `memory_rotate` remains in the store. In `cookie_finish` (`2105-2115`) a revoked draft denies only `draft.session_id`; the previous `jti` is never added to the denylist, and the old cookie's payload remains accepted (subject epoch unchanged). A request that rotates then revokes (or any handler that revokes after rotating) therefore returns a cleared cookie to the browser, but an attacker holding the pre-rotation cookie still has a valid session server-side until expiry. This is a logout/session-fixation security bypass.
**Fix:** In the revoked branch of both `memory_finish` and `cookie_finish`, invalidate/remove **both** `draft.session_id` and `draft.old_id` (remove old entry in memory store; call `cookie_deny` for both jtis in cookie store). Add a rotate-then-revoke regression test asserting the old cookie no longer loads or authenticates.

### CR-03: SSE staged descriptor key is not shard-qualified, allowing cross-shard stream takeover

**File:** `src/http/sse.blood:502-515`, `src/http/sse.blood:788-802`, `src/http/sse.blood:819-835` (staging call at `src/http/exchange.blood:574`)
**Classification:** BLOCKER
**Issue:** `SseStreamKey` contains only `conn_id.raw()`, `request_id`, and `start_ns`. Reactor-local `ConnId.raw()` values restart at the same `(slot=0, gen=1)` on every shard, `exchange_next_id` restarts at `1` per `ExchangeSession` (per shard), and `start_ns` is derived from millisecond-granularity `now_ms * 1_000_000`. Two SSE requests on different shards can therefore produce identical keys while `SseRuntime.Memory` is a single top-level shared service. `sse_take_staged` matches the first entry with the same key, so a request on shard B can activate the descriptor staged by shard A (wrong topic, filter, and initial snapshot frames -> cross-connection data leak), and `sse_take_conn_by_stream`/`close_request` can later remove the wrong connection.
**Fix:** Include `shard_id` in `SseStreamKey` (and `sse_stream_key`), or derive the key from a process-unique request identifier. Pass the executing shard into `sse_stream_key` at every staging/opening/closing call site. Add a multi-shard test with identical reactor-local connection/request IDs.

## Warnings

### WR-01: Telemetry request context key is not shard-qualified, mixing trace contexts across shards

**File:** `src/http/telemetry.blood:170-186` (used by `src/http/exchange.blood:347,353,376`)
**Classification:** WARNING
**Issue:** `RequestTraceKey` also omits `shard_id`. On first concurrent requests across shards, the key `(conn_raw, request_id=1, start_ns_same_ms)` can collide. `telemetry_context_put` appends duplicates and `telemetry_context_take` removes the first match, so one response can emit the other request's `X-Request-ID`/`traceparent` and request-end telemetry, and the other context is orphaned until ring eviction.
**Fix:** Include the shard id (or a globally unique exchange/request id) in `RequestTraceKey` and thread it through `request_trace_key`/`exchange` telemetry hooks.

### WR-02: The documented “0 = disabled/unbounded” limits contract is broken for pkg/http and SSE/WS/upload mappings

**File:** `src/http/limits.blood:89-102`, `src/http/limits.blood:673-696`, `src/http/realtime.blood:71-86`, `src/http/sse.blood:291-300`, `src/http/sse.blood:908-910`, `src/http/sse.blood:1337-1359`, `src/http/upload.blood:27-34`
**Classification:** WARNING
**Issue:** `ServerLimits` specifically promises that `0` disables/unbounds each cap, but the implementation passes literal zeros into layers that treat zero as an exact/immediate cap:
- `to_http_config` passes `max_head=0`, `max_headers=0`, `max_body=0`, `idle_ms=0`, `write_ms=0` directly to `pkg/http`, where `max_head`/`max_headers` are enforced literally (0 rejects every request head), `max_body=0` rejects any non-empty body, and zero timeouts expire immediately rather than disabling.
- `route_policy_for` always uses `Some(limits.max_body)`; pkg/http documents `RoutePolicy.max_body = .Some(0)` as “refuse any non-empty request body”, not “unbounded”.
- `realtime_config_from_limits` passes `ws_max_frame_bytes=0`/`ws_max_message_bytes=0`; `ws_decode_frame` returns `TooLarge` for any non-empty payload when max is 0, and `realtime_decoder_feed` compares every non-empty message against `max_message_bytes` (also 0).
- `sse_runtime_config` maps `sse_max_queue_bytes=0` into both `max_pending_bytes` and `max_message_bytes`, so `sse_collect_initial`, `adapter_publish`, and `adapter_push_to` reject every non-empty frame/initial event.
- `upload_limits_from_server` maps `max_body=0` into `max_part_bytes=0`, so `parse_multipart` rejects any non-empty part.
**Fix:** Translate zero into the unbounded representation each target layer actually supports (or reject unsupported zero configs with a clear validation error), and keep a dedicated SSE/WS message cap distinct from queue cap. Add table-driven tests for every zero limit asserting “disabled” behavior.

### WR-03: Explicit `body_plan = "buffer"` discards `body_buffer_bytes` cap

**File:** `src/http/limits.blood:631-638`, `src/http/limits.blood:658-678`, `src/http/exchange.blood:252-260`
**Classification:** WARNING
**Issue:** `select_body_plan` computes `plan_cap(max_body, body_buffer_bytes)` for explicit `buffer`, and `route_policy_for` computes `body_plan` for `buffer` using `max_body` instead of the buffer cap. `exchange_body_plan` then converts the choice to `BodyPlan.Buffer` (a variant with no `max_bytes`) and `create_body_store_memory` only enforces `max_body`. A route that explicitly requests `body_plan = "buffer"` can therefore buffer up to the full body cap, bypassing the configured `body_buffer_bytes` memory bound. Threshold selection for implicit plans is also disconnected from the cap stored on the policy.
**Fix:** Preserve `max_bytes` for the `Buffer` variant (or enforce `route_limits.body_buffer_bytes` in `exchange_body_plan` and `route_policy_for` explicitly). Reject a buffer plan whose computed max exceeds the configured buffer ceiling, or clamp to the min of both values at every layer.

### WR-04: Worker spool paths hardcode `shard_id = 0`, causing cross-shard temp-file collisions

**File:** `src/http/exchange.blood:804-813`, `src/http/runtime.blood:1791`, `src/http/upload.blood:947-966`
**Classification:** WARNING
**Issue:** `HttpWorkerHandler.SpoolingSse.handle` calls `exchange_dispatch_with_session_spooling(..., 0u64, spool_root, meta.conn_id.raw(), meta.request_id)`. Reactor-local connection IDs and per-exchange request IDs repeat across shards, so two worker requests on different shards can generate the same `kardio-0-<conn>-<request>.part` path. Concurrent writes/cleanup can overwrite or delete another request's spool file, producing spurious `SpoolIoFailed` errors or cross-request body-file corruption. All shards share `BODY_SPOOL_ROOT_DEFAULT = "var/spool"`.
**Fix:** Pass the real logical shard id into the worker handler (e.g., via `RequestMeta`/broker metadata) or include a globally unique request token in the spool filename rather than using reactor-local IDs with a hardcoded zero shard.

### WR-05: Generated channel adapters consume state before `handle_event`, so failed events skip `disconnect` cleanup

**File:** `src/cli/lower.blood:1079-1113`, `src/cli/lower.blood:1117-1143` (generated fixture: `tests/fixtures/app_workspace/app/app/generated/routes.blood:241-289`)
**Classification:** WARNING
**Issue:** `lower_channel_event_arms` calls `state_take` before invoking `app.channels.<name>.handle_event(move state, ...)`. Every catch arm in `lower_channel_call` returns directly from `realtime_handle_event`; the consumed state is only reinserted on the success path. On a fatal `handle_event` failure (including `ChannelErrorKind.Internal`/`Auth`/`Policy`), the runtime closes the connection and queues a disconnect job, but `realtime_disconnect` sees `state_take == None`, returns `realtime_disconnect_ok()`, and never calls the module's `disconnect` function. That violates the lifecycle contract (“disconnect runs once per stored connection”) and skips state-based cleanup. Recoverable validation failures are intentionally reinitialized via `connect`, but the fatal path has no reconnect and loses cleanup.
**Fix:** Preserve the state for `disconnect` (e.g., take a clone before the call if the channel state is cloneable, or write the consumed state back on every catch arm before returning the failure). Add a generated-channel test where `handle_event` fails fatally and assert `disconnect` is invoked exactly once.

### WR-06: Unknown profiles fail open to the development ephemeral-key path

**File:** `src/cli/project.blood:1048-1055`, `src/http/bootstrap.blood:109-145`, `src/http/security.blood:21-29`
**Classification:** WARNING
**Issue:** `resolve_effective_config` accepts any non-empty profile up to 64 characters; it does not restrict profiles to `dev`/`test`/`prod`. `security_profile_from_name` maps unknown names to `SecurityProfile.Prod` (fail closed), but `bootstrap_crypto_material_with` special-cases only `test` and `prod`: any other profile name (for example `staging` or a typo like `production`) with empty `secret_refs` follows the dev branch, generates a non-persisted ephemeral key, and emits only a warning. A production-like deployment using an unrecognized profile therefore bypasses the required production secret-reference policy while presenting production security settings.
**Fix:** Validate profile names in `resolve_effective_config` (reject anything outside `dev`/`test`/`prod`), or make `bootstrap_crypto_material_with` treat any profile other than `dev`/`test` as production-required. Ensure `kardio check` and startup use the same profile classification.

### WR-07: Placeholder-secret detection comparisons are unreachable and accept padded placeholders

**File:** `src/http/bootstrap.blood:55-73`, `src/cli/checks.blood:2154-2172`
**Classification:** WARNING
**Issue:** Both `boot_secret_placeholder` and `ck_secret_value_placeholder` return `true` for values shorter than 32 bytes (and for trimmed text shorter than 32 bytes), then compare the lowercased value for equality with strings such as `"change-me"`, `"changeme"`, `"example"`, `"secret"`, etc. Every literal in that disjunction is shorter than 32 bytes, so those comparisons can never be true at that point. A 32+ byte padded placeholder such as `"change-me-change-me-change-me-change-me"` or `"placeholder-placeholder-placeholder!"` passes both startup and `kardio check --deploy`, contrary to the documented placeholder policy.
**Fix:** Detect placeholders before/independent of the length gate (or via substring/repeated-token checks on the normalized value) and keep explicit exact matches. Add tests for padded/repeated placeholder values in both bootstrap and deploy checks.

### WR-08: Readiness checks block the reactor thread with `Clock.sleep`

**File:** `src/http/health.blood:185-203`, `src/http/health.blood:206-244` (built-in route policy: `src/http/exchange.blood:33-38`, `src/http/exchange.blood:62-64`)
**Classification:** WARNING
**Issue:** Built-in health routes are registered with an inline `Reply`/`Buffer` policy (never worker-offloaded). `health_snapshot` calls `health_step`, which executes `std.sys.Clock.sleep(timeout_ms)` or `sleep(delay_ms)`. In production `Clock.Live.sleep` blocks the calling OS thread, so `/health/ready` with a slow registered check can stall the entire reactor thread (up to 30 s per check, across up to 64 checks), delaying or timing out unrelated connections on that shard.
**Fix:** Evaluate readiness checks off the reactor thread (worker lane) or make checks asynchronous/non-blocking; alternatively keep only cheap in-memory checks inline and offload user-provided dependency checks. At minimum document/enforce that registered checks must not block and enforce timeout with a non-blocking mechanism.

### WR-09: `[server] health_details_token` is parsed but never wired; `Http.run` also shadows custom `Health` layers

**File:** `src/cli/project.blood:1121`, `src/cli/project.blood:1512-1524`, `src/http/health.blood:521-524`, `src/http/runtime.blood:1784-1796`
**Classification:** WARNING
**Issue:** `resolve_effective_config` reads `health_details_token` into `EffectiveConfig.server`, but `effective_server_settings` drops it (`ServerSettings` has no field), and the generated server never constructs `Health.Custom(HealthSettings { details_token: ... })`. Worse, `Http.run` always provides `Health.Memory` inside its internal `provide` frame, overriding any outer custom `Health` layer (including `Health.Custom`). Consequently configured health details tokens never enable `checks` details in the generated runtime, and `Health.Custom` is only reachable in tests.
**Fix:** Carry the resolved token into `ServerSettings` (or pass `HealthSettings` into `Http.run`) and have the runtime provide `Health.Custom(...)` when needed, while allowing an app-provided `Health` layer to override the default. Add an end-to-end test through the generated runtime proving a configured token returns check details and a wrong token does not.

### WR-10: `kardio check` duplicate-route validation misses cross-kind `GET` collisions

**File:** `src/cli/checks.blood:3441-3458`, `src/cli/checks.blood:3519-3535`, `src/cli/checks.blood:3620-3636`
**Classification:** WARNING
**Issue:** Ordinary routes use keys like `"GET /rooms/:id"`, channels use `"CHANNEL /rooms/:id"`, and streams use `"STREAM /rooms/:id"`. A `get "/rooms/:id" => handler` combined with `channel "/rooms/:id" => room` (or two `stream`/`channel` declarations for the same path, or `get` + `stream`) passes `kardio check`, because the keys differ. At startup both lower to `http.Method.Get` registrations in `pkg/http` (`exchange_register_one`), and `RouterBuilder.compile` fails `RouteConflict.Duplicate`, so a project that checks clean fails to boot. (`channel` and `stream` both lower to GET; routes with explicit `HEAD` also collide with a GET route unless handled deliberately.)
**Fix:** Normalize the duplicate key by effective HTTP method and pattern (e.g., treat `STREAM` and `CHANNEL` as implicit `GET`; also check explicit `HEAD` versus `GET` fallback) and emit one `kardio::route::duplicate` diagnostic before lowering. Add positive/negative fixture tests for each cross-kind pair.

### WR-11: Asset content negotiation ignores explicit `q=0` when a wildcard accepts the encoding

**File:** `src/http/assets.blood:527-561`
**Classification:** WARNING
**Issue:** `asset_accepts_encoding` returns `true` as soon as it sees any token whose coding or `*` has `q > 0`. For `Accept-Encoding: br;q=0, *;q=1` it first skips `br` (q=0), then sees `*` (q=1) and returns `true`, serving Brotli to a client that explicitly refused Brotli. The same occurs for `gzip;q=0, *` and `zstd;q=0, *`, breaking clients/proxies that rely on explicit exclusions.
**Fix:** Parse all entries into per-coding q-values (including explicit zero), let explicit coding entries override `*`, and only fall back to wildcard when the coding has no explicit entry. Add tests for `br;q=0, *`, `gzip;q=0, br;q=0, *`, and normal `*` behavior.

### WR-12: Live realtime poller never deregisters closed fds and never updates interest

**File:** `src/http/realtime.blood:2958-2963`, `src/http/realtime.blood:3026-3048`, `src/http/realtime.blood:3055-3078`
**Classification:** WARNING
**Issue:** `registered` grows monotonically: closed fds are closed by `rt_close_pending_fds` without being deregistered from `poller` or removed from `registered`, and `rt_poll_snapshot`/`Poll.register` never calls `Poll.modify` when `want_write` changes after registration. If the OS reuses a closed fd number for a later WebSocket connection, `registered.contains(t.fd)` is already true, so the new connection is never registered with the poll loop and receives no read/write readiness. A connection that starts writable later also never gets `Writable` interest, relying on the 10 ms polling loop and immediate flush.
**Fix:** Track registered fds with their interest and deregister/remove fds when `rt_finalize_cleanup`/`rt_close_pending_fds` closes them; call `Poll.modify` when write demand appears/disappears. Test fd reuse and post-connect outbound writes under `RealtimeRuntime.Live`/simulated poller.

### WR-13: SSE runtime replacement clears newly added hub subscriptions, and staged descriptors are never discarded on failure

**File:** `src/http/sse.blood:1026-1046`, `src/http/sse.blood:1118-1138`, `src/http/sse.blood:931-970`, `src/http/sse.blood:1143-1151`
**Classification:** WARNING
**Issue:** Two lifecycle defects in `SseRuntime.Memory`:
1. In `activate` (and `open_descriptor`), the code first calls `Hub.subscribe` for the new connection, stores the new `SseConnState`, and then, if an old state existed for the same connection, calls `Hub.clear_connection(conn.connection)`. `clear_connection` removes **all** subscriptions for that connection, including the subscription just created, while the new state keeps the stale `HubSubscription`. Reconnecting/replacing a stream on the same `ConnectionKey` therefore loses all live deliveries.
2. `stage` appends descriptors (bounded only by replacement of an identical key), `discard_staged` exists but has no production caller, and `close_request` only removes from `conns` (by stream key), not `staged`. If an SSE worker outcome is discarded on disconnect before `on_send`, or a response never reaches `on_send`, staged descriptors accumulate indefinitely and are never cleaned up by `close_request`/`close_connection`/`close_stream`.
**Fix:** For replacement, remove the old connection before creating the new subscription, or unsubscribe only the old handles rather than `clear_connection` after adding new ones. Call `discard_staged` from the SSE close/abort/worker-discard paths (and consider a hard cap on staged descriptors). Add tests for replacement subscription and closed-before-`on_send` cleanup.

### WR-14: Session revocation is lost on 5xx/Abort and can silently fail when the cookie denylist is full

**File:** `src/http/session.blood:326-331`, `src/http/session.blood:365-368`, `src/http/session.blood:1584-1601`, `src/http/session.blood:2105-2115`
**Classification:** WARNING
**Issue:** `SessionStore.revoke` only marks the draft; the actual entry removal/denylist mutation happens in `finish`. `session_apply_boundary` calls `close(handle)` for 5xx replies and `Abort`, discarding the draft, so a handler that calls `Session.revoke()` and then returns 500/aborts leaves the original session entry and cookie valid. In the cookie store, `cookie_finish` also ignores the `false` result of `cookie_deny` when the 1024-entry denylist is full (`cookie_deny` returns false without adding), so logout still emits a clear cookie while the old `jti` remains accepted until its expiry. Both paths undermine the “revocation invalidates the session” contract.
**Fix:** Persist revocation immediately (or ensure `close`/5xx/Abort also applies a pending revoke) rather than discarding revoke state with the draft; make `cookie_deny` failure fail closed (reject/clear? at minimum keep old jti denied by evicting an expired/oldest entry) and surface a typed error or bounded eviction policy instead of silently ignoring false. Add tests for revoke+5xx/abort and full-denylist revocation.

### WR-15: Generated fullstack scaffold HTML is served as `text/plain`

**File:** `src/cli/templates.blood:519-523`, `src/cli/templates.blood:620-622`, `src/cli/lower.blood:401-402` (fixture: `tests/fixtures/app_workspace/app/app/actions/index.blood:3-5`, `tests/fixtures/app_workspace/app/app/generated/routes.blood:58-60`)
**Classification:** WARNING
**Issue:** The generated fullstack `index` action returns `str` (`app.views.render()`), and lowering maps every `str` result to `Response.text(200, result)`, which sets `Content-Type: text/plain; charset=utf-8`. The scaffold view produces a complete `<!doctype html>` document (`src/cli/templates.blood:985-1028`) and tests only assert substrings of the body. A browser opening `/` receives the HTML source as plain text instead of rendering the page.
**Fix:** Make the fullstack index action return `kardio.Html { body: app.views.render() }` (or `app.views.render()` return `kardio.Html`), so lowering selects `response_from_html` and `text/html; charset=utf-8`. Assert the `Content-Type` header in the smoke test.

### WR-16: Pending WebSocket upgrades are never cleaned up when `on_upgrade` is not invoked

**File:** `src/http/realtime.blood:2366-2395`, `src/http/realtime.blood:2414-2426`, `src/http/exchange.blood:584-616`
**Classification:** WARNING
**Issue:** `rt_stage_upgrade_inner` appends a `RealtimePending` entry before the `101` response is written; entries are only removed by `rt_adopt_with_inner` (`rt_pop_pending`). If the client disconnects before the `101` flush, the write fails, or pkg/http rejects/declines the upgrade before calling `on_upgrade` (which pkg/http docs say happens for failed/rejected upgrades), the pending entry remains permanently. After 256 such failures `st.pending.len() >= 256` rejects all subsequent WebSocket upgrades until restart, and `max_connections` accounting also counts leaked pending entries. No drain/close/force path clears `pending`.
**Fix:** Track pending upgrades by `(shard, conn_raw, request_id)` in the exchange/close path and remove them on `on_close`/abort/failed `on_send`, or give pending entries a timeout/cleanup sweep. Add a test staging an upgrade and closing without `on_upgrade`, then asserting pending count returns to zero and a later upgrade succeeds.

### WR-17: Group-root routes (`group "/api" { get "/" ... }`) are rejected by the pattern normalizer

**File:** `src/cli/parse.blood:830-846`, `src/cli/parse.blood:2696-2713`
**Classification:** WARNING
**Issue:** `decl_join_path` explicitly appends `/` when a grouped declaration's path is `"/"`, yielding `/api/` (and parser tests assert `stream "/events/"` under nested groups retains a trailing slash, e.g. `src/cli/parse_tests.blood:59-75`). `normalize_route_pattern` splits the path and rejects any empty segment (`2711-2713`), so `group "/api" { get "/" => handler }` (a common route-table shape) fails validation/checking even though the parser constructs it. The same applies to any literal route path with a trailing slash.
**Fix:** Decide one canonical rule: either strip trailing slash in `decl_join_path` (mapping group root `/` to `/api` or `/api/` consistently) and normalize both sides, or allow a single trailing slash in `normalize_route_pattern` and in `src/http/routes.blood` parity. Add check/lowering tests for grouped root routes.

### WR-18: Asset conditional requests re-check `If-Match`/`If-Range` against a different file ETag

**File:** `src/http/assets.blood:637-677`
**Classification:** WARNING
**Issue:** `serve_asset` first evaluates `http.check_conditions` using the manifest content-hash ETag (`asset_etag(mut_hash)`), then passes the same original request headers to `http.open_static_file`. `open_static_file` runs `check_conditions` again with its own `file_etag(len, mtime)`. A client that sends `If-Match: "<content_hash>"` (the ETag advertised by this asset server) passes the first check and then gets `412 Precondition Failed` from `open_static_file` because the file ETag differs. `If-Range` using the advertised ETag also fails to match inside `open_static_file`, causing a full `200` instead of the requested range.
**Fix:** Evaluate conditions/range once, or strip conditional headers (`If-Match`, `If-None-Match`, `If-Range`, `If-Modified-Since`, `If-Unmodified-Since`) from the cloned request passed to `open_static_file` after the asset-level check (or pass the content ETag through a shared condition helper). Add tests for `If-Match` and `If-Range` with the advertised ETag.

## Info

### IN-01: Binary channel frames reject valid UTF-8 because decoding uses `to_str_ascii`

**File:** `src/http/realtime.blood:1752-1756`
**Classification:** INFO
**Issue:** `rt_process_batch` decodes binary frames with `std.bytes.to_str_ascii`, although the comment/contract says binary frames carry UTF-8 JSON events. Any valid UTF-8 JSON event containing non-ASCII characters (for example a chat message) sent as a binary WebSocket frame is rejected as invalid payload (`1007`), whereas the same payload as a text frame succeeds.
**Fix:** Validate UTF-8 and decode with `std.bytes.to_str` (already used for text frames) rather than ASCII-only conversion; if binary events are intentionally ASCII-only, document that restriction and test it explicitly.

### IN-02: `accept_encoding_rank` assigns duplicate wildcard score to `best` instead of `wildcard`

**File:** `src/http/limits.blood:414-440`
**Classification:** INFO
**Issue:** In the `name == "*"` branch, when a wildcard was already recorded, the code writes `best = .Some(q)` instead of `wildcard = .Some(q)`. With repeated wildcard entries, a later duplicate wildcard can overwrite an explicit coding's lower q-value, changing compression negotiation; the intended variable is clearly `wildcard`.
**Fix:** Change `best = .Some(q)` to `wildcard = .Some(q)` and add a parser test with repeated wildcard entries (e.g., `gzip;q=0.5, *;q=0.8, *;q=0.9`).

### IN-03: Topic keys silently truncate at 256 bytes and can collide distinct channels

**File:** `src/http/hub.blood:75-101`
**Classification:** INFO
**Issue:** `topic_from_key` stops appending at `HUB_MAX_TOPIC_BYTES` (256) without returning an error. Paths/parameters longer than the cap with a shared prefix produce identical topic keys; two connections using distinct long channel parameters can therefore subscribe to the same Hub topic and receive each other's broadcasts. The cap itself is tested (`hub_tests.blood:73`), but silent truncation is unsafe for tenant/channel isolation.
**Fix:** Reject overlong topics with a typed error (return `Result/Option` or `HubError.InvalidTopic`) instead of truncating, or append a collision-resistant hash suffix while preserving a bounded key. Document the limit for route parameter lengths.

---

_Reviewed: 2026-12-27T15:40:00Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
