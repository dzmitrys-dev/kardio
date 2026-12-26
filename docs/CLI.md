# Kardio CLI contract

Status: **in progress**. This file is the contract; the implementation follows it.

- **Implemented:** `new`, `gen` (action, model, job, channel, resource), `check`, `map`, `routes`,
  `sync`.
- **Planned:** `test`, `db`, `dev`, `build` and everything under
  [Later-phase commands and flags](#later-phase-commands-and-flags-phase-2). Of these, `kardio test`
  belongs to Phase 1. A planned command does not run yet.

Binary name: `kardio`.

## Global rules

- `--json` is accepted by every command except `kardio dev` (dev is interactive; `kardio check --json`
  can be called separately). JSON goes to stdout; human logs go to stderr.
- `--json` output is a single JSON object on stdout, no banner, no ANSI escapes, stable key names.
- Commands that write files accept `--dry-run` where noted; with `--json` the dry run prints diffs.
- Exit codes:
  - `0` — success;
  - `1` — command ran and reported findings (check errors, failing tests, drift);
  - `2` — usage/config error (unknown flag, missing manifest, bad path);
  - `3` — internal error (unexpected I/O or compiler failure).
- Ordering is deterministic: files by path, diagnostics by `(file, line, column, code)`.
- Versioned output objects include `"schema_version": "1"`.

## Commands

### `kardio new <app> [--mode fullstack|api] [--db sqlite|postgres] [--dry-run] [--json]`

Defaults to `--mode fullstack`. Creates in `<app>/`:

- `kardio.toml` with `mode = "fullstack" | "api"`;
- `SKILLS.md` tailored to the selected mode;
- app tree (`app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`);
- in fullstack mode: `app/views/`, `app/assets/`, an HTML smoke route, and SEO/forms capabilities;
- initial migration in `migrations/`;
- smoke test in `tests/`.

API mode omits `app/views/`, `app/assets/`, and SEO/form/session capabilities. Both modes share the
same route/action/model/job layout, effects, tests, and CLI. Refuses to overwrite a non-empty
directory. With `--dry-run --json` returns the planned files (shape:
[`../schemas/gen.schema.json`](../schemas/gen.schema.json) with `generator: "new"`).

### `kardio check [PATH] [--json]`

Incremental check:

- Blood type/ownership check (`blood check` under the hood);
- route table validity and hub/channel stream declarations;
- SQL fragments, data-access style, and schema against `migrations/` (planned);
- `needs` / `fails` contracts of handlers, jobs and models;
- TLS boundary warnings for production profiles;
- layout conventions (handlers in `app/actions/`, routes only in `app/routes.blood`, mode-specific
  layout);
- fullstack view, form/session, and SEO metadata checks when `mode = "fullstack"`;
- rejection of fullstack-only artifacts in `mode = "api"` apps.

Output shape: [`../schemas/check.schema.json`](../schemas/check.schema.json).

Example:

```json
{
  "schema_version": "1",
  "command": "check",
  "ok": false,
  "duration_ms": 184,
  "summary": { "files": 12, "errors": 1, "warnings": 0, "checked_contracts": 9 },
  "diagnostics": [
    {
      "code": "kardio::needs::undeclared",
      "severity": "error",
      "message": "handler touches kardio.Queue but does not declare it in needs",
      "file": "app/actions/create_user.blood",
      "line": 3,
      "column": 1,
      "symbol": "app.create_user",
      "contract": {
        "kind": "needs",
        "expected": ["kardio.Db", "kardio.Queue"],
        "found": ["kardio.Db"],
        "missing": ["kardio.Queue"],
        "unexpected": []
      },
      "hint": "add `kardio.Queue` to the `needs` row",
      "patch": {
        "format": "unified_diff",
        "diff": "--- a/app/actions/create_user.blood\n+++ b/app/actions/create_user.blood\n@@ -2,7 +2,7 @@\n fn create_user(body: kardio.Json<CreateUser>) -> kardio.Created<User>\n-    needs { kardio.Db }\n+    needs { kardio.Db, kardio.Queue }\n"
      }
    }
  ]
}
```

### `kardio sync [--check] [--json]`

Regenerates the machine-maintained sections of `SKILLS.md` from the project tree: mode, routes,
models, services, views/channels, migration status, command cheatsheet. `--check` fails with exit `1`
if the file would change. Output: `{ schema_version, command: "sync", ok, updated: bool, path }`.

### `kardio test [TARGET...] [--changed] [--json]`

- Runs only tests reachable from `TARGET` or, with `--changed`, from files changed in git since the
  last green run.
- Runs invariant model-checking specs (`pkg/verify`).
- On property-test failure prints the shrunk counterexample and a `replay` token.
- Zero matches exit `2`.

Output shape (planned, versioned):

```json
{
  "schema_version": "1",
  "command": "test",
  "ok": true,
  "selected": 3,
  "passed": 3,
  "failed": 0,
  "skipped": 0,
  "duration_ms": 42,
  "failures": []
}
```

Failure entries include `test`, `file`, `line`, `message`, `minimized` (optional value),
`replay` (optional token).

### `kardio gen <kind> <Name> [options] [--dry-run] [--json]`

Kinds:

- `action <Name>` — handler in `app/actions/`;
- `model <Name> --fields "title:str,total:u64"` — model in `app/models/` + migration + test; in
  `active_record` style also generates the model's typed query/save operations;
- `job <Name>` — job in `app/jobs/`;
- `channel <Name>` — channel declaration, stream/subscription metadata, and handler;
- `resource <Name> --fields "title:str,total:u64"` — model, migration, action(s), route entry,
  smoke test and a property test scaffold; in fullstack mode also a typed view and page metadata,
  while API mode stays JSON-only.

Always safe for agents with `--dry-run --json`. Output shape:
[`../schemas/gen.schema.json`](../schemas/gen.schema.json).

Writes atomically. Refuses to overwrite files the user edited since generation unless `--force`.

### `kardio db <migrate|rollback|status> [--json]`

- `migrate` — apply pending migrations in order.
- `rollback [--to VERSION]` — revert the latest (or down to) migration.
- `status` — list applied/pending migrations and compare the live schema with
  `@derive(kardio.Table)` model definitions and `migrations/`.

Migrations are shared by both `[db] style` values (`mapper` and `active_record`) and run through
Blood's `sql.migrate`/`sql.Migration`.

`status --json`:

```json
{
  "schema_version": "1",
  "command": "db.status",
  "ok": false,
  "driver": "sqlite",
  "applied": ["0001_init"],
  "pending": [],
  "drift": [
    { "table": "users", "model": "app.User", "missing_columns": ["name"], "extra_columns": [] }
  ]
}
```

### `kardio map [--json]`

Returns the app mode, routes, channels, models, jobs, migrations and the graph connecting them. Full
schema: [`../schemas/map.schema.json`](../schemas/map.schema.json). Human mode prints a readable tree.

### `kardio routes [--json]`

Lists routes, channels, and hub stream declarations as compiled: method/stream, path, handler,
input/output type, `needs`, `fails`, mode metadata, and middleware.

### `kardio dev [--port N] [--profile dev]`

Interactive development loop:

1. watch source files and run `blood check` on every save (fast feedback);
2. only when the check is green, rebuild and restart the server;
3. print the TLS boundary warning if the profile requests direct TLS in production.

### `kardio build --release [--target wasm32] [--out PATH]`

Builds the app into a single release binary (or a `.wasm` module for pure handlers). Embeds
migrations and fingerprinted fullstack assets (views, assets, and SEO metadata). Refuses production
builds that enable direct TLS while Blood's TLS is unaudited, unless an explicit override is passed.

## Later-phase commands and flags (Phase 2+)

None of these is implemented yet. They were added by the batteries-included research and belong to
roadmap phases 2–9.

### `kardio check [--deploy] [--json]`

Adds security/scope diagnostics: sharing/worker-reachable effects, auth/authz guards, CSRF/security
headers, rate limits on auth routes, worker scope checks, and docs/schema contract checks. `--deploy`
fails closed on insecure production defaults (placeholder secrets, insecure cookie/TLS/proxy
settings, missing CSP/rate limits, weak crypto config) with stable codes and patch hints.

### `kardio gen auth` / `kardio gen client ts`

`kardio gen auth` scaffolds app-owned Blood routes/handlers/views/migrations/tests for register/
login/logout/verify/reset/change-password, session management, default-deny guard, rate limits and
optional magic-link/password/sudo mode using `kardio.Auth`/`kardio.SessionStore`/`kardio.Crypto`
over Blood cryptography. `kardio gen client ts` generates a typed TypeScript client aligned with
declared routes/channels/streams and OpenAPI.

### `kardio db <seed|validate|diff|squash>`

- `seed [--reset]` — idempotent seeds + generated factories/fixtures (seedable RNG, deterministic).
- `validate` — migration checksum/integrity validation.
- `diff` — schema diff between migrations/models and live schema.
- `squash` — baseline/squash migrations with destructive-change warnings and rollback guidance.

### `kardio worker` / `kardio schedule` / `kardio jobs`

Production job runtime commands: durable DB-backed queue, failed-job table, retries/backoff/
timeouts/heartbeat, concurrency caps, pause/resume/cancel/requeue/purge, DB leader lock for cron,
unique/idempotency keys, job routing, continuations/checkpoints, and `kardio jobs` inspection/replay
with `--json`.

### `kardio doctor [--environment|--profile] [--json]`

Validates config/profile merge, DB/migrations, storage/mail/queue/hub connectivity, asset manifest,
and deploy preflight; exits non-zero on production blockers with stable JSON diagnostics.

### `kardio console` / `kardio run` / `kardio eval`

Execute against the app's real layers/profiles with deterministic test mode, read-only and JSON
modes; no ambient global state.

### `kardio query --read-only --json` / `kardio mcp`

`kardio query` exposes `schema`/`models`/`explain` with pagination for agents; `kardio mcp` is a
read-only MCP server over `map`/`check`/`routes`/`db status`/`query`/`explain`/traces. Generated
`AGENTS.md`/`CLAUDE.md` stubs and `llms.txt` stay aligned with `SKILLS.md`.

### `kardio build --release --allow-direct-tls`

Explicit production override for direct TLS when the production profile sets `tls = "direct-dev"`/direct
TLS; without it `kardio build --release` refuses (TLS-01/BUILD-03). Proxy-terminated TLS stays the
default. `--target wasm32` names the pure-handler WASM build consistently (artifact target
`wasm32-unknown-unknown`).

### `kardio openapi` / `kardio ci`

`kardio openapi` emits compile-time OpenAPI 3.1 plus problem+json schemas and versioned snapshots.
`kardio ci` runs the local pipeline (`check`, `test --changed`, lint, drift, security audit,
seed-smoke). Deploy artifacts (non-root multi-stage Dockerfile, systemd/Caddy/nginx examples,
separate migrate command without auto-migrate on boot, asset manifest/SRI, reproducible builds) are
generated by `kardio new`/`kardio gen` and documented with the zero-downtime/rollback recipe.

### `kardio sync` browser client scope (Phase 7 extension)

Existing `kardio sync` continues to refresh `SKILLS.md`; when an app declares channels/streams it
also refreshes the generated minimal browser ES-module client at `app/assets/kardio-client.js`
(marked generated section) with reconnect/heartbeat/typed payloads.

### Admin panel (Phase 8)

Fullstack apps configure `[admin]` in `kardio.toml` (`enabled`, `path`, `alpine = "csp"`, `audit`)
and resources/widgets/actions in `app/admin/`. `kardio new`/`kardio gen` scaffold admin wiring;
`kardio map --json` and `kardio sync` include admin resources/widgets/actions; `kardio check` reports
missing auth/authz guards, unsafe masking/raw SQL, or admin artifacts in API-mode apps;
`kardio build --release` embeds admin assets. Admin uses the CSP-safe Alpine build (`@alpinejs/csp`,
no `unsafe-eval`) and the same transactions/audit as the app.

## Error output for agents

On `--json` failures before a command result exists (usage, missing config), stdout still contains:

```json
{
  "schema_version": "1",
  "command": "gen",
  "ok": false,
  "error": {
    "code": "kardio::usage::missing_fields",
    "message": "resource generator requires --fields",
    "hint": "pass --fields \"title:str,total:u64\""
  }
}
```

Every error code is stable and namespaced (`kardio::<area>::<slug>`).
