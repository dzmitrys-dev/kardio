---
phase: 01-cli-and-agent-contract
plan: 07
subsystem: cli
tags: [blood, kardio-test, pkg-verify-fixture, docs-contract, phase-gate]

requires:
  - phase: 01-cli-and-agent-contract
    provides: "Plans 01-01..01-06: full Phase 1 CLI (new/gen/check/map/routes/sync/test) with stable JSON contracts, schemas/check|gen|map.schema.json, templates + embedded mirror, test --changed baseline (01-06 docs-surfaces list), check diagnostic/patch caveats (01-05 disclosed limitations)"
provides:
  - "`tests/fixtures/verify_app/` offline fixture: `pkg/verify` test_dep pinned in committed `package.lock` to v0.0.23 commit f3fc22c, minimal api-mode `kardio.toml`, one deterministic `verify.property` invariant spec passing through both `blood test --json` and built `kardio test --json`"
  - "`docs/CLI.md` declares `Status: **implemented**` for Phase 1 and documents the chosen `routes`/`sync`/`test` JSON shapes, `.kardio/generated.json` + `.kardio/test-state.json` formats, `kardio new` `package.blood`/`.gitignore` + fullstack smoke route vs api omission, and `blood map --json` as optional supplementary data"
  - "`docs/IMPLEMENTATION-NOTES.md` records the implemented CLI architecture, output/error contract, template embedding drift rule, unloaded-declaration + `app/generated/` lowering, manifest exclusions, test-state semantics, diagnostic/patch rules (incl. bare-call `?` caveat and multiline-row patch omission), TLS rules, and the Phase 1 `check` scope boundary"
  - "AGENTS.md docs-in-step surfaces reconciled: README status labels, `templates/SKILLS.md` + embedded mirror (test now available), root ROADMAP feature labels; `schemas/*.json` byte-identical (test result stays prose-contract, pinned by strict mirror test)"
  - "Phase-gate acceptance executed end-to-end through the built release binary: fixture invariant, repo gates (193 passed, lint 0), fullstack chain, api chain, plus drift/needs probes"
affects: [phase-01-verification, docs, ci]

actuals:
  tokens: 6714
  tasks: 2
  commits: 2
plan_head_before: cebceb6604fce4e3cb5e40c2dd82c1e56a0e3cbe
plan_head_after: d5cefec

tech-stack:
  added: []
  patterns: ["fixture test_dep pinned via `blood pkg lock` (never hand-edited), first-party verify at v0.0.23 tag commit, `test_only: true`", "docs contract for schema-less commands (test/routes results) is prose in docs/CLI.md pinned by strict deny-unknown mirror tests in src/cli/*_tests.blood", "embedded template consts in src/cli/templates.blood mirror templates/* under a drift test — template prose edits land in both files together"]

key-files:
  created:
    - tests/fixtures/verify_app/package.blood
    - tests/fixtures/verify_app/package.lock
    - tests/fixtures/verify_app/kardio.toml
    - tests/fixtures/verify_app/tests/property_tests.blood
  modified:
    - docs/CLI.md
    - docs/IMPLEMENTATION-NOTES.md
    - README.md
    - templates/SKILLS.md
    - src/cli/templates.blood
    - ROADMAP.md

key-decisions:
  - "Fixture uses compiler-qualified `verify.TrialOptions {...}` (bare `TrialOptions` is unbound in 0.0.23; compiler suggests the qualified name) with the plan's seed 1 / trials 10 / name invariant values"
  - "No `schemas/test.schema.json` added: plan must-have requires schemas unchanged, so the test result shape is documented prose in docs/CLI.md and pinned by the strict mirror test from 01-06 (the schemas/ decision flagged in 01-06's docs-surfaces table)"
  - "AGENTS.md docs-in-step rows beyond the plan's files_modified were updated in the Task 2 commit (README, templates/SKILLS.md + embedded mirror, root ROADMAP feature labels); .planning/ROADMAP phase progress and STATE.md left to the orchestrator"
  - "Root ROADMAP TLS item is checked for `check` only, with the `build` guardrail explicitly left planned (Phase 6); Phase 1 heading/progress labels untouched"

patterns-established:
  - "Phase-gate acceptance lives outside per-task verify: built release binary + temp-dir fullstack/api chains + fixture, run once at plan end"
  - "Docs describe only shipped Phase 1 behavior; derive-vs-codegen for kardio.Table stays an open decision (SPEC §9), described as open in both README and IMPLEMENTATION-NOTES"

