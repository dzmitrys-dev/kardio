# Phase 03: Models, Migrations, and Database - Pattern Map

**Mapped:** 2026-12-27
**Files analyzed:** 36
**Analogs found:** 35 / 36 (25 exact, 7 role-match, 3 partial, 1 no analog)
**Scope:** `src/cli/{parse,lower,gen,checks,diagnostics,analysis,codegen,map,sync,args,templates}.blood`, `src/{effects,types,validation,http/memory}.blood`, `templates/`, `schemas/`, `tests/fixtures/app_workspace/`. All analog paths below were verified with `git ls-files -- <path>` (tracked source only; no `.gsd/capabilities/` mirrors).
**Locked constraints applied:** D-01 codegen-only lowering (no `@deriver`/`@derive(sql.Table)` in `src/`), D-02 concrete `kardio.Db` methods, D-03 one-fact model declarations, D-04 parse boundary + multi-error validation, D-06 insert/get/update/delete/query only, D-07 unified `ValidationError`, D-09..D-12 model→SQL migrations with checksums/drift, D-13..D-16 `Db.Memory` documented-subset parity, D-17 `sql.Db` bridge, D-18 outbox-after-commit, D-19 timeouts, D-20 `Page<T>`/cursor.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `src/db.blood` | service (bridge) | request-response / CRUD over `sql.Db` | `src/effects.blood:6-56` | role-match |
| `src/db_memory.blood` | layer | CRUD | `src/effects.blood:29-56` | exact |
| `src/db_sqlite.blood` | layer | CRUD | `src/http/memory.blood:497-528` (parameterized layer) | role-match |
| `src/db_postgres.blood` | layer | CRUD | `src/http/memory.blood:497-528` (parameterized layer) | role-match |
| `src/db_types.blood` | utility/type | transform (encode/decode) | `src/types.blood:108-125` | role-match |
| `src/db_pagination.blood` | utility/type | transform | — none — | no analog |
| `src/db_outbox.blood` | service/layer | event-driven | `src/effects.blood:60-89` (`Queue.Inline`) | partial |
| `src/cli/dbcmd.blood` | CLI command | request-response (file-I/O) | `src/cli/args.blood:5-36`, `src/cli/gen.blood:926-952` | partial |
| `src/effects.blood` (extend `Db`) | service | CRUD | itself `src/effects.blood:6-56` | exact |
| `src/types.blood` (extend) | model/type | transform | itself `src/types.blood:4-14` | exact |
| `src/validation.blood` (extend) | utility | transform | itself `src/validation.blood:4-13` | exact |
| `src/cli/parse.blood` (extend) | parser | file-I/O | itself `src/cli/parse.blood:5-20,414-528` | exact |
| `src/cli/lower.blood` (extend) | codegen | file-I/O | itself `src/cli/lower.blood:6-26` | exact |
| `src/cli/gen.blood` (extend) | codegen | file-I/O | itself `src/cli/gen.blood:189-249,926-952` | exact |
| `src/cli/checks.blood` (extend) | check | file-I/O | `src/cli/diagnostics.blood:1405-1410` (`run_check`) | partial |
| `src/cli/args.blood` (extend) | CLI parser | request-response | itself `src/cli/args.blood:5-36,326-344` | exact |
| `src/cli/diagnostics.blood` (extend) | codegen/check | file-I/O | itself `src/cli/diagnostics.blood:1059-1090` | exact |
| `src/cli/analysis.blood` (extend) | analysis | file-I/O | itself `src/cli/analysis.blood:186-190,682-697` | exact |
| `src/cli/codegen.blood` (extend) | codegen/manifest | file-I/O | itself `src/cli/codegen.blood:124-163` | exact |
| `src/cli/map.blood` (extend) | CLI output | file-I/O | itself `src/cli/map.blood:44-60` | exact |
| `src/cli/sync.blood` (extend) | CLI output | file-I/O | itself `src/cli/sync.blood:207-223` | exact |
| `src/cli/templates.blood` (extend) | template | file-I/O | itself `src/cli/templates.blood:10,527-542,782-804` | exact |
| `templates/kardio.toml` (extend `[db]`) | config | — | `src/cli/templates.blood` (`KARDIO_TOML` mirror) | exact |
| `templates/SKILLS.md` (extend) | template | — | `src/cli/templates.blood` (`SKILLS_MD` mirror) | exact |
| `package.blood` (decide deps) | config | — | itself `package.blood:5-9` | exact |
| `app/generated/db.blood` (new, generated) | generated code | CRUD | `src/cli/lower.blood:6-26` + `tests/fixtures/app_workspace/app/app/generated/models.blood` | role-match |
| `app/generated/models.blood` (generated, extend) | generated code | file-I/O | `src/cli/lower.blood:6-26` | exact |
| `migrations/NNNN_<slug>.sql` (generated) | generated artifact | file-I/O | `src/cli/gen.blood:198-249` + `tests/fixtures/app_workspace/app/migrations/0001_init.sql` | exact |
| `tests/conformance/*_tests.blood` (new) | test | CRUD | `src/effects_tests.blood:3-14` | role-match |
| `src/cli/dbcmd_tests.blood` (new) | test | file-I/O | `src/cli/gen_tests.blood:302-351` | role-match |
| `src/effects_tests.blood` (extend) | test | CRUD | itself `src/effects_tests.blood:3-14` | exact |
| `src/validation_tests.blood` (extend) | test | transform | itself `src/validation_tests.blood:3-11` | exact |
| `src/cli/parse_tests.blood` (extend) | test | file-I/O | itself (parser round-trip, see `gen_tests.blood:302-327`) | exact |
| `src/cli/lower_tests.blood` (extend) | test | file-I/O | itself `src/cli/lower_tests.blood:54-73` | exact |
| `src/cli/gen_tests.blood` (extend) | test | file-I/O | itself `src/cli/gen_tests.blood:329-351` | exact |
| `src/cli/check_tests.blood` (extend) | test | file-I/O | itself (e.g. `sql.Db` needs test at `src/cli/check_tests.blood:1015`) | exact |

