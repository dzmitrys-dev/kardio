---
phase: 03-models-migrations-and-database
verified: 2026-12-28T18:00:00Z
status: gaps_found
score: 3/9 must-haves verified
covered_files: [".planning/phases/03-models-migrations-and-database/03-01-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-01-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-02-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-02-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-03-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-03-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-04-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-04-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-05-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-05-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-06-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-06-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-07-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-07-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-08-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-08-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-09-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-09-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-10-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-10-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-11-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-11-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-12-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-12-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-13-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-13-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-14-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-14-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-15-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-15-SUMMARY.md", "bin/kardio.blood", "package.blood", "src/cli/admin.blood", "src/cli/dbcmd.blood", "src/cli/gen.blood", "src/cli/lower.blood", "src/cli/map.blood", "src/cli/project.blood", "src/db.blood", "src/db_outbox.blood", "src/db_pagination.blood", "src/db_postgres.blood", "src/db_sqlite.blood", "src/db_types.blood", "src/effects.blood", "src/types.blood", "src/validation.blood", "tests/conformance/conformance_tests.blood", "tests/conformance/pg_conformance_tests.blood"]
covered_digest: "v4:sha256:590a4624b8d92ff21bc28539221bb2e6c5ceb12ad1963319de40c5bb99e103f9"
behavior_unverified: 1
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 9/9
  gaps_closed: []
  gaps_remaining:
    - "CR-01: live transactions/lock_update on bridge only while CRUD goes live"
    - "CR-02: hardcoded public pagination signing key"
    - "CR-03: db rollback never executes down SQL live"
    - "CR-04: generated Db.* broken for composite/no-PK models"
    - "CR-05: DbConfig.path/url never populated from kardio.toml"
  regressions: []
gaps:
  - truth: "SC3: kardio db rollback reverts ordered migrations on the live database"
    status: failed
    reason: "db_rollback verifies down checksums and persists ledger only; never executes down SQL via DbMigrateLive/sql.migrate"
    artifacts:
      - path: "src/cli/dbcmd.blood"
        issue: "db_rollback at :830-955 ends with db_save_ledger only; no live down lane"
      - path: "bin/kardio.blood"
        issue: "rollback arm :430-447 calls only db_rollback, unlike migrate which calls DbMigrateLive.apply_pending"
    missing:
      - "Live rollback lane executing verified down SQL in reverse order through sql.Db before persisting ledger, or explicit typed failure when live lane configured"
  - truth: "SC4/SC7: same model operations through SQLite/PostgreSQL layers with Db.transaction and outbox; Db.Memory parity"
    status: failed
    reason: "Live CRUD opens fresh sql.sqlite.Open/sql.pg.Pooled per call (autocommit) while begin/commit/rollback/savepoint/enqueue_outbox and lock_update delegate only to in-memory BridgeState; CR-05 also makes live lanes unreachable from kardio.toml"
    artifacts:
      - path: "src/db_sqlite.blood"
        issue: "insert/get/update/delete/query live at :511-769; begin_transaction/commit/rollback/lock_update bridge-only at :790-831"
      - path: "src/db_postgres.blood"
        issue: "insert/get/update/delete/query live at :349-655; begin_transaction/commit/rollback/lock_update bridge-only at :676-717"
      - path: "src/db.blood"
        issue: "parse_db_config_text :130-145 sets only timeouts; path/url left .None"
    missing:
      - "Live transaction handle held in layer state routing CRUD through it; rollback must undo live writes"
      - "Parse driver/url/path from [db] into DbConfig.path/url and select live layers from config"
  - truth: "SC8/DX-02: one call locks a row, applies function and saves in one transaction; two processes never lose an update"
    status: failed
    reason: "Db.Postgres.lock_update_user calls bridge-only lock_update_with_state; two-connection live proof uses raw sql.pg.Pooled + postgres_live_* helpers, not the Db layer; retry is 3 immediate attempts ignoring lock_ms (WR-10)"
    artifacts:
      - path: "src/db_postgres.blood"
        issue: "lock_update_user :712-717 delegates to lock_update_with_state"
      - path: "src/db.blood"
        issue: "lock_update_with_state :546-591 retries 3 immediate attempts, no lock_ms/elapsed check"
      - path: "tests/conformance/pg_conformance_tests.blood"
        issue: "two-connection test :64-140 uses sql.pg.Pooled + postgres_select_for_update_template/postgres_live_*, never Db.lock_update_user"
    missing:
      - "Live lock_update via SELECT ... FOR UPDATE inside sql.tx_write through Db.Postgres layer"
      - "Retry bounded by config.lock_ms"
  - truth: "SC5/SC1: metadata supports composite keys and generated operations work for them"
    status: failed
    reason: "Generated Db.get_/update_/delete_ key by keys[0] only; _decode builds struct with id + non_pk only, so composite-PK model generates non-compiling code; migration DDL composite works but generated ops do not"
    artifacts:
      - path: "src/cli/lower.blood"
        issue: "lower_db_ops :631-810 uses keys[0].name for get/update/delete and _decode(id, values) with non_pk only"
    missing:
      - "Generated Db.* keyed by full PK tuple, or typed generation error for composite/no-PK models"
  - truth: "SC7: Page/PageParams cursor integrity via server-only signing key"
    status: failed
    reason: "pagination_signing_key() returns public constant [0x4bu8; 32] used by every production path"
    artifacts:
      - path: "src/db_pagination.blood"
        issue: "pagination_signing_key :86-88 returns constant; call sites db_sqlite.blood:654, db_postgres.blood:516, effects.blood:276, cli/lower.blood:618,809,823"
    missing:
      - "Derive signing key from configured secret at layer construction; fail closed in production"
