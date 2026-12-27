---
phase: 02-http-routing-and-channels
plan: 19
subsystem: cli/http
tags: [generated-server, startup-contract, bootstrap, secrets, crypto, deprecation-registry, http-helpers, manifest, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-06
    provides: "CryptoKeyMaterial/Crypto.Live/Crypto.Memory, secret_refs parsing/resolution seam and stable secret error codes"
  - phase: 02-http-routing-and-channels
    plan: 02-13
    provides: "EffectiveConfig resolver, effective_server_settings/effective_security_settings and limits mapping"
  - phase: 02-http-routing-and-channels
    plan: 02-15
    provides: "gen channel manifest-owned artifacts and channel/middleware/startup widening"
  - phase: 02-17
    provides: "Phase 2 own_checks shape, stable code/contract/patch conventions and generated file diagnostics"
  - phase: 02-18
    provides: "Deploy secret policy codes (secret_missing, secret_placeholder, crypto_memory_in_prod, ephemeral_key_dev) and effective prod resolution"
provides:
  - "kardio.Startup contract in src/http/startup.blood: STARTUP_CONTRACT_VERSION=\"1\", ServerSpec, shareable Startup service with contract_version/configure, Startup.Default pass-through layer"
  - "src/http/bootstrap.blood startup-only secret resolution: injected env/file lookups, ordered key ring (key-0 active, SHA-256 32-byte keys), dev ephemeral_key_dev warning, prod fail-closed secret_missing/secret_placeholder, crypto=memory rejected prod/dev, test profile Crypto.Memory; load_startup_config wrapper"
  - "Generated app/generated/server.blood thin entry, user-owned app/startup.blood template, generated http_helpers template, package.blood entry/deps/grants, new middleware/channels/tests/channels .gitkeep layout"
  - "[server] runtime generated|custom parsing/checks: kardio::startup::invalid_contract (stale literal version verified patch) and kardio::startup::invalid_entry; managed generated refresh of server/helpers with user_edited refusal and deleted-file regeneration"
  - "Versioned deprecation registry in src/cli/deprecation.blood (deprecated_on/remove_not_before/deprecated_since/removed_in), default/sample registries, scanner over app source/config/generated markers, warning exit 0 / error exit 1, stale marker warning without overwrite, removed template_version error with patch, config_key_status helpers"
  - "run_check merges deprecation diagnostics deterministically with schema_version 1 warning/error severity semantics"
  - "lower_http_helpers typed app/generated/http_helpers.blood for GET/POST/stream/channel contracts over kardio.Http.Memory: HelperResponse<T>, typed path/body/query/header/cookie params, typed decode, call/call_with escape hatches"
  - "src/http/memory.blood helper types/functions: HelperResponse, helper_decode/helper_text, helper_pairs, query_string, header_pairs, cookie_header"
  - "Lowering completeness fixes: route dispatch_advance declares SessionStore for session routes; exhaustive handler fails catch blocks omit unreachable fallback"
  - "Bootstrap/startup/deprecation/http-helper tests, workspace compile/run proof, updated scaffold/mode/check/manifest/template tests and docs"
affects: [02-20, phase-03, phase-05, phase-06, phase-09, phase-2.1, phase-2.2]

actuals:
  tokens: 55303
  tasks: 3
  commits: 3
  plan_head_before: ac9d17f0a0c9576a7e798373f2b94c291a15f86d
  plan_head_after: a824b8abbee40700b0255c0fa0a4b7514dcc5849

tech-stack:
  added: []
  patterns:
    - "Generated app is thin: app/generated/server.blood loads effective config through bootstrap, applies user-owned app/startup.blood kardio.Startup layer, resolves secret_refs once into Crypto.Live key material in main, provides memory/host layers and calls kardio.Http.run; no secrets/project logic in generated files"
    - "Startup secret resolution is injected/pure-testable and shared with deploy checks: env:VAR/file:/path only, ordered key ring key-0 active, SHA-256 32-byte keys, dev ephemeral warning, prod fail-closed, crypto=memory rejected prod/dev, test profile Crypto.Memory"
    - "Generated files carry versioned kardio:generated marker (generated_by/kardio_version/template_version); manifest refresh regenerates deleted tracked files and refuses hand-edited overwrite with kardio::generated::user_edited"
    - "Deprecation entries carry deprecated_since/deprecated_on/remove_not_before/removed_in; symbol/config/template scanners emit kardio::deprecation::<slug> warning exit 0 or error exit 1 with replacement/removal hint and verified line patch; generated stale markers warn without overwrite, removed template_version errors with marker patch"
    - "Http.Memory helpers are generated plain Blood free functions named <verb>_<handler> from handler-owned signatures, returning HelperResponse<T> or TestResponse, sharing a TestClient cookie jar/session state, plus generic call/call_with escape hatches"
    - "Generated routes dispatch_advance mirrors dispatch needs (SessionStore for session routes) and handler catch blocks are exhaustive over declared fails without unreachable _ arms"

key-files:
  created:
    - src/http/startup.blood
    - src/http/bootstrap.blood
    - src/http/bootstrap_tests.blood
    - src/cli/startup_tests.blood
    - src/cli/deprecation.blood
    - src/cli/deprecation_tests.blood
    - src/cli/http_helpers_tests.blood
  modified:
    - src/cli/templates.blood
    - templates/SKILLS.md
    - src/cli/codegen.blood
    - src/cli/lower.blood
    - src/cli/diagnostics.blood
    - src/cli/checks.blood
    - src/cli/errors.blood
    - src/cli/project.blood
    - src/http/memory.blood
    - docs/IMPLEMENTATION-NOTES.md
    - src/cli/new_tests.blood
    - src/cli/templates_tests.blood
    - src/cli/manifest_tests.blood
    - src/cli/check_tests.blood
    - src/cli/mode_tests.blood
    - src/cli/gen_tests.blood
    - src/cli/map_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/testcmd_tests.blood
    - src/cli/tls_tests.blood
    - src/cli/parse_tests.blood
    - src/cli/diagnostics_tests.blood
    - src/cli/contract_tests.blood

key-decisions:
  - "kardio.Startup contract: STARTUP_CONTRACT_VERSION=\"1\"; ServerSpec { contract_version, profile, settings }; shareable Startup service with default pass-through contract_version/configure; Startup.Default layer; app/startup.blood user-owned template returns kardio.STARTUP_CONTRACT_VERSION and configure(spec) identity"
  - "Bootstrap selects Crypto.Live only for prod/dev (rejecting crypto=\"memory\" with kardio::security::crypto_memory_in_prod); test profile selects deterministic Crypto.Memory and never ephemeral; dev with empty refs generates one ephemeral key and one kardio::security::ephemeral_key_dev warning; prod empty refs fails kardio::security::secret_missing"
  - "Bootstrap resolves secret_refs once in main via injected std.sys.Env/std.sys.Fs, preserves order (key-0 active, later keys reserved), hashes resolved values to 32-byte keys, rejects placeholders/short values with secret_placeholder, never echoes values/key bytes; one shared seam with deploy checks"
  - "Generated server is manifest-tracked/regenerable and loads config via load_startup_config; [server] runtime generated|custom is parsed in ProjectConfig and checks require generated server/package entry in generated mode, validate app-owned entry + startup contract in custom mode; hand-edited generated files remain user_edited"
  - "Managed generated refresh applies to server/http_helpers only when startup/server/helpers artifacts exist; manifest-tracked generated file deletion regenerates instead of refusing; startup/package/routes/flat user files stay untracked"
  - "Deprecation registry entries store deprecated_since/deprecated_on/remove_not_before/removed_in; default config keys webhook_secret (deprecated) and legacy_router_v0 (removed in 0.1.0); malformed/unknown entries skipped safely; config_key_status reports current/deprecated/removed/unknown while unknown kardio.toml keys remain accepted for compatibility"
  - "Deprecated usage yields warning exit 0 with replacement/removal hint and verified patch; removed/past-removal yields error exit 1 with migration hint/patch; stale/missing generated marker warns kardio::generated::stale without overwrite; removed template_version=0 errors with verified marker patch"
  - "Generated Http.Memory helpers: helper names <verb>_<handler> unique, ordered by (path, method, handler); HelperResponse<T> { status, value: Option<T>, raw }; created/typed -> helper_decode, str/html -> helper_text, unit/response/outcome/sse/channel/stream -> TestResponse; HelperResponse helpers encode query/header/cookie structs and share TestClient cookie jar/session state"
  - "Lowering completeness: route_<id>_dispatch_advance declares SessionStore when its dispatch does; handler fails catch blocks rely on exhaustive declared-fail arms and drop the unreachable _ fallback"

patterns-established:
  - "Generated entry templates compile against the real kardio package in a temporary workspace fixture (no symlinks/network); non-workspace scaffold tests detach kardio-dependent generated files while keeping package entry/startup metadata"
  - "Diagnostic verification uses make_verified_patch + diff.apply_unified and recheck-clean tests for startup contract, deprecation token patches and removed marker patches"
  - "Registry/check integration composes diagnostics before one deterministic (file, line, column, code) sort while preserving warning exit-0 / error exit-1 and schema_version 1"

requirements-completed: [HTTP-01, HTTP-07]

coverage:
  - id: D1
    description: "Generated app bootstrap/startup contract: app/generated/server.blood thin entry, user-owned app/startup.blood kardio.Startup layer with version marker, new layout/package entry/deps, runtime generated|custom checks with validation and verified startup patch"
    requirement: "HTTP-07"
    verification:
      - kind: unit
        ref: "src/cli/startup_tests.blood#generated server startup and prelude templates embed safe wiring and markers"
        status: pass
      - kind: unit
        ref: "src/cli/startup_tests.blood#startup contract validation accepts fresh template and validates runtime modes"
        status: pass
      - kind: unit
        ref: "src/cli/startup_tests.blood#startup generated mode missing server and bad package entry are diagnosed"
        status: pass
      - kind: unit
        ref: "src/cli/startup_tests.blood#custom runtime validates user entry and startup contract without generated server"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#check validates generated startup contract and custom runtime opt-out"
        status: pass
      - kind: integration
        ref: "src/cli/new_tests.blood#generated fullstack app passes blood check test and lint; generated api app passes blood check test and lint"
        status: pass
    human_judgment: false
  - id: D2
    description: "Startup-only secret bootstrap: env/file refs resolved once into ordered Crypto.Live key material, dev ephemeral warning, prod fail-closed, crypto=memory rejection, test profile Crypto.Memory"
    requirement: "HTTP-01"
    verification:
      - kind: unit
        ref: "src/http/bootstrap_tests.blood#bootstrap resolves injected env and file refs in order"
        status: pass
      - kind: unit
        ref: "src/http/bootstrap_tests.blood#bootstrap rejects literal invalid missing and placeholder refs without echo"
        status: pass
      - kind: unit
        ref: "src/http/bootstrap_tests.blood#bootstrap dev without refs generates one ephemeral key and warning"
        status: pass
      - kind: unit
        ref: "src/http/bootstrap_tests.blood#bootstrap prod and dev reject crypto memory and prod fails closed"
        status: pass
      - kind: unit
        ref: "src/http/bootstrap_tests.blood#bootstrap test profile selects deterministic memory and never ephemeral"
        status: pass
      - kind: unit
        ref: "src/http/bootstrap_tests.blood#bootstrap live key material round trips hmac and aead operations"
        status: pass
    human_judgment: false
  - id: D3
    description: "Versioned deprecation registry enforced by kardio check: symbol/config/template scans, warning exit 0 vs removed error exit 1 with verified patches, stale/removed generated markers, deterministic schema v1 merge"
    requirement: "HTTP-07"
    verification:
      - kind: unit
        ref: "src/cli/deprecation_tests.blood#deprecated symbol warns with replacement hint and verified patch"
        status: pass
      - kind: unit
        ref: "src/cli/deprecation_tests.blood#removed and deprecated config keys drive exit semantics and patch clears"
        status: pass
      - kind: unit
        ref: "src/cli/deprecation_tests.blood#deprecation generation merged deterministically keeps schema v1 severity semantics"
        status: pass
      - kind: unit
        ref: "src/cli/deprecation_tests.blood#stale generated markers warn without overwrite and removed template errors with patch"
        status: pass
      - kind: unit
        ref: "src/cli/deprecation_tests.blood#deprecation registry lookup and status helpers handle edge cases"
        status: pass
      - kind: unit
        ref: "src/cli/custom registry removed usage errors and patches clear without affecting warnings"
        status: pass
      - kind: unit
        ref: "src/cli/contract_tests.blood#check JSON retains deprecation warning and error severities"
        status: pass
      - kind: unit
        ref: "src/cli/diagnostics_tests.blood#deprecation warnings merge with check diagnostics and sort deterministically"
        status: pass
    human_judgment: false
  - id: D4
    description: "Generated Http.Memory typed helpers: typed per-route lowering sharing cookie jar/session state with typed decode, validation behavior, generic call escape hatch, manifest tracking/refusal and template drift"
    requirement: "HTTP-01"
    verification:
      - kind: unit
        ref: "src/cli/http_helpers_tests.blood#memory helper encoding decodes typed values and encodes query headers cookies"
        status: pass
      - kind: unit
        ref: "src/cli/http_helpers_tests.blood#lowering emits typed helpers for GET POST stream and channel routes"
        status: pass
      - kind: unit
        ref: "src/cli/http_helpers_tests.blood#manifest refresh tracks http_helpers and refuses user-edited overwrite"
        status: pass
      - kind: integration
        ref: "src/cli/http_helpers_tests.blood#generated Http.Memory helpers compile and exercise the memory pipeline (blood check + blood test in temp workspace: 201 created, 422 validation, path/call/call_with, cookie jar/session, query/headers)"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#generated route templates match lower_routes output for fresh apps (helpers/server drift)"
        status: pass
    human_judgment: false

duration: 41min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 19: Generated Server Bootstrap, Startup Contract, Deprecation Registry, and Http.Memory Helpers Summary

**Thin generated server + user-owned kardio.Startup layer with startup-only Crypto.Live secret bootstrap, versioned deprecation registry in kardio check, and generated typed Http.Memory route helpers sharing cookie/session state**

## Performance

- **Duration:** 41 min
- **Started:** 2026-12-27T13:42:33Z
- **Completed:** 2026-12-27T14:23:54Z
- **Tasks:** 3/3
- **Files changed:** 30 (7 created, 23 modified)

## Accomplishments

- Added `src/http/startup.blood` (`STARTUP_CONTRACT_VERSION="1"`, `ServerSpec`, shareable `Startup` service with default `contract_version`/`configure`, `Startup.Default`) and `src/http/bootstrap.blood` (pure injected env/file seam + live `std.sys.Env`/`std.sys.Fs`/`std.sys.Random` startup resolution, ordered key ring with `key-0` active, SHA-256 32-byte keys, dev `ephemeral_key_dev` warning without key material, prod `secret_missing`/`secret_placeholder` fail-closed, `crypto="memory"` rejected in prod/dev with `crypto_memory_in_prod`, test profile deterministic `Crypto.Memory`, `load_startup_config` wrapper); `src/http/bootstrap_tests.blood` covers all transitions and HMAC/AEAD round-trips through `Crypto.Live`.
- Added generated app templates: thin marker-versioned `app/generated/server.blood` (loads config, verifies startup version, applies `kardio.Startup.configure`, resolves secrets once into `Crypto.Live(material)`, provides `app.Routes`/`Security.Custom`/`Telemetry.Pretty`/`SessionStore.Memory`/`Hub.Memory`/`Db.Memory`/`Queue.Inline` under `std.sys.Host`/`PoolTasks`/`app.startup.Layers`, calls `kardio.Http.run`, contains no secrets/`Crypto.Memory`), user-owned `app/startup.blood`, generated `app/generated/http_helpers.blood`, `package.blood` `entry: "app.generated.server.main"` + kardio dep/caps/grants, `.gitkeep` layout dirs for `app/middleware`, `app/channels`, `tests/channels`, deterministic test prelude/smoke through `kardio.Http.Memory`, and mirrored `templates/SKILLS.md` runtime/startup/custom notes.
- `codegen.blood` plan_new writes the new layout and `is_regenerable` tracks server/helpers/routes/models/jobs/migrations/prelude/smoke; `project.blood` parses `[server] runtime`; `checks.blood` validates generated/custom runtime and startup contract/version markers with verified patch for stale literal versions (`kardio::startup::invalid_contract`, `kardio::startup::invalid_entry`); `diagnostics.blood` refreshes server/helpers under manifest protection (regenerates deleted tracked files, refuses hand-edited with `kardio::generated::user_edited`).
- Added `src/cli/deprecation.blood`: versioned `DeprecationEntry` registry with `deprecated_since`/`deprecated_on`/`remove_not_before`/`removed_in`, default and sample registries, safe lookup/validation/status/version helpers, scanners for app `.blood` symbols, `kardio.toml` config keys and generated markers. Deprecated usage emits `kardio::deprecation::<slug>` warning (exit 0) with replacement/removal hint and verified line patch; removed/past-removal emits error (exit 1) with migration hint/verified patch; stale/missing markers emit `kardio::generated::stale` warning without overwrite; removed `template_version=0` emits error with verified marker patch; `run_check` merges diagnostics deterministically with schema v1 and existing exit semantics.
- Added `src/http/memory.blood` `HelperResponse<T>`, `helper_decode`, `helper_text`, `helper_pairs`, `query_string`, `header_pairs`, `cookie_header`; implemented `lower_http_helpers` generating typed per-route helpers for GET/POST/stream/channel routes (`<verb>_<handler>` deterministic) with typed path/JSON body/query/headers/cookies params, typed response decoding, `call`/`call_with` escape hatches, handler-signature-driven output; updated `GENERATED_HTTP_HELPERS`/`_API` templates to drift-match and refreshed `docs/IMPLEMENTATION-NOTES.md`.
- Fixed lowering completeness found by the workspace compile test: `route_<id>_dispatch_advance` now declares `needs { kardio.SessionStore }` for session routes, and handler `fails` catch blocks no longer emit an unreachable `_` fallback when declared fail arms are exhaustive; updated affected lowering tests.
- Tests: 526/526 full suite pass, including new bootstrap/startup/deprecation/http-helper suites and real temporary kardio workspace compile/run of generated fullstack/API templates and generated helpers; `blood check` ok and `blood lint --json` count 0.

## Task Commits

Each task was committed atomically:

1. **Task 1: Generated server entry, kardio.Startup layer contract/bootstrap secrets, custom runtime opt-out, and new app layout (tracer)** - `cd9abe8` (feat)
2. **Task 2: Versioned deprecation registry and check enforcement (warn→error transitions)** - `755e8f9` (feat)
3. **Task 3: Generated Http.Memory typed helpers and bootstrap/runtime contract tests** - `a824b8a` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md, STATE.md, ROADMAP.md, REQUIREMENTS.md).