## Pattern Assignments

### `src/db.blood` (service, bridge) + `src/db_memory.blood` / `src/db_sqlite.blood` / `src/db_postgres.blood` (layers)

**Analog:** `src/effects.blood:6-56` (the seed `Db` service + `Db.Memory` layer) — the direct template for D-02/D-17. `src/http/memory.blood:466,497-528` for parameterized layers (`Http.Memory.Spooling(limits, ...)`).

**Service shape** (`src/effects.blood:6-10`):
```blood
pub shareable service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    fn get_user(id: u64) -> User fails { DbError }
    fn user_count() -> u64
}
```

**Layer state pattern** (`src/effects.blood:12-19`):
```blood
priv struct DbState {
    next_id: u64,
    users: Vec<User>,
}

priv fn new_db_state() -> std.sync.Mutex<DbState> {
    std.sync.Mutex.new(DbState { next_id: 1, users: [] })
}
```

**Validate-before-side-effect + `state.with`** (`src/effects.blood:29-56`):
```blood
pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()

    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError } {
        let email = parse_email(body.email.clone())?
        let name = body.name.clone()
        state.with { mut s =>
            let id = s.next_id
            s.next_id += 1
            let user = User { id, email: email.clone(), name: name.clone() }
            s.users.push(user.clone())
            user
        }
    }

    fn get_user(id: u64) -> User fails { DbError } {
        let found = state.with { mut s => find_user(s.users, id) }
        if found is .Some(user) {
            user
        } else {
            fail DbError { message: "user $id not found" }
        }
    }
}
```

**Parameterized layer (for `Db.Sqlite`/`Db.Postgres` constructors)** (`src/http/memory.blood:497`):
```blood
pub layer Http.Memory.Spooling(limits: ServerLimits, spool_root: str): Http needs { Routes, Security, Telemetry, Crypto, Health, SessionStore, std.sys.Clock, std.sys.Fs } {
    let state: std.sync.Mutex<MemoryState> = new_memory_state()
    ...
}
```

**Rules for the bridge:** keep `shareable service Db` in `src/db.blood`; only `db_memory`/`db_sqlite`/`db_postgres` layers touch `sql.*`; handlers never `needs { sql.Db }` (enforced by `src/cli/checks.blood:2010-2014` — `kardio::needs::not_shareable`, patch rewrites `sql.Db` → `kardio.Db`). The bridge's transaction/savepoint API has **no analog** — prototype against `sql.sqlite.Memory` first (RESEARCH Open Q. 5, A2/A5), do not copy the seed's flat `Mutex` state into transaction handling.