behavior_unverified_items:
  - truth: "SC9: slow query / forgotten transaction ends at default limit with typed error on live lanes"
    test: "Run a slow query and a forgotten transaction against live Db.Sqlite/Db.Postgres and observe typed DbError"
    expected: "Statement/lock/idle/transaction expiry ends with typed DbError kind, never hang"
    why_human: "run_statement only takes synthetic elapsed_ms (src/db_tests.blood:148-165); no live slow-query path exercised; presence of defaults (src/db.blood:42-46, validate_db_config_prod :150-167) does not prove live expiry"
human_verification: []
---

# Phase 03: Models, Migrations, and Database — Verification Report

**Phase Goal:** Models combine refinement types and `kardio.Table` mapping over Blood's `pkg/sql` primitives into generated typed SQL operations, shared ordered migrations, relations/constraints, transactions/outbox, pagination, seeds/factories, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Verified:** 2026-12-28T18:00:00Z
**Status:** gaps_found
**Re-verification:** Да — предыдущий `03-VERIFICATION.md` (executor, plan 03-15, `passed`, 9/9) независимо перепроверен. Заявленный 9/9 не подтверждён: hermetic/bridge lane работает, live lane не выполняет транзакции, `lock_update` и rollback, а конфигурация не выбирает live lane. Отчёт `03-REVIEW.md` (5 Critical, 12 Warning, 5 Info) перепроверен по коду; все 5 Critical открыты в `03-REVIEW-DISPOSITION.md` (`disposition: open`).

