// The single list of what works and what does not. Update it in the same commit as the code.
export const summary =
  'You can create, check and test an app, build it with blood build, serve HTTP, SSE and WebSocket, keep data in SQLite or PostgreSQL, name your own services in app/startup.blood, and upgrade with kardio upgrade. `kardio dev` subcommands and the watch loop work in Phase 3.1 (the live container start inside the bare loop is being proven in the phase gate). HTML pages, login and kardio build are planned.';

export const works = [
  '`blood build` turns an app into a server that answers over HTTP, SSE and WebSocket and finishes open requests on SIGTERM',
  '`kardio new` creates a fullstack or API app with a JSON create example and `Http.Memory` smoke tests; on a terminal, bare `kardio new` asks for missing values and prints the equal command',
  'CLI output is readable on a terminal and plain in pipes, CI and `--json`; every command accepts `--plain` and `--no-input`, `kardio check` prints a source excerpt, and after the first passing human `kardio test` a one-time star hint goes to stderr (`KARDIO_NO_HINTS` turns it off)',
  '`kardio gen` writes actions, models, jobs, channels and resources',
  '`kardio check` verifies routes, layout, `needs`, `fails`, route/middleware/channel/security/limits rules and production TLS settings, and offers patches',
  '`kardio check --deploy` runs the production security preflight (secrets, crypto layer, cookies/CSP/CSRF, allowlists, proxy CIDRs and limits) and refuses an app that would start in `dev`, a `base_url` that names this machine and settings that have no effect',
  '`kardio map` and `kardio routes` print the app as text or JSON, including built-in health markers and handler-owned contracts',
  '`kardio test` runs tests, or only the affected ones with `--changed`',
  '`kardio sync` keeps `SKILLS.md` current for agents',
  '`kardio gen model` writes a model, its migration, typed database operations and a test; `kardio db` applies, undoes and compares migrations on SQLite and PostgreSQL',
  'The library covers routing lowering, middleware with services of its own, sessions/CSRF, security headers/CORS/Host/Origin, HTTP limits, problem+json, `kardio.Crypto`, health/telemetry, minimal Hub, SSE and WebSocket channel modules, and upload/static primitives',
  'Your own services run on the server: name their layers once in `pub bundle Services` in `app/startup.blood` and the generated server and tests use them',
  '`kardio upgrade` plans or applies one version step, keeping your edits; `.kardio/generated.json` records `kardio_version`, `[app] defaults` pins behaviour defaults, and `kardio check` warns on unknown keys and deprecated forms',
  '`KARDIO_PROFILE` chooses the profile at start, `[profiles.<name>.db]` its database, and events go to stdout: text in `dev`, one JSON object per line in `prod`',
  '`/health/ready` probes the database (`SELECT 1`) and answers 503 while it is away; a handler 500 logs a sanitized `kardio::http::handler_error` event and `dev` responses expose `error_type` and `location`',
  'JSON schemas use versioned URLs and open fields; `api/public.txt` and `api/cli.txt` baselines and the demo quickstart are checked in CI, including a live PostgreSQL lane on main pushes',
  '`kardio db` `seed [--seed N] [--reset]` runs deterministic, idempotent seeds; `kardio console` / `run` / `eval` use the app\u0027s real layers and profiles',
  '`kardio dev` `plan` / `status` / `logs` / `stop` / `reset` / `prune` derive a local PostgreSQL plan with guards, redacted `--json` and loopback-only bindings; bare `kardio dev` runs the watch loop with the `blood check` gate',
  '`kardio.Crypto` delegates Argon2id, HMAC and AES-GCM to `crypto.Crypto` (AWS-LC in the generated `main`); `[db] pool_size`/`acquire_wait_ms`/`direct_url` and `[server.limits] spool_root` are settings, and a production start refuses `dev`/loopback/missing-driver with exit 2',
];

export const planned = [
  { name: 'Local development (Phase 3.1, in progress)', what: 'Subcommands and the watch loop work; the live container start inside the bare loop is being proven in the phase gate. Refused in production.' },
  { name: 'Production foundations (Phase 3.2, load baseline pending)', what: 'AWS-LC for passwords and cookies, pool settings, a direct address for migrations, production-start refusal and PID spool isolation work. The first load baseline is not yet run and the `blood profile` gate is not working on a free runner.' },
  { name: 'Pages and forms (Phase 5)', what: 'HTML views written in Blood, generated list, show and form pages, components, assets, translations and SEO checks.' },
  { name: 'Interactivity (Phase 5.1)', what: 'Parts of a page update through the same routes with no app script. Web components, React islands and other JavaScript can be added.' },
  { name: 'Mail, files and cache (Phase 5.2)', what: 'Mail (kardio.Mail), file storage, cache, rate limits, typed settings and a client for outside APIs.' },
  { name: 'Login and access rules (Phase 6)', what: 'Sign-in served by the library with OAuth and company SSO, plus one rule that both checks a record and filters a list.' },
  { name: 'Jobs and builds (Phase 7)', what: 'A durable queue on PostgreSQL or SQLite, a worker, a scheduler, webhooks, feature flags, OTel export, and single-binary or WASM builds.' },
  { name: 'Load and failure tests (Phase 7.1)', what: 'Published results under overload, with slow clients and with a slow or absent database.' },
  { name: 'Realtime hub (Phase 9)', what: 'A pub/sub hub with presence, a PostgreSQL adapter, a generated browser client and notifications.' },
  { name: 'Admin panel (Phase 10)', what: 'Automatic admin built from the models with the same components as app pages, configured in [admin] and app/admin/.' },
  { name: 'Hardening and ecosystem (Phase 12)', what: 'OpenAPI and a TypeScript client, agent surfaces, benchmarks and package publication.' },
  { name: 'Redis, events and brokers (Phase 8)', what: 'Redis as a job backend, typed events over RabbitMQ and Kafka.' },
  { name: 'Microservices (Phase 11)', what: 'Move a module to its own process with one config line.' },
];
