# Phase 3: Models, Migrations, and Database - Context

**Gathered:** 2026-12-27
**Status:** Ready for planning

<domain>
## Phase Boundary

Phase 3 delivers validated models over Blood 0.0.24 `pkg/sql`: `kardio.Table` declarations in `app/models/` lowered by `kardio gen`/`kardio check` into generated typed SQL operations (concrete methods on `kardio.Db`), shared ordered SQL migrations with checksums/diff/squash, relations/FK/indexes/enums/JSON/composite keys, multi-error refinement validation, transactions/outbox, pagination, and schema drift checks across SQLite (`pkg/sql` + `bsqlite`), PostgreSQL (`pkg/pg`), and `kardio.Db.Memory`. Requirements from ROADMAP/REQUIREMENTS are locked (MOD-01..07, DB-01..04, DB-06, MIG-01..02, DX-02); the decisions below cover **how** to implement them.

Out of scope/handoff: optional ActiveRecord-style query layer and `linq` pin/integration (Phase 4, depends on the Phase 3 `kardio.Db`/`sql.Db` bridge prototype); seeds/factories (`DB-05`, Phase 7); fullstack views/forms/SEO (Phase 5); `kardio dev` local Postgres/SQLite (Phase 3.1); admin auto-discovery *implementation* (Phase 10) — Phase 3 only exposes the shared metadata it consumes.

</domain>

<decisions>
## Implementation Decisions

### Table lowering & generated ops

- **D-01:** `kardio.Table` is lowered by **codegen only** (`kardio gen`/`kardio check`), not by a package `@deriver`. Codegen parses model declarations and generates plain Blood SQL wrappers over `sql.Table`/`sql.Row`/query fragments, so refined fields (e.g. `email: Email`) work by construction where `@derive(sql.Table)` refuses them. This resolves SPEC §9's derive-vs-codegen question for Phase 3 and supersedes the "compare both" prototype note in ROADMAP. — **Reversibility:** costly — every generated operation, migration, and check diagnostic depends on the codegen lowering path; switching to a derive would require re-generating all apps.
- **D-02:** Generated per-model operations are **concrete typed methods on `kardio.Db`** (extending the seed `Db.insert_user`/`Db.get_user` pattern), not generic helpers or standalone functions. Handlers declare `needs { kardio.Db }` and never write dynamic SQL. — **Reversibility:** costly — handler signatures, generated tests, and `Db.Memory` conformance all key off this service shape.
- **D-03:** Relations, foreign keys, indexes/unique constraints, defaults, timestamps, enums, JSON, arrays and composite keys are declared **in the model declaration itself** — one fact, once. Codegen derives SQL mapping, migration DDL, drift checks and admin metadata from it; no separate mapping file. — **Reversibility:** costly — model files, migration generator, and `kardio check` drift logic all read this single source.
- **D-04:** Mapper-style query operations use **typed query fragments** built from model fields (no raw SQL strings in handlers), and refined fields go through a **parse boundary** returning `kardio.ValidationError` with the exact field; direct construction traps. Validation collects **multiple field errors** and runs before any side effect. — **Reversibility:** costly — the fragment API is the Phase 4 `linq` bridge surface; changing it would break both styles.
- **D-05:** Phase 3 ships typed wrapper types for **UUID, timestamp, decimal, and JSON** fields (ROADMAP prototype-first item), dialect-mapped per backend (e.g. SQLite text/real vs PostgreSQL `uuid`/`numeric`/`jsonb`). Raw `str`/`f64` must not leak into model fields for these kinds.
- **D-06:** Minimum generated op set per model is **`insert`, `get`, `update`, `delete`, `query`** (MOD-03). `upsert` and `count` are deferred (see Deferred Ideas). Each op is typed, declares `needs`/`fails`, and validates refinements before any side effect.
- **D-07:** DB constraint violations (unique, FK, check) map to the **same typed `ValidationError` shape** as refinement failures (field + stable code), collecting multiple errors, with no side effects on failure. Handlers see one error type for validation and constraints. — **Reversibility:** costly — Phase 2's 422 mapping and Phase 5 form error rendering depend on this unified shape.
- **D-08:** Model declarations live in **`app/models/` — one file per model**, holding refined types and the `kardio.Table` declaration. `kardio gen model` scaffolds model + migration + tests; `gen resource` adds actions (views arrive in Phase 5). — **Reversibility:** costly — canonical layout enforced by `kardio check` (Phase 1/2 precedent).

### Migrations: source of truth & drift

