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
  { name: 'HTTP server', what: 'Routing, middleware, sessions, channels. Until then an app can be checked and tested, but not served.' },
  { name: 'Database', what: 'Migrations, generated SQL, transactions for SQLite and PostgreSQL.' },
  { name: 'Pages, mail and files', what: 'HTML views, forms, mail, file storage, cache, rate limits.' },
  { name: 'Login and access rules', what: 'Sign-in with OAuth and company SSO; one rule both checks a record and filters a list.' },
  { name: 'Background jobs', what: 'A durable queue on PostgreSQL or SQLite, a worker, a scheduler.' },
  { name: 'Redis, events and brokers', what: 'Redis as a job backend, typed events over RabbitMQ and Kafka.' },
  { name: 'Realtime', what: 'A pub/sub hub with presence and notifications.' },
  { name: 'Admin panel', what: 'Built from the models.' },
  { name: 'Microservices', what: 'Move a module to its own process with one config line.' },
  { name: 'OpenAPI and a TypeScript client', what: 'Generated from the route table.' },
];