requirements-completed: [CLI-09, TEST-01]

coverage:
  - id: D1
    description: "pkg/verify fixture app with pinned first-party test_dep and deterministic invariant spec passing blood test --json and built kardio test --json"
    requirement: "CLI-09"
    verification:
      - kind: unit
        ref: "tests/fixtures/verify_app/tests/property_tests.blood via (cd tests/fixtures/verify_app && blood test --json) -> ok:true passed:1 exit 0; blood check ok, lint count 0"
        status: pass
      - kind: other
        ref: "phase gate 1: built binary in fixture -> {\"ok\":true,\"selected\":1,\"passed\":1} exit 0"
        status: pass
    human_judgment: false
  - id: D2
    description: "docs/CLI.md + docs/IMPLEMENTATION-NOTES.md describe implemented Phase 1 contract/state/scope; schemas unchanged"
    requirement: "CLI-09"
    verification:
      - kind: other
        ref: "Task 2 grep gate (Status: **implemented**, package.blood/.gitignore/test-state/generated/routes|sync|test --json tokens, kardio.cli.main, blood-lint.json) PASS; sha256sum -c pins for schemas/check|gen|map.schema.json PASS (unchanged)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Phase-gate end-to-end acceptance: fullstack + api chains and repo gates through the built binary"
    requirement: "TEST-01"
    verification:
      - kind: e2e
        ref: "phase gate 3 fullstack chain (new dry-run/real, check, map, routes, gen resource dry-run/real, sync, sync --check, check, test --changed selected 4, blood check/test/lint 0) exit 0"
        status: pass
      - kind: e2e
        ref: "phase gate 4 api chain (no app/views, no app/assets, check ok, blood check/test/lint 0) exit 0"
        status: pass
      - kind: unit
        ref: "phase gate 2: blood check ok, blood test 193 passed/0 failed, blood lint --json count 0"
        status: pass
    human_judgment: false

duration: 2min
completed: 2026-12-26
status: complete
---

# Phase 1 Plan 07: Verify Fixture, Docs Contract, and Phase Gate Summary

**Pinned `pkg/verify` fixture app proving invariant specs through both `blood test` and built `kardio test`, docs reconciled to the implemented Phase 1 CLI (schemas untouched), and the full phase-gate acceptance chain passing through the release binary for both fullstack and api modes**

## Performance

- **Duration:** 2 min (recorded start/end epochs; includes four release-binary gate builds)
- **Started:** 2026-12-26T19:11:22Z
- **Completed:** 2026-12-26T19:13:33Z
- **Tasks:** 2
- **Files modified:** 10 (4 created, 6 modified; SUMMARY.md itself excluded)

## Accomplishments
- `tests/fixtures/verify_app/`: `package.blood` with `verify` test_dep, generated `package.lock` pinning verify 0.1.0 to `f3fc22cb0beab5bef698feaf274a7d472deb61af` (`refs/tags/v0.0.23`, `test_only: true`), minimal `kardio.toml` (`mode = "api"`, `profile = "test"`), and one deterministic `verify.property(verify.TrialOptions { seed: 1, trials: 10, name: "invariant" })` spec — no Docker, ports, or network at test time
- `docs/CLI.md`: header now `Status: **implemented**` for Phase 1 (no `not implemented yet` / `Status: **planned**` remain; later-phase commands stay marked later/out of Phase 1); `kardio new` lists `package.blood` + `.gitignore`, fullstack HTML smoke route (`GET /` -> `app/actions/index.blood` -> `app/views/index.blood`) vs api omission with fullstack-only capability flags false; chosen JSON shapes for `routes --json` (per-item `mode`, `streams`, channel `middleware`), `sync --json` (optional `message`/`hint` on drift), `test --json` (failures fields, `kardio::test::no_matches` envelope exit 2, compiler-refusal failures exit 1, zero-change `--changed` `selected: 0`); `.kardio/generated.json` and `.kardio/test-state.json` formats; `blood map --json` optional supplementary for `map`/`routes`/`sync`
- `docs/IMPLEMENTATION-NOTES.md`: implemented CLI architecture (entrypoint `kardio.cli.main`, locked `toml`/`diff` deps, `blood-lint.json`), shared output/error contract (single-object `--json`, envelope, exits 0/1/2/3, TTY-gated ANSI), template embedding + drift test, unloaded-declaration + `app/generated/` lowering, manifest exclusions, test-state semantics incl. green full-coverage write gate, diagnostic normalization/patch rules incl. the 01-05 caveats (bare-call fails patch also needs `?` at the call site; multiline needs/fails rows omit the patch), TLS profile rules, and the Phase 1 `check` scope boundary (models/SQL/schema with Phases 3/5; stdlib-only generated prelude pending the kardio dependency, D-05)
- Phase-gate acceptance (all four blocks) passed through the built release binary; see the per-criterion table under Verification

