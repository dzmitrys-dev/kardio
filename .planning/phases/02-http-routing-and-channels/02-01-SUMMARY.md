---
phase: 02-http-routing-and-channels
plan: 01
subsystem: toolchain
tags: [blood-0.0.24, toolchain-pin, package-lock, ci-action, lint-json, version-constant]

requires:
  - phase: 01-cli-and-agent-contract
    provides: "kardio CLI framework, error envelope, output presenter, templates and test baseline"
provides:
  - "Blood 0.0.24 target pinned across package.lock, verify fixture lock and CI setup-blood action SHA-256"
  - "package.blood http Dep caps plus schedule/tls/tls.io Grants on the v0.0.24 lock"
  - "SUPPORTED_BLOOD_VERSION = \"0.0.24\" single constant and 0.0.24 Blood-missing hint"
  - "LintSpan/LintFinding/LintReport decoder and lint_report_ok over the observed 0.0.24 blood lint --json shape"
  - "Docs/AGENTS/site target-version statements and 0.0.24 behavior notes"
affects: [02-02, 02-03, 03, cli, ci, docs]

actuals:
  tokens: 9373
  tasks: 3
  commits: 3
plan_head_before: 97cab332b98f4840ba6277cc3066405a5c1a9d9c
plan_head_after: 88ce72899f33600d1ae3fc6404c968a985a2d553

tech-stack:
  added:
    - "Blood pkg http 0.1.0 with Dep caps .Clock/.Fs/.Net/.Process/.Random/.Scheduler and Grants for schedule/tls/tls.io"
    - "transitive Blood pkgs html, schedule, tls, tls.io locked at v0.0.24"
  patterns:
    - "version hint built from SUPPORTED_BLOOD_VERSION constant"
    - "observed 0.0.24 lint report decoded into typed std.Json structs with optional span fields"
    - "repo-root relative test file reads via std.sys.Fs"

key-files:
  created:
    - src/cli/toolchain_tests.blood
  modified:
    - package.blood
    - package.lock
    - .github/actions/setup-blood/action.yml
    - tests/fixtures/verify_app/package.lock
    - src/cli/tools.blood
    - src/cli/contract_tests.blood
    - src/cli/new_tests.blood
    - src/cli/check_tests.blood
    - src/cli/lower.blood
    - AGENTS.md
    - docs/IMPLEMENTATION-NOTES.md
    - docs/SPEC.md
    - docs/research/magic-and-performance.md
    - README.md
    - CONTRIBUTING.md
    - site/src/pages/index.astro

key-decisions:
  - "SUPPORTED_BLOOD_VERSION = \"0.0.24\" in src/cli/tools.blood is the single code constant behind the Blood-missing hint"
  - "LintReport types schema_version and counts as u64 JSON numbers to match the observed 0.0.24 blood lint --json payload"
  - "LintFinding uses the observed rule field as the stable code plus observed optional fields; real payloads carry no code field"
  - "site/src/data/status.ts states no target version literal, so it required no edit and no planned feature was promoted"

patterns-established:
  - "Toolchain target version flows from SUPPORTED_BLOOD_VERSION and generated locks; tests read lock/CI text via repo-relative std.sys.Fs paths"
  - "blood lint --json is decoded only through typed std.json structs and lint_report_ok; the retired diagnostics payload fails decode"

requirements-completed: [TOOL-01]

coverage:
  - id: D1
    description: "Blood 0.0.24 lock/CI/manifest/fixture migration with verified release archive checksum"
    requirement: "TOOL-01"
    verification:
      - kind: unit
        ref: "src/cli/toolchain_tests.blood#lock files, manifest and CI action pin the 0.0.24 target"
        status: pass
      - kind: other
        ref: "blood rewrite --to 0.0.24 --from 0.0.23 --json -> applied:false, files:[] (files_scanned 44)"
        status: pass
      - kind: other
        ref: "fresh release download sha256sum -> e17a873659d8efbc8b772a50fdfda5d4caa34918f03d69b7bbc519028aceda94"
        status: pass
    human_judgment: false
  - id: D2
    description: "Target-version docs, AGENTS paths, site install text and 0.0.24 behavior notes updated to Blood 0.0.24"
    requirement: "TOOL-01"
    verification:
      - kind: unit
        ref: "combined grep of AGENTS/docs/README/CONTRIBUTING/SPEC/site index/action/locks for 0.0.23 -> count 0"
        status: pass
      - kind: other
        ref: "blood check && blood test && blood lint --json (198 passed, 0 failed, count 0)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Observed 0.0.24 blood lint --json decoder with tests and full toolchain acceptance gate"
    requirement: "TOOL-01"
    verification:
      - kind: unit
        ref: "src/cli/toolchain_tests.blood (5 tests: version constant, hint, clean/dirty/future lint decode, old payload rejected, lock/CI tokens)"
        status: pass
      - kind: integration
        ref: "(cd tests/fixtures/verify_app && blood check && blood test && blood lint --json) -> 1 passed, count 0"
        status: pass
    human_judgment: false

