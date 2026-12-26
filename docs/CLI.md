# Kardio CLI contract

Status: **planned** (the CLI binary is not implemented yet; this is the design contract for Phase 1).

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

### `kardio new <app> [--db sqlite|postgres] [--dry-run] [--json]`

Creates in `<app>/`:

- `kardio.toml`;
- `SKILLS.md`;
- app tree (`app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`);
- initial migration in `migrations/`;
- smoke test in `tests/`.

Refuses to overwrite a non-empty directory. With `--dry-run --json` returns the planned files
(shape: [`../schemas/gen.schema.json`](../schemas/gen.schema.json) with `generator: "new"`).

### `kardio check [PATH] [--json]`

Incremental check:

- Blood type/ownership check (`blood check` under the hood);
- route table validity;
- SQL fragments and schema against `migrations/`;
- `needs` / `fails` contracts of handlers, jobs and models;
- TLS boundary warnings for production profiles;
- layout conventions (handlers in `app/actions/`, etc.).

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

Regenerates the machine-maintained sections of `SKILLS.md` from the project tree: routes, models,
services, migration status, command cheatsheet. `--check` fails with exit `1` if the file would
change. Output: `{ schema_version, command: "sync", ok, updated: bool, path }`.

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
- `model <Name> --fields "title:str,total:u64"` — model in `app/models/` + migration + test;
- `job <Name>` — job in `app/jobs/`;
- `channel <Name>` — channel declaration and handler;
- `resource <Name> --fields "title:str,total:u64"` — model, migration, action(s), route entry,
  smoke test and a property test scaffold.

Always safe for agents with `--dry-run --json`. Output shape:
[`../schemas/gen.schema.json`](../schemas/gen.schema.json).

Writes atomically. Refuses to overwrite files the user edited since generation unless `--force`.

### `kardio db <migrate|rollback|status> [--json]`

- `migrate` — apply pending migrations in order.
- `rollback [--to VERSION]` — revert the latest (or down to) migration.
- `status` — list applied/pending migrations and compare the live schema with
  `@derive(kardio.Table)` model definitions and `migrations/`.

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

Returns routes, channels, models, jobs, migrations and the graph connecting them. Full schema:
[`../schemas/map.schema.json`](../schemas/map.schema.json). Human mode prints a readable tree.

### `kardio routes [--json]`

Lists routes and channels as compiled: method, path, handler, input/output type, `needs`, `fails`, and
middleware.

### `kardio dev [--port N] [--profile dev]`

Interactive development loop:

1. watch source files and run `blood check` on every save (fast feedback);
2. only when the check is green, rebuild and restart the server;
3. print the TLS boundary warning if the profile requests direct TLS in production.

### `kardio build --release [--target wasm32] [--out PATH]`

Builds the app into a single release binary (or a `.wasm` module for pure handlers). Embeds
migrations and static assets. Refuses production builds that enable direct TLS while Blood's TLS is
unaudited, unless an explicit override is passed.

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