## Task Commits

Each task was committed atomically:

1. **Task 1: `pkg/verify` fixture app with pinned dependency and invariant spec** - `1926b5c` (feat)
2. **Task 2: Document implemented Phase 1 CLI contract, state formats, and scope limits** - `d5cefec` (docs)

**Plan metadata:** committed separately as docs (this SUMMARY.md only; STATE.md and .planning/ROADMAP.md progress owned by the orchestrator per dispatch constraints). Measured ledger range `cebceb6..d5cefec` = 2 commits at SUMMARY write.

## Files Created/Modified
- `tests/fixtures/verify_app/package.blood` - fixture package manifest with `verify` test_dep
- `tests/fixtures/verify_app/package.lock` - `blood pkg lock` output pinning verify to the v0.0.23 first-party commit (not hand-edited)
- `tests/fixtures/verify_app/kardio.toml` - minimal api-mode test-profile config so built `kardio test` resolves the fixture root
- `tests/fixtures/verify_app/tests/property_tests.blood` - deterministic `verify.property` invariant spec in `namespace verify_app`
- `docs/CLI.md` - implemented Phase 1 CLI contract (status, new file list, routes/sync/test shapes, state files, supplementary map data)
- `docs/IMPLEMENTATION-NOTES.md` - implemented CLI architecture/lowering/manifest/test-state/diagnostics/TLS/scope notes; stale "will" rows updated to present tense
- `README.md` - `kardio test` status labels: implemented CLI list includes `test`, CLI table row `planned` -> `works`, planned-list prose no longer names `kardio test`
- `templates/SKILLS.md` + `src/cli/templates.blood` - Commands section: `kardio test [--changed] --json` moved from Planned to Available now (both template and embedded mirror, drift-tested)
- `ROADMAP.md` (root) - Phase 1 feature labels: check.schema output and `test --changed` checked; TLS guardrail checked for `check` with `build` left planned

## Docs surfaces requiring updates (AGENTS.md "Keep docs in step") — per-surface disposition

| Surface | Disposition |
|---|---|
| `docs/CLI.md` | Updated (Task 2): implemented status, new file list, smoke route vs api, routes/sync/test shapes, state formats, supplementary `blood map --json` |
| `README.md` | Updated: `kardio test` works (CLI list, CLI table, agents prose); derive-vs-codegen still described as open |
| `templates/SKILLS.md` | Updated: `kardio test [--changed] --json` under Available now; mirrored identically in `src/cli/templates.blood` (embedded copy) instead of hand-editing generated app files — generated apps regenerate via `kardio sync` |
| `schemas/` | No change (decision): the three schemas are byte-identical (sha256 pins verified); no `test.schema.json` added per plan must-have — test result is documented prose pinned by the strict mirror test |
| `docs/SPEC.md` | No change needed: target design unchanged by Phase 1 closure; derive-vs-codegen remains the open SPEC §9 decision and is not claimed settled anywhere |
| `docs/IMPLEMENTATION-NOTES.md` | Updated: full implemented-CLI section incl. 01-05/01-06 caveats |
| `ROADMAP.md` (root) | Updated feature-usability labels only (check.schema, test --changed, TLS-in-check); Phase 1 heading/checklist progress left to the orchestrator |
| `.planning/ROADMAP.md`, `.planning/STATE.md` | Untouched per dispatch constraints (orchestrator owns phase completion/progress) |
| `site/`, `llms.txt`, `CHANGELOG.md` | No change: `site/` is untracked parallel work outside this plan; `llms.txt`/`CHANGELOG.md` do not exist yet ("once they exist" row) |

