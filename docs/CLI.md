# Kardio CLI contract

Status: **implemented** for the Phase 1, Phase 2 and Phase 3.1 commands below. This file is the
contract; the implementation follows it.

- **Implemented (Phase 1 and Phase 2):** `new`, `gen` (action, model, job, channel, resource),
  `check` (including `--deploy`), `map`, `routes`, `sync`, `test` (including `--changed`), `db`
  (`migrate`, `status`, `validate`, `diff`, `squash`, `rollback`, `seed`), `upgrade`,
  `console`, `run` and `eval` (the last three and `db seed` are experimental, see below).
- **Implemented (Phase 3.3):** `db seed` fills the tables of the app's own models, and
  `console`/`run`/`eval` call its models and services. Both are generated from the models.
- **Implemented (Phase 3.1 and Phase 3.3):** `dev` subcommands (`plan`, `status`, `logs`, `stop`,
  `reset`, `prune`) with guards and `--json` for `plan`/`status`/`logs`. Bare `dev` is
  experimental: it starts the database and the app, runs `blood check` on every save, and
  rebuilds and restarts the app when the check is green, with a `--tui` screen over the same
  event stream.
- **Implemented (Phase 3.2):** `[db] pool_size`, `acquire_wait_ms` and `direct_url` (see
  [`kardio db`](#kardio-db-migraterollbackstatusvalidatediffsquashseed--db-sqlitepostgres--json)),
  production-start refusal with exit `2` before binding, and `[server.limits] spool_root` with
  PID-named spool files. `kardio.Crypto` delegates Argon2id, HMAC and AES-GCM to Blood's
  `crypto.Crypto` (AWS-LC in the generated `main`, `crypto.Unaudited` in tests); Blood's
  cryptography bindings are unaudited.
- **Planned:** `build` and the remaining entries under
  [Later-phase commands and flags](#later-phase-commands-and-flags-phase-2) except the Phase 2
  `check --deploy` preflight. A planned command does not run yet.

Binary name: `kardio`.

## Global rules

- `--json` is accepted by every command except bare `kardio dev` (the loop is interactive;
  `kardio check --json` can be called separately). `dev plan`, `dev status` and `dev logs`
  accept `--json`. JSON goes to stdout. Log events go to stdout (text in `dev`, one JSON object
  per line in `prod`, filtered by `[log] level` / `KARDIO_LOG_LEVEL`); start messages and errors
  go to stderr. See [`upgrade/log-stdout.md`](upgrade/log-stdout.md).
- `--json` output is a single JSON object on stdout, no banner, no ANSI escapes, stable key names.
- `--plain` and `--no-input` are accepted by every command; `--json` beats both.
- Output-mode precedence: `--json`; then plain text when `--plain`, stdout is not a TTY, or `TERM=dumb`;
  then an interactive terminal (stdin and stdout are TTYs, no `--no-input`, `CI` unset or empty);
  otherwise styled output when colour is enabled, else plain. Pipes, CI and `--json` never get escape
  bytes or questions, even with `FORCE_COLOR=1`.
- Colour follows the terminal: non-empty `NO_COLOR` disables it (an empty `NO_COLOR=""` does not);
  `FORCE_COLOR` adds colour on a terminal only; an empty `CI=""` counts as unset; `TERM=dumb` forces
  plain output. Styled output with escapes removed equals plain output for the same result.
- Human output is printed in blocks using the real terminal width: terminal winsize first, then a
  positive `COLUMNS` value, then 80 columns; there is no upper or lower clamp. Messages and hints
  wrap without truncation; patches and source lines print whole outside the block. Untrusted file
  names, messages and hints have terminal control bytes removed. `kardio check` prints a source
  excerpt (`--> file:line:column`, numbered source line, caret row).
- Commands that write files accept `--dry-run` where noted; with `--json` the dry run prints diffs.
- Exit codes:
  - `0` — success;
  - `1` — command ran and reported findings (check errors, failing tests, drift);
  - `2` — usage/config error (unknown flag, missing manifest, bad path), including
    `kardio::new::input_required` (a missing value with no terminal to ask) and
    `kardio::new::cancelled` (a cancelled dialog);
  - `3` — internal error (unexpected I/O or compiler failure).
- Ordering is deterministic: files by path, diagnostics by `(file, line, column, code)`.
- Versioned output objects include `"schema_version": "1"`.

## Commands

### `kardio new <app> [--mode fullstack|api] [--db sqlite|postgres] [--dry-run] [--json]`

Defaults to `--mode fullstack`. Creates in `<app>/`:

- `kardio.toml` with `mode = "fullstack" | "api"`;
- `package.blood` (package name/entry; target declarations stay `unloaded`, see
  `docs/IMPLEMENTATION-NOTES.md`; the `kardio` dependency comes from GitHub at
  one exact commit until the first release, so run `blood pkg fetch` once in the new app; without it
  `check` and `test` fail with `kardio::env::packages_missing`, exit `2`);
- `package.lock` (matching locked Kardio and Blood 0.0.30 dependencies);
- `.gitignore` (`.blood/`, `var/`, build artifacts, `.kardio/test-state.json`);
- `SKILLS.md` tailored to the selected mode;
- app tree (`app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`), including a JSON
  create example (`POST /users` -> `app/actions/create_user.blood`,
  `kardio.Json<app.User>` -> `kardio.Created<app.User>`, empty name -> 422), `app/startup.blood`,
  generated `app/generated/` runtime entry/routes/Http.Memory helpers, and empty
  `app/middleware/`, `app/channels/`, `tests/channels/` markers;
- in fullstack mode: `app/views/`, `app/assets/`, an HTML smoke route (`GET /` ->
  `app/actions/index.blood` -> `app/views/index.blood`), and SEO/forms capabilities;
- the first migration in `migrations/`, made from the two models of the app for the chosen database, with its `.down.sql`;
- `blood-lint.json`, which turns off `unwired_export`: Kardio writes every operation of a model, also those that
  no handler calls yet;
- deterministic `tests/prelude.blood` (Phase 2 `kardio.*.Memory` layers + `Http.Memory`) and
  `tests/smoke_tests.blood` exercising health, fullstack view (fullstack only) and JSON
  create 201 / validation 422 through `kardio.Http.Memory`.

API mode omits `app/views/`, `app/assets/`, the HTML smoke route, and SEO/form/session
capabilities (the generated fullstack-only capability flags render `false`). Both modes share the
same route/action/model/job layout, effects, tests, and CLI. Refuses to overwrite a non-empty
directory. With `--dry-run --json` returns the planned files (shape:
[`../schemas/gen.schema.json`](../schemas/gen.schema.json) with `generator: "new"`).

On a terminal, bare `kardio new` opens an inline dialog asking only for missing values in fixed
name -> mode -> database order; flags already given are not asked again, and defaults are `fullstack`
and `sqlite` pre-selected. Empty, invalid or non-empty-target names are rejected inline and re-asked.
Esc or Ctrl-C cancels: exit `2` (`kardio::new::cancelled`), no files written, one plain cancelled
line. Completion prints the equal command with all three values spelled out — `kardio new <name>
--mode <mode> --db <db>`, including defaults — and creates the app. `--json`, `--dry-run`, pipes,
CI, `TERM=dumb` and `--no-input` never open the dialog: bare `new --json` keeps the missing-argument
error envelope, and other non-interactive missing-name runs exit `2` with
`kardio::new::input_required` naming `<name>`, `--mode` and `--db`.

### `kardio check [PATH] [--deploy] [--json]`

Incremental, scope-aware check:

- Blood type/ownership check (`blood check` under the hood);
- route table validity (`app/routes.blood` is the only route table; DX-01 single-declaration entries,
  `group`/`middleware` order, route patterns, duplicates after group prefixing, resolved handler
  contracts, route/group `limits` overrides (`kardio::route::invalid_limits`), built-in
  `/health/live`/`/health/ready` reservation (`kardio::route::health_reserved`) and stream/channel
  declarations);
- middleware modules (`app/middleware/<name>.blood`) must resolve for every `middleware "<name>"`
  block with `pub fn run(req: kardio.Request, next: kardio.Request -> kardio.HttpOutcome) -> kardio.HttpOutcome` and explicit
  `needs`/`fails` rows; missing or invalid modules and middleware blocks outside `app/routes.blood`
  emit `kardio::middleware::missing` / `kardio::middleware::invalid_contract`;
- channel modules (`app/channels/<name>.blood`) with `State`, `ClientEvent`/`ServerEvent` and
  lifecycle functions; `[channels] mode = "realtime"` requires a bound
  `tests/channels/<name>_model_tests.blood` companion (`kardio::channel::*` diagnostics);
- typed Hub topics: literal keys passed to `kardio.topic_from_key` or `kardio.Hub` subscribe/broadcast
  must match a declared channel/stream route-derived topic (`kardio::hub::unknown_topic`);
  generated topic constructors and route-derived keys pass;
- worker-reachable `needs`: handlers, streams, middleware and channel lifecycle functions may need
  shareable services only — `kardio.Db`, `kardio.DbModel`, `kardio.DbPaged`, `kardio.DbStore`, `kardio.Queue`, `kardio.Hub`, `kardio.Crypto`,
  `kardio.SessionStore`, `kardio.Telemetry`, `kardio.Health`, `std.sys.Clock`, `std.sys.Fs`,
  `std.sys.Net`, `std.sys.Random`, `std.tasks.Tasks`, `shareable service` app declarations, or plain
  app services whose layers use only `std.sync.Mutex`/`Shared`/`Atomic`/`Channel`/`Semaphore` state;
  `std.sys.Env`, `std.sys.Process`, `sql.Db`, non-shareable or unknown services emit
  `kardio::needs::not_shareable`;
- startup bundle (`app/startup.blood`): in generated mode, `pub bundle Services` must name at least
  one app-owned shareable layer (starting with the scaffolded `Placeholder`); framework layers,
  extra declarations and non-shareable layers emit `kardio::startup::invalid_bundle` /
  `kardio::startup::not_shareable`, and a handler, middleware or channel needing a service with no bundle layer emits
  `kardio::startup::missing_layer` at its file:line with a hint to `app/startup.blood`.
  A missing generated server or wrong entry emits `kardio::startup::invalid_entry`; custom mode
  validates the `kardio.Startup` `Layers` contract (`kardio::startup::invalid_contract`);
- SQL fragments, data-access style, and schema against `migrations/` (planned for Phases 3/5);
- `needs` / `fails` contracts of handlers, jobs and models;
- layout conventions (handlers in `app/actions/`, middleware in `app/middleware/`, channels in
  `app/channels/`, routes only in `app/routes.blood`, generated files under `app/generated/`,
  mode-specific layout);
- fullstack view, form/session, and SEO metadata checks when `mode = "fullstack"`;
- rejection of fullstack-only artifacts in `mode = "api"` apps;
- `[security] secret_refs` reference syntax (`"env:VAR"`/`"file:/path"` only; literal or invalid
  references are errors);
- TLS boundary warnings for production profiles and DX-01 legacy route declarations.

Scope behavior:

- **Normal `kardio check`** reports findings for every scope it can see (types, routes, contracts,
  layout, mode artifacts, view/SEO scaffolds, secret_refs syntax, TLS warnings). Warnings exit `0`;
  any `severity: "error"` diagnostic exits `1`. Legacy inline route/channel/stream declarations
  (`@kardio.<verb>("...") fn ...`, `@kardio.channel(...) fn ...`, `@kardio.stream(...) fn ...`) are
  a stable error `kardio::route::legacy_signature` (exit `1`) with a verified unified-diff patch
  rewriting the entry to the DX-01 arrow form.
- `kardio::defaults::pending` — `severity: "note"` entries (exit `0`) listing behavior
  defaults that would change if `[app] defaults` were raised to the latest set; notes do not
  affect `ok` or the error/warning counts. Security defaults (`security.cookie_secure`,
  `cookie_same_site`, `csp`, `csrf`, `csrf_allow_same_site`, `crypto`, `secret_refs`) always
  follow the framework and are never pending. On the current set there are zero pending notes.
- `kardio::config::unknown_key` — `severity: "warning"` (exit `0`) for an unknown or renamed
  `kardio.toml` key or section. The diagnostic names the unknown key/section, the nearest known
  name (`did you mean ...?`), file `kardio.toml`, line/column, and an optional verified
  rename patch. Valid template configs produce zero unknown-key warnings. Keys covered by the
  deprecation registry are left to `kardio::deprecation::*` diagnostics. Empty/comment-only
  sections and files produce no warnings.
- `kardio::config::unused_setting` — `severity: "warning"` (exit `0`), and an error under `--deploy`, for a known setting
  that this version does not use, such as `[mail]` or `[profiles.prod.queue] driver = "db"`. The message gives the reason.
  A value that says what happens anyway, such as `[queue] driver = "inline"`, is not reported.
- Deprecation surfaces (`kardio::deprecation::<slug>`) — `severity: "warning"` (exit `0`) for
  deprecated config keys, public symbols and route forms; `severity: "error"` (exit `1`) with a
  verified patch once `removed_in` is reached. Every warning names the old form, the new form
  (`replacement`), the deprecated version (`deprecated_since`) and date (`deprecated_on`),
  the earliest removal version (`removed_in`) and date (`remove_not_before`), and a patch or
  `guide` reference. Registry entries carry `deprecated_since`/`deprecated_on`/
  `removed_in`/`remove_not_before` plus an optional `guide`. Route-form scanning reads
  `app/routes.blood` and does not duplicate `kardio::route::legacy_signature`.
- **`kardio check --deploy`** forces the effective production profile (base tables plus
  `[profiles.prod]` nested overrides for `server`, `server.limits`, `security`, `channels` and
  `app.base_url`) regardless of `[app] profile`, and fails closed with `severity: "error"`
  (exit `1`) on insecure production/security/limits defaults. Each deploy diagnostic carries a
  stable code, a `.tls` or `.route` contract diff, a `kardio.toml` (or `app/routes.blood`) line,
  a hint and, when the edit is deterministic, a verified unified-diff patch that
  `diff.apply_unified` reproduces exactly and that clears the finding on recheck. Secret values
  are never printed in messages, hints or patches. Stable code areas:
  - `kardio::security::secret_missing` — empty/unresolved production `[security] secret_refs`
    (the template prod profile references `env:KARDIO_SECRET_KEY`, which must be set to a
    non-placeholder value; pristine/unconfigured prod fails closed),
  - `kardio::security::secret_placeholder` — resolved secret is empty, shorter than 32 bytes or
    a placeholder (`change-me`, `changeme`, `example`, `test`),
  - `kardio::config::invalid_secret_ref` — literal or malformed ref, shared with normal check,
  - `kardio::security::crypto_memory_in_prod` — `[security] crypto = "memory"` test layer
    rejected for prod; patch sets `crypto = "live"`,
  - `kardio::security::cookie_insecure`, `kardio::security::csp_disabled`,
    `kardio::security::csrf_weak` — insecure cookie/CSP/CSRF settings,
  - `kardio::security::cors_wildcard`, `kardio::security::host_origin_missing` — wildcard,
    empty or invalid `allowed_hosts`/`allowed_origins`, and an `[app] base_url` that is missing, invalid or names this
    machine (`localhost`, `*.localhost`, `127.0.0.0/8`, `::1`, `0.0.0.0`). `base_url` has no patch: only you know the URL,
  - `kardio::config::deploy_profile` — the server would not start in `prod`: neither `KARDIO_PROFILE` nor `[app] profile`
    says so,
  - `kardio::config::unused_setting` — a setting that this version does not use,
  - `kardio::security::trusted_proxy_invalid` — malformed CIDR or overly broad
    `0.0.0.0/0`/`::/0`,
  - `kardio::tls::direct_in_prod`, `kardio::tls::nonloopback_bind` — warnings in normal `check`,
    escalated to errors with the same patch hints under `--deploy`,
  - `kardio::limits::weakened` — zero/disabled/oversized `[server.limits]` caps or timeouts
    (zero-meaning contract), and weakened `routes.blood` route/group `limits` overrides
    (`max_body` above the effective server cap, zero timeouts/caps, Spool without a positive
    bound) with a `.route` contract and removal patch when exact bytes are reproducible,
  - `kardio::route::invalid_limits` — unknown/invalid route/group limits keys (also reported
    by normal check, with a verified removal patch when mechanical).

  A new app passes `check --deploy` (exit `0`) after three steps: `KARDIO_PROFILE=prod`, the public `base_url` under
  `[profiles.prod]`, and a `KARDIO_SECRET_KEY` of 32 or more bytes that is not a placeholder. Set the variables for the
  check as they are on the server, because the check cannot see the server. Scope boundary: `--deploy` is a static
  config/security/limits preflight with no network, ports or database access; connectivity,
  migration, storage and runtime health validation belongs to the later `kardio doctor`
  command (Phase 7).
- **Scope-aware results**: diagnostics carry the scope they apply to (layout, routes, contracts,
  mode, security, TLS, deploy) and commands analyse only the files reachable from the requested
  `PATH` or project root, keeping output deterministic and sorted by `(file, line, column, code)`.

The data-access-style check above is planned (Phase 4). The current `check` covers types, SQL in handlers, models against
the migration files (`kardio::db::schema_drift`, with a patch that adds a new migration), route/layout validity,
`needs`/`fails` contracts, mode artifacts, view/SEO scaffolds, route/middleware/channel/
security/limits checks and TLS warnings. Diagnostics are
normalized per `docs/IMPLEMENTATION-NOTES.md` (known cases get stable codes with
contract/hint/patch; other Blood errors keep file/line/column/message under `kardio::blood::error`
with no patch). `ok` is true iff there are zero `severity: "error"` diagnostics; warnings alone
(including TLS warnings) exit `0`.

Output shape: [`../schemas/check.schema.json`](../schemas/check.schema.json). Each schema version
has its own URL (`https://raw.githubusercontent.com/dzmitrys-dev/kardio/schemas/v1/<name>.schema.json`);
within one `schema_version`, new optional fields may be added and existing fields are never removed
or retyped, so consumers must ignore fields they do not know. Breaking changes bump `schema_version`
and create a new versioned URL. Saved old-release outputs stay valid against their same-version
schema; see `scripts/check-schemas.mjs`. Run `node scripts/check-schemas.mjs` (and `--self-test`) to
validate every `schemas/fixtures/<version>/*.json` against its schema; the checker tolerates unknown
fields and fails on missing or retyped required fields.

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
models, services, views/channels, migration status, command cheatsheet. The `routes` block marks
built-in health routes with `(builtin)` and lists channels/streams with their route kind and
generated topic constructor; bytes outside `<!-- BEGIN/END GENERATED: ... -->` markers are
preserved and blocks sort deterministically. `--check` fails with exit `1` if the file would
change. `kardio sync --json` output:
`{ schema_version, command: "sync", ok, updated: bool, path }`.
On `--check` drift the result also carries optional `message` (`"SKILLS.md is out of date"`) and
`hint` (`"Run kardio sync to regenerate the managed sections."`); both are omitted (`omit_empty`)
when there is no drift. `sync` builds its data from Kardio's static analysis and treats
`blood map --json` as optional supplementary compiler data.

### `kardio test [TARGET...] [--changed] [--json]`

- Runs only tests reachable from `TARGET` or, with `--changed`, from files changed in git since the
  last green run. Targets are forwarded to `blood test` in order (files/directories, Blood
  semantics); no extra name filter is added in Phase 1.
- Runs invariant model-checking specs (`pkg/verify`).
- On property-test failure prints the shrunk counterexample and a `replay` token.
- Zero matches exit `2` with the error envelope (below). Compiler refusals are failures, not
  zero matches: a `[check]`/`[load]`/rejected refusal becomes a failure entry and exit `1`, even
  when no test was picked. The zero-match exit `2` applies only when `picked == 0` and every
  refusal is unknown/no-match.
- `--changed`: a missing, corrupt, or unresolvable baseline (no `.kardio/test-state.json`, no
  recorded green commit, or not inside a git repository) runs the full suite ignoring explicit
  targets. Zero-change `--changed` returns `ok: true` with `selected: 0` without invoking
  `blood test`. The baseline is written atomically only after a fully green, full-coverage run
  (see "Local state files" below). Conservative widening runs the full suite for config, manifest,
  migration, model, generated, job, channel (`app/channels/`), middleware (`app/middleware/`),
  `app/startup.blood`, shared-type, deleted, or unmappable changes; channel model specs under
  `tests/channels/` are discovered like other `tests/**` files.

`kardio test --json` output shape (versioned; there is no `schemas/test.schema.json` — this
documented shape is the contract and is pinned by a strict mirror test in
`cli/src/cli/testcmd_tests.blood`):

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

Failure entries include `test`, `file`, `line`, `message`, `minimized` (optional, omitted when
empty), `replay` (optional token, omitted when empty). Failures are sorted by
`(test, file, line)`; seeded-tape and `verify.property` failures without a path in the compiler
detail are mapped back to the user test declaration's file/line via the test-location index, with
a `.blood:<line>` fallback. Human mode prints one diagnostic block per failure and ends with
`Summary: N selected, N passed, N failed, N skipped (N ms).`

After the first passing human `kardio test`, the CLI prints one star request to stderr (the link
text from [`star.md`](star.md)). It appears only on a terminal with stdout and stderr TTYs, never
in CI, pipes, `--json` or a passing dry-run, and is consumed once per user by a marker at
`$XDG_STATE_HOME/kardio/star-hint` (default `~/.local/state/kardio/star-hint`). The marker is
written first; if it cannot be saved nothing is printed. A non-empty `KARDIO_NO_HINTS` disables
the line (an empty value does not).

Zero-match error envelope (exit `2`, still a single JSON object on stdout):

```json
{
  "schema_version": "1",
  "command": "test",
  "ok": false,
  "error": {
    "code": "kardio::test::no_matches",
    "message": "no tests matched the requested targets",
    "hint": "Pass a test file or directory, or run kardio test without targets."
  }
}
```

### `kardio gen <kind> <Name> [options] [--dry-run] [--json]`

Kinds:

- `action <Name>` — handler in `app/actions/`;
- `model <Name> --fields "title:str,total:u64"` — model in `app/models/`, migration with its `.down.sql`, typed
  operations in `app/generated/db.blood` and a test. Types: `str`, `u64`, `i64`, `f64`, `bool`, `Email`, `Uuid`, `Decimal`,
  `Timestamp`, `JsonValue`, and `Option<T>` and `Vec<T>` of them. The `active_record` style is planned (Phase 4);
- `job <Name>` — job in `app/jobs/`;
- `channel <Name>` — `channel "/<name>" => <name>` route marker plus manifest-tracked
  `app/channels/<name>.blood` module (`State`/`ClientEvent`/`ServerEvent`, explicit lifecycle
  `connect`/`handle_event`/`disconnect`) and companion `tests/channels/<name>_model_tests.blood`
  `pkg/verify` model spec; no handler signature in `routes.blood` and no `app/actions/` placeholder;
- `resource <Name> --fields "title:str,total:u64"` — model, migration, action(s), route entry,
  smoke test and a property test scaffold; in fullstack mode also a typed view and page metadata,
  while API mode stays JSON-only.

Always safe for agents with `--dry-run --json`. Output shape:
[`../schemas/gen.schema.json`](../schemas/gen.schema.json).

Writes atomically. Refuses to overwrite files the user edited since generation unless `--force`.

### `kardio db <migrate|rollback|status|validate|diff|squash|seed> [--db sqlite|postgres] [--json]`

Works on the database of `[db]` in `kardio.toml`, or of `[profiles.<name>.db]` for the profile in `KARDIO_PROFILE` or
`[app] profile`: the same one as the server. The variable `KARDIO_PG_URL` replaces the PostgreSQL `url`. `--db` only
confirms the driver: another one than in `kardio.toml` exits `2`.

`[db]` also has `pool_size` (default `10` for both drivers) and `acquire_wait_ms` (default `5000`), with
`KARDIO_DB_POOL_SIZE` and `KARDIO_DB_ACQUIRE_WAIT_MS` winning over the file. A `0` for either is rejected in the
`prod` profile. When no connection is free within `acquire_wait_ms`, the request fails with a typed `DbError`
(`pool_timeout`) and the HTTP boundary answers `503` with `Retry-After: 1`; the pool never blocks indefinitely.

`direct_url` (env `KARDIO_DB_DIRECT_URL`) is used by `kardio db` only, for all seven actions
(`migrate`, `rollback`, `status`, `validate`, `diff`, `squash`, `seed`). Runtime layers keep using `url`. When
`direct_url` is set but unavailable, `kardio db` exits `1` with an error naming `direct_url` and does not fall back
to `url`. Two concurrent `migrate` runs hold a PostgreSQL advisory lock or a SQLite file lock for the whole run and
re-check the applied-migration state after acquiring it, so each migration applies once.

- `migrate` — apply the pending migrations in order, each in its own transaction. A failed one changes nothing, the
  ones before it stay applied, and the message names it. It also creates the table `kardio_outbox`, and for SQLite the
  database file.
- `rollback [--to VERSION]` — undo the newest migration, or every one above `VERSION`, with its `.down.sql`.
- `status` — list applied and pending migrations and the drift between models, migration files and the
  database. A model that has neither a migration nor a table misses all of its columns. Human output
  prints `drift: none` when clean, or a `drift:` block naming each table, its model and its missing/extra
  columns. Drift exits `1`.
- `validate` — compare each applied migration with its file. A changed or missing file, or a pending file that is
  older than an applied one, exits `1`. `migrate` refuses to run in these cases too. An edit of a `.down.sql` file is not noticed.
- `diff` — list added, removed and changed columns. A difference exits `1`.
- `squash [--force]` — replace all migrations by one `0001_baseline.sql` made from the models. The file names the
  migrations that it replaces, so a database that has them does not run it again. Data that the models no longer
  hold needs `--force`.
- `seed [--seed N] [--reset] [--json]` — experimental: rows for development, see [`kardio db seed`](#kardio-db-seed).

Which migrations are applied is recorded only in the database, in the table `schema_migrations`.

`status --json`:

```json
{
  "schema_version": "1",
  "command": "db.status",
  "ok": false,
  "driver": "sqlite",
  "applied": ["0001"],
  "pending": [],
  "drift": [
    { "table": "users", "model": "app.User", "missing_columns": ["name"], "extra_columns": [] }
  ]
}
```

`status --json` follows [`../schemas/db-status.schema.json`](../schemas/db-status.schema.json).

`validate --json` prints `schema_version`, `command` (`"db.validate"`), `ok` and `errors`; schema:
[`../schemas/db-validate.schema.json`](../schemas/db-validate.schema.json). `diff --json` prints
`schema_version`, `command` (`"db.diff"`), `added`, `removed`, `changed`, `destructive` and
`destructive_changes`; schema:
[`../schemas/db-diff.schema.json`](../schemas/db-diff.schema.json). A test compares each of these
outputs with its schema file.

### `kardio upgrade [--apply] [--verify] [--allow-dirty] [--from VERSION] [--to VERSION] [--json] [--plain] [--no-input]`

Plans or applies one Kardio version step against `.kardio/generated.json` (REL-02):

- Without `--apply`/`--verify`: prints the plan (steps with id/kind/silent/fix/files/guide/patch)
  and writes nothing. Exit `1` when work remains, `0` when already up to date.
- `--apply`: applies exactly one step on a clean tree (or with `--allow-dirty`). Refuses a dirty
  tree with exit `2` (`kardio::upgrade::dirty_tree`) unless `--allow-dirty`; refuses a missing
  version stamp unless `--from VERSION` is given (`kardio::upgrade::missing_version`); refuses
  multi-step targets with exit `2` (`kardio::upgrade::multi_step`). Exit `0` when applied with
  no conflicts/manual entries, `1` when conflicts or manual entries remain.
- `--verify`: runs `blood check --json`, `blood lint --json` and `blood test --json` and lists
  manual entries still found. Exit `0` only when all three pass and no manual entry remains, else
  `1`. Never modifies the app. `--apply` and `--verify` cannot be used together
  (`kardio::upgrade::conflicting_flags`, exit `2`).
- `--from VERSION` / `--to VERSION`: supply the source version or select the target version.
- `--json` emits one object following
  [`../schemas/upgrade.schema.json`](../schemas/upgrade.schema.json) (`schema_version: "1"`,
  `command: "upgrade"`, `ok`, `from`, `to`, `next`, `steps`, optional `verify` with
  `check`/`lint`/`test` statuses and `manual_entries`). `--plain` and `--no-input` behave like
  every other command.
- Exit codes: `0` done/up to date, `1` work remains (plan, conflicts, manual entries, or a
  failing `--verify`), `2` usage/config (unknown flag or positional argument, dirty tree,
  missing version stamp, multi-step target, conflicting flags), `3` internal error.
- One-step rule: before 1.0 the next target is the next minor boundary; after 1.0 the next major.
  User edits are merged (never overwritten); conflicts remain as git conflict markers.

### `kardio map [--json]`

Returns the app mode, routes, channels, models, jobs, migrations and the graph connecting them. Full
schema: [`../schemas/map.schema.json`](../schemas/map.schema.json). Human mode prints a readable tree.
The primary data is Kardio's own static analysis; `blood map --json` (outline/deps) is treated as
optional supplementary compiler data and may be absent when `blood` fails.

`map --json` is **schema-strict** against `schemas/map.schema.json` (version `"1"`). Models carry their keys,
indexes, enum values, defaults and relations when they have them, and a fullstack app also gets `admin_resources`,
the data for the planned admin panel. The output does not add `builtin`, `route_kind`, route `limits` or channel lifecycle fields. Routes and
streams are sorted by `(path, method, handler)`; channels by `(path, handler)`; graph nodes by `id`
and edges by `(from, to, kind)`; summary counts include the two built-in health routes
(`GET /health/live` and `GET /health/ready`, listed as ordinary schema route objects with
`file: "kardio"`), and `map` channels still omit `middleware`.

Route/group `limits` override blocks (D-19) live in `app/routes.blood` next to route entries,
never on route entries themselves:

- `limits { key = value; ... }` applies to the enclosing root, `group` or `middleware` scope
  (outer→inner, inner wins per key);
- `limits <method> "<path>" { ... }`, `limits channel "<path>" { ... }` and
  `limits stream "<path>" { ... }` target exactly one declaration and apply last in file order;
- keys are `max_body`, `max_chunked_wire`, `body_buffer_bytes`, `body_spool_bytes`,
  `body_plan` (`"buffer"` | `"spool"` | `"pipe"` | `"worker"`), `read_progress_ms` and `write_ms`
  with non-negative integer values within their bounds; numeric `0` is passed through as explicitly
  disabled; `body_plan = "spool"` requires a positive `body_spool_bytes` bound;
- invalid keys/values, ambiguous or unmatched targeted blocks and missing Spool bounds emit
  `kardio::route::invalid_limits` with a contract diff and a verified line-removal patch when
  mechanical; valid overrides resolve into effective per-route metadata exposed by `routes --json`.

`[server.limits] spool_root` (default `var/spool`, env `KARDIO_SERVER_LIMITS_SPOOL_ROOT`) is where spooled
request bodies are written. Spool files are named `kardio-<pid>-<shard>-<conn>-<request>.part`, so two
processes in one spool root never write the same file. At startup the process removes files whose PID is no
longer alive (a file left after SIGKILL is gone after the next start); files of a live process are never touched.

### `kardio routes [--json]`

Lists routes, channels, and hub stream declarations as compiled: method/stream, path, handler,
input/output type, `needs`, `fails`, mode metadata, declaration-order middleware, resolved route
kind, effective `limits` overrides and channel/stream topic metadata. Under DX-01 every contract is
read once from the resolved handler module (`app/actions/<handler>.blood` or
`app/channels/<handler>.blood`), never from a duplicated signature in `app/routes.blood`. Like
`map` and `sync`, it is built from static analysis with `blood map --json` as optional
supplementary data.

Ordering is deterministic: routes (including built-in health routes and any user duplicates) sort
by `(path, method, handler)`; channels/streams by `(path, handler)`. The formatted built-in health
routes are always present as `GET /health/live` (`health_live`) and `GET /health/ready`
(`health_ready`) with `builtin: true`, `route_kind: "reply"`, `file: "kardio"`, empty
needs/fails/middleware and empty limits. A user declaration of either path is rejected by
`kardio check` (`kardio::route::health_reserved`); analysis keeps both entries instead of silently
merging them.

`routes --json` shape (no JSON-schema file; documented here as the contract):

```json
{
  "schema_version": "1",
  "command": "routes",
  "ok": true,
  "app": { "name": "myapp", "profile": "dev", "mode": "fullstack" },
  "routes": [
    {
      "method": "GET",
      "path": "/health",
      "handler": "health",
      "file": "app/routes.blood",
      "builtin": false,
      "route_kind": "reply",
      "input_type": null,
      "output_type": "app.Health",
      "needs": [],
      "fails": [],
      "middleware": [],
      "limits": {
        "max_body": null,
        "max_chunked_wire": null,
        "body_buffer_bytes": null,
        "body_spool_bytes": null,
        "body_plan": null,
        "read_progress_ms": null,
        "write_ms": null
      },
      "mode": "fullstack"
    },
    {
      "method": "GET",
      "path": "/health/live",
      "handler": "health_live",
      "file": "kardio",
      "builtin": true,
      "route_kind": "reply",
      "input_type": null,
      "output_type": null,
      "needs": [],
      "fails": [],
      "middleware": [],
      "limits": {
        "max_body": null,
        "max_chunked_wire": null,
        "body_buffer_bytes": null,
        "body_spool_bytes": null,
        "body_plan": null,
        "read_progress_ms": null,
        "write_ms": null
      },
      "mode": "fullstack"
    }
  ],
  "channels": [
    {
      "path": "/chat",
      "handler": "chat",
      "file": "app/channels/chat.blood",
      "route_kind": "upgrade",
      "event_type": "app.channels.chat.ServerEvent",
      "state_type": "app.channels.chat.State",
      "client_event_type": "app.channels.chat.ClientEvent",
      "server_event_type": "app.channels.chat.ServerEvent",
      "topic": "chat_topic",
      "needs": ["kardio.Hub"],
      "fails": ["kardio.HubError"],
      "middleware": [],
      "limits": {
        "max_body": null,
        "max_chunked_wire": null,
        "body_buffer_bytes": null,
        "body_spool_bytes": null,
        "body_plan": null,
        "read_progress_ms": null,
        "write_ms": null
      },
      "mode": "fullstack"
    }
  ],
  "streams": [
    {
      "path": "/chat/messages",
      "handler": "chat_events",
      "file": "app/routes.blood",
      "route_kind": "sse",
      "event_type": "kardio.Sse<app.ChatEvent>",
      "topic": "chat_messages_topic",
      "needs": ["kardio.Hub"],
      "fails": ["kardio.HubError"],
      "middleware": [],
      "limits": {
        "max_body": null,
        "max_chunked_wire": null,
        "body_buffer_bytes": null,
        "body_spool_bytes": null,
        "body_plan": null,
        "read_progress_ms": null,
        "write_ms": null
      },
      "mode": "fullstack"
    }
  ]
}
```

Every route, channel, and stream item carries the selected app `mode`. `route_kind` is `"reply"`,
`"sse"` or `"upgrade"`; channels expose their resolved lifecycle types (`state_type`,
`client_event_type`, `server_event_type`), declaration-order `middleware`, `needs`/`fails` and
generated topic constructor; streams expose `needs`/`fails`, `middleware`, route kind and topic.
`limits` is the effective merged override object from analysis (a field is `null` when no override
applies; numeric `0` is explicit). `builtin: true` / route kind / channel lifecycle / numeric limits
metadata are CLI-shape fields only: `map --json` stays strict against `schemas/map.schema.json`,
and `map --json` channels remain schema-strict without `middleware`.

### `kardio dev [--port N] [--profile dev] [--tui] [--allow-remote-engine]`

Starts the app and its database, and keeps them current while you edit. Experimental.

1. For a PostgreSQL app without a database address it starts a `postgres:17` container with Docker or Podman, waits
   until PostgreSQL answers and applies the migrations. Podman needs a compose program, such as `docker-compose`. An address in `kardio.toml`, `DATABASE_URL` or
   `KARDIO_DB_URL` is yours: Kardio then starts no container and applies no migration. SQLite needs no container.
2. It checks and builds the app to `.kardio/dev/app`, starts it and prints its address.
3. On every save it runs `blood check`. After a green check it applies new migrations (container only), builds
   and replaces the app, with one line `server: restarting`. After a red check, a failed build or a failed
   migration it prints the error and the old app keeps answering.
4. An error at the start, such as code that does not compile, a broken `kardio.toml`, a busy port or a database
   that does not start, is one message. The run goes on and tries again at the next save.

Ctrl-C, SIGTERM, a closed terminal window and a closed output pipe end the run. The app gets SIGTERM first. The
container is removed and its volume stays, so the next start has the same data.

**Ports.** The first start takes the first free port from 4000 for the app and from 15432 for PostgreSQL, and
writes them to `.kardio/dev/state`. A later start takes the same ports, or the next free ones when another
program or another `kardio dev` holds them. Two worktrees can start at the same moment. `--port N` is for one run
and is never replaced: a busy port is then an error.

**Output.** Without `--tui` each event is one line. `--tui` shows the state of the check, the server and the
database, the last errors and the log of the app, on a terminal; `q` ends it. Without a terminal `--tui` exits 2.
The output of the app also goes to `.kardio/dev/app.log`, and `kardio dev logs` prints its last lines. The password of the
database is never printed.

**The database from other commands.** `kardio db`, `kardio db seed` and `kardio console` use the container of
the running `kardio dev` when the app has no address of its own. When it does not run, they say so and exit 2.

| Subcommand | What it does |
|---|---|
| `kardio dev plan` | What a start would do. `--json` |
| `kardio dev status` | The project, ports and state of the services. `--json` |
| `kardio dev logs` | The last lines of the app. `--json` |
| `kardio dev stop` | Removes the container. The volume stays |
| `kardio dev reset` | Deletes the database of this app only. It refuses while `kardio dev` runs, and exits 1 when the engine does not remove the volume |
| `kardio dev prune` | Deletes the databases of worktrees whose folder is gone. A database without a note of its folder stays |

`reset` and `prune` name each volume that they delete. `kardio dev` notes the folder of each app with a container in
`$XDG_STATE_HOME/kardio/dev/` (default `~/.local/state/kardio/dev/`), and `prune` reads these notes.

`--json` prints one object that follows `schemas/dev.schema.json`, without secret values; the other forms refuse
`--json` with exit 2. `[dev.db] image` in `kardio.toml` pins another image.

**Refusals, all exit 2.** A production profile (`--profile` takes `dev` and `test`). A remote engine in
`DOCKER_HOST` or `CONTAINER_HOST`, unless `--allow-remote-engine` is given. A PostgreSQL app without Docker or
Podman: the message names the ways out, which are to install one of them, to set `DATABASE_URL`, or to use a SQLite app.
Kardio never puts another database in place of PostgreSQL. With direct TLS in a `dev` or `test` profile, and with
Docker below 28.0.0, it warns and goes on. Why: [`research/local-development.md`](research/local-development.md).

### `kardio build --release [--target wasm32] [--allow-direct-tls] [--out PATH]`

Builds the app into a single release binary (or a `.wasm` module for pure handlers when
`--target wasm32` is passed; the artifact target remains `wasm32-unknown-unknown`). Embeds migrations
and fingerprinted fullstack assets (views, assets, and SEO metadata). Refuses production builds that
enable direct TLS while Blood's TLS is unaudited, unless the explicit `--allow-direct-tls` override
is passed.

### Production start refusal (Phase 3.2)

The generated server refuses a production start (effective profile `prod`) with exit `2` and no
server started when the `base_url` is loopback or no `[db]` driver (`url` or `path`) is configured,
with the offending setting named in the message. This is a refusal, not a warning. `dev`/`test`
starts proceed; the `dev` profile condition is enforced by `kardio check --deploy`, which still
exits `1` on error diagnostics.

## Later-phase commands and flags (Phase 2+)

None of these is implemented in Phase 1. They were added by the batteries-included research and
belong to roadmap Phases 2–12 (12-phase order: Phase 6 login and access rules, Phase 7 jobs, OTel
and build, Phase 9 Hub and browser client, Phase 10 admin, Phase 12 hardening, API and benchmarks).

### `kardio check --deploy` (implemented in Phase 2)

The Phase 2 deploy preflight is implemented above (also documented under `kardio check`):
effective production profile
evaluation, fail-closed production secrets, crypto-layer selection (`crypto = "memory"` rejected
for prod), cookie/CSP/CSRF, Host/Origin/CORS allowlists, trusted proxies, TLS escalation and
limits checks. Planned extensions in later phases add sharing/worker-reachable policy beyond the
Phase 2 `needs` checks, auth/authz guards, rate limits on auth routes, worker scope checks and
docs/schema contract checks; `kardio doctor` adds runtime connectivity and migration validation.

### `kardio gen auth` / `kardio gen client ts`

`kardio gen auth` turns on register/login/logout/verify/reset/change-password and session management
served by the library, and writes only the app-owned user model, policy, migration, test and `[auth]`
config. `--eject <screen>` moves one screen into the app. It offers magic-link, password and sudo
modes and uses `kardio.Auth`/`kardio.SessionStore`/`kardio.Crypto`
over Blood cryptography. `kardio gen client ts` generates a typed TypeScript client aligned with
declared routes/channels/streams and OpenAPI.

### `kardio db seed`

Implemented in Phase 3.3 (experimental): `kardio db seed [--seed N] [--reset] [--json]` puts rows for
development into the tables of the app. It never runs by itself.

- **Nothing to write.** Each model gets three made-up rows that fit its types, its enums and its foreign keys.
  Parents come first. To choose the rows, write `pub fn seed_<model>(seed: u64) -> Vec<app.Model>` in
  `app/seeds.blood`; a name with the table, such as `seed_orders`, works too. A factory with more parameters
  gets the rows of the parent models, in the order of the foreign keys.
- **The same rows each time.** `--seed N` picks other rows; the default is `42`. The command runs in one
  transaction, and the table `_kardio_seeds` lists what it made, so a second run inserts nothing. A seeded row
  that somebody deleted is made again.
- **`--reset`** deletes the seeded rows, children first, and makes new ones. Rows that you wrote stay. When such a
  row points at a seeded row, the reset stops with `kardio::db::seed_invalid`, exit 1, and changes nothing.
- **Limit.** A model whose key is not one `id: u64`, and a model that points at such a model, gets no seeds.
  A comment in `app/generated/seed.blood` names it.
- **In a test.** `app.generated.seed.seed_all(42, false)?` puts the same rows into the database of the test, such as
  `kardio.Db.Memory`.

### `kardio worker` / `kardio schedule` / `kardio jobs`

Production job runtime commands: durable DB-backed queue, failed-job table, retries/backoff/
timeouts/heartbeat, concurrency caps, pause/resume/cancel/requeue/purge, DB leader lock for cron,
unique/idempotency keys, job routing, continuations/checkpoints, and `kardio jobs` inspection/replay
with `--json`.

### `kardio doctor [--environment|--profile] [--json]`

Validates config/profile merge, DB/migrations, storage/mail/queue/hub connectivity, asset manifest,
and deploy preflight; exits non-zero on production blockers with stable JSON diagnostics.

### `kardio console` / `kardio run` / `kardio eval`

Experimental: calls on the models and services of the app, with the database of the profile.

```text
kardio eval 'deal.list(limit=2)'
kardio eval 'deal.create(customer_id=1, title="New roof", stage=won, amount=12.5)'
kardio eval 'app.Pricing.quote(net=200, percent=20)'
```

- `console` is a session: `help` lists every call of this app, `q` or Ctrl-D ends it, an error does not. `eval TEXT`
  makes one call. `run TEXT` makes one call for each line and stops at the first error; `#` starts a comment.
- **Models:** `count()`, `list(limit=20)`, `find(...)`, `create(...)`, `update(...)` with only the fields to change,
  and `delete(...)`. Write the model as `deal_tag` or as its table `deal_tags`.
- **Services:** the operations of each service that `app/startup.blood` provides, under its full name. An operation
  with a type that has no text form is left out; a comment in `app/generated/console.blood` names it.
- **Values** have the type of the field. Put text with a comma or a bracket in double quotes. Leave out an optional
  field to make it empty.
- `--read-only`: the database layer refuses every write, whatever the call is named. `--profile dev|test|prod`
  chooses the profile. `--json` prints one object `{profile, driver, read_only, json, command, value}`.

Exit 1 with one of these codes: `kardio::console::unknown_model` and `unknown_method` (the message lists the names
that exist), `bad_args`, `read_only`, `eval_failed`. The entry is `app/generated/console.blood`. `kardio gen`,
`kardio check` and `kardio sync` keep it and the seeds in step with the models.

### `kardio query --read-only --json` / `kardio mcp`

`kardio query` exposes `schema`/`models`/`explain` with pagination for agents; `kardio mcp` is a
read-only MCP server over `map`/`check`/`routes`/`db status`/`query`/`explain`/traces. Generated
`AGENTS.md`/`CLAUDE.md` stubs and `llms.txt` stay aligned with `SKILLS.md`.

### `kardio build --release --allow-direct-tls`

Explicit production override for direct TLS when the production profile sets `tls = "direct-dev"`/direct
TLS; without it `kardio build --release` refuses (TLS-01/BUILD-03). Proxy-terminated TLS stays the
default. `--target wasm32` names the pure-handler WASM build consistently (artifact target
`wasm32-unknown-unknown`). `--allow-direct-tls` and `--target wasm32` are the canonical flag
spellings in `kardio build --release` and the `check --deploy` patch hints.

### `kardio openapi` / `kardio ci`

`kardio openapi` emits compile-time OpenAPI 3.1 plus problem+json schemas and versioned snapshots.
`kardio ci` runs the local pipeline (`check`, `test --changed`, lint, drift, security audit,
seed-smoke). Deploy artifacts (non-root multi-stage Dockerfile, systemd/Caddy/nginx examples,
separate migrate command without auto-migrate on boot, asset manifest/SRI, reproducible builds) are
generated by `kardio new`/`kardio gen` and documented with the zero-downtime/rollback recipe.

### `kardio sync` browser client scope (Phase 9 extension)

Existing `kardio sync` continues to refresh `SKILLS.md`; when an app declares channels/streams it
also refreshes the generated minimal browser ES-module client at `app/assets/kardio-client.js`
(marked generated section) with reconnect/heartbeat/typed payloads.

### Admin panel (Phase 10)

Fullstack apps configure `[admin]` in `kardio.toml` (`enabled`, `path`, `audit`)
and resources/widgets/actions in `app/admin/`. `kardio new`/`kardio gen` scaffold admin wiring;
`kardio map --json` and `kardio sync` include admin resources/widgets/actions; `kardio check` reports
missing auth/authz guards, unsafe masking/raw SQL, or admin artifacts in API-mode apps;
`kardio build --release` embeds admin assets. Admin uses the same views,
components, transactions and audit as the app, and no Alpine.js.

## Health and 500 responses

The generated server provides `kardio.Health.Database` in its database branch, so
`/health/ready` runs a bounded `Db.probe` (`SELECT 1`) and answers 503 while the database is
away or the probe times out; `/health/live` stays 200 while serving. Details need the
`[server] health_details_token` (`X-Health-Token` header); without it both routes answer
status-only. A handler 500 always emits a structured, sanitized telemetry event
(`kardio::http::handler_error` with the error type and handler `file:line`). The HTTP response
follows the effective `ProblemProfile`: `dev` exposes sanitized `error_type` and `location`
alongside the message; `test` and `prod` expose only `code: "internal_error"` and the request id.

## Local state files

`.kardio/generated.json` — the generated-files manifest (committed with the app). Only
regenerable files are tracked (results of `gen action|model|job|channel|resource`, generated
migrations/tests and the `new` smoke test); `kardio.toml`, `package.blood`, and `SKILLS.md` are
excluded. Absent manifest reads as an empty version-1 manifest; malformed JSON fails with
`kardio::config::invalid`.

```json
{
  "schema_version": "1",
  "kardio_version": "0.1.0",
  "files": [
    { "path": "app/actions/health.blood", "sha256": "<64-hex sha256 of the generated content>" }
  ]
}
```

`kardio_version` records the Kardio CLI version that generated the app (REL-01). A missing
or empty stamp is preserved as `""` and never guessed from `package.lock`; `kardio upgrade
--apply` stops on an empty stamp unless `--from <version>` is given.`

Before writing, `gen` compares the stored hash: match = update allowed, user-edited = skip/refuse
without `--force`; `--dry-run` writes nothing.

`.kardio/test-state.json` — the local `test --changed` green baseline (gitignored via the
generated `.gitignore`). `green_commit` is the last fully green run's commit; `dirty` records
SHA-256 per dirty/untracked file at that run (`"deleted"` when missing); `fingerprint` is the
SHA-256 of the sorted `path\tsha256\n` lines. Written atomically only after a fully green,
full-coverage `--changed` run inside a git repository.

```json
{
  "schema_version": "1",
  "green_commit": "<40-hex git commit>",
  "dirty": [{ "path": "app/actions/health.blood", "sha256": "<64-hex>" }],
  "fingerprint": "<64-hex>"
}
```

`$XDG_STATE_HOME/kardio/star-hint` (default `~/.local/state/kardio/star-hint`) — the per-user
marker that records the one-time star line after the first passing human `kardio test`. It is
never written inside a project or generated app.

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
