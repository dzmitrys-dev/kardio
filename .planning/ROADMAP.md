# Roadmap: Kardio

## Overview

Kardio starts from a tested Blood seed library (Phase 0, validated) and builds the framework in thirteen phases: the `kardio` CLI and agent contract; the HTTP router, runtime and channels; models, migrations and transactions; the optional query layer over `linq`; fullstack views, assets, forms, mail, storage, cache and SEO; login and access rules; background jobs, runtime operations and builds; Redis, events and message brokers; the realtime hub; the automatic admin panel; microservices; then hardening, API and agent surfaces, and publication; and the launch.

Every phase follows the project ideology in `PROJECT.md`: app authors, human or AI coding agents, write as little code as possible. Research behind Phases 6, 8 and 11 and the ideology is in `docs/research/`.

Optional but recommended modules (`linq`, login, access rules, Redis, brokers, microservices) add no code, tables or background work to an app that does not use them.

The research of every phase also checks what to borrow from blood-web, the framework of the Blood team. The steps and a
map by phase are in `docs/research/blood-web.md`; the result is the `## From blood-web` section of `<NN>-RESEARCH.md`.

Every phase ends with one cross-cutting Success Criterion: the `## Phase Gate` in
`.planning/phases/<NN>-<slug>/<NN>-VERIFICATION.md` proves the 10-class path matrix, fail-first
`verify.breaks`, down-layer outages, dialect parity where databases apply, cancellation and drain
where the runtime applies, readability/Clean Architecture/SOLID of `src/` and generated `app/`, and
the `AGENT-G1..G9` agent surface on the evolving `site/demo/shop`.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: CLI and Agent Contract** - Scaffold fullstack-default or API-mode apps, check, generate, introspect, sync, and selectively test Kardio apps through a stable JSON CLI over the Blood compiler. (completed 2026-12-26)
- [x] **Phase 2: HTTP, Routing, and Channels** - Serve and test routes, middleware groups, request types, sessions/CSRF, security/HTTP hardening, crypto/health/logging primitives, and SSE/WebSocket channels over `kardio.Http` with a compiled route tree and multi-core runtime. (completed 2026-12-27)
- [x] **Phase 2.1: CLI Output and Questions** (INSERTED) - Shared printed output and questions over `pkg/tui`, with plain text for pipes, CI and agents. (completed 2026-12-31)
- [x] **Phase 2.2: Releases and Upgrades** (INSERTED) - An app with its own services starts without edits in generated files, the demo is a real running app, and `kardio upgrade`, version records, fixed defaults, deprecation dates and CI checks keep new versions from surprising users. (completed 2026-12-31, with disclosed debt)
- [x] **Phase 3: Models, Migrations, and Database** - Lower models with relations/constraints to typed SQL over `pkg/sql`, shared migrations, transactions/outbox, pagination, seeds/factories, and drift checks across SQLite, PostgreSQL, and `Db.Memory`. (completed 2026-12-29)
- [x] **Phase 3.1: Local Development** (INSERTED) - One command after cloning an app gives a running app with its database; missing services start in containers, and the orchestrator is refused in production. (closed 2026-12-31 with debt: DEV-01, DEV-02, CLI-16, DB-05 and CLI-10 go on in Phase 3.3)
- [x] **Phase 3.2: Production Foundations** (INSERTED) - Passwords, cookies and tokens use AWS-LC; pool size and a direct database address are settings; the first load numbers exist. (closed 2026-12-31 with debt: LOAD-01 goes on in Phase 7.1)
- [x] **Phase 3.3: One Command Starts the App** (INSERTED) - `kardio dev` really starts the app and its database, shows each result at once and stops cleanly; seeds and the console work with the models of the app. (closed 2027-01-01 with disclosed debt: CLI-16 TTY leg and criterion 10 Podman)
- [ ] **Phase 4: Optional ActiveRecord-Style Query Layer** - Add an opt-in model-centric API and typed query composition with explicit preloads, joins, transactions, pagination, and no lazy loading or callbacks.
- [ ] **Phase 5: Views, Forms, Components, and SEO** - Typed HTML views in Blood, generated list, show and form pages, library components, assets and SEO checks; everything works without JavaScript.
- [ ] **Phase 5.1: Interactivity and Drop-in JavaScript** (INSERTED) - Parts of a page update through the same routes, with no app script; web components, islands and full JavaScript apps can be added.
- [ ] **Phase 5.2: Mail, Storage, Cache, and Limits** (INSERTED) - Mail, file storage, cache, rate limits, a client for outside APIs, typed settings and the security preflight.
- [ ] **Phase 6: Login and Access Rules** - Add login, OAuth and SSO over OIDC from the library with one command, and typed access rules where one function both checks a record and filters a list.
- [ ] **Phase 7: Jobs, Runtime Ops, Dev Loop, and Build** - Run background jobs/scheduler ops with outbox delivery, deploy/CI/doctor, webhooks and feature flags, and ship single-binary or pure-handler WASM builds embedding migrations and fullstack assets.
- [ ] **Phase 7.1: Load and Failure** (INSERTED) - Behavior under overload, slow clients and database failure is measured, published and guarded in CI.
- [ ] **Phase 8: Redis, Events, and Message Brokers** - Add an optional Redis/Valkey job backend, typed events separate from jobs, and RabbitMQ then Kafka adapters.
- [ ] **Phase 9: Realtime Hub and Broadcasts** - Add the Action Cable-style `kardio.Hub` with typed topics/streams, presence, adapters, browser client, reliability/limits, notifications, and model-checked channel state machines.
- [ ] **Phase 10: Automatic Admin Panel** - Ship an automatic yet flexibly configurable admin panel, written in Blood with the components of Phase 5, with auto-discovered resources, ActiveAdmin-style widgets/actions/views, auth/CSRF/masking/audit defaults, strict CSP, ops cards, and research-backed design borrowing from `sqlx-admin`.
- [ ] **Phase 11: Microservices** - Move a module out of the monolith with one config line, with generated clients and visible network failures.
- [ ] **Phase 12: Hardening and Ecosystem** - Add OpenAPI/typed client/agent MCP surfaces, cross-cutting static checks, invariant model-checking stories, benchmarks, and package publication.
- [ ] **Phase 13: Launch and Adoption** - Win the first outside users before 1.0, then launch in waves: proof, launch posts, steady presence.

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
**Plans:** 7/7 plans complete

Plans:
**Wave 1**
- [x] 01-01-PLAN.md — CLI contract spine: entrypoint, args/help, errors, JSON/human output

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 01-02-PLAN.md — Project model, templates, and `kardio new` fullstack/api scaffolding

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 01-03-PLAN.md — `kardio gen`, manifest protection, declaration parsing and lowering

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 01-04-PLAN.md — Static analysis: `kardio map`, `kardio routes`, `kardio sync`

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 01-05-PLAN.md — `kardio check`: diagnostics, needs/fails patches, TLS warnings

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 01-06-PLAN.md — `kardio test`, `--changed` baseline and dependency-graph selection

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 01-07-PLAN.md — `pkg/verify` fixture, docs updates, and phase-gate acceptance
**UI hint**: no

### Phase 2: HTTP, Routing, and Channels
**Goal**: Kardio apps serve and test HTTP routes, middleware groups, typed request/response handlers, sessions/CSRF, security/HTTP hardening, crypto/health/logging primitives, and SSE/WebSocket channels over `kardio.Http` with a multi-core sharded-reactor runtime, a compile-time route tree, zero-copy request views, and structured request/connection scopes.
**Depends on**: Phase 1
**Requirements**: HTTP-01, HTTP-02, HTTP-03, HTTP-04, HTTP-05, HTTP-06, HTTP-07, HTTP-08, HTTP-09, HTTP-10, HTTP-11, HTTP-12, HTTP-13, CRYPTO-01, HEALTH-01, OBS-01, RT-01, RT-02, RT-03, DOCS-01, DX-01, TOOL-01
**Research inputs**: Laravel `PreventRequestForgery`/origin-aware CSRF, Bandit/Thruster HTTP limits, Blood `std.crypto`, health endpoints, structured logging, Phoenix/Bandit realtime limits; P0 docs reconciliation moved here because Phase 1 was planned before this research.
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
  12. Contract docs are reconciled before later generators multiply drift: admin appears in SPEC/CLI/README/templates/root ROADMAP; `kardio.Mail`/`kardio.MailError` are defined; SPEC §4.3 fixes `fails`; `kardio sync` browser-client scope/paths, `[app] base_url`, `[admin]`, capability/profile keys, prod channels adapter, TLS override, and WASM flag naming are consistent; `kardio check` phase/scope behavior is documented.
  13. A route in `app/routes.blood` names only its method, path and handler; parameters, result, `needs` and `fails` are written once, in the handler function. The same holds for channels and streams. `kardio check`, `routes` and `map` read the contract from the handler, and `kardio gen` writes no second copy.
  14. The repository, templates and docs target Blood 0.0.24 before Phase 3 starts; this may be a separate first step of this phase.
**Plans:** 30/30 plans complete

Plans:
- [x] 02-21-PLAN.md
- [x] 02-22-PLAN.md
- [x] 02-23-PLAN.md
- [x] 02-24-PLAN.md
- [x] 02-25-PLAN.md
- [x] 02-26-PLAN.md
- [x] 02-27-PLAN.md
- [x] 02-28-PLAN.md
- [x] 02-29-PLAN.md
- [x] 02-30-PLAN.md

