# Phase 3: Models, Migrations, and Database - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-27
**Phase:** 3-models-migrations-and-database
**Areas discussed:** Table lowering & generated ops, Migrations: source of truth & drift, Db.Memory parity & dialect conformance, Transactions, outbox & pagination

---

## Table lowering & generated ops

| Option | Description | Selected |
|--------|-------------|----------|
| Codegen only | `kardio gen/check` parses model declarations and generates plain Blood SQL wrappers over sql.Table/sql.Row. No `@deriver` dependency; refined fields work by construction. Matches Phase 1/2 lowering pattern and AGENTS.md constraint. | ✓ |
| Prototype both, then decide | ROADMAP says 'Compare both before Phase 3'. Trial `@deriver` vs codegen on Email model, then lock one for Phase 3. | |
| You decide | Leave mechanism to researcher/planner; lock only the generated surface. | |

**User's choice:** Codegen only
**Notes:** Supersedes ROADMAP "compare both" prototype note.

| Option | Description | Selected |
|--------|-------------|----------|
| Methods on kardio.Db | Extend seed pattern: `Db.insert_user(body)`/`Db.get_user(id)` — concrete, typed, needs/fails visible. Generated per model, no generics. | ✓ |
| Standalone generated functions | `insert_user(db, body)` free functions taking `kardio.Db` as explicit param. | |
| Both / You decide | Lock concrete typed wrappers; exact call shape left to planner. | |

**User's choice:** Methods on kardio.Db

| Option | Description | Selected |
|--------|-------------|----------|
| In the model declaration | Annotations/fields on the model itself; codegen derives SQL, migration, admin metadata from it. Single source. | ✓ |
| Separate mapping file | Model stays pure Blood data + refinements; dedicated mapping declaration beside it. | |
| In the migration only | Migration is source of truth; model only needs column names/types. | |

**User's choice:** In the model declaration

| Option | Description | Selected |
|--------|-------------|----------|
| Typed query fragments + parse boundary | Generated `query()` takes typed filters/order/limit from model fields. Refined fields via parse_* boundary returning ValidationError with exact field; direct construction traps; multi-field errors, no side effects. | ✓ |
| Raw SQL escape hatch now | Allow explicit raw SQL in Phase 3 for complex queries. | |
| You decide | Lock: no dynamic SQL, validation before side effects, multi-error ValidationError. | |

**User's choice:** Typed query fragments + parse boundary

| Option | Description | Selected |
|--------|-------------|----------|
| UUID, timestamp, decimal, JSON | Typed wrappers over pkg/sql values: Uuid, Timestamp, Decimal, JsonValue — generated mapping per dialect. | ✓ |
| Only timestamps + JSON | Keep UUID as str, decimal as f64 for now. | |
| You decide | Lock typed, dialect-mapped wrappers; exact set/precision left to research. | |

**User's choice:** UUID, timestamp, decimal, JSON

| Option | Description | Selected |
|--------|-------------|----------|
| insert/get/update/delete/query | MOD-03 names insert, get, update, query; add delete. | ✓ |
| insert/get/update only | No delete/query in Phase 3; query comes with Phase 4 linq. | |
| Plus upsert + count | Add upsert and count in Phase 3. | |

**User's choice:** insert/get/update/delete/query

| Option | Description | Selected |
|--------|-------------|----------|
| Same ValidationError shape | MOD-05: map unique/FK/check violations to typed ValidationError (field + stable code), multiple errors, no side effects. | ✓ |
| Separate DbError for constraints | Keep DbError distinct from ValidationError. | |
| You decide | Lock: refinements are source of truth, constraint mapping deterministic and tested. | |

**User's choice:** Same ValidationError shape

| Option | Description | Selected |
|--------|-------------|----------|
| app/models/ one file per model | Canonical layout: `app/models/<name>.blood` holds refined types + Table declaration; gen model scaffolds model + migration + tests. | ✓ |
| app/models/ shared file | All models in one file. | |
| You decide | Lock one-file-per-model; gen scaffolding left to planner. | |

**User's choice:** app/models/ one file per model

---

## Migrations: source of truth & drift

| Option | Description | Selected |
|--------|-------------|----------|
| Model generates migration | `kardio gen` from model declaration produces ordered SQL migration (`0001_<slug>.sql`); hand edits allowed but check flags drift. | ✓ |
| Migration is hand-written SQL | Author writes SQL; check validates model vs migration drift. | |
| Both: typed DSL compiles to SQL | Author writes typed migration DSL; generator emits SQL + checksum. | |

**User's choice:** Model generates migration

| Option | Description | Selected |
|--------|-------------|----------|
| Generated SQL + checksums | SQL files via sql.migrate/sql.Migration with SHA checksums; db validate/diff/squash. No new DSL in Phase 3. | ✓ |
| Typed DSL only | Migrations written as Blood DSL compiled to SQL; no .sql files. | |
| SQL with guardrails | SQL files, but db diff/check warns on destructive ops. | |

**User's choice:** Generated SQL + checksums

| Option | Description | Selected |
|--------|-------------|----------|
| Status --json with drift entries, check fails | `db status --json` reports applied/pending + drift {table, model, missing_columns, extra_columns}; `kardio check` exits 1 on drift. | ✓ |
| Status only, check warns | Drift shows as warning (exit 0). | |
| Auto-fix drift | check offers verified patch to regenerate migration. | |

