# Phase 3: second review, 2026-12-29

Verdict: `PASS_WITH_DISCLOSED_DEBT`, after the fixes below. The debt waits for the owner's approval.

The verdict 9/9 of `03-VERIFICATION.md` was not true. Its tests covered the `User` and `Invoice` models in the package itself,
not an app that a user creates. Everything below was reproduced before it was fixed.

## Defects found and fixed

| # | Defect | Proof now |
|---|---|---|
| 1 | A commit rewrote whole tables, so it deleted rows and columns of other writers | "conformance Db.Sqlite on a file": a row and a column that Kardio did not write stay |
| 2 | Two parallel writers lost updates; `lock_update` worked on a copy in memory | `check_parallel` in `tests/conformance/conformance_tests.blood`, on three layers |
| 3 | `kardio.Db.transaction` did not exist as documented | `check_transactions`, same file |
| 4 | Applied migrations were recorded in a file of the project beside the database | `src/cli/dbstate_tests.blood` |
| 5 | Page cursors skipped rows with equal or missing sort values | `check_pages` |
| 6 | A new app did not compile with `db.blood` (no `sql` in its manifest) and did not start without `KARDIO_SECRET_KEY` | "generated fullstack app passes blood check test and lint"; `src/http/bootstrap_tests.blood` |
| 7 | `gen model` wrote code that does not compile for `Uuid`, `Timestamp`, `JsonValue`, enums, lists and optional numbers; `id` had no numbering on PostgreSQL; `Decimal` was `REAL` on SQLite | "models of every field type work in a new app", on memory, SQLite and PostgreSQL |
| 8 | The model `User` of a new app had no table, and `db status` said `drift: 0` | "check drift reports a model that no migration creates" |
| 9 | Drift read only the first `CREATE TABLE` of a file and no `ALTER TABLE`; the patch changed an applied migration | `src/cli/dbschema_tests.blood`, drift tests in `src/cli/check_tests.blood` |
| 10 | An app with a generated channel did not compile | "gen channel scaffolds module companion verify spec and lowered routes" now builds the app |
| 11 | Two models with a `unique` field of the same name got the same index name | `NT_SEAT` in `src/cli/new_tests.blood` |
| 12 | `map` and `sync` listed `.down.sql` files as migrations | `src/cli/map_tests.blood` |
| 13 | A handler with `kardio.DbError` needed a mapping in each app and answered 500 for a missing row | `src/http/problem_tests.blood`, `src/cli/lower_tests.blood` |
| 14 | `schemas/map.schema.json` refused the output of `kardio map --json` for an app with an index or in fullstack mode | Real output validated with `jsonschema`; no test in the repository yet |
| 15 | The live tests used `KARDIO_PG_URL`, the variable of a real app, and dropped its tables | Tests use `KARDIO_TEST_PG_URL` and a schema of their own |

The tests that hid 6, 7 and 10 replaced the manifest of the app or left its files unloaded. They use the real manifest now.

## Seeded defects

11 defects were put into copies of the code, one at a time; the tests above caught all 11. They were: no `FOR UPDATE`, `BEGIN DEFERRED`, an inner
rollback that does nothing, a rollback that commits, `UPDATE` without `WHERE`, two wrong cursor conditions, a lock read outside
its transaction, a wrong status for a missing row, a colliding index name and a repeated migration number.

## Checked by hand on a running server

An app from `kardio new` with `create_user` and `get_user` on `app.generated.Db`, SQLite and PostgreSQL 17.12: `201`, taken email
`422` with the field, bad email `422`, missing user `404`, data kept after a restart, 200 parallel inserts without a loss,
a database paused for 3 seconds, a database that is away gives `503` at once, SIGTERM ends with exit code 0.

## Debt

| What | Where |
|---|---|
| The reason of a `500` is neither in the answer nor in the log; `/health/ready` does not ask the database | Phase 2.2, criterion 14 |
| Nothing sends the records of the outbox | Phase 7 |
| CI does not run the PostgreSQL tests | Phase 2.2, criterion 15 |
| `validate --json` and `diff --json` have no `schema_version` and `command` | Phase 2.1 |
| No test compares `--json` output with the files in `schemas/` | Phase 2.1 |
| `site/demo/shop` has no Kardio dependency, so its `db.blood` is generated but not compiled | Phase 2.2, criterion 11 |
| Differences between the databases | `docs/IMPLEMENTATION-NOTES.md`, "Models, migrations and the database" |
