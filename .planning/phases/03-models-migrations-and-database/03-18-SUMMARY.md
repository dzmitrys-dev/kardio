---
phase: 03-models-migrations-and-database
plan: 18
status: complete
subsystem: codegen / database
tags: [CR-04, composite primary key, DbModel, lower_db_ops, no-PK, full-tuple, MOD-03, MOD-04]
dependency_graph:
  requires:
    - phase: 03-15
      provides: live DbMigrateLive / DbModel dialect layers
  provides:
    - full-tuple Db.* generation for composite and single non-id PK models via *_model_by_key DbModel methods
    - typed kardio::gen::no_primary_key generation error naming the model
    - proof that composite migration DDL and generated Db.* agree on PK names and order
  affects:
    - src/cli/lower.blood lower_db_ops / lower_primary_keys
    - src/effects.blood DbModel service face
    - src/db.blood, src/db_sqlite.blood, src/db_postgres.blood keyed lanes
tech_stack:
  added: []
  patterns:
    - "single id:u64 PK path byte-identical; every other PK shape goes through a full-tuple *_by_key DbModel API with values in declaration order"
    - "no-PK models fail generation with a typed CliError (kardio::gen::no_primary_key), never a fields[0] fallback or keys[0] trap"
key_files:
  created: []
  modified:
    - src/cli/lower.blood
    - src/cli/lower_tests.blood
    - src/cli/gen.blood
    - src/cli/gen_tests.blood
    - src/cli/diagnostics.blood
    - src/cli/errors.blood
    - src/db.blood
    - src/db_sqlite.blood
    - src/db_postgres.blood
    - src/effects.blood
decisions:
  - "Task 1 (checkpoint:decision, auto-selected full-tuple): generate Db.* keyed by the full PK tuple instead of a typed error for composite models; feasibility confirmed because DbModel could be extended with *_model_by_key methods (columns/key_columns/key_values) in Memory, Sqlite and Postgres lanes without changing the single-u64 API. No-PK models still fail with a typed error."
  - "Task 2: lower_db_ops now fails { CliError }; models with exactly one u64 `id` PK keep the existing insert_model/get_model/update_model/delete_model/query_model_page path unchanged, all other PK shapes use lower_keyed_db_ops with _decode(values) over every field in declaration order."
  - "Task 3: composite DDL (gen_migration_content_for) and generated ops both take PK names/order from declaration order, so the OrderLine test asserts PRIMARY KEY (order_id, line_no) matches the by-key calls and decode indices."
requirements-completed: [MOD-03, MOD-04, MOD-01]
coverage:
  - id: C1
    description: "Composite-PK models generate compiling Db.* keyed by the full PK tuple"
    requirement: MOD-03
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lower_db_ops keys composite primary keys by the full tuple"
        status: pass
    human_judgment: false
  - id: C2
    description: "No-PK models fail generation with a typed error naming the model"
    requirement: MOD-04
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lower_db_ops fails with a typed error for a no-PK model"
        status: pass
    human_judgment: false
  - id: C3
    description: "Single-PK fixtures generate unchanged output"
    requirement: MOD-01
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lower_db_ops delegates non-User models to DbModel with encode/decode"
        status: pass
    human_judgment: false
  - id: C4
    description: "Composite migration DDL and generated Db.* agree on PK names and order"
    requirement: MOD-04
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#composite DDL and generated Db.* ops agree on PK names and order"
        status: pass
    human_judgment: false
actuals:
  tokens: 14859
  tasks: 3
  commits: 2
  plan_head_before: 720c549
  plan_head_after: 6be063c
duration: 36 min
completed: 2026-12-28T19:05:18Z
status: complete
---

# Phase 3 Plan 18: Composite-PK and No-PK Db.* Generation Summary

**Composite-PK and single non-`id` models now generate compiling `Db.*` keyed by the full PK tuple, no-PK models fail generation with a typed error naming the model, and composite migration DDL agrees with generated ops on PK order (CR-04 closed).**

## Performance

- **Duration:** 36 min
- **Started:** 2026-12-28T18:29:32Z
- **Completed:** 2026-12-28T19:05:18Z
- **Tasks:** 3
- **Files modified:** 10

## Accomplishments

- Extended `DbModel` with tuple-keyed methods `insert_model_by_key` / `get_model_by_key` / `update_model_by_key` / `delete_model_by_key` / `query_model_page_by_key` in `Db.Memory`, `Db.Sqlite` and `Db.Postgres` (bridge helpers `bridge_model_*_by_key`, `model_key_id`, `bridge_model_key_matches` in `src/db.blood`; keyed SQL templates and live helpers in `src/db_sqlite.blood` / `src/db_postgres.blood`). Values carry every field in declaration order; the key is the full PK tuple.
- Reworked `lower_db_ops` (now `fails { CliError }`): removed the `fields[0]` fallback in `lower_primary_keys`; no-PK models fail with `kardio::gen::no_primary_key` naming the model; models with exactly one `id: u64` PK keep the existing `id`-keyed output unchanged; all other PK shapes use `lower_keyed_db_ops`, whose `_decode(values)` rebuilds the struct from every field and whose `get`/`update`/`delete` build a bound `key_values` Vec from the full tuple.
- Added tests: strengthened composite assertions (by-key calls, decode indices, no `get_model`/`delete_model`), a single non-`id` PK test, a no-PK typed-error test, and a Task 3 test asserting composite DDL `PRIMARY KEY (order_id, line_no)` matches generated by-key calls and decode order in both dialects.

