---
phase: 01-cli-and-agent-contract
plan: 06
subsystem: cli
tags: [blood, kardio-test, changed-selection, git-baseline, replay-tokens]

requires:
  - phase: 01-cli-and-agent-contract
    provides: "Plan 01-01 CLI spine (CliError codes incl. CODE_TEST_NO_MATCHES, emit_json, OutputStyle), Plan 01-02 project model/templates/ToolRunner (run_new apps, load_config/find_project_root, ToolScript.Fake), Plan 01-03 declaration parsers, Plan 01-04 ProjectGraph analysis + parse_test_locations, Plan 01-05 check pipeline patterns (run_tool JSON decode, render_check_human)"
provides:
  - "`kardio test [TARGET...] [--changed] [--json]` end-to-end over `blood test --json`: counts, sorted failures with user file/line, minimized counterexamples, replay tokens, exit 0/1/2"
  - "Test-location index mapping `choice.name` to the indexed `test \"...\"` declaration (seeded tape / verify.property failures without a path in detail), `.blood:<line>` fallback with absolute-path normalization"
  - "Zero-match rule: `kardio::test::no_matches` exit 2 only when `picked == 0` and every refusal is unknown/no-match; compiler refusals (even at picked 0) become failures with exit 1"
  - "`--changed` green baseline in gitignored `.kardio/test-state.json` (green commit + dirty sha256 entries + fingerprint), written atomically only after fully green full-coverage runs"
  - "Changed-file selection through the dependency graph (static analysis + optional `blood map` supplement) with conservative widening; worktree-prefix normalization for apps nested in a parent repository"
affects: [01-07, test, ci]

actuals:
  tokens: 26082
  tasks: 2
  commits: 4
plan_head_before: 0410ceea5985ec94f9bb16af63a51eda5b84ef52
plan_head_after: 581b137

tech-stack:
  added: []
  patterns: ["blood test --json decoded tolerantly (unknown fields ignored); refusal classifier separates unknown/no-match from compiler [check]/[load]/rejected refusals before any zero-match decision", "failure dedup: a check refusal emitted in both choices and refusals yields one Failure (choice mapping wins)", "changed selection = committed diff names + dirty-delta vs recorded hashes, each mapped file-by-file through sibling/direct/1-hop symbol scan plus module-graph edges; any unmappable or widen-class change discards the whole selection for a full run", "baseline gate is conjunctive and checked in one place: changed && covered && blood invoked && tool+json exit 0 && ok && failed==0 && skipped==0 && passed==selected && failures empty && inside git repo"]

key-files:
  created:
    - src/cli/testcmd.blood
    - src/cli/teststate.blood
    - src/cli/testcmd_tests.blood
    - src/cli/teststate_tests.blood
  modified:
    - bin/kardio.blood

key-decisions:
  - "Check refusals duplicated in both `choices` and `refusals` are deduplicated by (test, trimmed message); the choice-derived entry (index-first location) wins over the refusal-derived entry (text-first)"
  - "`app/jobs/**` declaration edits widen to a full run (they lower into generated code, like app/models); app/actions, app/views, tests, and non-shared src/ files map through the graph"
  - "A `load_config` failure inside `--changed` mapping widens to a full run instead of failing the command; `blood test` surfaces real project errors as failures"
  - "`git status --porcelain --untracked-files=all`: new files inside brand-new directories are fingerprinted individually instead of collapsing to a `dir/` entry"
  - "render_test_human lives in testcmd.blood (not inline in bin) so the exact UI-SPEC failure block and summary line are unit-testable"

patterns-established:
  - "tcmd_run_blood(root, targets, start) -> (TestResult, tool_code, json_exit_code) isolates the blood invocation from selection/baseline policy in run_test"
  - "Git helpers (current_head, git_worktree_prefix, dirty_files, changed_files) return Option with None = full run; all git/blood calls go through ToolRunner argv arrays"
  - "Every git-derived path passes normalize_git_path(prefix, path) before hashing, storage, or mapping; paths outside the project root are dropped"

requirements-completed: [CLI-09, TEST-01]

