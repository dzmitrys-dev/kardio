# Phase 3: Models, Migrations, and Database - Research

**Researched:** 2026-12-27
**Domain:** Blood 0.0.24 `pkg/sql` / `pkg/pg` / `pkg/bsqlite` lowering to generated typed SQL operations, ordered migrations, dialect conformance, transactions/outbox, pagination
**Confidence:** HIGH for Blood 0.0.24 API surface as exposed in the toolchain `pkg.sig` and for locked CONTEXT decisions; MEDIUM for dialect-mapping and timeout/cursor defaults (no verified Blood source for those values); LOW for anything requiring a runtime probe against a live PostgreSQL/SQLite (no `psql`/`sqlite3` in this environment)

## User Constraints (from CONTEXT.md)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

- **D-01:** `kardio.Table` is lowered by **codegen only** (`kardio gen`/`kardio check`), not by a package `@deriver`. Codegen parses model declarations and generates plain Blood SQL wrappers over `sql.Table`/`sql.Row`/query fragments, so refined fields (e.g. `email: Email`) work by construction where `@derive(sql.Table)` refuses them. This resolves SPEC §9's derive-vs-codegen question for Phase 3 and supersedes the "compare both" prototype note in ROADMAP. — **Reversibility:** costly — every generated operation, migration, and check diagnostic depends on the codegen lowering path; switching to a derive would require re-generating all apps.
- **D-02:** Generated per-model operations are **concrete typed methods on `kardio.Db`** (extending the seed `Db.insert_user`/`Db.get_user` pattern), not generic helpers or standalone functions. Handlers declare `needs { kardio.Db }` and never write dynamic SQL. — **Reversibility:** costly — handler signatures, generated tests, and `Db.Memory` conformance all key off this service shape.
- **D-03:** Relations, foreign keys, indexes/unique constraints, defaults, timestamps, enums, JSON, arrays and composite keys are declared **in the model declaration itself** — one fact, once. Codegen derives SQL mapping, migration DDL, drift checks and admin metadata from it; no separate mapping file. — **Reversibility:** costly — model files, migration generator, and `kardio check` drift logic all read this single source.
- **D-04:** Mapper-style query operations use **typed query fragments** built from model fields (no raw SQL strings in handlers), and refined fields go through a **parse boundary** returning `kardio.ValidationError` with the exact field; direct construction traps. Validation collects **multiple field errors** and runs before any side effect. — **Reversibility:** costly — the fragment API is the Phase 4 `linq` bridge surface; changing it would break both styles.
- **D-05:** Phase 3 ships typed wrapper types for **UUID, timestamp, decimal, and JSON** fields (ROADMAP prototype-first item), dialect-mapped per backend (e.g. SQLite text/real vs PostgreSQL `uuid`/`numeric`/`jsonb`). Raw `str`/`f64` must not leak into model fields for these kinds.
- **D-06:** Minimum generated op set per model is **`insert`, `get`, `update`, `delete`, `query`** (MOD-03). `upsert` and `count` are deferred (see Deferred Ideas). Each op is typed, declares `needs`/`fails`, and validates refinements before any side effect.
- **D-07:** DB constraint violations (unique, FK, check) map to the **same typed `ValidationError` shape** as refinement failures (field + stable code), collecting multiple errors, with no side effects on failure. Handlers see one error type for validation and constraints. — **Reversibility:** costly — Phase 2's 422 mapping and Phase 5 form error rendering depend on this unified shape.
- **D-08:** Model declarations live in **`app/models/` — one file per model**, holding refined types and the `kardio.Table` declaration. `kardio gen model` scaffolds model + migration + tests; `gen resource` adds actions (views arrive in Phase 5). — **Reversibility:** costly — canonical layout enforced by `kardio check` (Phase 1/2 precedent).

- **D-09:** The **model is the source of truth**; `kardio gen` generates ordered SQL migrations from it (sequential numbering `0001_<slug>.sql`, Phase 1 convention). Hand edits are allowed but drift is reported. — **Reversibility:** costly — migration generator, drift checks, and generated tests all assume model→migration derivation.
- **D-10:** Migrations are **generated SQL files** applied via `sql.migrate`/`sql.Migration`, with **SHA checksums** and `db validate`/`diff`/`squash`. No typed migration DSL in Phase 3 (MOD-06 lifecycle is covered by SQL + checksums + guardrails; see Deferred Ideas).
- **D-11:** `kardio db status --json` reports applied/pending migrations plus **drift entries** (`table`, `model`, `missing_columns`, `extra_columns`). `kardio check` **exits 1 on drift** (MIG-01/MIG-02), not a warning. — **Reversibility:** costly — exit-code contract is consumed by agents and CI.
- **D-12:** Phase 3 migration lifecycle includes **`db diff`, squash/baseline, and destructive-migration warnings** with rollback guidance (MOD-06), in addition to `migrate`/`rollback [--to VERSION]`/`status`.

- **D-13:** `kardio.Db.Memory` guarantees parity for the **documented subset: CRUD (`insert`/`get`/`update`/`delete`/`query`) + constraints + validation** — same typed ops and error shapes as SQLite/PostgreSQL, enough for deterministic `provide { kardio.Db.Memory, ... }` handler tests. Full relational/SQL semantics (joins, aggregates, full transactions) are out of the Phase 3 subset.
- **D-14:** SQLite vs PostgreSQL differences are handled by **dialect-mapped generated SQL** from one model declaration (types, JSON, UUID, timestamps). The author writes no dialect-specific code; conformance runs the same tests on both backends.
- **D-15:** One **shared conformance suite** (MOD-07) runs the documented subset against **SQLite, PostgreSQL, and `Db.Memory`**; the suite documents what is and is not in the subset. CI runs SQLite+Memory by default; PostgreSQL is opt-in.
- **D-16:** Divergence between `Db.Memory` and a SQL layer **inside the documented subset is a conformance failure** (gate), not a warning. Behavior outside the documented subset is explicitly out of scope, not a failure.

- **D-17:** `kardio.Db.transaction` is built on a **bridge prototype wrapping `sql.Db`** (ROADMAP prototype-first), because `pkg/sql` keeps its transaction hooks private. The bridge supports **nested transactions/savepoints**; handlers still declare only `needs { kardio.Db }` — the bridge is internal. Phase 4 depends on this prototype for the `linq` bridge. — **Reversibility:** costly — both data-access styles and Phase 4 depend on the bridge shape.
- **D-18:** Queue/Mail/Hub side effects inside a transaction are recorded in a **transactional outbox and delivered only after commit** (enqueue-after-commit default, DB-03, at-least-once + dedupe keys). Rollback discards them; a request never waits for Queue/Mail.
- **D-19:** Phase 3 enforces **statement, lock, idle, and transaction timeouts** with safe defaults configurable in `kardio.toml` `[db]`; expiry ends with a typed `DbError`, never a hang (DB-06).
- **D-20:** `Page<T>`/`PageParams` support **both limit/offset and cursor modes** with a **mandatory max limit** and **deterministic ordering** (stable sort key), with a JSON envelope (DB-04). **DX-02 lock-update:** one `kardio.Db` call locks a row, applies a function, and saves the result in one transaction; two processes changing the same row on PostgreSQL never lose an update.

### the agent's Discretion

- Exact stable error codes for constraint→`ValidationError` mapping (e.g. `kardio::db::unique_violation`) and timeout error shapes.
- Exact timeout default values (statement/lock/idle/transaction) and `[db]` config key names.
- Exact cursor encoding and `Page<T>` JSON envelope field names, and the typed view component for pagination (Phase 5 renders it).
- Bridge implementation details (savepoint naming, `sql.Db` wrapping) — prototype first, then lock.
- Exact generated SQL fragment shapes for typed query operations and wrapper-type APIs for UUID/timestamp/decimal/JSON.
- `db diff`/`squash`/destructive-warning UX details (e.g. `--force` flag, warning codes).

### Deferred Ideas (OUT OF SCOPE)

- Optional ActiveRecord-style query layer and `linq` v0.4.1 pin/integration — Phase 4 (AR-01..06); depends on the Phase 3 bridge prototype (D-17).
- Seeds/factories (`DB-05`) — Phase 7.
- `upsert` and `count` generated ops — deferred from the Phase 3 op set (D-06); may land in Phase 4.
- Typed migration DSL — deferred; Phase 3 locks generated SQL + checksums (D-10).
- Raw SQL escape hatch in handlers — deferred; Phase 3 locks typed query fragments (D-04).
- Full relational `Db.Memory` parity (joins, aggregates, full transaction semantics) — deferred; Phase 3 locks documented CRUD+constraints+validation subset (D-13).
- Full admin auto-discovery implementation — Phase 10; Phase 3 only exposes shared model metadata (D-03).
</user_constraints>

## Project Constraints (from AGENTS.md)

