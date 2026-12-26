# Phase 2: HTTP, Routing, and Channels - Context

**Gathered:** 2026-12-26
**Status:** Ready for planning

<domain>
## Phase Boundary

Phase 2 delivers Kardio's HTTP runtime and application surface over Blood 0.0.24 `pkg/http` (after the first, separate TOOL-01 upgrade step): the sole `app/routes.blood` table lowered to a compile-time dispatch table, single-declaration route/channel/stream entries with contracts read once from handler functions (DX-01), typed handlers and request/response wrappers, middleware groups, sessions/flash/CSRF primitives, HTTP hardening and security defaults, `kardio.Crypto`, built-in health/readiness and structured telemetry, multipart/upload transport and static-file serving primitives, WebSocket channel state machines, SSE streams, and the minimal in-process `kardio.Hub` core needed for channel/SSE fan-out. The runtime is one process with fixed logical-core sharded `pkg/http` reactors (SO_REUSEPORT), a bounded `PoolTasks` worker pool, synchronous `needs`/`fails` handlers in request/connection scopes, backpressure, and graceful drain. Phase 2 also performs the mandatory TOOL-01 Blood 0.0.24 migration as its first separate step and DOCS-01 contract reconciliation before runtime implementation.

Out of scope/handoff: full `kardio.Hub` production adapters, presence, authorization hooks, reliability/outbox/catch-up, notifications, and browser client (Phase 9); `kardio.Storage`, asset fingerprinting/build pipeline, fullstack views and SEO (Phase 5); persistent DB session storage and full login/access-rules/auth flows (Phase 6); SQL/DB layers (Phase 3); OTel export (Phase 7). Requirements from `docs/SPEC.md` and `docs/CLI.md` are locked; the decisions below cover **how** to implement them.

</domain>

<decisions>
## Implementation Decisions

### Handler inputs and zero-copy boundaries

- **D-01:** Handlers receive inputs through declarative typed parameters: named typed path params, `kardio.Json<T>` for request bodies, and typed wrapper params (`kardio.Query<T>`, `kardio.Headers<T>`, `kardio.Cookies<T>`) for other request data. Lowering generates extractors and validation diagnostics; handlers do not receive an ambient request bag. — **Reversibility:** costly — every handler, generated test, and extractor/lowering convention depends on this signature shape.
- **D-02:** The runtime and extractors consume borrowed `view str` / `view [u8]` slices, but handlers are typed by default. Raw `view str` / `view [u8]` parameters are an explicit opt-in for zero-copy raw access; common handlers do not see view plumbing.

### Error mapping, statuses, and content negotiation

- **D-03:** `fails` types map through a framework canonical table (`ValidationError` → 422, `NotFound` → 404, `Unauthorized` → 401, `Forbidden` → 403, `Conflict` → 409, `RateLimited` → 429, unknown internal → 500) plus custom mappings declared once in group-level mapping blocks in `routes.blood` (never fields on route entries, preserving DX-01). `kardio check` rejects any `fails` type without a deterministic mapping. Bodies are RFC 9457 `problem+json` with stable codes; fullstack routes can render HTML error pages. — **Reversibility:** costly — status/body contracts are consumed by clients, tests, and later generated clients.
- **D-04:** The route's declared return kind selects its default representation (typed data/API routes → JSON; fullstack view routes → HTML). `Accept` negotiates other supported renderers (JSON/HTML/Markdown) for typed structures and errors; browser HTML error pages apply only on fullstack routes. An explicit unsupported `Accept` returns 406 `problem+json` with `Vary: Accept`.
- **D-05:** Dev responses include stable code, message, error type, source location when available, hint, and request ID, never secrets or cookies. Production responses expose only a safe title/message, stable code, and request ID as `problem+json` or fullstack HTML error pages, with no stack traces, environment details, or secrets. The `test` profile uses deterministic production-like sanitization.

### Routes, middleware, and layout