duration: 7min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 01: Blood 0.0.24 Toolchain Migration Summary

**Blood 0.0.24 pinned as the single repository/CI/fixture/docs target with the `http` dependency and grants locked, `SUPPORTED_BLOOD_VERSION` behind the missing-Blood hint, and a tested decoder for the observed numeric `blood lint --json` payload**

## Performance

- **Duration:** 7 min
- **Started:** 2026-12-27T05:27:25Z
- **Completed:** 2026-12-27T05:34:40Z
- **Tasks:** 3
- **Files modified:** 17 (1 created, 16 modified)

## Accomplishments
- `blood pkg update` moved `package.lock` and `tests/fixtures/verify_app/package.lock` to `refs/tags/v0.0.24` / commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`; `package.blood` gained the printed `http` `Dep { caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }` plus `Grant` rows for `schedule` (`.Clock`), `tls` (`.Fs`) and `tls.io` (`.Fs, .Net`), and `blood pkg lock` locked `http` with transitive `html`/`schedule`/`tls`/`tls.io`
- `.github/actions/setup-blood/action.yml` installs `VERSION: 0.0.24` with archive SHA-256 `e17a873659d8efbc8b772a50fdfda5d4caa34918f03d69b7bbc519028aceda94`, re-verified against a fresh download of the Linux x86_64 release archive
- `src/cli/tools.blood` defines `SUPPORTED_BLOOD_VERSION = "0.0.24"` and builds the `kardio::env::blood_missing` hint from it; contract/new/check tests and `src/cli/lower.blood` doc comments updated to 0.0.24
- `src/cli/tools.blood` adds `LintSpan`, `LintFinding`, `LintReport` and `lint_report_ok` over the observed `blood lint --json` payload; `src/cli/toolchain_tests.blood` covers the version constant, hint, clean/dirty/future lint decode, retired `diagnostics` rejection and lock/CI/manifest target tokens
- Target-version docs updated across `AGENTS.md`, `docs/IMPLEMENTATION-NOTES.md` (0.0.24 target, lock commit, observed JSON shapes, `http.Config.max_head`/`max_headers`, `std.log.SpanContext`/`TraceId`/`SpanId`, removed `http.Pool`/`Fetch*`, raw `Tasks` lifecycle restriction, ownership/read-only-slice rules, `blood rewrite`, `blood --frozen`), `docs/SPEC.md`, `README.md`, `CONTRIBUTING.md`, `docs/research/magic-and-performance.md` and `site/src/pages/index.astro`

## Task Commits

Each task was committed atomically:

1. **Task 1: Migrate locks, CI action, http dependency, fixture lock and version constant to Blood 0.0.24 (tracer)** - `9f2e743` (chore)
2. **Task 2: Update target-version docs, AGENTS paths, site status and 0.0.24 behavior notes** - `3fb2970` (docs)
3. **Task 3: Add 0.0.24 lint JSON shape decoder and run the toolchain acceptance gate** - `88ce728` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified
- `package.blood` - added `http` dependency caps and `schedule`/`tls`/`tls.io` grant rows
- `package.lock` - regenerated v0.0.24 lock for diff, html, http, schedule, tls, tls.io, toml
- `.github/actions/setup-blood/action.yml` - `VERSION: 0.0.24` and verified archive SHA-256
- `tests/fixtures/verify_app/package.lock` - `verify` pinned to v0.0.24 commit
- `src/cli/tools.blood` - `SUPPORTED_BLOOD_VERSION`, derived hint, `LintSpan`/`LintFinding`/`LintReport`, `lint_report_ok`
- `src/cli/contract_tests.blood` - Blood-missing hint assertions to 0.0.24
- `src/cli/new_tests.blood` - missing-Blood hint assertion to 0.0.24
- `src/cli/check_tests.blood` - missing-Blood hint assertion to 0.0.24
- `src/cli/lower.blood` - lowering doc comments to Blood 0.0.24
- `src/cli/toolchain_tests.blood` - version/hint/lint-shape/lock-target tests (5)
- `AGENTS.md` - skill path and current-limitations line moved to 0.0.24
- `docs/IMPLEMENTATION-NOTES.md` - 0.0.24 target, lock commit, observed JSON shapes, behavior differences, lint finding shape
- `docs/SPEC.md` - target toolchain statements to 0.0.24
- `README.md` - badge, seed status, implementation-notes link, derive note and layout text to 0.0.24
- `CONTRIBUTING.md` - Blood 0.0.24+ requirement
- `docs/research/magic-and-performance.md` - target framed as 0.0.24 (0.0.23 kept as the version researched against)
- `site/src/pages/index.astro` - install prerequisite text to Blood 0.0.24

## Decisions Made
- `SUPPORTED_BLOOD_VERSION` is the single CLI code constant for the target version; the Blood-missing hint is computed from it
- `LintReport` types `schema_version` and counts as `u64` because real `blood lint --json` emits numbers (`{"schema_version":1,"count":0,...}`), not strings
- `LintFinding` uses the observed `rule` field as the stable rule code with observed optional `tier`, `def_name`, `suggestion`, `fixable` and `span` fields; the real payload has no `code` field
- `site/src/data/status.ts` contains no target-version text, so it needed no change; planned features remain labeled planned

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `LintFinding` corrected to the observed 0.0.24 finding payload (`rule`, not `code`)**
- **Found during:** Task 3 (probe of a real `blood lint --json` finding on a scratch package)
- **Issue:** Plan text asked for `code: str` at minimum, but an actual 0.0.24 lint finding carries `rule` (stable code), `severity`, `message` plus `tier`, `def_name`, `site`, `span`, `suggestion`, `fixable` — no `code` field. Task 3 action step 4 says never fabricate the shape.
- **Fix:** Typed `LintFinding.rule` as the code field and added tolerant optional observed fields (`tier`, `def_name`, `suggestion`, `fixable`, `span: Option<LintSpan>`); `LintReport.schema_version`/counts use numeric `u64`; documented the observed finding fields in `docs/IMPLEMENTATION-NOTES.md`.
- **Files modified:** `src/cli/tools.blood`, `src/cli/toolchain_tests.blood`, `docs/IMPLEMENTATION-NOTES.md`
- **Verification:** `blood test --json src/cli/toolchain_tests.blood` -> `ok:true`, `failed:0`, 5 passed; `blood lint --json` count 0
- **Committed in:** `88ce728`

---

**Total deviations:** 1 auto-fixed (1 Rule 1 plan-shape correction)
**Impact on plan:** No scope change; the decoder matches the real compiler payload so future `kardio ci` consumers never parse a fabricated field.

## Known Stubs

None.

## Issues Encountered
- Initially the 0.0.24 binary refused the untouched v0.0.23 lock (`package.lock: diff exceeds its package.blood edge: the ref pin (expected refs/tags/v0.0.24 ...)`) — resolved by the planned first step `blood pkg update`.
- `blood pkg add http --dry-run` printed the exact caps/grants recorded in the plan; `blood pkg lock` then added `http` plus transitive `html`/`schedule`/`tls`/`tls.io`.
- Pre-existing orchestrator changes (`.planning/STATE.md`, `.planning/state.json`) were left unstaged during task commits.
- An unrelated concurrent commit `40e468d` (`docs: record that sql.Table refuses refined fields`) landed on `main` after Task 3 from another session; it touched `docs/SPEC.md`, `docs/IMPLEMENTATION-NOTES.md`, `.planning/ROADMAP.md` and `.planning/REQUIREMENTS.md` in disjoint sections and was left untouched. `plan_head_after` (`88ce728`) is the HEAD after this plan's three task commits.

## Authentication Gates
None.

## User Setup Required

None - no external service configuration required.

## Verification Evidence
- `blood check` -> `ok: check`
- `blood test` -> `ok listed=0 picked=198 executed=138 passed=198 failed=0 skipped=0 refused=0 cached=60`
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`
- `blood rewrite --to 0.0.24 --from 0.0.23 --json` -> `{"ok":true,"from":"0.0.23","to":"0.0.24","migrations":["to-0.0.24.blood"],"applied":false,"files_scanned":44,"files":[]}`
- `(cd tests/fixtures/verify_app && blood check && blood test && blood lint --json)` -> check ok, `picked=1 passed=1 failed=0 refused=0`, lint `count:0`
- `blood test --json src/cli/toolchain_tests.blood` -> `ok: true`, `picked: 5`, `passed: 5`, `failed: 0`, `refused: 0`

## Next Phase Readiness
- TOOL-01 is complete; ready for Plan 02-02 (DOCS-01) to reconcile contracts on the Blood 0.0.24 baseline
- `LintReport`/`lint_report_ok` are available for later `kardio ci` (Phase 7) consumers
- Blood 0.0.23 remains installed only as a fallback; no repository surface targets it

## Self-Check: PASSED

- Created file exists on disk: `src/cli/toolchain_tests.blood`
- Task commits verified ancestors of HEAD: `9f2e743`, `3fb2970`, `88ce728` (`git rev-list --count 97cab332...HEAD` = 3)
- Re-ran acceptance criteria: `blood check` ok, `blood test` 198 passed/0 failed, `blood lint --json` count 0, rewrite `applied:false`/`files:[]`, fixture check/test/lint green, `blood test --json src/cli/toolchain_tests.blood` ok true/failed 0

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