coverage:
  - id: D1
    description: "kardio test --json end-to-end (tracer): blood test JSON mapping, explicit target forwarding, zero-match vs compiler-refusal exits, missing-blood/malformed errors"
    requirement: "CLI-09"
    verification:
      - kind: unit
        ref: "src/cli/testcmd_tests.blood Task 1 tests (11: counts+forwarding+strict mirror, observation failure replay/minimized/index line, detail replay token+draws, refusal mapping+dedup, zero-match exact copy, picked-0 compiler refusal, unindexed fallback+sort, missing blood/malformed, human block exact, Live generated app+bogus target, Live seeded-tape declaration line+replay)"
        status: pass
      - kind: other
        ref: "built binary: test --json ok selected 2; bogus target -> kardio::test::no_matches exit 2 exact message/hint; human summary line exact"
        status: pass
    human_judgment: false
  - id: D2
    description: "--changed baseline: missing/corrupt/unresolvable state runs full suite ignoring explicit targets; state written only after fully green full-coverage runs; zero-change early return"
    requirement: "CLI-09"
    verification:
      - kind: unit
        ref: "src/cli/testcmd_tests.blood Task 2 additions (non-changed never writes, partial/skipped/passed-short/failing leave bytes, corrupt full run, explicit union, outside-git no write) + src/cli/teststate_tests.blood (missing-state full+write, zero-change selected 0 no blood call)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Dependency-graph selection mapping edited action/helper/test files to affected tests; config/model/migration/generated/shared-type/deleted/unknown/unmapped widen; compiler deps edges used with static fallback"
    requirement: "CLI-09"
    verification:
      - kind: unit
        ref: "src/cli/teststate_tests.blood (direct map selections sibling/direct/1-hop/self, widen table, edited-action run records dirty hash, compiler-deps edge + queue_missing fallback, committed-diff vs unchanged-dirty)"
        status: pass
      - kind: other
        ref: "built binary: edited app/actions/health.blood -> --changed selected the 2 smoke tests and recorded the dirty entry"
        status: pass
    human_judgment: false
  - id: D4
    description: "Nested parent-repository layout: git paths normalized by worktree prefix for dirty hashing, baseline storage, committed diff, and mapping; outside-project changes filtered"
    requirement: "CLI-09"
    verification:
      - kind: unit
        ref: "src/cli/teststate_tests.blood#nested parent repo paths normalize for dirty committed and mapping (real git Live probes + Fake mapped runs)"
        status: pass
    human_judgment: false
  - id: D5
    description: "Generated tests/smoke run through the deterministic stdlib-only prelude (fixed clock, MemFs), no Docker/ports/network (TEST-01 test side)"
    requirement: "TEST-01"
    verification:
      - kind: unit
        ref: "src/cli/testcmd_tests.blood#live passing generated app (run_new fullstack app through ToolRunner.Live, ok selected>=1)"
        status: pass
      - kind: other
        ref: "built binary: kardio test --json on a fresh `kardio new` app -> ok:true selected 2 passed 2"
        status: pass
    human_judgment: false

duration: 9min
completed: 2026-12-26
status: complete
---

# Phase 1 Plan 06: Kardio Test Summary

**`kardio test` end-to-end over `blood test --json` — sorted failures with user test file/line (index-mapped for seeded tapes and property specs), minimized counterexamples and replay tokens, strict zero-match vs compiler-refusal exits, and a gitignored green baseline driving dependency-graph `--changed` selection that only ever records fully green full-coverage runs**

## Performance

- **Duration:** 9 min
- **Started:** 2026-12-26T19:01:39Z
- **Completed:** 2026-12-26T19:10:29Z
- **Tasks:** 2
- **Files modified:** 5 (4 created, 1 modified; SUMMARY.md itself excluded)