- **D-06:** `app/routes.blood` keeps nested `middleware "<name>" { ... }` blocks and adds composable `group "/prefix" { ... }` blocks. Nested groups accumulate path prefixes and middleware in declaration order; middleware execution order is always outer→inner and declaration order (not alphabetical). — **Reversibility:** costly — parser, lowering, generated route tables, and every app route file depend on the grammar.
- **D-07:** Middleware lives in `app/middleware/<name>.blood` (one fixed directory; `middleware "auth"` resolves `app/middleware/auth.blood`). Each middleware has an explicit continuation contract with `kardio.Next`: it receives a request plus a generated next handle, may short-circuit with a response, or call `next.run(req)` for before/after behavior. Middleware declares its own `needs`/`fails`; `kardio check` rejects unresolved/misplaced middleware; `kardio new` creates the directory.
- **D-08:** Middleware blocks also wrap WebSocket channels and SSE streams at HTTP handshake/stream-open time. They may reject before upgrade/open using normal HTTP status/error mapping (auth, Origin/Host checks, rate limits, request IDs). Per-message authorization stays in channel lifecycle handlers; middleware is not rerun on every socket event.

### Sessions, CSRF, and in-memory HTTP testing

- **D-09:** Fullstack apps default to server-side sessions through `kardio.SessionStore` with an opaque signed session-ID cookie. Phase 2 ships deterministic `SessionStore.Memory` for tests/dev; a persistent DB adapter follows when `kardio.Db` lands. A signed-cookie store remains explicit opt-in. Secure cookie flags (`HttpOnly`, `Secure`, `SameSite`) and rotation/revocation semantics follow the requirements. Anonymous sessions are created lazily on first write/token request; read-only requests set no session cookie. — **Reversibility:** costly — session cookie/storage contract touches security, tests, and future auth layers.
- **D-10:** Session-aware handlers declare an explicit `session: kardio.Session` parameter and `needs { kardio.SessionStore }`. The value carries explicit get/set/delete/flash/rotate/revoke operations and CSRF token access (method or separate typed param); the runtime commits the cookie at the response boundary. No ambient current-session/global access.
- **D-11:** CSRF uses a per-session CSPRNG token (constant-time compare, accepted via form field or `X-CSRF-Token`, rotated with session rotation) plus `Origin`/`Sec-Fetch-Site` checks on unsafe methods authenticated by a session cookie. `kardio.toml` keeps `csrf = "token_origin"` as the default. Stateless JSON/API routes without session cookies get Host/Origin validation but no token requirement; bearer-token routes are exempt; safe methods are exempt.
- **D-12:** `kardio.Http.Memory` exposes generated typed per-route test helpers (path/query/body checked against the route contract, typed response decoding) sharing a cookie jar/session state, plus a generic `call(method, path, headers, body)` escape hatch. All calls traverse the same dispatch/middleware/CSRF/validation pipeline with no sockets, ports, or Docker.

### Channels, SSE, hub boundary, and model specs