## Phase Gate (запущено верификатором)

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood test` (без `KARDIO_PG_URL`) | exit 0 — `picked=733 executed=511 passed=733 failed=0 skipped=0 refused=0 cached=222` |
| `blood test --json tests/conformance/pg_conformance_tests.blood` (`KARDIO_PG_URL=postgres://postgres:postgres@127.0.0.1:5433/postgres?sslmode=disable`) | exit 0 — `picked=3 passed=3 failed=0` (см. оговорку про raw `sql.pg.Pooled` ниже) |
| `blood lint --json` | exit 0 — `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |
| `blood build kardio.cli.main -o /tmp/opencode/kardio-verify-bin` | exit 0 — `ok: built kardio.cli.main` (бинарность `db rollback` не доказывает live down SQL — см. CR-03) |

Gate evidence из `.planning/gate-evidence/03/` (`proof-sql-2026-12-28.md`, `pg-live-2026-12-28.log`, `pg-two-process-2026-12-28.log`, `conformance-2026-12-28.log`, `db-binary.log`) использована как контекст, но не как доказательство: live PG тест перепродвинут верификатором и прошёл, однако он покрывает raw helpers, а не `Db` layer.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria SC1–SC9)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Модель с refined-полем даёт сгенерированные typed insert/get/update/query на `pkg/sql` | ✓ VERIFIED (только single-PK) | `src/cli/lower.blood:445` `lower_db_ops`; single-PK fixture проходит в `blood test` 733/733. Composite-PK — см. CR-04 / gap SC5. |
| 2 | Некорректный refined input — `ValidationError(s)` с полем, direct construction traps, без side effects | ✓ VERIFIED | `src/types.blood:9,20` `ValidationError`/`ValidationErrors`; `src/validation.blood:4,22,33` parse boundaries + aggregate; `fail_if_errors` перед side effects; тесты проходят. Patch hint в `kardio check --json` для validation failures отдельно не доказан — warning, не blocker. |
| 3 | `kardio db migrate`, `rollback [--to]`, `status --json` применяют/откатывают упорядоченные миграции и сообщают drift | ✗ FAILED | `migrate` live через `DbMigrateLive.apply_pending` (`src/cli/dbcmd.blood:692`, `bin/kardio.blood:385,403`) и drift `ok: drift.is_empty()` (`src/cli/dbcmd.blood:970`) работают. `db_rollback` (`src/cli/dbcmd.blood:830-955`) только проверяет checksum down-файлов и сохраняет ledger — live down SQL не выполняется (CR-03). |
| 4 | Те же операции через SQLite и PostgreSQL, `Db.Memory` — документированный подмножество, `check` сообщает drift | ✗ FAILED | Live CRUD работает: `Db.Sqlite` через `sql.sqlite.Open`, `Db.Postgres` через `sql.pg.Pooled` (перепроверен live PG тест 3/3). Но `Db.transaction`/`lock_update`/outbox на live — только bridge (`src/db_sqlite.blood:790-831`, `src/db_postgres.blood:676-717`), а `DbConfig.path`/`url` не парсятся из `kardio.toml` (CR-01, CR-05). |
| 5 | Metadata: relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; migrations checksums/validate/diff/squash; admin auto-discovery | ⚠️ PARTIAL / ✗ FAILED (generated ops) | Migration DDL composite `PRIMARY KEY (...)` (`src/cli/gen.blood:348`); admin metadata из того же `ModelDecl` (`src/cli/admin.blood:106`, `src/cli/map.blood:411-441`). Сгенерированные `Db.*` для composite PK ломаются (`src/cli/lower.blood:631-810`, CR-04); `db diff` `changed` недостижим из бинаря (WR-06). |
| 6 | Multi-error validation, constraint violations в той же форме; conformance suite across SQLite/PostgreSQL/`Db.Memory` | ✓ VERIFIED (hermetic/bridge subset) | `src/validation.blood:82-91` `constraint_to_validation_error` → `kardio::db::unique_violation`; conformance в `tests/conformance/conformance_tests.blood` (перепроверен, 733/733). Live outbox/transaction conformance на bridge — см. SC4/SC7. |
| 7 | `Db.transaction` в обоих data-access styles с enqueue-after-commit/outbox; `Page<T>`/`PageParams` limit/offset + cursor с max limits | ✗ FAILED | Bridge outbox работает (`src/db.blood:475-520` `bridge_enqueue_outbox`, dedupe pending+delivered). Live транзакции/outbox — bridge only (CR-01). Cursor signing key — публичная константа (CR-02, `src/db_pagination.blood:86-88`). Typed Page view component отложен в Phase 5 — disclosed deferral, не blocker сам по себе. |
| 8 | Один вызов блокирует строку, применяет функцию и сохраняет в одной транзакции; два процесса не теряют update на PostgreSQL | ✗ FAILED | `Db.Postgres.lock_update_user` (`src/db_postgres.blood:712-717`) → bridge-only `lock_update_with_state` (`src/db.blood:546-591`, 3 немедленные попытки, `lock_ms` не читается, WR-10). Two-connection proof (`tests/conformance/pg_conformance_tests.blood:64-140`) использует raw `sql.pg.Pooled` и `postgres_live_*`, не `Db` layer. |
| 9 | Медленный query / забытая транзакция заканчивается по дефолтному лимиту с typed error | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | Дефолты `src/db.blood:42-46`; `validate_db_config_prod` отклоняет 0 (`src/db.blood:150-167`); typed `lock_timeout` (`src/db.blood:550`). Но `run_statement(elapsed_ms)` — только синтетический параметр в `src/db_tests.blood:148-165`; live expiry не упражнён. |

**Score:** 3/9 truths strictly verified (SC1 single-PK, SC2, SC6 hermetic/bridge). Остальные — failed или present-behavior-unverified. Предыдущий 9/9 был ошибочным: он принимал bridge/raw-helper доказательства за live `Db` layer.

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | Typed Page view component | Phase 5 | CONTEXT.md Discretion; `03-12-PLAN.md` truth 5 — Phase 3 delivers JSON envelope only |
| 2 | Full admin panel rendering | Phase 10 | `docs/SPEC.md` §4.12, `03-14-PLAN.md` truth 3 — metadata only in Phase 3 |

Seeds/factories (`DB-05`) не входят в 15 requirement ID фазы и не покрыты ни одним планом 03-01..03-15: dispatch `db seed` не найден в `bin/kardio.blood`/`src/cli/dbcmd.blood`/`src/cli/args.blood`. Цель фазы упоминает seeds/factories, но ROADMAP SC1–SC9 их не требуют — зафиксировано как недоказанный элемент цели, не как gap requirement ID.

### Critical из 03-REVIEW.md — оценка против must-haves

| ID | Finding | Undermines truth? | Evidence |
|---|---|---|---|
| CR-01 | Live transactions/`lock_update` только bridge, CRUD live | **Да — SC4, SC7, SC8** | `src/db_sqlite.blood:790-831`, `src/db_postgres.blood:676-717` vs live CRUD `:511-769` / `:349-655` |
| CR-02 | Hardcoded public pagination signing key `[0x4bu8; 32]` | **Да — SC7** | `src/db_pagination.blood:86-88`; все production call sites перечислены выше |
| CR-03 | `kardio db rollback` не выполняет down SQL live | **Да — SC3, MIG-01** | `src/cli/dbcmd.blood:830-955`; `bin/kardio.blood:430-447` |
| CR-04 | Generated `Db.*` broken for composite/no-PK | **Да — SC1, SC5, MOD-03/MOD-04** | `src/cli/lower.blood:163-177,631-810` (`keys[0]`, `_decode(id, …)`) |
| CR-05 | `DbConfig.path`/`url` не парсятся из `kardio.toml` | **Да — SC4, DB-01** | `src/db.blood:130-145`, `src/cli/project.blood:1592-1612`; template `templates/kardio.toml:54-56` |
| WR-01..WR-12 | `query_user`/`user_count` глотают `sql.Error`; `ensure_model_table` из первого caller; unescaped DDL; Int/Real cursor after-test; unframed `\0` payload; `db diff` `changed` unreachable; lexicographic ordering; `parse_decimal` via `f64`; `db_squash` без separator; `lock_update` 3 attempts; `columns[0]` trap; SQLite `users` без `IF NOT EXISTS` | Warning — не все блокеры, но WR-06, WR-10 усиливают CR-04/CR-01 | Файлы/строки — `03-REVIEW.md` WR-01..WR-12; disposition `open` |
| IN-01..IN-05 | Stale headers, `DbVal` test-only, double signature verify, test-only SQL helpers, `admin_resources` вне `schemas/map.schema.json` | Info | `03-REVIEW.md` IN-01..IN-05 |

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/cli/lower.blood` | `lower_db_ops` typed generated ops | ⚠️ PARTIAL | single-PK works; composite broken (CR-04) |
| `src/db.blood` | bridge, transaction, outbox, lock-update | ⚠️ PARTIAL | bridge only; live layers delegate to it (CR-01) |
| `src/db_sqlite.blood` / `src/db_postgres.blood` | live SQLite/PG layers | ⚠️ PARTIAL | live CRUD works; transaction/lock bridge-only |
| `src/db_pagination.blood` | `Page`/`PageParams`, signed cursor | ✗ STUB-adjacent | signing key constant (CR-02) |
| `src/cli/dbcmd.blood` | `db migrate\|rollback\|status\|validate\|diff\|squash` | ⚠️ PARTIAL | migrate live; rollback ledger-only (CR-03) |
| `src/cli/admin.blood` | admin metadata from `ModelDecl` | ✓ VERIFIED | metadata only; UI deferred Phase 10 |
| `tests/conformance/pg_conformance_tests.blood` | live two-connection proof | ⚠️ PARTIAL | raw helpers, not `Db` layer |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `src/cli/lower.blood` | `kardio.Db`/`DbModel` | `lower_db_ops` delegation | ⚠️ PARTIAL | single-PK only |
| `src/db_sqlite.blood`/`src/db_postgres.blood` | live `sql.sqlite`/`sql.pg` | per-call `Open`/`Pooled` in CRUD | ✓ WIRED | but transaction/lock bypass live |
| `src/db_sqlite.blood`/`src/db_postgres.blood` | `src/db.blood` bridge | `bridge_*` for tx/lock | ⚠️ PARTIAL | bridge is not live transaction |
| `src/cli/project.blood` | `src/db.blood` `DbConfig` | `parse_db_config` | ✗ NOT_WIRED | `path`/`url` never set (CR-05) |
| `bin/kardio.blood` | `src/cli/dbcmd.blood` rollback | `db_rollback` | ✗ NOT_WIRED (live) | no `DbMigrateLive` down lane (CR-03) |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| `blood check` | `blood check` | exit 0, `ok: check` | ✓ PASS |
| `blood lint --json` | `blood lint --json` | exit 0, `count:0` | ✓ PASS |
| Full suite | `blood test` | exit 0, 733/733 | ✓ PASS (hermetic) |
| Live PG conformance | `KARDIO_PG_URL=… blood test --json tests/conformance/pg_conformance_tests.blood` | exit 0, 3/3 | ✓ PASS (raw helpers, not `Db` layer) |
| Live `Db` transaction rollback | no such test (bridge only) | — | ✗ FAIL (CR-01) |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| MOD-01 | 03-01, 03-02, 03-07, 03-11, 03-12, 03-15 | refined + `kardio.Table` mapping, generated SQL ops | ⚠️ PARTIAL | single-PK works; composite generated ops broken (CR-04); live config unreachable (CR-05) |
| MOD-02 | 03-01, 03-12, 03-15 | validation boundary, traps, no side effects | ✓ SATISFIED | `src/validation.blood`, `src/types.blood`, tests 733/733 |
| MOD-03 | 03-02, 03-06, 03-12, 03-15 | generated per-model insert/get/update/query | ⚠️ PARTIAL | single-PK; composite broken (CR-04) |
| MOD-04 | 03-02, 03-09, 03-14, 03-15 | relations/FK, indexes, defaults, timestamps, enums, JSON, arrays, composite keys | ⚠️ PARTIAL | migration DDL composite works; generated ops + `db diff changed` broken |
| MOD-05 | 03-01, 03-05, 03-08, 03-10, 03-15 | multi-error validation, constraint mapping | ✓ SATISFIED (hermetic/bridge) | `src/validation.blood:82-91`, conformance |
| MOD-06 | 03-04, 03-09, 03-13, 03-15 | typed DSL/generator, checksums, validate/diff/squash, destructive warnings | ⚠️ PARTIAL | rollback live missing (CR-03); `db diff` changed unreachable (WR-06) |
| MOD-07 | 03-05, 03-08, 03-11, 03-15 | conformance suite across SQLite/PG/`Db.Memory` | ⚠️ PARTIAL | hermetic/bridge + raw live helpers; live `Db` transaction/lock not covered |
| DB-01 | 03-03, 03-07, 03-11, 03-15 | SQLite/PG layers, refinements before side effects, typed ops | ⚠️ PARTIAL | live CRUD yes; transaction/lock bridge-only (CR-01); config (CR-05) |
| DB-02 | 03-02, 03-06, 03-12, 03-14, 03-15 | `Db.Memory` deterministic parity | ✓ SATISFIED | `src/effects.blood`, tests 733/733 |
| DB-03 | 03-03, 03-08, 03-11, 03-15 | `kardio.Db.transaction`, outbox | ✗ BLOCKED (live) | bridge only; live CRUD autocommits (CR-01) |
| DB-04 | 03-05, 03-10, 03-12, 03-15 | `Page<T>`/`PageParams`, max limit, cursor | ⚠️ PARTIAL | numeric sort works; signing key public (CR-02); view deferred Phase 5 |
| DB-06 | 03-03, 03-10, 03-11, 03-15 | timeouts with safe defaults, typed error | ⚠️ PARTIAL | defaults + prod 0 rejection; `run_statement` synthetic only (behavior_unverified) |
| MIG-01 | 03-04, 03-07, 03-09, 03-13, 03-15 | ordered migrations, `migrate\|rollback\|status` | ✗ BLOCKED (rollback live) | `db_rollback` ledger-only (CR-03) |
| MIG-02 | 03-04, 03-09, 03-13, 03-15 | `kardio check` verifies migrations vs models | ✓ SATISFIED | drift `ok: drift.is_empty()`, exit 1 (`src/cli/dbcmd.blood:970,980`) |
| DX-02 | 03-03, 03-08, 03-11, 03-15 | one call lock+apply+save, two processes no lost update | ✗ BLOCKED (live `Db` layer) | bridge-only `lock_update`; proof uses raw helpers (CR-01, WR-10) |