- Blood 0.0.24 is the target; before editing Blood code read `~/.blood/toolchains/v0.0.24/share/skill/SKILL.md` (or `blood guide language|effects|testing`) [VERIFIED: AGENTS.md:39-41].
- Canonical style: explicit `needs`/`fails`, validation through `where` refinements, services/layers instead of global state, tests through `provide { ... }` [VERIFIED: AGENTS.md:49-50].
- Do not put `@kardio.*` or `@derive(kardio.Table)` in `src/`; those are target-surface examples in docs only [VERIFIED: AGENTS.md:51-53].
- Every phase criterion is a hypothesis: prove on `site/demo/shop`, record command/exit/`file:line` in `<NN>-VERIFICATION.md` `## Phase Gate`, cover happy/boundary/multi-error/authz/timeout/outage/concurrency/dialect/upgrade/contract paths; use `verify.breaks` and `.planning/gate-evidence/<phase>/` [VERIFIED: AGENTS.md:56-67].
- Default `provide { ... }` prelude must stay hermetic: no Docker, ports, network, wall-clock; live SQL/chaos are opt-in lanes [VERIFIED: AGENTS.md:63].
- `blood check` + `blood test` + `blood lint` (0 findings) before a commit [VERIFIED: AGENTS.md:69-78].
- Docs in step: CLI/API changes update `docs/CLI.md`, `docs/SPEC.md`, `templates/SKILLS.md`, `schemas/`, `site/src/data/status.ts` etc. in the same push; do not describe planned behaviour as working [VERIFIED: AGENTS.md:7-26]. Phase 3 is therefore a docs-update phase, not only code.
- JSON schemas are stable contracts; bump `schema_version` for breaking changes [VERIFIED: AGENTS.md:54].

## Phase Requirements

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| MOD-01 | Models in `app/models/` combine `std.Json` + `kardio.Table(name: "...")`; `gen`/`check` lower to SQL mapping, SELECT/INSERT/UPDATE fragments, schema metadata; refined `Email` works [VERIFIED: docs/SPEC.md:294-324; docs/IMPLEMENTATION-NOTES.md:82-83] | Codegen-only D-01; extend `parse_model_declarations`/`lower_models`; refined-field parse boundary (§ Architecture) |
| MOD-02 | Validation in refined `where` types; untrusted input via validating boundary → `kardio.ValidationError` exact field; direct construction traps; `check --json` reports field + patch hint [VERIFIED: docs/SPEC.md:260-292] | Seed `parse_email`/`Email` [VERIFIED: src/types.blood:101-110, src/validation.blood:4-12]; multi-error extension needed (§ Pitfalls) |
| MOD-03 | Per-model typed operations (`insert`, `get`, `update`, `query`, …) generated from declarations; handlers contain no dynamic SQL | D-02/D-06; concrete `Db` methods over `sql.Query`/`sql.Table` fragments |
| MOD-04 | Metadata: relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys; `check`/`db status` validate; admin consumes same metadata | D-03; current `ModelField`/`ModelDecl` carry only `name/type_name/nullable/primary_key` [VERIFIED: src/cli/parse.blood:5-20] — parser must grow; `sql.ColumnDef` lacks FK/index/composite [VERIFIED: pkg.sig:12159] |
| MOD-05 | Validation returns multiple field errors with stable codes; DB constraint violations map to same typed `ValidationError` shape; no side effects on failure | D-04/D-07; `sql.Error` has `UniqueViolation`/`ForeignKeyViolation`/`Constraint` [VERIFIED: pkg.sig:11924] |
| MOD-06 | Migration tooling: typed SQL migration DSL/generator, checksums/`db validate`, `db diff`, squash/baseline, destructive warnings with rollback guidance | D-09..D-12; `sql.Migration{version,name,up}` + `sql.Migration.checksum` + `sql.migrate` [VERIFIED: pkg.sig:11937-11939] — **up-only** in the sig; `down`/rollback is Kardio-owned (§ Pitfalls) |
| MOD-07 | Shared conformance suite: schema metadata, constraints, validation mapping, migrations across SQLite, PostgreSQL, `Db.Memory` for documented subset | D-13..D-16; `sql.sqlite.MemoryWith{migrations}`, `sql.pg.Pooled`, `Db.Memory` seed pattern |
| DB-01 | `kardio.Db` provides SQLite (`pkg/sql`+`bsqlite`) and PostgreSQL (`pkg/pg`) layers validating refinements before side effects, typed per-model ops | `sql.sqlite.Open/Memory`, `sql.pg.Open/Pooled` [VERIFIED: pkg.sig:12004-12007,12133-12135] |
| DB-02 | `kardio.Db.Memory` deterministic in-memory parity for documented subset | D-13; seed `Db.Memory` [VERIFIED: src/effects.blood:29-56] |
| DB-03 | `kardio.Db.transaction` in both styles; enqueue-after-commit default; transactional outbox primitives | D-17/D-18; `sql.tx`/`sql.savepoint`/`sql.InTx` [VERIFIED: pkg.sig:12173-12189] |
| DB-04 | `Page<T>`/`PageParams`: limit/offset + cursor, mandatory max limit, deterministic ordering, JSON envelope, typed view component | D-20; no `Page` exists yet in `src/` [VERIFIED: grep, no hits]; cursor keyset pattern [CITED: Zalando REST guidelines §160; GitLab pagination guidelines] |
| DB-06 | Statement, lock, idle, transaction timeouts have safe defaults, end with typed error | D-19; PostgreSQL defaults are all `0` (disabled) [CITED: postgresql.org/docs/current/runtime-config-client.html]; `pg.Config`/`PoolConfig` in sig have **no** timeout fields [VERIFIED: pkg.sig:9910-9911,12016] — defaults must be Kardio-set |
| MIG-01 | Ordered SQL migrations aligned with `kardio.Table` models; `db migrate|rollback|status` in order; `status --json` applied/pending + drift (`table`,`model`,`missing_columns`,`extra_columns`) | D-09..D-11; existing `0001_<slug>.sql` max+1 convention [VERIFIED: src/cli/gen.blood:223-249]; CLI shape [VERIFIED: docs/CLI.md:288-312] |
| MIG-02 | `kardio check` verifies `migrations/` against `kardio.Table` definitions, reports schema/SQL contract diagnostics | D-11; `check.schema.json` already has contract kinds `sql`/`schema` [VERIFIED: schemas/check.schema.json:47] |
| DX-02 | One `kardio.Db` call locks a row, applies a function, saves result in one transaction | D-20; `sql.Tx` + `TxMode.Immediate` / `tx_write` [VERIFIED: pkg.sig:12175-12177]; `SELECT … FOR UPDATE` has **no** builder in sig (probe required) |
</phase_requirements>

## Summary

Phase 3 is not a new Blood API problem — it is a **lowering** problem. Blood 0.0.24 already ships the primitives the framework needs: a typed `sql.Query` fragment builder, `sql.Table`/`sql.Row`/`sql.Patch` traits with derives, `sql.Tx`/`sql.savepoint`, `sql.Migration`+`sql.migrate`, and SQLite/PostgreSQL `sql.Db` layers [VERIFIED: pkg.sig:11898-12250]. What it does **not** ship is a shareable `kardio.Db` service over those primitives, any mapping for refined fields, any metadata for relations/indexes/composite keys, any `down` migration, or any timeout configuration [VERIFIED: pkg.sig:11898, 11937-11939, 12159; docs/IMPLEMENTATION-NOTES.md:82-89]. CONTEXT D-01..D-20 therefore lock the correct shape: parse model declarations once, generate concrete `kardio.Db` methods and dialect-mapped SQL fragments, and wrap the unshareable `sql.Db` behind a shareable bridge with nested-transaction support.

The seed already proves the target pattern in miniature: `Db.Memory` is a `shareable service` over a `Mutex<DbState>`, validates with `parse_email` *before* allocating an id or touching state, and exposes concrete `insert_user`/`get_user` [VERIFIED: src/effects.blood:6-56; src/validation.blood:4-12]. Phase 3 generalises that from one hand-written model to generated models, then adds two genuinely hard pieces the seed does not touch: the `sql.Db` bridge (nested transactions/savepoints, outbox-after-commit, lock-update) and dialect conformance (SQLite `TEXT`/`REAL` vs PostgreSQL `uuid`/`numeric`/`jsonb`).

