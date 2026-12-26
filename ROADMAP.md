# Roadmap

Status: **WIP**. Order may change as Blood's pre-1.0 compiler evolves.

Detailed GSD roadmap with requirement IDs, dependencies, research links, and success criteria:
[`.planning/ROADMAP.md`](.planning/ROADMAP.md). Requirements:
[`.planning/REQUIREMENTS.md`](.planning/REQUIREMENTS.md).

## Phase 0 — Seed (done)

- [x] Blood library package `kardio` (`package.blood`, namespace `kardio`).
- [x] `Email` refinement (`where`) plus `parse_email` validation boundary.
- [x] Domain errors: `ValidationError`, `DbError`, `QueueError`, `Created<T>`.
- [x] `kardio.Db` service + `Db.Memory` layer; `kardio.Queue` service + `Queue.Inline` layer.
- [x] `create_user` action with explicit `needs` / `fails`.
- [x] Deterministic in-memory integration tests via `provide`.
- [x] Architecture spec, CLI contract, JSON schemas, app templates, implementation notes.

## Phase 1 — `kardio` CLI and agent contract (done)

- [x] `kardio new`, `kardio sync`, `kardio check`, `kardio routes`, `kardio map` over `blood` compiler.
- [x] Stable `check.schema.json` output with contract diffs and patch hints.
- [x] `kardio gen ... --dry-run --json` for action/model/job/channel/resource.
- [x] `kardio test --changed --json` with selective runs and `pkg/verify` replay tokens.
- [x] Production TLS guardrail in `check`; `build` guardrail planned (Phase 7).

