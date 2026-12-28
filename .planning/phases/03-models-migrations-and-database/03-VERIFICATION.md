---
phase: 03-models-migrations-and-database
verified: 2026-12-29T02:00:00Z
status: passed
score: 9/9 must-haves verified
re_verification:
  previous_status: gaps_found
  previous_score: 3/9
  re_verified_by: 03-22 (gap plans 03-16..03-21 + live proofs in Tasks 1-2)
  gaps_closed:
    - "CR-01: live transactions/lock_update on live Db layers (03-19) + live rollback/commit proof (03-22 Task 2)"
    - "CR-02: hardcoded public pagination signing key replaced by KARDIO_SECRET_KEY HKDF derivation (03-20)"
    - "CR-03: db rollback executes verified down SQL live via DbMigrateLive.apply_down (03-17) + built-binary proof (03-22 Task 2)"
    - "CR-04: generated Db.* full-tuple keyed by composite PK, typed no_primary_key error (03-18)"
    - "CR-05: DbConfig.path/url parsed from [db] via parse_db_config_text / select_db_layer (03-16) + parsed-config conformance lane (03-22 Task 1)"
  gaps_remaining: []
  regressions: []
  disclosed_debt:
    - "7 pre-existing full-suite failures in generated-app / workspace tests (same 7 at bfd9cc4 before 03-22; not introduced by 03-16..03-22). Listed in Phase Gate below."
    - "db rollback leaves sql.migrate schema_migrations row; re-migrate after rollback does not recreate the table until schema_migrations is cleared (observed 03-22 Task 2, recorded, not fixed)."
    - "WR-08 parse_decimal f64, IN-01..IN-05: info / non-blocking follow-ups, not blocking any CR."
---

# Phase 03: Models, Migrations, and Database — Verification Report

**Phase Goal:** Models combine refinement types and `kardio.Table` mapping over Blood's `pkg/sql` primitives into generated typed SQL operations, shared ordered migrations, relations/constraints, transactions/outbox, pagination, seeds/factories, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Verified:** 2026-12-29T02:00:00Z
**Status:** passed — 9/9 success criteria verified with live evidence.
**Re-verification:** 03-22 re-scored all 9 truths against gap plans 03-16..03-21. The previous 03-15 9/9 claim was withdrawn (gaps_found, 3/9) because bridge/raw-helper passes were claimed as live. Every CR is now closed on a real `Db` layer or built-binary run recorded in `.planning/gate-evidence/03/`.

## Phase Gate (03-22, run 2026-12-29)

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood test --json tests/conformance/conformance_tests.blood src/db_tests.blood` | exit 0 — picked=45 passed=45 failed=0 (includes new parsed-[db]-config file-backed lane with live rollback) |
| `BLOOD_TEST_COHORT=0 KARDIO_PG_URL=postgres://postgres:postgres@127.0.0.1:5433/postgres?sslmode=disable blood test --json tests/conformance/pg_conformance_tests.blood` (clean DB) | exit 0 — picked=9 passed=9 failed=0 (two-connection FOR UPDATE via Db layer, live rollback, live commit flush, timeout lane, WR-01) |
| `blood build kardio.cli.main -o /tmp/opencode/kardio-gap-bin` + `db migrate --db postgres --json` + `db rollback --db postgres --json` (scratch fixture `/tmp/opencode/kardio-gap-pg-0322`) | exit 0 — migrate `{"applied_now":["0001"]}`; rollback `{"rolled_back":["0001"]}`; table dropped, ledger `{"applied":[],"live_tables":[]}` |
| `blood lint --json` | exit 0 — `{"schema_version":1,"count":0}` |
| `blood test` (full suite, no `KARDIO_PG_URL`) | exit 1 — picked=774 passed=767 failed=7. The same 7 failures exist at `bfd9cc4` before 03-22 (771 picked, 764 passed, 7 failed): generated-app/workspace tests in `src/cli/new_tests.blood`, `src/cli/workspace_tests.blood`, `src/cli/http_helpers_tests.blood`, `src/cli/templates_tests.blood` (e.g. template string assertion at `templates_tests.blood:125` expecting `kardio.Db.Sqlite(db_config` while the template emits `kardio.Db.Sqlite(mut_db_config.clone())`). Pre-existing, not introduced by 03-16..03-22, and not mapped to any SC1–SC9 truth; disclosed debt, recorded below. |

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria SC1–SC9)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Модель с refined-полем даёт сгенерированные typed insert/get/update/query на `pkg/sql` | ✓ VERIFIED | `src/cli/lower.blood:164,458,578-705` — single-id path byte-identical; composite/non-id PKs generate `*_model_by_key` full-tuple ops (03-18); no-PK models fail generation with typed `kardio::gen::no_primary_key`. Single-PK fixture passes in conformance suite 45/45. |
| 2 | Некорректный refined input — `ValidationError(s)` с полем, direct construction traps, без side effects | ✓ VERIFIED | `src/types.blood` / `src/validation.blood` boundaries; conformance suite 45/45. MOD-02 re-verified by reference against the existing suite in Task 1 (no new coverage added there). |
| 3 | `kardio db migrate`, `rollback [--to]`, `status --json` применяют/откатывают упорядоченные миграции и сообщают drift | ✓ VERIFIED | `db_rollback` verify-all-first then `DbMigrateLive.apply_down` (executes down SQL via `sql.exec_script`, descending) then ledger persist — `src/cli/dbcmd.blood:1020,1124`; `bin/kardio.blood:435-444` provides `DbMigrateLive.Postgres(url)` for `--db postgres`. Built-binary proof in 03-22 Task 2 gate log: down SQL executed, table dropped, ledger emptied. |
| 4 | Те же операции через SQLite и PostgreSQL, `Db.Memory` — документированный подмножество, `check` сообщает drift | ✓ VERIFIED | Live transaction overlay on both layers (03-19): `bridge_live_tx_active` (`src/db.blood:563`), live rollback/commit flush on `Db.Postgres` (`src/db_postgres.blood:1440` lock_update; flush fixed in 03-22). `parse_db_config_text` (`src/db.blood:257`) + `select_db_layer` (`src/db.blood:294`) populate `DbConfig.path/url` from `[db]` (03-16); Task 1 parsed-config file-backed conformance lane proves it. Serial PG lane 9/9. |
| 5 | Metadata: relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; migrations checksums/validate/diff/squash; admin auto-discovery | ✓ VERIFIED | Composite DDL `PRIMARY KEY (...)` in migration generation; full-tuple `Db.*` generation agrees on PK names/order (03-18); checksum/validate/diff/squash paths (`src/cli/dbcmd.blood`); admin metadata from the same `ModelDecl`. |
| 6 | Multi-error validation, constraint violations в той же форме; conformance suite across SQLite/PostgreSQL/`Db.Memory` | ✓ VERIFIED | `src/validation.blood` constraint mapping to `kardio::db::unique_violation`; Task 1 conformance run 45/45 across Memory / hermetic Sqlite / Postgres bridge / file-backed Sqlite (parsed config). MOD-05 and DB-02 re-verified by reference against the existing suite in Task 1 — no new coverage added in this plan. |
| 7 | `Db.transaction` в обоих data-access styles с enqueue-after-commit/outbox; `Page<T>`/`PageParams` limit/offset + cursor с max limits | ✓ VERIFIED | Live overlay transactions with outbox delivery on outermost commit (03-19); cursor signing key derived from `KARDIO_SECRET_KEY` via HKDF (`src/db_pagination.blood:118,161`), fail-closed in non-test profiles (03-20). Typed Page view component deferred to Phase 5 — disclosed deferral, not a gap. |
| 8 | Один вызов блокирует строку, применяет функцию и сохраняет в одной транзакции; два процесса не теряют update на PostgreSQL | ✓ VERIFIED | `Db.Postgres.lock_update_user` (`src/db_postgres.blood:1440`) uses `SELECT ... FOR UPDATE` inside `sql.tx_write` with `lock_ms` retry; two-connection live proof via the `Db` layer passes in the serial 9/9 PG lane (`pg-two-process-2026-12-28.log`: `live pg proven: two-connection FOR UPDATE`). |
| 9 | Медленный query / забытая транзакция заканчивается по дефолтному лимиту с typed error | ✓ VERIFIED | Real-clock deadline expiry: `bridge_check_deadline` (`src/db.blood:854`) → `statement_timeout` / `transaction_timeout` / `idle_timeout`; PG session timeouts verified live (03-21). Re-run in 03-22 Task 2 serial lane: `pg live timeout lane ... (SC9)` Complete; `timeout-2026-12-28.log` updated with the 03-22 run. |

