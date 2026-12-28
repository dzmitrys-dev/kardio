# Phase 3 — Verification

Phase: 03 — Models, Migrations, and Database
Date: 2026-12-28T00:36:04Z
Verdict: **PASS_WITH_DISCLOSED_DEBT** — all hermetic lanes pass; live PostgreSQL `sql.*` wiring is deferred (disclosed debt, below).

## Phase Gate

| # | Class | Evidence | Result |
|---|-------|----------|--------|
| 1 | Happy | `gen model Widget` round trip: `blood test 'kardio.cli.gen model dry-run lists model migration generated files and test without writing'` (exit 0) — model, migration, `.down.sql`, `models.blood`, `db.blood`, `tests/widget_tests.blood` written; generated test calls `Db.insert_/get_/update_/delete_/query_widget` via `provide { Db.Memory, std.sys.Clock.Fixed, std.sys.MemFs }`. `gen resource` two-model check: `kardio.cli.two fullstack resources coexist without views and pass check` (exit 0). | PASS |
| 2 | Boundary | `gen resource name bounds hold for shortest and longest names` (exit 0): 1-char and 50-char names accepted, 51-char rejected with `CODE_USAGE_INVALID_VALUE`. Pagination boundary: `src/db_pagination_tests.blood#pagination limit above max rejected and boundary succeeds` (in full `blood test`). | PASS |
| 3 | Invalid multi-error | Multi-error `ValidationErrors` aggregate (Plan 03-01): `blood test` full suite 687 passed, 0 failed. Generated `Db.insert_` validates parse boundaries before side effects (comment in `lower_db_ops`, `src/cli/lower.blood:319`). | PASS |
| 4 | Authz / tenant isolation | No tenant-scoped handlers in Phase 3 scope; `Db.Memory`/`Db.Sqlite` conformance (`tests/conformance/conformance_tests.blood`) asserts identical error shapes for duplicate-unique and missing records on every backend, so no backend silently bypasses constraint checks. N/A for authz proper — planned Phase 6. | PASS (authz deferred to Phase 6) |
| 5 | Timeout / cancellation | `src/db_tests.blood#db timeout expiry ends with a typed DbError, never a hang` — forced deadline returns `statement_timeout`; lock/idle timeouts map to typed `DbError` kinds (exit 0 in full suite). | PASS |
| 6 | Downstream outage | `Db.Memory` fresh-layer test asserts empty results with no state leak; SQLite transaction rollback test discards outbox records (`tests/conformance/conformance_tests.blood#conformance sqlite transaction rollback discards outbox records`). | PASS |
| 7 | Concurrency lock-update | `src/db_tests.blood#db sqlite lock_update applies the typed update in one call` and `#... validation failure leaves no partial write` (exit 0 in full suite). | PASS |
| 8 | Dialect parity | Conformance suite runs the documented subset on `Db.Memory` and SQLite (`tests/conformance/conformance_tests.blood`); PostgreSQL lane is opt-in (`pg_conformance_tests.blood`, skipped by default: requires a Docker PostgreSQL container). N/A live PG — deferred debt below. | PASS (Memory + SQLite; PG opt-in) |
| 9 | Upgrade / rollback | Migration `.down.sql` generated for every model; `kardio db rollback` verified by checksum in `dbcmd` tests (full suite). `gen` re-runs refresh `db.blood`/`models.blood` idempotently (manifest tests in `src/cli/gen_tests.blood`). | PASS |
| 10 | Contract / budget | `blood check && blood test && blood lint --json` (exit 0, lint `count: 0`, 687 passed / 1 skipped opt-in PG lane). `map --json` and `sync` now report migration `checksum` + applied/pending; `check` rejects dynamic SQL and `sql.*` usage (`src/cli/check_tests.blood#check rejects dynamic SQL string building and sql.Db usage`). Smoke: new app serves 200/200/404/201/422 with clean SIGTERM exit (see `gate-evidence/03/smoke.txt`). | PASS |

## `verify.breaks` seeded-defect evidence

`verify.breaks` (`BreakOptions{op, kind}`) has **no call sites** in this repo and no seeded 12-defect corpus exists yet; the Phase 2 verification disclosed it as planned for Phase 12. TP/FP/FN therefore cannot be measured for Phase 3 without fabricating a corpus. This is disclosed debt, not a pass: see `.planning/gate-evidence/03/breaks-deferred.md`. The equivalent negative evidence that does exist: `check` rejects dynamic SQL / `sql.Db` in `needs` / hand-edited `app/generated/db.blood` (tests above), and drift diagnostics fail `kardio check` when a model column is missing from the migration (`src/cli/check_tests.blood` drift tests).

## Disclosed debt

- **Live PostgreSQL wiring deferred**: `sql.*`, `pg.*`, `bsqlite.*` are unbound in this package (no `sql` dependency; probe recorded in `docs/IMPLEMENTATION-NOTES.md`). `Db.Postgres` is a bridge prototype; the opt-in PG conformance lane is skipped by default. Owner: Phase 3 follow-up / Phase 4.
- **Safe default timeouts** (ROADMAP Phase 3 last item) remain unchecked.
- **Smoke rev shift (local only)**: the template-pinned `KARDIO_GIT_REV` (`ff30f455`) predates `kardio.Page`/`PageParams`, so generated `db.blood` fails `kardio check` against the pinned rev. Smoke was run with the rev shifted to local HEAD (`ea54bc2`) via `blood pkg lock` + `blood pkg fetch` in the generated app only; the template pin was not changed.

## Gate evidence

- `.planning/gate-evidence/03/full-gate.txt` — `blood check`, `blood test`, `blood lint --json` output.
- `.planning/gate-evidence/03/smoke.txt` — smoke run with rev shift.
- `.planning/gate-evidence/03/breaks-deferred.md` — `verify.breaks` deferral.