- **D-09:** The **model is the source of truth**; `kardio gen` generates ordered SQL migrations from it (sequential numbering `0001_<slug>.sql`, Phase 1 convention). Hand edits are allowed but drift is reported. — **Reversibility:** costly — migration generator, drift checks, and generated tests all assume model→migration derivation.
- **D-10:** Migrations are **generated SQL files** applied via `sql.migrate`/`sql.Migration`, with **SHA checksums** and `db validate`/`diff`/`squash`. No typed migration DSL in Phase 3 (MOD-06 lifecycle is covered by SQL + checksums + guardrails; see Deferred Ideas).
- **D-11:** `kardio db status --json` reports applied/pending migrations plus **drift entries** (`table`, `model`, `missing_columns`, `extra_columns`). `kardio check` **exits 1 on drift** (MIG-01/MIG-02), not a warning. — **Reversibility:** costly — exit-code contract is consumed by agents and CI.
- **D-12:** Phase 3 migration lifecycle includes **`db diff`, squash/baseline, and destructive-migration warnings** with rollback guidance (MOD-06), in addition to `migrate`/`rollback [--to VERSION]`/`status`.

### Db.Memory parity & dialect conformance

- **D-13:** `kardio.Db.Memory` guarantees parity for the **documented subset: CRUD (`insert`/`get`/`update`/`delete`/`query`) + constraints + validation** — same typed ops and error shapes as SQLite/PostgreSQL, enough for deterministic `provide { kardio.Db.Memory, ... }` handler tests. Full relational/SQL semantics (joins, aggregates, full transactions) are out of the Phase 3 subset.
- **D-14:** SQLite vs PostgreSQL differences are handled by **dialect-mapped generated SQL** from one model declaration (types, JSON, UUID, timestamps). The author writes no dialect-specific code; conformance runs the same tests on both backends.
- **D-15:** One **shared conformance suite** (MOD-07) runs the documented subset against **SQLite, PostgreSQL, and `Db.Memory`**; the suite documents what is and is not in the subset. CI runs SQLite+Memory by default; PostgreSQL is opt-in.
- **D-16:** Divergence between `Db.Memory` and a SQL layer **inside the documented subset is a conformance failure** (gate), not a warning. Behavior outside the documented subset is explicitly out of scope, not a failure.

### Transactions, outbox & pagination

- **D-17:** `kardio.Db.transaction` is built on a **bridge prototype wrapping `sql.Db`** (ROADMAP prototype-first), because `pkg/sql` keeps transaction hooks private. The bridge supports **nested transactions/savepoints**; handlers still declare only `needs { kardio.Db }` — the bridge is internal. Phase 4 depends on this prototype for the `linq` bridge. — **Reversibility:** costly — both data-access styles and Phase 4 depend on the bridge shape.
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

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Product, requirements and roadmap
- `.planning/PROJECT.md` — product, ideology (state each fact once, visible effects), constraints, Key Decisions, open questions (incl. `kardio.Table` derive vs codegen, `Db.Memory` parity subset, `linq` pin).
- `.planning/REQUIREMENTS.md` — Phase 3 requirements: MOD-01..07, DB-01..04, DB-06, MIG-01..02, DX-02; Phase 4 AR-01..06 (depends on Phase 3 bridge).
- `.planning/ROADMAP.md` — Phase 3 goal, success criteria 1–9, prototype-first (bridge + wrapper types), research inputs, Phase 3.1/4 handoffs.

### Architecture and implementation constraints
- `docs/SPEC.md` §4.1–4.3 (validation via refinements, `kardio.Table` over `pkg/sql`), §4.4 (DX-01 lowering), §2.6 (runtime/shareable services), §9 open questions — derive vs codegen, `Db.Memory` parity subset.
- `docs/IMPLEMENTATION-NOTES.md` — Blood 0.0.24 limits: `@derive(sql.Table)` refuses refined fields; package `@deriver` trial results (field attrs work, relations/row decoding untested); `sql.Db`/`std.sys.Env` non-shareable (so `kardio.Db` must be `shareable service` over `Shared`/`Mutex`/pool state); Phase 1/2 implemented CLI.
- `docs/CLI.md` — `kardio db` command surface (`migrate|rollback|status|seed|validate|diff|squash`), exit codes 0/1/2/3, `--json` contract.
- `AGENTS.md` — `blood check`/`blood test`/`blood lint` (0 findings) gate; no `@kardio.*` or `@derive(kardio.Table)` in `src/`; canonical style rules.

### Prior phase context (carried forward)
- `.planning/phases/02-http-routing-and-channels/02-CONTEXT.md` — Phase 2 decisions: `kardio.Db`/`Queue`/`Hub` are `shareable service`s; generated lowering pattern; `kardio check` diagnostic codes/patches; templates mirror `src/cli/templates.blood` with drift tests; Phase 2 explicitly handed SQL/DB layers to Phase 3.
- `.planning/phases/01-cli-and-agent-contract/01-CONTEXT.md` — Phase 1 decisions: sequential `0001_<slug>.sql` migrations, generated-file manifest, `kardio check` exit 1 only on `error` diagnostics, deterministic `--json`, `provide { ... }` test prelude.

