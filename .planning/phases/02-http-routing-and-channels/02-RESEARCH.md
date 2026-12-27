# Phase 2: HTTP, Routing, and Channels - Research

**Researched:** 2026-12-26
**Domain:** Blood 0.0.2x web runtime — compile-time routing, typed request/response extraction, middleware, sessions/CSRF, HTTP hardening, cryptography adapter, health/telemetry, SSE/WebSocket channels, minimal Hub, generated bootstrap
**Confidence:** MEDIUM (Blood/toolchain capabilities HIGH; multi-shard runtime integration and package distribution need Wave 0 prototypes)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** Handlers receive inputs through declarative typed parameters: named typed path params, `kardio.Json<T>` for request bodies, and typed wrapper params (`kardio.Query<T>`, `kardio.Headers<T>`, `kardio.Cookies<T>`) for other request data. Lowering generates extractors and validation diagnostics; handlers do not receive an ambient request bag. — **Reversibility:** costly — every handler, generated test, and extractor/lowering convention depends on this signature shape.
- **D-02:** The runtime and extractors consume borrowed `view str` / `view [u8]` slices, but handlers are typed by default. Raw `view str` / `view [u8]` parameters are an explicit opt-in for zero-copy raw access; common handlers do not see view plumbing.
- **D-03:** `fails` types map through a framework canonical table (`ValidationError` → 422, `NotFound` → 404, `Unauthorized` → 401, `Forbidden` → 403, `Conflict` → 409, `RateLimited` → 429, unknown internal → 500) plus custom mappings declared once in group-level mapping blocks in `routes.blood` (never fields on route entries, preserving DX-01). `kardio check` rejects any `fails` type without a deterministic mapping. Bodies are RFC 9457 `problem+json` with stable codes; fullstack routes can render HTML error pages. — **Reversibility:** costly — status/body contracts are consumed by clients, tests, and later generated clients.
- **D-04:** The route's declared return kind selects its default representation (typed data/API routes → JSON; fullstack view routes → HTML). `Accept` negotiates other supported renderers (JSON/HTML/Markdown) for typed structures and errors; browser HTML error pages apply only on fullstack routes. An explicit unsupported `Accept` returns 406 `problem+json` with `Vary: Accept`.
- **D-05:** Dev responses include stable code, message, error type, source location when available, hint, and request ID, never secrets or cookies. Production responses expose only a safe title/message, stable code, and request ID as `problem+json` or fullstack HTML error pages, with no stack traces, environment details, or secrets. The `test` profile uses deterministic production-like sanitization.
- **D-06:** `app/routes.blood` keeps nested `middleware "<name>" { ... }` blocks and adds composable `group "/prefix" { ... }` blocks. Nested groups accumulate path prefixes and middleware in declaration order; middleware execution order is always outer→inner and declaration order (not alphabetical). — **Reversibility:** costly — parser, lowering, generated route tables, and every app route file depend on the grammar.
- **D-07:** Middleware lives in `app/middleware/<name>.blood` (one fixed directory; `middleware "auth"` resolves `app/middleware/auth.blood`). Each middleware has an explicit continuation contract with `kardio.Next`: it receives a request plus a generated next handle, may short-circuit with a response, or call `next.run(req)` for before/after behavior. Middleware declares its own `needs`/`fails`; `kardio check` rejects unresolved/misplaced middleware; `kardio new` creates the directory.
- **D-08:** Middleware blocks also wrap WebSocket channels and SSE streams at HTTP handshake/stream-open time. They may reject before upgrade/open using normal HTTP status/error mapping (auth, Origin/Host checks, rate limits, request IDs). Per-message authorization stays in channel lifecycle handlers; middleware is not rerun on every socket event.
- **D-09:** Fullstack apps default to server-side sessions through `kardio.SessionStore` with an opaque signed session-ID cookie. Phase 2 ships deterministic `SessionStore.Memory` for tests/dev; a persistent DB adapter follows when `kardio.Db` lands. A signed-cookie store remains explicit opt-in. Secure cookie flags (`HttpOnly`, `Secure`, `SameSite`) and rotation/revocation semantics follow the requirements. Anonymous sessions are created lazily on first write/token request; read-only requests set no session cookie. — **Reversibility:** costly — session cookie/storage contract touches security, tests, and future auth layers.
- **D-10:** Session-aware handlers declare an explicit `session: kardio.Session` parameter and `needs { kardio.SessionStore }`. The value carries explicit get/set/delete/flash/rotate/revoke operations and CSRF token access (method or separate typed param); the runtime commits the cookie at the response boundary. No ambient current-session/global access.
- **D-11:** CSRF uses a per-session CSPRNG token (constant-time compare, accepted via form field or `X-CSRF-Token`, rotated with session rotation) plus `Origin`/`Sec-Fetch-Site` checks on unsafe methods authenticated by a session cookie. `kardio.toml` keeps `csrf = "token_origin"` as the default. Stateless JSON/API routes without session cookies get Host/Origin validation but no token requirement; bearer-token routes are exempt; safe methods are exempt.
- **D-12:** `kardio.Http.Memory` exposes generated typed per-route test helpers (path/query/body checked against the route contract, typed response decoding) sharing a cookie jar/session state, plus a generic `call(method, path, headers, body)` escape hatch. All calls traverse the same dispatch/middleware/CSRF/validation pipeline with no sockets, ports, or Docker.
- **D-13:** WebSocket channels are modules under `app/channels/<name>.blood` (replacing the Phase 1 placeholder in `app/actions/`). Each module declares a typed connection `State`, typed `ClientEvent`/`ServerEvent` enums deriving `std.Json`, and explicit `connect` / `handle_event` / `disconnect` lifecycle functions with their own `needs`/`fails`. State is threaded explicitly: `connect` returns initial state, `handle_event(state, event, ...)` returns next state plus outcome, `disconnect(state, ...)` receives final state. Runtime owns per-connection storage; lowering generates the `pkg/http` WebSocket/`DetachedConn` adapter.
- **D-14:** Lifecycle handlers return a typed `ChannelOutcome` containing direct replies to the current socket, next state, and optional close. Broadcasts to other connections happen only through explicit `needs { kardio.Hub }` calls. There is no ambient writer; unknown inbound event names/payloads fail typed decoding during exhaustive event matching.
- **D-15:** Channel lifecycle `fails` map through the canonical error table to stable codes and deterministic WebSocket close codes (auth/policy → 1008, validation → 4400, internal → 1011; no stack traces). Connect/disconnect failures emit a typed error event then close. `handle_event` failures emit a typed error event and keep the connection unless classified fatal (e.g., auth/policy/protocol/internal), in which case the mapped close is sent.
- **D-16:** SSE routes use the single-declaration form fixed by D-34 (for example `stream "/orders/:id/events" => order_events`; the handler function in `app/actions/order_events.blood` declares parameters, result, `needs` and `fails` once, including `-> kardio.Sse<Event>`). The handler returns a typed stream descriptor built from explicit constructors such as `kardio.Sse.subscribe(topic, filter)` plus optional initial/snapshot events. The runtime owns `SseWriter`/`SseHub`, heartbeats, bounded per-connection queues, message limits, and slow-consumer disconnects; the handler finishes once it returns the descriptor and idle connections never hold request workers. Descriptors support optional SSE `id`, `event`, and `retry` metadata, and stream-open handlers may receive an explicit `last_event_id`; Phase 2 implements wire semantics only (durable replay/outbox is Phase 9).
- **D-17:** Phase 2 ships the minimal `kardio.Hub` shareable service core: typed topic subscribe/unsubscribe/broadcast plus an in-process `Hub.Memory` layer for SSE and channel fan-out. Topic keys are generated/typed from `channel` and `stream` route declarations (path + params) and exported for handlers/jobs; `kardio check` validates broadcast/subscription keys against declared routes. Phase 9 extends this same surface with Postgres/`LISTEN/NOTIFY`, presence/authz hooks, reliability limits/cursors/outbox, browser client, and notifications.
- **D-18:** Add `[channels] mode = "basic" | "realtime"` beside `adapter`; generated apps that enable channels default to `realtime`. In realtime mode `kardio check` requires each channel to have a companion `pkg/verify` spec at `tests/channels/<name>_model_tests.blood` bound to the channel's State/Event types, verifying presence and type binding (compiled/lowered symbol metadata) without a custom DSL. `kardio test` runs the spec for behavioral correctness; basic mode permits channels without model specs. Middleware handshake coverage for channels/SSE follows D-08.
- **D-19:** HTTP hardening ships safe framework defaults for header/request-line sizes, body caps with Buffer/Spool/Pipe/Worker thresholds and temp cleanup, idle/write timeouts, compression/inflate-ratio limits, HTTP/2 stream caps, WebSocket frame/message limits, and slow-client protection. Defaults are exposed via focused `[server]`/`[server.limits]` keys with profile overrides and optional route/group overrides in `routes.blood`; `kardio check --deploy` warns on weakened production values. Multipart/uploads reuse the same body-plan limits.
- **D-20:** Dev/test derive Host/Origin allowlists from bind, `base_url`, and the in-memory test host. Production validates Host/Origin against `[app] base_url` plus explicit `allowed_hosts`/`allowed_origins`; CORS is deny-by-default (never wildcard by default); `X-Forwarded-*` is trusted only from explicitly configured proxy CIDRs (empty by default). Missing/placeholder/weakened production values yield `check --deploy` diagnostics with patch hints.
- **D-21:** `kardio.Http` auto-registers built-in `/health/live` (no dependencies, 200 while serving) and `/health/ready` (200/503, `Cache-Control: no-store`, flips to 503 while draining); they are listed in `kardio routes --json` with a built-in marker and duplicate user declarations are rejected by `kardio check`. Responses expose only status by default; detailed diagnostics require explicit opt-in protection. Readiness evaluates drain state plus a typed `kardio.Health` check registry (later layers register checks with timeouts; memory tests can inject failing/delayed checks; unregistered dependencies do not affect readiness).
- **D-22:** On SIGTERM/SIGINT, readiness becomes 503 and listeners stop accepting; ordinary in-flight requests get up to `drain_ms`; existing SSE/WS connections receive a typed server-draining close/reconnect signal, stop new subscriptions, and are force-closed at the deadline. Realtime connections never hold request workers or block exit.
- **D-23:** Reactor shards are fixed to logical cores (one process, SO_REUSEPORT). `[server] workers = "auto" | N` sizes only the bounded `PoolTasks` handler pool; raising it for blocking DB drivers does not add listening shards. `max_conns`, `max_in_flight`, and `drain_ms` remain server controls.
- **D-24:** `kardio.Telemetry` is a shareable service with typed events/spans/counters, deterministic JSON/pretty sinks, request/trace IDs, and default redaction of cookies, Authorization, tokens, passwords, and secrets. The runtime auto-emits request lifecycle events without handler `needs`; custom telemetry requires explicit `needs { kardio.Telemetry }`. OTLP export later plugs into the same contract.
- **D-25:** Generate a request ID for every request and return it as `X-Request-ID`. Incoming `X-Request-ID`/W3C `traceparent` is accepted only from configured trusted-proxy ranges or an explicit profile opt-in, and is validated/sanitized to prevent log injection; downstream spans inherit the validated context. OTel export later reuses it.
- **D-26:** Phase 2 implements upload/static transport: body plans (Buffer/Spool/Pipe/Worker), multipart parsing with size/MIME limits and disconnect cleanup, and static-file serving with Range, ETag, precompressed variants, SRI metadata, and immutable fingerprinted responses, all testable through `Http.Memory`. Phase 5 owns `app/assets/` fingerprinting/build pipeline and `kardio.Storage`.
- **D-27:** Define `schemas/assets.schema.json` now (schema version; logical path → fingerprinted URL, content hash, size, MIME, SRI, precompressed variants). A future asset pipeline writes `.kardio/assets.json`; Phase 2 loads an embedded/provided manifest and never scans directories per request.
- **D-28:** `kardio.Crypto` exposes vetted high-level operations (Argon2id password hash/verify with OWASP parameters, CSPRNG tokens, HMAC sign/verify, AEAD seal/open with key IDs, HKDF derive, constant-time compare, hashes/wipe) plus access to underlying `std.crypto` primitives for advanced cases. All key material lives in layer state; no custom crypto algorithms. — **Reversibility:** costly — token/ciphertext formats and auth/session integrations depend on it.
- **D-29:** Secrets are referenced in `kardio.toml` as `env:VAR` or `file:/path` references, resolved once by bootstrap into the shareable Crypto layer; literal secrets in config are rejected, values are redacted from logs/errors, and `check` validates reference syntax. Dev may auto-generate an ephemeral key with a warning; prod requires an explicit secret and missing/placeholder values fail preflight. Multiple key references prepare for later rotation; Phase 5 adds rotation/previous keys/encrypted fields.
- **D-30:** `kardio.Crypto.Memory` uses a fixed test key and a seedable deterministic CSPRNG so tokens/nonces are reproducible under `provide`; it is a test layer and never selected by a production profile.
- **D-31:** Bootstrap is a manifest-tracked generated runtime entry (`app/generated/server.blood`, `package.blood` entry) that loads the selected profile, provides host/app layers, and starts `kardio.Http`; users write no bootstrap code. Research resolved the extension gate: add a user-owned `app/startup.blood` extension layer injected into the generated `provide` list, plus an explicit custom-runtime opt-out so advanced users never edit generated files (see `02-RESEARCH.md` Pattern 6). — **Reversibility:** costly — generated app entrypoints and package manifests depend on this layout.
- **D-32:** Framework/generated-code evolution should avoid breaking changes where possible. When newer APIs supersede older ones, surface soon-to-be-deprecated/deprecated APIs as compiler/check warnings (exit 0); using removed or already-deprecated APIs produces a compile/check error (exit 1) with a migration hint/patch. Research resolved the mechanism as a versioned deprecation registry enforced by `kardio check`, generated/template version markers, manifest-gated regeneration, and Blood's `blood rewrite --to/--from` migration model as precedent.
- **D-33:** DOCS-01 reconciliation runs after TOOL-01 and before runtime API implementation: update `docs/SPEC.md`, `docs/CLI.md`, `README.md`, root `ROADMAP.md`, `templates/*`, and `.planning/*` for the DOCS-01 items (admin contract, `kardio.Mail`/`MailError`, SPEC §4.3 `fails`, `kardio sync` browser-client scope/paths, `base_url`, `[admin]`, capability/profile keys, prod `channels.adapter = "postgres"`, TLS override, WASM naming, scope-aware `check`, research links) and the decisions in this file. This includes correcting `templates/SKILLS.md` and its byte-identical mirror in `src/cli/templates.blood`: `kardio gen auth` turns on login served by the library and ejects single screens with `--eject`, rather than scaffolding app-owned auth code. — **Reversibility:** costly — docs/templates/schemas are the contract later code and generators implement.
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

### Deferred Ideas (OUT OF SCOPE)
- Full `kardio.Hub`: PostgreSQL `LISTEN/NOTIFY` adapter, presence, authorization hooks, reliability limits/catch-up cursors, outbox-backed critical events, browser client, notifications — Phase 9 (HUB-01..05, NOTIF-01); Phase 2 keeps only minimal in-process typed Hub core.
- Fullstack `app/assets/` fingerprinting/build pipeline, asset embedding, and `kardio.Storage` upload storage service — Phase 5 (WEB-02, FILE-01..03).
- Persistent DB-backed session store, full login/access-rules/auth flows (including library-served `gen auth` + `--eject`), CRYPTO-02, AUTH-01..08, AUTHZ-01..06 — Phase 6; key rotation with previous keys and encrypted-field wrapper remain Phase 5 (SEC-03).
- OTLP export/trace propagation across jobs/mail/hub — Phase 7 (OBS-02); Phase 2 keeps the telemetry contract pluggable.
- Redis/events/message brokers — Phase 8; microservices — Phase 11; SQL/schema/migration checks and typed model operations — Phase 3.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HTTP-01 | `kardio.Http` is the default server layer over Blood `pkg/http`, binding `127.0.0.1` or Unix socket by default; `kardio.Http.Memory` exercises same routes in memory with no Docker, ports, or network | `pkg/http` `BoundServer.bind`/`bind_unix`, `serve_on`, `Exchange`, `call_exchange`/`TestServer` verified in Blood 0.0.24 signatures; `kardio.Http` wraps `pkg/http` types in `kardio`-owned API; Memory runs the same `Exchange`/router/middleware pipeline over `http.call_exchange`/`TestServer`, with abstraction gap for `TestServer` SSE/Upgrade semantics documented in Architecture Patterns and Open Questions. |
| HTTP-02 | `app/routes.blood` is the only route table; `kardio check` rejects duplicate/unreferenced actions, handlers without routes, and routes pointing at undeclared actions | Existing `own_checks` covers duplicate/unknown-handler checks; extend parser/lowering for `group`, middleware order, streams; extend checks for channels/handlers under `app/channels/`, groups, health duplicates, and generated route-table drift. Exact current gaps cited from `src/cli/checks.blood`, `parse.blood`, `analysis.blood`. |
| HTTP-03 | `kardio check` lowers route table to plain compile-time dispatch tables, no runtime parser; headers/path params/body slices reach handlers as borrowed `view str`/`view [u8]` without extra allocation | `pkg/http` `RouterBuilder`/`Router` compiled trie verified; pattern syntax is `{param}`, inline affix, `*catch-all` (not `:param`); generated dispatch tables + `kardio.Routes` service; zero-copy `view [u8]` body/path slices available via `http.Request.path()/query()/body_bytes()` and `req.params` spans, but `pkg/http` exposes no public `[u8] -> view str` conversion and `Request.header/param` return owned `str` — concrete constraint and open question documented. |
| HTTP-04 | Handlers accept typed bodies via `kardio.Json<T>` and return 201 via `kardio.Created<T>`; decode failures go through validation boundary returning `kardio.ValidationError` instead of trapping | `std.json.decode_bytes<T>` (0.0.24) verified; probe confirmed `std.json.decode<User>` with refined `Email` field returns `std.json.Bad` instead of trapping, while `Email.check(s)` is still refused (`unsupported_type`); map `Bad.field/expected/found/at` to `kardio.ValidationError` and 422 problem; lower typed extractors and generated rejection tests. |
| HTTP-05 | Middleware declared in `app/routes.blood` around route groups applies to group's routes, never ad hoc in handlers | Current parser handles nested `middleware "name"` but `analysis.blood`/`lower.blood` alphabetically sort middleware and `StreamDecl` drops middleware; rewrite to preserve declaration order outer→inner, add `group "/prefix"` grammar, `app/middleware/<name>.blood` modules, `kardio.Next` continuation protocol (function-pointer continuation pattern recommended), and `kardio check` validation of modules/order/misplaced usage. |
| HTTP-06 | HTTP requests execute in structured scopes; dropping client connection cancels request scope and child tasks, including in-flight `needs` calls | `std.tasks.scope`/`fork`/`CancelSource`/`CancelToken`/`with_timeout` verified in 0.0.24; `pkg/http` `RequestMeta` exposes `cancelled` and `Exchange.on_close`/worker `PeerClosed` lifecycle; per-request `CancelSource` registry shared between `WorkerLane` and `Exchange.on_close` recommended; caveat: cancellation only propagates through cancellation-aware `needs` (Net/Poll/cancellable adapters). |
| HTTP-07 | One process with sharded non-blocking `pkg/http` reactors (SO_REUSEPORT), bounded `PoolTasks` worker pool from `[server] workers` (`auto` = logical cores), `max_conns`, `max_in_flight`, `drain_ms`; generated app starts with no bootstrap code; handlers sync in request scopes; overload returns 503 + `Retry-After`; SIGTERM/INT drains within `drain_ms`; same routes via `Http.Memory` | Wave-0 gap: `http.serve_exchange`/`BoundServer.run` are single-reactor; `serve_sharded_until` is generic over `Handler` only (no `Exchange` SSE/Upgrade/WorkerLane). Documented per-shard `Exchange` tasks + SO_REUSEPORT binding + shared worker broker/`OffloadGate` + shard signal/drain design; `http.OffloadGate`/`Overload`/`write_overloaded_503` verified, `ServerHandle`/`BoundServer`/`SignalWatcher` verified; must prototype worker-lane and shard startup. |
| HTTP-08 | Every service reachable from handler on worker thread is `shareable service` with thread-safe state; `kardio.Db`, `Queue`, `Hub` (and Memory/Inline layers) shareable; `kardio check` rejects non-shareable worker effects; `Env`/`sql.Db` not exposed in handler needs | Blood 0.0.24 `shareable service`/layer constraints verified (`std.sys.Clock/Fs/Net/Random` shareable; `sql.Db`, `std.sys.Env` non-shareable); `http.WorkerHandler`/`SseHub` are shareable services; `kardio` runtime services must use `Shared`/`Mutex`/`Atomic`/`Channel`; add check rule for worker-reachable `needs`; env read at startup only (D-29). |
| HTTP-09 | Sessions, flash, CSRF explicit request primitives (no ambient globals): `SessionStore` server/cookie stores, rotation, revocation, secure flags; CSRF token + Origin/Sec-Fetch-Site checks; fixed clock/layers in tests | Design `kardio.SessionStore` shareable service + `SessionStore.Memory` using `Clock`/`Crypto`/`Random` services; `kardio.Session` explicit param + commit-on-response; CSRF via per-session CSPRNG token, `std.crypto.ct_eq`, `Origin`/`Sec-Fetch-Site` middleware, `http.Cookie` parsing/formatting; deterministic tests with Clock.Fixed/Random.Fixed; `http.CookieOptions` defaults verified. |
| HTTP-10 | HTTP robustness defaults: header/request-line caps, body caps with Buffer/Spool/Pipe/Worker plans and temp cleanup, idle/write timeouts, compression/inflate limits, HTTP/2 stream caps, WebSocket frame/message limits, slow-client protection | `pkg/http` 0.0.24 `Config` `max_head=MAX_HEAD(8192)`, `max_headers=MAX_HEADERS(32)`, `max_body=1048576`, `idle_ms=60000`, `write_ms=30000`, `linger_ms=2000`, `H2Config`, `SseConfig`, `OffloadOptions`, `WsDecode` APIs verified; gaps: `CompletedBody.Spooled` not produced in 0.0.24 and no multipart parser, H2 server is separate `H2Socket`; recommend config mapping + `kardio` body/upload/store layer + WebSocket server frame state machine using `http.ws_decode_frame`/`ws_encode_frame`. |
| HTTP-11 | Handler `fails` map deterministically to statuses + RFC 9457 `problem+json` (HTML pages fullstack); content negotiation JSON/HTML/Markdown for typed structures; stable codes; no stack traces in prod | Canonical map implemented in kardio lowering/runtime; `http.Response.problem_json` + `@std.Json(flatten: true)` extension body verified; `http.ProblemPolicy` production/development verified; need Kardio `Accept` negotiator (no pkg/http server Accept parser), error-code table, HTML error renderer (fullstack), production/test sanitization; `Created<T>` 201 mapping. |
| HTTP-12 | Security baseline middleware: CSP nonces, standard security headers, CORS allowlists, trusted-proxy/client-IP and Host/Origin validation; secure defaults, explicit config, `check --deploy` patch hints | `pkg/http` `CorsConfig`/`cors_preflight`/`apply_cors` verified fail-closed defaults (`allow_origins=[]`); config/profile merge + Host/Origin/trusted proxy checks in kardio middleware/runtime; `check --deploy` error/warning policy; OWASP CSP/headers guidance cited; patch generation existing `make_verified_patch`/`toml` edit helpers reuse. |
| HTTP-13 | Multipart/streaming upload transport + static asset delivery: size/MIME limits, cancellation/cleanup on disconnect, fingerprinted asset manifest, Range, precompressed variants, SRI metadata | `http.open_static_file`/`serve_file`/`FileOptions` (`SymlinkPolicy`, Range, ETag, precompressed? check) and `http.parse_byte_range`/`check_conditions` verified; no multipart parser in `pkg/http` 0.0.24; plan `kardio` multipart parser over bounded body views + `BodyStore`/spool cleanup, manifest `schemas/assets.schema.json` + `.kardio/assets.json` loader, `Http.Memory` test coverage. |
| CRYPTO-01 | `kardio.Crypto` narrow `shareable service` over `std.crypto`: Argon2id, CSPRNG, HMAC/HKDF, AES-GCM/ChaCha20-Poly1305, constant-time compare, key derivation/rotation; no custom algorithms; secrets loaded at startup; deterministic `Crypto.Memory` via `provide` | Exact `std.crypto` signatures verified in 0.0.24 (`argon2id`, `Argon2Params`, `aes_gcm_*`, `chacha20_poly1305_*`, `hmac_sha256`, `hkdf_sha256_*`, `sha256`, `ct_eq`, `Secret`, `Wipe`, `SipKey.random`), plus `std.sys.Random.bytes`; OWASP Argon2id minimum (19 MiB, t=2, p=1) cited; design `Crypto` layer state/secrets + deterministic `Crypto.Memory`; note `std.crypto` unaudited warning. |
| HEALTH-01 | `kardio.Http` exposes `/health/live` (no deps, 200 while serving) and `/health/ready` (200/503, `no-store`, protected details), false while draining; work in memory tests | Built-in route registration in generated/lowered route table with reserved ids + duplicate rejection; `kardio.Health` check registry (later layers register; memory test can fail/delay); pair with drain state; `TestServer`/`Http.Memory` test paths; open detail protection mechanism. |
| OBS-01 | `kardio.Telemetry` core: structured logs/events with request/trace IDs, redaction of secrets/cookies, typed spans/counters, JSON/pretty sinks; no secret values in errors/logs | `std.log.SpanContext`/`TraceId`/`SpanId` APIs in 0.0.24, `http.RequestMeta.trace` type, `std.log` field model; design shareable `Telemetry` service with deterministic sinks, redaction allowlist, auto request lifecycle events; `X-Request-ID` generation/sanitization and trusted-proxy `traceparent` inheritance; `ProblemPolicy` sanitized errors. |
| RT-01 | WebSocket channels declared in `app/routes.blood`, per-connection state and explicit `needs`/`fails`; `kardio check` rejects channel without model spec when `channels` realtime | `app/channels/<name>.blood` module contract (`State`, `ClientEvent`/`ServerEvent` enums, `connect/handle_event/disconnect`), parser/lowering additions for channel lifecycle metadata; `kardio check` template/body-version + companion spec presence/type binding using `pkg/verify` symbols; current generator writes placeholder action — replace. |
| RT-02 | Channel connections use structured request/connection scopes so disconnects cancel in-flight channel work and propagate cancellation to `needs` calls | Per-connection `CancelSource`/`scope`; upgrade handshake runs middleware; detached connection feed/socket loop; cancel on close/drain; reconnect safe; compose with `http.Exchange.on_upgrade`/`DetachedConn` and `std.tasks.scope`; prototype needed for realtime multiplexer and worker dispatch. |
| RT-03 | SSE first-class typed route kind in `app/routes.blood` over `pkg/http` SSE (`Outcome.Sse`, `SseWriter`, `SseHub`) with `kardio.Hub` fan-out, heartbeats, message limits, bounded queues, slow-consumer disconnects; WebSocket upgrades use `DetachedConn` connection scope; idle SSE/WS connections do not hold request workers | `http.Outcome.Sse`/`SseConfig`/`SseWriter`/`SseHub`/`Reactor` paths and `DetachedConn` ownership verified; `Hub.Memory` registry-backed multi-shard SseHub bridge recommended; descriptor constructors/topic keys; heartbeats via `SseConfig.heartbeat_ms` (0 disables) and `Exchange`/Reactor lifecycle; realtime I/O loop outside worker pool. |
| DOCS-01 | Before runtime implementation reconcile `docs/SPEC.md`, `docs/CLI.md`, `README.md`, root `ROADMAP.md`, `.planning/*`, `templates/*` for admin contract, `kardio.Mail`/`MailError`, SPEC §4.3 `fails`, `kardio sync` browser-client scope/paths, `base_url`, `[admin]`, capability/profile keys, prod `channels.adapter = "postgres"`, TLS override, WASM naming, scope-aware `check`, research links, and library-served auth + `--eject` wording in `templates/SKILLS.md`/embedded mirror | Runs after TOOL-01 and before runtime API work (D-33); exact reconciliation checklist surfaced from CONTEXT D-33, current `docs/SPEC.md`, `docs/CLI.md`, `templates/kardio.toml`, `.planning/ROADMAP.md`; must update `templates/SKILLS.md` + `src/cli/templates.blood` embedded mirror + drift test (`templates_tests.blood`), schema version contracts, root ROADMAP staleness, and link research report from affected docs. |
| DX-01 | Route/channel/stream entry names only method/kind, path, handler; parameters/result/needs/fails written once in handler/module and read by all tools | Exact syntax and legacy migration in D-34/Pattern 3a: `get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`; parser/analysis/lower/check/gen/map/sync/templates read handler signatures; legacy `@kardio.*` inline-signature declarations are error diagnostics with verified patches; schema changes only if unavoidable (`schema_version` bump otherwise). |
| TOOL-01 | Kardio, templates, CI, fixtures and docs target Blood 0.0.24 before Phase 3 | First separate plan of Phase 2 (D-35): repo copy on 0.0.24 passes 193/193 tests, check, lint after `blood pkg update`; `blood rewrite` reports no source edits; update `package.lock`/manifest/grants, `.github/actions/setup-blood/action.yml`, fixture locks, version hints/docs/AGENTS paths, lint JSON consumers; see Blood 0.0.24 Evaluation and Migration. |
</phase_requirements>