---

### `src/db_types.blood` (utility/type: UUID / Timestamp / Decimal / Json wrappers)

**Analog:** `src/types.blood:108-125` (refined type + raw-input struct + persisted struct).

**Refinement pattern** (`src/types.blood:101-110`):
```blood
priv fn has_at(s: str) -> bool {
    for i in 0..s.len() {
        if s.byte(i) == '@' { return true }
    }
    false
}

/// A validated email address. Constructing `Email(raw)` directly traps when
/// the rule fails; untrusted input goes through `parse_email` instead.
pub type Email = str where has_at(self) && self.len() >= 5
```

**Raw vs persisted split** (`src/types.blood:112-125`):
```blood
/// Wire payload for creating a user.
@derive(Show, Eq)
pub struct NewUser {
    pub email: str,
    pub name: Option<str>,
}

/// Persisted user model.
@derive(Show, Eq)
pub struct User {
    pub id: u64,
    pub email: Email,
    pub name: Option<str>,
}
```

**Error shape to extend** (`src/types.blood:4-14`):
```blood
@derive(Show, Eq)
pub struct ValidationError {
    pub field: str,
    pub message: str,
}

/// A database operation failed.
@derive(Show, Eq)
pub struct DbError {
    pub message: str,
}
```

**Gap:** no `ToVal`/`FromVal` analog exists in `src/` — RESEARCH (Pitfall 5) requires a prototype (custom impls vs `Val::Text`/`Val::Ext`) before locking wrapper APIs. Copy the `where`-refinement + parse-boundary shape above; do not invent a SQL encode/decode pattern from `sql.*` sig alone.

---

### `src/db_pagination.blood` (utility/type: `Page<T>` / `PageParams`)

**Analog:** none. No `Page` type exists in `src/` (RESEARCH verified by grep). Nearest pure-type defaults are `src/types.blood:188-194` (`SseEventMeta` field defaults) — not a pagination precedent.

**Use instead:** RESEARCH D-20 keyset pattern — `(sort_key, id)` cursor with immutable `id` tie-breaker, `limit+1` fetch for `has_more`, mandatory max limit, reject mixing cursor and offset. Planner should define `Page<T>`/`PageParams` fresh; do not copy any existing `limit`/`offset` shape (none exists).

---

### `src/db_outbox.blood` (service/layer, event-driven)

**Analog (partial):** `src/effects.blood:60-89` — `Queue.Inline` enqueue counting. It shows the `shareable service` + `Mutex` layer shape but has **no transaction/outbox semantics**; it cannot be copied for rollback-discard or enqueue-after-commit (D-18).

**Enqueue pattern to reuse** (`src/effects.blood:70-89`):
```blood
@derive(Copy)
priv struct QueueState {
    pending: u64,
}

priv fn new_queue_state() -> std.sync.Mutex<QueueState> {
    std.sync.Mutex.new(QueueState { pending: 0 })
}

pub layer Queue.Inline: Queue {
    let state: std.sync.Mutex<QueueState> = new_queue_state()

    fn push(task: Task) fails { QueueError } {
        match task {
            .SendWelcome { .. } => {
                state.with { mut s => s.pending += 1 }
            }
        }
    }
}
```

**New work:** outbox record + dedupe key + deliver-only-after-commit must be built on the `src/db.blood` bridge transaction (D-17/D-18), not on `Queue.Inline`. Rollback discards outbox rows; a request never waits for Queue/Mail.

---

### `src/cli/dbcmd.blood` (CLI command: `db migrate|rollback|status|validate|diff|squash`)

**Analog:** partial. There is **no `Db` command** — `Command` is the seven Phase-1 verbs. Copy the parser + plan/write + checksum conventions below; the `db` subcommand dispatch itself is new.

**Command enum (extend)** (`src/cli/args.blood:5-36`):
```blood
pub enum Command {
    New,
    Check,
    Gen,
    Map,
    Routes,
    Sync,
    Test,
    Help,
}

pub struct ParsedCommand {
    pub command: Command,
    pub json: bool,
    pub dry_run: bool,
    ...
    pub db: Option<str>,   // --db sqlite|postgres, New-only today (args.blood:326-344)
}
```

