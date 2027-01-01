# Roadmap

Status: **WIP**. Order may change as Blood's pre-1.0 compiler evolves. Phases 8 and 11 come last, after Phase 13.

Detailed GSD roadmap with requirement IDs, dependencies, research links, and success criteria:
[`.planning/ROADMAP.md`](.planning/ROADMAP.md). Requirements:
[`.planning/REQUIREMENTS.md`](.planning/REQUIREMENTS.md). Research notes behind the design:
[`docs/research/README.md`](docs/research/README.md); the DX-01 ideology rationale is in
[`docs/research/magic-and-performance.md`](docs/research/magic-and-performance.md).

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

- [x] `kardio.Http` service and `kardio.Http.Memory` test adapter over `pkg/http`.
- [x] Compiled route tree from `app/routes.blood`; zero-copy `view` request slices.
- [x] A handler signature written once (`DX-01`): `get "/users/:id" => get_user`, `post "/users" => create_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`; `app/routes.blood` names only method/kind, path and handler; legacy `@kardio.<verb>`/`@kardio.channel`/`@kardio.stream` declarations error with a verified patch.
- [x] Blood 0.0.25 before Phase 3 (`TOOL-01`), 0.0.26 after it.
- [x] Middleware groups (`app/middleware/`, declaration order), `kardio.Json<T>` / `kardio.Created<T>` wrappers, SSE/WebSocket route kinds (`app/channels/`), `kardio.Startup`/`app/startup.blood`, generated runtime under `app/generated/`.
- [x] Phase 2 config keys: `[app] base_url`, `[server] runtime = "generated" | "custom"`, `allowed_hosts`/`allowed_origins`/`trusted_proxy_cidrs`, `[server.limits]` safe defaults, `[security] crypto = "live"` and `secret_refs` (`env:VAR`/`file:/path`; prod `KARDIO_SECRET_KEY`), `[channels] mode = "basic" | "realtime"` with production `channels.adapter = "postgres"`, `[admin]`, `[capabilities]`, `[profiles.<profile>]` overrides.
- [x] Sessions/flash/CSRF, HTTP hardening limits, security headers/CSP/CORS/trusted proxy/Host/Origin, deterministic `fails` → HTTP/problem+json, scope-aware `kardio check` (warnings exit 0; `--deploy` fails closed on insecure prod defaults).
- [x] `kardio.Crypto` adapter over Blood `std.crypto`; `/health/live|ready` built-ins with a `builtin: true` marker; structured logs/telemetry core.
- [x] Sharded reactor + bounded worker pool runtime, structured request/connection scopes, cancellation.
- [x] Contract docs reconciliation (`DOCS-01`): admin contract (`[admin]`, `app/admin/`, Phase 10), `kardio.Mail`/`kardio.MailError` (Phase 5), SPEC §4.3 `fails`, `kardio sync` browser client (`app/assets/kardio-client.js`, Phase 9), `base_url`, capability/profile keys, `--allow-direct-tls`, `--target wasm32`, scope-aware `check`, research links.

Phase 2 is implemented and accepted on Blood 0.0.25: repo, verify fixture and generated-app workspace fixture pass check/test/lint with 0 lint findings. CI builds a new app, sends it requests and stops it with SIGTERM. A check behind a real proxy is planned for Phase 7, and the open defects for Phase 2.1; `kardio dev`/`build`/database commands stay planned.

## Phase 2.1 — CLI output and questions

- [x] Printed blocks and questions over `pkg/tui`; plain text for pipes and CI, `--json` for agents, never a question without a terminal.

## Phase 2.2 — Releases and upgrades

- [x] An app names the layers of its own services once and starts.
- [x] The demo of the site starts like a new app, and the home page shows a real request and response.
- [x] Each app records the Kardio version that made it.
- [x] `kardio upgrade`: plan, apply one version step, verify. The old templates that a merge of your edits needs come with the next release (Phase 4).
- [x] `[app] defaults` keeps the behavior of a version until you raise it.
- [x] Deprecation warnings with a removal version and date; warnings for unknown keys in `kardio.toml`.
- [x] CI upgrades an app of the previous release. What can break: [STABILITY.md](STABILITY.md).

## Phase 3 — Models, migrations, database, transactions

> Done. A review after the phase found defects in the layers and the generator; they are fixed and tested on
> memory, SQLite and PostgreSQL. What differs between the databases is in
> [`docs/IMPLEMENTATION-NOTES.md`](docs/IMPLEMENTATION-NOTES.md).

- [x] Models: columns, indexes, foreign keys, enums, JSON, lists and composite keys; typed insert, get, update, delete and query.
- [x] All errors of an input at once; a unique value that is taken names its field.
- [x] `kardio.Db.transaction`, an outbox table written with the data, `Page<T>` with signed cursors.
- [x] One call that locks a row, applies a function and saves it.
- [x] `kardio db migrate|rollback|status|validate|diff|squash` for SQLite and PostgreSQL; schema drift.
- [x] Time limits for statements, locks and transactions.
- [ ] Later: relations in queries (Phase 4), the page component (Phase 5), the outbox worker (Phase 7).

## Phase 3.1 — Local development

- [x] `kardio dev plan`, `status`, `logs`, `stop`, `reset` and `prune`, with separate data, ports and passwords for every project and worktree.
- [x] Refused in production: `kardio gen deploy` (Phase 7) writes ordinary systemd files there instead.
- [x] The profile from `KARDIO_PROFILE`; events on stdout.
- [x] Every other framework setting from the environment, also `PORT` and `DATABASE_URL`; a log level.

## Phase 3.2 — Production foundations

- [x] `kardio.Crypto` over AWS-LC through Blood's `crypto.Crypto`; values made earlier still verify.
- [x] Pool size and `direct_url` in `[db]`; migrations that are safe to start twice; time limits that hold behind a connection pooler.
- [x] `kardio check --deploy` refuses an app that would start in `dev` or only answers to a loopback host.
- [x] A production start refuses the same.

## Phase 3.3 — One command starts the app; seeds and console

- [x] `kardio dev` starts the app and its missing database (Docker or Podman), checks on every save, and restarts the app when the check is green.
- [x] Each result appears at once; a failed check keeps the last working app running.
- [x] `kardio dev --tui`: one screen for check, server, database, worker and log.
- [x] Seeds and factories for your own models; `kardio console`/`run`/`eval` that can use your models and services.

## Phase 4 — Optional ActiveRecord-style query layer

