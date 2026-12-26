# Phase 2: HTTP, Routing, and Channels - Pattern Map

**Mapped:** 2026-12-27
**Updated:** 2026-12-27 for commit `d7f2e09` — ideology/DX-01, TOOL-01, 12-phase numbering, and DOCS-01 auth/eject wording
**Files analyzed:** 62 grouped entries (config/tooling 6, runtime library 16, CLI 19, schemas/templates/docs/site 14, tests 7; generated-app outputs listed separately)
**Analogs found:** 62 / 62 have an anchor (44 exact/self, 12 role-match, 6 partial; 0 none). Many runtime modules have only a *structural style* analog — see "No Close Analog Found" for the seam-specific ones.

> **Tracked-source gate:** every analog path named below is git-tracked (`git ls-files` verified): `src/`, `src/cli/`, `templates/`, `schemas/`, `docs/`, `site/`, `tests/fixtures/`, root manifests/docs, `.github/actions/`. No gitignored `reports/`, `research_notes/`, `.gsd/`, or runtime mirrors are used as analogs. Blood 0.0.24 signatures/conventions are cited from the installed toolchain (`~/.blood/toolchains/v0.0.24/share/skill/`, `blood guide ...`) as reference, not as repo analogs. Source edits are out of scope; only this file is written.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `package.blood` (modify) | config/manifest | static | self (`package.blood:1-6`) | exact (self) |
| `package.lock` (modify) | config/lock | static | self (`package.lock:1-24`) | exact (self) |
| `tests/fixtures/verify_app/package.lock` (modify) | config/lock | static | self (`tests/fixtures/verify_app/package.lock:1-14`) | exact (self) |
| `.github/actions/setup-blood/action.yml` (modify, TOOL-01) | config/CI | static | self (`.github/actions/setup-blood/action.yml:1-19`) | exact (self) |
| `AGENTS.md` (modify) | doc/config | static | self (`AGENTS.md:1-50`) | exact (self) |
| `tests/fixtures/app_workspace/` (new, `[ASSUMED]` path) | test fixture | test/file-I/O | `tests/fixtures/verify_app/` + `site/demo/shop/` | partial |
| `src/types.blood` (modify) | model/error types | transform | self (`src/types.blood:3-58`) | exact (self) |
| `src/effects.blood` (modify) | service/layer | CRUD/state | self (`src/effects.blood:3-86`) | exact (self) |
| `src/http/routes.blood` (new) | shareable service | request-response | `src/effects.blood:3-8,26-40` + `src/cli/lower.blood:64-109` | role-match |
| `src/http/exchange.blood` (new) | adapter/layer | request-response | `src/cli/tools.blood:21-48` + `src/effects.blood:26-40` | role-match |
| `src/http/runtime.blood` (new) | runtime service | request-response/batch | `src/effects.blood:26-54` + `src/cli/tools.blood:33-48` | partial |
| `src/http/extract.blood` (new) | extractor/parser | transform | `src/validation.blood:3-13` + `src/cli/parse.blood:873-926` | role-match |
| `src/http/negotiation.blood` (new) | utility | transform | `src/cli/parse.blood:114-121` + `src/cli/output.blood:290-362` | partial |
| `src/http/middleware.blood` (new) | middleware/service | request-response | `src/effects.blood:3-8` + `src/actions.blood:7-15` | role-match |
| `src/http/session.blood` (new) | service | CRUD/state | `src/effects.blood:3-54` (`Db`/`Db.Memory`) | role-match |
| `src/http/crypto.blood` (new) | service | transform | `src/effects.blood:27-54` + `src/cli/codegen.blood:124-127` | role-match |
| `src/http/telemetry.blood` (new) | service | event-driven | `src/effects.blood:3-8,26-54` + `src/cli/diagnostics.blood:46-63` | role-match |
| `src/http/health.blood` (new) | service/routes | request-response | `src/effects.blood:3-8` + `src/cli/lower.blood:64-109` | role-match |
| `src/http/hub.blood` (new) | shareable service | pub-sub | `src/effects.blood:3-54` | role-match |
| `src/http/realtime.blood` (new) | runtime/adapter | event-driven | `src/cli/tools.blood:21-48` + `src/effects.blood:26-54` | partial |
| `src/http/upload.blood` (new) | parser/service | file-I/O/streaming | `src/cli/parse.blood:606-624` + `src/effects.blood:26-54` | partial |
| `src/http/assets.blood` (new) | service/loader | file-I/O/transform | `src/cli/manifest.blood:18-31` + `src/cli/codegen.blood:124-127` | role-match |
| `src/cli/parse.blood` (modify) | parser | transform | self (`src/cli/parse.blood:22-54,753-926`) | exact (self) |
| `src/cli/lower.blood` (modify) | codegen/lowerer | transform | self (`src/cli/lower.blood:32-161`) | exact (self) |
| `src/cli/analysis.blood` (modify) | analyzer | transform | self (`src/cli/analysis.blood:3-39,510-607`) | exact (self) |
| `src/cli/checks.blood` (modify) | checker/service | transform | self (`src/cli/checks.blood:10-33,256-312`) | exact (self) |
| `src/cli/diagnostics.blood` (modify) | normalizer/checker | transform | self (`src/cli/diagnostics.blood:12-63,431-471,1348-1414`) | exact (self) |
| `src/cli/errors.blood` (modify) | utility/codes | static | self (`src/cli/errors.blood:3-93`) | exact (self) |
| `src/cli/gen.blood` (modify) | generator service | file-I/O/transform | self (`src/cli/gen.blood:383-498,744-774`) | exact (self) |
| `src/cli/templates.blood` (modify) | config/data | static | self + `templates/*` | exact (self) |
| `src/cli/codegen.blood` (modify) | service/planner | file-I/O/transform | self (`src/cli/codegen.blood:111-235`) | exact (self) |
| `src/cli/project.blood` (modify) | config service | file-I/O/transform | self (`src/cli/project.blood:19-35,239-336`) | exact (self) |
| `src/cli/tls.blood` (modify) | checker | transform/file-I/O | self (`src/cli/tls.blood:69-215`) | exact (self) |
| `src/cli/map.blood` (modify) | presenter/analyzer | transform | self (`src/cli/map.blood:13-39,165-192`) | exact (self) |
| `src/cli/sync.blood` (modify) | service | file-I/O/transform | self (`src/cli/sync.blood:3-16,80-113,275-293`) | exact (self) |
| `src/cli/testcmd.blood` (modify) | test runner service | file-I/O/process | self (`src/cli/testcmd.blood:3-69,80-118,558`) | exact (self) |
| `src/cli/teststate.blood` (modify) | state service | file-I/O | self (`src/cli/teststate.blood:593-643`) | exact (self) |
| `src/cli/args.blood` (modify) | arg parser | transform | self (`src/cli/args.blood:1-30,247-296`) | exact (self) |
| `src/cli/tools.blood` (modify) | service/layer | process | self (`src/cli/tools.blood:21-149`) | exact (self) |
| `src/cli/deprecation.blood` (new; may live in `checks.blood`) | registry/service | transform | `src/cli/errors.blood:67-93` + `src/cli/diagnostics.blood:12-63` | partial |
| `bin/kardio.blood` (modify) | entrypoint/controller | request-response | self (`bin/kardio.blood:282-395`) | exact (self) |
| `schemas/assets.schema.json` (new) | schema/contract | static | `schemas/check.schema.json:1-70` / `schemas/map.schema.json:1-194` | role-match |
| `schemas/check.schema.json` (modify) | schema/contract | static | self (`schemas/check.schema.json:1-70`) | exact (self) |
| `schemas/map.schema.json` (modify) | schema/contract | static | self (`schemas/map.schema.json:1-194`) | exact (self) |
| `templates/kardio.toml` (modify) | config template | static | self (`templates/kardio.toml:1-120`) | exact (self) |
| `templates/SKILLS.md` (modify) | template | static | self (`templates/SKILLS.md:1-113`) | exact (self) |
| `docs/SPEC.md` (modify) | doc | static | self | exact (self) |
| `docs/CLI.md` (modify) | doc | static | self | exact (self) |
| `docs/IMPLEMENTATION-NOTES.md` (modify) | doc | static | self (`docs/IMPLEMENTATION-NOTES.md:1-137`) | exact (self) |
| `README.md` (modify) | doc | static | self | exact (self) |
| `ROADMAP.md` (modify) | doc | static | self | exact (self) |
| `.planning/{PROJECT,REQUIREMENTS,ROADMAP,STATE}.md` (modify) | planning doc | static | self | exact (self) |
| `site/src/content/docs/docs/*.mdx` (modify) | doc | static | self | exact (self) |
| `site/src/data/status.ts` (modify) | status data | static | self (`site/src/data/status.ts:1-24`) | exact (self) |
| `site/src/recorded/*.json` + `site/demo/shop/**` (regenerate via `npm run record`) | recorded data/demo | static | self | exact (self) |
| `src/http/*_tests.blood` (19 new test modules) | test | test | `src/actions_tests.blood:3-27`, `src/validation_tests.blood:1-11`, `src/cli/check_tests.blood:3-53` | role-match |
| `src/cli/parse_tests.blood` (modify) | test | test | self (`src/cli/parse_tests.blood:39-52,118-146`) | exact (self) |
| `src/cli/{check,contract,mode}_tests.blood` (modify) | test | test | self | exact (self) |
| `src/cli/{map,routes,sync}_tests.blood` (modify) | test | test | self | exact (self) |
| `src/cli/{gen,new,templates,manifest}_tests.blood` (modify) | test | test | self | exact (self) |
| `src/cli/{args,testcmd,teststate,tls,diagnostics}_tests.blood` (modify) | test | test | self | exact (self) |
| `src/{actions,effects,validation}_tests.blood` (modify if seed types/services change) | test | test | self | exact (self) |

---

## Phase 2 Decision Deltas (commit d7f2e09)

These new project decisions are binding for Phase 2 and override earlier Phase 2 drafts where they differ.