## Files Created/Modified

- `src/http/startup.blood` — `STARTUP_CONTRACT_VERSION`, `ServerSpec`, `Startup` shareable service, `Startup.Default`.
- `src/http/bootstrap.blood` — pure/injected and live startup secret resolution into `Crypto.Live` key material, dev warning, prod fail-closed, crypto selection, startup config loader.
- `src/http/bootstrap_tests.blood` — env/file resolution, ordering/key ids, validation/no-echo, dev ephemeral, prod fail-closed, test memory, Crypto.Live HMAC/AEAD.
- `src/cli/startup_tests.blood` — generated startup/server/prelude template wiring, runtime/startup validation and verified patch, custom mode, generated server compile via new_tests workspace.
- `src/cli/deprecation.blood` — registry, validation/lookup/version/status helpers, scanners, config and generated marker diagnostics.
- `src/cli/deprecation_tests.blood` — deprecated/removed transitions, patch apply/recheck, stale/removed marker behavior, edge cases, deterministic merge.
- `src/cli/http_helpers_tests.blood` — helper encoding, typed lowering contracts/signature propagation, manifest protection, real workspace compile/run of generated helpers.
- `src/cli/templates.blood`, `templates/SKILLS.md` — generated server/startup/helpers templates, marker headers, updated package/prelude/smoke/fullstack scaffold, mirrored runtime/startup/custom notes.
- `src/cli/codegen.blood` — plan_new new files/dirs and regenerable whitelist.
- `src/cli/lower.blood` — marker headers, `lower_server`, `lower_http_helpers`, dispatch_advance SessionStore needs, exhaustive catch arms.
- `src/cli/diagnostics.blood` — managed server/helpers refresh, deleted tracked file regeneration, deprecation diagnostic merge.
- `src/cli/checks.blood` — generated/custom runtime validation, startup contract/version checks with patches.
- `src/cli/errors.blood` — `CODE_GENERATED_STALE`, `CODE_STARTUP_INVALID_CONTRACT`, `CODE_STARTUP_INVALID_ENTRY`, `deprecation_code`.
- `src/cli/project.blood` — `ProjectConfig.runtime` parsing/validation.
- `src/http/memory.blood` — `HelperResponse` and helper encoding/decoding functions.
- `docs/IMPLEMENTATION-NOTES.md` — startup contract/bootstrap secrets notes, custom runtime/manifests, deprecation registry, Http.Memory helpers.
- Updated tests: `new_tests`, `templates_tests`, `manifest_tests`, `check_tests`, `mode_tests`, `gen_tests`, `map_tests`, `routes_tests`, `testcmd_tests`, `tls_tests`, `parse_tests`, `diagnostics_tests`, `contract_tests` for new templates, counts, workspace compile, markers, and lowering fixes.

