# Requirements: Kardio

**Defined:** 2026-12-26
**Core Value:** A developer or coding agent can scaffold, check, test, and ship a full-stack Blood web app through one canonical layout and a stable machine-readable CLI, with every effect and failure declared in the function signature.

## v1 Requirements

Requirements for initial release. Each maps to exactly one roadmap phase.

> The Phase 0 seed (validated in PROJECT.md) is already shipped. The requirements below cover the remaining scope to reach the Kardio target surface.
>
> Research input (2026-12-26): batteries-included gaps, prioritized P0/P1/P2 points, and the Blood cryptography decision are reflected below.

### Developer Experience

The ideology in `PROJECT.md`, as testable requirements. Research: `docs/research/magic-and-performance.md`.

- [x] **DX-01**: A route, channel or stream in `app/routes.blood` names only its method, path and handler (D-34: `get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`; legacy inline declarations error with a verified patch); its parameters, result, `needs` and `fails` are written once, in the handler function, and every tool reads them from there
- [x] **DX-02**: One `kardio.Db` call locks a row, applies a function and saves the result in one transaction
- [ ] **DX-03**: `kardio explain <symbol>` shows the convention that applies, its source and how to override it; a default can be changed by config, by replacing one function or layer, or by ejecting one unit, without taking over the rest
- [ ] **DX-04**: Reference tasks measure hand-written lines, files touched and repeated facts per feature; CI fails on an unapproved increase
- [x] **DX-05**: An app names the layers of its own services once, in a file the user owns; the generated server and the tests use them, and `kardio check` names a missing layer and where to add it
- [ ] **DX-06**: A development error page shows the error, the source, the request, the SQL and a suggested fix, without secrets and never in production Partial 2026-12-31: HTML error page and dev-only `hint`/`error_type`/`location` in `src/http/negotiation.blood` and `src/http/request.blood:32`; SQL and suggested fix still missing, and the page is not dev-only.
- [x] **TOOL-01**: Kardio, its templates and docs target Blood 0.0.24 before Phase 3 starts (D-35)

### CLI & Agent Contract

- [x] **CLI-01**: Every command except `kardio dev` accepts `--json`, emitting a single schema-versioned JSON object on stdout with no banner or ANSI escapes, human logs on stderr, and deterministic ordering (files by path; diagnostics by file, line, column, code)
- [x] **CLI-02**: Commands return exit code `0` on success, `1` when findings are reported, `2` on usage/config errors, and `3` on internal errors; JSON failures before a result exists emit an error envelope with a stable `kardio::<area>::<slug>` code, message, and hint
- [x] **CLI-03**: `kardio new <app> [--mode fullstack|api] [--db sqlite|postgres]` (default `fullstack`) creates `kardio.toml`, `SKILLS.md`, `app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`, an initial migration in `migrations/`, and a smoke test in `tests/`; fullstack also creates `app/views/` and `app/assets/`, while api omits them; refuses a non-empty target directory and supports `--dry-run --json` matching `schemas/gen.schema.json`
- [x] **CLI-04**: `kardio sync [--check] [--json]` regenerates the machine-maintained sections of `SKILLS.md` (routes, models, services, migration status, command cheatsheet); `--check` exits `1` if the file would change
- [x] **CLI-05**: `kardio gen <action|model|job|channel|resource> <Name>` scaffolds from the single project template; `--dry-run --json` returns planned files, unified diffs, `create`/`update`/`skip` actions, and follow-up commands without writing; real runs write atomically and refuse to overwrite user-edited generated files unless `--force`
- [x] **CLI-06**: `kardio check [PATH] [--json]` runs Blood type/ownership checks plus route-table validity, SQL/schema-vs-migrations, `needs`/`fails` contracts, app-mode conventions, layout conventions (one handler per file in `app/actions/`, routes only in `app/routes.blood`), view/SEO checks when fullstack is enabled, hub stream declarations, and safety warnings, emitting `schemas/check.schema.json` diagnostics with stable codes, contract diffs (`expected`/`found`/`missing`/`unexpected`), hints, and optional unified-diff patches
- [x] **CLI-07**: `kardio map [--json]` returns app mode, routes, channels, models, jobs, migrations, and the connecting graph (`route -> input type -> needs -> fails -> tables -> jobs`) conforming to `schemas/map.schema.json`
- [x] **CLI-08**: `kardio routes [--json]` lists routes, channels, and hub stream declarations as compiled: method/stream, path, handler, input/output type, `needs`, `fails`, mode metadata, and middleware
- [x] **CLI-09**: `kardio test [TARGET...] [--changed] [--json]` runs only tests reachable from targets or files changed in git since the last green run, runs `pkg/verify` invariant specs, reports shrunk counterexamples with a replay token, and exits `2` on zero matches
- [x] **CLI-12**: The CLI is a package of its own; the `kardio` library does not depend on `tui` or `terminal`
- [x] **CLI-13**: One function picks the output mode; `--plain` and `--no-input` work on every command, and pipes, CI and `--json` never get escape codes or questions
- [x] **CLI-14**: Human output uses shared printed blocks over `pkg/tui` with the real terminal width and cleaned text; `check` shows a source excerpt
- [x] **CLI-15**: `kardio new` without arguments asks for name, mode and database on a terminal; every question has an equal flag
- [x] **CLI-17**: After the first passing `kardio test` the CLI prints one line that asks for a star, once for each user: only in a terminal, never in CI, with `--json` or `--dry-run`, and never again if the state cannot be saved; `KARDIO_NO_HINTS` turns it off and is documented
- [x] **CLI-16**: `kardio dev --tui` shows check, server, database, worker and log; the line log stays the default and uses the same events

### Releases and Upgrades

- [x] **REL-01**: Every generated app records the Kardio version that made it, in `.kardio/generated.json` and `SKILLS.md`, and the CLI can produce the old template text, so a later upgrade can merge user edits
- [x] **REL-02**: `kardio upgrade` prints a plan and writes nothing; `--apply` does one version step on a clean git tree; `--verify` checks the result; `--json` has a schema. User edits are merged, never overwritten
- [x] **REL-03**: `[app] defaults = "x.y"` in `kardio.toml` fixes behavior defaults; a new version changes a default only after the user raises it, except for security
- [x] **REL-04**: JSON output may gain fields within a `schema_version`: consumers are told to ignore unknown fields, each schema version has its own URL, and saved output of old releases stays valid
- [x] **REL-05**: `kardio check` warns about an unknown key or section in `kardio.toml` and names the nearest known one (today it says nothing, so a renamed key fails silently)
- [x] **REL-06**: A deprecation warning names the old and new form, the version, the earliest removal version and date, and a patch or guide; deprecated is a warning with exit 0, removed is an error with exit 1
- [ ] **REL-07**: CI fails when a public name, command output or exit code changes since the last release without an entry in `docs/upgrade/`, and when an app of the last release cannot be upgraded with the documented steps
- [x] **REL-08**: A version tag makes a draft GitHub Release from the changelog after all checks; the owner publishes it
- [ ] **REL-09**: An upgrade and a rollback work with waiting jobs and live sessions: a release reads the previous format before a later one stops writing it
- [ ] **REL-10**: Version 1.0 is released only when every condition in `STABILITY.md` is met, each with a link to its proof

### Docs & Contract Reconciliation (from Phase 2)

- [x] **DOCS-01**: Before later generators multiply contract drift, reconcile `docs/SPEC.md`, `docs/CLI.md`, `README.md`, `ROADMAP.md`, `.planning/*`, and `templates/*` (D-33; after TOOL-01 and before runtime API work): include the admin contract in SPEC/CLI/README/templates and root ROADMAP; define `kardio.Mail`/`kardio.MailError`; fix SPEC §4.3 `fails`; define `kardio sync` browser-client scope/paths (`app/assets/kardio-client.js`, Phase 9); add `[app] base_url`, `[admin]`, capability keys, consistent profile keys, and production `channels.adapter = "postgres"`; name the TLS override flag (`--allow-direct-tls`) and unify WASM flag naming (`--target wasm32`); make `kardio check` scope-aware; link the research report from affected docs; keep `templates/SKILLS.md` library-served auth + `--eject <screen>` wording
- [x] **DOCS-02**: The demo of the site is a normal app that starts, and the home page shows a recorded request and response from it; CI follows the quickstart as printed, with an empty home folder
- [ ] **DOCS-03**: A tutorial from an empty folder to a deployed app with backup and restore, run by CI