### TOOL-01 / D-35 — Blood 0.0.24 is the first separate step of Phase 2
- **Requirement:** Kardio, its templates and docs target **Blood 0.0.24** before Phase 3 starts; Phase 2 must schedule this as a **separate first step** (before DOCS-01, all runtime/API work, and Phase 3), not as an incidental runtime change. Sources: `.planning/ROADMAP.md` Phase 2 criterion 14, `.planning/REQUIREMENTS.md` TOOL-01, `02-CONTEXT.md` D-35.
- **Repo/toolchain updates:** `package.lock` and `tests/fixtures/verify_app/package.lock` to tag `v0.0.24` (commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`); `package.blood` `http` dep + `Grant` lines; `.github/actions/setup-blood/action.yml:8-9` `VERSION: 0.0.23` → `0.0.24` and `SHA256: 22bc7b...` → `e17a873659d8efbc8b772a50fdfda5d4caa34918f03d69b7bbc519028aceda94` (verify release asset); update `package.lock` with `BLOOD_TOOLCHAIN=local blood pkg update`; run `blood rewrite --to 0.0.24 --from 0.0.23` preview (apply if files appear).
- **Docs/templates/tests:** `AGENTS.md:4,10` (`~/.blood/toolchains/v0.0.23` → `v0.0.24`), `docs/IMPLEMENTATION-NOTES.md:1-5` (and capability/shape notes), `README.md:18,57,68,155,306`, `docs/SPEC.md` target claims, `site/src/pages/index.astro:230`, `site/src/data/status.ts`, `src/cli/tools.blood:142` + version-hint tests (`new_tests:456`, `contract_tests:44,85,114,129,260`, `check_tests:222`), lowering doc comments (`src/cli/lower.blood:3,61,111`), fixture locks. Update `docs/research/magic-and-performance.md:3`/other research notes only where they state the **current project target**; dated 0.0.23 research facts may remain scoped as historical.
- **Acceptance:** repo and generated app pass `blood check && blood test && blood lint` on 0.0.24 with 0 lint findings; do not add `toolchain: "0.0.24"` to generated `package.blood` by default (Blood refuses silent auto-download in CI/agents; RESEARCH lines 149).
- **Kept only as fallback:** 0.0.23 toolchain remains installed; fallback requires explicit doc/API adjustments and misses `http.Config.max_head/max_headers` and `std.log.SpanContext` (RESEARCH lines 1008, 1026).

### DX-01 / D-34 — Route table names only method, path, handler; handler signature lives once
- **Requirement:** A route/channel/stream declaration in `app/routes.blood` names only its method/kind, path and handler. Parameters, result, `needs` and `fails` are written once in the handler function or channel module; `kardio check`, `routes`, `map`, `gen` and lowering read the contract from the handler. Sources: `.planning/ROADMAP.md` Phase 2 criterion 13, `.planning/REQUIREMENTS.md` DX-01, `02-CONTEXT.md` D-34, `docs/SPEC.md` §4.4.
- **Planned syntax (locked by D-34 / SPEC §4.4):**
  ```text
  get "/users/:id" => get_user
  post "/users" => create_user
  channel "/rooms/:room_id" => room
  stream "/orders/:id/events" => order_events
  ```
  Keep `middleware "<name>" { ... }` and `group "/prefix" { ... }` blocks around these declarations (D-06); nesting accumulates path prefixes and middleware order. HTTP and stream handlers resolve to `app/actions/<handler>.blood` containing the single handler function named `<handler>`; channels resolve to `app/channels/<handler>.blood` lifecycle module. Those files carry the full signatures (`fn get_user(id: u64) -> ... needs { ... } fails { ... }`; channel module `State`/events/lifecycle).
- **Legacy `@kardio.*` route/channel/stream signatures in `app/routes.blood`** (`@kardio.<verb>("...") fn ...`, `@kardio.channel(...) fn ...`, `@kardio.stream(...) fn ...`) are a `kardio check` **error (exit 1)** with a stable legacy-signature diagnostic and a ready, verified unified-diff patch that rewrites the entry to arrow syntax and removes the duplicated `fn` signature lines from `app/routes.blood`; keep the handler file untouched and preserve attached group/middleware context. The patch must apply via `diff.apply_unified` and clear on recheck. Frozen JSON schemas stay unchanged unless unavoidable; otherwise bump `schema_version`. `@kardio.job` declarations in `app/jobs/` keep their existing job syntax (DX-01 covers route/channel/stream declarations).
- **Affected patterns/tests:** `parse.blood` (grammar, structs only carry method/kind/path/handler + enclosing middleware/prefix), `lower.blood` (read contracts from handler files; emit no duplicate signature), `analysis.blood` (resolve `parse_handler_signature` from handler/channel module), `checks.blood` (legacy error+patch, unreferenced actions/handlers-without-routes, handler existence), `gen.blood` (`channel "/x" => x`, resource `get/post "/x" => ...`, no signature in routes.blood), `map.blood`/`routes --json`/`sync.blood` (contracts read from handler), `templates.blood` (`ROUTES_BLOOD`, `ROUTES_BLOOD_API`, generated routes), and all parse/check/gen/routes/map/sync/templates/new tests + `site/demo/shop` demo regeneration.
- **Example legacy-shaped current code to replace** (`src/cli/parse.blood:571-603`, `src/cli/gen.blood:834-837`, `src/cli/templates.blood:468-472`, `site/demo/shop/app/routes.blood:1-15`).

### Phase numbering (12-phase roadmap)
- The roadmap now has **12 phases** (`.planning/ROADMAP.md:19-30,262-280`). Old mapping: **old 6 → new 7** (Jobs, Runtime Ops, Dev Loop, and Build), **old 7 → new 9** (Realtime Hub and Broadcasts), **old 8 → new 10** (Automatic Admin Panel), **old 9 → new 12** (Hardening and Ecosystem).
- New scope boundaries for Phase 2 references: **auth/account/session persistence and login screens = Phase 6** (Login and Access Rules); **OTel export/trace propagation = Phase 7**; **full Hub/presence/browser client/reliability = Phase 9**; **admin = Phase 10**; **hardening/OpenAPI/benchmark/publish = Phase 12**; Redis/events/brokers = Phase 8; microservices = Phase 11. Phase 2 still ships sessions/CSRF primitives + `SessionStore.Memory`, `Http.Memory`, crypto/health/telemetry core, minimal in-process Hub and wire-level SSE/WS channels. Phase 2's own scope is unchanged; all references in this file have been updated.

### DOCS-01 corrections — auth screens in the library, per-screen `--eject`
- `.planning/PROJECT.md` Key Decisions and `.planning/REQUIREMENTS.md` AUTH-02, `docs/CLI.md:304-311`, `README.md:169-170`, and root `ROADMAP.md:65` now state that `kardio gen auth` leaves login/access screens in the **library** and writes only app-owned decisions (user model, policy, migration, test, `[auth]` config); `--eject <screen>` moves one screen into the app, security fixes arrive via upgrades, and library routes appear in `kardio routes`/`map`.
- **DOCS-01 auth wording:** `templates/SKILLS.md:25` (`kardio gen auth — app-owned auth scaffolding.`) and `:67` (`... and kardio gen auth scaffolding.`), plus their embedded mirrors `src/cli/templates.blood:151` and `:193`, must be corrected to "login screens served by the library; `--eject <screen>` moves one screen into the app" wording (working tree now has this replacement; land it in DOCS-01 with byte-identical drift).
- `docs/research/magic-and-performance.md` is now linked from `docs/research/README.md`/PROJECT Ideology and supplies the `DX-01` rationale (duplicated signature in the demo shop is the first fact to remove); use it for why the route table carries no signature.

---

## Pattern Assignments

### `package.blood` + `package.lock` + fixture locks + CI action (config/manifest/CI, static)

**Analog:** `package.blood:1-6`, `package.lock:1-24`, `tests/fixtures/verify_app/package.lock:1-14`, `.github/actions/setup-blood/action.yml:1-19`.

**Current CI action version pin** (`.github/actions/setup-blood/action.yml:6-13`):
```yaml
    - shell: bash
      env:
        VERSION: 0.0.23
        SHA256: 22bc7b4896607dfc0d69dab91db54416b94367b81646e77d12054f682866ec9a
      run: |
        archive="$RUNNER_TEMP/blood.tar.gz"
        curl -fsSL --retry 3 -o "$archive" "https://github.com/anomalyco/blood/releases/download/v$VERSION/blood-$VERSION-linux-x86_64.tar.gz"
        echo "$SHA256  $archive" | sha256sum --check
```
Used by `.github/workflows/ci.yml` (`framework` and `recordings` jobs) via `uses: ./.github/actions/setup-blood`. TOOL-01: change `VERSION` to `0.0.24` and `SHA256` to the verified v0.0.24 Linux x86_64 archive checksum (`e17a873659d8efbc8b772a50fdfda5d4caa34918f03d69b7bbc519028aceda94`; RESEARCH line 119), re-verify the actual downloaded archive checksum when upgrading.

**Current manifest** (`package.blood:1-6`):
```blood
Package {
    name: "kardio"
    version: "0.1.0"
    entry: "kardio.cli.main"
    deps: [Dep { name: "toml", source: .Blood }, Dep { name: "diff", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_diff_abi_version", "blood_diff_lines", "blood_diff_patch", "blood_diff_unified", "blood_differ_free", "blood_differ_lines", "blood_differ_new", "blood_differ_unified", "blood_edit_find", "blood_edit_replace"] }]
}
```

**Current lock shape** (`package.lock:1-24`): `Lock { deps: [ LockedDep { name, url, version, ref, commit, hash, path, ... } ] }`, pinned to `refs/tags/v0.0.23` commit `f3fc22cb...`.

**Notes:**
- **TOOL-01 first separate step:** complete the toolchain/lock/CI/docs/test migration to Blood 0.0.24 before runtime implementation (Phase 2 criterion 14). Run `BLOOD_TOOLCHAIN=local blood pkg update` to move `toml`/`diff` locks to v0.0.24 (`41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`); then `blood pkg add http` (or copy the printed lines in RESEARCH lines 187-198); run `blood rewrite --to 0.0.24 --from 0.0.23` preview and apply if files appear.
- Add `Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }` plus the transitive `Grant` rows for `schedule` (`.Clock`), `tls` (`.Fs`), and `tls.io` (`.Fs, .Net`). Do not guess caps — let `blood pkg add http --dry-run` print them (RESEARCH lines 200-202).
- Update `tests/fixtures/verify_app/package.lock:3-12` (`verify`, `test_only: true`) to the v0.0.24 tag/commit in the same change; the fixture `package.blood:1-5` shape stays. Update `.github/actions/setup-blood/action.yml:8-9` (`VERSION`/`SHA256`).
- Keep `package.lock` generated by `blood pkg lock`; never hand-edit hashes.
- Add a single `SUPPORTED_BLOOD_VERSION = "0.0.24"` constant in CLI (see `src/cli/tools.blood:142`) and update `AGENTS.md:4,9-11` (`~/.blood/toolchains/v0.0.24/share/skill/SKILL.md`), `docs/IMPLEMENTATION-NOTES.md:1-5`, `README.md:18,57,68,155,306`, `site/src/pages/index.astro:230`, templates, and version-hint tests in lockstep (RESEARCH Wave 0 lines 1070-1079). Acceptance: `blood check && blood test && blood lint` on 0.0.24 with 0 lint findings.

---

### `tests/fixtures/app_workspace/` (new test fixture, test/file-I/O)

**Analog:** `tests/fixtures/verify_app/` (minimal package + committed `package.lock`) and `site/demo/shop/` (tracked generated app layout: `package.blood:1-5`, `kardio.toml:1-120`, `app/generated/routes.blood:1-20`).

**Fixture skeleton** (`tests/fixtures/verify_app/package.blood:1-5`):
```blood
Package {
    name: "verify_app"
    version: "0.1.0"
    test_deps: [Dep { name: "verify", source: .Blood }]
}
```

**Notes:**
- Per RESEARCH Pitfall 10/A1, Blood `.Path` deps require a workspace member, refuse symlinks, and want one root `package.lock`. Build a temp/committed workspace fixture containing a **real copy** of the `kardio` package plus a generated app; do not symlink.
- Runner pattern: `(cd <workspace>/<app> && blood check && blood test && blood lint)` plus `kardio check --json && kardio test --changed --json` (VALIDATION lines 69-70).
- Reuse the `TempDir.with_prefix` pattern from `src/cli/check_tests.blood:111-115` / `src/cli/gen_tests.blood:540-543` for tests that create per-test fixture apps.

---

### `src/types.blood` (model/error types, transform)

**Analog:** self.

**Existing error/wrapper style** (`src/types.blood:3-26`):
```blood
/// Request input failed validation.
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

/// Successful creation result, equivalent to HTTP 201 with a body.
@derive(Copy, Show, Eq)
pub struct Created<T> {
    pub value: T,
}
```

**Refined type + payload pattern** (`src/types.blood:35-44`):
```blood
/// A validated email address. Constructing `Email(raw)` directly traps when
/// the rule fails; untrusted input goes through `parse_email` instead.
pub type Email = str where has_at(self) && self.len() >= 5

/// Wire payload for creating a user.
@derive(Show, Eq)
pub struct NewUser {
    pub email: str,
    pub name: Option<str>,
}
```

**Notes:**
- Extend with Phase 2 value types (`NotFound`, `Unauthorized`, `Forbidden`, `Conflict`, `RateLimited`, `Json<T>`, `Html`, `Sse<Event>`, `ChannelOutcome`, etc.) in the same named-error / wrapper style with `@derive(Show, Eq)`; add `std.Json` where they cross the wire. Keep `ValidationError` field shape stable for Phase 3 multi-error extension.
- Add response/error/problem wrapper types here or in `src/http/*.blood`; generated adapters and `Http.Memory` typed helpers both consume them.
- `Created<T>` already exists and is the 201 wrapper (HTTP-04); do not duplicate.
- Blood 0.0.24: refined `str` `.check()` is refused; validation must go through parse boundaries (see `extract.blood` below).

---

### `src/effects.blood` (service/layer, CRUD/state)

**Analog:** self.

**Service boundary** (`src/effects.blood:3-8`):
```blood
/// Persistence boundary. Swap with `Db.Memory` in tests or a SQL layer in production.
pub service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    fn get_user(id: u64) -> User fails { DbError }
    fn user_count() -> u64
}
```

**Stateful deterministic layer** (`src/effects.blood:26-40`):
```blood
/// In-memory `Db` layer for deterministic tests and local prototypes.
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
```
`new_db_state()` wraps `std.sync.Mutex.new(DbState { ... })` (`src/effects.blood:15-17`).

**Notes:**
- HTTP-08: worker-reachable contracts must be `shareable service` and their layers may `needs` only shareable services or `std.tasks.Tasks`; state must be `Shareable + Portable` (`Shared<Mutex<T>>`/`Mutex`/`Atomic`/`Channel`; see `concurrency.blood:8-15` and `blood guide concurrency`). Keep the seed `Db`/`Queue` compiling; upgrade/extend them to shareable contracts without breaking `src/actions_tests.blood` / `src/effects_tests.blood`.
- `std.sys.Env` and `std.sys.Process` are not shareable; read config/secrets at startup and wrap in layer state. `ToolRunner.Live` (`src/cli/tools.blood:33-48`) is a good adapter pattern but cannot be a worker-reachable service.
- `Mutex` is linear and `layer` `let`-state release is handled by `provide`; follow `blood guide effects` lines on `Shared`/`Mutex` release and `defer` rules.

---

### `src/http/routes.blood` (shareable service, request-response)

**Analog:** `src/effects.blood:3-8,26-40` (service + layer) and `src/cli/lower.blood:64-109` (generated route table).

**Generated route table today** (`src/cli/lower.blood:101-108`; also `site/demo/shop/app/generated/routes.blood:1-20`):
```blood
@derive(Show, Eq)
pub struct GeneratedRoute {
    pub method: str,
    pub path: str,
    pub handler: str,
    pub middleware: Vec<str>,
}

pub fn route_table() -> Vec<GeneratedRoute> {
    [
        GeneratedRoute { method: "GET", path: "/", handler: "index", middleware: [] },
        ...
    ]
}
```

**Proposed service shape (RESEARCH lines 370-378, `[ASSUMED]`):**
```text
shareable service kardio.Routes {
    fn register(mut table: kardio.RouteTable) fails { kardio.RouteError }
    fn handle(meta: kardio.RequestMeta, req: kardio.Request, body: kardio.BodyState) -> kardio.HttpOutcome
}
```

**Notes:**
- DX-01: `app/routes.blood` entries name only method/kind, path and handler (`get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`); the route's params/result/`needs`/`fails` come from the handler function/channel module. `kardio.Routes` metadata is resolved at check/lowering time from those signatures, never duplicated in generated route tables.
- Generated `app/generated/routes.blood` becomes the plain-Blood layer implementing this service; `kardio.HttpExchange.routes` registers generated specs plus built-in health routes.
- Lower `:name` params to `pkg/http` `{name}` / `*catch-all` pattern syntax; validate conflicts (`Duplicate`, `AmbiguousParam`, `InvalidPattern`, `DuplicateRouteId`) at `check` time so runtime `RouteConflict` is not the first failure (RESEARCH lines 380, 646-649).
- Keep `pkg/http` types private behind `kardio.Request`/`Response`/`HttpOutcome` wrappers; generated apps should depend only on `kardio` (RESEARCH Pattern 1).

---

### `src/http/exchange.blood` (adapter/layer, request-response)

**Analog:** `src/cli/tools.blood:21-48` (service + Live adapter over an external API) and `src/effects.blood:26-40` (stateful layer).

**Adapter-layer pattern** (`src/cli/tools.blood:21-48`):
```blood
/// Subprocess boundary: every external tool (`blood`, `git`) runs through
/// this service so tests can swap in `ToolRunner.Fake`.
pub service ToolRunner {
    fn run(root: str, program: str, args: Vec<str>) -> ToolOutput fails { std.sys.IoError }
}

/// Live tool runner over `std.sys.Process` (captured streams, no shell).
pub layer ToolRunner.Live: ToolRunner needs { std.sys.Process } {
    fn run(root: str, program: str, args: Vec<str>) -> ToolOutput fails { std.sys.IoError } {
        let cmd = std.sys.command(program)
        ...
    }
}
```

**Notes:**
- Implement `kardio.HttpExchange` as a non-shareable per-shard `layer: http.Exchange` provided inside each shard task (`provide { Exchange = kardio.HttpExchange(...), ... }`), translating `kardio.HttpOutcome` → `http.Outcome` (`Reply`/`Sse`/`Upgrade`/`Abort`) and `http.Request`/`RequestMeta` → `kardio.Request`/`kardio.RequestMeta` (RESEARCH Pattern 2 lines 396-401).
- `routes(b: http.RouterBuilder)` adds generated routes + built-in `/health/live`/`/health/ready`; `check_head` does Host/Origin/trusted-proxy/request-ID validation and early rejection; `on_send`/`on_close` commit session/cookies and cancel request/connection scopes.
- `pkg/http` 0.0.24 verified names: `http.Exchange` ops `routes/check_head/handle/on_send/pull/pipe_chunk/on_upgrade/on_close`; `Outcome` variants `Reply/Pull/Sse/Pipe/Upgrade/Abort`; `ExchangeHeadVerdict.Proceed/ProceedNoContinue/Reply` (RESEARCH lines 778-792).
- `Outcome.Upgrade` from `WorkerHandler` is answered `501`; keep WebSocket handshake on the reactor exchange (RESEARCH Pitfall 5 / Pattern 5).
- `pkg/http` `Exchange` is non-shareable and single-reactor-owned; never put it in shared state.

---

### `src/http/runtime.blood` (runtime service, request-response/batch)

**Analog:** `src/effects.blood:26-54` (state + layer) and `src/cli/tools.blood:33-48` (host-backed adapter); no existing server runtime.

**Deterministic state pattern** (`src/effects.blood:27-39`, reused by memory layers):
```blood
pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()

    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError } {
        ...
        state.with { mut s => ... }
    }
}
```

**Notes:**
- Fixed logical-core reactors (SO_REUSEPORT) via per-shard `http.BoundServer.bind(ServerConfig { reuseport: true, ... })`; bounded `PoolTasks` worker broker with shared `http.OffloadGate`; global `workers = "auto" | N` sizes only the handler pool (D-23; RESEARCH Pattern 2 lines 384-401).
- Request/connection `CancelSource` registry keyed by shard/conn/request; `Exchange.on_close` cancels; workers enter scopes using `scope`/`fork`/`with_timeout`/`CancelToken` only (never raw `std.tasks.Tasks` lifecycle ops in 0.0.24; RESEARCH lines 134-135, Pitfall 6).
- Drain: single signal watcher flips health readiness false, shuts down `ServerHandle`s, signals SSE/WS close/reconnect, force-closes at `drain_ms` (D-22).
- Overload: `OffloadGate.try_acquire` → `http.Overloaded`/`write_overloaded_503` with `Retry-After`; `max_conns`, `max_in_flight`, `drain_ms` are server controls.
- Test only deterministic broker/gate logic with `provide { std.tasks.Tasks.Deterministic }` under `--engine vm`; leave real socket/SO_REUSEPORT smoke as the manual verification in `02-VALIDATION.md:85-88`.

---

### `src/http/extract.blood` (extractor/parser, transform)

**Analog:** `src/validation.blood:3-13` (validating parse boundary returning typed error) and `src/cli/parse.blood:114-121` (small guarded scanning helpers).

**Parse boundary** (`src/validation.blood:3-13`):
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

**Guarded `find` helper** (`src/cli/parse.blood:114-121`):
```blood
priv fn decl_find_or(s: str, needle: str, fallback: u64) -> u64 {
    let pos = try {
        s.find(needle)?
    } catch {
        NotFound { .. } => fallback,
    }
    pos
}
```

**Notes:**
- D-01/D-02: extract named typed path params, `kardio.Json<T>` bodies, `kardio.Query<T>`/`Headers<T>`/`Cookies<T>`, explicit `session: kardio.Session`, and opt-in raw `view [u8]`/`view str`; no ambient request bag.
- Body decoding uses `std.json.decode_bytes<T>` inside `try`; catch `std.json.Bad { field, expected, found, at }` and map to `kardio.ValidationError`/422, never trap. Never call refined `Email.check(s)` (0.0.24 `unsupported_type`) or unguarded `Email(raw)`.
- 0.0.24 borrow rules: clone/own values before storing/returning; borrowed views live only for the handler call; use `.view_of_mut()` only on owned mutable buffers (RESEARCH lines 133, 615-619).
- Known gap: `pkg/http` has no public zero-copy `view str` accessor for headers/params (`Request.header`/`param` return owned `str`); document raw `view [u8]` as true zero-copy and `view str` as borrow-of-temporary (RESEARCH lines 434, 598-601).

---

### `src/http/negotiation.blood` (utility, transform)

**Analog:** `src/cli/parse.blood:114-121` (pure helper style) + `src/cli/output.blood:290-362` (render/order helpers); no Accept parser exists.

**Notes:**
- Implement a small pure `Accept` parser (media ranges, q-values, wildcards) + JSON/HTML/Markdown renderers + `406 problem+json` with `Vary: Accept`; unit-test it (RESEARCH line 437, Pitfall 12).
- Default representation follows declared return kind (data/API → JSON; fullstack view → HTML); use a minimal `kardio.Html` marker instead of `str` heuristics (D-04; RESEARCH lines 435, 970-972).
- Problem bodies use `std.json` `@std.Json(flatten: true)` extension body over `http.ProblemDetails`; use `http.Response.problem_json` and `ProblemPolicy` to match RFC 9457 and prod/test redaction (RESEARCH lines 436-438, 567, 604).
- Keep deterministic ordering/rendering discipline from `src/cli/output.blood:325-362`.

---

### `src/http/middleware.blood` (middleware/service, request-response)

**Analog:** `src/effects.blood:3-8` (service contract) + `src/actions.blood:7-15` (explicit `needs`/`fails` signature).

**Handler signature style** (`src/actions.blood:7-15`):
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
- D-06/D-07: `kardio.Next` continuation contract; generated static continuation functions per `(route, middleware index)` that can short-circuit with a response or call `next.run(req)` for before/after behavior (RESEARCH lines 414-428).
- Middleware modules live at `app/middleware/<name>.blood`; each declares its own `needs`/`fails`; `kardio check` rejects unresolved/misplaced middleware.
- Built-in middleware (request ID/trace, Host/Origin/trusted-proxy, security headers/CSP nonce, session/CSRF, CORS) are kardio layers/functions. Order: request ID → Host/Origin/proxy → security headers → session/CSRF → rate limit hook → handler; after-step may inspect response before commit (RESEARCH lines 533-534).
- Middleware blocks wrap channel/SSE handshake at HTTP time and are not rerun per socket event (D-08).
- CORS uses `http.CorsConfig`/`cors_preflight`/`apply_cors` fail-closed helpers (RESEARCH line 566).

---

### `src/http/session.blood` (service, CRUD/state)

**Analog:** `src/effects.blood:3-54` (`Db` service + `Db.Memory`).

**Service + memory layer** (`src/effects.blood:3-8,26-40`):
```blood
pub service Db {
    fn insert_user(body: NewUser) -> User fails { ValidationError, DbError }
    ...
}
...
pub layer Db.Memory: Db {
    let state: std.sync.Mutex<DbState> = new_db_state()
    ...
}
```

**Notes:**
- D-09/D-10: `shareable service kardio.SessionStore` with `SessionStore.Memory` deterministic layer (`Shared<Mutex<...>>`/`Mutex`); opaque signed session-ID cookie via `kardio.Crypto`; `HttpOnly`/`Secure`/`SameSite` from `http.CookieOptions` defaults plus explicit config (RESEARCH lines 446-447, 629-631).
- `kardio.Session` is an explicit handler parameter + `needs { kardio.SessionStore }`; get/set/delete/flash/rotate/revoke + CSRF token access; commit `Set-Cookie` at response boundary; lazy anonymous sessions only on first write/token request; no ambient current session.
- CSRF token: per-session CSPRNG ≥128 bits, form field or `X-CSRF-Token`, `std.crypto.ct_eq` compare, `Origin`/`Sec-Fetch-Site` on unsafe cookie-authenticated methods; bearer/stateless routes exempt (D-11).
- Tests: `Clock.Fixed`, `Random.Fixed`/`Crypto.Memory`, `Http.Memory`; beware `Secure` cookies on an `http://` memory host — model test host as HTTPS or explicit jar policy (RESEARCH A10, Pitfall 9).
- Phase scope: Phase 2 ships the primitives + `SessionStore.Memory`; the persistent DB-backed session store, account lifecycle/session listing and auth screens land in **Phase 6 (Login and Access Rules)**, where `kardio gen auth` serves screens from the library and `--eject <screen>` moves one screen into the app.

---

### `src/http/crypto.blood` (service, transform)

**Analog:** `src/effects.blood:27-54` (stateful layer) + `src/cli/codegen.blood:124-127` (existing `std.crypto` usage).

**Hash helper pattern** (`src/cli/codegen.blood:124-127`):
```blood
/// Lowercase hex SHA-256 digest of `content` (64 chars).
pub fn sha256_hex(content: str) -> str {
    std.enc.hex_32(std.crypto.sha256(std.bytes.of_str(content)))
}
```

**Notes:**
- D-28/CRYPTO-01: `shareable service kardio.Crypto` adapter over verified `std.crypto` (`argon2id`, `aes_gcm_seal/open`, `chacha20_poly1305_*`, `hmac_sha256`, `hkdf_sha256_*`, `sha256`, `ct_eq`, `Secret`/`Wipe`); no custom crypto (RESEARCH lines 834-849).
- Key material lives in layer state, never exposed; OWASP Argon2id preset (≥19 MiB, t=2, p=1; do **not** default to `rfc9106_first()` = 2 GiB); CSPRNG tokens ≥128 bits; AEAD nonce/key-ID envelope; constant-time compares; `Crypto.Memory` fixed key + seedable deterministic CSPRNG test layer only (D-30).
- Secrets from `kardio.toml` `env:VAR`/`file:/path` refs resolved once at bootstrap into the Crypto layer; literal secrets rejected; redact from logs/errors; dev ephemeral key warning; prod missing/placeholder fails preflight (D-29).
- `std.crypto`/TLS remain marked unaudited pre-alpha in docs.

---

### `src/http/telemetry.blood` (service, event-driven)

**Analog:** `src/effects.blood:3-8,26-54` (service/layer) + `src/cli/diagnostics.blood:46-63` (JSON-result struct style).

**Structured result style** (`src/cli/diagnostics.blood:46-63`):
```blood
/// One schema-versioned check diagnostic (`schemas/check.schema.json`).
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
    @std.Json(omit_empty)
    pub patch: Option<Patch>,
}
```

**Notes:**
- D-24/OBS-01: `shareable service kardio.Telemetry` with typed events/spans/counters, deterministic JSON/pretty sinks, request/trace IDs, redaction allowlist at source; runtime auto-emits request lifecycle events without handler `needs`; custom telemetry requires explicit `needs { kardio.Telemetry }`.
- Redact cookies, Authorization, tokens, passwords, secrets; clone/sanitize `view str` fields into owned strings before enqueue because `std.log.Field` borrows (RESEARCH Pitfall 15).
- D-25: generate external request ID (CSPRNG/hex), echo `X-Request-ID`; accept inbound `X-Request-ID`/`traceparent` only from configured proxy CIDRs/profile opt-in; sanitize; use 0.0.24 `std.log.SpanContext.parse_traceparent([u8])`, `TraceId`/`SpanId` (`from_u64s`/`from_bytes`/`from_hex`), `SpanContext.child`.
- Deterministic `Telemetry.Memory` sink for tests; dev/prod/test profile sanitization per D-05. OTLP export and cross-surface trace propagation are **Phase 7** (`OBS-02`), plugging into this same service contract.

---

### `src/http/health.blood` (service/routes, request-response)

**Analog:** `src/effects.blood:3-8` (service) + `src/cli/lower.blood:64-109` (route table) + `templates.blood:260-271` (health route declaration).

**Template route pattern** — current analog is `src/cli/templates.blood:260-271` (`@kardio.get("/health")` + `fn health() -> Health` in `app/routes.blood`). **DX-01 changes this** to route-only declarations:
```text
/// Fullstack route declarations (unloaded target surface) after DX-01:
get "/health" => health
get "/" => index
```
Handler signatures live once in `app/actions/health.blood` (`pub fn health() -> app.Health`) and `app/actions/index.blood` (`pub fn index() -> str`); do not repeat them in `app/routes.blood`.

**Notes:**
- D-21/HEALTH-01: auto-register built-in `/health/live` (no deps, 200 while serving) and `/health/ready` (200/503, `Cache-Control: no-store`, flips 503 while draining); list in `kardio routes --json` with built-in marker; `kardio check` rejects duplicate user declarations.
- `kardio.Health` typed check registry: later layers register checks with timeouts; memory tests inject failing/delayed checks; unregistered dependencies do not affect readiness; detailed diagnostics require explicit opt-in protection.
- Ready status combines drain flag + registered checks; pair drain flip with runtime signal handling (D-22).

---

### `src/http/hub.blood` (shareable service, pub-sub)

**Analog:** `src/effects.blood:3-54` (`Db`/`Queue` service + `Db.Memory` `Mutex` state).

**Notes:**
- D-17: minimal `shareable service kardio.Hub` with typed topic subscribe/unsubscribe/broadcast + deterministic in-process `Hub.Memory` (`Shared<Mutex<...>>`, bounded per-subscription queues, topic/connection caps, FIFO delivery, serialize-before-enqueue; no ambient server handle).
- Topic keys generated/typed from `channel`/`stream` route declarations (`channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`; DX-01) path+params and exported for handlers/jobs; `kardio check` validates broadcast/subscription keys against declared routes (D-17).
- Channel broadcasts only via explicit `needs { kardio.Hub }`; Phase 2 has no presence/authz/reliability/outbox/browser client (**full Hub is Phase 9**; D-14/D-17).
- Multi-shard SSE bridge must be Hub-backed, not `http.SseHub.Memory` (single-reactor owned; RESEARCH Pattern 5/Hub, A3, Open Question 3). Keep `http.SseHub` signatures from pkg.sig in mind (`subscribe`, `unsubscribe`, `publish`, `push_to`, `drain_pending`, `claim_reactor`, `release_reactor` — RESEARCH lines 6580-6591).

---

### `src/http/realtime.blood` (runtime/adapter, event-driven)

**Analog:** `src/cli/tools.blood:21-48` (external-resource adapter layer) + `src/effects.blood:26-54` (state); no existing WebSocket/SSE runtime.

**Notes:**
- D-13..D-16, RT-01..RT-03: channel modules at `app/channels/<name>.blood` with `State`, `ClientEvent`/`ServerEvent` `@derive(std.Json)`, and explicit `connect`/`handle_event`/`disconnect` lifecycle functions (RESEARCH lines 455-473). `app/routes.blood` only carries `channel "/rooms/:room_id" => room` / `stream "/orders/:id/events" => order_events` (DX-01); the lifecycle `needs`/`fails` and event/state types are declared once in the channel module.
- DX-01 legacy handling: `@kardio.channel(...)`/`@kardio.stream(...)` with embedded `fn ... -> ...` signatures in `app/routes.blood` are `kardio check` errors with ready patches that rewrite to `channel`/`stream` arrow declarations and delete the duplicate signature lines (keep the module signature).
- WebSocket handshake on reactor Exchange using `http.websocket_accept_key`, `http.write_websocket_upgrade`/`write_upgrade_response`, header/version/Origin/Host/middleware checks; accepted `Outcome.Upgrade`; `Exchange.on_upgrade` consumes `DetachedConn` for a dedicated realtime multiplexer (never hold request workers; RESEARCH lines 474-477, 606).
- Frame codecs: `http.ws_decode_frame(rx, max_payload)` / `http.ws_encode_frame`; enforce mask/fragment/control/UTF-8/message caps; bounded outbound queues, heartbeats, slow-consumer close; per-connection `CancelSource`/scope; drain sends typed draining close/reconnect and force-closes at deadline.
- SSE descriptors: `kardio.Sse.subscribe(topic, filter)` + optional initial/snapshot, metadata `id`/`event`/`retry`; `last_event_id` param; runtime maps to `http.Outcome.Sse { head: http.ResponseHead.sse(), config: http.SseConfig { max_queue_bytes, heartbeat_ms, write_timeout_ms }, flight }`; explicit positive `heartbeat_ms` because pkg/http default `0` disables heartbeats (RESEARCH lines 478-479).
- Channel `fails` map to stable codes and deterministic close codes: auth/policy → 1008, validation → 4400, internal → 1011; error event then close for connect/disconnect; handle_event keeps socket unless fatal classification (D-15).
- `Http.Memory` single-shot `TestServer`/`call_exchange` uses `SseHub.None` and does not exercise live SSE/on_close; cover descriptors/adapter with deterministic in-memory transport tests (RESEARCH Pitfall 5, A9).
- Blood 0.0.24: use `scope`/`fork`/`with_timeout`/`CancelSource`/`CancelToken` (not raw `Tasks` lifecycle), and `std.sys.Poll` for the multiplexer.

---

### `src/http/upload.blood` (parser/service, file-I/O/streaming)

**Analog:** `src/cli/parse.blood:606-624` (line/brace scanner over text) + `src/effects.blood:26-54` (stateful store service); no multipart parser exists.

**Scanner state style** (`src/cli/parse.blood:606-624` excerpt):
```blood
priv fn decl_scan_declarations(file: str, text: str) -> DeclScan fails { CliError } {
    let scan = DeclScan { routes: [], channels: [], streams: [], jobs: [] }
    let pending_kind = ""
    ...
    let line_no: u64 = 0
    for raw_line in text.lines() {
        line_no += 1
        let trimmed = raw_line.trim()
```

**Notes:**
- D-19/D-26: body plans Buffer/Spool/Pipe/Worker thresholds with total caps and temp cleanup; multipart parsing over bounded body slices/streams with part count/size/MIME/magic checks, disconnect cancellation and cleanup on all exits (`defer`/`errdefer`; `blood guide effects`).
- `pkg/http` 0.0.24 has no multipart parser and `CompletedBody.Spooled` is not produced; build `BodyStore`/spool cleanup above buffered Exchange bodies and document the upstream gap in `IMPLEMENTATION-NOTES` (RESEARCH Pitfall 5, A8).
- Lazy spool must have `max_bytes`; never unbounded; temp names under configured root/MemFs for deterministic tests (MemFs `provide`).
- Return typed errors (e.g. `ValidationError`/size error mapping) rather than traps; use guarded byte scanning (no unchecked `v[i]`).

---

### `src/http/assets.blood` (service/loader, file-I/O/transform)

**Analog:** `src/cli/manifest.blood:18-31` (JSON manifest loader + config error mapping) + `src/cli/codegen.blood:124-127` (sha256 hex).

**Manifest loader** (`src/cli/manifest.blood:18-31`):
```blood
/// Load `.kardio/generated.json` under `root`. An absent manifest returns an
/// empty version-1 manifest; malformed JSON fails `kardio::config::invalid`.
pub fn load_manifest(root: str) -> GeneratedManifest needs { std.sys.Fs } fails { CliError, std.sys.IoError } {
    let path = mf_manifest_path(root)
    if !std.sys.Fs.exists(path)? {
        return GeneratedManifest { schema_version: "1", files: [] }
    }
    let text = try { std.sys.Fs.read_text(path)? } catch {
        std.Malformed { .. } => fail mf_invalid_error(),
        _ => ?,
    }
    let manifest = try { std.json.decode<GeneratedManifest>(text)? } catch {
        std.json.Bad { .. } => fail mf_invalid_error(),
    }
    manifest
}
```

**Notes:**
- D-26/D-27: Phase 2 loads an embedded/provided asset manifest matching `schemas/assets.schema.json` (logical path → fingerprinted URL, content hash, size, MIME, SRI, precompressed variants); never scans directories per request. Phase 5 owns asset build/fingerprinting.
- Static serving uses `http.open_static_file`/`serve_file`/`FileOptions` (`SymlinkPolicy`, conditional/Range helpers `file_etag`, `check_conditions`, `parse_byte_range`, `StaticReply`); only manifest paths; deny traversal/outside-root symlinks; identity Range; precompressed only for full GET with `Vary`/ETag variant (RESEARCH lines 564, 995-997, 1108).
- Path handling uses `std.path` plus `safe_join` pattern from `src/cli/project.blood:210-237` for manifest keys if filesystem mapping is needed.

---

### `src/cli/parse.blood` (parser, transform)

**Analog:** self.

**Current declaration structs — legacy shape to replace under DX-01** (`src/cli/parse.blood:22-54`):
```blood
/// A parsed `@kardio.<method>` route declaration.
@derive(Show, Eq)
pub struct RouteDecl {
    pub method: str,
    pub path: str,
    pub handler: str,
    pub file: str,
    pub line: u64,
    pub input_type: Option<str>,
    pub output_type: Option<str>,
    pub middleware: Vec<str>,
}

/// A parsed `@kardio.channel` declaration.
@derive(Show, Eq)
pub struct ChannelDecl {
    pub path: str,
    pub handler: str,
    pub file: str,
    pub line: u64,
    pub event_type: Option<str>,
    pub middleware: Vec<str>,
}

/// A parsed `@kardio.stream` declaration.
@derive(Show, Eq)
pub struct StreamDecl {
    pub path: str,
    pub handler: str,
    pub file: str,
    pub line: u64,
    pub event_type: Option<str>,
}
```

**DX-01 target declaration grammar** (planned; lock exact grammar in CONTEXT/SPEC §4.4):
```text
get "/users/:id" => get_user
post "/users" => create_user
channel "/rooms/:room_id" => room
stream "/orders/:id/events" => order_events

middleware "auth" {
  group "/admin" {
    get "/users/:id" => get_user
  }
}
```
`RouteDecl`/`ChannelDecl`/`StreamDecl` carry only method/kind, path, handler, file/line, group prefix, and enclosing middleware (order preserved). Handler parameters, result, `needs` and `fails` are **not** parsed from `app/routes.blood`; the old `input_type`/`output_type`/`event_type` fields belong to resolved `analysis.blood` metadata, read from `parse_handler_signature` on the action function or channel module. Keep `@kardio.job` parsing in `app/jobs/` unchanged.

**Middleware nesting today** (`src/cli/parse.blood:753-790`):
```blood
        if trimmed.starts_with("middleware") {
            ...
            let mw_name = match decl_first_quoted(trimmed) {
                .Some(m) => m,
                .None => fail decl_parse_error(file, line_no, "middleware declaration requires a quoted name"),
            }
            mw_stack.push(mw_current.clone())
            mw_current.push(mw_name.clone())
            pending_kind = ""
            continue
        }
        if trimmed == "}" {
            ...
            if !mw_stack.is_empty() {
                let top_idx = mw_stack.len() - 1
                let restored = mw_stack.get_cloned(top_idx) ?? []
                mw_stack = mw_stack.slice(0, top_idx)
                mw_current = restored.clone()
            }
            continue
        }
```

**Route/channel/stream capture today** (`src/cli/parse.blood:897-926`): `decl_first_param_type(args)` only captures the first param type; `StreamDecl` does not receive `mw_current`; `ChannelDecl` gets `mw_current`; `RouteDecl` gets `mw_current`. **DX-01 removes this signature capture from `app/routes.blood` entirely** — only handler references remain in the route table.

**Notes:**
- DX-01: replace `@kardio.<method>("...")` + following `fn` signature parsing with arrow declarations `get/post/put/patch/delete/head/options "/path" => handler`, `channel "/path" => handler`, `stream "/path" => handler`. `RouteDecl`/`ChannelDecl`/`StreamDecl` drop the duplicated `input_type`/`output_type`/`event_type` fields; those are resolved once from handler/channel modules in `analysis.blood`.
- DX-01 legacy path: `@kardio.get/post/...`, `@kardio.channel`, `@kardio.stream` declarations that embed `fn ... -> ...` signatures in `app/routes.blood` parse as legacy and produce a `kardio check` error with a ready verified patch that rewrites to arrow syntax and removes the duplicated `fn` signature lines from `app/routes.blood` (handler file unchanged). Keep the legacy detector narrow to route/channel/stream declarations; do not silently accept them.
- Extend `DeclScan` with a `group "/prefix"` stack parallel to `mw_stack`; accumulated prefixes + middleware in declaration order outer→inner (D-06). Preserve declaration order in vectors; do not sort declarations. `middleware "<name>" { ... }` and `group "/prefix" { ... }` blocks remain.
- Parse only method/kind/path/handler + enclosing group/middleware from `app/routes.blood` (RESEARCH lines 409-412, 430-438). Error mappings live in group-level mapping blocks in `routes.blood` (never fields on route entries, preserving DX-01; D-03); route/group policy or limit overrides are group-level blocks, never fields on route entries. Capture full parameters/results/`needs`/`fails`, channel `State`/`ClientEvent`/`ServerEvent`/lifecycle and stream signatures from their modules via `parse_handler_signature`/module parsing, not from routes.blood.
- Normalize/validate `:param` → `{param}` and wildcard syntax for `pkg/http` `RouterBuilder` (verified rules: `{param}` one per segment, inline affixes, terminal `*catch-all`; RESEARCH lines 380, 412, 645-649).
- Update `parse_tests.blood`: replace all `@kardio.*` route/channel/stream examples with arrow syntax; rewrite sorted-middleware expectations (`parse_tests:118-146`) to declaration order; add group nesting, prefix accumulation, stream middleware, handler-lookup/legacy error + patch assertions. Full params/result/needs/fails now come from `parse_handler_signature` fixtures in handler files, not routes.blood.
- `parse_handler_signature` (`src/cli/parse.blood:1228-1331`) remains the handler-module signature parser reused by `analysis.blood`; extend it for channel lifecycle functions/state metadata and custom error maps as needed.

---

### `src/cli/lower.blood` (codegen/lowerer, transform)

**Analog:** self.

**Order-destroying helper to change** (`src/cli/lower.blood:32-36`):
```blood
priv fn lower_sorted_names(names: Vec<str>) -> Vec<str> {
    let sorted = names.clone()
    sorted.sort()
    sorted
}
```

**Route entry today** (`src/cli/lower.blood:38-59`):
```blood
priv fn lower_route_entry(method: str, path: str, handler: str, middleware: Vec<str>) -> str {
    let out = "GeneratedRoute { method: \""
    ...
    let sorted_mw = lower_sorted_names(middleware)
    let first = true
    for m in sorted_mw {
        ...
    }
    out.push("] }")
    out
}
```

**Routes lowering shape** (`src/cli/lower.blood:64-109`): loops routes/channels/streams, pushes `lower_route_entry(...)`, sorts entries by `(path, method, handler)`; streams call `lower_route_entry("STREAM", s.path, s.handler, [])` (line 84) — drops stream middleware. `lower_models` (lines 6-24) and `lower_jobs` (lines 115-161) emit sorted declarations and plain Blood `needs`/`fails` rows.

**Notes:**
- DX-01: lowering receives route declarations that carry only method/kind, path and handler (+ prefix/middleware); resolve the handler contract from the handler function/channel module signature (through `analysis`/handler metadata) and emit dispatch/extractor adapters from that single source. Never copy a parameter/result/`needs`/`fails` signature from `app/routes.blood` into generated route tables. Any legacy `@kardio.*` signature input reaching lowering should fail `kardio check` with the ready rewrite patch before codegen.
- Preserve middleware declaration order (never sort middleware); preserve group prefix accumulation in lowered `path`; add stream middleware to `lower_route_entry`.
- Emit richer generated routes (RESEARCH lines 403-438): `kardio.Routes` layer/route ids, dispatch/extractor functions, middleware chains, route kinds (`Reply`/`Sse`/`Upgrade`), body plans/limits, error mappings, built-in health route metadata, typed topic constructors, channel adapters, plus new `app/generated/server.blood` and `app/generated/http_helpers.blood`.
- Translate declared path params to `pkg/http` pattern syntax; validate/emit diagnostics for duplicate/ambiguous routes at check time.
- Keep generated output plain Blood (no `@kardio.*`), header comment style from `lower_models:9` / `lower_routes:101`.
- Sorting is still fine for generated declarations like models/jobs (existing tests `parse_tests:148-167` expect sorted needs/fails rows), but **never** for middleware/groups/route declaration order.
- Wave 0 dependency: lowering must target Blood 0.0.24 ownership/borrow rules and compile under `blood check` on 0.0.24.

---

### `src/cli/analysis.blood` (analyzer, transform)

**Analog:** self.

**Info structs** (`src/cli/analysis.blood:3-39`): `RouteInfo` (method/path/handler/file/input_type/output_type/needs/fails/tables/jobs/middleware), `ChannelInfo` (path/handler/file/event_type/needs/fails/middleware — internal-only middleware), `StreamInfo` (path/handler/file/event_type).

**Order bug to fix** (`src/cli/analysis.blood:527,567`):
```blood
let middleware = sorted_strings(d.middleware.clone())
```
(appears in both route and channel loops). Streams are copied at lines 595-607 without middleware/needs/fails.

**Notes:**
- DX-01: resolve each route/channel/stream handler contract from the handler module (`app/actions/<handler>.blood` or `app/channels/<name>.blood`), not from `app/routes.blood`. `RouteInfo`/`ChannelInfo`/`StreamInfo` carry the resolved input/output/needs/fails (which `map --json`/`routes --json` continue to report); missing handler files and duplicate handler signatures in routes.blood produce diagnostics. Channel lifecycle functions/types come from the channel module.
- Preserve declaration order for middleware/groups; prepend group prefixes to paths; capture stream middleware; include built-in health routes with built-in marker; include channel lifecycle/model-spec metadata and generated topic keys (CONTEXT canonical refs lines 120-124; RESEARCH lines 411-412).
- `analyze_project` reads routes/models/jobs from `walk_project_files`-style listing; add `app/middleware/*.blood` and `app/channels/*.blood` discovery; update route parsing to the DX-01 arrow grammar and validator.
- `load_compiler_data` (lines 679-718) degrades to `.None` when `blood` fails — keep that tolerance.
- Consumers (`map.blood`, `routes` builder in `map.blood`, `sync.blood`, `testcmd.blood`) rely on graph ordering; changing ordering must be mirrored in tests (`map_tests`, `routes_tests`, `sync_tests`).

---

### `src/cli/checks.blood` (checker/service, transform)

**Analog:** self.

**Diagnostic helper** (`src/cli/checks.blood:10-33`):
```blood
priv fn ck_diag(code: str, message: str, file: str, line: u64, contract: Option<Contract>, hint: Option<str>) -> Diagnostic {
    Diagnostic {
        code: code.clone(),
        severity: .Error,
        message: message.clone(),
        file: file.clone(),
        line: if line == 0 { 1 } else { line },
        column: 1,
        symbol: .None,
        contract: contract.clone(),
        hint: hint.clone(),
        patch: .None,
    }
}

priv fn ck_contract(kind: ContractKind, expected: Vec<str>, found: Vec<str>, missing: Vec<str>, unexpected: Vec<str>) -> Contract { ... }
```

**Route validity checks** (`src/cli/checks.blood:270-312`): duplicate `method path` tokens → `CODE_ROUTE_DUPLICATE` with `.Route` contract; missing `app/actions/<handler>.blood` → `CODE_ROUTE_UNKNOWN_ACTION`; then layout checks (handler outside actions, multiple handlers per file, route declarations outside routes), mode artifact checks (426-458), view/SEO checks (460-543).

**Notes:**
- DX-01: reject legacy `@kardio.get/post/...`/`@kardio.channel`/`@kardio.stream` signatures in `app/routes.blood` with a stable error and ready verified patch (rewrite to `get "/path" => handler` / `channel ...` / `stream ...`, delete duplicate `fn` signature lines); validate that each route declaration references an existing handler in `app/actions/<handler>.blood` (or channel module under `app/channels/`), reject handlers without routes/unreferenced actions, duplicate routes, and handler signatures found nowhere else. Read all contracts (`input_type`/`output_type`/`needs`/`fails`) from handler/channel modules; `kardio routes`/`map` must agree.
- Extend `own_checks(root, config)` with Phase 2 checks: groups/middleware order/module existence/signature, stream middleware, channel modules under `app/channels/`, realtime-model-spec requirement (`tests/channels/<name>_model_tests.blood`, D-18), built-in health duplicate rejection, generated route-table drift, worker-reachable `needs` shareability (`shareable service`; reject `std.sys.Env`/`sql.Db`), security/deploy policy (`check --deploy`), deprecation warnings/errors (D-32).
- Every new diagnostic uses stable `kardio::<area>::<slug>` code, deterministic sorting by `(file,line,column,code)` (done in `diagnostics.blood`), severity, optional `.Contract`/hint/patch with `make_verified_patch` from `tls.blood`/`diagnostics.blood`.
- `check --deploy` findings are `severity: "error"` (exit 1) with patch hints for insecure prod values; normal `check` TLS warnings stay warnings/exit 0 (D-13; RESEARCH lines 534, 639-643).
- Check-time route pattern validation should use a `pkg/http` `RouterBuilder`-compatible validation path or compile-only route table; avoid runtime `RouteConflict` as the first failure (RESEARCH lines 378, 646-649).

---

### `src/cli/diagnostics.blood` (normalizer/checker, transform)

**Analog:** self.

**Contract/diagnostic schema types** (`src/cli/diagnostics.blood:12-63`):
```blood
/// Kind of contract a diagnostic diff describes.
@derive(Copy, Show, Eq, std.Json)
@std.Json(rename_all: "snake_case")
pub enum ContractKind {
    Needs,
    Fails,
    Route,
    Sql,
    Schema,
    Tls,
    Mode,
    View,
    Seo,
    Hub,
}

@derive(std.Json)
pub struct Contract {
    pub kind: ContractKind,
    pub expected: Vec<str>,
    pub found: Vec<str>,
    pub missing: Vec<str>,
    pub unexpected: Vec<str>,
}
```

**Verified patch** (`src/cli/diagnostics.blood:431-471`): builds unified diff via `diff.format_unified`, applies it with `diff.apply_unified`, returns `Patch { format: "unified_diff", diff }` only when the applied bytes equal `edited`; catch all `diff.PatchError` variants.

**Check orchestration** (`src/cli/diagnostics.blood:1348-1414`): `run_check(root, config, path_arg)` refreshes lowering (`dg_refresh_lowering:1063-1175`), runs `blood check --json` through `ToolRunner`, appends `normalize_blood_diagnostic`, `own_checks`, `tls_warnings`, sorts with `dg_sorted_diagnostics` (1178-1186), counts `errors`/`warnings`, returns `CheckResult` with `schema_version: "1"`, `command: "check"`, `ok: errors == 0`, `checked_contracts: 8`.

**Notes:**
- Add `--deploy` parameter/flag into `run_check` (or a sibling `run_check_deploy`) without changing normal `ok`/exit semantics; new diagnostics flow through the same `Diagnostic` shape.
- DX-01: diagnostics for legacy `@kardio.*` route declarations must carry a ready `.patch` built via `make_verified_patch` that converts to arrow syntax and removes duplicate signature lines; verify patch apply + recheck in `check_tests`/`diagnostics_tests`. `dg_refresh_lowering` must consume the DX-01 parser and avoid lowering legacy signatures silently.
- Extend `dg_refresh_lowering` for new generated outputs (`app/generated/server.blood`, `http_helpers.blood`) and new lowered route/channel content, keeping manifest protection (`dg_refresh_one:1024-1057`).
- If `ContractKind`/schema gains kinds (`middleware`, `channel`, `realtime`, `health`, `security`, `deprecation`, etc.) update `schemas/check.schema.json` and strict mirror structs in `src/cli/check_tests.blood:3-53` in the same commit (Pitfall 3).
- Keep `make_verified_patch` usage for any patch; never emit unverified diffs.

---

### `src/cli/errors.blood` (utility/codes, static)

**Analog:** self.

**Error envelope + exit codes** (`src/cli/errors.blood:3-65`):
```blood
@derive(Copy, Show, Eq)
pub enum ErrorKind {
    Usage,
    Config,
    Env,
    Internal,
    Findings,
}

@derive(Show, Eq)
pub struct CliError {
    pub kind: ErrorKind,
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
`exit_code`: Usage/Config/Env → 2, Findings → 1, Internal → 3.

**Stable code constants** (`src/cli/errors.blood:67-93`): `CODE_USAGE_*`, `CODE_ENV_BLOOD_MISSING`, `CODE_CONFIG_*`, `CODE_ROUTE_DUPLICATE`, `CODE_ROUTE_UNKNOWN_ACTION`, `CODE_LAYOUT_*`, `CODE_GENERATED_USER_EDITED`, `CODE_VIEW_MISSING`, `CODE_SEO_*`, `CODE_PARSE_INVALID_DECLARATION`, etc.

**Notes:**
- Add Phase 2 `CODE_*` constants for route group/pattern, DX-01 legacy route signature/removal, middleware missing/misplaced, channel/model-spec (realtime), health duplicate, worker-reachable non-shareable need, security/deploy, deprecation, secret ref, etc., strictly matching `^kardio::[a-z0-9_]+::[a-z0-9_]+$` (`schemas/check.schema.json:33-36`).
- Keep error envelope shape stable (`schema_version: "1"`, `command`, `ok: false`, `error { code, message, hint }`).

---

### `src/cli/gen.blood` (generator service, file-I/O/transform)

**Analog:** self.

**Channel generator today — legacy shape to replace** (`src/cli/gen.blood:744-774`):
```blood
priv fn gen_plan_channel(root: str, name: str) -> Vec<GenPlanned> needs { std.sys.Fs } fails { CliError, std.sys.IoError } {
    let snake = to_snake_case(name)
    let handler_path = "app/actions/"
    handler_path.push(snake)
    handler_path.push(".blood")
    let handler_content = "namespace app.actions\n\npub struct "
    ...
    let inner = "@kardio.channel(\"/"
    inner.push(snake)
    inner.push("\")\nfn "
    ...
    let marker_id = "channel "
    marker_id.push(name)
    let final_routes = gen_final_routes(root, marker_id, inner)?
    let lowered_routes = gen_lowered_routes_text(final_routes)?
    let planned: Vec<GenPlanned> = []
    planned.push(gen_entry(handler_path, handler_content, true)?)
    planned.push(gen_entry("app/routes.blood", final_routes, false)?)
    planned.push(gen_entry("app/generated/routes.blood", lowered_routes, true)?)
    planned
}
```
DX-01 replaces the `inner` route-marker content with a route-only declaration, e.g. `channel "/chat_room" => chat_room` (and resource markers `get "/invoices/:id" => get_invoice` / `post "/invoices" => create_invoice`); the generated `app/channels/chat_room.blood` / `app/actions/*.blood` module carries the full signature once.

**Safe execute flow** (`src/cli/gen.blood:383-498`): sorts planned by path, loads manifest, computes create/update/skip + unified diff, refuses user-edited tracked files without `--force` (`gen_user_edited_error`), writes via `write_atomic_text`, updates manifest via `manifest_upsert`, returns `GenResult` with schema fields and next commands. `gen_final_routes` uses `apply_marker_block` (`src/cli/gen.blood:320-370,648-663`) preserving bytes outside markers.

**Notes:**
- DX-01: all generated route markers use arrow syntax with **no signature in `app/routes.blood`**: channel marker `channel "/chat_room" => chat_room`; resource markers `get "/invoices/:id" => get_invoice` and `post "/invoices" => create_invoice`. Handler signatures live once in `app/actions/<snake>.blood` / `app/channels/<snake>.blood`; `kardio gen` writes no second copy. Update `gen_tests:571-606` and resource assertions (`gen_tests:622-628`) accordingly.
- D-13: replace placeholder `app/actions/<snake>.blood` with `app/channels/<snake>.blood` module containing `State`, `ClientEvent`/`ServerEvent` `@derive(std.Json)`, and `connect`/`handle_event`/`disconnect` with explicit `needs`/`fails` (RESEARCH lines 455-470).
- D-18: generate companion `pkg/verify` model spec at `tests/channels/<snake>_model_tests.blood` bound to the channel's State/Event types; `[channels] mode` realtime requires it.
- Update route marker content to lifecycle channel syntax and lowered routes/channel adapter metadata; keep marker preservation (`apply_marker_block`) and manifest semantics.
- D-07/D-31: `kardio new`/`gen` should scaffold `app/middleware/` (placeholder or dir), `app/channels/` when enabled, `tests/channels/`, and `app/startup.blood` (user-owned, untracked by manifest).
- Keep `gen.schema.json` result shape (`GenResult`/`GenFile` in `codegen.blood:21-57`); tests in `gen_tests.blood:571-606` must be updated for new paths.

---

### `src/cli/templates.blood` (config/data, static)

**Analog:** self + `templates/kardio.toml` / `templates/SKILLS.md` (must remain byte-identical).

**Existing embedded config excerpt** (`src/cli/templates.blood:3-20`):
```blood
/// Embedded mirror of `templates/kardio.toml`; keep byte-identical (drift test).
pub const KARDIO_TOML: str = r##"# Kardio app configuration template (generated by `kardio new`).
...
[server]
bind = "127.0.0.1:4000"
tls = "proxy" # "proxy" (default) | "direct-dev" (local only; warned in prod)
workers = "auto" # "auto" (logical cores) | N (raise for blocking DB drivers)
max_conns = 10000 # max open connections
max_in_flight = 64 # max handler jobs; excess returns 503 + Retry-After
drain_ms = 5000 # graceful drain deadline on SIGTERM/SIGINT
```

**Existing template constants**: `PKG_BLOOD` (242-248), `ROUTES_BLOOD`/`ROUTES_BLOOD_API` (260-271), `GENERATED_ROUTES`/`GENERATED_ROUTES_API` (307-338), `JOBS_PLACEHOLDER` (344-348), `TESTS_PRELUDE` (354-361), `TESTS_SMOKE`/`TESTS_SMOKE_API` (364-400), `VIEW_INDEX` (402-453), `ASSETS_KARDIO_CSS` (455-494), `render_template` (500-527).

**Renderer** (`src/cli/templates.blood:500-527`) replaces `{{app_name}}`, `{{mode}}`, `{{profile}}`, `{{db_driver}}`, `{{db_style}}`, `{{db_url}}`, booleans `{{views}}`…`{{admin}}`, `{{page_title}}`, `{{page_description}}`; `plan_new` rejects any leftover `{{` (`src/cli/codegen.blood:221-232`).

**Notes:**
- Mirror any `templates/kardio.toml` / `templates/SKILLS.md` change byte-for-byte; `src/cli/templates_tests.blood:18-25` enforces it (Pitfall 3/13).
- DX-01: update `ROUTES_BLOOD`/`ROUTES_BLOOD_API` (`templates.blood:260-271`) and generated route templates (`307-338`) to route-only arrow declarations:
  ```text
  get "/health" => health
  get "/" => index
  ```
  Remove embedded `fn ... -> ...` signatures from `app/routes.blood`; keep `HEALTH_ACTION` (`274-279`) and `INDEX_ACTION` (`281-287`) as the single signature source. Channel/resource templates generated by `gen.blood` follow the same rule.
- DOCS-01 auth wording: ensure `SKILLS_MD` (around lines `151` and `193`; mirroring `templates/SKILLS.md:25,67`) uses library-served login/access screens with `--eject <screen>` moving one screen into the app (AUTH-02; Phase 6) instead of the old "app-owned auth scaffolding" text; keep the embedded mirror byte-identical (drift test) and do not claim auth is implemented in Phase 2.
- Add Phase 2 template constants for `app/startup.blood` (pass-through `kardio.Startup` layer), `app/middleware/` placeholder/scaffold, `app/channels/` scaffold, `app/generated/server.blood`, updated `app/generated/routes.blood`, `app/generated/http_helpers.blood`, `tests/prelude.blood` with kardio memory layers, `tests/channels/...` spec, and kardio dependency/entry lines in `package.blood` template (`PKG_BLOOD`).
- `TESTS_PRELUDE` comment currently says Phase 1 stdlib-only (lines 354-361); Phase 2 generated apps gain the `kardio` dependency so update the bundle layers (RESEARCH lines 764-776).
- Keep rendering deterministic; no leftover tokens; file counts in `new_tests.blood`/`templates_tests.blood` must be updated in the same change.

---

### `src/cli/codegen.blood` (service/planner, file-I/O/transform)

**Analog:** self.

**Atomic write + hash** (`src/cli/codegen.blood:111-127`):
```blood
/// Write `content` to `path` atomically, creating parent directories first.
pub fn write_atomic_text(path: str, content: str) needs { std.sys.Fs } fails { std.sys.IoError } {
    let parent_result = try std.path.parent(path)
    let parent = match parent_result {
        .Ok(p) => p,
        .Err(std.NotFound { .. }) => "",
    }
    if !parent.is_empty() {
        std.sys.Fs.make_dir_all(parent)?
    }
    std.sys.Fs.write_atomic(path, std.bytes.of_str(content))?
}

/// Lowercase hex SHA-256 digest of `content` (64 chars).
pub fn sha256_hex(content: str) -> str {
    std.enc.hex_32(std.crypto.sha256(std.bytes.of_str(content)))
}
```

**Manifest tracking** (`src/cli/codegen.blood:129-163`): `GeneratedManifest { schema_version: "1", files: [ManifestFile { path, sha256 }] }`; `is_regenerable` (143-145) whitelists `app/generated/{models,routes,jobs}.blood`, `migrations/0001_init.sql`, `tests/prelude.blood`, `tests/smoke_tests.blood`; deterministic sorted entries; `write_atomic_text`.

**Plan construction** (`src/cli/codegen.blood:178-235`): `plan_new` validates app name/db driver, renders templates, calls `planned_file` (which invokes `safe_join(".", path)`), rejects leftover `{{`, sorts by path.

**Notes:**
- Extend `is_regenerable` for new generated files (`app/generated/server.blood`, `app/generated/http_helpers.blood`, updated `app/generated/routes.blood`, generated channel adapters if any); keep user-owned files out (`app/startup.blood`, `app/middleware/*`, `app/channels/*`, `app/routes.blood`, `kardio.toml`, `package.blood`, `SKILLS.md`).
- Add `app/startup.blood`, `app/middleware/` placeholder/scaffold, `app/channels/` (when channels enabled), `tests/channels/` scaffold to `plan_new`; add `app/generated/server.blood` to plan; update `package.blood` template with `entry`/kardio dep and `unloaded` list as locked in DOCS-01.
- Update exact file-count tests (`new_tests.blood:80-120,343-390` currently 17 fullstack / 14 API).
- Keep `safe_join` check for every planned path; no traversal.

---

### `src/cli/project.blood` (config service, file-I/O/transform)

**Analog:** self.

**ProjectConfig** (`src/cli/project.blood:19-35`):
```blood
@derive(Show, Eq)
pub struct ProjectConfig {
    pub root: str,
    pub name: str,
    pub mode: AppMode,
    pub profile: str,
    pub db_driver: str,
    pub db_style: str,
    pub queue_driver: str,
    pub channels_adapter: str,
    pub views_enabled: bool,
    pub assets_enabled: bool,
    pub seo_enabled: bool,
    pub forms_enabled: bool,
    pub sessions_enabled: bool,
    pub admin_enabled: bool,
}
```

**Option readers** (`src/cli/project.blood:239-261`): `opt_str`/`opt_bool` over `Option<toml.Value>` with fallbacks; `load_config` (`289-336`) parses `[app]`, `[db]`, `[queue]`, `[channels]`, `[capabilities]`, `[admin]`, returns defaults; `walk_project_files` (`338-364`) skips hidden/symlinks and sorts paths; `safe_join` (`210-237`) rejects absolute/`..`/escaping paths.

**Notes:**
- Add fields for `base_url`, `[channels] mode`, `[server] runtime`/limits/allowlists/proxy CIDRs, `[security]` secret refs, and effective profile resolution: base table + selected `[profiles.<profile>]` + nested overrides, used by runtime and `kardio check --deploy` (D-19/D-20/D-29; RESEARCH Pitfall 11 lines 639-643). Currently only `tls.blood` reads `profiles.prod` ad hoc.
- Validate secret refs (`env:VAR` / `file:/path`) and reject literal secrets (D-29); expose effective config for `checks.blood`, `tls.blood`, and runtime bootstrap.
- Keep `ProjectConfig` construction in tests updated (`gen_tests:50`, `args_tests:1-28`, etc.).

---

### `src/cli/tls.blood` (checker, transform/file-I/O)

**Analog:** self.

**Effective-config + warning pattern** (`src/cli/tls.blood:147-215`): reads raw `kardio.toml`, resolves `prod` overrides for `tls`/`bind` inline (lines 166-186), emits `CODE_TLS_DIRECT_IN_PROD` / `CODE_TLS_NONLOOPBACK_BIND` warnings with `.Tls` contract and a verified patch from `tl_patch_for` -> `make_verified_patch` (`tl_diag:97-116`, `tl_edit_string:69-95`).

**Notes:**
- Refactor effective-config resolution into `project.blood` so `tls_warnings`, `check --deploy`, and runtime share one resolver; keep existing warning codes/exit-0 behavior for normal `check` (D-13/D-15/TLS-01).
- Phase 2 security/deploy checks (Host/Origin allowlists, secrets, cookie/CSRF/CSP, proxy CIDRs, limits) follow the same `Diagnostic` + `.Contract` + verified `kardio.toml` patch pattern; `check --deploy` escalates insecure prod settings to errors.
- Keep `toml.set_string_with` first with `toml.set_value` fallback (pkg/toml API lesson from Phase 1).

---

### `src/cli/map.blood` (presenter/analyzer, transform)

**Analog:** self.

**Result structs** (`src/cli/map.blood:13-39`): `MapRoute`, `MapChannel` (schema-strict without `middleware`, comment lines 28-30), `MapModel`, `MapJob`, `MapMigration`, graph nodes/edges, `MapResult`.

**Builder** (`src/cli/map.blood:165-192`): copies graph routes/channels into schema structs; channels omit middleware; models flatten fields; graph nodes/edges deduped and sorted by id / `(from,to,kind)` (`mp_add_node`/`mp_add_edge` 140-160; sort 367-372).

**Notes:**
- DX-01: `map --json` and `routes --json` keep reporting `input_type`/`output_type`/`needs`/`fails`/middleware, but read the contract from handler functions/channel modules (`analysis.blood`), never from duplicated signatures in `app/routes.blood`; route items name only method/path/handler + resolved metadata. Update fixtures/tests to arrow declarations and assert legacy `@kardio.*` routes are diagnostics (not silently mapped).
- Update for new schema fields (groups, built-in health route flag, channel lifecycle/model-spec metadata, topics) after DOCS-01 decides version/additive policy; update `routes --json` builder in this file too (likely around lines 700-888; same schema style).
- Keep deterministic ordering and strict `additionalProperties: false` alignment; update strict mirror structs in `src/cli/map_tests.blood` and `src/cli/routes_tests.blood:3-59`.
- `routes --json` channels keep middleware list (unlike `map --json` channels; `docs/CLI.md:275-276`).

---

### `src/cli/sync.blood` (service, file-I/O/transform)

**Analog:** self.

**Block rendering** (`src/cli/sync.blood:80-113`):
```blood
pub fn sync_routes_block(graph: ProjectGraph) -> str {
    ...
    for r in graph.routes {
        let line = r.method.clone()
        line.push(" ")
        line.push(r.path)
        line.push(" -> ")
        line.push(r.handler)
        lines.push(line.clone())
    }
    for c in graph.channels {
        let line = "CHANNEL "
        line.push(c.path)
        line.push(" -> ")
        line.push(c.handler)
        lines.push(line.clone())
    }
    ...
}
```
`compute_synced` (275-293) fills the five `<!-- BEGIN GENERATED: ... -->` blocks, preserving prose; `run_sync` (319-359) writes atomically or reports `--check` drift.

**Notes:**
- DX-01: `sync_routes_block` already prints `METHOD path -> handler`; after DX-01 the route table has no signatures, so `ProjectGraph` contracts for routes/channels/streams come only from handler modules. Keep generated routes/channels output consistent with arrow declarations, group prefixes, middleware order and built-in health markers.
- Update routes/services blocks for group prefixes, preserved middleware order, middleware modules, built-in health routes, streams, channels, model specs; keep `--check` drift messages/exit semantics.
- Add needed block coverage only if planner extends `templates/SKILLS.md` (including corrected `kardio gen auth` / `--eject` wording in DOCS-01); any new block name must exist in template + `sy_block_names` + tests (`src/cli/sync_tests.blood`).
- Preserve deterministic ordering; resolve `ProjectGraph` new fields from `analysis.blood`.

---

### `src/cli/testcmd.blood` (test runner service, file-I/O/process)

**Analog:** self.

**Result structs** (`src/cli/testcmd.blood:3-69`): tolerant decode of `blood test --json` (`BloodTestJson` / `BloodChoice` / `BloodObservation` / `BloodRefusal`), mapped `Failure` (`@std.Json(rename: "test")`, optional `minimized`/`replay` `omit_empty`), `TestResult { schema_version, command:"test", ok, selected, passed, failed, skipped, duration_ms, failures }`.

**Test discovery** (`src/cli/testcmd.blood:80-118`): `tcmd_is_test_file` recognizes `*_tests.blood`, `*_spec.blood`, and `tests/**/*.blood`; `parse_test_locations` indexes 1-based lines; `run_test` starts at line 558; baseline write gate runs only on fully green, fully covered runs.

**Notes:**
- Include `tests/channels/<name>_model_tests.blood` in discovery/mapping (it matches `tests/` + `*_tests.blood` already, but `--changed` mapping must include `app/channels/` and `app/middleware/`).
- Ensure verify model specs run under `kardio test` via forwarded `blood test`; map failure locations/replay tokens as today.
- Update `src/cli/testcmd_tests.blood` for new targets/expected selections.

---

### `src/cli/teststate.blood` (state service, file-I/O)

**Analog:** self.

**Widening rules** (`src/cli/teststate.blood:593-643`):
```blood
priv fn tst_widens(rel: str, texts: Vec<TstFileText>, files: Vec<str>) -> bool {
    if rel == "kardio.toml" || rel == "package.blood" || rel == "SKILLS.md" { return true }
    if rel.starts_with(".kardio/") { return true }
    if rel.starts_with("migrations/") { return true }
    if rel.starts_with("app/models/") || rel.starts_with("app/generated/") { return true }
    // Job declaration files lower into generated code; treat their
    // edits like model edits (conservative widen).
    if rel.starts_with("app/jobs/") { return true }
    let allowed = rel.starts_with("app/actions/") || rel.starts_with("app/views/") || rel.starts_with("tests/") || rel.starts_with("src/")
    if !allowed { return true }
    ...
}
```

**Notes:**
- Add conservative widening for `app/channels/`, `app/middleware/`, `app/startup.blood` and new config/generated files, because channel/middleware declarations lower into generated dispatch; update `app/jobs`-style comment/tests (`teststate_tests.blood`).
- Keep file hashes/fingerprint patterns unchanged (`sha256_hex`, `write_atomic_text`).

---

### `src/cli/args.blood` (arg parser, transform)

**Analog:** self.

**Command/ParsedCommand** (`src/cli/args.blood:1-30`):
```blood
@derive(Copy, Show, Eq)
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

@derive(Show, Eq)
pub struct ParsedCommand {
    pub command: Command,
    pub json: bool,
    pub dry_run: bool,
    pub check_flag: bool,
    pub changed: bool,
    pub force: bool,
    ...
}
```

**Flag parsing loop** (`src/cli/args.blood:247-296`): string `match flag_name` with per-command guards (`--dry-run` only New/Gen, `--check` only Sync, `--changed` only Test, etc.); missing/unknown flags become usage errors (exit 2).

**Notes:**
- Add Phase 2 `check --deploy` flag to `ParsedCommand` (e.g., `deploy: bool`), parsed only for `.Check`, with help entries (`args.blood` help lines ~540-590) and `bin/kardio.blood` wiring.
- Update `args_tests.blood:1-28` `unexpected_parsed`/dummy constructors and add flag tests.
- Keep `--json` global, one JSON object stdout, no ANSI.

---

### `src/cli/tools.blood` (service/layer, process)

**Analog:** self.

**ToolRunner + Live layer** (`src/cli/tools.blood:21-48`):
```blood
pub service ToolRunner {
    fn run(root: str, program: str, args: Vec<str>) -> ToolOutput fails { std.sys.IoError }
}
...
pub layer ToolRunner.Live: ToolRunner needs { std.sys.Process } {
    fn run(root: str, program: str, args: Vec<str>) -> ToolOutput fails { std.sys.IoError } {
        let cmd = std.sys.command(program)
        for a in args {
            std.sys.arg(mut cmd, a)
        }
        std.sys.in_dir(mut cmd, root)
        let out = std.sys.Process.run_status(cmd)?
        ...
    }
}
```

**Notes:**
- Replace hardcoded `0.0.23` hint (`tools.blood:142` and tests listed by grep) with one `SUPPORTED_BLOOD_VERSION` constant (`"0.0.24"`).
- Keep `ToolRunner.Fake` semantics (mutex state, queued outputs, missing binaries) for CLI tests; tests should still not require network.
- `check --deploy` runs through the same `run_tool`/`ToolRunner` boundary; no shell strings.

---

### `src/cli/deprecation.blood` (new registry/service, transform) — optional split

**Analog:** `src/cli/errors.blood:67-93` (stable code constants) + `src/cli/diagnostics.blood:12-63` (Diagnostic shape) + `src/cli/project.blood`/`checks.blood` scan patterns.

**Notes:**
- D-31/D-32 + RESEARCH Pattern 7: Blood 0.0.24 has no package deprecation attribute; implement a versioned registry in `kardio` CLI (`current` → `deprecated` warning exit 0 → `removed` error exit 1 with migration hint/patch) for symbols/config keys/templates/generated markers.
- Scan user source/config/manifest; use `kardio::deprecation::<slug>` codes; warnings exit 0, errors exit 1; verified patches via `make_verified_patch`; generated/template version markers from codegen/templates.
- May live in `checks.blood`/`diagnostics.blood`; separate file is recommended for table + scanner testability. Add synthetic deprecated/removed fixture tests (Wave 0).

---

### `bin/kardio.blood` (entrypoint/controller, request-response)

**Analog:** self.

**Check dispatch** (`bin/kardio.blood:282-319`): resolves root/config, calls `run_check(root, config, pc.path)` in try/catch mapping `CliError` to error envelope, emits JSON or human, returns `if ok { 0 } else { 1 }`; `main` (`384-395`) provides `ToolRunner.Live`, calls `dispatch`, returns exit code.

**Notes:**
- Thread `pc.deploy` into `run_check` (or new `run_check` signature) and keep identical stdout/exit behavior for `--json`.
- Dispatch new commands if any; keep `--help` handling (`dispatch` 348-382) and `emit_failure_json`/`emit_failure`.
- Do not call `std.os.exit`; return `u8`.

---

### `schemas/check.schema.json` (modify) + `schemas/map.schema.json` (modify)

**Analog:** self.

**Strict contract style** (`schemas/check.schema.json:1-70`): `schema_version: { const: "1" }`, `additionalProperties: false` at every object, `contract.kind` enum `["needs","fails","route","sql","schema","tls","mode","view","seo","hub"]`, diagnostic severity enum error/warning/note, code pattern `^kardio::[a-z0-9_]+::[a-z0-9_]+$`.
`schemas/map.schema.json:1-194`: `additionalProperties: false`, channel def has no `middleware` (`map.schema.json:130-142`), route middleware array, `schema_version: const "1"`.

**Notes:**
- D-33/Pitfall 3: DOCS-01 contract reconciliation (after the separate TOOL-01 first step and before runtime implementation) must decide **bump `schema_version` to `"2"`** vs additive optional fields/enum expansion. Either way, update `schemas/*.json`, `Diagnostic`/`ContractKind` in `src/cli/diagnostics.blood`, map structs in `src/cli/map.blood`, strict mirror test structs (`check_tests.blood:3-53`, `routes_tests.blood:3-59`, `map_tests.blood`), `docs/CLI.md`, and schema validation tests in one commit.
- Add Phase 2 contract kinds/metadata needed by checks and routes (middleware, channel, realtime/model-spec, health, security/deploy, deprecation, groups, built-in marker, route kinds) only after version policy is locked.
- `schemas/gen.schema.json` (`gen.schema.json:1-48`) likely needs no change (generator enum already includes `channel`); verify file paths/diffs are not enumerated there.

---

### `schemas/assets.schema.json` (new, schema/contract, static)

**Analog:** `schemas/check.schema.json:1-27` / `schemas/map.schema.json:1-30` (header, required fields, `schema_version` const, strict `additionalProperties: false`) and `src/cli/manifest.blood:129-141` (`GeneratedManifest` JSON shape).

**Schema header style** (`schemas/check.schema.json:1-27`):
```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "https://raw.githubusercontent.com/dzmitrys-dev/kardio/main/schemas/check.schema.json",
  "title": "kardio check --json",
  "type": "object",
  "required": ["schema_version", "command", "ok", "summary", "diagnostics"],
  "properties": {
    "schema_version": { "const": "1" },
    ...
  },
  "additionalProperties": false
}
```

**Notes:**
- D-27: define versioned manifest now (schema version; logical path → fingerprinted URL, content hash, size, MIME, SRI, precompressed variants). Future asset pipeline writes `.kardio/assets.json`; Phase 2 only loads embedded/provided manifests.
- Keep strict shape like existing schemas; document schema version and SRI algorithm/precompressed selection decisions from Open Question 17.

---

### `templates/kardio.toml` + `templates/SKILLS.md` (modify) + embedded mirrors

**Analog:** self.

**Current config sections** (`templates/kardio.toml:9-17,27-29,44-49`):
```toml
[server]
bind = "127.0.0.1:4000"
tls = "proxy" # "proxy" (default) | "direct-dev" (local only; warned in prod)
workers = "auto" # "auto" (logical cores) | N (raise for blocking DB drivers)
max_conns = 10000 # max open connections
max_in_flight = 64 # max handler jobs; excess returns 503 + Retry-After
drain_ms = 5000 # graceful drain deadline on SIGTERM/SIGINT
...
[channels]
adapter = "memory" # memory (tests/single process) | postgres (LISTEN/NOTIFY)
...
[security]
cookie_secure = true
csp = "nonce" # "nonce" (default) | "off" (dev only)
csrf = "token_origin" # token + Origin/Sec-Fetch-Site checks
```

**Current skill layout/style excerpts** (`templates/SKILLS.md:36-50,55-85`): layout tree lists `app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`, etc.; canonical style states explicit `needs`/`fails`, borrowed request views, memory test layers, Hub only via `needs { kardio.Hub }`, fullstack `kardio.Html` views, TLS via proxy, crypto via `kardio.Crypto`.

**Notes:**
- Add locked Phase 2 keys: `[channels] mode = "basic" | "realtime"` (generated channels default realtime); `[server] runtime`/`[server.limits]` safe defaults; `[server] allowed_hosts`/`allowed_origins`/trusted proxy CIDRs; `[security]` secret refs (`env:`/`file:`) and CSRF defaults; keep existing keys and profile overrides (`[profiles.prod]` etc.); `templates/kardio.toml` and `src/cli/templates.blood` `KARDIO_TOML` must stay byte-identical.
- Update `templates/SKILLS.md` layout to include `app/middleware/`, `app/channels/`, `app/startup.blood`, `app/generated/` runtime files; update route-table description/layout for DX-01 arrow declarations (routes, channels, streams + middleware/group blocks) and correct `kardio gen auth` lines (`templates/SKILLS.md:25,67`): login/access screens live in the library, `--eject <screen>` moves one screen into the app (AUTH-02, Phase 6). Keep other session/CSRF/crypto defaults and status labels (planned vs working per AGENTS); mirror `SKILLS_MD` in `templates.blood` byte-identically.
- Update `src/cli/sync.blood` block content if template blocks change; update `src/cli/templates_tests.blood` expectations.

---

### Docs / planning / site surfaces (D-33, DOCS-01)

**Analog:** self.

**Notes:**
- Ordering: **TOOL-01 is the first separate step of Phase 2** (Blood 0.0.24 migration; see Phase 2 Decision Deltas) and **DOCS-01 remains the contract-reconciliation plan before runtime implementation** (D-33). Both gate runtime work; do not start runtime implementation until the toolchain baseline and docs/schema decisions are locked.
- D-33/DOCS-01: reconcile `docs/SPEC.md`, `docs/CLI.md`, `README.md`, root `ROADMAP.md`, `.planning/{PROJECT,REQUIREMENTS,ROADMAP,STATE}.md`, `templates/*`, and schema contracts for DOCS-01 items (admin contract, `kardio.Mail`/`MailError`, SPEC §4.3 `fails`, `kardio sync` browser-client scope/paths, `base_url`, `[admin]`, capability/profile keys, prod `channels.adapter = "postgres"`, TLS override, WASM naming, scope-aware `check`, research links) plus all Phase 2 decisions, including locked DX-01 arrow route syntax (update `docs/SPEC.md:310-326` from "sketch" to locked D-34 grammar, remove legacy `@kardio.*` route-signature examples in §4.3/§4.4), 12-phase numbering (old phase-number references such as `docs/CLI.md` "phases 2–9" must match the 12-phase roadmap), and the corrected `kardio gen auth`/`--eject` wording.
- Update `templates/SKILLS.md:25,67` and mirrors `src/cli/templates.blood:151,193`: auth screens are served by the library and `--eject <screen>` moves one screen into the app (not "app-owned auth scaffolding"); align with `docs/CLI.md:304-311`, `README.md:169-170`, `ROADMAP.md:65`, `.planning/REQUIREMENTS.md` AUTH-02 (Phase 6).
- Update `docs/IMPLEMENTATION-NOTES.md:1-137` for Blood 0.0.24 target, observed JSON shapes (`blood check`/`map`/`test` compatible; `blood lint --json` `schema_version`/`findings`), new limitations (`Config.max_head/max_headers`, removed `http.Pool`/`Fetch*`, raw Tasks lifecycle restriction, ownership/read-only slices), and `kardio` runtime/package changes.
- AGENTS "Keep docs in step" table requires same-commit updates for `site/src/content/docs/docs/*.mdx`, `site/src/data/status.ts` (`site/src/data/status.ts:1-24` `works`/`planned` arrays), and `npm run record` in `site/` (refreshes `site/src/recorded/*.json` and `site/demo/shop/**`; update `site/src/pages/index.astro:230` from Blood 0.0.23). Do not describe planned behavior as working; label status accurately.
- `docs/CLI.md:51-73` check semantics (warnings exit 0, `ok` only when zero errors), `docs/CLI.md:297-303` `check --deploy` requirements, `docs/CLI.md:229-276` routes shape, `docs/SPEC.md:310-335` DX-01 routes/channels, `docs/SPEC.md` §2.0 ideology/§2.6 runtime, `docs/research/magic-and-performance.md` (linked research for DX-01/DX-04), and 12-phase roadmap references.

---

### New runtime tests under `src/http/` (19 test modules)

**Analog:** `src/actions_tests.blood:3-27`, `src/validation_tests.blood:1-11`, `src/effects_tests.blood:3-21`, `src/cli/check_tests.blood:3-53` (strict mirror structs), `src/cli/check_tests.blood:111-115` (TempDir setup).

**Deterministic provide pattern** (`src/actions_tests.blood:3-11`):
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

**Error assertion pattern** (`src/actions_tests.blood:13-27`): `try { ... } catch { ValidationError { .. } => true, ... }`; or `try f()` + `.is_err()` (`src/validation_tests.blood:8-11`).

**Strict mirror pattern** (`src/cli/check_tests.blood:3-11`):
```blood
@derive(std.Json)
@std.Json(deny_unknown_fields)
priv struct CtMirrorContract {
    pub kind: str,
    pub expected: Vec<str>,
    pub found: Vec<str>,
    pub missing: Vec<str>,
    pub unexpected: Vec<str>,
}
```

**Notes:**
- Create per VALIDATION Wave 0 line 72: `runtime_tests`, `extract_tests`, `middleware_tests`, `scope_tests`, `session_tests`, `csrf_tests`, `limits_tests`, `problem_tests`, `negotiation_tests`, `security_tests`, `upload_tests`, `assets_tests`, `crypto_tests`, `health_tests`, `telemetry_tests`, `sse_tests`, `realtime_tests`, `realtime_scope_tests` (+ inferred `hub_tests.blood` for Hub core).
- DX-01 coverage: add extractor/contract tests in `extract_tests`/`runtime_tests` that call handlers defined with their single signature and address them through `app/routes.blood` arrow declarations; `Http.Memory` typed helpers use the same resolved contract. Tests must never assert a duplicated route signature.
- Run deterministic concurrency tests with `blood test --engine vm` and `provide { std.tasks.Tasks.Deterministic }`/`SimClock` where appropriate; never use Docker, ports, or network; `Http.Memory` tests use no sockets.
- Use `TempDir.with_prefix` + `defer TempDir.close_quiet` for filesystem tests (pattern `src/cli/gen_tests.blood:572-574`), `std.sys.MemFs` for in-memory FS, `std.sys.Clock.Fixed`/`Random.Fixed` for determinism; `ToolRunner.Fake` for CLI subprocess stubs, `ToolRunner.Live` only in fixture tests (as in `check_tests.blood:305-308`).
- Test names/assertions in Blood `test "..." { ... }`; no `let mut`; follow Blood 0.0.24 rules.

---

### Modified CLI tests

**Analog:** self.

**Key existing expectations that must change:**
- **DX-01 grammar across fixtures/tests:** current `parse_tests:20-67,118-146` uses `@kardio.get/...` + embedded `fn` signatures; `routes_tests:87-100` fixture and `check_tests:304-324` appended routes also use `@kardio.*`; `gen_tests:571-606` expects `@kardio.channel("/chat_room")\nfn chat_room(...)` and `gen_tests:622-628` expects `fn get_invoice...` inside routes; `templates_tests:133-138` expects `@kardio.get("/")`; `map_tests`/`mode_tests`/`sync_tests` derive from the same templates. Rewrite route table fixtures to `get "/path" => handler` / `channel "/path" => handler` / `stream "/path" => handler`, keep signatures only in handler/channel modules, and add legacy `@kardio.*` error + ready-patch tests (`kardio check` -> apply patch -> recheck clean).
- `src/cli/parse_tests.blood:118-146` currently asserts sorted middleware (`"middleware: [\"auth\", \"zeta\"]"`, `"[\"alpha\", \"beta\"]"`) — rewrite to declaration order and add group nesting/prefix accumulation, stream middleware, arrow grammar, handler-lookup/legacy patch, and error-map/channel-lifecycle cases.
- `src/cli/check_tests.blood:304-324` duplicate route/unknown action assertions; add legacy route signature + patch, health duplicate, middleware/channel/realtime model-spec, worker shareable, deploy checks cases; strict mirror `CtMirror*` (3-53) must track schema decision.
- `src/cli/gen_tests.blood:571-606` expects `app/actions/chat_room.blood` and placeholder `ChatRoomEvent`; replace with `app/channels/chat_room.blood` lifecycle + `tests/channels/chat_room_model_tests.blood`, route marker `channel "/chat_room" => chat_room`, and new lowered routes. Resource gen must write `get "/invoices/:id" => get_invoice` / `post "/invoices" => create_invoice` with no signature in `app/routes.blood`.
- `src/cli/new_tests.blood:80-120,343-390` exact counts `17` fullstack / `14` API and path lists; update for `app/startup.blood`, `app/middleware/`, channels scaffold, generated server/http helpers, etc.; `templates_tests:18-25,67-167` drift/fidelity/API expectations must match the new templates and DX-01 arrow routes.
- `src/cli/routes_tests.blood:3-59` strict mirror result shape; `87-100` fixture; `206-257` nested middleware preservation — update for new fields, declaration order, handler-sourced contracts, and arrow routes.
- `src/cli/contract_tests.blood:44,85,114,129,260` (and `new_tests:456`, `check_tests:222`) hardcode `Install Blood 0.0.23...`; update to the single 0.0.24 version constant/strings (`SUPPORTED_BLOOD_VERSION`). Also update lowering doc comments (`lower.blood:3,61,111`).
- `src/cli/tls_tests.blood` — effective profile merge and deploy escalation cases.
- `src/cli/manifest_tests.blood:1-74` — manifest entries for new generated files; regenerate tests; ensure user-owned files excluded.
- `src/cli/args_tests.blood:1-28` — `ParsedCommand` new field; help/flag tests.
- `src/cli/testcmd_tests.blood` / `teststate_tests.blood` — channel specs discovery, `--changed` widening for `app/channels`/`app/middleware`/startup/generated.
- `src/cli/diagnostics_tests.blood` — new diagnostic codes/patches/contract kinds (including DX-01 legacy route patch).
- `src/actions_tests.blood`, `src/effects_tests.blood`, `src/validation_tests.blood` — keep passing when seed services/types change to shareable/Phase 2 types.
- `site/demo/shop/**` + `site/src/recorded/*.json` — regenerate after DX-01 route syntax and TOOL-01 version changes (`npm run record`; `site/demo/shop/app/routes.blood:1-15` currently uses legacy `@kardio.*`).

---

## Shared Patterns

### Author-facing minimality (AGENTS.md design principle)
**Source:** `AGENTS.md:17-19` (new rule), `docs/SPEC.md:37-62` (§2.0 Ideology), `.planning/REQUIREMENTS.md` DX-01..DX-04, `docs/research/magic-and-performance.md`, D-01/D-06/D-31.
**Apply to:** Every Phase 2 runtime API, generated-app template, lowering output, and CLI check.
- Judge every feature by how much code the app author must write. State each fact once (e.g., route declarations in `app/routes.blood`, config keys in `kardio.toml`, channel `State`/`ClientEvent`/`ServerEvent` in `app/channels/<name>.blood`) and derive the rest at build/check time: dispatch tables, extractors, validation, typed `Http.Memory` helpers, topic constructors, model specs, layer wiring, bootstrap.
- **DX-01 concrete rule:** `app/routes.blood` names only method/kind, path and handler (`get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`); every handler signature (params/result/`needs`/`fails`) is stated once in the handler function/channel module. Never copy signatures into routes.blood/templates/generated route tables; legacy `@kardio.*` signatures are errors with ready patches. `docs/research/magic-and-performance.md:48` calls the demo-shop duplicated signature the first fact to remove.
- "Derive before generating, generate before scaffolding"; magic/conventions resolve before the program runs (no runtime reflection/parser); every behavior can be explained by a command (`kardio check`/`map`/`routes`) with origin and change path.
- "Take over one piece at a time": default → config → one function/layer → ejected unit; generated artifacts are inspectable and overridable without owning the rest; errors repair via `kardio check` patch hints. For auth screens: library default, `--eject <screen>` one screen at a time, never an all-or-nothing copied scaffold (AUTH-02, Phase 6).
- Generated artifacts must be inspectable (`app/generated/*.blood` plain Blood with generated headers, `kardio check` diagnostics, `kardio map`/`routes` JSON) and overridable (`app/startup.blood` user-owned extension layer, custom `[server] runtime = "custom"` opt-out, `--force` regeneration, config/profile knobs) without editing generated files.
- Convenience that costs speed is opt-in (e.g., raw-view opt-in, detailed health diagnostics opt-in, custom telemetry via explicit `needs`, session cookie store opt-in), never a default tax on handlers or the hot path.
- Avoid inventing a second DSL or duplicate fact source: `kardio check`/lowering must read the same single declaration/config source; templates and embedded mirrors stay synchronized; `DX-04` reference tasks measure repeated facts/owned lines.

### Toolchain baseline (Blood 0.0.24 — TOOL-01 first separate Phase 2 step)
**Source:** installed toolchain `~/.blood/toolchains/v0.0.24/share/skill/` (`SKILL.md:16-44`, `references/language.md`, `examples/concurrency.blood:1-18`, `blood guide effects|concurrency|testing`); RESEARCH "Blood v0.0.24 Evaluation and Migration"; `.planning/REQUIREMENTS.md` TOOL-01; `.planning/ROADMAP.md:89` criterion 14.
**Apply to:** All Blood code, generated code, tests, lock/docs/CI updates.
- **TOOL-01 is a separate first step of Phase 2, before runtime implementation and before Phase 3:** move repo, CI action, fixtures, templates, docs and tests to **0.0.24**; `package.lock`/fixture locks first. Update `.github/actions/setup-blood/action.yml:8-9` (`VERSION`/`SHA256`), `AGENTS.md:4,10`, `docs/IMPLEMENTATION-NOTES.md:1-5`, `README.md:18,57,68,155,306`, `site/src/pages/index.astro:230`, lowering/doc comments, and hardcoded `0.0.23` hints/tests (`tools.blood:142`, `new_tests:456`, `contract_tests` lines, `check_tests:222`). Verify with `blood check && blood test && blood lint` on 0.0.24 (0 lint findings).
- Syntax rules: `let` locals mutable (no `let mut`); `needs`/`fails` after return type; `pub`/`priv`; `loop`/`continue`; `get_view`/`get_cloned`; no trailing `;`; `//`/`///` only; raw strings `r"..."`/`r##"..."##`; closures `v.filter { x => ... }`; `if x is .Some(v)`.
- 0.0.24 ownership: taking owning/linear parts from borrowed values needs `.clone()`; writing through read-only slices is refused (use `.view_of_mut()` on owned buffers); views cannot outlive lender; watch `view_escapes` false-rejection workaround (`let` binding `?` temporary in loops; RESEARCH Pitfall 7/16).
- `std.json`: `decode_bytes<T>`, `decode<T>` return `std.json.Bad` (catchable) for invalid/refined fields; never call `Email.check(s)` on `str` (`unsupported_type`); never construct refined `str` directly from untrusted input.
- `std.log` 0.0.24: `SpanContext`, `TraceId`/`SpanId` private fields + `from_u64s`/`from_bytes`/`from_hex` (return `Option`), `to_bytes`/`to_hex`; `parse_traceparent([u8])`; duplicate `traceparent` headers yield `.None`.
- `std.tasks`: use `scope`/`fork`/`with_timeout`/`all`/`race`/`race_ok`, `CancelSource`/`CancelToken`; raw `Tasks` lifecycle ops require `std.Unsafe`/compiler and are forbidden in app/runtime code; `Tasks.Deterministic`/`SimClock` under `--engine vm`; `PoolTasks` native.
- `shareable service`: layers may `needs` only shareable services or `std.tasks.Tasks`; state must be `Shareable + Portable`; use `Shared<Mutex<T>>`/`Mutex`/`Atomic`/`Channel`; `std.sys.Env`/`Process`/`sql.Db` are not shareable; `std.sys.Clock/Fs/Net/Random` are. `Shared` is linear — release correctly (`blood guide concurrency`).
- `blood lint --json` 0.0.24 shape is `{schema_version:1,count,errors,warnings,advice,findings}` (not `diagnostics`); `blood check`/`map`/`test` JSON shapes stayed compatible (RESEARCH lines 129, 139, 147-148).

### Namespace & module layout
**Source:** `src/types.blood:1` (`namespace kardio`), `src/cli/*.blood:1` (`namespace kardio.cli`), generated `app/generated/routes.blood` in `site/demo/shop` (`namespace app`).
**Apply to:** All new `src/http/*.blood` and generated runtime files.
- Public runtime modules under `src/http/` should expose the locked `kardio.*` API (`kardio.Http`, `kardio.Routes`, `kardio.Crypto`, `kardio.Hub`, `kardio.SessionStore`, `kardio.Telemetry`, `kardio.Health`); confirm namespace/file mapping in Wave 0 (RESEARCH lines 322-329 say flat per file; existing generated files declare `namespace app` even under `app/generated/`).
- CLI modules stay `namespace kardio.cli`; entrypoint `bin/kardio.blood` is `namespace kardio.cli` with `entry: "kardio.cli.main"` (`package.blood:4`).
- Generated files: plain Blood, header `// Generated by \`kardio gen\`. Do not edit; re-run \`kardio gen\` to refresh.` (`src/cli/lower.blood:9,101,118`), no `@kardio.*` attributes.

### Explicit `needs` / `fails` & handler shape
**Source:** `src/actions.blood:7-15`; `src/validation.blood:3-13`; `blood guide effects`.
**Apply to:** All handlers, middleware, channel lifecycle, services, and generated adapters.
- `fn f(...) -> T needs { ... } fails { ... }` after return type; named error types only; `fail Error { ... }`/`fail .Variant`; `?` propagates; catch arms cover every declared failure or end `_ => ?`/`_ => value`.
- Handler signatures: typed path params, `kardio.Json<T>` body, `Query<T>`/`Headers<T>`/`Cookies<T>`, explicit `session: kardio.Session`, opt-in raw views; no ambient request bag (D-01/D-02).
- Middleware/channel handlers declare their own `needs`/`fails`; broadcasts only via `needs { kardio.Hub }`; telemetry custom use via `needs { kardio.Telemetry }`.

### Service / layer / provide
**Source:** `src/effects.blood:3-86`, `src/cli/tools.blood:21-48,64-118`, `src/actions_tests.blood:3-11`.
**Apply to:** `src/http/*.blood` services, CLI adapters, generated runtime layers, all tests.
- `pub service S { ... }`; implementations `pub layer S.Memory: S` / `S.Live` with `let` state built by non-generic helper (`new_db_state()` pattern) and `state.with { mut s => ... }`.
- Tests wire with `provide { Db.Memory, Queue.Inline, std.sys.Clock.Fixed }`; host layers only at roots (`provide { std.sys.Host }` or narrow `std.sys.*`); `provide` sorts deps and drops stateful layers.
- For worker-reachable services mark `shareable service`, keep layers shareable-only, and keep `std.sys.Env`/`Process` at startup only.
- New `kardio.*` services need `Memory`/deterministic test layers: `SessionStore.Memory`, `Crypto.Memory`, `Hub.Memory`, `Telemetry.Memory`, `Http.Memory` (D-12/D-30 etc.); generated `tests/prelude.blood` names them.

### Error value structs + JSON contracts
**Source:** `src/types.blood:3-26`; `src/cli/errors.blood:3-65`; `src/cli/diagnostics.blood:12-63`; `src/cli/map.blood:13-39`; `schemas/*.json`.
**Apply to:** `src/types.blood`, `src/http/*`, CLI result/diagnostic types, generated event/error types.
- Error structs derive `Show, Eq` (add `std.Json` for wire/event types); wrapper structs `@derive(Copy, Show, Eq)` where value-like.
- JSON result/envelope structs use `@derive(std.Json)`, `@std.Json(rename_all: "snake_case")` on enums, `@std.Json(omit_empty)` on optional fields that must disappear; optional fields allowed to encode `null` as schema requires (`MapRoute.input_type/output_type`, `MapJob.schedule`, `map.schema.json:120-121,175`); strict tests use `@std.Json(deny_unknown_fields)` mirror structs (`check_tests:3-53`, `routes_tests:3-59`).
- Every versioned result carries `schema_version` (`"1"` or the DOCS-01 bump) and `command`; schemas stay `additionalProperties: false`; bump schema version for breaking additions (AGENTS:22; Pitfall 3).
- Envelope `ErrorEnvelope` (`schema_version`, `command`, `ok:false`, `error:{code,message,hint}`), stable `kardio::<area>::<slug>` codes, exit codes 0/1/2/3.

### Lowering & generated-file manifest protection
**Source:** `src/cli/lower.blood:6-161`, `src/cli/codegen.blood:111-163`, `src/cli/manifest.blood:18-83`, `src/cli/diagnostics.blood:1024-1175`, `site/demo/shop/app/generated/routes.blood`.
**Apply to:** All `src/cli/lower.blood`/`codegen.blood`/`diagnostics.blood`/`gen.blood` changes and generated outputs.
- Declarations stay `unloaded` in generated `package.blood`; plain Blood generated into `app/generated/`; never put `@kardio.*`/`@derive(kardio.Table)` in loaded `src/` or generated code.
- **DX-01:** route/channel/stream declarations in `app/routes.blood` are route-only arrow lines (`get "/path" => handler`, `channel ...`, `stream ...`); lowering/analysis read the handler contract from the handler function/channel module, never from a duplicate route signature. Legacy `@kardio.*` route signatures trigger `kardio check` errors with ready verified patches (apply + recheck must clear).
- Preserve declaration order for middleware/groups/routes/channels/streams; sort only deterministic outputs (models/jobs, manifest entries, diagnostics, graph nodes/edges).
- `write_atomic_text` (`codegen.blood:112-122`) for every write; `sha256_hex` for manifest; `.kardio/generated.json` tracks only regenerable files and refuses user-edited overwrite (`kardio::generated::user_edited`, `dg_refresh_one:1024-1057`); never silently overwrite user files (`app/startup.blood`, middleware/channels, routes).
- `apply_marker_block` (`gen.blood:320-370`) preserves bytes outside `// BEGIN/END GENERATED` markers for shared generated regions.
- Every new generated file must be added to `is_regenerable`/manifest refresh/list tests.

### Config, profiles, TOML & verified patches
**Source:** `src/cli/project.blood:239-336`, `src/cli/tls.blood:69-123,147-215`, `src/cli/diagnostics.blood:431-471`.
**Apply to:** `project.blood`, `tls.blood`, checks/deploy, config templates, CLI flags.
- Parse with `toml.parse`/`get_table`/`get_str`/`get_bool`; edit with `toml.set_string_with` then `toml.set_value` fallback (`tl_edit_string:69-95`); no `toml.set_string`.
- Effective profile resolution = base tables + selected `[profiles.<profile>]` overrides + nested overrides; used by runtime, TLS warnings, and `check --deploy`.
- Secret refs (`env:VAR`/`file:/path`) validated; literal secrets rejected; values redacted; dev ephemeral key warning; prod missing/placeholder fails preflight.
- Patches only via `make_verified_patch` (apply `diff.apply_unified` and compare exact bytes; `diagnostics.blood:431-471`); attach `patch: { format: "unified_diff", diff }` with hint/contract.
- Warnings vs errors: normal `check` warnings exit 0, `check --deploy` insecure production findings are errors exit 1; preserve `ok = errors == 0`.

### Filesystem, path safety & symlinks
**Source:** `src/cli/codegen.blood:111-127`, `src/cli/project.blood:210-237,338-364`, `src/cli/diagnostics.blood:1006-1057`.
**Apply to:** CLI codegen/checks, `src/http/assets.blood`, `src/http/upload.blood`, generated workspace tests.
- Use `safe_join` (`project.blood:210-237`) to reject absolute/`..`/escaping paths; `std.path.join/normalize/relative`; skip hidden/symlink entries in walks (`walk_into:338-355`).
- Writes go through `write_atomic_text`; temp/spool files cleaned on success/failure (`defer`/`errdefer`); never scan directories per request for assets.
- Read malformed UTF-8 as an explicit error/sentinel, never panic (patterns in `project.blood:301-307`, `diagnostics.blood:1006-1019`).

### Deterministic ordering, output purity & testing
**Source:** `src/cli/output.blood:325-362`; `docs/CLI.md:14-27`; `src/cli/contract_tests.blood`; `src/cli/check_tests.blood:111-115`; `src/cli/gen_tests.blood:571-606`.
**Apply to:** Every CLI command, runtime registry, and test.
- Sort files by path; diagnostics by `(file, line, column, code)`; graph nodes/edges by id/`(from,to,kind)`; arrays deterministic.
- `--json`: exactly one JSON object on stdout, no banner/ANSI; human output gated by TTY/`NO_COLOR`/`TERM`/`--json`; `duration_ms` via `std.perf.now_ns()` (no timestamps in deterministic JSON).
- Tests: `*_tests.blood`, `provide { ... }`, no Docker/ports/network; `std.r#test.TempDir.with_prefix` + `defer close_quiet` for FS; `MemFs`, `Clock.Fixed`, `Random.Fixed`, `Tasks.Deterministic`/`SimClock`; `ToolRunner.Fake` for CLI subprocess stubs; `ToolRunner.Live` only in fixture tests.
- New concurrency/scope tests run with `blood test --engine vm` where deterministic scheduling matters.

### Template drift & documentation synchronization
**Source:** `src/cli/templates.blood`, `src/cli/templates_tests.blood:18-25`, `AGENTS.md:24-40`, `site/src/data/status.ts:1-24`.
**Apply to:** Templates, docs, schemas, site, generated-app outputs.
- Embedded `KARDIO_TOML`/`SKILLS_MD` must equal `templates/kardio.toml`/`templates/SKILLS.md` byte-for-byte; run/update drift tests in same commit.
- DOCS-01 auth fix: `templates/SKILLS.md:25,67` and `src/cli/templates.blood:151,193` must say library-served login/access screens with `--eject <screen>` for one screen, not "app-owned auth scaffolding".
- No `{{...}}` token may remain in rendered generated files (`codegen.blood:221-232`).
- Docs table in `AGENTS.md`: CLI/flags/exit/output → `docs/CLI.md`, `README.md`, `templates/SKILLS.md`, `schemas/`; public API/syntax/generated layout → `README.md`, `docs/SPEC.md`, templates/tests; feature status → status labels in `README.md`, `ROADMAP.md`, `templates/SKILLS.md`; Blood upgrade/limitation → `docs/IMPLEMENTATION-NOTES.md`, `AGENTS.md`; all changes → `site/src/content/docs/`, `site/src/data/status.ts`, `npm run record` in `site/` (`site/src/recorded/*.json`, `site/demo/shop/**`).
- Never describe planned behavior as working; label planned vs working; code examples in docs must pass `blood check`.

### Security & redaction conventions
**Source:** `docs/SPEC.md:411-491`, RESEARCH Security Domain, `src/cli/diagnostics.blood:46-63`, `templates/kardio.toml:44-49`.
**Apply to:** Runtime services, middleware, telemetry, error negotiation, uploads/assets, deploy checks.
- Defaults fail closed: deny-by-default Host/Origin/CORS, empty trusted-proxy CIDRs, TLS via proxy by default, secure cookie flags, CSP nonce; `X-Forwarded-*`/`X-Request-ID`/`traceparent` trusted only from configured sources and sanitized.
- No stack traces/environment/secrets/cookies in prod/test responses or logs; `ProblemPolicy.Redact`-style sanitization; stable code + request ID only; fullstack HTML error pages only on fullstack routes; dev may include error type/location/hint but never secrets/cookies.
- Secret material only in layer state; never `std.sys.Env` in handlers; redact before telemetry enqueue; no ambient request/session/user/logger globals (D-02/D-10/D-24).
- Limits everywhere: header/body/timeouts, bounded queues/topics/SSE/WS frames, compression ratio caps, upload/multipart caps, `Spool` requires `max_bytes`, slow-client protection.

---

## No Close Analog Found

These files have only structural style anchors (service/layer/parser/diagnostic style); the actual behavior must come from RESEARCH.md patterns and Wave-0 prototypes:

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `src/http/routes.blood` | shareable service | request-response | No `kardio.Routes`/`kardio.RouteTable` exists; use RESEARCH Pattern 1 + generated route table pattern |
| `src/http/exchange.blood` | adapter/layer | request-response | No `pkg/http` adapter exists; use RESEARCH Pattern 1/2 + pkg/http signatures lines 778-792 |
| `src/http/runtime.blood` | runtime service | request-response/batch | No server/worker broker/shard/drain runtime; use RESEARCH Pattern 2 |
| `src/http/negotiation.blood` | utility | transform | No Accept parser/HTML/Markdown renderer/problem builder; use RESEARCH Pattern 3 + lines 435-437 |
| `src/http/middleware.blood` | middleware/service | request-response | No middleware module/`kardio.Next`; use RESEARCH Pattern 3 lines 414-428 |
| `src/http/session.blood` | service | CRUD/state | No session store/CSRF/flash; use RESEARCH Pattern 4 + D-09..D-11 |
| `src/http/crypto.blood` | service | transform | No `kardio.Crypto`; only direct `std.crypto.sha256` in codegen; use RESEARCH CRYPTO-01 + lines 834-849 |
| `src/http/telemetry.blood` | service | event-driven | No telemetry/logging service; use RESEARCH OBS-01/D-24/D-25 |
| `src/http/health.blood` | service/routes | request-response | No health registry/built-in routes; template only has user `/health`; use RESEARCH D-21/HEALTH-01 |
| `src/http/hub.blood` | shareable service | pub-sub | No Hub/topics; use RESEARCH D-17 + Pattern 5 |
| `src/http/realtime.blood` | runtime/adapter | event-driven | No WebSocket/SSE runtime; use RESEARCH Pattern 5 + pkg/http SSE/WS signatures |
| `src/http/upload.blood` | parser/service | file-I/O/streaming | No multipart/body-plan store; `pkg/http` lacks parser; use RESEARCH Pitfall 5/A8 |
| `src/http/assets.blood` | service/loader | file-I/O/transform | No asset manifest/static serving; use RESEARCH D-27 HTTP-13 + pkg/http static helpers |
| `src/cli/deprecation.blood` | registry/service | transform | No deprecation registry; use RESEARCH Pattern 7 + D-32 |
| Generated `app/startup.blood` | extension layer | request-response | No user-owned bootstrap extension exists; use RESEARCH Pattern 6 |
| Generated `app/generated/server.blood` | entrypoint/layer | request-response | No generated server entry; use RESEARCH Pattern 6/bootstrap |
| Generated `app/channels/<name>.blood` | channel module | event-driven | No channel lifecycle module; use RESEARCH Pattern 5 lines 455-473 |
| Generated `app/generated/http_helpers.blood` | test helper | request-response | No typed in-memory helpers; use RESEARCH D-12 + Open Question 10 |
| `tests/fixtures/app_workspace/` | test fixture | file-I/O/test | No workspace fixture; use RESEARCH Wave 0 + `tests/fixtures/verify_app/` style |
| `schemas/assets.schema.json` | schema/contract | static | No asset manifest schema; follow `schemas/*.json` style + D-27 |

## Generated App Output Templates (Phase 2 additions)

These are produced by `kardio new`/`kardio gen`/`kardio check` (content source: `src/cli/templates.blood`, `lower.blood`, `gen.blood`, `codegen.blood`). They are not repo files but must be planned, drift-tested, and manifest-tracked appropriately.

| Generated file | Source | Pattern |
|---|---|---|
| `app/routes.blood` | `templates.blood` `ROUTES_BLOOD`/`_API` + `gen.blood` | **DX-01 route-only declarations:** `get "/users/:id" => get_user`, `post "/users" => create_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`; `group "/prefix" { ... }`, nested `middleware "<name>" { ... }`, error maps; declaration order preserved; **no `fn` signatures in routes.blood** (legacy `@kardio.*` errors with ready patch) |
| `app/middleware/<name>.blood` | new `templates.blood` constant / `plan_new` | one file per named middleware; `kardio.Next` continuation; explicit `needs`/`fails`; `kardio check` resolves `middleware "auth"` → `app/middleware/auth.blood` (D-07) |
| `app/channels/<name>.blood` | `gen.blood` channel plan / templates | `State` struct, `ClientEvent`/`ServerEvent` `@derive(std.Json)` enums, `connect`/`handle_event`/`disconnect` with explicit `needs`/`fails`; direct replies + `ChannelOutcome` (RESEARCH lines 455-470); the channel module is the only place its signature types/effects live, referenced by `channel "/..." => name` in routes.blood |
| `app/startup.blood` | new `templates.blood` constant (user-owned, untracked) | pass-through `kardio.Startup` layer; advanced users override services/boot wiring without editing generated files (RESEARCH Pattern 6 lines 499-506, D-31) |
| `app/generated/server.blood` | `lower.blood`/`codegen.blood` (manifest-tracked) | generated thin entry with version marker, `provide { ... kardio.Http ... app.startup.Layers }`, `kardio.Http.run`; no app logic (RESEARCH Pattern 6) |
| `app/generated/routes.blood` | `lower.blood` (manifest-tracked) | plain-Blood `kardio.Routes` layer/route tables/extractors/middleware chains/route ids/built-in health/topic constructors; contracts resolved from handler/channel modules (DX-01), never duplicated from routes.blood; replaces simple `GeneratedRoute` shape (`lower.blood:101-108`, `site/demo/shop/app/generated/routes.blood`) |
| `app/generated/http_helpers.blood` | `lower.blood`/`codegen.blood` (manifest-tracked) | generated typed `Http.Memory` per-route helpers sharing cookie jar/session state; path/query/body checked against the handler-sourced route contract; typed response decoding; generic `call(method,path,headers,body)` escape hatch (D-12) |
| `package.blood` (template) | `templates.blood` `PKG_BLOOD` | add `kardio` dependency (+ caps/grants once printed), `entry: "app.generated.server.main"` (or custom-runtime opt-out), keep `unloaded` target declarations (`app/routes.blood`, `app/models`, `app/jobs`); target Blood 0.0.24 |
| `tests/prelude.blood` | `templates.blood` `TESTS_PRELUDE` | add deterministic kardio layers (`kardio.SessionStore.Memory`, `kardio.Crypto.Memory`, `kardio.Hub.Memory`, `kardio.Telemetry.Memory`, `kardio.Http.Memory`, plus Db/Queue memory) alongside `std.sys.Clock.Fixed`, `std.sys.MemFs`; keep fresh state per `provide` |
| `tests/channels/<name>_model_tests.blood` | `gen.blood`/templates | `pkg/verify` companion model spec at fixed path bound to channel State/Event types; required when `[channels] mode = "realtime"`; `kardio test` runs it (D-18) |
| `.kardio/assets.json` | future Phase 5 pipeline; Phase 2 loads embedded/provided manifest | versioned asset manifest matching `schemas/assets.schema.json`; never directory-scan per request (D-27) |
| `.kardio/generated.json` | `codegen.blood`/`manifest.blood` | add new regenerable generated files (`server.blood`, `routes.blood`, `http_helpers.blood`, etc.); exclude user-owned `app/startup.blood`, `app/middleware/*`, `app/channels/*`, `app/routes.blood`, `kardio.toml`, `package.blood`, `SKILLS.md` |

## Contract Decisions to Lock in Phase 2 Gate Plans (TOOL-01 first step + DOCS-01)

- **Phase ordering:** TOOL-01 is the first separate step of Phase 2 (Blood 0.0.24 migration: lock/CI/fixtures/docs/tests); TOOL-01 + DOCS-01 gates complete before runtime implementation. Document the 12-phase numbering and update all old phase references (old 6→7, 7→9, 8→10, 9→12; auth/session persistence = Phase 6; OTel = Phase 7; full Hub = Phase 9; admin = Phase 10; hardening = Phase 12).
- **DX-01 exact grammar:** lock the arrow route declaration forms (`get/post/put/patch/delete/head/options "/path" => handler`, `channel "/path" => handler`, `stream "/path" => handler`), `group`/`middleware` nesting, handler-contract resolution rules, and the legacy `@kardio.*` error code + verified patch behavior. Update `docs/SPEC.md` §4.4, `docs/CLI.md` routes/map/check docs, templates, generated outputs and all Phase 1 fixtures/tests.
- **DOCS-01 auth wording:** `templates/SKILLS.md:25,67` and `src/cli/templates.blood:151,193` must say login/access screens are served by the library and `--eject <screen>` moves one screen into the app; align with AUTH-02 (Phase 6). (Working tree already has the replacement text — keep templates/embedded mirror byte-identical and include in the DOCS-01 commit.)
- `schemas/check.schema.json` / `schemas/map.schema.json`: bump `schema_version` to `"2"` vs additive optional fields/expanded `contract.kind` enum (strict `additionalProperties: false` means any new field/enum requires schema edits in the same commit; Pitfall 3, Open Question 15).
- `schemas/assets.schema.json` exact fields/version + SRI algorithm/precompressed selection (Open Question 17).
- `SUPPORTED_BLOOD_VERSION = "0.0.24"` constant location and all docs/templates/tests/CI version strings (TOOL-01).
- Toolchain/package surface: `package.blood` http dep caps/grants, generated-app `kardio` dependency resolution (workspace fixture + pinned Git tag placeholder; Open Question 4/A1).
- Bootstrap `kardio.Startup` hook names/version + `[server] runtime = "generated" | "custom"` key; deprecation registry format and template/generated markers (Open Questions 16; Pattern 6/7).
- Exact `[server.limits]`/`[server]`/`[security]` keys + safe numeric defaults (benchmark/record; Pitfall 11/13, Open Question 14).
- Whether `src/http/*.blood` files declare `namespace kardio` (flat public API) or `namespace kardio.http` aliases; generated app `package.blood` `unloaded` list and `entry` shape.

## Metadata

**Analog search scope:** `src/`, `src/cli/`, `templates/`, `schemas/`, `docs/` (including `docs/SPEC.md` §2.0/§4.4 and `docs/research/magic-and-performance.md`), `tests/fixtures/verify_app/`, `site/src/` (status/content/recorded/pages), `site/demo/shop/`, `.github/actions/`, root manifests/docs (`package.blood`, `package.lock`, `AGENTS.md`, `ROADMAP.md`, `README.md`), `.planning/{PROJECT,REQUIREMENTS,ROADMAP,STATE}.md` (post-`d7f2e09`), `.planning/phases/01-*` (pattern precedent); Blood 0.0.24 toolchain skill/signatures as reference (`~/.blood/toolchains/v0.0.24/share/skill/`, `blood guide effects|concurrency|testing`).
**Files scanned:** 30+ tracked source/contract/planning files in detail plus targeted grep/read across `src/cli/*`, `templates/*`, `schemas/*`, docs, site, `.github`, and tests; 35 tracked `src/cli` files and 25 tracked `site/demo/shop` files checked via `git ls-files`.
**Pattern extraction date:** 2026-12-27 (updated for commit `d7f2e09`: DX-01, TOOL-01, 12-phase numbering, auth/eject wording).
**Tracked-source gate:** all analog paths named in this document are git-tracked (`git ls-files` verified); no gitignored mirrors, untracked `research_notes/`/`reports/`, or empty `app/` directory entries are used as analogs.
