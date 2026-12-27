<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/kardio-logo-on-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/kardio-logo-on-light.svg">
    <img alt="Kardio" src="docs/assets/kardio-logo-on-light.svg" width="360">
  </picture>
</h1>

**A full-stack web framework for [Blood](https://github.com/anomalyco/blood).**

Explicit `needs` / `fails` contracts · borrowed `view` without lifetimes · agent-first CLI · single compiled binary

[Website](https://dzmitrys-dev.github.io/kardio/) · [Quickstart](https://dzmitrys-dev.github.io/kardio/docs/quickstart/) · [Docs](https://dzmitrys-dev.github.io/kardio/docs/) · [What works today](https://dzmitrys-dev.github.io/kardio/docs/status/)

[![Status: WIP](https://img.shields.io/badge/status-WIP-orange)](#status)
[![Blood](https://img.shields.io/badge/Blood-0.0.24-b31b1b)](https://github.com/anomalyco/blood)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

</div>

> [!WARNING]
> **Kardio is a work in progress (pre-alpha).** Do not run it in production. Its API, CLI output and
> generated layout may change before 1.0.
>
> - **HTTPS is the web server's job.** Kardio is designed to speak plain HTTP on localhost or a Unix
>   socket. Caddy, nginx, HAProxy or Cloudflare in front of it terminates TLS. Blood's own TLS stack is
>   unaudited, so do not use it in production.
> - **Blood's cryptography is unaudited too.** Kardio plans to build on `std.crypto` (Argon2id, AEAD,
>   HMAC/HKDF, CSPRNG) instead of writing its own algorithms, and it inherits that limit.

Kardio takes the productivity of Rails, the expressiveness of Laravel, the realtime concurrency of
Phoenix and the single-binary packaging of Loco — and removes boilerplate at build time, without
runtime magic or hidden globals. Every handler, job and model declares the capabilities it uses
(`needs`) and the domain errors it raises (`fails`) in its signature. A human and a coding agent see
the whole contract on the first line of the function.

## Contents

- [Status](#status)
- [Principles](#principles)
- [Application layout](#application-layout)
- [Programming model](#programming-model)
- [Application batteries](#application-batteries)
- [Performance and memory](#performance-and-memory)
- [Built for coding agents](#built-for-coding-agents)
- [CLI surface](#cli-surface)
- [What is in this repository today](#what-is-in-this-repository-today)
- [Repository layout](#repository-layout)
- [Design influences](#design-influences)
- [Roadmap](#roadmap)
- [License](#license)

## Status

**WIP — a tested Blood 0.0.24 seed and the first `kardio` CLI commands. There is no HTTP server yet.**

The seed in [`src/`](src) compiles, passes `blood check`, `blood test` and `blood lint`:

- refined `Email` type with Blood's `where` clause;
- `Db` and `Queue` services with deterministic `Db.Memory` and `Queue.Inline` layers;
- `create_user` action with explicit `needs { kardio.Db, kardio.Queue, std.sys.Clock }` and
  `fails { ValidationError, DbError, QueueError }`;
- integration tests wired with `provide { ... }` — no mocks, no Docker, no network.

The full architecture and target surface are specified in [`docs/SPEC.md`](docs/SPEC.md), the CLI
contract in [`docs/CLI.md`](docs/CLI.md), and Blood 0.0.24 implementation notes in
[`docs/IMPLEMENTATION-NOTES.md`](docs/IMPLEMENTATION-NOTES.md). The `kardio` CLI already runs `new`,
`gen`, `check`, `map`, `routes`, `sync` and `test`; the [CLI surface](#cli-surface) table marks what is still
planned. See [`ROADMAP.md`](ROADMAP.md) and the GSD plan in
[`.planning/ROADMAP.md`](.planning/ROADMAP.md).

## Principles

**The author of an app, a person or an AI coding agent, writes as little code as possible.** Each fact
is stated once and Kardio derives the rest at build time. Any behaviour can be inspected with a
command and replaced piece by piece. A convenience that costs speed is off until you turn it on. This
is the goal for the whole framework, and most of it is still planned
([full list](docs/SPEC.md#20-ideology)). Background research lives in
[`docs/research/README.md`](docs/research/README.md); the DX-01 rationale for stating a signature
once is in [`docs/research/magic-and-performance.md`](docs/research/magic-and-performance.md).

1. **No hidden dependencies.** Handlers, jobs and models name database, clock, queue and network
   access in `needs { ... }`; domain failures go in `fails { ... }`. The first line of a function is
   its contract.
2. **Conventions with a transparent exit.** The project skeleton, router and migrations work by
   default, but any layer (`kardio.Http`, `kardio.Db`, `kardio.Queue`) can be replaced with a plain
   function or a `provide { ... }` layer — no DI container, no inheritance.
3. **One canonical style.** Each task has one prescribed way to express it, so agents do not mix
   three DSLs in neighbouring files.
4. **TLS belongs to the web server.** Kardio listens on local HTTP or a Unix socket behind Caddy,
   nginx, HAProxy or Cloudflare, and `kardio check` warns if a production profile tries to terminate
   TLS itself. Cryptography comes from Blood's `std.crypto` through a narrow `kardio.Crypto` adapter,
   with no custom algorithms. Blood marks both its TLS and its cryptography as unaudited.
5. **Batteries with explicit effects.** Auth/authz, sessions/CSRF, mail/notifications, storage,
   cache, rate limits, observability/health, job ops, admin and API/agent surfaces are typed
   services/layers with deterministic memory test layers and `kardio check` diagnostics — never
   ambient globals or runtime magic.

## Application layout

Fixed and flat, so a person or an agent finds any entry point in one tree read:

```text
kardio.toml          app config: [app] base_url/profile, [server] runtime/limits, [security] secret_refs/crypto,
                     [channels] mode/adapter, [admin], [capabilities], [profiles.<profile>] overrides
SKILLS.md            compact agent guide generated and refreshed by `kardio sync`
app/routes.blood     single route table: routes, channels, streams, groups, middleware
app/actions/         handlers, one scenario per file; signature, needs and fails live here
app/channels/        WebSocket channel modules (State, events, lifecycle)
app/middleware/      named middleware modules (kardio.Next)
app/startup.blood    user-owned kardio.Startup extension layer
app/generated/       generated runtime entry, routes and Http.Memory helpers
app/models/          data structures, refinement rules, SQL mapping via @derive
app/jobs/            background tasks and schedules
app/views/           fullstack only: typed HTML views over pkg/html
app/assets/          fullstack only: static assets and app/assets/kardio-client.js (Phase 9)
app/admin/           fullstack only: admin resource/widget/action config (Phase 10)
migrations/          ordered SQL migrations, schema checked by `kardio check`
tests/               fast integration and property tests with substituted effects
tests/channels/      realtime mode: <name>_model_tests.blood pkg/verify companion specs
```

Fullstack is the default `kardio new` mode (HTML views, assets, forms/sessions, SEO primitives).
`kardio new --mode api` generates a JSON-only app with the same routes/actions/models/jobs/effects
and CLI. Data access defaults to the typed mapper; an optional `active_record` style over Blood's
`pkg/sql` adds model-centric queries with explicit preloads/transactions and no lazy loading or
callbacks.

Config contract (planned runtime keys): `[server] runtime = "generated" | "custom"` selects the
generated runtime entry (`app/generated/server.blood`, default) or a custom one, and
`app/startup.blood` is the user-owned `kardio.Startup` extension layer. `[server]` allowlists are
`allowed_hosts = []`, `allowed_origins = []` and `trusted_proxy_cidrs = []` (empty by default;
production derives Host/Origin from `[app] base_url` plus explicit lists). `[server.limits]`
holds the positive safe-default hardening caps/timeouts (`0` means explicitly disabled/unbounded,
never a hidden default). `[channels] mode = "basic" | "realtime"` gates companion channel model
specs, and production sets `[profiles.prod.channels]` (`channels.adapter = "postgres"`).
`[security]` uses
`crypto = "live"` (default) or `"memory"` (test only; rejected in prod) and `secret_refs` entries
must be `"env:VAR"` or `"file:/path"` references — literal secrets are rejected;
`[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]` documents
`KARDIO_SECRET_KEY` as the production environment variable (unset/placeholder fails deploy
preflight). Capability flags live in `[capabilities]`, profile overrides in
`[profiles.<profile>]`, and the automatic admin panel in `[admin]`/`app/admin/` (Phase 10,
fullstack only).

## Programming model

Target surface for a Kardio app (see the note below the example):

```blood
// `has_at` is a small pure helper: Blood does not accept `contains` inside `where`.
type Email = str where has_at(self) && self.len() >= 5

@derive(std.Json, kardio.Table(name: "users"))
struct User {
    id: u64,
    email: Email,
    @std.Json(omit_empty: true)
    name: Option<str>,
}

// app/routes.blood maps `POST /users` to this function by name.
fn create_user(body: kardio.Json<User>) -> kardio.Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { kardio.ValidationError, kardio.DbError, kardio.QueueError }
{
    let user = kardio.Db.insert(body.value)?
    kardio.Queue.push(SendWelcome { user_id: user.id })?
    kardio.Created(user)
}
```

Instead of hand-written DTOs, validators, serializers and lifetime annotations, Kardio leans on Blood
refinement types (`where`), `@derive`, borrowed `view` slices and structured effects.

> [!NOTE]
> The single-declaration route table (`get "/users/:id" => get_user`,
> `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`; handler
> parameters/result/`needs`/`fails` written once in `app/actions/<handler>.blood` or
> `app/channels/<handler>.blood`) and `@derive(kardio.Table)` are the **planned** surface, so the
> compilable seed in [`src/`](src) uses plain Blood services, layers and functions. `kardio gen` /
> `kardio check` lower route, job and model declarations to those constructs. Blood 0.0.24 does let
> a package define its own derive, so whether `kardio.Table` becomes a derive or stays generated
> code is an open decision. Details and gaps are tracked in
> [`docs/IMPLEMENTATION-NOTES.md`](docs/IMPLEMENTATION-NOTES.md).

## Application batteries

> [!NOTE]
> Everything in this section is **planned**. None of these batteries is implemented yet; see
> [`ROADMAP.md`](ROADMAP.md) for the order.

Batteries follow one shape: typed effect contract → default adapter → deterministic memory layer
for `provide { ... }` → app-owned generated Blood code → `kardio check`/`check --deploy` diagnostics.

- **Auth & accounts.** `kardio.Auth` + `kardio.SessionStore` (register/login/logout, verify/reset/
  change password, sessions list/revoke/rotation), `kardio gen auth` with pages served by the
  library and `--eject` for one screen, OAuth and company SSO over OIDC, TOTP + recovery codes,
  passkeys/WebAuthn, hashed API tokens with abilities/expiry, sudo mode.
- **Authorization & scoping.** Pure typed default-deny policies (`kardio.Authz.require`) with
  explicit actor/session values; one rule function checks a record and filters a list;
  tenant/ownership scopes checked by `kardio check`, shared across
  actions, jobs, hub and admin.
- **Crypto & security posture.** `kardio.Crypto` wraps Blood `std.crypto` (Argon2id, AES-GCM/
  ChaCha20-Poly1305, HMAC/HKDF, SHA-2/3, `ct_eq`, CSPRNG/Wipe); `[security] secret_refs`
  (`env:VAR`/`file:/path` only; literal secrets rejected) load at startup, key rotation/encrypted
  fields; `crypto = "live"` (or test-only `"memory"`, rejected in prod); sessions/CSRF/security
  headers/CSP/CORS/trusted proxy/Host/Origin allowlists (`allowed_hosts`/`allowed_origins`/
  `trusted_proxy_cidrs`); `check --deploy` fails closed on insecure production defaults.
- **Mail, notifications, storage, cache, rate limits.** Typed `kardio.Mail`/`kardio.MailError`
  (Memory/Log/SMTP/API, dev mailbox, queued delivery; Phase 5.2), typed notifications (db/hub/mail),
  `kardio.Storage` (Memory/Local/S3, signed URLs, streaming uploads, image variants via queue),
  `kardio.Cache` (TTL/tags, HTTP caching), `kardio.RateLimit` (`429 + Retry-After`).
- **Jobs & operations.** Durable queue on PostgreSQL or SQLite, optional Redis/Valkey,
  `kardio worker`/`schedule`/`jobs`, failed jobs,
  retries/timeouts/heartbeat, unique jobs/idempotency/routing, continuations, transactional outbox,
  seeds/factories, `kardio console`, `kardio doctor`, OTel-compatible telemetry, `kardio ci` and
  deploy artifacts.
- **Events & microservices.** Typed events over the app database, RabbitMQ or Kafka; moving a module
  to its own process with one line in `kardio.toml`. Both optional.
- **Realtime & admin.** SSE/WebSocket route kinds and a minimal in-process `kardio.Hub` core in
  Phase 2; Phase 9 adds the full Action Cable-style hub with presence, authorization, Postgres
  `LISTEN/NOTIFY` adapter, catch-up cursors/limits/outbox-backed events, notifications and the
  generated browser client at `app/assets/kardio-client.js`. Phase 10 ships the automatic
  admin panel, written in Blood: auto-discovered `kardio.Table` resources configured via `[admin]` and `app/admin/`,
  embedded assets with no Node build step, CSP-safe runtime, default-deny auth/CSRF/masking/audit
  and ops cards.
- **API & agent surfaces.** Compile-time OpenAPI 3.1, typed TypeScript client, `kardio query
  --read-only --json`, read-only `kardio mcp`, `AGENTS.md`/`llms.txt`.

## Performance and memory

These are design targets for the HTTP runtime, which is not implemented yet. No benchmarks exist.

- **Zero-copy request parsing.** Headers, path parameters and body slices reach handlers as
  `view str` and `view [u8]` without extra allocations or GC pauses.
- **Compile-time routes and templates.** The route tree is built at build time; HTML templates and SQL
  queries are checked statically through `@derive` on top of Blood's PostgreSQL (`pkg/pg`) and
  SQLite (`pkg/bsqlite` / `pkg/sql`) drivers.
- **Multi-core runtime by default.** One process runs sharded non-blocking `pkg/http` reactors
  (SO_REUSEPORT) plus a bounded worker pool on `std.tasks.PoolTasks`. Handlers stay synchronous
  `needs`/`fails` functions in request scopes cancelled on disconnect; excess load gets `503` +
  `Retry-After` instead of unbounded queues, and SIGTERM drains cleanly. SSE and WebSocket are
  first-class route kinds, and all worker-reachable batteries (`kardio.Db`/`Queue`/`Hub`/`Auth`/
  `Mail`/`Storage`/`Cache`/`RateLimit`/`Crypto`/`Telemetry`) are shareable services so worker threads
  need no ambient state.
- **Structured concurrency.** Parallel database and external calls run in a request scope and are
  cancelled automatically when the client disconnects; handler parallelism is explicit via
  `needs { std.tasks.Tasks }`.
- **Fast check loop, slower link.** Blood's incremental type and ownership check takes a fraction of
  a second while a full binary rebuild is slower. `kardio dev` separates `blood check` on every save
  from hot rebuilds only when the check is green.
- **Bounded by default.** `[server.limits]` supplies positive safe defaults for header/body caps,
  timeouts, compression ratio and HTTP/2, WebSocket and SSE limits, overridable per profile and per
  route/group `limits` block; `0` means explicitly disabled/unbounded, never a hidden default, and
  `kardio check --deploy` rejects weakened production values. Production validates Host/Origin
  against `[app] base_url` plus `allowed_hosts`/`allowed_origins` and trusts `X-Forwarded-*` only
  from configured `trusted_proxy_cidrs` (empty by default).
- **Optional WASM target.** Pure handlers without system `needs` compile to a compact `.wasm`
  module with `kardio build --release --target wasm32` (target `wasm32-unknown-unknown`) for edge
  runtimes and browser workers.

## Built for coding agents

The implemented CLI commands work this way today; HTTP routes, OpenAPI, `query` and `mcp` are planned.

- **Machine-readable CLI.** Every command except the interactive `kardio dev` supports `--json` with
  a stable schema: error code, file, line, violated `needs`/`fails` contract, and a ready-to-apply patch hint. Schemas live in
  [`schemas/`](schemas).
- **Deterministic tests without mocks or containers.** Any HTTP route is tested in memory with
  `provide { kardio.Db.Memory, kardio.Queue.Inline, kardio.Hub.Memory, kardio.Auth.Memory,
  kardio.Mail.Memory, kardio.Storage.Memory, kardio.Cache.Memory, std.sys.Clock.Fixed,
  std.sys.MemFs }`, so a scenario runs in milliseconds without Docker or flaky networks.
- **Selective runs and counterexample shrinking.** `kardio test --changed` runs only affected Blood
  tests; for business rules (pagination, billing, permissions) `kardio gen scaffold` creates a
  property test that shrinks a failing input to a minimal case.
- **One-command app introspection.** `kardio map --json` returns the full graph: route → input type
  → `needs` → `fails` → database tables → background jobs. Agents do not grep the whole project.
- **Safe generators with `--dry-run`.** `kardio gen resource Invoice --fields "title:str,total:u64"
  --dry-run --json` prints the exact diff of generated files, migrations and tests before writing.
- **API and agent surfaces.** Compile-time OpenAPI 3.1 (`kardio openapi`), `kardio gen client ts`,
  read-only `kardio query --read-only --json`, `kardio mcp`, and generated `AGENTS.md`/`CLAUDE.md`/
  `llms.txt` keep agents and typed clients aligned with the compiled app.

## CLI surface

| Command | Status | Purpose |
|---|---|---|
| `kardio new <app> [--mode fullstack\|api]` | works | Create a project (fullstack by default), `SKILLS.md`, initial migration and smoke test. |
| `kardio check [--deploy] [--json]` | works; SQL, schema, scope-aware diagnostics and `--deploy` planned | Incremental check of types, routes, SQL, schema, `needs`/`fails`, security/scope; DX-01 legacy declarations are errors with a verified patch; `--deploy` evaluates the effective prod profile and fails closed on insecure defaults. |
| `kardio test [--changed] [--json]` | works | Run tests (targets forwarded to `blood test`), `--changed` selective runs from the green baseline, plus invariant model checking. |
| `kardio gen <action\|model\|job\|channel\|resource\|auth\|client> ...` | works; `auth`, `client` planned | Generate code from the single project template; supports `--dry-run --json`. |
| `kardio db <migrate\|rollback\|status\|seed\|validate\|diff\|squash>` | planned | Apply/rollback migrations, seeds/factories, schema drift/integrity. |
| `kardio map [--json]` | works | Export the route/effect/model/job graph for a person or an agent. |
| `kardio routes [--json]` | works | List compiled routes, channels and middleware. |
| `kardio worker` / `kardio schedule` / `kardio jobs` | planned | Durable job worker, cron scheduler, failed/queued job ops. |
| `kardio doctor [--environment\|--profile] [--json]` | planned | Config/profile/connectivity/migration/asset/deploy preflight. |
| `kardio console` / `kardio run` / `kardio eval` | planned | App-layer REPL/eval with read-only/JSON modes. |
| `kardio query --read-only --json` / `kardio mcp` | planned | Read-only schema/model/explain queries and MCP server for agents. |
| `kardio openapi` / `kardio gen client ts` | planned | Compile-time OpenAPI 3.1 and typed TypeScript client. |
| `kardio ci` | planned | Local pipeline: check, test --changed, lint, drift, security audit, seed-smoke. |
| `kardio dev` | planned | Check on every save; rebuild and restart only when the check is green. |
| `kardio build --release [--target wasm32] [--allow-direct-tls]` | planned | Build a single release binary embedding migrations/assets/admin, or a pure-handler WASM module (`--target wasm32`); direct TLS needs the explicit override. |
| `kardio sync [--json]` | works | Refresh `SKILLS.md` (and `app/assets/kardio-client.js` when channels are declared, Phase 9). |

Later-phase commands and flags are marked in [`docs/CLI.md`](docs/CLI.md). Full flags, exit codes and
stable JSON shapes are defined there and in [`schemas/`](schemas).

## What is in this repository today

```sh
git clone https://github.com/dzmitrys-dev/kardio.git
cd kardio

blood pkg fetch   # once, downloads the pinned dependencies
blood check
blood test
blood lint

# needs Clang 16+ and LLD
blood build kardio.cli.main -o ./kardio-bin
./kardio-bin new myapp --dry-run
```

The seed library exports:

- [`src/types.blood`](src/types.blood) — `Email` refinement, `ValidationError`, `DbError`,
  `QueueError`, `Created<T>`, `NewUser`, `User`, `Task`;
- [`src/validation.blood`](src/validation.blood) — `parse_email` for untrusted input;
- [`src/effects.blood`](src/effects.blood) — `kardio.Db` / `kardio.Db.Memory` and `kardio.Queue` /
  `kardio.Queue.Inline` services and layers;
- [`src/actions.blood`](src/actions.blood) — `create_user`, the seed version of the handler above;
- sibling `*_tests.blood` files — in-memory deterministic integration tests.

## Repository layout

```text
.
├── package.blood              Blood package manifest (library `kardio`)
├── bin/kardio.blood           CLI entry point
├── site/                      website and docs, https://dzmitrys-dev.github.io/kardio/
├── src/                       v0 seed library and tests
│   └── cli/                   `kardio` CLI implementation and tests
├── docs/
│   ├── SPEC.md                full architecture and target surface
│   ├── CLI.md                 commands, flags, exit codes, JSON contract
│   ├── IMPLEMENTATION-NOTES.md  what Blood 0.0.24 supports today and current gaps
│   └── assets/                logo and mark SVGs for light and dark backgrounds
├── schemas/                   JSON Schemas for machine-readable CLI output
├── templates/                 SKILLS.md and kardio.toml templates for generated apps
├── ROADMAP.md                 planned milestones
└── README.md
```

## Design influences

| Source | What Kardio takes | How it is adapted to Blood and agents |
|---|---|---|
| Rails | Structure conventions and resource generators | Fixed layout, `--dry-run --json`, automatic `SKILLS.md` updates; optional explicit Active Record-style layer without lazy loading/callbacks |
| Laravel | Expressive DX, queues, validation, jobs | Validation rules live in `where` types; queues are declared through `needs` |
| Phoenix | Realtime channels and fault isolation | Structured concurrency, Action Cable-style `kardio.Hub` broadcast via explicit `needs`, and channel state checked with model checking |
| Loco | One binary, built-in migrations and CLI | Zero-copy `view` without GC, fullstack-default views/SEO, and tests through `provide` instead of external infrastructure |

The fullstack target also includes typed server-rendered HTML views over `pkg/html` (no separate
template DSL), fingerprinted assets, forms/sessions/CSRF, and typed SEO metadata with
`sitemap.xml`/`robots.txt` generation and `kardio check` diagnostics.

## Roadmap

See [`ROADMAP.md`](ROADMAP.md) for the 12-phase roadmap (and the detailed GSD plan in
[`.planning/ROADMAP.md`](.planning/ROADMAP.md)). Phase 0 (the seed) and Phase 1 (the `kardio` CLI
and stable JSON output) are in place; Phase 2 (HTTP, routing and channels) is in progress. The
contract docs and templates were reconciled for the 12-phase numbering, DX-01 single-declaration
routes, TOOL-01 (Blood 0.0.24) and DOCS-01 before runtime work.

## License

[MIT](LICENSE)