Все 15 requirement ID фазы учтены; ни один не пропущен.

### Anti-Patterns Found

См. `03-REVIEW.md`: 5 Critical, 12 Warning, 5 Info — все `open` в `03-REVIEW-DISPOSITION.md`. Debt markers `TBD`/`FIXME`/`XXX` в фазовых файлах не обнаружены отдельным поиском; блокеры — Critical выше.

### Human Verification Required

Нет отдельной human verification при статусе `gaps_found` — блокеры доказуемы кодом. Один `behavior_unverified` (SC9, live timeout expiry) сохранён в frontmatter `behavior_unverified_items` для последующей проверки после исправления CR-01.

### Gaps Summary

Phase 3 не достигла цели в live lane: hermetic/bridge доказательства (733/733, live PG raw-helper тест 3/3) не эквивалентны работе `Db.Sqlite`/`Db.Postgres` layer, `kardio db rollback` и generated composite-PK ops. Исправление требует: live transaction handle в layer state (CR-01), парсинг `path`/`url` из `kardio.toml` (CR-05), live down lane для rollback (CR-03), серверный signing key (CR-02) и full-tuple PK generation (CR-04). До этого `passed` / 9/9 заявлять нельзя.

---

_Verified: 2026-12-28T18:00:00Z_
_Verifier: gsd-verifier (независимая перепроверка, не executor)_
