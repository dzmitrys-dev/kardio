# Requirements: Kardio

**Defined:** 2026-12-26
**Core Value:** A developer or coding agent can scaffold, check, test, and ship a full-stack Blood web app through one canonical layout and a stable machine-readable CLI, with every effect and failure declared in the function signature.

## v1 Requirements

Requirements for initial release. Each maps to exactly one roadmap phase.

> The Phase 0 seed (validated in PROJECT.md) is already shipped. The requirements below cover the remaining scope to reach the Kardio target surface.

### CLI & Agent Contract

- [ ] **CLI-01**: Every command except `kardio dev` accepts `--json`, emitting a single schema-versioned JSON object on stdout with no banner or ANSI escapes, human logs on stderr, and deterministic ordering (files by path; diagnostics by file, line, column, code)
- [ ] **CLI-02**: Commands return exit code `0` on success, `1` when findings are reported, `2` on usage/config errors, and `3` on internal errors; JSON failures before a result exists emit an error envelope with a stable `kardio::<area>::<slug>` code, message, and hint
- [ ] **CLI-03**: `kardio new <app> [--db sqlite|postgres]` creates `kardio.toml`, `SKILLS.md`, `app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`, an initial migration in `migrations/`, and a smoke test in `tests/`, refuses a non-empty target directory, and supports `--dry-run --json` matching `schemas/gen.schema.json`
- [ ] **CLI-04**: `kardio sync [--check] [--json]` regenerates the machine-maintained sections of `SKILLS.md` (routes, models, services, migration status, command cheatsheet); `--check` exits `1` if the file would change
- [ ] **CLI-05**: `kardio gen <action|model|job|channel|resource> <Name>` scaffolds from the single project template; `--dry-run --json` returns planned files, unified diffs, `create`/`update`/`skip` actions, and follow-up commands without writing; real runs write atomically and refuse to overwrite user-edited generated files unless `--force`
- [ ] **CLI-06**: `kardio check [PATH] [--json]` runs Blood type/ownership checks plus route-table validity, SQL/schema-vs-migrations, `needs`/`fails` contracts, layout conventions (one handler per file in `app/actions/`, routes only in `app/routes.blood`), and safety warnings, emitting `schemas/check.schema.json` diagnostics with stable codes, contract diffs (`expected`/`found`/`missing`/`unexpected`), hints, and optional unified-diff patches
- [ ] **CLI-07**: `kardio map [--json]` returns routes, channels, models, jobs, migrations, and the connecting graph (`route -> input type -> needs -> fails -> tables -> jobs`) conforming to `schemas/map.schema.json`
- [ ] **CLI-08**: `kardio routes [--json]` lists routes and channels as compiled: method, path, handler, input/output type, `needs`, `fails`, and middleware
- [ ] **CLI-09**: `kardio test [TARGET...] [--changed] [--json]` runs only tests reachable from targets or files changed in git since the last green run, runs `pkg/verify` invariant specs, reports shrunk counterexamples with a replay token, and exits `2` on zero matches

### Effects & Safety

- [ ] **EFFECT-01**: Every handler, job, and model declares external access in `needs { ... }` and domain failures in `fails { ... }`; `kardio check` rejects undeclared service use and unhandled failure types with a contract diagnostic and patch hint, and effects are never fetched from ambient state
- [ ] **TLS-01**: `kardio check` reports production profiles that request direct TLS or a non-loopback plaintext bind without a proxy as a warning with a patch hint; `tls = "direct-dev"` is honored only for local development

### Testing

- [ ] **TEST-01**: `kardio new` and generators ship a deterministic test prelude (`kardio.Db.Memory`, `kardio.Queue.Inline`, `std.sys.Clock.Fixed`, `std.sys.MemFs`) and smoke test, so integration tests run with fixed time, in-memory files, inline queues, and no Docker, ports, or network

### HTTP & Routing