## Accomplishments
- `src/cli/testcmd.blood`: `BloodObservation`/`BloodChoice`/`BloodRefusal`/`BloodTestJson` decode structs, `Failure`/`TestResult` output structs (`r#test` field renaming to JSON `test`), `run_test` with the refusal classifier and zero-match rule, test-location index (`walk_project_files` + `parse_test_locations`, exact → unique suffix → bare-title resolution) with `.blood:<line>` fallback and absolute-under-root normalization, replay/minimized extraction from `observation.reduced`/`original` and detail (`replay token:`, `replay `, `draws [...]`), failure sort by `(test, file, line)`, and `render_test_human` (UI-SPEC diagnostic blocks with `minimized:`/`replay:` lines and the exact `Summary: N selected, N passed, N failed, N skipped (N ms).` line)
- `src/cli/teststate.blood`: `StateDirty`/`TestState`, `state_path`/`load_test_state` (absent/corrupt → `.None`)/`save_test_state` (atomic), `current_head`, `git_worktree_prefix`, `normalize_git_path`, `dirty_files` (porcelain parsing incl. renames/quotes, `deleted` literal, sorted), `fingerprint_of` (sha256 of sorted `path\tsha256\n` lines), `changed_files` (verify green commit → committed diff names + dirty-delta, prefix-normalized), and `map_changed_to_targets` (analyze + compiler supplement, sibling/direct/1-hop symbol scan plus module-graph edges, widen table)
- `bin/kardio.blood`: `Command.Test` dispatch — root via `find_project_root("")`, `run_test(root, targets, changed)`, `--json` emits `TestResult`, human mode renders failure blocks; exit 0 ok / 1 failures / 2 zero-match via `CliError` envelope
- Baseline write gate (T-01-20): state written only when the run was `--changed`, covered the change set (full run or full mapped union), actually invoked blood with tool and JSON exit 0, and finished `ok` with `failed == 0`, `skipped == 0`, `passed == selected`, no failures, inside a git repo; zero-change `--changed` returns `ok:true, selected:0` without invoking blood and never writes
- Repo gates green: `blood check` ok, `blood test` 193 passed / 0 failed, `blood lint --json` count 0; built-binary smokes verified (clean run, missing-baseline full run + state write, edited-action mapped run, bogus-target exit 2, gitignored state file)

## Task Commits

Each task was committed atomically:

1. **Task 1: `kardio test --json [TARGET...]` end-to-end with blood test JSON mapping, failures, and replay tokens (tracer)** - `2403417` (feat)
2. **Task 2: `--changed` baseline state, dirty fingerprint, changed-file selection, and green-only state updates** - `a2901f9` (feat), plus Rule 1 fixup `581b137` (fix: `--untracked-files=all`)

**Plan metadata:** committed separately as docs (this SUMMARY.md only; STATE/ROADMAP owned by the orchestrator per dispatch constraints). Note: measured ledger range `0410cee..581b137` counts 4 commits because an unrelated concurrent commit `0c61399` (docs: TLS/crypto limits) landed on main during execution; the three task commits above are this plan's.

## Files Created/Modified
- `src/cli/testcmd.blood` - blood test JSON decode, Failure/TestResult, run_test (incl. --changed integration), test-location index, failure/replay mapping, render_test_human
- `src/cli/teststate.blood` - TestState/StateDirty load/save, git helpers + prefix normalization, dirty fingerprint, changed_files, map_changed_to_targets
- `bin/kardio.blood` - `Command.Test` dispatch (`run_test_command`) replacing the 01-01 stub; this was the last remaining command stub
- `src/cli/testcmd_tests.blood` - 16 tests (Task 1 mapping/index/replay/zero-match/integration + Task 2 baseline-gate/union/outside-git)
- `src/cli/teststate_tests.blood` - 13 tests (normalize/fingerprint/dirty/changed_files units, direct mapping + widen table, Live dirty probe, runner-level selection, compiler-edge fallback, nested parent-repo layout)

