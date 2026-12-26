# Roadmap

Status: **WIP**. Order may change as Blood's pre-1.0 compiler evolves.

## Phase 0 — Seed (done)

- [x] Blood library package `kardio` (`package.blood`, namespace `kardio`).
- [x] `Email` refinement (`where`) plus `parse_email` validation boundary.
- [x] Domain errors: `ValidationError`, `DbError`, `QueueError`, `Created<T>`.
- [x] `kardio.Db` service + `Db.Memory` layer; `kardio.Queue` service + `Queue.Inline` layer.
- [x] `create_user` action with explicit `needs` / `fails`.
- [x] Deterministic in-memory integration tests via `provide`.
- [x] Architecture spec, CLI contract, JSON schemas, app templates, implementation notes.

## Phase 1 — `kardio` CLI and agent contract

- [ ] `kardio new`, `kardio sync`, `kardio check`, `kardio routes`, `kardio map` over `blood` compiler.
- [ ] Stable `check.schema.json` output with contract diffs and patch hints.
- [ ] `kardio gen ... --dry-run --json` for action/model/job/channel/resource.
- [ ] `kardio test --changed --json` with selective runs and `pkg/verify` replay tokens.
- [ ] Production TLS guardrail in `check` and `build`.

## Phase 2 — HTTP, routing, channels

- [ ] `kardio.Http` service and `kardio.Http.Memory` test adapter over `pkg/http`.
- [ ] Compiled route tree from `app/routes.blood`; zero-copy `view` request slices.
- [ ] Middleware groups; `kardio.Json<T>` / `kardio.Created<T>` wrappers.
- [ ] Realtime channels in the Phoenix style with structured request/connection scopes.
- [ ] Connection cancellation propagates to `needs` calls.

## Phase 3 — Models, migrations, database

- [ ] `kardio.Table` codegen: SQL mapping, typed insert/get/update/query descriptors.
- [ ] `kardio db migrate|rollback|status` and schema drift checks.
- [ ] SQLite layer over `pkg/sql` + `bsqlite`; PostgreSQL layer over `pkg/pg`.
- [ ] `kardio.Db.Memory` parity with SQL layers for tests.

## Phase 4 — Jobs, schedules, WASM

- [ ] `kardio.Queue` persistent layer, retries/backoff via `pkg/schedule`.
- [ ] Job schedules and `kardio check` validation.
- [ ] `kardio dev` check-first watch loop.
- [ ] `kardio build --release` single binary; `--target wasm32` for pure handlers.

## Phase 5 — Hardening and ecosystem

- [ ] Model checking stories for channels and pagination/billing/permissions invariants.
- [ ] Template compilation and static checks.
- [ ] Benchmark suite (zero-copy parsing, check loop, binary size).
- [ ] Package publish and HOL listing.
