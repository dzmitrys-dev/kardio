# Kardio specification

Status: **WIP (pre-alpha)**. This document describes the intended architecture and target surface.
The compilable v0 seed in `src/` implements the first slice with plain Blood 0.0.30 constructs; see
[`IMPLEMENTATION-NOTES.md`](IMPLEMENTATION-NOTES.md) for the gap list.

## 1. What Kardio is

Kardio is a full-stack web framework for [Blood](https://github.com/anomalyco/blood). It bundles HTTP
routing, validated models, migrations, background jobs, realtime channels and an Action Cable-style
hub, auth/account lifecycle and default-deny authorization, typed server-rendered HTML views with SEO
primitives, mail/notifications, storage/uploads, cache/rate limits, HTTP hardening, observability and
health checks, an automatic admin panel, an agent-friendly scaffold generator and a
single-binary build.

Fullstack is the default app mode (`kardio new <app>`): generated apps include typed views, assets,
forms/sessions/CSRF, auth/authz, mail/storage/cache capabilities, and SEO primitives. `kardio new
<app> --mode api` generates a JSON-only app that omits fullstack-only capabilities while sharing
routes, actions, models, jobs, effects, tests, and the CLI. An optional ActiveRecord-style query
layer (`[db] style = "active_record"`) builds over Blood's `pkg/sql` primitives for model-centric
queries without lazy loading, callbacks, or dynamic finders.

The order of work is in [`.planning/ROADMAP.md`](../.planning/ROADMAP.md).

Design inputs:

| Source | What Kardio takes | How it changes for Blood |
|---|---|---|
| Rails | Conventions, fixed layout, resource generators | `--dry-run --json`, generated `SKILLS.md`, no lazy loading or callbacks |
| Laravel | Expressive code, queues, validation, jobs | Validation rules live in `where` types; queues are declared in `needs` |
| Phoenix | Realtime channels, fault isolation | Structured concurrency; broadcasts through `needs`; channel state is model-checked |
| Loco | One binary with migrations and CLI built in | Borrowed `view` slices; tests through `provide` instead of outside services |

Without: a runtime DI container, hidden global state, runtime reflection, hand-written DTOs,
lifetime annotations in handler signatures, or replacing Caddy/nginx with unaudited TLS.

## 2. Architecture principles

### 2.0 Ideology

The author of an app, a person or an AI coding agent, writes as little code as possible. Each fact
is stated once and Kardio derives the rest at build time. Any behaviour can be inspected with a
command and replaced piece by piece. A convenience that costs speed is off until the author turns it
on.

1. **State each fact once.** A signature, a field, a table or a queue name is written in one place.
2. **Derive before generating, generate before scaffolding.** The best code is code the author never
   owns.
3. **Magic runs before the program does.** Conventions are resolved at build time; there is no
   runtime reflection.
4. **Effects stay visible.** Database, network, queue and clock access always appears in `needs`,
   failures in `fails`.
5. **Everything can be explained.** A command shows which convention applies, where it comes from
   and how to change it.
6. **Take over one piece at a time.** Default, then config, then one function or layer, then one
   ejected unit. Changing one thing never means owning the rest.
7. **Built for high load by default.** Bounded queues, timeouts and page limits, no hidden queries.
8. **One way to do it, and errors that repair.** `kardio check` offers a patch wherever it can.

When these conflict: security and correctness first, then visible effects, then less code for the
author. Performance is a gate: a convenience that breaks a performance budget becomes opt-in.

This is the goal for the whole framework, and most of it is planned. Reference tasks will measure how
much code an author writes. Background: [`docs/research/`](research/README.md); the rationale for
stating each fact once (DX-01) is in
[`docs/research/magic-and-performance.md`](research/magic-and-performance.md).

### 2.1 No hidden dependencies

Every handler, job and model declares external access in `needs { ... }` and domain failures in
`fails { ... }`. Signatures are the contract:

```blood
fn create_user(body: NewUser) -> Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { ValidationError, DbError, QueueError }
```

Reading the first two lines tells a human or an agent what the function touches and how it can fail.
Blood's compiler enforces the row: an undeclared call to a service is a `needs` error, and an
unhandled failure type is an `unhandled_failure`.

### 2.2 Conventions with a transparent exit

The skeleton, router and migration tooling work predictably out of the box. Every layer is still a
plain Blood service/layer and can be swapped with `provide { ... }` or an ordinary function:

- `kardio.Http` — default server layer over Blood's `pkg/http`; tests call handlers in memory.
- `kardio.Db` — default SQL layer over `pkg/sql` (`bsqlite`/`pg`); tests use `kardio.Db.Memory`.
- `kardio.Queue` — default background queue; tests use `kardio.Queue.Inline`.
- `kardio.Hub` — default realtime pub/sub hub; tests use `kardio.Hub.Memory`.
- `kardio.Crypto` — narrow adapter over Blood's `crypto.Crypto` (AWS-LC in the generated `main`,
  `crypto.Unaudited` in tests; `std.crypto` only for the documented retentions); deterministic test layer.
- `kardio.Auth`, `kardio.SessionStore`, `kardio.Authz` — account lifecycle, sessions/CSRF, default-deny
  policies/scoping; tests use `Auth.Memory`, `SessionStore.Memory`.
- `kardio.Mail`, `kardio.Storage`, `kardio.Cache`, `kardio.RateLimit` — mail/notifications, uploads,
  cache, rate limits; each has a deterministic memory layer for tests.
- `kardio.Telemetry`, `kardio.Health`, `kardio.Debug` — structured logs/spans, live/ready endpoints,
  opt-in development diagnostics; `kardio check --deploy`/`kardio doctor` handle production preflight.
- `std.sys.Clock`, `std.sys.Fs` — standard Blood services; tests use `Clock.Fixed`, `MemFs`.

`kardio.Db`, `kardio.Queue`, `kardio.Hub`, and every other battery reachable from worker-pool
handlers are `shareable service`s with thread-safe state so handlers can run in worker threads without
ambient locks or service locators (see §2.6).

No DI container, no inheritance, no service locator.

### 2.3 One canonical style

Each task has one canonical form in the project template. Agents must not have to choose between
several DSLs for the same job:

- routes live only in `app/routes.blood`;
- one handler per file in `app/actions/`, middleware in `app/middleware/`, channels in
  `app/channels/`;
- validation lives in refined `where` types in `app/models/`;
- effects are declared in `needs` / `fails`, never fetched from ambient state;
- generators always produce the same layout, and `kardio check` enforces it.

### 2.4 Cryptography and safe TLS boundary

Kardio trusts Blood's cryptography as its crypto backend: `kardio.Crypto` delegates Argon2id, HMAC
and AES-GCM to Blood's `crypto.Crypto` (AWS-LC in the generated `main`; `crypto.Unaudited` in tests,
with no C code linked by the library) and never implements custom cryptographic algorithms. HKDF is
rebuilt from HMAC alone; SHA-256/512 hex, ChaCha20-Poly1305 and `ct_eq` stay on `std.crypto`, as
documented in `docs/IMPLEMENTATION-NOTES.md`. Blood marks its cryptography bindings as unaudited, and
Kardio inherits that limit. TLS is the job of the web server in front of Kardio, not of Kardio itself:

