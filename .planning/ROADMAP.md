# Roadmap: Kardio

## Overview

Kardio starts from a tested Blood 0.0.23 seed library (Phase 0, validated) and builds the framework in nine phases: first the `kardio` CLI, agent contract, and fullstack-default / API app modes; then the HTTP router, request/response model, middleware, HTTP hardening/security primitives, crypto adapter, health/logging, and realtime channels; then models with relations/constraints, migrations, transactions/outbox, pagination, and the typed SQL data mapper over Blood's `pkg/sql`; then the optional ActiveRecord-style query layer; then fullstack HTML views, assets, forms/sessions/CSRF, auth/account lifecycle, authorization/scoping, security posture, mail/notifications, storage, cache/rate limits, and SEO; then background jobs/scheduler runtime ops, outbox delivery, seeds/factories/console, deploy/CI/doctor, the check-first dev loop, and single-binary/WASM builds; then the Action Cable-style realtime hub with pub/sub broadcast, reliability/limits, and notifications; then an automatic yet flexibly configurable Alpine.js admin panel with ActiveAdmin-style widgets, actions, views, CSP-safe runtime, ops cards, and research-backed design borrowing from `sqlx-admin`; finally OpenAPI/typed client/agent MCP surfaces, static checks, invariant model checking, benchmarks, and package publication. Fullstack is the default app mode; `--mode api` generates a JSON-only app. Every phase is verified by `blood check`, `blood test`, and `blood lint` on generated apps, and machine-readable output stays on the versioned schemas in `schemas/`.

Research inputs (2026-12-26): [Заимствования у Rails Laravel Phoenix Loco](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) (notes in `research_notes/Заимствования у Rails Laravel Phoenix Loco/`). Phases 2–9 list the relevant research additions; Phase 1 remains as originally planned. Blood cryptography is trusted as the crypto backend via `kardio.Crypto`.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [ ] **Phase 1: CLI and Agent Contract** - Scaffold fullstack-default or API-mode apps, check, generate, introspect, sync, and selectively test Kardio apps through a stable JSON CLI over the Blood compiler.
- [ ] **Phase 2: HTTP, Routing, and Channels** - Serve and test routes, middleware groups, request types, sessions/CSRF, security/HTTP hardening, crypto/health/logging primitives, and SSE/WebSocket channels over `kardio.Http` with a compiled route tree and multi-core runtime.
- [ ] **Phase 3: Models, Migrations, and Database** - Lower models with relations/constraints to typed SQL over `pkg/sql`, shared migrations, transactions/outbox, pagination, seeds/factories, and drift checks across SQLite, PostgreSQL, and `Db.Memory`.
- [ ] **Phase 4: Optional ActiveRecord-Style Query Layer** - Add an opt-in model-centric API and typed query composition with explicit preloads, joins, transactions, pagination, and no lazy loading or callbacks.
- [ ] **Phase 5: Fullstack Views, Assets, Forms, Auth, Security, and SEO** - Render typed server-side HTML views, serve fingerprinted assets, provide forms/sessions/CSRF, auth/account lifecycle, authorization/scoping, crypto/security posture, mail/notifications, storage, cache/rate limits, and typed SEO metadata with check diagnostics.
- [ ] **Phase 6: Jobs, Runtime Ops, Dev Loop, and Build** - Run background jobs/scheduler ops with outbox delivery, seeds/factories/console, deploy/CI/doctor, watch-check development, and ship single-binary or pure-handler WASM builds embedding migrations and fullstack assets.
- [ ] **Phase 7: Realtime Hub and Broadcasts** - Add the Action Cable-style `kardio.Hub` with typed topics/streams, presence, adapters, browser client, reliability/limits, notifications, and model-checked channel state machines.
- [ ] **Phase 8: Automatic Admin Panel** - Ship an automatic yet flexibly configurable Alpine.js admin panel with auto-discovered resources, ActiveAdmin-style widgets/actions/views, auth/CSRF/masking/audit defaults, CSP-safe runtime, ops cards, and research-backed design borrowing from `sqlx-admin`.
- [ ] **Phase 9: Hardening and Ecosystem** - Add OpenAPI/typed client/agent MCP surfaces, cross-cutting static checks, invariant model-checking stories, benchmarks, and package publication.