**Wave 1**
- [x] 02-01-PLAN.md — TOOL-01: Blood 0.0.24 toolchain migration

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 02-02-PLAN.md — DOCS-01: contract reconciliation, templates/config keys, schemas

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 02-03-PLAN.md — DX-01 core: single-declaration grammar, handler-sourced contracts, legacy diagnostic + patch

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 02-04-PLAN.md — DX-01 generators, templates, introspection fixtures and demo recordings

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 02-05-PLAN.md — HTTP core tracer: kardio.Routes/Exchange/Http.Memory, typed extractors, shareable seed
- [x] 02-06-PLAN.md — kardio.Crypto over std.crypto + secret reference validation

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 02-07-PLAN.md — Sharded reactors, bounded worker pool, request scopes, drain
- [x] 02-08-PLAN.md — Fails→problem+json mapping, negotiation, sanitization, group mappings

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 02-09-PLAN.md — Middleware groups/kardio.Next and security baseline (CSP/CORS/Host/Origin/proxy)

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 02-10-PLAN.md — Telemetry, request/trace IDs, redaction

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 02-11-PLAN.md — Sessions, flash, CSRF primitives

**Wave 10** *(blocked on Wave 9 completion)*
- [x] 02-12-PLAN.md — Health registry, built-in /health/live and /health/ready, drain readiness
- [x] 02-15-PLAN.md — Channel modules, realtime model-spec gate, gen channel tooling

**Wave 11** *(blocked on Wave 10 completion)*
- [x] 02-13-PLAN.md — Hardening limits/config, body plans/uploads, static asset manifest/serving

**Wave 12** *(blocked on Wave 11 completion)*
- [x] 02-14-PLAN.md — Minimal Hub, typed topics, SSE streams

**Wave 13** *(blocked on Wave 12 completion)*
- [x] 02-16-PLAN.md — WebSocket realtime multiplexer, connection scopes, drain

**Wave 14** *(blocked on Wave 13 completion)*
- [x] 02-17-PLAN.md — Phase 2 static checks and introspection

**Wave 15** *(blocked on Wave 14 completion)*
- [x] 02-18-PLAN.md — kardio check --deploy and effective config policy

**Wave 16** *(blocked on Wave 15 completion)*
- [x] 02-19-PLAN.md — Generated server/bootstrap, Startup hook, Http.Memory helpers, deprecation registry

**Wave 17** *(blocked on Wave 16 completion)*
- [x] 02-20-PLAN.md — Workspace fixture, scaffold sync, Phase 2 acceptance gate

**UI hint**: no

### Phase 2.1: CLI Output and Questions (INSERTED)
**Goal**: People get readable output and a short dialog in `kardio new`; scripts and agents always get plain text or JSON and never a question.
**Depends on**: Phase 2 (same `src/cli` files)
**Requirements**: CLI-12, CLI-13, CLI-14, CLI-15, CLI-17
**Research inputs**: `docs/research/cli-tui.md` (prototypes over `pkg/tui`, clig.dev, Turborepo, Aspire, Phoenix).
**Success Criteria** (what must be TRUE):
  1. With piped output no command writes an escape byte, for every command, on success and on failure.
  2. Without a terminal on stdin no command waits for input; each case ends within a test timeout.
  3. Styled output with escapes removed equals plain output, and `--json` output does not change.
  4. A file name with escape codes prints as harmless text.
  5. At 40 columns no message or hint is cut, and a printed patch still applies.
  6. Cancelling a question writes no file and restores the terminal.
  7. An app that depends on `kardio` needs no grant for `tui` or `terminal`.
  8. The request for a star prints at most once for each user, goes to stderr, and never appears in CI, a pipe or `--json` (`docs/research/star-invitations.md`).
  9. `kardio --help` starts at most 1 ms slower, and the binary grows by less than 1 MB.
  10. Each defect left open by Phase 2 is fixed, with a test that fails without the fix (numbers from the first `02-REVIEW.md`, commit `cacd351`): WR-01 the telemetry key has no shard id, so two requests can swap trace ids; WR-06 an unknown profile such as `staging` or `production` starts with a temporary key; WR-07 a long placeholder secret is accepted; WR-08 a slow readiness check blocks a reactor thread; WR-11 `br;q=0, *` still gets Brotli; WR-15 the start page of a new fullstack app is sent as `text/plain`; WR-16 broken WebSocket upgrades are never removed, and after 256 of them no new one is accepted; WR-18 `If-Match` and `If-Range` compare with another ETag; IN-04 `activate` and `open_descriptor` in `src/http/sse.blood` are two copies of one body.
  11. Each of the 37 open assumptions in `02-30-SUMMARY.md` has a test or other proof, or is struck out with a reason.
  12. The set of 12 seeded defects for `verify.breaks` exists and runs in CI, because the gate of every later phase needs it.
**Debt from Phase 2**: criteria 10-12. The owner put it here on 2026-12-27. Do it before the CLI work: the defects are in code that is already public. Two other items go to the phases that need them: middleware with its own `needs` to Phase 6, a check behind a real Caddy and nginx to Phase 7.
**Prototype first**: move the CLI to its own package and check `blood build` and CI.
**Plans:** 5/8 plans executed

Plans:
**Wave 1**
- [x] 02.1-01-PLAN.md — Wave 0 baseline/budget + split spike + 12-defect verify.breaks corpus (Crit. 9/12)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 02.1-02-PLAN.md — Crit. 10 batch A: WR-01/06/07/08 fail-first fixes

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 02.1-03-PLAN.md — Crit. 10 batch B: WR-11/15/16/18 + IN-04 (WR-15 silent break disclosed)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 02.1-04-PLAN.md — Crit. 11: 37-assumption proof-or-strike ledger (37/37)

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 02.1-05-PLAN.md — CLI-12 split to cli/ package, Phase-3-gated checkpoint, CI budget gate (Crit. 7/9)

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 02.1-06-PLAN.md — CLI-13/14 mode decision, flags, printed blocks, sanitize/width (Crit. 1-5)

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 02.1-07-PLAN.md — CLI-15/17 dialog + star hint, executed pty lane (Crit. 6/8)

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 02.1-08-PLAN.md — Docs/recordings/presentation sweep + Phase Gate evidence (same-push close-out for Plans 06-07)
**UI hint**: no

### Phase 2.2: Releases and Upgrades (INSERTED)
**Goal**: What the site shows works from start to finish: an app with its own services builds, starts and answers. A user moves to a new Kardio version with a command and a guide, keeps their edits, and never learns about a break from a failed build.
**Depends on**: Phase 2 (deprecation registry), Phase 2.1 (criterion 10: the start page is sent as `text/plain` today)
**Requirements**: DX-05, DOCS-02, REL-01, REL-02, REL-03, REL-04, REL-05, REL-06, REL-07, REL-08
**Research inputs**: `docs/research/stability-policy.md`, `docs/research/upgrades-and-releases.md`. The rules are in `STABILITY.md` and the skill `release-and-break`.
**Success Criteria** (what must be TRUE):
  1. An app made by the previous version, with typical user edits, upgrades in CI with the documented steps only; an untouched one then equals a new app.
  2. `kardio upgrade` without `--apply` writes nothing; on a dirty git tree `--apply` refuses.
  3. A generated file that the user edited is merged; a conflict stays visible and no edit is lost.
  4. Raising the Kardio version changes no default behavior until `defaults` is raised; `kardio check` lists the differences.
  5. A misspelled or renamed key in `kardio.toml` gives a warning with the right name.
  6. A deprecated form warns with exit code 0 and a date; a removed form fails with exit code 1 and a patch.
  7. Renaming a public function without an entry in `docs/upgrade/` fails CI.
  8. A pushed version tag makes a draft release with the notes from `CHANGELOG.md`; nothing is published without the owner.
  9. A new app gets a service of its own (`app.Orders`) and a handler that needs it. The user names the layer once, in a file they own; then `kardio check`, `kardio test` and `blood build` pass and the server answers. No file in `app/generated/` was edited.
  10. When a layer is missing, `kardio check` names the service, the user's file and the line to add. Today it points into `app/generated/server.blood`, which must not be edited.
  11. `site/demo/shop` starts with the same commands as a new app. `POST /orders` saves an order, `GET /orders/:id` returns that order and 404 for an unknown id, `/` opens as a page in a browser, and a mail outage gives 502.
  12. The home page shows a real request to the demo and its response, made by `npm run record`. CI fails when the recording is stale; values that change on each run (date, nonce, request id) are fixed or left out.
  13. CI follows the quickstart on a machine with an empty home folder, command by command as the page prints them, for a new app and for the demo.
  14. When a handler answers `500`, the server log names the error and the file of the handler, and the answer names them in development. `/health/ready` fails while the database is away.
  15. CI runs the database tests on a live PostgreSQL.
