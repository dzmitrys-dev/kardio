# Phase 4: Optional ActiveRecord-Style Query Layer - Context

**Gathered:** 2027-01-01
**Status:** Ready for planning

<domain>
## Phase Boundary

Phase 4 adds an opt-in `[db] style = "active_record"` data-access style alongside
the default `mapper`. Active-record apps get a model-centric typed query layer
over `pkg/sql` and the separate `linq` package as the single typed query DSL
once pinned, with explicit joins/preloads/transactions, pagination and no lazy
loading, callbacks, observers, or dynamic finders. Both styles share
`kardio.Table` metadata and `kardio db` migrations, and `kardio check` rejects
mixed styles. Requirements: AR-01..AR-06, REL-07.

Carry-over (finish in this phase, before the query layer): REL-07 —
`scripts/upgrade-last-release.mjs` passes, but `release_template_table()`
(`src/release_templates.blood`) has one entry, "0.1.0", filled with the current
templates; the templates of tag `v0.1.0` must be frozen before the version
moves (criterion 7). WebSocket fix — a new connection got no answers after
another one closed; fixed in `e6422c6` with tests, but still in tag `v0.1.0`;
it must reach users in a release (criterion 8). Owner decision 2027-01-01.

Upstream check (resolved in ROADMAP): `linq` `v0.5.0` (2026-12-29, Blood
0.0.26, 592 public names, fail-closed `KeysetQ.where_required`) is the pin
candidate; `v0.4.1` does not compile with Blood 0.0.26. The Kardio integration
itself is not implemented yet.

Out of scope: views/forms (Phase 5), login/access rules (Phase 6), jobs (Phase 7),
admin auto-discovery implementation (Phase 10). Full relational `Db.Memory`
parity beyond the documented AR subset (Phase 3 D-13), raw SQL in handlers,
lazy loading/callbacks/dynamic finders.

</domain>

<decisions>
## Implementation Decisions

### AR API surface (AR-02, AR-03)

- **D-01:** The author writes a **fluent chain** in `active_record` style:
  `User.where(...).order(...).limit(...).all()`. Generated model wrappers
  delegate filters/order/joins/aggregates to `linq`; SQL is compiled at
  check/build time for type/filter diagnostics, and the SQL itself is built by
  `linq` at runtime. Generated operations never emit dynamic SQL; there is no
  second custom query DSL. — **Reversibility:** costly — the chain is the
  public author surface for every AR app; changing it breaks generated code
  and handler signatures.
- **D-02:** Terminals and writes: `find(id)` and `first()` return
  `Option<T>` (`.None`, not an error); `all()` returns `Vec<T>`; writes are
  separate typed model methods `insert`/`save`/`update`/`delete`, where
  `save` is insert-or-update by primary key. Errors are only `DbError` /
  `ValidationError` in `fails`. — **Reversibility:** costly — empty-result and
  error contracts are consumed by handlers, forms (Phase 5) and conformance.
- **D-03:** Filters are **typed columns + typed comparisons** by default
  (`col.email.eq(...)`, `col.total.gt(...)`); raw SQL is an **explicit opt-in
  escape hatch only**, outside generated operations and forbidden in handlers
  (`User.raw(...)`-style, or `sql.frag`/`sql.unsafe_raw` at a trusted position).
  — **Reversibility:** costly — the typed/raw boundary is the AR-03 gate.
- **D-04:** The chain returns a typed **`Query<T>`** object with terminals
  `all()` → `Vec<T>`, `first()` → `Option<T>`, `page(params)` → `Page<T>`.
  Aggregates `count`/`sum`/`avg`, `upsert`, and `RETURNING` are in Phase 4 as
  typed generated operations. — **Reversibility:** costly — `Query<T>` is the
  type every chain returns; aggregates/upsert in scope now means conformance
  must cover them.
- **D-05:** AR transactions use **`kardio.Db.transaction`** exactly as in
  Phase 3 (bridge D-17), including outbox enqueue-after-commit. There is no
  separate `chain.begin()` API. Handlers still declare only
  `needs { kardio.Db }`. — **Reversibility:** costly — transaction/outbox
  helpers are shared by both styles; a second API would diverge the conformance
  subset.
- **D-06:** AR chains use the **same typed terminals on `kardio.Db.Memory`**
  (`provide { kardio.Db.Memory, ... }` gives `Query<T>`/`all`/`first`/`save`
  deterministically). Full SQL semantics stay on the SQLite/PostgreSQL lane.
  — **Reversibility:** costly — `Db.Memory` parity for AR is a conformance
  gate, not a fallback.

### Preloads and joins (AR-02)

