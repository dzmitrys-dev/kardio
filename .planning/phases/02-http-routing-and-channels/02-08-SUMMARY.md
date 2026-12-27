---
phase: 02-http-routing-and-channels
plan: 08
subsystem: http
tags: [http, fails-mapping, rfc9457, problem-json, content-negotiation, accept, html-errors, group-mappings, lowering, dx-01, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 05
    provides: "kardio HTTP core (Routes/Request/Response/HttpOutcome, ProblemBody, HttpExchange, Http.Memory) and DX-01 lowering"
  - phase: 02-http-routing-and-channels
    plan: 03
    provides: "DX-01 group/middleware parser, limits blocks, validation order and lowering limits"
provides:
  - "Canonical fails table (ValidationError 422, NotFound 404, Unauthorized 401, Forbidden 403, Conflict 409, RateLimited 429, InternalError/unknown 500), ErrorMapping/FailsMapping and stable snake_case custom codes"
  - "RFC 9457 ProblemBody flattened over http.ProblemDetails via http.Response.problem_json and ProblemPolicy-aligned dev/prod/test sanitization (no secrets/cookies/stack/location in prod/test)"
  - "Escaped HTML error page renderer and bounded pure Accept parser with deterministic JSON/HTML/Markdown selection, Vary: Accept helpers and 406 problem+json"
  - "Group-level errors { Type => status } mapping blocks parsed alongside limits blocks, validated at check time, resolved outer-to-inner and lowered into per-fails-type catch arms"
  - "kardio::fails::unmapped and kardio::parse::invalid_declaration diagnostics for unmapped/invalid fails mappings with .Fails contracts"
affects: [02-09, 02-11, 02-13, 02-14, 02-16, 02-19, 02-20]

actuals:
  tokens: 38293
  tasks: 3
  commits: 3
  plan_head_before: 24570635de7eabb49a6707b9b7aa8ebd793e7595
  plan_head_after: 0223c145b847d828d6e396149b7ea5e0de15620c

tech-stack:
  added: []
  patterns:
    - "ProblemBody flattens http.ProblemDetails and serializes through http.Response.problem_json; ProblemPolicy.exposes_details gates dev-only fields"
    - "ProblemProfile.Dev/Test/Prod with Test behaving production-like; unknown names fail closed to Prod; Dev text redacts cookie/secret/token markers and control characters"
    - "Bounded pure Accept parser (4096 bytes, 32 ranges, q fixed-point thousandths) with per-kind most-specific match, q/specificity/server-preference selection and default-kind override for wildcard-only headers"
    - "errors { Type => status } blocks share the limits scope/line-span model: stored separately from route entries, resolved outer→inner with inner overrides by type"
    - "Generated catch arms bind canonical error fields, call kardio.problem_response_for_mapping with resolved status/code, default sanitized 500 fallback and preserve single-source handler calls"

key-files:
  created:
    - src/http/negotiation.blood
    - src/http/negotiation_tests.blood
    - src/http/problem_tests.blood
  modified:
    - src/http/request.blood
    - src/http/extract.blood
    - src/cli/errors.blood
    - src/cli/parse.blood
    - src/cli/lower.blood
    - src/cli/analysis.blood
    - src/cli/checks.blood
    - src/cli/diagnostics.blood
    - src/cli/gen.blood
    - src/cli/parse_tests.blood
    - src/cli/check_tests.blood
    - src/cli/diagnostics_tests.blood

key-decisions:
  - "Canonical fails mapping matches the final type-name segment so kardio.ValidationError, bare ValidationError and app.actions.ValidationError resolve identically; canonical_code stays an explicit stable table"
  - "ProblemBody now carries @std.Json(flatten: true) problem: http.ProblemDetails plus code/request_id/field/errors/hint/error_type/location; RFC 9457 standard members come from pkg/http"
  - "Prod and Test profiles omit problem detail, error_type, location and hint while keeping title, stable code, field and request_id; Dev includes sanitized diagnostics and never leaks cookie/secret text"
  - "Accept q-values are parsed into integer thousandths to avoid float ambiguity; invalid q becomes 0 and malformed ranges are skipped without panic"
  - "Selection gives the most specific matching range per representation, then ranks by higher q, higher specificity and server preference JSON > HTML > Markdown; wildcard-only headers keep the route-kind default (typed→JSON, Html→HTML, fullstack error→HTML)"
  - "Group error maps use the `errors { Type => status }` block grammar (root/group/middleware scope) with statuses restricted to 400..599; inner groups and later entries override outer mappings; route entries keep only method/kind/path/handler (+ middleware)"
  - "Lowering resolves each route's FailsMapping from group error maps and emits a catch arm per declared fails type; generated dispatch uses default_problem_profile() (Test, production-like) until runtime wiring threads configured profiles through dispatch"
  - "Unmapped fails validation covers HTTP route and stream handlers; channel lifecycle fails remain in the WebSocket close-code domain (Plan 02-16)"

patterns-established:
  - "Problem builders: canonical/group lookup -> sanitized title/detail/extensions -> http.Response.problem_json conversion; Vary: Accept helper appends without duplicates"
  - "Check diagnostics for fails: .Fails contract with expected/found declared fails and missing unmapped types; invalid mapping entries emit kardio::parse::invalid_declaration"
  - "Lowering refresh skips generated routes while error mapping or limits issues exist, mirroring Plan 02-03 legacy/limits behavior"

requirements-completed: [HTTP-11]

coverage:
  - id: D1
    description: "Canonical fails table, RFC 9457 problem+json bodies, ValidationError field and RateLimited Retry-After, dev/prod/test sanitization and escaped HTML error page"
    requirement: "HTTP-11"
    verification:
      - kind: unit
        ref: "src/http/problem_tests.blood#canonical fails table maps named types and unknown internal to 500"
        status: pass
      - kind: unit
        ref: "src/http/problem_tests.blood#problem JSON is RFC 9457 problem+json with stable code extension"
        status: pass
      - kind: unit
        ref: "src/http/problem_tests.blood#rate limited mapping adds retry-after header"
        status: pass
      - kind: unit
        ref: "src/http/problem_tests.blood#dev exposes diagnostics while prod and test redact detail deterministically"
        status: pass
      - kind: unit
        ref: "src/http/problem_tests.blood#html error page escapes dynamic text and omits internals"
        status: pass
      - kind: unit
        ref: "src/http/problem_tests.blood#checks reject unmapped fails with fails contract"
        status: pass
    human_judgment: false
  - id: D2
    description: "Bounded Accept negotiation with q-values, wildcards, route-kind defaults, JSON/HTML/Markdown renderers, 406 problem+json and Vary: Accept including Http.Memory integration"
    requirement: "HTTP-11"
    verification:
      - kind: unit
        ref: "src/http/negotiation_tests.blood#accept parser handles ranges q values wildcards and malformed input"
        status: pass
      - kind: unit
        ref: "src/http/negotiation_tests.blood#accept negotiation selects defaults and tie-breaks deterministically"
        status: pass
      - kind: unit
        ref: "src/http/negotiation_tests.blood#markdown and typed html renderers are deterministic and escaped"
        status: pass
      - kind: unit
        ref: "src/http/negotiation_tests.blood#negotiated helpers set vary content types and 406"
        status: pass
      - kind: unit
        ref: "src/http/negotiation_tests.blood#negotiated errors render html only on fullstack routes"
        status: pass
      - kind: integration
        ref: "src/http/negotiation_tests.blood#http memory negotiates accept runs 406 and errors by profile"
        status: pass
    human_judgment: false
  - id: D3
    description: "Group-level errors mapping blocks with nesting/override, invalid mapping diagnostics, check mapping validation and deterministic catch-arm lowering preserving limits and single-source signatures"
    requirement: "HTTP-11"
    verification:
      - kind: unit
        ref: "src/cli/parse_tests.blood#group error mapping blocks accumulate override and preserve route entries"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#error mapping blocks coexist with limits blocks in declaration order"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#invalid error mappings fail strict parse and stay as issues when lenient"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#group mapped handler fails pass and unmapped fails emit stable diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#invalid error mappings and limits emit diagnostics"
        status: pass
      - kind: unit
        ref: "src/cli/diagnostics_tests.blood#lowering emits fails catch arms with resolved limits deterministically"
        status: pass
      - kind: unit
        ref: "src/http/problem_tests.blood#custom mapping overrides canonical status in problem_for_fail"
        status: pass
    human_judgment: false
  - id: D4
    description: "Full repository gate on Blood 0.0.24: blood check, full blood test suite and blood lint are green with zero lint findings"
    requirement: "HTTP-11"
    verification:
      - kind: other
        ref: "blood check -> ok: check; blood test --json -> 315 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0"
        status: pass
    human_judgment: false

duration: 15min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 08: Fails Mapping, Problem Responses and Content Negotiation Summary

**Deterministic fails-to-http status mapping with RFC 9457 problem+json sanitized per profile, Accept negotiation for JSON/HTML/Markdown with 406+Vary, and group-level `errors` blocks lowered to sanitized catch arms**

## Performance

- **Duration:** 15 min
- **Started:** 2026-12-27T08:16:29Z
- **Completed:** 2026-12-27T08:31:35Z
- **Tasks:** 3 completed
- **Files modified:** 21 (3 created, 18 modified across task commits)

## Accomplishments

- `src/http/negotiation.blood` implements the canonical fails table (ValidationError→422, NotFound→404, Unauthorized→401, Forbidden→403, Conflict→409, RateLimited→429, InternalError/unknown→500), `ErrorMapping`/`FailsMapping` with inner-overrides-outer merge semantics and stable snake_case custom codes, and `ProblemProfile` (`Dev`/`Test`/`Prod`). `ProblemBody` in `src/http/request.blood` flattens `http.ProblemDetails` and serializes through `http.Response.problem_json`; `http.ProblemPolicy` gates dev-only detail, error type, location and hint. Prod/test responses expose only safe title, stable code, optional field and request ID; dev sanitizes control characters and redacts cookie/secret/token markers.
- HTML error pages (`render_error_html`) escape `&<>\"'` and control characters and never emit internals; `validation_problem` now represents 422 errors through the same problem pipeline.
- Content negotiation is a bounded pure parser (`ACCEPT_MAX_BYTES=4096`, `ACCEPT_MAX_RANGES=32`, q in thousandths) covering media ranges, q-values (invalid → 0), quoted q, `type/*` and `*/*`, ignoring unsupported params and safely skipping malformed ranges. Selection follows per-kind most-specific matching, then higher q, higher specificity and server preference JSON > HTML > Markdown, with route-kind defaults (typed→JSON, `Html`→HTML, fullstack errors→HTML). Renderers cover typed JSON, deterministic structured Markdown and escaped HTML; `negotiated_typed`, `negotiated_html` and `negotiated_error` always add `Vary: Accept` (no duplicates) and return fixed 406 `problem+json` with `Vary: Accept` for unsupported Accept headers.
- `src/cli/parse.blood` parses root/group/middleware `errors { <Type> => <status> }` blocks alongside `limits { ... }` blocks with strict and lenient issue collection, status constrained to 400..599; route entries stay DX-01 pure (no new fields). `resolve_error_mappings` accumulates outer→inner with inner overrides; analysis carries resolved mappings; `own_checks` validates every HTTP route/stream handler fails type against canonical or group mapping (`kardio::fails::unmapped`, `.Fails` contract) and invalid mapping entries emit `kardio::parse::invalid_declaration` while `kardio::route::invalid_limits` continues to fire.
- `src/cli/lower.blood` emits deterministic catch arms for every declared fails type using the canonical or accumulated group mapping with status/code and sanitized problem helper, plus a default sanitized 500 fallback; generated limits (`RouteSpec.limits`) and single-source handler calls are preserved. `diagnostics.blood` skips lowering while mapping issues exist and passes error maps through refresh.

## Task Commits

Each task was committed atomically:

1. **Task 1: Canonical fails table, RFC 9457 problem+json bodies, and dev/prod/test sanitization (tracer)** - `bbee461` (feat)
2. **Task 2: Accept negotiation (JSON/HTML/Markdown), route-kind defaults, 406 + Vary: Accept** - `44d71f6` (feat)
3. **Task 3: Group-level error mapping blocks, catch-arm lowering, and mapping validation** - `0223c14` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/negotiation.blood` — canonical fails table, FailsMapping/ErrorMapping, ProblemProfile sanitizer, problem builders, HTML/Markdown/typed renderers, Accept parser/selection, negotiated response helpers, 406+Vary
- `src/http/request.blood` — flattened `ProblemBody`/`FieldError`, `Response.problem` through pkg/http, `with_status`/`with_vary`/`markdown` helpers
- `src/http/extract.blood` — `validation_problem` delegates to the shared problem pipeline
- `src/http/problem_tests.blood` — mapping, problem+json, Retry-After, sanitization, HTML escaping, custom override and unmapped-fails check tests
- `src/http/negotiation_tests.blood` — Accept parsing/selection, renderers, Vary/406 and `Http.Memory` negotiation integration tests
- `src/cli/errors.blood` — `CODE_FAILS_UNMAPPED`
- `src/cli/parse.blood` — `ErrorMapBlock`/`ErrorMappingDecl`, `errors` block scanning with limits coexistence, strict/lenient validation, `resolve_error_mappings`
- `src/cli/analysis.blood` — `error_mappings` on route/channel/stream metadata
- `src/cli/checks.blood` — group-mapped fails validation, invalid mapping and unmapped-fails diagnostics
- `src/cli/lower.blood` — resolved `error_maps` parameter, per-fails-type catch arms, sanitized fallback, line-aware mappings
- `src/cli/diagnostics.blood` — mapping-aware lowering refresh and invalid-mapping skip
- `src/cli/gen.blood` — passes parsed error maps to lowering
- `src/cli/parse_tests.blood`, `src/cli/check_tests.blood`, `src/cli/diagnostics_tests.blood` — group mapping, validation, diagnostics and catch-arm tests
- `src/cli/map_tests.blood`, `src/cli/routes_tests.blood`, `src/cli/sync_tests.blood`, `src/cli/templates_tests.blood` — metadata/call-site updates
- `src/http/extract_tests.blood`, `src/http/runtime_host_tests.blood` — flattened `ProblemBody` access updates

## Decisions Made

- Canonical mapping matches the final type-name segment; custom mappings compare normalized `kardio.`-stripped names and derive stable codes from the type's final segment in snake_case.
- Error mapping statuses are constrained to 400..599 in parser, `FailsMapping`, and resolver, so no error can ever map to a success status; unknown/internal failures resolve to sanitized 500 `internal_error`.
- `ProblemBody` stays the single problem envelope type, flattened over `http.ProblemDetails`, with `code`, optional `request_id`/`field`/`errors` and dev-only `hint`/`error_type`/`location`.
- Accept negotiation uses integer thousandths for q and documents server preference JSON > HTML > Markdown; wildcard-only Accept keeps the route-kind default representation; unsupported or malformed Accept returns 406 `problem+json` with `Vary: Accept` and never echoes the header.
- Group error mapping grammar is `errors { <Type> => <status> }` at root/group/middleware scope, sharing the limits scope/line-span model so mapping blocks never add fields to route entries.
- Generated catch arms use `default_problem_profile()` (Test, production-like) as the compilable default until runtime settings/exchange thread the selected profile through dispatch.
- Unmapped-fails validation applies to HTTP route and stream handlers; channel lifecycle fails remain mapped to WebSocket close codes in Plan 02-16.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Updated ProblemBody consumers and canonical check-test fixtures**
- **Found during:** Task 1 (flattening `ProblemBody` and adding unmapped-fails check)
- **Issue:** Flattening `ProblemBody` over `http.ProblemDetails` required updating field access in `extract_tests.blood`/`runtime_host_tests.blood` and `validation_problem`; the new unmapped-fails check also rejected the custom `ExtraError`/`BoomError` route handler fixtures in `check_tests.blood`.
- **Fix:** Routed `validation_problem` through the shared builder, updated problem assertions to `.problem.status/.problem.detail`, and renamed those fixtures to the canonical `ValidationError` type so the existing Blood diagnostic round-trip tests stay valid.
- **Files modified:** `src/http/extract.blood`, `src/http/extract_tests.blood`, `src/http/runtime_host_tests.blood`, `src/cli/check_tests.blood`
- **Verification:** `blood check`, `blood lint --json` (0 findings), full `blood test --json` (302 passed at Task 1)
- **Committed in:** `bbee461`

**2. [Rule 3 - Blocking] Propagated lower_routes signature and analysis metadata call sites**
- **Found during:** Task 3 (adding `error_maps` to lowering and `error_mappings` to analysis info)
- **Issue:** `lower_routes` needed a group error-map argument and `RouteInfo`/`ChannelInfo`/`StreamInfo` gained `error_mappings`; call sites in `gen.blood`, `diagnostics.blood`, and CLI tests needed matching updates, and lowering refresh needed to skip invalid mapping blocks.
- **Fix:** Updated all callers, threaded error maps from lenient scans into refresh/generation, and updated test struct literals; generated routes output for fresh apps is unchanged.
- **Files modified:** `src/cli/gen.blood`, `src/cli/diagnostics.blood`, `src/cli/map_tests.blood`, `src/cli/routes_tests.blood`, `src/cli/sync_tests.blood`, `src/cli/templates_tests.blood`
- **Verification:** `blood check && blood test` (315 passed) and `blood lint --json` count 0
- **Committed in:** `0223c14`

---

**Total deviations:** 2 auto-fixed (2 blocking)
**Impact on plan:** No scope creep; both were required to keep the repository compiling and existing tests green after the planned type and signature changes.

## Issues Encountered

- `src/types.blood` needed no change: `Html` and `Created<T>` wrappers already existed from Plan 02-05.
- Unrelated pre-existing/concurrent working-tree changes (presentation/docs files, `.planning/state.json`, `docs/star.md`, ROADMAP edits) were left unstaged; task commits staged only plan files.

## Threat Flags

None — changes stay within the plan threat model T-02-32..T-02-36/T-02-SC: prod/test bodies and HTML pages omit details, error types, locations, hints, secrets and cookies; dev text strips controls and redacts cookie/secret markers; Accept parsing is bounded and never echoes raw headers; errors cannot map to success; checks fail closed on unmapped or invalid mappings; group mapping types/statuses are validated before code generation.

## Known Stubs

None in plan files. The pre-existing Plan 02-05 seams for channel/Sse 501 lowering remain untouched (owned by Plans 02-14/02-16); generated dispatch uses the documented production-like default problem profile until runtime profile threading lands.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02-09/02-11 can use `ProblemBody`/`problem_response_for_mapping`/`negotiated_*` for sessions/security/error pages; `Response.with_vary` preserves existing Vary tokens.
- Plan 02-13 can read `error_mappings` and resolved `RouteSpec.limits` from analysis/lowering.
- Plan 02-14/02-16 can reuse `negotiated_error` and the sanitized problem builder for SSE/WS failures; channels stay outside HTTP status mapping until their close-code plan.
- Plan 02-19/02-20 generated apps can compile the emitted `kardio.problem_response_for_mapping`/`default_problem_profile` calls once the kardio dependency is wired.

## Verification Evidence

- `blood test --json src/http/problem_tests.blood` -> `ok: true`, picked 8, passed 8, failed 0
- `blood check && blood lint --json` after Task 1 -> check ok, lint count 0
- `blood test --json src/http/negotiation_tests.blood` -> `ok: true`, picked 6, passed 6, failed 0
- `blood test --json src/cli/parse_tests.blood src/cli/check_tests.blood src/cli/diagnostics_tests.blood src/http/problem_tests.blood src/http/negotiation_tests.blood` -> `ok: true`, picked 73, passed 73, failed 0, skipped 0, refused 0
- Final full gate: `blood check` -> `ok: check`; `blood test --json` -> `ok: true`, picked 315, passed 315, failed 0, skipped 0, refused 0; `blood lint --json` -> `{"schema_version":1,"count":0,...}`

## Self-Check: PASSED

- Key files exist: `src/http/negotiation.blood`, `src/http/negotiation_tests.blood`, `src/http/problem_tests.blood`, `src/http/request.blood`, `src/cli/parse.blood`, `src/cli/lower.blood`, `src/cli/analysis.blood`, `src/cli/checks.blood`, `src/cli/errors.blood`
- Task commits verified ancestors of HEAD: `bbee461`, `44d71f6`, `0223c14` (3 commits measured from ledger `2457063..0223c14`)
- Re-ran plan verification before writing SUMMARY: check ok, full suite 315 passed/0 failed/0 refused, lint count 0
