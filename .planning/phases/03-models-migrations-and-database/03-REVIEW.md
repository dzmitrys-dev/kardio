---
phase: 03-models-migrations-and-database
reviewed: 2026-12-28T15:51:49Z
depth: standard
files_reviewed: 29
files_reviewed_list:
  - bin/kardio.blood
  - package.blood
  - src/cli/admin.blood
  - src/cli/dbcmd.blood
  - src/cli/gen.blood
  - src/cli/lower.blood
  - src/cli/map.blood
  - src/cli/templates.blood
  - src/db.blood
  - src/db_outbox.blood
  - src/db_pagination.blood
  - src/db_postgres.blood
  - src/db_sqlite.blood
  - src/db_types.blood
  - src/effects.blood
  - templates/kardio.toml
  - src/cli/admin_tests.blood
  - src/cli/dbcmd_tests.blood
  - src/cli/gen_tests.blood
  - src/cli/lower_tests.blood
  - src/cli/map_tests.blood
  - src/cli/workspace_tests.blood
  - src/db_pagination_tests.blood
  - src/db_sqlite_tests.blood
  - src/db_tests.blood
  - src/db_types_tests.blood
  - src/effects_tests.blood
  - tests/conformance/conformance_tests.blood
  - tests/conformance/pg_conformance_tests.blood
findings:
  critical: 5
  warning: 12
  info: 5
  total: 22
  necessity: 1
status: issues_found
---

# Phase 03: Code Review Report

**Reviewed:** 2026-12-28T15:51:49Z
**Depth:** standard
**Files Reviewed:** 29
**Status:** issues_found

## Summary

This review covers only the gap-closure delta since base commit `8e4bb15`
(plans 03-07 through 03-15), not the original plans 03-01..03-06 except where
touched. The prior `03-REVIEW.md` (2026-12-28T01:20) is superseded; git history
preserves it.

The claimed fixes for CR-01..CR-06 in `03-VERIFICATION.md` are present in the
bridge/hermetic lanes, but the live lanes built in 03-11/03-12 and the
generated-code path in 03-12 introduce new Critical defects that the 9/9
verification does not exercise: live transactions and `lock_update` still run
only against the in-memory bridge while CRUD writes go straight to a real
database, `kardio db rollback` never executes down SQL, the production
pagination signing key is a public constant, and `DbConfig.path`/`url` are
never populated from `kardio.toml`, so the live lanes are unreachable from
configuration. Generated `Db.*` operations are also broken for composite
primary keys and nullable numeric/refined fields, which the single-PK
fixtures do not cover.

Test files were read only for reliability (e.g. the pg live lane bypassing
config parsing by constructing `DbConfig { url: .Some(...) }` manually); no
test-only style issues are reported. Vendored copies under
`tests/fixtures/verify_app/src/` mirror `src/` and were not separately
counted. `blood check` / `blood test` / `blood lint` passing (733/733) is
treated as evidence of compilation, not of the live-lane and generated-code
correctness above.

## Critical Issues

### CR-01: Live `Db.Sqlite`/`Db.Postgres` transactions and `lock_update` run only on the in-memory bridge while CRUD writes go live

