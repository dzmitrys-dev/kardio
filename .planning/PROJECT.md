# Kardio

## What This Is

Kardio is a full-stack web framework for the Blood language that bundles HTTP routing, validated models, migrations, background jobs, realtime channels and an Action Cable-style hub, typed server-rendered HTML views with SEO primitives, an agent-friendly CLI/scaffold generator, and a single-binary build. Fullstack is the default app mode; `--mode api` generates a JSON-only app. It is for Blood application developers and coding agents building web services with explicit contracts: no runtime DI container, hidden global state, runtime reflection, hand-written DTOs, or lifetime annotations in handler signatures. An optional ActiveRecord-style query layer builds over Blood's `pkg/sql` primitives without lazy loading, callbacks, or dynamic finders. The repository currently holds a compilable Blood 0.0.23 seed library, the target architecture spec, CLI contract, JSON schemas, and app templates; the `kardio` CLI implements the Phase 1 commands.

## Ideology

The author of an app, a person or an AI coding agent, writes as little code as possible. Each fact is stated once and Kardio derives the rest at build time. Any behaviour can be inspected with a command and replaced piece by piece. A convenience that costs speed is off until the author turns it on.

1. **State each fact once.** A signature, a field, a table or a queue name is written in one place.
2. **Derive before generating, generate before scaffolding.** The best code is code the author never owns.
3. **Magic runs before the program does.** Conventions are resolved at build time; there is no runtime reflection.
4. **Effects stay visible.** Database, network, queue and clock access always appears in `needs`, failures in `fails`.
5. **Everything can be explained.** A command shows which convention applies, where it comes from and how to change it.
6. **Take over one piece at a time.** Default, then config, then one function or layer, then one ejected unit. Changing one thing never means owning the rest.
7. **Built for high load by default.** Bounded queues, timeouts and page limits, no hidden queries.
8. **One way to do it, and errors that repair.** `kardio check` offers a patch wherever it can.

When these conflict: security and correctness first, then visible effects, then less code for the author. Performance is a gate: a convenience that breaks a performance budget becomes opt-in.

Requirements `DX-01`..`DX-04` make this testable. Research: `docs/research/magic-and-performance.md`.

## Core Value

A developer or coding agent can scaffold, check, test, and ship a full-stack Blood web app through one canonical layout and a stable machine-readable CLI, with every effect and failure declared in the function signature.

## Requirements

### Validated

- ✓ Refined `Email` type via Blood `where` clause plus `parse_email` validation boundary returning `ValidationError` — seed (Phase 0)
- ✓ Explicit domain errors `ValidationError`, `DbError`, `QueueError` and `Created<T>` response wrapper — seed (Phase 0)
- ✓ `kardio.Db` service and deterministic `kardio.Db.Memory` layer — seed (Phase 0)
- ✓ `kardio.Queue` service and deterministic `kardio.Queue.Inline` layer — seed (Phase 0)
- ✓ `create_user` action with explicit `needs { kardio.Db, kardio.Queue, std.sys.Clock }` and `fails` contract — seed (Phase 0)
- ✓ Deterministic in-memory integration tests via `provide { ... }` (6 tests passing under `blood check`, `blood test`, `blood lint`) — seed (Phase 0)
- ✓ Architecture spec, CLI contract, JSON schemas (`check`, `gen`, `map`), app templates (`SKILLS.md`, `kardio.toml`), and implementation notes — seed (Phase 0)

### Active