## Phase Details

### Phase 1: CLI and Agent Contract
**Goal**: A developer or coding agent can scaffold fullstack-default or API-mode Kardio apps, check, generate, introspect, sync, and selectively test them through a stable, machine-readable `kardio` CLI over the Blood compiler.
**Depends on**: Nothing
**Requirements**: CLI-01, CLI-02, CLI-03, CLI-04, CLI-05, CLI-06, CLI-07, CLI-08, CLI-09, MODE-01, MODE-02, MODE-03, EFFECT-01, TLS-01, TEST-01
**Success Criteria** (what must be TRUE):
  1. `kardio new myapp --dry-run --json` previews every planned file and unified diff without writing; `kardio new myapp` defaults to fullstack mode, writes `mode = "fullstack"` to `kardio.toml`, includes `app/views/` and `app/assets/`, and the generated app passes `blood check`, `blood test`, and `blood lint`.
  2. `kardio new api-app --mode api --dry-run --json` plans a JSON-only layout without `app/views/`, `app/assets/`, or SEO artifacts; `kardio map --json` and `kardio routes --json` report the selected mode, and `kardio check` rejects fullstack-only artifacts in an API app with a contract diagnostic.
  3. `kardio check --json` emits schema-versioned diagnostics: an undeclared `needs` service or unhandled failure yields an error with a stable `kardio::...` code, contract diff, hint, and applyable unified-diff patch, exiting 1; a production direct-TLS profile yields a warning with a patch hint.
  4. `kardio gen resource Invoice --fields "title:str,total:u64" --dry-run --json` writes nothing and returns planned files, diffs, `create`/`update`/`skip`, and next commands; a real run writes atomically and refuses to overwrite user-edited generated files without `--force`; in fullstack mode it also scaffolds a view and page metadata while API mode stays JSON-only.
  5. `kardio map --json`, `kardio routes --json`, and `kardio sync --check` expose accurate project data; `sync --check` exits 1 when `SKILLS.md` would change.
  6. `kardio test --changed --json` runs only affected tests and `pkg/verify` invariants, reporting shrunk counterexamples with replay tokens; generated tests and the smoke test run through the deterministic in-memory prelude with no Docker, ports, or network.
**Plans:** 7 plans

Plans:
**Wave 1**
- [ ] 01-01-PLAN.md — CLI contract spine: entrypoint, args/help, errors, JSON/human output

**Wave 2** *(blocked on Wave 1 completion)*
- [ ] 01-02-PLAN.md — Project model, templates, and `kardio new` fullstack/api scaffolding

**Wave 3** *(blocked on Wave 2 completion)*
- [ ] 01-03-PLAN.md — `kardio gen`, manifest protection, declaration parsing and lowering

**Wave 4** *(blocked on Wave 3 completion)*
- [ ] 01-04-PLAN.md — Static analysis: `kardio map`, `kardio routes`, `kardio sync`

**Wave 5** *(blocked on Wave 4 completion)*
- [ ] 01-05-PLAN.md — `kardio check`: diagnostics, needs/fails patches, TLS warnings

**Wave 6** *(blocked on Wave 5 completion)*
- [ ] 01-06-PLAN.md — `kardio test`, `--changed` baseline and dependency-graph selection

**Wave 7** *(blocked on Wave 6 completion)*
- [ ] 01-07-PLAN.md — `pkg/verify` fixture, docs updates, and phase-gate acceptance
**UI hint**: no