- listens on local HTTP (`127.0.0.1`) or a Unix socket by default, intended to run behind Caddy,
  nginx, HAProxy or Cloudflare;
- supports direct TLS only for local development (`tls = "direct-dev"` in `kardio.toml`);
- prints a warning when a production profile requests direct TLS or a non-loopback plaintext bind
  without a proxy, makes `kardio check --deploy`/`kardio doctor` fail closed on insecure
  production security settings (placeholder secrets, cookie/CSP/rate-limit/TLS/proxy misconfiguration)
  with stable codes and patch hints, and refuses production `kardio build --release` unless the
  explicit `--allow-direct-tls` override is passed.

### 2.5 App modes

`kardio.toml` declares `mode = "fullstack" | "api"`. Fullstack is the default; `--mode api` generates
a JSON-only app. Both modes share the same route/action/model/job layout, effects, tests, and CLI.
Fullstack adds `app/views/`, `app/assets/`, forms/sessions/CSRF, and SEO primitives. `kardio check`
enforces the selected mode: it rejects fullstack-only views, assets, or SEO artifacts in an `api`
app with a contract diagnostic.

Both modes keep one canonical style per project; agents do not mix fullstack-only artifacts into API
apps or build a second route/model layout.

### 2.6 Runtime and concurrency model

Kardio's default server runtime is one process with sharded non-blocking `pkg/http` reactors and a
bounded worker pool. Applications get multi-core throughput, backpressure and structured cancellation
without async/await syntax, colored functions or thread-management boilerplate in handlers.

- **Startup.** The manifest-tracked generated entry `app/generated/server.blood` (the `package.blood`
  entry in generated mode) loads the selected profile from `kardio.toml`, provides host and
  application layers (`kardio.Http`, `kardio.Db`, `kardio.Queue`, `kardio.Hub`, ...), and starts
  `kardio.Http`. Its `main()` provides the pass-through `kardio.Startup.Default`, and each database
  branch provides `app.startup.Services` alongside the selected `kardio.Db` layer and
  `kardio.Health.Database`, so readiness probes the database. Users write no server bootstrap code:
  `app/routes.blood`, the handler modules and the user-owned `app/startup.blood` bundle are the
  whole HTTP surface. `[server] runtime = "generated" | "custom"` selects the generated entry
  (default) or an explicit custom runtime where the app owns the `package.blood` entry and
  `app/generated/server.blood` is not required; custom mode still uses the `kardio.Startup` layer
  contract (`pub layer Layers: kardio.Startup` with `contract_version()`/`configure()` in
  `app/startup.blood`). In generated mode `app/startup.blood` holds the user-owned
  `pub bundle Services` of shareable app service layers (starting with a zero-op `Placeholder`
  layer so the bundle is never empty on Blood 0.0.30); `app.startup.Services` is injected into the
  generated server and test `provide { ... }` lists, so the app author names layers once. It is
  never manifest-tracked. `[server]` also configures `workers` (`auto` = logical cores by
  default; raise it for blocking database drivers), `max_conns`, `max_in_flight`, and `drain_ms`.
- **Configuration and profiles.** `[app]` sets `base_url` (canonical/SEO URLs and the production
  Host/Origin allowlist source) and `profile`. `[server]` adds `runtime`, `allowed_hosts = []`,
  `allowed_origins = []` and `trusted_proxy_cidrs = []` (empty by default; production derives
  Host/Origin from `[app] base_url` plus explicit lists, CORS is deny-by-default, and
  `X-Forwarded-*` is trusted only from listed proxy CIDRs) plus the `[server.limits]` hardening
  table (see §5). `[security]` carries `cookie_secure`, `csp`, `csrf`, `crypto = "live" | "memory"`
  and base `secret_refs = []`; `crypto = "memory"` is a deterministic test-only layer rejected for
  production profiles. Secret references are only `"env:VAR"` or `"file:/path"` — literal secret
  values are rejected; dev may run with an empty list (ephemeral key + warning), while
  `[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]` is the required production
  reference and `KARDIO_SECRET_KEY` must hold a non-placeholder value (32+ bytes) before startup or
  `kardio check --deploy`. An effective profile is the base tables plus the selected
  `[profiles.<profile>]` tables with nested overrides (base + overrides, deepest key wins); runtime
  startup, `kardio check` and `--deploy` all read that one merged view. `[channels] mode =
  "basic" | "realtime"` gates companion `pkg/verify` model specs. An `adapter = "postgres"` for several processes is
  planned (Phase 9); until then `check` reports it as a setting without effect. `KARDIO_PROFILE` replaces
  `[app] profile` at start. Events go to stdout, start messages and errors to stderr.
- **Reactors.** `kardio.Http` binds the configured loopback TCP or Unix socket through `pkg/http`
  (`BoundServer`/`listen_shards`, SO_REUSEPORT) and runs one reactor per shard on `std.sys.Poll`
  (epoll on Linux, kqueue on macOS). Reactors accept connections, parse HTTP zero-copy into borrowed
  `view`s, dispatch the compiled route tree, stream bodies (Buffer/Spool/Pipe/Worker), write
  responses, and own SSE streams and connection timers. They never execute handler code.
- **Worker pool.** Handlers run on `std.tasks.PoolTasks` workers via
  `http.WorkerLane.FromPool(http.WorkerPool)` (`needs { std.tasks.Tasks }`). Handlers remain plain
  synchronous Blood functions with `needs`/`fails`; there is no async/await or handler-visible thread
  API. Requests above `max_conns` or `max_in_flight` are rejected with `503 Service Unavailable` and
  `Retry-After` through the offload gate instead of unbounded queueing.
- **Request scopes and cancellation.** Each request/connection runs in a structured
  `std.tasks.scope` owned by the runtime with a `CancelToken`. Client disconnect, timeout, overload
  or shutdown cancels the scope, its child tasks and cancellable in-flight `needs` calls
  (`std.sys.Net`/`Poll`-based I/O and effects propagate cancellation). Handlers that need parallel
  work declare `needs { std.tasks.Tasks }` and use `all { ... }`, `scope { ... }`, `race` or
  `with_timeout`; they cannot spawn implicit work outside the request scope.
- **Realtime route kinds.** SSE and WebSocket are first-class route kinds in `app/routes.blood`
  alongside HTTP routes. Typed SSE handlers/streams lower to `http.Exchange` `Outcome.Sse` with
  `http.SseHub` fan-out, heartbeats, message-size limits and bounded per-connection queues that
  disconnect slow consumers. WebSocket channels use the upgrade/`DetachedConn` handoff and run their
  connect/event/disconnect state machine in a connection scope; idle realtime connections are driven
  by the runtime's poll/connection lifecycle and do not occupy request workers waiting on sockets.
  `kardio.Hub` provides the same typed subscribe/unsubscribe/broadcast API over `Hub.Memory`
  (single process, deterministic tests) and `Hub.Postgres` (`LISTEN/NOTIFY` for multi-process
  deployments), and `kardio gen`/`kardio sync` keep a minimal browser client aligned with declared
  channels/streams.