**Flag validation pattern** (`src/cli/args.blood:326-344`):
```blood
"--db" => {
    if cmd != .New {
        fail unknown_flag_error(tok, usage_hint(cmd))
    }
    let pair = take_value(args, idx, "--db", "pass --db sqlite or --db postgres", has_eq, eq_val)?
    ...
    if val != "sqlite" && val != "postgres" {
        fail CliError {
            kind: .Usage,
            code: CODE_USAGE_INVALID_VALUE.clone(),
            message: m,
            hint: "use --db sqlite or --db postgres",
        }
    }
    db = .Some(val)
},
```

**Plan-then-write + checksum** (`src/cli/codegen.blood:124-163`):
```blood
pub fn sha256_hex(content: str) -> str {
    std.enc.hex_32(std.crypto.sha256(std.bytes.of_str(content)))
}
...
pub fn write_generated_manifest(root: str, planned: Vec<PlannedFile>) needs { std.sys.Fs } fails { std.sys.IoError } {
    ...
        if is_regenerable(p.path) {
            files.push(ManifestFile { path: p.path.clone(), sha256: sha256_hex(p.content) })
        }
    ...
    let manifest = GeneratedManifest { schema_version: "1", files }
    let text = std.json.encode(manifest)
    text.push("\n")
    let dest = std.path.join(root, ".kardio/generated.json")
    write_atomic_text(dest, text)?
}
```

**Exit codes** (`src/cli/errors.blood:41-51`): `Findings => 1`, `Usage|Config|Env => 2`, `Internal => 3`. D-11 requires `check` exit 1 on drift; `dbcmd` failures must reuse `CliError { kind, code, message, hint }` (`src/cli/errors.blood:16-21`) and the `^kardio::[a-z0-9_]+::[a-z0-9_]+$` code rule, not a new error type. Migration numbering analog: `src/cli/gen.blood:151-249` (`gen_migration_number`, `gen_format_number`, max+1, `NNNN_create_<table>.sql`).

---

### `src/effects.blood` (extend `Db` service)

**Analog:** itself (`src/effects.blood:6-56`). Extend the `Db` service with `update`/`delete`/`query`/`transaction`/`lock_update` in the same `shareable service` + `Mutex<DbState>` shape. The seed's concrete `insert_user`/`get_user` are the D-02 template for generated per-model methods (D-06: insert/get/update/delete/query only).

---

### `src/types.blood` (extend: multi-error `ValidationError`, timeout `DbError`)

**Analog:** itself (`src/types.blood:4-14`). D-07 requires `ValidationError` to gain a stable `code` field and support multiple errors (planner decision: `Vec<ValidationError>` vs `ValidationErrors` struct). This is a breaking change to Phase 2's 422 mapping — see `src/cli/lower.blood:426-476` below. `DbError` gains timeout kinds (D-19/DB-06); keep the single `message: str` shape unless the planner adds a typed `kind` field.

---

### `src/validation.blood` (extend: multi-error parse boundaries)

**Analog:** itself (`src/validation.blood:4-13`):
```blood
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
```
Extend with multi-error collection (validate all fields, return all errors, run before any side effect — D-04/D-05) and constraint→`ValidationError` mapping. Keep the single `fail ValidationError { field, message }` shape for parse functions; the multi-error aggregation belongs in the generated-op boundary, not in `parse_email` itself.

---

### `src/cli/parse.blood` (extend `ModelField`/`ModelDecl`)

**Analog:** itself — this is the parser to extend, not replace. Current shape:

**Field/decl structs** (`src/cli/parse.blood:5-20`):
```blood
pub struct ModelField {
    pub name: str,
    pub type_name: str,
    pub nullable: bool,
    pub primary_key: bool,
}

pub struct ModelDecl {
    pub name: str,
    pub table: str,
    pub fields: Vec<ModelField>,
    pub file: str,
    pub line: u64,
}
```