### App Modes

- [x] **MODE-01**: `kardio new <app> [--mode fullstack|api]` defaults to `fullstack`, persists `mode` in `kardio.toml`, and generates mode-appropriate templates and `SKILLS.md`; both generated apps pass `blood check`, `blood test`, and `blood lint`
- [x] **MODE-02**: Both modes share routes, actions, models, jobs, migrations, `needs`/`fails` effects, tests, and the same CLI; `api` omits views, assets, forms/sessions, and SEO capabilities, `fullstack` includes them, and `kardio check` rejects fullstack-only artifacts in an `api` app with a contract diagnostic
- [x] **MODE-03**: `kardio gen`, `kardio sync`, `kardio map --json`, and `kardio routes --json` reflect the selected mode: fullstack `gen resource` also scaffolds a view/route metadata and SEO fields, while api output stays JSON-only

### Effects & Safety

- [x] **EFFECT-01**: Every handler, job, and model declares external access in `needs { ... }` and domain failures in `fails { ... }`; `kardio check` rejects undeclared service use and unhandled failure types with a contract diagnostic and patch hint, and effects are never fetched from ambient state
- [x] **TLS-01**: `kardio check` reports production profiles that request direct TLS or a non-loopback plaintext bind without a proxy as a warning with a patch hint; `tls = "direct-dev"` is honored only for local development

### Testing

- [x] **TEST-01**: `kardio new` and generators ship a deterministic test prelude (`kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory`, `std.sys.Clock.Fixed`, `std.sys.MemFs`) and smoke test, so integration tests run with fixed time, in-memory files, inline queues, in-memory hub, and no Docker, ports, or network
- [ ] **TEST-02**: Tests in a real browser are an opt-in lane outside the default hermetic tests

### HTTP & Routing

- [x] **HTTP-01**: `kardio.Http` is the default server layer over Blood's `pkg/http`, binding `127.0.0.1` or a Unix socket by default; `kardio.Http.Memory` exercises the same routes in memory with no Docker, ports, or network
- [x] **HTTP-02**: `app/routes.blood` is the only route table for HTTP routes, middleware, and channels; `kardio check` rejects duplicate routes, unreferenced actions, handlers without routes, and routes pointing at undeclared actions
- [x] **HTTP-03**: `kardio check` lowers the route table into plain compile-time dispatch tables with no runtime route parser; headers, path params, and body slices reach handlers as borrowed `view str` / `view [u8]` without extra allocation
- [x] **HTTP-04**: Handlers accept typed request bodies via `kardio.Json<T>` and return 201 responses via `kardio.Created<T>`; decode failures go through the validation boundary returning `kardio.ValidationError` instead of trapping
- [x] **HTTP-05**: Middleware is declared in `app/routes.blood` around route groups and applies to the group's routes, never ad hoc inside handlers
- [x] **HTTP-06**: HTTP requests execute in structured scopes; dropping the client connection cancels the request scope and its child tasks, including in-flight `needs` calls
- [x] **HTTP-07**: The default `kardio.Http` runtime runs one process with sharded non-blocking `pkg/http` reactors (SO_REUSEPORT) and a bounded `std.tasks.PoolTasks` worker pool configured by `[server] workers` (`auto` = logical cores), `max_conns`, `max_in_flight`, and `drain_ms`; the generated app starts it with no user bootstrap code, handlers stay synchronous `needs`/`fails` functions in request scopes, overload returns `503` with `Retry-After`, SIGTERM/SIGINT drains in-flight work within `drain_ms`, and the same routes run in memory through `kardio.Http.Memory`
- [x] **HTTP-08**: Every service reachable from a handler executed on a worker thread is a `shareable service` with thread-safe state; `kardio.Db`, `kardio.Queue`, and `kardio.Hub` (including `Db.Memory`, `Queue.Inline`, `Hub.Memory`) are shareable by contract, `kardio check` rejects non-shareable worker-reachable effects, and non-shareable `std.sys.Env`/`sql.Db` are not exposed in handler `needs` (environment is read at startup into layer state; SQL layers own shareable pool wrappers)
- [x] **HTTP-09**: Sessions, flash, and CSRF are explicit request primitives (no ambient globals): server/cookie session stores with rotation on login/privilege change, revocation/sign-out-everywhere, secure cookie flags (`HttpOnly`, `Secure`, `SameSite`), and CSRF verification by token plus `Origin`/`Sec-Fetch-Site` checks; tests use fixed clock/layers
- [x] **HTTP-10**: HTTP robustness defaults protect every app out of the box: max header/request-line sizes, body caps with Buffer/Spool/Pipe/Worker plans and temp-file cleanup, idle/write timeouts, compression and inflate-ratio limits, HTTP/2 stream caps, WebSocket frame/message limits, and slow-client protection
- [x] **HTTP-11**: Handler `fails` map deterministically to HTTP statuses and RFC 9457/problem+json bodies (plus HTML error pages in fullstack mode); content negotiation supports JSON/HTML/Markdown for typed structures with stable error codes and no stack traces in production
- [x] **HTTP-12**: Security baseline middleware provides CSP with nonces, standard security headers, CORS allowlists, trusted-proxy/client-IP and Host/Origin validation, with secure defaults, explicit config, and patch hints from `kardio check --deploy`
- [x] **HTTP-13**: Multipart/streaming upload transport and static asset delivery support size/MIME limits, cancellation and cleanup on disconnect, fingerprinted asset manifest, Range requests, precompressed variants, and SRI metadata
- [ ] **HTTP-14**: A route marked idempotent stores the key, the body hash and the response together with the data change

### Realtime Channels

- [x] **RT-01**: WebSocket channels are declared in `app/routes.blood` with per-connection state and explicit `needs`/`fails` contracts; `kardio check` rejects a channel whose state machine has no model spec when `channels` is marked `realtime`
- [x] **RT-02**: Channel connections use structured request/connection scopes so disconnects cancel in-flight channel work and propagate cancellation to `needs` calls
- [x] **RT-03**: SSE is a first-class typed route kind in `app/routes.blood` over `pkg/http` SSE (`Outcome.Sse`, `SseWriter`, `SseHub`) with `kardio.Hub` fan-out, heartbeats, message-size limits, bounded per-connection queues, and slow-consumer disconnects; WebSocket upgrades use the `DetachedConn` connection scope, and idle SSE/WebSocket connections do not hold request workers while waiting on sockets

### Realtime Hub

- [ ] **HUB-01**: `kardio.Hub` provides typed topics/streams and subscribe/unsubscribe/broadcast operations; channel handlers, actions, and jobs broadcast only through an explicit `needs { kardio.Hub }` declaration with errors in `fails`, and no ambient server handle or global singleton exists
- [ ] **HUB-02**: `kardio.Hub.Memory` is a deterministic single-process adapter for tests and `kardio.Hub.Postgres` uses PostgreSQL `LISTEN/NOTIFY` for multi-process production broadcast; both implement the same typed API, are selected in `kardio.toml`, and require no Redis in v1
- [ ] **HUB-03**: Subscriptions support presence, authorization hooks on subscribe/broadcast, backpressure and slow-consumer limits, message-size limits, and cancellation on disconnect, with typed failures in `fails`
- [ ] **HUB-04**: `kardio gen`/`kardio sync` keep a minimal browser ES-module client aligned with declared channels/streams (reconnect/heartbeat, typed payloads); `pkg/verify` model specs cover hub/channel state machines, `kardio check` rejects realtime declarations without a model spec, and `kardio test` runs those specs
- [ ] **HUB-05**: Realtime reliability and limits: catch-up cursors (`Last-Event-ID`/`last_seen_id`), outbox-backed critical events because PostgreSQL `NOTIFY` is at-most-once/~8 KB, per-transport/topic/fan-out/message limits, presence-key sanitization, serialize-before-broadcast, and reconnect/heartbeat tests
- [ ] **HUB-06**: A live region fetches itself again on a topic signal, with merged signals and a random delay

### Cryptography, Secrets & Security