- **Shareable effects.** Every service reachable from a handler on a worker thread must be a
  `shareable service` with thread-safe state (`std.sync.Shared`/`Mutex`/`Atomic`/`Channel`, pools).
  `kardio.Db`, `kardio.Queue`, and `kardio.Hub` — including their `Memory`/`Inline` test layers — are
  shareable by contract, and `kardio check` rejects worker-reachable effects that are not. In Blood
  0.0.30 `std.sys.Clock/Fs/Net/Random` are shareable, while `std.sys.Env` and `sql.Db` are not:
  Kardio reads environment configuration at startup into layer state and owns shareable pool wrappers
  for SQL drivers instead of exposing `sql.Db` in handler `needs`.
- **Graceful lifecycle.** `http.BoundServer`/`ServerHandle` and signal handling stop accepting on
  SIGTERM/SIGINT, drain in-flight requests for up to `drain_ms`, cancel remaining scopes at the
  deadline, and then close database, queue and hub layers in order.
- **Testing.** `kardio.Http.Memory` runs the same compiled routes and handler functions in memory
  through `pkg/http`'s test server (`http.call_exchange`/`TestServer`) with no sockets, worker pool
  or Docker; `std.tasks.Tasks.Deterministic` supplies deterministic scheduling and virtual time for
  concurrency tests.
- **Process mode (planned extension).** The runtime contract allows a future `[server] processes` /
  `--processes` mode that runs several single-process shards behind SO_REUSEPORT for fault isolation
  and rolling restarts, using `kardio.Hub.Postgres` for cross-process broadcast. Routes, handlers,
  effects, tests and the generated app API stay unchanged.

## 3. Project layout (generated app)

Flat and fixed, so an agent finds any entry point in a single tree read:

```text
kardio.toml            app config: [app] base_url/profile, [server] runtime/limits, [security]
                       secret_refs/crypto, [channels] mode/adapter, [admin], [capabilities],
                       [profiles.<profile>] overrides
SKILLS.md              compact project guide for coding agents, generated by `kardio sync`
app/
  routes.blood         single route table: routes, channels, streams, groups and middleware
  actions/             handlers, one scenario per file; parameter/result/needs/fails live here
  channels/            WebSocket channel modules (State, ClientEvent/ServerEvent, lifecycle)
  middleware/          named middleware modules used by `middleware "<name>"` blocks
  startup.blood        user-owned `pub bundle Services` of shareable app layers (never manifest-tracked)
  generated/           generated server.blood, routes.blood and http_helpers.blood
  models/              data structures, refinement rules, SQL mapping via @derive
  jobs/                background tasks and schedules
  views/               fullstack only: typed HTML views
  assets/              fullstack only: static assets and app/assets/kardio-client.js (Phase 9)
migrations/            ordered SQL migrations
tests/                 fast integration and property tests with substituted effects
tests/channels/        realtime mode: <name>_model_tests.blood pkg/verify companion specs
```

`kardio new` defaults to fullstack mode and creates this tree, a `SKILLS.md`, an initial migration
and a smoke test; `kardio new --mode api` omits `app/views/` and `app/assets/`. `kardio check`
verifies that no handler lives outside `app/actions/`, all routes point to declared actions, the
layout matches the selected mode, and `migrations/` matches `@derive(kardio.Table)` models.

`SKILLS.md` complements Blood's built-in skill (`skills/blood/SKILL.md`): it lists this app's routes,
models, services and generator conventions. `kardio sync` regenerates the marked sections.

## 4. Programming model

### 4.1 Validation through refinement types

Validation lives in the type, not in scattered runtime checks:

```blood
// `has_at` is a small pure helper: Blood does not accept `contains` inside `where`.
type Email = str where has_at(self) && self.len() >= 5

struct CreateUser {
    email: Email,
    name: Option<str>,
}
```

A broken refinement traps when constructed directly. Untrusted input goes through a validating
boundary that the decoder or generated handler invokes, returning `kardio.ValidationError` instead of
trapping:

```blood
fn parse_email(move raw: str) -> Email fails { ValidationError } {
    if has_at(raw) && raw.len() >= 5 {
        Email(raw)
    } else {
        fail ValidationError { field: "email", message: "must contain @ and be at least 5 bytes" }
    }
}
```

`kardio check --json` reports validation failures with the exact field and a patch hint. Validation
returns multiple field errors with stable codes (`field`, `code`, `message`) instead of only the
first failure; database constraint violations (unique, FK, not-null, check) map to the same typed
`ValidationError` shape at the persistence boundary, and failed validation never triggers side
effects.

### 4.2 Models and `@derive`

Models combine `std.Json` serialization and SQL mapping:

```blood
@derive(std.Json, kardio.Table(name: "users"))
struct User {
    id: u64,
    email: Email,
    @std.Json(omit_empty: true)
    name: Option<str>,
}
```

Target derives:

- `std.Json` — encode/decode already exists in Blood;
- `kardio.Table(name: "...")` — read by `kardio gen` and `kardio check`, which write the plain struct to
  `app/generated/models.blood` and its typed operations to `app/generated/db.blood`. The operations run through
  `kardio.DbModel`, and `kardio.DbField` turns each field into a database value. Migrations run through `sql.migrate`.
  Field types of a model are `str`, `u64`, `i64`, `f64`, `bool`, `kardio.Email`, `kardio.Uuid`, `kardio.Decimal`,
  `kardio.Timestamp`, `kardio.JsonValue`, an enum, and `Vec<T>` and `Option<T>` of them.

Model metadata covers relations/foreign keys, indexes/unique constraints, defaults, timestamps,
enums, JSON, arrays, and composite keys, shared by `kardio check`, `kardio db`, admin auto-discovery,
and generated typed operations. Migration tooling adds a typed SQL migration DSL/generator, checksums
and `kardio db validate`, `kardio db diff`, squash/baseline support, and destructive-migration
warnings. `kardio.Db.transaction` works in both data-access styles with enqueue-after-commit
defaults; a transactional outbox primitive makes DB writes and Queue/Mail/Hub side effects atomic
with at-least-once delivery and dedupe keys. Pagination uses typed `Page<T>` / `PageParams`
(limit/offset and cursor modes, mandatory max limit, deterministic ordering, JSON envelope and typed
view component) in both styles.

### 4.3 Handlers and request types

The handler for `post "/users" => create_user` (§4.4) lives once, in
`app/actions/create_user.blood`:

```blood
fn create_user(body: kardio.Json<User>) -> kardio.Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { kardio.ValidationError, kardio.DbError, kardio.QueueError }
{
    let user = kardio.Db.insert(body.value)?
    kardio.Queue.push(SendWelcome { user_id: user.id })?
    kardio.Created(user)
}
```

- `kardio.Json<T>` — typed request body; decode failures go through the validation boundary.
- `kardio.Created<T>` — HTTP 201 response wrapper.
- `kardio.Db.insert(value)` — generated from `@derive(kardio.Table)`; per-model typed methods are
  generated so there is no dynamic SQL in handlers.
