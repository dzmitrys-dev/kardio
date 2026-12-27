# Conformance subset (MOD-07 / D-13 / D-15 / D-16)

The shared conformance suite in `conformance_tests.blood` runs the
same typed operations against `Db.Memory` and `Db.Sqlite` (over the
deterministic `SqliteMemory` migration application in
`src/db_sqlite.blood`, mirroring `sql.sqlite.MemoryWith` with the
generated migrations applied). `pg_conformance_tests.blood` is the
opt-in PostgreSQL lane, run only explicitly when a Docker
PostgreSQL container is up. Divergence **inside** this subset is a
conformance failure, not a warning. Behavior outside the subset is
explicitly out of scope, not a failure.

## Guaranteed for all backends (`Db.Memory`, `Db.Sqlite`, `Db.Postgres`)

- CRUD: `insert`, `get`, `update`, `delete`, `query` per model.
- Constraints and validation: refinement failures and DB constraint
  violations (unique, foreign key, not-null, check, primary key)
  map to the same `ValidationError` / `ValidationErrors` shape
  with stable `kardio::db::*` codes, collecting multiple errors,
  with no side effect on failure.
- Pagination: `Page<T>` / `PageParams` limit/offset and cursor
  modes, mandatory max limit, deterministic `(sort_key, id)`
  ordering, `limit+1` `has_more` detection, and cursor invalidation
  on filter or sort change.

## Guaranteed for SQL layers only (`Db.Sqlite`, `Db.Postgres`)

- Transaction / outbox primitives, including nested savepoints:
  rollback discards transaction-local outbox records; only the
  outermost commit delivers them.
- Lock-update (`SELECT ... FOR UPDATE` shape on PostgreSQL,
  `BEGIN IMMEDIATE` on SQLite) in one call.

## Not guaranteed

- Joins and aggregates.
- Full SQL semantics.
- Full transaction semantics beyond nested savepoints.
- Any transaction / outbox behavior on `Db.Memory` (D-13 excludes
  full transactions from the Memory subset; `Db.Memory` guarantees
  only CRUD + constraints + validation + pagination).
- Live `sql.*` wiring (`sql.sqlite.MemoryWith`, `sql.migrate`,
  `sql.pg.Pooled`): `sql` is not a dependency of this package yet,
  so the SQL layers run the deterministic bridge store with the
  dialect semantics of each backend. The conformance suite asserts
  the behavior, not the wire protocol.
