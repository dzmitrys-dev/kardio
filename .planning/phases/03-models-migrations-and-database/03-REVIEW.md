---
phase: 03-models-migrations-and-database
reviewed: 2026-12-28T01:20:53Z
depth: standard
files_reviewed: 60
files_reviewed_list:
  - package.blood
  - schemas/map.schema.json
  - src/actions.blood
  - src/actions_tests.blood
  - src/cli/analysis.blood
  - src/cli/args.blood
  - src/cli/args_tests.blood
  - src/cli/checks.blood
  - src/cli/check_tests.blood
  - src/cli/codegen.blood
  - src/cli/dbcmd.blood
  - src/cli/dbcmd_tests.blood
  - src/cli/diagnostics.blood
  - src/cli/diagnostics_tests.blood
  - src/cli/gen.blood
  - src/cli/gen_tests.blood
  - src/cli/http_helpers_tests.blood
  - src/cli/lower.blood
  - src/cli/lower_tests.blood
  - src/cli/map.blood
  - src/cli/map_tests.blood
  - src/cli/mode_tests.blood
  - src/cli/parse.blood
  - src/cli/parse_tests.blood
  - src/cli/project.blood
  - src/cli/routes_tests.blood
  - src/cli/sync.blood
  - src/cli/sync_tests.blood
  - src/cli/templates.blood
  - src/cli/templates_tests.blood
  - src/cli/tls_tests.blood
  - src/cli/workspace_tests.blood
  - src/db.blood
  - src/db_outbox.blood
  - src/db_pagination.blood
  - src/db_pagination_tests.blood
  - src/db_postgres.blood
  - src/db_sqlite.blood
  - src/db_tests.blood
  - src/db_types.blood
  - src/db_types_tests.blood
  - src/effects.blood
  - src/effects_tests.blood
  - src/http/extract.blood
  - src/http/extract_tests.blood
  - src/http/middleware_tests.blood
  - src/http/negotiation.blood
  - src/http/runtime_host_tests.blood
  - src/http/session_tests.blood
  - src/types.blood
  - src/validation.blood
  - src/validation_tests.blood
  - templates/kardio.toml
  - templates/SKILLS.md
  - tests/conformance/conformance_tests.blood
  - tests/conformance/pg_conformance_tests.blood
  - tests/conformance/SUBSET.md
  - tests/fixtures/app_workspace/app/app/actions/create_user.blood
  - tests/fixtures/app_workspace/app/app/generated/routes.blood
  - tests/fixtures/app_workspace/app/.kardio/generated.json
findings:
  critical: 6
  warning: 14
  info: 5
  total: 25
  necessity: 0
status: issues_found
---

# Phase 03: Code Review Report

**Reviewed:** 2026-12-28T01:20:53Z
**Depth:** standard
**Files Reviewed:** 60
**Status:** issues_found

## Summary

Scope was determined from the six `03-0*-SUMMARY.md` files and `git diff cdb7650..HEAD` (base commit `cdb7650` before Wave 1, HEAD `6a0e0e9`). Substantive new code — the `Db` bridge, dialect layers, pagination, wrapper types, migration codegen, `dbcmd` library, parser/lowering extensions — was read in full; the many 2-line fixture updates for the `ValidationError.code` / `DbError.kind` change were reviewed as diffs.

The phase contains real, well-tested deterministic layers for `Db.Memory` / `Db.Sqlite` / `Db.Postgres` (bridge, outbox, lock-update, pagination), but several shipped surfaces do not do what their comments, tests' titles, or user-facing docs claim: generated `db.blood` operations are stubs that return clones / empty pages, `Db.Postgres` does not enforce the unique-email constraint guaranteed for all backends, `db_parse_create_table` truncates at the first `)`, `db_status` reports `ok: true` on drift, and corrupt ledgers are silently treated as empty. `lock_update` also leaks its row lock on a validation failure, permanently poisoning the row for subsequent calls. `kardio db` parses and is advertised in `templates/SKILLS.md` as available, but dispatch still returns "not implemented yet".

