---
phase: 03-models-migrations-and-database
verified: 2026-12-28T01:32:09Z
status: gaps_found
score: 2/9 must-haves verified
covered_files: [".planning/phases/03-models-migrations-and-database/03-01-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-01-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-02-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-02-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-03-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-03-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-04-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-04-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-05-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-05-SUMMARY.md", ".planning/phases/03-models-migrations-and-database/03-06-PLAN.md", ".planning/phases/03-models-migrations-and-database/03-06-SUMMARY.md", "bin/kardio.blood", "package.blood", "src/cli/checks.blood", "src/cli/dbcmd.blood", "src/cli/gen.blood", "src/cli/lower.blood", "src/cli/map.blood", "src/cli/parse.blood", "src/cli/sync.blood", "src/db.blood", "src/db_outbox.blood", "src/db_pagination.blood", "src/db_postgres.blood", "src/db_sqlite.blood", "src/db_types.blood", "src/effects.blood", "src/types.blood", "src/validation.blood", "tests/conformance/conformance_tests.blood", "tests/conformance/pg_conformance_tests.blood"]
covered_digest: "v4:sha256:18f7b6f16e407f964cc4f39f5fc567bcfd6b21bbaef0796a42a51b18a05ed06f"
behavior_unverified: 0
overrides_applied: 0
gaps:
  - truth: "SC1: A model with a refined field yields generated typed insert/get/update/query operations built on pkg/sql"
    status: failed
    reason: "Generated Db.* operations in src/cli/lower.blood:364-428 are stubs: insert returns body.clone(), get unconditionally fails not_found, update returns record.clone(), delete is (), query returns an empty Page without consulting kardio.Db or PageParams validation. No sql.Table/sql.Row persistence is wired; package.blood has no sql/pg/bsqlite dependency."
    artifacts:
      - path: "src/cli/lower.blood"
        issue: "lower_db_ops emits stub bodies for insert_/get_/update_/delete_/query_ (lines 364, 381, 403, 418, 428)"
      - path: "package.blood"
        issue: "No sql, pg, or bsqlite dependency; live pkg/sql wiring is absent"
    missing:
      - "Implement generated Db.* operations against kardio.Db (per-model services or the User bridge), with parse-boundary validation and PageParams validation before side effects"
      - "Add a generated-app round-trip test: insert, get, update, delete, query through Db.Memory asserting persistence"
  - truth: "SC3: kardio db migrate, rollback [--to], and status --json apply/revert ordered migrations via sql.migrate and report applied/pending plus drift"
    status: failed
    reason: "bin/kardio.blood dispatch has no .Db arm and falls through to 'not implemented yet' (lines 365-368), so every kardio db invocation fails. db_status hardcodes ok: true despite non-empty drift (src/cli/dbcmd.blood:708), db_parse_create_table truncates at the first ')' (lines 263-268), and corrupt ledger / non-UTF-8 files are silently treated as empty (lines 375-385, 423-432, 494-512). sql.migrate is not called anywhere (no sql dependency)."
    artifacts:
      - path: "bin/kardio.blood"
        issue: "Missing .Db dispatch arm; dbcmd library is only exercised by blood test"
      - path: "src/cli/dbcmd.blood"
        issue: "db_status ok: true on drift; first-')' truncation; corrupt ledger/non-UTF-8 swallowed as empty"
    missing:
      - "Wire run_db_command dispatch for migrate/rollback/status/validate/diff/squash"
      - "Set ok: drift.is_empty() in db_status; fix db_parse_create_table to match the closing ')' at depth zero"
      - "Fail with a typed error on malformed ledger JSON and non-UTF-8 migration files; only absent files mean empty state"
  - truth: "SC4: The same model operations work through SQLite (pkg/sql + bsqlite) and PostgreSQL (pkg/pg), with Db.Memory matching the documented subset, and check reports drift"
    status: failed
    reason: "Db.Sqlite and Db.Postgres run a deterministic in-memory bridge store, not pkg/sql/bsqlite/pkg/pg (src/db_sqlite.blood:3-9, src/db_postgres.blood:3-7; package.blood has no such deps). Db.Postgres.insert_user/update_user never check email uniqueness, unlike Db.Memory and Db.Sqlite. Conformance runs only Db.Memory + Db.Sqlite deterministically; the PG lane is @skip opt-in."
    artifacts:
      - path: "src/db_postgres.blood"
        issue: "insert_user (81-84) and update_user (94-101) call only validate_new_user, no email_taken check"
      - path: "tests/conformance/conformance_tests.blood"
        issue: "Duplicate-unique conformance test covers only Db.Memory and Db.Sqlite, not Db.Postgres"
    missing:
      - "Add a shared email-taken check to all three layers' insert/update (and lock_update)"
      - "Either wire live sql/bsqlite/pg layers or explicitly rescope SC4 to the deterministic bridge and correct docs/SUBSET.md claims"
  - truth: "SC5: Metadata supports relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; migrations support DSL/generator, checksums/validate, diff, squash/baseline, destructive warnings; admin auto-discovery consumes the same metadata"
    status: failed
    reason: "Metadata and migration-generator library code exist, but admin auto-discovery has no implementation (only a template comment in templates/kardio.toml and docs/SPEC.md), and db_parse_create_table truncation corrupts enum CHECK / VARCHAR / DECIMAL migrations generated by gen_column_def, breaking drift and diff for exactly those models."
    artifacts:
      - path: "src/cli/dbcmd.blood"
        issue: "First-')' truncation drops columns after nested parentheses"
      - path: "templates/kardio.toml"
        issue: "Admin auto-discovery is a comment, not code"
    missing:
      - "Fix db_parse_create_table depth handling"
      - "Implement admin auto-discovery from ModelDecl, or defer SC5 admin scope explicitly in ROADMAP/REQUIREMENTS"
  - truth: "SC6: Validation returns multiple field errors with stable codes; DB constraint violations map to the same typed ValidationError shape; shared conformance covers metadata/constraints/migrations/validation across SQLite, PostgreSQL, and Db.Memory"
    status: failed
    reason: "Multi-error ValidationErrors and constraint mapping exist for Db.Memory/Db.Sqlite, but Db.Postgres does not enforce unique email, lock_update_with_state bypasses unique-email checks, and the conformance suite omits PostgreSQL entirely. Lock-update also leaks the row lock on validation failure."
    artifacts:
      - path: "src/db.blood"
        issue: "lock_update_with_state (395-427): validate_new_user()? at 419 propagates without unlock; no email uniqueness check"
      - path: "src/db_postgres.blood"
        issue: "No unique-email enforcement"
    missing:
      - "Unlock on all lock_update exit paths (validate before locking or wrap in try/catch) and check uniqueness excluding the updated row"
      - "Extend conformance to Db.Postgres for duplicate-unique and lock_update"
  - truth: "SC7: kardio.Db.transaction works in both data-access styles with enqueue-after-commit and outbox; Page<T>/PageParams support limit/offset + cursor with max limits and a typed view component"
    status: failed
    reason: "Transaction/outbox bridge exists for Db.Sqlite/Db.Postgres deterministic layers, but Db.Memory excludes transactions, generated Db.query_ returns an empty Page, and no typed Page view component exists. Pagination id ordering is lexical (10 sorts before 2) and cursors are unauthenticated sha256 of public inputs."
    artifacts:
      - path: "src/cli/lower.blood"
        issue: "Generated query_ returns empty Page without validation or persistence (line 428)"
      - path: "src/db_pagination.blood"
        issue: "user_sort_value renders id as text and sort compares lexically; cursor binding is an unkeyed hash"
    missing:
      - "Wire generated query_ to pagination over real data; fix numeric id sort/cursor comparison"
      - "Add a typed Page view component or defer it explicitly"
  - truth: "SC8: One call locks a row, applies a function and saves in one transaction; two processes changing the same row on PostgreSQL never lose an update"
    status: failed
    reason: "lock_update_with_state leaks the lock on validation failure (src/db.blood:419-421), permanently poisoning the row; it also bypasses unique-email enforcement. Two-process PostgreSQL behaviour is unproven: no live pg wiring, no concurrent test, PG lane @skip."
    artifacts:
      - path: "src/db.blood"
        issue: "Unlock only on success path; existing test asserts only no partial write, never a second lock_update"
    missing:
      - "Fix lock leak and unique bypass in lock_update_with_state; add a second-attempt-after-failure test"
      - "Prove two-process lock-update against live PostgreSQL or defer SC8 explicitly"
