# Changelog

What changed for people who use Kardio. Anything can change before 1.0.
[STABILITY.md](STABILITY.md) says what you can rely on, and from when.

## Unreleased

### Breaking

- **Breaking:** Kardio needs Blood 0.0.30. In `package.blood`, `crypto.awslc` needs `caps: [.Random]`.
  [kardio-blood-0-0-30](docs/upgrade/blood-0.0.30.md#kardio-blood-0-0-30)
- **Breaking:** `kardio.RealtimeRuntime.adopt_buffered` has no `fd` parameter any more.
  [kardio-realtime-adopt](docs/upgrade/blood-0.0.30.md#kardio-realtime-adopt)
- **Breaking:** the generated server now refuses to start with exit `2` (no server started) when the
  effective profile is `dev`, the `base_url` is loopback, or no `[db]` driver is configured. This is
  silent: a start that only warned now stops. [kardio-prod-refusal](docs/upgrade/production-foundations.md#kardio-prod-refusal)
- **Breaking:** spool files are now named `kardio-<pid>-<shard>-<conn>-<request>.part`, and
  `[server.limits] spool_root` is the setting. This is silent: scripts that list or clean the old
  pattern miss the new files. [kardio-spool-naming](docs/upgrade/production-foundations.md#kardio-spool-naming)
- **Breaking:** the SQLite idle cap of `8` is replaced by `[db] pool_size` (default `10` for both
  drivers). This is silent: an app that relied on the cap of `8` now keeps up to `10` connections.
  [kardio-pool-size-default](docs/upgrade/production-foundations.md#kardio-pool-size-default)
- **Breaking:** `kardio.Crypto` now delegates Argon2id, HMAC and AES-GCM to Blood's
  `crypto.Crypto` (AWS-LC in the generated `main`). Builds for musl, Windows on ARM or WASM stop
  with an AWS-LC-named error instead of falling back silently. Stored hashes and sealed values
  still verify. Blood's cryptography bindings are unaudited.
  [kardio-crypto-backend](docs/upgrade/production-foundations.md#kardio-crypto-backend)

### Fixed

- WebSocket channels: after one connection closed, the next one could open and then get no answer to its messages.
  The server kept the closed connection's socket number in its list, and the system gives that number to the next
  connection. Now one loop owns every WebSocket socket, and a number leaves the list before the socket closes.
- The server stops at once when open WebSocket connections are closed. It waited for the whole `drain_ms` before.
- An app that cannot start because of a secret says why. It printed only a code, such as `kardio::security::secret_missing`.
- `kardio.Db.Memory` returns the columns that a query asks for, in that order, as SQLite and PostgreSQL do. It
  returned the columns of the insert.

### Added

- Experimental: `kardio dev` starts the app and, for a PostgreSQL app without an address, a `postgres:17` container
  with the migrations applied. It checks on every save and restarts the app when the check is green; after a red
  check the old app keeps answering and the error is shown. `--tui` shows it on one screen. Ctrl-C keeps the data.
  Two copies of an app can run at the same time. [One command](docs/CLI.md#kardio-dev---port-n---profile-dev---tui---allow-remote-engine)
- Experimental: `kardio db seed [--seed N] [--reset] [--json]` fills the tables of your own models, parents first,
  with rows that fit their types and foreign keys. You write a factory in `app/seeds.blood` only to choose the rows.
  A test gets the same rows from `app.generated.seed.seed_all`.
- Experimental: `kardio console`, `kardio run` and `kardio eval` call the models and services of your app, such as
  `user.list(limit=2)`; `help` lists the calls. With `--read-only` the database layer refuses every write.
- `kardio new --db postgres` leaves `[db] url` unset, so that `kardio dev` starts the database. Set `DATABASE_URL`
  for a database of your own. Before, `kardio db` in a new app named an address that did not exist.
- `[log] level` filters log events on stdout (`debug` / `info` / `warn` / `error`); `KARDIO_LOG_LEVEL`
  overrides it. The move of log events to stdout is documented in
  [kardio-log-stdout](docs/upgrade/log-stdout.md#kardio-log-stdout) (the events themselves moved to stdout in 0.1.0).
- `[db] pool_size` and `acquire_wait_ms` tune the connection pool for both drivers
  (`KARDIO_DB_POOL_SIZE`, `KARDIO_DB_ACQUIRE_WAIT_MS`); pool exhaustion answers `503` with
  `Retry-After`. `direct_url` (`KARDIO_DB_DIRECT_URL`) is used by `kardio db` only for all seven
  actions, and two concurrent `migrate` runs apply each migration once.
- `[server.limits] spool_root` (default `var/spool`) is a setting; spool files carry the process PID
  and files left after SIGKILL are removed at the next start.
- `kardio.Crypto` runs on Blood's `crypto.Crypto` (AWS-LC in production, `crypto.Unaudited` in
  tests); pre-change password hashes, sessions, cookies and sealed values still verify.

### Not yet

- `kardio build`, relations in queries, sending the records of the outbox, login and access rules,
  full production `kardio.Hub` adapters and the admin panel are still planned.

## 0.1.0 - 2026-12-31

### Breaking

- **Breaking:** middleware gets `next` as a closure: `next: kardio.Request -> kardio.HttpOutcome`, called as `next(req)`.
  `kardio.Next` is gone. Middleware and the handler behind it can now use services, such as the database.
  [kardio-middleware-next](docs/upgrade/middleware-and-deploy.md#kardio-middleware-next)
- **Breaking:** request events, spans and counters go to stdout; they went to stderr. This is silent: a collector that
  reads stderr gets nothing. [kardio-events-on-stdout](docs/upgrade/middleware-and-deploy.md#kardio-events-on-stdout)
- **Breaking:** `[profiles.<name>.db]` replaces `[db]` for the server and `kardio db`; it was ignored. This is silent: the
  server may open another database. [kardio-profile-db](docs/upgrade/middleware-and-deploy.md#kardio-profile-db)
- **Breaking:** `kardio check --deploy` refuses an app that would start in `dev`, a `base_url` that names this machine,
  and settings that this version does not use.
  [kardio-check-deploy-strict](docs/upgrade/middleware-and-deploy.md#kardio-check-deploy-strict)
- **Breaking:** `kardio.load_startup_config` needs `std.sys.Env`, and `kardio.parse_db_config_with` takes the profile.
  [kardio-config-functions](docs/upgrade/middleware-and-deploy.md#kardio-config-functions)
- **Breaking:** Kardio needs Blood 0.0.28. Every `Grant` in `package.blood` names its `source`, SQLite needs the right
  `.Random`, and an app declares `crypto`, `crypto.awslc`, `tls` and `tls.awslc`.
  [kardio-blood-0-0-28](docs/upgrade/blood-0.0.28.md#kardio-blood-0-0-28)
- **Breaking:** `kardio.Db.Postgres` needs `crypto.Crypto` and `tls.Tls`. The generated `main` provides AWS-LC, so a new
  app connects to PostgreSQL through it. Blood's bindings to AWS-LC are unaudited.
  [kardio-db-postgres-crypto](docs/upgrade/blood-0.0.28.md#kardio-db-postgres-crypto)
- **Breaking:** `app/startup.blood` in generated mode is now a user-owned `pub bundle Services`
  of shareable app service layers (starting with the zero-op `Placeholder`), not a
  `pub layer Layers: kardio.Startup` extension. The generated server and tests provide
  `app.startup.Services`; `main()` provides `kardio.Startup.Default`. The old `Layers` form
  fails `kardio check` in generated mode. Keep the `Layers` contract only with
  `[server] runtime = "custom"`.
  [kardio-startup-bundle](docs/upgrade/startup-bundle.md#kardio-startup-bundle)
- **Breaking:** `/health/ready` now probes the database (`SELECT 1`) through
  `kardio.Health.Database` and answers 503 while the database is away or the probe times out.
  Before it answered 200 while the database was down.
  [kardio-health-ready-database](docs/upgrade/startup-bundle.md#kardio-health-ready-database)
- **Breaking:** a handler 500 now logs a sanitized `kardio::http::handler_error` event, and
  `dev` responses expose `error_type` and `location`. `test` and `prod` still answer only
  `code: "internal_error"` and the request id.
  [kardio-500-dev-response](docs/upgrade/startup-bundle.md#kardio-500-dev-response)
- **Breaking:** an empty `NO_COLOR` no longer disables colour; only a non-empty value does. Use
  `NO_COLOR=1` or `--plain` to keep plain output.
  [kardio-cli-empty-no-color](docs/upgrade/cli-output-env.md#kardio-cli-empty-no-color)
- **Breaking:** human output uses the real terminal width, then `COLUMNS`, then 80; the old
  32..100 clamp is gone. Narrow terminals wrap and wide ones use their width. Scripts that parse
  human output should use `--json`. [kardio-cli-width-clamp-removed](docs/upgrade/cli-output-env.md#kardio-cli-width-clamp-removed)
- **Breaking:** `request_trace_key(meta)` now takes the executing shard id and
  `RequestTraceKey` gains `pub shard_id` — pass your reactor shard id.
  [kardio-cli-shard-trace-key](docs/upgrade/cli-output-env.md#kardio-cli-shard-trace-key)
- **Breaking:** profiles outside `dev`/`test`/`prod` now fail closed. `staging`
  and `production` no longer start with a temporary key. Rename the profile, or
  supply secret refs and use `prod`.
  [kardio-cli-fail-closed-profiles](docs/upgrade/cli-output-env.md#kardio-cli-fail-closed-profiles)
- **Breaking:** long placeholder secrets are now rejected at startup and by
  `kardio check --deploy`. This covers padded or repeated `change-me` values
  of 32+ bytes. Set a real secret. The value is never printed.
  [kardio-cli-placeholder-secret](docs/upgrade/cli-output-env.md#kardio-cli-placeholder-secret)
- **Breaking:** a fullstack app's start page at `/` is now served as
  `text/html` instead of `text/plain`. The scaffolded index action returns
  `kardio.Html`. Return `str` from the handler to keep plain text.
  [kardio-cli-start-page-html](docs/upgrade/cli-output-env.md#kardio-cli-start-page-html)
- **Breaking:** asset negotiation honours an explicit `q=0` over `*`.
  `br;q=0, *` no longer serves Brotli.
  [kardio-cli-encoding-wildcard](docs/upgrade/cli-output-env.md#kardio-cli-encoding-wildcard)
- **Breaking:** asset conditionals are judged once against the advertised
  etag. `If-Match` with it passes; `If-Range` with it yields 206.
  [kardio-cli-conditional-etag](docs/upgrade/cli-output-env.md#kardio-cli-conditional-etag)
- **Breaking:** a staged WebSocket upgrade is discarded when its connection
  closes. Upgrades work again after 256 broken handshakes.
  [kardio-cli-pending-upgrade-cleanup](docs/upgrade/cli-output-env.md#kardio-cli-pending-upgrade-cleanup)

### Works

- `KARDIO_PROFILE` chooses the profile at start, so one build runs in every deploy. The server prints the profile, the
  address and the settings that have no effect.
- `kardio check` warns about settings that nothing reads and names the reason. `kardio.toml` of a new app has none.
- `kardio check` names the missing layer of a middleware or a channel, as it did for handlers, and accepts a layer that is
  declared by its short name.
- Human output is printed in readable terminal blocks with styled text, wrapped messages, a source
  excerpt in `kardio check` and cleaned file names; pipes, CI and `--json` stay plain. Every command
  accepts `--plain` and `--no-input`.
- Your own services run on the server: name their layers once in `pub bundle Services` in
  `app/startup.blood` and the generated server and tests use them. `kardio check` names a missing
  layer at the handler file:line, and rejects non-shareable or framework layers in the bundle.
- `kardio upgrade` plans or applies one version step against `.kardio/generated.json`, keeping
  your edits; `--apply` takes exactly one step and `--verify` runs check, lint and test without
  writing. `.kardio/generated.json` records `kardio_version`, and `SKILLS.md` carries a version line.
- `[app] defaults` pins behaviour defaults (`0.1` today); `kardio check` notes pending newer
  defaults as `kardio::defaults::pending` and warns on unknown or renamed `kardio.toml` keys
  (`kardio::config::unknown_key`) and deprecated forms (`kardio::deprecation::*`).
- `/health/ready` probes the database through `kardio.Health.Database` and answers 503 while it
  is away; a handler 500 logs a sanitized `kardio::http::handler_error` event.
- The demo app is a real running app: CI runs the printed quickstart in an empty `HOME` and
  records a live `POST /orders` + `GET /orders/:id` exchange. JSON schemas use versioned URLs
  and open fields; `api/public.txt` and `api/cli.txt` baselines are checked, and a live
  PostgreSQL conformance lane runs on main pushes.
- On a terminal, bare `kardio new` asks for the missing app name, mode and database (defaults
  `fullstack`/`sqlite` pre-selected); Esc cancels with exit `2` and writes nothing. Completion prints
  the equal command with all three values and creates the app.
- After the first passing human `kardio test`, the CLI prints one star request on stderr per user;
  `KARDIO_NO_HINTS=1` turns it off. It never appears in CI, pipes or `--json`.
- A new app serves requests: `blood build -o ./shop-server`, then `./shop-server`. It answers over HTTP, SSE
  and WebSocket, and finishes open requests when it gets SIGTERM. On every push CI builds a new app, sends it
  HTTP requests and stops it.
- `kardio new` creates a fullstack or API app with a JSON create example (`POST /users`,
  `kardio.Json` → `kardio.Created`) and `Http.Memory` smoke tests.
- `kardio gen` writes actions, models, jobs, channels and resources, and previews them with `--dry-run`.
- An app keeps its data in SQLite or PostgreSQL. `kardio gen model` writes a model, a migration with its way
  back, typed insert, get, update, delete and query operations, and a test. All field types work on both databases
  and on `kardio.Db.Memory`: numbers, `Email`, `Uuid`, `Decimal`, `Timestamp`, `JsonValue`, enums, lists and optional fields.
- `kardio db` applies, undoes, lists, compares and squashes migrations. It records them only in the database.
- `kardio.Db.transaction`, a row lock with an update in one call, pages with signed cursors, and time limits for
  statements, locks and transactions.
- A handler that fails with `kardio.DbError` needs no mapping: a missing row answers 404, a refused value 409,
  a database that is away or busy 503, anything else 500.
- `kardio check` finds undeclared `needs` and `fails`, wrong routes and unsafe production TLS settings,
  and offers patches.
- `kardio check --deploy` runs the production security preflight (secrets, crypto layer,
  cookies/CSP/CSRF, allowlists, proxy CIDRs and limits).
- The Phase 2 runtime ships in the `kardio` library: routing lowering, `kardio.Http` /
  `kardio.Http.Memory`, middleware, session/CSRF primitives, security headers/CORS/Host/Origin,
  HTTP limits, `problem+json`, `kardio.Crypto`, health/telemetry, minimal `kardio.Hub`, SSE and
  WebSocket channel modules, upload/static primitives, and the generated `app/generated/server.blood`
  entry calling `kardio.Http.run`.
- `kardio map` and `kardio routes` print the app as text or JSON, including built-in health markers
  and handler-owned contracts.
- `kardio test` runs all tests (including channel model specs), or only the affected ones with `--changed`.
- `kardio sync` keeps `SKILLS.md` current. The guide in a new app tells agents how to fetch the packages and
  start the server.

### Changed

- `kardio db validate --json` and `kardio db diff --json` now carry `schema_version` and `command` like the other
  JSON commands. Their output and `db status --json` follow `schemas/db-validate.schema.json`,
  `schemas/db-diff.schema.json` and `schemas/db-status.schema.json`, checked by a test. Human `kardio db status`
  prints each drifting table and its missing/extra columns instead of a count.
- **Breaking:** a model field of type `Email` is now `kardio.Email` in the generated struct, not a type of the
  app. Write `kardio.Email("ann@example.com")` in your code and tests. The compiler names each place.
- **Breaking:** an app declares `sql`, because its generated model code names `sql.Val`. Add
  `Dep { name: "sql", source: .Blood, caps: [.Clock] }` and the new grants from the `package.blood` of a new app.
- `kardio check` proposes a new migration for a changed model. Before, it proposed to change the applied one.
- The unused key `[admin] alpine` is gone from the template.
- `kardio.ValidationError` has a `code` field, such as `kardio::validation::required`. It has a default value, so
  code without it still compiles.
- A route is one line, `get "/orders/:id" => get_order`, and the signature stays in the handler. `kardio check`
  reports the old form and offers a patch.
- `kardio new` scaffolds now include `app/actions/create_user.blood` + `app/models/user.blood`, a
  `POST /users` route, deterministic memory layers in `tests/prelude.blood`, and generated
  `app/generated/server.blood` + `http_helpers.blood`.

### Fixed

- `kardio check` accepts `kardio.DbModel`, `kardio.DbPaged` and `kardio.DbStore` in the `needs` of a handler. It refused the
  handler of the [database guide](https://dzmitrys-dev.github.io/kardio/docs/database/).
- Readiness evaluation no longer sleeps on the caller thread: a check slower
  than its timeout reports `timeout` by deadline comparison, with the status
  and detail shape unchanged (WR-08).
- An app made with `kardio gen channel` compiles.
- `schemas/map.schema.json` allows what `kardio map --json` prints for models with keys, indexes and relations.
- `kardio map` and `SKILLS.md` list a migration once, without its `.down.sql` file.
- Two models may each have a `unique` field of the same name.
- `kardio new` apps take Kardio from GitHub at one exact commit and ship `package.lock`, so the
  README quickstart works outside a workspace. Run `blood pkg fetch` once in a new app: `kardio check` and
  `kardio test` name this command when the packages are missing.
- The generated `app/generated/server.blood` entry builds with `blood build`, and `package.blood`
  names its real entry `app.generated.main` instead of `app.generated.server.main`.
- Session revocation is no longer dropped: rotate-then-revoke kills both the old and current
  session, a pending revoke still applies on 5xx/Abort responses, and a full cookie denylist
  evicts deterministically instead of silently ignoring the denial.
- SSE streams from different shards no longer activate or close each other's connections, and a
  replacement stream keeps its own subscriptions.
- WebSocket sends no longer lose bytes on partial writes or backpressure, and channel
  `disconnect(state)` now runs exactly once with the final state even when `handle_event` fails.
- `[server] health_details_token` now works in generated apps: a request with the configured
  `X-Health-Token` header sees check details, wrong/missing tokens stay status-only.
- Zero limits mean what the docs promised. Cap `0` is unbounded at every layer, never a literal
  `0` cap. Zero timeouts are rejected by name at config load. Explicit buffer plans enforce
  `body_buffer_bytes`, and spool always needs a positive cap.
- Worker-spooled request bodies get process-unique temp filenames, so concurrent requests on
  different shards cannot overwrite each other's spool files.
- `kardio check` now rejects cross-kind duplicate routes (a `get` and a `channel`/`stream` on
  the same path) before boot instead of failing at startup.
- Grouped root routes work: `group "/api" { get "/" => index }` declares `/api`, and a literal
  trailing slash (`/api/`) canonicalizes to the same route; `//` stays invalid.

### Not yet

- `kardio dev`, `kardio build`, `kardio db seed`, relations in queries, sending the records of the outbox, login and
  access rules, full production `kardio.Hub` adapters and the admin panel are still planned.
- The HTTP server is pre-alpha, was not tested behind a real proxy, and `std.crypto` is unaudited.