### Phase 2: HTTP, Routing, and Channels
**Goal**: Kardio apps serve and test HTTP routes, middleware groups, typed request/response handlers, sessions/CSRF, security/HTTP hardening, crypto/health/logging primitives, and SSE/WebSocket channels over `kardio.Http` with a multi-core sharded-reactor runtime, a compile-time route tree, zero-copy request views, and structured request/connection scopes.
**Depends on**: Phase 1
**Requirements**: HTTP-01, HTTP-02, HTTP-03, HTTP-04, HTTP-05, HTTP-06, HTTP-07, HTTP-08, HTTP-09, HTTP-10, HTTP-11, HTTP-12, HTTP-13, CRYPTO-01, HEALTH-01, OBS-01, RT-01, RT-02, RT-03, DOCS-01
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Laravel `PreventRequestForgery`/origin-aware CSRF, Bandit/Thruster HTTP limits, Blood `std.crypto`, health endpoints, structured logging, Phoenix/Bandit realtime limits; P0 docs reconciliation moved here because Phase 1 was planned before this research.
**Success Criteria** (what must be TRUE):
  1. A generated app exposes HTTP routes declared only in `app/routes.blood`; `kardio check` rejects duplicate routes, handlers without routes, and routes pointing at undeclared actions.
  2. `kardio.Http` serves those routes over `pkg/http` bound to `127.0.0.1` or a Unix socket by default, and `kardio.Http.Memory` exercises the same routes in memory with no Docker, ports, or network.
  3. Handlers receive `kardio.Json<T>` bodies and return `kardio.Created<T>` responses as HTTP 201; invalid payloads return `kardio.ValidationError` naming the field instead of trapping; path params and body slices arrive as borrowed `view` views and no runtime route parser is shipped.
  4. Middleware declared around a route group in `app/routes.blood` applies to every route in that group.
  5. A WebSocket channel handles connect/event/disconnect with per-connection state, is rejected by `kardio check` when `channels` is marked `realtime` and no model spec exists, and cancels scoped child work and in-flight `needs` calls when the connection drops.
  6. The generated server starts with no user bootstrap code: one process runs sharded `pkg/http` reactors (SO_REUSEPORT) plus a bounded `PoolTasks` worker pool, handlers stay synchronous `needs`/`fails` functions in request scopes, overload returns 503 + `Retry-After`, SIGTERM/SIGINT drains within `drain_ms`, SSE uses `Outcome.Sse`/`SseHub` with backpressure, and idle SSE/WebSocket connections do not hold request workers.
  7. `kardio.Db`, `kardio.Queue`, and `kardio.Hub` (and their memory/inline test layers) are shareable services over thread-safe state, and `kardio check` rejects worker-reachable services that are not shareable.
  8. Sessions, flash, and CSRF are explicit request primitives with rotation/revocation, secure cookie flags, and token + `Origin`/`Sec-Fetch-Site` CSRF checks; tests pass deterministically with fixed clock/layers.
  9. HTTP hardening and security defaults hold: header/request-line/body caps with spool/pipe cleanup, idle/write timeouts, compression/inflate limits, HTTP/2/WS limits, CSP nonce/security headers, CORS/trusted proxy/Host/Origin allowlists, and deterministic `fails` → HTTP + problem+json/content negotiation mapping without production stack traces.
  10. `kardio.Crypto` wraps Blood `std.crypto` (Argon2id, CSPRNG, HMAC/HKDF, AEAD, constant-time compare) as a shareable adapter with deterministic test layers; `/health/live`, `/health/ready`, structured request/trace logging with redaction, and typed telemetry events work in memory tests.
  11. Multipart/streaming upload transport and static asset delivery honor size/MIME limits, cancellation cleanup, asset manifest, Range, precompressed variants, and SRI.
  12. Contract docs are reconciled before later generators multiply drift: admin appears in SPEC/CLI/README/templates/root ROADMAP; `kardio.Mail`/`kardio.MailError` are defined; SPEC §4.3 fixes `fails`; `kardio sync` browser-client scope/paths, `[app] base_url`, `[admin]`, capability/profile keys, prod channels adapter, TLS override, and WASM flag naming are consistent; `kardio check` phase/scope behavior is documented; research report is linked from affected docs.
**Plans**: TBD
**UI hint**: no

