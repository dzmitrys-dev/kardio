---
phase: 03-models-migrations-and-database
plan: 05
subsystem: database
tags: [pagination, page, cursor, conformance, db-memory, sqlite, postgres]
requires:
  - phase: 03
    plan: 02
    provides: "Db.Memory typed CRUD/query, lower_db_ops"
  - phase: 03
    plan: 03
    provides: "Db bridge, Db.Sqlite / Db.Postgres layers, DbBridge outbox"
  - phase: 03
    plan: 04
    provides: "Dialect migrations, Kardio ledger, compute_drift"
provides:
  - "Page<T> / PageParams with limit/offset and cursor modes, max limit and deterministic (sort_key, id) ordering"
  - "Generated query_<model> returning Page<Model> over PageParams"
  - "DbPaged.query_user_page on Db.Memory and Db.Sqlite with unique-email enforcement"
  - "Shared conformance suite for the documented subset (Memory + SQLite, PG opt-in)"
affects: [05-fullstack, 04-active-record]
tech-stack:
  added: []
  patterns:
    - "Opaque base64url JSON cursor bound to a filter/sort hash; limit+1 fetch for has_more"
    - "Sort by (sort_key, id) before paginating, never insertion order"
    - "DbPaged separate service so Db.Postgres does not need the page face (bridge precedent)"
key-files:
  created:
    - src/db_pagination.blood
    - src/db_pagination_tests.blood
    - tests/conformance/conformance_tests.blood
    - tests/conformance/SUBSET.md
    - tests/conformance/pg_conformance_tests.blood
  modified:
    - src/cli/lower.blood
    - src/effects.blood
    - src/db_sqlite.blood
    - src/cli/lower_tests.blood
    - src/effects_tests.blood
    - src/cli/check_tests.blood
decisions:
  - "DbPaged is a separate shareable service (like DbBridge) implemented by Db.Memory and Db.Sqlite only; Db.Postgres keeps query_user and the bridge. Adding query_user_page to Db itself would have required touching db_postgres.blood, outside files_modified."
  - "Unique email enforcement added to Db.Memory and Db.Sqlite (same kardio::db::unique_violation) so the conformance duplicate-unique assertion can pass on both lanes."
  - "SqliteMemory / sqlite_memory_with_migrations is the deterministic MemoryWith substitute; sql.* is unbound in this package (same probe as 03-01/03-03)."
patterns-established:
  - "validate_page_params fails a single ValidationError before any query; layers convert it to ValidationErrors"
  - "Cursor decode rejects sort and filter mismatches with distinct stable codes"
requirements-completed: [DB-04, MOD-07, MOD-05, DB-01, DB-02, DB-03]
coverage:
  - id: D1
    description: "Page<T>/PageParams support limit/offset and cursor with max limit and deterministic ordering"
    requirement: DB-04
    verification:
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination cursor walk yields every item once in sort_key id order"
        status: pass
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination limit above max rejected and boundary succeeds"
        status: pass
    human_judgment: false
  - id: D2
    description: "Generated query operations return Page<T> on Db.Memory and SQLite"
    requirement: DB-04
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lower_db_ops query returns Page<Model> with PageParams"
        status: pass
      - kind: unit
        ref: "src/effects_tests.blood#db memory and sqlite page walks agree on out-of-order inserts"
        status: pass
    human_judgment: false
  - id: D3
    description: "Conformance suite covers CRUD, constraints, validation and pagination on Memory and SQLite; transaction/outbox only on SQLite (PG opt-in)"
    requirement: MOD-07
    verification:
      - kind: unit
        ref: "tests/conformance/conformance_tests.blood#conformance sqlite transaction rollback discards outbox records"
        status: pass
      - kind: unit
        ref: "tests/conformance/conformance_tests.blood#conformance duplicate unique and missing record failures match on every backend"
        status: pass
    human_judgment: false
  - id: D4
    description: "Constraint violations map to the same ValidationErrors shape on every backend"
    requirement: MOD-05
    verification:
      - kind: unit
        ref: "tests/conformance/conformance_tests.blood#conformance duplicate unique and missing record failures match on every backend"
        status: pass
    human_judgment: false
