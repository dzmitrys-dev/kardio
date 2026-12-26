---
phase: 01-cli-and-agent-contract
plan: 03
subsystem: cli
tags: [blood, codegen, declaration-parsing, lowering, manifest, migrations, marker-blocks]

requires:
  - phase: 01-cli-and-agent-contract
    provides: "Plan 01-01 CLI spine (parse_args, CliError codes, emit_json/render_file_block, locked toml/diff deps) and Plan 01-02 project model/templates/codegen/ToolRunner (run_new seeded apps, GeneratedManifest/write_atomic_text/sha256_hex, load_config/find_project_root)"
provides:
  - "`kardio gen action|model|job|channel|resource <Name>` with schema-conformant `--dry-run --json`, atomic real writes, and mode-aware fullstack/api resource output"
  - "Static declaration parsers for models/routes/channels/streams/jobs (middleware groups, needs/fails rows, verbatim JobDecl.body) lowering to plain Blood 0.0.23 in app/generated/"
  - "Generated-file manifest module (.kardio/generated.json) with SHA-256 user-edit detection, dry-run skip semantics, real-run refusal (kardio::gen::user_edited), and --force override"
  - "Marker-safe app/routes.blood updates (replace only BEGIN/END GENERATED regions, never manifest-tracked) and sequential 000N migrations (max+1, D-08)"
affects: [01-04, 01-05, 01-06, check, map, routes, sync, gen]

actuals:
  tokens: 34535
  tasks: 3
  commits: 3
plan_head_before: 5f30a5bc8402b51996de0f26c35edfb00584fed0
plan_head_after: bc862fb3e4a431cc16ad945aeccbf21da1f6b013

tech-stack:
  added: []
  patterns: ["unloaded declaration text parsed by kardio and lowered to plain Blood in app/generated (D-07)", "plan-then-write generator: classify every file against the SHA-256 manifest before any write; refuse atomically on user edits (D-09)", "marker-delimited shared-file updates for app/routes.blood (never manifest-tracked)", "strict identifier/field allowlists before any interpolation into Blood or SQL (T-01-11)"]

key-files:
  created:
    - src/cli/parse.blood
    - src/cli/lower.blood
    - src/cli/manifest.blood
    - src/cli/gen.blood
    - src/cli/gen_tests.blood
    - src/cli/manifest_tests.blood
    - src/cli/parse_tests.blood
  modified:
    - bin/kardio.blood

key-decisions:
  - "Migration paths reuse an existing NNNN_create_<table>.sql on re-runs (idempotent skip) and otherwise use max existing numeric prefix + 1, 4-digit padded (D-08)"
  - "Marker-managed app/routes.blood is excluded from the manifest hash check and user-edit refusal; whole-file gen outputs (including fullstack app/views/<snake>.blood) are manifest-tracked"
  - "lower_routes emits channels/streams as CHANNEL/STREAM entries in the single route_table() (plan-sanctioned alternative), sorted by (path, method, handler)"
  - "Generated create_<snake> action returns body.clone() so the prescribed (body: app.<Name>) signature passes Blood ownership checking (moved_read_param)"
  - "Dry-run user-edited files classify as skip with empty diff and exit 0; the same plan in a real run fails before any write with kardio::gen::user_edited unless --force"

patterns-established:
  - "GenPlanned {path, content, tracked} planner entries executed by one classify/write/manifest engine shared by all five kinds"
  - "apply_marker_block(existing, id, inner) preserves every byte outside the GENERATED markers and appends when absent"
  - "Job contract round-trip: declaration needs/fails/body -> lower_jobs sorted rows + verbatim body in app/generated/jobs.blood, so blood check sees undeclared service use at the lowered file"

requirements-completed: [CLI-05, MODE-03]