### Phase 3: Models, Migrations, and Database
**Goal**: Models combine refinement types and `kardio.Table` mapping over Blood's `pkg/sql` primitives into generated typed SQL operations, shared ordered migrations, relations/constraints, transactions/outbox, pagination, seeds/factories, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Depends on**: Phase 2
**Requirements**: MOD-01, MOD-02, MOD-03, MOD-04, MOD-05, MOD-06, MOD-07, DB-01, DB-02, DB-03, DB-04, MIG-01, MIG-02
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Rails/Laravel/Ecto model metadata and migrations, Ecto.Multi/Oban transactional enqueue, Laravel/Phoenix/etc. pagination/model conformance.
**Success Criteria** (what must be TRUE):
  1. A model in `app/models/` using `std.Json` and `kardio.Table(name: "...")` yields generated SQL mapping/schema metadata and concrete per-model typed insert/get/update/query operations built on `pkg/sql` (`sql.Table`, `sql.Row`, query fragments); handlers contain no dynamic SQL.
  2. Invalid refinement input returns `kardio.ValidationError` with the exact field and a patch hint in `kardio check --json`; direct construction traps; no side effects occur on failed validation.
  3. `kardio db migrate`, `kardio db rollback [--to VERSION]`, and `kardio db status --json` apply and revert ordered migrations via `sql.migrate`/`sql.Migration`, and status reports applied/pending plus drift entries (`table`, `model`, `missing_columns`, `extra_columns`).
  4. The same model operations work through SQLite (`pkg/sql` + `bsqlite`) and PostgreSQL (`pkg/pg`) layers, `kardio.Db.Memory` matches them for the documented supported subset in deterministic tests, and `kardio check` reports SQL/schema drift diagnostics.
  5. Model metadata supports relations/FK, indexes/unique constraints, defaults, timestamps, enums, JSON, arrays, and composite keys; migrations support a typed DSL/generator, checksums/`db validate`, `db diff`, squash/baseline, and destructive-migration warnings; admin auto-discovery consumes the same metadata.
  6. Validation returns multiple field errors with stable codes; DB constraint violations map to the same typed `ValidationError` shape without side effects on failure; a shared conformance suite covers metadata/constraints/migrations/validation across SQLite, PostgreSQL, and `Db.Memory`.
  7. `kardio.Db.transaction` works in both data-access styles with enqueue-after-commit defaults and transactional outbox primitives; `Page<T>`/`PageParams` support limit/offset + cursor pagination with max limits and a typed view component.
**Plans**: TBD
**UI hint**: no

### Phase 4: Optional ActiveRecord-Style Query Layer
**Goal**: Apps can opt into `[db] style = "active_record"` for model-centric typed queries over `pkg/sql` and the separate `linq` package as the single typed query DSL once pinned, with explicit joins/preloads/transactions, while `mapper` remains the default and both styles share `kardio.Table` metadata and `kardio db` migrations.
**Depends on**: Phase 3
**Requirements**: AR-01, AR-02, AR-03, AR-04, AR-05, AR-06
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — AR pagination/cursor and transaction/outbox parity with mapper.
**Success Criteria** (what must be TRUE):
  1. `kardio check` accepts exactly one data-access style per app (`mapper` default or `active_record`) and rejects mixed mapper/AR usage with a contract diagnostic; both styles generate typed per-model operations over `pkg/sql` and share `kardio db` migrations and drift checks.
  2. An `active_record` app gets typed `find`, `where`, `order`, `limit`/`offset`, `insert`, `save`, `update`, `delete`, typed comparisons, explicit preloads/joins, and transactions; every DB access remains declared in `needs { kardio.Db }` and errors in `fails`, with no lazy loading, callbacks, observers, or dynamic finders.
  3. Typed filters, pagination, aggregates, joins, preloads, upsert, and `RETURNING` compile to SQL at check/build time and report diagnostics; the raw-SQL escape hatch is explicit and opt-in, and generated operations never emit dynamic SQL.
  4. A shared conformance suite runs the documented operation subset across SQLite, PostgreSQL, and `kardio.Db.Memory`; tests requiring full SQL semantics may use `sql.sqlite.Memory`, and deterministic tests pass with the standard in-memory prelude.
  5. Typed query composition reuses the pinned `linq` package over `pkg/sql` (model columns/rows via `sql.Table`/`sql.Row`), generated model wrappers delegate filters/order/joins/aggregates to `linq`, a `kardio.Db`/`sql.Db` bridge preserves `needs { kardio.Db }` in handlers, and conformance tests cover the integration with no second custom query DSL; `linq` collection ops do not replace `Db.Memory` parity.
  6. Active-record queries integrate `Page<T>`/`PageParams` pagination/cursors and `kardio.Db.transaction`/outbox helpers with typed filters/ordering and the same conformance subset as mapper.
