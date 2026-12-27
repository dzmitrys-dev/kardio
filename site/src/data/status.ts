// The single list of what works and what does not. Update it in the same commit as the code.
export const summary = 'You can create, check and test an app. You cannot serve it yet: the HTTP server is planned.';

export const works = [
  '`kardio new` creates a fullstack or API app',
  '`kardio gen` writes actions, models, jobs, channels and resources',
  '`kardio check` verifies routes, layout, `needs`, `fails` and production TLS settings, and offers patches',
  '`kardio map` and `kardio routes` print the app as text or JSON',
  '`kardio test` runs tests, or only the affected ones with `--changed`',
  '`kardio sync` keeps `SKILLS.md` current for agents',
];

export const planned = [
  { name: 'HTTP server (Phase 2)', what: 'Routing, middleware, sessions/CSRF, security and HTTP hardening, health/telemetry, crypto and SSE/WebSocket channels. Until then an app can be checked and tested, but not served.' },
  { name: 'CLI output and questions (Phase 2.1)', what: 'Readable terminal output and a short dialog in kardio new. Pipes, CI and --json stay plain.' },
  { name: 'Upgrades (Phase 2.2)', what: 'kardio upgrade changes an app to the next version and keeps your edits. New defaults wait until you accept them.' },
  { name: 'Database (Phase 3)', what: 'Models, migrations, generated SQL and transactions for SQLite and PostgreSQL.' },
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