**User's choice:** Status --json with drift entries, check fails

| Option | Description | Selected |
|--------|-------------|----------|
| diff, squash/baseline, destructive warnings | MOD-06: db diff, squash/baseline, destructive warnings with rollback guidance. | ✓ |
| Only migrate/rollback/status + checksums | Defer diff/squash/destructive warnings. | |
| You decide | Lock: ordered numbered SQL, checksums, status drift. | |

**User's choice:** diff, squash/baseline, destructive warnings

---

## Db.Memory parity & dialect conformance

| Option | Description | Selected |
|--------|-------------|----------|
| CRUD + constraints + validation | Generated insert/get/update/delete/query, unique/FK checks, refinement validation, multi-error mapping — same typed ops/errors as SQLite/PostgreSQL for documented subset. | ✓ |
| Full relational parity | Joins, aggregations, transactions, outbox — Memory mimics SQL fully. | |
| You decide | Lock: documented subset, deterministic provide tests, conformance suite; exact subset left to research. | |

**User's choice:** CRUD + constraints + validation

| Option | Description | Selected |
|--------|-------------|----------|
| Dialect-mapped generated SQL | Codegen emits dialect-specific SQL from one model declaration; conformance runs same tests on both backends. | ✓ |
| SQLite only in Phase 3, PG later | Ship SQLite first, add PostgreSQL in follow-up. | |
| You decide | Lock: one model declaration, dialect-mapped SQL, same API/errors. | |

**User's choice:** Dialect-mapped generated SQL

| Option | Description | Selected |
|--------|-------------|----------|
| One suite, 3 backends, documented subset | MOD-07: same metadata/constraints/validation/migration tests against SQLite, PostgreSQL and Db.Memory; suite documents subset. | ✓ |
| Separate suites per backend | Each backend has own tests. | |
| You decide | Lock: shared conformance suite is Phase 3 gate. | |

**User's choice:** One suite, 3 backends, documented subset

| Option | Description | Selected |
|--------|-------------|----------|
| Yes, gate on divergence | Any documented-subset divergence between Memory and SQL layers fails conformance. | ✓ |
| Warn only | Divergence reported but tests still pass. | |
| You decide | Lock: documented subset is a contract. | |

**User's choice:** Yes, gate on divergence

---

## Transactions, outbox & pagination

| Option | Description | Selected |
|--------|-------------|----------|
| Bridge prototype: wrap sql.Db | Prototype a `kardio.Db` ↔ `sql.Db` bridge with nested transactions/savepoints before planning; handlers still declare `needs { kardio.Db }`. | ✓ |
| Flat transactions only | Single-level transaction only in Phase 3; nested/savepoints deferred. | |
| You decide | Lock: transaction works in both styles, enqueue-after-commit default. | |

**User's choice:** Bridge prototype: wrap sql.Db

| Option | Description | Selected |
|--------|-------------|----------|
| Enqueue-after-commit + outbox | DB-03: side effects recorded in transactional outbox, delivered only after commit (at-least-once + dedupe keys). | ✓ |
| Immediate side effects | Push to Queue/Mail inside transaction. | |
| You decide | Lock: enqueue-after-commit is default; outbox primitives in Phase 3, full delivery in Phase 7. | |

**User's choice:** Enqueue-after-commit + outbox

| Option | Description | Selected |
|--------|-------------|----------|
| Statement/lock/idle/transaction caps | Safe defaults for statement, lock, idle and transaction timeouts; expiry ends with typed DbError. | ✓ |
| Transaction timeout only | Only overall transaction cap. | |
| You decide | Lock: all four timeout kinds exist with typed errors. | |

**User's choice:** Statement/lock/idle/transaction caps

| Option | Description | Selected |
|--------|-------------|----------|
| Cursor + offset, max limit, deterministic order | Page<T> supports limit/offset and cursor modes with mandatory max limit, deterministic ordering, JSON envelope; DX-02 lock-update in one transaction. | ✓ |
| Offset only | Limit/offset only in Phase 3; cursor deferred to Phase 4. | |
| You decide | Lock: Page<T> with max limit and deterministic order. | |

**User's choice:** Cursor + offset, max limit, deterministic order

---

## the agent's Discretion

None — all areas used concrete recommended options; no "You decide" selections. Discretion items (exact codes, timeout values, cursor encoding, bridge internals) are listed in CONTEXT.md under "the agent's Discretion".

## Deferred Ideas

- Optional ActiveRecord-style query layer and `linq` v0.4.1 pin/integration — Phase 4 (AR-01..06); depends on Phase 3 bridge prototype.
- Seeds/factories (`DB-05`) — Phase 7.
- `upsert` and `count` generated ops — deferred from Phase 3 op set.
- Typed migration DSL — deferred; Phase 3 locks generated SQL + checksums.
- Raw SQL escape hatch in handlers — deferred; Phase 3 locks typed query fragments.
- Full relational `Db.Memory` parity — deferred; Phase 3 locks documented CRUD+constraints+validation subset.
- Full admin auto-discovery — Phase 10; Phase 3 only exposes shared model metadata.