**Parse loop** (`src/cli/parse.blood:414-528`): line-by-line scan of unloaded `app/models/*.blood`; `Option<...>` → `nullable`, `fname == "id"` → `primary_key`; malformed lines fail via `decl_parse_error(file, line_no, detail)`. Phase 3 must grow `ModelField`/`ModelDecl` with refinement, FK, index, enum, default, timestamps, composite PK (MOD-04) — extend the existing `cur_fields.push(...)` site and `decl_allowed_base` (`src/cli/parse.blood:236-238`: only `str`/`u64`/`i64`/`f64`/`bool` today), do not write a second parser.

**`--fields` spec** (`src/cli/parse.blood:254-331`): `parse_fields` prepends implicit `id: u64` when absent. `model_field_type` (`src/cli/parse.blood:241-250`) re-wraps `Option<T>`; `model_declaration_text` (`src/cli/parse.blood:334-349`) is the canonical re-emit — keep both in sync with any new field metadata.

---

### `src/cli/lower.blood` (extend `lower_models`)

**Analog:** itself (`src/cli/lower.blood:6-26`):
```blood
pub fn lower_models(models: Vec<ModelDecl>) -> str {
    let sorted = models.clone()
    sorted.sort_by { a, b => a.name.cmp(b.name) }
    let out = "namespace app\n\n"
    out.push(GENERATED_MARKER)
    out.push("\n// Generated by `kardio gen`. Do not edit; re-run `kardio gen` to refresh.\n")
    for m in sorted {
        out.push("\n@derive(Show, Eq, std.Json)\npub struct ")
        out.push(m.name)
        out.push(" {\n")
        for f in m.fields {
            out.push("    pub ")
            out.push(f.name)
            out.push(": ")
            out.push(model_field_type(f))
            out.push(",\n")
        }
        out.push("}\n")
    }
    out
}
```
Phase 3 extends this to emit `sql.Table`/`sql.Row` helpers, concrete `Db` methods, and metadata (D-01/D-02/D-03) — keep the sorted-by-name, string-builder (`out.push`) style and the `GENERATED_MARKER` header. The generated `app/generated/db.blood` is a separate output from this function (RESEARCH diagram); if split, follow the same sorted/header pattern.

**422 mapping (must change with multi-error)** (`src/cli/lower.blood:426-476`):
```blood
priv fn lower_catch_arm(fail_type: str, mapping: kardio.FailsMapping, location: str) -> str {
    ...
    let is_validation: bool = last == "ValidationError" && lower_fail_exact_canonical(fail_type, "ValidationError")
    ...
    if is_validation {
        out.push(" { field, message }")
    }
    ...
    if is_validation {
        out.push(", .Some(field)")
    }
}
```
This destructures the single `ValidationError { field, message }` shape. A multi-error shape requires updating this arm in the same change (RESEARCH Pitfall 4).

---

### `src/cli/gen.blood` (extend migration DDL, `gen_plan_model`, model tests)

**Analog:** itself. Current DDL generator (replace, do not extend in place — RESEARCH Pitfall 8):

**SQLite-only type map + single `CREATE TABLE`** (`src/cli/gen.blood:189-219`):
```blood
priv fn gen_sql_type(base: str) -> str {
    match base {
        "str" => "TEXT",
        "f64" => "REAL",
        "bool" => "INTEGER",
        _ => "INTEGER",
    }
}

priv fn gen_migration_content(table: str, fields: Vec<ModelField>) -> str {
    ...
    let out = "CREATE TABLE "
    ...
    out.push(");\n")
    out
}
```

**Numbering (keep)** (`src/cli/gen.blood:223-249`): reuse existing `NNNN_create_<table>.sql`, else max numeric prefix + 1, zero-padded to 4 digits (`gen_format_number`).

**`gen_plan_model` (extend)** (`src/cli/gen.blood:926-952`): model file + migration + test + `lower_models(all_models)` → `app/generated/models.blood`. Phase 3 adds the dialect-aware DDL and `down` generation here; keep the `GenPlanned`/`gen_entry` write flow (`src/cli/gen.blood:287-498`).

**Generated model test** (`src/cli/gen.blood:775-796`): `provide { TestEnv }` round-trip using `gen_struct_literal` + `gen_default_value` (`src/cli/gen.blood:527-555`). Phase 3 tests must switch from struct-literal defaults to real `Db.insert_*`/`get_*` calls via `provide { Db.Memory, ... }`.

---

### `src/cli/checks.blood` (extend: drift, sql/schema contracts)