Every phase follows one idea: the author of an app, a person or an AI coding agent, writes as little
code as possible. See [Principles](README.md#principles).

## Phase 2 — HTTP, routing, channels, and security primitives

- [ ] `kardio.Http` service and `kardio.Http.Memory` test adapter over `pkg/http`.
- [ ] Compiled route tree from `app/routes.blood`; zero-copy `view` request slices.
- [ ] A handler signature written once: `app/routes.blood` names only method, path and handler.
- [ ] Blood 0.0.24 before Phase 3.
- [ ] Middleware groups; `kardio.Json<T>` / `kardio.Created<T>` wrappers; SSE/WebSocket route kinds.
- [ ] Sessions/flash/CSRF, HTTP hardening limits, security headers/CSP/CORS/trusted proxy, deterministic `fails` → HTTP/problem+json.
- [ ] `kardio.Crypto` adapter over Blood `std.crypto`; `/health/live|ready`; structured logs/telemetry core.
- [ ] Sharded reactor + bounded worker pool runtime, structured request/connection scopes, cancellation.
- [ ] Contract docs reconciliation (`DOCS-01`) started from this phase.

## Phase 3 — Models, migrations, database, transactions

- [ ] `kardio.Table` codegen: SQL mapping, relations/FK/indexes/enums/JSON/composite keys, typed ops.
- [ ] Multi-error validation + DB constraint mapping; migration DSL/checksums/`db validate|diff|squash`.
- [ ] `kardio.Db.transaction` in both styles, enqueue-after-commit/outbox, `Page<T>`/`PageParams` pagination.
- [ ] One call that locks a row, applies a function and saves it.
- [ ] `kardio db migrate|rollback|status|seed`; SQLite/PostgreSQL layers; `Db.Memory` parity; schema drift.

## Phase 4 — Optional ActiveRecord-style query layer

- [ ] Opt-in `[db] style = "active_record"` with typed queries, explicit preloads/joins, transactions, pagination.
- [ ] Typed query DSL reuses pinned [`linq`](https://github.com/dzmitrys-dev/linq-blood-lang) (optional, recommended) over `pkg/sql` with `kardio.Db`/`sql.Db` bridge.
- [ ] Shared conformance suite across SQLite/PostgreSQL/memory; no lazy loading/callbacks/dynamic finders.

## Phase 5 — Fullstack views, assets, forms, mail, security, SEO

- [ ] Typed Blood HTML views over `pkg/html`, fingerprinted assets, forms/sessions/CSRF, typed SEO.
- [ ] Security preflight (`check --deploy`/doctor), secrets/key rotation, encrypted fields, headers/CSP defaults.
- [ ] `kardio explain`: which convention applies, where it comes from, how to override it.
- [ ] `kardio.Mail`, `kardio.Storage`/uploads/signed URLs, `kardio.Cache`, `kardio.RateLimit`.

## Phase 6 — Login and access rules (optional modules, recommended)

- [ ] `kardio gen auth`: login, registration, reset and sessions served by the library; `--eject` moves one screen into the app.
- [ ] Google, GitHub and any OIDC provider from `kardio.toml`; company SSO over OIDC, SAML through an external broker.
- [ ] TOTP, recovery codes, API tokens, magic links; passkeys once ES256 is proven.
- [ ] Access rules: one Blood function checks a record and filters a list; default deny; `kardio map` shows who can do what.

## Phase 7 — Jobs, runtime ops, deploy, dev loop, build

- [ ] `kardio.Queue` durable DB layer + `kardio worker`/`schedule`/`jobs` ops (failed jobs, retries, timeouts, pause/resume, leader cron, continuations).
- [ ] PostgreSQL and SQLite backends behind one API; a job is one function in one file.
- [ ] Unique/idempotency/routing, outbox delivery, queued mail, job ops metrics/admin replay.
- [ ] Seeds/factories, `kardio console`/`run`/`eval`, `kardio doctor`, OTel/trace propagation.
- [ ] `kardio ci`, deploy artifacts (non-root Docker/systemd/Caddy, migrate step, SRI, reproducible builds), zero-downtime recipe.
- [ ] `kardio dev` check-first loop; `kardio build --release` single binary / WASM pure handlers.

## Phase 8 — Redis, events, and message brokers (optional modules)

- [ ] Redis/Valkey job backend that passes the same tests as PostgreSQL and SQLite.
- [ ] `kardio.Events`: typed publish and consume, outbox, dead letters, without a broker over the app database.
- [ ] RabbitMQ, then Kafka; others follow demand.

## Phase 9 — Realtime hub and notifications

- [ ] Action Cable-style `kardio.Hub` with typed topics/streams, presence, authorization, memory/Postgres adapters.
- [ ] Reliability/limits: catch-up cursors, outbox, per-transport/topic/message limits, presence sanitization, reconnect/heartbeat.
- [ ] Typed notifications over db/hub/mail via queue; generated browser client and `pkg/verify` state-machine specs.

## Phase 10 — Automatic admin panel

- [ ] Auto-discovered `kardio.Table` resources, ActiveAdmin-style widgets/actions/views/config, embedded Alpine.js.
- [ ] Auth/authz default-deny, CSRF, allowlisted identifiers/bound values, masking/read-only, audit in same transaction.
- [ ] Alpine CSP build (`@alpinejs/csp`), keyed lists, touched-field form UX, jobs/mail/metrics cards, `kardio.Debug` panel.

## Phase 11 — Microservices (optional module)

- [ ] Move a module to its own process with one line in `kardio.toml`.
- [ ] Generated client and server side; deadlines, retries, tracing; network errors visible in `fails`.
- [ ] `kardio dev` in one process or split; contract checks against the main branch.

## Phase 12 — Hardening, API, agent surfaces, ecosystem

- [ ] OpenAPI 3.1, problem+json/content negotiation, `kardio gen client ts`, read-only `kardio query --json`, `kardio mcp`, `AGENTS.md`/`llms.txt`.
- [ ] Cross-cutting static checks, `pkg/verify` invariant stories, security/deploy audits.
- [ ] Benchmark suite (zero-copy parsing, check loop, binary size).
- [ ] Reference tasks measure how much code an app author writes; CI blocks growth.
- [ ] Package publish and HOL listing.

## v2 / deferred

- [ ] `Entity`, a record that handles one request at a time (Orleans analogue): prototype after Phase 3, decision after Phase 7.
- [ ] Process-per-core `[server] processes` mode (`PROC-01`).
- [ ] Optional ecosystem packages (`ECO-01`..`ECO-05`): AI/vector/search, typed i18n, feature flags, enterprise identity, media pipeline/job DAG UI.
- [ ] Production direct TLS without proxy (`SEC-01`), additional DB drivers (`DBX-01`), native `@kardio.*` attributes (`GEN-01`).