- **D-13:** WebSocket channels are modules under `app/channels/<name>.blood` (replacing the Phase 1 placeholder in `app/actions/`). Each module declares a typed connection `State`, typed `ClientEvent`/`ServerEvent` enums deriving `std.Json`, and explicit `connect` / `handle_event` / `disconnect` lifecycle functions with their own `needs`/`fails`. State is threaded explicitly: `connect` returns initial state, `handle_event(state, event, ...)` returns next state plus outcome, `disconnect(state, ...)` receives final state. Runtime owns per-connection storage; lowering generates the `pkg/http` WebSocket/`DetachedConn` adapter.
- **D-14:** Lifecycle handlers return a typed `ChannelOutcome` containing direct replies to the current socket, next state, and optional close. Broadcasts to other connections happen only through explicit `needs { kardio.Hub }` calls. There is no ambient writer; unknown inbound event names/payloads fail typed decoding during exhaustive event matching.
- **D-15:** Channel lifecycle `fails` map through the canonical error table to stable codes and deterministic WebSocket close codes (auth/policy → 1008, validation → 4400, internal → 1011; no stack traces). Connect/disconnect failures emit a typed error event then close. `handle_event` failures emit a typed error event and keep the connection unless classified fatal (e.g., auth/policy/protocol/internal), in which case the mapped close is sent.
- **D-16:** SSE routes use the single-declaration form fixed by D-34 (for example `stream "/orders/:id/events" => order_events`; the handler function in `app/actions/order_events.blood` declares parameters, result, `needs` and `fails` once, including `-> kardio.Sse<Event>`). The handler returns a typed stream descriptor built from explicit constructors such as `kardio.Sse.subscribe(topic, filter)` plus optional initial/snapshot events. The runtime owns `SseWriter`/`SseHub`, heartbeats, bounded per-connection queues, message limits, and slow-consumer disconnects; the handler finishes once it returns the descriptor and idle connections never hold request workers. Descriptors support optional SSE `id`, `event`, and `retry` metadata, and stream-open handlers may receive an explicit `last_event_id`; Phase 2 implements wire semantics only (durable replay/outbox is Phase 9).
- **D-17:** Phase 2 ships the minimal `kardio.Hub` shareable service core: typed topic subscribe/unsubscribe/broadcast plus an in-process `Hub.Memory` layer for SSE and channel fan-out. Topic keys are generated/typed from `channel` and `stream` route declarations (path + params) and exported for handlers/jobs; `kardio check` validates broadcast/subscription keys against declared routes. Phase 9 extends this same surface with Postgres/`LISTEN/NOTIFY`, presence/authz hooks, reliability limits/cursors/outbox, browser client, and notifications.
- **D-18:** Add `[channels] mode = "basic" | "realtime"` beside `adapter`; generated apps that enable channels default to `realtime`. In realtime mode `kardio check` requires each channel to have a companion `pkg/verify` spec at `tests/channels/<name>_model_tests.blood` bound to the channel's State/Event types, verifying presence and type binding (compiled/lowered symbol metadata) without a custom DSL. `kardio test` runs the spec for behavioral correctness; basic mode permits channels without model specs. Middleware handshake coverage for channels/SSE follows D-08.

### Runtime limits, network validation, health, drain, and telemetry

- **D-19:** HTTP hardening ships safe framework defaults for header/request-line sizes, body caps with Buffer/Spool/Pipe/Worker thresholds and temp cleanup, idle/write timeouts, compression/inflate-ratio limits, HTTP/2 stream caps, WebSocket frame/message limits, and slow-client protection. Defaults are exposed via focused `[server]`/`[server.limits]` keys with profile overrides and optional route/group overrides in `routes.blood`; `kardio check --deploy` warns on weakened production values. Multipart/uploads reuse the same body-plan limits.
- **D-20:** Dev/test derive Host/Origin allowlists from bind, `base_url`, and the in-memory test host. Production validates Host/Origin against `[app] base_url` plus explicit `allowed_hosts`/`allowed_origins`; CORS is deny-by-default (never wildcard by default); `X-Forwarded-*` is trusted only from explicitly configured proxy CIDRs (empty by default). Missing/placeholder/weakened production values yield `check --deploy` diagnostics with patch hints.
- **D-21:** `kardio.Http` auto-registers built-in `/health/live` (no dependencies, 200 while serving) and `/health/ready` (200/503, `Cache-Control: no-store`, flips to 503 while draining); they are listed in `kardio routes --json` with a built-in marker and duplicate user declarations are rejected by `kardio check`. Responses expose only status by default; detailed diagnostics require explicit opt-in protection. Readiness evaluates drain state plus a typed `kardio.Health` check registry (later layers register checks with timeouts; memory tests can inject failing/delayed checks; unregistered dependencies do not affect readiness).
- **D-22:** On SIGTERM/SIGINT, readiness becomes 503 and listeners stop accepting; ordinary in-flight requests get up to `drain_ms`; existing SSE/WS connections receive a typed server-draining close/reconnect signal, stop new subscriptions, and are force-closed at the deadline. Realtime connections never hold request workers or block exit.
- **D-23:** Reactor shards are fixed to logical cores (one process, SO_REUSEPORT). `[server] workers = "auto" | N` sizes only the bounded `PoolTasks` handler pool; raising it for blocking DB drivers does not add listening shards. `max_conns`, `max_in_flight`, and `drain_ms` remain server controls.
- **D-24:** `kardio.Telemetry` is a shareable service with typed events/spans/counters, deterministic JSON/pretty sinks, request/trace IDs, and default redaction of cookies, Authorization, tokens, passwords, and secrets. The runtime auto-emits request lifecycle events without handler `needs`; custom telemetry requires explicit `needs { kardio.Telemetry }`. OTLP export later plugs into the same contract.
- **D-25:** Generate a request ID for every request and return it as `X-Request-ID`. Incoming `X-Request-ID`/W3C `traceparent` is accepted only from configured trusted-proxy ranges or an explicit profile opt-in, and is validated/sanitized to prevent log injection; downstream spans inherit the validated context. OTel export later reuses it.
- **D-26:** Phase 2 implements upload/static transport: body plans (Buffer/Spool/Pipe/Worker), multipart parsing with size/MIME limits and disconnect cleanup, and static-file serving with Range, ETag, precompressed variants, SRI metadata, and immutable fingerprinted responses, all testable through `Http.Memory`. Phase 5 owns `app/assets/` fingerprinting/build pipeline and `kardio.Storage`.
- **D-27:** Define `schemas/assets.schema.json` now (schema version; logical path → fingerprinted URL, content hash, size, MIME, SRI, precompressed variants). A future asset pipeline writes `.kardio/assets.json`; Phase 2 loads an embedded/provided manifest and never scans directories per request.