## Decisions Made

- `kardio.Startup` contract lives in `src/http/startup.blood`; `STARTUP_CONTRACT_VERSION = "1"`; `ServerSpec` carries `contract_version`, `profile`, `settings`; default pass-through layer; generated entry checks version fail-closed and applies `configure` before providing layers.
- Generated server provides only `Crypto.Live(material)` for prod/dev and never references `Crypto.Memory`; `test` profile deterministic `Crypto.Memory` comes from `tests/prelude.blood`; bootstrap rejects `core = "memory"` for prod/dev (`crypto_memory_in_prod`), emits `ephemeral_key_dev` warning for dev empty refs, fails prod closed with stable secret codes, and never echoes secret/key material.
- Deprecation registry stores `deprecated_since`, `deprecated_on`, `remove_not_before`, `removed_in`; warnings exit 0, removed/past-removal errors exit 1, verified patches where mechanical; stale generated markers warn without overwriting; removed `template_version=0` errors with a verified marker patch; unknown `kardio.toml` keys remain accepted for compatibility.
- Generated `Http.Memory` helpers are free functions in `app.generated` named `<verb>_<handler>` in deterministic `(path, method, handler)` order, take `kardio.TestClient` for shared cookie jar/session, derive params from handler-owned signatures, decode `Created`/typed/str/HTML into `HelperResponse<T>` and return `TestResponse` for raw/SSE/channel/stream, with generic `call`/`call_with` escape hatches.
- Managed generated refresh applies only when startup/server/helpers artifacts exist; deleted manifest-tracked generated files regenerate; hand-edited generated files remain `kardio::generated::user_edited`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Adapted scaffold/check-mode-gen tests for kardio-dependent generated package and prelude/smoke**
- **Found during:** Task 1 (`PKG_BLOOD` now declares kardio dep and prelude/smoke use Http.Memory)
- **Issue:** Existing tests ran `blood check`/`blood test` in temp generated apps without a kardio workspace; in-workspace `unloaded` paths resolve relative to the workspace root (Blood 0.0.24), and generated smoke tests reference kardio.
- **Fix:** `new_tests` now materializes a real temporary workspace (kardio package copy, stripped grants, root workspace.blood/lock, workspace-relative unloaded) for generated fullstack/API compile/test/lint; `check_tests`/`mode_tests`/`tls_tests`/`gen_tests`/`testcmd_tests` detach kardio-dependent generated files (and stdlib prelude/smoke fixture) for non-workspace checks; updated file counts/markers.
- **Files modified:** `src/cli/new_tests.blood`, `check_tests.blood`, `mode_tests.blood`, `tls_tests.blood`, `gen_tests.blood`, `testcmd_tests.blood`, `map_tests.blood`, `routes_tests.blood`, `manifest_tests.blood`, `templates_tests.blood`
- **Verification:** all targeted suites and full suite pass; workspace generated apps pass blood check/test/lint.
- **Committed in:** `cd9abe8`

