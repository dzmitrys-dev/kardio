# Changelog

What changed for people who use Kardio. There is no release yet, and anything can change before 1.0.
[STABILITY.md](STABILITY.md) says what you can rely on, and from when.

## Unreleased

### Breaking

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

- A new app serves requests: `blood build -o ./shop-server`, then `./shop-server`. It answers over HTTP, SSE
  and WebSocket, and finishes open requests when it gets SIGTERM. On every push CI builds a new app, sends it
  HTTP requests and stops it.
- `kardio new` creates a fullstack or API app with a JSON create example (`POST /users`,
  `kardio.Json` → `kardio.Created`) and `Http.Memory` smoke tests.
- `kardio gen` writes actions, models, jobs, channels and resources, and previews them with `--dry-run`.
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
- `kardio sync` keeps `SKILLS.md` current.

### Changed

- Kardio now needs Blood 0.0.25.
- A route is one line, `get "/orders/:id" => get_order`, and the signature stays in the handler. `kardio check`
  reports the old form and offers a patch.
- `kardio new` scaffolds now include `app/actions/create_user.blood` + `app/models/user.blood`, a
  `POST /users` route, deterministic memory layers in `tests/prelude.blood`, and generated
  `app/generated/server.blood` + `http_helpers.blood`.

### Fixed

- Readiness evaluation no longer sleeps on the caller thread: a check slower
  than its timeout reports `timeout` by deadline comparison, with the status
  and detail shape unchanged (WR-08).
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

- `kardio dev`, `kardio build`, the database commands, login/access rules, full production `kardio.Hub`
  adapters and the admin panel are still planned. The HTTP server is pre-alpha, was not tested behind a
  real proxy, and `std.crypto` is unaudited.
- The start page of a new fullstack app is sent as `text/plain`, so a browser shows its HTML source. The
  fix is planned for Phase 2.1.