- `fails` rows are the contract for error mapping: each declared error type maps deterministically
  to an HTTP status and RFC 9457 `problem+json` code (`kardio.ValidationError` → 422,
  `kardio.NotFound` → 404, `kardio.Unauthorized` → 401, `kardio.Forbidden` → 403, `kardio.Conflict`
  → 409, `kardio.RateLimited` → 429, unknown internal → 500). `kardio.DbError` answers by its kind: a missing row
  404, a refused value 409, a database that is away or busy 503, anything else 500. `kardio check` rejects a `fails` type
  without a deterministic mapping; custom mappings are declared once in group-level mapping blocks
  in `app/routes.blood`, never on route entries.
- Middleware is declared in `app/routes.blood` around route groups, not ad hoc inside handlers.
- 500 handling: a handler 500 (declared `fails` mapped to a 5xx status, `kardio.DbError` whose kind is
  internal/unknown, or an unexpected middleware failure) always emits a structured, sanitized telemetry
  event with kind `error`, name `handler_error`, level `error`, stable code `kardio::http::handler_error`,
  the sanitized error type and the handler's `file:line` location, plus the request id when available.
  The HTTP response uses the effective `ProblemProfile`: development exposes sanitized `error_type` and
  `location` (`file:line`) alongside the message; test and production expose only the stable
  `code: "internal_error"` and request id, with no detail, error type, location or hint. `ProblemBody.code`
  stays `internal_error` in all profiles; the namespaced code lives on the log/telemetry event only.
  The generated server selects the telemetry sink by effective profile (dev Pretty, test Memory, prod JSON).

### 4.4 Routes and channels

`app/routes.blood` is the only route table. Every entry names only its method/kind, path and
handler; parameters, result, `needs` and `fails` are written once, in the handler function or
channel module. The locked DX-01 grammar (D-34) is:

```text
group "/api" {
    middleware "auth" {
        get "/users/:id" => get_user
        post "/users" => create_user
    }
}

channel "/rooms/:room_id" => room
stream "/orders/:id/events" => order_events
```

- HTTP verbs are lowercase `get`, `post`, `put`, `patch`, `delete`, `head` and `options`; the
  realtime kinds are `channel` and `stream`. `group "/prefix" { ... }` and nested
  `middleware "<name>" { ... }` blocks accumulate path prefixes and middleware in declaration order
  (middleware runs outer→inner, never sorted alphabetically). Middleware modules live in
  `app/middleware/<name>.blood` as `pub fn run(req: kardio.Request, next: kardio.Request ->
  kardio.HttpOutcome) -> kardio.HttpOutcome`; `next(req)` runs the rest of the route. Middleware and
  handler each declare only their own `needs` and `fails`. Middleware blocks also wrap channel handshakes and stream opens at HTTP time.
- HTTP and stream handlers resolve to `app/actions/<handler>.blood`, holding the single handler
  function named `<handler>`; a stream handler returns `kardio.Sse<Event>`. Channel names resolve to
  `app/channels/<handler>.blood` with the typed state/lifecycle module (`State`, `ClientEvent`/
  `ServerEvent`, `connect`/`handle_event`/`disconnect`). `kardio check`, `routes`, `map` and code
  generation read parameters, result, `needs` and `fails` from that one source; `kardio gen` writes
  only route entries and never a second signature.
- Legacy inline declarations (`@kardio.<verb>("...") fn ...`, `@kardio.channel(...) fn ...`,
  `@kardio.stream(...) fn ...` in `app/routes.blood`) are a `kardio check` error (exit 1) with
  stable code `kardio::route::legacy_signature` and a verified unified-diff patch converting them to
  the single-declaration form.
- `kardio check` rejects duplicate routes, unreferenced actions, handlers without a route, resolved
  handlers missing a contract, and WebSocket channels whose state machine has no companion
  `pkg/verify` spec (`tests/channels/<name>_model_tests.blood`) when `[channels] mode = "realtime"`.
  `kardio.Http` reserves built-in `/health/live` and `/health/ready` routes; `kardio routes --json`
  lists them with `builtin: true`, and user declarations of those paths are rejected.
- SSE streams are a first-class typed route kind (`stream "/path" => handler`, handler returns
  `kardio.Sse<Event>`); SSE is managed by the reactor (`Outcome.Sse` + `SseHub`) with bounded
  per-connection queues, heartbeats, message-size limits, and slow-consumer disconnects.

Route and group limits follow the same single-declaration rule: entries still carry only
method/kind, path and handler, while optional `limits { ... }` blocks inside groups and targeted
`limits <verb> "<path>" { ... }` blocks override the `[server.limits]` defaults for a route:

```text
limits {
    max_body = 1048576
    max_chunked_wire = 16384
    body_buffer_bytes = 65536
    body_spool_bytes = 1048576
    body_plan = "buffer" // "buffer" | "spool" | "pipe" | "worker"
    read_progress_ms = 30000
    write_ms = 30000
}

group "/uploads" {
    limits { body_plan = "spool"; max_body = 16777216 }
    post "/uploads" => create_upload
}

limits post "/uploads" { body_plan = "worker"; max_body = 33554432 }
```

Nested groups accumulate `limits` outer→inner, and a targeted `limits <verb> "<path>"` block wins
for its route. For every numeric cap, `0` means explicitly disabled/unbounded, translated to
each layer's unbounded representation at the mapping layer (never a hidden default); `0`
timeouts are rejected by name at config load and a spool plan always requires a positive cap.
Templates use positive safe defaults and `kardio check --deploy` rejects production
zero/disabled security caps.

Every app gets HTTP hardening defaults from `[server.limits]`: max header/request-line sizes, body
caps with Buffer/Spool/Pipe/Worker plans and cleanup, idle/read-progress/write timeouts,
compression/inflate-ratio limits, HTTP/2 stream caps, WebSocket frame/message limits, SSE queue and
heartbeat limits, security headers with nonce CSP, CORS/trusted proxy/Host/Origin allowlists, and
deterministic `fails` → HTTP status + RFC 9457/problem+json mapping (HTML error pages in fullstack
mode; JSON/HTML/Markdown content negotiation for typed structures; no stack traces in production).
Sessions, flash, and CSRF are explicit request primitives with rotation/revocation, secure cookie
flags, and token + `Origin`/`Sec-Fetch-Site` checks.

### 4.5 Background jobs

`app/jobs/` holds jobs and schedules:

```blood
@kardio.job(queue: "default", retries: 3)
fn send_welcome(task: SendWelcome)
    needs { kardio.Db, kardio.Mail, std.sys.Clock }
    fails { kardio.DbError, kardio.MailError }
{
    // ...
}
```

Schedules are declared in `app/jobs/schedules.blood` with cron syntax; `kardio check` verifies that a
job's queue name is declared in `kardio.toml`.