**Do first**: DX-05, because the main example of the site cannot be started without it, then DOCS-02. REL-01 before the first tag: an app without a version record cannot be upgraded by a tool later.
**Known before planning** (tried on `cdb7650`, 2026-12-27): the generated `provide` list in `app/generated/server.blood` is fixed, so an app with its own service is refused with `missing_provider`. Adding the layers there by hand works, and `POST /orders` answers 200, but `kardio check` then fails with `kardio::generated::user_edited`. A prototype with `pub bundle Services = { app.Orders.Memory, app.Receipts.Memory }` in `app/startup.blood` and `app.startup.Services` in the generated list builds. Blood 0.0.25 did not parse an empty bundle, so the generator adds the line only when the app has one. The test prelude needs the same layers: state them once if possible.
**Owner approves**: the text of the home page before the push.
**Plans**: 17/17 plans complete
**Wave 1**
- [x] 02.2-01-PLAN.md — DX-05 own-services startup bundle (tracer)
- [x] 02.2-09-PLAN.md — REL-04 JSON schema evolution (versioned URLs, open schemas, fixtures)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 02.2-08-PLAN.md — REL-03 `[app] defaults` pin, registry, check notes

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 02.2-10-PLAN.md — REL-05/REL-06 config key warnings and deprecation diagnostics
- [x] 02.2-11-PLAN.md — 500 handler diagnostics, profile responses, sanitized log event

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 02.2-12-PLAN.md — Db probe and `Health.Database` readiness

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 02.2-05-PLAN.md — REL-01 version record and embedded release templates

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 02.2-02-PLAN.md — DOCS-02 demo normalized app (app.Orders, 404, HTML, 502)
- [x] 02.2-06-PLAN.md — REL-02 upgrade engine, merge rules, upgrade schema

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 02.2-03-PLAN.md — DOCS-02 live orders recording and home page block
- [x] 02.2-07-PLAN.md — REL-02 `kardio upgrade` CLI command, verify, exit codes

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 02.2-04-PLAN.md — DOCS-02 quickstart empty-HOME runner and docs
- [x] 02.2-13-PLAN.md — REL-07 API/CLI snapshot gate and upgrade-last-release fixtures

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 02.2-14-PLAN.md — REL-08 release-notes script and draft release workflow

**Wave 10** *(blocked on Wave 9 completion)*
- [x] 02.2-15-PLAN.md — CI quickstart, API/upgrade gates, live PostgreSQL job

**Wave 11** *(blocked on Wave 10 completion)*
- [x] 02.2-16-PLAN.md — Docs, status, changelog, recordings, generated sync

**Wave 12** *(blocked on Wave 11 completion)*
- [x] 02.2-17-PLAN.md — Phase gate verification and evidence

**UI hint**: yes (home page: the recorded request and response)

### Phase 3: Models, Migrations, and Database
**Goal**: Models combine refinement types and `kardio.Table` mapping over Blood's `pkg/sql` primitives into generated typed SQL operations, shared ordered migrations, relations/constraints, transactions/outbox, pagination, seeds/factories, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Depends on**: Phase 2
**Requirements**: MOD-01, MOD-02, MOD-03, MOD-04, MOD-05, MOD-06, MOD-07, DB-01, DB-02, DB-03, DB-04, MIG-01, MIG-02, DX-02, DB-06
**Prototype first**: a `kardio.Db` to `sql.Db` bridge with nested transactions and savepoints, because `pkg/sql` keeps its transaction hooks private; wrapper types for timestamps, UUID, decimal and JSON.
**Research inputs**: `docs/research/cloud-patterns.md` (default timeouts); Rails/Laravel/Ecto model metadata and migrations, Ecto.Multi/Oban transactional enqueue, Laravel/Phoenix/etc. pagination/model conformance.
**Success Criteria** (what must be TRUE):
  1. A model in `app/models/` using `std.Json` and `kardio.Table(name: "...")` yields generated SQL mapping/schema metadata and concrete per-model typed insert/get/update/query operations built on `pkg/sql` (`sql.Table`, `sql.Row`, query fragments), including a model with a refined field such as `email: Email`; handlers contain no dynamic SQL.
  2. Invalid refinement input returns `kardio.ValidationError` with the exact field and a patch hint in `kardio check --json`; direct construction traps; no side effects occur on failed validation.
  3. `kardio db migrate`, `kardio db rollback [--to VERSION]`, and `kardio db status --json` apply and revert ordered migrations via `sql.migrate`/`sql.Migration`, and status reports applied/pending plus drift entries (`table`, `model`, `missing_columns`, `extra_columns`).
  4. The same model operations work through SQLite (`pkg/sql` + `bsqlite`) and PostgreSQL (`pkg/pg`) layers, `kardio.Db.Memory` matches them for the documented supported subset in deterministic tests, and `kardio check` reports SQL/schema drift diagnostics.
  5. Model metadata supports relations/FK, indexes/unique constraints, defaults, timestamps, enums, JSON, arrays, and composite keys; migrations support a typed DSL/generator, checksums/`db validate`, `db diff`, squash/baseline, and destructive-migration warnings; admin auto-discovery consumes the same metadata.
  6. Validation returns multiple field errors with stable codes; DB constraint violations map to the same typed `ValidationError` shape without side effects on failure; a shared conformance suite covers metadata/constraints/migrations/validation across SQLite, PostgreSQL, and `Db.Memory`.
  7. `kardio.Db.transaction` works in both data-access styles with enqueue-after-commit defaults and transactional outbox primitives; `Page<T>`/`PageParams` support limit/offset + cursor pagination with max limits and a typed view component.
  8. One call locks a row, applies a function and saves the result in one transaction; two processes changing the same row on PostgreSQL never lose an update.
  9. A slow query or a forgotten transaction ends at a default limit with a typed error.
**Plans:** 22/22 plans complete

Plans:
- [x] 03-16-PLAN.md
- [x] 03-17-PLAN.md
- [x] 03-18-PLAN.md
- [x] 03-19-PLAN.md
- [x] 03-20-PLAN.md
- [x] 03-21-PLAN.md
- [x] 03-22-PLAN.md

**Wave 1**
- [x] 03-07-PLAN.md
- [x] 03-01-PLAN.md — Multi-error ValidationError decision, wrapper types, constraint mapping, Phase 2 catch arms

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 03-08-PLAN.md
- [x] 03-02-PLAN.md — Codegen-only model lowering, generated Db ops, Db.Memory CRUD subset

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 03-09-PLAN.md
- [x] 03-03-PLAN.md — kardio.Db/sql.Db bridge, nested transactions, outbox, timeouts, lock-update

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 03-10-PLAN.md
- [x] 03-04-PLAN.md — Dialect-aware migrations, kardio db commands, check drift exit 1

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 03-11-PLAN.md
- [x] 03-05-PLAN.md — Page<T>/PageParams and shared conformance suite

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 03-12-PLAN.md
- [x] 03-06-PLAN.md — gen model/resource, templates, map/sync/check integration, Phase Gate

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 03-13-PLAN.md

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 03-14-PLAN.md

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 03-15-PLAN.md

**UI hint**: no

### Phase 3.1: Local Development (INSERTED)
**Goal**: After cloning an app, one command gives a running app with its database. The author writes no container files, and nothing of this can reach production.
**Depends on**: Phase 2, Phase 3
**Requirements**: DEV-01, DEV-02, DEV-03, DEV-04, DEV-05, DEV-06, CLI-16, DB-05, CLI-10, CONF-02, CONF-03, CONF-04, OBS-06
**Carry-over (Partly done — finish in this phase)**: CONF-03 — `KARDIO_PROFILE` and the profile at start exist; the start must still name the source of each changed setting (with CONF-02). OBS-06 — log events already go to stdout; the level must become a setting (criterion 15 covers stdout only).
**Research inputs**: `docs/research/local-development.md` (.NET Aspire, Quarkus Dev Services, Spring Boot, Encore, Kamal, Compose), `docs/research/twelve-factor.md`.
**Success Criteria** (what must be TRUE):
  1. A new PostgreSQL app runs with `kardio dev` and no edits; a SQLite app runs with no container engine installed.
  2. A configured `url` means that no container starts and no migration runs by itself.
  3. `kardio dev` runs `blood check` on every save and rebuilds only when it is green; a failed check keeps the last working app running.
  4. Two worktrees of one app run together with separate data, passwords and ports.
  5. Data survives a restart; `kardio dev reset` removes only this project's volumes.
  6. Without Docker or Podman the error names each way out and exits 2; Kardio never swaps PostgreSQL for SQLite or memory on its own.
  7. All published ports listen on loopback only, proved by a test.
  8. `kardio dev plan`, `status` and `logs` have stable JSON without secret values.
  9. A production profile is refused without an override, a remote container engine needs an explicit flag, and a release binary contains no orchestrator code.
  10. `kardio dev` prints a line log by default; `--tui` opens a screen with check, server, database, worker and log from the same events, and `--tui` without a terminal exits 2.
  11. After quit, Ctrl-C and SIGTERM the terminal is restored, no child process remains and the last log lines are visible.
  12. `kardio db seed [--reset]` runs idempotent seeds, factories and fixtures with the same result each time; `kardio console`, `run` and `eval` use the real layers and profiles of the app, with read-only and JSON modes and no ambient globals.
  13. One built binary runs with another port, database, host list and profile through environment variables alone, and the start names the profile and where each changed setting came from, without secret values.
  14. A key under `[profiles.*]` that nothing reads is an error with its line, proved with `[profiles.prod.db]`.
  15. Log events go to stdout at the configured level; the change from stderr has an entry in `docs/upgrade/`.
**Prototype first**: start, health wait and port discovery through Docker and Podman; clean shutdown of child processes from Blood.
**Plans:** 7/7 plans executed

