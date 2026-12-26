# Roadmap: Kardio

## Overview

Kardio starts from a tested Blood 0.0.23 seed library (Phase 0, validated) and builds the framework in five phases: first the `kardio` CLI and agent contract over the Blood compiler; then the HTTP router, request/response model, middleware, and realtime channels; then models, `kardio.Table` codegen, migrations, and SQLite/PostgreSQL persistence; then background jobs, schedules, the check-first dev loop, and single-binary/WASM builds; finally static template checks, invariant model checking, benchmarks, and package publication. Every phase is verified by `blood check`, `blood test`, and `blood lint` on generated apps, and machine-readable output stays on the versioned schemas in `schemas/`.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [ ] **Phase 1: CLI and Agent Contract** - Scaffold, check, generate, introspect, sync, and selectively test Kardio apps through a stable JSON CLI over the Blood compiler.
- [ ] **Phase 2: HTTP, Routing, and Channels** - Serve and test routes, middleware groups, request types, and realtime channels over `kardio.Http` with a compiled route tree.
- [ ] **Phase 3: Models, Migrations, and Database** - Lower models to typed SQL, migrations, and drift checks across SQLite, PostgreSQL, and `Db.Memory`.
- [ ] **Phase 4: Jobs, Dev Loop, and Build** - Run background jobs and schedules, watch-check development, and ship single-binary or pure-handler WASM builds.
- [ ] **Phase 5: Hardening and Ecosystem** - Add static template checks, invariant model-checking stories, benchmarks, and package publication.

## Phase Details

### Phase 1: CLI and Agent Contract
**Goal**: A developer or coding agent can scaffold, check, generate, introspect, sync, and selectively test a Kardio app through a stable, machine-readable `kardio` CLI over the Blood compiler.
**Depends on**: Nothing (first phase)
**Requirements**: CLI-01, CLI-02, CLI-03, CLI-04, CLI-05, CLI-06, CLI-07, CLI-08, CLI-09, EFFECT-01, TLS-01, TEST-01
**Success Criteria** (what must be TRUE):
  1. `kardio new myapp --dry-run --json` previews every planned file and unified diff without writing; `kardio new myapp` creates the fixed layout and the generated app, like the existing seed, passes `blood check`, `blood test`, and `blood lint`.
  2. `kardio check --json` emits schema-versioned diagnostics: an undeclared `needs` service or unhandled failure yields an error with a stable `kardio::...` code, contract diff, hint, and applyable unified-diff patch, exiting 1; a production direct-TLS profile yields a warning with a patch hint.
  3. `kardio gen resource Invoice --fields "title:str,total:u64" --dry-run --json` writes nothing and returns planned files, diffs, `create`/`update`/`skip`, and next commands; a real run writes atomically and refuses to overwrite user-edited generated files without `--force`.
  4. `kardio map --json`, `kardio routes --json`, and `kardio sync --check` expose accurate project data; `sync --check` exits 1 when `SKILLS.md` would change.
  5. `kardio test --changed --json` runs only affected tests and `pkg/verify` invariants, reporting shrunk counterexamples with replay tokens; generated tests and the smoke test run through the deterministic in-memory prelude with no Docker, ports, or network.
**Plans**: TBD
**UI hint**: no

### Phase 2: HTTP, Routing, and Channels
**Goal**: Kardio apps serve and test HTTP routes, middleware groups, typed request/response handlers, and realtime channels over `kardio.Http` with a compile-time route tree, zero-copy request views, and structured request/connection scopes.
**Depends on**: Phase 1
**Requirements**: HTTP-01, HTTP-02, HTTP-03, HTTP-04, HTTP-05, HTTP-06, RT-01, RT-02
**Success Criteria** (what must be TRUE):
  1. A generated app exposes HTTP routes declared only in `app/routes.blood`; `kardio check` rejects duplicate routes, handlers without routes, and routes pointing at undeclared actions.
  2. `kardio.Http` serves those routes over `pkg/http` bound to `127.0.0.1` or a Unix socket by default, and `kardio.Http.Memory` exercises the same routes in memory with no Docker, ports, or network.
  3. Handlers receive `kardio.Json<T>` bodies and return `kardio.Created<T>` responses as HTTP 201; invalid payloads return `kardio.ValidationError` naming the field instead of trapping; path params and body slices arrive as borrowed `view` views and no runtime route parser is shipped.
  4. Middleware declared around a route group in `app/routes.blood` applies to every route in that group.
  5. A WebSocket channel handles connect/event/disconnect with per-connection state, is rejected by `kardio check` when `channels` is marked `realtime` and no model spec exists, and cancels scoped child work and in-flight `needs` calls when the connection drops.