coverage:
  - id: D1
    description: "gen model --dry-run --json end-to-end (tracer): schema-shaped, write-free plan with sequential migration"
    requirement: "CLI-05"
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen model dry-run returns schema-shaped write-free plan"
        status: pass
      - kind: other
        ref: "built binary: kardio gen model Invoice --fields title:str,total:u64 --dry-run --json in a kardio.toml project -> 4 sorted create files (incl. model test), nothing written; missing --fields and missing kardio.toml -> exit 2 envelopes"
        status: pass
    human_judgment: false
  - id: D2
    description: "Manifest-protected real writes: idempotent skips, dry-run user-edit skip, real refusal without --force, --force restore"
    requirement: "CLI-05"
    verification:
      - kind: unit
        ref: "src/cli/manifest_tests.blood (2 tests) and src/cli/gen_tests.blood real/idempotent/user-edited/force tests"
        status: pass
      - kind: other
        ref: "built binary in a `kardio new` app: gen model writes manifest entries matching file SHA-256; appending an edit then re-running exits 1 with kardio::gen::user_edited; --dry-run exits 0 all-skip"
        status: pass
    human_judgment: false
  - id: D3
    description: "All five gen kinds dry-run and real, marker-safe routes, lowered routes/jobs compile"
    requirement: "CLI-05"
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood action/job/channel tests with ToolRunner.Live blood check in temp apps; src/cli/parse_tests.blood (9 tests)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Fullstack gen resource: per-resource app.views.<snake> view with bounded metadata, manifest-tracked and user-edit protected; temp app passes blood check/test"
    requirement: "MODE-03"
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen resource fullstack scaffolds everything and passes blood check and test"
        status: pass
      - kind: other
        ref: "built binary: two fullstack resources + scaffold index view coexist (app.views.invoice/customer/views), blood check exit 0"
        status: pass
    human_judgment: false
  - id: D5
    description: "Api-mode gen resource stays JSON-only (no view/asset/SEO artifacts or manifest view entry)"
    requirement: "MODE-03"
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen resource in api mode stays json only with no view artifacts"
        status: pass
      - kind: other
        ref: "built binary api app: gen resource + blood check exit 0, no app/views directory, no app/views/invoice manifest entry"
        status: pass
    human_judgment: false
  - id: D6
    description: "Job declaration bodies lower verbatim with sorted needs/fails so contract diagnostics surface via blood check"
    requirement: "CLI-05"
    verification:
      - kind: unit
        ref: "src/cli/parse_tests.blood job body tests; src/cli/gen_tests.blood#job declaration bodies lower verbatim so blood check sees contract use (check fails naming app/generated/jobs.blood + std.sys.Clock)"
        status: pass
    human_judgment: false

duration: 55min
completed: 2026-12-26
status: complete
---

# Phase 1 Plan 03: Code Generator Summary

**`kardio gen action|model|job|channel|resource` with schema-conformant dry-run diffs, static declaration parsing lowered to plain Blood 0.0.23, SHA-256 manifest user-edit protection, sequential migrations, marker-safe route blocks, and mode-aware fullstack resource views**

## Performance

- **Duration:** 55 min
- **Completed:** 2026-12-26
- **Tasks:** 3
- **Files modified:** 8 (7 created, 1 modified)

## Accomplishments
- `src/cli/parse.blood`: `ModelField`/`ModelDecl`/`RouteDecl`/`ChannelDecl`/`StreamDecl`/`JobDecl` (with raw `body: str`), strict `parse_fields` (implicit `id` primary key, type allowlist, duplicate rejection), model/route/channel/stream/job declaration parsers with middleware groups, `needs`/`fails` rows, comments, and `file:line` `kardio::parse::invalid_declaration` errors
- `src/cli/lower.blood`: `lower_models`/`lower_routes` (GeneratedRoute `route_table()` sorted by `(path, method)`, CHANNEL/STREAM entries, sorted middleware)/`lower_jobs` (sorted contract rows, verbatim body or `{}`, `job_table()`) emitting plain Blood 0.0.23 with no `@kardio.*`/`kardio.Table`
- `src/cli/manifest.blood`: `load_manifest` (absent = empty v1, malformed = `kardio::config::invalid`), `manifest_hash`, sorted `manifest_upsert`, atomic `save_manifest`, `is_user_edited`
- `src/cli/gen.blood`: all five kinds through one plan-classify-write engine — dry-run writes nothing (verified byte-identical), real runs write atomically, record every whole-file output in `.kardio/generated.json`, skip idempotent re-runs, report user-edited files as dry-run `skip`, and refuse before any write (`kardio::gen::user_edited`, exit 1) without `--force`; migrations are `000N_create_<table>.sql` at max+1 with validated SQL types; `app/routes.blood` updates only inside `// BEGIN/END GENERATED: <id>` markers and is never manifest-tracked
- Fullstack `gen resource` also scaffolds `app/views/<snake>.blood` in its own `namespace app.views.<snake>` with `PAGE_TITLE` (`<Name> - Kardio`, ≤59), `PAGE_DESCRIPTION` (77–126 chars), `PAGE_LANG`, and `pub fn render() -> str`, manifest-tracked like other whole-file outputs; api mode omits the view entirely (MODE-03). Temp apps after `gen resource` (one or two resources, plus channel/job/action) pass `blood check` (and `blood test` for resources)
- `bin/kardio.blood`: `Command.Gen` dispatch via `find_project_root("")` + `load_config` + `run_gen(root, config, kind, name, fields, dry_run, force)` with JSON/human rendering and envelope exits