### Cryptography and secrets

- **D-28:** `kardio.Crypto` exposes vetted high-level operations (Argon2id password hash/verify with OWASP parameters, CSPRNG tokens, HMAC sign/verify, AEAD seal/open with key IDs, HKDF derive, constant-time compare, hashes/wipe) plus access to underlying `std.crypto` primitives for advanced cases. All key material lives in layer state; no custom crypto algorithms. — **Reversibility:** costly — token/ciphertext formats and auth/session integrations depend on it.
- **D-29:** Secrets are referenced in `kardio.toml` as `env:VAR` or `file:/path` references, resolved once by bootstrap into the shareable Crypto layer; literal secrets in config are rejected, values are redacted from logs/errors, and `check` validates reference syntax. Dev may auto-generate an ephemeral key with a warning; prod requires an explicit secret and missing/placeholder values fail preflight. Multiple key references prepare for later rotation; Phase 5 adds rotation/previous keys/encrypted fields.
- **D-30:** `kardio.Crypto.Memory` uses a fixed test key and a seedable deterministic CSPRNG so tokens/nonces are reproducible under `provide`; it is a test layer and never selected by a production profile.

### Bootstrap, compatibility, and docs timing

- **D-31:** Bootstrap is a manifest-tracked generated runtime entry (`app/generated/server.blood`, `package.blood` entry) that loads the selected profile, provides host/app layers, and starts `kardio.Http`; users write no bootstrap code. Research resolved the extension gate: add a user-owned `app/startup.blood` extension layer injected into the generated `provide` list, plus an explicit custom-runtime opt-out so advanced users never edit generated files (see `02-RESEARCH.md` Pattern 6). — **Reversibility:** costly — generated app entrypoints and package manifests depend on this layout.
- **D-32:** Framework/generated-code evolution should avoid breaking changes where possible. When newer APIs supersede older ones, surface soon-to-be-deprecated/deprecated APIs as compiler/check warnings (exit 0); using removed or already-deprecated APIs produces a compile/check error (exit 1) with a migration hint/patch. Research resolved the mechanism as a versioned deprecation registry enforced by `kardio check`, generated/template version markers, manifest-gated regeneration, and Blood's `blood rewrite --to/--from` migration model as precedent.
- **D-33:** DOCS-01 reconciliation runs after TOOL-01 and before runtime API implementation: update `docs/SPEC.md`, `docs/CLI.md`, `README.md`, root `ROADMAP.md`, `templates/*`, and `.planning/*` for the DOCS-01 items (admin contract, `kardio.Mail`/`MailError`, SPEC §4.3 `fails`, `kardio sync` browser-client scope/paths, `base_url`, `[admin]`, capability/profile keys, prod `channels.adapter = "postgres"`, TLS override, WASM naming, scope-aware `check`, research links) and the decisions in this file. This includes correcting `templates/SKILLS.md` and its byte-identical mirror in `src/cli/templates.blood`: `kardio gen auth` turns on login served by the library and ejects single screens with `--eject`, rather than scaffolding app-owned auth code. — **Reversibility:** costly — docs/templates/schemas are the contract later code and generators implement.

