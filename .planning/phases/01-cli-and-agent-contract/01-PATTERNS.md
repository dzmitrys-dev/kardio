# Phase 1: CLI and Agent Contract - Pattern Map

**Mapped:** 2026-12-26
**Files analyzed:** 39 (4 modified, 35 new; `src/cli/parse/` counted as one module group)
**Analogs found:** 35 / 39 (4 exact/self, 18 role-match, 13 partial, 4 none)

> **Tracked-source gate:** every analog path named below is git-tracked (`git ls-files` verified). No gitignored mirrors or untracked `research_notes/` are used as analogs. Blood 0.0.23 stdlib signatures were verified via `blood show`/`std.sig`/`pkg.sig` and are cited as reference, not as repo analogs.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `package.blood` (modify) | config/manifest | static | `package.blood` (self, lines 1-4) | exact (self) |
| `templates/SKILLS.md` (modify) | template | static | `templates/SKILLS.md` (self, lines 60-64) | exact (self) |
| `docs/IMPLEMENTATION-NOTES.md` (modify) | doc | static | self | exact (self) |
| `docs/CLI.md` (modify, optional) | doc | static | self | exact (self) |
| `package.lock` (new) | config/lock | static | none | none |
| `blood-lint.json` (new) | config | static | none | none |
| `bin/kardio.blood` (new) | entrypoint/controller | request-response | `src/actions.blood` (lines 1-15) | partial |
| `src/cli/args.blood` (new) | utility/parser | transform | `src/validation.blood` (lines 1-13) | partial |
| `src/cli/errors.blood` (new) | utility/model | transform/error | `src/types.blood` (lines 3-20) | role-match |
| `src/cli/output.blood` (new) | utility/presenter | transform/streaming | `src/types.blood` (lines 3-26) | partial |
| `src/cli/project.blood` (new) | service | file-I/O | `src/effects.blood` (lines 3-54) | partial |
| `src/cli/parse/` (new) | parser | transform | `src/validation.blood` (lines 1-13) | partial |
| `src/cli/templates.blood` (new) | config/data | static | `templates/kardio.toml`, `templates/SKILLS.md` | partial |
| `src/cli/codegen.blood` (new) | service | file-I/O/transform | `src/effects.blood` (lines 3-54) | partial |
| `src/cli/diagnostics.blood` (new) | service/parser | transform | `src/types.blood` (lines 3-20) | partial |
| `src/cli/tls.blood` (new) | service/checker | transform/file-I/O | `src/effects.blood` (lines 3-54) | partial |
| `src/cli/map.blood` (new) | service/analyzer | transform | `src/types.blood` (lines 39-58) | partial |
| `src/cli/sync.blood` (new) | service | file-I/O/transform | `templates/SKILLS.md` (lines 60-64) | partial |
| `src/cli/testcmd.blood` (new) | service | file-I/O/process/transform | `src/effects.blood` (lines 3-54) | partial |
| `src/cli/tools.blood` (new) | service/layer | process/request-response | `src/effects.blood` (lines 3-54, 56-86) | role-match |
| `src/cli/test_support.blood` (new) | test utility | file-I/O/process | `src/actions_tests.blood` (lines 1-27) | partial |
| `src/cli/contract_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/errors_tests.blood` (new) | test | test | `src/validation_tests.blood` | role-match |
| `src/cli/new_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/sync_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/gen_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/check_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/map_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/routes_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/testcmd_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/mode_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/diagnostics_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/tls_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/args_tests.blood` (new) | test | test | `src/validation_tests.blood` | role-match |
| `src/cli/output_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `src/cli/parser_tests.blood` (new) | test | test | `src/validation_tests.blood` | role-match |
| `src/cli/templates_tests.blood` (new) | test | test | `src/actions_tests.blood` | role-match |
| `tests/fixtures/verify_app/` (new) | test fixture | test | none | none |
| `tests/fixtures/dirty_app/` (new) | test fixture | test | none | none |

## Pattern Assignments

### `package.blood` (config/manifest, static)

**Analog:** `package.blood` (self, lines 1-4) + `01-RESEARCH.md` §1.

**Current manifest** (lines 1-4):
```blood
Package {
    name: "kardio"
    version: "0.1.0"
}
```

**Target shape** (RESEARCH §1 lines 527-535):
```blood
Package {
    name: "kardio"
    version: "0.1.0"
    entry: "kardio.cli.main"
    deps: [Dep { name: "toml", source: .Blood }]
}
```

**Notes:**
- Add `diff` dependency via `blood pkg add diff --allow-ffi --allow-callback ...` with the 10 callbacks listed in RESEARCH Standard Stack lines 149-159, then `blood pkg lock` and commit `package.lock`. Do not hand-write the FFI allowlist; use the command output (Pitfall 11).
- `entry: "kardio.cli.main"` points at `bin/kardio.blood` (`namespace kardio.cli`, `pub fn main() -> u8`).
- Keep `caps` absent (default all host capabilities allowed) unless the planner chooses to restrict; if restricting, include `.Fs .Process .Env .Stdio .Clock` (`blood guide packages`).
- Adding `entry` makes existing public seed functions (`kardio.create_user`, `kardio.parse_email`) produce `unwired_export` lint warnings; add `blood-lint.json` (Pitfall 2).

---

### `package.lock` + `blood-lint.json` (config, static)

**Analog:** none (no lock or lint config exists in the repo). Use RESEARCH §1 lines 537-540, Standard Stack lines 145-175, Pitfall 2.

**`blood-lint.json`** (RESEARCH §1 lines 537-540):
```json
{"allow": ["unwired_export"]}
```

**Notes:**
- `package.lock` is generated by `blood pkg lock`; pins `toml` and `diff` to `v0.0.23` commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` (RESEARCH Standard Stack lines 122-123, 175). Commit it.
- Keep `needs` rows exact to avoid `unused_needs` advice; derive `Copy` on pure enums/structs to avoid `unmarked_copy` advice (Pitfall 2/17).
- Generated apps stay library packages (no `entry` until an app `main` exists), so they do not need `blood-lint.json` unless lint warnings appear (Pitfall 17; A2).

---

### `bin/kardio.blood` (entrypoint/controller, request-response)

**Analog:** `src/actions.blood` lines 1-15 (function signature with `needs`/`fails`), `src/effects.blood` lines 3-54 (service wiring), RESEARCH §1 lines 516-525.

**Function signature pattern** (`src/actions.blood` lines 7-10):
```blood
pub fn create_user(body: NewUser) -> Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { ValidationError, DbError, QueueError }
{
```

**Entrypoint shape** (RESEARCH §1 lines 516-525):
```blood
namespace kardio.cli

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } fails { std.sys.IoError } {
    let args = std.os.args()          // program name excluded; args[0] is first argument
    let out = "args=${args.len()}\n"
    std.sys.Stdio.write_out(out)?
    0
}
```

**Notes:**
- `pub fn main() -> u8` returns the exit status; do not call `std.os.exit` (SKILL.md line 31).
- `std.os.args()` excludes the program name; `args[0]` is the first argument (SKILL.md line 32). It needs `std.sys.Env` (SKILL.md line 89).
- Dispatch to `args.blood` parser, then the command module; catch errors and map to exit codes 0/1/2/3 via `errors.blood`; under `--json` emit the error envelope on stdout, human errors on stderr (docs/CLI.md lines 9-19, 191-208; UI-SPEC lines 70-73).
- Add `std.sys.Process` to `needs` only if `main` directly calls it; prefer providing `ToolRunner.Live`/`ToolRunner.Fake` and keep `needs` exact (Pitfall 2).
- No banners/ANSI under `--json` (Pitfall 19).
- Build/entry smoke test (Wave 0 line 72): `blood build --release -o kardio`, run `--help` and a `--json` error path; keep this as a separate acceptance task so unit runs stay <30s.

---

### `src/cli/args.blood` (utility/parser, transform)

**Analog:** `src/validation.blood` lines 1-13 (parse boundary returning typed error), `src/types.blood` lines 39-58 (value structs/enums).

