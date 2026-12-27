// The single list of what works and what does not. Update it in the same commit as the code.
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
  { name: 'Database (Phase 3)', what: 'Models, migrations, generated SQL and transactions for SQLite and PostgreSQL.' },
  { name: 'Local development (Phase 3.1)', what: 'One command checks on save, rebuilds, and starts the databases an app needs. Refused in production.' },
  { name: 'Pages and files (Phase 5)', what: 'HTML views, fingerprinted assets, forms, mail (kardio.Mail), file storage, cache, rate limits, translations, a client for outside APIs and SEO.' },
  { name: 'Login and access rules (Phase 6)', what: 'Sign-in served by the library with OAuth and company SSO, plus one rule that both checks a record and filters a list.' },
  { name: 'Jobs and builds (Phase 7)', what: 'A durable queue on PostgreSQL or SQLite, a worker, a scheduler, webhooks, feature flags, OTel export, and single-binary or WASM builds.' },
  { name: 'Redis, events and brokers (Phase 8)', what: 'Redis as a job backend, typed events over RabbitMQ and Kafka.' },
  { name: 'Realtime hub (Phase 9)', what: 'A pub/sub hub with presence, a PostgreSQL adapter, a generated browser client and notifications.' },
  { name: 'Admin panel (Phase 10)', what: 'Automatic Alpine.js admin built from the models, configured in [admin] and app/admin/.' },
  { name: 'Microservices (Phase 11)', what: 'Move a module to its own process with one config line.' },
  { name: 'Hardening and ecosystem (Phase 12)', what: 'OpenAPI and a TypeScript client, agent surfaces, benchmarks and package publication.' },
];