### Developer experience, single-declaration routes, and toolchain

- **D-34 (DX-01):** A route, channel or stream entry in `app/routes.blood` names only method/kind, path and handler. Exact syntax: lowercase HTTP verbs as `get "/users/:id" => get_user` (and post/put/patch/delete/head/options), channels as `channel "/rooms/:room_id" => room`, SSE streams as `stream "/orders/:id/events" => order_events`; nested `group "/prefix" { ... }` and `middleware "<name>" { ... }` blocks wrap these entries (D-06/D-07). HTTP and stream handlers resolve to `app/actions/<handler>.blood` containing the single handler function named `<handler>`; channels resolve to `app/channels/<handler>.blood` with the lifecycle module. Parameters, result, `needs` and `fails` live once in the handler/module and are read from there by `check`, `routes`, `map`, and code generation; `kardio gen` writes only route entries, never a second signature. Legacy inline-signature declarations (`@kardio.<verb>("...") fn ...`, `@kardio.channel(...) fn ...`, `@kardio.stream(...) fn ...`) are a `kardio check` error (exit 1) with a stable legacy-signature diagnostic and a verified unified-diff patch converting the entry to the single-declaration form with no duplicated signature. Frozen JSON schemas stay unchanged unless unavoidable; otherwise bump `schema_version`. — **Reversibility:** costly — every generated app route file, parser/lowering path, generator, diagnostic, and test depends on this grammar.
- **D-35 (TOOL-01):** Blood 0.0.24 becomes the target toolchain in the first separate plan/step of Phase 2, before DOCS-01 and all runtime/API work and before Phase 3. Update `package.lock`/`package.blood` deps and grants, CI `.github/actions/setup-blood/action.yml` version/SHA-256, fixture locks (`tests/fixtures/verify_app/package.lock`), hardcoded 0.0.23 hints/templates/tests, `blood lint --json` shape consumers, ownership/borrow compatibility, and docs (`docs/IMPLEMENTATION-NOTES.md`, `AGENTS.md` toolchain paths, README/site status); verify with `blood rewrite --to 0.0.24 --from 0.0.23 --json` (expected no source rewrites), `blood check`, `blood test`, and `blood lint --json` (0 findings) on 0.0.24. — **Reversibility:** costly — lockfiles, CI setup, templates, tests, and docs are consumed by every generated app and contributor.

### the agent's Discretion

- Exact numeric defaults for hardening limits, timeouts, body-plan size thresholds, and compression ratios (within the safe-defaults requirement; research should benchmark/document chosen values).
- Exact grammar/types for `group` blocks and `kardio.Next`, typed wrapper param structs, extractor helper naming, and generated test-helper naming (route/channel/stream entry syntax is fixed by D-34).
- Exact canonical error table entries beyond the named examples and the fatal/recoverable classification mechanism for channel errors.
- Exact shapes/signatures of the minimal `kardio.Hub` topic API, generated topic constructor names, and the companion `pkg/verify` binding API.
- Exact health-detail protection mechanism and telemetry event field names/event vocabulary.
- Exact asset manifest schema details beyond the required fields, and exact `[security]` key-reference config keys.
- Exact names/signatures of the `kardio.Startup` hook and custom-runtime config key, plus deprecation-registry encoding — design direction is set by D-31/D-32 and `02-RESEARCH.md`; names remain planner/research detail.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Product, requirements, and phase planning
- `.planning/PROJECT.md` — ideology, twelve-phase plan, Blood 0.0.24 target, product principles, constraints, decisions, runtime model, crypto decision.
- `.planning/REQUIREMENTS.md` — Phase 2 scope: HTTP-01..13, RT-01..03, CRYPTO-01, HEALTH-01, OBS-01, DOCS-01, DX-01, TOOL-01; boundaries for Phase 5/6/7/9.
- `.planning/ROADMAP.md` — Phase 2 goal/success criteria including 13-14 and 12-phase numbering; Phase 5 views/assets, Phase 6 login/access + persistent sessions, Phase 7 OTel/jobs, Phase 9 full Hub, Phase 10 admin, Phase 12 hardening.
- `.planning/phases/01-cli-and-agent-contract/01-CONTEXT.md` — Phase 1 decisions D-05, D-07, D-11..D-15 affecting lowering, diagnostics, check scope, TLS/profile rules.