## Task Commits

Each task was committed atomically:

1. **Task 1: Model declaration parser, model lowering, and `gen model --dry-run --json` end-to-end (tracer)** - `820a2a5` (feat)
2. **Task 2: Generated-file manifest, atomic real writes, idempotent skips, and user-edit protection** - `f335490` (feat)
3. **Task 3: All generator kinds, route marker blocks, route/job lowering, and mode-aware fullstack resource** - `bc862fb` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md only; STATE/ROADMAP owned by the orchestrator per dispatch constraints)

## Files Created/Modified
- `src/cli/parse.blood` - declaration structs, `parse_fields`, model/route/channel/stream/job parsers, `model_declaration_text`
- `src/cli/lower.blood` - `lower_models`, `lower_routes`, `lower_jobs` plain-Blood lowering
- `src/cli/manifest.blood` - generated-manifest load/upsert/save/hash/user-edited detection
- `src/cli/gen.blood` - `GenKind`, `parse_gen_kind`, `run_gen`, marker updater, all five kind planners, protected executor
- `bin/kardio.blood` - `Command.Gen` dispatch replacing the 01-01 stub for `gen`
- `src/cli/gen_tests.blood` - 24 tests: dry-run schema shape, numbering, diffs, manifest/idempotency/refusal/force, all kinds, mode-aware resources, temp-app check/test integration
- `src/cli/manifest_tests.blood` - manifest load/upsert/save/hash and malformed-JSON tests (2)
- `src/cli/parse_tests.blood` - parser round-trips, middleware scoping, job body capture, lowering shape tests (9)

## Decisions Made
- Re-running a generator reuses its existing `NNNN_create_<table>.sql` migration path so identical re-runs classify every file `skip` instead of minting a fresh migration number each time; new tables still get max+1 (D-08)
- `app/routes.blood` marker blocks are the only shared-file mechanism: exempt from manifest hashing/refusal, updated by replacing only marker-delimited bytes (Task 2 tested the updater directly; Task 3 tests it end-to-end through channel/resource)
- Channels/streams lower as `CHANNEL`/`STREAM` rows in the single `route_table()` rather than separate typed tables (the alternative the plan allows)
- The generated `create_<snake>` action returns `body.clone()` (see Deviations) to keep the prescribed `(body: app.<Name>) -> app.<Name>` signature compiling

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Generated create action returned a borrowed parameter**
- **Found during:** Task 3 (temp-app `blood check` integration test)
- **Issue:** `pub fn create_invoice(body: app.Invoice) -> app.Invoice { body }` fails Blood ownership checking (`moved_read_param`): a read-borrow parameter cannot be moved into the owned result.
- **Fix:** Body returns `body.clone()`; signature unchanged. Verified by the resource integration test (`blood check` + `blood test` green in the temp app) and a manual probe.
- **Files modified:** `src/cli/gen.blood`
- **Verification:** `blood check` ok in generated fullstack/api apps; gen_tests 24/24
- **Committed in:** `bc862fb`

**2. [Rule 1 - Lint] Removed 200+ needless clones and fixed lint findings to keep count 0**
- **Found during:** Tasks 1–3 (lint gate)
- **Issue:** Defensive `.clone()` calls on borrow parameters, an unmarked-Copy test struct, catch-all swallows in a test helper, a shadowed catch binding, and `let mut` syntax each broke the 0-finding gate or load.
- **Fix:** Span-driven clone removal (deduplicated by byte span), `@derive(Copy)` on the mirror `GtGenSummary`, named `diff.PatchError` variants with propagating `fail`, renamed the shadowed binding, dropped `let mut`.
- **Files modified:** `src/cli/parse.blood`, `src/cli/lower.blood`, `src/cli/gen.blood`, `src/cli/gen_tests.blood`, `src/cli/manifest_tests.blood`, `bin/kardio.blood`
- **Verification:** `blood lint --json` count 0; `blood check` ok; plan tests 35/35
- **Committed in:** `820a2a5`, `f335490`, `bc862fb`