The production queue is durable and DB-backed, with `kardio worker`, `kardio schedule`, and `kardio
jobs` CLI operations: failed-job table, retries/backoff/timeout/heartbeat, concurrency caps,
pause/resume/cancel/requeue/purge, unique jobs/idempotency keys, routing by queue/class, DB leader
lock for cron, and drain-compatible continuations/checkpoints. Enqueue-after-commit is the default;
transactional outbox + idempotent consumer primitives cover atomic DB-write + side-effect delivery
with documented at-least-once semantics. Deterministic inline/manual test harnesses (`Queue.Inline`,
`ForegroundBlocking`-style mode) and job ops metrics/alerts/admin replay are part of the contract.

PostgreSQL and SQLite are the built-in backends. Redis/Valkey is an optional package that passes the
same tests, and changing the backend changes no app file. Events ("this happened") are a separate
typed API, `kardio.Events`, over the app database, RabbitMQ or Kafka.

### 4.6 Data access styles

`[db] style = "mapper" | "active_record"` selects one canonical data-access style per app:

- `mapper` (default) exposes generated per-model typed operations (`insert`, `get`, `update`,
  `query`) with no dynamic SQL in handlers.
- `active_record` (opt-in) generates a model-centric typed API over `pkg/sql`: `find`, `where`,
  `order`, `limit`/`offset`, `insert`, `save`, `update`, `delete`, typed comparisons, explicit
  preloads/joins, and transactions. There is no lazy loading, implicit callbacks/observers, or
  dynamic finder syntax; all DB access stays in `needs { kardio.Db }` and failures in `fails`.

`kardio check` rejects mixing mapper and active-record styles in one app. Migrations remain shared in
both styles: `kardio db` and `sql.migrate`/`sql.Migration` operate from `kardio.Table` metadata.

`[db] pool_size` (default `10`) and `acquire_wait_ms` (default `5000`) tune the connection pool for
both drivers, with `KARDIO_DB_POOL_SIZE` / `KARDIO_DB_ACQUIRE_WAIT_MS` winning over the file; `0` for
either is rejected in `prod`. Pool exhaustion fails typed (`pool_timeout`, `503` with `Retry-After`).
`[db] direct_url` (env `KARDIO_DB_DIRECT_URL`) is used by `kardio db` only, for all seven actions;
runtime layers keep `url`, and an unavailable `direct_url` exits `1` naming it, without fallback.
Concurrent `migrate` runs hold an advisory lock (PostgreSQL) or file lock (SQLite) for the whole run
and re-check applied state after acquiring it.
`kardio.Db.Memory` implements a documented deterministic subset of both styles for tests; tests
needing full SQL semantics may use `sql.sqlite.Memory`, and a shared conformance suite runs the
documented subset across SQLite, PostgreSQL, and memory.

Typed query composition is planned to reuse the separate Blood package `linq` v0.4.1 (LINQ-style
method-chain DSL and typed `pkg/sql` builder; released 2026-12-27 for Blood 0.0.24 with a frozen
v0.3.0 API baseline and 592 public names, pin candidate, not yet a Kardio dependency) as the single
query DSL, rather than inventing a Kardio-specific query language. `kardio.Table` models lower to `sql.Table`/`sql.Row`
so `linq` can use model columns and rows; generated model wrappers delegate filters, ordering,
joins, and aggregates to `linq`; explicit preloads/joins remain Kardio-generated. `linq` runner
functions declare `needs { sql.Db }` while Kardio handlers declare `needs { kardio.Db }`, so a
`kardio.Db`/`sql.Db` bridge (or generated wrappers hiding `linq`) must be resolved before Phase 4.
`linq`'s eager/lazy in-memory operators may serve domain collections but are not a replacement for
`kardio.Db.Memory` relational parity, and `linq` is pinned with conformance tests. In v0.4.1 the
typed SQL surface includes `join`/`left_join`, `select_joined`, `into<T,R>`, `load_by`/`load_by_opt`,
`keyset()`, `versioned()`, `exec_chunked`, fail-closed `where_required` on `SelectQ`, `KeysetQ`,
`UpdateQ` and `DeleteQ`, and an explicit raw-SQL escape hatch (`sql.frag`, `sql.unsafe_raw`, trusted
`sql.Query` positions). None of the Kardio-side integration (pin, effect bridge, model lowering,
`Db.Memory` parity) is implemented yet.

### 4.7 Fullstack views, assets, forms, and SEO

In fullstack mode, HTML routes return `kardio.Html` server-rendered responses built by typed Blood
view functions in `app/views/` over `pkg/html` safe builders. There is no separate template DSL:
layouts compose typed views, escaping is handled by the safe buffer, and view errors are reported
by `kardio check` with file/line diagnostics.

Static assets in `app/assets/` are content-fingerprinted and served with ETag/Last-Modified/immutable
cache headers; `kardio build --release` embeds them. Forms use explicit CSRF tokens, signed session
cookies, flash messages, and validation-error re-rendering through declared effects.

HTML routes declare typed page metadata: title, description, canonical URL, Open Graph/Twitter,
JSON-LD, `lang`, and robots directives. Response helpers emit deterministic `<head>` tags.
`sitemap.xml` and `robots.txt` are generated from declared indexable routes; 301/308 redirects and
404/410 responses are first-class; `kardio check` validates missing/invalid/duplicate metadata and
canonical/sitemap consistency. API-mode apps reject these artifacts.

### 4.8 Realtime hub

Phase 2 ships WebSocket channel lifecycles, per-connection state, structured cancellation and SSE
`stream` routes, plus only the minimal in-process `kardio.Hub` core: typed topic
subscribe/unsubscribe/broadcast over `Hub.Memory` with bounded per-subscription queues for
single-process fan-out and deterministic tests. Topic keys are generated and typed from `channel`
and `stream` declarations (path + params) and exported for handlers/jobs; `kardio check` validates
broadcast/subscription keys against declared routes. Channel handlers, actions and jobs broadcast
only through an explicit `needs { kardio.Hub }` row with errors in `fails`; there is no ambient
server handle or global singleton.

Phase 9 completes the Action Cable-style hub on the same surface: `kardio.Hub.Postgres` uses
PostgreSQL `LISTEN/NOTIFY` for multi-process production broadcast (selected through
`[channels] adapter = "postgres"`; `adapter = "memory"` for tests/single process), both expose the
same typed API and no Redis is required in v1. Phase 9 adds presence, authorization hooks on
subscribe/broadcast, slow-consumer backpressure/message-size limits, cancellation on disconnect,
the generated browser ES-module client at `app/assets/kardio-client.js` aligned with declared
channels/streams (reconnect, heartbeat, typed payloads; refreshed by `kardio gen`/`kardio sync`),
and readiness/reliability limits. `pkg/verify` model specs cover channel/hub state machines
(`tests/channels/<name>_model_tests.blood` for realtime channels).

PostgreSQL `NOTIFY` is at-most-once with an ~8 KB payload limit, so critical realtime events use
outbox-backed delivery and catch-up cursors (`Last-Event-ID`/`last_seen_id`); the hub enforces
per-transport/topic/fan-out/message limits, sanitizes presence keys, serializes before broadcast, and
tests reconnect/heartbeat behavior. Typed `Notification` supports `db`, `hub`, and `mail` channels
delivered via queue with read/unread state and action links; other transports remain optional
packages.

