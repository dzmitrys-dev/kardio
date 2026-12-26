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
  { name: 'Accounts and security', what: 'Sign-in, permissions, mail, file storage, cache, rate limits.' },
  { name: 'Background jobs', what: 'A durable queue, a worker, a scheduler.' },
  { name: 'Realtime', what: 'A pub/sub hub with presence and notifications.' },
  { name: 'Admin panel', what: 'Built from the models.' },
  { name: 'OpenAPI and a TypeScript client', what: 'Generated from the route table.' },
];