## Project Constraints (from AGENTS.md)

- Before editing Blood code, read Blood's built-in skill (`~/.blood/toolchains/v0.0.24/share/skill/SKILL.md` after TOOL-01; AGENTS currently still points at v0.0.23 until that migration) and/or run `blood guide language|effects|testing`; the skill is the language/API authority for this repo. `[VERIFIED: AGENTS.md:9-11]`
- Judge every feature by how much code the app author writes: state each fact once, derive the rest at build time, let any piece be inspected/overridden, and make performance-costing conveniences opt-in (`docs/SPEC.md` §2.0). `[VERIFIED: AGENTS.md:17-19; d7f2e09]`
- Keep one canonical style: explicit `needs`/`fails`, validation through `where` refinements, services/layers instead of global state, tests through `provide { ... }`. `[VERIFIED: AGENTS.md:17-18]`
- Do not put `@kardio.*` or `@derive(kardio.Table)` in `src/`; those are target-surface examples in docs only. Blood 0.0.23/0.0.24 supports package-defined derives (`@deriver`), but derive-vs-codegen for `kardio.Table` remains open; do not switch without approval. `[VERIFIED: AGENTS.md:19-21]`
- JSON schemas in `schemas/` are stable contracts; bump `schema_version` for breaking changes. `[VERIFIED: AGENTS.md:22]`
- Keep docs in step in the same commit: CLI/flags/exit/output changes require `docs/CLI.md`, `README.md`, `templates/SKILLS.md`, `schemas/`; public API/syntax/layout require `README.md`, `docs/SPEC.md`, templates and tests; feature status requires `README.md`, `ROADMAP.md`, `templates/SKILLS.md`; Blood limitation changes require `docs/IMPLEMENTATION-NOTES.md` and `AGENTS.md`; all require `site/src/content/docs/`, `site/src/data/status.ts`, `npm run record` in `site/`, and `CHANGELOG.md` once it exists. `[VERIFIED: AGENTS.md:24-35]`
- Never describe planned behavior as working; label it planned. Code examples in docs must pass `blood check`. Prefer generating over hand-editing; `npm run record` refreshes demos, site build writes `llms.txt`, `kardio sync` fills GENERATED blocks; say so if a surface needs no change. `[VERIFIED: AGENTS.md:37-40]`
- Verify with `blood check`, `blood test`, `blood lint`; all three must pass and `blood lint` should report 0 findings before a commit. `[VERIFIED: AGENTS.md:42-50]`
- Research-phase constraint: no source edits; only this `02-RESEARCH.md` is written. (Toolchain probe copies and archives live under `/tmp/opencode`.)

## Summary

Phase 2 is implementable on the installed Blood toolchain, but the implementation must not assume `pkg/http` alone supplies the multi-core runtime that D-19/D-23/HTTP-07/RT-03 require. The genuine `pkg/http` primitives are strong and verified: compiled `RouterBuilder`/`Router` matching, HTTP/1.1 connection parser with limits, `http.Exchange` with `Outcome.Reply/Sse/Upgrade/Pull/Pipe`, `SseHub`/`SseWriter`/SSE framing, WebSocket handshake and frame codecs, `BoundServer`/`ServerHandle`/`SignalWatcher`, `OffloadGate`/`WorkerPool`, and `TestServer`/`call_exchange`. However, `http.Exchange` is non-`shareable`, `serve_exchange`/`BoundServer.run` are single-reactor, `serve_sharded_until` is generic over the Rung-1 `Handler` only (not `Exchange`), and the built-in `SseHub.Memory` and `WorkerPool` enforce single-reactor ownership. Phase 2 therefore needs a Kardio runtime seam around `pkg/http`: per-shard `http.Exchange` layers plus shareable `kardio.Routes`/routing metadata, a multi-reactor worker-lane broker (or a documented per-shard worker pool trade-off), a Hub-backed multi-shard SSE adapter, a realtime connection multiplexer for detached WebSockets, and a `Http.Memory` path that reuses the same dispatch/middleware/extraction/error pipeline.

The toolchain target should move from Blood 0.0.23 to **Blood 0.0.24**. Both toolchains are now present under `~/.blood/toolchains` (with 0.0.24 as the current default), and a copy of this repository passes `blood check`, `blood test` (193/193), and `blood lint --json` (0 findings) on 0.0.24 after `blood pkg update` moves the lock to the v0.0.24 tag; `blood rewrite --to 0.0.24 --from 0.0.23` reports no required source edits. 0.0.24 adds the directly relevant `http.Config.max_head`/`max_headers` fields, moves trace context to `std.log.SpanContext`, and tightens ownership/borrow rules that generated extractors must respect. The remaining repo changes are mechanical (lockfile, version strings, emitted data examples, docs/templates), not architectural.

For bootstrap and compatibility, the research recommends a **generated, immutable entry (`app/generated/server.blood`) plus one user-owned extension module (`app/startup.blood`) and an explicit custom-entry opt-out**; configuration remains the primary customization surface. Deprecation should be a versioned registry enforced by `kardio check` (warnings exit 0; removed/already-deprecated usage errors exit 1 with migration hint/patch), with generated/template version markers, manifest-gated regeneration, and Blood's `blood rewrite --to/--from` migration model (`57` `.Rename` + `78` `.Note` rules in 0.0.24) as the upstream precedent. Wave 0 must prototype the multi-reactor worker lane/SSE bridge, resolve generated-app `kardio` dependency resolution (workspace fixture vs published Git tag), and settle the missing `pkg/http` spool/multipart transport and `Accept` negotiation pieces before locking the first runtime plan.

**TOOL-01 sequencing (D-35):** the Blood 0.0.24 migration is the first separate Phase 2 plan, before DOCS-01 and all runtime work. It updates `package.lock`/`package.blood` deps and grants, `.github/actions/setup-blood/action.yml` (`VERSION: 0.0.24` with the release archive SHA-256), fixture locks, hardcoded 0.0.23 hints/tests/templates, `blood lint --json` consumers, and docs/AGENTS paths. Acceptance gates: `blood rewrite --to 0.0.24 --from 0.0.23 --json` reports no needed source rewrites, `blood check` passes, `blood test` passes on 0.0.24, and `blood lint --json` reports 0 findings.

**Primary recommendation:** Target Blood 0.0.24; build Kardio's public runtime behind `kardio`-owned shareable services and wrapper types (`Routes`, `HttpRequest`/`Response`/`Outcome`, `Hub`, `Crypto`, `SessionStore`, `Telemetry`, `Health`) with per-shard `pkg/http` Exchange adapters and generated dispatch/middleware/channel code, keep `pkg/http` an implementation detail, and gate the phase with deterministic `Http.Memory`/`Crypto.Memory`/`SessionStore.Memory`/`Hub.Memory` + `pkg/verify` channel specs and generated-app `blood check/test/lint` runs.

## Blood v0.0.24 Evaluation and Migration

### Availability and toolchain state (verified 2026-12-26)

- The machine contains `~/.blood/toolchains/v0.0.23` and `~/.blood/toolchains/v0.0.24`; `blood --version` reports `blood 0.0.24 (store vintage #e480e909)` and `blood toolchain list` prints `0.0.23` plus `* 0.0.24 (default)`. `[VERIFIED: local blood --version / blood toolchain list probe 2026-12-26]`
- Earlier in the session only `v0.0.23` was present and `blood --version` was 0.0.23; the 0.0.24 toolchain became installed/default while the release research ran. The repository's committed `package.lock` was **not** edited and still pins `toml`/`diff` to the v0.0.23 tag commit `f3fc22cb0beab5bef698feaf274a7d472deb61af`; running the now-default 0.0.24 binary in the unchanged repo fails with `package.lock: \`diff\` exceeds its package.blood edge: the ref pin (expected refs/tags/v0.0.24 for toolchain 0.0.24; run blood pkg update)`. `[VERIFIED: repo package.lock read; local 0.0.24 probe]`
- The official release (`https://github.com/anomalyco/blood/releases/tag/v0.0.24`, released 2026-12-26, commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`) was downloaded to `/tmp/opencode/blood024` for isolated testing. The Linux x86_64 archive SHA-256 matched the release asset checksum `e17a873659d8efbc8b772a50fdfda5d4caa34918f03d69b7bbc519028aceda94`; extracted binary reports `blood 0.0.24 (store vintage #e480e909)`. `[VERIFIED: GitHub release assets + sha256sum + /tmp/opencode/blood024/tc/blood --version]`

### Recommendation: target 0.0.24 (not 0.0.23)

Target **Blood 0.0.24** for Phase 2 and update the repo lock/docs/tests accordingly. Evidence:

1. **`http.Config` gains header-limit fields required by D-19/HTTP-10.** In 0.0.24 `pkg/http`'s `http.Config` is `struct http.Config { max_body: u64 = 1048576, max_chunked_wire: u64 = 0, max_head: u64 = MAX_HEAD, max_headers: u64 = MAX_HEADERS, idle_ms: u64 = 60000, read_progress_ms: u64 = 0, write_ms: u64 = 30000, linger_ms: u64 = 2000, linger_max_bytes: u64 = 0, max_requests: u64 = 0, queue_at_cap: bool = false }`, with `MAX_HEAD = 8192`, `MAX_HEADERS = 32`, `MAX_CONNS = 10000`. In 0.0.23 the corresponding fields were only constants/`ConnLimits`; 0.0.24 allows the `[server.limits]` mapping to set per-server header caps directly. `[VERIFIED: blood 0.0.24 pkg.sig + pkg/http/app/router.blood; release api-diff]`
2. **Trace API alignment for OBS-01/D-24/D-25.** 0.0.24 moves trace context from `http.TraceContext` (removed/renamed) to `std.log.SpanContext`; `http.RequestMeta.trace` is now `Option<std.log.SpanContext>`, and `std.log.SpanContext.parse_traceparent(raw: [u8]) -> Option<SpanContext>`, `to_traceparent()`, `to_traceparent_bytes()`, `child(SpanContext, SpanId) -> SpanContext`, `std.log.TraceId`/`SpanId` constructors exist. Kardio's telemetry/trace IDs should use this contract from day one. `[VERIFIED: blood 0.0.24 pkg.sig/std.sig; release UPGRADE.md + migration file]`
3. **Upstream bug/security fixes** include HTTP/2 late-reset handling, TLS/X.509 fixes, `std.compress`/`std.sys` changes, and the 0.0.24 ownership hardening; staying on 0.0.23 would leave those out and then require a second migration. `[CITED: https://github.com/anomalyco/blood/releases/tag/v0.0.24]`
4. **Migration cost is low and verified in a copy.** In `/tmp/opencode/kardio024` (repository copy), `BLOOD_TOOLCHAIN=local blood pkg update` updated `diff` and `toml` locks from v0.0.23 commit `f3fc22...` to v0.0.24 commit `41b020de0f82`; `blood check` reported `ok: check`; `blood test` reported `passed=193 failed=0 skipped=0 refused=0`; `blood lint --json` printed `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`; `blood rewrite --to 0.0.24 --from 0.0.23 --json` printed `{"ok":true,"from":"0.0.23","to":"0.0.24","migrations":["to-0.0.24.blood"],"applied":false,"files_scanned":43,"files":[]}`. `[VERIFIED: /tmp/opencode/kardio024 copy probes]`
5. **Compiler JSON consumed by Phase 1 remains compatible on 0.0.24** in the probed shapes: `blood check --json` still has `ok`/`diagnostics`; `blood map --json --outline/--deps` still has the outline/deps/module fields; `blood test --json` still has `ok`, `exit_code`, `picked`, `passed`, `failed`, `skipped`, `choices` (with extra fields ignored by `BloodChoice`) and `refusals`. `blood lint --json` is the only consumed-adjacent format that changed (`schema_version: 1` + `findings`, no `diagnostics`). `[VERIFIED: local 0.0.23 vs 0.0.24 probe JSON keys]`

### 0.0.24 breaking changes that affect Phase 2 design

- **Ownership/borrows/read-only slices:** "taking an owning/linear part from a borrowed value needs `.clone()`; writing through a returned read-only slice/cut is refused (use `.view_of_mut()`); generic `mut` root clones keep wrapped views read-only." Generated extractors must clone/own whenever a handler stores a value; borrowed views live only for the call; generated parameter writers must not mutate read-only request slices. `[CITED: https://github.com/anomalyco/blood/releases/tag/v0.0.24]`
- **Raw `std.tasks.Tasks` lifecycle ops restricted:** release notes say raw `std.tasks.Tasks` lifecycle ops require `std`/compiler or a local `ffi` package with `needs { std.Unsafe }`; `blood guide concurrency` still documents `scope {}`, `fork {}`, `with_timeout`, `all`/`race`, `CancelSource`/`CancelToken` as the user-facing API. Kardio must use the high-level scope/fork/cancellation syntax (as `pkg/http` does) and never call raw `scope_enter`/`scope_exit`/`fork`/`join_raw`. `[CITED: https://github.com/anomalyco/blood/releases/tag/v0.0.24; /tmp/opencode/blood024/tc/blood guide concurrency]`
- **External derives / grants:** "external `@derive` wrappers calling another helper with `needs` require a grant" and default/layer-step calls are bounded by writer package grants. The `kardio` package and generated apps must declare `Dep` caps/grants honestly (see Standard Stack); avoid `@derive` wrappers that call host-needing helpers without grants. `[CITED: https://github.com/anomalyco/blood/releases/tag/v0.0.24]`
- **`pkg/http` removals:** `http.Pool` / `http.FetchRequest` / `http.FetchReply` / `http.FETCH_*` / `http.from_fetch_headers` are removed in 0.0.24; redirect callers match `http.RequestError` variants. Kardio Phase 2 server/channel runtime does not use those client helpers; if any generated client is added later, target the 0.0.24 `http.Client`/`ClientRequest`/`ClientReactorConfig` surface. `[VERIFIED: /tmp/opencode/blood024/api-diff.txt; migration to-0.0.24.blood]`
- **`std.log` trace types:** `std.log.TraceId`/`SpanId` have private fields and non-zero invariant; use `from_u64s`/`from_bytes`/`from_hex` (returning `Option`) and `to_bytes`/`to_hex`/`as_u64`; `std.log.SpanContext` includes `is_remote` and parses W3C traceparent from `[u8]`. Duplicate `traceparent` headers yield `.None` in the 0.0.24 `http` parser per migration notes. `[CITED: migration to-0.0.24.blood; /tmp/opencode/blood024/sigs/std.sig]`
- **`--frozen`:** now means `--locked` + `--offline` with caching; use `--read-only-store` for read-only store. Not central to Phase 2, but CI scripts/docs must use current semantics. `[CITED: https://github.com/anomalyco/blood/releases/tag/v0.0.24]`
- **`blood lint`:** `--json` replaces `diagnostics` with `schema_version: 1` + `findings`; unknown `blood-lint.json` keys exit 2; `is_and_fallthrough` retired. `kardio` does not yet invoke `blood lint`, but `kardio ci` (Phase 7) and deprecation tooling must consume `findings`. `[VERIFIED: release notes + local lint probe]`

### Upgrade/migration steps and repo implications

1. Install/ensure Blood 0.0.24 (`blood toolchain install 0.0.24` or release archive; already present locally as default). Update `AGENTS.md`, `docs/IMPLEMENTATION-NOTES.md`, `docs/SPEC.md`, `README.md`, `.planning/PROJECT.md`, `.planning/ROADMAP.md`, root `ROADMAP.md`, and site/content/status references from 0.0.23 to 0.0.24 where they describe the target toolchain.
2. In the repo (after planning): run `BLOOD_TOOLCHAIN=local blood pkg update` (or `BLOOD_TOOLCHAIN=local` on older pins) to update `package.lock` (`toml`, `diff` to v0.0.24 commit `41b020de...`); update `tests/fixtures/verify_app/package.lock` and any fixture locks pinned to v0.0.23 the same way, or pin fixture runs explicitly.
3. Run `blood rewrite --to 0.0.24 --from 0.0.23` (preview) and `--apply --allow-dirty` only if files appear. On the current repo tree the preview returned `files: []`; the known locked-repo caveat is that `blood pkg update` dirties `package.lock`, so `--allow-dirty` (or commit the lock first) is required for `--apply`. Release notes also warn that locally vendored `pkg/*` workspace members are skipped by rewrite (not applicable here; deps are locked `.Blood`). `[CITED: release notes UPGRADE section; verified dry-run]`
4. Update hardcoded version hints/tests (mechanical, all currently `0.0.23`): `src/cli/tools.blood:142` (`Install Blood 0.0.23...`), `src/cli/new_tests.blood:456`, `src/cli/contract_tests.blood` lines 44/85/114/129/260, `src/cli/check_tests.blood:222`, and lowering doc comments `src/cli/lower.blood` (`Blood 0.0.23`). Prefer a single version constant/helper (e.g. `SUPPORTED_BLOOD_VERSION`) sourced in one place so future bumps are contained. Test expectations must change in lockstep.
5. Update `docs/IMPLEMENTATION-NOTES.md`: targeted version, observed `blood test --json`/`blood lint --json` shapes on 0.0.24, API differences (`http.Config.max_head/max_headers`, `http.RequestMeta.trace: Option<std.log.SpanContext>`, `std.log` trace IDs, `http.Pool`/`FetchRequest` removal, raw `Tasks` lifecycle restriction, ownership rules).
6. `blood lint --json` consumers (future `kardio ci`): decode `{schema_version, count, errors, warnings, advice, findings}` and exit semantics; do not keep parsing `diagnostics` from lint. `blood check`/`map`/`test` Phase 1 normalizers need only fixture/lock updates, not structural changes (probed shapes compatible).
7. Do not add `toolchain: "0.0.24"` to generated `package.blood` by default: Blood refuses auto-download in CI/agents without a terminal; document requiring 0.0.24 and let teams use `blood toolchain use 0.0.24`/`BLOOD_TOOLCHAIN`. (Assumption; test the exact auto-download behavior before changing template.)

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| HTTP/1.1 connection parsing, framing, timeouts, header/body caps, SO_REUSEPORT listeners | Reactor / transport (`pkg/http` `Reactor`/`Config`/`BoundServer`/`SocketTransport`) | API runtime (`kardio.Http` config/profile mapping) | `pkg/http` is the zero-copy parser/framer and owns framing ambiguity, deadlines and limits; Kardio only maps profile/config and wires listeners/signals. |
| Route table compilation and dispatch | Compile-time lowering (`kardio check`/`gen` → generated `app/generated/routes.blood` + `kardio.Routes` service) | `pkg/http` compiled `Router` (`RouterBuilder`) | DX-01 keeps `app/routes.blood` as the sole route table with method/kind + path + handler only and reads the handler contract from the handler function; route tree must be lowered into concrete tables/switch adapters, never parsed at runtime. Blood does support `@derive` on plain functions (e.g. `pkg/http` `Route`), but Kardio's locked single route table remains the canonical surface. |
| Typed request extraction, validation and response shaping | API runtime (`kardio` package extractors + generated per-route adapters) | Handler action modules (`app/actions/`) | Handlers stay ordinary synchronous Blood functions with typed parameters; lowering owns decoding/ValidationError/`Created<T>`/content negotiation plumbing. |
| Middleware groups and request pipeline | API runtime (`app/middleware/<name>.blood`, generated chains, security/session/CSRF middleware) | Reactor pre-body `Exchange.check_head` | Middleware must be explicit effect-bearing modules composed by route table order; handshake/stream-open middleware runs in exchange/connection boundary. |
| Sessions, flash, CSRF, cookies | API runtime (`kardio.SessionStore`, `kardio.Session`, CSRF service) | Browser client / proxy (cookie transport, Origin/Sec-Fetch-Site headers) | Session values and token verification are server state; cookie flags/transport are client/proxy concerns; no ambient session. |
| Security headers, CSP nonces, CORS, Host/Origin, trusted proxy/client IP | API runtime (`kardio` security middleware + config/profile) | Edge proxy/CDN (TLS, HSTS, real client IP header) | Server owns response headers/allowlists; proxy supplies trusted forwarding only from configured CIDRs. |
| Cryptography and secret resolution | API runtime (`kardio.Crypto` shareable adapter over `std.crypto`, startup secret refs) | Compiler/stdlib (`std.crypto`, `std.sys.Random`); OS/credential source at startup | No custom crypto; key material loaded once into layer state; handlers declare `needs` rather than reading env. |
| Health/liveness/readiness and drain | API runtime (`kardio.Http` built-in routes + `kardio.Health` registry + drain state) | Reactor (`ServerHandle`/`BoundServer` drain + signal watcher), proxy/orchestrator probes | Liveness is process/runtime serving state; readiness combines drain flag and registered dependency checks. |
| Structured telemetry, request/trace IDs, redaction | API runtime (`kardio.Telemetry` shareable service + runtime auto-events) | Reactor `RequestMeta` context, proxy `traceparent`, future OTLP exporter (Phase 7) | Request IDs/traces are created/validated at boundary; events are structured and redacted before any sink; no ambient logger in handlers. |
| SSE streams and fan-out | Reactor stream writer (`Outcome.Sse`/`SseWriter`/`SseConfig`) | API runtime `kardio.Hub`/Hub-backed `SseHub` adapter; browser EventSource client (Phase 9) | Reactor owns wire flushing/backpressure/close; Hub owns topic subscriptions/fan-out; handler returns descriptor and finishes. |
| WebSocket upgrade and channel lifecycle | Reactor upgrade detach (`Outcome.Upgrade`/`DetachedConn`) | API runtime realtime multiplexer + generated channel adapters + action lifecycle handlers | Reactor flushes 101 and hands off fd+buffered bytes; runtime owns connection state/worker dispatch/cancellation; handlers own state machine. |
| Multipart/upload/body-plan transport | API runtime upload parser + body store; `pkg/http` body plans/buffering | Filesystem/Storage adapter (Phase 5) | `pkg/http` supplies framing/plan caps; no multipart parser exists in 0.0.24, so Kardio owns parsing/limits/cleanup and manifest/storage boundary. |
| Static asset delivery | API runtime asset manifest + `pkg/http` `open_static_file`/`serve_file` conditional/Range helpers | CDN/proxy cache (Phase 5 build pipeline) | Manifest maps logical paths to fingerprinted variants; pkg/http serves bytes/Range/ETag; no directory scans per request. |
| In-process typed Hub broadcast | API runtime (`kardio.Hub` + `Hub.Memory` shareable service) | Future `Hub.Postgres`/`LISTEN/NOTIFY` (Phase 9) | Typed topics/subscribe/broadcast are framework service contracts; Phase 2 keeps only deterministic in-process core. |

## Standard Stack

This is a Blood package/stdlib project. There is no npm/pip/crates dependency stack; the equivalent of "Standard Stack" is the pinned Blood toolchain, first-party Blood packages, and stdlib modules.

### Core

| Library / Component | Version | Purpose | Why Standard |
|---------------------|---------|---------|--------------|
| Blood toolchain (`blood` CLI/compiler) | **0.0.24** (release commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`; asset SHA-256 verified) | Compiles/checks/tests/lints `kardio` and generated apps; `blood rewrite` migration | Current release; 0.0.24 installed alongside 0.0.23 and currently default in `~/.blood`; adds config/API needed by Phase 2; repo copy passes check/test/lint after lock update. `[VERIFIED: local toolchain + release assets]` |
| `kardio` package (`package.blood`, namespace `kardio`) | `0.1.0` (repo); target entry `kardio.cli.main` | Framework library + CLI currently in `src/` | Existing package; Phase 2 adds `kardio.Http`/`Crypto`/`SessionStore`/`Telemetry`/`Health`/`Hub` public surfaces; keep CLI modules and compiler/package contracts. `[VERIFIED: package.blood + src/]` |
| `pkg/http` (Blood first-party package, `namespace http`) | v0.0.24 tag (locked in `package.lock`) | HTTP/1.1 + HTTP/2 client/server, routing, cookies/forms, SSE, WebSocket codecs, `ProblemDetails`, static file helpers | Verified API in installed 0.0.24; `caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]`; deps `html`, `schedule`, `tls`, `tls.io`. `[VERIFIED: 0.0.24 pkg.sig + pkg/http/package.blood]` |
| `std.crypto` (stdlib) | 0.0.24 | Argon2id, AES-GCM/ChaCha20-Poly1305, HMAC/HKDF, SHA-2/3, BLAKE2, SipHash, `ct_eq`, `Secret`/`Wipe`, `SipKey.random` | Trusted project crypto backend via `kardio.Crypto`; unaudited pre-alpha warning must remain in docs. `[VERIFIED: 0.0.24 std.sig; SPEC §2.4]` |
| `std.tasks` / `std.tasks.PoolTasks` / `Tasks.Deterministic` | 0.0.24 | Structured `scope`/`fork`/`with_timeout`/`all`/`race`, cancellation, bounded worker pool, deterministic test scheduler | Required runtime concurrency model (HTTP-06/07/RT-02); raw `Tasks` lifecycle ops restricted in 0.0.24 — use high-level syntax. `[VERIFIED: std.sig; blood guide concurrency]` |
| `std.json` | 0.0.24 | `@derive(std.Json)`, `decode`, `decode_bytes`, `Cursor`/`Pull`/`Doc`, `@std.Json` attrs (`flatten`, `omit_empty`, `rename_all`, `deny_unknown_fields`) | Typed DTO/decoding boundary for `kardio.Json<T>`/`Created<T>`/problem extension members; refined-field decode returns `std.json.Bad` (probe). `[VERIFIED: 0.0.24 std.sig + probe]` |
| `std.log` | 0.0.24 | `SpanContext`, `TraceId`, `SpanId`, structured log fields | 0.0.24 trace ID/traceparent contract used by `http.RequestMeta.trace` and `kardio.Telemetry` (OBS-01). `[VERIFIED: 0.0.24 std.sig; migration notes]` |
| `pkg/verify` (test dependency) | v0.0.24 tag | Property/model specs (`Model<S,A>`, `Sut`, `Spec`, `Proof`, `explore`/`conform`/`liveness`/`linearizable`) | Existing fixture and D-18 companion channel model specs; caps `[]`, test_caps Clock/Env/Scheduler/Stdio; pin in `test_deps`/fixture lock. `[VERIFIED: 0.0.23 fixture + 0.0.24 package metadata]` |

**Exact dependency declaration printed by `blood pkg add http --dry-run` (0.0.24)** — use these in `kardio/package.blood` (and propagate equivalent grants into generated app `package.blood` when `kardio` becomes the direct dependency):

```text
direct dependency 'http' requires caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]
  manifest: Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
transitive dependency 'schedule' (via http -> schedule) requires caps: [.Clock]
  grants:   Grant { via: ["http", "schedule"], caps: [.Clock] }
transitive dependency 'tls' (via http -> tls) requires caps: [.Fs]
  grants:   Grant { via: ["http", "tls"], caps: [.Fs] }
transitive dependency 'tls.io' (via http -> tls.io) requires caps: [.Fs, .Net]
  grants:   Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
```

`[VERIFIED: /tmp/opencode/pkgprobe blood pkg add http --dry-run output]`

For generated apps that declare `Dep { name: "kardio", ... }`, run `blood pkg add kardio` once the `kardio` package manifest/deps are final (or copy its printed `Dep`/`Grant` lines) so app caps/grants cover `kardio` plus transitive `http`, `schedule`, `tls`, `tls.io` (and later `sql`, `pg`, `bsqlite`). Do not guess caps; `blood check` refuses missing ones.

### Supporting

| Library / Component | Version | Purpose | When to Use |
|---------------------|---------|---------|-------------|
| `std.sync` (`Shared`, `Mutex`, `Atomic`, `Channel`/`Sink`/`Receiver`, `Semaphore`, `WaitFlag`) | 0.0.24 | Thread-safe state for shareable services, bounded queues, wake/cancel coordination | All worker-reachable `kardio` services (`Routes`, `Hub`, `SessionStore`, `Telemetry`, `Crypto`, `Health`, request-scope registry) and worker/realtime plumbing. `[VERIFIED: std.sig]` |
| `std.sys` (`Poll`, `Net`, `Unix`, `Signals`, `Clock`, `Fs`, `Random`, `Process`, `Threads`) | 0.0.24 | Reactor wait/poll, socket/listener I/O, SIGTERM/SIGINT watcher, deterministic Clock/Fs/Random layers, subprocess tests | Runtime shards, signal/drain loop, file spool/manifest, tests (`Clock.Fixed`, `MemFs`, `Random.Fixed`); avoid `Env` in handlers. `[VERIFIED: std.sig]` |
| `std.compress` (`gzip`, `deflate`, `zstd`) | 0.0.24 | Bounded decompression/compression for HTTP content negotiation/inflate-ratio limits | Response compression/inflate guards; use `*_bounded`/`max_out` APIs; never unbounded decode. `[VERIFIED: std.sig]` |
| `std.enc` (`hex`, `base64`, `base64_encode_into`, `base64_str`) | 0.0.24 | ETag/SRI/base64/cookie/hash token encoding | Asset SRI/ETag generation, CSP nonce/token encoding, WebSocket accept key (pkg/http already uses), tests. `[VERIFIED: std.sig]` |
| `std.path` | 0.0.24 | Path normalization/relative/join for static/asset/upload paths | Asset manifest lookup and static serving safety; pkg/http static helpers use `OsPath`/`SymlinkPolicy`. `[VERIFIED: std.sig]` |
| `pkg/toml` / `pkg/diff` | v0.0.24 tag (existing CLI deps) | Parse/edit `kardio.toml`; generate verified unified-diff patches in check diagnostics | Extend existing `ProjectConfig`/`load_config` (profile merge, new sections), reuse `make_verified_patch`. `[VERIFIED: package.blood/package.lock]` |
| `std.test.Asserts` / `std.r#test.TempDir` / `MemFs` | 0.0.24 | Test assertions, temp dirs, in-memory filesystem | All new tests; deterministic prelude `provide { ... std.sys.Clock.Fixed, std.sys.MemFs }`. `[VERIFIED: std.sig; templates prelude]` |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Blood 0.0.24 target | Stay on 0.0.23 | 0.0.23 lacks `http.Config.max_head/max_headers` (D-19 direct mapping) and old `http.TraceContext` (removed in 0.0.24); would require double migration and excludes fixes; 0.0.24 upgrade verified low-cost. Stay only if 0.0.24 unavailable in a deployment. |
| Custom `kardio` `http.Exchange` layer + `kardio.Routes` service | `http.Exchange.FromApp` + `http.App` only | `App` returns a single `Response` (no `Outcome.Sse`, `Outcome.Upgrade`, rejection/offload/stream hooks); cannot cover channels/SSE/worker lifecycle. |
| Multi-reactor worker broker / Hub-backed `SseHub` | `http.WorkerPool` + `http.WorkerLane.FromPool` and `http.SseHub.Memory` directly per shard | Built-in implementations enforce single-reactor ownership (`claim_reactor` rejects a second reactor); using one per shard multiplies workers and does not share global `max_in_flight`/Hub fan-out; direct use acceptable for single-shard/test or per-shard fallback only. |
| Per-shard `BoundServer` with `SO_REUSEPORT` + custom supervisor | `http.serve_sharded_until` | `serve_sharded_until` accepts only `Handler`; cannot return `Outcome.Sse`/`Upgrade`/`Pull`/`Pipe` or use `Exchange` hooks; unsuitable for Rung-2 runtime unless upstream adds a sharded Exchange entrypoint. |
| `std.json` derives + `std.json.Cursor/Doc` | Hand-written JSON parser/serializer | Never hand-roll JSON escaping/decoding; std.json already provides typed derives and low-level cursors for field-level validation; problem extension members via `@std.Json(flatten: true)`. |
| `std.crypto` via `kardio.Crypto` | External crypto/native library or custom algorithms | Project decision trusts `std.crypto`; no custom crypto. External audited backend is out of scope for Phase 2 but could sit behind the same service if policy changes. |
| First-party Blood packages only | Node/npm tooling, external HTTP framework | Project is a Blood package; Node is present only for site/docs tooling (`site`), not runtime. Adding npm runtime dependencies would violate single-binary/offline test constraints. |

**Installation / dependency update (commands):**

```bash
# In repo package (kardio) after choosing 0.0.24:
BLOOD_TOOLCHAIN=local blood pkg update   # updates toml/diff lock tag to v0.0.24
blood pkg add http                       # prints Dep caps + transitive Grant lines
# paste printed Dep/Grant lines into package.blood, then:
blood pkg lock
blood check && blood test && blood lint

# In generated app (when kardio is published as a Git package or workspace member):
blood pkg add kardio                     # or workspace member Dep { name: "kardio" }
blood pkg lock
```

**Version verification:** `blood --version` currently prints `blood 0.0.24 (store vintage #e480e909)`; `~/.blood/toolchains/v0.0.24` exists; official release commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`; `pkg/http` source/signatures inspected at tag `v0.0.24`; `pkg/http` package metadata declares `caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]` and deps `html`, `schedule`, `tls`, `tls.io`; `pkg/verify` package metadata `caps: []`. No npm packages are added by Phase 2.

## Package Legitimacy Audit

> No external registry packages (npm, PyPI, crates.io) are installed by this phase. All new dependencies are first-party Blood packages from the official `anomalyco/blood` repository, pinned by `package.lock` to tag `v0.0.24` (commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`). The `kardio` package itself is this repository; its eventual distribution channel (Git tag/commit) must be pinned and locked.

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| `http` | Blood `.Blood` tag v0.0.24 | matches toolchain release | n/a (first-party, bundled tag) | `github.com/anomalyco/blood` (`pkg/http`) | OK (first-party, SHA/lock pinned) | Approved — add with printed caps/grants and lock |
| `verify` (test-only) | Blood `.Blood` tag v0.0.24 | matches toolchain release | n/a | `github.com/anomalyco/blood` (`pkg/verify`) | OK (first-party, test dep) | Approved — pin in `test_deps`/fixture lock |
| `html`, `schedule`, `tls`, `tls.io` | transitive of `http` at v0.0.24 | matches toolchain release | n/a | `github.com/anomalyco/blood` | OK (first-party, lock-pinned) | Approved — add consumer `Grant` lines |
| `toml`, `diff` | Blood `.Blood` tag v0.0.24 | existing CLI deps | n/a | `github.com/anomalyco/blood` | OK (first-party, lock-pinned) | Approved — update lock to v0.0.24 |
| `kardio` | local `/home/dzmitry/Coding/kardio`; future Git package | pre-alpha | n/a | `github.com/dzmitrys-dev/kardio` (prospective) | [ASSUMED] distribution/tag plan | Generated apps must pin a tag/commit + `package.lock`; tests use workspace fixture until publication (Wave 0 decision) |