**Analog:** partial. `checks.blood` has the `sql.Db`→`kardio.Db` patch (`src/cli/checks.blood:2010-2014`) but **no existing migration-drift or sql/schema contract check** was found. Copy the diagnostic conventions from the run entry and the contract kinds already present in the schema:

**Entry** (`src/cli/diagnostics.blood:1405-1410`):
```blood
pub fn run_check(root: str, config: ProjectConfig, path_arg: Option<str>, deploy: bool) -> CheckResult needs { ToolRunner, std.sys.Fs, std.sys.Env } fails { CliError, std.sys.IoError } {
```

**Contract kinds** (`schemas/check.schema.json:47`): `"needs" | "fails" | "route" | "sql" | "schema" | "tls" | "mode" | "view" | "seo" | "hub"` — `sql`/`schema` kinds already exist; drift diagnostics (`table`, `model`, `missing_columns`, `extra_columns`) fit inside `diagnostic.contract` (`schemas/check.schema.json:44-54`) without a `schema_version` bump unless the shape breaks. D-11: drift = `error` severity, exit 1 (not a warning).

---

### `src/cli/args.blood` (extend: `db` subcommand)

**Analog:** itself (`src/cli/args.blood:5-36`, `326-344`). Add a `Db` variant to `Command` and `db` subcommand fields (`migrate|rollback|status|validate|diff|squash`, `--to`, `--force`, `--json`) following the `--db` flag validation pattern above. All other commands keep the `unknown_flag_error` / `CliError { kind: .Usage, ... }` conventions.

---

### `src/cli/diagnostics.blood` (extend: refresh `db.blood` lowering)

**Analog:** itself (`src/cli/diagnostics.blood:1059-1090`):
```blood
priv fn dg_refresh_lowering(root: str, files: Vec<str>) -> Vec<Diagnostic> needs { std.sys.Fs } fails { CliError, std.sys.IoError } {
    ...
    for rel in files.clone() {
        if rel.starts_with("app/models/") && rel.ends_with(".blood") {
            ...
            let parsed = dg_try_models(rel, read.0)
            ...
            for m in parsed.0.clone() {
                models.push(m.clone())
            }
        }
    }
    if models_ok {
        specs.push(("app/generated/models.blood", lower_models(models)))
    }
}
```
Add `app/generated/db.blood` refresh alongside `models.blood`, reusing `dg_refresh_one` (manifest-protected, refuses hand-edits — `src/cli/diagnostics.blood:1018-1053`).

---

### `src/cli/analysis.blood` (extend: migration checksums/drift fields)

**Analog:** itself (`src/cli/analysis.blood:186-190,682-697`):
```blood
pub struct MigrationInfo {
    pub version: str,
    pub name: str,
    pub file: str,
}
...
for rel in an_list_blood_files(root, "app/models")? {
    ...
    for m in parse_model_declarations(rel, text)? {
        models.push(m.clone())
    }
}
models.sort_by { a, b => a.name.cmp(b.name) }
```
`MigrationInfo` gains checksum/pending state for `db status`/`validate`; `ProjectGraph` (`src/cli/analysis.blood:245-256`) already carries both `models` and `migrations` — extend in place.

---

### `src/cli/codegen.blood` (extend: manifest for `db.blood`/`down`)

**Analog:** itself (`src/cli/codegen.blood:124-163`). `sha256_hex` is the checksum primitive for migrations (D-10) — reuse it, do not add a second hash. `is_regenerable` (`src/cli/codegen.blood:143-145`) must gain `app/generated/db.blood` (and any `.down.sql` files) so `write_generated_manifest` tracks them.

---

### `src/cli/map.blood` (extend: model metadata)

**Analog:** itself (`src/cli/map.blood:44-60`):
```blood
pub struct MapModelField {
    pub name: str,
    pub type: str,
    @std.Json(omit_empty)
    pub refinement: Option<str>,
    pub nullable: bool,
    pub primary_key: bool,
}
```
The `refinement` field already exists; extend `MapModelField`/`MapModel` with FK/index/enum metadata following the `omit_empty` convention.

---

### `src/cli/sync.blood` (extend: migrations block)