- **D-07:** Relations are declared **in the model declaration itself**
  (`kardio.Table`, Phase 3 D-03). Codegen generates typed `preload`/`join`
  operations — the author writes `.preload(author)` / `.join(author)`, never
  strings. One declaration derives SQL, migrations, drift and admin metadata.
  — **Reversibility:** costly — model files, migration generator and `kardio
  check` drift logic all read this single source.
- **D-08:** **Both** preload and join exist: `preload` is a separate batch
  query (no N+1), `join` is inside the chain's SQL. Nested preloads
  (`.preload(author.posts)`) are supported; both are typed from the model
  declaration. — **Reversibility:** costly — preload vs join is the N+1
  contract for every AR app.
- **D-09:** **`kardio check` rejects access to a relation without a preload**
  (N+1 diagnostic with a patch/hint to the preload). Generated operations are
  only reachable through `preload`/`join`; preload is the idiomatic default,
  join is an explicit opt-in. — **Reversibility:** costly — a check error is a
  contract consumed by agents and CI.
- **D-10:** Preload returns a **typed structure with the field filled**:
  `.preload(author)` returns `User` with `author: Author` (typed
  `Option`/`Vec`); without preload the field is `.None`/empty and access is
  rejected by D-09. — **Reversibility:** costly — result shape is the
  author-visible contract of preload.
- **D-11:** Idiom visibility is a framework-wide principle, not a Phase 4
  exception: `SKILLS.md` (GENERATED), `kardio explain`, and generated docs
  describe typed `preload`/`join` (and every other idiom), and `kardio check`
  diagnostics carry a patch/hint to the preload. Downstream agents must be
  able to learn the idiom without asking the user. — **Reversibility:**
  reversible — documentation/agent-surface only, no runtime gate.

### `linq` pin and bridge (AR-05)

- **D-12:** **Pin `linq` v0.5.0 now** (owner approval recorded in this
  discussion). Declare `sql` beside `linq` in `package.blood`, without the old
  `Grant` (per the linq 0-5 upgrade guide). `docs/SPEC.md` §4.6 must be
  updated from `v0.4.1` to `v0.5.0` in the same push. Conformance covers
  fail-closed `query_as`/`each_batch`. — **Reversibility:** one-way — a pinned
  dependency version is a published contract; unpinning after apps depend on
  it breaks `package.lock` and conformance.
- **D-13:** The **`kardio.Db`/`sql.Db` bridge is hidden behind generated
  wrappers**: generated model wrappers delegate to `linq` internally; handlers
  see only `Query<T>`/Db methods with `needs { kardio.Db }`. `linq` runner
  functions with `needs { sql.Db }` exist only inside generated code, never in
  app code. — **Reversibility:** costly — the effect seam is what keeps
  handlers uniform across both styles.
- **D-14:** **Kardio enforces fail-closed `where` for update/delete**: a
  generated update/delete without a `where` is a `kardio check` error. This is
  a Kardio rule, not a gate on `linq`'s `where_required` API; `linq`'s
  fail-closed behaviour is a bonus, not a dependency. — **Reversibility:**
  costly — a check error contract for every generated write.

### Conformance and pagination (AR-04, AR-06)

- **D-15:** The shared conformance suite runs the **full AR subset** on
  SQLite, PostgreSQL, and `kardio.Db.Memory`: CRUD, typed filters/order/limit,
  preloads/joins, aggregates, upsert, `RETURNING`, and transactions. Divergence
  inside the documented subset is a conformance failure; tests needing full
  SQL semantics may use `sql.sqlite.Memory`. — **Reversibility:** costly —
  the suite is the parity gate for both styles.
- **D-16:** Pagination is the **single `Page<T>`/`PageParams`** (Phase 3
  D-20): `Query.page(params)` → `Page<T>` with limit/offset **and** cursor
  (signed, bound to sort and filter), mandatory max limit, deterministic
  ordering. `linq` `keyset()` is only an internal mechanism, not a public API.
  — **Reversibility:** costly — the JSON envelope and cursor binding are
  consumed by views/SEO and Phase 5 pagination components.
- **D-17:** `Db.Memory` gives **full parity inside the documented AR subset**
  for preloads/joins, aggregates, upsert and `RETURNING`; behaviour outside
  the subset fails explicitly, never silently falls back. — **Reversibility:**
  costly — `Db.Memory` is the default hermetic test prelude for every app.
- **D-18:** Transactions in AR conformance cover **commit/rollback plus
  outbox enqueue-after-commit** identically for mapper and AR, on SQLite,
  PostgreSQL and `Db.Memory`. — **Reversibility:** costly — outbox delivery
  ordering is a correctness contract for jobs/mail.

### Style switching and release carry-over (AR-01, REL-07)