- [x] **CRYPTO-01**: `kardio.Crypto` is a narrow `shareable service` adapter over Blood's cryptography primitives (`std.crypto`: Argon2id, CSPRNG, HMAC/HKDF, AES-GCM/ChaCha20-Poly1305, constant-time compare, key derivation/rotation); Blood cryptography is the trusted backend (no custom algorithms); secrets load once at startup; deterministic test layer via `provide`
- [ ] **CRYPTO-02**: Passwords and tokens use Blood cryptography: Argon2id hashing with rehash-on-login, CSPRNG tokens ≥128 bits, hashed/expiring reset/verify/API tokens, key rotation, timing-safe comparisons; passphrases allow Unicode/long input with no composition rules or forced rotation and an optional breached-password hook Partial 2026-12-31: `kardio.Crypto` Argon2id hash/verify/needs_rehash and CSPRNG salts in `src/http/crypto.blood` (lines 10, 62-70, 354, 395) with tests; hashed/expiring token flow needs `kardio.Auth` (Phase 6).
- [x] **CRYPTO-03**: `kardio.Crypto` runs on Blood's `crypto.Crypto`, with AWS-LC in a real app; values made earlier still verify, and a target without AWS-LC is refused
- [ ] **SEC-02**: `kardio check --deploy` / `kardio doctor --profile prod` fail closed on insecure production defaults (placeholder/missing secrets, insecure cookie/TLS/proxy settings, missing CSP/rate limits on auth, weak crypto settings) with stable codes and patch hints Partial 2026-12-31: `kardio check --deploy` runs `deploy_checks` (`cli/src/cli/diagnostics.blood:1426-1427`); `kardio doctor` and auth rate limits still missing.
- [ ] **SEC-03**: Secrets/config are read at startup into layer state (never via `std.sys.Env` in handlers), support key rotation with previous keys, redact secrets in logs/errors, and provide an explicit encrypted-field wrapper with opt-in deterministic mode and documented rotation
- [ ] **SEC-04**: Security defaults shared across HTTP/views/Hub/Admin: security headers with nonce CSP, CORS/trusted proxy/Host/Origin allowlists, CSRF/Origin checks, secure cookie/session settings, and CSP-safe UI defaults; deviations require explicit config and are reported by `kardio check --deploy` Partial 2026-12-31: HTTP side done — nonce CSP, CORS, Host/Origin, CSRF, secure cookies in `src/http/security.blood` and `src/http/session.blood`; Hub/Admin sharing and CSP-safe UI defaults still missing.
- [ ] **CONF-01**: `[settings]` in `kardio.toml` becomes a typed value at build time and is validated at start; the error names the key
- [x] **CONF-02**: Every framework setting can be set with an environment variable whose name is derived from its key; `PORT` and `DATABASE_URL` work too. Order: variable, file, default
- [x] **CONF-03**: The profile can be set from outside, and the start names the profile and the source of each changed setting, without secret values.
- [x] **CONF-04**: A key under `[profiles.*]` is applied or refused with its line, never ignored; the template names no driver that the server does not use. Done 2026-12-31
- [x] **CONF-05**: `kardio check --deploy` is not green for an app that would start in `dev`, has a loopback `base_url` or names a driver that does not exist; a production start refuses the same.
- [x] **CONF-06**: The folder for spooled bodies is a setting, two processes never share a file name in it, and files left by a killed process are removed
- [ ] **SCALE-01**: Two processes of one release share login, jobs and broadcasts, proved by one test
- [x] **OBS-06**: Log events go to stdout, and the level is a setting

### Auth & Account Security

- [ ] **AUTH-01**: `kardio.Auth` shareable service plus `kardio.SessionStore` (cookie/server) implement registration/login/logout, email verification, password reset/change, and session listing/revocation; sessions rotate on login/privilege change, one-time tokens are hashed with expiry, lookups are timing-safe, and responses avoid account enumeration
- [ ] **AUTH-02**: `kardio gen auth` turns on working login routes and pages served by the library and writes only app-owned decisions: user model, policy (who may register, sign in or link), migration, test and `[auth]` config; `--eject <screen>` moves one screen into the app; library routes are visible in `kardio routes`/`map`; `kardio check` reports ejected code that needs a security update; password or magic link and sudo mode are options
- [ ] **AUTH-03**: TOTP authenticator + recovery codes and optional passkeys/WebAuthn implemented over `kardio.Crypto` (Blood cryptography) with challenge/origin/RP ID/UP/UV checks, recent-auth requirement for adding keys, recovery path, and conformance vectors
- [ ] **AUTH-04**: API tokens (hashed, abilities, expiry, revocation) and OAuth/OIDC authorization-code + PKCE client flows/social login are explicit effects; cookie-session auth and bearer-token auth stay distinct and testable
- [ ] **AUTH-05**: Account security policy: login/reset/verify rate limits via `kardio.RateLimit`, session-fixation protection, sign-out-everywhere, secure cookie flags, password policy per CRYPTO-02, and audit hooks through `kardio.Telemetry`/Authz
- [ ] **AUTH-06**: Deterministic auth test layers (`Auth.Memory`, `SessionStore.Memory`, `Mail.Memory`, `Clock.Fixed`) and conformance tests cover register/verify/login/reset/2FA/passkey/session revocation/anti-enumeration; `kardio check` rejects auth mutations/routes missing a default-deny guard
- [ ] **AUTH-07**: Login providers are configured in `kardio.toml`: Google and GitHub need an id and a secret, any other OIDC provider also an issuer; this covers company SSO over OIDC and SAML through an external broker, with no SAML code in Kardio; identities are keyed by connection, issuer and subject, never linked by email alone; RS256/ES256 verification passes published test vectors
- [ ] **AUTH-08**: Password hashing has its own concurrency limit so a login flood cannot exhaust request workers; sessions live in the database with an optional short cache whose lifetime bounds revocation delay
- [ ] **AUTH-09**: Optional teams with invitations and a role in each team, visible to the access rules

### Authorization & Scoping

- [ ] **AUTHZ-01**: Authorization is pure typed policy functions plus `kardio.Authz.require` with explicit actor/session values (no ambient current-user), default-deny, and typed errors in `fails`; the same policies apply to actions, jobs, channels, hub subscribe/broadcast, and admin
- [ ] **AUTHZ-02**: Typed scoping (`Scope<Authenticated<User>>`, tenant/ownership parameters) is checked by `kardio check`, which rejects unscoped mapper/active_record queries against tenant-owned models and enforces the same scope in admin/hub paths
- [ ] **AUTHZ-03**: Scaffolds and tests cover role/permission checks, deny-by-default matrices, and policy enforcement diagnostics; `kardio check` reports missing policy guards on mutating/admin/hub routes with patch hints
- [ ] **AUTHZ-04**: An access rule is one pure Blood function with no registration; the same function checks a loaded record and is turned into the SQL filter for lists; a rule that cannot become SQL still guards single records, and using it for a list is a `kardio check` error until the author supplies the SQL form
- [ ] **AUTHZ-05**: For every rule with a SQL form, a generated test compares the check and the filter on SQLite and PostgreSQL, including NULL values, and gates releases; "deny all" never becomes an empty filter
- [ ] **AUTHZ-06**: SQL generation, the role/action table in `kardio map` and "why denied" are an optional, recommended package; the default-deny guards of AUTHZ-01..03 work without it, and an external rule engine can replace it

### Mail & Notifications

- [ ] **MAIL-01**: `kardio.Mail` shareable service with typed `MailMessage`/`MailError` and adapters `Mail.Memory`, `Mail.Log`, SMTP, and HTTP-API; typed HTML+text mail views, dev mailbox/preview, and test assertions
- [ ] **MAIL-02**: Mail rendering uses typed Blood views over `pkg/html`, validates recipients/subjects/headers, redacts secrets, and supports localization hooks; no raw HTML string templates by default
- [ ] **MAIL-03**: Queued mail delivery with retries/backoff, idempotency keys, outbox/enqueue-after-commit integration, per-adapter rate/connection limits, and failure visibility in admin/ops
- [ ] **MAIL-04**: A minimal sender delivers mail from the Phase 3 outbox, so login and reset requests never wait for the mail server or reveal by timing whether an account exists
- [ ] **NOTIF-01**: Typed `Notification` supports `db`, `hub`, and `mail` channels delivered via queue with read/unread state and action links; Slack/SMS and other transports remain separate optional packages

### Files & Storage

- [ ] **FILE-01**: `kardio.Storage` shareable service with `Storage.Memory`, `Local` (rooted, traversal-safe, symlink policy), and S3-compatible adapters; blob metadata, opaque keys, MIME/magic-byte/size validation, and quota/limit config
- [ ] **FILE-02**: Signed GET/PUT URLs with expiry and method constraints, streaming uploads via body plans with cancellation/cleanup, public/private visibility, and safe download headers (`Content-Disposition`, `nosniff`)
- [ ] **FILE-03**: Image/media variants run through queue jobs with an image adapter abstraction; contract tests run against MinIO/S3-compatible, local, and memory stores; upload security defaults are checked by `kardio check --deploy`

