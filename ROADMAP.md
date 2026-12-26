# Roadmap

Status: **WIP**. Order may change as Blood's pre-1.0 compiler evolves.

Detailed GSD roadmap with requirement IDs, dependencies, research links, and success criteria:
[`.planning/ROADMAP.md`](.planning/ROADMAP.md). Requirements:
[`.planning/REQUIREMENTS.md`](.planning/REQUIREMENTS.md). The 2026 batteries-included research that
shaped phases 2–9: [`reports/Заимствования у Rails Laravel Phoenix Loco.md`](reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md).

## Phase 0 — Seed (done)

- [x] Blood library package `kardio` (`package.blood`, namespace `kardio`).
- [x] `Email` refinement (`where`) plus `parse_email` validation boundary.
- [x] Domain errors: `ValidationError`, `DbError`, `QueueError`, `Created<T>`.
- [x] `kardio.Db` service + `Db.Memory` layer; `kardio.Queue` service + `Queue.Inline` layer.
- [x] `create_user` action with explicit `needs` / `fails`.
- [x] Deterministic in-memory integration tests via `provide`.
- [x] Architecture spec, CLI contract, JSON schemas, app templates, implementation notes.

## Phase 1 — `kardio` CLI and agent contract (in progress)

- [x] `kardio new`, `kardio sync`, `kardio check`, `kardio routes`, `kardio map` over `blood` compiler.
- [ ] Stable `check.schema.json` output with contract diffs and patch hints.
- [x] `kardio gen ... --dry-run --json` for action/model/job/channel/resource.
- [ ] `kardio test --changed --json` with selective runs and `pkg/verify` replay tokens.
- [ ] Production TLS guardrail in `check` and `build`.

## Phase 2 — HTTP, routing, channels, and security primitives

- [ ] `kardio.Http` service and `kardio.Http.Memory` test adapter over `pkg/http`.
- [ ] Compiled route tree from `app/routes.blood`; zero-copy `view` request slices.
- [ ] Middleware groups; `kardio.Json<T>` / `kardio.Created<T>` wrappers; SSE/WebSocket route kinds.
- [ ] Sessions/flash/CSRF, HTTP hardening limits, security headers/CSP/CORS/trusted proxy, deterministic `fails` → HTTP/problem+json.
- [ ] `kardio.Crypto` adapter over Blood `std.crypto`; `/health/live|ready`; structured logs/telemetry core.
- [ ] Sharded reactor + bounded worker pool runtime, structured request/connection scopes, cancellation.
- [ ] Contract docs reconciliation (`DOCS-01`) started from this phase.

## Phase 3 — Models, migrations, database, transactions

- [ ] `kardio.Table` codegen: SQL mapping, relations/FK/indexes/enums/JSON/composite keys, typed ops.
- [ ] Multi-error validation + DB constraint mapping; migration DSL/checksums/`db validate|diff|squash`.
- [ ] `kardio.Db.transaction` in both styles, enqueue-after-commit/outbox, `Page<T>`/`PageParams` pagination.
- [ ] `kardio db migrate|rollback|status|seed`; SQLite/PostgreSQL layers; `Db.Memory` parity; schema drift.

## Phase 4 — Optional ActiveRecord-style query layer

- [ ] Opt-in `[db] style = "active_record"` with typed queries, explicit preloads/joins, transactions, pagination.
- [ ] Typed query DSL reuses pinned `linq` over `pkg/sql` with `kardio.Db`/`sql.Db` bridge.
- [ ] Shared conformance suite across SQLite/PostgreSQL/memory; no lazy loading/callbacks/dynamic finders.

## Phase 5 — Fullstack views, assets, forms, auth, security, SEO

- [ ] Typed Blood HTML views over `pkg/html`, fingerprinted assets, forms/sessions/CSRF, typed SEO.
- [ ] `kardio.Auth`/`SessionStore`/`Crypto`, `kardio gen auth`, 2FA/passkeys/API tokens/OAuth PKCE over Blood crypto.
- [ ] `kardio.Authz` typed default-deny policies + tenant/ownership scoping enforced by `kardio check`.
- [ ] Security preflight (`check --deploy`/doctor), secrets/key rotation, encrypted fields, headers/CSP defaults.
- [ ] `kardio.Mail`/notifications, `kardio.Storage`/uploads/signed URLs, `kardio.Cache`, `kardio.RateLimit`.

## Phase 6 — Jobs, runtime ops, deploy, dev loop, build

- [ ] `kardio.Queue` durable DB layer + `kardio worker`/`schedule`/`jobs` ops (failed jobs, retries, timeouts, pause/resume, leader cron, continuations).
- [ ] Unique/idempotency/routing, outbox delivery, queued mail, job ops metrics/admin replay.
- [ ] Seeds/factories, `kardio console`/`run`/`eval`, `kardio doctor`, OTel/trace propagation.
- [ ] `kardio ci`, deploy artifacts (non-root Docker/systemd/Caddy, migrate step, SRI, reproducible builds), zero-downtime recipe.
- [ ] `kardio dev` check-first loop; `kardio build --release` single binary / WASM pure handlers.

## Phase 7 — Realtime hub and notifications

- [ ] Action Cable-style `kardio.Hub` with typed topics/streams, presence, authorization, memory/Postgres adapters.
- [ ] Reliability/limits: catch-up cursors, outbox, per-transport/topic/message limits, presence sanitization, reconnect/heartbeat.
- [ ] Typed notifications over db/hub/mail via queue; generated browser client and `pkg/verify` state-machine specs.

## Phase 8 — Automatic admin panel

- [ ] Auto-discovered `kardio.Table` resources, ActiveAdmin-style widgets/actions/views/config, embedded Alpine.js.
- [ ] Auth/authz default-deny, CSRF, allowlisted identifiers/bound values, masking/read-only, audit in same transaction.
- [ ] Alpine CSP build (`@alpinejs/csp`), keyed lists, touched-field form UX, jobs/mail/metrics cards, `kardio.Debug` panel.

## Phase 9 — Hardening, API, agent surfaces, ecosystem

- [ ] OpenAPI 3.1, problem+json/content negotiation, `kardio gen client ts`, read-only `kardio query --json`, `kardio mcp`, `AGENTS.md`/`llms.txt`.
- [ ] Cross-cutting static checks, `pkg/verify` invariant stories, security/deploy audits.
- [ ] Benchmark suite (zero-copy parsing, check loop, binary size).
- [ ] Package publish and HOL listing.

## v2 / deferred

- [ ] Process-per-core `[server] processes` mode (`PROC-01`).
- [ ] Optional ecosystem packages (`ECO-01`..`ECO-05`): AI/vector/search, typed i18n, feature flags, enterprise identity, media pipeline/job DAG UI.
- [ ] Production direct TLS without proxy (`SEC-01`), additional DB drivers (`DBX-01`), native `@kardio.*` attributes (`GEN-01`).