- **D-19:** Switching `[db] style` from `mapper` to `active_record` is by
  **regeneration only**: change the config and `kardio gen` regenerates
  `app/generated/db.blood`; generated files are never hand-edited. Mixed
  mapper/AR usage is a `kardio check --json` **error** with diagnostic, hint
  and patch. — **Reversibility:** costly — regeneration is the canonical
  layout rule; hand-editing generated files is already a contract violation.
- **D-20:** Freeze the `v0.1.0` template text in **`src/release_templates.blood`
  before the query layer**, with a test comparing the frozen text against git
  tag `v0.1.0` (`git show`). `kardio upgrade` from 0.1.0 to the next version
  turns an untouched app into a new app and merges an edited file against the
  0.1.0 text; `scripts/upgrade-last-release.mjs` passes with an empty
  `BETWEEN_RELEASES`. — **Reversibility:** one-way — frozen release text is a
  published contract; changing it breaks upgrade of existing apps.
- **D-21:** The WebSocket fix (`e6422c6`) ships in the next release as a
  **minor version** (main has breaks since `v0.1.0`, per `STABILITY.md`), not
  a patch. The owner approves the version, tag and release. Live proof: in an
  app made by that release, a connection opened after another one closed gets
  answers. — **Reversibility:** one-way — version/tag/release are published
  and never moved or deleted.

### the agent's Discretion

- Exact fluent-chain syntax details (method names for typed comparisons,
  `Query<T>` method set, `save` vs `insert`/`update` naming) — bounded by
  D-01/D-02/D-04; the chain must stay typed and `linq`-delegated.
- Exact preload/join codegen shapes (generated function names, batching
  implementation, nested-preload depth limit) — bounded by D-07/D-08/D-10.
- Exact `kardio check` diagnostic codes for mixed styles, missing `where`,
  and relation-without-preload, and their patch contents — bounded by D-09/D-14/D-19.
- Exact `linq` v0.5.0 API mapping for aggregates/upsert/`RETURNING`/keyset —
  bounded by D-12/D-15; research must confirm against the pinned release.
- Exact `Db.Memory` subset document wording for AR — bounded by D-17.
- Exact frozen-template test mechanics (`git show` vs fixture) — bounded by D-20.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase scope, requirements and prior decisions
- `.planning/ROADMAP.md` — Phase 4 goal, success criteria 1–8, `linq` v0.5.0
  pin note, carry-over REL-07 (criteria 7–8), depends on Phase 3/3.3 and
  owner approval of the pin.
- `.planning/REQUIREMENTS.md` — AR-01..AR-06, REL-07 (Partly done).
- `.planning/phases/03-models-migrations-and-database/03-CONTEXT.md` — Phase 3
  decisions carried forward: D-01 codegen-only, D-02 concrete methods on
  `kardio.Db`, D-03 one-fact-once model declaration, D-04 typed fragments,
  D-06 op set, D-13/D-15/D-16 `Db.Memory` subset + shared conformance,
  D-17 `kardio.Db`/`sql.Db` bridge prototype, D-20 `Page<T>`/`PageParams`.
- `.planning/phases/03.3-one-command-starts-the-app/03.3-CONTEXT.md` — generated
  entry pattern (seed/console entries) reusable for AR generated wrappers;
  live proof on `site/demo/shop`.
- `.planning/phases/03.2-production-foundations/03.2-CONTEXT.md` — `[db]`
  pool/`direct_url` config contract (D-05/D-06) that AR layers must respect.

### Architecture and implementation constraints
- `docs/SPEC.md` §4.6 — data-access styles; **update v0.4.1 → v0.5.0 in this
  phase** (D-12). §2.0 (state each fact once), §2.6 (shareable services),
  §9 open questions.
- `docs/IMPLEMENTATION-NOTES.md` — Blood 0.0.30 limitations; `kardio.Db`
  shareable over `sql.Db` (non-shareable); no `@kardio.*`/`@derive(kardio.Table)`
  in `src/`.
- `docs/CLI.md` — `kardio check`/`gen`/`db`/`upgrade` surface, exit codes
  0/1/2/3, `--json` contract; `kardio check` rejects mixed styles.
- `STABILITY.md` — minor-version rule for the WebSocket-fix release (D-21);
  owner approves version, tag and release.
- `AGENTS.md` — `blood check`/`blood test`/`blood lint` (0 findings) gate;
  sceptical verification on `site/demo/shop`; docs-in-step table;
  `KARDIO_TEST_PG_URL` opt-in live lane.

### Implementation constraints (codebase scout)
- `src/config.blood:27,348` — `db_style` default `"mapper"`;
  `templates/kardio.toml:57` + `src/templates.blood:71` — `style = "{{db_style}}"`.
  No mixed-style check found in `src/checks.blood` yet (AR-01 gap).
- `src/codegen.blood` — `lower_db_ops` → `app/generated/db.blood`; extend this
  chain for AR generated wrappers, not a parallel generator.