**File:** `src/db_sqlite.blood:790-831`, `src/db_postgres.blood:676-717`, `src/db.blood:413-497,546-591`
**Issue:** `begin_transaction`/`commit_transaction`/`rollback_transaction`/
`savepoint`/`enqueue_outbox` in both dialect layers delegate only to
`bridge_begin`/`bridge_commit`/`bridge_rollback`/`bridge_enqueue_outbox` on
the in-memory `BridgeState`, and `lock_update_user` calls
`lock_update_with_state(state, id, update)`, which locks/loads/validates/
saves only that bridge store. But `insert_user`/`update_user`/`delete_user`/
`query_user_page`/`insert_model` etc. in the same layers, when `path`/`url`
is set, open a fresh `sql.sqlite.Open` / `sql.pg.Pool` per call and execute
autocommitted statements. Consequences: (1) a row inserted live inside a
transaction is durable immediately and `rollback_transaction` does not undo
it, while `commit_transaction` delivers the outbox; (2) `lock_update_user`
on a live row loads from the empty bridge and fails `not_found` (or, if a
stale bridge row exists, updates only the bridge, leaving the live row
unchanged). The two-process `FOR UPDATE` proof in
`tests/conformance/pg_conformance_tests.blood` exercises raw `sql.pg.Pooled`
/ `sql.tx_write`, not the `Db.Postgres` layer, so this gap is untested.
**Fix:** In the live lanes, make transactions and lock-update operate on the
same live connection/transaction as the CRUD calls (e.g. hold a live
transaction handle in layer state, route CRUD through it while a
transaction is open, and implement `lock_update` via `SELECT ... FOR UPDATE`
in `sql.tx_write` as `postgres_live_update_user` already does). Until then,
`DbBridge` methods in live lanes must fail with a typed `DbError` rather than
silently acting on the bridge.

### CR-02: Hardcoded, public pagination signing key used in all production paths

**File:** `src/db_pagination.blood:86-88`, `src/db_sqlite.blood:654`, `src/db_postgres.blood:516`, `src/effects.blood:276`, `src/cli/lower.blood:618,809,823`
**Issue:** `pagination_signing_key()` returns the constant `[0x4bu8; 32]`
(`"K"` repeated), and every production call site — `Db.Memory`,
`Db.Sqlite`, `Db.Postgres`, and the generated `Db.query_*` /
`validate_page_params_errors` / `query_model_page` code — passes this key.
The HMAC-SHA256 cursor signature therefore provides no integrity: anyone
with the source can mint, tamper, and re-sign arbitrary cursors. The
doc comment says production layers must supply a `KARDIO_SECRET_KEY` /
`kardio.Crypto`-derived key, but no such wiring exists anywhere in the
delta. This defeats the purpose of the 03-10 signed-cursor work.
**Fix:** Derive the signing key from the configured secret (e.g.
`KARDIO_SECRET_KEY` via the security layer) at layer construction and pass
it through `DbPaged`/`DbModel` and generated code; fail closed when no key
is available in production. Keep `pagination_signing_key()` only for
deterministic test lanes, clearly gated, or remove it.

### CR-03: `kardio db rollback` never executes down SQL against the live database

**File:** `bin/kardio.blood:430-447`, `src/cli/dbcmd.blood:830-955`
**Issue:** The `rollback` arm calls only `db_rollback`, which verifies down
checksums, drops the table from the tracked `live_tables`, removes applied
entries, and persists the ledger. It never applies the down SQL through
`sql.migrate` or a `DbMigrateLive` lane — unlike `migrate`, which runs
`DbMigrateLive.apply_pending` before `db_migrate`. After a successful
rollback, the live SQLite/Postgres database still contains the table and
its data, while the ledger reports the migration rolled back and `db status`
/ `db diff` see only the tracked state. The built-binary gate in
03-13/03-15 proves only the ledger behaviour.
**Fix:** Add a live down-migration lane (e.g. `DbMigrateLive` rollback that
executes the verified down SQL in reverse order through `sql.Db`, before
persisting the ledger), or make `db_rollback` fail explicitly when a live
lane is configured rather than reporting success.

### CR-04: Generated `Db.*` operations are broken for composite primary keys and no-PK models

**File:** `src/cli/lower.blood:163-177,631-713,744-801`
**Issue:** `lower_primary_keys` falls back to `fields[0]` when no field is a
primary key, and `lower_db_ops` then treats every primary-key field as
non-persisted (`non_pk` excludes all PKs) and uses only `keys[0]` for
`get`/`update`/`delete` (`keys[0].name` at the `get_model`/`update_model`/
`delete_model` calls). The generated `_decode` builds `app.<Model> { id, ...non_pk }`,
so a model with two primary-key fields generates a struct literal missing
the second key — it does not compile — and even if it compiled, `get`/`update`/
`delete` would key by the first field only, ignoring the rest of the tuple.
A model with zero fields traps on `keys[0]` during generation. The fixture
in `tests/fixtures/verify_app` uses only single-PK `User`/`Invoice`, so this
is untested despite SC5's composite-key claim (which holds only for
migration metadata / `admin_resources`).
**Fix:** Either generate `DbModel` calls keyed by the full PK tuple (requires
a `DbModel` lookup API beyond `id`), or restrict generated `Db.*` ops to
single-PK models and emit a typed error for composite/no-PK models at
generation time instead of generating incorrect code.

### CR-05: `DbConfig.path`/`url` are never populated from `kardio.toml`, so live lanes are unreachable from configuration

**File:** `src/db.blood:130-145`, `src/cli/project.blood:1592-1612`, `templates/kardio.toml:54-56`
**Issue:** `parse_db_config_text` parses only the five `*_ms` timeout keys and
constructs `DbConfig { statement_ms, lock_ms, idle_ms, transaction_ms,
busy_timeout_ms }` with `path`/`url` left at their `.None` defaults.
`project.blood`'s `parse_db_config` is a thin wrapper over it and also
never sets `path`/`url`. The template declares `[db] driver` and
`[db] url = "{{db_url}}"`, but those values are ignored. The only callers
that set `path`/`url` are tests constructing `DbConfig { path: .Some(...) }`
/ `DbConfig { url: .Some(...) }` manually (e.g.
`tests/conformance/pg_conformance_tests.blood:29`), and generated apps
provide `kardio.Db.Memory` only. An application started from `kardio.toml`
therefore always runs the hermetic bridge lane, even when a database URL
is configured.
**Fix:** Parse `driver`/`url` (and the SQLite path) from `[db]` into
`DbConfig.path`/`DbConfig.url` (mapping `memory://` to `.None` for the
test profile), and make the runtime layer selection use the parsed config
instead of hardcoding `Db.Memory`.

## Warnings

### WR-01: Live `query_user` / `user_count` silently swallow `sql.Error` and return empty / 0

**File:** `src/db_sqlite.blood:614-632,661-673`, `src/db_postgres.blood:468-490,523-539`
**Issue:** In the live lanes, `query_user` returns `[]` on any `sql.Error`
and `user_count` returns `0u64`, while the adjacent `query_user_page`
fails with a typed `DbError`. A downstream outage, bad migration, or pool
failure is indistinguishable from an empty table / zero users. This is
also inconsistent across the `Db` service face (which has no `fails`
clause on `query_user`/`user_count`), so callers cannot detect the outage
at all. The 03-11 SUMMARY disclosed this as known debt; it remains in the
delta.
**Fix:** Change `query_user`/`user_count` to fail with `DbError` (or return
`Result`), and propagate `sql.Error` in the live lanes exactly as
`query_user_page` does.

### WR-02: `ensure_model_table` creates the schema from the first caller, including reads

**File:** `src/db_sqlite.blood:384-401,437-445,462-468`, `src/db_postgres.blood:209-226,260-268,285-292`
**Issue:** `sqlite_live_get_model`/`sqlite_live_query_model` and the
Postgres equivalents call `ensure_model_table` with an empty `values`
list, which creates the table with all-`TEXT` columns
(`sqlite_val_type`/`postgres_val_type` fall through to `TEXT` when
`i >= values.len()`). If a read happens before any insert, the table is
created with the wrong affinity / type, and a later insert (which also
calls `ensure`, now a no-op under `IF NOT EXISTS`) stores `Int`/`Real`
values into `TEXT` columns — on SQLite this changes their affinity, and
on Postgres a `BIGINT`/`DOUBLE PRECISION` parameter into a `TEXT` column
fails. The schema therefore depends on call order, and `get_model` has a
write side effect.
**Fix:** Derive column types from the model declaration / `columns` metadata
(never from the first row's values), and make `get`/`query` read-only —
create the table only on insert, or in an explicit migration step.

### WR-03: `ensure_model_table` DDL built by string concatenation with unescaped identifiers

**File:** `src/db_sqlite.blood:384-399`, `src/db_postgres.blood:209-225`
**Issue:** The DDL is built by `ddl.push(mt.table_name)` and
`ddl.push(mt.columns[i].clone())` inside double quotes, without escaping
`"` (doubling it). A table or column name containing `"` breaks out of the
quoted identifier and injects arbitrary DDL into `sql.exec_script`. The
other templates in the same files correctly use `push_ident` /
`sql.tmpl` `b.ident`, so this path is an inconsistent, injectable
exception. Model names currently come from developer-controlled files, so
this is not a runtime user-input exploit today, but the public
`ensure_model_table` helpers accept arbitrary strings.
**Fix:** Build the DDL with `push_ident` (or escape `"` by doubling it) for
table and column names, as the other templates do.

### WR-04: `paginate_model_rows` Int/Real cursor after-test is inconsistent with the numeric sort

**File:** `src/db_pagination.blood:418-443,467-482`
**Issue:** `sort_model_rows` compares `Int`/`Real` values numerically via
`compare_model_vals`, but the cursor after-test special-cases `Int` by
comparing decimal-string length then lexically, and falls through to
lexical string comparison for `Real`. For negative `Int` values the
length rule is inverted (`-10` has length 3 > `-2` length 2, so it is
treated as greater), and `Real` values such as `10.0` vs `2.0` compare
lexically. A cursor minted at the last row can therefore skip or repeat
rows, unlike `paginate_users`/`sort_users_by_key` which special-case `id`
numerically.
**Fix:** Compare `Int` values as integers and `Real` values numerically in
the after-test (e.g. parse both sides, or carry the sort value in a typed
form), mirroring `compare_model_vals`.

### WR-05: Cursor signature payload uses unframed `\0` separators, so tampered payloads can verify

**File:** `src/db_pagination.blood:106-116,211-222`
**Issue:** `cursor_payload_bytes` joins `sort_key`, decimal `id`,
`sort_value`, and `filter_hash` with single `\0` bytes and no length
prefixes. Distinct payloads can produce identical byte strings, e.g.
`(id=12, sort_value="34")` and `(id=1, sort_value="2\034")` both hash
to `"s\012\034\0f"`. A client holding a valid signed cursor can re-encode
the payload with a different `id`/`sort_value` boundary, keeping the
original signature, and `decode_cursor` will accept it (the sort-key and
filter-hash checks do not constrain `sort_value`). This undermines the
keyed-signature integrity added in 03-10.
**Fix:** Frame each field with a length prefix (or use a structured
encoding such as JSON with explicit fields) before signing, rather than
bare `\0` separators.

### WR-06: CLI `db diff` never reports `changed` — `db_diff_typed` is unreachable from the binary

**File:** `bin/kardio.blood:493`, `src/cli/dbcmd.blood:1133-1135,1168-1195`
**Issue:** The `diff` arm calls `db_diff(...)`, the wrapper that delegates
to `db_diff_with_files` with an empty file list, so `db_diff_typed` (the
only source of `changed` entries) is never run from the CLI. `db_squash`
does use `db_diff_with_files`, so `changed` appears only there. The
03-09 SUMMARY claims `db_diff_with_files` merges `db_diff_typed` into
`changed`, but the built binary does not. `db_squash` also hardcodes the
`"sqlite"` dialect at `src/cli/dbcmd.blood:1223` regardless of the
project's dialect.
**Fix:** Call `db_diff_with_files` from the `diff` arm with
`db_load_migration_files(root)?`, and pass the configured dialect to
`db_squash`'s diff instead of `"sqlite"`.

### WR-07: Migration ordering and applied-check use lexicographic / string equality, not numeric versions

**File:** `src/cli/dbcmd.blood:403-423,600-607,660-672,784-819`, `src/cli/output.blood:326-329`
**Issue:** `db_list_files` sorts migration filenames with `sorted_strings`
(lexicographic), so `0010_...` sorts before `0002_...` and `10_...`
before `2_...`. `db_pending_sql_migrations` preserves that order while
commenting that `sql.migrate` sees "strictly ascending versions", and
`db_migrate` applies `pending_plan` in the same order. Separately,
`db_is_applied` compares version strings, so an applied `"0001"` and a
file `"1"` (both numeric 1) are treated as different versions and the
file is re-applied / reported pending. The numeric `db_rollback` fix in
03-09 did not fix ordering or dedup for `db_migrate`.
**Fix:** Sort pending/applied migrations by parsed numeric version
(`db_parse_version_u64` / `db_version_i64`) before applying, and dedup by
numeric version rather than string equality.

### WR-08: `parse_decimal` rejects large finite decimals via `f64`

**File:** `src/db_types.blood:253-277`
**Issue:** After normalizing, `parse_decimal` calls `std.num.parse_f64`
and rejects the value when the result is non-finite. A syntactically
valid, arbitrary-precision decimal string such as a 400-digit integer
overflows `f64` to infinity and is rejected as `invalid_decimal`, even
though `Decimal` is a canonical string type whose value is never
converted to `f64` (the returned `Decimal` is the normalized string).
This makes `parse_decimal` reject valid values based on an unrelated
representation limit.
**Fix:** Validate finiteness from the syntax/normalization only (e.g.
reject empty, exponent, or non-digit forms already handled), and drop
the `parse_f64` round-trip.

### WR-09: `db_squash` concatenates files without separators and deletes old files before persisting the ledger

**File:** `src/cli/dbcmd.blood:1237-1269`
**Issue:** `up_content`/`down_content` are built by `up_content.push(f.up_content)`
for each file with no separator or newline guarantee; if a file does not
end with `\n`, the next file's first line merges into the last line of
the previous file, corrupting the baseline SQL. The old migration files
are then deleted (lines 1253-1260) before `db_save_ledger` runs; a
failure or crash in between leaves a ledger pointing at deleted files
(`db_validate` then reports missing files). The same reverse-order
concatenation is used for the destructive-guidance down SQL.
**Fix:** Join file contents with `\n` (or preserve each file's trailing
newline), and persist the new ledger before deleting the superseded
files, or delete only after a successful save.

### WR-10: `lock_update_with_state` retries 3 immediate attempts, not `lock_ms`

**File:** `src/db.blood:546-591`
**Issue:** The retry loop fails with `lock_timeout` after 3 immediate
attempts with no delay or elapsed-time check, and never reads
`config.lock_ms` (default 10000). Under real contention it fails
spuriously even when the holder would finish well within the timeout.
The row lock is also a `locked: Vec<u64>` flag that is only held between
individual `state.with` blocks, so the mutex is released during
validation and the unique check; other CRUD paths do not check the flag,
so the lock does not serialize updates against concurrent inserts or
deletes.
**Fix:** Retry based on elapsed time against `lock_ms` (with backoff),
hold the lock across load/validate/save, or move the whole operation
into one `state.with` block; make other write paths respect the row lock.

### WR-11: `insert_model`/`update_model` trap on empty `columns`

**File:** `src/db_sqlite.blood:683,723`, `src/db_postgres.blood:553,601`
**Issue:** The live `insert_model`/`update_model` error branches use
`columns[0].clone()` to name the field for `unique_violation`. When
`columns` is empty (a model with only a primary key), the index traps
instead of returning the typed `ValidationErrors`/`DbError`. The same
pattern is absent from the bridge paths, which do not use `columns[0]`.
**Fix:** Guard with a `columns.get_cloned(0)` fallback (e.g. field `"id"`)
or omit the field name when `columns` is empty.

### WR-12: SQLite `users` migration lacks `IF NOT EXISTS`, unlike Postgres, and is re-run on every live operation

**File:** `src/db_sqlite.blood:96-98,236-299`, `src/db_postgres.blood:66-68`
**Issue:** `sqlite_users_migrations` uses `CREATE TABLE users (...)` with
no `IF NOT EXISTS`, while `postgres_users_migrations` uses
`CREATE TABLE IF NOT EXISTS users ...`. Every live SQLite operation
(`sqlite_live_insert_user`, `sqlite_live_get_user`, etc.) re-runs
`sql.migrate(sqlite_users_migrations())`. If the table was created
outside `sql.migrate`'s own ledger (e.g. by `kardio db migrate`'s file
migrations), the next live operation attempts `CREATE TABLE users`
again and fails, whereas the Postgres lane is idempotent. The two live
lanes therefore do not have the same re-open behaviour.
**Fix:** Use `CREATE TABLE IF NOT EXISTS users ...` in
`sqlite_users_migrations` to match Postgres, and/or coordinate the
`sql.migrate` ledger with the Kardio ledger so re-open is a no-op.

## Info

### IN-01: Stale header comments claiming `sql` is unbound / live wiring deferred

**File:** `src/db_types.blood:9-17`, `src/cli/dbcmd.blood:5-17`
**Issue:** Both headers state that `sql.Val` / `sql.*` are not bound in
this package and that live wiring is deferred, but `package.blood` now
declares `sql`, `bsqlite`, `sql.sqlite`, and `sql.pg`, and
`src/db_pagination.blood` / `src/db_sqlite.blood` / `src/db_postgres.blood`
use `sql.Val`, `sql.Query`, and `sql.migrate`. The comments mislead a
reader about which lanes are live.
**Fix:** Update the headers to describe the current `sql` dependency and
live lanes.

### IN-02: `DbVal` mirror is only used by tests, not by production lanes

**File:** `src/db_types.blood:296-417`
**Category:** necessity
**Issue:** The `DbVal` enum and the `*_to_db_val` / `*_from_db_val`
helpers exist to mirror `sql.Val` because it was previously unbound.
Since 03-11, production lanes use `sql.Val` directly (`model_*_template`,
`DbModel` row stores), and the only call sites for `DbVal` helpers are
`src/db_types_tests.blood`. The mirror is a generality-without-instantiation
in production code.
**Fix:** Remove `DbVal` and its helpers (or keep them only in tests if they
are needed to exercise the encode/decode helpers), and let production
code use `sql.Val` directly.

### IN-03: `decode_cursor` verifies the signature twice

**File:** `src/db_pagination.blood:211-222`
**Issue:** `decode_cursor` first compares the hex `signature` with
`std.crypto.ct_eq`, then hex-decodes it and calls
`std.crypto.hmac_sha256_verify` over the same payload bytes. The second
check is redundant — the first already proves the signature is the
expected HMAC — and the hex decode / second verify adds a second failure
path for a malformed signature.
**Fix:** Keep one verification (either `ct_eq` on the hex form or
`hmac_sha256_verify` on the decoded bytes), not both.

### IN-04: `postgres_lock_sql` / `postgres_advisory_lock_sql` are test-only helpers that build SQL by concatenation

**File:** `src/db_postgres.blood:41-59`
**Issue:** These public helpers concatenate `table`/`id_column`/`model`
directly into SQL text and are used only by tests asserting the string
contains `FOR UPDATE` / `pg_advisory_xact_lock`. No production code calls
them (the live lock path uses `postgres_select_for_update_template` with
`push_ident`). They are dead-ish public API and an injection pattern if
ever reused.
**Fix:** Delete them, or replace them with `push_ident`-based builders if
they are needed for documentation; keep the test assertion on the real
template.

### IN-05: `admin_resources` in `kardio map --json` is not in `schemas/map.schema.json`

**File:** `src/cli/map.blood:151-152,411-441`
**Issue:** `MapResult` gained an `@std.Json(omit_empty) admin_resources`
field for fullstack apps, but `schemas/map.schema.json` still declares
`additionalProperties: false` without `admin_resources` (disclosed debt
in `03-VERIFICATION.md` and 03-14). Strict schema validators will reject
fullstack `map --json` output until the schema is updated.
**Fix:** Add `admin_resources` to `schemas/map.schema.json` (bumping
`schema_version` if the change is breaking for strict consumers) and add
a schema test for fullstack output.

---

_Reviewed: 2026-12-28T15:51:49Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