**2. [Rule 1 - Bug] Fixed generated route lowering: dispatch_advance needs and unreachable catch-all on exhaustive fails**
- **Found during:** Task 3 real workspace compile of generated routes with session/fails handlers
- **Issue:** `route_<id>_dispatch_advance` lacked `needs { kardio.SessionStore }` inherited by dispatch for session routes, and `lower_arm_with_sig` emitted an unreachable `_ => problem_for_unknown` catch arm when all declared fails were covered by concrete arms, causing `blood check` refusals.
- **Fix:** Emit SessionStore needs on `_dispatch_advance` for session routes; remove unreachable `_` fallback; updated lowering assertions in parse/routes/diagnostics tests.
- **Files modified:** `src/cli/lower.blood`, `src/cli/parse_tests.blood`, `src/cli/routes_tests.blood`, `src/cli/diagnostics_tests.blood`
- **Verification:** temp workspace `blood check` returns ok:true; runtime helper tests pass; full suite 526/526.
- **Committed in:** `a824b8a`

**3. [Rule 2 - Missing Critical] Regenerate deleted manifest-tracked generated files**
- **Found during:** Task 1 manifest refresh work
- **Issue:** `dg_refresh_one` refused to write when a manifest-tracked generated file was missing (stored hash vs empty disk), violating regenerable-file guarantees.
- **Fix:** Allow write when `!exists` even if a manifest hash is stored; hand-edited existing files still refuse with `kardio::generated::user_edited`.
- **Files modified:** `src/cli/diagnostics.blood`
- **Verification:** manifest/check suites pass; manifest tests assert regenerable tracking.
- **Committed in:** `cd9abe8`

**4. [Rule 1 - Lint] Removed needless clones in new code/tests**
- **Found during:** Task 1/2/3 lint runs
- **Issue:** New bootstrap/deprecation/lowering/helper code and tests produced `needless_clone`/`clone_in_loop` findings.
- **Fix:** Removed clones on read-borrows/literals via lint fixes and targeted edits.
- **Files modified:** `src/http/bootstrap.blood`, `bootstrap_tests.blood`, `src/cli/checks.blood`, `startup_tests.blood`, `deprecation.blood`, `deprecation_tests.blood`, `lower.blood`, `http_helpers_tests.blood`, `src/http/memory.blood`, `check_tests.blood`, `contract_tests.blood`, `diagnostics.blood`
- **Verification:** `blood lint --json` count 0.
- **Committed in:** `cd9abe8`, `755e8f9`, `a824b8a`

---

**Total deviations:** 4 auto-fixed (2 blocking, 1 bug, 1 missing-critical, plus lint cleanup)
**Impact on plan:** No scope creep; fixes were necessary for generated-app compilation/tests, exhaustive lowering correctness, and regenerable manifest behavior. The real workspace compile in `new_tests`/`http_helpers_tests` also uncovered the latent lowering bugs before Plan 02-20 acceptance.

## Issues Encountered