- [ ] **CLI & agent contract** — stable JSON contract, exit codes, `new` with fullstack default and `--mode api`, `sync`, `check`, `gen`, `routes`, `map`, `test`, effects enforcement, TLS check warning, deterministic test prelude (`CLI-01`–`CLI-09`, `MODE-01`–`MODE-03`, `EFFECT-01`, `TLS-01`, `TEST-01`)
- [ ] **Docs & contract reconciliation (from Phase 2)** — reconcile SPEC/CLI/README/root ROADMAP/templates/planning docs: admin contract, `kardio.Mail`/`MailError`, SPEC §4.3 `fails`, `kardio sync` browser client, `base_url`/`[admin]`/profile/capability keys, TLS/WASM flags, `check` scope (`DOCS-01`)
- [ ] **HTTP, routing & channels** — `kardio.Http`/`Http.Memory`, sole `app/routes.blood` table, compile-time dispatch, `kardio.Json<T>`/`kardio.Created<T>`, middleware groups, sessions/CSRF, HTTP hardening/security headers/problem+json, `kardio.Crypto` over Blood crypto, health/logging/telemetry, SSE/WebSocket channels, sharded-reactor + worker-pool runtime, structured cancellation (`HTTP-01`–`HTTP-13`, `CRYPTO-01`, `HEALTH-01`, `OBS-01`, `RT-01`–`RT-03`)
- [ ] **Models, migrations & database** — `kardio.Table` codegen over `pkg/sql` (`sql.Table`/`sql.Row`/query fragments) with relations/FK/indexes/enums/JSON/composite keys, generated typed ops, multi-error validation/constraint mapping, migration DSL/checksums/diff/squash, transactions/outbox, pagination `Page<T>`, seeds/factories, refinement validation, SQLite/PostgreSQL layers, `Db.Memory` documented parity, schema drift (`MOD-01`–`MOD-07`, `DB-01`–`DB-05`, `MIG-01`–`MIG-02`)
- [ ] **Optional ActiveRecord-style query layer** — opt-in `[db] style = "active_record"` with typed `find`/`where`/`order`/`limit`, explicit preloads/joins, transactions/outbox, pagination/cursors, typed query compilation, shared migration metadata, no lazy loading/callbacks/dynamic finders; typed query DSL reuses pinned `linq` over `pkg/sql` with a `kardio.Db`/`sql.Db` bridge (`AR-01`–`AR-06`)
- [ ] **Fullstack views, assets, forms, mail, security & SEO** — typed Blood HTML views over `pkg/html`, fingerprinted assets, explicit forms/sessions/CSRF, security preflight/secrets/headers/CSP, mail/notifications, storage/uploads/signed URLs, cache/rate limits, typed page metadata, sitemap/robots, redirects and SEO check diagnostics (`WEB-01`–`WEB-03`, `SEO-01`–`SEO-03`, `SEC-02`–`SEC-04`, `MAIL-01`–`MAIL-02`, `MAIL-04`, `DX-03`, `FILE-01`–`FILE-03`, `CACHE-01`–`CACHE-02`, `RATE-01`–`RATE-02`)
- [ ] **Login & access rules** — optional but recommended: `kardio gen auth` with login served by the library and per-screen eject, OAuth and SSO over OIDC, SAML through an external broker, 2FA, API tokens, passkeys once ES256 is proven; one rule function that checks a record and filters a list, default deny (`CRYPTO-02`, `AUTH-01`–`AUTH-08`, `AUTHZ-01`–`AUTHZ-06`)
- [ ] **Jobs, runtime ops, deploy & build** — job/queue validation, cron schedules, durable retrying queue over `pkg/schedule` with worker/scheduler/jobs CLI, failed-job ops, unique/idempotency/routing/continuations, outbox delivery, queued mail, seeds/factories/console, `kardio doctor`/OTel, `kardio ci`/deploy artifacts/zero-downtime recipe, check-first `kardio dev`, single-binary release embedding migrations and fullstack assets, WASM pure handlers, production TLS refusal (`JOB-01`–`JOB-09`, `MAIL-03`, `DB-05`, `CLI-10`, `HEALTH-02`, `OBS-02`, `DEPLOY-01`–`DEPLOY-02`, `DEV-01`, `BUILD-01`–`BUILD-03`)
- [ ] **Redis, events & brokers** — optional Redis/Valkey job backend, typed events separate from jobs, RabbitMQ then Kafka (`JOB-10`, `EVT-01`–`EVT-04`)
- [ ] **Realtime hub** — Action Cable-style `kardio.Hub` with typed topics/streams, subscribe/broadcast from actions/jobs/channels, presence/auth/backpressure, reliability limits/catch-up/outbox, notifications, memory and PostgreSQL `LISTEN/NOTIFY` adapters, generated browser client, `pkg/verify` channel/hub specs (`HUB-01`–`HUB-05`, `NOTIF-01`)
- [ ] **Automatic admin panel** — automatic resource discovery from `kardio.Table`/migrations/schema plus ActiveAdmin-style configurable resources/widgets/actions/views; Alpine.js CSP-safe server-rendered UI with embedded assets (no Node.js); auth/authorization default-deny, CSRF, masking, read-only, before/after audit log, ops cards, dev debug panel; research-first and borrowing patterns from `sqlx-admin` (`ADMIN-01`–`ADMIN-08`, `OBS-03`)
- [ ] **Microservices** — one config line moves a module to its own process; generated clients, visible network failures, contract checks (`SVC-01`–`SVC-06`)
- [ ] **Hardening & ecosystem** — OpenAPI 3.1, typed TS client, read-only MCP/query agent surface, cross-cutting static view/SQL/SEO/realtime checks, `pkg/verify` invariant stories, benchmarks, package publish and HOL listing (`HARD-01`–`HARD-04`, `API-01`–`API-02`, `CLI-11`, `DX-04`)

