---
phase: 02-http-routing-and-channels
plan: 09
subsystem: http
tags: [http, middleware, next, continuation, lowering, security, csp, cors, host-validation, origin, trusted-proxy, handshake, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 07
    provides: "HttpExchange.Shard hooks, HttpWorkerHandler, RuntimeState/DrainHooks and pkg/http runtime wiring"
  - phase: 02-http-routing-and-channels
    plan: 05
    provides: "kardio.Request/Response/HttpOutcome, RouteSpec/RouteTable, Http.Memory and DX-01 lowering"
  - phase: 02-http-routing-and-channels
    plan: 03
    provides: "declaration-order parser/lowering metadata for groups/middleware/streams and limits scopes"
provides:
  - "kardio.Next static continuation handle (Copy advance function pointer, no closures/ambient state), run_handshake_middleware, outcome helpers and middleware fail-mapping helpers"
  - "Deterministic built-in pipeline order (request-id, host/origin/proxy, security headers/CSP, session/CSRF, rate-limit, user middleware, handler) with run_builtin_pipeline hooks and builtin_pipeline_order()"
  - "Generated declaration-order middleware chains per route (route_<id>_dispatch, route_<id>_dispatch_advance, route_<id>_after_<i>, route_<id>_chain) for Reply/Sse/Upgrade with handshake wrapping and fail catch arms resolved from app/middleware/<name>.blood"
  - "SecuritySettings/Security service, CSP nonce + strict security headers builder, fail-closed pkg/http CORS config/preflight/apply, Host/Origin allowlists per profile, trusted-proxy CIDR parsing and client IP/scheme derivation"
  - "Exchange.check_head early host/origin/CORS preflight rejection, Exchange.on_send security headers + X-Request-ID hook, HttpExchange.Shard/HttpWorkerHandler integration and Http.Memory/runtime Security/Crypto wiring"
affects: [02-10, 02-11, 02-13, 02-14, 02-16, 02-18, 02-19, 02-20]

actuals:
  tokens: 31110
  tasks: 3
  commits: 3
  plan_head_before: 8365912a0cb92dc7e5223392682f5c9671055a16
  plan_head_after: dec9b4a6be0d250181a82f2cfda4d3baf7b4ef22

tech-stack:
  added: []
  patterns:
    - "kardio.Next is a Copy handle wrapping a single advance continuation fn(view Request, mut HttpOutcome) -> (): no capturing closures or ambient state; generated per-route/per-index static continuations link callers via Next.from_advance(next_advance_fn)"
    - "Middleware modules app/middleware/<name>.blood expose pub fn run(req: kardio.Request, next: kardio.Next) -> kardio.HttpOutcome with explicit needs/fails; lowering wraps resolved fails in try/catch mapping to sanitized problem outcomes through problem_for_fail/middleware_unexpected_outcome"
    - "Generated Sse/Upgrade routes always route through route_<id>_chain using run_handshake_middleware; Reply routes with no middleware dispatch directly without a chain wrapper"
    - "Security baseline via shareable Security service (Security.Default safe defaults, Security.Custom(settings) from resolved config) needing kardio.Crypto; Exchange.check_head rejects bad Host (400 invalid_host)/Origin (403 invalid_origin) and answers CORS preflights; Exchange.on_send adds deterministic security headers and X-Request-ID"
    - "CSP nonce from Crypto.random_token(16) (URL-safe base64) applied per response; strict self-only policy when nonce generation fails; HSTS only when base_url is https; existing handler headers are never overwritten"
    - "CORS uses http.CorsConfig/cors_preflight/apply_cors fail-closed with exact explicit origins, credentials only with explicit list, wildcard filtered, Vary: Origin preserved"
    - "Trusted proxy CIDR matching for IPv4/IPv6; X-Forwarded-For right-most untrusted hop and X-Forwarded-Proto honored only from configured CIDRs; malformed values fall back safely; Exchange passes peer_ip=None (fail closed) because pkg/http 0.0.24 exposes no peer address"

key-files:
  created:
    - src/http/middleware.blood
    - src/http/middleware_tests.blood
    - src/http/security.blood
    - src/http/security_tests.blood
  modified:
    - src/http/request.blood
    - src/http/exchange.blood
    - src/http/memory.blood
    - src/http/runtime.blood
    - src/http/runtime_tests.blood
    - src/cli/parse.blood
    - src/cli/analysis.blood
    - src/cli/lower.blood
    - src/cli/gen.blood
    - src/cli/diagnostics.blood
    - src/cli/templates.blood
    - src/cli/parse_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/templates_tests.blood
    - src/cli/diagnostics_tests.blood
    - src/http/extract_tests.blood
    - src/http/negotiation_tests.blood
    - src/http/runtime_host_tests.blood
    - src/http/scope_host_tests.blood
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "Next uses an out-parameter advance function pointer fn(view Request, mut HttpOutcome) -> () instead of returning HttpOutcome from a stored/field function pointer; Blood 0.0.24 view-escape rules reject the latter when Request contains a view, so the out-slot keeps Next Copy, static and closure-free while preserving before/after/short-circuit semantics"
  - "Chains are fully static per (route, middleware index): lowering emits route_<id>_after_<i> wrappers linking to the next advance function, so declaration order outer->inner is compiled and no runtime step list exists"
  - "Middleware fails mapping uses resolved MiddlewareSig.fails from app/middleware/<name>.blood via resolve_middleware_sigs; wrappers catch every declared type through lower_catch_arm/problem_for_fail plus a sanitized middleware_unexpected_outcome fallback; missing module signatures fall back to a direct call (Plan 02-17 reports check diagnostics)"
  - "SecuritySettings safe defaults are profile Test (production-like sanitization), CSP nonce, cookie_secure true, csrf token_origin, empty allowlists/trusted proxies, base_url/bind 127.0.0.1:4000 and memory_host localhost; Security.Default/Custom stack on kardio.Crypto"
  - "Host rejections use 400 invalid_host and unsafe-Origin mismatches use 403 invalid_origin problem responses; missing Origin is allowed in the baseline (CSRF token rules arrive Plan 02-11); safe methods are Origin-exempt"
  - "CORS explicit allowlist filtering drops wildcard/invalid entries and sets allow_credentials true only with exact origins; preflight relies on pkg/http helper behavior (204, no ACAO/ACAM/ACAH when denied; Vary: Origin when an explicit allowlist is active)"
  - "Security headers are added only when absent (never overwrite handler headers): CSP (nonce mode), X-Content-Type-Options nosniff, X-Frame-Options DENY, Referrer-Policy strict-origin-when-cross-origin, Permissions-Policy camera=(), microphone=(), geolocation=(), payment=(), and HSTS only for https base_url; csp=off omits CSP"
  - "Built-in pipeline order is fixed as request_id -> host_origin_proxy -> security_headers -> session_csrf -> rate_limit -> user_middleware -> handler; run_builtin_pipeline wraps Routes.dispatch in Exchange.handle with default pass-through hooks while check_head does host/origin/proxy and on_send does security headers/request-id; Plans 02-11/Phase 5 fill slots without reordering"
  - "pkg/http 0.0.24 Exchange.check_head has no peer-address API, so Exchange uses peer_ip=None (all peers untrusted, forwarded headers ignored); pure CIDR/client-info helpers are tested and ready for Plan 02-10/13/19 wiring"
  - "runtime_tests.blood stayed VM-pure (order/handshake pure tests pass under --engine vm); native middleware/security tests live in middleware_tests.blood and security_tests.blood with Crypto.Memory/Security layers"

patterns-established:
  - "Static continuation chain: Next.from_advance(fn) + generated route_<id>_after_<i> wrappers + Next.run/run_handshake_middleware; no dynamic chain builder or capturing closures"
  - "Middleware signature resolution via resolve_middleware_sigs(root, routes, channels, streams) returning declaration-order MiddlewareSig{name,file,needs,fails}, consumed by lowering callers gen.blood and diagnostics.blood"
  - "Security failures early in Exchange.check_head use Response.problem -> response_to_http; all exchange-produced heads (including check_head replies, 404/405 and SSE/101) pass Exchange.on_send for security headers and X-Request-ID"
  - "Response conversions Request.wire/rx_view and response_from_http allow pkg/http CORS helpers to operate on Kardio responses without leaking pkg/http types into app signatures"
  - "Tests build raw http.Request via http.next_request helpers and wrap with request_from_http for pure helper cases; memory-pipeline tests provide Crypto.Memory + Security.Default/Custom + Routes"

requirements-completed: [HTTP-05, HTTP-12]

coverage:
  - id: D1
    description: "kardio.Next continuation contract and declaration-order generated middleware chains (before/after/short-circuit, duplicate names, empty chain, Reply/Sse/Upgrade lowering, handshake wrapper)"
    requirement: "HTTP-05"
    verification:
      - kind: unit
        ref: "src/http/middleware_tests.blood#three nested middleware run outer to inner with after-steps unwinding in reverse"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#short-circuit middleware prevents inner middleware and handler from running"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#duplicate middleware names run once per declaration in order and empty chain returns handler"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#middleware fails map through canonical negotiation and sanitize responses"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#lowering emits declaration-order Next chains for reply stream and upgrade routes"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#lowering maps declared middleware fails at the chain boundary"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#middleware names reject empty or path-like values and duplicates keep order"
        status: pass
      - kind: unit
        ref: "src/cli/routes_tests.blood#fixture middleware resolves in declaration order and lowers ordered chains"
        status: pass
    human_judgment: false
  - id: D2
    description: "Built-in pipeline order, handshake middleware runs once before open, rejection skips open and is not rerun per event, Exchange/runtime integration"
    requirement: "HTTP-05"
    verification:
      - kind: unit
        ref: "src/http/middleware_tests.blood#built-in pipeline order is deterministic and hooks short-circuit each stage"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#handshake middleware runs once before open and rejections skip open"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#http memory routes apply middleware order and security headers"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#http memory handshake rejects before open with http status and security headers"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#built-in pipeline order is fixed across http and handshake boundaries"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#handshake wrapper runs middleware chain once before open and can reject"
        status: pass
    human_judgment: false
  - id: D3
    description: "Security baseline: per-response CSP nonce/security headers, fail-closed CORS via pkg/http helpers, Host/Origin allowlists per profile, trusted-proxy CIDR/client-IP derivation"
    requirement: "HTTP-12"
    verification:
      - kind: unit
        ref: "src/http/security_tests.blood#csp nonce and security headers are deterministic per response"
        status: pass
      - kind: unit
        ref: "src/http/security_tests.blood#host allowlists derive per profile and reject spoofed hosts"
        status: pass
      - kind: unit
        ref: "src/http/security_tests.blood#origin allowlists validate unsafe methods and exempt safe methods"
        status: pass
      - kind: unit
        ref: "src/http/security_tests.blood#validate request headers rejects mismatched host and origin"
        status: pass
      - kind: unit
        ref: "src/http/security_tests.blood#cors denies by default allows explicit origins and never emits wildcard"
        status: pass
      - kind: unit
        ref: "src/http/security_tests.blood#trusted proxies gate forwarded headers and derive rightmost untrusted hop"
        status: pass
    human_judgment: false
  - id: D4
    description: "Exchange check_head/on_send integration: host/origin rejection before dispatch, CORS preflight/response headers, security headers present on success, errors, 404 and handshake rejections, request-id hook"
    requirement: "HTTP-12"
    verification:
      - kind: unit
        ref: "src/http/security_tests.blood#security headers apply to success and error responses"
        status: pass
      - kind: unit
        ref: "src/http/middleware_tests.blood#http memory handshake rejects before open with http status and security headers"
        status: pass
      - kind: unit
        ref: "src/http/security_tests.blood#cors denies by default allows explicit origins and never emits wildcard"
        status: pass
    human_judgment: false
  - id: D5
    description: "Full repository gate on Blood 0.0.24: blood check, full blood test suite and blood lint all green with zero lint findings; runtime_tests VM-pure"
    requirement: "HTTP-05"
    verification:
      - kind: other
        ref: "blood check -> ok: check; blood test --json -> 336 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0; blood test --engine vm --json src/http/runtime_tests.blood -> 8 passed"
        status: pass
    human_judgment: false

duration: 36min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 09: Middleware Continuation and Security Baseline Summary

**Static `kardio.Next` continuation chains with declaration-order middleware lowering, optimistic handshake wrapping, and fail-closed CSP/CORS/Host/Origin/trusted-proxy security baseline in Exchange**

## Performance

- **Duration:** 36 min
- **Started:** 2026-12-27T08:33:23Z
- **Completed:** 2026-12-27T09:09:46Z
- **Tasks:** 3 completed
- **Files modified:** 24 (4 created, 20 modified across task commits)

## Accomplishments

- `src/http/middleware.blood` defines the `kardio.Next` continuation handle (`Copy`, wrapping a static `fn(view Request, mut HttpOutcome) -> ()` advance pointer; no capturing closures/ambient state), `Next.run`/`from_advance`/`dispatch`, before/after outcome helpers, short-circuit helpers, middleware fails mapping helpers (`middleware_fail_outcome`, `middleware_unexpected_outcome`), `run_handshake_middleware`, the fixed `builtin_pipeline_order()` and `run_builtin_pipeline` pre-dispatch hook composition.
- `src/cli/parse.blood` rejects empty/path-like middleware names and preserves duplicate declaration order; `src/cli/analysis.blood` resolves `app/middleware/<name>.blood` `run` signatures (`MiddlewareSig`, declaration order); `src/cli/lower.blood` emits per-route static continuations `route_<id>_dispatch`, `route_<id>_dispatch_advance`, `route_<id>_after_<i>` (outer→inner declaration order) and `route_<id>_chain` (Reply `Next.run`; Sse/Upgrade `run_handshake_middleware`), catching declared middleware fails into sanitized problem outcomes; Reply routes with no middleware dispatch directly. `gen.blood`/`diagnostics.blood` pass resolved middleware signatures; `templates.blood` generated route constants and template/diagnostic test call sites were kept in lockstep.
- `src/http/security.blood` implements `SecuritySettings`/`SecurityProfile`/`CspMode`, the shareable `Security` service (`Security.Default`, `Security.Custom(settings)` over `Crypto`), per-response CSPRNG CSP nonces (128-bit URL-safe base64; strict self-only fallback), deterministic security headers (nosniff, DENY frame, referrer policy, permissions policy, HTTPS-only HSTS) that never overwrite handler headers, fail-closed CORS via `http.CorsConfig`/`cors_preflight`/`apply_cors` (exact explicit origins, wildcard filtered, credentials only with explicit list, `Vary: Origin` preserved), Host/Origin allowlist derivation per profile (dev/test derive from base_url/bind/memory host; prod base_url + explicit lists) with 400 `invalid_host`/403 `invalid_origin` problem responses, and trusted-proxy CIDR parsing with right-most untrusted `X-Forwarded-For` hop and proto derivation.
- `src/http/exchange.blood` now validates Host/Origin and answers CORS preflight in `Exchange.check_head` before body/worker handling, applies CORS to success/404/405/worker replies, and applies security headers plus the `X-Request-ID: req-<n>` hook in `on_send` (covers errors, check_head rejections, SSE/101 heads). `HttpExchange`/`HttpExchange.Shard`/`HttpWorkerHandler`/`Http.Memory`/`Http.run`/`runtime_start_server` carry the `Security` dependency; existing HTTP suites were updated with `Crypto.Memory` + `Security.Default`.
- `src/http/middleware_tests.blood` (8 tests), `src/http/security_tests.blood` (7 tests) and `src/http/runtime_tests.blood` (2 new pure tests; stays VM-pure) cover middleware order/short-circuit/after-step/duplicates/empty/fails, built-in pipeline order and hook short-circuiting, handshake rejection before open and no per-event rerun, CSP nonce uniqueness/headers presence on success/error/404/handshake rejection, CORS deny-by-default/explicit preflight/actual/wildcard rejection/Vary, Host/Origin per-profile derivation and spoof rejection, trusted-proxy CIDR/hop parsing, and Exchange integration through `Http.Memory`.

## Task Commits

Each task was committed atomically:

1. **Task 1: kardio.Next continuation contract and declaration-order generated middleware chains** - `97a668c` (feat)
2. **Task 2: Security baseline: CSP nonce/headers, fail-closed CORS, Host/Origin, trusted proxy** - `c28c67a` (feat)
3. **Task 3: Integrate handshake middleware and security pipeline order; runtime tests** - `dec9b4a` (test)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/middleware.blood` — `PipelineStage`/`builtin_pipeline_order`/`pipeline_stage_name`, `Next` static continuation handle, `PipelineHooks`/`run_builtin_pipeline`, `run_handshake_middleware`, outcome/short-circuit/fail-mapping helpers
- `src/http/security.blood` — `SecuritySettings`/`SecurityProfile`/`CspMode`, `Security` service + Default/Custom layers, CSP nonce/header builder, CORS config/preflight/apply wrappers, Host/Origin allowlists and gate, trusted-proxy CIDR/client-info helpers
- `src/http/request.blood` — `Request.wire`, `Request.rx_view`, `response_from_http`
- `src/http/exchange.blood` — `check_head` host/origin/CORS gate, `on_send` security headers + request-ID hook, CORS on 404/405/replies/workers, Security needs
- `src/http/memory.blood`, `src/http/runtime.blood` — Security/Crypto provider wiring for `Http.Memory`, `Http.run`, `runtime_start_server`
- `src/cli/parse.blood` — middleware name validation; `MiddlewareSig` + `parse_middleware_signature`
- `src/cli/analysis.blood` — `resolve_middleware_sigs` in declaration order
- `src/cli/lower.blood` — generated dispatch/advance/middleware/chain continuation functions, handshake wrapping, middleware fails catch arms, `middleware_sigs` parameter
- `src/cli/gen.blood`, `src/cli/diagnostics.blood` — resolve/pass middleware signatures to lowering
- `src/cli/templates.blood`, `src/cli/templates_tests.blood`, `src/cli/diagnostics_tests.blood` — regenerated `GENERATED_ROUTES`/`GENERATED_ROUTES_API` and lower_routes call sites
- `src/http/middleware_tests.blood`, `src/http/security_tests.blood` — new middleware/security suites
- `src/http/runtime_tests.blood` — pure pipeline order and handshake wrapper tests
- `src/http/extract_tests.blood`, `src/http/negotiation_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/scope_host_tests.blood` — `Crypto.Memory`/`Security.Default` provider updates for new Security needs
- `src/cli/parse_tests.blood`, `src/cli/routes_tests.blood` — middleware name/order and lowering chain assertions
- `docs/IMPLEMENTATION-NOTES.md` — middleware contract, continuation model, security baseline, statuses/precedence/limitations

## Decisions Made

- Blood 0.0.24 rejects calling a stored/field function pointer that returns an affine value while taking a view-containing `Request` (view-escape error). `Next` therefore wraps an out-parameter advance function pointer `fn(view Request, mut HttpOutcome) -> ()`; `Next` stays `Copy`, static and closure-free, and generated wrappers fill a local slot. `Next.step`/dynamic composition was replaced with generated per-route/per-index static continuations.
- Middleware modules carry their own `needs`/`fails`; lowering resolves `run` signatures (`resolve_middleware_sigs`) and emits catch arms per declared fails type using canonical/custom mapping, with `middleware_unexpected_outcome` as a sanitized 500 fallback. Missing/invalid modules fall back to a direct call and are reported by Plan 02-17 checks.
- `Sse`/`Upgrade` routes always emit a chain function using `run_handshake_middleware`; Reply routes with no middleware dispatch directly with no chain wrapper. Duplicate middleware names emit one wrapper per declaration in outer→inner order.
- Built-in pipeline order is fixed (`request_id → host_origin_proxy → security_headers → session_csrf → rate_limit → user_middleware → handler`); Exchange implements host/origin/proxy in `check_head`, security headers/request-ID in `on_send`, and wraps `Routes.dispatch` with `run_builtin_pipeline` default pass-through hooks; later plans fill session/CSRF and rate-limit slots.
- Host rejection uses `400 invalid_host`; unsafe-method Origin mismatch uses `403 invalid_origin`; missing Origin is allowed for the baseline; safe methods are exempt; dev/test allowlists derive from `base_url`/`bind`/`memory_host`; prod uses `base_url` + explicit `allowed_hosts`/`allowed_origins`.
- CORS is deny-by-default, filters wildcard/invalid `allowed_origins`, sets `allow_credentials` only alongside explicit origins, and delegates to `pkg/http` `cors_preflight`/`apply_cors`; security headers never overwrite existing response headers; HSTS only for https `base_url`; CSP nonce is generated per response via `kardio.Crypto.random_token(16)`.
- `pkg/http` 0.0.24 `Exchange.check_head` exposes no socket peer address, so Exchange passes `peer_ip = None` (all peers untrusted, `X-Forwarded-*` ignored, fail closed); pure `derive_client_info`/`client_info_for_request` helpers are tested and documented for Plan 02-10/13/19 wiring.
- `runtime_tests.blood` remains VM-pure; native middleware/security tests live in the new suites, providing `Crypto.Memory` and `Security.Default`/`Custom`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Adapted continuation design to Blood 0.0.24 stored-function-pointer view rules**
- **Found during:** Task 1 (compiling `kardio.Next` continuation helpers)
- **Issue:** Calling a function pointer stored in a struct/field with a view-containing `Request` argument and affine `HttpOutcome` return fails Blood 0.0.24 view-escape checks, and dynamic step vectors/functional `Next.step` were incompatible with the static no-capture contract.
- **Fix:** `Next` stores one advance pointer `fn(view Request, mut HttpOutcome) -> ()`; lowering emits explicit per-route/per-middleware-index continuation functions chaining via `Next.from_advance`; tests use explicit wrapper functions.
- **Files modified:** `src/http/middleware.blood`, `src/cli/lower.blood`, `src/cli/parse_tests.blood`, `src/cli/routes_tests.blood`, `src/http/middleware_tests.blood`, `src/http/runtime_tests.blood`
- **Verification:** `blood check`, `blood test --json src/http/middleware_tests.blood src/cli/parse_tests.blood src/cli/routes_tests.blood` (41 passed)
- **Committed in:** `97a668c` (with follow-up tests in `dec9b4a`)

**2. [Rule 3 - Blocking] Kept generated route templates and lowering call sites in sync**
- **Found during:** Task 1 (`templates_tests.blood` exact equality)
- **Issue:** Adding per-route continuation functions changed `lower_routes` output, breaking `GENERATED_ROUTES`/`GENERATED_ROUTES_API` exact matches and all `lower_routes(..., handlers)` call sites; middleware `fails` resolution required a new `middleware_sigs` argument and `gen.blood`/`diagnostics.blood` wiring.
- **Fix:** Regenerated both template constants, added `resolve_middleware_sigs`, updated `gen.blood`/`diagnostics.blood`, and appended the new argument in `templates_tests`, `diagnostics_tests`, `parse_tests`, and `routes_tests`.
- **Files modified:** `src/cli/templates.blood`, `src/cli/templates_tests.blood`, `src/cli/diagnostics_tests.blood`, `src/cli/gen.blood`, `src/cli/diagnostics.blood`, `src/cli/analysis.blood`, `src/cli/parse.blood`, `src/cli/lower.blood`, `src/cli/routes_tests.blood`, `src/cli/parse_tests.blood`
- **Verification:** `blood test --json src/cli/templates_tests.blood` (7 passed), full suite 336 passed
- **Committed in:** `97a668c`

**3. [Rule 3 - Blocking] Added Security/Crypto providers across existing HTTP suites**
- **Found during:** Task 2 (adding `Security` needs to `HttpExchange`/`HttpWorkerHandler`/`Http.Memory`/runtime)
- **Issue:** Every existing `Http.Memory`, `HttpWorkerHandler`, and `HttpExchange.Shard` test provider needed the new `Security` (and `Crypto` for `Security.Default`) services; Http.Memory also needed `Request.wire`/`rx_view`/`response_from_http` to use pkg/http CORS helpers.
- **Fix:** Updated provider lists to include `Crypto.Memory` + `Security.Default`; added request/response conversion helpers.
- **Files modified:** `src/http/request.blood`, `src/http/memory.blood`, `src/http/runtime.blood`, `src/http/exchange.blood`, `src/http/extract_tests.blood`, `src/http/negotiation_tests.blood`, `src/http/runtime_host_tests.blood`, `src/http/scope_host_tests.blood`
- **Verification:** `blood check`, full `blood test --json` 336 passed
- **Committed in:** `c28c67a`

**4. [Rule 3 - Verified constraint] Trusted-proxy peer address unavailable in pkg/http Exchange API**
- **Found during:** Task 2 (`Exchange.check_head` integration)
- **Issue:** `http.Exchange.check_head(meta, req)` exposes `RequestMeta`/`Request` but no socket peer address in locked pkg/http 0.0.24.
- **Fix:** Implemented pure CIDR/client-info derivation helpers and tested them; Exchange passes `peer_ip = None` (all peers untrusted / forwarded headers ignored) and documents the wiring seam for Plan 02-10/13/19.
- **Files modified:** `src/http/security.blood`, `src/http/security_tests.blood`, `docs/IMPLEMENTATION-NOTES.md`
- **Verification:** `security_tests.blood` trusted-proxy test asserts trusted/untrusted CIDR behavior, right-most untrusted hop, malformed fallbacks, and `peer_ip = None` fail-closed behavior
- **Committed in:** `c28c67a`

---

**Total deviations:** 4 auto-fixed/verified constraints (3 blocking, 1 verified API constraint)
**Impact on plan:** No scope creep; all acceptance criteria are satisfied, with the continuation handle shaped around Blood 0.0.24's stored-function-pointer rules and the pkg/http peer-address gap documented fail-closed.

## Issues Encountered

- Blood 0.0.24 `--engine vm` still refuses native crypto/http-memory cones; new native middleware/security suites live in `middleware_tests.blood`/`security_tests.blood`, while `runtime_tests.blood` stays VM-pure (verified: `blood test --engine vm --json src/http/runtime_tests.blood` = 8 passed).
- `blood lint --json` initially reported 70 findings from new code (mostly `needless_clone`, `clone_in_loop`, one `large_copy_struct`); removed unnecessary clones, dropped `Copy` from `PipelineHooks`, and restructured loop calls until lint count returned to 0.

## Threat Flags

None — changes stay within the plan threat model T-02-37..T-02-41/T-02-SC: fail-closed Host/Origin allowlists, deny-by-default exact CORS (no wildcard), per-response CSPRNG CSP nonces and strict security headers/HSTS, trusted-proxy CIDR gating (empty default), deterministic pipeline order with early `check_head` rejection before body/worker and handshake middleware before open, bounded CIDR/header parsing, and no new dependencies.

## Known Stubs

None in plan files. Pre-existing Plan 02-05/02-08 stubs for generated `Sse`/`Upgrade` dispatch (501 "planned") remain unchanged and are wrapped by the new handshake middleware chains; Plans 02-14/02-16 own replacing them. Exchange trusted-proxy peer-address wiring is intentionally fail-closed (`None`) until the pkg/http/runtime seam lands.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02-10 can consume `Request.wire`/`rx_view`, `SecuritySettings`/`client_info_for_request`/`peer_is_trusted_proxy`, and `Exchange.on_send` hooks for request ID/trace context; trusted inbound `X-Request-ID`/`traceparent` only from configured proxies.
- Plan 02-11 can slot CSRF/session checks into the fixed built-in order via `PipelineHooks`/`Exchange` without reordering security stages; Origin baseline is in place.
- Plan 02-13 can map `EffectiveConfig` into `Security.Custom(settings)` and provide `Crypto`/`Security` to `Http.run`; `SecuritySettings` fields cover csp/cookie_secure/csrf/allowlists/trusted proxies/base_url/bind/memory_host/tls/profile.
- Plans 02-14/16 can replace generated Sse/Upgrade 501 stubs with real `Outcome.Sse`/`Upgrade` continuations behind the existing `run_handshake_middleware` chain; security headers already apply to heads.
- Plan 02-18 can build `check --deploy` fail-closed policy on `cors_config_for` wildcard filtering, `SecuritySettings` defaults, and trusted-proxy CIDR parsing; Plan 02-19/20 generated apps need `Crypto` + `Security` providers for `Http.run` (templates constants already match new lowering).

## Verification Evidence

- `blood test --json src/http/middleware_tests.blood src/cli/parse_tests.blood src/cli/routes_tests.blood` -> `ok: true`, picked 41, passed 41, failed 0
- `blood test --json src/http/security_tests.blood src/http/middleware_tests.blood` -> `ok: true`, picked 15, passed 15, failed 0
- `blood test --json src/http/middleware_tests.blood src/http/security_tests.blood src/http/runtime_tests.blood` -> `ok: true`, picked 23, passed 23, failed 0
- `blood test --engine vm --json src/http/runtime_tests.blood` -> `ok: true`, picked 8, passed 8, failed 0
- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, picked 336, passed 336, failed 0, skipped 0, refused 0
- `blood lint --json` -> `count: 0`, errors 0, warnings 0, advice 0

## Self-Check: PASSED

- Key files exist: `src/http/middleware.blood`, `src/http/security.blood`, `src/http/middleware_tests.blood`, `src/http/security_tests.blood`, `src/http/exchange.blood`, `src/http/request.blood`, `src/cli/lower.blood`, `src/cli/parse.blood`, `src/cli/analysis.blood`, `docs/IMPLEMENTATION-NOTES.md`
- Task commits verified ancestors of HEAD: `97a668c`, `c28c67a`, `dec9b4a` (3 commits measured from ledger `8365912..dec9b4a`)
- Re-ran plan verification before writing SUMMARY: check ok, full suite 336 passed/0 failed/0 refused, lint count 0, VM runtime tests 8 passed