---

# Phase 03: Models, Migrations, and Database — Verification Report

**Phase Goal:** Models combine refinement types and `kardio.Table` mapping over Blood's `pkg/sql` primitives into generated typed SQL operations, shared ordered migrations, relations/constraints, transactions/outbox, pagination, seeds/factories, and schema drift checks across SQLite, PostgreSQL, and `Db.Memory`.
**Verified:** 2026-12-28T01:32:09Z
**Status:** gaps_found
**Score:** 2/9 must-haves verified
**Previous verification:** The prior `03-VERIFICATION.md` in this directory was an executor Phase Gate report (`PASS_WITH_DISCLOSED_DEBT`), not a verifier-format report with frontmatter. It is superseded by this report; its claims were re-checked against the code below and the 6 Critical findings in `03-REVIEW.md` (a9a3e6f) were adjudicated independently — all six reproduce in current code.

## Phase Gate (run by verifier)

| Command | Result |
|---|---|
| `blood check` | exit 0 — `ok: check` |
| `blood test` | exit 0 — `listed=0 picked=687 executed=480 passed=687 failed=0 skipped=1` (1 skipped = opt-in PG live lane) |
| `blood lint --json` | exit 0 — `{"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |

Green gates do **not** close the phase: the passing tests include generated-model tests that pass against stub `Db.*` operations, and drift tests that assert only the exit code, never `ok`.

## Goal Achievement

### Observable Truths (ROADMAP Success Criteria)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Model with refined field yields generated typed insert/get/update/query built on `pkg/sql` | ✗ FAILED | `src/cli/lower.blood:364` insert returns `body.clone()`; `:381` get fails `not_found`; `:403` update returns `record.clone()`; `:418` delete is `()`; `:428` query returns empty `Page`. No `sql` dependency in `package.blood`. |
| 2 | Invalid refinement input returns ValidationError(s) with exact field + patch hint; direct construction traps; no side effects | ✓ VERIFIED | `src/validation.blood` multi-error `ValidationErrors`, `src/types.blood` ValidationError shape, parse boundaries, `blood test` passes. Decimal canonical-form bypass (`src/db_types.blood:87-112` accepts `001.20`/`1.0` on direct construction) is a Warning, not counted against this truth. |
| 3 | `kardio db migrate` / `rollback [--to]` / `status --json` apply/revert ordered migrations via `sql.migrate` and report applied/pending + drift | ✗ FAILED | `bin/kardio.blood:365-368` dispatch falls through to "not implemented yet" for `.Db`. `src/cli/dbcmd.blood:708` `ok: true` hardcoded on drift; `:263-268` first-`)` truncation; `:494-512` corrupt ledger → empty state. |
| 4 | Same operations through SQLite (`pkg/sql`+`bsqlite`) and PostgreSQL (`pkg/pg`); `Db.Memory` matches documented subset; `check` reports drift | ✗ FAILED | `src/db_sqlite.blood:3-9` and `src/db_postgres.blood:3-7` admit deterministic bridge store only; no `sql`/`pg`/`bsqlite` deps. `src/db_postgres.blood:81-101` no unique-email check. Conformance = Memory+SQLite only. Drift diagnostics do exist (`src/cli/checks.blood:3547`), but SC4 as a whole fails. |
| 5 | Metadata: relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; migration DSL/generator, checksums/validate, diff, squash/baseline, destructive warnings; admin auto-discovery | ✗ FAILED (partial) | Parse/lower/map metadata and `dbcmd` validate/diff/squash library exist (`src/cli/dbcmd.blood:763-975`). Admin auto-discovery: no code (template comment only). Parser truncation corrupts enum `CHECK` migrations. |
| 6 | Multiple field errors with stable codes; constraint violations map to same typed shape; shared conformance across SQLite, PostgreSQL, `Db.Memory` | ✗ FAILED | Constraint mapping exists for Memory/SQLite (`src/effects.blood:103-136`, `src/db_sqlite.blood:123-151`), but PG unique missing, `lock_update_with_state` bypasses unique and leaks lock (`src/db.blood:419-421`), conformance omits PG. |
| 7 | `Db.transaction` in both styles, enqueue-after-commit/outbox; `Page<T>`/`PageParams` limit/offset + cursor, max limits, typed view component | ✗ FAILED (partial) | Bridge transaction/outbox exists for Sqlite/Postgres deterministic layers; `Db.Memory` excludes transactions per `tests/conformance/SUBSET.md`. Generated `query_` returns empty Page; no Page view component; id sort lexical (`src/db_pagination.blood:168-193`). |
| 8 | One call locks, applies function, saves in one transaction; two processes on PostgreSQL never lose an update | ✗ FAILED | Lock leak on validation failure poisons the row (`src/db.blood:395-427`); unique bypass in lock-update. No live PG, no two-process test. |
| 9 | Slow query / forgotten transaction ends at default limit with typed error | ✓ VERIFIED | Defaults in `src/db.blood:41-45` (30s/120s/5s), `validate_db_config_prod` rejects `0` for statement/lock/idle/transaction (`:147-163`), expiry tests pass. `busy_timeout_ms` not rejected in prod — Warning only. |

**Score:** 2/9 truths verified.

### Adjudication of 03-REVIEW.md Critical Findings

| ID | Finding | Verdict | Evidence in current code |
|---|---|---|---|
| CR-01 | `lock_update_with_state` leaks row lock on validation failure | **CONFIRMED** | `src/db.blood:419` `validate_new_user(new_body)?` propagates before `:421` unlock. Test at `src/db_tests.blood:248` asserts only no partial write, never a second lock-update. |
| CR-02 | Generated `Db.*` operations are stubs | **CONFIRMED** | `src/cli/lower.blood:364, 381, 403, 418, 428` as above; `gen_model_test_content` passes against stubs. |
| CR-03 | `Db.Postgres` does not enforce unique email | **CONFIRMED** | `src/db_postgres.blood:81-101` vs `src/db_sqlite.blood:125-144` and `src/effects.blood:105-131`. Conformance "every backend" test omits PG. |
| CR-04 | `db_parse_create_table` truncates at first `)` | **CONFIRMED** | `src/cli/dbcmd.blood:263-268` `find(")")` on remaining text. `gen_column_def` emits `CHECK (...)`, `VARCHAR(255)`, `DECIMAL(10,2)`, `PRIMARY KEY (...)` (`src/cli/gen.blood:240-326`). |
| CR-05 | `db_status` reports `ok: true` on drift | **CONFIRMED** | `src/cli/dbcmd.blood:705-713`: doc comment says "`ok` is false when drift is non-empty", literal hardcodes `ok: true`. Exit-code helper `:717-719` is correct, so drift tests pass while `ok` is wrong. |
| CR-06 | Corrupt ledger / non-UTF-8 migration silently treated as empty | **CONFIRMED** | `src/cli/dbcmd.blood:375-385` (`db_read_text` → `.None` on `std.Malformed`), `:423-432` (→ `""`), `:494-512` (`std.json.Bad` → fresh empty ledger). |

Warnings WR-02 (lexical id sort), WR-03 (forgeable cursor hash), WR-04 (outbox dedupe only pending), WR-05 (`db_diff` dedupe / `changed` always empty), WR-11 (lock_update unique bypass) also reproduce and are recorded below. They are not the sole basis for gaps_found; CR-01..06 alone block.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/types.blood`, `src/validation.blood`, `src/db_types.blood` | Multi-error ValidationErrors, wrapper types | ✓ VERIFIED | Exist, substantive; `gsd_run query verify.artifacts` on 03-01/03-02 plans: all passed (pattern-level only) |
| `src/cli/parse.blood`, `src/cli/lower.blood` | ModelDecl parsing, lower_models/lower_db_ops | ⚠️ ORPHANED→STUB | Parse/lower exist and are wired into `gen`, but `lower_db_ops` bodies are stubs (see SC1) |
| `src/effects.blood` (`Db.Memory`) | Insert/get/update/delete/query subset | ✓ VERIFIED (User only) | CRUD + unique checks exist for the User model; not per-model generated ops |
| `src/db.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`, `src/db_outbox.blood` | Bridge, transactions, outbox, lock-update | ⚠️ PARTIAL | Deterministic bridge store only; lock leak + PG unique gaps; no live `sql.*` |
| `src/db_pagination.blood` | Page/PageParams, cursor, max limit | ⚠️ PARTIAL | Core exists and tests pass; lexical id sort + unkeyed cursor hash |
| `src/cli/dbcmd.blood`, `src/cli/args.blood` | `kardio db` migrate/rollback/status/validate/diff/squash | ✗ MISSING (wiring) | Library exists; `bin/kardio.blood` dispatch has no `.Db` arm |
| `src/cli/gen.blood`, `src/cli/checks.blood` | Dialect DDL, drift diagnostics exit 1 | ⚠️ PARTIAL | Generator + drift diagnostics exist; corrupted by parser truncation; `db_status ok` wrong |
| `tests/conformance/conformance_tests.blood`, `pg_conformance_tests.blood` | Shared conformance, all backends | ✗ PARTIAL | Memory+SQLite deterministic only; PG lane `@skip` opt-in; PG unique untested |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `src/cli/lower.blood` | generated `app/generated/db.blood` | `lower_db_ops` emits `Db.insert_/get_/update_/delete_/query_` | ✗ STUB | Signatures emitted; bodies never touch `kardio.Db` |
| `bin/kardio.blood` | `src/cli/dbcmd.blood` | dispatch `.Db` arm | ✗ NOT_WIRED | Falls through to "not implemented yet" |
| `src/cli/dbcmd.blood` | `sql.migrate` | migrate applies up SQL via `sql.migrate` | ✗ NOT_WIRED | No `sql` dependency; comment-only mirror |
| `src/db_postgres.blood` | unique-email enforcement | insert/update check | ✗ NOT_WIRED | No `email_taken` check |
| `src/db.blood` | unlock on validation failure | `lock_update_with_state` | ✗ NOT_WIRED | `?` propagates before unlock |

