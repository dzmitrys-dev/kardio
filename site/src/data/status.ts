// The single list of what works and what does not. Update it in the same commit as the code.
export const summary =
  'You can create, check and test an app, build it with blood build, and serve HTTP, SSE and WebSocket. The database, HTML pages, login, kardio dev and kardio build are planned.';

export const works = [
  '`blood build` turns an app into a server that answers over HTTP, SSE and WebSocket and finishes open requests on SIGTERM',
  '`kardio new` creates a fullstack or API app with a JSON create example and `Http.Memory` smoke tests',
  '`kardio gen` writes actions, models, jobs, channels and resources',
  '`kardio check` verifies routes, layout, `needs`, `fails`, route/middleware/channel/security/limits rules and production TLS settings, and offers patches',
  '`kardio check --deploy` runs the production security preflight (secrets, crypto layer, cookies/CSP/CSRF, allowlists, proxy CIDRs and limits)',
  '`kardio map` and `kardio routes` print the app as text or JSON, including built-in health markers and handler-owned contracts',
  '`kardio test` runs tests, or only the affected ones with `--changed`',
  '`kardio sync` keeps `SKILLS.md` current for agents',
  '`kardio gen model`/`resource` write models, dialect migrations (with `.down.sql`) and generated `app/generated/db.blood` typed operations; `kardio db migrate|rollback|status|seed|validate|diff|squash` runs them with checksum verification and drift checks; `Db.Memory` and SQLite conformance suite passes, including `Page<T>` pagination',
  'The library covers routing lowering, middleware, sessions/CSRF, security headers/CORS/Host/Origin, HTTP limits, problem+json, `kardio.Crypto`, health/telemetry, minimal Hub, SSE and WebSocket channel modules, and upload/static primitives',
];

export const planned = [
  { name: 'CLI output and questions (Phase 2.1)', what: 'Readable terminal output and a short dialog in kardio new. Pipes, CI and --json stay plain.' },
  { name: 'Your own services on the server (Phase 2.2)', what: 'Today a service you write works in tests. The generated server cannot use it yet.' },
  { name: 'Upgrades (Phase 2.2)', what: 'kardio upgrade changes an app to the next version and keeps your edits. New defaults wait until you accept them.' },
  { name: 'Live PostgreSQL wiring (Phase 3 follow-up)', what: 'Live `sql.*`/`pg`/`bsqlite` wiring for the PostgreSQL layers; `sql.*` is still unbound in this package, so live PostgreSQL is deferred while `Db.Memory` and SQLite parity is proven.' },
  { name: 'Local development (Phase 3.1)', what: 'One command checks on save, rebuilds, and starts the databases an app needs. Refused in production.' },
  { name: 'Pages and forms (Phase 5)', what: 'HTML views written in Blood, generated list, show and form pages, components, assets, translations and SEO checks.' },
  { name: 'Interactivity (Phase 5.1)', what: 'Parts of a page update through the same routes with no app script. Web components, React islands and other JavaScript can be added.' },
  { name: 'Mail, files and cache (Phase 5.2)', what: 'Mail (kardio.Mail), file storage, cache, rate limits, typed settings and a client for outside APIs.' },
  { name: 'Login and access rules (Phase 6)', what: 'Sign-in served by the library with OAuth and company SSO, plus one rule that both checks a record and filters a list.' },
  { name: 'Jobs and builds (Phase 7)', what: 'A durable queue on PostgreSQL or SQLite, a worker, a scheduler, webhooks, feature flags, OTel export, and single-binary or WASM builds.' },
  { name: 'Redis, events and brokers (Phase 8)', what: 'Redis as a job backend, typed events over RabbitMQ and Kafka.' },
  { name: 'Realtime hub (Phase 9)', what: 'A pub/sub hub with presence, a PostgreSQL adapter, a generated browser client and notifications.' },
  { name: 'Admin panel (Phase 10)', what: 'Automatic admin built from the models with the same components as app pages, configured in [admin] and app/admin/.' },
  { name: 'Microservices (Phase 11)', what: 'Move a module to its own process with one config line.' },
  { name: 'Hardening and ecosystem (Phase 12)', what: 'OpenAPI and a TypeScript client, agent surfaces, benchmarks and package publication.' },
];