**3. [Rule 2 - Test semantics] Task 1 update-diff test seeded a manifest entry after Task 2 semantics landed**
- **Found during:** Task 2 (existing gen test failure)
- **Issue:** Under D-09 semantics a differing file with no manifest entry is user-created and dry-run-classifies as `skip`, so the Task 1 "update" scenario (pre-written declaration, no manifest) no longer exercised the clean-update path.
- **Fix:** The test now seeds `.kardio/generated.json` with the old file's hash via `manifest_upsert`/`save_manifest`, preserving the applyable-diff assertion for the genuinely-clean update path; the unmanifested variant is covered by its own refusal test.
- **Files modified:** `src/cli/gen_tests.blood`
- **Verification:** gen_tests green
- **Committed in:** `f335490`

---

**Total deviations:** 3 auto-fixed (1 Rule 1 bug, 1 Rule 1 lint, 1 Rule 2 test-semantics)
**Impact on plan:** No scope change. The clone fix is required by Blood ownership rules for the prescribed action signature; the rest are lint-gate and test-scenario adaptations to the plan's own D-09 semantics.

## Known Stubs

| Stub | File | Line | Description |
|------|------|------|-------------|
| Generated resource view | `app/views/<snake>.blood` (generated output) | — | Phase 1 static `render() -> str` HTML/metadata stub per UI-SPEC; runtime serving arrives in Phase 5. Namespace/metadata/manifest contract is complete and tested |
| Generated jobs placeholder | `app/jobs/placeholder.blood` (seeded by `kardio new`, 01-02) | — | Intentional seed keeping the unloaded `app/jobs` glob non-empty; ignored by the job parser and lowered away by `gen job`/`gen resource` |

## Issues Encountered
- One span-driven clone-removal pass double-applied overlapping lint spans (duplicate `needless_clone`/`clone_in_loop` findings) and corrupted three lines; the spans were deduplicated in the fixer and the three lines repaired by hand, re-verified with check/test/lint. No corrupted content was committed.
- `blood test` on a single file can report cached passes without re-executing; final verification re-ran the plan suites and full suite fresh (98 passed).
- Pre-existing uncommitted changes in the working tree (docs/, schemas/, README.md, ROADMAP.md, .planning/*, AGENTS.md, CONTRIBUTING.md, untracked state/reports/research_notes) were left untouched per dispatch constraints; only this plan's files were staged, explicitly per path.

## Verification

| Check | Result |
|-------|--------|
| `blood test --json src/cli/gen_tests.blood src/cli/manifest_tests.blood src/cli/parse_tests.blood` | ok, 35 passed / 0 failed |
| `blood check` | ok |
| `blood lint --json` | count 0 |
| `blood test` (full suite) | ok, 98 passed / 0 failed |
| Built binary: new + gen resource/channel/job/action (fullstack) | all exit 0; `blood check` exit 0; views in `app.views.invoice`/`customer` beside `app.views` index |
| Built binary: api `gen resource` | exit 0; no `app/views/` dir, no view manifest entry; `blood check` exit 0 |
| Built binary: `gen --dry-run` | filesystem + manifest byte-identical (sha256sum snapshot diff empty) |
| Built binary: user-edited generated file | real run exit 1 `kardio::gen::user_edited`; dry-run exit 0 all-skip; missing `kardio.toml` exit 2 `kardio::config::missing` |

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Plan 01-04 (`map`/`routes`) can reuse `parse_route_declarations`/`parse_channel_declarations`/`parse_stream_declarations`/`parse_job_declarations` and the middleware scoping directly on seeded and generated apps.
- Plan 01-05 (`check`) can rely on `lower_jobs`/`lower_routes` refresh semantics (verbatim job bodies + sorted rows surface contract diagnostics at `app/generated/*`) and on the manifest/`is_user_edited` predicates for stale-generated detection.
- `apply_marker_block` is available as the shared marker-region updater for any later shared-file generation.

## Self-Check: PASSED

- All 8 created/modified files verified on disk (`src/cli/{parse,lower,manifest,gen,gen_tests,manifest_tests,parse_tests}.blood`, `bin/kardio.blood`)
- Commits `820a2a5`, `f335490`, `bc862fb` verified ancestors of HEAD; `git rev-list --count 5f30a5b..HEAD` = 3 at SUMMARY write
- `blood check` ok; plan suites 35/35; full suite 98/98; `blood lint --json` count 0; binary smokes (both modes, dry-run byte-identity, user-edit refusal, missing-config exit 2) verified
- Working tree contains only the pre-existing unrelated dirty files listed by the orchestrator; no `STATE.md`/`ROADMAP.md` changes were made by this plan

---
*Phase: 01-cli-and-agent-contract*
*Completed: 2026-12-26*