- Pre-existing concurrent unrelated working-tree edits (`.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, root `ROADMAP.md`, `docs/SPEC.md`, `docs/research/*`, untracked `.planning/state.json`) were left untouched and unstaged per scope boundary.
- Blood 0.0.24 workspace `unloaded` entries resolve relative to workspace root (not package root); temp workspace tests write workspace-relative unloaded paths, while generated standalone templates keep package-relative paths. Plan 02-20 workspace fixture should account for this when materializing its fixture.
- `state.update-progress` reported a milestone/ROADMAP heading mismatch warning (STATE milestone v0.4.1 vs ROADMAP no milestone headings) and left the Progress field unchanged; existing condition left as-is.

## Threat Flags

None — changes stay within the plan threat model: generated files are manifest-protected and user-owned startup/middleware excluded; custom runtime validates app-owned entry/Startup contract; startup secrets resolve only through injected bootstrap with stable redacted errors and no Env/Fs in shareable layers; deprecation scanning skips malformed entries and patches only via verified diffs; generated helpers run through the same in-memory pipeline with no test-only bypasses or sockets.

## Verification Evidence

- `blood test --json src/http/bootstrap_tests.blood src/cli/startup_tests.blood src/cli/new_tests.blood src/cli/templates_tests.blood src/cli/manifest_tests.blood src/cli/check_tests.blood src/cli/mode_tests.blood` -> `ok: true`, picked 91, passed 91, failed 0, refused 0
- `blood test --json src/cli/deprecation_tests.blood src/cli/check_tests.blood src/cli/diagnostics_tests.blood src/cli/contract_tests.blood` -> `ok: true`, picked 77, passed 77, failed 0, refused 0
- `blood test --json src/cli/http_helpers_tests.blood src/cli/templates_tests.blood src/cli/new_tests.blood src/cli/diagnostics_tests.blood src/cli/gen_tests.blood` -> `ok: true`, picked 71, passed 71, failed 0, refused 0
- `blood test --json` -> `ok: true`, picked 526, passed 526, failed 0, skipped 0, refused 0
- `blood check` -> `ok: check`
- `blood lint --json` -> `{"schema_version":1,"count":0,...}`

## Next Phase Readiness

- Plan 02-20 can materialize `tests/fixtures/app_workspace/` with the committed workspace fixture, copy the kardio package/root lock (noting workspace-relative `unloaded` paths), and run the generated-app acceptance gate; new templates/helpers/startup/marker contracts are in place and compile/run in a real workspace.
- `kardio check` now enforces startup contract/runtime mode and deprecation/generated-marker diagnostics; future phases can append registry entries and bump `STARTUP_CONTRACT_VERSION`/`KARDIO_TEMPLATE_VERSION` with migration patches.

---

*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Created files exist on disk: `src/http/startup.blood`, `src/http/bootstrap.blood`, `src/http/bootstrap_tests.blood`, `src/cli/startup_tests.blood`, `src/cli/deprecation.blood`, `src/cli/deprecation_tests.blood`, `src/cli/http_helpers_tests.blood`, `.planning/phases/02-http-routing-and-channels/02-19-SUMMARY.md`
- Task commits verified ancestors of HEAD: `cd9abe8`, `755e8f9`, `a824b8a`; `commits` measured from ledger `ac9d17f0a0c9576a7e798373f2b94c291a15f86d..a824b8abbee40700b0255c0fa0a4b7514dcc5849` = 3
- Re-ran full suite (526 passed, 0 failed, 0 refused), `blood check` ok, `blood lint --json` count 0