No `necessity:` findings were provable from the repository (the `necessity-review.md` rubric was read; the one dead field found is reported as Info dead code, not necessity). Performance issues were out of scope per the review brief.

## Critical Issues

### CR-01: `lock_update_with_state` leaks the row lock on validation failure

**File:** `src/db.blood:395-427`
**Issue:** `lock_update_with_state` acquires the lock via `bridge_lock_and_load`, then runs `validate_new_user(new_body)?` (line 419). On failure the `?` propagates `ValidationErrors` out of the function *without* calling `bridge_unlock_user` — the unlock at line 421 is only reached on the success path. The row stays in `BridgeState.locked` forever, so every later `lock_update_user` for that row retries 3 times and fails `lock_timeout`, and the update is permanently poisoned. The existing test `db sqlite lock_update validation failure leaves no partial write` (src/db_tests.blood:248) asserts only that no partial write escapes; it never attempts a second lock-update, so the leak is untested. The same defect exists on the PostgreSQL path because it shares `lock_update_with_state`.
**Fix:**
```blood
let result: Result<Option<User>, ValidationErrors> = try {
    validate_new_user(new_body)?
    .Ok(state.with { mut s => bridge_update_user(mut s, id, new_body) })
} catch {
    ValidationErrors { .. } => .Err(...)
}
// unlock unconditionally before propagating / returning
state.with { mut s => bridge_unlock_user(mut s, id) }
```
Prefer validating before locking, or wrap the locked section so the unlock runs on every exit (success, validation failure, and `bridge_update_user` returning `None`).

### CR-02: Generated `Db.*` operations in `lower_db_ops` are stubs, not persistence

**File:** `src/cli/lower.blood:184-428` (insert at 364, get at 381, update at 403, delete at 414, query at 428)
**Issue:** The generated `app/generated/db.blood` functions declare `needs { kardio.Db }` and `fails { ValidationErrors, DbError }`, but their bodies never touch the service: `insert_` returns `body.clone()`, `get_` unconditionally fails `not_found`, `update_` returns `record.clone()`, `delete_` is a no-op `()`, and `query_` returns an empty `Page` without validating `PageParams` (max limit, cursor, sort) and without consulting any fragment. Generated model tests (`gen_model_test_content` in src/cli/gen.blood) therefore pass against the stub even though no data is persisted. Any generated app using these operations silently loses writes, reads back `not_found`, and returns empty pages — data loss behind a passing test suite. Tests for `lower_db_ops` only assert the emitted signatures / comment strings, never the behaviour.
**Fix:** Implement the operations against `kardio.Db` (special-casing `User` with the existing service, and adding per-model service methods for other models), or emit only operations that are actually wired, and add a generated-app test that inserts, gets, updates, deletes and queries through `Db.Memory` and asserts the round-trip.

### CR-03: `Db.Postgres` does not enforce unique email, breaking the all-backend guarantee

**File:** `src/db_postgres.blood:81-101`
**Issue:** `Db.Sqlite` (src/db_sqlite.blood:123-151) and `Db.Memory` (src/effects.blood:103-136) check `email_taken` before insert/update and fail with `kardio::db::unique_violation`. `Db.Postgres.insert_user` and `update_user` call only `validate_new_user` and then `bridge_insert_user` / `bridge_update_user` — no uniqueness check at all. `tests/conformance/SUBSET.md` guarantees unique-constraint mapping "for all backends", and the conformance test titled "on every backend" omits PostgreSQL entirely (only `Db.Memory` and `Db.Sqlite`), so the divergence is untested. Duplicate emails are silently accepted on the PostgreSQL layer.
**Fix:** Hoist the email-taken check into a shared bridge helper (e.g. `bridge_email_taken`) and call it from all three layers' insert/update paths, including `lock_update`, and add a PostgreSQL duplicate-unique conformance case.

### CR-04: `db_parse_create_table` truncates the body at the first `)`