**Plans**: TBD
**UI hint**: no

### Phase 5: Fullstack Views, Assets, Forms, Auth, Security, and SEO
**Goal**: Fullstack apps render server-side HTML through typed Blood views, serve fingerprinted assets, provide explicit form/session/CSRF primitives, auth/account lifecycle, authorization/scoping, security posture, mail/notifications, storage, cache/rate limiting, and ship typed SEO metadata, sitemap/robots generation, redirects, and check diagnostics; API-mode apps remain free of fullstack-only capabilities.
**Depends on**: Phase 2, Phase 3
**Requirements**: WEB-01, WEB-02, WEB-03, SEO-01, SEO-02, SEO-03, CRYPTO-02, SEC-02, SEC-03, SEC-04, AUTH-01, AUTH-02, AUTH-03, AUTH-04, AUTH-05, AUTH-06, AUTHZ-01, AUTHZ-02, AUTHZ-03, MAIL-01, MAIL-02, FILE-01, FILE-02, FILE-03, CACHE-01, CACHE-02, RATE-01, RATE-02
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Rails auth generator/Phoenix `phx.gen.auth`, Laravel Fortify/Sanctum/Passkeys, policy/scopes, mail/storage/cache/rate-limit/security standards (OWASP ASVS, CSP-safe Alpine); Blood cryptography trusted via `kardio.Crypto`.
**Success Criteria** (what must be TRUE):
  1. Fullstack HTML routes return server-rendered HTML from typed Blood view functions in `app/views/` over `pkg/html` safe builders with no separate template DSL; `kardio.Html` responses, layouts, and escaping are type-checked, and view errors are reported by `kardio check` with file/line diagnostics.
  2. Assets in `app/assets/` are content-fingerprinted and served with ETag/Last-Modified/immutable cache headers; forms include CSRF tokens, signed session cookies with flash messages, and validation-error re-rendering through explicit effects.
  3. HTML routes declare typed page metadata (title, description, canonical URL, Open Graph/Twitter, JSON-LD, `lang`, robots directives) emitted deterministically in `<head>`; missing, duplicate, or invalid metadata fails `kardio check --json` with file/field diagnostics.
  4. Fullstack apps generate `sitemap.xml` and `robots.txt` from declared indexable routes, support first-class 301/308 redirects and 404/410 responses, and `kardio check` validates canonical/sitemap consistency; API-mode apps reject view/asset/SEO artifacts.
  5. Auth/account lifecycle works end-to-end through `kardio.Auth` + `kardio.SessionStore` and `kardio gen auth`: register/login/logout, verify/reset/change-password, session list/revoke, rotation on login, hashed one-time tokens, anti-enumeration, and `kardio check` default-deny guard; Blood `std.crypto` Argon2id/CSPRNG/HMAC/AEAD back `kardio.Crypto` (no custom crypto).
  6. Auth extensions work deterministically: TOTP + recovery codes, optional passkeys/WebAuthn verified with Blood crypto and recent-auth rules, hashed API tokens with abilities/expiry, OAuth/OIDC PKCE client flows, magic links/sudo mode, and auth Memory layers/tests.
  7. Authorization is pure typed default-deny policy (`kardio.Authz.require`) with explicit actor/session values, reusable in actions/jobs/hub/admin; typed tenant/ownership scoping is enforced by `kardio check` (unscoped tenant-owned queries fail), with role/permission matrices and diagnostics.
  8. Security posture holds: `kardio check --deploy` fails closed on placeholder secrets, insecure cookies/TLS/proxy config, missing CSP/rate limits on auth, and weak crypto config with patch hints; startup secrets/key rotation/encrypted-field wrapper/redaction work without `std.sys.Env` in handlers; security headers/CSP nonce/CORS/trusted proxy/Host/Origin defaults are enforced.
  9. `kardio.Mail` (`Mail.Memory`/`Mail.Log`/SMTP/API) renders typed HTML+text views with dev mailbox/preview/test assertions and redaction; `kardio.Storage` supports Memory/Local (traversal-safe)/S3, signed URLs, streaming uploads, MIME/magic/size validation, and image variants via queue with MinIO contract tests.
  10. `kardio.Cache` (Memory/InMem/Db) with TTL/tags and `kardio.RateLimit` (fixed/sliding/token bucket, `429 + Retry-After`) work as shareable explicit effects; conditional GET/fragment/response caching respects auth/vary/private responses; auth/upload/API rate-limit defaults are enforced and testable with fixed clock.