### Seed code and templates
- `src/effects.blood` — seed `kardio.Db`/`Db.Memory`/`Queue.Inline` `shareable service`/`layer` pattern with `Mutex` state; `src/types.blood` + `src/validation.blood` — `Email` refinement, `parse_email` boundary, `ValidationError`.
- `templates/kardio.toml` — `[db]` config location to extend with timeouts/dialect keys; `templates/SKILLS.md` — GENERATED blocks to extend with model/migration status.
- `schemas/check.schema.json`, `schemas/map.schema.json` — stable `check --json` / `map --json` contracts that drift diagnostics must fit (bump `schema_version` only on breaking change).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Seed `src/effects.blood`: `Db.Memory` layer over `Mutex<DbState>` with `parse_email` validation before side effects, and `Db.insert_user`/`get_user` concrete ops — the direct template for generated per-model methods and `Db.Memory` parity.
- `src/types.blood` + `src/validation.blood`: `ValidationError { field, message }`, `Email` `where` refinement, `parse_email` validating boundary — reuse for multi-error validation and refined-field handling.
- Phase 2 codegen/lowering machinery (`src/cli/lower.blood`, `parse.blood`, `checks.blood`, `diagnostics.blood`, `analysis.blood`): DX-01 lowering, `kardio::<area>::<slug>` diagnostics with verified patches, and generated `app/generated/` files — extend this chain for model declarations, SQL fragments, and drift diagnostics; do not invent a parallel generator.
- `templates/kardio.toml` + `src/cli/templates.blood` mirror with drift tests — any `[db]` timeout/dialect key requires synchronized updates to both.

### Established Patterns
- Explicit `needs`/`fails` on every service/layer; validation before side effects; deterministic `provide { kardio.Db.Memory, kardio.Queue.Inline, std.sys.Clock.Fixed, std.sys.MemFs }` tests (no Docker/ports/network/wall-clock).
- Generated apps keep target-surface declarations (`app/models/`, `app/routes.blood`) unloaded and lower them to plain Blood in `app/generated/`; `kardio check` enforces layout, `needs`/`fails`, and mode/capability contracts.
- One fact once: model declaration derives SQL, migration, drift checks and admin metadata. Changing one thing must not mean owning the rest (config → override → eject ladder).

### Integration Points
- `src/cli/parse.blood` → `lower.blood` → `analysis.blood` → `checks.blood` → `templates.blood`/`gen.blood`: model declarations must flow through this chain or `map`/`routes`/`sync`/`check` will disagree.
- `kardio.Db` (shareable service) is the bridge point for `sql.Db` (non-shareable) and for Phase 4 `linq` runners — the Phase 3 bridge prototype decides the `needs { kardio.Db }` vs `needs { sql.Db }` seam.
- Phase 2 runtime handlers/actions (`src/http/`) declare `needs { kardio.Db }` and consume generated ops; Phase 5 views consume `Page<T>` and form validation errors; Phase 10 admin consumes model metadata.

</code_context>

<specifics>
## Specific Ideas

- D-01 supersedes ROADMAP's "compare both before Phase 3" prototype note: codegen only, no `@deriver` trial needed for Phase 3.
- Generated op set is exactly insert/get/update/delete/query; upsert/count deferred (not a Phase 3 gate).
- Migration source of truth is the model; SQL files with checksums, `db diff`/`squash`/destructive warnings — no typed migration DSL in Phase 3.
- `Db.Memory` parity is gated only on the documented CRUD+constraints+validation subset; undocumented divergence is out of scope, not a failure.
- Timeout defaults and cursor encoding are left to research/planner — they are not user-facing choices locked here.

</specifics>

<deferred>
## Deferred Ideas

- Optional ActiveRecord-style query layer and `linq` v0.4.1 pin/integration — Phase 4 (AR-01..06); depends on the Phase 3 bridge prototype (D-17).
- Seeds/factories (`DB-05`) — Phase 7.
- `upsert` and `count` generated ops — deferred from the Phase 3 op set (D-06); may land in Phase 4.
- Typed migration DSL — deferred; Phase 3 locks generated SQL + checksums (D-10).
- Raw SQL escape hatch in handlers — deferred; Phase 3 locks typed query fragments (D-04).
- Full relational `Db.Memory` parity (joins, aggregates, full transaction semantics) — deferred; Phase 3 locks documented CRUD+constraints+validation subset (D-13).
- Full admin auto-discovery implementation — Phase 10; Phase 3 only exposes shared model metadata (D-03).

</deferred>

---

*Phase: 3-Models, Migrations, and Database*
*Context gathered: 2026-12-27*