**File:** `src/cli/dbcmd.blood:254-268`
**Issue:** The parser finds the first `(` after `CREATE TABLE`, then finds the first `)` in the remaining text (`content[body_start..].find(")")`) and treats that as the end of the column list. Any nested parenthesis ends the body early: a `CHECK (status IN (...))` clause, `VARCHAR(255)`, `DECIMAL(10,2)` or `PRIMARY KEY (...)` in the middle of the list drops every following column. The depth-tracking loop at lines 273-311 cannot recover because the body was already truncated. This corrupts `db_migration_columns`, `db_migrate`'s live schema, `compute_drift` and `db_diff_typed` for exactly the dialect-aware migrations Phase 03 generates (enum `CHECK`s are emitted by `gen_column_def`). Existing tests use only flat `INTEGER`/`TEXT` columns, so the bug is hidden.
**Fix:** Scan from `body_start` tracking parenthesis depth and take the body up to the `)` that brings depth back to zero (the matching close of the opening `(`), not the first `)`.

### CR-05: `db_status` reports `ok: true` even when drift is present

**File:** `src/cli/dbcmd.blood:699-714` (exit-code helper at 717-719)
**Issue:** The doc comment says "`ok` is false when drift is non-empty", but the constructed `DbStatus` hardcodes `ok: true`. Callers that consume the JSON `ok` field therefore see a healthy status while `db_status_exit_code` correctly returns 1 from the drift list. The drift test asserts only the exit code, never `ok`.
**Fix:** Set `ok: drift.is_empty()` in the `DbStatus` literal (compute `drift` before constructing the result).

### CR-06: Corrupt ledger / non-UTF-8 migration files are silently treated as empty

**File:** `src/cli/dbcmd.blood:494-512` (`db_load_ledger`), `src/cli/dbcmd.blood:375-385` (`db_read_text`) and `src/cli/dbcmd.blood:423-432` (`db_load_migration_files`)
**Issue:** `db_load_ledger` catches `std.json.Bad` and returns a fresh empty ledger; a corrupt `.kardio/db_ledger.json` is then indistinguishable from "nothing applied" — `db_migrate` re-applies every migration and `db_validate` reports `ok`. `db_read_text` returns `.None` on `std.Malformed`, and `db_load_migration_files` converts that to `up_content = ""`, so a non-UTF-8 migration is applied with `sha256("")` recorded in the ledger and no `CREATE TABLE` parsed. Both paths destroy the integrity guarantee the checksums are meant to provide.
**Fix:** Fail with a typed `CliError`/`IoError` on malformed JSON / non-UTF-8 input instead of returning an empty state or empty string; only an *absent* file should mean an empty ledger.

## Warnings

### WR-01: Check-then-act races on uniqueness and on update/delete index lookup

**File:** `src/effects.blood:103-160`, `src/db_sqlite.blood:123-151`, `src/db_postgres.blood:81-101`
**Issue:** Uniqueness is checked in one `state.with` block and the write happens in a second, separate lock acquisition. Two concurrent handlers can both observe "not taken" and both insert, defeating the unique-email guarantee despite the `Mutex`. `Db.Memory.update_user` / `delete_user` additionally find the index under one lock, release it, then mutate by stale index under a second lock — a concurrent delete can shift the index, causing the update to hit the wrong row or trap out of bounds.
**Fix:** Hold the lock across check-and-write (single `state.with` block performing the check, insert/update, and index lookup), as `bridge_insert_user` / `bridge_update_user` already do.

### WR-02: `paginate_users` orders `id` lexically, not numerically

**File:** `src/db_pagination.blood:168-193`, `src/db_pagination.blood:198-238`
**Issue:** `user_sort_value` renders `id` as a decimal string and `sort_users_by_key` compares with `av.cmp(bv)`, so id `10` sorts before id `2`. The `(sort_key, id)` tie-breaker is numeric, but the primary key for `sort_key == "id"` is not. The cursor `after` comparison uses the same lexical comparison, so a walk is internally consistent but in the wrong order, violating the documented deterministic `(sort_key, id)` ordering. Tests only use ids 1-4, hiding it.
**Fix:** Special-case `sort_key == "id"` to compare `a.id.cmp(b.id)` numerically (or sort by a tuple `(numeric_id, ...)`), and use the same numeric comparison in the cursor `after` test.