### 4.9 Auth, authorization, and security

Kardio trusts Blood's cryptography: `kardio.Crypto` is a narrow shareable adapter over Blood's
`crypto.Crypto` (Argon2id, HMAC, AES-GCM delegated; HKDF rebuilt from HMAC; ChaCha20-Poly1305,
SHA-256/512 hex and `ct_eq` retained on `std.crypto`, as documented in
`docs/IMPLEMENTATION-NOTES.md`), never implements custom algorithms, loads secrets/config once at
startup into layer state (no `std.sys.Env` in handlers), supports key rotation with previous keys,
log redaction, and an explicit encrypted-field wrapper with opt-in deterministic mode and documented
rotation. Passwords use Argon2id with
rehash-on-login; one-time/API tokens are hashed with expiry; comparisons are timing-safe; passphrases
allow Unicode/long input, avoid composition rules and forced rotation, and support an optional
breached-password check.

`kardio.toml` `[security]` selects `crypto = "live"` (default) or `"memory"` (deterministic test
layer only; rejected for production profiles). Secrets are referenced, never stored: `secret_refs`
entries are either `"env:VAR"` or `"file:/path"` and literal secret values in config are rejected.
The base template leaves `secret_refs = []` for dev (ephemeral key + warning);
`[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]` is the required production
reference, with `KARDIO_SECRET_KEY` set in the environment to a non-placeholder value (32+ bytes)
before startup. Missing or placeholder prod secrets fail `kardio check --deploy`/startup closed with
`kardio::security::secret_missing` and a verified patch.

`kardio.Auth` + `kardio.SessionStore` (cookie/server) provide registration, login/logout,
email verification, password reset/change, and session listing/revocation: sessions rotate on
login/privilege change, sign-out-everywhere works, cookie flags are `HttpOnly`/`Secure`/`SameSite`,
and responses avoid account enumeration. `kardio gen auth` turns on routes
and pages served by the library, so security fixes arrive with an upgrade. The app owns its user
model, policy, migration and test; `--eject <screen>` moves one screen into the app.
Magic-link-only/password and sudo mode are options. Optional auth extensions:
TOTP + recovery codes; passkeys/WebAuthn implemented over `kardio.Crypto` with challenge/origin/RP
ID/UP/UV checks, recent-auth for adding keys, and recovery; hashed API tokens with abilities/expiry;
OAuth/OIDC authorization-code + PKCE client flows. Auth test layers (`Auth.Memory`,
`SessionStore.Memory`, `Mail.Memory`, `Clock.Fixed`) cover the full lifecycle.

Google, GitHub and any other OIDC provider are configured in `kardio.toml`. Company SSO uses the same
OIDC path; SAML goes through an external broker such as Keycloak and is not part of Kardio. An
account is never linked by email alone. Login and access rules are optional, recommended modules.

Authorization is pure typed policy functions plus `kardio.Authz.require` with explicit actor/session
values (no ambient current-user), default-deny, and typed errors in `fails`; the same policies apply
to actions, jobs, channels, hub subscribe/broadcast, and admin. A rule is one Blood
function: it checks a loaded record and is also turned into the SQL filter for lists, and generated
tests prove both agree. Typed scoping (`Scope<Authenticated<User>>`,
tenant/ownership parameters) is checked by `kardio check`, which rejects unscoped mapper/AR queries
against tenant-owned models and reports missing policy guards on mutations/admin/hub routes. Example
contract:

```blood
fn login(body: LoginInput) -> kardio.Created<SessionView>
    needs { kardio.Auth, kardio.SessionStore, kardio.RateLimit, kardio.Crypto, std.sys.Clock }
    fails { kardio.ValidationError, kardio.AuthError, kardio.RateLimited }
```

`kardio check --deploy` / `kardio doctor --profile prod` fail closed on insecure production defaults
(placeholder/missing secrets, insecure cookie/TLS/proxy settings, missing CSP/rate limits on auth,
weak crypto config) with stable codes and patch hints. Security baseline middleware provides CSP
nonces/headers, CORS allowlists, trusted-proxy/client-IP and Host/Origin validation, CSRF/Origin
checks, and secure cookie/session defaults; deviations require explicit config.

### 4.10 Mail, notifications, storage, cache, and rate limiting

`kardio.Mail` is a shareable service with typed `MailMessage`/`kardio.MailError` and layers `Mail.Memory`,
`Mail.Log`, SMTP, and HTTP-API; mail renders through typed Blood views over `pkg/html` (HTML+text),
validates recipients/subjects/headers, redacts secrets, provides a dev mailbox/preview and test
assertions, and can be queued with retries/backoff/idempotency keys and outbox integration.
Notifications are typed `Notification` values delivered to `db`/`hub`/`mail` channels via queue.

`kardio.Storage` provides `Storage.Memory`, rooted traversal-safe `Local` (with symlink policy), and
S3-compatible adapters: blob metadata, opaque keys, MIME/magic-byte/size validation, quota config,
signed GET/PUT URLs with expiry/method constraints, streaming uploads through body plans with
cancellation/cleanup, safe download headers, and image/media variants via queue jobs with contract
tests against MinIO/S3-compatible stores.

`kardio.Cache` provides `Cache.Memory`, `InMem`, and `Db` layers with TTL/tags, deterministic memory
tests, opt-in bypass/Null mode, expiry `touch`, HTTP conditional GET helpers
(`ETag`/`Last-Modified`/304), and opt-in response/fragment caching with tag invalidation that respects
auth/session/vary cookies and never caches private responses by default. `kardio.RateLimit` is a
shareable service over Cache/DB with fixed/sliding/token-bucket policies keyed by IP/user/token/route,
`429 + Retry-After + X-RateLimit-*`, and declarative defaults on auth/login/reset/verify, uploads,
and API routes; tests use fixed clock and cache layers.

### 4.11 Observability, health, and operations

`kardio.Telemetry` provides structured logs/events with request/trace IDs, redaction of
secrets/cookies, typed spans/counters, JSON/pretty sinks, optional OTLP export with trace
propagation across HTTP requests, jobs, mail, and hub events, and semantic metric names without a
mandatory OTel dependency. `kardio.Debug` is an opt-in development ring buffer/admin panel (requests,
exceptions, job/mail failures, hub metrics, slow queries) that stays off by default in production.
`kardio.Http` auto-registers built-in `/health/live` (no dependencies, 200 while serving) and
`/health/ready` (200/503, `no-store`, protected detail opt-in; readiness flips to 503 while
draining or when the configured database probe fails or times out); `kardio routes --json` lists both with `builtin: true`, and duplicate user declarations
are rejected by `kardio check`. `kardio doctor [--environment|--profile]`
validates config/profile merge, DB/migrations, storage/mail/queue/hub connectivity, asset manifest,
and deploy preflight with stable JSON diagnostics.