### Architecture, CLI, and stable contracts
- `docs/SPEC.md` — §2.0 ideology, §2 principles/architecture/runtime, §4.3 handlers, §4.4 single-declaration routes/channels, §4.8 realtime hub, §4.9 security/auth, §4.11 observability/health, §5 performance, §6 testing, §8 compatibility, §9 open questions.
- `docs/CLI.md` — CLI contract, `check`/`routes`/`map`/`sync`/`test`, library-served `gen auth` with `--eject`, later-phase commands/flags and DOCS-01 reconciliation items.
- `docs/IMPLEMENTATION-NOTES.md` — current Blood 0.0.23 support/gaps and TOOL-01 migration to 0.0.24, shareable-service constraints, implemented CLI and test-state behavior.
- `docs/research/magic-and-performance.md` — ideology rationale, less-code/derive/explain/eject/upgrade guidance.
- `schemas/check.schema.json` — diagnostic/contract/patch output shape.
- `schemas/gen.schema.json` — generator/new dry-run output shape.
- `schemas/map.schema.json` — route/channel/graph introspection shape.
- `schemas/assets.schema.json` — **planned new contract** (D-27) for the static asset manifest; do not silently diverge from its versioned shape once added.
- `templates/kardio.toml` — config keys for server/channels/security/profiles; update with Phase 2 keys (`mode`, limits, allowlists, secret refs).
- `templates/SKILLS.md` — generated app agent guide; keep synchronized with canonical style/runtime changes; DOCS-01 corrects `gen auth` wording to library-served login + `--eject`.
- `AGENTS.md` — repository workflow, verification commands, Blood 0.0.24 target after TOOL-01 (currently documents 0.0.23 paths until migrated).
- `package.blood`, `package.lock`, `.github/actions/setup-blood/action.yml`, `tests/fixtures/verify_app/package.lock` — TOOL-01 Blood 0.0.24 migration surface.

### Research inputs
- `reports/Заимствования у Rails Laravel Phoenix Loco.md` — cross-framework research summary and priority mapping.
- `research_notes/Заимствования у Rails Laravel Phoenix Loco/kardio-gap-audit.md` — gap audit and phase mapping.
- `research_notes/Заимствования у Rails Laravel Phoenix Loco/cross-cutting.md` — cross-cutting security/health/telemetry/realtime recommendations.
- `research_notes/Заимствования у Rails Laravel Phoenix Loco/phoenix.md` — channels, presence, security, realtime limits, testing ideas.
- `research_notes/Заимствования у Rails Laravel Phoenix Loco/loco.md` — middleware catalog, security posture, operational patterns.