### WR-03: Pagination cursors are unauthenticated and trivially forgeable

**File:** `src/db_pagination.blood:77-83`, `src/db_pagination.blood:140-163`
**Issue:** The cursor "binding" is `sha256(sort_key || "\0" || filter)` — a plain hash of public inputs with no secret or HMAC. `decode_cursor` also never validates `payload.id` or `payload.sort_value` against anything. Anyone can mint a cursor for an arbitrary `sort_value`/`id` (recomputing the public hash) to skip or re-order pages, so the claimed sort/filter binding is cosmetic. This is not a data-access bypass (the query is still filtered), but it defeats the stated integrity property.
**Fix:** Include `sort_value` and `id` in a keyed hash/HMAC of the cursor payload (or sign the payload) and reject tokens whose signature does not verify; treat the hash as integrity, not merely a filter tag.

### WR-04: Outbox dedupe is checked only against pending, not delivered records

**File:** `src/db_outbox.blood:40-64`, `src/db.blood:331-350`
**Issue:** `bridge_enqueue_outbox` dedupes only against `s.pending_outbox` and `outbox_deliver` dedupes only within the list being delivered. Re-enqueueing the same `dedupe_key` in a later transaction (or twice outside a transaction) delivers it a second time, contradicting the module's claim that "redelivering the same key never produces a second delivered record". Tests only exercise dedupe within a single transaction.
**Fix:** Dedupe against both `pending_outbox` and `delivered` (or track delivered keys), so a key is delivered at most once per layer lifetime.

### WR-05: `db_diff` dedupe compares a bare column name against qualified entries, and `changed` is always empty

**File:** `src/cli/dbcmd.blood:793-808`, `src/cli/dbcmd.blood:829-835`
**Issue:** `db_contains(added, col)` and `db_contains(removed, col)` compare the bare column name `col` against lists that hold qualified `"table.column"` strings, so they never match. When both a migration set and a live set are present, the same extra column is pushed twice into `removed` / `destructive_changes`. Separately, `db_diff` always returns `changed: []`; typed changes are only in `db_diff_typed`, so a `DbDiffReport` from `db_diff` never reports type narrowing and `db_diff_report_text` never prints `~` lines.
**Fix:** Dedupe on the qualified `entry` string, and either merge `db_diff_typed` results into the report or document that `db_diff` deliberately excludes type changes.

### WR-06: `db_migrate` / `db_rollback` mutate the caller's `state` before persisting and verify interleaved with mutation

**File:** `src/cli/dbcmd.blood:586-628`, `src/cli/dbcmd.blood:636-693`
**Issue:** `db_migrate` applies files into `state` in the loop and only calls `db_save_ledger` at the end; a checksum failure on a later file leaves the caller's in-memory `state` partially applied even though nothing was persisted. `db_rollback` similarly removes entries from `state.applied` as it goes and only saves at the end, while checking each down file's checksum one at a time — a failure mid-loop leaves mutated state. Callers that reuse the mutated `state` after catching the error will see a half-applied ledger.
**Fix:** Verify all checksums / down files first, build a new state, and only then persist; or document and enforce that `state` must be discarded on failure (and reload from disk).

### WR-07: Unescaped identifiers and literals in generated SQL and lock fragments

**File:** `src/cli/gen.blood:243-326` (`gen_column_def` / `gen_migration_content_for`), `src/db_postgres.blood:40-58`
**Issue:** `gen_column_def` pushes a field's `default` verbatim after `DEFAULT ` and enum values as `'v'` without escaping single quotes; `gen_migration_content_for` pushes index names, index columns, foreign-key model/field names verbatim. A model file or `--fields` spec containing a quote, semicolon, or `; DROP ...` in a default or enum value injects into (or breaks) the generated DDL. `postgres_lock_sql` / `postgres_advisory_lock_sql` likewise interpolate `table`, `id_column` and `model` into SQL strings without identifier validation (currently only called with constants in tests).
**Fix:** Validate identifiers against `^[A-Za-z_][A-Za-z0-9_]*$` (and table/column names) before emitting, escape string literals by doubling `'`, and validate/quote `default` values according to the field's SQL type.