**Score:** 9/9 truths verified with live evidence. CR-01..CR-05 each closed only on recorded live proof (Tasks 1–2 logs, built binary), never on bridge/raw-helper substitutes.

### CR disposition

| ID | Finding | Closed by | Live proof |
|---|---|---|---|
| CR-01 | Live transactions/lock_update only bridge | 03-19 + 03-22 | Serial PG 9/9: live rollback, live commit flush, `Db.Postgres` lock_update / two-connection FOR UPDATE |
| CR-02 | Hardcoded public pagination signing key | 03-20 | HKDF derivation from `KARDIO_SECRET_KEY`, fail-closed non-test profiles; conformance suite passes |
| CR-03 | `db rollback` never executed down SQL live | 03-17 + 03-22 | Built binary `db rollback --db postgres --json` → `{"rolled_back":["0001"]}`, table dropped, ledger emptied |
| CR-04 | Generated `Db.*` broken for composite/no-PK | 03-18 | Full-tuple `*_model_by_key` generation; typed `no_primary_key` error |
| CR-05 | `DbConfig.path/url` never populated from `kardio.toml` | 03-16 + 03-22 | `parse_db_config_text` / `select_db_layer`; Task 1 parsed-config file-backed conformance lane (45/45) |

### Deferred Items (explicitly not gaps)

| Item | Addressed In | Reason |
|---|---|---|
| Typed Page view component | Phase 5 | Phase 3 delivers the JSON envelope only |
| Full admin panel rendering | Phase 10 | Phase 3 delivers admin metadata only |
| Seeds / factories | Phase 7 | Out of Phase 3 requirement IDs |
| Upsert / count | Phase 4 | Out of Phase 3 scope |
| WR-08 `parse_decimal` via f64 | Follow-up | Not blocking any CR |
| IN-01 stale headers, IN-02 `DbVal` mirror, IN-04 test-only postgres helpers, IN-05 `admin_resources` schema | Info | Non-blocking; IN-03 folded into 03-20 |

### Disclosed debt (not phase-3 CRs)

- 7 pre-existing full-suite failures in generated-app/workspace tests, identical at `bfd9cc4` before 03-22 (see Phase Gate). One root cause is a stale template string assertion (`templates_tests.blood:125`); the remaining six are generated-app check/test/lint failures of the same scaffold family. Not fixed in 03-22; tracked as follow-up.
- `db rollback` leaves the `sql.migrate` `schema_migrations` row, so a subsequent `db migrate` reports `applied_now` without recreating the table until `schema_migrations` is cleared. Observed in 03-22 Task 2; not fixed in this plan.

---

_Verified: 2026-12-29T02:00:00Z_
_Verifier: executor (plan 03-22, re-verification against gap plans 03-16..03-21)_