Note: `gsd_run query verify.key-links` returned `all_verified` for 03-04 because it checks pattern presence only; manual adjudication above overrides that for behavior/wiring.

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| Generated `Db.insert_`/`get_`/`update_`/`delete_`/`query_` | model record / Page | `body.clone()`, `fail not_found`, `()` , empty `Page` | No — static / clone / empty | ✗ DISCONNECTED |
| `Db.Postgres` insert/update | `s.users` | bridge store, no uniqueness check | Yes, but unconstrained | ⚠️ HOLLOW (constraint) |
| `db_status` `ok` | `ok: true` literal | Not derived from `drift` | No | ✗ DISCONNECTED |
| `db_parse_create_table` columns | truncated body after first `)` | `find(")")` | No for nested-paren DDL | ✗ DISCONNECTED |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| `blood check` | `blood check` | `ok: check`, exit 0 | ✓ PASS |
| `blood test` | `blood test` | 687 passed, 0 failed, 1 skipped, exit 0 | ✓ PASS |
| `blood lint --json` | `blood lint --json` | `count: 0`, exit 0 | ✓ PASS |
| `kardio db status --json` dispatch | (by inspection) `bin/kardio.blood:365-368` | No `.Db` arm → "not implemented yet" | ✗ FAIL |
| Generated insert/get round-trip | No such test exists; `src/cli/lower.blood:364,381` | insert clones, get always `not_found` | ✗ FAIL |