### Cache & Rate Limiting

- [ ] **CACHE-01**: `kardio.Cache` shareable service with `Memory`, `InMem`, and `Db` layers, TTL/tags, deterministic `Cache.Memory` for tests, explicit opt-in bypass/Null mode, and expiry-extension operations (`touch`-style)
- [ ] **CACHE-02**: HTTP conditional GET helpers (`ETag`/`Last-Modified`/304) and opt-in response/fragment caching with tag invalidation; caching respects auth/session/vary cookies and never caches private responses by default
- [ ] **RATE-01**: `kardio.RateLimit` shareable service over Cache/DB with fixed-window/sliding-window/token-bucket policies, keys by IP/user/token/route, and `429 + Retry-After + X-RateLimit-*` responses
- [ ] **RATE-02**: Declarative rate-limit defaults cover auth/login/reset/verify, uploads, and API routes; tests use `Clock.Fixed` and the cache layer, and `kardio check --deploy` rejects production configs with auth endpoints unprotected
- [ ] **CACHE-03**: `get_or_load` runs one loader per key per process; serving old data on error is an explicit option
- [ ] **OUT-01**: `kardio.HttpClient` for outside APIs is named in `needs`, has typed errors, a deadline, a per-host limit and a retry budget, retries only safe or marked calls, and has a memory layer for tests

### Observability, Health & Operations

- [x] **OBS-01**: Structured logging/event contract (`kardio.Telemetry` core) with request/trace IDs, redaction of secrets/cookies, typed spans/counters, and JSON/pretty sinks; no secret values in errors/logs
- [ ] **OBS-02**: Optional OTel-compatible export (OTLP) and trace propagation across HTTP requests, jobs, mail, and hub events; semantic metric names (e.g. `http.server.request.duration`), with no mandatory OTel dependency
- [ ] **OBS-03**: Development observability panel (`kardio.Debug` ring buffer + admin cards) shows recent requests, exceptions, job/mail failures, hub metrics, and slow queries with redaction; production defaults stay off unless configured
- [x] **HEALTH-01**: `kardio.Http` exposes `/health/live` (no dependencies) and `/health/ready` (200/503, `no-store`, protected details) and readiness turns false while draining; both work in memory tests
- [ ] **HEALTH-02**: `kardio doctor [--environment|--profile]` validates config/profile merge, DB/migrations, storage/mail/queue/hub connectivity, asset manifest, and deploy preflight; exits non-zero on production blockers with stable JSON diagnostics
- [ ] **OBS-04**: `/metrics` and `/info` listen on a private address; a log level changed at run time returns to normal by itself
- [ ] **OBS-05**: Production errors are grouped, redacted and sent by mail or through an optional package
- [ ] **FLAG-01**: Typed feature flags live in the app database with percentage rollout, an owner and an end date (core of ECO-03)

### Fullstack Views and SEO

- [ ] **WEB-01**: Fullstack HTML routes return server-rendered HTML from typed Blood view functions in `app/views/` over `pkg/html` safe builders (no separate template DSL); `kardio.Html` responses and layout composition are type-checked, and view errors are reported by `kardio check` with file/line diagnostics
- [ ] **WEB-02**: Fullstack static assets in `app/assets/` are content-fingerprinted, served with cache headers (ETag/Last-Modified/immutable), and embedded in `kardio build --release`; API-mode apps ship no view/asset pipeline Partial 2026-12-31: content-fingerprinted assets with ETag/immutable cache headers in `src/http/assets.blood` (lines 6, 200, 700-762); `kardio build --release` embedding still missing (no build command).
- [ ] **WEB-03**: Fullstack form/session primitives include CSRF tokens, signed session cookies with flash messages, and validation-error re-rendering; they are explicit effects and never ambient globals
- [ ] **SEO-01**: HTML routes declare typed page metadata (title, description, canonical URL, Open Graph/Twitter, JSON-LD, `lang`, robots directives); response helpers emit deterministic `<head>` tags and `kardio check --json` reports missing/invalid metadata with file/field diagnostics
- [ ] **SEO-02**: Fullstack apps generate `sitemap.xml` and `robots.txt` from declared indexable routes; 301/308 redirects and 404/410 responses are first-class; `kardio check` validates canonical/sitemap consistency and duplicate metadata
- [ ] **SEO-03**: Fullstack HTML responses support ETag/Last-Modified caching and correct status/content-type semantics, and `kardio build` preserves SEO/asset metadata; API-mode apps reject SEO-specific artifacts
- [ ] **I18N-01**: One catalog file per language, language chosen per request, translated validation and error pages; `kardio check` reports missing keys (was ECO-02)
- [ ] **WEB-04**: `kardio gen resource` writes the model, migration, seven actions, the views `index`, `show`, `form` and `item`, and tests; all pass check, test and lint
- [ ] **WEB-05**: Inputs, limits and errors come from the model; a new field needs no view edit by default
- [ ] **WEB-06**: Library components have design tokens, a dark theme and accessible controls, and can be ejected one at a time
- [ ] **WEB-07**: Views use `html.strict`; `kardio check` reports HTML built from strings, the lenient form and `raw_trusted`
- [ ] **WEB-08**: Links and forms can update a region of the page through the same routes, and work without JavaScript
- [ ] **WEB-09**: Live validation reuses the model rules and never runs the handler
- [ ] **WEB-10**: Deferred parts of a page load by GET and have a fallback
- [ ] **WEB-11**: The browser script has a size budget in CI and needs no `unsafe-eval`
- [ ] **WEB-12**: Local JavaScript modules get an import map, integrity hashes and nonces
- [ ] **WEB-13**: Islands (web components, React, Vue, Svelte) take typed props and survive page updates
- [ ] **SEO-04**: The return type sets the rendering mode (server, static or client), and `kardio check` enforces the SEO rules of each mode

### Models & Validation

- [x] **MOD-01**: Models in `app/models/` combine `std.Json` serialization with `@derive(kardio.Table(name: "..."))` SQL mapping; `kardio gen`/`kardio check` lower model declarations into SQL column mapping, SELECT/INSERT/UPDATE fragments, and schema metadata; fields with refined types such as `Email` work without extra code, although Blood's own `sql.Table` derive refuses them
- [x] **MOD-02**: Validation lives in refined `where` types in `app/models/`; untrusted input crosses a validating boundary returning `kardio.ValidationError` with the exact field, direct construction traps on violation, and `kardio check --json` reports validation failures with the exact field and a patch hint
- [x] **MOD-03**: Per-model typed operations (`insert`, `get`, `update`, `query`, or equivalent generated wrappers) are generated from model declarations so handlers contain no dynamic SQL
- [x] **MOD-04**: Model metadata supports relations/foreign keys, indexes/unique constraints, defaults, timestamps, enums, JSON, arrays, and composite keys; `kardio check`/`db status` validate them and admin auto-discovery consumes the same metadata
- [x] **MOD-05**: Validation returns multiple field errors with stable codes; DB constraint violations map to the same typed `ValidationError` shape; refinements remain the source of truth and failed validation produces no side effects
- [x] **MOD-06**: Migration tooling supports a typed SQL migration DSL/generator, checksums/`db validate`, `db diff`, squash/baseline, and destructive-migration warnings with rollback guidance
- [x] **MOD-07**: A shared conformance suite covers schema metadata, constraints, validation mapping, and migrations across SQLite, PostgreSQL, and `kardio.Db.Memory` for the documented subset

### Data Access Styles