### Out of Scope

- Runtime DI container, inheritance, or service locator — explicit `service`/`layer`/`provide` only; layers remain plain Blood services.
- Hidden global state or ambient capability fetch — every handler, job, and model declares `needs` and `fails` in its signature.
- Runtime reflection or a runtime route parser — conventions are resolved at build time and can be inspected; the route tree is lowered into compile-time dispatch tables.
- Hand-written DTOs and lifetime annotations in handler signatures — refinements, `@derive`, and borrowed `view` slices cover this.
- Replacing Caddy, nginx, HAProxy, or Cloudflare with direct Blood TLS in production — safe TLS boundary (proxy terminates TLS; direct TLS is dev-only); Blood cryptography itself is trusted via `kardio.Crypto`.
- Dynamic SQL in handlers — only generated typed per-model operations are allowed.
- GraphQL, PDF/money/CMS/accounting, WAF/CDN, job DAG orchestrators, search infrastructure, inbound email/rich text, acting as an identity server, SAML inside Kardio (an external OIDC broker covers it), SaaS telemetry — kept as optional ecosystem packages/out-of-core (research report P2/non-goals).
- ActiveRecord magic — lazy loading, implicit callbacks/observers, and dynamic finders are excluded from the optional AR-style layer; preloads, joins, transactions, and effects are explicit.
- A separate HTML template DSL — fullstack views are typed Blood functions over `pkg/html`.
- Mixing `mapper` and `active_record` data-access styles in one app — one canonical style per app enforced by `kardio check`.
- Alternative project layouts — one canonical style per app mode enforced by `kardio check`.
- Docker, ports, or network as test dependencies — deterministic in-memory tests through `provide { ... }`.
- Production use or API stability guarantees while pre-alpha — API, CLI output, and generated layout may change before 1.0.

## Context