`kardio db seed [--seed N] [--reset]` fills the tables of the app's own models with generated, repeatable rows;
a factory in `app/seeds.blood` overrides the rows of one model. `kardio console`/`run`/`eval` call the models and
services of the app on its real layers, with read-only and JSON modes. A test fills its database with the same
rows through `app.generated.seed.seed_all`. `kardio ci` runs the local pipeline (`check`, `test --changed`, lint, drift, security
audit, seed-smoke); deploy artifacts include a non-root multi-stage Dockerfile, systemd/Caddy/nginx
examples, a separate migrate command (no auto-migrate on boot), asset manifest/SRI, reproducible
builds, and a zero-downtime/rollback recipe for the future process mode.

### 4.12 Admin panel

Fullstack apps can enable the automatic admin panel over `kardio.Table` models, migrations, and
database schema (tables, columns, primary/foreign keys, enums, nullability, refinements,
relationships). Resources are configurable (labels, columns, ordering, filters/scopes,
field/cell renderers, read-only/masking) and extensible with dashboards/widgets, custom pages/views,
and row/member/bulk actions (including two-step danger actions), server-rendered with the
same Blood components as app pages and no Node.js build step. Admin is fullstack-only; API-mode apps reject admin
artifacts with a `kardio check` diagnostic.

Phase 3 exposes only the shared admin metadata (AdminResource derivation from ModelDecl, surfaced via `kardio map --json`); full admin panel rendering, actions, dashboards, widgets, and audit UI are planned for Phase 10, with the template comment `auto-discovery from kardio.Table/migrations/schema` in `templates/kardio.toml` as the placeholder.

Admin works under a strict CSP (no `unsafe-eval`) and uses no Alpine.js. It has lists with stable
IDs, touched-field validation UX, loading/disabled submits, and never re-renders passwords. Security
is default-deny: authentication/authorization hooks, CSRF on every mutation, schema-allowlisted
identifiers with bound values, masked/read-only fields rejecting writes, and attributed before/after
audit entries recorded in the same transaction as the mutation. Ops cards surface jobs/mail/metrics
from `kardio.Debug`/ops APIs; `kardio.toml` `[admin]` and `app/admin/` configure resources,
`kardio map`/`kardio sync` include admin metadata, and `kardio build --release` embeds admin assets.

## 5. Performance and memory

- **Zero-copy parsing.** Headers, path params and body slices arrive as `view str` / `view [u8]`.
  Handlers that need ownership call `.to_owned()` explicitly. Views never keep buffers alive.
- **Compile-time route tree.** `kardio check` lowers the route table into plain dispatch tables;
  no runtime route parser is shipped. Template and SQL descriptors are checked at build time.
- **SQL and templates.** Model SQL is generated from `@derive(kardio.Table)` over `pkg/sql`; HTML
  templates are statically verified where enabled.
- **Multi-core runtime.** The default server runs sharded non-blocking reactors plus a bounded
  worker pool (§2.6), scales across cores with SO_REUSEPORT, and applies backpressure with 503 +
  `Retry-After` instead of unbounded queues.
- **Structured concurrency.** Parallel calls use Blood `scope` / task primitives inside a request
  scope; dropping the connection cancels the scope and its children. Handler parallelism is explicit
  via `needs { std.tasks.Tasks }`.
- **Dev loop.** `kardio dev` runs `blood check` on each save (fast) and only runs build + restart when
  the check succeeds, avoiding slow links on red code.
- **Hardening limits.** `[server.limits]` supplies safe framework defaults (header/request-line
  caps, body caps and body-plan thresholds, timeouts, compression ratio, HTTP/2/WebSocket/SSE
  queue and frame caps) overridable per `[profiles.<profile>]` and per route/group `limits` blocks.
  `spool_root` (default `var/spool`, env `KARDIO_SERVER_LIMITS_SPOOL_ROOT`) sets the spool folder;
  spool files carry the process PID, and startup removes files whose PID is dead.
  For every numeric cap `0` means explicitly disabled/unbounded (translated at the mapping
  layer, never a hidden default; zero timeouts are rejected by name and spool always needs a
  positive cap); templates use positive safe defaults and `kardio check --deploy` rejects prod
  zero/disabled security caps.
- **Assets.** Static delivery reads the versioned asset manifest `schemas/assets.schema.json` at
  `.kardio/assets.json` (logical path → fingerprinted URL, content hash, size, MIME, SRI, optional
  precompressed `br`/`gzip`/`zstd` variants). Phase 2 loads an embedded/provided manifest once and
  never scans directories per request; the Phase 5 asset pipeline writes it.
- **WASM.** Handlers whose `needs` contain only pure capabilities build with
  `kardio build --release --target wasm32` (artifact `wasm32-unknown-unknown`) into a compact `.wasm`
  module for edge/browser workers.

## 6. Coding-agent contract

### 6.1 Machine-readable CLI

Every command supports `--json` and returns a stable schema versioned in [`../schemas/`](../schemas).
Each diagnostic carries:

- stable `code` (for example `kardio::needs::undeclared`);
- `severity`, `file`, `line`, `column`, `symbol`;
- violated contract (`expected`, `found`, `missing`, `unexpected`);
- `hint` and an optional unified `patch`.

`kardio gen` / `kardio new` also accept `--dry-run --json` to print exact file diffs without writing.

### 6.2 Deterministic tests

The standard test prelude aliases:

```blood
provide {
    kardio.Db.Memory,
    kardio.Queue.Inline,
    kardio.Hub.Memory,
    kardio.Auth.Memory,
    kardio.SessionStore.Memory,
    kardio.Mail.Memory,
    kardio.Storage.Memory,
    kardio.Cache.Memory,
    std.sys.Clock.Fixed,
    std.sys.MemFs,
}
```

Routes are exercised in memory through `kardio.Http.Memory` with no Docker, ports or
network. Time is fixed, files stay in memory, queues run inline, hub broadcasts stay in-process,
auth/sessions/mail/storage/cache use deterministic memory layers, and `std.tasks.Tasks.Deterministic`
supplies deterministic scheduling/virtual time for concurrency tests. `kardio.Db.Memory` covers the
documented deterministic data-access subset; tests needing full SQL semantics may use
`sql.sqlite.Memory`.

### 6.3 Selective runs and shrinking

- `kardio test --changed` maps changed files to affected routes/models/tests and runs only those.
- `kardio gen ...` scaffolds a `pkg/verify` property test for business rules; failures shrink to a
  minimal counterexample and print a replay token.

### 6.4 Introspection

`kardio map --json` outputs the full graph:

```text
route -> input type -> needs -> fails -> database tables -> background jobs
```

The schema is [`schemas/map.schema.json`](../schemas/map.schema.json). Agents should call it instead
of grepping the project.

### 6.5 Generator safety

`kardio gen <kind> <Name> --dry-run --json` returns the planned file list with unified diffs and
`action` (`create`, `update`, `skip`), plus the follow-up commands. Nothing is written during a dry
run. A non-dry run writes atomically and refuses to overwrite user-edited generated files unless
`--force` is passed.

### 6.6 Agent and API surfaces