**Plans**: TBD
**UI hint**: no

### Phase 6: Jobs, Runtime Ops, Dev Loop, and Build
**Goal**: Background jobs and cron schedules run reliably through a durable retrying queue with operational CLI/UI, outbox delivery, seeds/factories/console, deploy/CI/doctor, `kardio dev` gives a check-first development loop, and `kardio build` ships a single release binary (embedding migrations and fullstack assets) or pure-handler WASM module under the TLS guardrail.
**Depends on**: Phase 5
**Requirements**: JOB-01, JOB-02, JOB-03, JOB-04, JOB-05, JOB-06, JOB-07, JOB-08, MAIL-03, DB-05, CLI-10, HEALTH-02, OBS-02, DEPLOY-01, DEPLOY-02, DEV-01, BUILD-01, BUILD-02, BUILD-03
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Horizon/Oban/Solid Queue job ops, Rails 8.1 continuations/local CI, Loco `doctor`/seeds/fixtures/console, OTel propagation, Docker/systemd/Caddy/SRI deployment.
**Success Criteria** (what must be TRUE):
  1. Jobs in `app/jobs/` declare queue, retries, and `needs`/`fails`; `kardio check` rejects a job whose queue is not declared in `kardio.toml` and cron schedules that are invalid or target unknown jobs.
  2. `kardio.Queue` runs jobs with retries/backoff through its persistent layer over `pkg/schedule`, while `kardio.Queue.Inline` runs them inline in tests with deterministic results.
  3. `kardio dev` runs `blood check` on every save for fast feedback, only rebuilds and restarts when the check is green, and prints the TLS boundary warning when a production profile requests direct TLS.
  4. `kardio build --release` produces a single native binary embedding migrations and fingerprinted fullstack assets; `--target wasm32` produces a compact `.wasm` module for handlers whose `needs` are pure only; production direct-TLS builds are refused without an explicit override.
  5. Worker/scheduler ops work through `kardio worker`/`schedule`/`jobs`: durable DB queue default, failed-job table, retries/backoff/timeout/heartbeat, concurrency caps, pause/resume/cancel/requeue/purge, DB leader lock for cron, and continuations/checkpoints compatible with `drain_ms`; unique/idempotency/routing and deterministic ForegroundBlocking tests hold.
  6. Outbox/enqueue-after-commit makes DB writes plus Queue/Mail/Hub side effects atomic with at-least-once delivery/dedupe; queued mail retries with per-adapter limits and failure visibility; job ops expose metrics snapshots, long-wait alerts, admin replay, and test helpers.
  7. `kardio db seed [--reset]` idempotent seeds/factories/fixtures run deterministically; `kardio console`/`run`/`eval` use real app layers/profiles with read-only/JSON modes and no ambient globals.
  8. `kardio ci` runs the local pipeline (`check`/`test --changed`/lint/drift/security audit/seed-smoke); deploy artifacts include non-root multi-stage Dockerfile, systemd/Caddy/nginx examples, separate migrate command (no auto-migrate on boot), asset manifest/SRI, reproducible builds, and zero-downtime/rollback recipe for future process mode; `kardio doctor` validates config/DB/migrations/connectivity/deploy preflight with stable JSON; OTel export/trace propagation works across HTTP/jobs/mail/hub.