- Blood 0.0.23 is the current toolchain; the move to 0.0.24 is planned before Phase 3 (`TOOL-01`). The `src/` seed compiles and passes `blood check`, `blood test`, and `blood lint`.
- Blood 0.0.23 limitations: no package-defined attributes on plain functions (`@kardio.*`); package-defined derives do work through `@deriver` (trial build 2026-12-26), so derive versus codegen for `kardio.Table` is open, no generic CRUD service operation, `str.contains` is rejected in `where` totality checks (seed uses a pure `has_at` loop helper), and `Email.check(s)` is unsupported for `str` (seed uses `parse_email`). Target attributes/derives must be lowered by `kardio gen` / `kardio check` into plain Blood wrappers; per-model typed SQL wrappers are generated.
- Blood 0.0.23 already ships building blocks to reuse: `pkg/sql` with `sql.Table`/`sql.Row`/`sql.Patch`, typed query builder, transactions, pools, `sql.migrate`/`sql.Migration`, recorder; `pkg/html` safe HTML builders; PostgreSQL `LISTEN/NOTIFY` in `pkg/pg`.
- Runtime model (2026-12-26, SPEC §2.6): default is one process with sharded non-blocking `pkg/http` reactors (SO_REUSEPORT via `listen_shards`/`serve_sharded_until`) and a bounded `std.tasks.PoolTasks` worker pool via `http.WorkerLane.FromPool(http.WorkerPool)`. Handlers stay synchronous Blood functions with `needs`/`fails`, run in request `scope`s cancelled on disconnect, overload returns 503 + `Retry-After`, and SIGTERM/SIGINT drains within `drain_ms`. SSE/WebSocket are first-class route kinds over `pkg/http` `Exchange`/`SseHub`/WS/`DetachedConn`; idle realtime connections do not hold request workers. Worker-reachable services must be `shareable service`: Blood 0.0.23 rejects a shareable layer needing a non-shareable service, and `sql.Db`/`std.sys.Env` are non-shareable while `std.sys.Clock/Fs/Net/Random` are shareable, so `kardio.Db`/`Queue`/`Hub` are shareable by contract and wrap thread-safe state/pools. A future process-per-core mode is a config/flag extension with unchanged app API.
- Research synthesis (2026-12-26) identified missing application batteries and was incorporated into roadmap phases starting from Phase 2 (Phase 1 was already planned before this research) as `DOCS-01`, `AUTH-*`, `AUTHZ-*`, `CRYPTO-*`, `SEC-*`, `HTTP-09..13`, `MOD-04..07`, `DB-03..05`, `AR-06`, `MAIL-*`, `NOTIF-01`, `FILE-*`, `CACHE-*`, `RATE-*`, `OBS-*`, `HEALTH-*`, `JOB-04..08`, `DEPLOY-*`, `CLI-10..11`, `API-*`, `HUB-05`, `ADMIN-08`, and v2 `ECO-01..05`. Decision: trust Blood cryptography — `kardio.Crypto` wraps `std.crypto` (Argon2id, AES-GCM/ChaCha20-Poly1305, HMAC/HKDF, SHA-2/3, `ct_eq`, CSPRNG/Wipe); no custom crypto algorithms; TLS termination remains proxy-first by default.
- Fullstack is the default app mode (`kardio new`); `--mode api` generates a JSON-only app. Both modes share the core layout and CLI.
- Optional ActiveRecord-style data access is `[db] style = "active_record"`, default is `mapper`; migrations remain shared through `kardio db`/`sql.migrate`.
- Query-layer plan (2026-12-26): reuse the separate Blood package `linq` (LINQ-style method-chain DSL and typed `pkg/sql` builder, currently WIP) as the single typed query DSL for Phase 4 once pinned. `kardio.Table` lowers to `sql.Table`/`sql.Row` so `linq` uses model columns/rows; generated wrappers delegate filters/order/joins/aggregates to `linq`; Kardio owns models, migrations, AR wrappers, preloads/joins, `Db.Memory`, and effect enforcement. Integration must resolve `linq` runners' `needs { sql.Db }` vs Kardio handlers' `needs { kardio.Db }` via a bridge or wrappers, and must not introduce a second custom query DSL; `linq` in-memory collection ops are not `Db.Memory` relational parity.
- `linq` integration reference: `https://github.com/dzmitrys-dev/linq-blood-lang` (`AGENTS.md` documents its four API forms, `pkg/sql` usage, capabilities, tests, and caveats). Re-check its pinned version/API and join/preload coverage when it is finished.
- Admin panel plan (2026-12-26): automatic yet flexibly configurable admin before release on Alpine.js — resources auto-discovered from `kardio.Table` models/migrations/schema, with an ActiveAdmin-style configuration and extension surface for custom widgets, actions, and views. Research first (`ADMIN-01`) compares ActiveAdmin, Django Admin, Administrate, Filament/Nova analogues, and `https://github.com/dzmitrys-dev/sqlx-admin` (MIT/Apache-2.0) as a base for patterns (schema introspection, allowlists/bound queries, CSRF, masking, audit, dashboards/widgets, bulk actions, embedded Alpine.js assets with no Node build step).
- Stateful layers require a non-generic helper for initialization (`new_db_state()` / `new_queue_state()` wrap `std.sync.Mutex.new(...)`).
- Domain errors are explicit value structs deriving `Show, Eq` and listed in `fails` rows. Validation happens before side effects.
- Developer-facing success metric: `blood check`, `blood test`, and `blood lint` all pass on the existing seed and on every generated app; `kardio dev` keeps the loop fast by running `blood check` on every save and rebuilding only on green.
- Target runtime: Blood 0.0.23 toolchain; release is a single native binary; `wasm32-unknown-unknown` is optional for pure handlers.
- Repository layout: `package.blood`, `src/` seed, `docs/SPEC.md`, `docs/CLI.md`, `docs/IMPLEMENTATION-NOTES.md`, `schemas/`, `templates/`.
- Open questions from `docs/SPEC.md` §9: whether `kardio.Table` is a compiler derive or a `kardio gen` codegen step until user derives exist; exact stable schema for the `kardio check --json` envelope vs wrapping compiler diagnostics; pin `linq` version/API and resolve `kardio.Db` vs `sql.Db` bridge plus join/preload coverage before Phase 4; documented `Db.Memory` parity subset; hub browser-client packaging and presence semantics; channel/hub state-machine model spec format for `pkg/verify`; WASM packaging for pure routes and how much of `kardio.Http` compiles on `wasm32`.