### WR-08: `lower_models` / `lower_db_ops` define only `Email`; other wrapper types are unbound

**File:** `src/cli/lower.blood:14-25`, `src/cli/lower.blood:298-330`
**Issue:** Generated `models.blood` emits a local `Email` refined type only when an `Email` field exists. Models using `Uuid`, `Timestamp`, `Decimal` or `JsonValue` (all accepted by `decl_allowed_base` in src/cli/parse.blood) generate struct fields and fragment fields referencing those types in the `app` / `app.generated` namespaces, where they are not defined, and fragments get a `@derive(Show, Eq, std.Json)` that `JsonValue` does not satisfy. The generated files therefore fail `blood check` for such models. Tests assert the `Email` case only.
**Fix:** Emit local refined-type definitions (or `kardio.*` qualified references) for every wrapper type used, and suppress the `std.Json` derive for fragments containing non-`Json` wrapper types, mirroring the existing `Email` handling.

### WR-09: `kardio db` is parsed and advertised but not dispatched

**File:** `bin/kardio.blood:368-385` (dispatch falls through to `_ => "not implemented yet"`), `src/cli/templates.blood` (SKILLS text moved `db status` from "Planned" to "Available now")
**Issue:** `parse_args` accepts `db migrate|rollback|status|validate|diff|squash` with `--to` / `--db` / `--force`, and the generated `SKILLS.md` now claims `kardio db status --json` is available, but `dispatch` has no `.Db` arm — every `kardio db` invocation returns the internal "not implemented yet" error. The `dbcmd` library is exercised only by `blood test`, so a user following the docs hits a dead end.
**Fix:** Add a `run_db_command` dispatch that loads the project config/ledger and calls the `dbcmd` functions (or revert the `SKILLS.md` claim to "planned"). This was disclosed in the 03-04 summary as a follow-up; it must not ship as an advertised feature until wired.

### WR-10: `Decimal` refinement accepts non-canonical forms

**File:** `src/db_types.blood:87-112`, `src/db_types.blood:174-177`
**Issue:** `Decimal` is documented as "canonical form (no leading zeros, no trailing fraction zeros)", but its `where` predicate `is_decimal_format` accepts `001.20`, `1.0`, and `-0`. `parse_decimal` normalizes before constructing, so the parse boundary is correct, but direct construction `Decimal("001.20")` succeeds and bypasses canonicalization. `Uuid` and `Timestamp` predicates do enforce their canonical forms; `Decimal` does not.
**Fix:** Strengthen `is_decimal_format` (or add a `is_canonical_decimal` predicate) to reject leading zeros (except a lone `0`), trailing fraction zeros, and negative zero.

### WR-11: `lock_update` bypasses unique-email enforcement

**File:** `src/db.blood:412-427`
**Issue:** `lock_update_with_state` validates the updated body but never checks `email_taken` against other rows, unlike `insert_user` / `update_user` on all layers. A lock-update can set a user's email to another existing user's email, silently creating a duplicate unique value.
**Fix:** Check uniqueness (excluding the row being updated) inside `lock_update_with_state` after validation, failing with `kardio::db::unique_violation` before saving.

### WR-12: `decl_parse_annotations` silently ignores malformed `foreign_key` / `enum` tokens

**File:** `src/cli/parse.blood:349-380`
**Issue:** A malformed `foreign_key=...` (no `(` / `)`) or an `enum=` with no values is dropped without an error, and `decl_allowed_base` accepts any PascalCase type name. The resulting `ModelDecl` loses the foreign key / enum silently: generated DDL then omits the `REFERENCES` / `CHECK` constraint and drift checks see no constraint, with no diagnostic.
**Fix:** Fail with a parse error on malformed `foreign_key=` / `enum=` tokens instead of ignoring them, and restrict PascalCase acceptance to declared enums or known wrapper types.

