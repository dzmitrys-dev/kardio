# Changelog

What changed for people who use Kardio. There is no release yet, and anything can change before 1.0.
[STABILITY.md](STABILITY.md) says what you can rely on, and from when.

## Unreleased

### Works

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

- A route is one line, `get "/orders/:id" => get_order`, and the signature stays in the handler. `kardio check`
  reports the old form and offers a patch.
- `kardio new` scaffolds now include `app/actions/create_user.blood` + `app/models/user.blood`, a
  `POST /users` route, deterministic memory layers in `tests/prelude.blood`, and generated
  `app/generated/server.blood` + `http_helpers.blood`.

### Fixed

- `kardio new` apps depend on Kardio through a pinned `.Git` commit and ship `package.lock`, so the
  README quickstart's `./kardio-bin new shop && cd shop && ../kardio-bin check` works outside a
  workspace.
- The generated `app/generated/server.blood` entry builds with `blood build`, and `package.blood`
  names its real entry `app.generated.main` instead of `app.generated.server.main`.

### Not yet

- `kardio dev`, `kardio build`, the database commands, login/access rules, full production `kardio.Hub`
  adapters and the admin panel are still planned. The HTTP runtime is pre-alpha; OS-level
  socket/SIGTERM drain and production proxy/TLS preflight remain manual smoke steps, and `std.crypto`
  is unaudited.