**Plans**: TBD
**UI hint**: no

### Phase 3: Models, Migrations, and Database
**Goal**: Models combine refinement types and `kardio.Table` mapping into generated typed SQL operations, ordered migrations, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Depends on**: Phase 2
**Requirements**: MOD-01, MOD-02, MOD-03, DB-01, DB-02, MIG-01, MIG-02
**Success Criteria** (what must be TRUE):
  1. A model in `app/models/` using `std.Json` and `kardio.Table(name: "...")` yields generated SQL mapping/schema metadata and per-model typed insert/get/update/query operations; handlers contain no dynamic SQL.
  2. Invalid refinement input returns `kardio.ValidationError` with the exact field and a patch hint in `kardio check --json`; direct construction traps; no side effects occur on failed validation.
  3. `kardio db migrate`, `kardio db rollback [--to VERSION]`, and `kardio db status --json` apply and revert ordered migrations, and status reports applied/pending plus drift entries (`table`, `model`, `missing_columns`, `extra_columns`).
  4. The same model operations work through SQLite (`pkg/sql` + `bsqlite`) and PostgreSQL (`pkg/pg`) layers, `kardio.Db.Memory` matches them in deterministic tests, and `kardio check` reports SQL/schema drift diagnostics.
**Plans**: TBD

### Phase 4: Jobs, Dev Loop, and Build
**Goal**: Background jobs and cron schedules run reliably through a persistent retrying queue, while `kardio dev` gives a check-first development loop and `kardio build` ships a single release binary or pure-handler WASM module under the TLS guardrail.
**Depends on**: Phase 3
**Requirements**: JOB-01, JOB-02, JOB-03, DEV-01, BUILD-01, BUILD-02, BUILD-03
**Success Criteria** (what must be TRUE):
  1. Jobs in `app/jobs/` declare queue, retries, and `needs`/`fails`; `kardio check` rejects a job whose queue is not declared in `kardio.toml` and cron schedules that are invalid or target unknown jobs.
  2. `kardio.Queue` runs jobs with retries/backoff through its persistent layer over `pkg/schedule`, while `kardio.Queue.Inline` runs them inline in tests with deterministic results.
  3. `kardio dev` runs `blood check` on every save for fast feedback, only rebuilds and restarts when the check is green, and prints the TLS boundary warning when a production profile requests direct TLS.
  4. `kardio build --release` produces a single native binary embedding migrations and static assets; `--target wasm32` produces a compact `.wasm` module for handlers whose `needs` are pure only; production direct-TLS builds are refused without an explicit override.
**Plans**: TBD

### Phase 5: Hardening and Ecosystem
**Goal**: Kardio is hardened and released: templates are statically checked, model-checking stories cover channels and core domain invariants, benchmarks establish performance and size baselines, and the framework is published as a Blood package and listed in HOL.
**Depends on**: Phase 4
**Requirements**: HARD-01, HARD-02, HARD-03, HARD-04
**Success Criteria** (what must be TRUE):
  1. HTML templates are statically verified where enabled, with template and SQL descriptor errors reported with file/line diagnostics at check/build time.
  2. `pkg/verify` model-checking stories cover channel state machines and pagination, billing, and permissions invariants, and `kardio test` executes them.
  3. A benchmark suite measures and reports zero-copy request parsing, check-loop latency, and release binary size.
  4. Kardio is published as a Blood package and listed in HOL.
**Plans**: TBD

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4 → 5

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. CLI and Agent Contract | 0/0 | Not started | - |
| 2. HTTP, Routing, and Channels | 0/0 | Not started | - |
| 3. Models, Migrations, and Database | 0/0 | Not started | - |
| 4. Jobs, Dev Loop, and Build | 0/0 | Not started | - |
| 5. Hardening and Ecosystem | 0/0 | Not started | - |