- [ ] **AR-01**: `[db] style = "mapper" | "active_record"` (default `mapper`) selects one canonical data-access style per app; both styles use `kardio.Table` metadata and `sql.migrate`/`sql.Migration` via `kardio db`, and `kardio check` rejects mixing styles
- [ ] **AR-02**: In `active_record` style, generated typed model operations over Blood `pkg/sql` (`sql.Table`, `sql.Row`, query builder) provide `find`, `where`, `order`, `limit`/`offset`, `insert`, `save`, `update`, `delete`, typed comparisons, explicit joins/preloads, and transactions; there is no lazy loading, implicit callbacks/observers, or dynamic finder syntax, and DB access stays declared in `needs { kardio.Db }` and `fails`
- [ ] **AR-03**: The query layer compiles typed filters, ordering, pagination, aggregates, preloads, joins, upsert, and `RETURNING` to SQL at check/build time with diagnostics; a raw-SQL escape hatch is explicit and cannot be reached by default generated operations
- [ ] **AR-04**: `kardio.Db.Memory` implements a documented deterministic subset of both styles (CRUD, documented filters/ordering/limit, transactions); a shared conformance suite runs the same operations across SQLite, PostgreSQL, and memory, and tests needing full SQL semantics may use `sql.sqlite.Memory`
- [ ] **AR-05**: Typed query composition reuses the separate Blood `linq` package (optional but recommended dependency, https://github.com/dzmitrys-dev/linq-blood-lang; `v0.5.0` is the pin candidate, not yet in `package.blood`) over `pkg/sql` as the single query DSL once its API is pinned: `kardio.Table` models lower to `sql.Table`/`sql.Row` so model columns/rows work with `linq`; generated model wrappers delegate filters/order/joins/aggregates to `linq`; a `kardio.Db`/`sql.Db` bridge keeps handler effects declared as `needs { kardio.Db }`; explicit preloads/joins stay Kardio-generated, the integration has pinned conformance tests, there is no second custom query DSL, and `linq`'s eager/lazy collection ops may serve domain logic but do not replace `Db.Memory` relational parity
- [ ] **AR-06**: Active-record queries integrate `Page<T>`/`PageParams` pagination/cursors and `kardio.Db.transaction`/outbox helpers with typed filters/ordering and the same conformance subset as mapper

### Database & Migrations

- [x] **DB-01**: `kardio.Db` provides SQLite (over `pkg/sql` + `bsqlite`) and PostgreSQL (over `pkg/pg`) layers that validate refinements before any side effect and expose typed per-model operations
- [x] **DB-02**: `kardio.Db.Memory` offers deterministic in-memory parity with the SQL layers for the documented supported data-access subset defined by AR-04 and for local prototypes
- [x] **MIG-01**: `migrations/` contains ordered SQL migrations aligned with `kardio.Table` models; `kardio db migrate|rollback|status` applies and reverts in order, and `status --json` reports applied/pending plus drift entries (`table`, `model`, `missing_columns`, `extra_columns`)
- [x] **MIG-02**: `kardio check` verifies `migrations/` against `kardio.Table` model definitions and reports schema/SQL contract diagnostics
- [x] **DB-03**: `kardio.Db.transaction` works in mapper and active_record styles; enqueue-after-commit is the default and transactional outbox primitives make DB writes and Queue/Mail/Hub side effects atomic
- [x] **DB-04**: Typed pagination primitives `Page<T>`/`PageParams` support limit/offset and cursor modes with a mandatory max limit, deterministic ordering, JSON envelope, and a typed view component
- [x] **DB-05**: `kardio db seed [--reset]` offers idempotent seeds, generated factories with seedable RNG, and fixtures/snapshots that run deterministically against memory and SQL layers
- [x] **DB-06**: Statement, lock, idle and transaction timeouts have safe defaults and end with a typed error
- [x] **DB-07**: The pool size and the wait for a free connection are settings, and time limits also hold behind a transaction pooler
- [x] **DB-08**: `direct_url` gives migrations a direct connection, and two migrations at the same time apply each file once
- [ ] **DB-09**: `check --deploy` and `doctor` derive the advice about a connection pooler from facts of the driver and the deployment, without a product name in the code

### Background Jobs & Queue

- [ ] **JOB-01**: Jobs in `app/jobs/` declare queue, retry settings, and explicit `needs`/`fails`; `kardio check` verifies every job's queue name is declared in `kardio.toml`
- [ ] **JOB-02**: `app/jobs/schedules.blood` declares cron schedules; `kardio check` validates schedule syntax and that each schedule targets a declared job
- [ ] **JOB-03**: `kardio.Queue` provides a persistent layer with retries/backoff over `pkg/schedule`, alongside `kardio.Queue.Inline` for deterministic inline execution in tests
- [ ] **JOB-04**: `kardio worker`/`kardio schedule`/`kardio jobs` CLI; durable DB-backed queue is the production default alongside `Queue.Inline`; failed-job table, retries/backoff/timeout/heartbeat, concurrency caps, pause/resume/cancel/requeue/purge, DB leader lock for cron, and drain-compatible continuations/checkpoints
- [ ] **JOB-05**: Unique jobs/idempotency keys, job routing by queue/class, retry/backoff/timeout/heartbeat policies, and concurrency caps; enqueue-after-commit is the default
- [ ] **JOB-06**: Job continuations/checkpoints survive deploys/drains within `drain_ms`; cron leader election with DB lock; deterministic inline/manual test harness with assertions and `ForegroundBlocking`-style mode
- [ ] **JOB-07**: Job observability/operations: metrics snapshots, long-wait/failure alerts, failed-job inspection/replay from admin, and deterministic `kardio test` helpers
- [ ] **JOB-08**: Transactional outbox + idempotent consumer primitive for Queue/Mail/Hub side effects: atomic with DB transaction where requested, retry until delivered, dedupe keys, documented at-least-once semantics
- [ ] **JOB-09**: The durable queue runs on PostgreSQL and SQLite behind one API; a job with default settings is one function in one file, changing the backend changes no file under `app/`, a crashed worker never loses a job, and an incompatible payload change fails `kardio check`
- [ ] **JOB-10**: Redis/Valkey is an optional queue package that passes the same conformance suite; each backend declares its capabilities and `kardio check` rejects an app that needs one its backend lacks
- [ ] **JOB-11**: One-off data tasks run once, resume after a deploy and can be slowed down

### Events & Message Brokers

- [ ] **EVT-01**: `kardio.Events` is a typed publish/consume API separate from `kardio.Queue`; an event is one struct and a consumer is one function in one file
- [ ] **EVT-02**: Publishing uses the transactional outbox by default; consumers record handled events so a redelivery does not repeat database changes; failures retry and then go to a dead letter
- [ ] **EVT-03**: Events work over memory and the app database without a broker; RabbitMQ and then Kafka are optional packages selected in `kardio.toml`
- [ ] **EVT-04**: `kardio check` rejects incompatible event changes, and differences between brokers (order, replay, partitions) are declared capabilities, not hidden
- [ ] **HOOK-01**: Incoming webhooks are verified on the raw body, stored once and handled by a job
- [ ] **HOOK-02**: Outgoing webhooks use the outbox, signatures, retries with jitter, and replay

### Microservices

- [ ] **SVC-01**: A service is one hand-edited file; the client, server side, wiring and contract are generated
- [ ] **SVC-02**: One line in `kardio.toml` moves a service that owns its tables to its own process, with no change to `.blood` files
- [ ] **SVC-03**: A service that may become remote declares a network error in `fails` that separates "not sent" from "outcome unknown"; `kardio check` offers the patch and rejects such calls inside a transaction
- [ ] **SVC-04**: Deadlines and trace context pass to the callee; retries have a budget and apply only to unsent or explicitly repeatable calls
- [ ] **SVC-05**: `kardio dev` runs all services in one process or split with one flag; one test suite passes for both without a network
- [ ] **SVC-06**: Contract snapshots are compared with the main branch; `kardio map` and `kardio check` cover the whole workspace, including tables shared by two services
- [ ] **SVC-07**: Module cycles and use of another module's tables fail `kardio check`, also in one process
- [ ] **SVC-08**: Calls between services can carry a short-lived signed identity

### Dev Loop & Build

- [x] **DEV-01**: `kardio dev [--port N] [--profile dev]` watches source files, runs `blood check` on every save for fast feedback, rebuilds and restarts only when the check is green, and warns if a production profile requests direct TLS
- [ ] **BUILD-01**: `kardio build --release [--out PATH]` produces a single release binary embedding migrations and static assets
- [ ] **BUILD-02**: `kardio build --release --target wasm32` builds handlers whose `needs` contain only pure capabilities into a compact `wasm32-unknown-unknown` `.wasm` module
- [ ] **BUILD-03**: `kardio build --release` refuses production builds that enable direct TLS while Blood's TLS stack is unaudited unless an explicit override is passed
- [x] **CLI-10**: `kardio console`, `kardio run`, and `kardio eval` execute against the app's real layers/profiles with deterministic test mode, read-only/Eval JSON modes, and no ambient global state
- [ ] **DEPLOY-01**: `kardio ci` local pipeline (`check`/`test --changed`/lint/drift/security audit/seed-smoke) and deploy artifacts (multi-stage Dockerfile with non-root runner, systemd/Caddy/nginx examples, separate migrate command with no auto-migrate on boot, asset manifest/SRI, reproducible builds)
- [ ] **DEPLOY-02**: Zero-downtime deployment/rollback recipe for future `[server] processes` mode (SO_REUSEPORT, readiness/drain alignment, rolling restart) and production preflight documentation
- [x] **DEV-02**: `kardio dev` derives services from `kardio.toml` and starts only those without a URL
- [x] **DEV-03**: Projects and worktrees get separate names, ports, volumes and passwords
- [x] **DEV-04**: `kardio dev plan`, `status` and `logs` have stable JSON without secret values
- [x] **DEV-05**: `kardio dev` refuses production profiles and, by default, remote container engines; release binaries contain no orchestrator code
- [x] **DEV-06**: An optional `compose.dev.yaml` adds services that Kardio does not know
- [ ] **DEPLOY-03**: `kardio gen deploy` writes user-owned systemd and web server files that match `kardio.toml`
- [ ] **DEPLOY-04**: A release app refuses to start with missing URLs, development credentials or memory drivers

### Load and Failure

- [ ] **LOAD-01**: One script records a baseline with a constant arrival rate, an overload run and a slow-client run, with versions, hardware and raw data
- [ ] **LOAD-02**: Under overload and slow clients an app sheds load with 503, stays alive and recovers without a restart
- [ ] **LOAD-03**: A slow, absent or exhausted database, or one busy route, does not slow the other routes past their limit and leaves no partial write
- [ ] **LOAD-04**: Hours of load leak no memory, threads or file descriptors, and a rolling restart loses no short request
- [ ] **LOAD-05**: CI fails on an unapproved rise in instructions, allocations or copies

### Admin Panel

- [ ] **ADMIN-01**: Before implementation, a research/design artifact compares ActiveAdmin (Rails), Django Admin, Administrate, Filament/Nova-style analogues, and `sqlx-admin`; it decides and records the automatic resource-discovery contract, configuration DSL, widget/action/view extension model, authentication/authorization and auditing defaults, asset-embedding approach, and what is borrowed from `sqlx-admin` (license-compatible)
- [ ] **ADMIN-02**: The admin panel auto-discovers resources from `kardio.Table` models, shared migrations, and database schema (tables, columns, primary/foreign keys, enums, nullability, refinements, relationships) and exposes list/detail/create/edit/delete with pagination, sorting, search, filters, typed inputs (FK combobox, tri-state nullable, enums, timestamps, JSON), and field-level validation messages — with no per-resource boilerplate required
- [ ] **ADMIN-03**: The admin UI is server-rendered HTML from Blood views with the shared components and embedded assets (no Node.js build step); it is a fullstack-mode capability, and API-mode apps omit/reject admin artifacts with a `kardio check` contract diagnostic
- [ ] **ADMIN-04**: Admin resources are flexibly configurable (labels, columns, ordering, filters/scopes, per-field/per-cell renderers, read-only fields, masking) and extensible with custom dashboards/widgets (cards, counters, tables, charts with accessible data tables), custom pages/views composed with safe `pkg/html` builders, row/member/bulk actions (including two-step danger actions), and custom field/cell renderers — all escaped by default and without forking built-in templates
- [ ] **ADMIN-05**: Admin security and audit are safe by default: authentication and per-resource/per-action authorization hooks with default-deny (no ambient access; explicit `needs`/`fails`), CSRF on every mutation, schema-allowlisted identifiers and bound values (no raw SQL from admin input), read-only mode, masked columns refusing writes, and an attributed before/after audit log recorded in the same transaction as each mutation
- [ ] **ADMIN-06**: `kardio` integration: `kardio.toml` `[admin]`/`app/admin/` configuration plus `kardio new`/`kardio gen` scaffolds admin wiring/widgets/examples where applicable; `kardio check` validates admin config (unknown tables/columns/widgets, missing auth/authorization guard, unsafe masking or raw SQL, mode violations); `kardio map --json`/`kardio sync` include admin resources/widgets/actions; `kardio build --release` embeds admin assets
- [ ] **ADMIN-07**: Verification and release readiness: deterministic tests exercise discovery, CRUD, filters, widgets/actions/views, authz denial, CSRF, masking, and audit through `provide`/in-memory HTTP with no Docker, ports, or network; a fullstack app with the admin panel passes `blood check`, `blood test`, and `blood lint`; docs/spec/templates (`SPEC.md`, `CLI.md`, `SKILLS.md`, `README.md`) describe the admin contract before release
- [ ] **ADMIN-08**: Admin runtime hardening: strict CSP without `unsafe-eval`, lists with stable IDs, touched-field validation UX, loading/disabled submits, passwords never re-rendered, jobs/mail/metrics cards, audit in the same transaction, asset manifest/SRI, and deterministic CSP checks
- [ ] **AUDIT-01**: The audit log also covers marked models changed by app code
- [ ] **DATA-01**: CSV import and export stream rows, reuse model validation and report errors by row
- [ ] **ADMIN-09**: The admin uses the shared components and browser script, without Alpine.js or a second UI library
- [ ] **EXT-01**: A documented contract lets packages of other authors add and remove migrations, routes, settings and admin pages

### Hardening & Ecosystem

- [ ] **HARD-01**: HTML templates are statically verified where enabled; template and SQL descriptors are checked at build/check time and template errors are reported with file/line diagnostics
- [ ] **HARD-02**: `pkg/verify` model-checking stories cover channel state machines and pagination, billing, and permissions invariants, and are runnable through `kardio test`
- [ ] **HARD-03**: A benchmark suite measures and reports zero-copy request parsing, check-loop latency, and release binary size
- [ ] **HARD-04**: Kardio is published as a Blood package and listed in HOL
- [ ] **CLI-11**: `kardio mcp` (read-only MCP server over `map`/`check`/`routes`/`db status`/`query`/`explain`/traces), `kardio query --read-only --json` (`schema`/`models`/`explain`/pagination), and generated `AGENTS.md`/`CLAUDE.md` stubs plus `llms.txt` keep agent tooling aligned with the framework CLI
- [ ] **API-01**: Compile-time OpenAPI 3.1 emitted from `app/routes.blood`/typed contracts (`kardio openapi`), problem+json schemas, JSON/HTML/Markdown content negotiation for typed structures, and versioned snapshots
- [ ] **API-02**: `kardio gen client ts` generates a typed TypeScript client aligned with declared routes/channels/streams and OpenAPI
- [ ] **API-03**: A route group can declare deprecation and end dates
- [ ] **API-04**: A Vite app works in `kardio dev`, and its build is embedded in the release binary
- [ ] **API-05**: Inertia is an optional package without server rendering

### Launch & Adoption

- [ ] **LAUNCH-01**: A public application of our own runs on Kardio, with its source open; each change it forced in the framework is recorded
- [ ] **LAUNCH-02**: Five people who never used Kardio try the tutorial (DOCS-03), at least four finish without help, and every place where someone stopped is fixed or recorded
- [ ] **LAUNCH-03**: A dated page compares Kardio with blood-web and with Rails, Laravel and Phoenix, says where the others are better, and is checked at each minor release
- [ ] **LAUNCH-04**: Three applications of other people run in production, with the personal help of the owner, and their authors agreed to be named
- [ ] **LAUNCH-05**: Kardio is entered in HttpArena, Http11Probe and the-benchmarker; one page gives method, raw data and the tests it loses; each release updates the entries
- [ ] **LAUNCH-06**: A public test measures coding agents on Kardio tasks without our documentation, with `SKILLS.md`, and with contract patches; failures are published, and the owner approves the cost first
- [ ] **LAUNCH-07**: Each launch post is written and answered by the owner, and the rules of the place are read again on the day
- [ ] **LAUNCH-08**: One skill for app authors, catalog entries and a deploy template come from one source that CI checks; documentation indexes get no planned syntax
- [ ] **LAUNCH-09**: Adoption is measured from public data without telemetry; the contribution limits are written before the launch

## v2 Requirements

Deferred to future release. Tracked but not in current roadmap.

### Security

- **SEC-01**: Production direct TLS termination without a reverse proxy once Blood's TLS/cryptography stack is audited

### Database

- **DBX-01**: Additional database drivers beyond SQLite and PostgreSQL

### Tooling

- **GEN-01**: Native `@kardio.*` attributes once Blood supports package-defined attributes on functions; `@derive(kardio.Table)` is already possible through `@deriver` and awaits a derive-versus-codegen decision before Phase 3

### Runtime

- **PROC-01**: Process-per-core mode selected via `[server] processes`/`--processes` runs several single-process SO_REUSEPORT shards with `kardio.Hub.Postgres` broadcast for fault isolation and rolling restarts, without changing application routes, handlers, effects, tests, or API

### Ecosystem

- **ECO-01**: Optional AI/vector/search package (`kardio.Ai` effect + typed pgvector helpers), JSON:API serializer, and search helpers stay outside core effects
- **ECO-03**: Admin UI for feature flags and a tenant product feature matrix (the core moved to FLAG-01)
- **ECO-04**: Enterprise identity beyond AUTH-07: per-customer SSO connections managed inside the app, SCIM, acting as an OAuth2/OIDC server, passkey attestation; SAML stays with an external broker
- **LIVE-01**: View state held on the server, as in Phoenix LiveView: decide after Phase 10, only if real screens cannot be built with regions (`docs/research/views-and-interactivity.md`)
- **ECO-05**: Media pipeline (image/video variants), job batches/DAG UI, retention pruning, precompressed assets/CDN integration

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| Runtime DI container, inheritance, or service locator | Explicit `service`/`layer`/`provide` only; layers remain plain Blood services (SPEC §2.2) |
| Hidden global state or ambient effect fetch | Every handler, job, and model declares effects in `needs` and failures in `fails` (SPEC §2.1) |
| Runtime reflection or runtime route parser | Conventions are resolved at build time and can be inspected; the route tree is lowered at check/build time; no runtime route parser is shipped (SPEC §5) |
| Hand-written DTOs / lifetime annotations in handler signatures | Refinement types, `@derive`, and borrowed `view` slices cover this (SPEC §1, §4) |
| Replacing Caddy/nginx/HAProxy/Cloudflare with direct Blood TLS in production | Blood cryptography is trusted through `kardio.Crypto`, but proxy-terminated TLS remains the default (SPEC §2.4) |
| Dynamic SQL in handlers | Typed per-model generated methods only (SPEC §4.3) |
| Active Record magic (lazy loading, implicit callbacks/observers, dynamic finders) | The optional `active_record` style stays explicit: preloads, joins, transactions, and effects are declared (SPEC §4.6) |
| SAML inside Kardio | XML signature handling keeps producing login bypasses; an external OIDC broker covers it (`docs/research/authentication.md`) |
| An outside security review as a condition for 1.0 | Not required (owner, 2026-12-31). Kardio therefore never says that it was audited (`docs/research/load-and-production-readiness.md`) |
| Actor model, cluster membership and in-memory state shared between servers | Not needed in the framework (owner, 2026-12-29); PostgreSQL row locks give per-record ordering |
| A separate HTML template DSL | Fullstack views are typed Blood functions over `pkg/html` (SPEC §4.7) |
| Multiple route/model DSLs or alternative project layouts | One canonical style enforced by `kardio check` (SPEC §2.3) |
| Docker, ports, or network in tests | Deterministic in-memory prelude with substituted effects (SPEC §6.2) |
| GraphQL, PDF/money/CMS/accounting, WAF/CDN, job DAG orchestrators, search infrastructure, inbound email/rich text, SaaS telemetry | Kept as optional ecosystem packages/out-of-core (research report P2/non-goals) |
| Production use or API stability guarantees while pre-alpha | API, CLI output, and generated layout may change before 1.0 (README) |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| CLI-01 | Phase 1 | Complete |
| CLI-02 | Phase 1 | Complete |
| CLI-03 | Phase 1 | Complete |
| CLI-04 | Phase 1 | Complete |
| CLI-05 | Phase 1 | Complete |
| CLI-06 | Phase 1 | Complete |
| CLI-07 | Phase 1 | Complete |
| CLI-08 | Phase 1 | Complete |
| CLI-09 | Phase 1 | Complete |
| CLI-10 | Phase 3.3 | Complete |
| CLI-11 | Phase 12 | Pending |
| DOCS-01 | Phase 2 | Complete |
| DOCS-02 | Phase 2.2 | Complete |
| MODE-01 | Phase 1 | Complete |
| MODE-02 | Phase 1 | Complete |
| MODE-03 | Phase 1 | Complete |
| EFFECT-01 | Phase 1 | Complete |
| TLS-01 | Phase 1 | Complete |
| TEST-01 | Phase 1 | Complete |
| HTTP-01 | Phase 2 | Complete |
| HTTP-02 | Phase 2 | Complete |
| HTTP-03 | Phase 2 | Complete |
| HTTP-04 | Phase 2 | Complete |
| HTTP-05 | Phase 2 | Complete |
| HTTP-06 | Phase 2 | Complete |
| HTTP-07 | Phase 2 | Complete |
| HTTP-08 | Phase 2 | Complete |
| HTTP-09 | Phase 2 | Complete |
| HTTP-10 | Phase 2 | Complete |
| HTTP-11 | Phase 2 | Complete |
| HTTP-12 | Phase 2 | Complete |
| HTTP-13 | Phase 2 | Complete |
| RT-01 | Phase 2 | Complete |
| RT-02 | Phase 2 | Complete |
| RT-03 | Phase 2 | Complete |
| HUB-01 | Phase 9 | Pending |
| HUB-02 | Phase 9 | Pending |
| HUB-03 | Phase 9 | Pending |
| HUB-04 | Phase 9 | Pending |
| HUB-05 | Phase 9 | Pending |
| CRYPTO-01 | Phase 2 | Complete |
| CRYPTO-02 | Phase 6 | Partly done |
| SEC-02 | Phase 5.2 | Partly done |
| SEC-03 | Phase 5.2 | Pending |
| SEC-04 | Phase 5 | Partly done |
| AUTH-01 | Phase 6 | Pending |
| AUTH-02 | Phase 6 | Pending |
| AUTH-03 | Phase 6 | Pending |
| AUTH-04 | Phase 6 | Pending |
| AUTH-05 | Phase 6 | Pending |
| AUTH-06 | Phase 6 | Pending |
| AUTH-07 | Phase 6 | Pending |
| AUTH-08 | Phase 6 | Pending |
| AUTHZ-01 | Phase 6 | Pending |
| AUTHZ-02 | Phase 6 | Pending |
| AUTHZ-03 | Phase 6 | Pending |
| AUTHZ-04 | Phase 6 | Pending |
| AUTHZ-05 | Phase 6 | Pending |
| AUTHZ-06 | Phase 6 | Pending |
| MAIL-01 | Phase 5.2 | Pending |
| MAIL-02 | Phase 5.2 | Pending |
| MAIL-03 | Phase 7 | Pending |
| MAIL-04 | Phase 5.2 | Pending |
| NOTIF-01 | Phase 9 | Pending |
| FILE-01 | Phase 5.2 | Pending |
| FILE-02 | Phase 5.2 | Pending |
| FILE-03 | Phase 5.2 | Pending |
| CACHE-01 | Phase 5.2 | Pending |
| CACHE-02 | Phase 5.2 | Pending |
| RATE-01 | Phase 5.2 | Pending |
| RATE-02 | Phase 5.2 | Pending |
| OBS-01 | Phase 2 | Complete |
| OBS-02 | Phase 7 | Pending |
| OBS-03 | Phase 10 | Pending |
| HEALTH-01 | Phase 2 | Complete |
| HEALTH-02 | Phase 7 | Pending |
| WEB-01 | Phase 5 | Pending |
| WEB-02 | Phase 5 | Partly done |
| WEB-03 | Phase 5 | Pending |
| SEO-01 | Phase 5 | Pending |
| SEO-02 | Phase 5 | Pending |
| SEO-03 | Phase 5 | Pending |
| MOD-01 | Phase 3 | Complete |
| MOD-02 | Phase 3 | Complete |
| MOD-03 | Phase 3 | Complete |
| MOD-04 | Phase 3 | Complete |
| MOD-05 | Phase 3 | Complete |
| MOD-06 | Phase 3 | Complete |
| MOD-07 | Phase 3 | Complete |
| AR-01 | Phase 4 | Pending |
| AR-02 | Phase 4 | Pending |
| AR-03 | Phase 4 | Pending |
| AR-04 | Phase 4 | Pending |
| AR-05 | Phase 4 | Pending |
| AR-06 | Phase 4 | Pending |
| DB-01 | Phase 3 | Complete |
| DB-02 | Phase 3 | Complete |
| MIG-01 | Phase 3 | Complete |
| MIG-02 | Phase 3 | Complete |
| DB-03 | Phase 3 | Complete |
| DB-04 | Phase 3 | Complete |
| DB-05 | Phase 3.3 | Complete |
| JOB-01 | Phase 7 | Pending |
| JOB-02 | Phase 7 | Pending |
| JOB-03 | Phase 7 | Pending |
| JOB-04 | Phase 7 | Pending |
| JOB-05 | Phase 7 | Pending |
| JOB-06 | Phase 7 | Pending |
| JOB-07 | Phase 7 | Pending |
| JOB-08 | Phase 7 | Pending |
| JOB-09 | Phase 7 | Pending |
| JOB-10 | Phase 8 | Pending |
| EVT-01 | Phase 8 | Pending |
| EVT-02 | Phase 8 | Pending |
| EVT-03 | Phase 8 | Pending |
| EVT-04 | Phase 8 | Pending |
| SVC-01 | Phase 11 | Pending |
| SVC-02 | Phase 11 | Pending |
| SVC-03 | Phase 11 | Pending |
| SVC-04 | Phase 11 | Pending |
| SVC-05 | Phase 11 | Pending |
| SVC-06 | Phase 11 | Pending |
| DEV-01 | Phase 3.3 | Complete |
| BUILD-01 | Phase 7 | Pending |
| BUILD-02 | Phase 7 | Pending |
| BUILD-03 | Phase 7 | Pending |
| DEPLOY-01 | Phase 7 | Pending |
| DEPLOY-02 | Phase 7 | Pending |
| ADMIN-01 | Phase 10 | Pending |
| ADMIN-02 | Phase 10 | Pending |
| ADMIN-03 | Phase 10 | Pending |
| ADMIN-04 | Phase 10 | Pending |
| ADMIN-05 | Phase 10 | Pending |
| ADMIN-06 | Phase 10 | Pending |
| ADMIN-07 | Phase 10 | Pending |
| ADMIN-08 | Phase 10 | Pending |
| HARD-01 | Phase 12 | Pending |
| HARD-02 | Phase 12 | Pending |
| HARD-03 | Phase 12 | Pending |
| HARD-04 | Phase 12 | Pending |
| API-01 | Phase 12 | Pending |
| API-02 | Phase 12 | Pending |
| DX-01 | Phase 2 | Complete |
| DX-02 | Phase 3 | Complete |
| DX-03 | Phase 5 | Pending |
| DX-04 | Phase 12 | Pending |
| DX-05 | Phase 2.2 | Complete |
| TOOL-01 | Phase 2 | Complete |
| DB-06 | Phase 3 | Complete |
| HTTP-14 | Phase 5.2 | Pending |
| CONF-01 | Phase 5.2 | Pending |
| CONF-02 | Phase 3.1 | Complete |
| CONF-03 | Phase 3.1 | Complete |
| CONF-04 | Phase 3.1 | Complete |
| CONF-05 | Phase 3.2 | Complete |
| CONF-06 | Phase 3.2 | Complete |
| SCALE-01 | Phase 9 | Pending |
| OBS-06 | Phase 3.1 | Complete |
| CACHE-03 | Phase 5.2 | Pending |
| OUT-01 | Phase 5.2 | Pending |
| I18N-01 | Phase 5 | Pending |
| HOOK-01 | Phase 7 | Pending |
| HOOK-02 | Phase 7 | Pending |
| OBS-04 | Phase 7 | Pending |
| OBS-05 | Phase 7 | Pending |
| JOB-11 | Phase 7 | Pending |
| FLAG-01 | Phase 7 | Pending |
| AUDIT-01 | Phase 10 | Pending |
| DATA-01 | Phase 10 | Pending |
| SVC-07 | Phase 11 | Pending |
| SVC-08 | Phase 11 | Pending |
| API-03 | Phase 12 | Pending |
| DEV-02 | Phase 3.3 | Complete |
| DEV-03 | Phase 3.1 | Complete |
| DEV-04 | Phase 3.1 | Complete |
| DEV-05 | Phase 3.1 | Complete |
| DEV-06 | Phase 3.1 | Complete |
| DEPLOY-03 | Phase 7 | Pending |
| DEPLOY-04 | Phase 7 | Pending |
| CLI-12 | Phase 2.1 | Complete |
| CLI-13 | Phase 2.1 | Complete |
| CLI-14 | Phase 2.1 | Complete |
| CLI-15 | Phase 2.1 | Complete |
| CLI-17 | Phase 2.1 | Complete |
| CLI-16 | Phase 3.3 | Complete |
| WEB-04 | Phase 5 | Pending |
| WEB-05 | Phase 5 | Pending |
| WEB-06 | Phase 5 | Pending |
| WEB-07 | Phase 5 | Pending |
| WEB-08 | Phase 5.1 | Pending |
| WEB-09 | Phase 5.1 | Pending |
| WEB-10 | Phase 5.1 | Pending |
| WEB-11 | Phase 5.1 | Pending |
| WEB-12 | Phase 5.1 | Pending |
| WEB-13 | Phase 5.1 | Pending |
| SEO-04 | Phase 5 | Pending |
| HUB-06 | Phase 9 | Pending |
| ADMIN-09 | Phase 10 | Pending |
| API-04 | Phase 12 | Pending |
| API-05 | Phase 12 | Pending |
| REL-01 | Phase 2.2 | Complete |
| REL-02 | Phase 2.2 | Complete |
| REL-03 | Phase 2.2 | Complete |
| REL-04 | Phase 2.2 | Complete |
| REL-05 | Phase 2.2 | Complete |
| REL-06 | Phase 2.2 | Complete |
| REL-07 | Phase 4 | Partly done |
| REL-08 | Phase 2.2 | Complete |
| REL-09 | Phase 7 | Pending |
| REL-10 | Phase 12 | Pending |
| CRYPTO-03 | Phase 3.2 | Complete |
| DB-07 | Phase 3.2 | Complete |
| DB-08 | Phase 3.2 | Complete |
| LOAD-01 | Phase 7.1 | Partly done |
| DX-06 | Phase 5 | Partly done |
| TEST-02 | Phase 5.1 | Pending |
| AUTH-09 | Phase 6 | Pending |
| DB-09 | Phase 7 | Pending |
| DOCS-03 | Phase 7 | Pending |
| LOAD-02 | Phase 7.1 | Pending |
| LOAD-03 | Phase 7.1 | Pending |
| LOAD-04 | Phase 7.1 | Pending |
| LOAD-05 | Phase 7.1 | Pending |
| EXT-01 | Phase 10 | Pending |
| LAUNCH-01 | Phase 13 | Pending |
| LAUNCH-02 | Phase 13 | Pending |
| LAUNCH-03 | Phase 13 | Pending |
| LAUNCH-04 | Phase 13 | Pending |
| LAUNCH-05 | Phase 13 | Pending |
| LAUNCH-06 | Phase 13 | Pending |
| LAUNCH-07 | Phase 13 | Pending |
| LAUNCH-08 | Phase 13 | Pending |
| LAUNCH-09 | Phase 13 | Pending |

**Coverage:**
- v1 requirements: 232 total
- Mapped to phases: 232
- Unmapped: 0 ✓

---

*Requirements defined: 2026-12-26*
*Last updated: 2027-01-01: added Phase 13 (LAUNCH-01..09) and corrected the total, which was 223 and not 224; 2026-12-31: added twelve-factor requirements (CONF-02..06, SCALE-01, OBS-06); the same day added Phases 3.2 and 7.1 (CRYPTO-03, DB-07..09, LOAD-01..05) and DX-06, TEST-02, AUTH-09, DOCS-03, EXT-01; moved DB-05 and CLI-10 to Phase 3.1; earlier, 2026-12-27: added DX-05 and DOCS-02 to Phase 2.2 (own services on the server, a demo that starts); earlier the same day added Phase 2.2 (releases and upgrades, REL); earlier the same day split Phase 5 into 5, 5.1 and 5.2, added Phase 2.1 (CLI output) and the view, interactivity and admin requirements; earlier the same day added Phase 3.1 (local development) and the missing batteries from `docs/research/cloud-patterns.md`; earlier the same day the ideology (DX), login providers and SSO, access rules, Redis, events and brokers, microservices; phases 6-9 became 7, 9, 10 and 12*