duration: 17 min
completed: "2026-12-27"
status: complete
actuals:
  tokens: 17000
  tasks: 3
  commits: 3
  plan_head_before: 9c2baad60de7f6dbaf3a8a3ac911e45009327ee1
  plan_head_after: 53831e0a1a4b6eba89152575c6844d387eb59ca7
---

# Phase 3 Plan 05: Pagination and conformance suite Summary

**Page<T>/PageParams with cursor and offset modes, max limit and deterministic (sort_key, id) ordering; generated query operations return pages on Db.Memory and SQLite; one shared conformance suite proves the documented subset.**

## Performance

- **Duration:** 17 min
- **Started:** 2026-12-27T23:23:15Z
- **Completed:** 2026-12-27T23:40:33Z
- **Tasks:** 3

## Accomplishments

- `src/db_pagination.blood`: `Page<T>` (items, next_cursor, has_more, limit, effective_limit), `PageParams` (limit/offset, cursor, sort_key, max_limit, filter), opaque base64url JSON cursor `{sort_key, id, sort_value, filter_hash}` bound to sort and filter, `validate_page_params` (max limit hard cap 1000, mixed cursor/offset, invalid/filter/sort-mismatched cursor), deterministic (sort_key, id) sorting and `limit+1` `has_more` detection. 8 pure tests pass.
- `src/cli/lower.blood`: `lower_db_ops` query now emits `Db.query_<model>(fragment, params: kardio.PageParams) -> kardio.Page<app.Model>` validating PageParams before any side effect. Existing `check_tests.blood` substring updated.
- `src/effects.blood` / `src/db_sqlite.blood`: new `DbPaged` service with `query_user_page` on `Db.Memory` and `Db.Sqlite` — typed fragment filters, sort by (sort_key, id) before paginating, PageParams validated before a page is produced; unique email enforcement with the same `kardio::db::unique_violation` code on both.
- `tests/conformance/`: `SUBSET.md` (guaranteed by backend; joins/aggregates/full SQL/full transactions and Db.Memory transactions explicitly excluded), `conformance_tests.blood` (6 tests: CRUD/error shapes, duplicate-unique, fresh-layer emptiness, page-walk agreement, SQLite rollback discards outbox, MemoryWith migration application), `pg_conformance_tests.blood` (opt-in `@skip` live lane plus deterministic bridge parity).
- Full gate: `blood check` ok; `blood test` 685 passed, 0 failed, 1 skipped (the opt-in PG lane); `blood lint --json` count 0.

## Task Commits

1. **Task 1: End-to-end Page<T> cursor and offset tracer** — `4cec150` (feat)
2. **Task 2: Wire PageParams into generated query operations and Db.Memory/SQLite** — `2cd2297` (feat)
3. **Task 3: Shared conformance suite** — `53831e0` (feat)

## Files Created/Modified

- `src/db_pagination.blood` — Page<T>, PageParams, cursor encode/decode, max limit, deterministic ordering, JSON envelope
- `src/db_pagination_tests.blood` — offset/cursor walks, max boundary, mixed/invalid/filter-mismatched cursors, envelope field names
- `src/cli/lower.blood` — query_<model> returning Page<Model> over PageParams
- `src/effects.blood` — DbPaged service, Db.Memory query_user_page, unique email
- `src/db_sqlite.blood` — Db.Sqlite query_user_page, unique email, SqliteMemory migration application
- `src/cli/lower_tests.blood`, `src/effects_tests.blood` — PageParams/Page assertions, page walks, limit-above-max, duplicate-unique
- `src/cli/check_tests.blood` — query_user substring for the new signature
- `tests/conformance/conformance_tests.blood`, `tests/conformance/SUBSET.md`, `tests/conformance/pg_conformance_tests.blood`

## Decisions Made

- **`DbPaged` separate service** (like `DbBridge`): `Db.Memory` and `Db.Sqlite` implement `query_user_page`; `Db.Postgres` keeps `query_user` + bridge. Adding the method to `Db` itself would have required editing `db_postgres.blood`, outside `files_modified`, and would have forced a page face on a layer whose live SQL is deferred.
- **Unique email** enforced in both Memory and SQLite layers with the identical `kardio::db::unique_violation` code — the conformance suite asserts this on every backend.
- **`SqliteMemory` substitute** for `sql.sqlite.MemoryWith`: `sql` is unbound in this package (probed in 03-01/03-03), so the migration application is a deterministic local record; the Kardio ledger in `dbcmd.blood` remains the apply/rollback contract.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `check_tests.blood` pinned the old query signature**
- **Found during:** Task 2 full gate
- **Issue:** `generated.contains("pub fn Db.query_user(fragment: QueryUser)")` failed after the signature gained `params: kardio.PageParams`
- **Fix:** Updated the substring to the new signature in `src/cli/check_tests.blood`
- **Files modified:** `src/cli/check_tests.blood`
- **Commit:** `53831e0`

**2. [Rule 3 - Blocking] `let mut` and `match .Lt/.Gt` rejected by Blood 0.0.25**
- **Found during:** Task 1 compilation
- **Issue:** `let mut idx` is removed; `Ordering` variants cannot be matched with bare `.Lt`
- **Fix:** `let idx`; sort tie-break via `av.cmp(bv).then(a.id.cmp(b.id))`
- **Files modified:** `src/db_pagination.blood`
- **Commit:** `4cec150`

**3. [Rule 1 - Bug] Lint advice `needless_clone` on `params.clone()`**
- **Found during:** Task 2 lint gate
- **Issue:** `paginate_users` takes a read-borrow parameter, so cloning was unnecessary
- **Fix:** Pass `params` directly in both layers
- **Files modified:** `src/effects.blood`, `src/db_sqlite.blood`
- **Commit:** `2cd2297`

## Smoke Gate

`KARDIO_URL=file://$PWD scripts/smoke-new-app.sh ./kardio-bin` fails on the pinned rev (`ff30f455`) because the generated `db.blood` now references `kardio.Page` / `kardio.PageParams`, which do not exist at that rev. Shifted `KARDIO_GIT_REV` to local HEAD `53831e0a1a4b6eba89152575c6844d387eb59ca7` (full SHA in `package.blood`, `blood pkg lock` regenerated `package.lock`), then `blood pkg fetch`, `kardio check` (0 errors), `kardio test` (3 passed), `blood build`, and served 200/200/404/201/422 with a clean SIGTERM exit. The rev shift is a local-only smoke step; the pinned rev in templates still points at the last published commit.

## Deferred / Disclosed Debt

- Live `sql.*` wiring (`sql.sqlite.MemoryWith`, `sql.migrate`, `sql.pg.Pooled`) remains deferred with the 03-03 bridge probe; the conformance suite asserts behaviour on the deterministic bridge store, not the wire protocol. `Db.Postgres` does not implement `DbPaged`; generated SQL pagination lands with the `sql` dependency.
- The opt-in PG lane is `@skip` in the default run; run it explicitly with a Docker PostgreSQL container once live `sql.pg` wiring lands.

## Docs Impact

- No CLI command, flag, exit code, or public API surface changed beyond the internal `Page`/`PageParams` types and generated query signature; `docs/SPEC.md` already specifies `Page<T>`/`PageParams`. `Docs-Impact: none` recorded per task. `docs/IMPLEMENTATION-NOTES.md` needed no change (the `sql` unbound probe is already recorded there).

## Next Phase Readiness

- Pagination envelope and conformance subset are locked for Phase 4 query work and Phase 5 views.
- Known debt (disclosed above): live SQL wiring and the PG `DbPaged` face.

---

*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Created files verified on disk: `src/db_pagination.blood`, `src/db_pagination_tests.blood`, `tests/conformance/conformance_tests.blood`, `tests/conformance/SUBSET.md`, `tests/conformance/pg_conformance_tests.blood`.
- Task commits verified ancestors of HEAD: `4cec150`, `2cd2297`, `53831e0`.
- Final gate re-run: `blood check` ok; `blood test` 685 passed, 0 failed, 1 skipped; `blood lint --json` count 0.
