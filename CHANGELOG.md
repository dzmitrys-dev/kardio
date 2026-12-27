# Changelog

What changed for people who use Kardio. There is no release yet, and anything can change before 1.0.
[STABILITY.md](STABILITY.md) says what you can rely on, and from when.

## Unreleased

### Works

- `kardio new` creates a fullstack or API app.
- `kardio gen` writes actions, models, jobs, channels and resources, and previews them with `--dry-run`.
- `kardio check` finds undeclared `needs` and `fails`, wrong routes and unsafe production TLS settings,
  and offers patches.
- `kardio map` and `kardio routes` print the app as text or JSON.
- `kardio test` runs all tests, or only the affected ones with `--changed`.
- `kardio sync` keeps `SKILLS.md` current.

### Changed

- A route is one line, `get "/orders/:id" => get_order`, and the signature stays in the handler. `kardio check`
  reports the old form and offers a patch.

### Known defect

- `kardio gen resource` still writes routes in the old form and `get_<name>` without its `id` parameter, so
  `kardio check` fails after it. Apply the offered patches and add `id: u64` to the handler.

### Not yet

- There is no HTTP server, so an app cannot be served.