## Decisions Made
- **Qualified TrialOptions:** the plan's bare `TrialOptions {...}` is unbound under 0.0.23 in the fixture namespace; used `verify.TrialOptions` with the plan's exact seed/trials/name values (see Deviations).
- **schemas/ decision (from 01-06):** prose-only test contract. Adding `schemas/test.schema.json` would violate this plan's "schemas/*.json unchanged" must-have and its sha256 verify pins, so `docs/CLI.md` documents the shape and the strict mirror test in `testcmd_tests.blood` pins it.
- **Docs scope:** AGENTS.md requires every describing surface updated in the same commit, so Task 2 also touched README/templates/ROADMAP-root beyond the plan's `files_modified` (disclosed as Deviation 2). No Blood code examples were added to docs, so no new `blood check` surface was introduced; the one `.blood` change is the template string constant, verified by check/test/lint.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Qualified `verify.TrialOptions` in the fixture spec**
- **Found during:** Task 1 (first `(cd tests/fixtures/verify_app && blood test --json)`)
- **Issue:** Bare `TrialOptions` rejected: `unbound_name: TrialOptions is not bound; did you mean verify.TrialOptions?` (exit 2, `ok:false`)
- **Fix:** Qualified the type as `verify.TrialOptions { seed: 1, trials: 10, name: "invariant" }`, keeping the plan's deterministic values and closure shape
- **Files modified:** `tests/fixtures/verify_app/tests/property_tests.blood`
- **Verification:** `blood test --json` in fixture -> `ok:true`, `passed:1`, exit 0; `blood check` ok, lint count 0
- **Committed in:** `1926b5c`

**2. [Rule 2 - Missing critical] AGENTS.md docs-in-step surfaces beyond plan `files_modified`**
- **Found during:** Task 2 (dispatch constraints + AGENTS.md table require surface-by-surface reconciliation)
- **Issue:** Plan lists only `docs/CLI.md` + `docs/IMPLEMENTATION-NOTES.md`, but README still labeled `kardio test` planned, the SKILLS template (and its embedded mirror) told agents not to call it, and root ROADMAP labels were stale — describing planned behavior as unimplemented after Phase 1 shipped it
- **Fix:** Updated README status labels, `templates/SKILLS.md` + identical `src/cli/templates.blood` mirror (Available now), and root ROADMAP feature labels in the Task 2 commit; documented every other surface (updated / no-change + why) in the table above
- **Files modified:** `README.md`, `templates/SKILLS.md`, `src/cli/templates.blood`, `ROADMAP.md`
- **Verification:** Task 2 grep gate PASS; `blood check` ok, `blood test` (templates/new/sync suites) 37 passed, lint count 0; generated-app dry-run diff in gate 3 shows the new SKILLS commands text
- **Committed in:** `d5cefec`

---

**Total deviations:** 2 auto-fixed (1 Rule 1, 1 Rule 2)
**Impact on plan:** No scope change to the two plan tasks. Fix 1 is required by the observed 0.0.23 compiler binding; Fix 2 is the AGENTS.md same-commit docs rule. `.planning/STATE.md` (modified), `.planning/state.json` (untracked), and `site/` (untracked) were never staged, modified, or reverted.

## Known Stubs

None in files created/modified by this plan (fixture is a real passing spec; docs describe shipped behavior). Carried limitations documented in `docs/IMPLEMENTATION-NOTES.md` (from 01-05, not stubs introduced here): bare-call `fails` row patches do not add `?` at the call site, and multiline `needs`/`fails` rows omit patches.

## Issues Encountered
- `blood show --docs verify.property` does not resolve outside the fixture package ("not found ... branch main"); the exact shape was taken from `blood guide testing` plus the toolchain `pkg.sig` (`verify.TrialOptions` fields/defaults), then confirmed by the compiler.
- Task 2's verify initially failed only on literal tokens `sync --json` / `test --json` (headings use bracketed flag form); added both literals in prose. No other verify token was missing.
- The cross-phase WINDOWS.md ledger does not exist in this repo and `gsd_run windows append` was not available (same as 01-04..01-06), so no ledger append was made (best-effort per executor rules); there are no stubs/skips/unrun verifies to record.

## Verification

### Task gates
| Check | Result |
|-------|--------|
| Task 1 automated (`package.lock` present, verify test_dep, `mode = "api"`, fixture `blood test --json`) | PASS — `ok:true`, `passed:1`, exit 0 |
| Task 2 automated (docs tokens + schema sha256 pins) | PASS — `TASK2_VERIFY_PASS` |
| `blood check && blood lint --json` after Task 2 | ok, lint `"count":0` |
| `blood test src/cli/templates_tests.blood src/cli/new_tests.blood src/cli/sync_tests.blood` | 37 passed / 0 failed |