Plans:
- [x] 03.1-01-PLAN.md — Prototype: compose health/port and clean shutdown (checkpoint:decision)
- [x] 03.1-02-PLAN.md — Env overlay, start provenance, unknown profile key, log level
- [x] 03.1-03-PLAN.md — Pure dev core: derivation, worktree identity, compose generation
- [x] 03.1-04-PLAN.md — dev CLI dispatch, plan/status/logs JSON, stop/reset/prune
- [x] 03.1-05-PLAN.md — Watch loop, server child lifecycle, line log and --tui
- [x] 03.1-06-PLAN.md — db seed and console/run/eval on real layers
- [x] 03.1-07-PLAN.md — Docs in step, live Docker lane, phase gate
**UI hint**: no

### Phase 3.2: Production Foundations (INSERTED)
**Goal**: Passwords, cookies and tokens use AWS-LC, database connections can be tuned and pooled without losing their time limits, and the first load numbers exist.
**Depends on**: Phase 3, Phase 3.1, Blood 0.0.28 in `package.blood`
**Requirements**: CRYPTO-03, DB-07, DB-08, LOAD-01, CONF-05, CONF-06
**Carry-over (Partly done — finish in this phase)**: CONF-05 — `kardio check --deploy` already fails; a production start must refuse the same (criterion 10), not only warn. CONF-06 — spool root default and cleanup on exit exist; the folder as a setting and killed-process cleanup are still missing.
**Research inputs**: `docs/research/load-and-production-readiness.md`, `docs/research/database-connections.md`.
**Success Criteria** (what must be TRUE):
  1. `kardio.Crypto` asks for Blood's `crypto.Crypto` for Argon2id, HMAC and AES-GCM. The generated `main` provides AWS-LC, tests can provide the layer without C code, and the library itself links no C code for cryptography.
  2. Password hashes, sessions, cookies and sealed values made before the change still verify, proved with stored fixtures.
  3. For each operation that `crypto.Crypto` lacks (HKDF, SHA-256/512, ChaCha20-Poly1305, constant-time compare) the documentation names what Kardio uses instead, or the operation is removed with an upgrade entry.
  4. A build for a target without AWS-LC (musl, Windows on ARM, WASM) stops with a clear error and never falls back silently.
  5. `[db]` has the pool size, the wait for a free connection and a `direct_url`; `kardio db` always uses `direct_url` when it is set.
  6. Two `kardio db migrate` runs at the same time apply each migration once.
  7. In an opt-in lane an app works through a transaction pooler: a slow statement still ends at `statement_timeout`, and a pooler setting that drops the limits fails the test.
  8. One script gives the first baseline with a constant arrival rate, one overload run and one slow-client run, and records versions, hardware and raw data. A second tool confirms the numbers.
  9. It is known whether `blood profile` works on a free GitHub runner. If it does, CI fails on an unapproved rise in instructions or allocations of request parsing and routing.
  10. `kardio check --deploy` fails for a new app whose `profile` is `dev` or whose `base_url` is loopback, and a production start refuses the same.
  11. Two processes that spool request bodies in one directory never touch each other's files, and files left after SIGKILL are gone after the next start.
**Plans**: 6/6 plans executed
- [x] 03.2-01-PLAN.md
- [x] 03.2-02-PLAN.md
- [x] 03.2-03-PLAN.md
- [x] 03.2-04-PLAN.md
- [x] 03.2-05-PLAN.md
- [x] 03.2-06-PLAN.md
**UI hint**: no

### Phase 3.3: One Command Starts the App (INSERTED)
**Goal**: After cloning an app, `kardio dev` alone gives a running app with its database, and the author sees every result at once.
**Depends on**: Phase 3.1, Phase 3.2
**Requirements**: DEV-01, DEV-02, CLI-16, DB-05, CLI-10
**Carry-over (Partly done — finish in this phase)**: debts 1 and 2 of `03.1-VERIFICATION.md`. Phase 3.2 should have closed them, but its report does not name them. Checked 2027-01-01 on Blood 0.0.29 with `site/demo/shop`: `kardio dev` prints the plan, nothing listens on port 4000, a save shows nothing, and `check: ok` and `server: restarting` are printed only after Ctrl-C, without a server. The parts exist with tests: `dev_compose_text`, `dev_compose_up_args`, `dev_watch_process_batch`, `dev_child_supervise_drained`, `dev_tui_draw`. DB-05 — `run_seed` (`src/dbseed.blood`) writes three fixed users into its own table `seed_users`; there are no factories for the models of an app and no fixtures. CLI-10 — `eval_expression` (`src/console.blood`) knows strings and integer arithmetic only, `console` prints one line and exits, and the read-only mode is a search for SQL words. The 3.1 report called both proved; they were not.
**Closed 2027-01-01, checked a second time the same day (`03.3-VERIFICATION.md`)**: DEV-01, DEV-02, CLI-16, DB-05 and CLI-10 are Complete. The second check found that several rows of the first report were not true, repaired the code and proved every criterion with `scripts/dev-live-lane.sh`, also on a terminal and with Podman. LOAD-01 stays in Phase 7.1.
**Research inputs**: `docs/research/local-development.md`, `.planning/phases/03.1-local-development/03.1-PROTOTYPE.md`.
**Success Criteria** (what must be TRUE; criteria 1-9 on a live process, not only on the parts):
  1. In a new SQLite app `kardio dev` builds and starts the app; `/health` answers, and no container engine is needed.
  2. In a new PostgreSQL app without a `url` it starts the container, waits until the database is healthy, runs the migrations and starts the app against it. With a `url` it starts no container and runs no migration.
  3. Each event is printed when it happens. A test reads the output while the process runs.
  4. After a save with a green check the new code answers; after a save with a red check the error is shown and the old app goes on answering. If the build fails after a green check, the old app also goes on.
  5. The word "restarting" is printed only when a process is really replaced.
  6. After Ctrl-C and SIGTERM no child process remains, the containers are stopped and their data is kept. The next start uses the same data and password.
  7. An app that cannot start (port in use, a missing setting, an exit at start) gives one clear error and the loop waits for the next save.
  8. `kardio dev --tui` shows check, server, database, worker and log from the same events, and restores the terminal after quit, Ctrl-C and SIGTERM.
  9. Two worktrees of one app run at the same time; `kardio dev reset` in one leaves the data of the other.
  10. The same live test passes with Docker and with Podman in CI. If Podman cannot run there, the documentation names Docker only.
  11. `scripts/dev-live-lane.sh` passes twice in a row on one machine; today the second run fails, because its volume keeps the old password.
  12. The author writes seeds and factories in Blood for the models of the app; `kardio db seed` runs them through `kardio.Db` in one transaction, twice with the same result, and `--reset` removes only what the seeds made. Proved on the demo with a real model on SQLite and PostgreSQL. The table `seed_users` is gone.
  13. `kardio eval` and `kardio run` call a model and a service of the app with its real layers, and `kardio console` keeps a session. The read-only mode refuses a write in the database layer, not by the words in the text; a test tries a write that contains no SQL word.
  14. README, site, `docs/CLI.md` and `templates/SKILLS.md` say what runs, and a recording on the site shows a save and the new answer.
**Plans**: 7/7 plans executed
- [x] 03.3-01-PLAN.md
- [x] 03.3-02-PLAN.md
- [x] 03.3-03-PLAN.md
- [x] 03.3-04-PLAN.md
- [x] 03.3-05-PLAN.md
- [x] 03.3-06-PLAN.md
- [x] 03.3-07-PLAN.md
**UI hint**: yes