### WR-13: `db_rollback --to` compares versions lexicographically and silently no-ops on unknown targets

**File:** `src/cli/dbcmd.blood:643-654`
**Issue:** Inclusion uses string comparison `entry.version > to_value`. For non-zero-padded versions (`9` vs `10`) the order is wrong, and an unknown `--to` value that matches nothing (or is greater than every version) returns `rolled_back: []` with no error — indistinguishable from a successful no-op rollback. The helper also relies on zero-padded versions without validating them.
**Fix:** Parse versions numerically (reject non-numeric / non-padded forms), and fail with a typed error when `--to` names no applied migration.

### WR-14: `sqlite_memory_with_migrations` claims version order but applies input order

**File:** `src/db_sqlite.blood:55-69`
**Issue:** The doc says migrations are applied "in version order", but the function iterates the caller's vector as given, without sorting or rejecting duplicate versions. Unsorted or duplicate input produces `applied` / `tables` in the wrong order, contradicting the conformance lane's stated contract.
**Fix:** Sort by `version` (and reject duplicates) before applying, or rename the function to reflect that callers must supply sorted input.

## Info

### IN-01: `write_lock_held` is a dead field

**File:** `src/db.blood:188`, `src/db_sqlite.blood:114`, `src/db_postgres.blood:72`
**Issue:** `BridgeState.write_lock_held` is initialized to `false` in both layers and in the test harness, and is never read or written anywhere. It is dead state with no reader.
**Fix:** Remove the field (or wire it to the SQLite `BEGIN IMMEDIATE` / busy-timeout logic it was presumably intended for).

### IN-02: `validate_db_config_prod` does not check `busy_timeout_ms`, and the template omits it

**File:** `src/db.blood:147-164`, `templates/kardio.toml:54-57`
**Issue:** `DbConfig` carries `busy_timeout_ms` (parsed from `[db]`) but `validate_db_config_prod` only rejects `0` for the four other timeouts, so a production config can disable the SQLite busy timeout. The generated `templates/kardio.toml` likewise omits `busy_timeout_ms`, so users cannot set it from the template even though the parser supports it.
**Fix:** Decide whether `busy_timeout_ms == 0` is acceptable in `prod` (and document it), and either add the check or add the key to the template.

### IN-03: Dynamic-SQL check has false positives on `sql.` in strings and inline comments

**File:** `src/cli/checks.blood:3465-3496` (`ck_line_dynamic_sql`)
**Issue:** Any line containing `sql.` is flagged, including string literals mentioning `sql.` and code with a trailing `// ... sql.` comment (only lines *starting* with `//` are skipped). This produces spurious `kardio::db::dynamic_sql` diagnostics that block `kardio check`.
**Fix:** Skip `sql.` matches inside string literals and trailing comments, or match a call pattern (`sql.<ident>`) rather than any `sql.` substring.

### IN-04: `bridge_commit` / `bridge_rollback` / `bridge_release_savepoint` silently no-op on empty frames

**File:** `src/db.blood:287-325`
**Issue:** Calling commit, rollback, or release-savepoint with an empty frame stack returns success instead of failing, so unbalanced transaction calls are silently accepted. `bridge_release_savepoint` also pops the outermost frame without delivering the outbox, unlike `bridge_commit`, which is indistinguishable at the layer API because `begin_transaction` and `savepoint` both push the same frame type.
**Fix:** Fail with a typed `DbError` when the frame stack is empty, and document (or encode) the distinction between a transaction frame and a savepoint frame.

### IN-05: `db_squash` concatenates up/down SQL without a separator

**File:** `src/cli/dbcmd.blood:938-948`
**Issue:** Baseline `up_content` / `down_content` are built by pushing each file's content with no separator or newline guarantee. If a migration file lacks a trailing newline, the next statement is merged onto the same line, which can corrupt the baseline SQL.
**Fix:** Push a `\n` between concatenated files (or ensure each segment ends with a newline) before writing the baseline.

---

_Reviewed: 2026-12-28T01:20:53Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