**Parse boundary pattern** (`src/validation.blood` lines 3-12):
```blood
/// Validate raw input into the refined `Email` type.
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

**Value struct pattern** (`src/types.blood` lines 39-44):
```blood
/// Wire payload for creating a user.
@derive(Show, Eq)
pub struct NewUser {
    pub email: str,
    pub name: Option<str>,
}
```

**Notes:**
- Expose a pure `parse_args(args: Vec<str>) -> ParsedCommand fails { UsageError }` so tests pass args directly; `bin/kardio.blood` calls `std.os.args()` and passes it (testability; `std.os.args()` needs `std.sys.Env`).
- Define `Command` enum/struct with `@derive(Show, Eq)` (or `Copy` for pure enums) like `Task` (`src/types.blood` lines 55-58).
- Validate `--mode fullstack|api`, `--db sqlite|postgres`, `--fields "title:str,total:u64"`, `<Name>`/`<app>` identifiers before any write; reject path traversal/absolute segments (Security Domain V4/V5).
- Unknown flag/missing arg → `kardio::usage::*` error envelope exit 2 (docs/CLI.md lines 13-17, 191-208; UI-SPEC line 72).
- Help layout per UI-SPEC lines 252-283; `--json` description copy fixed at UI-SPEC line 97. Do not use `@derive(cli.Command)` as the primary parser (RESEARCH Standard Stack Supporting line 132; Alternatives line 139).
- Use `std.os.args()[0]` first-arg semantics (SKILL.md line 32); bounds-safe access (`get_view`/`get_cloned`, SKILL.md line 28).

---

### `src/cli/errors.blood` (utility/model, transform/error)

**Analog:** `src/types.blood` lines 3-20 (error value structs), `src/validation.blood` lines 8-11 (`fail Error { ... }`).

**Error struct pattern** (`src/types.blood` lines 3-8):
```blood
/// Request input failed validation.
@derive(Show, Eq)
pub struct ValidationError {
    pub field: str,
    pub message: str,
}
```

**Fail pattern** (`src/validation.blood` lines 8-11):
```blood
        fail ValidationError {
            field: "email",
            message: "must contain @ and be at least 5 bytes",
        }
```

**Notes:**
- Define named error structs deriving `Show, Eq` (e.g., `UsageError`, `ConfigError`, `EnvError`, `InternalError`) — `fails` requires named error types, not `str` (`blood guide effects`; Pitfall 20).
- Stable code strings `kardio::<area>::<slug>` matching regex `^kardio::[a-z0-9_]+::[a-z0-9_]+$` (`schemas/check.schema.json:36`). Known codes from UI-SPEC lines 235-244: `kardio::env::blood_missing`, `kardio::new::target_not_empty`, `kardio::gen::user_edited`, `kardio::needs::undeclared`, `kardio::fails::unhandled`, `kardio::tls::direct_in_prod`, `kardio::mode::fullstack_artifact`, `kardio::test::no_matches`, `kardio::blood::error`; plus `kardio::usage::missing_fields` (docs/CLI.md:201).
- Error envelope structs (docs/CLI.md lines 195-205):
```blood
@derive(std.Json)
pub struct ErrorBody {
    pub code: str,
    pub message: str,
    pub hint: str,
}

@derive(std.Json)
pub struct ErrorEnvelope {
    pub schema_version: str,
    pub command: str,
    pub ok: bool,
    pub error: ErrorBody,
}
```
- Exit codes: 0 success, 1 findings, 2 usage/config/env, 3 internal (docs/CLI.md lines 13-17; UI-SPEC lines 72-73). Map `kardio::env::blood_missing` → exit 2 (D-02); `kardio::gen::user_edited` real run → exit 1 (UI-SPEC line 246); `kardio::test::no_matches` → exit 2 (UI-SPEC line 243).
- `ok: false` literal; `schema_version: "1"` literal.

---

### `src/cli/output.blood` (utility/presenter, transform/streaming)

**Analog:** `src/types.blood` lines 3-26 (derives) — weak; no presenter exists. Use RESEARCH §3 lines 569-600 + UI-SPEC lines 78-115 + Pitfalls 6/19.

**Derive pattern** (`src/types.blood` lines 22-26):
```blood
/// Successful creation result, equivalent to HTTP 201 with a body.
@derive(Copy, Show, Eq)
pub struct Created<T> {
    pub value: T,
}
```

**JSON contract pattern** (RESEARCH §3 lines 569-598):
```blood
@derive(std.Json)
@std.Json(rename_all: "snake_case")
pub enum Severity { Error, Warning, Note }