**Primary recommendation:** Build the bridge prototype first, against `sql.sqlite.Memory` (deterministic, migrations-in-options) and a real PostgreSQL pool only as an opt-in lane — then generate models on top of it. Do not extend `sql.Table` derive; do not put timeouts or `FOR UPDATE` into generated SQL until a probe proves the `sql.Query` builder supports them.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| Model declaration parsing (refinements, relations, indexes, enums, composite PK) | CLI / codegen (`src/cli/parse.blood`, `lower.blood`) | — | Unloaded `app/models/*.blood` are target surface; only codegen can see them before compile [VERIFIED: docs/IMPLEMENTATION-NOTES.md:125-131; src/cli/parse.blood:412] |
| Generated typed ops (`insert`/`get`/`update`/`delete`/`query`) | Generated `app/generated/` + `kardio.Db` service (`src/`) | `sql.Db` layers | Handlers declare `needs { kardio.Db }`; generated code is the only place allowed to touch `sql.*` [VERIFIED: D-02; docs/SPEC.md:344-345] |
| Dialect mapping (types, JSON, UUID, timestamps, `RETURNING`, arrays) | Codegen (model → per-dialect fragments) | `sql.DialectCaps` at runtime | One declaration, two SQL shapes; `DialectCaps` fields exist but values are not in the sig — probe [VERIFIED: pkg.sig:11921-11922] |
| `kardio.Db` bridge (nested tx/savepoints, outbox, timeouts, lock-update) | `kardio.Db` shareable service layer over `sql.Db` | `sql.Tx`/`sql.InTx` | `sql.Db` is a plain (non-shareable) `service`; worker handlers may only `needs` shareable services [VERIFIED: pkg.sig:11898; docs/IMPLEMENTATION-NOTES.md:88-89; docs/SPEC.md:206-212] |
| Migrations (`migrate`/`rollback`/`status`/`validate`/`diff`/`squash`) | CLI (`src/cli/`) | `sql.migrate`/`sql.Migration` | `sql.migrate` is up-only and returns `u64`; applied-tracking, `down`, checksums, drift are Kardio-owned [VERIFIED: pkg.sig:11937-11939] |
| Validation / constraint → `ValidationError` | Generated ops + persistence boundary | `sql.Error` mapping | Refinements trap on direct construction; only parse boundaries return errors [VERIFIED: docs/SPEC.md:274-292; src/validation.blood:4-12] |
| Pagination `Page<T>`/`PageParams` | `kardio.Db` generated `query` + pure `Page` types | Phase 5 view component | Deterministic ordering + max limit are server-side; view rendering is Phase 5 [VERIFIED: D-20] |
| `Db.Memory` conformance | Test layers (`provide { Db.Memory }`) | Shared conformance suite | Deterministic, hermetic; SQL layers are opt-in lanes [VERIFIED: D-13, D-15; AGENTS.md:63] |
| Admin metadata (Phase 10) | Model metadata (D-03) | — | Phase 3 only exposes metadata; admin implementation is out of scope [VERIFIED: 03-CONTEXT.md:11] |

## Standard Stack

### Core — Blood 0.0.24 (first-party, no external install)

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| `pkg/sql` | 0.0.24 | `sql.Db` service, `sql.Query` fragments, `sql.Table`/`sql.Row`/`sql.Patch` traits, `sql.Tx`/`sql.savepoint`, `sql.Migration`/`sql.migrate`, `sql.Template`, `DialectCaps` | The only SQL primitive layer; SPEC §4.2/§8 mandates lowering onto it [VERIFIED: pkg.sig:11898-12250; docs/SPEC.md:310-314, 797-799] |
| `pkg/sql` (`sql.sqlite`) | 0.0.24 | `sql.sqlite.Open(path, OpenOptions)`, `Memory`, `MemoryWith(options)` layers; `DEFAULT_BUSY_TIMEOUT_MS = 5000` | SQLite dialect for generated ops; `MemoryWith` accepts `migrations: Vec<sql.Migration>` for deterministic tests [VERIFIED: pkg.sig:12131-12137] |
| `pkg/pg` via `sql.pg` | 0.0.24 | `sql.pg.Open(config: PoolConfig)`, `Pooled(pool)`, `Pool.open`/`acquire`/`release`; `pg.Config`, `pg.TxOptions`, `pg.Uuid`/`pg.Numeric`/`pg.Jsonb`/`pg.Timestamptz` | PostgreSQL dialect + pool; `DEFAULT_MAX_SIZE = 10`, `DEFAULT_ACQUIRE_TIMEOUT_MS = 5000` [VERIFIED: pkg.sig:12004-12017, 9910-9911, 10033-10070] |
| `pkg/bsqlite` | 0.0.24 | Low-level `bsqlite.Database` (`open`, `transaction`, `transaction_immediate`, `query_params`, `exec_params`) — **not** the generated-op surface | Underlies `sql.sqlite`; only needed if a probe shows `sql.Db` lacks a needed primitive [VERIFIED: pkg.sig:2128-2162] |
| `std.sync.Mutex` / `std.sync.Shared` | 0.0.24 | Thread-safe state for `shareable service` layers (`Db.Memory`, bridge registry) | Seed pattern; layers may only `needs` shareable services [VERIFIED: src/effects.blood:17-19, 29-42; docs/IMPLEMENTATION-NOTES.md:88-89] |
| `pkg/verify` | 0.0.24 | Property/model specs for conformance & validation invariants | Phase 1/2 precedent; `verify.property`/`verify.spec` [VERIFIED: docs/IMPLEMENTATION-NOTES.md:65-66; blood guide testing] |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `sql.Template` / `TemplateBuilder` | 0.0.24 | Typed param-slot query construction (`sql.tmpl`, `Template.build(dialect) -> (str, Vec<Val>)`) | Generated `query`/`insert` where a fixed SQL shape needs typed holes — preferred over `QueryBuilder` string assembly [VERIFIED: pkg.sig:11947-11966] |
| `sql.QueryBuilder` / `sql.Query` | 0.0.24 | `sql.eq`/`ne`/`lt`/`order`/`asc`/`desc`, `sql.frag`, `sql.ident`, `sql.bind`; `Query.build(dialect)`, `Query.exec`/`query_as`/`returning_*` | Typed query fragments for mapper `query` ops; `unsafe_raw` is an escape hatch, not a handler API [VERIFIED: pkg.sig:11871-11905, 12070-12088] |
| `sql.Update` / `sql.patch_one` | 0.0.24 | `Update.set`/`set_null`/`set_default`/`where_eq`/`returning_*`; `patch_one<T: Table + Row, P: Patch, I: ToVal>` | Generated `update` ops when a `Patch`-style partial update is wanted; `Update.build(dialect)` [VERIFIED: pkg.sig:12000-12208] |
| `sql.Recorder`, `sql.QueryBudget`, `sql.SlowLog` | 0.0.24 | Recording `Db` layer; query-count budget; slow-query log (`needs { Db, std.sys.Clock, std.Log }`) | Conformance/debug lanes only — they do **not** enforce timeouts [VERIFIED: pkg.sig:12120, 11935-11936] |
| `sql.tx_retry` / `tx_retry_write` / `is_retryable` | 0.0.24 | Bounded retry of a `Tx` body | Lock-update / deadlock retry in the bridge, **only** where the op is idempotent [VERIFIED: pkg.sig:12121-12124] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Codegen (D-01) | `@deriver` for `kardio.Table` | Trial compiled in 2026-12-26 (field attrs `primary_key`/`unique` worked) but relations/row decoding untested, and `@derive(sql.Table)` refuses refined fields [VERIFIED: docs/IMPLEMENTATION-NOTES.md:62-64, 82-83; docs/SPEC.md:815-820]. **Rejected by D-01.** |
| Concrete `Db` methods (D-02) | Generic `kardio.Db.insert<T>` | Generic CRUD is not expressible as a simple service op in Blood 0.0.24 [VERIFIED: docs/IMPLEMENTATION-NOTES.md:83]. Seed already uses concrete ops. |
| `sql.migrate` only | Hand-rolled migration runner | `sql.migrate` returns `u64` and takes only `up` strings; rollback/status/drift need Kardio state anyway. Use `sql.migrate` for apply, own the ledger. |
| `Db.Memory` over `sql.sqlite.Memory` | `sql.sqlite.Memory` directly for all tests | `sql.sqlite.Memory` is real SQL (good for SQL-semantics tests); `Db.Memory` must still prove the documented CRUD+constraints+validation subset deterministically without a file/DB. Use both, with distinct claims. |

