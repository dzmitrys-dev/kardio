# Kardio

## What This Is

Kardio is a full-stack web framework for the Blood language that bundles HTTP routing, validated models, migrations, background jobs, realtime channels, an agent-friendly CLI/scaffold generator, and a single-binary build. It is for Blood application developers and coding agents building web services with explicit contracts: no runtime DI container, hidden global state, reflection magic, generated DTO boilerplate, or lifetime annotations in handler signatures. The repository currently holds a compilable Blood 0.0.23 seed library, the target architecture spec, CLI contract, JSON schemas, and app templates; the `kardio` CLI binary is not implemented yet.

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

- [ ] **CLI & agent contract** — stable JSON contract, exit codes, `new`, `sync`, `check`, `gen`, `routes`, `map`, `test`, effects enforcement, TLS check warning, deterministic test prelude (`CLI-01`–`CLI-09`, `EFFECT-01`, `TLS-01`, `TEST-01`)
- [ ] **HTTP, routing & channels** — `kardio.Http`/`Http.Memory`, sole `app/routes.blood` table, compile-time dispatch, `kardio.Json<T>`/`kardio.Created<T>`, middleware groups, realtime channels, structured cancellation (`HTTP-01`–`HTTP-06`, `RT-01`–`RT-02`)
- [ ] **Models, migrations & database** — `kardio.Table` codegen, generated typed ops, refinement validation, SQLite/PostgreSQL layers, `Db.Memory` parity, ordered migrations and schema drift (`MOD-01`–`MOD-03`, `DB-01`–`DB-02`, `MIG-01`–`MIG-02`)
- [ ] **Jobs, schedules & queue** — job/queue validation, cron schedules, persistent retrying queue over `pkg/schedule` (`JOB-01`–`JOB-03`)
- [ ] **Dev loop & build targets** — check-first `kardio dev`, single-binary release, WASM pure handlers, production TLS refusal (`DEV-01`, `BUILD-01`–`BUILD-03`)
- [ ] **Hardening & ecosystem** — static template verification, `pkg/verify` invariant stories, benchmarks, package publish and HOL listing (`HARD-01`–`HARD-04`)

### Out of Scope

- Runtime DI container, inheritance, or service locator — explicit `service`/`layer`/`provide` only; layers remain plain Blood services.
- Hidden global state or ambient capability fetch — every handler, job, and model declares `needs` and `fails` in its signature.
- Reflection magic or a runtime route parser — route tree is lowered into compile-time dispatch tables.
- Generated DTO boilerplate and lifetime annotations in handler signatures — refinements, `@derive`, and borrowed `view` slices cover this.
- Replacing Caddy, nginx, HAProxy, or Cloudflare with unaudited Blood TLS in production — safe TLS boundary (proxy terminates TLS; direct TLS is dev-only).
- Dynamic SQL in handlers — only generated typed per-model operations are allowed.
- Multiple route/model DSLs or alternative project layouts — one canonical style enforced by `kardio check`.
- Docker, ports, or network as test dependencies — deterministic in-memory tests through `provide { ... }`.
- Production use or API stability guarantees while pre-alpha — API, CLI output, and generated layout may change before 1.0.

## Context

- Blood 0.0.23 toolchain is the target. The `src/` seed compiles and passes `blood check`, `blood test`, and `blood lint` with 6 tests.
- Blood 0.0.23 limitations: no package-defined attributes or derives (`@kardio.*`, `@derive(kardio.Table)`), no generic CRUD service operation, `str.contains` is rejected in `where` totality checks (seed uses a pure `has_at` loop helper), and `Email.check(s)` is unsupported for `str` (seed uses `parse_email`). Target attributes/derives must be lowered by `kardio gen` / `kardio check` into plain Blood wrappers; per-model typed SQL wrappers are generated.
- Stateful layers require a non-generic helper for initialization (`new_db_state()` / `new_queue_state()` wrap `std.sync.Mutex.new(...)`).
- Domain errors are explicit value structs deriving `Show, Eq` and listed in `fails` rows. Validation happens before side effects.
- Developer-facing success metric: `blood check`, `blood test`, and `blood lint` all pass on the existing seed and on every generated app; `kardio dev` keeps the loop fast by running `blood check` on every save and rebuilding only on green.
- Target runtime: Blood 0.0.23 toolchain; release is a single native binary; `wasm32-unknown-unknown` is optional for pure handlers.
- Repository layout: `package.blood`, `src/` seed, `docs/SPEC.md`, `docs/CLI.md`, `docs/IMPLEMENTATION-NOTES.md`, `schemas/`, `templates/`.
- Open questions from `docs/SPEC.md` §9: whether `kardio.Table` is a compiler derive or a `kardio gen` codegen step until user derives exist; exact stable schema for the `kardio check --json` envelope vs wrapping compiler diagnostics; HTML template engine choice and static-check integration; channel state-machine model spec format for `pkg/verify`; WASM packaging for pure routes and how much of `kardio.Http` compiles on `wasm32`.

## Constraints

- **Tech stack**: Blood 0.0.23 package `kardio`; `src/` must not contain `@kardio.*` or `@derive(kardio.Table)` (target-surface examples only in docs); lower them via `kardio gen` / `kardio check`.
- **Canonical style**: routes only in `app/routes.blood`; one handler per file in `app/actions/`; validation in refined `where` types in `app/models/`; effects declared in `needs`/`fails`; generators always produce the same layout, enforced by `kardio check`.
- **Contracts**: `schemas/*.schema.json` are stable contracts; bump `schema_version` for breaking changes; `--json` output is one versioned object, deterministic ordering, no banner/ANSI; errors are namespaced `kardio::<area>::<slug>`; exit codes 0/1/2/3.
- **Effects**: every handler, job, and model declares `needs { ... }` and `fails { ... }`; compiler/check enforce declared services and handled failure types; no effects fetched from ambient state.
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
| Default to loopback HTTP or a Unix socket behind a proxy; allow direct TLS only for local dev | Blood cryptography and TLS are early pre-alpha and unaudited | — Pending |

---

*Last updated: 2026-12-26 after initial ingest from `docs/SPEC.md`, `docs/CLI.md`, and `docs/IMPLEMENTATION-NOTES.md`*