### Probe Execution

No `scripts/*/tests/probe-*.sh` probes exist for this phase; `verify.breaks` has no call sites and no seeded 12-defect corpus (disclosed in the prior Phase Gate and confirmed by grep). Step 7c: SKIPPED (no probes declared).

### Requirements Coverage

| Requirement | Source Plan(s) | Description | Status | Evidence |
|---|---|---|---|---|
| MOD-01 | 03-01, 03-02 | Models combine std.Json + `kardio.Table`, lower to SQL mapping/fragments | FAILED | Lowering exists, but generated ops are stubs and no `sql.Table`/`sql.Row` persistence |
| MOD-02 | 03-01 | Refinement validation, ValidationError field, direct construction traps | SATISFIED | `src/validation.blood`, `src/types.blood`, tests pass (Decimal canonical warning only) |
| MOD-03 | 03-02, 03-06 | Per-model typed operations generated, handlers no dynamic SQL | FAILED | `lower_db_ops` stub bodies |
| MOD-04 | 03-02, 03-06 | Metadata: relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; admin auto-discovery | PARTIAL | Parse/lower/map metadata exist; admin auto-discovery unimplemented; parser truncation |
| MOD-05 | 03-01, 03-05 | Multi-error validation, constraint violations → same shape, no side effects | PARTIAL | Mapping exists for Memory/SQLite; PG unique + lock_update unique bypass |
| MOD-06 | 03-04 | Migration DSL/generator, checksums/validate, diff, squash/baseline, destructive warnings | PARTIAL | Generator + validate/diff/squash library exist; CLI dispatch missing, parser/corrupt-ledger defects |
| MOD-07 | 03-05 | Shared conformance across SQLite, PostgreSQL, Db.Memory | FAILED | Only Memory+SQLite deterministic; PG lane skipped; PG unique diverges |
| DB-01 | 03-03 | `kardio.Db` SQLite (pkg/sql+bsqlite) and PostgreSQL (pkg/pg) layers, refinements first | FAILED | Deterministic bridge store only; no live layers |
| DB-02 | 03-02, 03-05 | `Db.Memory` deterministic parity for documented subset | PARTIAL | User CRUD subset works; generated per-model ops are stubs |
| DB-03 | 03-03 | `Db.transaction` in both styles, enqueue-after-commit, outbox | PARTIAL | Bridge outbox for Sqlite/Postgres deterministic layers; Db.Memory excluded; lock leak |
| DB-04 | 03-05 | `Page<T>`/`PageParams` limit/offset + cursor, max limit, deterministic ordering | PARTIAL | Exists with tests; lexical id sort, forgeable cursor, generated query_ empty |
| MIG-01 | 03-04 | Ordered migrations; `db migrate\|rollback\|status` apply/revert, drift entries | FAILED | Dispatch missing; `ok:true` on drift; parser truncation; corrupt ledger |
| MIG-02 | 03-04 | `kardio check` verifies migrations vs models, schema/SQL diagnostics | PARTIAL | Drift diagnostics exist and exit 1; status `ok` and parser defects undermine |
| DX-02 | 03-03 | One call locks row, applies function, saves in one transaction | FAILED | Lock leak + unique bypass; two-process PG unproven |
| DB-06 | 03-03 | Statement/lock/idle/transaction timeouts, safe defaults, typed error | SATISFIED | Defaults + prod zero-rejection + typed expiry (busy_timeout_ms warning only) |

