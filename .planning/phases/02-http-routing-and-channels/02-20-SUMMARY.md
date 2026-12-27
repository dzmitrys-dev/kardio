---
phase: 02-http-routing-and-channels
plan: 20
subsystem: cli/http
tags: [workspace-fixture, generated-app, scaffold, templates, acceptance-gate, docs-sync, recordings, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-01
    provides: "Blood 0.0.24 toolchain/lock migration"
  - phase: 02-http-routing-and-channels
    plan: 02-05
    provides: "kardio.Http/Http.Memory, Routes/Routes lowering, Json/Created extraction"
  - phase: 02-http-routing-and-channels
    plan: 02-09
    provides: "middleware Next chains, security baseline"
  - phase: 02-http-routing-and-channels
    plan: 02-16
    provides: "WebSocket realtime runtime"
  - phase: 02-http-routing-and-channels
    plan: 02-17
    provides: "Phase 2 static checks and introspection"
  - phase: 02-18
    provides: "check --deploy and effective config"
  - phase: 02-19
    provides: "generated server/startup/deprecation/Http.Memory helpers"
provides:
  - "Committed tests/fixtures/app_workspace/ workspace fixture: workspace.blood root manifest + generated v0.0.24 package.lock, fullstack app with DX-01 arrow routes, health/create_user/profile/events actions, auth middleware, room channel + pkg/verify companion model spec, startup, deterministic memory prelude, Http.Memory smoke/http tests, generated server/routes/helpers/models/jobs"
  - "src/cli/workspace_tests.blood: real-copy temp workspace materializer (no symlinks), blood check/test/lint/model-spec/HTTP-memory runner, kardio CLI check/routes/map/test --changed assertions, deploy acceptance matrix, builtin health markers, strict map shape, template drift, schemas JSON validity, requirement-to-test coverage"
  - "Scaffold JSON create example in both modes: app/models/user.blood + app/actions/create_user.blood (kardio.Json<app.User> -> kardio.Created<app.User>, empty name -> 422), post \"/users\" => create_user route, generated route/helper/model templates, Http.Memory 201/422 smoke tests; 25 fullstack / 22 API files"
  - "Lowering fixes from real generated-app compile: channel event decode syntax, topic_from_key borrow, exhaustive catch arms, handler/middleware needs propagation into dispatch/layer, channel state clone removal, middleware/channel call ? inside try"
  - "check_tests acceptance test for rendered template defaults and deploy secure/pristine/insecure/crypto-memory matrix"
  - "Docs/status sync: docs/IMPLEMENTATION-NOTES.md (fixture, lowering fixes, limitations, requirement checklist), docs/CLI.md, docs/SPEC.md, templates/SKILLS.md + SKILLS_MD mirror, README.md, ROADMAP.md, CHANGELOG.md, site status/data/pages, refreshed site/src/recorded/*.json"
affects: [phase-03, phase-05, phase-06, phase-07, phase-09, phase-2.1, phase-2.2]

actuals:
  tokens: 59357
  tasks: 3
  commits: 5
  plan_head_before: 32848f56be8d02cd6441fe49c889e912cfaf5334
  plan_head_after: 4d62c657e039130a3bf0b825aa741da915da5cc1

tech-stack:
  added: []
  patterns:
    - "Blood 0.0.24 workspace fixture uses root workspace.blood (not package.blood) plus one generated root package.lock; member packages use real copied dirs (no symlinks) and workspace-relative unloaded paths"
    - "Tests materialize the repo kardio package + fixture app into TempDir, run real blood check/test/lint/lint-json and kardio CLI functions; heavy compiler tests declare @timeout(ms: 120000)"
    - "Scaffold includes a JSON create example route/action/model exercised through kardio.Http.Memory (201 Created, 422 ValidationError) in both fullstack and API modes"
    - "Generated route lowering propagates handler/middleware needs into route dispatch/advance/wrapper functions and the kardio.Routes layer; catch blocks are exhaustive over declared fails without unreachable _ arms"
    - "Requirement-to-test coverage is enforced by a workspace test asserting every Phase 2 requirement maps to an existing test file and named test marker"

key-files:
  created:
    - tests/fixtures/app_workspace/workspace.blood
    - tests/fixtures/app_workspace/package.lock
    - tests/fixtures/app_workspace/app/package.blood
    - tests/fixtures/app_workspace/app/kardio.toml
    - tests/fixtures/app_workspace/app/app/routes.blood
    - tests/fixtures/app_workspace/app/app/actions/health.blood
    - tests/fixtures/app_workspace/app/app/actions/create_user.blood
    - tests/fixtures/app_workspace/app/app/actions/profile.blood
    - tests/fixtures/app_workspace/app/app/actions/events.blood
    - tests/fixtures/app_workspace/app/app/models/health.blood
    - tests/fixtures/app_workspace/app/app/models/user.blood
    - tests/fixtures/app_workspace/app/app/channels/room.blood
    - tests/fixtures/app_workspace/app/app/middleware/auth.blood
    - tests/fixtures/app_workspace/app/app/startup.blood
    - tests/fixtures/app_workspace/app/app/generated/server.blood
    - tests/fixtures/app_workspace/app/app/generated/routes.blood
    - tests/fixtures/app_workspace/app/app/generated/http_helpers.blood
    - tests/fixtures/app_workspace/app/app/generated/models.blood
    - tests/fixtures/app_workspace/app/app/generated/jobs.blood
    - tests/fixtures/app_workspace/app/tests/prelude.blood
    - tests/fixtures/app_workspace/app/tests/smoke_tests.blood
    - tests/fixtures/app_workspace/app/tests/http_memory_tests.blood
    - tests/fixtures/app_workspace/app/tests/channels/room_model_tests.blood
    - src/cli/workspace_tests.blood
  modified:
    - src/cli/lower.blood
    - src/cli/templates.blood
    - src/cli/codegen.blood
    - src/cli/templates_tests.blood
    - src/cli/new_tests.blood
    - src/cli/mode_tests.blood
    - src/cli/gen_tests.blood
    - src/cli/check_tests.blood
    - src/cli/map_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/http_helpers_tests.blood
    - src/cli/testcmd_tests.blood
    - src/cli/tls_tests.blood
    - src/cli/parse_tests.blood
    - docs/IMPLEMENTATION-NOTES.md
    - docs/CLI.md
    - docs/SPEC.md
    - templates/SKILLS.md
    - README.md
    - ROADMAP.md
    - CHANGELOG.md
    - site/src/data/status.ts
    - site/src/content/docs/docs/{agents,contracts,index,project-structure,quickstart,security,status,testing}.mdx
    - site/src/recorded/{gen,help,map,new,routes}.json

key-decisions:
  - "Workspace root manifest is workspace.blood per Blood 0.0.24 syntax (the plan's package.blood path is invalid for a workspace root); the fixture commits workspace.blood + generated package.lock with kardio/verify deps pinned to v0.0.24"
  - "Generated scaffolds include a minimal JSON create example (app/actions/create_user.blood + app/models/user.blood + POST /users) so Http.Memory smoke tests exercise kardio.Json -> kardio.Created 201 and ValidationError 422 in both fullstack and API modes (25/22 files)"
  - "Lowering bug fixes: channel event decode uses try/catch without bogus match, topic_from_key no move, exhaustive catch arms omit _, handler/middleware needs propagate to dispatch/advance/wrapper/layer, channel state update drops needless clone"
  - "Middleware fixture auth uses needs { } + fails { kardio.Unauthorized }; non-empty middleware needs are documented as an open limitation because Blood 0.0.24 stored fn pointers (kardio.Next) cannot carry needs"
  - "Acceptance tests use @timeout(ms: 120000) on compiler-spawning tests because parallel Blood test execution can exceed the 30s default"
  - "Pre-existing concurrent working-tree edits (PROJECT.md, AGENTS.md, CONTRIBUTING.md, docs/research/*) were left untouched/unstaged; ROADMAP/SPEC pre-existing linq/phase-gate hunks were excluded from this plan's commits and restored in the working tree"
  - "Site recordings refreshed via KARDIO_BIN=./kardio-bin npm --prefix site run record; docs/status labels now distinguish working Phase 2 runtime from planned dev/build/database/auth/full-Hub/admin work"

patterns-established:
  - "Committed workspace fixture + temp real-copy materializer is the canonical generated-app acceptance harness (no symlinks, no hand-edited lock hashes, deterministic memory layers, no Docker/ports/network)"
  - "Scaffold smoke tests demonstrate JSON create 201 and validation 422 through Http.Memory in both app modes; generated Http.Memory helpers mirror fixture routes"
  - "Acceptance gate test maps every Phase 2 requirement ID to an existing test file/named marker and fails when any is missing"
  - "Known limitations are documented honestly in IMPLEMENTATION-NOTES and not masked as working"

requirements-completed: [HTTP-01, HTTP-07, DX-01, RT-01, TOOL-01, DOCS-01]

coverage:
  - id: D1
    description: "Committed app_workspace fixture (workspace manifest/lock, DX-01 routes, handlers, middleware, channel module + verify model spec, startup, prelude, Http.Memory tests, generated files) and temp-copy runner prove generated-app check/test/lint/model-spec/HTTP-memory/CLI behavior"
    requirement: "HTTP-01"
    verification:
      - kind: integration
        ref: "src/cli/workspace_tests.blood#workspace fixture app passes check test lint model spec and CLI checks"
        status: pass
      - kind: unit
        ref: "src/cli/workspace_tests.blood#workspace fixture has no symlinks and materializes cleanly"
        status: pass
      - kind: integration
        ref: "src/cli/new_tests.blood#generated fullstack app passes blood check test and lint"
        status: pass
      - kind: integration
        ref: "src/cli/new_tests.blood#generated api app passes blood check test and lint"
        status: pass
    human_judgment: false
  - id: D2
    description: "Scaffold JSON create flow and templates/tests sync (kardio.Json/Created 201 + 422 smoke in both modes, generated helpers/routes/models, counts, detach updates)"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/templates_tests.blood#generated route templates match lower_routes output for fresh apps"
        status: pass
      - kind: integration
        ref: "src/cli/new_tests.blood#generated fullstack app passes blood check test and lint"
        status: pass
      - kind: integration
        ref: "src/cli/new_tests.blood#generated api app passes blood check test and lint"
        status: pass
    human_judgment: false
  - id: D3
    description: "Phase 2 acceptance gate: routes builtin health markers/DX-01 fields, strict map shape, template drift, schema JSON validity, deploy secure/pristine/insecure/crypto-memory matrix, requirement-to-test coverage"
    requirement: "TOOL-01"
    verification:
      - kind: integration
        ref: "src/cli/workspace_tests.blood#phase 2 acceptance gate routes map deploy templates schemas and coverage"
        status: pass
      - kind: integration
        ref: "src/cli/check_tests.blood#phase 2 acceptance gate deploy matrix and rendered template defaults"
        status: pass
      - kind: unit
        ref: "blood test --json src/cli/workspace_tests.blood src/cli/checks_phase2_tests.blood src/cli/deprecation_tests.blood src/cli/toolchain_tests.blood -> 26 passed"
        status: pass
    human_judgment: false
  - id: D4
    description: "Docs/status/site sync and refreshed recordings (IMPLEMENTATION-NOTES, CLI, SPEC, SKILLS mirror, README, ROADMAP, CHANGELOG, site pages/status, recorded outputs)"
    requirement: "DOCS-01"
    verification:
      - kind: unit
        ref: "src/cli/templates_tests.blood#embedded templates match templates files byte-for-byte"
        status: pass
      - kind: other
        ref: "KARDIO_BIN=$PWD/kardio-bin npm --prefix site run record:check"
        status: pass
      - kind: other
        ref: "node scripts/check-presentation.mjs origin/main -> 0 errors, 0 warnings"
        status: pass
    human_judgment: false
  - id: D5
    description: "Manual-only verification rows: real socket/SO_REUSEPORT + SIGTERM drain and production proxy/TLS preflight"
    verification: []
    human_judgment: true
    rationale: "Requires a real OS socket/process lifecycle and a real proxy/TLS deployment; native build of kardio.Http.run is also currently blocked by a Blood 0.0.24 fork-capture ownership error (documented in IMPLEMENTATION-NOTES and below). Exact commands and expected outcomes are recorded for a human/CI smoke."

duration: 45min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 20: Workspace Fixture, Scaffold Sync, and Phase 2 Acceptance Gate Summary

**Committed app_workspace fixture + real-copy runner prove generated-app check/test/lint, Http.Memory 201/422 and channel verify-model flows; scaffold templates synced with JSON create smoke; Phase 2 acceptance gate, docs/status audit and recordings are green on Blood 0.0.24**

## Performance

- **Duration:** 45 min
- **Started:** 2026-12-27T14:25:00Z
- **Completed:** 2026-12-27T15:10:19Z
- **Tasks:** 3/3
- **Files changed:** 73 files across the three task commits (created 37 fixture/test files + modified 36 source/test/docs/site files)

## Accomplishments

- Added `tests/fixtures/app_workspace/`: committed root `workspace.blood` (Blood 0.0.24 workspace syntax) + generated v0.0.24 `package.lock` (8 locked deps incl. `verify`), and a fullstack fixture app with DX-01 arrow routes (`GET /health`, `GET /`, `POST /users`, `group "/api"` + `middleware "auth"` + `/profile`, `channel "/rooms/:room_id" => room`, `stream "/events" => events`), handlers, `app/models/{health,user}.blood`, `app/channels/room.blood` + `tests/channels/room_model_tests.blood` (`verify.Model`/`verify.spec` explore/conform/liveness), `app/middleware/auth.blood`, `app/startup.blood`, deterministic `tests/prelude.blood` (all Phase 2 memory layers + `Http.Memory`), `tests/http_memory_tests.blood` (201 Created JSON, 422 validation field errors, auth middleware 401/200, builtin live/ready 200/no-store), and generated server/routes/helpers/models/jobs.
- Added `src/cli/workspace_tests.blood`: `ws_materialize` copies the real `kardio` package (`src/`, `bin/`, stripped workspace grants) + fixture app into a `TempDir` (no symlinks), asserts blood check/test/lint (0 lint findings), channel model spec + Http.Memory test execution, kardio check/routes/map/test --changed JSON shapes, deploy secure/pristine/insecure/crypto-memory behavior, template byte-identity, schema JSON validity, and a 22-entry Phase 2 requirement-to-test coverage mapping.
- Fixed lowering bugs uncovered by the first real workspace compile of a generated app with needs/middleware/channels/streams: channel event decode (`try { decode? } catch`), `topic_from_key(key)` borrow, exhaustive catch arms (no unreachable `_`), handler/middleware needs propagation into route dispatch/advance/wrapper and `kardio.Routes`, channel `?` inside `try`, needless `connection_id.clone()`.
- Synced scaffold templates and tests: both modes now scaffold `app/models/user.blood` + `app/actions/create_user.blood` (`kardio.Json<app.User>` → `kardio.Created<app.User>`, empty name → 422) and `post "/users" => create_user`, generated route/helper/model drift templates, and Http.Memory 201/422 smoke tests; fullstack = 25 files, API = 22 files; detached compiler tests unload the kardio-typed action and type/name collisions resolved.
- Extended `check_tests.blood` with rendered-template defaults + deploy matrix acceptance; updated `IMPLEMENTATION-NOTES.md` (fixture/runner/lowering fixes, consolidated known limitations, requirement checklist), `docs/CLI.md`, `docs/SPEC.md`, `templates/SKILLS.md` (+ byte-identical `SKILLS_MD` mirror), `README.md`, `ROADMAP.md`, `CHANGELOG.md`, site `status.ts`/docs pages, and refreshed `site/src/recorded/*.json` with the rebuilt `./kardio-bin`.
- Final acceptance evidence: repo `blood check` ok, `blood test --json` 531 picked / 531 passed / 0 failed / 0 refused, `blood lint --json` count 0; verify_app check ok/test 1 passed/lint 0; workspace fixture test green; `record:check` pass; presentation check 0 errors 0 warnings; site build clean (482 valid links).

## Task Commits

Each task was committed atomically:

1. **Task 1: Create committed workspace fixture app and temp-copy runner** - `7cf2ed7` (feat)
2. **Task 2: Sync scaffold/prelude/smoke templates and scaffold tests** - `ed26c76` (feat)
3. **Task 3: Phase 2 acceptance gate, docs/status audit and recordings** - `4d62c65` (feat)

**Plan metadata:** committed separately as `docs(02-20): complete ... plan` (this SUMMARY.md, STATE.md, ROADMAP.md, REQUIREMENTS.md).

_Note: two unrelated commits (`9ff1261 docs(03): capture phase context`, `4c5a42c docs(state): record phase 3 context session`) by a concurrent session landed between Task 1 and Task 2; the measured ledger count (5) includes them, while this plan's commits are the three listed above._

## Files Created/Modified

- `tests/fixtures/app_workspace/**` — committed workspace manifest/lock + complete Phase 2 fixture app (routes/handlers/channel/middleware/startup/prelude/generated/tests).
- `src/cli/workspace_tests.blood` — temp-copy materializer + acceptance gate + requirement coverage.
- `src/cli/lower.blood` — generated-app compile fixes (decode/topic/catch/needs/clone/`?`).
- `src/cli/templates.blood`, `src/cli/codegen.blood` — JSON create scaffold, generated route/helper/model templates, synced SKILLS_MD.
- `src/cli/{templates,new,mode,gen,check,map,routes,http_helpers,testcmd,tls,parse,workspace}_tests.blood` — scaffold counts, route/helper/map expectations, detach lists, acceptance tests, timeouts.
- `docs/IMPLEMENTATION-NOTES.md`, `docs/CLI.md`, `docs/SPEC.md`, `templates/SKILLS.md`, `README.md`, `ROADMAP.md`, `CHANGELOG.md` — docs/status sync.
- `site/src/data/status.ts`, `site/src/content/docs/docs/*.mdx`, `site/src/recorded/*.json` — site status/pages and refreshed recordings.

## Decisions Made

- Workspace root manifest is `workspace.blood` (Blood 0.0.24 syntax); the plan's `package.blood` path at workspace root is not accepted by Blood (verified). Fixture commits `workspace.blood` + generated root `package.lock`; member packages stay real copies with no symlinks.
- Added a minimal JSON create scaffold example in both modes so `TESTS_SMOKE`/`TESTS_SMOKE_API` genuinely exercise `kardio.Json` → `kardio.Created` 201 and ValidationError 422 through `Http.Memory` (25 fullstack / 22 API files); generated templates regenerated from real lowering.
- Middleware `needs` row is required/parsed by check, but Blood 0.0.24 stored `fn` pointers (`kardio.Next`) cannot carry `needs`; fixture middleware uses `needs { }` + `fails { kardio.Unauthorized }` and the limitation is documented.
- Heavy compiler-spawning tests use `@timeout(ms: 120000)` to stay stable under parallel `blood test` execution.
- Pre-existing concurrent working-tree docs edits were left uncommitted/restored; only this plan's ROADMAP/SPEC hunks were committed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Lowering generated invalid or incomplete code for real apps**
- **Found during:** Task 1 (first temp-workspace compile of generated app)
- **Issue:** Channel event decode emitted invalid `match try { ... }`; `topic_from_key(move key)` violated view borrow; catch blocks emitted unreachable `_` arms; handler/middleware `needs` were not propagated to generated dispatch/advance/wrapper functions or `kardio.Routes`; channel lifecycle calls lacked `?` inside `try`; channel state update had a needless `connection_id.clone()` (lint).
- **Fix:** Updated `lower.blood` accordingly and added/updated parser lowering assertions.
- **Files modified:** `src/cli/lower.blood`, `src/cli/parse_tests.blood`
- **Verification:** `tests/fixtures/app_workspace` compiles and passes `blood check`, `blood test` (6/6), `blood lint --json` (count 0).
- **Committed in:** `7cf2ed7`

**2. [Rule 3 - Blocking] Workspace fixture root manifest replaced with `workspace.blood`**
- **Found during:** Task 1 (Blood guide/package probe)
- **Issue:** Blood 0.0.24 refuses a `Workspace` declaration in `/package.blood`; a workspace root uses `workspace.blood`.
- **Fix:** Fixture commits `tests/fixtures/app_workspace/workspace.blood` + root `package.lock`; runner copies them. Documented in IMPLEMENTATION-NOTES and summary.
- **Files modified:** `tests/fixtures/app_workspace/workspace.blood`, `tests/fixtures/app_workspace/package.lock`, `src/cli/workspace_tests.blood`
- **Verification:** `blood check/test/lint` pass in materialized workspace.
- **Committed in:** `7cf2ed7`

**3. [Rule 3 - Blocking] Scaffold/workspace test updates for new JSON create files and parallel compiler timeouts**
- **Found during:** Task 2 (template/count/detach updates, parallel test runs)
- **Issue:** Adding `app/actions/create_user.blood` + `app/models/user.blood` changed scaffold counts/routes/helper output; detached compiler tests without kardio deps could not compile the kardio-typed action; app.User type collided with a test type; heavy compiler tests timed out under parallel execution.
- **Fix:** Updated counts/routes/map/manifest/helper tests, added the action to unload lists in non-workspace compiler tests, renamed helper test types, and added `@timeout(ms: 120000)` to heavy workspace tests.
- **Files modified:** `src/cli/{templates,codegen,templates_tests,new_tests,mode_tests,gen_tests,check_tests,map_tests,routes_tests,http_helpers_tests,testcmd_tests,tls_tests,workspace_tests}.blood`
- **Verification:** full suite 531/531 passed.
- **Committed in:** `ed26c76` / `4d62c65`

**4. [Rule 2 - Missing Critical] Updated existing CHANGELOG.md (plan said it did not exist)**
- **Found during:** Task 3 (docs audit)
- **Issue:** `CHANGELOG.md` is tracked; its "Not yet: no HTTP server" section became false.
- **Fix:** Updated `CHANGELOG.md` Works/Changed/Not yet sections with Phase 2 reality and planned items.
- **Committed in:** `4d62c65`

**5. [Rule 2 - Missing Critical] Documented native build blocker for real socket smoke**
- **Found during:** Task 3 (manual-only verification attempt)
- **Issue:** `blood build app.generated.main` (actual program resolution; generated package entry is `app.generated.server.main`) fails on Blood 0.0.24 with ownership `UseUninit` on the `Http.run` shard `fork` capture in `src/http/runtime.blood`; `blood check` and `Http.Memory` tests still pass.
- **Fix:** Documented honestly in `docs/IMPLEMENTATION-NOTES.md` known limitations and in this summary's manual-only steps; no speculative runtime refactor was attempted under this plan.
- **Committed in:** `4d62c65` (included in Task 3 commit)

---

**Total deviations:** 5 auto-fixed/documented (2 bugs/blocking lowering, 1 workspace syntax, 1 scaffold-test ripple, 1 docs/changelog + limitation disclosure)
**Impact on plan:** No scope creep; fixes were required to make the committed generated-app fixture compile, test, and pass scaffold tests, and to keep docs truthful about the discovered native-build blocker.

## Issues Encountered

- First real workspace compile exposed lowering defects (decode/topic/needs/catch/`?`) — fixed in `7cf2ed7`; these were not caught by earlier lowering-only tests because generated routes were unloaded in detached fixtures.
- Middleware with non-empty `needs` cannot compile through `kardio.Next` (stored fn pointers cannot carry needs in Blood 0.0.24). Fixture auth middleware uses `needs { }` + `fails { kardio.Unauthorized }`; limitation recorded in `IMPLEMENTATION-NOTES.md`.
- Native `blood build` of the generated server currently hits a Blood 0.0.24 ownership error (`UseUninit`) in the `Http.run` shard `fork` loop; the program resolves as `app.generated.main` while package.blood carries `app.generated.server.main`. Real socket/SIGTERM smoke is therefore blocked and documented; this does not affect `blood check/test/lint` or `Http.Memory` acceptance.
- Concurrent session landed phase-3 context commits (`9ff1261`, `4c5a42c`) during execution; they are unrelated and included in ledger range only. Pre-existing working-tree edits (`.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, `docs/research/*`) were left untouched/unstaged; pre-existing ROADMAP/SPEC hunks were restored after committing only this plan's hunks.

## Known Stubs

None — fixture tests/generated files are wired to real runtime layers or intentionally document manual-only rows; no placeholder data cheats the acceptance checks.

## Threat Flags

None — changes stay within the plan threat model: fixture workspace copies real `kardio` files with no symlinks and generated locks, no literal secrets in fixture config (only `env:KARDIO_SECRET_KEY` reference), no network/ports/Docker in tests, deploy tests never echo secrets, and all acceptance failures are explicit.

## Manual-Only Verification Steps (from 02-VALIDATION.md)

These are recorded as post-phase manual/CI smoke steps, not automated port/network tests.

### (a) Real socket / SO_REUSEPORT + SIGTERM drain smoke

Materialize a throwaway workspace (same layout as `ws_materialize`):

```sh
tmp=$(mktemp -d)
cp -r tests/fixtures/app_workspace "$tmp/ws"
mkdir -p "$tmp/ws/kardio"
cp -r package.blood src bin "$tmp/ws/kardio/"
python3 - "$tmp/ws/kardio/package.blood" <<'PY'
import sys
p=sys.argv[1]; t=open(p).read(); i=t.find('    grants: [')
open(p,'w').write(t[:i]+'}\n' if i>=0 else t)
PY
```

Expected normal flow (after the `Http.run` fork-capture follow-up is resolved):

```sh
cd "$tmp/ws/app"
blood build app.generated.main -o ../app-server   # expected exit 0; current 0.0.24 stops with UseUninit in src/http/runtime.blood
# edit kardio.toml [server] bind to a free loopback port, e.g. 127.0.0.1:43117
../app-server &
pid=$!
curl -sS -i http://127.0.0.1:43117/health/live    # expected 200 (live)
curl -sS -i http://127.0.0.1:43117/health/ready   # expected 200 + Cache-Control: no-store
# start an in-flight request/EBS/SSE stream, then:
kill -TERM $pid
# expected: /health/ready becomes 503 during drain, listener stops accepting new connections,
# in-flight work finishes within drain_ms (5000ms default), process exits 0 before deadline,
# no orphan app-server processes remain (pgrep -f app-server -> empty)
```

Current observed result on Blood 0.0.24: `blood build app.generated.main` stops with `[lower] unsupported ownership: BIR ownership rule UseUninit ... kardio.Http.run at src/http/runtime.blood` (and `blood build app.generated.server.main` reports entry not found); recorded as an open limitation.

### (b) Production proxy/TLS preflight smoke

Using the same materialized `$tmp/ws/app`:

```sh
cd "$tmp/ws/app"
export KARDIO_SECRET_KEY="phase2-smoke-secret-0123456789abcdef"  # 32+ non-placeholder bytes
/path/to/kardio-bin check --deploy --json                        # expected returncode 0, ok true, checked_contracts 9
unset KARDIO_SECRET_KEY
/path/to/kardio-bin check --deploy --json                        # expected returncode 1, ok false, kardio::security::secret_missing
# set cookie_secure=false / csp="off" / csrf="off" in kardio.toml:
/path/to/kardio-bin check --deploy --json                        # expected returncode 1 with cookie_insecure, csp_disabled, csrf_weak and patch diffs
# set [security] crypto = "memory":
/path/to/kardio-bin check --deploy --json                        # expected returncode 1 with crypto_memory_in_prod and patch setting crypto="live"
# set [profiles.prod] tls = "direct-dev" or bind = "0.0.0.0:4000":
/path/to/kardio-bin check --deploy --json                        # expected errors direct_in_prod / nonloopback_bind with patch hints (direct TLS refused)
```

Expected outcome: all secure/preflight cases match the automated acceptance matrix (`workspace_tests` + `check_tests`); the pristine missing-secret case fails closed; insecure TLS/crypto/limits emit stable codes and patches; no secret value appears in output. The real Caddy/nginx proxy deployment and direct-dev TLS WebSocket refusal (501 `websocket_tls_unsupported`) remain manual/operational checks.

## Verification Evidence

- `blood test --json src/cli/workspace_tests.blood src/cli/checks_phase2_tests.blood src/cli/deprecation_tests.blood src/cli/toolchain_tests.blood` -> `ok: true`, picked 26, passed 26, failed 0, refused 0
- `blood test --json` (full repo) -> `ok: true`, picked 531, passed 531, failed 0, skipped 0, refused 0
- `blood check --json` -> `ok: true`
- `blood lint --json` -> `schema_version:1, count:0`
- `(cd tests/fixtures/verify_app && blood check && blood test && blood lint --json)` -> check ok, 1 passed, lint count 0
- Workspace fixture via `workspace_tests.blood`: `blood check` ok, `blood test` 6/6 (incl. channel model spec + Http.Memory tests), `blood lint --json` count 0
- `KARDIO_BIN="$PWD/kardio-bin" npm --prefix site run record:check` -> pass
- `node scripts/check-presentation.mjs origin/main` -> `0 errors, 0 warnings`
- `npm --prefix site run build` -> build complete, 482 valid local links

## Next Phase Readiness

- Phase 2 is end-to-end accepted on Blood 0.0.24 for the generated-app workspace fixture, scaffolded fullstack/API apps, checks/deploy preflight, introspection, schemas and docs/recordings.
- Open follow-ups documented: native `Http.run` shard fork-capture ownership error and generated `entry` name mismatch block real socket smoke; middleware non-empty `needs` needs a continuation redesign; `std.crypto` unaudited; TLS proxy boundary/direct-dev WS unsupported; OTel Phase 7; full Hub Phase 9; DB/views/auth/build/dev/admin phases remain planned.

---

*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED
