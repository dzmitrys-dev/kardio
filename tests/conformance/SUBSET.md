# What the three database layers guarantee

`conformance_tests.blood` runs the same checks on `Db.Memory`, on `Db.Sqlite` with a file, and on `Db.Postgres`. The PostgreSQL
part runs only when `KARDIO_TEST_PG_URL` is set. It works in a schema of its own and drops it at the end.

A layer that differs in one of these points fails the suite:

- insert, get, update, delete and query, for a table with an `id` and for one with a composite key;
- a taken email names its field, and a refused input changes nothing;
- a transaction keeps all of its writes or none, and an inner transaction can fail alone;
- outbox records follow their transaction, and a repeated key is stored once;
- `lock_update` loses no update of parallel writers;
- pages in both modes: a fixed order, no row twice and none left out, also with equal or missing sort values, and a cursor
  is refused when the filter or the sort changed.

These points differ. [`docs/IMPLEMENTATION-NOTES.md`](../../docs/IMPLEMENTATION-NOTES.md) says how:

- limits on a running statement (not on SQLite);
- the place of rows with a missing value;
- a transaction after a failed statement;
- unique fields of models other than `User` (not checked in memory);
- the sort order of a `Decimal`.

Joins, aggregates and full SQL are not part of `kardio.Db`.