### Phase 4: Optional ActiveRecord-Style Query Layer
**Status of `linq`**: optional but recommended dependency; `v0.5.0` (2026-12-29, Blood 0.0.26) is released with the SQL builder, 592 public names (24 of them ask for `std.Storable` since 0.5.0) and fail-closed `KeysetQ.where_required` ([linq#1](https://github.com/dzmitrys-dev/linq-blood-lang/issues/1)). `v0.5.0` is the pin candidate, because `v0.4.1` does not compile with Blood 0.0.26; it is not yet added to `package.blood` and not integrated.
**Goal**: Apps can opt into `[db] style = "active_record"` for model-centric typed queries over `pkg/sql` and the separate `linq` package as the single typed query DSL once pinned, with explicit joins/preloads/transactions, while `mapper` remains the default and both styles share `kardio.Table` metadata and `kardio db` migrations.
**Depends on**: Phase 3, Phase 3.3; owner approval of the `linq` v0.5.0 pin (upstream release condition already met: rows/relations, keyset paging, safe writes and fail-closed `KeysetQ.where_required` are in v0.5.0) plus the `kardio.Db`/`sql.Db` bridge prototype from Phase 3
**Upstream check before planning (resolved)**: [linq#1](https://github.com/dzmitrys-dev/linq-blood-lang/issues/1) is fixed in `linq` `v0.4.1` (`KeysetQ.where_required`, guard preserved through `SelectQ.where_required(...).keyset()`; 592 public names, 0 removals). Pin `v0.5.0` before Phase 4: declare `sql` beside `linq` in `package.blood`, without the old `Grant` ([upgrade guide](https://dzmitrys-dev.github.io/linq-blood-lang/docs/upgrade/0-5/)), and cover fail-closed `query_as`/`each_batch` in Kardio's conformance suite (`AR-02`, `AR-06`); the Kardio integration itself is not implemented yet.
**Requirements**: AR-01, AR-02, AR-03, AR-04, AR-05, AR-06, REL-07
**Carry-over (Partly done — finish in this phase, before the query layer)**: REL-07 — `scripts/upgrade-last-release.mjs` passes, but `release_template_table()` (`src/release_templates.blood`) has one entry, "0.1.0", filled with the current templates; the templates of tag `v0.1.0` must be frozen before the version moves (criterion 7). WebSocket fix — a new connection got no answers after another one closed; fixed in `e6422c6` with tests, but still in tag `v0.1.0`; it must reach users in a release (criterion 8). Owner decision 2027-01-01.
**Research inputs**: `docs/research/blood-web.md`; AR pagination/cursor and transaction/outbox parity with mapper.
**Success Criteria** (what must be TRUE):
  1. `kardio check` accepts exactly one data-access style per app (`mapper` default or `active_record`) and rejects mixed mapper/AR usage with a contract diagnostic; both styles generate typed per-model operations over `pkg/sql` and share `kardio db` migrations and drift checks.
  2. An `active_record` app gets typed `find`, `where`, `order`, `limit`/`offset`, `insert`, `save`, `update`, `delete`, typed comparisons, explicit preloads/joins, and transactions; every DB access remains declared in `needs { kardio.Db }` and errors in `fails`, with no lazy loading, callbacks, observers, or dynamic finders.
  3. Typed filters, pagination, aggregates, joins, preloads, upsert, and `RETURNING` compile to SQL at check/build time and report diagnostics; the raw-SQL escape hatch is explicit and opt-in, and generated operations never emit dynamic SQL.
  4. A shared conformance suite runs the documented operation subset across SQLite, PostgreSQL, and `kardio.Db.Memory`; tests requiring full SQL semantics may use `sql.sqlite.Memory`, and deterministic tests pass with the standard in-memory prelude.
  5. Typed query composition reuses the pinned `linq` package over `pkg/sql` (model columns/rows via `sql.Table`/`sql.Row`), generated model wrappers delegate filters/order/joins/aggregates to `linq`, a `kardio.Db`/`sql.Db` bridge preserves `needs { kardio.Db }` in handlers, and conformance tests cover the integration with no second custom query DSL; `linq` collection ops do not replace `Db.Memory` parity.
  6. Active-record queries integrate `Page<T>`/`PageParams` pagination/cursors and `kardio.Db.transaction`/outbox helpers with typed filters/ordering and the same conformance subset as mapper.
  7. The CLI holds the exact template text of tag `v0.1.0`, compared with the tag by a test. `kardio upgrade` from 0.1.0 to the next version changes an untouched app into a new app and merges an edited file against the 0.1.0 text; `scripts/upgrade-last-release.mjs` passes with an empty `BETWEEN_RELEASES`.
  8. The next release contains the WebSocket fix: in an app made by that release, a connection opened after another one closed gets answers, proved on a live server. `main` has breaks since `v0.1.0`, so by `STABILITY.md` this is a minor version, not a patch. The owner approves the version, the tag and the release.
**Plans**: TBD
**UI hint**: no

### Phase 5: Views, Forms, Components, and SEO
**Goal**: A generated resource is usable and indexable with no JavaScript. Pages are typed Blood functions over `pkg/html`; the app owns its views, and the library keeps controls, field errors, flash and pagination. API-mode apps stay free of all this.
**Depends on**: Phase 2, Phase 3
**Requirements**: WEB-01, WEB-02, WEB-03, WEB-04, WEB-05, WEB-06, WEB-07, SEO-01, SEO-02, SEO-03, SEO-04, SEC-04, I18N-01, DX-03, DX-06
**Carry-over (Partly done — finish in this phase)**: SEC-04 — HTTP side exists (nonce CSP, CORS, Host/Origin, CSRF, secure cookies); Hub/Admin sharing and CSP-safe UI defaults still missing, and no success criterion covers it yet. WEB-02 — fingerprint + ETag/immutable exist; `kardio build --release` embedding still missing (Phase 7 BUILD-01). DX-06 — dev error page exists; SQL, suggested fix and dev-only restriction still missing (criterion 13).
**Research inputs**: `docs/research/blood-web.md`; `docs/research/views-and-interactivity.md` (Rails and Phoenix scaffolds, Django partials, Blood `pkg/html` and `pkg/ui`).
**Success Criteria** (what must be TRUE):
  1. Fullstack HTML routes return server-rendered HTML from typed Blood view functions in `app/views/` over `pkg/html` with no separate template DSL; `kardio.Html` responses, layouts, and escaping are type-checked, and view errors are reported by `kardio check` with file/line diagnostics.
  2. Assets in `app/assets/` are content-fingerprinted and served with ETag/Last-Modified/immutable cache headers; forms include CSRF tokens, signed session cookies with flash messages, and validation-error re-rendering through explicit effects.
  3. HTML routes declare typed page metadata (title, description, canonical URL, Open Graph/Twitter, JSON-LD, `lang`, robots directives) emitted deterministically in `<head>`; missing, duplicate, or invalid metadata fails `kardio check --json` with file/field diagnostics.
  4. Fullstack apps generate `sitemap.xml` and `robots.txt` from declared indexable routes, support first-class 301/308 redirects and 404/410 responses, and `kardio check` validates canonical/sitemap consistency; API-mode apps reject view/asset/SEO artifacts.
  5. `kardio gen resource Post` writes a model, a migration, seven actions, the views `index`, `show`, `form` and `item`, and tests; create, list, edit and delete work with JavaScript off.
  6. `kardio gen field` changes only the model and a migration, and the form shows the new field.
  7. Invalid input returns 422 with the typed values kept and each error linked to its field.
  8. The return type sets the rendering mode (`Html`, `StaticHtml`, `ClientHtml`), and `kardio check` rejects an indexable `ClientHtml` route.
  9. Generated pages pass an automated accessibility check in light and dark themes, and one component can be moved into the app with `kardio eject`.
  10. `kardio check` reports HTML built from strings and the lenient `html"..."` form, which hides a broken template.
  11. `kardio explain <symbol>` shows which convention applies, where it comes from and how to override it.
  12. Every visible text comes from one file per language, and `kardio check` reports missing keys; this lands before login pages and the admin panel.
  13. In development a failed request shows a page with the error, the place in the source, the request, the SQL and a suggested fix, with secrets removed. The production profile never shows it.
**Prototype first**: derive a form from a model with a refined `Email` field.
**Plans**: TBD
**UI hint**: yes

### Phase 5.1: Interactivity and Drop-in JavaScript (INSERTED)
**Goal**: Common interactions need no app JavaScript, and any JavaScript library can be added without a Node.js server. Pages stay normal HTML, so search engines see everything.
**Depends on**: Phase 5
**Requirements**: WEB-08, WEB-09, WEB-10, WEB-11, WEB-12, WEB-13, TEST-02
**Research inputs**: `docs/research/blood-web.md`; `docs/research/views-and-interactivity.md` (Turbo, htmx 4, LiveView, Blazor, Inertia, islands, import maps).
**Success Criteria** (what must be TRUE):
  1. Search, filters, pagination, inline edit, dependent selects, dialogs, sorting and upload progress work with no app script, and each has a fallback without JavaScript.
  2. Live validation uses the model rules and never runs the handler.
  3. Pages work under a CSP without `unsafe-eval` and `unsafe-inline`.
  4. The browser script stays within its size budget in CI.
  5. An update keeps focus, typed text, open dialogs and islands.
  6. A React island and a web component work from local files with integrity hashes.
  7. An app can have tests that run in a real browser, as an opt-in lane outside the default hermetic tests; Kardio proves criteria 1 and 5 with them.
**Prototype first**: search, live validation and a dialog with our own script. Over 10 KB gzipped, or with failing focus and history tests, use htmx 4 behind the same helpers.
**Plans**: TBD
**UI hint**: yes

### Phase 5.2: Mail, Storage, Cache, and Limits (INSERTED)
**Goal**: Apps get mail, file storage, a cache, rate limits, a client for outside APIs, typed settings and a security preflight, all as explicit effects with memory layers for tests.
**Depends on**: Phase 5
**Requirements**: SEC-02, SEC-03, MAIL-01, MAIL-02, MAIL-04, FILE-01, FILE-02, FILE-03, CACHE-01, CACHE-02, RATE-01, RATE-02, OUT-01, CONF-01, CACHE-03, HTTP-14
**Carry-over (Partly done — finish in this phase)**: SEC-02 — `kardio check --deploy` already runs `deploy_checks`; `kardio doctor` and auth rate limits still missing (criterion 1).
**Research inputs**: `docs/research/blood-web.md`; mail, storage, cache, rate limit and security standards (OWASP ASVS); `docs/research/cloud-patterns.md`; Blood cryptography trusted via `kardio.Crypto`.
**Success Criteria** (what must be TRUE):
  1. Security posture holds: `kardio check --deploy` fails closed on placeholder secrets, insecure cookies/TLS/proxy config, missing CSP/rate limits on auth, and weak crypto config with patch hints; startup secrets/key rotation/encrypted-field wrapper/redaction work without `std.sys.Env` in handlers; security headers/CSP nonce/CORS/trusted proxy/Host/Origin defaults are enforced.
  2. `kardio.Mail` (`Mail.Memory`/`Mail.Log`/SMTP/API) renders typed HTML+text views with dev mailbox/preview/test assertions and redaction; `kardio.Storage` supports Memory/Local (traversal-safe)/S3, signed URLs, streaming uploads, MIME/magic/size validation, and image variants via queue with MinIO contract tests.
  3. `kardio.Cache` (Memory/InMem/Db) with TTL/tags and `kardio.RateLimit` (fixed/sliding/token bucket, `429 + Retry-After`) work as shareable explicit effects; conditional GET/fragment/response caching respects auth/vary/private responses; auth/upload/API rate-limit defaults are enforced and testable with fixed clock.
  4. Mail written in a transaction is sent from the Phase 3 outbox by a minimal sender, so a request never waits for the mail server; full queueing arrives in Phase 7.
  5. With an outside API down, retries stay within their budget and other routes keep responding; a test fails on any outside call that is not faked.
  6. A missing or mistyped app setting stops the start and names its key.
  7. A hundred parallel cache misses on one key run one load per process.
  8. Repeating a request with the same idempotency key changes data once.
**Plans**: TBD
**UI hint**: no

### Phase 6: Login and Access Rules
**Goal**: An app gets login, OAuth and SSO with one command and a few config lines, and protects its data with short typed rules. Both modules are optional but recommended. Protocol, token, session and password logic stays in the library, so security fixes arrive with an upgrade.
**Depends on**: Phase 2, Phase 3, Phase 5, Phase 5.2
**Requirements**: CRYPTO-02, AUTH-01, AUTH-02, AUTH-03, AUTH-04, AUTH-05, AUTH-06, AUTH-07, AUTH-08, AUTH-09, AUTHZ-01, AUTHZ-02, AUTHZ-03, AUTHZ-04, AUTHZ-05, AUTHZ-06
**Carry-over (Partly done — finish in this phase)**: CRYPTO-02 — Argon2id hash/verify/needs_rehash and CSPRNG salts exist; hashed/expiring reset/verify/API tokens, key rotation and Unicode passphrases still missing (criteria 8-9 cover only the flood limit and TOTP/API tokens).
**Research inputs**: `docs/research/blood-web.md`; `docs/research/authentication.md`, `docs/research/authorization.md`.
**Prototype first**: middleware that declares its own `needs` (debt from Phase 2: `kardio.Next` is a stored `fn`, which cannot carry them), SQL generated from the body of a rule function, library routes with ejected overrides, and an RS256/ES256 adapter for ID tokens. No sample in the research has been compiled.
**Success Criteria** (what must be TRUE):
  1. After `kardio gen auth` a user can register, log in and out, verify an address, reset a password and end other sessions, with no further edits; the app owns only its user model, policy, migration and test. Production also needs mail settings.
  2. `kardio gen auth --eject <screen>` moves one screen into the app; the others keep coming from the library, and library routes are listed in `kardio routes` and `kardio map`.
  3. Adding Google or GitHub login changes only `kardio.toml`. Any other OIDC provider also needs its issuer. An existing account is never linked by email alone.
  4. Company SSO works through OIDC. SAML works through an external broker such as Keycloak; Kardio contains no SAML code.
  5. Routes require login unless they are in a public group, and `kardio check` rejects a changing route with neither an access rule nor an explicit public mark.
  6. One rule function checks a single record and filters a list in one SQL query. For every such rule a generated test proves both give the same answer on SQLite and PostgreSQL, including NULL values. A resource without a rule denies everything.
  7. `kardio map` shows who can do what for each role and action, and a changed access table fails the tests until it is reviewed.
  8. Under a flood of login attempts password hashing stays within its own limit and other routes keep responding.
  9. TOTP with recovery codes, API tokens with abilities and expiry, magic links and sudo mode work in memory tests; passkeys ship once ES256 is proven.
  10. An app can opt into teams: a user belongs to several, is invited by mail, has a role in each, and the access rules see the current team. An app without teams gets no table and no code for them.
**Plans**: TBD
**UI hint**: yes

### Phase 7: Jobs, Runtime Ops, Dev Loop, and Build
**Goal**: Background jobs and cron schedules run reliably through a durable retrying queue with operational CLI/UI, outbox delivery, deploy/CI/doctor, and `kardio build` ships a single release binary (embedding migrations and fullstack assets) or pure-handler WASM module under the TLS guardrail.
**Depends on**: Phase 5.2, Phase 6
**Requirements**: JOB-01, JOB-02, JOB-03, JOB-04, JOB-05, JOB-06, JOB-07, JOB-08, JOB-09, MAIL-03, HEALTH-02, OBS-02, DEPLOY-01, DEPLOY-02, BUILD-01, BUILD-02, BUILD-03, HOOK-01, HOOK-02, OBS-04, OBS-05, JOB-11, FLAG-01, DEPLOY-03, DEPLOY-04, REL-09, DB-09, DOCS-03
**Research inputs**: `docs/research/blood-web.md`; `docs/research/cloud-patterns.md` (webhooks, feature flags, metrics, data tasks), `docs/research/local-development.md` (`kardio gen deploy`, startup checks); Horizon/Oban/Solid Queue job ops, Rails 8.1 continuations/local CI, Loco `doctor`, `docs/research/database-connections.md`, OTel propagation, Docker/systemd/Caddy/SRI deployment.
**Success Criteria** (what must be TRUE):
  1. Jobs in `app/jobs/` declare queue, retries, and `needs`/`fails`; `kardio check` rejects a job whose queue is not declared in `kardio.toml` and cron schedules that are invalid or target unknown jobs.
  2. `kardio.Queue` runs jobs with retries/backoff through its persistent layer over `pkg/schedule`, while `kardio.Queue.Inline` runs them inline in tests with deterministic results.
  3. `kardio dev` from Phase 3.1 also runs the worker and the scheduler, and `--traces` starts a trace viewer.
  4. `kardio build --release` produces a single native binary embedding migrations and fingerprinted fullstack assets; `--target wasm32` produces a compact `.wasm` module for handlers whose `needs` are pure only; production direct-TLS builds are refused without an explicit override.
  5. Worker/scheduler ops work through `kardio worker`/`schedule`/`jobs`: durable DB queue default, failed-job table, retries/backoff/timeout/heartbeat, concurrency caps, pause/resume/cancel/requeue/purge, DB leader lock for cron, and continuations/checkpoints compatible with `drain_ms`; unique/idempotency/routing and deterministic ForegroundBlocking tests hold.
  6. Outbox/enqueue-after-commit makes DB writes plus Queue/Mail/Hub side effects atomic with at-least-once delivery/dedupe; queued mail retries with per-adapter limits and failure visibility; job ops expose metrics snapshots, long-wait alerts, admin replay, and test helpers.
  7. `kardio check --deploy` calculates the peak number of database connections and names the need, such as "a transaction pooler is required", with its numbers and a patch. The advice comes from facts that the driver and the deployment declare, not from a product name in the code. `kardio doctor` compares it with the real server. An app with one process gets no advice to add a pooler.
  8. `kardio ci` runs the local pipeline (`check`/`test --changed`/lint/drift/security audit/seed-smoke); deploy artifacts include non-root multi-stage Dockerfile, systemd/Caddy/nginx examples, separate migrate command (no auto-migrate on boot), asset manifest/SRI, reproducible builds, and zero-downtime/rollback recipe for future process mode; `kardio doctor` validates config/DB/migrations/connectivity/deploy preflight with stable JSON; OTel export/trace propagation works across HTTP/jobs/mail/hub.
  9. The queue runs on PostgreSQL and SQLite with the same API. A job with default settings is one function in one file, and changing the backend changes no file under `app/`. A worker killed mid-job never loses the job.
  10. A webhook delivered twice runs its job once; outgoing webhooks are signed, retried and can be replayed.
  11. A feature flag changes on all servers within seconds without a restart; if the database is down, the last value stays.
  12. `/metrics` and `/info` listen on a private address; production errors are grouped, redacted and reported.
  13. `kardio gen deploy` writes systemd and web server files that belong to the user; Kardio generates no production database and never runs its development orchestrator there.
  14. A release app refuses to start with a missing URL, credentials made by `kardio dev`, or a memory driver.
  15. A one-off data task runs once and resumes after a deploy.
  16. An upgrade to the next version and a rollback both work while jobs wait and users are logged in (`docs/research/stability-policy.md`).
  17. A test runs an app behind a real Caddy and a real nginx: HTTPS, client address, WebSocket, SSE and a clean restart (debt from Phase 2).
  18. A tutorial leads from an empty folder to a deployed app, including a backup and a restore, and CI runs its commands.
  19. An app of our own made with Kardio is in use. Which app and where it runs is an open decision of the owner, because the project pays for no hosting.
**Plans**: TBD
**UI hint**: no

### Phase 7.1: Load and Failure (INSERTED)
**Goal**: It is measured and published how a Kardio app behaves under too much load, with slow clients and with a slow or absent database, and CI keeps it that way.
**Depends on**: Phase 3.2, Phase 7
**Requirements**: LOAD-01, LOAD-02, LOAD-03, LOAD-04, LOAD-05
**Carry-over (Partly done — finish in this phase)**: LOAD-01 — `scripts/load-baseline.sh` and `scripts/profile-gate.sh` exist, but no load run was made (k6 and vegeta were not installed), and `blood profile --compare` gave no instruction counts on the tested machine (debts 1 and 2 of `03.2-VERIFICATION.md`). Do the first run before the other criteria.
**Research inputs**: `docs/research/blood-web.md`; `docs/research/load-and-production-readiness.md`.
**Success Criteria** (what must be TRUE):
  1. Load arrives at a constant rate. A run with dropped iterations does not count, and two tools agree within the measured noise.
  2. A report shows throughput against latency (p50, p99, p99.9), errors, commit and hardware from at least 10 interleaved runs with confidence intervals, and its raw data is public.
  3. Past the breaking point successful requests per second level off, the rest get 503 with `Retry-After`, `/health/live` answers, and the app recovers without a restart.
  4. Slow headers, bodies and reads are closed at the configured limits while other clients are served; behavior at the connection limit is recorded.
  5. With the database slow, down or its pool empty, routes that do not use it stay within their p99 limit, errors are typed and no partial write remains.
  6. One saturated route does not push other routes past their p99 limit.
  7. After a soak of up to 6 hours file descriptors and threads are back at the baseline and memory does not grow past the limit set by the first measurement.
  8. A rolling restart behind a real Caddy and a real nginx loses no request that is shorter than `drain_ms`.
  9. Parallel request bodies at the size limit keep memory bounded, and larger ones are refused.
  10. `h2spec` passes, and slow-client and HTTP/2 rapid-reset attacks cause no crash.
  11. CI fails on an unapproved rise in instructions, allocations or copies, proved by a planted regression. Timings only inform.
**Limits**: numbers that no source or baseline justifies are set after the first measurement, before the phase is planned in detail. One free runner is no separate load machine, so the phase allows "tested under overload" and not "tested for high load".
**After this phase**: Phase 9 repeats the runs for SSE and WebSocket fan-out, and Phase 12 repeats everything on the release candidate.
**Plans**: TBD
**UI hint**: no

### Phase 8: Redis, Events, and Message Brokers
**Goal**: Apps can move jobs to Redis or Valkey, and publish and consume typed events through RabbitMQ or Kafka, each as an optional package chosen in `kardio.toml`. Jobs ("do this") and events ("this happened") stay two separate APIs.
**Depends on**: Phase 3, Phase 7
**Requirements**: JOB-10, EVT-01, EVT-02, EVT-03, EVT-04
**Research inputs**: `docs/research/blood-web.md`; `docs/research/jobs-and-messaging.md`.
**Order**: Redis/Valkey queue, events over the app database, RabbitMQ, Kafka. NATS, SQS and others follow demand.
**Success Criteria** (what must be TRUE):
  1. The Redis/Valkey queue passes the same conformance suite as PostgreSQL and SQLite, and `kardio check` reports an app that needs a feature its backend lacks, such as enqueueing in the data transaction.
  2. An event is one struct; a consumer is one function in one file. Group name, acknowledgement, retries and dead letters have defaults.
  3. Publishing goes through the outbox by default, and a redelivered event does not repeat database changes.
  4. The same app code runs over the database, RabbitMQ and Kafka; ordering, replay and partitions are visible where the brokers differ.
  5. An app without Redis or a broker links none of their code.
**Plans**: TBD
**UI hint**: no

### Phase 9: Realtime Hub and Broadcasts
**Goal**: Kardio provides an Action Cable-style realtime hub: typed topics/streams, subscriptions, broadcasts from actions/jobs/channels, presence and authorization, memory and PostgreSQL adapters, reliability limits/catch-up, notifications, a generated browser client, and model-checked channel/hub state machines.
**Depends on**: Phase 2, Phase 5.1, Phase 6, Phase 7
**Requirements**: HUB-01, HUB-02, HUB-03, HUB-04, HUB-05, NOTIF-01, HUB-06, SCALE-01
**Research inputs**: `docs/research/blood-web.md`; `docs/research/views-and-interactivity.md` (live regions); Phoenix Channels/Presence security lessons, Solid Cable/Postgres NOTIFY at-most-once and 8 KB limits, Reverb lifecycle, Laravel Notifications.
**Success Criteria** (what must be TRUE):
  1. `kardio.Hub` exposes typed topics/streams with subscribe/unsubscribe/broadcast; channels, actions, and jobs broadcast only through explicit `needs { kardio.Hub }` with errors in `fails`, and `kardio check` rejects undeclared hub usage.
  2. `kardio.Hub.Memory` behaves deterministically in tests and `kardio.Hub.Postgres` broadcasts across processes via PostgreSQL `LISTEN/NOTIFY`, selected in `kardio.toml`, with the same typed API and no Redis dependency.
  3. Subscriptions support presence, authorization hooks on subscribe/broadcast, slow-consumer backpressure, message-size limits, and cancellation on disconnect, with typed errors in `fails`.
  4. The generated browser ES-module client matches declared streams (reconnect, heartbeat, typed payloads), `pkg/verify` specs cover hub/channel state machines, and `kardio check` rejects realtime declarations without a model spec and `kardio test` runs those specs.
  5. Realtime reliability/limits hold: catch-up cursors (`Last-Event-ID`/`last_seen_id`), outbox-backed critical events, per-transport/topic/fan-out/message limits, presence-key sanitization, serialize-before-broadcast, and reconnect/heartbeat tests.
  6. Typed `Notification` delivers `db`/`hub`/`mail` channels via queue with read/unread state and action links; other transports stay optional packages.
  7. A change appears in a second browser without app JavaScript: the hub sends only a topic signal, and each browser fetches the page again with its own access rights. A burst of 100 changes causes a bounded number of fetches.
  8. The hub refuses `LISTEN` through a transaction pooler and names `direct_url`. Under fan-out load slow consumers are disconnected, and memory per connection and delivery p99 are recorded (Phase 7.1 method).
  9. Two processes of one release share login, jobs and broadcasts in one test (`docs/research/twelve-factor.md`).
**Plans**: TBD
**UI hint**: no

### Phase 10: Automatic Admin Panel
**Goal**: Kardio ships an automatic yet flexibly configurable admin panel before release, written in Blood with the views and components of Phases 5 and 5.1: resources are auto-discovered from `kardio.Table` models, migrations, and database schema, customized through an ActiveAdmin-style configuration DSL with custom widgets, actions, and views, secured by default (auth, CSRF, masking, audit), and embedded in the single binary without a Node.js toolchain — grounded in prior research and borrowing patterns from `sqlx-admin`.
**Depends on**: Phase 3, Phase 5.1, Phase 6, Phase 7
**Requirements**: ADMIN-01, ADMIN-02, ADMIN-03, ADMIN-04, ADMIN-05, ADMIN-06, ADMIN-07, ADMIN-08, OBS-03, AUDIT-01, DATA-01, ADMIN-09, EXT-01
**Research inputs**: `docs/research/blood-web.md`; `docs/research/views-and-interactivity.md` (what replaces Alpine.js), Django/ActiveAdmin/Nova patterns, form UX, ops cards (Telescope/Pulse/LiveDashboard), audit in same transaction.
**Success Criteria** (what must be TRUE):
  1. A research/design artifact (ADMIN-01) compares ActiveAdmin, Django Admin, Administrate, Filament/Nova-style analogues, and `sqlx-admin`, and fixes the resource auto-discovery contract, configuration DSL, extension points for widgets, actions and views, security defaults, and what is borrowed from `sqlx-admin` (license-compatible).
  2. In a fullstack app with `kardio.Table` models, the admin automatically lists, opens, creates, edits, and deletes records with pagination, sorting, search, filters, typed inputs (FK combobox, tri-state nullable, enums, timestamps, JSON), and field-level validation errors — without per-resource boilerplate.
  3. Resource configuration can override labels/columns/ordering/filters/scopes/field and cell renderers/read-only/masking, and register custom dashboards/widgets (cards, counters, tables, accessible charts), custom pages/views, and row/member/bulk actions (including two-step danger actions) using the shared components with no Node.js build step.
  4. Security defaults hold: unauthenticated or unauthorized requests are denied, every mutation enforces CSRF, masked/read-only fields reject writes, identifiers are schema-allowlisted with bound values, and every mutation records an attributed before/after audit entry in the same transaction; `kardio check` reports missing auth guards and unsafe admin configuration.
  5. `kardio.toml`/`app/admin/` config and `kardio new`/`kardio gen` scaffolds wire admin resources/widgets/examples; `kardio map --json` and `kardio sync` reflect admin resources/widgets/actions; API-mode apps reject admin artifacts; `kardio build --release` embeds admin assets; admin behavior tests run deterministically in memory with no Docker, ports, or network and a fullstack app with admin passes `blood check`, `blood test`, and `blood lint`.
  6. Admin runtime hardening holds: strict CSP without `unsafe-eval`, lists with stable IDs, touched-field validation UX, loading/disabled submits, passwords never re-rendered, jobs/mail/metrics cards, audit in the same transaction, asset manifest/SRI, and CSP checks.
  7. `kardio.Debug` development observability ring buffer/admin cards show recent requests, exceptions, job/mail failures, hub metrics, and slow queries with redaction; production defaults are off unless configured.
  8. A model marked as audited records who changed what, in the same transaction, also for changes made by app code.
  9. CSV import and export stream rows, reuse model validation and report errors by row.
  10. The admin adds no second UI library, and its basic create, list, edit and delete work without JavaScript.
  11. A package of another author can add migrations, routes, settings and admin pages through a documented contract with a version check, and can be removed again; one example package proves it.
**Plans**: TBD
**UI hint**: yes

### Phase 11: Microservices
**Goal**: A module starts as an ordinary service inside one app and moves to its own process with one config line. Kardio generates the client, server side, deadlines, retries and tracing; network failures stay visible in `fails`.
**Depends on**: Phase 2, Phase 3, Phase 7
**Requirements**: SVC-01, SVC-02, SVC-03, SVC-04, SVC-05, SVC-06, SVC-07, SVC-08
**Research inputs**: `docs/research/blood-web.md`; `docs/research/cloud-patterns.md` (module boundaries, signed calls); `docs/research/microservices.md`.
**Prototype first**: a remote layer derived from a service, including how it receives the deadline and trace context.
**Success Criteria** (what must be TRUE):
  1. A new service is one hand-edited file, and calling it from another module is an ordinary function call.
  2. A module that owns its tables moves to its own process through one line in `kardio.toml`, with no change to any `.blood` file.
  3. A service that may become remote declares the network error in `fails` from the start; `kardio check` offers the patch and rejects such calls inside a database transaction.
  4. `kardio dev` runs everything in one process, and one flag runs the real split; one test suite passes for both.
  5. A callee never gets more time than its caller has left, and a call that may have run is not repeated unless it is marked safe to repeat.
  6. `kardio check` rejects a breaking contract change against the main branch and reports tables shared by two services.
  7. `kardio check` rejects module cycles and use of another module's tables, even while everything runs in one process.
  8. A call between services can carry a short-lived signed identity.
**Out of scope**: encryption between services. The platform provides it, for example a service mesh, because Blood has no client certificates yet.
**Plans**: TBD
**UI hint**: no

### Phase 12: Hardening and Ecosystem
**Goal**: Kardio is hardened and released: OpenAPI/typed client/agent MCP surfaces exist; cross-cutting static checks cover views, SQL/schema, SEO, and effects; model-checking stories cover channels/hub and core domain invariants; benchmarks establish performance and size baselines; and the framework is published as a Blood package and listed in HOL.
**Depends on**: Phase 7.1, Phase 10
**Requirements**: HARD-01, HARD-02, HARD-03, HARD-04, API-01, API-02, CLI-11, DX-04, API-03, API-04, API-05, REL-10
**Research inputs**: `docs/research/blood-web.md`; `docs/research/views-and-interactivity.md` (Vite, Inertia), `docs/research/cloud-patterns.md` (API end dates); Laravel Boost MCP/Wayfinder/Phoenix AGENTS.md, OpenAPI 3.1/typed TS client, read-only query CLI, `llms.txt`, benchmarks/publish.
**Success Criteria** (what must be TRUE):
  1. View/template diagnostics, SQL/schema checks, SEO metadata validation, and realtime declaration checks are integrated across `kardio check`/`kardio build` and reported with file/line locations.
  2. `pkg/verify` model-checking stories cover channel/hub state machines and pagination, billing, and permissions invariants, and `kardio test` executes them.
  3. A benchmark suite measures and reports zero-copy request parsing, check-loop latency, and release binary size.
  4. Kardio is published as a Blood package and listed in HOL.
  5. Compile-time OpenAPI 3.1 (`kardio openapi`), problem+json schemas, JSON/HTML/Markdown content negotiation, versioned snapshots, and `kardio gen client ts` typed TypeScript client align with declared routes/channels/streams.
  6. Agent surface ships: read-only `kardio mcp` server over `map`/`check`/`routes`/`db status`/`query`/`explain`/traces, `kardio query --read-only --json` (`schema`/`models`/`explain`/pagination), and generated `AGENTS.md`/`CLAUDE.md` stubs plus `llms.txt`.
  7. Five reference tasks (CRUD with login, a background job, a filtered list, one added field, one override plus an upgrade) have measured baselines for hand-written lines, files touched and repeated facts, and CI fails on an unapproved increase. Results are compared with Rails, Laravel and Phoenix. Baselines are recorded as soon as a phase makes a task possible. The method, the pass marks and the pilot after Phase 6 are in `docs/research/laravel-rails-parity.md`; the owner approves its cost first.
  8. A route group can declare its deprecation and end dates, and responses carry them.
  9. A Vite app works in `kardio dev` and ships inside the release binary; the server needs no Node.js.
  10. Each condition for 1.0 in `STABILITY.md` has a link to its proof before the version is tagged.
  11. The load and failure tests of Phase 7.1 pass on the release candidate.
**Plans**: TBD
**UI hint**: no

### Phase 13: Launch and Adoption
**Goal**: People outside the project find Kardio, try it, put an app in production and stay; every public claim has a proof.
**Depends on**: Phase 7.1 for waves 0 and 1; Phase 12 and the release of 1.0 for waves 2 to 4
**Why two starts**: `STABILITY.md` lets 1.0 out only when three apps of other people have run in production for three months (REL-10). So the first users must come before 1.0, and the public launch after it.
**Requirements**: LAUNCH-01, LAUNCH-02, LAUNCH-03, LAUNCH-04, LAUNCH-05, LAUNCH-06, LAUNCH-07, LAUNCH-08, LAUNCH-09
**Research inputs**: `docs/research/launch-and-adoption.md`, `docs/research/blood-web.md`, `docs/research/presentation.md`, `docs/research/star-invitations.md`, `docs/research/load-and-production-readiness.md`.

| Wave | Work | Starts when |
|---|---|---|
| 0. Ready | Own public app, tutorial tried by strangers, comparison page (LAUNCH-01..03) | Phase 7.1 is closed |
| 1. First people | Three outside apps, helped personally (LAUNCH-04) | Four of five strangers finished the tutorial |
| 2. Proof | Benchmark entries and the public test of agents (LAUNCH-05, LAUNCH-06) | 1.0 is released and the method page is ready |
| 3. Launch | Show HN and the Blood Discord; on other days Product Hunt, r/webdev, Changelog News, technical articles (LAUNCH-07) | Wave 2 is public, and the owner has a free week |
| 4. Presence | Skill and plugin catalogs, Context7, deploy template, talks, podcasts, regional sites (LAUNCH-08) | After the launch, without an end |

**Success Criteria** (what must be TRUE):
  1. The own app is public, its source is open, and it runs on a released version of Kardio.
  2. Five strangers tried the tutorial, at least four finished without help, and each place where someone stopped has a fix or an issue.
  3. Three outside apps run in production with the consent of their authors; REL-10 links to them.
  4. The comparison page has a date, sources and a section on where the other framework is the better choice.
  5. The benchmark entries are merged or have a written refusal; before that, Http11Probe and the checks of HttpArena ran privately and their failures are fixed. The page shows the tests Kardio loses.
  6. The test of agents has 15 to 20 tasks and three conditions, and publishes prompts, results and failures.
  7. Every command in the demo and in the posts was run on a clean machine on the day of the post.
  8. Each catalog entry and manifest is generated from one source, and CI fails when one is out of date.
  9. A review 30 days after the launch counts active outside repositories from public data and decides what comes next.
**Stop conditions**: fewer than four of five finish the tutorial: no promotion. No outside app 90 days after wave 1 starts: talk to the people who left, and do not launch. Fewer than five new outside repositories 30 days after the launch: back to wave 1. Support takes more than half of the owner's time: pause.
**Limits**: the thresholds are our proposals, no source gives them. The owner writes the posts and answers them. No paid promotion, no requests for votes, no bulk submissions to lists. Entries made before the launch keep their own rules.
**Plans**: TBD
**UI hint**: yes

## Progress

**Execution Order:**
1 → 2 → 2.1 → 2.2 → 3 → 3.1 → 3.2 → 3.3 → 4 → 5 → 5.1 → 5.2 → 6 → 7 → 7.1 → 9 → 10 → 12 → 13 → 8 → 11

Phases 8 and 11 keep their numbers but come last: neither a complete framework nor 1.0 needs brokers or microservices (`docs/research/laravel-rails-parity.md`).
Waves 0 and 1 of Phase 13 run beside Phases 9 to 12, because 1.0 needs the first outside apps.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. CLI and Agent Contract | 7/7 | Complete    | 2026-12-26 |
| 2. HTTP, Routing, and Channels | 30/30 | Complete    | 2026-12-27 |
| 2.1. CLI Output and Questions | 8/8 | Complete    | 2026-12-31 |
| 2.2. Releases and Upgrades | 17/17 | Complete    | 2026-12-31 |
| 3. Models, Migrations, and Database | 22/22 | Complete    | 2026-12-29 |
| 3.1. Local Development | 7/7 | Complete, debt in 3.3 | 2026-12-31 |
| 3.2. Production Foundations | 6/6 | Complete, debt in 7.1 | 2026-12-31 |
| 3.3. One Command Starts the App | 7/7 | Complete, debt in 7.1 | 2027-01-01 |
| 4. Optional ActiveRecord-Style Query Layer | 0/0 | Not started | - |
| 5. Views, Forms, Components, and SEO | 0/0 | Not started | - |
| 5.1. Interactivity and Drop-in JavaScript | 0/0 | Not started | - |
| 5.2. Mail, Storage, Cache, and Limits | 0/0 | Not started | - |
| 6. Login and Access Rules | 0/0 | Not started | - |
| 7. Jobs, Runtime Ops, Dev Loop, and Build | 0/0 | Not started | - |
| 7.1. Load and Failure | 0/0 | Not started | - |
| 8. Redis, Events, and Message Brokers | 0/0 | Not started | - |
| 9. Realtime Hub and Broadcasts | 0/0 | Not started | - |
| 10. Automatic Admin Panel | 0/0 | Not started | - |
| 11. Microservices | 0/0 | Not started | - |
| 12. Hardening and Ecosystem | 0/0 | Not started | - |
| 13. Launch and Adoption | 0/0 | Not started | - |
