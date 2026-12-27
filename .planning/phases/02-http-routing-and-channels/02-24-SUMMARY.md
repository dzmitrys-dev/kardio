---
phase: 02-http-routing-and-channels
plan: 24
subsystem: http
tags: [health, health-details-token, generated-server, provide-ordering, wr-09, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-12
    provides: "Health.Custom(HealthSettings{details_token}), health_details_token_for resolution, constant-time header compare, and [server] health_details_token parsing in src/cli/project.blood"
provides:
  - "ServerSettings.health_details_token carries the parsed env:/file: reference through effective_server_settings; Http.run needs Health and no longer provides Health.Memory internally, so caller/template Health layers resolve unshadowed"
  - "GENERATED_SERVER resolves the reference after Startup.configure via env/file lookups + health_details_token_for and provides Health.Custom(HealthSettings{details_token}) in the same provide that instantiates Http.run; resolved None stays status-only with no Health.Memory emitted"
  - "App startup override wins: configure() runs before resolution (settings reference), and custom-runtime Health layers are effective because Http.run holds no internal Health provide"
affects: [02-30]

actuals:
  tokens: 6572
  tasks: 3
  commits: 6
  plan_head_before: 75ce8868343f77d2b3256911a1524e6d825ac55e
  plan_head_after: 8ab46e0

tech-stack:
  added: []
  patterns:
    - "Instantiation-site selection: a layer's needs bind where the layer is instantiated, so framework service selection for Http.run lives in the generated provide that instantiates it — never in a nested inner provide"
    - "Resolve-after-configure: startup secret resolution runs after Startup.configure so app settings overrides win over kardio.toml (D-31)"

key-files:
  created: []
  modified:
    - src/http/runtime.blood
    - src/http/runtime_tests.blood
    - src/http/health_tests.blood
    - src/cli/project.blood
    - src/cli/templates.blood
    - src/cli/templates_tests.blood
    - src/cli/workspace_tests.blood
    - tests/fixtures/app_workspace/app/app/generated/server.blood
    - tests/fixtures/app_workspace/app/.kardio/generated.json

key-decisions:
  - "Http.run takes Health in needs and drops its internal Health.Memory provide: delete-before-probe evidence (service_wiring refusals) showed the Health service default does not auto-fill, and Telemetry-style caller provision is the compiling equivalent"
  - "One unconditional Health.Custom(HealthSettings{details_token: resolved Option}) in the generated provide: Blood refuses two providers for one service in a list (ambiguous_provider), and provide-nothing does not compile once Http.run needs Health; resolved None is status-only, behavior-identical to Memory for details"
  - "Token resolution is inline in startup_main after Startup.configure, mirroring bootstrap_crypto_material env/file lookups; the resolved value never enters generated source (only the reference travels in settings)"
  - "App-override pin rewritten to instantiation-site semantics after the first RED run falsified the nested-rewire hypothesis: same-provide app layer wins, nested inner layer does not rewire an instantiated stack (third segment pins this)"

patterns-established:
  - "Framework selection for Http.run services lives in the caller provide that instantiates Http.run; Http.run itself provides no caller-overridable service"
  - "Detailed health diagnostics stay fail-closed: no configured/resolved token means status-only in generated, direct, and test compositions alike"

requirements-completed: [HEALTH-01]

coverage:
  - id: D1
    description: "Configured health_details_token reaches the generated runtime: correct header yields details, wrong/missing stays status-only, idempotently; no-token default unchanged"
    requirement: "HEALTH-01"
    verification:
      - kind: unit
        ref: "src/http/health_tests.blood#configured health details token from effective settings enables details only with matching header"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#generated server resolves health_details_token and provides Health.Custom without Health.Memory"
        status: pass
      - kind: integration
        ref: "src/cli/workspace_tests.blood#generated server template with health_details_token builds in workspace"
        status: pass
    human_judgment: false
  - id: D2
    description: "App Health layer/token overrides the config-derived selection in the generated composition position"
    requirement: "HEALTH-01"
    verification:
      - kind: unit
        ref: "src/http/health_tests.blood#app health layer in generated composition position overrides config token"
        status: pass
    human_judgment: false
  - id: D3
    description: "Direct Http.run compositions without a custom Health layer stay status-only; drain ordering green without an internal Health provide"
    requirement: "HEALTH-01"
    verification:
      - kind: unit
        ref: "src/http/runtime_tests.blood#settings health token alone does not enable details without custom health layer"
        status: pass
      - kind: unit
        ref: "src/http/runtime_tests.blood#runtime drain flips health readiness before listener shutdown and rejects new work"
        status: pass
    human_judgment: false

duration: 8 min
completed: 2026-12-27
status: complete
commits: 6
plan_head_before: 75ce8868343f77d2b3256911a1524e6d825ac55e
plan_head_after: 8ab46e0
---

# Phase 2 Plan 24: Health Details Token Wiring (WR-09) Summary

**`[server] health_details_token` now reaches the runtime end-to-end — settings carry the reference, generated servers resolve it after `Startup.configure` into `Health.Custom`, and `Http.run` no longer shadows caller Health layers.**

## Performance

- **Duration:** 8 min
- **Started:** 2026-12-27T17:04:21Z
- **Completed:** 2026-12-27T17:12:42Z
- **Tasks:** 3
- **Files modified:** 9

## Accomplishments
- WR-09 closed at HEAD: `effective_server_settings` carries `health_details_token` into `ServerSettings` (new field, default `None` keeps every existing literal compiling); `Http.run` needs `Health` and its unconditional internal `Health.Memory` provide is gone, so drain hooks, shards, and exchange share the single caller instance.
- Generated composition selects details protection: `GENERATED_SERVER` builds env/file lookups mirroring `bootstrap_crypto_material`, resolves via `kardio.health_details_token_for` after `Startup.configure`, and provides `kardio.Health.Custom(kardio.HealthSettings { details_token: … })` in the same provide that instantiates `Http.run` — no `Health.Memory` text, no resolved secret in generated source. Resolved `None` is status-only (identical details behavior to Memory).
- App override preserved both ways: a `Startup.configure` settings override wins over `kardio.toml` because resolution runs after it; custom-runtime `Health.Custom` layers are effective because `Http.run` no longer provides anything for `Health` internally. Direct compositions with `Health.Memory` stay status-only even with the settings token set (pinned).
- Real generated-composition proof, not mirrors: the new workspace test overwrites a materialized fixture copy with the actual `GENERATED_SERVER` constant (`lower_server() == GENERATED_SERVER`) and builds `app.generated.main`; the committed fixture snapshot was tool-regenerated through the same path.

## Task Commits
Each task was executed test-first where applicable (RED test commit → GREEN fix commit):

1. **Task 1 (tracer): End-to-end configured-token path — project settings → ServerSettings → Health.Custom details**
   - `988dc35` test(02-24): add failing configured health token plumbing tests
   - `3452c20` fix(02-24): carry health_details_token into settings, unshadow Health in Http.run
2. **Task 2: Generated server wiring + app Health layer override (provide-order probe)**
   - `456d39f` test(02-24): add failing generated health token wiring tests
   - `025b637` fix(02-24): resolve health_details_token in generated server
   - `c5de752` chore(02-24): regenerate workspace fixture server for health token wiring
3. **Task 3: Http.run direct-call compatibility — health/drain without outer Health provide**
   - `8ab46e0` test(02-24): pin status-only direct health composition

**Plan metadata:** recorded in git log as `docs(02-24): complete health details token wiring plan`

_Note: TDD tasks have multiple commits (test → fix). Tracer gate: after Task 1 GREEN, the tracer verify was re-run end-to-end (`blood test --json src/http/health_tests.blood src/http/runtime_tests.blood` 20/20, `blood check` ok, lint 0) before expanding — automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized. ⚡ Tracer verified end-to-end — expanding._

## Files Created/Modified
- `src/http/runtime.blood` — `ServerSettings.health_details_token: Option<str> = .None` with selection doc comment (generated composition selects; direct callers provide `Health.Custom`); `Http.run` needs gains `Health`, internal `Health.Memory` provide removed (no `Health.Memory` occurrence remains in the file).
- `src/cli/project.blood` — `effective_server_settings` sets `health_details_token: server.health_details_token.clone()` (field already parsed at ~800/996/1121).
- `src/cli/templates.blood` — `GENERATED_SERVER` resolves the reference after `Startup.configure` (env/file lookups mirroring bootstrap, then `kardio.health_details_token_for`) and provides `kardio.Health.Custom(...)` in the `Http.run` provide; template doc comment updated. `TESTS_PRELUDE` unchanged (still `kardio.Health.Memory`, pinned by the new templates test).
- `src/http/health_tests.blood` — configured-token e2e through effective settings (details only with matching header, repeated idempotent, token never echoed), no-token status-only pin, app-override instantiation-site pin with nested non-rewire segment.
- `src/http/runtime_tests.blood` — `ServerSettings` default/explicit token asserts; direct-composition status-only pin reusing `RuntimeHealthRoutes`.
- `src/cli/templates_tests.blood` — shipped-text wiring test (resolution call, `Health.Custom`, no `Health.Memory`, no `tok-` literal, configure → resolve → provide ordering, `lower_server() == GENERATED_SERVER`, prelude pin) plus `tpl_find` helper.
- `src/cli/workspace_tests.blood` — `generated server template with health_details_token builds in workspace`: materializes the fixture, writes the actual `GENERATED_SERVER` over the copy's `app/generated/server.blood`, builds `app.generated.main` (committed fixture untouched by the test).
- `tests/fixtures/app_workspace/app/app/generated/server.blood`, `tests/fixtures/app_workspace/app/.kardio/generated.json` — tool-regenerated snapshot (see Deviations).

## Decisions Made
- **`Http.run` needs `Health` (Telemetry pattern).** Pre-implementation probes (temporary test file, deleted before commits) proved the plan's default assumption wrong for Blood 0.0.24: a `needs { Health }` call under a provide without `Health` is refused `service_wiring` in tests and in library shapes, and one provide list cannot hold the same service twice (`ambiguous_provider`). Caller provision is therefore the only compiling unshadowed mechanism; the generated template always provides, and direct callers who provide nothing fail closed at their root instead of silently serving status-only.
- **Single unconditional `Health.Custom(Option)` provide.** With `Http.run` needing `Health`, the generated `None` case cannot "provide nothing"; `Health.Custom` with `details_token: None` denies details exactly like `Health.Memory` (same registry code paths in `health.blood`), so one provide covers both configured and unconfigured apps without match-arm duplication.
- **Resolution inline after `configure`.** Inline env/file lookups in `startup_main` keep the textual configure → resolve → provide order the shipped-text test pins, mirror `bootstrap_crypto_material`, and compile under the existing `std.sys.Host` authority (direct `Stdio` calls already do). The resolved value lives only in the startup scope.
- **Instantiation-site override semantics.** The first Task 2 RED run falsified the nested-provide hypothesis: an inner app layer does not rewire an exchange stack instantiated under the outer layer (direct `Health` calls and `Http.call` then read different instances). The pin was rewritten to the true rule — selection in the same provide that instantiates `Http.run` — which is exactly where the template now selects.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Plan's provide-order/default assumptions falsified by Blood semantics probes**
- **Found during:** Task 2 (initial RED run + pre-implementation probes)
- **Issue:** The plan assumed (a) the `Health` service default fills a missing provide, (b) two Health layers in one generated list order by position, and (c) an outer app layer stays effective over an inner token-derived layer. Probes proved all three false: `service_wiring` refusals without an explicit provide, `ambiguous_provider` for same-list duplicates, and instantiation-site binding for exchange layers (inner layer does not rewire).
- **Fix:** `Http.run` takes `Health` in `needs` with no internal provide; the generated server provides one `Health.Custom` carrying the resolved `Option` in the `Http.run` provide, resolved after `Startup.configure` so the app settings override wins; the runtime pin documents all three compositions including the nested non-rewire case.
- **Files modified:** src/http/runtime.blood, src/http/health_tests.blood, src/cli/templates.blood
- **Verification:** probe refusals recorded during execution; corrected RED (19 passed, 5 failed, 0 refused), GREEN trio 24/24, workspace build of actual template text exit 0.
- **Committed in:** `3452c20` (Task 1 GREEN), `025b637` (Task 2 GREEN)

**2. [Rule 3 - Blocking] Regenerated committed workspace fixture snapshot beyond the plan's seven files**
- **Found during:** Task 2 (RED run: three pre-existing fixture tests failed)
- **Issue:** `files_modified` excludes the fixture, but once `Http.run` needs `Health` the committed fixture server (no Health provide) no longer builds or checks, breaking `generated server entry of the workspace fixture builds`, the fixture check/test/lint test, and the phase acceptance gate.
- **Fix:** Rebuilt the kardio binary from the working tree, materialized the fixture in `/tmp/opencode/ws24-app`, ran `kardio check` (manifest-guarded tool refresh of `server.blood` + hash), verified the regenerated app in a full workspace layout (`blood check` ok, test 6/6, lint 0, `blood build app.generated.main` ok), and committed only the two tool-produced files. Fixture app code unchanged.
- **Files modified:** tests/fixtures/app_workspace/app/app/generated/server.blood, tests/fixtures/app_workspace/app/.kardio/generated.json
- **Verification:** regenerated-copy check/test/lint/build green (above); repo workspace tests 5/5 against the committed regenerated fixture; `fixture == GENERATED_SERVER` byte-identical.
- **Committed in:** `c5de752` (Task 2 chore)

---

**Total deviations:** 2 auto-fixed (Rule 1, Rule 3)
**Impact on plan:** Both keep the plan's truths and acceptance bar (configured token enables details, app override wins, status-only default) under Blood's actual provide semantics. No scope beyond the health-token wiring path and its generated snapshot.

## Issues Encountered
- TDD evidence classifier (`gsd_run check tdd-red-evidence`) returns `INVALID_RED/invalid_record` for Blood `--json` reports (unsupported format — verified on Tasks 1–2 evidence, same limitation as 02-21/02-22/02-23). RED was instead proven semantically (exact target tests failing on planned assertions, zero refused) and recorded under `.gsd/tdd-evidence/02-24/` (gitignored). See TDD Gate Compliance below.
- Task 1 GREEN initially produced 3 `needless_clone` lint advice findings in the new tests (clones into borrow params); removed in the same GREEN commit — final lint count 0.
- A concurrent session committed phase-03 plan docs (`75ce886`) during exploration, before any plan commit; the plan ledger base was moved to that HEAD so measured commits count only this plan's six.
- Authentication gates: none occurred.

## TDD Gate Compliance

| Task | RED commit | GREEN commit | RED evidence (semantic) |
|------|-----------|-------------|-------------------------|
| 1 (tracer) | `988dc35` test(02-24) | `3452c20` fix(02-24) | exit 1, passed=19 failed=1 refused=0 — exactly the new configured-token test (health_tests:572, settings token dropped) |
| 2 | `456d39f` test(02-24) | `025b637` fix(02-24) (+ `c5de752` chore regen) | exit 1, passed=19 failed=5 refused=0 — templates wiring + workspace-template tests, plus three fixture tests broken by Task 1 needs change |

Task 3 is `type="auto"` without `tdd` (single test commit `8ab46e0`). No REFACTOR commits (no cleanup needed beyond the lint fix folded into Task 1 GREEN). Each GREEN follows its RED in ancestry. Machine classifier limitation (Blood JSON unsupported) is disclosed above; semantic RED assessment: target tests executed and failed on planned assertions for the intended reasons, with no compile/load/fixture faults in the new tests.

## Verification

| Command | Exit | Result |
|---------|------|--------|
| `blood test --json src/http/health_tests.blood src/http/runtime_tests.blood` (Task 1 RED) | 1 | ok:false, picked 20, passed 19, failed 1, refused 0 — exactly the new configured-token test |
| `blood test --json src/http/health_tests.blood src/http/runtime_tests.blood` (Task 1 GREEN + tracer gate) | 0 | ok:true, picked 20, passed 20, failed 0 |
| `blood check && blood lint --json` (tracer gate / final) | 0 | check ok; lint `{"count":0,...}` |
| `blood test --json src/http/runtime_tests.blood src/http/health_tests.blood src/http/runtime_host_tests.blood` (Task 3) | 0 | ok:true, picked 39, passed 39, failed 0 |
| `blood test --json src/cli/templates_tests.blood src/cli/workspace_tests.blood src/http/health_tests.blood` (Task 2 RED) | 1 | ok:false, picked 24, passed 19, failed 5, refused 0 |
| `blood test --json src/cli/templates_tests.blood src/cli/workspace_tests.blood src/http/health_tests.blood` (Task 2 GREEN) | 0 | ok:true, picked 24, passed 24, failed 0 |
| `blood check && blood test && blood lint --json` (final full gate) | 0 | check ok; picked 558 passed 558 failed 0; lint count 0 |
| Regenerated fixture copy (`/tmp/opencode/ws24/ws`): `blood check/test/lint app`, `blood build app.generated.main` | 0 | check ok; test 6/6; lint 0; build ok |
| `site/demo/shop`: `blood check`, `blood test --json`, `blood lint --json` | 0 | check ok; test 5/5; lint count 0 (demo carries no generated server) |
| `grep -n "health_details_token" src/http/runtime.blood src/cli/project.blood` | — | field runtime.blood:49, assignment project.blood:1524 |
| `grep -n "Health.Memory" src/http/runtime.blood` | — | no hits (service default in health.blood untouched) |
| `grep -n "Health.Custom\|health_details_token_for" src/cli/templates.blood` | — | resolution :994, provide :1021 in GENERATED_SERVER |
| `node scripts/check-presentation.mjs origin/main` | 0 | 0 errors, 0 warnings — Docs-Impact: none (SPEC already documents token-gated details, D-21; wiring makes generated apps match it). Phase presentation gate remains owned by plan 02-30. |

## Known Stubs
None — stub scan (TODO/FIXME/placeholder patterns) over the realized diff is clean; every new path (settings carry, resolution, Custom selection, override pins) is wired and exercised by the named tests above.

## Threat Flags
None — no new endpoints or auth paths; mitigations T-02-104/T-02-105 are implemented by this diff (details only with configured token via existing constant-time compare; no internal provide shadows app layers). The resolved token value never enters generated source, logs, or responses (pinned by body asserts); no new packages (T-02-SC respected).

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Gap 02-12 T3 (WR-09) is closed at HEAD for generated and direct compositions: configured `[server] health_details_token` enables details only with the matching `X-Health-Token` header, idempotently; unconfigured/direct-Memory compositions stay status-only. Requirements marking stays with the verifier (`gap_closure: true` — ready-ids gate returns none for this plan).
- Ready for the remaining Phase 2 gap-closure plans (02-25..02-30); 02-30 still owns live-socket manual verification and the phase docs/presentation gate.
- Note for readers of existing generated apps: the fix arrives on the next manifest-guarded refresh (`kardio check`/`sync` rewrites `app/generated/server.blood` in place because the new template output replaces the old — no hand-editing needed). Direct `Http.run` callers must now provide `Health` (or `Health.Custom` for details); a missing provide is a compile-time `service_wiring` error, documented on `ServerSettings.health_details_token`.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Files exist: `src/http/runtime.blood`, `src/http/runtime_tests.blood`, `src/http/health_tests.blood`, `src/cli/project.blood`, `src/cli/templates.blood`, `src/cli/templates_tests.blood`, `src/cli/workspace_tests.blood`, `tests/fixtures/app_workspace/app/app/generated/server.blood`, `tests/fixtures/app_workspace/app/.kardio/generated.json`, `02-24-SUMMARY.md` — FOUND.
- Commits exist as ancestors of HEAD: `988dc35`, `3452c20`, `456d39f`, `025b637`, `c5de752`, `8ab46e0` — FOUND (6 measured from the plan ledger `75ce886..HEAD`, matching SUMMARY `commits: 6`).
