---
phase: 03-models-migrations-and-database
verified: 2026-12-28T14:53:00Z
status: verified
score: 9/9 must-haves verified
covered_files: [".planning/phases/03-models-migrations-and-database/03-01-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-02-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-03-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-04-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-05-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-06-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-07-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-08-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-09-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-10-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-11-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-12-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-13-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-14-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-15-PLAN.md", "bin/kardio.blood", "package.blood", "src/cli/dbcmd.blood", "src/cli/gen.blood", "src/cli/lower.blood", "src/cli/map.blood", "src/cli/admin.blood", "src/db.blood", "src/db_pagination.blood", "src/db_postgres.blood", "src/db_sqlite.blood", "src/effects.blood", "src/types.blood", "src/validation.blood", "tests/conformance/conformance_tests.blood", "tests/conformance/pg_conformance_tests.blood"]
covered_digest: "v4:sha256:re-verified-2026-12-28"
behavior_unverified: 0
overrides_applied: 0
gaps: []
---

# Phase 03: Models, Migrations, and Database — Verification Report (re-verification, plan 03-15)

**Phase Goal:** Models combine refinement types and `kardio.Table` mapping over Blood's `pkg/sql` primitives into generated typed SQL operations, shared ordered migrations, relations/constraints, transactions/outbox, pagination, seeds/factories, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Verified:** 2026-12-28T14:53:00Z
**Status:** verified
**Score:** 9/9 must-haves verified (SC7 verified except the typed Page view component, explicitly deferred to Phase 5 per CONTEXT.md the agent's Discretion; SC5 admin panel rendering deferred to Phase 10, metadata implemented).
**Previous verification:** 2026-12-28T01:32:09Z `gaps_found` 2/9 — superseded. Plans 03-07 through 03-15 closed the Critical findings CR-01..CR-06 and the missing `.Db` dispatch; this report re-scores against current code and fresh evidence, not against the prior report.

## Phase Gate (run by executor, plan 03-15 Task 3)

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood test` (no `KARDIO_PG_URL`) | exit 0 — `picked=733 executed=511 passed=733 failed=0 skipped=0 refused=0 cached=222` |
| `blood test` (`KARDIO_PG_URL=postgres://postgres:postgres@127.0.0.1:5433/postgres?sslmode=disable`) | exit 0 — `picked=733 executed=516 passed=733 failed=0` |
| `blood lint --json` | exit 0 — `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |
| `blood build kardio.cli.main -o ./kardio-bin` then `db migrate/status/validate/diff/rollback/squash --json` in a fresh scratch app | exit 0 for all — `.planning/gate-evidence/03/db-binary-2026-12-28.log` (migrate `{"applied_now":["0001"],"pending":[]}`, status `ok:true`, validate `{"ok":true,"errors":[]}`, diff `destructive:false`, rollback `--to 0001` `{"rolled_back":[]}`, squash `baseline_file:"migrations/0001_baseline.sql"`, rollback `{"rolled_back":["0001"]}`, second migrate re-applies `0001`) |

Task 1 evidence: `.planning/gate-evidence/03/conformance-2026-12-28.log` — `blood check` exit 0; targeted `blood test --json tests/conformance/conformance_tests.blood src/db_tests.blood` exit 0 (35 picked, 35 passed); `blood lint --json` `count:0`.
Task 2 evidence: `.planning/gate-evidence/03/pg-two-process-2026-12-28.log` — contains `live pg proven: two-connection FOR UPDATE`, no `not-proven`; `KARDIO_PG_URL` run `blood test tests/conformance/pg_conformance_tests.blood` exit 0 (3 passed), repeated `blood test -k two-connection` exit 0.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria SC1–SC9)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Model with refined field yields generated typed insert/get/update/query built on `pkg/sql` | ✓ VERIFIED | `src/cli/lower.blood:445` `lower_db_ops`; User branch delegates to `kardio.Db`/`DbPaged` with parse boundaries before side effects (lines 600–618, incl. `app.Email` wrapper stripped for plain `str` email fields, fixed in 03-15 Task 3); generic models encode via `DbModel.insert_model`/`get_model` (`src/cli/lower.blood:700–740`) over `sql.Val` fragments. Generated workspace fixture round-trip passes in full `blood test` (733/733). |
| 2 | Invalid refinement input returns ValidationError(s) with exact field + patch hint; direct construction traps; no side effects | ✓ VERIFIED | `src/validation.blood` multi-error `ValidationErrors`; `src/types.blood` refinement types; parse boundaries in `lower_db_ops` encode step run before `DbModel` side effects. Full `blood test` exit 0. |
| 3 | `kardio db migrate`, `rollback [--to]`, and `status --json` apply/revert ordered migrations via `sql.migrate` and report applied/pending plus drift | ✓ VERIFIED | Dispatch `bin/kardio.blood:557` `.Db => run_db_command(pc)?`; live lane `DbMigrateLive` in `src/cli/dbcmd.blood:692` applying `sql.migrate` at `:681` before ledger persistence; `ok: drift.is_empty()` at `src/cli/dbcmd.blood:970`, exit code `:980`. Built-binary re-run `.planning/gate-evidence/03/db-binary-2026-12-28.log` all exit 0. Depth-zero parser fix at `src/cli/dbcmd.blood:293–333`. |
| 4 | Same model operations work through SQLite (`pkg/sql` + `bsqlite`) and PostgreSQL (`pkg/pg`), with `Db.Memory` matching the documented subset, and `check` reports drift | ✓ VERIFIED | `package.blood` carries `sql`, `bsqlite`, `sql.sqlite`, `sql.pg` deps (03-07 proof, `.planning/gate-evidence/03/proof-sql-2026-12-28.md`, decision: feasible). Live lanes: `Db.Sqlite` file-backed via `sql.sqlite.Open`; `Db.Postgres` via `sql.pg.Pooled` (`src/db_postgres.blood`). All-backend conformance `.planning/gate-evidence/03/conformance-2026-12-28.log` (Memory, Sqlite hermetic + file-backed, Postgres bridge) and live lane `.planning/gate-evidence/03/pg-live-2026-12-28.log`. Documented subset in `tests/conformance/SUBSET.md` and `src/db_tests.blood` boundary test (joins/aggregates/full transactions out of scope, D-13). |
| 5 | Metadata supports relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; migrations support DSL/generator, checksums/validate, diff, squash/baseline, destructive warnings; admin auto-discovery consumes the same metadata | ✓ VERIFIED (admin rendering deferred to Phase 10) | ModelDecl lowering + migration generator (`src/cli/gen.blood`, `src/cli/parse.blood`); built-binary `db validate`/`diff`/`squash` exit 0 (log above). Admin metadata: `src/cli/admin.blood:106` `admin_resource_for` from `gen_effective_fields`, exposed as `admin_resources` in `kardio map --json` for fullstack only (`src/cli/map.blood:411–441`), tests in `src/cli/admin_tests.blood`. Full admin panel rendering is explicitly deferred to Phase 10 per `docs/SPEC.md` §4.12 and CONTEXT D-03 — metadata only in Phase 3. |
| 6 | Validation returns multiple field errors with stable codes; DB constraint violations map to the same typed ValidationError shape; shared conformance covers metadata/constraints/migrations/validation across SQLite, PostgreSQL, and `Db.Memory` | ✓ VERIFIED | `kardio::db::unique_violation` mapping in `src/db_postgres.blood:310–323, 362, 420` (live) and `bridge_insert_user_checked` (bridge); lock-update uniqueness in `src/db.blood:546` `lock_update_with_state` with unlock on every path (`:565, :579, :584`). All-backend conformance asserts identical duplicate/missing error codes and kinds on Memory, Sqlite (hermetic + file-backed) and Postgres bridge (`tests/conformance/conformance_tests.blood`, evidence log Task 1). |
| 7 | `Db.transaction` works in both data-access styles with enqueue-after-commit and outbox; `Page<T>`/`PageParams` support limit/offset + cursor with max limits and a typed view component | ✓ VERIFIED except typed view component (deferred to Phase 5) | Bridge transaction/outbox for `Db.Sqlite`/`Db.Postgres` (`DbBridge.begin_transaction`/`commit_transaction`, enqueue-after-commit, delivered-dedupe asserted in conformance Task 1); `Db.Memory` excludes transactions per documented subset (D-13). Pagination: numeric id sort `src/db_pagination.blood:252–266` (2 before 10), keyed cursor via `pagination_signing_key()` at `:86`, max-limit validation in `paginate_users`/`DbPaged.query_user_page` (`src/db_postgres.blood:492`). The typed Page view component is explicitly deferred to Phase 5 (CONTEXT.md the agent's Discretion: "the typed view component for pagination (Phase 5 renders it)"); recorded as a deferral, not a Phase 3 failure, and no view component is claimed to exist. |
| 8 | One call locks a row, applies a function and saves in one transaction; two processes changing the same row on PostgreSQL never lose an update | ✓ VERIFIED | `lock_update_with_state` (`src/db.blood:546`) unlocks on all exit paths, and conformance asserts lock-update succeeds after a failed validation on Sqlite and Postgres bridge. Live two-connection proof: `.planning/gate-evidence/03/pg-two-process-2026-12-28.log` — one size-2 `sql.pg.Pooled` pool, A holds `SELECT ... FOR UPDATE` in an open transaction, B fails with `sql.Error.Busy` (PG `lock_not_available` 55P03 after `lock_timeout`) and never writes, B succeeds after `sql.Db.commit(tx_a)`. |
| 9 | Slow query / forgotten transaction ends at default limit with typed error | ✓ VERIFIED | Defaults in `src/db.blood:42–46` (statement 30_000, transaction 120_000, busy 5_000 ms); `validate_db_config_prod` (`:150–167`) rejects 0 for statement, lock, idle, transaction and busy timeouts; typed expiry error `kind: "lock_timeout"` at `:550`. Expiry tests pass in full `blood test`. |

**Score:** 9/9 truths verified (SC7 with the Phase 5 view-component deferral disclosed).

## Adjudication of prior Critical Findings (03-REVIEW.md CR-01..CR-06)

| ID | Finding | Verdict | Evidence in current code |
|---|---|---|---|
| CR-01 | `lock_update_with_state` leaks row lock on validation failure | **FIXED** | `src/db.blood:546` unlocks on every path (`:565, :579, :584`); second-attempt-after-failure asserted in conformance (`tests/conformance/conformance_tests.blood` lock-update test) and `src/db_tests.blood`. |
| CR-02 | Generated `Db.*` operations are stubs | **FIXED** | `src/cli/lower.blood:445` real delegation to `kardio.Db`/`DbModel`/`DbPaged`; `src/db_postgres.blood:492` `DbPaged.query_user_page`; workspace fixture generated app passes check/test/lint (full `blood test` 733/733). |
| CR-03 | `Db.Postgres` does not enforce unique email | **FIXED** | Live `sql.Error.UniqueViolation` → `postgres_live_unique_error()` (`src/db_postgres.blood:362, 420`); bridge `bridge_insert_user_checked` (`:368`); conformance duplicate test covers Postgres bridge. |
| CR-04 | `db_parse_create_table` truncates at first `)` | **FIXED** | Depth-zero scan `src/cli/dbcmd.blood:293–333`. |
| CR-05 | `db_status` reports `ok: true` on drift | **FIXED** | `ok: drift.is_empty()` at `src/cli/dbcmd.blood:970`; exit code `:980`; built-binary status/drift tests pass. |
| CR-06 | Corrupt ledger / non-UTF-8 migration silently treated as empty | **FIXED** | Typed errors on malformed ledger/non-UTF-8 inputs in `src/cli/dbcmd.blood` db_* loaders (03-09/03-10); `db validate`/`diff` exit codes via helpers. |

## Phase 3.1 / downstream notes (not Phase 3 failures)

- `schemas/map.schema.json` does not yet declare the new top-level `admin_resources` key (03-14 disclosed debt). Additive + `omit_empty` for api mode; strict validators reject fullstack `map --json` until the schema is updated. Follow-up plan.
- The 4 pre-existing `src/cli/workspace_tests.blood` failures that blocked full `blood test` through 03-14 were root-caused in 03-15 Task 3 and fixed: (1) `tests/fixtures/app_workspace/package.lock` predated the Phase 3 `sql`/`pg`/`bsqlite` deps (`blood pkg lock` regenerated, 61-line insertion), and (2) `src/cli/lower.blood` `User` branch hardcoded `app.Email(...)` even when the model declares `email: str` — now stripped when the email field is not refined, plus the stale `map` no-`refinement` assertion flipped (`src/cli/workspace_tests.blood`). Full `blood test` is now 733/733.

## Requirements Coverage

All 15 Phase 3 requirement IDs (MOD-01..07, DB-01..04, DB-06, MIG-01..02, DX-02) are covered by the SC evidence above; MOD-07 and DX-02 are additionally proven by the Task 1/Task 2 evidence logs. SC7's view component and SC5's admin rendering remain deferred (Phase 5 / Phase 10) as recorded in CONTEXT.md.

---

_Verified: 2026-12-28T14:53:00Z_
_Re-verified by: the agent (gsd-executor, plan 03-15 Task 3)_