**Plans**: TBD
**UI hint**: no

### Phase 7: Realtime Hub and Broadcasts
**Goal**: Kardio provides an Action Cable-style realtime hub: typed topics/streams, subscriptions, broadcasts from actions/jobs/channels, presence and authorization, memory and PostgreSQL adapters, reliability limits/catch-up, notifications, a generated browser client, and model-checked channel/hub state machines.
**Depends on**: Phase 2, Phase 6
**Requirements**: HUB-01, HUB-02, HUB-03, HUB-04, HUB-05, NOTIF-01
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Phoenix Channels/Presence security lessons, Solid Cable/Postgres NOTIFY at-most-once and 8 KB limits, Reverb lifecycle, Laravel Notifications.
**Success Criteria** (what must be TRUE):
  1. `kardio.Hub` exposes typed topics/streams with subscribe/unsubscribe/broadcast; channels, actions, and jobs broadcast only through explicit `needs { kardio.Hub }` with errors in `fails`, and `kardio check` rejects undeclared hub usage.
  2. `kardio.Hub.Memory` behaves deterministically in tests and `kardio.Hub.Postgres` broadcasts across processes via PostgreSQL `LISTEN/NOTIFY`, selected in `kardio.toml`, with the same typed API and no Redis dependency.
  3. Subscriptions support presence, authorization hooks on subscribe/broadcast, slow-consumer backpressure, message-size limits, and cancellation on disconnect, with typed errors in `fails`.
  4. The generated browser ES-module client matches declared streams (reconnect, heartbeat, typed payloads), `pkg/verify` specs cover hub/channel state machines, and `kardio check` rejects realtime declarations without a model spec and `kardio test` runs those specs.
  5. Realtime reliability/limits hold: catch-up cursors (`Last-Event-ID`/`last_seen_id`), outbox-backed critical events, per-transport/topic/fan-out/message limits, presence-key sanitization, serialize-before-broadcast, and reconnect/heartbeat tests.
  6. Typed `Notification` delivers `db`/`hub`/`mail` channels via queue with read/unread state and action links; other transports stay optional packages.
**Plans**: TBD
**UI hint**: no

### Phase 8: Automatic Admin Panel
**Goal**: Kardio ships an automatic yet flexibly configurable, Alpine.js-powered admin panel before release: resources are auto-discovered from `kardio.Table` models, migrations, and database schema, customized through an ActiveAdmin-style configuration DSL with custom widgets, actions, and views, secured by default (auth, CSRF, masking, audit), and embedded in the single binary without a Node.js toolchain — grounded in prior research and borrowing patterns from `sqlx-admin`.
**Depends on**: Phase 3, Phase 5, Phase 6
**Requirements**: ADMIN-01, ADMIN-02, ADMIN-03, ADMIN-04, ADMIN-05, ADMIN-06, ADMIN-07, ADMIN-08, OBS-03
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Django/ActiveAdmin/Nova patterns, Alpine CSP build, keyed DOM ownership, form UX, ops cards (Telescope/Pulse/LiveDashboard), audit in same transaction.
**Success Criteria** (what must be TRUE):
  1. A research/design artifact (ADMIN-01) compares ActiveAdmin, Django Admin, Administrate, Filament/Nova-style analogues, and `sqlx-admin`, and fixes the resource auto-discovery contract, configuration DSL, Alpine.js extension points (widgets/actions/views), security defaults, and what is borrowed from `sqlx-admin` (license-compatible).
  2. In a fullstack app with `kardio.Table` models, the admin automatically lists, opens, creates, edits, and deletes records with pagination, sorting, search, filters, typed inputs (FK combobox, tri-state nullable, enums, timestamps, JSON), and field-level validation errors — without per-resource boilerplate.
  3. Resource configuration can override labels/columns/ordering/filters/scopes/field and cell renderers/read-only/masking, and register custom dashboards/widgets (cards, counters, tables, accessible charts), custom pages/views, and row/member/bulk actions (including two-step danger actions) using embedded Alpine.js assets with no Node.js build step.
  4. Security defaults hold: unauthenticated or unauthorized requests are denied, every mutation enforces CSRF, masked/read-only fields reject writes, identifiers are schema-allowlisted with bound values, and every mutation records an attributed before/after audit entry in the same transaction; `kardio check` reports missing auth guards and unsafe admin configuration.
  5. `kardio.toml`/`app/admin/` config and `kardio new`/`kardio gen` scaffolds wire admin resources/widgets/examples; `kardio map --json` and `kardio sync` reflect admin resources/widgets/actions; API-mode apps reject admin artifacts; `kardio build --release` embeds admin assets; admin behavior tests run deterministically in memory with no Docker, ports, or network and a fullstack app with admin passes `blood check`, `blood test`, and `blood lint`.
  6. Admin runtime hardening holds: Alpine CSP build (`@alpinejs/csp` + `Alpine.data`, no `unsafe-eval`), keyed lists with stable IDs, touched-field validation UX, loading/disabled submits, passwords never re-rendered, jobs/mail/metrics cards, audit in the same transaction, asset manifest/SRI, and CSP checks.
  7. `kardio.Debug` development observability ring buffer/admin cards show recent requests, exceptions, job/mail failures, hub metrics, and slow queries with redaction; production defaults are off unless configured.