### Existing implementation touchpoints
- `src/cli/parse.blood` — currently parses legacy `@kardio.*` route/channel/stream/job declarations and middleware blocks; `RouteDecl`/`ChannelDecl`/`StreamDecl`; needs DX-01 single-declaration syntax, handler-signature lookup, legacy diagnostic/patch, `group` support, stream middleware, and order preservation.
- `src/cli/lower.blood` — lowers declarations into `app/generated/*.blood`; currently sorts middleware alphabetically and drops stream middleware; must preserve declaration order and emit new contracts.
- `src/cli/analysis.blood` — static graph for `map`/`routes`/`sync`; currently sorts middleware; extend for built-in routes, channels, typed topics, model specs, health/maintenance metadata.
- `src/cli/checks.blood` — `kardio check` diagnostics; extend for routes/middleware/channel/realtime/security checks with stable codes/patches.
- `src/cli/gen.blood` — generators including `gen_plan_channel` (currently writes to `app/actions/` and placeholder handler) and `gen` output; update for `app/channels/`, middleware/tests, asset/config contracts.
- `src/cli/templates.blood` — embedded generated app templates (routes, packages, tests, config/SKILLS); keep in lockstep with `templates/*` via drift tests.
- `src/cli/map.blood`, `src/cli/sync.blood`, `src/cli/testcmd.blood` — consume/update graph, SKILLS, and test execution; adjust for channel specs and new declarations.
- `src/types.blood`, `src/actions.blood`, `src/effects.blood`, `src/validation.blood` — seed patterns for `ValidationError`, `Created<T>`, explicit `needs`/`fails`, `where` refinements, in-memory layers; Phase 2 extends with shareable runtime services.
- `src/cli/templates_tests.blood` — template drift test to update when template/embedded template contracts change.
- `tests/fixtures/verify_app/tests/property_tests.blood` — existing `pkg/verify` usage pattern for model/property specs.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The Phase 1 declaration parser recognizes legacy `@kardio.get/post/put/patch/delete/head/options`, `@kardio.channel`, `@kardio.stream`, and nested `middleware "<name>" { ... }` blocks; `RouteDecl`/`ChannelDecl`/`StreamDecl` are the direct starting points for DX-01 migration and lowering runtime dispatch from single-declaration entries.
- `src/cli/lower.blood` already emits `GeneratedRoute` tables into `app/generated/routes.blood`; it is the natural place to add DX-01 handler-signature extraction, route groups, middleware ordering, typed topic/health metadata, and compile-time dispatch hooks.
- `src/cli/analysis.blood` already builds a project graph and supplements it with `blood map --json`; extend it for generated topics, companion model specs, built-in health routes, and security/config metadata.
- `src/cli/checks.blood`/`src/cli/diagnostics.blood` already implement normalized `kardio::<area>::<slug>` diagnostics, contract diffs, and verified patches; reuse this machinery for route, middleware, channel, health, realtime, and deploy diagnostics.
- `templates/kardio.toml` already carries `[server] workers/max_conns/max_in_flight/drain_ms`, `[channels] adapter`, `[security]`, profiles, and capability keys; extend rather than invent parallel config.
- Seed types/effects in `src/types.blood`/`src/effects.blood` establish explicit `needs`/`fails`, `ValidationError`, `Created<T>`, and `std.sync.Mutex`/state-layer patterns; Phase 2 builds the shareable production services on these conventions.

### Established Patterns
- Generated apps keep target-surface declarations `unloaded` and lower them to plain Blood under `app/generated/`; after TOOL-01 they target Blood 0.0.24. DX-01 single-declaration route/channel/stream syntax and runtime adapters must preserve that split.
- `kardio check` output is deterministic, sorted, schema-validated, with stable codes and optional verified unified-diff patches; new checks must follow this contract and not invent ad-hoc text.
- Generated `SKILLS.md` uses GENERATED blocks and `templates/kardio.toml`/`templates/SKILLS.md` mirror `src/cli/templates.blood` with a drift test; any config/template change requires synchronized updates.
- Phase 1 diagnostics distinguish errors (exit 1) from warnings (exit 0); `check --deploy` security warnings/errors must preserve this exit-code behavior and schema shape.
- Seed app layers and tests use explicit `provide { ... }` and `std.sys.Clock.Fixed`/`MemFs`; test determinism must extend to `SessionStore.Memory`, `Crypto.Memory`, `Hub.Memory`, and `Http.Memory`.