- [ ] **HTTP-01**: `kardio.Http` is the default server layer over Blood's `pkg/http`, binding `127.0.0.1` or a Unix socket by default; `kardio.Http.Memory` exercises the same routes in memory with no Docker, ports, or network
- [ ] **HTTP-02**: `app/routes.blood` is the only route table for HTTP routes, middleware, and channels; `kardio check` rejects duplicate routes, unreferenced actions, handlers without routes, and routes pointing at undeclared actions
- [ ] **HTTP-03**: `kardio check` lowers the route table into plain compile-time dispatch tables with no runtime route parser; headers, path params, and body slices reach handlers as borrowed `view str` / `view [u8]` without extra allocation
- [ ] **HTTP-04**: Handlers accept typed request bodies via `kardio.Json<T>` and return 201 responses via `kardio.Created<T>`; decode failures go through the validation boundary returning `kardio.ValidationError` instead of trapping
- [ ] **HTTP-05**: Middleware is declared in `app/routes.blood` around route groups and applies to the group's routes, never ad hoc inside handlers
- [ ] **HTTP-06**: HTTP requests execute in structured scopes; dropping the client connection cancels the request scope and its child tasks, including in-flight `needs` calls

### Realtime Channels

- [ ] **RT-01**: WebSocket channels are declared in `app/routes.blood` with per-connection state and explicit `needs`/`fails` contracts; `kardio check` rejects a channel whose state machine has no model spec when `channels` is marked `realtime`
- [ ] **RT-02**: Channel connections use structured request/connection scopes so disconnects cancel in-flight channel work and propagate cancellation to `needs` calls

### Models & Validation

- [ ] **MOD-01**: Models in `app/models/` combine `std.Json` serialization with `@derive(kardio.Table(name: "..."))` SQL mapping; `kardio gen`/`kardio check` lower model declarations into SQL column mapping, SELECT/INSERT/UPDATE fragments, and schema metadata
- [ ] **MOD-02**: Validation lives in refined `where` types in `app/models/`; untrusted input crosses a validating boundary returning `kardio.ValidationError` with the exact field, direct construction traps on violation, and `kardio check --json` reports validation failures with the exact field and a patch hint
- [ ] **MOD-03**: Per-model typed operations (`insert`, `get`, `update`, `query`, or equivalent generated wrappers) are generated from model declarations so handlers contain no dynamic SQL

### Database & Migrations

- [ ] **DB-01**: `kardio.Db` provides SQLite (over `pkg/sql` + `bsqlite`) and PostgreSQL (over `pkg/pg`) layers that validate refinements before any side effect and expose typed per-model operations
- [ ] **DB-02**: `kardio.Db.Memory` offers deterministic in-memory parity with the SQL layers for tests and local prototypes
- [ ] **MIG-01**: `migrations/` contains ordered SQL migrations aligned with `kardio.Table` models; `kardio db migrate|rollback|status` applies and reverts in order, and `status --json` reports applied/pending plus drift entries (`table`, `model`, `missing_columns`, `extra_columns`)
- [ ] **MIG-02**: `kardio check` verifies `migrations/` against `kardio.Table` model definitions and reports schema/SQL contract diagnostics

### Background Jobs & Queue

- [ ] **JOB-01**: Jobs in `app/jobs/` declare queue, retry settings, and explicit `needs`/`fails`; `kardio check` verifies every job's queue name is declared in `kardio.toml`
- [ ] **JOB-02**: `app/jobs/schedules.blood` declares cron schedules; `kardio check` validates schedule syntax and that each schedule targets a declared job
- [ ] **JOB-03**: `kardio.Queue` provides a persistent layer with retries/backoff over `pkg/schedule`, alongside `kardio.Queue.Inline` for deterministic inline execution in tests

### Dev Loop & Build

- [ ] **DEV-01**: `kardio dev [--port N] [--profile dev]` watches source files, runs `blood check` on every save for fast feedback, rebuilds and restarts only when the check is green, and warns if a production profile requests direct TLS
- [ ] **BUILD-01**: `kardio build --release [--out PATH]` produces a single release binary embedding migrations and static assets
- [ ] **BUILD-02**: `kardio build --release --target wasm32` builds handlers whose `needs` contain only pure capabilities into a compact `wasm32-unknown-unknown` `.wasm` module
- [ ] **BUILD-03**: `kardio build --release` refuses production builds that enable direct TLS while Blood's TLS stack is unaudited unless an explicit override is passed

### Hardening & Ecosystem