**Analog:** itself (`src/cli/sync.blood:207-223`):
```blood
pub fn sync_migrations_block(graph: ProjectGraph) -> str {
    if graph.migrations.is_empty() {
        return "(no migrations declared)"
    }
    ...
    let line = mig.version.clone()
    line.push("_")
    line.push(mig.name)
    ...
    std.text.join(lines, "\n")
}
```

---

### `src/cli/templates.blood` + `templates/kardio.toml` + `templates/SKILLS.md` (mirror pair)

**Analog:** the pair themselves. `src/cli/templates.blood:10` and `:176` state the embedded mirrors must stay byte-identical to `templates/` (drift-tested). Any `[db]` timeout/dialect key (D-19) or SKILLS.md model/migration status update must be made in **both** files in the same change, or the drift test fails.

**Model templates** (`src/cli/templates.blood:527-542`):
```blood
pub const USER_MODEL: str = r##"@derive(std.Json, kardio.Table(name: "users"))
struct User {
    pub id: u64,
    pub email: str,
    pub name: str,
}
"##
```

**Test prelude** (`src/cli/templates.blood:788-804`): `TestEnv` bundle with `kardio.Db.Memory` — Phase 3 generated tests must use this bundle (extend, don't duplicate).

---

### `package.blood` (decide `sql`/`pg`/`bsqlite` deps)

**Analog:** itself (`package.blood:5-9`) — currently only `toml`, `diff`, `http`. RESEARCH flags this as a planner decision: keep `sql`/`pg`/`bsqlite` behind `kardio` or add them as first-party deps of generated apps. No existing `sql` dep pattern to copy; do not add a third-party package.

---

### Generated outputs: `app/generated/db.blood`, `app/generated/models.blood`, `migrations/NNNN_*.sql`

**Analog:** `src/cli/lower.blood:6-26` (sorted, `GENERATED_MARKER` header, no `@kardio.*`/`kardio.Table` in output) and the fixture `tests/fixtures/app_workspace/app/app/generated/models.blood:1-17` + `tests/fixtures/app_workspace/app/migrations/0001_init.sql` (`CREATE TABLE health_reports (id INTEGER PRIMARY KEY, status TEXT NOT NULL);`).

**Rules:** `app/generated/db.blood` holds concrete `Db` methods only; `app/generated/models.blood` holds plain structs + `sql.Table`/`sql.Row` helpers; migrations are generated SQL (no typed DSL, D-10). Hand edits are refused by `dg_refresh_one` (`src/cli/diagnostics.blood:1018-1053`).

---

### Tests: `tests/conformance/*`, `src/cli/dbcmd_tests.blood`, extended `*_tests.blood`

**Analog:** `src/effects_tests.blood:3-14` (hermetic `provide { Db.Memory }` pattern, no Docker/ports/wall-clock):
```blood
test "db memory inserts and finds users" {
    provide { Db.Memory } {
        let user = Db.insert_user(NewUser { email: "ada@example.com", name: .Some("Ada") })?
        assert user.id == 1
        assert user.email == "ada@example.com"
        assert Db.user_count() == 1
        let fetched = Db.get_user(user.id)?
        assert fetched == user
        let missing = try Db.get_user(99)
        assert missing.is_err()
    }
}
```
Conformance suite (`tests/conformance/`) runs the same documented-subset ops against `Db.Memory`, SQLite, and PostgreSQL (opt-in lane); divergence inside the subset is a gate failure (D-16). CLI tests follow `src/cli/gen_tests.blood:302-351` (parser round-trip + `lower_models` assertions) and `src/cli/lower_tests.blood:54-73` (`provide { std.sys.Host }` + `TempDir` fixture). `src/cli/dbcmd_tests.blood` follows `gen_tests.blood` patterns; `src/cli/check_tests.blood` already has a `sql.Db` needs test at line 1015 to extend for drift.

## Shared Patterns

### Shareable service / `Mutex` layer
**Source:** `src/effects.blood:6-56`, `src/http/memory.blood:466,497`
**Apply to:** `src/db.blood`, `src/db_memory.blood`, `src/db_sqlite.blood`, `src/db_postgres.blood`, `src/db_outbox.blood`
```blood
pub shareable service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    ...
}

pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()
    fn insert_user(...) { state.with { mut s => ... } }
}
```
Layers may only `needs` shareable services; never expose `sql.Db`/`std.sys.Env`/`std.sys.Process` to handlers (`src/cli/checks.blood:2010-2014`).

### Validate before side effects (parse boundary)
**Source:** `src/validation.blood:4-13`, `src/effects.blood:32-42`, `src/types.blood:108-110`
**Apply to:** all generated ops (`insert`/`update`/`query`) and `src/validation.blood` extensions
```blood
let email = parse_email(body.email.clone())?   // fails before allocating id / touching state
```
Direct construction of refined types traps; parse functions return `ValidationError`. Phase 3 collects **multiple** field errors before any side effect (D-04/D-07).

### Explicit `needs` / `fails`
**Source:** every service/layer in `src/` (e.g. `src/effects.blood:6-10`, `src/cli/gen.blood:223`, `src/cli/diagnostics.blood:1059`)
**Apply to:** all new files. No global state; layers declare effects explicitly.

### Deterministic `provide { ... }` tests
**Source:** `src/effects_tests.blood:3-14`, `src/cli/templates.blood:788-804` (`TestEnv` bundle)
**Apply to:** all Phase 3 tests. Default prelude is hermetic: no Docker, ports, network, wall-clock. Live SQL/chaos are opt-in lanes (AGENTS.md §56-67).

### Codegen string-building + sorted output
**Source:** `src/cli/lower.blood:6-26`, `src/cli/parse.blood:334-349`, `src/cli/gen.blood:198-219`
**Apply to:** `src/cli/parse.blood`, `src/cli/lower.blood`, `src/cli/gen.blood` extensions
Build output with `let out = "..."` + `out.push(...)`; sort declarations by name before emitting; re-emit canonical text through `model_declaration_text`/`lower_models`, never hand-edit generated files.

### CLI error envelope + exit codes
**Source:** `src/cli/errors.blood:16-51`
**Apply to:** `src/cli/dbcmd.blood`, all check/parse extensions
```blood
pub struct CliError {
    pub kind: ErrorKind,   // Usage|Config|Env|Internal|Findings
    pub code: str,         // ^kardio::[a-z0-9_]+::[a-z0-9_]+$
    pub message: str,
    pub hint: str,
}
```
`Findings => 1`, `Usage|Config|Env => 2`, `Internal => 3`.

### Checksums
**Source:** `src/cli/codegen.blood:124-127`
**Apply to:** migration generation (`src/cli/gen.blood`), `dbcmd` validate/diff
```blood
pub fn sha256_hex(content: str) -> str {
    std.enc.hex_32(std.crypto.sha256(std.bytes.of_str(content)))
}
```

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `src/db_pagination.blood` | utility/type | transform | No `Page`/`PageParams` type exists anywhere in `src/` (RESEARCH verified by grep). Use RESEARCH D-20 keyset/cursor pattern; do not copy any existing pagination shape. |
| `src/db_outbox.blood` | service/layer | event-driven | No transactional outbox exists. `Queue.Inline` (`src/effects.blood:60-89`) is only a partial enqueue-shape analog; rollback-discard/enqueue-after-commit is new (D-18). |
| `src/cli/dbcmd.blood` | CLI command | request-response | No `db` command exists — `Command` has only New/Check/Gen/Map/Routes/Sync/Test/Help. `args.blood`/`gen.blood` provide partial parser/plan analogs, not a `db` dispatch. |

## Metadata

**Analog search scope:** `src/cli/`, `src/http/`, `src/*.blood`, `templates/`, `schemas/`, `tests/fixtures/app_workspace/` (grep for `ModelDecl|ModelField|parse_model|lower_models|gen_migration|gen_sql_type|kardio.Table|sql.`, `Command`, `Db`, `provide`, `shareable`, `layer`).
**Files scanned:** ~120 Blood files in `src/` + templates/schemas/fixtures.
**Pattern extraction date:** 2026-12-27
**Note:** `src/cli/templates.blood` and `src/cli/codegen.blood` have uncommitted working-tree changes at mapping time; they are still git-tracked (`git ls-files`) and cited as-is. The Phase 3 bridge prototype (savepoint nesting, `sql.migrate` return, `Dialect.caps`, `FOR UPDATE`, wrapper `ToVal`/`FromVal`) has no analog to copy — probe first, then lock (RESEARCH §Architecture Patterns 2/4/5/7, Open Questions 5-7).