### Integration Points
- `package.blood`/generated app package manifests: Phase 1 generated apps were stdlib-only (D-05); TOOL-01 first updates repo/CI/fixture locks and templates to Blood 0.0.24, then Phase 2 introduces the `kardio` package dependency and generated runtime entrypoint, so package/template/lowering changes must stay consistent.
- `src/cli/parse.blood` → `src/cli/lower.blood` → `src/cli/analysis.blood` → `src/cli/checks.blood` → `src/cli/templates.blood`/`src/cli/gen.blood`: every new declaration (DX-01 route entries, groups, middleware, channels, streams, health/model-spec metadata) must flow through this chain or `map`/`routes`/`sync`/`check` will disagree; legacy inline signatures must yield a patchable error rather than being accepted.
- `src/cli/tls.blood` and profile parsing: Host/Origin/TLS/security defaults and `check --deploy` diagnostics connect here.
- `src/effects.blood` seed services are currently plain `pub layer` declarations; HTTP-08 shareable-service contracts (`kardio.Db`/`Queue`/`Hub` + test layers) require checking/upgrading layer declarations and compiler compliance in generated/runtime code.
- `kardio gen channel` currently scaffolds a handler in `app/actions/`; the new channel module/lifecycle contract changes its generated files, manifest entries, and tests. `kardio gen`/`new` route output must emit only DX-01 route entries and no duplicate signatures.

</code_context>

<specifics>
## Specific Ideas

- Preserve declaration order for middleware/groups everywhere; the current Phase 1 analysis/lowering sorts middleware alphabetically, which would break the agreed continuation-chain order.
- `kardio.Http.Memory` should be the default way generated smoke/integration tests exercise routes, not direct action invocation; include cookie jar/session/CSRF flow in memory tests.
- Built-in health routes should appear in introspection (`kardio routes --json`) with a built-in flag; user attempts to define `/health/live` or `/health/ready` are contract diagnostics, not silent overrides.
- Model specs use real Blood types and `pkg/verify` (no second DSL); `kardio check` proves presence/type binding, `kardio test` proves behavior.
- Channel events are typed enums; direct replies and Hub broadcasts stay visibly distinct in signatures.
- Asset manifest is a versioned schema contract at `schemas/assets.schema.json` + `.kardio/assets.json`, keeping Phase 2 transport decoupled from Phase 5 generation.
- DX-01 route syntax is exactly `get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, and `stream "/orders/:id/events" => order_events`; legacy inline signatures are errors with verified patches, not warnings.
- TOOL-01 is the first separate plan of Phase 2; docs/tests/templates must not claim Blood 0.0.24 support until that plan passes `blood check`/`blood test`/`blood lint`.
- DOCS-01 must fix `templates/SKILLS.md` (lines 25 and 67) and its embedded copy in `src/cli/templates.blood`: auth screens live in the library, and `--eject` moves single screens into the app.
- Bootstrap extension (`app/startup.blood` + custom-runtime opt-out) and deprecation warnings/removal errors follow `02-RESEARCH.md` Patterns 6-7.

</specifics>

<deferred>
## Deferred Ideas

- Full `kardio.Hub`: PostgreSQL `LISTEN/NOTIFY` adapter, presence, authorization hooks, reliability limits/catch-up cursors, outbox-backed critical events, browser client, notifications — Phase 9 (HUB-01..05, NOTIF-01); Phase 2 keeps only minimal in-process typed Hub core.
- Fullstack `app/assets/` fingerprinting/build pipeline, asset embedding, and `kardio.Storage` upload storage service — Phase 5 (WEB-02, FILE-01..03).
- Persistent DB-backed session store, full login/access-rules/auth flows (including library-served `gen auth` + `--eject`), CRYPTO-02, AUTH-01..08, AUTHZ-01..06 — Phase 6; key rotation with previous keys and encrypted-field wrapper remain Phase 5 (SEC-03).
- OTLP export/trace propagation across jobs/mail/hub — Phase 7 (OBS-02); Phase 2 keeps the telemetry contract pluggable.
- Redis/events/message brokers — Phase 8; microservices — Phase 11; SQL/schema/migration checks and typed model operations — Phase 3.

</deferred>

---

*Phase: 2-HTTP, Routing, and Channels*
*Context gathered: 2026-12-26*