All 15 requirement IDs from the phase requirement list appear in PLAN frontmatter and are accounted for above. No orphaned IDs were found in `REQUIREMENTS.md` for Phase 3 beyond these 15 (DB-05 is Phase 7, not Phase 3).

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|
| `src/cli/lower.blood` | 364, 381, 403, 418, 428 | Stub bodies: `body.clone()`, unconditional `not_found`, `record.clone()`, `()`, empty `Page` | 🛑 Blocker | Generated apps silently lose writes / return empty pages |
| `src/db.blood` | 419-421 | `validate_new_user()?` propagates without unlock | 🛑 Blocker | Row lock leaked; subsequent lock_updates poisoned |
| `src/db_postgres.blood` | 81-101 | No unique-email check on insert/update | 🛑 Blocker | Duplicate emails accepted on PostgreSQL |
| `src/cli/dbcmd.blood` | 263-268 | `find(")")` truncation | 🛑 Blocker | Drops columns after nested parens (CHECK, VARCHAR, DECIMAL) |
| `src/cli/dbcmd.blood` | 708 | `ok: true` hardcoded on drift | 🛑 Blocker | JSON consumers see healthy status on drift |
| `src/cli/dbcmd.blood` | 375-385, 423-432, 494-512 | Corrupt ledger / non-UTF-8 → empty state / `""` | 🛑 Blocker | Checksum integrity destroyed |
| `bin/kardio.blood` | 365-368 | `.Db` dispatch missing | 🛑 Blocker | `kardio db` unusable despite SKILLS.md advertising it |
| `src/db_pagination.blood` | 168-193 | Lexical id sort (`10` before `2`) | ⚠️ Warning | Deterministic ordering violated for id sort key |
| `src/db_pagination.blood` | 77-83, 140-163 | Unkeyed sha256 cursor hash | ⚠️ Warning | Cursors forgeable; binding cosmetic |
| `src/db_outbox.blood`, `src/db.blood` | 40-64, 331-350 | Dedupe only against pending | ⚠️ Warning | Redelivery across transactions possible |
| `src/cli/dbcmd.blood` | 793-808, 829-835 | `db_diff` dedupe mismatch; `changed` always `[]` | ⚠️ Warning | Duplicate removed entries; type changes never reported |
| `src/db_types.blood` | 87-112 | `Decimal` accepts non-canonical forms | ⚠️ Warning | Direct construction bypasses canonicalization |
| `src/db.blood` | 147-163 | `validate_db_config_prod` omits `busy_timeout_ms` | ℹ️ Info | Prod can disable SQLite busy timeout |

