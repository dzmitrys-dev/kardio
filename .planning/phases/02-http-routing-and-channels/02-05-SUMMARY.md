---
phase: 02-http-routing-and-channels
plan: 05
subsystem: http
tags: [http, routing, extraction, validation, lowering, dx-01, shareable-services, pkg-http, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 04
    provides: "DX-01 arrow route templates, generators and lowered route summaries"
provides:
  - "kardio HTTP core tracer: Routes shareable service, RouteSpec/RouteKind/RouteLimits/normalize_route_pattern, Request/Response/HttpOutcome/RequestMeta/BodyState wrappers, HttpExchange pkg/http layer, Http.Memory in-memory layer and TestResponse"
  - "Phase 2 public types (Json/Query/Headers/Cookies/Html plus NotFound/Unauthorized/Forbidden/Conflict/RateLimited) and shareable Db/Queue services"
  - "Typed extraction boundary (decode_json/extract_json mapping std.json.Bad, path scalar/enum extractors, Query/Headers/Cookies struct extraction, raw view [u8] opt-in, validation_problem 422 problem+json)"
  - "DX-01 lowering to kardio.Routes layer with deterministic route ids, normalized patterns, kinds, middleware order, RouteLimits and match-route-id extractor dispatch; analysis resolves ordered handler params"
affects: [02-07, 02-08, 02-09, 02-11, 02-13, 02-14, 02-15, 02-16, 02-17, 02-19, 02-20]

actuals:
  tokens: 33296
  tasks: 3
  commits: 3
  plan_head_before: 336b5b2ff2160ad9c393a4b08f36f37936f56012
  plan_head_after: 4e14400a17de1f0728f67e91e0ed75fa4d5cd277

tech-stack:
  added: []
  patterns:
    - "kardio-owned HTTP wrappers (Request/Response/HttpOutcome/RequestMeta/BodyState) keep pkg/http out of app-facing signatures; HttpExchange translates only at the boundary"
    - "shareable service Routes + per-reactor non-shareable HttpExchange layer + deterministic Http.Memory layer over http.call_exchange"
    - "pkg/http request allow/pattern/rx buffers are swapped into a local request around dispatch and restored so receive-buffer reuse survives zero-copy wrapper views"
    - "typed extraction returns ValidationError without trapping; std.json.Bad field/expected mapped to field-named errors; Query/Headers/Cookies scalar coercion via bounded std.json repair loop"
    - "lowering emits a monomorphic kardio.Routes layer with match route_id and extractor calls; no runtime route parser"

key-files:
  created:
    - src/http/routes.blood
    - src/http/request.blood
    - src/http/exchange.blood
    - src/http/memory.blood
    - src/http/extract.blood
    - src/http/runtime_tests.blood
    - src/http/extract_tests.blood
  modified:
    - src/types.blood
    - src/effects.blood
    - src/effects_tests.blood
    - src/cli/parse.blood
    - src/cli/analysis.blood
    - src/cli/lower.blood
    - src/cli/diagnostics.blood
    - src/cli/gen.blood
    - src/cli/templates.blood
    - src/cli/parse_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/map_tests.blood
    - src/cli/templates_tests.blood
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "kardio.Request holds a read-only view of pkg/http Request for one exchange call; HttpExchange swaps allow/pattern/rx out and restores them so pkg/http keeps its receive-buffer reuse"
  - "Generated RouteSpec ids are deterministic sequential 1..N in (path, method, handler) order; lower_routes keeps the GeneratedRoute/GeneratedLimits summary for existing introspection tests alongside the kardio.Routes layer"
  - "Handler return mapping: Created<T> -> 201 JSON, Html -> 200 HTML, () -> 204, str -> 200 text/plain, other typed data -> 200 JSON; declared handler fails catch to a sanitized 500 problem until Plan 02-08 status mapping lands"
  - "Query/Headers/Cookies decode @derive(std.Json) structs from string pairs by coercing scalar fields guided by std.json.Bad; duplicates are last-wins and unknown fields are ignored unless the target uses @std.Json(deny_unknown_fields)"
  - "Headers normalize ASCII case-insensitively to snake_case (X-Request-Id -> x_request_id); pkg/http rejects malformed percent escapes in targets with 400 before extraction"
  - "Route kind mapping: HTTP verbs Reply, channel Upgrade (GET), stream Sse (GET); invalid patterns are omitted at lowering (rejected by check diagnostics first)"
  - "PKG_BLOOD temporarily lists app/generated/routes.blood as unloaded until generated apps gain the kardio dependency in Plans 02-19/02-20"

patterns-established:
  - "Validation boundary: never call refined .check(); decode via std.json.decode_bytes and map std.json.Bad to ValidationError without echoing raw bodies"
  - "Borrowed views stay within the handler call; raw view [u8] body/path/query is explicit opt-in and handlers clone to retain"
  - "Generated dispatch pattern is compile-tested with a test layer (extract + Created/unit/Html mapping) until Plan 02-20 compiles full generated apps"

requirements-completed: [HTTP-01, HTTP-03, HTTP-04, HTTP-08]

coverage:
  - id: D1
    description: "Phase 2 HTTP core tracer: POST /users runs through kardio.Routes -> HttpExchange -> pkg/http -> Http.Memory with no sockets, Created<T> maps to 201 JSON, 404/405 follow pkg/http router semantics"
    requirement: "HTTP-01"
    verification:
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime memory post users returns 201 created json"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime memory wrong method returns 405 with allow"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime memory unknown path returns 404"
        status: pass
      - kind: other
        ref: "blood test --json src/http/runtime_tests.blood src/actions_tests.blood src/effects_tests.blood -> 13 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D2
    description: "kardio.Db and kardio.Queue are shareable service contracts whose Memory/Inline layers hold thread-safe Mutex state and work across concurrent tasks"
    requirement: "HTTP-08"
    verification:
      - kind: unit
        ref: "src/effects_tests.blood#db and queue layers are shareable across concurrent tasks"
        status: pass
      - kind: unit
        ref: "src/actions_tests.blood#create_user inserts and enqueues"
        status: pass
      - kind: unit
        ref: "src/actions_tests.blood#create_user rejects an invalid email before side effects"
        status: pass
    human_judgment: false
  - id: D3
    description: "Typed extraction boundary: refined JSON bodies, path scalar/enum params, Query/Headers/Cookies structs, raw view [u8] opt-in; failures return ValidationError and 422 problem+json naming the field without echoing secrets/raw bodies"
    requirement: "HTTP-04"
    verification:
      - kind: unit
        ref: "src/http/extract_tests.blood#extract json refined field invalid returns 422 problem naming email without echo"
        status: pass
      - kind: unit
        ref: "src/http/extract_tests.blood#extract path param failures return validation errors"
        status: pass
      - kind: unit
        ref: "src/http/extract_tests.blood#extract query typed fields coercion and errors"
        status: pass
      - kind: unit
        ref: "src/http/extract_tests.blood#extract headers case insensitive typed fields and errors"
        status: pass
      - kind: unit
        ref: "src/http/extract_tests.blood#extract cookies typed fields unquoting and errors"
        status: pass
      - kind: unit
        ref: "src/http/extract_tests.blood#extract raw body view receives exact bytes without escaping"
        status: pass
      - kind: other
        ref: "blood test --json src/http/extract_tests.blood src/http/runtime_tests.blood -> 19 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D4
    description: "DX-01 lowering emits a compile-time kardio.Routes layer with normalized pkg/http patterns, deterministic ids, kinds, middleware order, RouteLimits and match-route-id extractor dispatch; handler params come from analysis of handler files"
    requirement: "HTTP-03"
    verification:
      - kind: unit
        ref: "src/cli/parse_tests.blood#lower_routes emits kardio Routes layer with normalized patterns and typed dispatch"
        status: pass
      - kind: unit
        ref: "src/cli/routes_tests.blood#handler params resolve in order and lower into typed dispatch"
        status: pass
      - kind: unit
        ref: "src/cli/map_tests.blood#handler params preserve order names types and wrapper classification"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#generated route templates match lower_routes output for fresh apps"
        status: pass
      - kind: unit
        ref: "src/http/extract_tests.blood#generated dispatch pattern compiles and maps created unit and html"
        status: pass
    human_judgment: false
  - id: D5
    description: "Full repository acceptance gate on Blood 0.0.24: blood check, blood test and blood lint are green with zero lint findings"
    requirement: "HTTP-03"
    verification:
      - kind: other
        ref: "blood check -> ok: check; blood test --json -> 269 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0"
        status: pass
    human_judgment: false

duration: 22min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 05: HTTP Core Tracer, Typed Extraction and Route Lowering Summary

**kardio-owned HTTP core tracer over pkg/http with shareable Routes, in-memory Http.Memory, trap-free typed extraction/validation boundary and compile-time DX-01 route lowering**

## Performance

- **Duration:** 22 min
- **Started:** 2026-12-27T06:48:10Z
- **Completed:** 2026-12-27T07:10:35Z
- **Tasks:** 3
- **Files modified:** 21 (7 created, 14 modified across task commits)

## Accomplishments

- `src/types.blood` adds `Json<T>`, `Query<T>`, `Headers<T>`, `Cookies<T>`, `Html` and canonical wire-safe domain errors (`NotFound`, `Unauthorized`, `Forbidden`, `Conflict`, `RateLimited`); `src/effects.blood` makes `Db`/`Queue` `shareable service` contracts with thread-safe `Mutex` state, and concurrent-task tests prove the shareable contract.
- `src/http/{routes,request,exchange,memory}.blood` implement the HTTP spine: shareable `Routes` (`route_specs()`/`dispatch(route_id, req, body)`), `RouteSpec`/`RouteKind`/`RouteLimits`/`RouteTable`, `normalize_route_pattern`, `Request`/`Response`/`HttpOutcome`/`RequestMeta`/`BodyState` wrappers, `HttpExchange` as a non-shareable `http.Exchange` layer translating `pkg/http`, and deterministic `Http.Memory` (`provide { Routes, Http.Memory }`, `Http.call(method, path, headers, body)`) running the same pipeline through `http.call_exchange` with no sockets/ports.
- `src/http/extract.blood` implements the extraction boundary: `decode_json`/`extract_json` map `std.json.Bad` (including refined field violations) to `ValidationError { field, message: "invalid value for <field>: expected <expected>" }`; path extractors for `str`/`u64`/`i64`/`f64`/`bool`/`PathEnum` with overflow-safe parsing; `Query<T>`/`Headers<T>`/`Cookies<T>` typed-struct extraction with case-insensitive snake_case header normalization, cookie unquoting, last-wins duplicates and unknown-field rules; raw `view [u8]` body/path/query opt-in; `validation_problem` renders 422 `application/problem+json` with `validation_error` code and field.
- `src/cli/lower.blood`/`analysis.blood`/`templates.blood` lower DX-01 declarations into `app/generated/routes.blood`: the `GeneratedRoute`/`GeneratedLimits` summary plus `pub layer Routes: kardio.Routes` with deterministic route ids, normalized `{param}`/`*catch-all` patterns, Reply/Sse/Upgrade kinds, declaration-order middleware, `RouteLimits` overrides and `match route_id` dispatch extracting handler parameters and calling `app.actions.<handler>` once with return mapping (`Created<T>` 201 JSON, `Html` 200 HTML, `()` 204, `str` 200 text, typed 200 JSON). `HandlerSig` now carries ordered `params`; `resolve_action_handlers` resolves contracts from handler files once, never from `routes.blood`.
- Generated route templates match `lower_routes` byte-for-byte for fresh fullstack/API apps, generated app checks remain green (generated routes are temporarily unloaded in stdlib-only apps until kardio dependency lands in Plans 02-19/02-20), and `docs/IMPLEMENTATION-NOTES.md` records extraction and lowering rules.

## Task Commits

Each task was committed atomically:

1. **Task 1: End-to-end POST /users through kardio.Routes, HttpExchange and Http.Memory (tracer)** - `0967d93` (feat)
2. **Task 2: Typed extractors for path params, Json<T>, Query/Headers/Cookies, raw views and validation boundary** - `e19066a` (feat)
3. **Task 3: Lower DX-01 route declarations to a kardio.Routes dispatch layer with extractors and pattern normalization** - `4e14400` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/types.blood` — Phase 2 public wrapper types and canonical domain error structs
- `src/effects.blood` — `Db`/`Queue` converted to `shareable service` contracts
- `src/effects_tests.blood` — concurrent shareability test for `Db.Memory`/`Queue.Inline`
- `src/http/routes.blood` — `RouteKind`, `RouteLimits`, `RouteSpec`, `RouteTable`, `Routes` shareable service, `normalize_route_pattern`
- `src/http/request.blood` — `Request`, `Response`, `ProblemBody`, `HttpOutcome`, `RequestMeta`, `BodyState`, conversion helpers, raw header/cookie iteration
- `src/http/exchange.blood` — `HttpExchange` `http.Exchange` layer with route registration and matched/unmatched handling
- `src/http/memory.blood` — `Http` service, `Http.Memory` layer, `TestResponse` helpers
- `src/http/extract.blood` — typed JSON/path/query/header/cookie extractors, raw view accessors, `validation_problem`
- `src/http/runtime_tests.blood` — end-to-end in-memory route tests
- `src/http/extract_tests.blood` — extraction boundary, validation-problem and generated-dispatch-pattern compile tests
- `src/cli/parse.blood` — `HandlerSig.params` populated from handler parameter parser
- `src/cli/analysis.blood` — `resolve_action_handlers` and param/return wrapper classification helpers
- `src/cli/lower.blood` — `lower_routes` rewritten to emit `kardio.Routes` layer + route spec/dispatch + summary
- `src/cli/diagnostics.blood` — lowering refresh resolves handler metadata
- `src/cli/gen.blood` — route lowering receives resolved handler metadata (synthesized for newly planned resource actions)
- `src/cli/templates.blood` — updated `GENERATED_ROUTES`/`GENERATED_ROUTES_API` and temporary `unloaded` entry
- `src/cli/parse_tests.blood` — lowering tests for layer, patterns, kinds, limits, extractors, return wrappers and invalid patterns
- `src/cli/routes_tests.blood` — analysis handler-param resolution and lowering dispatch test
- `src/cli/map_tests.blood` — handler-param parsing and classification tests
- `src/cli/templates_tests.blood` — generated route template assertions and exact `lower_routes` drift test
- `docs/IMPLEMENTATION-NOTES.md` — extraction boundary and lowering rules documented

## Decisions Made

- `kardio.Request` holds a read-only view of `pkg/http`'s `Request`; `HttpExchange` moves `allow`/`pattern`/`rx` into a local request around dispatch and restores them afterwards so `pkg/http` keeps its receive-buffer reuse without copying request bytes.
- Handler return mapping documented in IMPLEMENTATION-NOTES: `Created<T>` 201 JSON, `Html` 200 HTML, `()` 204, `str` 200 text/plain, other typed data 200 JSON, `Response`/`HttpOutcome` pass through.
- `Query`/`Headers`/`Cookies` decode `@derive(std.Json)` structs from string pairs using bounded scalar coercion guided by `std.json.Bad`; duplicates last-wins; unknown keys ignored unless `@std.Json(deny_unknown_fields)`; headers normalized lowercase with `-` -> `_`.
- Temporary `app/generated/routes.blood` `unloaded` entry in `PKG_BLOOD` keeps stdlib-only generated apps check-clean until Plans 02-19/02-20 add the kardio dependency.
- `lower_routes` keeps the deterministic `GeneratedRoute`/`GeneratedLimits` summary alongside the `kardio.Routes` layer to preserve introspection/test contracts.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Generated routes unloaded in stdlib-only apps until kardio dependency lands**
- **Found during:** Task 3 (lowering emits `kardio.Routes`)
- **Issue:** Generated apps are still stdlib-only in this plan; emitting `kardio.Routes` in `app/generated/routes.blood` made generated-app `blood check`/`blood test`/`blood lint` fail with unresolved `kardio.*` names.
- **Fix:** Added `app/generated/routes.blood` to `PKG_BLOOD`'s `unloaded` list; generated content still contains the full `kardio.Routes` layer and Plan 02-19 overwrites `PKG_BLOOD` with the kardio dependency and its original unloaded list, then Plan 02-20 compiles full generated apps as planned.
- **Files modified:** `src/cli/templates.blood`
- **Verification:** full `blood check && blood test --json && blood lint --json` -> 269 passed, 0 failed, lint 0; `new_tests` generated fullstack/API check/test/lint tests pass.
- **Committed in:** `4e14400` (Task 3)

**2. [Rule 2 - Missing Critical] Request buffer swap and raw header/cookie iteration**
- **Found during:** Task 2 (generic Headers<T>/Cookies<T> extraction)
- **Issue:** `pkg/http` 0.0.24 exposes `Request.header(name)`/`Request.param` but no header-iteration or whole-buffer view; generic typed header/cookie extraction needs all pairs while preserving zero-copy body/path views and receive-buffer reuse.
- **Fix:** `HttpExchange.handle` swaps `allow`/`pattern`/`rx` into a local request around dispatch and restores them; `Request.headers()`/`Request.cookies()` parse raw header blocks and cookies from the owned buffer; path/query/body view accessors stay borrowed.
- **Files modified:** `src/http/exchange.blood`, `src/http/request.blood`
- **Verification:** `src/http/extract_tests.blood` query/headers/cookies tests and full suite pass; `Http.Memory` continues to reuse buffers.
- **Committed in:** `e19066a` (Task 2)

**3. [Rule 2 - Missing Critical] Bounded scalar coercion for typed Query/Headers/Cookies structs**
- **Found during:** Task 2 (typed Query/Headers/Cookies extraction)
- **Issue:** Blood 0.0.24 has no runtime reflection to map string pairs onto `@derive(std.Json)` scalar fields, and `pkg/http`'s `@derive(http.Query)` is an app-invisible http dependency.
- **Fix:** `decode_pairs` builds a JSON object from deduplicated pairs and uses `std.json.Bad` field/expected diagnostics in a bounded repair loop to coerce integer/float/bool fields with validated parsers; failures map to field-named `ValidationError`; `ProblemBody` gained an optional `field` field rendered in 422 problems.
- **Files modified:** `src/http/extract.blood`, `src/http/request.blood`
- **Verification:** `src/http/extract_tests.blood` valid/missing/invalid/overflow/bool/unknown-field and no-echo tests pass; full suite green.
- **Committed in:** `e19066a` (Task 2)

---

**Total deviations:** 3 auto-fixed (1 blocking, 2 missing critical)
**Impact on plan:** All deviations were required to keep generated apps green during the staged kardio dependency rollout and to implement the required typed extraction boundary within Blood 0.0.24's no-reflection limits. No scope creep; later plans explicitly replace the temporary seams.

## Issues Encountered

- Plan shorthand `BodyState` corresponds to `pkg/http` 0.0.24 `CompletedBody`; `kardio.BodyState` mirrors it and conversion is centralized in `src/http/request.blood`.
- Unmatched 404/405 requests are routed through `HttpExchange.handle` via `RequestMeta.match_status` (pkg/http does not inject an unmatched response before `handle`); `handle` returns `http.Response.wrong_method(allow)` / `http.Response.status(404)` directly.
- Unrelated pre-existing/concurrent working-tree changes outside this plan's files were left unstaged; task commits staged only plan files.
- `blood lint` initially reported clone/silent-catch findings on new code; redundant clones were removed and the compile-pattern test names `ValidationError` so lint reports 0 findings.

## Threat Flags

None — changes stay within the plan threat model T-02-17..T-02-21: extraction never echoes raw body/secrets and maps failures to field-only errors; route ids/patterns are generated at lowering with match-route-id dispatch and no runtime parser; borrowed views stay within handler calls; parsing is bounded and overflow-safe; shareable layers use Mutex state with no host `Env`/`Process` needs.

## Known Stubs

- `src/cli/lower.blood` (`lower_arm`): generated `Upgrade` (channel) dispatch arms return a 501 problem response as the planned seam until Plan 02-16 wires the WebSocket handshake/dispatch adapter.
- `src/cli/lower.blood` (`lower_mapping_expr`): `kardio.Sse` return mapping emits a 501 problem seam until Plan 02-14 adds SSE descriptors/outcome lowering.
- `src/cli/lower.blood` (`lower_arm_with_sig`): declared handler `fails` are caught with a sanitized 500 problem response for now; Plan 02-08 replaces this with the canonical status/problem mapping and per-type catch arms.
- `src/cli/lower.blood` (`lower_arm`): missing handler metadata falls back to a 501 problem; `kardio check` rejects missing/unresolved handlers in real apps.
- `src/http/request.blood`: `HttpOutcome` currently has `Reply` and `Abort` only; Plans 02-14/16 add `Sse`/`Upgrade` variants and `outcome_to_http` mappings.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02-07 can register route specs through `HttpExchange.routes` and run workers over `kardio.Routes`; `HttpExchange` is per-reactor non-shareable and `Routes` is shareable.
- Plan 02-08 can replace the sanitized 500 catch in lowering with canonical `fails` → status/problem mapping using `kardio.Response.problem`/`ProblemBody` and `validation_problem`.
- Plans 02-09/02-11/02-13 can extend `Request` (session/upload), `Http.Memory` (cookie jar/session state), and extraction helpers; Plan 02-13 maps `RouteLimits` to `http.RoutePolicy` using the emitted `RouteSpec.limits`.
- Plans 02-14/02-16 add `HttpOutcome.Sse`/`Upgrade` variants and replace the generated 501 stubs; Plan 02-19/02-20 add the kardio dependency to `PKG_BLOOD` and remove `app/generated/routes.blood` from `unloaded` so generated apps compile the emitted `kardio.Routes` layer.
- Plan 02-05 `Http.Memory.call` is invoked in tests as `provide { Routes, Http.Memory } { Http.call(method, path, headers, body) }` (the memory layer implements the `Http` service op).

## Verification Evidence

- `blood check` -> `ok: check`
- `blood test --json src/http/runtime_tests.blood src/actions_tests.blood src/effects_tests.blood` -> `ok: true`, picked 13, passed 13, failed 0
- `blood check && blood lint --json` after Task 1 tracer gate -> check ok, lint count 0
- `blood test --json src/http/extract_tests.blood src/http/runtime_tests.blood` -> `ok: true`, picked 19, passed 19, failed 0
- `blood test --json src/cli/parse_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood src/cli/templates_tests.blood` -> `ok: true`, picked 45, passed 45, failed 0
- Final full gate: `blood check` ok; `blood test --json` -> `ok: true`, picked 269, passed 269, failed 0, skipped 0, refused 0; `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Self-Check: PASSED

- Key files exist: `src/http/routes.blood`, `src/http/request.blood`, `src/http/exchange.blood`, `src/http/memory.blood`, `src/http/extract.blood`, `src/http/runtime_tests.blood`, `src/http/extract_tests.blood`, `docs/IMPLEMENTATION-NOTES.md`
- Task commits verified ancestors of HEAD: `0967d93`, `e19066a`, `4e14400` (3 commits measured from ledger `336b5b2..4e14400`)
- Re-ran acceptance/verification after writing SUMMARY: `blood check` ok, `blood test --json` 269 passed/0 failed/0 refused, `blood lint --json` count 0