**Plans**: TBD
**UI hint**: yes

### Phase 9: Hardening and Ecosystem
**Goal**: Kardio is hardened and released: OpenAPI/typed client/agent MCP surfaces exist; cross-cutting static checks cover views, SQL/schema, SEO, and effects; model-checking stories cover channels/hub and core domain invariants; benchmarks establish performance and size baselines; and the framework is published as a Blood package and listed in HOL.
**Depends on**: Phase 8
**Requirements**: HARD-01, HARD-02, HARD-03, HARD-04, API-01, API-02, CLI-11
**Research inputs**: [research report](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) — Laravel Boost MCP/Wayfinder/Phoenix AGENTS.md, OpenAPI 3.1/typed TS client, read-only query CLI, `llms.txt`, benchmarks/publish.
**Success Criteria** (what must be TRUE):
  1. View/template diagnostics, SQL/schema checks, SEO metadata validation, and realtime declaration checks are integrated across `kardio check`/`kardio build` and reported with file/line locations.
  2. `pkg/verify` model-checking stories cover channel/hub state machines and pagination, billing, and permissions invariants, and `kardio test` executes them.
  3. A benchmark suite measures and reports zero-copy request parsing, check-loop latency, and release binary size.
  4. Kardio is published as a Blood package and listed in HOL.
  5. Compile-time OpenAPI 3.1 (`kardio openapi`), problem+json schemas, JSON/HTML/Markdown content negotiation, versioned snapshots, and `kardio gen client ts` typed TypeScript client align with declared routes/channels/streams.
  6. Agent surface ships: read-only `kardio mcp` server over `map`/`check`/`routes`/`db status`/`query`/`explain`/traces, `kardio query --read-only --json` (`schema`/`models`/`explain`/pagination), and generated `AGENTS.md`/`CLAUDE.md` stubs plus `llms.txt`.
**Plans**: TBD
**UI hint**: no

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8 → 9

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. CLI and Agent Contract | 0/0 | Not started | - |
| 2. HTTP, Routing, and Channels | 0/0 | Not started | - |
| 3. Models, Migrations, and Database | 0/0 | Not started | - |
| 4. Optional ActiveRecord-Style Query Layer | 0/0 | Not started | - |
| 5. Fullstack Views, Assets, Forms, Auth, Security, and SEO | 0/0 | Not started | - |
| 6. Jobs, Runtime Ops, Dev Loop, and Build | 0/0 | Not started | - |
| 7. Realtime Hub and Broadcasts | 0/0 | Not started | - |
| 8. Automatic Admin Panel | 0/0 | Not started | - |
| 9. Hardening and Ecosystem | 0/0 | Not started | - |