## Constraints

- **Tech stack**: Blood 0.0.23 package `kardio`; `src/` must not contain `@kardio.*` or `@derive(kardio.Table)` (target-surface examples only in docs); lower them via `kardio gen` / `kardio check`.
- **App modes**: fullstack is default (`kardio new <app>`); `--mode api` generates JSON-only apps without views/assets/SEO; both share routes/actions/models/jobs/effects/tests/CLI; `kardio check` enforces mode layout/capabilities.
- **Data access**: default `[db] style = "mapper"`; optional `active_record` style over `pkg/sql` with no lazy loading, callbacks/observers, or dynamic finders; one style per app; shared `kardio.Table` metadata and `kardio db`/`sql.migrate` migrations.
- **Query layer**: reuse `linq` (separate Blood package, pinned once stable) over `pkg/sql` as the single typed query DSL in Phase 4; bridge `needs { kardio.Db }` vs `sql.Db`; explicit preloads/joins stay Kardio-generated; no second custom query DSL; `linq` collection ops do not replace `Db.Memory` relational parity.
- **Fullstack/SEO**: typed Blood HTML views in `app/views/` over `pkg/html` (no separate template DSL); fingerprinted assets in `app/assets/`; explicit forms/sessions/CSRF; typed page metadata, `sitemap.xml`/`robots.txt`, 301/308/404/410, ETag/Last-Modified, check diagnostics.
- **Realtime**: basic channels in Phase 2; action/job broadcast only via explicit `needs { kardio.Hub }`; `kardio.Hub.Memory` for tests and PostgreSQL `LISTEN/NOTIFY` for production, no Redis required in v1; presence/auth/backpressure; generated browser client; channel/hub model specs.
- **Admin panel**: automatic resource discovery from `kardio.Table` models/migrations/schema plus a configurable resource DSL (labels, columns, filters/scopes, field/cell renderers, read-only/masking) and extensible dashboards/widgets, custom views, row/member/bulk actions; server-rendered HTML + Alpine.js with embedded assets and no Node.js build step; fullstack-mode capability (API-mode rejects admin artifacts); secure by default (auth/authorization default-deny, CSRF, allowlisted identifiers + bound values, audit before/after); research-first, borrowing patterns from `sqlx-admin`.
- **Canonical style**: routes only in `app/routes.blood`; one handler per file in `app/actions/`; validation in refined `where` types in `app/models/`; effects declared in `needs`/`fails`; generators always produce the same layout per mode, enforced by `kardio check`.
- **Contracts**: `schemas/*.schema.json` are stable contracts; bump `schema_version` for breaking changes; `--json` output is one versioned object, deterministic ordering, no banner/ANSI; errors are namespaced `kardio::<area>::<slug>`; exit codes 0/1/2/3.
- **Effects**: every handler, job, and model declares `needs { ... }` and `fails { ... }`; compiler/check enforce declared services and handled failure types; no effects fetched from ambient state.
- **Runtime**: default one process with sharded non-blocking `pkg/http` reactors (SO_REUSEPORT) + bounded `std.tasks.PoolTasks` worker pool; synchronous handlers with `needs`/`fails` (no async/await), request-scoped cancellation, 503 + `Retry-After` backpressure, graceful `drain_ms`; SSE/WebSocket first-class route kinds; `kardio.Db`/`Queue`/`Hub` and their test layers are `shareable service`s with thread-safe state; process-per-core mode is a future config/flag extension without app API changes (SPEC §2.6).
- **Cryptography & security**: Blood `std.crypto` is the trusted crypto backend via `kardio.Crypto` (Argon2id, CSPRNG, HMAC/HKDF, AES-GCM/ChaCha20-Poly1305, constant-time compare); no custom crypto algorithms; secrets/config load at startup into layer state, key rotation/previous keys and encrypted-field wrapper; TLS termination remains proxy-first by default; `check --deploy`/`doctor` fail closed on insecure production defaults.
- **Application batteries**: auth/account lifecycle (`kardio.Auth`/`gen auth`/2FA/passkeys/tokens/OAuth PKCE), default-deny typed authz/scoping, sessions/flash/CSRF, mail/notifications, storage/uploads/signed URLs, cache/rate limits, observability/health/doctor, job runtime ops/outbox/continuations, seeds/factories/console, deploy/CI artifacts, OpenAPI/typed client/MCP — each as an explicit effect/service with deterministic memory test layer and app-owned generated code (research report 2026-12-26).
- **Validation**: refinement rules live in the type; untrusted input goes through a validating boundary returning `kardio.ValidationError` with exact field; direct construction traps; validation runs before side effects.
- **Test determinism**: standard prelude is `provide { kardio.Db.Memory, kardio.Queue.Inline, std.sys.Clock.Fixed, std.sys.MemFs }` plus `kardio.Http.Memory`; no Docker, ports, network, or wall-clock dependencies.
- **Performance**: zero-copy `view str` / `view [u8]` request parsing; compile-time route tree only; SQL/templates statically checked; structured concurrency with request-scoped cancellation; `kardio dev` checks on save and rebuilds only on green.
- **Security/TLS**: default bind is local HTTP (`127.0.0.1`) or a Unix socket behind a proxy; `tls = "direct-dev"` is local dev only; production profile direct TLS or non-loopback plaintext without a proxy warns with patch hint in `check` and is refused by `build` unless explicitly overridden.
- **Runtime/packaging**: release build is a single native binary embedding migrations and static assets; `wasm32-unknown-unknown` builds only handlers whose `needs` are pure.
- **Verification**: `blood check`, `blood test`, and `blood lint` pass on the seed and every generated app; `blood lint` reports 0 findings before a commit.