@derive(std.Json)
pub struct Diagnostic {
    pub code: str,
    pub severity: Severity,
    pub message: str,
    pub file: str,
    pub line: u64,
    pub column: u64,
    @std.Json(omit_empty)
    pub symbol: Option<str>,
    @std.Json(omit_empty)
    pub contract: Option<Contract>,
    @std.Json(omit_empty)
    pub hint: Option<str>,
}
```

**Notes:**
- `@derive(std.Json)` on all result/envelope structs; `@std.Json(omit_empty)` on optional fields so `Option.None` is omitted, not `null` (Pitfall 6; verified `{"name":"n","list":[]}` vs `optional_none: null`). Use `Option` without `omit_empty` only where schema allows `null` (map route `input_type`/`output_type`, job `schedule`; RESEARCH §3 line 424).
- `@std.Json(rename_all: "snake_case")` on enums so `Severity.Warning` → `"warning"` (Pitfall 6; verified `{"severity":"warning"}`).
- `@std.Json(deny_unknown_fields)` on strict test decode structs mirroring schemas (verified via `blood show --docs std.json.Attrs`; Wave 0). Note: RESEARCH Wave 0 wrote `@derive(std.Json, deny_unknown_fields)` loosely; correct syntax is `@std.Json(deny_unknown_fields)` on the struct header.
- JSON emit: `std.json.encode(value)` (SKILL.md line 90) → `std.sys.Stdio.write_out` with newline; under `--json` exactly one JSON object on stdout, no banner/ANSI, human logs to stderr (docs/CLI.md lines 9-12; CLI-01; Pitfall 19).
- Human output: width W from TTY columns/`COLUMNS`/80 clamped 32..100; 4-space child indent, 8-space nested/continuation (4 below 40); word-wrap messages/hints/help/contract/summary; never truncate/ellipsize; paths and unified-diff lines emitted in full (UI-SPEC lines 82-89).
- TTY styling: per stream only when TTY, `NO_COLOR` unset, `TERM != dumb`, `--json` absent; allowed SGR only 0,1,31,32,33,36; bold/color mapping per UI-SPEC lines 111-115. Non-TTY/piped/`NO_COLOR`/`--json` → zero ANSI.
- Width: read `COLUMNS` via `std.sys.Env.var` (clamp 32..100, fallback 80); `std.sys.Stdio.is_tty(1)` works; do NOT call `std.os.from_raw(1)` + `Tty.winsize` (linear fd trap, Pitfall 9).
- Deterministic sorting helpers: files by path; diagnostics by `(file, line, column, code)` (docs/CLI.md line 18; CLI-01).
- Use `std.sys.Stdio.write_out`/`eprintln`, not `std.os.print` (needs FFI; SKILL.md line 30).
- `duration_ms` via `std.perf.now_ns()` (RESEARCH Don't Hand-Roll line 381); no timestamps in deterministic JSON.

---

### `src/cli/project.blood` (service, file-I/O)

**Analog:** `src/effects.blood` lines 3-54 (service/layer pattern), `src/validation.blood` lines 1-13 (parse boundary).

**Service pattern** (`src/effects.blood` lines 3-8):
```blood
/// Persistence boundary. Swap with `Db.Memory` in tests or a SQL layer in production.
pub service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    fn get_user(id: u64) -> User fails { DbError }
    fn user_count() -> u64
}
```

**Notes:**
- Read `kardio.toml` via `std.sys.Fs.read_text` (SKILL.md line 83) and parse with `toml.parse` (RESEARCH §4 lines 604-608); use `toml.Value.get_table`/`get_str`/`get_bool` (pkg.sig lines 13499-13506), not `toml.set_string` (Pitfall 15).
- Read `package.blood` (name/version/unloaded) as text; no TOML.
- Resolve root: `kardio check PATH` resolves PATH as project root when directory; file targets resolve upward to nearest `kardio.toml`/`package.blood` (RESEARCH A9).
- Mode/profile/db from `[app]`/`[db]`/`[profiles.*]` (`templates/kardio.toml` lines 3-50).
- Walk tree with `std.sys.Fs.list` (`Vec<DirEntry>` with `name`, `kind`, `hidden`; std.sig line 5264); skip hidden dirs (`.git`, `.blood`, `.kardio` except explicit state/manifest reads) and symlinks (`FileKind.Symlink`) (Security Domain; Pitfall 3).
- Validate paths with `std.path.join`/`normalize`/`relative`; reject normalized paths escaping project root (Security Domain V4/V5; RESEARCH Don't Hand-Roll line 380).
- Error handling: `fails { std.sys.IoError, std.Malformed, toml.Error, ... }`; missing config → usage/config error exit 2 (docs/CLI.md line 16).
- Tests: `provide { std.sys.MemFs }` or `TempDir` (SKILL.md line 95; RESEARCH §6).

---

### `src/cli/parse/` (parser, transform)

**Analog:** `src/validation.blood` lines 1-13 (parse boundary) — weak; no parser exists. Use RESEARCH Pattern 1/4, Open Question 10, Code Example 7.

**Parse boundary shape** (`src/validation.blood` lines 4-12):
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

**Notes:**
- Parse target declarations in `app/routes.blood`, `app/models/*.blood`, `app/jobs/*.blood` (unloaded files) and plain `.blood` files in `app/actions/`, `app/generated/`, `tests/`, `migrations/` (RESEARCH Pattern 1; D-14).
- Grammar: `@kardio.get/post/...`, `@kardio.channel`, `@kardio.job(queue:, retries:)`, `@derive(std.Json, kardio.Table(name:))`; multiline signatures, attributes with args, comments; unknown attrs as diagnostics (Open Question 10; `docs/SPEC.md` lines 254-286).
- Parse `needs { ... }` / `fails { ... }` rows from function signatures (`src/actions.blood` lines 7-9) for contract diff/patch (Pitfall 10).
- No regex package needed; use `starts_with`/`find`/slice (RESEARCH Code Example 7 lines 666-678). Bounds-safe parsing; avoid unchecked `v[i]` on untrusted content (Security Domain V5/DoS).
- Return typed structs (models/routes/jobs/channels) with `@derive(Show, Eq)` like `src/types.blood` lines 39-58.
- Blood 0.0.23 rejects `@kardio.*` in loaded files; parser reads them only from `unloaded` files (Pitfall 1; D-07).
- `blood map --json --outline` is supplementary compiler data (D-14; RESEARCH Architecture).

---

### `src/cli/templates.blood` (config/data, static)

**Analog:** `templates/kardio.toml` lines 1-50 and `templates/SKILLS.md` lines 1-64 (content source of truth).

**Config template excerpt** (`templates/kardio.toml` lines 3-11):
```toml
[app]
name = "{{app_name}}"
mode = "fullstack" # fullstack (default) | api
profile = "dev" # dev | test | prod

[server]
# Default: local HTTP for a reverse proxy (Caddy, nginx, HAProxy or Cloudflare).
bind = "127.0.0.1:4000"
tls = "proxy" # "proxy" (default) | "direct-dev" (local only; warned in prod)
```

**GENERATED marker excerpt** (`templates/SKILLS.md` lines 60-64):
```markdown
## Generated project map

<!-- BEGIN GENERATED: project-map -->
(updated by `kardio sync`: routes, models, jobs, migrations)
<!-- END GENERATED: project-map -->
```

**Notes:**
- Blood 0.0.23 has no compile-time file embedding; mirror `templates/kardio.toml` and `templates/SKILLS.md` as Blood string constants in `src/cli/templates.blood`; add `src/cli/templates_tests.blood` drift test comparing constants to `templates/*` (Pitfall 13; Wave 0).
- Use raw strings `r"..."`/`"""` for multi-line templates (SKILL.md line 44).
- Placeholders: `{{app_name}}`, `{{mode}}`, `{{db_style}}`, `{{profile}}`, `{{db_driver}}` (`templates/SKILLS.md` lines 1, 35-37, 56-58; `templates/kardio.toml` lines 4-6).
- Generated app templates (see "Generated App Output Templates" below): `package.blood`, `kardio.toml`, `SKILLS.md`, `.gitignore`, `app/routes.blood`, `app/actions/health.blood`, `app/models/*.blood`, `app/jobs/*.blood`, `app/generated/{models,routes,jobs}.blood`, `app/views/index.blood` (fullstack), `app/assets/kardio.css` (fullstack), `migrations/0001_init.sql`, `tests/prelude.blood`, `tests/smoke_tests.blood`, `.kardio/generated.json`, `.kardio/test-state.json`.
- Health skeleton is stdlib-only (D-05): `tests/prelude.blood` bundle `{ std.sys.Clock.Fixed, std.sys.MemFs }` with a comment listing future kardio layers (RESEARCH §6 lines 643-648; Open Question 2).
- Fullstack scaffold copy/CSS/metadata per UI-SPEC lines 215-229; `app/assets/kardio.css` ≤ 8 KB, zero JS/webfonts/external URLs (UI-SPEC line 145).
- `package.blood` template: `unloaded: ["app/routes.blood", "app/models", "app/jobs"]`, no `entry` until app main exists (RESEARCH Pattern 1 lines 296-302; A2).
- `.gitignore` template: `.blood/`, `var/`, `*.db`, `.kardio/test-state.json`, build artifacts (D-04; D-16; RESEARCH Architecture line 263).
- Document template locations in `docs/IMPLEMENTATION-NOTES.md` (and optionally `CONTRIBUTING.md`) (Pitfall 13).

---

### `src/cli/codegen.blood` (service, file-I/O/transform)

**Analog:** `src/effects.blood` lines 3-54 (service/layer pattern), `src/actions.blood` lines 7-14 (needs/fails + body).

**Function body pattern** (`src/actions.blood` lines 7-14):
```blood
pub fn create_user(body: NewUser) -> Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { ValidationError, DbError, QueueError }
{
    let now = std.sys.Clock.now()
    let user = kardio.Db.insert_user(body)?
    kardio.Queue.push(Task.SendWelcome { user_id: user.id, queued_at: now })?
    Created { value: user }
}
```

**Notes:**
- Pure planning functions build `Vec<FilePlan>` sorted by path; `FilePlan { path, action, language, diff }` matches `schemas/gen.schema.json` lines 15-31; `action` enum `create|update|skip` with `@std.Json(rename_all: "snake_case")` (RESEARCH §3).
- Manifest `.kardio/generated.json`: path → SHA-256; only regenerable files (`gen action|model|job|channel|resource`, generated migrations/tests/smoke from `new`); exclude `kardio.toml`, `package.blood`, `SKILLS.md` (D-09). Hash via `std.crypto.sha256` + `std.enc.hex_32` (RESEARCH §5 lines 624-627).
- Before write: compare hash; match → update; user-edited → skip/refuse without `--force`; `--dry-run` writes nothing (D-09; UI-SPEC line 246). Dry-run reports user-edited as `action: "skip"` exit 0; real run without `--force` refuses with `kardio::gen::user_edited` exit 1 (UI-SPEC line 246).
- Atomic writes via `std.sys.Fs.write_atomic` with `make_dir_all` parent (RESEARCH §6 lines 634-640; Don't Hand-Roll line 377).
- Unified diffs via `diff.format_unified(old, new, "a/<rel>", "b/<rel>", 3)` (returns `std.bytes.Bytes`; convert with `.to_str()` or `std.text.from_utf8_slice`); verify with `diff.apply_unified` (RESEARCH §4 lines 610-617; Pattern 3). `diff.PatchError` in `fails` for `apply_unified` (pkg.sig line 3384).
- Migration naming `0001_<slug>.sql`, next = max+1 (D-08).
- Lowering: parse target declarations and emit plain Blood into `app/generated/` (non-hidden; Pitfall 3); `gen` writes lowered files; `check` refreshes or reports stale/user-edited (Open Question 1).
- Shared-file updates: marker-delimited generated regions or dedicated generated fragments; never whole-file overwrite `app/routes.blood` (Pitfall 14; Open Question 6).
- `new`: git init only outside existing repo; `--dry-run` no git init (D-06); refuse non-empty target (`kardio::new::target_not_empty`, exit 2; UI-SPEC line 236).
- `next_commands` runnable Kardio commands with `--json` (UI-SPEC line 246).
- `gen resource` fullstack adds view/page metadata; API stays JSON-only (CLI-05; MODE-03).
- `gen` kinds: action/model/job/channel/resource (docs/CLI.md lines 123-139); `--fields` required for model/resource (docs/CLI.md line 201).

---

### `src/cli/diagnostics.blood` (service/parser, transform)

**Analog:** `src/types.blood` lines 3-20 (error structs), `src/validation.blood` lines 1-13 (parse boundary), RESEARCH Pattern 4/Code Example 7.

**Error struct pattern** (`src/types.blood` lines 3-8):
```blood
/// Request input failed validation.
@derive(Show, Eq)
pub struct ValidationError {
    pub field: str,
    pub message: str,
}
```

**Notes:**
- Parse `blood check --json` `diagnostics: Vec<str>` strings: first line `[check] rejected <blood_code>: <message> ... (<symbol>) at file:line:col (expr N)`; location from first `--> file:line:col` line (RESEARCH Pattern 4 lines 327-335; Code Example 7 lines 666-678). Preserve unknown text; default location `1:1` if no `-->` (Pitfall 4).
- Normalize known codes (RESEARCH Pattern 4 table lines 339-348; D-12):
  - `service_wiring` → `kardio::needs::undeclared` (error, contract kind `needs`, found/missing/expected, hint, patch)
  - `unhandled_failure`/`undeclared_failure` → `kardio::fails::unhandled` (error, contract kind `fails`)
  - other → `kardio::blood::error` (error, no contract/patch, preserve file/line/column/message verbatim)
- Diagnostic struct matching `schemas/check.schema.json` lines 29-67: required `code`, `severity`, `message`, `file`, `line`, `column`; optional `symbol`, `contract`, `hint`, `patch` with `@std.Json(omit_empty)`; `Severity` enum `@std.Json(rename_all: "snake_case")` (RESEARCH §3 lines 569-598).
- Contract struct: `kind` enum `needs|fails|route|sql|schema|tls|mode|view|seo|hub`; `expected`, `found`, `missing`, `unexpected` arrays (`schemas/check.schema.json` lines 44-54).
- Patch: `format: "unified_diff"`, `diff` string; build edit in memory at byte offsets, generate with `diff.format_unified`, verify `diff.apply_unified` (Pitfall 10; RESEARCH §4).
- Own checks: layout (`app/actions/`, `app/routes.blood`), route table basics, mode fullstack artifact (`kardio::mode::fullstack_artifact`), TLS (delegate `tls.blood`), needs/fails contracts (D-11).
- Sort diagnostics by `(file, line, column, code)` (docs/CLI.md line 18; CLI-01).
- `ok` = no `severity: "error"`; warnings-only → `ok: true` exit 0 (D-13).
- Summary counts `files`, `errors`, `warnings`, `checked_contracts` (`schemas/check.schema.json` lines 12-21).
- `blood check` exit 1 with diagnostic JSON; host refusals exit 2 JSON; missing binary `IoError` NotFound → `kardio::env::blood_missing` exit 2 (Pitfall 8).
- `blood check --json` diagnostics are strings, not structured JSON (Pitfall 4).

---

### `src/cli/tls.blood` (service/checker, transform/file-I/O)

**Analog:** `src/effects.blood` lines 3-54 (service), `templates/kardio.toml` lines 3-11, 39-50 (config shape).

**Config excerpt** (`templates/kardio.toml` lines 46-50):
```toml
[profiles.prod]
# TLS must terminate at the proxy; direct TLS is refused/warned while unaudited.
bind = "127.0.0.1:4000"
tls = "proxy"
log = "json"
```

**Notes:**
- Resolve effective config for active `[app].profile`: `[server]` defaults overridden by `[profiles.<profile>]` (D-15; Pitfall 16; `templates/kardio.toml` lines 3-11, 39-50).
- Only `profile == "prod"` triggers warnings (D-15).
- Warning 1: effective `tls != "proxy"` → `kardio::tls::direct_in_prod`, warning, contract kind `tls`, expected `["proxy"]`, found `[effective_tls]`, hint `Set tls = "proxy" in [profiles.prod] and terminate TLS at the reverse proxy.`, patch via `toml.set_string_with(text, "profiles.prod.tls", "proxy", toml.Spec.V1_1)` + `diff.format_unified` (UI-SPEC line 240; RESEARCH §4 lines 604-617).
- Warning 2: non-loopback plaintext bind → `kardio::tls::nonloopback_bind`, warning, contract kind `tls`, expected `[loopback]`, found `[bind]`, patch bind edit (RESEARCH Pattern 4 line 345; Open Question 8).
- Loopback set `127.0.0.1`, `localhost`, `::1`; dev/test profiles no warnings (D-15; Open Question 8).
- Use `pkg/toml` API names: `toml.parse`, `get_table`, `get_str`, `set_string_with`, `set_value`, `toml.edit` (Pitfall 15).
- Warnings remain in JSON and human output; exit 0 if only warnings (D-13).

---

### `src/cli/map.blood` (service/analyzer, transform)

**Analog:** `src/types.blood` lines 39-58 (structs/enums), `src/actions.blood` lines 7-9 (needs/fails), `schemas/map.schema.json` lines 6-191.

**Model struct pattern** (`src/types.blood` lines 46-52):
```blood
/// Persisted user model.
@derive(Show, Eq)
pub struct User {
    pub id: u64,
    pub email: Email,
    pub name: Option<str>,
}
```

**Notes:**
- Build `MapResult` matching `schemas/map.schema.json`: `schema_version: "1"`, `command: "map"`, `app {name, profile, mode}`, `routes`, `channels`, `models`, `jobs`, `migrations`, `graph {nodes, edges}`, `summary` (`schemas/map.schema.json` lines 6-110).
- Route fields: `method` enum GET/POST/PUT/PATCH/DELETE/HEAD/OPTIONS, `path`, `handler`, `file`, `input_type`/`output_type` nullable, `needs`, `fails`, `tables`, `jobs`, `middleware` (`schemas/map.schema.json` lines 112-129).
- Channel fields: `path`, `handler`, `file`, `event_type` nullable, `needs`, `fails` (lines 130-142).
- Model fields: `name`, `table`, `file`, `fields[{name, type, refinement, nullable, primary_key}]` (lines 143-167).
- Job fields: `name`, `file`, `queue`, `schedule` nullable, `needs`, `fails` (lines 168-180).
- Migration fields: `version`, `name`, `file`, `applied` (lines 181-191).
- Graph node kinds and edge kinds (lines 51-97); sort nodes/edges deterministically (Pattern 3).
- `routes` command reuses route/channel/stream data; shape per RESEARCH A7: `{schema_version, command:"routes", ok, app:{name,profile,mode}, routes:[...], channels:[...], streams:[...]}` (Open Question 5/A7).
- Static parser primary; `blood map --json` supplementary (D-14).
- `input_type`/`output_type`/`schedule` allow null → use `Option<str>` without `omit_empty` (Pitfall 6; RESEARCH §3 line 424).

---

### `src/cli/sync.blood` (service, file-I/O/transform)

**Analog:** `templates/SKILLS.md` lines 60-64 (marker format), `src/effects.blood` lines 3-54 (service).

**Marker excerpt** (`templates/SKILLS.md` lines 60-64):
```markdown
## Generated project map

<!-- BEGIN GENERATED: project-map -->
(updated by `kardio sync`: routes, models, jobs, migrations)
<!-- END GENERATED: project-map -->
```

**Notes:**
- Split `SKILLS.md` into prose and marker regions `<!-- BEGIN GENERATED: <name> -->` / `<!-- END GENERATED: <name> -->` (D-10; `templates/SKILLS.md` lines 62-64).
- Blocks: `routes`, `models`, `services`, `migrations` (status), `commands` (cheatsheet) (D-10; RESEARCH Pattern 5 line 354).
- Preserve all bytes outside blocks; create missing file from template; append missing blocks; `--check` compares would-be output without writing and exits 1 on any byte difference (D-10; CLI-04).
- Output `{ schema_version, command: "sync", ok, updated: bool, path }` (docs/CLI.md line 94).
- `--check` drift: `ok: false`, exit 1, message `SKILLS.md is out of date`, hint `Run kardio sync to regenerate the managed sections.` (UI-SPEC line 242).
- `sync --check` clean prints `SKILLS.md is up to date.` (UI-SPEC line 104).
- Use `std.sys.Fs.write_atomic` for writes (RESEARCH §6).
- Expand `templates/SKILLS.md` to multiple blocks while keeping prose (RESEARCH Pattern 5 lines 356).

---

### `src/cli/testcmd.blood` (service, file-I/O/process/transform)

**Analog:** `src/effects.blood` lines 3-54 (service/layer), `src/actions_tests.blood` lines 1-27 (test semantics), RESEARCH Pitfalls 5/12/18.

**Test pattern** (`src/actions_tests.blood` lines 3-11):
```blood
test "create_user inserts and enqueues" {
    provide { Db.Memory, Queue.Inline, std.sys.Clock.Fixed } {
        let created = create_user(NewUser { email: "ada@example.com", name: .Some("Ada") })?
        assert created.value.id == 1
        assert created.value.email == "ada@example.com"
        assert Db.user_count() == 1
        assert Queue.pending() == 1
    }
}
```

**Notes:**
- `kardio test [TARGET...] [--changed] [--json]`: forward explicit targets to `blood test --json`; for `--changed`, filter existing paths, map via dependency graph to test files; unknown/config/manifest files → all tests (D-17; Pitfall 12).
- Baseline `.kardio/test-state.json` (in `.gitignore`): sha of last green commit + dirty/untracked fingerprint; update only after fully green run (D-16; Pitfall 18).
- Missing/corrupt state or missing green commit → full run; after green run write baseline (D-19; Pitfall 18).
- Parse `blood test --json`: `choices[]` with `observation.detail`/`original`/`reduced`/`rerun`; `refusals[]`; map to `failures[]` with `test`, `file`, `line`, `message`, `minimized` (optional), `replay` (optional) (docs/CLI.md lines 104-121; Pitfall 5).
- Extract replay token from `observation.reduced`, `observation.original`, or `detail` (`replay token: ...` / `replay bt1_...`); minimized from `reduced` token/detail `draws [...]` (Pitfall 5; Open Question 11).
- Zero matches exit 2 → error envelope `kardio::test::no_matches`, message `no tests matched the requested targets`, hint `Pass a test file or directory, or run kardio test without targets.` (UI-SPEC line 243; Pitfall 12).
- Output shape: `{schema_version, command:"test", ok, selected, passed, failed, skipped, duration_ms, failures}` (docs/CLI.md lines 106-117).
- `duration_ms` via `std.perf.now_ns()` (RESEARCH Don't Hand-Roll line 381).
- `std.sys.Process.run_status` with `std.sys.command` + `std.sys.arg` (RESEARCH §2 lines 546-565; Pitfall 7).
- `pkg/verify` invariants and shrinking/replay come from `blood test` (D-18).
- `blood test` target semantics: non-test file runs sibling `*_tests.blood` + 1-hop callers; test file directly (D-18; SKILL.md line 135).
- `blood test` exits 2 on zero matches (SKILL.md line 131; Pitfall 12).
- Do not force `--engine vm` (Open Question 11).

---

### `src/cli/tools.blood` (service/layer, process/request-response)

**Analog:** `src/effects.blood` lines 3-54, 56-86 (service + layer + Mutex state) — strong role-match.

**Service pattern** (`src/effects.blood` lines 3-8):
```blood
/// Persistence boundary. Swap with `Db.Memory` in tests or a SQL layer in production.
pub service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    fn get_user(id: u64) -> User fails { DbError }
    fn user_count() -> u64
}
```

**Layer pattern** (`src/effects.blood` lines 26-30):
```blood
/// In-memory `Db` layer for deterministic tests and local prototypes.
pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()

    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError } {
```

**Notes:**
- Define `pub service ToolRunner { fn run_blood(root: str, args: Vec<str>) -> ToolOutput fails { std.sys.IoError } ... }` and `pub layer ToolRunner.Live: ToolRunner` using `std.sys.Process`; `pub layer ToolRunner.Fake: ToolRunner` for tests (RESEARCH Pattern 2 line 310; Wave 0).
- `ToolOutput { code: u8, stdout: str, stderr: str }` struct deriving `Show, Eq` (like `src/types.blood` lines 3-20); populate from `std.sys.Output` fields `out.status`, `out.stdout`, `out.stderr` (RESEARCH §2 lines 557-561).
- Use `std.sys.command` + `std.sys.arg` + `std.sys.in_dir` + `Process.run_status` (RESEARCH §2 lines 546-565); never `std.sys.argv_command` (Pitfall 7) or shell strings (Security Domain).
- Match `out.status`: `.Code { code }`, `.Signal { number }`, `.Unknown` (std.sig line 5146; RESEARCH §2 lines 557-560).
- Missing binary: `std.sys.Process.run_status` fails `std.sys.IoError` with `kind: .NotFound` (Pitfall 8); map to `kardio::env::blood_missing` error envelope exit 2 (D-02; UI-SPEC line 235).
- `std.sys.Process.Test` is a dummy layer (only empty program fails; every other command returns exit 0/empty output — RESEARCH Pattern 2 line 310); use `ToolRunner.Fake` for tests.
- Layer may declare `needs { std.sys.Process }` (`blood guide effects`: layers may declare `needs`); tests provide `ToolRunner.Fake`.
- `std.sys.Process.run_status` does not fail on nonzero status (RESEARCH §2 line 565); inspect `out.status`.
- `std.sys.Process.run` fails `std.sys.Nonzero`; prefer `run_status` (RESEARCH §2 line 565).

---

### `src/cli/test_support.blood` (test utility, file-I/O/process)

**Analog:** `src/actions_tests.blood` lines 1-27 (provide pattern), RESEARCH Wave 0 gaps.

**Provide pattern** (`src/actions_tests.blood` lines 3-11):
```blood
test "create_user inserts and enqueues" {
    provide { Db.Memory, Queue.Inline, std.sys.Clock.Fixed } {
        let created = create_user(NewUser { email: "ada@example.com", name: .Some("Ada") })?
        assert created.value.id == 1
        assert created.value.email == "ada@example.com"
        assert Db.user_count() == 1
        assert Queue.pending() == 1
    }
}
```

**Notes:**
- TempDir project builder: `std.r#test.TempDir.with_prefix(str)` needs `{ std.sys.Env, std.sys.Fs }` fails `{ std.sys.IoError }`; `.close(move t)` needs `{ std.sys.Fs }` fails `{ std.sys.IoError }` (SKILL.md line 95).
- Output assertions with `provide { std.sys.Stdio.Capture }`; use `std.sys.Stdio.Capture.stdout_text()`/`stderr_text()`/`set_tty(on)` (std.sig lines 6460-6470; Wave 0).
- `ToolRunner.Fake` layer (Wave 0).
- Temporary git repo helper; generated-app fixture builder (Wave 0).
- `provide { std.sys.MemFs }` for in-memory FS tests (SKILL.md line 95; RESEARCH §6).
- `provide { std.sys.Env.Fixed(std.sys.EnvMap.from([...])?) }` or `std.sys.Env.Empty` for `COLUMNS`/`NO_COLOR`/`TERM` tests (std.sig lines 5256-5257, 5232).
- `provide { std.sys.Clock.Fixed }` for deterministic time (`src/actions_tests.blood` line 4).
- `std.sys.Process.Test` only returns exit 0/empty output (RESEARCH Pattern 2 line 310); use `ToolRunner.Fake`.

---

### `src/cli/*_tests.blood` (16 test files)

**Analog:** `src/actions_tests.blood`, `src/effects_tests.blood`, `src/validation_tests.blood`.

**Simple assertion pattern** (`src/validation_tests.blood` lines 3-11):
```blood
test "parse_email accepts valid input" {
    let email = parse_email(move "ada@example.com") ?? Email("fallback@example.com")
    assert email == "ada@example.com"
}

test "parse_email rejects invalid input" {
    let rejected = try parse_email(move "nope")
    assert rejected.is_err()
}
```

**Error assertion pattern** (`src/actions_tests.blood` lines 13-27):
```blood
test "create_user rejects an invalid email before side effects" {
    provide { Db.Memory, Queue.Inline, std.sys.Clock.Fixed } {
        let rejected = try {
            let _ = create_user(NewUser { email: "nope", name: .None })?
            false
        } catch {
            ValidationError { .. } => true,
            DbError { .. } => false,
            QueueError { .. } => false,
        }
        assert rejected
        assert Db.user_count() == 0
        assert Queue.pending() == 0
    }
}
```

**Notes:**
- Test file naming `*_tests.blood` (CONTRIBUTING line 29; VALIDATION line 23); `namespace kardio.cli` (match seed `namespace kardio`).
- Use `provide { ... }` layers; deterministic; no Docker/ports/network (TEST-01; RESEARCH §6).
- Error assertions: `try { ... } catch { Error { .. } => true, ... }` or `try f()` + `.is_err()` (`src/actions_tests.blood` lines 13-27; `src/validation_tests.blood` lines 8-11).
- Strict schema-shape structs with `@derive(std.Json)` + `@std.Json(deny_unknown_fields)` mirroring `check.schema.json`, `gen.schema.json`, `map.schema.json` (Wave 0; verified `blood show --docs std.json.Attrs`).
- Per-file test focus (from VALIDATION Per-Task Verification Map lines 43-57 and Wave 0 line 67):
  - `contract_tests.blood` — CLI-01: every command accepts `--json`, one JSON object on stdout, no ANSI/banner, deterministic order, stderr logs in human mode.
  - `errors_tests.blood` — CLI-02: exit codes 0/1/2/3, error envelope, stable codes, missing blood → exit 2.
  - `new_tests.blood` — CLI-03/MODE-01: fullstack/api file plans, dry-run `gen.schema.json`, non-empty refusal, git init only outside repo, generated app passes blood check/test/lint.
  - `sync_tests.blood` — CLI-04: creates missing SKILLS.md, updates multiple GENERATED blocks, preserves prose, `--check` no-write exit 1, idempotent.
  - `gen_tests.blood` — CLI-05: dry-run no writes, schema-shaped files/diffs/actions/next_commands, atomic writes, manifest SHA-256, user-edit skip/refuse/--force, migration max+1, fullstack vs api resource.
  - `check_tests.blood` — CLI-06: `check --json` schema strict decode, blood diagnostics normalized, contract diffs/patches apply and fix, mode/layout/TLS checks, summary/count/order, warnings-only exit 0.
  - `map_tests.blood` — CLI-07: `map --json` conforms `map.schema.json` (strict decode), mode/routes/channels/models/jobs/migrations/graph deterministic and accurate.
  - `routes_tests.blood` — CLI-08: `routes --json` lists routes/channels/streams with method/path/handler/types/needs/fails/mode/middleware deterministically.
  - `testcmd_tests.blood` — CLI-09/TEST-01: targets, `--changed` baseline/full-run/no-change/config-change/graph mapping, zero-match exit 2, failure details, replay tokens from tape and verify fixtures, generated smoke/prelude deterministic.
  - `mode_tests.blood` — MODE-02/MODE-03: API omits fullstack artifacts; `check` rejects with `kardio::mode::fullstack_artifact`; `gen`/`sync`/`map`/`routes` reflect mode.
  - `diagnostics_tests.blood` — EFFECT-01: undeclared needs/unhandled failure → stable code, contract diff, hint, applyable patch; apply patch then check clean.
  - `tls_tests.blood` — TLS-01: active prod direct TLS/non-loopback warns with patch hint, exit 0; dev/test quiet; patch applies.
  - `args_tests.blood` — args parsing/help/usage errors (Wave 0 line 67).
  - `output_tests.blood` — output/ANSI/TTY/width/wrapping (Wave 0 line 67; UI-SPEC lines 82-115).
  - `parser_tests.blood` — declaration/file parser (Wave 0 line 67; Open Question 10).
  - `templates_tests.blood` — embedded template constants vs `templates/*` drift test (Pitfall 13; Wave 0 line 71).

---

### `templates/SKILLS.md` (modify)

**Analog:** self lines 60-64 (current single block), lines 1-58 (prose/placeholders).

**Current block** (lines 60-64):
```markdown
## Generated project map

<!-- BEGIN GENERATED: project-map -->
(updated by `kardio sync`: routes, models, jobs, migrations)
<!-- END GENERATED: project-map -->
```

**Notes:**
- Expand single `project-map` block into multiple blocks per D-10: `routes`, `models`, `services`, `migrations` (status), `commands` (cheatsheet) (RESEARCH Pattern 5 line 354).
- Keep prose lines 1-58; placeholders `{{app_name}}`, `{{mode}}`, `{{db_style}}`, `{{profile}}`, `{{db_driver}}` (lines 1, 35-37, 56-58).
- Line 46 names `kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory`; Phase 1 generated prelude is stdlib-only per D-05/Open Question 2 — keep the canonical target snippet but generated `tests/prelude.blood` uses `{ std.sys.Clock.Fixed, std.sys.MemFs }` with a comment listing future kardio layers.
- Mirror updated template in `src/cli/templates.blood` and add drift test (Pitfall 13).

---

### `docs/IMPLEMENTATION-NOTES.md` + `docs/CLI.md` (modify, optional)

**Analog:** self.

**Notes:**
- `docs/IMPLEMENTATION-NOTES.md`: record CLI architecture (entrypoint `bin/kardio.blood`, `package.blood` entry/deps, `blood-lint.json`, `app/generated/` lowering, `.kardio/generated.json` manifest, `.kardio/test-state.json`, embedded templates locations) per CONTRIBUTING lines 25-26 and RESEARCH Pitfall 13.
- `docs/CLI.md`: add `package.blood` and `.gitignore` to `kardio new` file list (D-04); update status from planned when implemented; document any chosen non-schema shapes (routes/sync/test) per Open Question 5.
- Optionally update `CONTRIBUTING.md` with template locations (Pitfall 13).

---

### `tests/fixtures/verify_app/` + `tests/fixtures/dirty_app/` (new)

**Analog:** none. Use RESEARCH §6 lines 643-660 (generated app test prelude/smoke test) + Wave 0 line 70.

**Generated app prelude/smoke pattern** (RESEARCH §6 lines 643-660):
```blood
// tests/prelude.blood — stdlib-only Phase 1; add kardio layers when app gains kardio dep
namespace app.tests

pub bundle TestEnv = { std.sys.Clock.Fixed, std.sys.MemFs }
```
```blood
// tests/smoke_tests.blood
namespace app.tests

test "health action returns ok" {
    provide { TestEnv } {
        let h = app.actions.health()
        assert h.status == "ok"
    }
}
```

**Notes:**
- `tests/fixtures/verify_app/`: fixture package with committed `package.lock` for `verify` property test (`test_deps: [Dep { name: "verify", source: .Blood }]`; Open Question 3; Standard Stack Supporting line 129); seeded `std.Tape` property test; no network fetch at test time (Wave 0 line 70).
- `tests/fixtures/dirty_app/`: fixture package with `pkg/verify`/config-error cases (Wave 0 line 70).
- `pkg/verify` is test fixture only; not a generated-app dependency (Standard Stack Supporting line 129; D-05).

## Shared Patterns

### Blood module header & namespace
**Source:** `src/actions.blood:1`, `src/types.blood:1`, `src/effects.blood:1`, `src/validation.blood:1`
**Apply to:** All new `src/cli/*.blood` and `bin/kardio.blood`
```blood
namespace kardio
```
Use `namespace kardio.cli` for CLI files (parser submodules may use `kardio.cli.parse`); `bin/kardio.blood` must be `namespace kardio.cli` so `entry: "kardio.cli.main"` resolves.

### Explicit `needs` / `fails`
**Source:** `src/actions.blood:7-9`
**Apply to:** Every new function that touches services or can fail
```blood
pub fn create_user(body: NewUser) -> Created<User>
    needs { kardio.Db, kardio.Queue, std.sys.Clock }
    fails { ValidationError, DbError, QueueError }
```
`needs`/`fails` come after the return type (SKILL.md line 36; Pitfall 20). No ambient state; no `let mut` (SKILL.md line 24; Pitfall 20). Named error types only (blood guide effects; Pitfall 20).

### Error value structs + `fail`
**Source:** `src/types.blood:3-20`, `src/validation.blood:8-11`
**Apply to:** `src/cli/errors.blood` and every module's domain errors
```blood
@derive(Show, Eq)
pub struct ValidationError {
    pub field: str,
    pub message: str,
}
```
```blood
fail ValidationError {
    field: "email",
    message: "must contain @ and be at least 5 bytes",
}
```
Error structs derive `Show, Eq`; `fails` lists them; `try/catch` matches `Error { .. }` (`src/actions_tests.blood:13-27`).

### Service / layer / provide
**Source:** `src/effects.blood:3-54, 56-86`, `src/actions_tests.blood:4`
**Apply to:** `src/cli/tools.blood` (`ToolRunner` service + `Live`/`Fake` layers), `src/cli/project.blood` (if a service is needed), tests (`provide { ... }`)
```blood
pub service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    fn get_user(id: u64) -> User fails { DbError }
    fn user_count() -> u64
}
```
```blood
pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()
    ...
}
```
```blood
provide { Db.Memory, Queue.Inline, std.sys.Clock.Fixed } { ... }
```
`std.sys.Fs`/`std.sys.Process`/`std.sys.Env`/`std.sys.Stdio` are host services; tests provide `std.sys.MemFs`, `std.sys.Stdio.Capture`, `std.sys.Env.Fixed`/`Empty`, `ToolRunner.Fake` (`blood guide effects`; std.sig lines 5256-5257, 6460, 6532).

### JSON contract structs
**Source:** RESEARCH §3 lines 569-600; `schemas/check.schema.json:29-67`; `schemas/gen.schema.json:6-46`; `schemas/map.schema.json:6-191`; `blood show --docs std.json.Attrs`
**Apply to:** All result/envelope structs in `output.blood`, `errors.blood`, `diagnostics.blood`, `map.blood`, `codegen.blood`, `sync.blood`, `testcmd.blood`
```blood
@derive(std.Json)
@std.Json(rename_all: "snake_case")
pub enum Severity { Error, Warning, Note }

@derive(std.Json)
pub struct Diagnostic {
    pub code: str,
    pub severity: Severity,
    pub message: str,
    pub file: str,
    pub line: u64,
    pub column: u64,
    @std.Json(omit_empty)
    pub symbol: Option<str>,
    @std.Json(omit_empty)
    pub contract: Option<Contract>,
    @std.Json(omit_empty)
    pub hint: Option<str>,
}
```
Rules: `@std.Json(omit_empty)` on optional fields (Pitfall 6); `@std.Json(rename_all: "snake_case")` on enums (Pitfall 6); `@std.Json(deny_unknown_fields)` on strict test decode structs (verified `blood show --docs std.json.Attrs`); `Option` without `omit_empty` only where schema allows `null` (map route `input_type`/`output_type`, job `schedule`; RESEARCH §3 line 424). Every versioned result includes `schema_version: "1"` and `command` (docs/CLI.md line 19).

### Deterministic ordering & output purity
**Source:** `docs/CLI.md:9-19`; UI-SPEC lines 70-115; Pitfall 19
**Apply to:** All commands and `src/cli/output.blood`
- Files by path; diagnostics by `(file, line, column, code)` (docs/CLI.md line 18).
- `--json`: exactly one JSON object on stdout, no banner/ANSI, human logs on stderr (docs/CLI.md lines 9-12; CLI-01).
- Human mode: result on stdout, logs on stderr; severity words + exit status, never color alone (UI-SPEC line 71).
- `duration_ms` via `std.perf.now_ns()`; no timestamps in deterministic JSON (RESEARCH Don't Hand-Roll line 381).
- Arrays/diffs/messages/hints emitted in full, never truncated (UI-SPEC line 74).

### Process invocation
**Source:** RESEARCH §2 lines 546-565; Pitfall 7; Security Domain
**Apply to:** `src/cli/tools.blood`, `testcmd.blood`, `diagnostics.blood`, `map.blood`, `codegen.blood` (git init)
```blood
let cmd = std.sys.command("blood")
for a in args {
    std.sys.arg(mut cmd, a)
}
std.sys.in_dir(mut cmd, root)
let out = std.sys.Process.run_status(cmd)?
let code: u8 = match out.status {
    .Code { code } => code,
    _ => 255,
}
```
Never `std.sys.argv_command` (Pitfall 7) or shell strings (Security Domain). `run_status` does not fail on nonzero status (RESEARCH §2 line 565). Missing binary → `std.sys.IoError { kind: .NotFound, .. }` (Pitfall 8).

### Filesystem writes & path safety
**Source:** RESEARCH §6 lines 634-640; Don't Hand-Roll line 377; Security Domain
**Apply to:** `codegen.blood`, `sync.blood`, `testcmd.blood` (state file), `project.blood` (reads)
```blood
fn write_file(path: str, text: str) needs { std.sys.Fs } fails { std.sys.IoError } {
    let parent = std.path.parent(path) ?? ""
    if !parent.is_empty() {
        std.sys.Fs.make_dir_all(parent)?
    }
    std.sys.Fs.write_atomic(path, std.bytes.of_str(text))
}
```
Use `std.path.join`/`normalize`/`relative`; reject path traversal/absolute segments; skip symlinks (`FileKind.Symlink`); validate identifiers before writing (Security Domain V4/V5). `write_atomic` creates a sibling temp `O_EXCL` and renames (RESEARCH Don't Hand-Roll line 377); temp files must be cleaned on failure (Security Domain).

### Hashing
**Source:** RESEARCH §5 lines 624-627; Don't Hand-Roll line 376
**Apply to:** `codegen.blood` manifest (`.kardio/generated.json`), `testcmd.blood` dirty fingerprint (`.kardio/test-state.json`)
```blood
let digest = std.crypto.sha256(std.bytes.of_str(file_text))
let hex = std.enc.hex_32(digest)
```

### TOML
**Source:** RESEARCH §4 lines 604-608; Pitfall 15; pkg.sig lines 13369-13370, 13497-13506, 13280-13282
**Apply to:** `project.blood`, `tls.blood`, `codegen.blood` (mode/capabilities edits)
```blood
let text = std.sys.Fs.read_text("kardio.toml")?
let app = (toml.parse(text)?).get_table("app") ?? toml.Value.Table { entries: [] }
let mode = app.get_str("mode") ?? "fullstack"
let edited = toml.set_string_with(text, "profiles.prod.tls", "proxy", toml.Spec.V1_1)?
```
Use `toml.parse`/`get_table`/`get_str`/`get_bool`/`set_string_with`/`set_value`/`toml.edit`; `toml.set_string` is not defined (Pitfall 15). `toml.parse` fails `{ toml.Error }`; `set_string_with` fails `{ toml.EditError }` (pkg.sig lines 13370, 13282).

### Unified diff
**Source:** RESEARCH §4 lines 610-617; Pattern 3; Pitfall 11; pkg.sig lines 3380-3384
**Apply to:** `codegen.blood`, `diagnostics.blood`, `tls.blood`
```blood
let patch = diff.format_unified(
    std.bytes.of_str(text),
    std.bytes.of_str(edited),
    "a/kardio.toml",
    "b/kardio.toml",
    3,
)
let applied = diff.apply_unified(std.bytes.of_str(text), patch)?
```
`format_unified` returns `std.bytes.Bytes`; convert to `str` for JSON `diff` field (`.to_str()` fails `{ std.Malformed }` or `std.text.from_utf8_slice`). `apply_unified` fails `{ diff.PatchError }`; list it in `fails` (RESEARCH §4 line 620). `pkg/diff` requires `allow_ffi: true` + 10 callbacks + `package.lock` (Pitfall 11).

### Templates & markers
**Source:** `templates/SKILLS.md:1, 35-37, 56-58, 62-64`; `templates/kardio.toml:4-6`; Pitfall 13
**Apply to:** `src/cli/templates.blood`, `src/cli/sync.blood`, `src/cli/codegen.blood`
- Placeholders `{{app_name}}`, `{{mode}}`, `{{db_style}}`, `{{profile}}`, `{{db_driver}}`.
- GENERATED markers `<!-- BEGIN GENERATED: <name> -->` / `<!-- END GENERATED: <name> -->`.
- Embedded constants in `src/cli/templates.blood` + drift test `src/cli/templates_tests.blood` (Pitfall 13).
- No compile-time file embedding in Blood 0.0.23 (Pitfall 13).

### Tests
**Source:** `src/actions_tests.blood:1-27`, `src/effects_tests.blood:1-21`, `src/validation_tests.blood:1-11`; CONTRIBUTING:29
**Apply to:** All `src/cli/*_tests.blood`
```blood
namespace kardio

test "create_user inserts and enqueues" {
    provide { Db.Memory, Queue.Inline, std.sys.Clock.Fixed } {
        let created = create_user(NewUser { email: "ada@example.com", name: .Some("Ada") })?
        assert created.value.id == 1
        ...
    }
}
```
`*_tests.blood` naming; `provide { ... }`; deterministic; no Docker/ports/network (TEST-01). `try/catch` error assertions (`src/actions_tests.blood:13-27`). Strict schema decode structs with `@std.Json(deny_unknown_fields)` (Wave 0).

### Verification gate & lint
**Source:** `AGENTS.md:23-31`; CONTRIBUTING:13-19; Pitfall 2/17
**Apply to:** Repo and generated apps
```sh
blood check
blood test
blood lint
```
All three must pass; `blood lint` 0 findings. `blood-lint.json` `{"allow": ["unwired_export"]}` (Pitfall 2). Keep `needs` exact (avoid `unused_needs` advice); derive `Copy` on pure enums/structs (avoid `unmarked_copy` advice) (Pitfall 2/17). Generated apps stay library packages (no `entry` until app main exists), target declarations unloaded, plain Blood with only used `needs`/`fails` (Pitfall 17).

### No target attributes in `src/`
**Source:** `AGENTS.md:19-20`; Pitfall 1; D-07
**Apply to:** All `src/` files and generated app loaded files
Do not put `@kardio.*` or `@derive(kardio.Table)` in `src/`; those are target-surface examples in docs/generated `unloaded` files only. Blood 0.0.23 rejects them in loaded files (`not_built_yet`, `derive_attr`). Generated apps keep target declarations in `package.blood` `unloaded` files and lower to plain Blood in `app/generated/` (non-hidden; Pitfall 3).

### Blood 0.0.23 syntax
**Source:** SKILL.md lines 20-44; Pitfall 20; `blood guide effects`
**Apply to:** All new Blood code
- `let` locals mutable; no `let mut` (SKILL.md line 24).
- `needs`/`fails` after return type (SKILL.md line 36).
- `pub`/`priv` on new items (SKILL.md line 22).
- `fail .Variant` or `fail Error { ... }`; named error types only (`blood guide effects`).
- `pub fn main() -> u8` exit status; no `std.os.exit` (SKILL.md line 31).
- `std.os.args()[0]` first arg (SKILL.md line 32).
- `std.sys.Stdio.write_out`/`eprintln`; no `std.os.print` (SKILL.md line 30).
- `Option`/`Result` `.Some`/`.None`/`.Ok`/`.Err` (SKILL.md line 33).
- `f(mut x)`, `f(move x)` (SKILL.md line 35).
- `//`/`///` only; no `/* */` (SKILL.md line 129).
- No trailing `;` (SKILL.md line 44).
- Raw strings `r"..."`/`"""` for templates (SKILL.md line 44).
- `get_view`/`get_cloned` instead of `v.get(i)?`; `v[i]` traps (SKILL.md line 28).
- `std.sys.Fs.write_atomic` for atomic writes (std.sig line 5353).
- `std.sys.Fs.exists` fails `{ std.sys.IoError }` (std.sig line 5283).
- `std.sys.Fs.list` returns `Vec<DirEntry>` (`name`, `kind`, `hidden`; std.sig line 5264).
- `std.sys.FileKind { File, Dir, Symlink, Other }` (std.sig line 5259).
- `std.sys.Exit { Code { code: u8 }, Signal { number: u8 }, Unknown }` (std.sig line 5146).
- `std.sys.IoError { kind: std.sys.IoKind, path: str }`; `IoKind.NotFound` (std.sig lines 5129, 5132).
- `std.sys.Stdio.is_tty(fd: i32) -> bool` (std.sig line 5544); avoid `std.os.from_raw(1)` + `Tty.winsize` (Pitfall 9).
- `std.sys.Env.var(name) -> Option<str>` (std.sig line 5525); `std.sys.Env.Fixed`/`Empty` test layers (std.sig lines 5256-5257).
- `std.sys.Stdio.Capture` test layer (std.sig line 6460).
- `std.sys.MemFs` test layer (std.sig line 6532).
- `std.sys.Clock.Fixed` test layer (std.sig line 6489).
- `std.r#test.TempDir.with_prefix` (SKILL.md line 95).
- `std.perf.now_ns()` (std.sig line 3903).
- `std.crypto.sha256`/`std.enc.hex_32` (std.sig lines 1390, 1612).
- `std.json.encode`/`decode` (SKILL.md line 90).
- `std.path.join`/`parent`/`normalize`/`relative` (SKILL.md line 94).
- `std.bytes.of_str`/`Bytes.to_str` (SKILL.md lines 61, 65).
- `std.text.join`/`from_utf8` (SKILL.md lines 58-59).

## Generated App Output Templates

These files are produced at runtime by `kardio new`/`kardio gen`; their content lives in `src/cli/templates.blood` (and `src/cli/codegen.blood` for lowering). They are not repo files to create in Phase 1, but the planner must cover them in `new`/`gen` plans.

| Generated file | Source | Pattern |
|---|---|---|
| `package.blood` | `templates.blood` constant | `Package { name: "<app>", version: "0.1.0", unloaded: ["app/routes.blood", "app/models", "app/jobs"] }`; no `entry` until app main exists (RESEARCH Pattern 1 lines 296-302; A2) |
| `kardio.toml` | `templates/kardio.toml` | render `{{app_name}}`, `{{mode}}`, `{{db_driver}}`; `[app] profile = "dev"`, `[server] bind = "127.0.0.1:4000"`, `tls = "proxy"`, `[profiles.prod] tls = "proxy"` (`templates/kardio.toml` lines 3-50) |
| `SKILLS.md` | `templates/SKILLS.md` | render placeholders + GENERATED blocks (D-10) |
| `.gitignore` | `templates.blood` constant | `.blood/`, `var/`, `*.db`, `.kardio/test-state.json`, build artifacts (D-04; D-16; RESEARCH Architecture line 263) |
| `app/routes.blood` | `templates.blood` constant | target route/channel declarations (unloaded); health route `/health` (D-03; A8) |
| `app/actions/health.blood` | `templates.blood` constant | plain Blood handler, `needs`/`fails` exact, returns `{ status: "ok" }`-like struct (RESEARCH §6 lines 650-660; D-05 stdlib-only) |
| `app/models/*.blood` | `templates.blood` constant | target model declarations (unloaded); health skeleton model `Health`/table `health_reports` (A8) |
| `app/jobs/*.blood` | `templates.blood` constant | target job declarations (unloaded) (D-07) |
| `app/generated/models.blood`, `routes.blood`, `jobs.blood` | `codegen.blood` lowering | plain Blood 0.0.23, loaded, non-hidden (Pitfall 3; RESEARCH Pattern 1 line 304) |
| `app/views/index.blood` | `templates.blood` constant | fullstack only; static plain Blood view/metadata stub per UI-SPEC lines 215-229 (Open Question 12) |
| `app/assets/kardio.css` | `templates.blood` constant | fullstack only; UI-SPEC token stub ≤ 8 KB, zero JS/webfonts/external URLs (UI-SPEC line 145) |
| `migrations/0001_init.sql` | `templates.blood` constant | initial migration `0001_init.sql` (D-08; A8) |
| `tests/prelude.blood` | `templates.blood` constant | `pub bundle TestEnv = { std.sys.Clock.Fixed, std.sys.MemFs }` + comment listing future kardio layers (RESEARCH §6 lines 643-648; D-05; Open Question 2) |
| `tests/smoke_tests.blood` | `templates.blood` constant | `test "health action returns ok" { provide { TestEnv } { ... } }` (RESEARCH §6 lines 650-660) |
| `.kardio/generated.json` | `codegen.blood` manifest | committed manifest: path → SHA-256; only regenerable files; excludes `kardio.toml`, `package.blood`, `SKILLS.md` (D-09) |
| `.kardio/test-state.json` | `testcmd.blood` state | ignored local last-green baseline: sha + dirty/untracked fingerprint (D-16; D-19) |

## No Analog Found

Files with no close match in the codebase (planner should use RESEARCH.md patterns instead):

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `package.lock` | config/lock | static | No lock file exists; generated by `blood pkg lock` (RESEARCH Standard Stack lines 145-175) |
| `blood-lint.json` | config | static | No lint config exists; use `{"allow": ["unwired_export"]}` (RESEARCH §1; Pitfall 2) |
| `src/cli/output.blood` | presenter | streaming | No presentation layer exists; use UI-SPEC lines 78-115 + RESEARCH §3 |
| `src/cli/parse/` | parser | transform | No parser exists; use RESEARCH Pattern 1/4, Open Question 10, Code Example 7 |
| `src/cli/codegen.blood` | service | file-I/O/transform | No codegen exists; use RESEARCH Pattern 3, §4, §5, §6 |
| `src/cli/diagnostics.blood` | service/parser | transform | No diagnostic normalizer exists; use RESEARCH Pattern 4, Code Example 7 |
| `src/cli/tls.blood` | service/checker | transform/file-I/O | No TLS checker exists; use RESEARCH Pattern 4, Pitfall 16 |
| `src/cli/map.blood` | service/analyzer | transform | No graph builder exists; use `schemas/map.schema.json` + RESEARCH Pattern 3 |
| `src/cli/sync.blood` | service | file-I/O/transform | No sync exists; use `templates/SKILLS.md` + RESEARCH Pattern 5 |
| `src/cli/testcmd.blood` | service | file-I/O/process/transform | No test wrapper exists; use RESEARCH Pitfalls 5/12/18 |
| `tests/fixtures/verify_app/` | test fixture | test | No fixture packages exist; use RESEARCH §6 + Wave 0 |
| `tests/fixtures/dirty_app/` | test fixture | test | No fixture packages exist; use RESEARCH Wave 0 |

## Reference Contracts (unchanged)

- `schemas/check.schema.json` — exact `kardio check --json` shape (diagnostics, contract, hint, patch, severity). Do not modify; bump `schema_version` only for breaking changes (`AGENTS.md` line 21).
- `schemas/gen.schema.json` — exact `kardio gen`/`new` `--dry-run --json` shape.
- `schemas/map.schema.json` — exact `kardio map --json` shape.
- `templates/kardio.toml` — config template source of truth; mirror in `src/cli/templates.blood`; likely unchanged.
- `src/*.blood` — seed library; keep compiling and tested; public API preserved (RESEARCH Standard Stack Supporting line 131).
- `docs/SPEC.md` — target design; reference for target surface.
- `docs/IMPLEMENTATION-NOTES.md` — update with CLI architecture (see above).
- `docs/CLI.md` — contract; update file list per D-04 (optional).

## Metadata

**Analog search scope:** `src/`, `templates/`, `schemas/`, `docs/`, repo root (`package.blood`, `AGENTS.md`, `CONTRIBUTING.md`, `.gitignore`), `.planning/phases/01-cli-and-agent-contract/` (CONTEXT/RESEARCH/UI-SPEC/VALIDATION), `.planning/ROADMAP.md`; Blood 0.0.23 stdlib signatures verified via `blood show`/`std.sig`/`pkg.sig` (reference only, not repo analogs).
**Files scanned:** 24 tracked source/contract/planning files (7 `src/*.blood`, 2 `templates/*`, 3 `schemas/*.json`, 3 `docs/*.md`, 4 root files, 5 planning artifacts).
**Pattern extraction date:** 2026-12-26.
**Tracked-source gate:** all analog paths named in this document are git-tracked (`git ls-files` verified); no gitignored mirrors or untracked `research_notes/` used.