## Task Commits

1. **Task 1: Decision — full-tuple generation (auto-selected)** - no separate commit; decision recorded in Task 2 commit and this SUMMARY.
2. **Task 2: Full-tuple `lower_db_ops` + `*_model_by_key` DbModel lanes** - `7fa9d9c` (feat)
3. **Task 3: Composite DDL / generated ops agreement test** - `6be063c` (feat)

**Plan metadata:** (this SUMMARY commit)

## Files Created/Modified

- `src/cli/lower.blood` - `lower_primary_keys` no fallback, `lower_no_pk_error`, `lower_keyed_db_ops`, `lower_db_ops` branching and `fails { CliError }`.
- `src/cli/lower_tests.blood` - composite, single non-`id` and no-PK tests; `lower_db_ops` call sites use `?`.
- `src/cli/gen.blood`, `src/cli/diagnostics.blood` - `lower_db_ops(...)` call sites now propagate `CliError` with `?`.
- `src/cli/errors.blood` - `CODE_GEN_NO_PRIMARY_KEY = "kardio::gen::no_primary_key"`.
- `src/effects.blood` - `DbModel` `*_by_key` methods and `Db.Memory` implementations.
- `src/db.blood` - `model_key_id`, `bridge_model_key_matches`, `bridge_model_*_by_key`.
- `src/db_sqlite.blood`, `src/db_postgres.blood` - keyed table ensure, SQL templates, live `*_by_key` helpers and layer methods.
- `src/cli/gen_tests.blood` - composite DDL / generated ops agreement test.

## Decisions Made

- Full-tuple (auto-selected) over typed-error for composite models: `DbModel` tuple API is feasible in all three lanes, so composite models work end-to-end like single-PK models. No-PK models get the typed error, since there is no key to generate against.
- Single `id: u64` path kept byte-identical (existing fixtures and the `ModelTable { pk_column: "id", columns: [...] }` shape unchanged); only non-`id` and composite shapes take the keyed path.
- Docs impact: none — no CLI command, flag, exit code or output shape changed; migration DDL unchanged. `docs/CLI.md`, `README.md`, `templates/SKILLS.md`, `site/src/data/status.ts` and schemas need no change. `STATE.md`/`ROADMAP.md` were not updated (orchestrator-owned per dispatch).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed `catch` arm pattern and `str` `+` in the no-PK test**
- **Found during:** Task 2 (`blood check`)
- **Issue:** `catch { CliError(e) => e }` was rejected (catch arms must name the error type) and `code + "|" + message` was rejected (`str` has no `+`).
- **Fix:** `catch { CliError { code, message, .. } => "${code}|${message}" }`.
- **Files modified:** `src/cli/lower_tests.blood`
- **Verification:** `blood check` ok; lower tests 12/12.
- **Committed in:** `7fa9d9c` (part of Task 2 commit)

**2. [Rule 1 - Bug] Fixed decode assertion expectations**
- **Found during:** Task 2 (composite test failure at `lower_tests.blood:262`)
- **Issue:** Test expected `order_id: match values[0]` but generated decode emits `let order_id: u64 = match values[0]`.
- **Fix:** Asserted the actual generated declaration form.
- **Files modified:** `src/cli/lower_tests.blood`
- **Verification:** lower tests 12/12.
- **Committed in:** `7fa9d9c` (part of Task 2 commit)

**3. [Rule 1 - Bug] Removed needless `.clone()` calls flagged by `blood lint`**
- **Found during:** Task 2 (`blood lint --json` count 6)
- **Issue:** `bridge_model_key_matches(row.clone(), ...)`, `s.models[i].clone()` and `model_key_id(record.vals.clone())` passed copies to read-borrow parameters.
- **Fix:** Dropped the clones in `src/db.blood`, `src/effects.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`, `src/cli/lower.blood`.
- **Files modified:** `src/db.blood`, `src/effects.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`, `src/cli/lower.blood`
- **Verification:** `blood lint --json` count 0.
- **Committed in:** `7fa9d9c` (part of Task 2 commit)

---

**Total deviations:** 3 auto-fixed (3 bugs)
**Impact on plan:** All auto-fixes necessary for compilation/test/lint correctness; no scope change. No auth gates. No stubs introduced.

## Issues Encountered

None beyond the deviations above. Final verification: `blood check` ok, `blood test --json src/cli/lower_tests.blood` 12/12, `blood test --json src/cli/gen_tests.blood src/cli/lower_tests.blood` 40/40, full `blood test` 748/748, `blood lint --json` count 0.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

CR-04 is closed: composite-PK generation keys by the full tuple, single non-`id` PKs use the same keyed path, no-PK generation fails typed, and composite DDL agrees with generated ops. Remaining Phase 3 gaps (CR-01 live transactions, CR-02 signing key) are out of this plan's scope. `STATE.md`/`ROADMAP.md` were not updated (orchestrator-owned per dispatch).

## Self-Check: PASSED

Created file exists (SUMMARY.md); commits `7fa9d9c` and `6be063c` are ancestors of HEAD; `blood check` ok, lower tests 12/12, gen+lower tests 40/40, full `blood test` 748/748, `blood lint --json` count 0. No `STATE.md`/`ROADMAP.md` modifications; no `@kardio.*` or `@derive(kardio.Table)` added in plan files; pre-existing uncommitted doc changes left untouched.

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