- [ ] **HARD-01**: HTML templates are statically verified where enabled; template and SQL descriptors are checked at build/check time and template errors are reported with file/line diagnostics
- [ ] **HARD-02**: `pkg/verify` model-checking stories cover channel state machines and pagination, billing, and permissions invariants, and are runnable through `kardio test`
- [ ] **HARD-03**: A benchmark suite measures and reports zero-copy request parsing, check-loop latency, and release binary size
- [ ] **HARD-04**: Kardio is published as a Blood package and listed in HOL

## v2 Requirements

Deferred to future release. Tracked but not in current roadmap.

### Security

- **SEC-01**: Production direct TLS termination without a reverse proxy once Blood's TLS/cryptography stack is audited

### Database

- **DBX-01**: Additional database drivers beyond SQLite and PostgreSQL

### Tooling

- **GEN-01**: Native compiler support for `@kardio.*` attributes and `@derive(kardio.Table)` once Blood supports package-defined attributes/derives

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| Runtime DI container, inheritance, or service locator | Explicit `service`/`layer`/`provide` only; layers remain plain Blood services (SPEC §2.2) |
| Hidden global state or ambient effect fetch | Every handler, job, and model declares effects in `needs` and failures in `fails` (SPEC §2.1) |
| Reflection magic or runtime route parser | Route tree is lowered at check/build time; no runtime route parser is shipped (SPEC §5) |
| Generated DTO boilerplate / lifetime annotations in handler signatures | Refinement types, `@derive`, and borrowed `view` slices cover this (SPEC §1, §4) |
| Replacing Caddy/nginx/HAProxy/Cloudflare with unaudited Blood TLS in production | Blood crypto/TLS are unaudited; proxy-terminated TLS is the default (SPEC §2.4) |
| Dynamic SQL in handlers | Typed per-model generated methods only (SPEC §4.3) |
| Multiple route/model DSLs or alternative project layouts | One canonical style enforced by `kardio check` (SPEC §2.3) |
| Docker, ports, or network in tests | Deterministic in-memory prelude with substituted effects (SPEC §6.2) |
| Production use or API stability guarantees while pre-alpha | API, CLI output, and generated layout may change before 1.0 (README) |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| CLI-01 | Phase 1 | Pending |
| CLI-02 | Phase 1 | Pending |
| CLI-03 | Phase 1 | Pending |
| CLI-04 | Phase 1 | Pending |
| CLI-05 | Phase 1 | Pending |
| CLI-06 | Phase 1 | Pending |
| CLI-07 | Phase 1 | Pending |
| CLI-08 | Phase 1 | Pending |
| CLI-09 | Phase 1 | Pending |
| EFFECT-01 | Phase 1 | Pending |
| TLS-01 | Phase 1 | Pending |
| TEST-01 | Phase 1 | Pending |
| HTTP-01 | Phase 2 | Pending |
| HTTP-02 | Phase 2 | Pending |
| HTTP-03 | Phase 2 | Pending |
| HTTP-04 | Phase 2 | Pending |
| HTTP-05 | Phase 2 | Pending |
| HTTP-06 | Phase 2 | Pending |
| RT-01 | Phase 2 | Pending |
| RT-02 | Phase 2 | Pending |
| MOD-01 | Phase 3 | Pending |
| MOD-02 | Phase 3 | Pending |
| MOD-03 | Phase 3 | Pending |
| DB-01 | Phase 3 | Pending |
| DB-02 | Phase 3 | Pending |
| MIG-01 | Phase 3 | Pending |
| MIG-02 | Phase 3 | Pending |
| JOB-01 | Phase 4 | Pending |
| JOB-02 | Phase 4 | Pending |
| JOB-03 | Phase 4 | Pending |
| DEV-01 | Phase 4 | Pending |
| BUILD-01 | Phase 4 | Pending |
| BUILD-02 | Phase 4 | Pending |
| BUILD-03 | Phase 4 | Pending |
| HARD-01 | Phase 5 | Pending |
| HARD-02 | Phase 5 | Pending |
| HARD-03 | Phase 5 | Pending |
| HARD-04 | Phase 5 | Pending |

**Coverage:**
- v1 requirements: 38 total
- Mapped to phases: 38
- Unmapped: 0 ✓

---

*Requirements defined: 2026-12-26*
*Last updated: 2026-12-26 after initial roadmap mapping*