## Decisions Made
- **Refusal dedup precedence:** live probes showed a `[check]` refusal appears both as a `choices[]` entry (observation null) and a `refusals[]` entry. Mapping both would double-count, so refusal entries duplicating a choice failure (same test, same trimmed message) are skipped; the choice-derived location (index-first) wins for those, while refusal-only entries keep text-first location precedence per the plan.
- **`app/jobs/**` widens:** job declaration files lower into `app/generated/jobs.blood`, so edits are treated like model edits (the plan's widen list names `app/jobs/**` declarations; the generic allowed-dirs sentence is satisfied because widening is always a correct, if slower, answer). Documented here for 01-07/docs.
- **Config-load failure widens:** inside `--changed`, a `load_config` failure returns the full-run path instead of a config error; `blood test` surfaces real project errors as failures. Targeted (non-changed) runs never load config.
- **Lotus of git argv:** `git status --porcelain --untracked-files=all` (see Deviations #5).
- **Docs surfaces intentionally untouched** (see the docs-surfaces section below): dispatch constraints forbid hand-editing the pre-existing dirty docs tree, and whole-phase docs reconciliation is owned by Plan 01-07.

## Docs surfaces requiring updates for `kardio test` (for Plan 01-07, per AGENTS.md "Keep docs in step")

No docs were hand-edited in this plan (dispatch constraint + 01-07 owns reconciliation). The following surfaces need updates so the docs describe only shipped behavior:

| Surface | Required update for `kardio test` |
|---|---|
| `docs/CLI.md` | `test` section: document `--changed` semantics (baseline `.kardio/test-state.json`, missing/corrupt/unresolvable → full run ignoring explicit targets, zero-change `selected: 0` exit 0, green-only full-coverage baseline gate), exit codes 0/1/2, zero-match code/message/hint verbatim, `failures[]` fields (`test`, `file`, `line`, `message`, optional `minimized`/`replay`), human summary line format |
| `README.md` | Status labels: `kardio test` (incl. `--changed`) is usable — remove any planned/not-implemented label; CLI command list already names `test` |
| `templates/SKILLS.md` | Command cheatsheet GENERATED block: ensure `kardio test --changed --json` appears (sync regenerates; verify template text) |
| `schemas/` | No `test.schema.json` exists. Decide in 01-07: add `schemas/test.schema.json` mirroring `TestResult`/`Failure` (`additionalProperties: false`, `minimized`/`replay` optional via `omit_empty`) or explicitly document the test result as prose-only in `docs/CLI.md`. The emitted JSON already conforms to the structs in `src/cli/testcmd.blood`; a strict deny-unknown mirror test exists in `testcmd_tests.blood` |
| `docs/IMPLEMENTATION-NOTES.md` | Blood 0.0.23 `blood test --json` observed shapes: `observation: null` on refused choices, `[check]` refusals duplicated in choices+refusals, seeded-tape detail without path (`assertion_failed: 35 >= 10`, tokens in `original`/`reduced`); `--untracked-files=all` rationale; `app/jobs/**` widen decision |
| `ROADMAP.md` | Status labels for CLI-09 / TEST-01 (orchestrator/01-07 owned; not touched here) |
| `site/`, `llms.txt`, `CHANGELOG.md` | Only once those surfaces exist per AGENTS.md (site/ is currently untracked parallel work — do not touch in 01-06) |
| `src/cli/templates.blood` | No change needed: generated `.gitignore` already contains `.kardio/test-state.json` (verified by test) |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Deduplicated check refusals emitted in both choices and refusals**
- **Found during:** Task 1 (live probe of `blood test --json` on a type-error test before writing fixtures)
- **Issue:** A `[check]` refusal appears twice — as a choice with `observation: null` and as a `refusals[]` entry. Mapping both per the plan's literal text would double-count failures
- **Fix:** Skip a refusal entry when an identical (test, trimmed message) failure already came from choices; covered by the dedup test (2 failures, not 3, for one duplicated + one refusal-only entry)
- **Files modified:** `src/cli/testcmd.blood`, `src/cli/testcmd_tests.blood`
- **Verification:** refusal-mapping test passes; live seeded-tape integration unaffected
- **Committed in:** `2403417`

**2. [Rule 1 - Bug] Replay-token scanner stalled on the space after `replay token:`**
- **Found during:** Task 1 (first property-failure test run: `replay == .Some("token:")` fallback instead of the token)
- **Issue:** `tcmd_token_after` scanned from immediately after the marker, hitting the separating space as a token-stop byte
- **Fix:** Skip spaces/tabs after the marker before scanning (quote-aware for quoted tokens)
- **Files modified:** `src/cli/testcmd.blood`
- **Verification:** property mapping test passes (`replay == "bt1_prop"`, `minimized == "draws [10]"`)
- **Committed in:** `2403417`

**3. [Rule 3 - Blocking] `test` is a Blood keyword; the Failure field is `r#test`**
- **Found during:** Task 1 (first `blood check`: syntax_error on `pub test: str`)
- **Issue:** The plan-mandated field name collides with the `test` keyword
- **Fix:** Declared the field `r#test` with `@std.Json(rename: "test")`; wire JSON key remains `test` (asserted by the strict mirror test)
- **Files modified:** `src/cli/testcmd.blood`, `src/cli/testcmd_tests.blood`
- **Verification:** `blood check` ok; encoded JSON contains `"test":"..."`
- **Committed in:** `2403417`

**4. [Rule 1 - Lint] Removed needless clones and replaced a swallow-catch with lossy reads**
- **Found during:** Tasks 1-2 (lint gates: 11 + 12 findings initially)
- **Issue:** Defensive `.clone()` calls on borrow parameters broke the 0-finding gate; `tcmd_read_if_exists` caught `std.Malformed` by returning `""` (`empty_catch_swallow`)
- **Fix:** Span-driven clone removal, hoisting loop clones, and byte reads via `std.text.from_utf8_lossy` (malformed test files simply contribute no locations; no catch)
- **Files modified:** `src/cli/testcmd.blood`, `src/cli/teststate.blood`, both test files, `bin/kardio.blood`
- **Verification:** `blood check` ok, `blood lint --json` count 0, plan suites green after each pass
- **Committed in:** `2403417`, `a2901f9`

**5. [Rule 1 - Bug] `--untracked-files=all` so new files in new directories are fingerprinted**
- **Found during:** Task 2 review (after the task commit, before SUMMARY)
- **Issue:** Plain `git status --porcelain` collapses untracked directories to one `dir/` entry, which the parser skips — a new test/source file in a brand-new directory would be invisible to the dirty fingerprint and `--changed` could select too few tests
- **Fix:** `git status --porcelain --untracked-files=all`; dirty-files Live test now covers a file in a new `app/actions/newdir/`
- **Files modified:** `src/cli/teststate.blood`, `src/cli/teststate_tests.blood`, `src/cli/testcmd_tests.blood`
- **Verification:** 29/29 plan tests, lint 0, full suite 193/193
- **Committed in:** `581b137`

---

**Total deviations:** 5 auto-fixed (4 Rule 1, 1 Rule 3)
**Impact on plan:** No scope change. Fixes preserve every plan acceptance criterion; the dedup keeps failure counts truthful against live compiler output, and the untracked-files fix closes a selection-correctness hole. One operational incident (rogue commit + recovery) is documented under Issues Encountered; no work was lost.

## Known Stubs

None — `src/cli/testcmd.blood`, `src/cli/teststate.blood`, both suites, and `bin/kardio.blood` contain no placeholder/TODO/stub code (stub scan clean; the only match is the literal fixture token `replay_placeholder` in a test). The last `bin/kardio.blood` command stub (`test`) is now fully wired.

## Issues Encountered
- Live `blood test --json` probes (before fixtures): seeded-tape detail carries no path (`assertion_failed: 35 >= 10`; replay tokens in `observation.original`/`reduced`); `[check]` refusals appear in both `choices` (observation null) and `refusals`; unknown targets give `picked: 0`, `exit_code: 2`, refusal `unknown test target`. All three shapes are handled and test-covered.
- **Rogue-commit incident (recovered, no data loss):** during a manual binary smoke, a failed `cd` left the shell in the repo root, so the smoke script's `git init`/`config`/`add -A`/`commit` ran there and created a stray `base` commit (author `Tester <t@example.com>`, the fixture identity) sweeping in the Task 2 files plus unrelated untracked `site/` work and the dirty `.planning/STATE.md`. Recovery, before any further commit: unset the stray local `user.name`/`user.email`, `git reset --soft 0c61399`, unstaged everything, re-committed only the four Task 2 files (`a2901f9`), leaving `site/` untracked and `STATE.md` modified-unstaged exactly as before. The reset was `--soft` only (working tree and index contents preserved at each step); no `--hard`, clean, stash, or force-push was used. Verified afterwards: full suite 193/193, lint 0, `git status` shows only the pre-existing dirt.
- Pre-existing dirty files (`.planning/STATE.md` modified; untracked `.planning/state.json`, `site/`) were never staged, modified, or reverted by this plan; only the five plan files were staged, explicitly per path. The cross-phase WINDOWS.md ledger does not exist and `gsd_run` is unavailable in this environment (same as 01-04/01-05), so no ledger append was made (best-effort per executor rules); there are no stubs/skips/unrun verifies to record.
- AGENTS.md gained clarifying text mid-execution (derive-vs-codegen note in the workflow section); no `src/` derive usage was introduced by this plan, and the docs-in-step surfaces are listed above for 01-07 instead of being hand-edited (dispatch constraint).

## Verification

| Check | Result |
|-------|--------|
| `blood test --json src/cli/testcmd_tests.blood` (Task 1 gate, re-run at tracer gate) | ok, 11 passed / 0 failed |
| `blood test --json src/cli/testcmd_tests.blood src/cli/teststate_tests.blood` (Task 2 gate) | ok, 29 passed / 0 failed |
| `blood check && blood lint --json` | ok, lint `"count":0` |
| `blood test` (full suite) | ok, 193 passed / 0 failed / 0 skipped |
| `kardio test --json` (built binary, generated app) | exit 0, selected 2 passed 2 |
| `kardio test --changed --json` missing baseline (built binary) | full run exit 0; `.kardio/test-state.json` written (schema 1, 40-hex green, 64-hex fingerprint) |
| `kardio test --changed --json` after editing `app/actions/health.blood` (built binary) | selected the 2 mapped smoke tests; state dirty recorded `app/actions/health.blood` |
| `kardio test --json tests/nope_tests.blood` (built binary) | `kardio::test::no_matches` exact message/hint, exit 2 |
| Baseline-gate tests | non-changed green, skipped/passed-short partial, and failing runs leave state bytes unchanged; corrupt state → full run ignoring explicit targets; outside-git run writes nothing |

## Threat Flags

None — no new network endpoints, auth paths, or schema surfaces beyond the plan's threat register (T-01-20..22 mitigations implemented: conjunctive green-only baseline gate with atomic writes, argv-array subprocess calls only, JSON-encoded failure output with no ANSI in `--json`).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Plan 01-07 (fixtures/docs reconciliation) can execute the docs-surfaces list above; the emitted `TestResult` shape is pinned by a strict mirror test until/unless `schemas/test.schema.json` is added.
- `bin/kardio.blood` now dispatches all seven Phase 1 commands; no command stubs remain.
- Known limitation carried forward: `app/jobs/**` edits widen (by decision, see Decisions); a new file in a brand-new directory is fingerprinted thanks to `--untracked-files=all`, but a *deleted* directory's files surface via committed diff / disappeared-dirty paths and widen through the deleted-path rule.

## Self-Check: PASSED

- All 5 created/modified files verified on disk (`src/cli/{testcmd,teststate,testcmd_tests,teststate_tests}.blood`, `bin/kardio.blood`) plus this SUMMARY.md
- Commits `2403417`, `a2901f9`, `581b137` verified ancestors of HEAD; `git rev-list --count 0410cee..HEAD` = 4 at SUMMARY write (includes unrelated concurrent `0c61399`, disclosed above)
- `blood check` ok; plan suites 29/29; full suite 193/193; `blood lint --json` count 0; binary smokes (clean/changed-missing-baseline/changed-mapped/bogus-target/human summary, gitignored state) verified
- Working tree contains only the pre-existing unrelated dirt (`.planning/STATE.md` modified, untracked `.planning/state.json` and `site/`); no `STATE.md`/`ROADMAP.md` changes were made by this plan

---
*Phase: 01-cli-and-agent-contract*
*Completed: 2026-12-26*