### Phase-gate acceptance (built release binary, this plan)
| Gate | Result |
|-------|--------|
| Gate 1: fixture `kardio test --json` | PASS — `{"ok":true,"selected":1,"passed":1}` exit 0 |
| Gate 2: repo `blood check && blood test && blood lint --json` | PASS — 193 passed / 0 failed, lint `"count":0` |
| Gate 3: fullstack chain (new dry-run/real with `package.blood`/`.gitignore`/smoke route, check ok 14->19 files, map/routes JSON, gen resource dry-run+real, sync updated then `--check` clean, `test --changed` selected 4 passed 4, generated app check/test/lint 0) | PASS exit 0 |
| Gate 4: api chain (`app/views`/`app/assets` absent, check ok, generated app blood check/test/lint 0) | PASS exit 0 |
| Probe: `sync --check` on drifted SKILLS.md | PASS — `ok:false` with exact message/hint, exit 1 |
| Probe: needs violation via built binary | check reports errors exit flow (layout + blood diagnostics); normalized needs/fails patch round-trips are covered by the 01-05 suites inside the 193-test run |

### Roadmap Phase 1 success criteria (per criterion)
| # | Criterion | Evidence |
|---|-----------|----------|
| 1 | `new --dry-run --json` previews without writing; default fullstack writes mode + views/assets; generated app passes blood check/test/lint | Gate 3 PASS (dry-run diff, real run, generated app gates 0) |
| 2 | api mode plans JSON-only layout; map/routes report mode; check rejects fullstack artifacts in api apps | Gate 4 PASS for layout omission + check ok; mode reporting and artifact rejection covered by mode/map/routes suites in the 193-test run (01-04/01-05) |
| 3 | check --json normalized needs/fails diagnostics with contract/hint/patch exit 1; prod direct-TLS warning with patch | 01-05 binary smokes + diagnostics/tls suites in the 193-test run; needs probe this plan confirms error flow |
| 4 | gen resource dry-run writes nothing w/ planned diffs/actions/next commands; real run atomic + refuses user-edited without `--force`; fullstack view+metadata, api JSON-only | Gate 3 PASS (dry-run + real, view/metadata files created); manifest-refusal covered by gen/manifest suites in the 193-test run |
| 5 | map/routes/sync accurate; `sync --check` exits 1 on drift | Gate 3 PASS + drift probe exit 1 with exact message/hint |
| 6 | `test --changed` runs only affected tests + pkg/verify invariants w/ replay tokens; deterministic in-memory prelude, no Docker/ports/network | Gate 3 `test --changed` selected 4 passed 4; Gate 1 fixture invariant passed 1 through built binary; replay/minimized mapping covered by 01-06 suites |

## Threat Flags

None — no new network endpoints, auth paths, or schema surfaces beyond the plan threat register (T-01-23 first-party pinned fixture dep with generated lock; T-01-24 docs-only contract updates with schemas byte-identical).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Phase 1 is ready for `/gsd-verify-work`: all seven commands dispatch, fixture + docs + phase gate are committed, repo gates green (193 passed, lint 0), schemas untouched.
- Carried into later phases by design: check SQL/schema scope (Phases 3/5), `build` TLS guardrail (Phase 6), derive-vs-codegen open decision (SPEC §9), bare-call `?` patch caveat and multiline-row patch omission.
- Orchestrator-owned close-out remaining: STATE.md / .planning/ROADMAP.md progress and phase completion (not touched here per dispatch constraints).

## Self-Check: PASSED

- All 10 created/modified files verified on disk plus this SUMMARY.md; commits `1926b5c`, `d5cefec` are ancestors of HEAD (`git rev-list --count cebceb6..HEAD` = 2 at SUMMARY write, measured from the persisted ledger)
- Task verifies PASS; all four phase-gate blocks PASS exit 0; full suite 193/193; lint `"count":0`
- `schemas/*.json` sha256 pins verified unchanged; working tree contains only the pre-existing dirt (`.planning/STATE.md` modified, untracked `.planning/state.json` and `site/`)

---
*Phase: 01-cli-and-agent-contract*
*Completed: 2026-12-26*