No `TBD`/`FIXME`/`XXX` debt markers in phase files. `blood lint --json` reports 0 findings.

### Human Verification Required

Infrastructure/foundation phase — no user-facing UX. The items below are not UX; they are evidence gaps that cannot be closed by grep or the hermetic suite, and the overall status is `gaps_found` in any case.

1. **Live PostgreSQL two-process lock-update (SC8)**
   **Test:** Run two processes lock-updating the same PostgreSQL row concurrently.
   **Expected:** No lost update; second caller sees first caller's saved state.
   **Why human:** Requires a live PostgreSQL container; the hermetic bridge store cannot prove process-level locking.

2. **Live `kardio db` CLI (SC3)**
   **Test:** In a generated app, run `kardio db migrate`, `kardio db status --json`, `kardio db rollback --to 0001`.
   **Expected:** Applied/pending reported, `ok: false` + exit 1 on drift, down SQL applied.
   **Why human:** Dispatch is currently "not implemented yet"; after wiring this must be exercised end-to-end on a real filesystem/ledger.

### Gaps Summary

The deterministic bridge layers (`Db.Memory`/`Db.Sqlite`/`Db.Postgres` User CRUD, transaction/outbox, pagination, multi-error validation, migration generator library) are real and green under `blood check`/`blood test`/`blood lint`. The phase goal fails because the surfaces that make those layers a framework — generated per-model `Db.*` operations, the `kardio db` CLI, live `pkg/sql`/`pg`/`bsqlite` wiring, and all-backend constraint parity — are stubs, unwired, or divergent. The executor Phase Gate report's `PASS_WITH_DISCLOSED_DEBT` does not survive adjudication: SC1, SC3, SC4, SC6, and SC8 are blocked by Critical defects confirmed in current code, and SC5/SC7 are partial. Fix CR-01..CR-06 and the missing `.Db` dispatch, extend conformance to PostgreSQL, and re-verify before Phase 4.

---

_Verified: 2026-12-28T01:32:09Z_
_Verifier: the agent (gsd-verifier)_
