<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/kardio-logo-on-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/kardio-logo-on-light.svg">
    <img alt="Kardio" src="docs/assets/kardio-logo-on-light.svg" width="360">
  </picture>
</h1>

**A full-stack web framework for [Blood](https://github.com/anomalyco/blood).**

Explicit `needs` / `fails` contracts · borrowed `view` without lifetimes · agent-first CLI · single compiled binary

[![Status: WIP](https://img.shields.io/badge/status-WIP-orange)](#status)
[![Blood](https://img.shields.io/badge/Blood-0.0.23-b31b1b)](https://github.com/anomalyco/blood)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

</div>

> [!WARNING]
> **Kardio is a work in progress (pre-alpha).** Blood is early pre-alpha too; its cryptography and TLS are
> unaudited. Kardio's API, CLI output and generated layout may change before 1.0. Do not run it in
> production, and do not terminate TLS directly in production with Blood's unaudited TLS stack.

Kardio takes the productivity of Rails, the expressiveness of Laravel, the realtime concurrency of
Phoenix and the single-binary packaging of Loco — and drops runtime magic, hidden globals and
boilerplate. Every handler, job and model declares the capabilities it uses (`needs`) and the domain
errors it raises (`fails`) in its signature. A human and a coding agent see the whole contract on the
first line of the function.

## Contents

- [Status](#status)
- [Principles](#principles)
- [Application layout](#application-layout)
- [Programming model](#programming-model)
- [Performance and memory](#performance-and-memory)
- [Built for coding agents](#built-for-coding-agents)
- [CLI surface](#cli-surface)
- [What is in this repository today](#what-is-in-this-repository-today)
- [Repository layout](#repository-layout)
- [Design influences](#design-influences)
- [Roadmap](#roadmap)
- [License](#license)

## Status

**WIP — design plus a small, tested Blood 0.0.23 seed.**

The seed in [`src/`](src) compiles, passes `blood check`, `blood test` and `blood lint`:

- refined `Email` type with Blood's `where` clause;
- `Db` and `Queue` services with deterministic `Db.Memory` and `Queue.Inline` layers;
- `create_user` action with explicit `needs { kardio.Db, kardio.Queue, std.sys.Clock }` and
  `fails { ValidationError, DbError, QueueError }`;
- integration tests wired with `provide { ... }` — no mocks, no Docker, no network.

The full architecture and target surface are specified in [`docs/SPEC.md`](docs/SPEC.md), the CLI
contract in [`docs/CLI.md`](docs/CLI.md), and Blood 0.0.23 implementation notes in
[`docs/IMPLEMENTATION-NOTES.md`](docs/IMPLEMENTATION-NOTES.md). The `kardio` binary itself is not
implemented yet — see [`ROADMAP.md`](ROADMAP.md).

## Principles

1. **No hidden dependencies.** Handlers, jobs and models name database, clock, queue and network
   access in `needs { ... }`; domain failures go in `fails { ... }`. The first line of a function is
   its contract.
2. **Conventions with a transparent exit.** The project skeleton, router and migrations work by
   default, but any layer (`kardio.Http`, `kardio.Db`, `kardio.Queue`) can be replaced with a plain
   function or a `provide { ... }` layer — no DI container, no inheritance.
3. **One canonical style.** Each task has one prescribed way to express it, so agents do not mix
   three DSLs in neighbouring files.
4. **Safe TLS boundary.** Kardio listens on local HTTP or a Unix socket behind Caddy, nginx, HAProxy
   or Cloudflare by default, and warns loudly if a production profile tries to terminate TLS itself
   while Blood's TLS stack is unaudited.

## Application layout

Fixed and flat, so a person or an agent finds any entry point in one tree read:

```text
kardio.toml          app config, environment profiles, enabled capabilities
SKILLS.md            compact agent guide generated and refreshed by `kardio sync`
app/routes.blood     single route table: HTTP routes, WebSocket channels, middleware
app/actions/         handlers, one scenario per file (no fat controllers)
app/models/          data structures, refinement rules, SQL mapping via @derive
app/jobs/            background tasks and schedules
migrations/          ordered SQL migrations, schema checked by `kardio check`
tests/               fast integration and property tests with substituted effects
```

## Programming model

Target surface for a Kardio app (see the note below the example):

```blood
type Email = str where self.contains("@") && self.len >= 5

@derive(std.Json, kardio.Table(name: "users"))
struct User {
    id: u64,
    email: Email,
    @std.Json(omit_empty: true)
    name: Option<str>,
}

@kardio.post("/users")
fn create_user(body: kardio.Json<User>) -> kardio.Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { kardio.ValidationError, kardio.DbError }
{
    let user = kardio.Db.insert(body.value)?
    kardio.Queue.push(SendWelcome { user_id: user.id })?
    kardio.Created(user)
}
```

Instead of hand-written DTOs, validators, serializers and lifetime annotations, Kardio leans on Blood
refinement types (`where`), `@derive`, borrowed `view` slices and structured effects.

> [!NOTE]
> `@kardio.post` and `@derive(kardio.Table)` are the **planned** surface. Blood 0.0.23 does not yet
> accept package-defined attributes or derives, so the compilable seed in [`src/`](src) uses plain
> Blood services, layers and functions. `kardio gen` / `kardio check` will lower the target surface
> to those constructs. Details and gaps are tracked in
> [`docs/IMPLEMENTATION-NOTES.md`](docs/IMPLEMENTATION-NOTES.md).

## Performance and memory

- **Zero-copy request parsing.** Headers, path parameters and body slices reach handlers as
  `view str` and `view [u8]` without extra allocations or GC pauses.
- **Compile-time routes and templates.** The route tree is built at build time; HTML templates and SQL
  queries are checked statically through `@derive` on top of Blood's PostgreSQL (`pkg/pg`) and
  SQLite (`pkg/bsqlite` / `pkg/sql`) drivers.
- **Structured concurrency.** Parallel database and external calls run in a request scope and are
  cancelled automatically when the client disconnects.
- **Fast check loop, slower link.** Blood's incremental type and ownership check takes a fraction of
  a second while a full binary rebuild is slower. `kardio dev` separates `blood check` on every save
  from hot rebuilds only when the check is green.
- **Optional WASM target.** Pure handlers without system `needs` compile to a compact `.wasm`
  module for edge runtimes and browser workers.

## Built for coding agents

- **Machine-readable CLI.** Every command (`kardio check`, `kardio routes`, `kardio db status`,
  `kardio test`, `kardio gen`) supports `--json` with a stable schema: error code, file, line,
  violated `needs`/`fails` contract, and a ready-to-apply patch hint. Schemas live in
  [`schemas/`](schemas).
- **Deterministic tests without mocks or containers.** Any HTTP route is tested in memory with
  `provide { kardio.Db.Memory, kardio.Queue.Inline, std.sys.Clock.Fixed, std.sys.MemFs }`, so a
  scenario runs in milliseconds without Docker or flaky networks.
- **Selective runs and counterexample shrinking.** `kardio test --changed` runs only affected Blood
  tests; for business rules (pagination, billing, permissions) `kardio gen scaffold` creates a
  property test that shrinks a failing input to a minimal case.
- **One-command app introspection.** `kardio map --json` returns the full graph: route → input type
  → `needs` → `fails` → database tables → background jobs. Agents do not grep the whole project.
- **Safe generators with `--dry-run`.** `kardio gen resource Invoice --fields "title:str,total:u64"
  --dry-run --json` prints the exact diff of generated files, migrations and tests before writing.

## CLI surface

| Command | Purpose |
|---|---|
| `kardio new <app>` | Create a project, `SKILLS.md`, initial migration and smoke test. |
| `kardio check [--json]` | Incremental check of types, routes, SQL, schema and `needs`/`fails`. |
| `kardio test [--changed] [--json]` | Run only affected tests plus invariant model checking. |
| `kardio gen <action\|model\|job\|channel\|resource> ...` | Generate code from the single project template; supports `--dry-run --json`. |
| `kardio db <migrate\|rollback\|status>` | Apply/rollback migrations and compare schema with `@derive(kardio.Table)`. |
| `kardio map [--json]` | Export the route/effect/model/job graph for a person or an agent. |
| `kardio routes [--json]` | List compiled routes, channels and middleware. |
| `kardio dev` | Check on every save; rebuild and restart only when the check is green. |
| `kardio build --release` | Build a single release binary. |
| `kardio sync [--json]` | Refresh `SKILLS.md` from the current project structure. |

Full flags, exit codes and stable JSON shapes are defined in [`docs/CLI.md`](docs/CLI.md) and
[`schemas/`](schemas).

## What is in this repository today

```sh
git clone https://github.com/dzmitrys-dev/kardio.git
cd kardio

blood check
blood test
blood lint
```

The seed library exports:

- [`src/types.blood`](src/types.blood) — `Email` refinement, `ValidationError`, `DbError`,
  `QueueError`, `Created<T>`, `NewUser`, `User`, `Task`;
- [`src/validation.blood`](src/validation.blood) — `parse_email` for untrusted input;
- [`src/effects.blood`](src/effects.blood) — `kardio.Db` / `kardio.Db.Memory` and `kardio.Queue` /
  `kardio.Queue.Inline` services and layers;
- [`src/actions.blood`](src/actions.blood) — `create_user`, the seed version of the handler above;
- sibling `*_tests.blood` files — in-memory deterministic integration tests.

## Repository layout

```text
.
├── package.blood              Blood package manifest (library `kardio`)
├── src/                       v0 seed library and tests
├── docs/
│   ├── SPEC.md                full architecture and target surface
│   ├── CLI.md                 commands, flags, exit codes, JSON contract
│   ├── IMPLEMENTATION-NOTES.md  what Blood 0.0.23 supports today and current gaps
│   └── assets/                logo and mark SVGs for light and dark backgrounds
├── schemas/                   JSON Schemas for machine-readable CLI output
├── templates/                 SKILLS.md and kardio.toml templates for generated apps
├── ROADMAP.md                 planned milestones
└── README.md
```

## Design influences

| Source | What Kardio takes | How it is adapted to Blood and agents |
|---|---|---|
| Rails | Structure conventions and resource generators | Fixed layout, `--dry-run --json`, automatic `SKILLS.md` updates |
| Laravel | Expressive DX, queues, validation, jobs | Validation rules live in `where` types; queues are declared through `needs` |
| Phoenix | Realtime channels and fault isolation | Structured concurrency and channel state checked with model checking |
| Loco | One binary, built-in migrations and CLI | Zero-copy `view` without GC and tests through `provide` instead of external infrastructure |

## Roadmap

See [`ROADMAP.md`](ROADMAP.md). Phase 0 (the seed) is in place; Phase 1 is the `kardio` CLI and
stable JSON output.

## License

[MIT](LICENSE)