## Key Decisions

<decisions>
- No ADR-locked decisions from the ingest set (0 ADR documents). Binding design constraints come from `docs/SPEC.md` and `docs/CLI.md` and are captured under Constraints.
</decisions>

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Seed uses concrete `Db.insert_user` / `get_user` ops with `Db.Memory` and `Queue.Inline` layers | Blood 0.0.23 lacks generic CRUD service operations and package-defined derives | ✓ Good — 6 deterministic tests pass; seed is the verified baseline |
| Lower target `@kardio.*` attributes and `@derive(kardio.Table)` in `kardio gen`/`kardio check` instead of placing them in `src/` | Blood 0.0.23 has no package-defined attributes or derives | — Pending |
| Normalize `blood check --json` diagnostics into `schemas/check.schema.json` with stable codes, contract diffs, and patches | Compiler JSON is compiler-native, not Kardio's stable agent contract | — Pending |
| Default to loopback HTTP or a Unix socket behind a proxy; allow direct TLS only for local dev | TLS termination remains proxy-first by operational policy; Blood cryptography itself is trusted via `kardio.Crypto` | — Pending |
| Trust Blood cryptography as Kardio's crypto backend: `kardio.Crypto` is a narrow shareable adapter over `std.crypto` (Argon2id, AES-GCM/ChaCha20-Poly1305, HMAC/HKDF, SHA-2/3, `ct_eq`, CSPRNG/Wipe); no custom crypto; no external-audit/OIDC blocker for local auth/passkeys | Blood 0.0.23 already ships the needed primitives; user decision (2026-12-26) resolves the research report's crypto blocker; TLS proxy boundary and TLS-01/BUILD-03 guards remain unchanged | ✓ Decided — 2026-12-26 |
| Incorporate the 2026 batteries-included research into roadmap phases and docs (`DOCS-01`, auth/authz/security/mail/storage/cache/rate/observability/health/jobs-ops/deploy/API/HUB/ADMIN items, v2 `ECO-*`) | The report found Kardio's application layer largely unspecified and dependent gaps (auth→authz→admin/hub, transactions→outbox→mail/jobs, docs drift); phase mapping keeps dependencies ordered | — Pending |
| Fullstack is the default app mode; `--mode api` generates a JSON-only app | Kardio is positioned as a full-stack framework; both modes share the core so agents get one canonical style per mode | — Pending |
| Add optional `active_record` style over `pkg/sql`, default `mapper`; no lazy loading/callbacks/dynamic finders; migrations stay shared via `kardio db`/`sql.migrate` | Gives Rails-style ergonomics without hidden I/O or two migration paths; Blood 0.0.23 `pkg/sql` already provides table/row/query/tx primitives | — Pending |
| Fullstack views are typed Blood functions over `pkg/html`, not a separate template DSL; SEO is typed page metadata + sitemap/robots/redirects with check diagnostics | Preserves one canonical expression style and static checking; avoids another templating language | — Pending |
| Action Cable-style `kardio.Hub` with memory and PostgreSQL `LISTEN/NOTIFY` adapters; broadcast only via explicit `needs` | Realtime fan-out without adding Redis as required infrastructure; keeps effects explicit and testable | — Pending |
| Reuse `linq` over `pkg/sql` as the single typed query DSL for Phase 4 once pinned; Kardio keeps models, migrations, AR wrappers, `Db.Memory`, and bridges `kardio.Db`/`sql.Db` | `linq` already targets `pkg/sql` with a typed method-chain builder and in-memory operators; avoids writing a second query layer while keeping Kardio's explicit effects and migrations; integration details (pin, bridge, joins/preloads) verified by conformance tests | — Pending |
| Automatic, configurable Alpine.js admin panel before release: auto-discovered `kardio.Table` resources + ActiveAdmin-style widgets/actions/views/config, embedded assets (no Node build), auth/CSRF/masking/audit defaults; research-first and borrow patterns from `sqlx-admin` | Users expect a built-in admin before release; `sqlx-admin` proves schema-aware CRUD, widgets, actions/views and audit on Alpine.js with embedded assets; auto-discovery plus configuration keeps the one-canonical-style promise and avoids a Node toolchain | — Pending |
| Default runtime is one process with sharded `pkg/http` reactors (SO_REUSEPORT) + bounded `PoolTasks` worker pool, synchronous handlers in request scopes, 503 backpressure, graceful drain, first-class SSE/WebSocket, shareable `kardio.Db`/`Queue`/`Hub`; process-per-core deferred to a config/flag mode | Blood 0.0.23 ships `pkg/http` `Exchange`/`WorkerLane.FromPool`/`WorkerPool`/`listen_shards`/`serve_sharded_until`, `SseHub`, WebSocket frame/upgrade helpers, `BoundServer`, and `std.tasks.PoolTasks`, but no async/await or native green threads; threads keep DB pool/hub shared in one process, and shareable services are a compiler requirement | — Pending |
| Ideology: app authors and coding agents write as little code as possible, checked by measured reference tasks | Speed of building apps is the main reason to choose Kardio | Approved by the owner 2026-12-27 |
| A handler's signature is written only in the handler; `app/routes.blood` keeps method, path and handler name and stays the only route table | The generated app states each signature twice today | Approved 2026-12-27; Phase 2 |
| Login code stays in the library; the app ejects single screens. Replaces "`gen auth` scaffolds everything into the app" | Security fixes must arrive with an upgrade, not by editing copied code | Approved 2026-12-27; Phase 6 |
| No SAML in Kardio; an external OIDC broker covers it | XML signature handling keeps producing login bypasses | Approved 2026-12-27 |
| Move to Blood 0.0.24 before Phase 3 | `linq` targets it, and Phase 2 research recommends it | Approved 2026-12-27 |
| Orleans analogue (`Entity`) is a prototype after Phase 3, decided after Phase 7, without a cluster | Its value over a row lock helper plus jobs is unproven | Approved 2026-12-27 |

---

*Last updated: 2026-12-27: ideology and twelve-phase plan. Before that, 2026-12-26 after incorporating the batteries-included research into roadmap phases/docs and deciding to trust Blood cryptography*