**Packages removed due to SLOP verdict:** none — none found or proposed.
**Packages flagged as suspicious (SUS):** none — no npm/PyPI/crates packages; first-party Blood packages only. If any third-party package is later proposed (`linq` for Phase 4, etc.), run the full legitimacy gate then.

## Architecture Patterns

### System Architecture Diagram

```text
                              generation time (kardio check / gen / sync)
  app/routes.blood ──parse──> declarations (groups, middleware order, routes/streams/channels, error maps)
         │                              │
         ├─ app/middleware/*.blood ─────┤
         ├─ app/actions/*.blood ────────┤ signatures/needs/fails static analysis
         ├─ app/channels/*.blood ───────┤ State/ClientEvent/ServerEvent/lifecycle + model spec metadata
         └─ app/models/*.blood ─────────┘
                                        │ lowering (plain Blood, manifest-tracked under app/generated/)
                                        ▼
                       app/generated/routes.blood (Routes layer + route_ids/tables/extractors)
                       app/generated/server.blood (entry: profile + provide layers + start runtime)
                       app/generated/http_helpers.blood (typed Http.Memory test helpers)
                       app/startup.blood (USER-OWNED, not manifest-tracked: layer overrides/hooks)

                              runtime request path

 client / proxy ──TCP or Unix──> pkg/http Reactor shard (SO_REUSEPORT, Config/ConnLimits)
                                        │  parse head zero-copy into WireRequest/Request; compiled Router match
                                        │  RequestMeta { request_id, start_ns, conn_id, route_id, trace }
                                        ▼
                          kardio.HttpExchange (per-shard http.Exchange adapter)
                            routes(b): generated route specs + built-in health routes
                            check_head: Host/Origin/trusted-proxy/request-ID validation; early reject
                            handle: app dispatch -> middleware/security -> scoped worker -> response
                                        │ BodyPlan/Discard/Buffer/Spool/Worker; WorkerLane broker
                                        ▼
                    kardio worker pool (bounded PoolTasks + OffloadGate; global max_in_flight)
                       WorkerHandler.handle(meta, req, body):
                         enter request scope (CancelSource shared in registry)
                         run generated Routes adapter for route_id:
                           extract typed params (path/query/headers/cookies/Json<T>, raw view opt-in)
                           call app.middleware.<name> chain (kardio.Next) -> action fn (needs/fails)
                           map results (T -> route kind/JSON/HTML; Created<T> -> 201; Sse -> descriptor)
                           map fails/catch/ValidationError -> canonical status + problem/code/negotiation
                         commit session/cookies at response boundary; emit telemetry
                         return Outcome.Reply / Outcome.Sse / Outcome.Upgrade / Outcome.Abort
                                        │
                 ┌──────────────────────┼───────────────────────────────┐
                 ▼                      ▼                               ▼
        reactor Reply path      Outcome.Sse path                  Outcome.Upgrade path
        Exchange.on_send        Exchange.on_send + SseHub adapter  Exchange.on_send + 101
        headers/security        (Hub-backed subscription;          DetachedConn.fd+buffered
        headers/cookies/ID      heartbeat/queue limits via reactor)  -> realtime multiplexer
                 │                      │                               │
                 └──────────────► response written ◄───────────────────┘
                                        │
             Exchange.on_close(meta, reason) -> cancel request/connection scope, cleanup

                         in-memory test path (same pipeline)
  test helper -> kardio.Http.Memory (cookie jar/session state + generated typed helpers)
             -> http.call_exchange / TestServer against same Exchange + Routes
             -> middleware/security/CSRF/validation/error mapping; no sockets/ports/Docker
```

### Recommended Project Structure

```text
# Kardio package (src/; public namespace kardio, internals priv or kardio.internal.*)
src/
├── types.blood              # existing value errors + Created<T>; add NotFound/Unauthorized/Forbidden/
│                            # Conflict/RateLimited/Html/Json<T>/Sse/Channel types as Phase 2 surfaces
├── effects.blood            # existing Db/Queue seed; extend shareable contracts without breaking seed
├── actions.blood            # seed action (keep compiling)
├── validation.blood         # existing parse_email seed
├── http/                    # proposed split (Blood namespaces are flat per file; use kardio.* public API)
│   ├── routes.blood         # kardio.Routes shareable service + route spec/table/outcome wrappers
│   ├── exchange.blood       # kardio.HttpExchange implementation over pkg/http Exchange
│   ├── runtime.blood        # sharded startup, worker broker/WorkerLane, drain/signals, profile config
│   ├── extract.blood        # typed param/query/header/cookie/body extraction helpers; views
│   ├── negotiation.blood    # Accept parser, JSON/HTML/Markdown renderers, 406, problem body
│   ├── middleware.blood     # kardio.Next contract + security/CSRF/session/request-id middleware
│   ├── session.blood        # SessionStore service + SessionStore.Memory; Session handle
│   ├── crypto.blood         # kardio.Crypto shareable service + Crypto.Memory
│   ├── telemetry.blood      # kardio.Telemetry core + deterministic sinks/redaction
│   ├── health.blood         # kardio.Health registry + /health/live,/health/ready builders
│   ├── hub.blood            # kardio.Hub minimal typed topic API + Hub.Memory + SseHub adapter
│   ├── realtime.blood       # WebSocket upstream upgrade handshake + detached connection multiplexer
│   ├── upload.blood         # multipart parser, body plan/store thresholds, cleanup
│   └── assets.blood         # asset manifest loader, Range/ETag/precompressed/SRI selection
└── cli/                     # existing CLI; extend parse/lower/analysis/checks/gen/templates/map/sync/testcmd

# Generated fullstack/API app additions (Phase 2)
app/
├── routes.blood             # sole table: group, middleware, get/post/... => handler, channel/stream => handler, error maps
├── middleware/<name>.blood  # user-owned middleware modules (created directory)
├── channels/<name>.blood    # user-owned channel modules (State/ClientEvent/ServerEvent/lifecycle)
├── startup.blood            # user-owned extension layer called by generated server (not manifest-tracked)
├── generated/
│   ├── server.blood         # generated entry: config/profile, provide list, kardio.Http runtime start
│   ├── routes.blood         # generated Routes layer, route tables, extractors, middleware chains
│   └── http_helpers.blood   # generated typed Http.Memory test helpers
tests/
├── prelude.blood            # kardio.SessionStore.Memory, kardio.Crypto.Memory, kardio.Hub.Memory, ...
├── channels/<name>_model_tests.blood  # pkg/verify companion spec (realtime mode)
└── ...
```

*Paths are proposed structure ([ASSUMED] until planner approves); existing Phase 1 layout/tests must be updated in lockstep.*

### Pattern 1: Kardio-owned public wrappers + `kardio.Routes` shareable service

**What:** `kardio` exposes its own HTTP request/response/outcome types (`kardio.Request`, `kardio.Response`, `kardio.HttpOutcome`, `kardio.Sse`, `kardio.Upgrade`) and a `shareable service kardio.Routes` whose generated layer registers route metadata and dispatches by route id. `kardio.HttpExchange` (a `layer: http.Exchange`) translates between `pkg/http` types and `kardio` types.

**Why:** Blood services are monomorphic and cannot have generic operations; `http.Exchange` is explicitly non-`shareable`; generated apps should depend only on `kardio` (not transitive `pkg/http` types) so 0.0.24 API churn stays contained (D-32) and generated app `package.blood` requires one direct dependency. `kardio.Request` wraps a private `http.Request`, exposes methods for method/path/query/headers/cookies/param spans/body; `kardio.HttpOutcome` converts at the runtime boundary to `http.Outcome`. The service signature remains concrete, e.g. (illustrative, not final):

```text
# Proposed API shape [ASSUMED]
shareable service kardio.Routes {
    fn register(mut table: kardio.RouteTable) fails { kardio.RouteError }
    fn handle(meta: kardio.RequestMeta, req: kardio.Request, body: kardio.BodyState) -> kardio.HttpOutcome
}
```

The generated `app/generated/routes.blood` implements this `Routes` layer in plain Blood; `kardio.HttpExchange.routes` calls `Routes.register` and adds built-in health routes; `kardio.HttpExchange.handle` invokes `Routes.handle`, validates head/middleware handshake, and maps `kardio.HttpOutcome` to `http.Outcome` (`Reply`, `Sse`, `Upgrade`). `kardio.RouteTable` owns the underlying `http.RouterBuilder` internally and uses `RoutePolicy` with `RouteKind`/`BodyPlan`/`max_body`/`ParamEncoding`; route-id/pattern duplication and ambiguity become `kardio check` diagnostics by running the same pattern validation at check time (or compiling a check-only route table) so bad routes fail before runtime `RouteConflict`.

Path pattern lowering must translate declared `:name` params (docs/SPEC examples) to `pkg/http`'s `{name}` syntax and `*name` catch-all syntax. Verified `pkg/http` rules: `{param}` one per segment, inline affixes (`prefix{name}suffix`), terminal `*catch-all`; conflicts `Duplicate`, `AmbiguousParam`, `AmbiguousAffix`, `DuplicateRouteId`, `InvalidPattern`, `BacktrackLimitExceeded`. `[VERIFIED: blood 0.0.24 pkg/http/app/router.blood; pkg.sig RouteConflict]`

### Pattern 2: Sharded reactors, bounded worker pool, structured request scopes

**What:** One process runs one non-blocking `pkg/http` reactor per fixed logical-core shard (SO_REUSEPORT) plus one bounded handler pool sized by `[server] workers` (`auto` = logical cores). Every shard task provides its own non-`shareable` `Exchange` + per-shard `SseHub` adapter + per-shard `WorkerLane` adapter; all share the generated `Routes`, `Hub`, worker broker, `Crypto`, `SessionStore`, `Telemetry`, `Health` services through shareable state. Requests over `max_conns`/`max_in_flight` return `503` with optional `Retry-After` via `OffloadGate`/`Overloaded`. SIGTERM/SIGINT flips readiness false, stops listeners, drains for `drain_ms`, signals SSE/WS to close, force-closes at deadline, and closes layers in order.

**Verified constraints driving the design:**