**Installation:** No external packages. Phase 3 uses only Blood 0.0.24 first-party packages already pinned in `package.lock` at commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a` [VERIFIED: docs/IMPLEMENTATION-NOTES.md:107-109]. `package.blood` currently lists only `toml`, `diff`, `http` deps [VERIFIED: package.blood]; planner must decide whether `sql`/`pg`/`bsqlite` become first-party deps of generated apps or stay behind `kardio` — do not add a third-party package.

**Version verification:** `blood --version` → `blood 0.0.24 (store vintage #e480e909)` [VERIFIED: shell probe, 2026-12-27]. All API names above were taken from `~/.blood/toolchains/v0.0.24/share/skill/pkg.sig` (line numbers cited) — **not** from training memory. Where a claim needs a runtime value (e.g. `DialectCaps` contents, `sql.migrate` return meaning), it is flagged as a probe, not asserted.

## Package Legitimacy Audit

Not applicable as a registry audit: this phase installs **no** npm/PyPI/crates package. All surface is Blood 0.0.24 first-party (`pkg/sql`, `pkg/pg`, `pkg/bsqlite`, `pkg/verify`) [VERIFIED: docs/SPEC.md:797-799]. If the planner proposes any external package (e.g. a decimal or UUID crate), run the Package Legitimacy Gate before adopting it and treat it as `[ASSUMED]` until verified against authoritative docs.

## Architecture Patterns

### System Architecture Diagram

```
app/models/user.blood  (unloaded target surface)
  @derive(std.Json, kardio.Table(name: "users"))
  struct User { id, email: Email, ... }  -- refined types + relations/indexes (D-03)
        |
        v  parse_model_declarations (src/cli/parse.blood)  -- extend ModelField/ModelDecl
        v  lower_models (src/cli/lower.blood)  -- extend: emit per-model Db ops + fragments
        v  gen_migration_content (src/cli/gen.blood)  -- extend: dialect DDL from metadata
        |
        +---> app/generated/models.blood  (plain Blood structs + sql.Table/sql.Row helpers)
        +---> app/generated/db.blood      (concrete Db.insert_user/get_user/... over sql.Query)
        +---> migrations/0001_create_users.sql  (generated, checksum-recorded)
        |
        v  kardio.Db (shareable service)  -- bridge over sql.Db
        +-- Db.Memory      Mutex<DbState>          deterministic CRUD+constraints+validation (D-13)
        +-- Db.Sqlite      sql.sqlite.Open / Memory  needs { std.sys.Fs, std.sys.Clock }
        +-- Db.Postgres    sql.pg.Pooled(pool)       needs { Net, Dns, Poll, Clock, Random, TlsRoots }
        |
        v  handler: needs { kardio.Db }  -- never sql.Db, never dynamic SQL (D-02/D-04)
```

### Recommended Project Structure

```
src/
  db.blood            # kardio.Db shareable service + bridge (nested tx, outbox, timeouts, lock-update)
  db_memory.blood     # Db.Memory layer (generalises src/effects.blood Db.Memory)
  db_sqlite.blood     # Db.Sqlite layer over sql.sqlite.*
  db_postgres.blood   # Db.Postgres layer over sql.pg.*
  db_types.blood      # UUID / Timestamp / Decimal / Json wrapper types + ToVal/FromVal
  db_pagination.blood # Page<T> / PageParams, cursor encode/decode
  db_outbox.blood     # transactional outbox record + enqueue-after-commit
  validation.blood    # extend: multi-error validation, constraint->ValidationError mapping
src/cli/
  parse.blood         # extend ModelField/ModelDecl: refinement, FK, index, enum, default, timestamps, composite PK
  lower.blood         # extend lower_models: generate Db ops + query fragments + metadata
  gen.blood           # extend gen_migration_content / gen_migration_path: dialect DDL, down, checksums
  dbcmd.blood         # NEW: kardio db migrate|rollback|status|validate|diff|squash
  checks.blood        # extend: sql/schema contract kinds, drift exit 1 (D-11)
tests/
  conformance/        # shared suite: same ops vs Db.Memory, SQLite, Postgres (opt-in)
```

### Pattern 1: Codegen-only lowering over `sql.Table`/`sql.Row` (D-01)

**What:** Parse `app/models/*.blood` (unloaded), generate plain Blood: a `std.Json` struct, `sql.Row`/`sql.Table`-compatible helpers, and concrete `kardio.Db` methods built from `sql.Query` fragments. Refined fields are handled by a parse boundary in the generated op, not by the derive. [VERIFIED: docs/IMPLEMENTATION-NOTES.md:82-83, 125-131; docs/SPEC.md:308-314]

**When to use:** Every model. Never use `@derive(sql.Table)` on a model with a refined field.

**Example:**
```blood
// Source: src/cli/lower.blood:6-26 (current shape — Phase 3 extends it)
pub fn lower_models(models: Vec<ModelDecl>) -> str {
    // sorted by model name; emits @derive(Show, Eq, std.Json) structs only today
    // Phase 3 must also emit: sql.Table/sql.Row helpers + Db.insert_<model>/get_<model>/...
}
// Source: src/effects.blood:6-10 — the concrete-op template to generalise
pub shareable service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    fn get_user(id: u64) -> User fails { DbError }
    fn user_count() -> u64
}
```

### Pattern 2: Shareable bridge over non-shareable `sql.Db` (D-17)

**What:** `sql.Db` is a plain `service` (no `shareable` qualifier) and its layers need `Net`/`Dns`/`Poll`/`Clock`/`Random`/`TlsRoots` (pg) or `Fs`/`Clock` (sqlite) [VERIFIED: pkg.sig:11898, 12004-12007, 12133-12135]. The bridge is a `shareable service kardio.Db` whose layers hold a pool handle / `Mutex` state and serialise access to the underlying `sql.Db`/`sql.Tx`. Nested transactions map to `sql.Db.run_savepoint(tx_id, op, seq)` with `SavepointOp { Save, Release, Rollback }` [VERIFIED: pkg.sig:11897, 11906], or to `sql.savepoint` / `sql.InTx(tx_id)` [VERIFIED: pkg.sig:12178, 12189]. Handlers never see `sql.Db` — Phase 2 already rejects it in worker-reachable `needs` [VERIFIED: docs/CLI.md:77-83].

**When to use:** All SQL layers. The bridge is also the Phase 4 `linq` seam (linq runners `needs { sql.Db }`, handlers `needs { kardio.Db }`) [VERIFIED: docs/SPEC.md:480-487].

**Probe required:** `sql.savepoint`'s body signature is `(body: () -> T)` in the sig — no `Tx` argument [VERIFIED: pkg.sig:12178]. Whether nested `sql.tx` inside `sql.savepoint` works, and whether `sql.Tx` (linear) can be re-entered, must be proven before locking bridge semantics. Do not assume `sql.tx` nesting works from the sig alone.

### Pattern 3: Validate-then-persist, single parse boundary (D-04/D-07)

**What:** Every generated op runs refinement parse first, collecting **all** field errors, and only then touches state/SQL. Direct construction of a refined type traps; parse functions return `ValidationError`. Seed precedent: `Db.Memory.insert_user` calls `parse_email(body.email.clone())?` before allocating an id [VERIFIED: src/effects.blood:32-42; src/validation.blood:4-12].

**When to use:** `insert`/`update`/`query` with refined fields, and constraint mapping at the persistence boundary.

**Problem — current shape is single-error:** `ValidationError { field: str, message: str }` [VERIFIED: src/types.blood:5-8] and `parse_email` fails on the first bad field [VERIFIED: src/validation.blood:4-12]. MOD-05/D-07 require *multiple* errors with stable codes. The planner must choose: `Vec<ValidationError>` (and a `code` field) vs a new `ValidationErrors` struct — and update Phase 2's `lower_catch_arm` destructuring `ValidationError { field, message }` [VERIFIED: src/cli/lower.blood:431-464] accordingly. This is a breaking change to the Phase 2 422 shape; call it out in the plan.

### Pattern 4: Dialect-mapped generated SQL (D-14/D-05)

**What:** One model declaration → two generated SQL shapes selected by `sql.Dialect` (`Sqlite | Postgres | Mysql | Duckdb`) [VERIFIED: pkg.sig:11920]. `sql.Query.build(q, dialect)` and `sql.Template.build(t, p, dialect)` return `(str, Vec<Val>)` [VERIFIED: pkg.sig:11961, 12079]. `DialectCaps` carries `dollar_params`, `quote_byte`, `max_bind_params`, `has_returning`, `has_any_array`, `has_on_conflict`, `nulls_first_on_asc`, `has_set_default` [VERIFIED: pkg.sig:11921-11922] — but the sig does **not** give per-dialect values. Planner must probe `Dialect.caps(Sqlite)` / `Dialect.caps(Postgres)` before writing DDL for arrays/`RETURNING`/upsert.

**When to use:** Wrapper types (UUID/timestamp/decimal/JSON) and migration DDL generation.

**Wrapper-type gap:** `sql.ToVal`/`FromVal` impls exist only for `bool`, integers, `f32`/`f64`, `str`, `Vec<u8>`, `Val`, and `Option<T>` [VERIFIED: pkg.sig:11970-11984, 12225-12239]. There is no `ToVal` for `Email`, `pg.Uuid`, `pg.Numeric`, `pg.Jsonb`, or `pg.Timestamptz` in the sig. Phase 3 wrappers therefore need either custom `ToVal`/`FromVal` impls (if trait extension is permitted) or a bridge that encodes them as `Val::Text` / `Val::Ext` [VERIFIED: pkg.sig:12209-12216] and decodes at the `Row` boundary. Prototype this before committing D-05 APIs. `pg.Uuid.parse`/`pg.Numeric.parse`/`pg.Jsonb.parse`/`pg.Timestamptz.from_timestamp` exist as pg-specific parsers [VERIFIED: pkg.sig:10034-10046, 10060-10070] — they do not automatically make a `sql.Row` decode.

### Pattern 5: `sql.migrate` for apply; Kardio owns ledger, `down`, drift (D-09..D-12)

**What:** `sql.Migration { version: i64, name: str, up: str }`, `sql.Migration.checksum(up: str) -> str`, `sql.migrate(migrations: [Migration]) -> u64 needs { Db } fails { Error }` [VERIFIED: pkg.sig:11937-11939]. There is **no `down` field** in the sig. `sql.migrate` also carries no visible applied-tracking API. Therefore: `migrate` = Kardio ledger (applied versions + checksums) + `sql.migrate` for pending `up` SQL; `rollback [--to VERSION]` must apply Kardio-generated `down` SQL (stored separately, e.g. a paired `.down.sql` or embedded in the generated file) and update the ledger; `status --json` reports applied/pending plus drift entries `{table, model, missing_columns, extra_columns}` [VERIFIED: docs/CLI.md:298-312]. `kardio check` exits 1 on drift (D-11), not a warning.

**When to use:** All `kardio db` commands. `sql.sqlite.MemoryWith` accepts `migrations: Vec<sql.Migration>` [VERIFIED: pkg.sig:12132-12135] — use it for deterministic `db status`/`migrate` tests without a live file.

**Probe required:** What does `sql.migrate`'s `u64` return (applied count? last version?) and does it create/track a migrations table itself? Verify by running it against `sql.sqlite.Memory` before designing the ledger.

### Pattern 6: Enqueue-after-commit outbox (D-18/DB-03)

**What:** Inside `kardio.Db.transaction`, Queue/Mail/Hub side effects are appended to an outbox record in the same transaction; delivery happens only after commit, at-least-once, with dedupe keys; rollback discards them [VERIFIED: D-18; docs/SPEC.md:318-322]. This mirrors Ecto `Multi` + outbox: a dual write (insert then publish) loses or fabricates events; the outbox row rolls back with the transaction [CITED: Ecto.Multi docs; PhoenixMicro.Outbox docs].

**When to use:** Any handler that both writes a row and enqueues work. Never publish inside the transaction body itself.

### Pattern 7: Lock-update in one call (DX-02/D-20)

**What:** One `kardio.Db` call: begin write transaction, lock the row, apply a function to the loaded row, save the result, commit — atomically. On PostgreSQL this is `SELECT … FOR UPDATE`; on SQLite it is `BEGIN IMMEDIATE` (`TxMode.Immediate` / `sql.tx_write`) plus `busy_timeout` [VERIFIED: pkg.sig:11923, 12175-12177, 12136; docs/research/jobs-and-messaging.md:151 — `sql.tx_write` takes the write lock first]. `sql.tx_retry_write` may retry on `is_retryable` errors [VERIFIED: pkg.sig:12121-12124].

**Gap:** No `FOR UPDATE` fragment appears in the `sql.Query` builder sig excerpt [VERIFIED: grep of pkg.sig, no `for_update`/`FOR UPDATE`]. Generated lock-update SQL must therefore be built via `sql.Template`/`sql.frag` or a `sql.Query` with an explicit fragment — prototype and conformance-test it on both dialects. Do not assume the fragment builder covers it.

### Anti-Patterns to Avoid

- **Dynamic SQL in handlers:** Rejected by D-02/D-04 and SPEC §4.3 [VERIFIED: docs/SPEC.md:344-345]. Handlers get concrete `Db` methods only.
- **`@derive(sql.Table)` on refined models:** Refused by Blood 0.0.24 [VERIFIED: docs/IMPLEMENTATION-NOTES.md:82-83].
- **Publishing side effects inside a transaction:** Fabricates events on rollback [CITED: Ecto/PhoenixMicro outbox docs].
- **Offset-only pagination without a max:** Deep `OFFSET` is O(offset) and drifts under writes; use keyset/cursor for feeds/sync [CITED: Zalando §160; GitLab pagination guidelines].
- **Treating `sql.migrate` as rollback-capable:** It has only `up` [VERIFIED: pkg.sig:11937].
- **Assuming `Db.Memory` parity for joins/aggregates:** Explicitly out of the documented subset (D-13). Divergence inside the subset is a gate failure (D-16); outside it is not.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Typed SQL fragments | String concatenation in handlers | `sql.Query`/`sql.Template` + `sql.eq`/`order` etc. [VERIFIED: pkg.sig:11871-12088] | Injection-proof by construction; dialect-aware `build(dialect)` |
| Row decoding | Manual index parsing | `sql.Row` trait + `sql.resolve_columns` [VERIFIED: pkg.sig:12126-12130] | Name-based resolution; `from_indexed` handles map |
| Partial updates | Full-row rewrites | `sql.Update` + `sql.patch_one`/`Patch` [VERIFIED: pkg.sig:12000-12208] | `Unchanged`/`Clear`/`Default`/`Set` semantics, `set_default` |
| Transactions | Manual `BEGIN`/`COMMIT` strings | `sql.tx`/`tx_with`/`tx_write`/`savepoint` [VERIFIED: pkg.sig:12175-12178] | Linear `Tx` enforces commit/rollback discipline |
| Migration checksums | Own hash | `sql.Migration.checksum` [VERIFIED: pkg.sig:11938] | Stable, shared across dialects |
| Pooling | Own connection pool | `sql.pg.Pool` / `sql.pg.Open` [VERIFIED: pkg.sig:12014-12035] | `DEFAULT_MAX_SIZE=10`, `acquire_timeout_ms=5000` already tuned |
| Retry on deadlock/serialization | Blind retry loop | `sql.tx_retry_write` + `is_retryable` [VERIFIED: pkg.sig:12121-12124] | Only retries retryable errors |
| Slow-query detection | Custom timer | `sql.SlowLog(threshold_ms)` layer [VERIFIED: pkg.sig:11936] | Wraps `Db`, needs `Clock`/`Log` |
| Outbox relay polling | Ad-hoc publish | Outbox table + relay after commit (D-18) | At-least-once + dedupe; rollback discards |

**Key insight:** Blood already has a complete SQL primitive layer. Phase 3's job is *lowering* — turning one model declaration into dialect-correct fragments, a shareable service shape, and a conformance gate — not inventing a second SQL engine.

## Runtime State Inventory

Not a rename/refactor/migration-of-runtime-state phase (no existing user data, service registrations, OS state, or secrets are renamed). The only state that already exists and must be considered is the Phase 1/2 `kardio` CLI state (`.kardio/generated.json` manifest, `.kardio/test-state.json`), which Phase 3 extends, not renames. `N/A` for the 5-category inventory — verified by CONTEXT scope (new models/migrations only) and AGENTS.md Phase Gate rules. If the planner adds a migration ledger table, its location (`_kardio_migrations` vs `schema_migrations`) is a new decision, not migrated state.

## Common Pitfalls

### Pitfall 1: `sql.Table` derive refuses refined fields
**What goes wrong:** A model with `email: Email` fails to lower through `@derive(sql.Table)`.
**Why it happens:** Blood 0.0.24 refuses refined fields in `sql.Table` [VERIFIED: docs/IMPLEMENTATION-NOTES.md:82-83; docs/SPEC.md:818-820].
**How to avoid:** D-01 codegen only; parse boundaries for refined fields.
**Warning signs:** Any plan that lists a `@deriver` trial as a Phase 3 gate.

### Pitfall 2: `sql.Db` is not shareable — exposing it in `needs` breaks worker handlers
**What goes wrong:** Handlers declare `needs { sql.Db }`; `kardio check` rejects worker-reachable non-shareable effects.
**Why it happens:** `service sql.Db` has no `shareable` qualifier [VERIFIED: pkg.sig:11898]; Phase 2 rejects `sql.Db` in `needs` [VERIFIED: docs/CLI.md:77-83].
**How to avoid:** Bridge as a `shareable service kardio.Db`; generated code only inside the bridge layers.
**Warning signs:** `kardio::needs::not_shareable` diagnostics in generated code.

### Pitfall 3: `sql.migrate` is up-only; rollback has no `down`
**What goes wrong:** `rollback` silently does nothing or re-applies `up`.
**Why it happens:** `sql.Migration` has only `{version, name, up}` [VERIFIED: pkg.sig:11937].
**How to avoid:** Kardio-generated `down` SQL stored alongside each migration; ledger records applied versions/checksums; rollback applies `down` in reverse order.
**Warning signs:** A plan that calls `sql.migrate` for rollback.

### Pitfall 4: Single-error `ValidationError` vs multi-error requirement
**What goes wrong:** Validation stops at the first bad field; constraint mapping diverges from refinement shape.
**Why it happens:** Current `ValidationError { field, message }` [VERIFIED: src/types.blood:5-8] and `parse_email` fails fast [VERIFIED: src/validation.blood:4-12]; MOD-05/D-07 require multiple errors with stable codes.
**How to avoid:** Decide the multi-error shape (Vec vs struct with `code`) in Wave 0 and update Phase 2's catch-arm destructuring.
**Warning signs:** Generated ops that return only the first error, or DB errors leaking as `DbError` instead of `ValidationError`.

### Pitfall 5: `sql.ToVal`/`FromVal` gaps for wrapper types
**What goes wrong:** `Decimal`/`UUID`/`JSON`/`Timestamp` fields fail to encode/decode through `sql.Query`/`sql.Row`.
**Why it happens:** Impls exist only for primitives + `Option<T>` [VERIFIED: pkg.sig:11970-11984, 12225-12239].
**How to avoid:** Prototype custom `ToVal`/`FromVal` or `Val::Ext` encoding before locking D-05 APIs; conformance-test round-trips on both dialects.
**Warning signs:** A plan that lists `pg.Uuid`/`pg.Numeric` as drop-in `Row` types.

### Pitfall 6: No timeout fields in `pg.Config`/`PoolConfig` — defaults are 0 in PostgreSQL
**What goes wrong:** A slow query or forgotten transaction hangs forever.
**Why it happens:** PostgreSQL `statement_timeout`/`lock_timeout`/`idle_in_transaction_session_timeout`/`transaction_timeout` all default to `0` (disabled) [CITED: postgresql.org/docs/current/runtime-config-client.html]; `pg.Config`/`PoolConfig` sigs expose no timeout fields [VERIFIED: pkg.sig:9910-9911, 12016].
**How to avoid:** Kardio sets timeouts per-session (`SET statement_timeout` on checkout, or `options` string) and enforces a client-side deadline; expiry fails with typed `DbError` (D-19/DB-06).
**Warning signs:** A plan that relies on `pg.Config` fields that do not exist in the sig.

### Pitfall 7: `DialectCaps` values are unknown from the sig
**What goes wrong:** Generated SQL assumes `RETURNING` or arrays work identically on SQLite and PostgreSQL.
**Why it happens:** The sig declares the struct fields but not their per-dialect values [VERIFIED: pkg.sig:11921-11922].
**How to avoid:** Probe `Dialect.caps(Sqlite)`/`Dialect.caps(Postgres)` in the bridge prototype; generate only from probed caps.
**Warning signs:** Migration DDL using `jsonb`/`RETURNING` without a dialect branch.

### Pitfall 8: Current `gen_sql_type` is SQLite-only and lossy
**What goes wrong:** Generated migrations use `INTEGER` for everything except `str`/`f64`/`bool`, with no `NOT NULL`, defaults, or constraints.
**Why it happens:** `gen_sql_type` maps `str→TEXT`, `f64→REAL`, `bool→INTEGER`, `_→INTEGER` [VERIFIED: src/cli/gen.blood:189-196]; `gen_migration_content` emits a single `CREATE TABLE` with only `PRIMARY KEY` [VERIFIED: src/cli/gen.blood:198-219].
**How to avoid:** Replace with a dialect-aware DDL generator driven by the extended `ModelDecl` metadata (D-03).
**Warning signs:** A Phase 3 plan that reuses `gen_sql_type` unchanged.

### Pitfall 9: Offset pagination drifts; cursor needs an immutable tie-breaker
**What goes wrong:** Duplicate/missing rows under concurrent inserts; `ORDER BY created_at` alone is non-deterministic.
**Why it happens:** Offset position is arithmetic; timestamps collide [CITED: GitLab pagination guidelines; Zalando §160].
**How to avoid:** Keyset cursor on `(sort_key, id)` with `id` as immutable tie-breaker; fetch `limit+1` to compute `has_more`; mandatory max limit (D-20).
**Warning signs:** A `Page` implementation with only `page`/`limit` and no `next_cursor`.

### Pitfall 10: `Db.Memory` parity creep
**What goes wrong:** Tests pass on Memory but fail on real SQL, or Memory implements joins/aggregates and becomes a second engine.
**Why it happens:** D-13 scopes parity to CRUD + constraints + validation.
**How to avoid:** Document the subset in the conformance suite; divergence inside it is a gate failure (D-16), outside it is out of scope.
**Warning signs:** A conformance test asserting Memory joins.

## Code Examples

Verified patterns from the toolchain sig and the seed (do not invent APIs):

### Parse boundary before side effects (seed)
```blood
// Source: src/validation.blood:4-12 + src/effects.blood:32-42
pub fn parse_email(move raw: str) -> Email fails { ValidationError } {
    if has_at(raw) && raw.len() >= 5 {
        Email(raw)
    } else {
        fail ValidationError {
            field: "email",
            message: "must contain @ and be at least 5 bytes",
        }
    }
}
// Db.Memory.insert_user calls parse_email(...) ? BEFORE allocating id / pushing state
```

### Transaction and savepoint surface (Blood 0.0.24)
```blood
// Source: pkg.sig:12175-12189
fn sql.tx<T>(body: (mut Tx) -> T from { body } fails E,) -> T needs { Db } fails { Error, E }
fn sql.tx_write<T>(body: (mut Tx) -> T from { body } fails E,) -> T needs { Db } fails { Error, E }
fn sql.savepoint<T>(body: () -> T from { body } fails E,) -> T needs { Db } fails { Error, E }
fn sql.Tx.query_as<T: Row>(tx: Tx, q: Query) -> Vec<T> needs { Db } fails { Error }
// Low-level hooks (bridge internals, not handler API):
fn sql.Db.begin(mode: TxMode) -> u64 fails { Error }              // pkg.sig:11903
fn sql.Db.run_savepoint(tx_id: u64, op: SavepointOp, seq: u64) fails { Error }  // pkg.sig:11906
```

### Migration apply (Blood 0.0.24)
```blood
// Source: pkg.sig:11937-11939
struct sql.Migration { version: i64, name: str, up: str }
fn sql.Migration.checksum(up: str) -> str
fn sql.migrate(migrations: [Migration]) -> u64 needs { Db } fails { Error }
// NOTE: up-only. Kardio must own `down`, the applied ledger, and drift.
```

### Dialect-mapped query build (Blood 0.0.24)
```blood
// Source: pkg.sig:11961, 12079, 11920-11922
fn sql.Template.build<P: Params>(t: Template<P>, p: P, dialect: Dialect) -> (str, Vec<Val>) fails { Error }
fn sql.Query.build(q: Query, dialect: Dialect) -> (str, Vec<Val>) fails { Error }
enum sql.Dialect { Sqlite, Postgres, Mysql, Duckdb }
// Probe Dialect.caps(d) before assuming has_returning / has_any_array / has_on_conflict values.
```

### PostgreSQL pool defaults (Blood 0.0.24)
```blood
// Source: pkg.sig:12014-12017, 9910-9911
const sql.pg.DEFAULT_MAX_SIZE: u64 = 10
const sql.pg.DEFAULT_ACQUIRE_TIMEOUT_MS: u64 = 5_000
struct sql.pg.PoolConfig { pg: pg.Config, max_size: u64 = DEFAULT_MAX_SIZE,
    acquire_timeout_ms: u64 = DEFAULT_ACQUIRE_TIMEOUT_MS, stmt_cache: StmtCache = .Lru { cap: 64 }, ... }
struct pg.Config { host: str, port: u16 = 5432, user: str, password: str = "",
    database: str, sslmode: SslMode = .Prefer, connect_timeout_ms: u64 = 10_000, ... }
// No statement/lock/idle timeout field in either struct — Kardio must set them.
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `@derive(sql.Table)` for models | Codegen-only `kardio.Table` lowering (D-01) | Locked in 03-CONTEXT, 2026-12-27 | Refined fields work; no derive trial needed |
| Generic `Db.insert<T>` | Concrete per-model `Db` methods (D-02) | Seed precedent; D-02 | Handler signatures are stable; `Db.Memory` conformance keys off method names |
| `sql.Migration` up-only | Kardio ledger + generated `down` + checksums (D-10/D-12) | Phase 3 | Rollback/status/drift are Kardio-owned, not `sql.migrate` |
| PostgreSQL timeouts off (0) | Kardio `[db]` defaults, typed `DbError` on expiry (D-19/DB-06) | Phase 3 | Slow queries / forgotten transactions end, not hang |
| Offset pagination | Limit/offset **and** keyset cursor with mandatory max (D-20) | Phase 3 | Feeds/sync stable under writes; admin tables keep page numbers |

**Deprecated/outdated:**
- `gen_sql_type` SQLite-only mapping [VERIFIED: src/cli/gen.blood:189-196] — replace with dialect-aware DDL.
- `lower_models` emitting only `std.Json` structs [VERIFIED: src/cli/lower.blood:6-26] — extend to emit Db ops and metadata.
- Single-error `ValidationError` [VERIFIED: src/types.blood:5-8] — multi-error shape needed (MOD-05/D-07).

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `sql.migrate`'s `u64` return is an applied-count / last-version that the ledger can use | Pattern 5 | Ledger design wrong; probe against `sql.sqlite.Memory` first |
| A2 | `sql.savepoint` nesting and nested `sql.tx` inside `sql.savepoint` work as the bridge needs | Pattern 2 | Bridge prototype fails; nested tx must fall back to manual `Db.begin`/`run_savepoint` |
| A3 | Custom `ToVal`/`FromVal` impls for UUID/Decimal/JSON/Timestamp can be declared for Kardio wrapper types | Pattern 4 | Wrappers must encode via `Val::Text`/`Val::Ext` instead; D-05 APIs change |
| A4 | Per-session `SET statement_timeout` / `SET lock_timeout` / `SET idle_in_transaction_session_timeout` via `pg.Config.options` or checkout hook is supported by the `pg` layer | Pitfall 6 | DB-06 needs a different enforcement point (client deadline only) |
| A5 | `Dialect.caps` values: SQLite lacks `has_any_array` and `has_on_conflict` (or has them); PostgreSQL has `has_returning` | Pattern 4 | Migration DDL diverges; probe before generating |
| A6 | Timeout defaults proposed in Open Questions (statement 30s, lock 10s, idle 60s, tx 120s) are safe | Open Questions | Planner should treat as proposal, not fact; confirm with owner |
| A7 | Cursor encoding as opaque base64 of JSON `{sort_key, id}` with filter hash is acceptable | Open Questions | Cursor invalidation on filter/sort change must be handled; Phase 5 view depends on envelope |
| A8 | `SELECT … FOR UPDATE` can be expressed via `sql.Template`/`sql.frag` | Pattern 7 | Lock-update needs a raw-SQL fragment path in generated code; DX-02 conformance scope shrinks |
| A9 | `sql.sqlite.Memory` (not `MemoryWith`) is sufficient for most deterministic tests | Environment | `MemoryWith{migrations}` may be needed for migrate/status tests |

## Open Questions

1. **Timeout defaults and `[db]` key names** (D-19 discretion)
   - What we know: PostgreSQL defaults are all `0` (disabled) [CITED: postgresql.org]; `pg.Config`/`PoolConfig` have no timeout fields [VERIFIED: pkg.sig:9910-9911, 12016]; cloud-patterns.md only says "safe defaults" [VERIFIED: docs/research/cloud-patterns.md §1].
   - What's unclear: Numeric defaults and key names.
   - Recommendation: Probe `SET` support (A4), then propose `statement_ms = 30000`, `lock_ms = 10000`, `idle_ms = 60000`, `transaction_ms = 120000` as `[ASSUMED]` defaults (analogous to `[server.limits]` `read_progress_ms`/`write_ms` = 30000, `idle_ms` = 60000 [VERIFIED: templates/kardio.toml:44-47]) and get owner sign-off before locking. Reject `0` (disabled) in prod via `check --deploy`-style validation.

2. **Cursor encoding and `Page<T>` envelope** (D-20 discretion)
   - What we know: Keyset on `(sort_key, id)` with immutable tie-breaker, opaque token, `has_more` via `limit+1` [CITED: Zalando §160; GitLab pagination guidelines; Engineer Atlas].
   - What's unclear: Encoding (base64 JSON vs encrypted), envelope field names, view component (Phase 5).
   - Recommendation: Opaque base64 JSON `{sort_key, id, filter_hash}`, envelope `{items, next_cursor, has_more, limit, effective_limit}`; reject mixing cursor and offset; invalidate cursor on filter/sort change. Confirm before Phase 5 renders it.

3. **Constraint → `ValidationError` stable codes** (D-07 discretion)
   - What we know: `sql.Error` has `UniqueViolation`/`ForeignKeyViolation`/`Constraint` [VERIFIED: pkg.sig:11924]; `pg.ServerError.is_unique`/`is_foreign_key`/`is_not_null`/`is_check` exist [VERIFIED: pkg.sig:9958-9963]; `bsqlite.ConstraintKind` has `Check`/`ForeignKey`/`NotNull`/`PrimaryKey`/`Unique` [VERIFIED: pkg.sig:2165].
   - What's unclear: Exact code strings (e.g. `kardio::db::unique_violation`) and multi-error collection order.
   - Recommendation: Map each `sql.Error` variant to one stable code + field derived from the constraint name / model metadata; collect all, in field order. Lock in Wave 0.

4. **Multi-error `ValidationError` shape**
   - What we know: Current shape is single `{field, message}` [VERIFIED: src/types.blood:5-8]; MOD-05/D-07 require multiple errors with stable codes.
   - What's unclear: `Vec<ValidationError>` vs a `ValidationErrors` struct; impact on Phase 2's 422 mapping.
   - Recommendation: Decide in Wave 0 before generating ops; update `lower_catch_arm` and the Phase 2 problem-response shape in the same change.

5. **`sql.migrate` return and applied-tracking**
   - What we know: `sql.migrate(migrations) -> u64` [VERIFIED: pkg.sig:11939]; no `down` field [VERIFIED: pkg.sig:11937].
   - What's unclear: Return meaning; does it create a migrations table?
   - Recommendation: Probe against `sql.sqlite.Memory` in the bridge prototype; design the Kardio ledger around the probe result, not around the sig.

6. **Wrapper-type `ToVal`/`FromVal` extension**
   - What we know: Only primitives implement `ToVal`/`FromVal` [VERIFIED: pkg.sig:11970-11984, 12225-12239].
   - What's unclear: Whether Kardio can add impls for its wrapper types, or must use `Val::Ext`.
   - Recommendation: Prototype `Uuid`/`Decimal`/`Json`/`Timestamp` round-trips in the first plan; fall back to `Val::Text`/`Ext` encoding if trait extension is blocked.

7. **`FOR UPDATE` fragment support**
   - What we know: No `for_update` builder in the sig excerpt [VERIFIED: grep].
   - What's unclear: Whether `sql.Template`/`sql.frag` can express it safely.
   - Recommendation: Prototype lock-update on PostgreSQL via `Template` + `frag`, and on SQLite via `TxMode.Immediate`/`tx_write`; conformance-test two-process contention.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Blood toolchain | All codegen/tests | ✓ | 0.0.24 | — |
| `pkg/sql`, `pkg/pg`, `pkg/bsqlite`, `pkg/verify` | Generated ops, conformance | ✓ (first-party, in toolchain) | 0.0.24 | — |
| Docker | PostgreSQL conformance lane (opt-in) | ✓ | (present, version not probed) | Run PG tests only if Docker daemon is up; else skip lane |
| PostgreSQL server / `psql` / `pg_isready` | DB-01/DB-06 live conformance | ✗ | — | Opt-in lane via Docker; SQLite + `Db.Memory` are the default CI lanes (D-15) |
| `sqlite3` CLI | Ad-hoc SQLite inspection | ✗ | — | Use `sql.sqlite.Open`/`Memory` in Blood tests instead |
| `linq` v0.4.1 | Phase 4 only | — | not in `package.blood` | Out of scope for Phase 3 |

**Missing dependencies with no fallback:**
- None blocking: SQLite and `Db.Memory` cover the default conformance lane (D-15).

**Missing dependencies with fallback:**
- PostgreSQL live tests: Docker + a PG container (Phase 3.1 will automate this; Phase 3 uses a manual opt-in lane).

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | Blood 0.0.24 `blood test` + `pkg/verify` (property/model specs) [VERIFIED: docs/IMPLEMENTATION-NOTES.md:65-66; blood guide testing] |
| Config file | `package.blood` (deps/grants); generated apps keep `app/models` unloaded [VERIFIED: docs/IMPLEMENTATION-NOTES.md:125-131] |
| Quick run command | `blood test` (seed: `src/effects_tests.blood`, `src/validation_tests.blood`) |
| Full suite command | `blood check && blood test && blood lint` (0 findings) [VERIFIED: AGENTS.md:69-78] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| MOD-01 | Model with refined `email: Email` lowers to typed ops; handlers have no dynamic SQL | unit (lowering) + integration (Db.Memory) | `blood test src/cli/lower_tests.blood` (extend) + generated model test | ❌ Wave 0 — extend `lower_models` |
| MOD-02 | Invalid refinement → `ValidationError` exact field; direct construction traps; no side effects | unit | `blood test src/validation_tests.blood` (extend) | ⚠️ partial — single-error only |
| MOD-03 | `insert`/`get`/`update`/`delete`/`query` per model, typed, `needs`/`fails` | integration | `blood test` generated model tests via `provide { Db.Memory }` | ❌ Wave 0 |
| MOD-04 | Metadata: relations/FK, indexes/unique, defaults, timestamps, enums, JSON, arrays, composite keys | unit (parser/lower) + conformance | `blood test src/cli/parse_tests.blood` (extend) + conformance suite | ❌ Wave 0 — `ModelField` lacks these fields |
| MOD-05 | Multi-error validation; constraint → same `ValidationError` shape | unit + conformance | `blood test` conformance (SQLite + Memory) | ❌ Wave 0 |
| MOD-06 | Checksums/`db validate`/`diff`/`squash`, destructive warnings | unit (CLI) + integration | `blood test src/cli/*_tests.blood` (extend) + `kardio db` smoke | ❌ Wave 0 — `dbcmd.blood` new |
| MOD-07 | Shared conformance across SQLite, PostgreSQL, `Db.Memory` | conformance | `blood test tests/conformance/` (SQLite+Memory default; PG opt-in) | ❌ Wave 0 |
| DB-01 | SQLite + PostgreSQL layers validate refinements before side effects | integration | Conformance suite (SQLite lane; PG opt-in lane) | ❌ Wave 0 |
| DB-02 | `Db.Memory` parity for documented subset | integration | `blood test` with `provide { Db.Memory, std.sys.Clock.Fixed, std.sys.MemFs }` | ⚠️ seed pattern exists [VERIFIED: src/effects_tests.blood:3-14] |
| DB-03 | `transaction` + enqueue-after-commit outbox; rollback discards | integration | `blood test` transaction/outbox tests (Memory + SQLite) | ❌ Wave 0 |
| DB-04 | `Page<T>`/`PageParams`: limit/offset + cursor, max limit, deterministic order | unit + integration | `blood test` pagination tests | ❌ Wave 0 — no `Page` type exists |
| DB-06 | Statement/lock/idle/transaction timeouts → typed `DbError` | integration (SQLite lane; PG opt-in) | Conformance timeout tests | ❌ Wave 0 |
| MIG-01 | `db migrate`/`rollback`/`status --json` applied/pending + drift | integration (CLI) | `blood test` dbcmd tests + `kardio db status --json` smoke | ❌ Wave 0 |
| MIG-02 | `kardio check` verifies migrations vs models; drift exits 1 | unit + CLI | `blood test src/cli/checks_tests.blood` (extend) | ⚠️ `sql`/`schema` contract kinds exist [VERIFIED: schemas/check.schema.json:47] |
| DX-02 | One call locks row, applies fn, saves in one transaction; two processes never lose update | integration (PG opt-in; SQLite `tx_write`) | Conformance lock-update test (two-process on PG) | ❌ Wave 0 |

### Sampling Rate
- **Per task commit:** `blood check && blood test && blood lint` (0 findings) [VERIFIED: AGENTS.md:69-78]
- **Per wave merge:** full `blood test` + conformance suite (SQLite + `Db.Memory` lanes)
- **Phase gate:** Full suite green + `## Phase Gate` in `03-VERIFICATION.md` with `verify.breaks` seeded-defect corpus and `.planning/gate-evidence/03/` [VERIFIED: AGENTS.md:56-67]

### Wave 0 Gaps
- [ ] `src/db.blood` — `kardio.Db` shareable service + bridge (nested tx/savepoints, outbox, timeouts, lock-update)
- [ ] `src/db_types.blood` — UUID / Timestamp / Decimal / Json wrappers + `ToVal`/`FromVal`
- [ ] `src/db_pagination.blood` — `Page<T>` / `PageParams` (limit/offset + cursor)
- [ ] `src/db_outbox.blood` — transactional outbox record + enqueue-after-commit
- [ ] `src/cli/dbcmd.blood` — `kardio db migrate|rollback|status|validate|diff|squash`
- [ ] Extend `src/cli/parse.blood` `ModelField`/`ModelDecl` with refinement, FK, index, enum, default, timestamps, composite PK
- [ ] Extend `src/cli/lower.blood` `lower_models` to emit per-model `Db` ops + `sql.Table`/`sql.Row` helpers + metadata
- [ ] Replace `gen_sql_type`/`gen_migration_content` with dialect-aware DDL generator + `down` generation
- [ ] Multi-error `ValidationError` shape decision (see Open Question 4) + update Phase 2 catch arms
- [ ] Shared conformance suite skeleton under `tests/conformance/` (documented subset, D-13/D-16)
- [ ] Bridge prototype probe: `sql.savepoint` nesting, `sql.migrate` return, `Dialect.caps`, `FOR UPDATE`, wrapper `ToVal`/`FromVal`

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|------------------|
| V2 Authentication | No (Phase 6) | — |
| V3 Session Management | No (Phase 2) | — |
| V4 Access Control | No (Phase 6) | — |
| V5 Input Validation | Yes | Refinement parse boundaries returning `ValidationError`; generated ops validate before side effects (D-04); `sql.Query` bound params only — no dynamic SQL in handlers (D-02) |
| V6 Cryptography | No | — (UUID/decimal/JSON wrappers are not crypto; `kardio.Crypto` is Phase 2) |

### Known Threat Patterns for this stack

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| SQL injection via model fields | Tampering | Typed `sql.Query`/`Template` fragments with bound `Val` params; `sql.unsafe_raw` never in generated ops [VERIFIED: pkg.sig:11889, 12070] |
| Constraint violation leaking stack/internal error | Information disclosure | Map `sql.Error` `UniqueViolation`/`ForeignKeyViolation`/`Constraint` to typed `ValidationError` (D-07); `DbError` for the rest |
| Transaction timeout hang holding a lock | Denial of service | Statement/lock/idle/transaction timeouts (D-19/DB-06) → typed `DbError` |
| Lost update (two writers, same row) | Tampering | DX-02 lock-update in one transaction; `FOR UPDATE` (PG) / `tx_write` (SQLite) + `tx_retry_write` on retryable errors |
| Outbox publish inside transaction (phantom event on rollback) | Repudiation / Spoofing | Enqueue-after-commit only (D-18); rollback discards outbox rows |
| Deep `OFFSET` / unbounded `limit` DoS | Denial of service | Mandatory max limit + cursor mode (D-20); `limit+1` `has_more` |

## Sources

### Primary (HIGH confidence)
- `~/.blood/toolchains/v0.0.24/share/skill/pkg.sig` — `sql.*`, `sql.sqlite.*`, `sql.pg.*`, `pg.*`, `bsqlite.*` signatures (line numbers cited throughout)
- `~/.blood/toolchains/v0.0.24/share/skill/SKILL.md` + `blood guide effects|testing` — `needs`/`fails`/`provide`, test prelude
- `.planning/phases/03-models-migrations-and-database/03-CONTEXT.md` — D-01..D-20, discretion, deferred
- `docs/SPEC.md` §2.6, §4.1–4.4, §4.6, §6.2, §8, §9 — target surface, `Db.Memory` subset, `linq` handoff
- `docs/IMPLEMENTATION-NOTES.md` — Blood 0.0.24 limits (`@derive(sql.Table)` refuses refined fields; `sql.Db` non-shareable; seed patterns)
- `docs/CLI.md` — `kardio db` surface, `status --json` drift shape, exit codes
- `src/effects.blood`, `src/types.blood`, `src/validation.blood`, `src/cli/parse.blood`, `src/cli/lower.blood`, `src/cli/gen.blood`, `templates/kardio.toml`, `schemas/check.schema.json` — seed and current codegen state

### Secondary (MEDIUM confidence)
- PostgreSQL docs: `statement_timeout`/`lock_timeout`/`idle_in_transaction_session_timeout`/`transaction_timeout` default `0` (disabled) — https://www.postgresql.org/docs/current/runtime-config-client.html
- Ecto `Multi` / PhoenixMicro outbox docs — transactional enqueue, at-least-once, dedupe
- Zalando RESTful API Guidelines §160 (cursor vs offset) — https://github.com/zalando/restful-api-guidelines/blob/main/chapters/pagination.adoc
- GitLab pagination guidelines — keyset tie-breaker `(created_at, id)`
- `docs/research/cloud-patterns.md` — DB-06 timeouts, outbox, idempotency

### Tertiary (LOW confidence)
- Engineer Atlas / JsonMind pagination write-ups — `limit+1` `has_more`, immutable tie-breaker (corroborates, not authoritative)
- `docs/research/jobs-and-messaging.md:151` — `sql.tx_write` takes the write lock first (single line, unverified against sig)

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all API names taken from the 0.0.24 `pkg.sig` with line citations; `blood --version` confirmed.
- Architecture: HIGH for the bridge/codegen shape (D-01..D-20 locked); MEDIUM for dialect mapping and timeout enforcement (probes required).
- Pitfalls: HIGH for Blood-refusal and non-shareable facts (sig + IMPLEMENTATION-NOTES); MEDIUM for multi-error shape and `FOR UPDATE` (design decisions, not facts).

**Research date:** 2026-12-27
**Valid until:** 2026-12-27 (Blood 0.0.24 is pinned; re-research if the toolchain moves, or after the Wave 0 bridge prototype probes resolve the open questions).