- [ ] Opt-in `[db] style = "active_record"` with typed queries, explicit preloads/joins, transactions, pagination.
- [ ] Typed query DSL reuses pinned [`linq`](https://github.com/dzmitrys-dev/linq-blood-lang) (optional, recommended) over `pkg/sql` with `kardio.Db`/`sql.Db` bridge.
- [ ] Shared conformance suite across SQLite/PostgreSQL/memory; no lazy loading/callbacks/dynamic finders.

## Phase 5 — Views, forms, components, SEO

- [ ] Pages are typed Blood functions over `pkg/html`; `kardio gen resource` writes list, show and form pages, and they work without JavaScript.
- [ ] Inputs and errors come from the model; `kardio gen field` needs no view edit. One component at a time can be ejected.
- [ ] Fingerprinted assets, sessions and CSRF in forms, typed page metadata, sitemap; the return type picks server, static or client rendering.
- [ ] One file per language for all visible text.
- [ ] An error page in development: source, request, SQL and a suggested fix.
- [ ] `kardio explain`: which convention applies, where it comes from, how to override it.

## Phase 5.1 — Interactivity and drop-in JavaScript

- [ ] Links and forms update a region of the page through the same routes: search, filters, live validation, dialogs, sorting.
- [ ] Web components, islands (React, Vue, Svelte) and any JavaScript module from local files, under a strict CSP.
- [ ] Tests in a real browser, as an opt-in lane.

## Phase 5.2 — Mail, storage, cache, limits

- [ ] Security preflight (`check --deploy`/doctor), secrets/key rotation, encrypted fields, headers/CSP defaults.
- [ ] `kardio.Mail` (typed `MailMessage`/`kardio.MailError`), `kardio.Storage`/uploads/signed URLs, `kardio.Cache`, `kardio.RateLimit`.
- [ ] Client for outside APIs with timeouts and retry budget, typed app settings, idempotency keys, one cache load per key.

## Phase 6 — Login and access rules (optional modules, recommended)

- [ ] `kardio gen auth`: login, registration, reset and sessions served by the library; `--eject` moves one screen into the app.
- [ ] Google, GitHub and any OIDC provider from `kardio.toml`; company SSO over OIDC, SAML through an external broker.
- [ ] TOTP, recovery codes, API tokens, magic links; passkeys once ES256 is proven.
- [ ] Access rules: one Blood function checks a record and filters a list; default deny; `kardio map` shows who can do what.
- [ ] Optional teams with invitations and roles.

## Phase 7 — Jobs, runtime ops, deploy, dev loop, build

- [ ] `kardio.Queue` durable DB layer + `kardio worker`/`schedule`/`jobs` ops (failed jobs, retries, timeouts, pause/resume, leader cron, continuations).
- [ ] PostgreSQL and SQLite backends behind one API; a job is one function in one file.
- [ ] Unique/idempotency/routing, outbox delivery, queued mail, job ops metrics/admin replay.
- [ ] `kardio doctor`, OTel export/trace propagation.
- [ ] `kardio ci`, deploy artifacts (non-root Docker/systemd/Caddy, migrate step, SRI, reproducible builds), zero-downtime recipe; `kardio build --release --allow-direct-tls` is the explicit direct-TLS override.
- [ ] `kardio build --release` single binary / pure-handler WASM via `--target wasm32` (artifact `wasm32-unknown-unknown`).
- [ ] Webhooks in both directions, feature flags, metrics, error reports, one-off data tasks, `kardio gen deploy`.
- [ ] `kardio check --deploy` says whether your stack needs a connection pooler, and why.
- [ ] A tutorial from an empty folder to a deployed app, with backup and restore.

## Phase 7.1 — Load and failure

- [ ] First load numbers, with the script, the hardware and the raw data.
- [ ] Overload, slow clients, a slow or absent database, hours of load, and restarts behind Caddy and nginx.
- [ ] Published results with raw data; CI blocks growth of instructions and allocations.

## Phase 8 — Redis, events, and message brokers (optional modules)

- [ ] Redis/Valkey job backend that passes the same tests as PostgreSQL and SQLite.
- [ ] `kardio.Events`: typed publish and consume, outbox, dead letters, without a broker over the app database.
- [ ] RabbitMQ, then Kafka; others follow demand.

## Phase 9 — Realtime hub and notifications

- [ ] Action Cable-style `kardio.Hub` with typed topics/streams, presence, authorization, `Hub.Memory` and PostgreSQL `LISTEN/NOTIFY` `Hub.Postgres` adapters selected via `channels.adapter`.
- [ ] Reliability/limits: catch-up cursors, outbox, per-transport/topic/message limits, presence sanitization, reconnect/heartbeat.
- [ ] Typed notifications over db/hub/mail via queue; generated browser client at `app/assets/kardio-client.js` and `pkg/verify` state-machine specs.
- [ ] A region of a page can follow a topic and refresh itself.

## Phase 10 — Automatic admin panel

- [ ] Auto-discovered `kardio.Table` resources, ActiveAdmin-style widgets/actions/views/config via `[admin]` and `app/admin/`, built from the same components as app pages, with no Node build step.
- [ ] Auth/authz default-deny, CSRF, allowlisted identifiers/bound values, masking/read-only, audit in same transaction.
- [ ] Strict CSP, form errors after a field is touched, jobs/mail/metrics cards, `kardio.Debug` panel.
- [ ] Audit log for app writes; CSV import and export.
- [ ] A contract for packages of other authors.

## Phase 11 — Microservices (optional module)

- [ ] Move a module to its own process with one line in `kardio.toml`.
- [ ] Generated client and server side; deadlines, retries, tracing; network errors visible in `fails`.
- [ ] `kardio dev` in one process or split; contract checks against the main branch.
- [ ] Module boundary checks and signed calls between services.

## Phase 12 — Hardening, API, agent surfaces, ecosystem

- [ ] OpenAPI 3.1, problem+json/content negotiation, `kardio gen client ts`, read-only `kardio query --json`, `kardio mcp`, `AGENTS.md`/`llms.txt`.
- [ ] Cross-cutting static checks (including scope-aware `kardio check`), `pkg/verify` invariant stories, security/deploy audits.
- [ ] Benchmark suite (zero-copy parsing, check loop, binary size).
- [ ] Reference tasks measure how much code an app author writes; CI blocks growth. The same tasks run on Rails and Laravel.
- [ ] Package publish and HOL listing.
- [ ] A Vite app inside the release binary; Inertia as an optional package.

## Phase 13 — Launch and adoption

- [ ] Before 1.0: an app of our own on Kardio, a tutorial tried by strangers, and the first apps of other people.
- [ ] An honest comparison with blood-web, the framework of the Blood team, and with Rails, Laravel and Phoenix.
- [ ] Entries in public benchmarks, with the tests Kardio loses; a public test of how well coding agents use Kardio.
- [ ] Then the launch, and plugins, catalogs and a deploy template.

## v2 / deferred

- [ ] Process-per-core `[server] processes` mode (`PROC-01`).
- [ ] Optional ecosystem packages (`ECO-01`..`ECO-05`): AI/vector/search, enterprise identity, media pipeline/job DAG UI.
- [ ] Production direct TLS without proxy (`SEC-01`), additional DB drivers (`DBX-01`), native `@kardio.*` attributes (`GEN-01`).