- `http.Exchange` is documented as "intentionally non-`shareable`" and `serve_exchange`/`serve_exchange_on`/`BoundServer.run` operate a single reactor; `serve_sharded_until<H: Handler>` drives only `Handler` (not `Exchange`), so it cannot carry SSE/Upgrade/WorkerLane. `http.WorkerPool`/`WokerLane.FromPool` and `http.SseHub.Memory` are single-reactor-owned via `claim_reactor`/`release_reactor` (a second reactor's claim fails). `[VERIFIED: blood 0.0.24 pkg/http server/exchange.blood, server/worker.blood, server/sse_hub.blood; pkg.sig]`
- `http.ServerConfig` supports `reuseport: bool = false`, `config: Config`, `max_conns`, `tick_ms`, `drain_ms`, `handshake_timeout_ms`; `BoundServer.bind(ServerConfig)` requests `SO_REUSEPORT` when `reuseport` is true and resolves ephemeral ports; `ServerHandle.share/release/addr/port/is_ready/set_ready/reload/shutdown/wait_timeout`; `std.sys.Signals.open([.Int,.Term])` and `SignalWatcher.try_recv` exist. `[VERIFIED: pkg.sig; pkg/http server/server.blood]`
- `http.RequestMeta` has `request_id` per `ExchangeSession`, `conn_id`, `route_id`, `trace: Option<std.log.SpanContext>`, `cancelled`; `http.RequestMeta.from_request` builds it. `[VERIFIED: 0.0.24 pkg.sig]`
- `http.OffloadGate`/`OffloadOptions` provide lock-free bounded admission with `max_in_flight` and `retry_after_secs`; `http.Overloaded` implements `Status` 503 and `IntoResponse`; `http.write_overloaded_503`. `[VERIFIED: pkg.sig + server/offload.blood]`
- `std.tasks`: `scope {}`, `fork {}`, `with_timeout`, `all`/`race`, `CancelSource`, `CancelToken`, `std.tasks.Tasks.width()`, `PoolTasks`, `Tasks.Deterministic`; cancellation cooperates with `std.sys.Net`/`Poll` and cancellable services (not `Semaphore.acquire`/`Latch.wait`). `[VERIFIED: blood guide concurrency; std.sig]`

**Recommended per-shard pattern (Wave-0 prototype required):**

1. **Shard tasks and listeners:** main builds a bounded `WorkerPool`-style broker/worker tasks using `std.tasks.Tasks` (or `PoolTasks`), then forks one shard task per shard inside a `scope`. Each shard task binds its own `BoundServer` with `ServerConfig { reuseport: true, addr, port, ... }`; for `port = 0`, first shard binds ephemeral and publishes the resolved port via `Shared`/`Channel`, remaining shards bind that port with `reuseport: true` (or bind all pre-created listeners if `listen_shards`/owning fd conversion is made safe; `ListenerShards.borrowed` only lends, so `BoundServer.from_listener` cannot own those fds without a new API). Store shared `ServerHandle`s for central drain.
2. **Per-shard services:** inside each shard task, `provide { Exchange = kardio.HttpExchange(shard_ctx), Ticker.None, SseHub = kardio.HubSseHub(shard_ctx), WorkerLane = kardio.WorkerLane(shard_ctx), PipeLane.None } { bound_server.run()? }`. `kardio.HttpExchange` is a plain `layer` implementing `http.Exchange` (routes/check_head/handle/on_send/on_close); it uses the shareable `Routes`/`Hub`/`WorkerBroker`/`Telemetry`/`Health` handles captured in `shard_ctx`. Verify Blood permits per-task `provide` with a parameterized non-shareable layer; `bound_server_claim_lanes` calls `WorkerLane.claim_reactor`/`SseHub.claim_reactor` automatically.
3. **Global worker pool:** implement a shareable `kardio.WorkerBroker` holding a shared `OffloadGate`, bounded queues/receivers per shard (or a single MPMC `Channel`/multiple `Receiver`s), worker count = configured `workers` (default logical cores, `auto`), and per-shard completion queues + `OffloadWake`s. Implement `http.WorkerLane` per shard (`claim_reactor(reactor_id, wake)` stores waker; `try_submit` records request scope token, acquires `OffloadGate`, enqueues; workers call `http.WorkerHandler` (Kardio's shareable `app` dispatch layer) and complete results to the owning shard; `drain_into` drains results for that reactor; `in_flight` returns global count; `release_reactor` cancels queued jobs and unsubscribes SSE). `http.WorkerHandler` is `shareable service` and can run on pool tasks; workers must use `std.tasks.Tasks` (PoolTasks) and share state via `Shared`/`Mutex`/`Atomic`/`Channel`. Do **not** reuse `http.WorkerPool` directly across shards because of single-reactor ownership. (If the prototype proves this too large, a documented fallback is per-shard `WorkerLane.FromPool` with worker counts divided across shards and global `max_in_flight` approximated via shared `OffloadGate`; this weakens the single-pool/global-limit wording of D-23/HTTP-07, so prefer the broker.)
4. **Per-request scopes and cancellation:** `WorkerBroker.try_submit` mints/stores a `std.tasks.CancelSource` handle keyed by `(shard/reactor id, conn_id, request_id)` in a shareable registry before queueing; worker creates `scope` around `WorkerHandler.handle` using a token derived from that source (`CancelSource.token`) and passes/attaches it to the current scope (`scope_context`/`scope_token` model; verify Blood API for entering a scope with an external token — `std.tasks.Tasks.scope_context(next: Option<CancelToken>)` exists in signatures). `Exchange.on_close` cancels the token for `(meta.conn_id, meta.request_id)` on `PeerClosed`/`Overflow`/`Shutdown`; worker removes the entry when its outcome completes/cancels; timed-out/overload paths cancel and wipe request buffers/outcomes. Handlers that do parallel work use `needs { std.tasks.Tasks }` and `scope`/`fork`/`with_timeout`; in-flight `needs` calls cancel only if their service implementations are cancellation-aware (DB pool/wait must observe token; note phase 3+ required). No worker task is owned by a connection; idle SSE/WS connections hold no worker slot.
5. **Drain and signals:** a single central signal watcher task (or each shard's `run_on_signals` with shared `ServerHandle`s) receives SIGTERM/SIGINT; flip `kardio.Health`/runtime draining flag (health ready returns 503), call `shutdown()` on all shared `ServerHandle`s (pkg/http stops accepting and drains per-shard within `drain_ms`), signal realtime multiplexer/SSE/WS connections to close/reconnect, wait up to deadline, force-close remaining, then release worker pool/layers. `BoundServer.run_on_signals` handles SIGHUP reload; D-22 requires SIGTERM/INT drain; use `SignalWatcher` directly or `run_on_signals` per shard consistently.
6. **`Http.Memory`:** reuse the same `Routes` layer and `kardio.HttpExchange` middleware/error/extraction pipeline via `http.call_exchange`/`http.TestServer`; implement a `kardio.Http.Memory` service that holds a cookie jar/session state and generated per-route typed functions in `app/generated/http_helpers.blood`; known `pkg/http` limits in single-shot memory mode: `SseHub.None`/no reactor, `Outcome.Sse` returns initial head only and `on_close` not invoked, `Outcome.Pipe` returns 501, worker offload not exercised (`WorkerLane.None` inline). Document those memory-mode semantics and add descriptor/unit tests for SSE/WS separately (see Open Questions).

### Pattern 3: Lowered route table, extractors, middleware chains, error/negotiation pipeline

**What:** `app/routes.blood` is parsed once, lowered into generated `Routes` layer + route tables + per-route extractor/dispatch functions. No runtime route parser or reflection. Groups and middleware order are preserved from declaration.

**Verified current repo gaps to change:**

- `src/cli/parse.blood` currently defines legacy `RouteDecl { method,path,handler,input_type,output_type,middleware }`, `ChannelDecl { path,handler,event_type,middleware }`, `StreamDecl` (no middleware), scans nested `middleware "<name>" { ... }` into a stack, and only captures first param type (`decl_first_param_type`) and bodyless/single-line signatures. DX-01 replaces inline signatures with single-declaration entries (`get "/path" => handler`, `channel "/path" => handler`, `stream "/path" => handler`), removes duplicate signature fields from declarations, resolves the contract from `app/actions/<handler>.blood`/`app/channels/<handler>.blood`, adds `group "/prefix"` blocks with prefix stack, preserves nested group/middleware order, parses group-level custom error maps, adds stream middleware, and detects legacy inline signatures for an error + verified patch.
- `src/cli/lower.blood` `lower_sorted_names` sorts middleware alphabetically in route entries, and `lower_routes` passes `[]` for stream middleware; `lower_route_entry` drops declaration order. Must emit ordered middleware arrays/groups, stream middleware, channel lifecycle metadata, route kinds/body plans/limits, typed param/extractor metadata.
- `src/cli/analysis.blood` builds `RouteInfo/ChannelInfo/StreamInfo` with `sorted_strings(middleware)` and no group/prefix/stream middleware; must preserve order, prepend group prefixes, include built-in health routes/spec metadata (and update `map.schema.json`/`routes --json` contracts/schema versions).
- `docs/SPEC.md` route example uses `:id`; `pkg/http` router requires `{id}` and `*name`; lowering must normalize and validate patterns against `RouterBuilder` rules, with `kardio check` diagnostics rather than runtime `RouteConflict`.

**Middleware continuation contract:** `kardio.Next` must allow before/after work without ambient state or leaking arbitrary downstream effects into middleware signatures. Recommended implementation: `kardio.Next` is a struct carrying the next step (function pointer/closure-free static continuation generated per `(route, middleware index)`), with `run(req: kardio.Request) -> kardio.HttpOutcome` storing no capture beyond the request/runtime context; generated functions for each route build the chain outer→inner:

```text
# Illustrative expansion (proposed [ASSUMED]; handler signature lives once in app/actions/get_user.blood)
middleware "auth" { group "/admin" { get "/users/:id" => get_user } }
=>
fn route_7_after_auth_0(req, next) -> Outcome { ... app.middleware.auth.run(req, next) ... }
fn route_7_dispatch(req) -> Outcome { extract id -> app.actions.get_user(id) -> map result/fails }
fn route_7_chain(req) -> Outcome {
    let next = kardio.Next.from_dispatch(route_7_dispatch)
    app.middleware.auth.run(req, next)   # may short-circuit; else next.run(req); after code follows call
}
```

`kardio.Next.run` invokes the continuation synchronously (or returns after middleware returns; if the continuation runs on a worker, the whole chain runs inside the same request scope). Middleware modules live in `app/middleware/<name>.blood`, declare `needs`/`fails` for their own work; generated `kardio check` verifies file presence, signature, `needs`/`fails` declarations, ordering, and rejects misplaced/unresolved middleware. Built-in security/session/CSRF/request-ID middleware are `kardio` layers/functions composed by the runtime around generated chains (configured by profile) and also run at channel/SSE handshake/stream-open (D-08).

**Typed parameters/extractors (D-01/D-02/HTTP-04):**

- Recognize parameter types: path params named in pattern (scalar `str`, `u64`, `i64`, `bool`, enums where supported; path param by type conversion validated), `kardio.Json<T>` body, `kardio.Query<T>`, `kardio.Headers<T>`, `kardio.Cookies<T>`, explicit `session: kardio.Session`, raw `view str`/`view [u8]` opt-in. A handler with multiple params extracts each from its declared location; generated code must not invent an ambient request argument.
- For body `kardio.Json<T>`: call `std.json.decode_bytes<T>(req.body_bytes())` (0.0.24) inside `try`; on `std.json.Bad` map to `kardio.ValidationError` (use `Bad.field` when present, expected/found token names, no raw secret/untrusted echo) and return 422 problem; do not trap. Refined fields are validated by `std.Json` derive returning `Bad` (verified probe) — do not call `Type.check()` (`str` check is refused in 0.0.24: `unsupported type: a str check would move borrowed bytes into Some`). For `kardio.Query<T>`/`Headers<T>`/`Cookies<T>`, generate struct validation over `std.json`/`http` query helpers; `http.parse_query_pairs`/`Query` derive can decode typed query structs; header/cookie names are case-insensitive and sanitized.
- Raw view opt-in: `view [u8]` body is `req.body_bytes()` borrowed from `rx`; path/query raw bytes via `req.path()/query()`/`params` spans; `view str` where available (`route_pattern` or borrow of validated owned str). **Verified limitation:** `pkg/http` 0.0.24 has no public zero-copy `view str` accessor for headers/path params (`Request.header`/`Request.param` return owned `str`; `http.text` creates a `str`; no `[u8] -> view str` std API). Document raw `view [u8]` as the true zero-copy opt-in; raw `view str` parameters can borrow a validated/decoded temporary for the call duration (one allocation for headers/params) or rely on future compiler/pkg/http support. Do not claim header zero-copy.
- Response mapping: route declared return kind selects default representation (typed data/API → JSON; fullstack view routes → HTML). Use a minimal `kardio.Html` marker/wrapper (or a generated return-kind tag registry) in Phase 2 so fullstack `index` routes don't depend on `str` heuristics; update Phase 1 `ROUTES_BLOOD`/`INDEX_ACTION` templates accordingly (Phase 5 will widen `kardio.Html` to typed `pkg/html` views). `kardio.Created<T>` maps to status 201 with JSON body of `value`; `kardio.Response`/`http.With<T>` (if exposed through kardio wrapper) allow explicit status/headers; `Outcome` descriptors for SSE/WS.
- Error mapping (D-03/D-05/HTTP-11): canonical table in `kardio` for `ValidationError` (422), `NotFound` (404), `Unauthorized` (401), `Forbidden` (403), `Conflict` (409), `RateLimited` (429), unknown/internal (500). Generated handler wrapper catches each declared `fails` type in a `try { handler(...)? } catch { ... }` chain and produces a typed problem response; custom mappings declared near route/group in `routes.blood` are lowered to catch arms/status codes. `kardio check` parses each handler's `fails` row and rejects unmapped types (new diagnostic code, contract kind; see schema caveat). Bodies: `kardio.ProblemBody` with `@std.Json(flatten: true) problem: http.ProblemDetails` plus stable `code` and optional `request_id`/field error extension; use `http.Response.problem_json(status, body)`; production/test profile sanitizes detail/title/location, dev includes stable code/message/error type/source location when available/hint/request ID, never secrets/cookies; fullstack routes can negotiate HTML error page renderer.
- Content negotiation: default chosen by route kind; parse `Accept` (media ranges, q-values, wildcards, `*/*`) and select supported JSON/HTML/Markdown for typed structures and errors; unsupported explicit Accept → 406 `problem+json` with `Vary: Accept`; always set `Vary: Accept` on negotiated endpoints; HTML only on fullstack routes. `pkg/http` provides no server-side Accept negotiation helper (only client request formatting), so implement a small pure parser in `kardio` with unit tests (no hand-rolled JSON/HTTP parsing).
- Built-in health routes (D-21/HEALTH-01): `/health/live` (no dependencies, 200 while serving) and `/health/ready` (200/503, `Cache-Control: no-store`, false while draining + registered `kardio.Health` checks with timeouts; unregistered dependencies ignored). Reserve their route ids/built-in marker in generated table; `kardio check` rejects duplicate user declarations of `/health/live`/`/health/ready`; `kardio routes --json` includes them with a built-in flag; detail responses protected by explicit opt-in.

### Pattern 3a: DX-01 single-declaration route/channel/stream table (2026-12-27 update)

**What:** `app/routes.blood` remains the sole route table, but an entry states only its method/kind, path and handler. The handler function (or channel module) is the one place where parameters, result type, `needs` and `fails` are written. Exact locked syntax (D-34):

```text
# app/routes.blood
group "/api" {
    middleware "auth" {
        get "/users/:id" => get_user
        post "/users" => create_user
    }
}
channel "/rooms/:room_id" => room
stream "/orders/:id/events" => order_events
```

- HTTP verbs are lowercase `get`/`post`/`put`/`patch`/`delete`/`head`/`options`; channel/stream kinds are `channel`/`stream`; groups and middleware blocks keep D-06/D-07 composition.
- HTTP/stream handlers resolve to `app/actions/<handler>.blood` (single handler function named `<handler>`; a stream handler returns `kardio.Sse<Event>`). Channel handler names resolve to `app/channels/<handler>.blood` (the state/lifecycle module from D-13). No signature or effects block appears in `app/routes.blood`.
- `kardio check`, `routes --json`, `map --json`, and all generators read parameters/result/`needs`/`fails` from the resolved handler/module signature; `routes --json`/`map` continue to expose the same contract fields from that source, not from a duplicate. `kardio gen` emits only the route entry and leaves the handler signature in the handler file.
- Existing apps using Phase 1 legacy declarations (`@kardio.get(...) fn name(...) -> T`, `@kardio.channel(...) fn ...`, `@kardio.stream(...) fn ...`) get a `kardio check` **error** (exit 1) with a stable legacy-signature diagnostic and a verified unified-diff patch that rewrites the entry to the DX-01 form (method/kind, quoted path, `=>`, handler name). The patch is generated only when the target handler file/signature resolves; missing/mismatched handlers remain separate diagnostics. No auto-accepting legacy syntax and no silent duplication.
- Impacted tools/tests: `src/cli/parse.blood` (new grammar + legacy detector), `analysis.blood` (signature resolution/prepended prefixes/order), `lower.blood` (no duplicate signature emission; route entries only), `checks.blood` (legacy diagnostic + patch, unresolved handler, path-param/signature mismatch), `gen.blood`/`templates.blood` (emit new entries, templates/generated route tables), `map.blood`/`sync.blood`/`routes`, plus their `*_tests.blood` and generated fixtures; docs `docs/SPEC.md` §4.4/DOCS-01.
- Schema note: keep frozen `schemas/*.schema.json` shapes unchanged where possible. If a new field is required (e.g. a contract kind), update the schema and bump `schema_version` per `AGENTS.md`; never silently widen strict schemas.

### Pattern 4: Explicit sessions, flash, CSRF, and secure cookies

**What:** `kardio.SessionStore` is a `shareable service` with `SessionStore.Memory` deterministic layer (future DB adapter); `kardio.Session` is an explicit handler parameter (D-10) exposing get/set/delete/flash/rotate/revoke and CSRF token methods; runtime commits `Set-Cookie` at the response boundary. No ambient session/cookie/user state.

**Implementation shape:**

- Session identifier: opaque CSPRNG token ≥128 bits generated via `kardio.Crypto` (no custom RNG), stored server-side (Memory layer uses `Shared<Mutex<...>>` state; IDs hashed in persistent store later), cookie holds signed opaque ID using `kardio.Crypto` HMAC/sign-verify with constant-time verify (`std.crypto.ct_eq`); `HttpOnly`, `Secure` per config/HTTPS, `SameSite=Lax` default (configurable; `__Host-` prefix where appropriate), `Path=/`, expiry/idle policy; never log cookie values. `http.Cookie`/`CookieOptions` verified defaults (`http_only: true`, `secure: true`, `same_site: SameSite.Lax`, path "/") and `http.Cookie.format/get/verify` helpers exist, but signing must use `kardio.Crypto` per D-28/CRYPTO-01; use `http.Cookie` parsing/formatting and `std.enc` base64.
- Lazy anonymous sessions: read-only requests with no session cookie and no token/write request should not create or set a cookie; session creation/first write/token request mints ID; CSRF token access counts as token request. Commit on response boundary: generated extractor loads session into request context; if `Session` exists and is dirty/new/rotated/revoked, response wrapper adds `Set-Cookie` (or clears on revoke/logout). Rotation on privilege/login later; `rotate()`/`revoke()`/`revoke_all` supported in store.
- Flash: typed/string flash entries stored in session (or short-lived cookie) with read-once semantics; generated `Session.flash().set/consume`; commit via same cookie boundary; no global flash.
- CSRF (D-11): per-session CSPRNG token (≥128 bits) stored in session; `CSRF` service/middleware checks unsafe methods on session-cookie-authenticated routes using token in form field or `X-CSRF-Token` compared with `ct_eq` (or constant-time over fixed length), plus `Origin` and/or `Sec-Fetch-Site` checks; safe methods exempt; bearer-token/stateless JSON routes without session cookie get Host/Origin validation but no token requirement; rotate token with session rotation. `kardio.toml [security] csrf = "token_origin"` default remains; `check --deploy` rejects weaker prod settings where applicable.
- Middleware/security integration: CSRF/session-aware routes should require an explicit session param or generated `needs { kardio.SessionStore, kardio.Crypto }`? D-10 says session-aware handlers declare `needs { kardio.SessionStore }`; CSRF middleware can be generated/runtime-provided when route/group opts in (e.g., fullstack forms default). Plain JSON API routes remain stateless. `kardio.Next` continuation allows CSRF middleware to inspect method/session/cookie/Origin before calling next; it must short-circuit with canonical problem response and never re-run for each channel event.
- Tests: `SessionStore.Memory`, `Crypto.Memory` fixed key/seed, `std.sys.Clock.Fixed`, `Http.Memory` cookie jar -> deterministic login/CSRF/flash/rotation/revocation flows; test no-cookie on read-only, flags, cross-origin rejection, token rotation, cookie commit boundary.

### Pattern 5: Channels, SSE streams, realtime multiplexer, and minimal Hub

**Channel module contract (D-13..D-15, RT-01/RT-02):** `app/channels/<name>.blood` is user-owned plain Blood with explicit types and lifecycle functions, e.g. (illustrative shape, exact names are discretion `[ASSUMED]`):

```text
# Proposed shape (not yet lowered/verified)
pub struct RoomState { pub room_id: str, pub joined: bool }
@derive(std.Json) pub enum ClientEvent { Join, Msg { text: str }, Leave }
@derive(std.Json) pub enum ServerEvent { Joined, Message { text: str }, Error { code: str } }

pub fn connect(room_id: str, params: kardio.ChannelParams) -> RoomState
    needs { kardio.Hub } fails { kardio.NotFound }
pub fn handle_event(state: RoomState, event: ClientEvent, ctx: kardio.ChannelCtx)
    -> kardio.ChannelOutcome<RoomState, ServerEvent>
    needs { kardio.Hub } fails { kardio.ValidationError, kardio.Forbidden }
pub fn disconnect(state: RoomState, ctx: kardio.ChannelCtx)
    needs { kardio.Hub } fails { kardio.DbError }
```

Lowering generates the `pkg/http` WebSocket adapter (route kind `RouteKind.Upgrade`), handshake validation, `kardio.ChannelOutcome` construction, direct-reply/writer handling, close frames, and the `ChannelModel`/state binding for `pkg/verify`. `ChannelOutcome` carries direct replies to the current socket, optional next state, and optional close; any broadcast to other connections is an explicit call needing `kardio.Hub` (D-14). Unknown event names or mismatched payloads fail typed event decoding during exhaustive matching; the adapter emits a typed error event and applies deterministic close code from D-15 (auth/policy → 1008, validation → 4400, internal → 1011; no stack traces). Connect/disconnect failure emits typed error event then closes; `handle_event` failure emits typed error event and keeps the socket unless classified fatal (auth/policy/protocol/internal). Fatal-vs-recoverable classification must be a typed function/table so lowering can compile catch arms for declared `fails`.

**WebSocket upgrade path:** `Exchange.handle` (reactor thread, not `BodyPlan.Worker`) validates `GET`, HTTP/1.1 upgrade headers, `Upgrade: websocket`, `Connection: Upgrade`, `Sec-WebSocket-Version: 13`, canonical base64 `Sec-WebSocket-Key` using `http.websocket_accept_key`/`http.write_websocket_upgrade`/`http.write_upgrade_response`, plus Host/Origin/trusted-proxy checks and generated middleware chain. Rejections return normal `Outcome.Reply` with canonical error mapping/status (403/401/400/426); accepted returns `Outcome.Upgrade { head, flight }` with the 101 head and `Sec-WebSocket-Accept`. `http.Exchange.on_upgrade(meta, flight, detached)` receives the `DetachedConn` after the 101 flush; it must either consume it (take ownership) or return it to let the dispatcher close it. `Outcome.Upgrade` returned from `WorkerHandler` is answered `501` (documented in `pkg/http`), so the handshake stays on the reactor-side Exchange. TLS note: `pkg/http` `Exchange` rejects `Outcome.Upgrade` on TLS sessions (`DetachedConn` lacks TLS keys); with TLS terminated at the required reverse proxy, Kardio sees plaintext connections, so this is acceptable; direct-dev TLS WebSocket is unsupported in 0.0.24 (document). `[VERIFIED: pkg/http server/exchange.blood, server/worker.blood, websocket.blood, pkg.sig; release README]`

**Realtime connection multiplexer (no idle workers):** `Exchange.on_upgrade` hands `DetachedConn` to a dedicated Kardio realtime loop (task/scope separate from request worker slots) rather than blocking a request worker. The loop owns detached fd + `DetachedConn.buffered_view()` trailing bytes, sets fd nonblocking, and multiplexes readiness with `std.sys.Poll` (or one scoped task per connection only if the task pool is not request workers; a central poll loop is recommended). Per connection it: parses frames (`http.ws_decode_frame(rx, max_payload)`; caller must enforce masking/fragment order/message-size/control-frame/UTF-8 rules; server frames unmasked via `http.ws_encode_frame`), serializes one lifecycle invocation at a time, runs `connect`/`handle_event`/`disconnect` through the bounded worker broker with a per-connection `CancelSource`/scope, writes direct replies/close frames/outbound queue with bounds and heartbeats, and cancels/cleans up on peer close/protocol error/overflow/drain. Idle connections hold only lightweight runtime state and no request worker. Disconnect cancels in-flight channel work and propagates cancellation to cancellable `needs` (RT-02). During drain, stop new subscriptions, send typed server-draining close/reconnect event, then force-close at `drain_ms`.

**SSE descriptors and runtime (D-16/D-34, RT-03):** a DX-01 entry `stream "/path" => handler` reads the handler's signature/return type once from `app/actions/<handler>.blood` (including `-> kardio.Sse<Event>`), lowers to route kind `Sse`, and binds a handler returning a descriptor constructed from `kardio.Sse.subscribe(topic, filter)` plus optional initial/snapshot events; descriptors carry optional `id`/`event`/`retry` metadata, and stream-open handlers receive explicit `last_event_id`. Runtime translates descriptor to `http.Outcome.Sse { head: http.ResponseHead.sse(), config: http.SseConfig { max_queue_bytes, heartbeat_ms, write_timeout_ms }, flight }`; `http.SseHub` adapter is backed by the shareable `kardio.Hub.Memory` registry (multi-shard-safe), not `http.SseHub.Memory` (single-reactor). Reactor flushes `SseHub.drain_pending()` via `http.flush_sse_hub*`; `SseWriter`/`sse_writer`/`http.sse_event` frame events and strip line breaks; `SseConfig.heartbeat_ms = 0` disables heartbeat in pkg/http so set an explicit positive default to meet D-16; bounded queue overflow closes with `StreamCloseReason.Overflow` (slow-consumer disconnect). `Exchange.on_close` unsubscribes/cleans up; handler returns immediately (idle SSE never holds request worker). Phase 2 implements wire semantics only; durable replay/outbox is Phase 9. `pkg/http` `TestServer`/`call_exchange` is single-shot and does not exercise live SSE `on_close` (`SseHub.None`), so test descriptor/metadata/head via `Http.Memory` and focus/subscription/queue behavior through `Hub.Memory` and adapter unit tests; full reactor SSE tests can use a deterministic in-memory transport in Kardio tests (no ports).

**Minimal Hub core (D-17):** `shareable service kardio.Hub` exposing typed subscribe/unsubscribe/broadcast over generated topic keys; `Hub.Memory` deterministic in-process layer uses `Shared<Mutex<...>>` registry with per-subscription bounded queues, topic/connection caps, FIFO delivery, serialize-before-enqueue, and no ambient server handle. Generated topic constructors/keys derived from `channel` and `stream` route entries (path+params) are exported for handlers/jobs; `kardio check` validates every broadcast/subscription key against declared routes/channels/streams. Subscriptions authorize at route/topic declaration level; Phase 9 adds Postgres/LISTEN-NOTIFY, presence, authorization hooks, reliability/cursors/outbox, browser client and notifications. Channel broadcasts only via explicit `needs { kardio.Hub }`; `Http.Memory` tests use `Hub.Memory` and deterministic ordered delivery.

**Channel settings and model specs (D-18, RT-01):** add `[channels] mode = "basic" | "realtime"` beside `adapter` (template currently has `adapter = "memory"` / profile prod `postgres`); generated apps enabling channels default `realtime`; `kardio check` requires every channel to have a companion `pkg/verify` spec at `tests/channels/<name>_model_tests.blood` in `realtime` mode, checking presence and type binding to the channel's generated State/ClientEvent/ServerEvent types without a custom DSL. `kardio test` runs specs via `blood test`. Model spec uses real `pkg/verify` API: implement `verify.Model<State, Action>` (`init`, `actions`, `step`, `check`), bind `verify.spec<M,S,A>(model)`, and drive `explore`/`conform`/`liveness`/`Proof` assertions; the existing `tests/fixtures/verify_app/tests/property_tests.blood` is the fixture precedent. Generated `ChannelModel`/state conversion code or direct model impl should live in generated channel test helpers so the spec stays plain Blood.

### Pattern 6: Generated runtime bootstrap extensibility (D-31 research gate)

**Goal:** generated `app/generated/server.blood` entry users never edit; advanced users customize startup/layer wiring/overrides without forking generated files; upgrades regenerate safely.

**Patterns compared:**

| Pattern | Examples / evidence | Fit for Kardio/Blood |
|---------|---------------------|---------------------|
| Generated entry only, config-driven | `kardio.toml` knobs | Covers limits/profiles/adapters/allowlists/secrets/security, which must be the default; insufficient for custom layers/services/order. |
| User-owned bootstrap file next to generated entry | Laravel `bootstrap/app.php` is user-owned and wires middleware/exceptions/providers `[CITED: https://laravel.com/docs/12.x/structure]`; Phoenix `lib/app/application.ex` supervision tree is app-owned `[CITED: https://phoenix.hexdocs.pm/directory_structure.html]` | Best fit if kept small and stable: user-owned `app/startup.blood` layer always included by generated server; config remains main surface. |
| Hook/extension interface + registry | Phoenix `Application`/supervision children list; Laravel service providers | Use static Blood service/layer contract, not dynamic DI/registry (Blood forbids runtime DI/global state). |
| Template overrides/partial templates | OpenAPI Generator `templateDir`/`files` and `.openapi-generator-ignore` override generated outputs `[CITED: https://openapi-generator.tech/docs/customization/]` | Too heavy/fragile for app bootstrap; instead manifest-protected generated files + user-owned hook file. |
| Opt-out/custom entrypoint | Users own `package.blood` entry / custom main | Provide explicit `runtime = "custom"` opt-out; keep generated mode default. |
| Generated marker convention | Go generated files use `^// Code generated .* DO NOT EDIT\.$` `[CITED: https://go.dev/cmd/go/]` | Add a versioned generated marker/header to generated files + manifest; `kardio check` detects stale/hand-edited generated files. |

**Recommended concrete design:**

1. `kardio.toml` `[server] runtime = "generated" | "custom"` (key name/spelling open; default `"generated"`). In generated mode `package.blood` `entry` points to `app.generated.server.main`; `kardio gen`/`sync` own `app/generated/server.blood`, `app/generated/routes.blood`, `app/generated/http_helpers.blood`, and manifest-track them. `kardio new` creates `app/startup.blood` (user-owned) + `app/middleware/` + `app/channels/` (when channels enabled) and never puts `app/startup.blood` in `.kardio/generated.json`.
2. `app/startup.blood` implements a stable, versioned **`kardio.Startup`** extension layer (or returns/merges a bundle of wrapping layers) included in the generated server's `provide { ... }` list. Default content is a pass-through layer; advanced users edit only this file to add/wrap layers, replace `kardio.Crypto`/`SessionStore`/`Telemetry`/`Health` implementations, add custom middleware/checks, or tweak startup ordering. Because Blood layers compose in `provide` and outer layers can wrap same-service layers (`layer Wrap: S needs { S }`), this works with static typing and no runtime DI. Document that kardio-owned services have stable layer interfaces; user override layers must honor contracts.
3. Generated `app/generated/server.blood` contains no project logic beyond: version marker, generated `main`, `provide { std.sys.Host, kardio.Http.DefaultLayers, app.generated.Routes, app.startup.Layers, ... }`, and call `kardio.Http.run(...)`/serve; it loads the configured profile/config at startup via kardio runtime and passes typed startup options; does not hardcode secrets or per-app dynamic values.
4. **Custom opt-out:** with `runtime = "custom"`, `kardio check`/dev/build use the user-owned `package.blood` entry and do not require `app/generated/server.blood`; docs explain the contract (`kardio.Http.run`/`kardio.Http.serve` accepting the app's `Routes` layer and startup config). Generated files may remain in tree unused or be removed. `kardio check` flags `runtime = "custom"` with no entry/Startup contract, and warns when generated mode's server is hand-edited (manifest hash mismatch → existing `kardio::generated::user_edited` behavior).
5. **Hook evolution:** `kardio.Startup` has a versioned template/hook marker; generated server embeds `startup_contract_version`; `kardio check` warns/errors when `app/startup.blood` implements an older hook version and emits a verified diff patch/migration hint when mechanical. New optional hooks get default implementations so old startup layers keep compiling; required hook changes bump contract version and are gated by deprecation policy (Pattern 7).
6. **Advanced extension without editing generated files at all:** most users extend via config; next via `app/middleware/*.blood`, `app/channels/*.blood`, `app/jobs/`, models; `app/startup.blood` is intended primarily for wiring custom service layers/adapters/lifecycle hooks, not forked runtime copy. Keep generated server thin (~entry+provide+run), so upgrades never require generated-file edits.

### Pattern 7: Non-breaking upgrades and deprecation policy (D-32)

**Goal:** avoid breaking changes where possible; newer APIs surface soon-to-be-deprecated/deprecated warnings via compiler/check; removed/already-deprecated usage yields compile/check error with migration hint.

**Constraint from Blood 0.0.24:** no user-facing deprecation attribute/lint mechanism for package functions was found in `std.sig`/`pkg.sig` or `blood guide`/binary strings (searched for `deprecated`; only proto generated fields matched); `blood lint` has compiler lint rules but not package-API deprecation; Blood's own evolution uses `blood rewrite --to/--from` migration files with `.Rename`/`.Note` rules (0.0.24: 57 `.Rename`, 78 `.Note`). `[VERIFIED: blood 0.0.24 sig/guide probes + to-0.0.24.blood]` Therefore Kardio must encode API/template deprecations in `kardio check` and package compatibility wrappers, not rely on a Blood attribute yet.

**Concrete policy and mechanisms:**

1. **Surfaces and version markers:** treat `kardio` public symbols/services/types, generated files, `kardio.toml` keys, and docs/templates as versioned API. Mark generated files with a header comment carrying `generated_by`, `kardio_version`, and generated/template schema version; include `kardio_version`/`template_version` in `.kardio/generated.json` (bump `schema_version` of generated manifest only if breaking). `kardio.toml` carries app config; package `version` is `kardio` package version. `kardio check --json` may expose `template_version` warnings.
2. **Deprecation lifecycle:** `current` → `deprecated` (warn; replacement + removal target published; keep forwarding wrapper so code still compiles) → `removed` (error; remove wrapper or reject template/config key). Use SemVer guidance (minor release introduces deprecation; removal only in next major, with the pre-1.0 caveat that README says no API stability before 1.0 — still apply at least one minor release warning) `[CITED: https://semver.org/#how-should-i-handle-deprecating-functionality]`; Python PEP 387 requires warning before removal and a deprecation period `[CITED: https://peps.python.org/pep-0387/]`; Go v0/v1 stability model `[CITED: https://go.dev/doc/modules/version-numbers]`; Rust warn-by-default `deprecated` lint and future-incompatible lints `[CITED: https://doc.rust-lang.org/rustc/lints/listing/warn-by-default.html]`; Blood rewrite `.Rename`/`.Note` precedent above.
3. **Registry in `kardio` CLI:** a versioned deprecation table (source data in `kardio` package; e.g. generated/embedded Blood const or TOML file) entries `{ surface: "symbol" | "config_key" | "template" | "generated_file", id/slug, deprecated_since, removed_in?, replacement, message, patch? }`. `kardio check` scans user source/route/model/middleware/channel files + `kardio.toml` + generated manifest/template markers:
   - deprecated usage → `severity: "warning"`, code `kardio::deprecation::<slug>`, contract/hint/patch when mechanical (`toml` edit/verified diff), exit 0 (per D-13 warning policy);
   - removed usage or use after declared removal → `severity: "error"`, same code area + migration hint/patch, exit 1; if removal means Blood compiler also fails, `kardio check` still runs its static checks/table first or merges diagnostic so the migration hint is visible;
   - template/generated marker stale/deprecated → warning `kardio::generated::stale` (regenerate via `kardio gen`/`sync`, never silent overwrite); removed template/version → error with migration patch.
4. **Compatibility wrappers and config:** keep deprecated `kardio` functions/types as forwarding wrappers documented in table until removal; for removed APIs, leave migration note in `IMPLEMENTATION-NOTES`/`UPGRADE`. `kardio.toml` parsing should validate known keys against current/deprecated/removed status (unknown keys → warning/error with hint; current `load_config` silently ignores unknown keys — extend carefully for Phase 2 keys without breaking old apps). `kardio new`/`gen` emit current templates; `kardio sync` updates generated sections; no user-owned file overwrite.
5. **Blood-upstream changes:** pin/update `package.lock`; use `blood rewrite --to --from` previews in upgrade playbook; normalize compiler failures through existing `kardio::blood::error` + contract/hint, and add deprecation notes for renamed symbols where Blood's migration file has `.Note`; parse `blood lint --json` new `findings` shape for CI; document target toolchain in `IMPLEMENTATION-NOTES`/AGENTS and update templates/tests in same commit. For generated apps unable to migrate automatically, `kardio check` should surface stale `kardio_version`/toolchain mismatch as warning/error with upgrade steps.
6. **Docs/changelog:** every deprecation/removal has a changelog/upgrade entry and updated docs; `CHANGELOG.md`/`UPGRADE.md` (when added) list deprecated/removed surfaces and patch examples; `kardio check --deploy` may flag production use of soon-deprecated config only as warning (not blocker unless security).
7. **Migration command (follow-up):** `kardio upgrade`/`kardio check --fix` could apply verified patches and run `blood rewrite`; Phase 2 only needs registry + diagnostics/patch hints + template version markers; Wave 0 test includes constructing a synthetic deprecated/removed symbol fixture to prove warn/error exit codes.

### Pattern 8: HTTP hardening defaults, profiles, security middleware/config mapping

- Map `[server]` and `[server.limits]` config (with `[profiles.*]` overrides) into `pkg/http` structs: `http.Config { max_body, max_chunked_wire, max_head, max_headers, idle_ms, read_progress_ms, write_ms, linger_ms, linger_max_bytes, max_requests, queue_at_cap }`, `http.ServerConfig { addr, port, reuseport, config, max_conns, tick_ms, drain_ms, handshake_timeout_ms }`, `http.OffloadOptions { max_in_flight, retry_after_secs }`/`http.WorkerConfig`, `http.H2Config { max_streams, max_body, max_buffered, max_header_list, max_header_fields, max_continuations, ... }`, `http.SseConfig { max_queue_bytes, heartbeat_ms, write_timeout_ms }`, `http.SseHubConfig { max_pending_per_conn, max_topics, max_topics_per_conn }`. `[server] workers` sizes only the worker broker/pool, not shards (D-23); `max_conns`, `max_in_flight`, `drain_ms` remain server controls.
- Verified starting values: pkg/http constants/defaults `MAX_HEAD=8192`, `MAX_HEADERS=32`, `Config.max_body=1_048_576`, `idle_ms=60000`, `write_ms=30000`, `linger_ms=2000`, `DEFAULT_OFFLOAD_MAX_IN_FLIGHT=64`, `DEFAULT_OFFLOAD_RETRY_AFTER_SECS=1`, `DEFAULT_SSE_MAX_QUEUE_BYTES=262_144`, `DEFAULT_SSE_HUB_MAX_PENDING=256`, `DEFAULT_SSE_HUB_MAX_TOPICS=4096`, `DEFAULT_SSE_HUB_MAX_TOPICS_PER_CONN=64`, `DEFAULT_WORKER_MAX_RESPONSE_BYTES=16_777_216`, `H2Config.max_streams=256`, `H2Config.max_body=1_048_576`, `H2Config.max_buffered=8_388_608`; existing template `[server]` has `bind = "127.0.0.1:4000"`, `workers = "auto"`, `max_conns = 10000`, `max_in_flight = 64`, `drain_ms = 5000` and `[security] cookie_secure = true`, `csp = "nonce"`, `csrf = "token_origin"`. `[VERIFIED: 0.0.24 pkg.sig; templates/kardio.toml read]`
- Safe defaults should keep those caps and add explicit `[server.limits]`: body plan thresholds (Buffer/Spool/Pipe/Worker), max body/chunked wire, header/request-line caps, idle/read-progress/write timeouts, compression/inflate caps (bounded `std.compress` + `http.decode_content` max bytes/zstd window, ratio guard), H2 caps, WS frame/message caps and queue bounds, SSE queue/heartbeat limits. Exact numeric tuning is agent discretion + must be benchmarked/documented (see Assumptions/Open Questions); default to conservative values rather than disabling limits, and make `kardio check --deploy` warn/error when a prod profile weakens them (e.g., zero/unbounded timeouts, huge headers/body, disabled compression ratio guard, wildcard CORS, missing Host/Origin allowlist, literal/placeholder secrets, missing CSP, insecure cookies/TLS).
- Route/group overrides in `routes.blood` (grammar discretion): per-route/group body plan/max_body/limits, auth/security policy; lowering feeds `RoutePolicy` (`route_kind`, `max_body`, `encoding`, `body_plan`) into `RouterBuilder.add_endpoint`/`add_with_plan`/`add_stream`; `kardio check` validates overrides against route/handler contracts and generates route/group metadata for `routes --json`/`map`.
- Security middleware order: request ID/trace context → Host/Origin/trusted-proxy validation → security headers/CSP nonce (with response header hook) → session load/CSRF validation for session routes → rate limiting (Phase 5 service; wire hooks now) → handler; middleware `after` step can inspect response before commit. `pkg/http` `CorsConfig` fail-closed helper `cors_preflight`/`apply_cors`; `ProblemPolicy` production/development modes; cookie flags from `http.CookieOptions` plus explicit `__Host-`/HTTPS logic.
- `check --deploy` semantics: normal `kardio check` keeps D-13 (warnings exit 0); `--deploy` treats insecure production defaults/missing protections as `severity: "error"` (exit 1) with contract diff/hint/verified `kardio.toml` patch, while TLS boundary plain warning (`kardio::tls::direct_in_prod`/`nonloopback_bind`) remains a warning on `check` and is escalated only by `build` refusal/`--deploy` policy as documented. Need explicit tests for exit codes.

### Anti-Patterns to Avoid

- **Runtime route parser or reflection routing:** all route matching goes through lowered route tables + compiled `pkg/http` Router; never add a runtime string parser or dynamic dispatch map built from files.
- **Single-reactor singletons across shards:** do not share one `http.WorkerPool`, `http.SseHub.Memory`, or non-shareable `Exchange` across shard tasks; `ConnId` is reactor-local (slot/generation), causing cross-shard collisions and failed `claim_reactor`.
- **Using `serve_sharded_until` for Exchange:** it is `Handler`-only; silently loses SSE/Upgrade/WorkerLane/offload behavior.
- **Blocking reactor/worker on idle realtime connections:** never run a per-connection blocking read loop on the bounded request worker pool; detach to a dedicated multiplexer/poll loop.
- **Ambient request/session/user/flash/logger/service locator:** all data flows through typed parameters, `needs`/`fails`, and `provide` layers; no globals/thread-locals.
- **Hand-rolling HTTP/framing/JSON/crypto/compression/WebSocket:** use `pkg/http`, `std.json`, `std.crypto`, `std.compress`, verified codecs; only small missing pieces (Accept negotiation, multipart, CSS/security policy builders) belong in Kardio with unit tests.
- **Generic service operations / dynamic layer factories:** Blood services are monomorphic; generate concrete `Routes`/channel adapters and use concrete service types, not generic ops or runtime DI.
- **Unbounded bodies/queues/headers/compression:** every input, queue, fan-out, and decompression needs a cap and cancellation/cleanup path; `Spool` without `max_bytes` is refused by pkg/http API derive and must be refused by Kardio lowering/check.
- **Trusting `X-Forwarded-*`/Host/Origin/`traceparent` by default:** empty trusted-proxy list, deny-by-default CORS/Host/Origin, sanitize/validate IDs before logs/traces; never echo attacker values in problem details.
- **Returning stack traces/secrets/cookies in errors/logs:** redact at source, use `ProblemPolicy.Redact` for prod/test, safe stable codes, no response echo of raw secrets.
- **Editing generated files / silent regeneration:** `app/generated/*` is manifest-protected/do-not-edit; user customization lives in config + `app/startup.blood`/user modules; generator refuses user-edited overwrite.
- **Relying on `Outcome.Upgrade` from WorkerHandler or TLS detached upgrades:** documented 501; handshake stays on reactor exchange and TLS must terminate at proxy for Phase 2.
- **Calling unsupported refined `.check()` / direct refined construction:** traps or `unsupported_type`; decode/validate through generated boundary.
- **Double-writing or ignoring HTTP status/header framing:** use response helpers; don't set forbidden headers/content-length manually; `on_send` must preserve required `Connection`/`Content-Type` semantics.
- **Writing docs/examples as working before implemented:** follow AGENTS.md status labels; pass `blood check` on doc examples.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| HTTP/1.1 head parsing, framing, CL/TE ambiguity, chunked decoding, deadlines/limits | Custom request parser/framing in Kardio | `pkg/http` `Conn`/`Config`/`RequestHead`/`ChunkedDecoder` + `Router`/`Exchange` | Parser handles RFC 9112 edge cases, smuggling defenses, zero-copy spans, timeouts, header limits; custom parser would be a security hazard. |
| Route matching trie/regex engine | Runtime route matcher | `pkg/http` `RouterBuilder`/`Router` + compiled route ids; lower `{param}`/`*catch-all`/affix patterns | Already compiled, conflict diagnostics (`RouteConflict`), backtracking caps, allow/OPTIONS* behavior. |
| JSON encoder/decoder/escapes | Hand JSON parser/formatter | `std.json` derive, `decode_bytes`, `Cursor`/`Pull`/`Doc`, `Response.problem_json` + `@std.Json(flatten)` | Escaping/UTF-8/number/depth rules; map `std.json.Bad` to ValidationError. |
| Crypto primitives | Argon2id/AES-GCM/ChaCha20/HMAC/HKDF/SHA/ct_eq/CSPRNG or custom KDF | `std.crypto` via `kardio.Crypto` (Argon2id, AEAD, HMAC/HKDF, SHA, `ct_eq`, `Secret`/`Wipe`, `SipKey`/`std.sys.Random`) | Project locks trusted Blood crypto backend; custom crypto forbidden; unaudited warning remains. |
| Compression/decompression | gzip/zlib/zstd codecs or unbounded inflate | `std.compress.gzip/deflate/zstd` bounded decoders + `http.decode_content` with max bytes/window | Prevent inflate bombs/DoS; maintain wire correctness. |
| WebSocket handshake/frame codecs | RFC 6455 parser/sha1/base64 accept-key code | `http.websocket_accept_key`, `http.ws_encode_frame{,_into}`, `http.ws_decode_frame`, `http.write_websocket_upgrade` | Validates header/key/frame rules/UTF-8/control/close codes; Kardio only adds connection state machine and limits. |
| Static file serving/Range/ETag/conditional/symlink | Custom file server/path resolver | `http.open_static_file`/`serve_file`/`FileOptions` (`SymlinkPolicy`), `file_etag`, `check_conditions`, `parse_byte_range`, `StaticReply` | Handles traversal/symlink/Range/conditional/HEAD/nosniff; Kardio selects manifest/precompressed/SRI variant above it. |
| Cookies/flash/session signing primitives | Custom Set-Cookie parser/formatter/signature scheme | `http.Cookie`/`CookieJar`/`CookieOptions` parsing/formatting + `kardio.Crypto` HMAC/AEAD/ct_eq for signing/encryption | Avoid CR/LF/attribute parsing bugs; crypto is backend-verified. |
| CORS | Ad-hoc Origin parsing/headers | `http.CorsConfig`, `http.cors_preflight`, `http.apply_cors` (fail-closed, no `*` with credentials) | Existing tested policy; configure allowlists explicitly. |
| Error envelope | Custom JSON problem format | `http.ProblemDetails`, `ProblemPolicy`, `Response.problem_json` with `@std.Json(flatten)` extension body | RFC 9457 fields/status clamping/prod redaction; stable `code` extension in kardio wrapper. |
| Signal handling, bind/SO_REUSEPORT, server drain/readiness handles | Raw OS signal/fd loops | `std.sys.Signals`, `http.BoundServer`/`ServerHandle` (`bind`/`run`/`shutdown`/`wait`/`set_ready`), `listen_reuseport_on`/`listen_shards` | Correct shutdown/drain/readiness/waker behavior; no fd leaks. |
| Structured concurrency/worker pool/cancel tokens | `std.os` threads, ad-hoc atomics/condvars | `std.tasks.scope`/`fork`/`all`/`race`/`with_timeout`, `CancelSource`/`CancelToken`, `PoolTasks`/`Tasks.Deterministic` | Compiler-checked scoped ownership/cancellation and deterministic tests; raw Tasks lifecycle restricted in 0.0.24. |
| Typed validation error fields | Custom field error JSON | `std.json.Bad` field/path mapping to `kardio.ValidationError` (generated parse boundaries) | Avoids traps and leaks; future multi-error model Phase 3 extends same shape. |
| Asset fingerprint/build pipeline | Runtime directory scan/fingerprinting | `schemas/assets.schema.json` + `.kardio/assets.json` manifest (Phase 5 build writes; Phase 2 loads) | Perf/immutability/contract; no runtime FS scan; D-27 boundary. |
| Content negotiation parser (missing in pkg/http) | Rely on crude `Accept: */*` contains checks | Small pure `kardio` parser for media ranges/q/wildcards + unit tests | No pkg/http server Accept parser verified; must handle 406/Vary correctly; keep scope small. |
| Multipart parser (missing in pkg/http 0.0.24) | Unbounded string split or pkg-specific hack | Kardio `upload` module over bounded body slices/streams, limits/MIME/magic-byte checks, cleanup via `defer`/`errdefer` | Correct boundary/headers/limits/disconnect cleanup; document pkg/http gap. |

**Key insight:** the runtime is thin over three verified cores — `pkg/http` (transport/parsing/codecs), Blood stdlib (JSON/crypto/compression/tasks/sync/sys), and generated compile-time contracts — while Kardio explicitly owns only the integration seams these do not cover: multi-shard worker broker/Hub-backed SseHub, typed dispatch/extraction/error mapping, sessions/CSRF, middleware chain, multipart/asset manifest, and deprecation/bootstrap policy.

## Common Pitfalls

### Pitfall 1: Assuming `pkg/http` `serve_sharded_until` or `WorkerPool` supports the full Exchange runtime
**What goes wrong:** Planning `kardio.Http` around `http.serve_sharded_until` + `WorkerLane.FromPool` + `SseHub.Memory` compiles initially but loses SSE/Upgrade/offload or fails at runtime when a second reactor claims the same pool/hub (`claim_reactor` rejects foreign reactor; `ConnId` is reactor-local). `serve_sharded_until<H: Handler>` only accepts Rung-1 `Handler`, so `Outcome.Sse`/`Outcome.Upgrade`/`WorkerLane`/`PipeLane` cannot flow through it.
**Why it happens:** `http.Exchange` is intentionally non-`shareable`; `WorkerPool` and `SseHub.Memory` are single-reactor-owned; only `serve_exchange`/`BoundServer.run` support `Exchange`, and those are single-reactor.
**How to avoid:** Build per-shard `Exchange` layers in shard tasks, a shared multi-reactor `WorkerLane`/Hub-backed `SseHub` adapter, and a shard supervisor over `BoundServer.bind(ServerConfig { reuseport: true, ... })`; keep single-reactor helpers for tests/single-shard only.
**Warning signs:** `claim_reactor` returns false, `route` collisions/`ConnId` mismatch across shards, tests only exercising `TestServer` (which sets `SseHub.None`/`WorkerLane.None`).

### Pitfall 2: Keeping Phase 1's alphabetical middleware ordering and `:param` path syntax
**What goes wrong:** `src/cli/lower.blood` (`lower_sorted_names`) and `src/cli/analysis.blood` (`sorted_strings(d.middleware)`) reorder middleware alphabetically, and `src/cli/parse.blood` lacks `group` blocks, full param extraction, stream middleware, and route-kind metadata; `pkg/http` `RouterBuilder` only understands `{param}`/inline-affix/`*catch-all` patterns, so docs-style `/users/:id` patterns fail `RouteConflict.InvalidPattern` (or are treated as literals).
**Why it happens:** Phase 1 asserted sorted middleware (`src/cli/parse_tests.blood` lines 118-143) before D-06 existed; parser only reads `RouteDecl`/`ChannelDecl`/`StreamDecl` basics (`decl_first_param_type` reads only the first parameter).
**How to avoid:** Preserve declaration order end-to-end, add `group "/prefix"` + nesting, add middleware to `StreamDecl`, capture full parameter lists/types/locations, translate `:name` to `{name}` and wildcard syntax during lowering, and update Phase 1 tests/schemas; validate patterns with `RouterBuilder`-compatible checks in `kardio check`.
**Warning signs:** Middleware order tests expect `["auth","zeta"]`; route lowering tests assert alphabetical arrays; streams have empty middleware; generated route table drops groups/channels.

### Pitfall 3: Breaking frozen JSON contracts and template drift
**What goes wrong:** Adding fields to `kardio check --json` / `map --json` or changing `contract.kind` without schema changes breaks `schemas/check.schema.json` (`schema_version` const `"1"`, `contract.kind` enum has only `needs`, `fails`, `route`, `sql`, `schema`, `tls`, `mode`, `view`, `seo`, `hub`) or `schemas/map.schema.json` (`additionalProperties: false`, `schema_version` const `"1"`, channel has no `middleware`). Template changes break the byte-identical drift test (`templates_tests.blood`) and exact file counts in `new_tests.blood` (`result.files.len() == 17` fullstack / `14` API expectations in mode/routes tests).
**Why it happens:** Phase 1 deliberately locks output shapes and embeds `templates/kardio.toml`/`templates/SKILLS.md` in `src/cli/templates.blood`; new Phase 2 metadata (groups, built-in health, channel lifecycle, model specs, deprecation) is not representable in current enums/strict objects.
**How to avoid:** Treat DOCS-01 first plan as schema/contract decision: either bump `schema_version` to `"2"` (and update tests/docs/consumers) or add optional fields/expand `contract.kind` under a documented version-compatible change (strict `additionalProperties:false` means new fields require schema edits); synchronize `templates/*` with embedded templates and tests; update file-count expectations and mode tests in same change.
**Warning signs:** schema validation tests fail with additionalProperties; `kardio map --json` routes contain unlisted fields; `templates_tests` drift; `new_tests` expects old file set.

### Pitfall 4: Trapping on refined JSON fields or assuming `view str` header/param zero-copy
**What goes wrong:** Constructing refined types directly traps on violation; `Email.check(s)` is rejected by Blood 0.0.24 (`unsupported_type`: "a `str` check would move borrowed bytes into `Some`: use the trap form `T(s)` until refined str is supported"). A probe confirmed `std.json.decode<User>` with invalid refined `Email` returns `std.json.Bad` (catchable), not a trap, so decoding is safe **if** mapped. Separately, `pkg/http` `Request.header`/`Request.param` return owned `str` (`http.text` copies) and no public `[u8] -> view str` API exists; declaring all raw `view str` params zero-copy would be false.
**Why it happens:** Blood refinements have no non-trapping `.check()` for `str`; pkg/http exposes borrowed `[u8]` (`Request.path()/query()/body_bytes()`, `params` spans, `route_pattern -> Option<view str>`) but not borrowed `view str` over headers/params.
**How to avoid:** Decode via `std.json.decode_bytes<T>`/`decode<T>` in generated adapter `try`, catch `std.json.Bad`, map field/location to `kardio.ValidationError`/422 problem; never call `.check()` or unguarded `T(raw)`; offer raw `view [u8]` opt-in for true zero-copy and document `view str` borrow-of-temporary limitation (or future compiler/pkg/http support); test invalid refinement/body payloads in `Http.Memory`.
**Warning signs:** Handler test traps/process exits; raw `view str` extractor calls `http.Request.header` and claims no allocation; generated code calls `Email.check`.

### Pitfall 5: Assuming body Spool/multipart/HTTP2/H2 and worker SSE are already in `pkg/http`
**What goes wrong:** `http.CompletedBody.Spooled` is explicitly "not yet produced" in 0.0.24 (`Spool` routes arrive as `Buffered` under the non-widening cap); `pkg/http` has no multipart parser; `BoundServer.run`/`serve_exchange` are HTTP/1.1 (HTTP/2 is separate `H2Socket`/`accept_tls`); `Outcome.Upgrade` from a `WorkerHandler` returns `501`; `Outcome.Sse` produced by a worker must be subscribed in `Exchange.on_send` (connection isn't an open SSE stream while worker runs); `TestServer`/`call_exchange` uses `SseHub.None` and does not deliver live SSE/`on_close`.
**Why it happens:** The 0.0.24 exchange seam intentionally defers spool and multipart; H2 and TLS transport are separate primitives; worker result serialization caps reply size (`WorkerConfig.max_response_bytes`, default 16_777_216) and rejects Upgrade.
**How to avoid:** Implement Kardio `upload`/`BodyStore` multipart + bounded spool/cleanup above buffered Exchange bodies, explicitly document pkg/http limits in `IMPLEMENTATION-NOTES`; map H2 config caps for deployments that add H2; handle WS upgrades on reactor Exchange; subscribe SSE in `on_send` and test live SSE/WS paths with a deterministic in-memory transport/adapter tests rather than relying on single-shot `TestServer`; always provide `max_bytes` for Spool plans in lowering/check.
**Warning signs:** Plan task says "enable pkg/http spool/multipart/HTTP2 support"; tests assert live SSE on `TestServer`; worker channel route returns 501; large uploads unexpectedly buffered in memory.

### Pitfall 6: Cancellation and structured scopes disconnected from the HTTP lifecycle
**What goes wrong:** Creating a `scope` inside a worker without a shared `CancelSource` means client disconnect/drain never cancels in-flight work; calling raw `std.tasks.Tasks.scope_enter`/`fork`/`join_raw` requires `std.Unsafe` in 0.0.24; assuming cancellation wakes everything (`Semaphore.acquire`, `Latch.wait`, non-cooperative DB calls are not woken); calling `Exchange.on_close` is not guaranteed for every mid-body failure (documented: not invoked when request fails mid-body after `check_head`).
**Why it happens:** Cancellation in Blood is cooperative through the current task scope and cancellable `std.sys`/service operations; worker offload runs in a different task/scope from the reactor; realtime connections need connection-scoped cancel sources.
**How to avoid:** Register request/connection `CancelSource` handles in a shareable registry before worker offload; `Exchange.on_close` (and realtime peer close/overflow/drain) calls `cancel`; workers enter scope bound to that source (`scope_context`/token where supported), use `scope`/`fork`/`with_timeout`/`CancelSource`/`CancelToken` only (never raw lifecycle ops), and make services cancellation-aware; test disconnect during slow handler with `WorkerHandler`/deterministic Tasks plus cancellation assertions; ensure worker finishes before slot release.
**Warning signs:** Slow handler keeps running after client EOF; `tasks` compile error requiring `std.Unsafe`; test only checks stale response discarded, not child `needs` cancellation; semaphore waits hang on cancel.

### Pitfall 7: 0.0.24 ownership/read-only-slice rules break generated extractors or views
**What goes wrong:** Taking owning/linear parts from borrowed values without `.clone()` errors; writing through read-only slices/cuts is refused (must use `.view_of_mut()`); generic `mut` root clones keep wrapped views read-only; views cannot outlive their lender (request buffer/owned temp); moving from read params/indices fails.
**Why it happens:** 0.0.24 tightened borrow/read-only/ownership checks and `Request` body/header buffers are owned by `req.rx`; 0.0.23 seed did not stress these.
**How to avoid:** Generated extractors clone/own values before returning/storing, keep borrowed views only within the handler call, use `.view_of_mut()` only on explicitly owned mutable buffers, never return slices of locals, and run `blood check`/tests on 0.0.24 after every lowering template change; watch `view_escapes` regression (#8021) workaround (`let` binding `?` temporary in loops).
**Warning signs:** `owned_view`, `live_view`, `moved_read_param`, `mut_place_empty`, `cannot_mutate_immutable_borrow`; `view_escapes` false rejection in generated loops.

### Pitfall 8: Request ID/trace IDs collide across shards or trust untrusted headers
**What goes wrong:** Using `http.RequestMeta.request_id` (monotonic per `ExchangeSession`/`TestServer`, resets on each new session) as external `X-Request-ID`/trace ID collides across shards and restarts; blindly accepting `X-Request-ID`/`traceparent` lets attackers spoof logs/trace context; unsanitized header chars enable log injection. 0.0.24 `std.log.SpanContext.parse_traceparent` handles validation; duplicate `traceparent` headers yield `.None` per migration note; `RequestMeta.trace` is now `Option<std.log.SpanContext>`.
**Why it happens:** `RequestMeta` is per-exchange-session numeric correlation metadata, not a globally unique user-facing request ID; trusted proxy/trusted trace config is required by D-25.
**How to avoid:** Generate a separate external request ID (CSPRNG bytes/hex via `kardio.Crypto`/`std.sys.Random`, or deterministic counter+RNG under test profile), validate/sanitize incoming `X-Request-ID` with strict charset/length at `check_head`, accept traceparent only from configured proxy CIDRs/explicit profile; create downstream spans with `std.log.TraceId`/`SpanId`/`SpanContext.child`; echo safe ID on response `X-Request-ID`; never log raw headers/secrets.
**Warning signs:** Two shard logs print same request id; tests only assert non-empty header; arbitrary `X-Request-ID` reflected/logged; duplicate traceparent parsed as valid.

### Pitfall 9: Session/CSRF/cookie mistakes and `Http.Memory` divergence
**What goes wrong:** Setting cookies on read-only/lazy session requests; committing `Set-Cookie` before response boundary or losing it on error/redirect; insecure cookie flags in dev leaked to prod; `Secure` cookies never sent by in-memory HTTP client if its host/scheme is http, making session tests silently lose state; CSRF token compared with `==` (timing leak) or checked without `Origin`/`Sec-Fetch-Site`; CSRF state treated as global/ambient; static JSON routes unnecessarily requiring CSRF token.
**Why it happens:** `pkg/http` `CookieOptions` defaults `http_only: true`, `secure: true`, `same_site: SameSite.Lax`; browsers/cookie jars enforce Secure; session lifecycle is explicit and lazy.
**How to avoid:** Centralize session commit in response wrapper/`on_send`; lazy-create only on write/token request; test origin should be HTTPS or explicit test-jar policy matching dev; compare CSRF tokens with `std.crypto.ct_eq`/fixed length; enforce token + Origin/Sec-Fetch-Site on cookie-session unsafe methods; keep bearer/stateless routes exempt; write deterministic `SessionStore.Memory`/`Crypto.Memory` tests with `Clock.Fixed` and cookie jar; rotate/revoke on auth later; never log cookie/token.
**Warning signs:** `Set-Cookie` on GET, session cookie appears in `Http.Memory` tests that expect anonymous; CSRF passes with missing Origin/token; constant-time review fails.

### Pitfall 10: Generated app `kardio` dependency, package lock, and workspace fixture traps
**What goes wrong:** Running Blood 0.0.24 on unchanged repo fails lock check (`toml`/`diff` pinned v0.0.23); generated app `Dep { name: "kardio", source: .Path { path: "../kardio" } }` fails outside a workspace ("does not resolve to a workspace member; declare both packages in a workspace at their common ancestor"); workspace members cannot be symlinks (`is a symbolic link, and a package path is a real directory inside the checkout`); workspace members must be inside checkout and workspace root needs one `package.lock`; fetched packages require consumer `Dep` caps/grants (`blood pkg add http --dry-run` output above); `blood rewrite` does not edit `package.blood` for moved external packages.
**Why it happens:** Blood packages are Git/workspace resolved, no central registry; Phase 1 generated apps were stdlib-only (D-05), Phase 2 introduces `kardio` dependency before HARD-04 publication; local dev path dependencies must be workspace members with root lock.
**How to avoid:** Upgrade repo lock to v0.0.24; update fixture locks; for Phase 2 tests build a temp workspace containing a real copy of the kardio package + generated app (root lock updated) or choose a committed integration fixture workspace; document `blood pkg add kardio` caps/grants; eventually pin `kardio` Git tag/commit in generated `package.blood` (Phase 12 publication) and never rely on symlinks/untracked locks; include workspace fixture copy helper in tests or CI.
**Warning signs:** `blood check` error "package.lock ... expected refs/tags/v0.0.24"; "does not resolve to a workspace member"; symlink refusal; generated app tests fail only outside repo root.

### Pitfall 11: Profile merge, TLS warning, and `check --deploy` exit semantics
**What goes wrong:** Current `load_config` in `src/cli/project.blood` only reads top-level `[app]`, `[db]`, `[queue]`, `[channels]`, `[capabilities]`, `[admin]` and capabilities; it never merges `[profiles.prod|test]` into effective server/security/channel settings (only `tls.blood` reads `profiles.prod` for warnings). Implementing new `[server.limits]`/security keys without profile merge makes prod checks inspect dev defaults; treating all `check --deploy` blockers as warnings violates SEC-02/D-20 fail-closed, while changing normal `check` warnings to errors violates D-13.
**Why it happens:** Phase 1 only needed `profile` string + TLS warnings; effective config resolution is new.
**How to avoid:** Build one effective-config resolver (base table + selected `[profiles.<profile>]` + nested overrides) used by both runtime startup and `kardio check`/`--deploy`; keep normal `check` TLS warnings `severity: warning` exit 0 (D-13/TLS-01); make `check --deploy` insecure-production findings `severity: error` exit 1 with patch hints; test both modes and profiles; document effective profile resolution in DOCS-01/IMPLEMENTATION-NOTES.
**Warning signs:** `kardio check` reports prod blockers in dev; `check --deploy` exits 0 with placeholder secret; tests mutate `[profiles.prod]` but check sees top-level `[server]` values.

### Pitfall 12: Route lowering missing pkg/http router semantics / health duplicates / methods
**What goes wrong:** `RouterBuilder` adds per-method routes and auto-handles `HEAD`/OPTIONS/405 `Allow` behavior, supports `OptionsStar` and pattern normalization; generated lowering must register exact methods/methods sets, route IDs unique (`DuplicateRouteId`), patterns normalized; temporary `addr`/port binding, `RouterBuilder.add_stream` route kind `Sse` vs `add_with_plan` route kind `Upgrade` mismatch for WebSocket; built-in health routes could be shadowed by user routes (`kardio check` must reject duplicate declarations `/health/live`, `/health/ready`).
**Why it happens:** `pkg/http` has specific `RoutePolicy` fields (`route_kind`, `max_body`, `encoding`, `body_plan`) and method semantics (`http.Method` includes Connect/Trace/Query); docs route syntax uses `:param`; Phase 1 `GeneratedRoute` only method/path/handler/middleware.
**How to avoid:** Lower `RouteKind.Sse` for streams, `RouteKind.Upgrade` for channels, `Reply` for HTTP; register health routes with reserved route ids and mark built-in metadata; validate route ids/patterns/group prefixes at check time; map `WrongMethod`/405 and OPTIONS allow correctly in `Http.Memory` tests; normalize `:param`/wildcards; test duplicate/ambiguous patterns.
**Warning signs:** channel route returned `Reply`; OPTIONS/HEAD tests fail; route pattern contains colon; health route duplicate silently overrides.

### Pitfall 13: Crypto misuse/parameter traps (`std.crypto` unaudited; Argon2 defaults huge)
**What goes wrong:** `Argon2Params.rfc9106_first()` is 2_GiB/1 iteration/4 lanes and `rfc9106_second()` is 65_536 KiB/3 iterations/4 lanes; using first as default blows memory (especially wasm/containers); OWASP minimum is 19 MiB, iterations 2, parallelism 1; `std.crypto.argon2id` validates syntax but does not cap attacker-supplied params; `std.crypto.Secret<T>` is linear, no mlock/MADV_DONTDUMP, `Secret.new` can leave caller-side copy, and `str` does not implement `Wipe` (use `Secret<Vec<u8>>` / `init_with`/`from_mut`); nonce reuse breaks AEAD; comparing tags with `==` leaks timing; `ct_eq`/`ct_eq_fixed` preconditions.
**Why it happens:** Blood's crypto primitives are low-level, unaudited pre-alpha, and RFC 9106 recommended params are large; project trusts them only behind `kardio.Crypto`.
**How to avoid:** `Crypto` owns vetted presets and caps: Argon2id default e.g. `Argon2Params { mem_kib: 19_456 or 46_080, iterations: 2 or 1, parallelism: 1, variant: .Argon2id }` (document benchmark/hardware target), reject out-of-range params; unique 16-byte CSPRNG salts, 32-byte tags; CSPRNG tokens ≥128 bits via `std.sys.Random.bytes`/Crypto layered RNG; AEAD random 96-bit nonce/key ID in sealed format; HMAC/HKDF key separation; use `ct_eq` for token/tag compare; wipe secrets with `std.crypto.Wipe`/`Secret`; never log/expose; document unaudited warning; `Crypto.Memory` fixed key/seed for tests only.
**Warning signs:** Defaulting to `rfc9106_first`; hash parameters from user/config uncapped; `==` on tokens/cookies; secret values in logs; `str` placed in `Secret`.

### Pitfall 14: Deterministic vs native task semantics and pool sizing
**What goes wrong:** Tests expecting deterministic scheduling under `Tasks.Deterministic` only on VM fibers (`blood test --engine vm`); on native, deterministic forks run inline and first `race` arm may win; `PoolTasks` uses OS threads and can make test native; `scope(max_concurrency = N)` requires integer literal; `with_timeout`/cancel doesn't wake `Semaphore.acquire`/`Latch.wait`; spreading `workers` across per-shard pools multiplies thread count; `PoolTasks` width used for both reactors/shards and handler workers if not careful; `WorkerPool` max workers limit (`WorkerLimitExceeded`).
**Why it happens:** Blood task model distinguishes VM fibers (`Tasks.Deterministic`, `SimClock`) from native `PoolTasks`; `http.serve_sharded_until` also uses `std.tasks.Tasks` to fork shard loops; blocking reactor loops and worker tasks share the same Tasks service unless separated/limited.
**How to avoid:** Run runtime concurrency tests with `provide { std.tasks.Tasks.Deterministic, std.tasks.SimClock }` from VM engine; design deterministic scheduling tests for request scopes/cancellation; benchmark PoolTasks width/carrier limits; make `workers` count only worker broker tasks, keep reactor shard loops out of the counted worker set or verify carrier lending under load; test overload/backpressure with `OffloadGate` instead of sleeps; avoid holding locks across awaits/waits.
**Warning signs:** Flaky race/timeout tests native; `PoolTasks` tests unreliable; worker count grows with shards; deadlock when workers wait on channels filled by shards.

### Pitfall 15: Telemetry/log redaction and error leakage
**What goes wrong:** Logging cookie headers, `Authorization`, CSRF tokens, passwords, secret values, session IDs, or raw request bodies; returning raw `fails` fields/`std.sys.IoError` paths to clients in prod; embedding request details/stack traces in HTML error pages; using dev standard log fields in test profile non-deterministically; telemetry `std.log.Field` holds `view str` so it cannot outlive source buffer unless cloned into owned storage.
**Why it happens:** `http.Request.header` returns owned values but `std.log.Field.Str(view str, view str)` borrows; error types often contain messages/paths; handlers may format errors naively.
**How to avoid:** Telemetry service redacts by key/name allowlist at source and deep-clones/sanitizes fields into owned `str` before enqueue; never log full headers/cookies/body; `ProblemPolicy.Redact` for prod/test; stable `code` + request ID only; HTML error renderer never includes exception detail/env; deterministic `Telemetry.Memory` sink for tests; custom telemetry explicit `needs { kardio.Telemetry }`, runtime auto-events exempt; document redaction list.
**Warning signs:** Test snapshots contain token/cookie strings; error responses include `DbError.message`/paths in prod; telemetry buffer references request rx after response; logs differ run-to-run in test profile.

### Pitfall 16: Upgrading Blood itself (pre-alpha) – 0.0.24 known issue and lock discipline
**What goes wrong:** Upgrading repo without `blood pkg update` leaves lock ref mismatch; `blood rewrite --apply` fails on dirty tree after pkg update unless `--allow-dirty`; known 0.0.24 `view_escapes` regression rejects `?` temporary inside loops (#8021); `blood lint --json` field changes break stale parsers; generated apps pinned to 0.0.23 lock fail under 0.0.24; docs/tests mention old version.
**Why it happens:** Blood is pre-alpha with no back-compat promise; package locks ref current toolchain tag; generated docs have hardcoded `0.0.23` hints in CLI/tests.
**How to avoid:** Make toolchain/lock upgrade the first Phase 2 dependency task; update `package.lock`/fixtures and all version literals; run `blood rewrite --to` preview/apply per release notes; wrap `?` temporary in a `let` inside loops until 0.0.25 fixes; update docs/tests in same commit; keep 0.0.23 installed as fallback only; parse Blood JSON by documented schema/version checks; run `blood check/test/lint` on 0.0.24 as acceptance.
**Warning signs:** lock ref error; dirty-tree rewrite refusal; `view_escapes` diagnostic on newly generated code; CI still uses 0.0.23; `Install Blood 0.0.23` assertions.

## Code Examples

Verified patterns from repo/toolchain sources (not invented APIs):

### Existing seed contract pattern (`src/types.blood`, `src/actions.blood`, `src/effects.blood`)

```blood
// Source: src/types.blood:3-10, 22-26 (verbatim excerpt)
/// Request input failed validation.
@derive(Show, Eq)
pub struct ValidationError {
    pub field: str,
    pub message: str,
}

/// Successful creation result, equivalent to HTTP 201 with a body.
@derive(Copy, Show, Eq)
pub struct Created<T> {
    pub value: T,
}
```

```blood
// Source: src/actions.blood:7-15 (verbatim excerpt)
pub fn create_user(body: NewUser) -> Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { ValidationError, DbError, QueueError }
{
    let now = std.sys.Clock.now()
    let user = kardio.Db.insert_user(body)?
    kardio.Queue.push(Task.SendWelcome { user_id: user.id, queued_at: now })?
    Created { value: user }
}
```

```blood
// Source: src/effects.blood:27-39 (verbatim excerpt; adapt later layers to `shareable service`)
pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()

    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError } {
        let email = parse_email(body.email.clone())?
        let name = body.name.clone()
        state.with { mut s =>
            let id = s.next_id
            s.next_id += 1
            let user = User { id, email: email.clone(), name: name.clone() }
            s.users.push(user.clone())
            user
        }
    }
}
```

**Use in Phase 2:** `kardio.Created<T>` already exists; add `kardio.Json<T>` wrapper and `kardio.Html`/response types in the same value-type style. Existing `Db`/`Queue` seed contracts stay compiling (Phase 1 tests); worker-reachable versions must be `shareable service` per HTTP-08. `ValidationError` currently carries one `field`/`message`; Phase 2 maps `std.json.Bad.field`/query/header errors into it, Phase 3 MOD-05 extends to multiple errors without changing the HTTP problem shape.

### Existing app config template defaults (`templates/kardio.toml`)

```toml
# Source: templates/kardio.toml:3-17, 44-52 (verbatim excerpts)
[app]
name = "{{app_name}}"
mode = "{{mode}}" # fullstack (default) | api
profile = "{{profile}}" # dev | test | prod
base_url = "http://127.0.0.1:4000" # absolute URLs for canonical/sitemap/SEO

[server]
# Default: local HTTP for a reverse proxy (Caddy, nginx, HAProxy or Cloudflare).
bind = "127.0.0.1:4000"
tls = "proxy" # "proxy" (default) | "direct-dev" (local only; warned in prod)
# Runtime: one process with sharded pkg/http reactors + bounded worker pool (SPEC §2.6).
workers = "auto" # "auto" (logical cores) | N (raise for blocking DB drivers)
max_conns = 10000 # max open connections
max_in_flight = 64 # max handler jobs; excess returns 503 + Retry-After
drain_ms = 5000 # graceful drain deadline on SIGTERM/SIGINT
```

```toml
# Source: templates/kardio.toml:44-52 (verbatim excerpt)
[security]
# Secrets are loaded at startup into layer state; never read std.sys.Env in handlers.
# secret = "..." lives in the environment/credentials store, not in committed config.
cookie_secure = true
csp = "nonce" # "nonce" (default) | "off" (dev only)
csrf = "token_origin" # token + Origin/Sec-Fetch-Site checks
```

Use these locked template keys/defaults as the base for Phase 2 `[server.limits]`, `[channels] mode`, `[security]` secret refs, allowlists; keep `templates/kardio.toml` and embedded `KARDIO_TOML` in `src/cli/templates.blood` byte-identical.

### Existing generated test prelude (`src/cli/templates.blood`)

```blood
// Source: src/cli/templates.blood:355-361 (verbatim excerpt)
namespace app.tests

// Phase 1 generated apps are stdlib-only (D-05): add the future kardio layers
// (kardio.Db.Memory, kardio.Queue.Inline, kardio.Hub.Memory) when this app
// gains the kardio dependency.
pub bundle TestEnv = { std.sys.Clock.Fixed, std.sys.MemFs }
```

Phase 2 extends this prelude for apps with the `kardio` dependency with `kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory`, `kardio.SessionStore.Memory`, `kardio.Crypto.Memory`, `kardio.Telemetry.Memory` (as implemented), while keeping `Clock.Fixed`/`MemFs` and deterministic isolation.

### `pkg/http` verified server primitives (0.0.24 signatures)

```text
# Source: blood 0.0.24 pkg.sig (verbatim excerpts)
struct http.Config { max_body: u64 = 1048576, max_chunked_wire: u64 = 0, max_head: u64 = MAX_HEAD, max_headers: u64 = MAX_HEADERS, idle_ms: u64 = 60000, read_progress_ms: u64 = 0, write_ms: u64 = 30000, linger_ms: u64 = 2000, linger_max_bytes: u64 = 0, max_requests: u64 = 0, queue_at_cap: bool = false }
struct http.ServerConfig { addr: u32 = LOOPBACK, port: u16 = 0u16, reuseport: bool = false, config: Config = Config {}, max_conns: u64 = MAX_CONNS, tick_ms: Option<u64> = Option.None, drain_ms: u64 = 5000u64, handshake_timeout_ms: u64 = 10_000u64 }
struct http.ServerHandle { .. }
fn http.BoundServer.bind(move config: ServerConfig) -> (BoundServer, ServerHandle) needs { std.sys.Net } fails { std.sys.IoError }
fn http.ServerHandle.shutdown(h: ServerHandle)
fn http.ServerHandle.share(h: ServerHandle) -> ServerHandle
fn http.ServerHandle.release(move h: ServerHandle)
enum http.Outcome { Reply(Response), Pull { head: ResponseHead, flight: FlightId = FlightId {} }, Sse { head: ResponseHead, config: SseConfig = SseConfig {}, flight: FlightId = FlightId {} }, Pipe { upstream: ClientRequest, flight: FlightId = FlightId {} }, Upgrade { head: ResponseHead, flight: FlightId = FlightId {} }, Abort }
struct http.SseConfig { max_queue_bytes: u64 = 262_144, heartbeat_ms: u64 = 0, write_timeout_ms: u64 = 0 }
struct http.WorkerConfig { offload: OffloadOptions = OffloadOptions {}, workers: u64 = 0u64, max_response_bytes: u64 = 0u64 }
```

`BoundServer` is `linear` and must be consumed by `run*` or `close`; `ServerHandle` is shareable but must be `release`d; `SseHub.Memory`/`WorkerPool` claim one reactor; `WorkerHandler` is a shareable service that returns `http.Outcome` (`Outcome.Upgrade` rejected 501). `[VERIFIED: 0.0.24 pkg.sig + pkg/http source]`

### Manual `http.App` compile-at-start dispatch (pkg/http official pattern)

```blood
// Source: pkg/http v0.0.24 README ("HTTP/1.1 server" example, verbatim excerpt)
layer Hello: http.App {
    fn routes(mut b: http.RouterBuilder) fails { http.RouteConflict } {
        b.add(.Get, "/", 0)?
        b.add(.Get, "/hello/{name}", 1)?
    }

    fn handle(mut req: http.Request) -> http.Response {
        if http.unmatched_response(req) is .Some(answer) { return answer }
        match req.route_id {
            1 => http.Response.text(200, "hello ${req.param(0) ?? "you"}\n")
            _ => http.Response.text(200, "try /hello/ada\n")
        }
    }
}
```

`[CITED: https://github.com/anomalyco/blood/tree/v0.0.24/pkg/http]` (`README.md` at tag v0.0.24; fetched raw). Kardio replaces `http.App` with generated `kardio.Routes` + custom `http.Exchange` to support typed extraction/error maps/SSE/Upgrade/offload.

### `pkg/verify` spec fixture (existing repo pattern)

```blood
// Source: tests/fixtures/verify_app/tests/property_tests.blood:1-8 (verbatim)
namespace verify_app

test "invariant" {
    verify.property(verify.TrialOptions { seed: 1, trials: 10, name: "invariant" }) { mut t =>
        let bits = t.draw<u64>()
        bits + 0 == bits
    }
}
```

For Phase 2 companion channel specs (`tests/channels/<name>_model_tests.blood`), use `@derive(std.Json)` generated event enums + `verify.Model`/`verify.spec<M,S,A>`/`Spec.explore`/`conform`/`liveness` instead of `verify.property` when modeling state machines; `verify.property` remains fine for pure invariants/round-trips.

### `std.crypto` verified primitives for `kardio.Crypto`

```text
# Source: blood 0.0.24 std.sig (verbatim signatures)
fn std.crypto.argon2id(password: [u8], salt: [u8], mem_kib: u32, iterations: u32, parallelism: u32, out_len: u64) -> Vec<u8> fails { Argon2Error }
fn std.crypto.aes_gcm_seal(key: [u8], nonce: [u8], aad: [u8], plain: [u8], mut out: std.bytes.Bytes) fails { AeadError }
fn std.crypto.aes_gcm_open(key: [u8], nonce: [u8], aad: [u8], sealed: [u8], mut out: std.bytes.Bytes) fails { AeadError }
fn std.crypto.chacha20_poly1305_seal(key: [u8; 32], nonce: [u8; 12], aad: [u8], plain: [u8], mut out: std.bytes.Bytes) fails { AeadSealError }
fn std.crypto.hmac_sha256(key: [u8], data: [u8]) -> [u8; 32]
fn std.crypto.hkdf_sha256_extract(salt: [u8], ikm: [u8]) -> [u8; 32]
fn std.crypto.hkdf_sha256_expand(prk: [u8], info: [u8], len: u64) -> Vec<u8> fails { HkdfError }
fn std.crypto.ct_eq(a: [u8], b: [u8]) -> bool
fn std.sys.Random.bytes(n: u64) -> Vec<u8> fails { std.os.Errno }
```

`Kardio.Crypto` wraps these with parameter presets (not `Authorization`/`rfc9106_first` default 2 GiB), key ID/nonce envelope formats, and `Crypto.Memory` deterministic layer; use `std.crypto.Secret`/`Wipe` for key storage and never expose raw keys to logs. `[VERIFIED: 0.0.24 std.sig; source argon2.blood params]`

### Proposed `app/startup.blood` extension layer (illustrative skeleton `[ASSUMED]`)

```text
# Proposed; exact kardio.Startup contract to be designed/locked by planner
namespace app.startup

pub layer Layers: kardio.Startup {
    # Pass-through by default. Advanced users may wrap/override kardio services here,
    # e.g. provide custom kardio.Crypto/SessionStore/Telemetry layers or add health checks.
    fn configure(mut spec: kardio.ServerSpec) {
        # defaults preserve generated profile/layer wiring
    }
}
```

Generated `app/generated/server.blood` includes `app.startup.Layers` in its `provide` list; this file is never manifest-tracked or overwritten, and custom entry mode bypasses the generated server while retaining `kardio check` route/runtime checks. No numeric or enum values in this sketch are authoritative until the planner chooses the hook API.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Blood 0.0.23 (old trace types, no `http.Config.max_head/max_headers`, older ownership rules) | **Blood 0.0.24** (`std.log.SpanContext`/TraceId/SpanId; `http.Config.max_head/max_headers`; HTTP/2 late-reset fix; ownership/read-only-slice hardening; raw `Tasks` lifecycle restricted; external derive grants; `blood rewrite --to/--from`) | 2026-12-26 release (commit `41b020de...`) | Target 0.0.24; update lock (`blood pkg update`), docs/tests, extractors; upgrade verified low-cost on repo copy. `[CITED: release notes; verified local probes]` |
| Single-reactor `pkg/http` `Exchange`/`WorkerPool`/`SseHub.Memory` or Rung-1 `serve_sharded_until<Handler>` | Multi-reactor sharded Exchange (SO_REUSEPORT) + global bounded worker broker/`OffloadGate` + Hub-backed multi-shard SSE adapter + detached realtime multiplexer | Phase 2 design (verified APIs; no upstream sharded Exchange entrypoint in 0.0.24) | Must build Kardio runtime seam/prototype; single-reactor helpers only for tests/single-shard fallback. `[VERIFIED: 0.0.24 pkg.sig/source]` |
| Runtime route parser/reflection routing, generic service CRUD, generated DTO boilerplate | Compile-time lowered dispatch from `app/routes.blood`, typed extractors/wrappers, explicit `needs`/`fails`, `@derive(std.Json)` + `std.json.Cursor/Pull` validation boundary | Project spec §2.3/4.3/5; existing Phase 1 lowering | No runtime parser/DI; generated `Routes`/channel adapters; lower `:param` to pkg/http pattern syntax. `[VERIFIED: SPEC/AGENTS]` |
| Stringly-typed realtime topics/events + at-most-once delivery, unbounded per-connection state | Typed channel enums/state machine + typed Hub topics; bounded queues/frame/message/slow-consumer limits; 2026 Phoenix CVE cluster (unbounded channels/messages/presence keys) motivated per-transport caps | Phase 2 (basic) / Phase 9 (full Hub); Phoenix 1.8.x changelog/security notes | Limit queues/topics/messages/fan-out; sanitize presence keys/validate serialization before broadcast; Phoenix model specs; SSE/WS idle outside workers. `[CITED: https://hexdocs.pm/phoenix/changelog.html]` |
| Hand-rolled crypto/TLS in app framework; unaudited TLS in prod | Trust Blood `std.crypto` behind narrow `kardio.Crypto`; proxy-terminated TLS default; direct TLS dev-only; Argon2id OWASP params; CSPRNG/AEAD/HMAC/HKDF/ct_eq/Wipe | Project decision 2026-12-26; OWASP Password Storage/ASVS 5.0 2026 | No custom algorithms; parameter caps/presets; key-ID/nonce envelope; redaction; warning remains that Blood crypto/TLS are unaudited. `[CITED: OWASP cheat sheets; SPEC §2.4]` |
| Auth/CSRF/session implicit global state or SameSite-only CSRF | Explicit `Session`/`SessionStore` effect, opaque signed cookie with secure flags/rotation/revocation, CSRF token + `Origin`/`Sec-Fetch-Site`, stateless API routes exempt | OWASP CSRF Prevention/Session Management 2026; Laravel `PreventRequestForgery`; project D-09..D-11 | Explicit session param + commit boundary; CSPRNG token/ct_eq; lazy anonymous session; no ambient globals. `[CITED: OWASP CSRF/Session cheat sheets; research notes cross-cutting]` |
| Framework bootstrap generated entry users must edit/fork, or fully user-owned entry | Generated thin entry + config-first customization + user-owned `app/startup.blood` layer + explicit custom runtime opt-out; generated-code marker/version/manifest | Laravel `bootstrap/app.php`/providers, Phoenix `application.ex`, OpenAPI Generator config/templates, Go generated-code marker | Keeps no-bootstrap default and advanced extensibility without generated-file edits; versioned hook contract. `[CITED: Laravel/Phoenix/OpenAPI/Go docs]` |
| Ad-hoc breaking changes with git history as docs | SemVer + PEP 387 warning-before-removal + Go v0/v1 + Rust deprecation lint + Blood `rewrite` `.Rename`/`.Note`; Kardio versioned deprecation registry in `kardio check` (warn → error with migration hint/patch) | 2026-12 (0.0.24 rewrite rules; project D-32) | Enforce warnings exit 0 / removed errors exit 1; template/version markers; manifest-gated regeneration; docs/changelog. No Blood `@deprecated` attribute yet — verified. `[CITED: semver.org, peps.python.org/pep-0387, go.dev versioning, rustc lints, release notes]` |
| Manual large integer/body/upload limits or no limits | Safe defaults aligned with pkg/http (`MAX_HEAD=8192`, `MAX_HEADERS=32`, `Config.max_body=1_048_576`, timeouts, `OffloadGate` 64, SSE/WS/H2 caps) + profile/route overrides + `check --deploy` fail-closed diagnostics | pkg/http 0.0.24 defaults; OWASP HTTP Headers/WebSocket guidance | Exact numeric Kardio defaults still subject to discretion/benchmark; never unbounded; `Spool`/multipart missing from pkg/http needs Kardio layer. `[VERIFIED: 0.0.24 pkg.sig]` `[CITED: OWASP Cheat Sheet Series]` |

**Deprecated/outdated:**
- `http.Pool`, `http.FetchRequest`, `http.FetchReply`, `http.FETCH_*`, `http.from_fetch_headers`: removed in 0.0.24; use `http.Client`/`ClientRequest`/`ClientReactorConfig` (Kardio Phase 2 server does not need them).
- `http.TraceContext`: removed/renamed to `std.log.SpanContext` in 0.0.24; use `std.log.SpanContext.parse_traceparent`/`to_traceparent`.
- `Email.check(s)` / direct refined `.check()` on `str`: refused (`unsupported_type`); use validating parser boundary + `std.json` derives.
- `@kardio.*` attributes inside `src/`: never allowed; only target-surface docs/lowering.
- `http.serve_sharded_until` for Exchange, single shared `WorkerPool`/`SseHub.Memory` across shards, hand-rolled HTTP/JSON/crypto/WS/framing: not viable.
- Runtime route parser, ambient globals/DI/service locator, dynamic SQL, custom HTML template DSL: out of scope per project.

## Assumptions Log

> Claims tagged `[ASSUMED]` in this research; planner/discuss-phase should confirm before locking decisions. Verified/cited claims are not repeated here.

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `kardio` will be consumable by generated apps via a Git tag/commit or workspace fixture; generated app `package.blood` source/caps/grants will be derived from final `blood pkg add kardio` output; repo tests can use a temp workspace containing a real copy of the `kardio` package | Standard Stack, Pattern 6, Pitfalls 10 | Generated apps fail dependency resolution or caps checks; CI/offline packaging broken; test fixture strategy may need committed workspace fixture instead of copy |
| A2 | Per-shard `http.Exchange` layers + custom multi-reactor `WorkerLane` broker + realtime multiplexer can be implemented in Blood 0.0.24 using `std.tasks`, `std.sync`, `std.sys.Poll` and shareable handles without compiler/runtime changes | Pattern 2, Pattern 5, HTTP-07/RT-02/RT-03 | If compiler/ownership constraints block, fallback to per-shard `WorkerLane.FromPool` (semantics weakened) or request upstream `sharded Exchange` support; schedule/scope risk |
| A3 | A custom Hub-backed `http.SseHub` service layer can power multi-shard SSE fan-out and wakeups while respecting `SseHub` contract and `ConnId` uniqueness by keying per-shard | Pattern 5, Pitfall 1 | SSE cross-shard fan-out silently broken or wakeups lost; may need per-shard SseHub + Hub fan-out protocol/change |
| A4 | Generated `kardio.Routes` shareable layer + `kardio` wrapper types can hide `pkg/http` types from app source and still allow generated adapters to extract/validate/respond; `kardio` package public API can expose non-generic monomorphic services | Pattern 1/3, HTTP-08 | Generated apps may need direct `pkg/http` dependency/caps or larger API surface; monomorphic wrapper design may need adjustment |
| A5 | Proposed `app/startup.blood` (`kardio.Startup` layer) + `[server] runtime = "custom"` opt-out is the right D-31 mechanism; exact hook names/version field/`provide` ordering are not yet confirmed | Pattern 6, Open Questions | API churn in generated server/templates; user customizations may need rework; if hook layer cannot wrap all services in `provide`, fallback to user-owned bootstrap file |
| A6 | Blood 0.0.24 has no package/function deprecation attribute; Kardio deprecation must be implemented via `kardio check` source/config/manifest registry (Warn→Error) + compatibility wrappers; Blood `rewrite` is only upstream model | Pattern 7, Pitfall? | If Blood adds native deprecation later, duplicate policy; if source scanning too fragile (macros/multiline), diagnostics miss removed usage |
| A7 | Exact numeric hardening defaults/timeouts/body thresholds/compression ratios/WS limits are not yet benchmarked; recommendations start from verified pkg/http/template defaults and require benchmark task/documentation (agent discretion) | Pattern 8, Pitfalls 5/13, Open Questions | Too strict breaks large payloads/throughput; too loose violates safe defaults/check --deploy; performance/SLO mismatch |
| A8 | `pkg/http` 0.0.24 lacks spool-file production/multipart parsing; Kardio can implement bounded `BodyStore`/upload layer over buffered bodies/`BodyIO` without upstream pkg/http changes, or upstream change is not required for Phase 2 acceptance | Pattern 5? Pitfalls 5, Don't Hand-Roll, HTTP-13 | Large uploads stay memory-bounded/limited; temp cleanup semantics may not satisfy strict reading of D-19/HTTP-13 without pkg/http support; may need scope exception/upstream contribution |
| A9 | `Http.Memory` single-shot `TestServer`/`call_exchange` limitations for live SSE/Upgrade (`SseHub.None`, no reactor `on_close`) can be covered by unit/adapter tests + deterministic in-memory transport while still satisfying “same routes in memory”; no ports/network | Pattern 2/5, Validation | Acceptance may expect full live SSE over `Http.Memory`; would need a Kardio in-memory reactor/loopback harness without ports |
| A10 | `SessionStore.Memory`/`Crypto.Memory` deterministic behavior is achievable with `Clock.Fixed`/`Random.Fixed` and `provide`; exact deterministic CSPRNG sequence/state design is TBD; `Http.Memory` secure-cookie handling needs explicit HTTPS-like test host or jar policy | Pattern 4, Pitfall 9 | Deterministic tests flaky/depends on wall clock; session cookie appears missing because `Secure` flag enforced on `http://` memory host |
| A11 | Content negotiation/return-kind defaults can be implemented with a minimal `kardio.Html` wrapper + `Accept` parser and 406/Vary semantics without altering Phase 1 API compatibility beyond template/test updates; Markdown renderer shape TBD | Pattern 3, D-04, HTTP-11 | `str` vs HTML ambiguity causes wrong content-type/default; downstream clients/tests/schema break; requires template/version bump |
| A12 | `blood toolchain install 0.0.24` works via same release path as downloaded archive; network/package fetch for `http` is available at implementation time or cache can be prewarmed; offline CI needs pre-fetched package cache | Environment, Blood v0.0.24 Evaluation | Offline/CI build blocked; toolchain install fails; need vendored/prewarmed package cache or stay on installed state |
| A13 | Channel/normalized `pkg/verify` companion binding and generated topic constructors/`ChannelOutcome`/fatal classification can be lowered from signature/source metadata without a custom DSL; exact formats are open | Pattern 5, D-14/D-18, Open Questions | `kardio check` cannot verify type binding/real-time presence robustly; model specs require generated helper/manual glue or DSL addition (forbidden) |
| A14 | Blood 0.0.24 `pkg/http` runtime behavior for sharded/per-shard Exchange + worker broker has not been exercised end-to-end (only signatures/source/unit APIs inspected); runtime prototype may uncover hidden constraints (e.g., `Exchange` service per-task `provide`, `PoolTasks` carrier lending, worker capture rules) | Pattern 2, Open Questions | Rework of shard/worker design; schedule risk; may require simpler single-shard or per-shard pool fallback with documented deviation |
| A15 | Proposed schema evolution (`check.schema.json` `contract.kind` extension/additional properties or `schema_version` bump, assets schema) can be chosen by planner without breaking stable-contract requirement; DOCS-01 is first plan and locks decisions | Pitfall 3, Open Questions, DOCS-01 | Schema validation/tests/agent clients break; map/routes consumers disagree; need version bump and migration notes |

## Open Questions (RESOLVED)

1. **How should multi-shard Exchange run given 0.0.24 has no sharded Exchange entrypoint?**
   - What we know: `serve_sharded_until<H: Handler>` is Handler-only; `serve_exchange`/`BoundServer.run` are single-reactor; `Exchange` is non-shareable; `BoundServer.bind` has `reuseport`; `ServerHandle`/`Signals` support drain; worker/hub single-reactor ownership. `[VERIFIED: 0.0.24 pkg.sig/source]`
   - What's unclear: whether per-shard `Exchange` layers provided inside forked tasks + `BoundServer.bind(reuseport: true)` works smoothly with `PoolTasks` carrier limits and solver ownership; whether an upstream `serve_sharded_exchange_until` is preferable.
   - Recommendation: Wave 0 prototype per-shard `BoundServer` tasks + shared `Routes`/broker/SSE adapter; if constraints bite, propose/land upstream sharded Exchange entrypoint or document single-shard default with per-shard worker pools/limits clearly (do not silently violate D-23).
   - **RESOLVED: Plan 02-07 Task 1 implements one `BoundServer.bind` reactor per logical-core shard with `reuseport: true`, a per-shard `kardio.HttpExchange`, and a shared worker broker/`OffloadGate`; any verified compiler constraint is surfaced with a documented `WorkerLane.FromPool` fallback rather than a silent single-reactor default (D-23; assumptions A2/A14).**

2. **Global worker pool semantics and `workers` sizing across shards**
   - What we know: `http.WorkerPool`/`WorkerLane.FromPool` are single-reactor-owned; `OffloadGate` is shareable and dormant `Task`s/PoolTasks can be forked; current template `workers = "auto"`, `max_in_flight = 64`.
   - What's unclear: exact capacity of `PoolTasks` carriers when shard reactor tasks block in `Poll.wait` vs worker tasks; whether a custom broker can meet Blood 0.0.24 solver/ownership and be race-free; whether `workers` means total handler tasks or per-shard.
   - Recommendation: implement/benchmark global broker (`OffloadGate` + per-shard queues/wakers + `WorkerHandler` shareable layer) and define `workers` as total handler worker tasks; document deterministic `Tasks.Deterministic` tests for queue/broker logic.
   - **RESOLVED: Plan 02-07 Task 1 defines `[server] workers = "auto" | N` as the total handler-worker count (`auto` = logical cores, never shard count) with shared `OffloadGate` (`max_in_flight` overload 503 + `Retry-After`) and deterministic broker tests; `Workers` sizing never creates reactors (D-23).**

3. **Hub-backed multi-shard `SseHub` adapter and ConnId isolation**
   - What we know: `ConnId` is reactor-local `(slot, gen)`; `SseHub.Memory` is single-reactor owned and keyed by `ConnId`; `Exchange.on_send`/`on_close` invoke SseHub hooks; `Hub.Memory` Phase 2 must fan out in-process; `SseConfig.heartbeat_ms=0` disables heartbeats by default.
   - What's unclear: exact internal shard key encoding for `SseHub.subscribe/publish/drain_pending`, wake handle installation per shard, and overflow/slow-consumer close behavior through custom hub; how `Http.Hub` subscriptions from handlers (worker thread) reach the shard owning `ConnId`.
   - Recommendation: design a `kardio.Hub` registry with per-shard subscription tables keyed by `(shard_id, conn)` and `OffloadWake`; verify with multi-shard unit/adapter tests before wiring reactor; set explicit heartbeat/config defaults.
   - **RESOLVED: Plans 02-14 Tasks 1-2 and 02-16 Tasks 1-2 define `kardio.Hub`/`Hub.Memory` with keys including `(shard_id, conn)` and a Hub-backed `http.SseHub` adapter honoring `subscribe`/`unsubscribe`/`publish`/`push_to`/`drain_pending`/`claim_reactor`/`release_reactor`, positive heartbeat from limits, overflow close, and multi-shard isolation tests; single-reactor `SseHub.Memory` is not shared (D-16/D-17/D-22; A3).**

4. **`kardio` dependency resolution for generated apps before publication**
   - What we know: `.Path` deps require a workspace member; symlinks refused; workspace root owns one `package.lock`; fetched packages need consumer caps/grants; `kardio` package is not yet published/tagged; Phase 2 templates need `Dep { name: "kardio", ... }` and `test_deps` `verify`.
   - What's unclear: whether to (a) keep generated apps in a workspace fixture with copied `kardio` in repo tests and document workspace dev, (b) publish a Git tag early, or (c) use a local `.Git` file URL with lock (offline behavior untested); exact `Dep` caps/grants list printed after adding deps.
   - Recommendation: in-repo tests use a workspace fixture with a real copy of `kardio` (no symlink) + root lock; generated app template uses a pinned `.Git` tag/commit placeholder documented by DOCS-01; run `blood pkg add kardio` output into template/caps tests.
   - **RESOLVED: Plan 02-20 Task 1 commits the `tests/fixtures/app_workspace/` workspace fixture (real copy of `kardio`, no symlinks, one root v0.0.24 lock generated/verified) and generated apps use the workspace/`.Path` dep pattern documented by DOCS-01 (Plan 02-02) and Plan 02-01's v0.0.24 lock; `blood pkg add` output stays authoritative for caps/grants (A1).**

5. **Spool/multipart/streaming upload transport gap**
   - What we know: `pkg/http` 0.0.24 `CompletedBody.Spooled` not produced (`Spool` arrives `Buffered` under cap); no multipart parser; `http.BodyIO`/`BodyReader` exist but Exchange completes body before `handle`; `http.serve_file` covers Range/ETag/static but not variants/SRI/manifest.
   - What's unclear: whether Phase 2 acceptance allows bounded in-memory upload transport + Kardio `BodyStore` temp-file spill/cleanup above `Exchange` or requires true streaming upload (which may need pkg/http change/custom lower-level handler).
   - Recommendation: implement `kardio.upload` over bounded body bytes with `BodyStore` (Memory/Spool using `std.sys.Fs`/`MemFs` + cleanup on all exits) and asset manifest selector; document pkg/http limitation in `IMPLEMENTATION-NOTES` and revisit upstream; test size/MIME/cancel/cleanup deterministically.
   - **RESOLVED: Plan 02-13 Tasks 1-2 implement bounded `BodyPlan`/`BodyStore` spool + cleanup and a multipart parser over bounded bodies wired through Exchange and `kardio.Http.Memory`; the pkg/http 0.0.24 `CompletedBody.Spooled`/no-multipart-parser gap is documented in `docs/IMPLEMENTATION-NOTES.md` (D-26/HTTP-13; A8).**

6. **HTTP/2 server scope**
   - What we know: `pkg/http` exposes `H2Config`, `H2Socket`, `accept_tls`, HTTP/2 caps; `BoundServer.run_tls`/`serve_exchange` are HTTP/1.1; TLS direct is dev-only/proxy default.
   - What's unclear: does HTTP-10 “HTTP/2 stream caps” require serving H2 in Phase 2 or only exposing/validating `H2Config` limits for future/optional transport?
   - Recommendation: wire `[server.limits.http2]` config into `http.H2Config` + deploy checks now; document H2 server transport as optional/not on the default `Exchange` path unless planner adds a dedicated H2 integration (avoid claiming H2 served without tests).
   - **RESOLVED: Plan 02-13 Task 1 maps `[server.limits]`/`H2Config` stream/body/buffered caps and Plan 02-18 deploy checks validate them, while no plan claims HTTP/2 is served on the default Exchange path; this is documented in `docs/IMPLEMENTATION-NOTES.md` (HTTP-10/D-19).**

7. **Zero-copy raw `view str` vs `view [u8]` gap**
   - What we know: `pkg/http` exposes zero-copy `[u8]` body/path/query slices and `view str` route pattern; `Request.header/Request.param` return owned `str`; no public `[u8] -> view str`; D-02 locks borrowed `view str`/`view [u8]` opt-in.
   - What's unclear: whether `view str` header/path params must be truly zero-copy in Phase 2 or can be a borrowed view over a validated temporary; whether to add a compiler/pkg helper for zero-copy UTF-8 view over `[u8]` (needs ownership/lifetime guard).
   - Recommendation: ship zero-copy `view [u8]` raw opt-in first; document `view str` borrow-over-decoded-value semantics and open upstream helper request; don't misrepresent header zero-copy; test lifetimes with 0.0.24 borrow checker.
   - **RESOLVED: Plan 02-05 Task 2 ships the zero-copy raw `view [u8]` opt-in and borrows validated temporaries for `view str` header/path params with the ownership limitation documented; no compiler/pkg helper is planned in Phase 2 (D-02; flagged assumption HTTP-03 unclassified; the info observation remains a documented limitation).**

8. **`kardio.Routes` / wrapper type public API and generated-app dependency boundary**
   - What we know: app package can depend on `kardio`; `http.Exchange` non-shareable; services monomorphic; generated code must call action functions and produce responses/outcomes; generated apps should not need direct `pkg/http` dep ideally.
   - What's unclear: exact wrapper types/method names (`kardio.Request`/`Response`/`Outcome`/`RouteTable`), whether `Routes` service can be `shareable service` implemented by generated layer with plain functions, and whether generated code can construct `http.ResponseHead` ordering without direct `http` dependency (runtime conversion solves).
   - Recommendation: define minimal Kardio wrapper contract in Wave 0 prototype; keep `pkg/http` types private to kardio runtime; generate adapters against kardio wrappers; document mapping table.
   - **RESOLVED: Plans 02-05 Tasks 1-3 define `kardio.Routes`/`RouteSpec`/`HttpOutcome`/`HttpExchange` and generated dispatch so `pkg/http` types stay inside the runtime and generated apps depend on `kardio` only (D-01/D-02/D-34; A4).**

9. **`kardio.Next` continuation semantics under Blood 0.0.24**
   - What we know: stored function pointers `fn(...) -> ...` work; capturing closures cannot be stored; services monomorphic; middleware can have before/after behavior; function pointer signatures do not encode `needs`/`fails`? Need prototype.
   - What's unclear: exact `Next` representation (function pointer vs route/step id + dispatch service), whether `next.run(req)` can take/mutate request, how middleware `fails` are caught/mapped, how after-step response modifications work, and handshake/SSE middleware chain semantics.
   - Recommendation: prototype function-pointer chain (static generated continuations) and test `needs`/`fails` compiler behavior; if type/effect constraints fail, use a `kardio.Dispatch` service + generated concrete methods; lock API in Wave 0 and document in SPEC.
   - **RESOLVED: Plan 02-09 Task 1 uses statically generated continuation functions/step ids plus `kardio.Next.run` (no capturing closures), verifies the Blood 0.0.24 construct, and reuses the same chain once at upgrade/SSE handshake boundaries in declaration order (D-06/D-07/D-08).**

10. **`Http.Memory` typed helper placement/cookie behavior/socket-less channel-SSE testing**
    - What we know: D-12 requires generated typed helpers sharing cookie jar/session state + generic `call`; `http.TestServer`/`call_exchange` are single-shot, `SseHub.None`, no live SSE `on_close`; `CookieOptions` secure default true; `std.sys.Unix.pair` exists.
    - What's unclear: generated helper file/namespace vs methods on `kardio.Http.Memory` (services non-generic so generated free functions likely); how to test `Set-Cookie` Secure over memory http; how to exercise live SSE/WS/worker scopes without ports.
    - Recommendation: generate typed free functions in `app/generated/http_helpers.blood` taking a `kardio.TestClient`/session handle; model memory host as https or explicit test cookie policy; add deterministic in-memory transport for channel/SSE adapter tests; document `TestServer` limits.
   - **RESOLVED: Plan 02-19 Task 3 generates `app/generated/http_helpers.blood` as typed free functions taking a memory test client/session handle sharing cookie jar/session state, with the secure-cookie memory host policy documented; Plans 02-14/02-16 provide deterministic in-memory transports for live SSE/WS adapter tests (D-12; A9/A10).**

11. **Validation boundary refinements/multi-error timing**
    - What we know: `std.json.decode` returns `Bad` for refined fields (probe), `Email.check` unsupported; `ValidationError` currently one field/message; MOD-05 multi-error is Phase 3; HTTP-04 needs decode failures mapped to `ValidationError` not traps; path/query/header wrappers may need generated parsers.
    - What's unclear: whether Phase 2 `kardio.Json<T>` must validate arbitrary refined fields via generated `where` predicates/field errors or simply map decode `Bad` to single field error; exact multi-error shape timing.
    - Recommendation: Phase 2 maps `Bad.field` and validates scalar wrappers/enums; reject/phase-flag complex refinements or generate per-field validation from model metadata where feasible; keep HTTP problem shape stable for Phase 3 multi-error extension.
   - **RESOLVED: Plan 02-05 Task 2 maps `std.json.Bad.field` to a single `kardio.ValidationError { field, message }` and validates scalar wrappers/enums; multi-error/refined `where` predicates remain Phase 3 MOD-05 while the RFC 9457 problem shape stays stable (HTTP-04/D-05).**

12. **Content negotiation and return-kind defaults**
    - What we know: D-04 requires default representation by declared return kind (data/API JSON, fullstack view HTML), Accept negotiation for JSON/HTML/Markdown on typed structures/errors, 406 problem+json + `Vary: Accept`; pkg/http has no server Accept parser; Phase 1 template routes return `str`; fullstack views are Phase 5.
    - What's unclear: whether to add `kardio.Html` newtype in Phase 2 (and update templates/tests) vs mode heuristic for `str`; Markdown renderer shape; negotiation error details; HTML error page minimal renderer.
    - Recommendation: add minimal `kardio.Html`/response wrapper in Phase 2 (HTML error pages + fullstack index), implement small tested `Accept` parser, update generated templates/tests/docs; document Markdown as typed structure renderer with stable default; avoid mode-based `str` guessing.
   - **RESOLVED: Plan 02-05 adds `kardio.Html`; Plan 02-08 Tasks 1-2 implement the canonical table, bounded `Accept` parser, JSON/HTML/Markdown renderers, route-kind defaults, and 406 + `Vary: Accept`; Plans 02-02/02-17 document the contract (D-04/D-05/HTTP-11).**

13. **Channel lifecycle/outcome/model-spec exact contract**
    - What we know: D-13..D-18 lock concepts (State, ClientEvent/ServerEvent deriving std.Json, connect/handle_event/disconnect, ChannelOutcome direct replies/next state/close, fatal classification, close codes, companion `pkg/verify` spec at fixed path, `[channels] mode`); `pkg/verify` API verified; current parser has only `event_type`.
    - What's unclear: exact signatures/who supplies `ChannelCtx`/params, how lifecycle `fails` catch arms/fatal classification are represented, how generated model/spec binds types/checks presence without a DSL, Hub topic constructor names/types, how `last_event_id` binds to stream handlers, session/authz context passed.
    - Recommendation: lock a small plain-Blood contract in Wave 0 with generated `ChannelModel`/spec helper; use generated topic value structs/const constructors; test both basic/realtime modes and close/error matrices.
   - **RESOLVED: Plan 02-15 Tasks 1-3 lock `ChannelOutcome`/`ChannelClose`/State/events/lifecycle contracts, the realtime `tests/channels/<name>_model_tests.blood` type-binding gate and `gen channel` output; Plan 02-16 implements the runtime adapter and close-code mapping (D-13..D-15/D-18).**

14. **Hardening defaults, profile merge, trusted proxy/CSP/secret refs, deploy exit policy**
    - What we know: pkg/http defaults/template values verified; profile merge absent in `load_config`; D-19/D-20/D-21/D-22/D-25/D-29 list required controls; `check --deploy` fail closed vs normal `check` warning exit 0.
    - What's unclear: exact numeric defaults/thresholds/ratios; exact `kardio.toml` key names/nesting and route/group override grammar; trusted proxy CIDR parsing/header precedence; exact CSP/security header strings; `[security]` secret ref keys format; whether `--deploy` errors all run under `check --deploy` exit 1 and how `ok` reports warnings.
    - Recommendation: choose conservative defaults from pkg/http/template + benchmark; centralize effective config merge; implement CIDR allowlist parser/tests; document key names in templates/SPEC and generate patches; test profile merge and exit behavior for dev/test/prod and `--deploy`.
   - **RESOLVED: Plan 02-02 Task 2 templates use positive safe defaults plus the single zero-meaning contract (`0` = explicitly disabled/unbounded); Plan 02-13 Task 1 builds the effective profile/route-limit resolver; Plan 02-18 implements fail-closed `--deploy` policy; Plans 02-06/02-19 implement `secret_refs` parsing and startup-only resolution into `Crypto.Live` (dev ephemeral warning, prod fail-closed) (D-19/D-20/D-29).**

15. **Schema versioning and DOCS-01 ordering**
    - What we know: `check.schema.json`/`map.schema.json` strict `schema_version: "1"`, limited `contract.kind` enum; `templates_tests` drift; D-33 mandates DOCS-01 first plan; `docs/CLI.md` documents `routes --json` shape; root ROADMAP stale vs `.planning/ROADMAP` per research notes.
    - What's unclear: additive optional fields vs bumping to `schema_version: "2"` for new check/map metadata; exact new `contract.kind` values (`middleware`, `channel`, `realtime`, `health`, `security`, `deprecation`, etc.); assets schema version; how to keep old agent clients.
    - Recommendation: decide in DOCS-01 first plan: either bump version with migration notes for breaking additions (recommended clean for `additionalProperties:false` and enum changes) or document optional additive fields; update schemas/tests/docs/CLI in one commit; include schema validation tests for every output.
   - **RESOLVED: Plan 02-02 Task 3 keeps `schemas/check.schema.json` and `schemas/map.schema.json` at `schema_version: "1"` with existing `contract.kind` values and no unlisted fields, adds `schemas/assets.schema.json` v1, and records the coordinated bump rule; DOCS-01 runs as Plan 02-02 before runtime work (D-33/D-34).**

16. **Deprecation registry format/timeline and bootstrap hook versioning**
    - What we know: Blood 0.0.24 has no package-API deprecation attribute; `blood rewrite` `.Rename`/`.Note` migration is upstream model; D-32 wants warning vs error transitions; D-31 bootstrap hook exact mechanism is discretion; SemVer/PEP387/Go/Rust guidance followed.
    - What's unclear: exact registry storage/format, whether `kardio.toml` gets `api_version`/template version keys, how removed APIs produce `kardio check` errors alongside compiler errors, how long warnings last pre-1.0, and how `kardio.Startup` hooks are versioned/migrated.
    - Recommendation: ship `kardio` version + template/generated markers + embedded deprecation table; warnings exit 0/errors exit 1; patches via existing verified-diff helper; document policy in SPEC/IMPLEMENTATION-NOTES/UPGRADE; write synthetic warn/remove fixture tests.
   - **RESOLVED: Plan 02-19 Task 1 defines `kardio.Startup` with `STARTUP_CONTRACT_VERSION` in `src/http/startup.blood` and the `app/startup.blood` template/check; Task 2 defines the versioned deprecation registry in `src/cli/deprecation.blood` (warnings exit 0, removed errors exit 1, verified patches); Plan 02-18 consumes the deploy codes (D-31/D-32).**

17. **Asset manifest/precompressed/SRI details and Range interaction**
    - What we know: D-27 requires `schemas/assets.schema.json` with schema version, logical path → fingerprinted URL, content hash, size, MIME, SRI, precompressed variants; pkg/http `FileOptions`/`open_static_file` supports `SymlinkPolicy`, `cache_control`, `max_buffered_bytes`, `sniff_content_type`; `StaticReply` has `FileHead` with ETag/Last-Modified/Range/Cache-Control/nosniff/head; Phase 5 builds assets.
    - What's unclear: SRI algorithm (SHA-256/384/512?); how precompressed variant selection negotiates `Accept-Encoding`/Vary and ETag variants; whether Range applies to compressed bytes or identity; schema field names/version; manifest embedding mechanism (`@embed`? generated const?) in Phase 2 vs build.
    - Recommendation: define minimal versioned schema with content hash/SRI SHA-384 default (or explicit algorithm field); serve identity Range correctly, only serve precompressed for non-Range/full GET with Vary/ETag variant; load provided/embedded manifest service in Phase 2 tests; Phase 5 fills generation.
   - **RESOLVED: Plan 02-02 Task 3 defines strict `schemas/assets.schema.json` (`schema_version: "1"`, logical path to `url`/`content_hash`/`size`/`mime`/`sri` plus optional `precompressed` br/gzip/zstd, SRI SHA-384 default); Plan 02-13 Task 3 serves manifest-only assets with identity Range, precompressed only on full GET with `Vary: Accept-Encoding`/variant ETag, SRI exposure, and `SymlinkPolicy` path safety (D-26/D-27).**

18. **Channel/SSE middleware handshake ordering and connection limits**
    - What we know: D-08 middleware blocks wrap WebSocket channels/SSE at handshake/stream-open, reject with normal HTTP statuses; per-message authz stays in lifecycle; D-22 drain signals; RT-03 limits.
    - What's unclear: how generated middleware chain composes with `Outcome.Upgrade`/`Outcome.Sse` (handshake-only vs per-stream opens), whether middleware can add response headers to 101/SSE head, max channels/subscriptions per connection, heartbeat/close code exact event names.
    - Recommendation: compose generated handshake middleware around upgrade/SSE descriptor creation before `Exchange.on_send`; allow header mutation via response head hooks; define typed close/reconnect event names and per-connection caps in config with tests; don't rerun middleware per event.
   - **RESOLVED: Plans 02-09 Task 3, 02-14 Task 2 and 02-16 Tasks 1-3 run generated handshake middleware once before Upgrade/SSE open, allow response-head header mutation, emit typed server-draining close/reconnect signals, and enforce positive heartbeat/queue/connection caps from limits without rerunning middleware per event (D-08/D-22).**

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Blood toolchain 0.0.24 | All Phase 2 work, runtime API (`http.Config.max_head/max_headers`, `std.log` trace IDs), `blood rewrite --to` | ✓ | `blood 0.0.24 (store vintage #e480e909)`; installed `~/.blood/toolchains/v0.0.24`, currently default; official Linux x86_64 archive SHA-256 verified; `blood toolchain list` shows 0.0.23 retained | 0.0.23 still installed (`~/.blood/toolchains/v0.0.23`), but lacks 0.0.24 config fields/`std.log.SpanContext` migration; only use if 0.0.24 unavailable |
| `pkg/http` v0.0.24 source/signatures | HTTP server/Exchange/SSE/WS/static helpers | Signature/source inspected from tag v0.0.24 via toolchain/download; source package not yet added to repo; cache has 0.0.23-era packages | v0.0.24 tag commit `41b020de0f82...` | Network/GitHub fetch via `blood pkg add http`/`blood pkg lock`; pre-populate Blood package cache for offline CI; no fallback to hand-written HTTP |
| `pkg/verify` v0.0.24 | Companion channel model specs / property tests | ✓ existing fixture lock v0.0.23; source cached; update fixture lock for 0.0.24 | v0.0.24 tag | Existing v0.0.23 verify fixture runs; update lock when 0.0.24 target adopted |
| `pkg/toml` / `pkg/diff` | Existing CLI config/patches | ✓ cached packages; repo lock currently v0.0.23 | migrate lock to v0.0.24 | Update lock; 0.0.23 source cached but 0.0.24 binary rejects old ref |
| Network to GitHub raw/release/git | Fetch v0.0.24 packages/toolchain docs | ✓ (verified `git ls-remote`, raw fetch, release download) | — | Offline cache must be prewarmed; release archive/binary already present under `/tmp/opencode/blood024`; note `/tmp` not persistent for CI |
| `git` | Repo/test-state/workspace fixture; `blood rewrite --apply` clean-tree check | ✓ | 2.53.0 | No fallback; required |
| `clang` / C toolchain | Native `blood test`/builds (Blood compiles native tests/bins) | ✓ | Ubuntu clang 21.1.8 (Blood requires Clang 16+) | Prebuilt Blood compiler exists; native test/build still needs linker/compiler |
| `docker` | Not required by tests/phase (deployment artifact research only) | ✓ | 29.1.3 | Not used; tests must remain no-Docker |
| `sqlite3` CLI / `psql` CLI | Not required in Phase 2 (SQL packages arrive Phase 3; `pkg/sql` internal) | ✗ | — | No action needed for Phase 2; Phase 3 adapters use Blood packages/DBs |
| `node` / `npm` | Site/docs recording only (`site/`); not runtime | ✓ | node v24.10.0 / npm 11.6.1 | Not used for runtime; `site` generation optional |
| `float`? `std.sys.Random.Fixed` / `Clock.Fixed` / `MemFs` | Deterministic tests | ✓ in stdlib 0.0.24 signatures | 0.0.24 | `Tasks.Deterministic`/`SimClock` via `blood test --engine vm` |
| Local writable workspace fixture for generated apps | Generated app compile/tests (`kardio` dependency) | Needs Wave-0 creation; temp dirs available; workspace path rules verified | — | Copy `kardio` package into temp workspace (real dir, root `package.lock`), or commit fixture workspace; cannot symlink |

**Missing dependencies with no fallback:**
- None for the research/planning phase itself. For implementation, offline environments without `pkg/http` v0.0.24 package cached would block adding the dependency; prewarm cache or allow `blood pkg fetch` network access.
- Generated-app `kardio` dependency resolution/tag is resolved by Plan 02-20's committed `tests/fixtures/app_workspace/` fixture and temp-workspace copy with a root v0.0.24 lock (see Open Questions #4 and A1); until that fixture runs, generated app `blood check` resolves `kardio` from the copied workspace member.

**Missing dependencies with fallback:**
- Blood 0.0.24 unavailable → 0.0.23 retained locally, but Phase 2 loses `http.Config.max_head/max_headers`/`std.log.SpanContext` alignment; fallback requires docs/API adjustments.
- `sqlite3`/`psql` CLIs → not needed Phase 2; Blood `sql.sqlite`/`pkg/pg` packages handle Phase 3.
- Docker → not needed; tests explicitly forbid Docker/ports/network.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | Blood built-in tests (`test "..." { ... }` in sibling `*_tests.blood`/`tests/`) + `pkg/verify` v0.0.24 (property/model checking); `kardio test` wraps `blood test --json` |
| Config file | None — package manifest `package.blood` (`test_deps` for `verify`; `unloaded` for target declarations); test-discovery convention only |
| Quick run command | Targeted: `blood test src/cli/parse_tests.blood` (verified cached/fast; on repo currently lock v0.0.23 so use `BLOOD_TOOLCHAIN=0.0.23 blood test ...` or update lock to 0.0.24 first; in `/tmp/opencode/kardio024` on 0.0.24: `BLOOD_TOOLCHAIN=local blood test src/cli/parse_tests.blood` → `passed=9...cached=9`). Also `blood test src/cli/args_tests.blood` → 15 passed; `blood test --engine vm ...` for deterministic tasks/tape. |
| Full suite command | `blood check && blood test && blood lint` (verified baseline: 0.0.23 repo `blood test` passed 193 with 136 executed/57 cached; 0.0.24 copy passed 193/193 after `blood pkg update`; `blood check`/`blood lint` cache hits ~0.04s). For generated app fixture: `(cd <workspace>/<app> && blood check && blood test && blood lint)` plus `kardio check --json && kardio test --changed --json`. `blood lint --json` 0.0.24 shape: `{schema_version:1,count,errors,warnings,advice,findings}`. |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|--------------|
| HTTP-01 | `kardio.Http` default server layer binds loopback/Unix; `Http.Memory` runs same routes/pipeline in memory | unit/integration | `blood test src/http/runtime_tests.blood` (new); generated fixture `blood test tests/http_memory_tests.blood` | ❌ Wave 0 |
| HTTP-02 | Sole route table; duplicate/orphan/unknown-handler handling; groups/channels/health duplicate checks | unit | `blood test src/cli/check_tests.blood` (extend existing) + `blood test src/cli/parse_tests.blood` | ✅ existing file, add cases |
| HTTP-03 | Lowered compile-time dispatch tables; zero-copy views; no runtime parser; middleware order preserved; pattern translation | unit/codegen | `blood test src/cli/parse_tests.blood` `blood test src/cli/routes_tests.blood` `blood test src/cli/map_tests.blood` + new lower tests | ✅ files exist; ❌ new ordering/lowering cases |
| HTTP-04 | `kardio.Json<T>`/`Created<T>` typed extraction; decode failures -> ValidationError/422, not trap | unit/property | New `blood test src/http/extract_tests.blood` + generated app test + existing validation tests | ❌ Wave 0 |
| HTTP-05 | Middleware declared in routes around groups; order outer→inner; app/middleware modules; `kardio.Next` short-circuit/after | unit/integration | New `blood test src/http/middleware_tests.blood` + parser/check tests | ❌ Wave 0 |
| HTTP-06 | Request/connection scope cancellation on disconnect; child tasks/needs cancellation | deterministic concurrency | `blood test --engine vm src/http/scope_tests.blood` (new) + `src/..._tests.blood` | ❌ Wave 0 |
| HTTP-07 | Sharded reactors SO_REUSEPORT + bounded worker pool, overload 503/Retry-After, drain, generated bootstrap; Memory same routes | integration/prototype | New `src/http/runtime_tests.blood` (deterministic broker/gate) + fixture/smoke `blood test`; manual/CI socket smoke (no ports in unit tests) | ❌ Wave 0 |
| HTTP-08 | Shareable worker-reachable services; check rejects non-shareable worker effects; Env/sql.Db excluded | unit/check | Existing `src/cli/check_tests.blood`/`contract_tests.blood` extended; new `shareable` fixture tests | ✅ existing; ❌ new rule cases |
| HTTP-09 | Explicit sessions/flash/CSRF, rotation/revocation/flags, fixed clock/layers | unit/property | New `src/http/session_tests.blood`/`csrf_tests.blood` with SessionStore.Memory/Crypto.Memory/Clock.Fixed | ❌ Wave 0 |
| HTTP-10 | Hardening config/defaults: limits, body plans, timeouts, compression/inflate, H2 caps, WS caps, slow client | unit/config | New `src/http/limits_tests.blood` (config mapping/profile overrides/deploy checks); fuzz/property tests for parsers/caps | ❌ Wave 0 |
| HTTP-11 | `fails` canonical mapping + RFC 9457 problem+json, content negotiation JSON/HTML/Markdown, no prod stack traces | unit/integration | New `src/http/problem_tests.blood`/`negotiation_tests.blood`; generated app error tests | ❌ Wave 0 |
| HTTP-12 | Security middleware: CSP nonce/headers/CORS/Host/Origin/trusted proxies; `check --deploy` hints | unit/check | New `src/http/security_tests.blood`; extend `src/cli/check_tests.blood`/`tls_tests.blood`/`contract_tests.blood` | ❌ new runtime; ✅ TLS/check base |
| HTTP-13 | Multipart/upload limits/cancellation/cleanup; static Range/ETag/manifest/SRI/precompressed | unit/integration | New `src/http/upload_tests.blood`/`assets_tests.blood`; asset schema validation tests | ❌ Wave 0 |
| CRYPTO-01 | `kardio.Crypto` adapter over std.crypto; Argon2id presets; AEAD/HMAC/HKDF/ct_eq; deterministic Crypto.Memory | unit/property | New `src/http/crypto_tests.blood` with known-answer/round-trip/tamper tests + `Crypto.Memory` determinism | ❌ Wave 0 |
| HEALTH-01 | Built-in `/health/live` 200; `/health/ready` 200/503 no-store/drain flip; protected details; memory tests | unit/integration | New `src/http/health_tests.blood`; generated fixture health tests; `kardio routes --json` assertions | ❌ Wave 0 |
| OBS-01 | Structured telemetry spans/events/request IDs, deterministic sinks, redaction, no secret leakage | unit | New `src/http/telemetry_tests.blood`; problem/redaction tests; `std.log` context parse tests | ❌ Wave 0 |
| RT-01 | Channel modules/routes/state/events/needs/fails; realtime mode requires `pkg/verify` model spec | unit/check/codegen | New `src/cli/gen_tests.blood`/`check_tests.blood` cases + generated fixture compile/run; `pkg/verify` spec fixture | ❌ Wave 0 |
| RT-02 | Channel connection scopes cancel in-flight work/needs on disconnect; drain close | deterministic concurrency | New `src/http/realtime_scope_tests.blood` (`--engine vm` where possible) + adapter tests | ❌ Wave 0 |
| RT-03 | SSE descriptor/Outcome.Sse/SseWriter/Hub fan-out/limits/heartbeats; WS upgrade/DetachedConn/frame limits; idle no workers | unit/integration | New `src/http/sse_tests.blood`/`realtime_tests.blood`; in-memory transport tests; `pkg/verify` channel model specs | ❌ Wave 0 |
| DOCS-01 | Docs/schema/templates/.planning reconciliation; template drift; contracts | doc/drift | `blood test src/cli/templates_tests.blood` + schema validation tests; manual checklist in PR | ✅ drift test exists; update for Phase 2 |

### Sampling Rate
- **Per task commit:** targeted `blood test <changed test file(s)>` + `blood check` + `blood lint` (all three on Blood 0.0.24 once lock updated; cache-fast; require 0 lint findings).
- **Per wave merge:** full `blood test` on repo (all `src/...` tests) + `blood check` + `blood lint`; run generated app workspace fixture `blood check && blood test && blood lint`; validate JSON outputs against schemas; run `blood test --engine vm` for deterministic concurrency/model tests where feasible.
- **Phase gate:** Full suite green on Blood 0.0.24 (repo + generated fullstack/API fixture + channel model spec), `kardio check --json`/`map --json`/`routes --json` schema/contract validation, `kardio check --deploy` tests, `pkg/verify` channel specs, no ports/Docker/network in unit tests, docs/templates drift green, benchmark notes for numeric defaults recorded.

### Wave 0 Gaps
- [ ] **Toolchain/lock migration**: update repo and fixture `package.lock` to Blood v0.0.24; replace hardcoded 0.0.23 hints/tests (`tools.blood`, `new_tests`, `contract_tests`, `check_tests`, lower comments); update `docs/IMPLEMENTATION-NOTES.md`/AGENTS/docs;
- [ ] **Dependency + workspace fixture**: add `http` dependency with printed caps/grants; update `package.blood`/lock; create deterministic test workspace fixture containing a real copy of `kardio` + generated app (no symlink) and test runner for `blood check/test/lint`; decide/pin `kardio` Git tag source for generated templates;
- [ ] **Schema decision/tests**: decide `schema_version` bump vs additive optional fields for `schemas/check.schema.json`/`map.schema.json` (`contract.kind` enum), add `schemas/assets.schema.json`; add output-shape validation tests and update `routes --json` docs (`docs/CLI.md`);
- [ ] **Runtime test modules** (new files under `src/http/` or `src/`): `runtime_tests`, `extract_tests`, `middleware_tests`, `scope_tests`, `session_tests`, `csrf_tests`, `limits_tests`, `problem_tests`, `negotiation_tests`, `security_tests`, `upload_tests`, `assets_tests`, `crypto_tests`, `health_tests`, `telemetry_tests`, `sse_tests`, `realtime_tests`, `realtime_scope_tests`;
- [ ] **CLI/parser/lowering/check/gen test updates**: rewrite middleware order assertions in `parse_tests.blood` (currently sorted), add group/prefix/stream-middleware/param-extraction/channel lifecycle/health duplicate/model-spec diagnostics cases in `check_tests.blood`/`mode_tests.blood`/`map_tests.blood`/`routes_tests.blood`/`sync_tests.blood`/`gen_tests.blood`; update exact template file counts/layout in `new_tests.blood`/`templates_tests.blood`;
- [ ] **Channel/verify fixtures**: generate/commit `tests/channels/<name>_model_tests.blood` companion fixture using `verify.Model`/`verify.spec`/`Spec.explore`/`conform` API; test realtime `kardio check` rejection vs basic allowance; extend `tests/fixtures/verify_app` lock to v0.0.24;
- [ ] **Deterministic in-memory transport/tests**: fake/in-memory WebSocket/SSE transport for `Http.Memory` and realtime multiplexer without ports/network; deterministic `SessionStore.Memory`/`Crypto.Memory`/`Hub.Memory`/`Telemetry.Memory` layers and `Random.Fixed`/`Clock.Fixed`/`MemFs` fixtures;
- [ ] **Bootstrap/deprecation fixtures**: generated `app/startup.blood` hook layer + custom runtime opt-out tests; synthetic deprecated/removed API/config/template entries exercising warn exit 0 / error exit 1 and verified patches;
- [ ] **Benchmark/hardening task**: measure/record chosen defaults for body/header/queue/WS/SSE/compression/Argon2id params and document in `IMPLEMENTATION-NOTES.md`/config template/docs;
- [ ] **Existing tests impacted**: `src/cli/parse_tests.blood`, `map_tests.blood`, `routes_tests.blood`, `check_tests.blood`, `mode_tests.blood`, `new_tests.blood`, `gen_tests.blood`, `sync_tests.blood`, `templates_tests.blood`, `contract_tests.blood`, `tls_tests.blood`, `manifest_tests.blood` (expect old middleware sorting, stdlib-only templates, file counts, 0.0.23 hints).

## Security Domain

**Security enforcement status:** enabled (no `.planning/config.json` exists, so GSD defaults apply: `security_enforcement` enabled and validation required). `[VERIFIED: repo `.planning/config.json` absent; GSD defaults]`

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|------------------|
| V2 Authentication | Yes — primitives only in Phase 2; full account/auth flows follow in later phases | `kardio.Crypto` Argon2id hash/verify with OWASP parameters, CSPRNG tokens, constant-time compare, rate-limit/429 hooks; no custom algorithms or plaintext credential logging. *(ASVS 5.0 renames/renumbers these areas; controls map to ASVS 5.0 Authentication/Cryptography.)* `[CITED: OWASP Password Storage + ASVS]` `[VERIFIED: 0.0.24 std.crypto signatures]` |
| V3 Session Management | Yes | `kardio.SessionStore` + `SessionStore.Memory` with opaque CSPRNG session IDs, signed cookie boundary, rotation/revocation, `HttpOnly`/`Secure`/`SameSite`, lazy creation on first write/token request, CSRF token bound to session; fixed clock/layers in tests. `[CITED: 02-CONTEXT.md D-09/D-10/D-11; OWASP Session Management/CSRF]` `[VERIFIED: http.Cookie/CookieOptions pkg.sig]` |
| V4 Access Control | Yes | Middleware `kardio.Next` auth/policy before handlers, explicit `needs`/`fails` declarations, per-message channel authorization in lifecycle, typed route/topic validation, fail-closed Host/Origin/CORS allowlists, trusted proxies only from configured CIDRs. `[CITED: 02-CONTEXT.md D-06..D-08/D-11/D-14/D-20; OWASP CSRF/WebSocket]` |
| V5 Input Validation | Yes | Generated typed extractors and path/query/header/cookie/body validation; `std.json.decode_bytes<T>` with `std.json.Bad` mapped to 422 `ValidationError` (no trap); bounded headers/body/multipart/WebSocket frames/messages; `pkg/http` compiled router + typed parameter spans. `[VERIFIED: 0.0.24 std.json probe + pkg.sig]` `[CITED: OWASP File Upload/CSRF]` |
| V6 Cryptography | Yes | `kardio.Crypto` over trusted `std.crypto` (Argon2id, AES-GCM, ChaCha20-Poly1305, HMAC-SHA256, HKDF-SHA256, SHA-2/3, `ct_eq`, `Secret`/`Wipe`); keys/secrets resolved once from `env:`/`file:` refs at startup; `Crypto.Memory` fixed test layer never used in prod. `[CITED: 02-CONTEXT.md D-28..D-30]` `[VERIFIED: 0.0.24 std.sig pkg.sig]` |
| V7 Error Handling & Logging (ASVS 4.0; ASVS 5.0 V16) | Yes | `kardio.Telemetry` structured events/spans with redaction at source; production/test `ProblemPolicy.Redact` stable codes/request IDs only; no stack traces, env details, raw headers/cookies/secrets in responses or logs. `[CITED: 02-CONTEXT.md D-05/D-24/D-25; OWASP ASVS]` |
| V8/V9 Data Protection & Communications (ASVS 4.0; ASVS 5.0 V14/V12) | Yes | TLS terminated at reverse proxy by default (direct-dev loopback only), `Secure` cookies, signed/opaque session and CSRF tokens, CSP nonces/security headers, no secret disclosure through problem/log paths; redaction allowlist for telemetry fields. `[CITED: 02-CONTEXT.md D-11/D-20/D-25/D-29; templates/kardio.toml]` |
| V12/V14 Files & Configuration (ASVS 4.0; ASVS 5.0 V5/V13) | Yes | Static serving only via manifest + `pkg/http` `FileOptions`/`SymlinkPolicy`; multipart size/MIME/magic checks and disconnect cleanup; profile-aware effective config and `check --deploy` fail-closed diagnostics with patch hints; literal/placeholder prod secrets rejected. `[CITED: 02-CONTEXT.md D-19/D-20/D-26/D-27/D-29]` `[VERIFIED: pkg/http static APIs]` |

### Known Threat Patterns for Blood Stack

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| HTTP request smuggling / ambiguous framing / oversized request line or headers (CL/TE/obs-fold/header flood) | Tampering / Spoofing | Use `pkg/http` strict parser and `http.Config` caps (`max_head`/`max_headers`/`max_body`/`max_chunked_wire`/timeouts) mapped from `[server.limits]`; reject ambiguous/oversized messages before dispatch; `check --deploy` flags weakened production caps. `[CITED: RFC 9112; OWASP HTTP Headers]` `[VERIFIED: 0.0.24 pkg/http Config + constants]` |
| Host header poisoning, CSRF, CORS misconfiguration, trusted `X-Forwarded-*` spoofing | Spoofing / Tampering / Information disclosure | Derive dev/test Host/Origin allowlists from bind/base_url/in-memory host; production allowlists from `[app] base_url` + explicit `allowed_hosts`/`allowed_origins`; deny-by-default CORS; trust `X-Forwarded-*` only from configured proxy CIDRs; CSRF token `ct_eq` compare + `Origin`/`Sec-Fetch-Site` on cookie-session unsafe methods; bearer/stateless routes exempt. `[CITED: OWASP CSRF; 02-CONTEXT.md D-11/D-20]` |
| XSS / markup injection in fullstack HTML or error pages / CSP bypass | Tampering / Information disclosure | Encode/escape all dynamic output in the HTML renderer; CSP nonce per response and secure default headers; `X-Content-Type-Options: nosniff`; keep stack traces/details out of HTML error pages; fullstack HTML errors only on fullstack routes; 406 instead of guessing unsupported `Accept`. `[CITED: OWASP HTTP Headers/CSP; 02-CONTEXT.md D-04/D-05/D-12]` |
| Session hijacking/fixation, cookie leakage, ambient session misuse | Spoofing / Information disclosure | Opaque ≥128-bit CSPRNG session ID, signed cookie using `kardio.Crypto`, `HttpOnly`/`Secure`/`SameSite` flags, rotation/revocation, lazy creation only for write/token requests, explicit `kardio.Session` parameter and commit at response boundary, never log cookies/IDs. `[CITED: OWASP Session Management; 02-CONTEXT.md D-09/D-10]` |
| Credential brute force / password hash memory-exhaustion DoS / timing leaks | Spoofing / Denial of service | Argon2id with bounded OWASP-derived presets (minimum 19 MiB, t=2, p=1 or approved higher preset), never uncapped user-supplied params or `rfc9106_first` default; CSPRNG per-password salts; constant-time verify/compare via `std.crypto.ct_eq`; rate-limit/429 hooks; redact secrets. `[CITED: OWASP Password Storage; 02-CONTEXT.md D-28; VERIFIED: std.crypto signatures]` |
| Secret/credential leakage or log injection via errors, telemetry, request IDs, trace headers | Information disclosure / Tampering | Secrets resolved at startup from `env:`/`file:` references into Crypto layer state; reject literals/placeholders in prod; redact cookies/Authorization/tokens/passwords/secrets at telemetry source; sanitize/validate inbound request IDs and `traceparent` (trusted-proxy opt-in only); stable error codes + request ID in prod; no raw headers/bodies in logs. `[CITED: 02-CONTEXT.md D-05/D-24/D-25/D-29; standard logging guidance]` |
| Path traversal / symlink escape / static file disclosure / Range/ETag abuse | Information disclosure / Tampering | Resolve only manifest logical paths to embedded/provided assets; never scan directories per request; use `pkg/http` `open_static_file`/`serve_file` with `FileOptions` `SymlinkPolicy` and `check_conditions`/`parse_byte_range`; deny outside-root symlinks and malformed ranges; enforce asset caps. `[VERIFIED: 0.0.24 pkg/http static API]` `[CITED: 02-CONTEXT.md D-26/D-27]` |
| Slow client / oversized or compressed body / inflate bomb / worker exhaustion | Denial of service | Header/body/idle/read-progress/write/linger timeouts; bounded body plans and compression/inflate limits via `std.compress` + `http.decode_content`; `OffloadGate` `max_in_flight` overload returns 503 + `Retry-After`; `max_conns`; `Spool` requires `max_bytes`; disconnect cancellation and temp cleanup; slow-client write caps. `[VERIFIED: 0.0.24 pkg.sig/offload]` `[CITED: 02-CONTEXT.md D-19/D-22]` |
| WebSocket CSWSH (cross-site WebSocket hijacking), unmasked/invalid frames, message flood, idle-worker burn | Spoofing / Tampering / Denial of service | Validate `Host`/`Origin` + middleware before 101; verify upgrade headers/version/key with `pkg/http` helpers; enforce client masking, fragment/control-frame/UTF-8 rules, frame/message caps via `http.ws_decode_frame`; bounded queues/heartbeats/slow-consumer close; dedicated multiplexer so idle sockets never hold request workers; per-message authz in lifecycle; deterministic close codes with no traces. `[CITED: OWASP WebSocket Security; RFC 6455; 02-CONTEXT.md D-08/D-13..D-15/D-19]` `[VERIFIED: 0.0.24 pkg/http websocket API]` |
| SSE topic fan-out amplification, unauthorized subscriptions, slow consumer memory growth | Information disclosure / Denial of service | Typed `channel`/`stream` route topics validated by `kardio check`; route/handshake authorization before subscription; bounded per-connection queues/topics/heartbeats; overflow closes slow consumers; handler returns descriptor and does not hold workers; Phase 9 adds presence/authz/reliability hooks. `[CITED: 02-CONTEXT.md D-16/D-17; OWASP WebSocket/general rate limits]` `[VERIFIED: pkg/http SseConfig/hub caps]` |
| Multipart/file upload abuse (boundary/header flood, oversized parts, MIME confusion, temp file residue) | Tampering / Denial of service | Bounded body/part counts and sizes, MIME allowlists plus content/magic checks where applicable, reject malformed boundaries/duplicate dangerous fields, deterministic temp-file names under configured root/MemFs, cleanup on all success/error/disconnect paths, no execution of uploaded content. `[CITED: OWASP File Upload; 02-CONTEXT.md D-19/D-26]` |
| Error/debug information disclosure and unsafe content negotiation | Information disclosure | Dev vs prod sanitization (`ProblemPolicy` semantics, test profile deterministic prod-like); production only safe title/message, stable code, request ID; HTML errors only on fullstack routes; `Accept` negotiation returns 406 `problem+json` with `Vary: Accept` for unsupported media types; no internal exception/DB messages echoed. `[CITED: RFC 9457; 02-CONTEXT.md D-03..D-05]` |
| Cross-shard race conditions / shared state corruption / `ConnId` collision | Tampering / Denial of service | Shareable services guard mutable state with `std.sync` primitives; `http.Exchange`/`WorkerLane`/`SseHub` are reactor-scoped, with Hub/worker bridge keys including shard identity; cancellation scopes cancel queued/in-flight work; no cross-task unsynchronized capture of non-shareable values. `[VERIFIED: 0.0.24 pkg/http ownership docs/signatures]` |
| Supply-chain/toolchain drift or unvetted dependency | Tampering | Pin Blood v0.0.24 release commit/lock (`package.lock`), verify release archive SHA-256, use only first-party locked Blood packages in Phase 2, require legitimacy gate before adding any external package, keep `std.crypto`/TLS "unaudited pre-alpha" warning visible. `[VERIFIED: release archive + package lock probes]` `[CITED: docs/SPEC.md §2.4]` |

## Sources

### Primary (HIGH confidence)
- **Blood 0.0.24 local toolchain**: `~/.blood/toolchains/v0.0.24/share/skill/SKILL.md`; `blood --version` / `blood toolchain list`; `blood guide language|effects|testing|concurrency`; installed signatures `/tmp/opencode/blood024/sigs/std.sig`, `/tmp/opencode/blood024/sigs/pkg.sig`; verified `/tmp/opencode/blood024/api-diff.txt`, `/tmp/opencode/blood024/UPGRADE.md`, `/tmp/opencode/blood024/to-0.0.24.blood`.
- **Official Blood v0.0.24 release and source**: `https://github.com/anomalyco/blood/releases/tag/v0.0.24`; `https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/releases/migrations/to-0.0.24.blood`; `pkg/http`, `pkg/verify`, `std.crypto`, `std.json`, `std.log`, `std.tasks` at tag `v0.0.24` (archive SHA-256 verified `e17a873659d8efbc8b772a50fdfda5d4caa34918f03d69b7bbc519028aceda94`).
- **Repository contracts/implementation (read this session plus 2026-12-27 ideology commit d7f2e09)**: `AGENTS.md`; `docs/SPEC.md` (§2.0 ideology, §4.4 single-declaration routes); `docs/CLI.md`; `docs/research/magic-and-performance.md`; `docs/IMPLEMENTATION-NOTES.md`; `README.md`; `ROADMAP.md`; `.planning/PROJECT.md`, `ROADMAP.md`, `REQUIREMENTS.md`, `STATE.md`; `.planning/phases/02-http-routing-and-channels/02-CONTEXT.md`; `templates/kardio.toml`, `templates/SKILLS.md`; `schemas/map.schema.json`, `schemas/check.schema.json`; `src/types.blood`, `src/effects.blood`, `src/actions.blood`, `src/validation.blood`; `src/cli/{parse,lower,analysis,checks,gen,templates,map,sync,testcmd,tls,project,diagnostics,errors,tools}.blood` + `src/cli/*_tests.blood`; `package.blood`, `package.lock`, `.github/actions/setup-blood/action.yml`; `tests/fixtures/verify_app/tests/property_tests.blood`.
- **Local verification probes**: `/tmp/opencode/kardio024` (repository copy with v0.0.24 lock: `blood check`, `blood test` 193 passed/0 failed, `blood lint --json`, `blood rewrite --to 0.0.24 --from 0.0.23 --json`); `/tmp/opencode/refine_probe` (refined `Email` JSON decode returns `std.json.Bad`); `/tmp/opencode/ws_kprobe` (workspace/package path resolution); `/tmp/opencode/pkgprobe` (`blood pkg add http --dry-run` caps/grants).

### Secondary (MEDIUM confidence)
- OWASP Cheat Sheet Series: Password Storage `https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html`; CSRF Prevention `https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html`; Session Management `https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html`; WebSocket Security `https://cheatsheetseries.owasp.org/cheatsheets/WebSocket_Security_Cheat_Sheet.html`; File Upload `https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html`; HTTP Headers `https://cheatsheetseries.owasp.org/cheatsheets/HTTP_Headers_Cheat_Sheet.html`; ASVS `https://owasp.org/www-project-application-security-verification-standard/`.
- RFCs: RFC 9457 Problem Details `https://ietf.org/rfc/rfc9457.html`; RFC 9110/9112 HTTP semantics/messaging; RFC 6455 WebSocket.
- Compatibility/upgrade guidance: SemVer `https://semver.org/`; Python PEP 387 `https://peps.python.org/pep-0387/`; Go module versioning `https://go.dev/doc/modules/version-numbers`; Rust warn-by-default lints `https://doc.rust-lang.org/rustc/lints/listing/warn-by-default.html`; Go generated-code convention `https://go.dev/cmd/go/`.
- Bootstrap/template patterns: Laravel application structure `https://laravel.com/docs/12.x/structure`; Phoenix directory structure `https://phoenix.hexdocs.pm/directory_structure.html`; Phoenix changelog `https://hexdocs.pm/phoenix/changelog.html`; OpenAPI Generator customization `https://openapi-generator.tech/docs/customization/`.

### Tertiary (LOW confidence)
- No external-web-only finding is used as a locked decision. The concrete API/architecture sketches in Patterns 1–8 marked `[ASSUMED]` require Wave-0 prototypes and are listed in the Assumptions Log.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — Blood 0.0.24 installed and signatures/source inspected; repo passes 193/193 tests and lint on a v0.0.24-locked copy; release archive SHA-256 verified. `kardio` published dependency tag/fixture remains assumed.
- Architecture: MEDIUM — core `pkg/http` and stdlib APIs verified, but multi-reactor `Exchange`/worker broker/Hub-backed SSE adapter/realtime multiplexer/runtime cancellation must be prototyped in Wave 0; several integration details are `[ASSUMED]`.
- Pitfalls/security: MEDIUM-HIGH — based on verified Blood 0.0.23/0.0.24 behavior, source signatures, repo tests, and OWASP/RFC guidance; runtime sharding/cancellation pitfalls need prototype confirmation.

**Research date:** 2026-12-26 (local probes); report finalized 2026-12-27
**Valid until:** 7 days for Blood/toolchain/package API assumptions (fast-moving pre-alpha); 30 days for architecture/security references