- `src/db_pagination.blood` — `Page<T>`/`PageParams`, signed cursor bound to
  sort/filter, mandatory max limit (Phase 3 D-20).
- `src/db_memory.blood` — `Db.Memory` layer; `src/db_sql.blood` — shared SQL
  row ops; `src/db_ops.blood` — typed `Db` operations over `DbStore`.
- `src/dbstate.blood` — `db_run`/`db_config_with_env`; `src/release_templates.blood`
  — `release_template_table()` (REL-07 freeze target).
- `package.blood` — currently `sql`, `bsqlite`, `sql.sqlite`, `sql.pg`, `pg`
  deps; **no `linq`** yet (D-12 adds it).
- `site/demo/shop` — live proof target for AR criteria and the WebSocket fix.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/codegen.blood` `lower_db_ops` → `app/generated/db.blood` — the
  generation chain AR wrappers extend; `src/db_ops.blood` / `src/db_sql.blood`
  are the typed-SQL building blocks.
- `src/db_pagination.blood` — `Page<T>`/`PageParams` with signed cursor and
  mandatory max limit (D-16 reuses this, not `linq` keyset).
- `src/db_memory.blood` — `Db.Memory` over `Mutex<MemState>` with transaction
  savepoints; the parity target for AR (D-06/D-17).
- `src/dbstate.blood` `db_run` / `db_config_with_env` — migration dispatch and
  `DATABASE_URL` precedence AR layers must match; `src/release_templates.blood`
  for the REL-07 freeze.
- Phase 3 bridge prototype (`kardio.Db`/`sql.Db`) and `kardio.Db.transaction`
  / outbox helpers (D-17/D-18) — AR transactions reuse these unchanged.

### Established Patterns
- Explicit `needs`/`fails` on every service/layer; validation before side
  effects; deterministic `provide { ... }` tests (no Docker, ports, network,
  wall-clock in the default lane) — live PG lanes are opt-in.
- One fact once: model declaration derives SQL, migration, drift checks and
  admin metadata; templates mirror byte-for-byte with drift tests.
- Exit codes 0/1/2/3; `kardio check` exits 1 only on `error` diagnostics;
  `kardio::...` namespaced diagnostic codes with applyable patches.
- Generated files (`app/generated/`) are never hand-edited; `kardio gen`
  regenerates them (D-19).

### Integration Points
- `src/config.blood` + `templates/kardio.toml` + `src/templates.blood` —
  `[db] style` handling; mixed-style rejection lands in `src/checks.blood`.
- `src/codegen.blood` → `app/generated/db.blood` — AR generated wrappers
  delegate to `linq` (D-13); `package.blood` — `linq` pin (D-12).
- `src/db_memory.blood` + `src/db_pagination.blood` — `Db.Memory` parity and
  `Page<T>` integration for AR chains (D-06/D-15/D-16/D-17).
- `src/release_templates.blood` + `scripts/upgrade-last-release.mjs` — REL-07
  freeze and upgrade proof (D-20); `site/demo/shop` — live proof.

</code_context>

<specifics>
## Specific Ideas

- The user framed preloads/joins as a framework-wide idiom principle: agents
  must know it and users must find it understandable — hence D-11 (SKILLS.md +
  `kardio explain` + generated docs for every idiom, not only preloads).
- The "both" answers were resolved as typed-first + explicit opt-in:
  typed comparisons + raw escape hatch (D-03); check/build type diagnostics +
  runtime `linq` SQL building (D-01); preload (batch) + join (in-chain) (D-08).
- `where_required` was first answered "no requirement", then clarified:
  Kardio enforces it as a check error (D-14), not via the `linq` API.
- `linq` pin: owner approval recorded in this discussion (D-12).
- SPEC §4.6 still says `v0.4.1`; ROADMAP says `v0.5.0` — the discrepancy is
  noted in canonical refs and must be fixed in the same push as the pin.

</specifics>

<deferred>
## Deferred Ideas

- Full relational `Db.Memory` parity beyond the documented AR subset — Phase 3
  D-13 scope, extended only as AR-04 requires.
- Raw SQL in handlers — forbidden; the explicit opt-in escape hatch (D-03) is
  the only route, and only outside generated operations.
- Lazy loading, callbacks, observers, dynamic finders — excluded by design
  (ROADMAP/PROJECT out-of-scope).
- `pooler` config enum — Phase 3.2 D-08/D-10 left to research/planner; AR must
  not re-litigate pool limits.
- Views/forms for AR models — Phase 5; AR only provides typed data and
  `Page<T>` for views to consume.

</deferred>

---

*Phase: 04-Optional ActiveRecord-Style Query Layer*
*Context gathered: 2027-01-01*