Compile-time OpenAPI 3.1 is emitted from `app/routes.blood`/typed contracts (`kardio openapi`) with
problem+json schemas and versioned snapshots; `kardio gen client ts` generates a typed TypeScript
client aligned with declared routes/channels/streams and OpenAPI. `kardio query --read-only --json`
exposes `schema`/`models`/`explain` with pagination, and `kardio mcp` is a read-only MCP server over
`map`/`check`/`routes`/`db status`/`query`/`explain`/traces. Generated `AGENTS.md`/`CLAUDE.md` stubs
point to `SKILLS.md`, and `llms.txt` describes the project/framework surface for agents. Content
negotiation serves JSON/HTML/Markdown for typed structures with stable error codes.

## 7. CLI summary

Detailed command contract: [`CLI.md`](CLI.md).

| Command | Description |
|---|---|
| `kardio new <app> [--mode fullstack\|api]` | Scaffold app (fullstack default), `SKILLS.md`, initial migration, smoke test. |
| `kardio sync` | Refresh generated sections of `SKILLS.md` (and `app/assets/kardio-client.js` when channels are declared, Phase 9). |
| `kardio check [--deploy]` | Incremental types, routes, SQL, schema, `needs`/`fails`, security/scope checks; `--deploy` fails closed on insecure production defaults. |
| `kardio test [--changed]` | Affected tests and invariant model checking. |
| `kardio gen <kind> <Name>` | Code generation (`auth`, action/model/job/channel/resource/client); `--dry-run --json` is safe for agents. |
| `kardio db <migrate\|rollback\|status\|seed\|validate\|diff\|squash>` | Migrations, seeds/factories, schema drift/integrity. |
| `kardio map [--json]` | Application graph for humans and agents. |
| `kardio routes [--json]` | Route and channel table. |
| `kardio worker` / `kardio schedule` / `kardio jobs` | Durable job worker, cron scheduler, failed/queued job ops (list/retry/requeue/purge). |
| `kardio doctor [--environment\|--profile] [--json]` | Config/profile merge, connectivity, migration, asset and deploy preflight checks. |
| `kardio console` / `kardio run` / `kardio eval` | App-layer REPL/eval with read-only/JSON modes and no ambient state. |
| `kardio query --read-only --json` | Agent read-only schema/model/explain queries with pagination. |
| `kardio mcp` | Read-only MCP server exposing map/check/routes/db/query/explain/traces. |
| `kardio openapi` / `kardio gen client ts` | Compile-time OpenAPI 3.1 and typed TypeScript client. |
| `kardio ci` | Local pipeline: check, test --changed, lint, drift, security audit, seed-smoke. |
| `kardio dev` | Save loop: check always, rebuild on green. |
| `kardio build --release [--target wasm32] [--allow-direct-tls]` | Single release binary (embeds migrations/assets/admin), pure-handler `.wasm`, explicit direct-TLS override. |

## 8. Compatibility with Blood 0.0.30

Kardio targets Blood 0.0.30; see [`IMPLEMENTATION-NOTES.md`](IMPLEMENTATION-NOTES.md) for observed
toolchain behavior, JSON shapes and current gaps. Already available in Blood 0.0.30 and used by the
seed:

- `where` refinements on types;
- `needs { ... }` and `fails { ... }` function rows with compiler checking;
- `service` / `layer` / `provide { ... }` with stateful layers;
- `view T` borrowing types and `std.json` derives;
- `pkg/http`, `pkg/bsqlite`, `pkg/pg`, `pkg/verify`;
- `pkg/sql` with `@derive(sql.Table)`/`sql.Row`/`sql.Patch`, typed query builder, transactions,
  pools, `sql.migrate`/`sql.Migration`, and recorder;
- `pkg/html` safe HTML builders and `pkg/pg` `LISTEN/NOTIFY` support;
- `crypto.Crypto` primitives trusted as Kardio's crypto backend (AWS-LC in production,
  `crypto.Unaudited` in tests): Argon2id, AES-GCM, HMAC; HKDF rebuilt from HMAC; ChaCha20-Poly1305,
  SHA-2/3 hex and `ct_eq` retained on `std.crypto`;
  `pkg/jwt`; `pkg/http` reactor/Exchange/WorkerLane/SseHub/WebSocket/BoundServer helpers;
- `blood check --json` and `blood map --json` (compiler-native payloads).

Not yet in Blood, therefore provided by codegen or deferred (see `IMPLEMENTATION-NOTES.md`):

- package-defined attributes on plain functions (route declarations are lowered from
  `app/routes.blood`, job declarations from `app/jobs/`);
- generic CRUD/service operations parameterized by model type — concrete per-model wrappers and the
  optional ActiveRecord-style layer are generated over `pkg/sql` instead.

## 9. Open questions

- Whether `kardio.Table` should be a package-defined derive or stay a `kardio gen` codegen step.
  Blood 0.0.30 supports package derives through `@deriver`, and a trial `Table` derive with field
  attributes compiled and passed its test on 2026-12-26. Relations and row decoding are untested.
  Phase 3 stayed with codegen. Blood's own `@derive(sql.Table)` refuses fields with a refinement
  such as `email: Email` (checked on 0.0.24, 2026-12-27), so `kardio.Table` cannot simply pass a
  model to it.
- Exact stable schema for the `kardio check --json` contract envelope vs wrapping Blood's native
  diagnostics.
- Approve the `linq` v0.4.1 pin (`blood pkg lock`, 592-name API baseline frozen since v0.3.0;
  `KeysetQ.where_required` fixed via [linq#1](https://github.com/dzmitrys-dev/linq-blood-lang/issues/1))
  and resolve the `kardio.Db` vs `sql.Db` effect bridge before Phase 4. Join/preload
  (`join`, `left_join`, `select_joined`, `into<T,R>`, `load_by`) and raw-SQL escape-hatch shape
  (`sql.frag`, `sql.unsafe_raw`, trusted `sql.Query` positions) are confirmed in v0.4.1; still open:
  refined fields vs `@derive(sql.Table)` and the documented `kardio.Db.Memory` parity subset.
- Hub browser-client packaging, presence semantics, and the channel/hub state-machine model spec
  format for `pkg/verify`.
- Whether SQL can be generated from the body of an access rule in a package derive; prototype before
  Phase 6. The same question applies to deriving a remote client from a service, before Phase 11.
- WASM target packaging for pure routes and how much of `kardio.Http` compiles on `wasm32`.
- Passkeys/WebAuthn conformance vectors and OAuth/OIDC PKCE client scope implemented over
  `kardio.Crypto` (built on Blood cryptography, which is unaudited).
- Concrete `kardio.Debug`/admin ops cards, OTel exporter dependency policy, and `kardio mcp`
  authentication/transport scope.
- Fallback in Phase 4 if the `kardio.Db`/`sql.Db` bridge or refined-field lowering cannot be
  proven on Blood 0.0.24: explicit typed-query core plan B. API/join/preload coverage and
  fail-closed keyset scoping are no longer the blocker (`linq` v0.4.1).
