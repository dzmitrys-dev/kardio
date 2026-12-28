# Changelog

What changed for people who use Kardio. There is no release yet, and anything can change before 1.0.
[STABILITY.md](STABILITY.md) says what you can rely on, and from when.

## Unreleased

### Works

- A new app serves requests: `blood build -o ./shop-server`, then `./shop-server`. It answers over HTTP, SSE
  and WebSocket, and finishes open requests when it gets SIGTERM. On every push CI builds a new app, sends it
  HTTP requests and stops it.
- `kardio new` creates a fullstack or API app with a JSON create example (`POST /users`,
  `kardio.Json` → `kardio.Created`) and `Http.Memory` smoke tests.
- `kardio gen` writes actions, models, jobs, channels and resources, and previews them with `--dry-run`. `gen model`/`resource` also write dialect migrations with `.down.sql` files and generated `app/generated/db.blood` typed operations that delegate to `kardio.Db`, plus `Db.Memory` round-trip tests. Phase 3 verification (re-verified in plan 03-22 against gap plans 03-16..03-21): `verified`, 9/9 success criteria, each closed on live `Db`-layer or built-binary evidence.
- Phase 3 database work is done end-to-end: multi-error validation, dialect migration generator, `Page<T>`/`PageParams`, `Db.Memory`/SQLite/Postgres layers with live `sql`/`bsqlite`/`pg` wiring (live lanes when a path/URL is configured, deterministic bridge otherwise), `kardio db` dispatched in the built binary through the live `sql.migrate` lane, unique-email enforcement on all backends, `lock_update` clearing the row lock on all paths, and a live two-connection PostgreSQL lock proof. `blood check` and `blood lint --json` (0 findings) pass; conformance 45/45 and the serial live PostgreSQL lane 9/9 pass. The full `blood test` suite is 774/774 after a follow-up fix (`da40035`) for a `PaginationKeyError` handling defect in the generated server startup introduced by the gap plans (disclosed in `03-VERIFICATION.md`). Deferred: typed `Page` view component (Phase 5), full admin panel rendering (Phase 10, metadata only in Phase 3), seeds (Phase 7).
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

- Kardio now needs Blood 0.0.25.
- `kardio.ValidationError` has a `code` field, such as `kardio::validation::required`. It has a default value, so
  code without it still compiles.
- A route is one line, `get "/orders/:id" => get_order`, and the signature stays in the handler. `kardio check`
  reports the old form and offers a patch.
- `kardio new` scaffolds now include `app/actions/create_user.blood` + `app/models/user.blood`, a
  `POST /users` route, deterministic memory layers in `tests/prelude.blood`, and generated
  `app/generated/server.blood` + `http_helpers.blood`.

### Fixed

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

- The generated server cannot use services that you write yourself, such as `app.Orders`. They work in tests. The
  fix is planned for Phase 2.2.
- `kardio dev`, `kardio build`, working database commands (`kardio db` in the built binary, real
  `sql`/`bsqlite`/`pg` for SQLite/PostgreSQL, generated `Db.*` persistence, all-backend conformance),
  login/access rules, full production `kardio.Hub` adapters and the admin panel are still planned.
  The HTTP server is pre-alpha, was not tested behind a real proxy, and `std.crypto` is unaudited.
- The start page of a new fullstack app is sent as `text/plain`, so a browser shows its HTML source. The
  fix is planned for Phase 2.1.
