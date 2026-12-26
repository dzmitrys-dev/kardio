---
phase: 01-cli-and-agent-contract
plan: 05
subsystem: cli
tags: [blood, kardio-check, diagnostics, needs-fails-contracts, tls-warnings, mode-checks]

requires:
  - phase: 01-cli-and-agent-contract
    provides: "Plan 01-01 CLI spine (CliError codes incl. CODE_* for check, emit_json, OutputStyle/wrap/render_diff), Plan 01-02 project model/templates/ToolRunner (run_new seeded apps, load_config/find_project_root/resolve_path_from_cwd, ToolScript.Fake), Plan 01-03 declaration parsers and lowering (parse_route/channel/stream/job/model_declarations, lower_models/lower_routes/lower_jobs, gen manifest), Plan 01-04 analysis/map/sync + parse_handler_signature"
provides:
  - "`kardio check [PATH] [--json]` schema-versioned diagnostics over Blood compiler output plus Kardio own checks, sorted by (file, line, column, code), ok iff zero errors, exit 0/1/2 mapping"
  - "needs/fails normalization to `kardio::needs::undeclared` / `kardio::fails::unhandled` with sorted contract diffs, UI-SPEC hints, and apply-verified unified-diff patches (row edit and row insert), including lowered-job declaration remapping"
  - "Lowering refresh of `app/generated/{models,routes,jobs}.blood` under manifest protection (`kardio::generated::user_edited`, never overwrites)"
  - "Route/layout/mode/view/SEO own checks (`kardio::route::*`, `kardio::layout::*`, `kardio::mode::fullstack_artifact`, `kardio::view::missing`, `kardio::seo::*`)"
  - "Production TLS warnings (`kardio::tls::direct_in_prod`, `kardio::tls::nonloopback_bind`) with verified `kardio.toml` patches; dev/test silent"
  - "`render_check_human` reproducing the UI-SPEC success/diagnostic blocks at width 80/32 with TTY-gated ANSI only"
affects: [01-06, check, diagnostics, tls, effects]

actuals:
  tokens: 33833
  tasks: 3
  commits: 3
plan_head_before: e4fc35d6b6109dcff8853ba85235290488f8a055
plan_head_after: 8951228

tech-stack:
  added: []
  patterns: ["generic Blood diagnostics preserved as kardio::blood::error with parsed file/line/column/symbol and no patch; known service_wiring/unhandled_failure normalized to contract diagnostics", "patches computed by in-memory line edits of the signature rows, formatted with pkg/diff and attached only after diff.apply_unified reproduces the edited bytes (T-01-16)", "lowered-job contract diagnostics retargeted to the owning app/jobs declaration so patches never edit app/generated/jobs.blood", "effective profile resolution ([server] overridden by [profiles.<active>]) read from raw kardio.toml via pkg/toml for TLS and capability checks"]

key-files:
  created:
    - src/cli/diagnostics.blood
    - src/cli/checks.blood
    - src/cli/tls.blood
    - src/cli/check_tests.blood
    - src/cli/diagnostics_tests.blood
    - src/cli/tls_tests.blood
    - src/cli/mode_tests.blood
  modified:
    - bin/kardio.blood
    - schemas/check.schema.json

key-decisions:
  - "Compiler `unhandled_failure` error extraction uses the observed wording: the `raises \`<Error>\`` token (bare call shape) with second/first-token fallbacks; the plan's first-token reading holds for the canonical `expr?` shape. Both shapes normalize to the same code/message/hint/contract"
  - "Fails fixtures and the patch contract presuppose canonical `expr?` propagation (seed style): a bare call additionally needs `?` at the call site, which row-only patches do not add — see Known Stubs"
  - "CheckSummary derives Copy (all-u64 fields) to satisfy the 0-finding lint gate, matching the existing GenSummary precedent; JSON shape unchanged"
  - "Mode capability diagnostics are derived from explicitly-enabled keys in raw kardio.toml (capabilities.* / admin.enabled tokens), not from load_config's mode-defaulted flags, so `admin.enabled` stays distinguishable from `capabilities.admin`"
  - "SEO invalid-metadata contracts report the measured character count in `found` (e.g. [\"9\"] expected [\"70-155 characters\"])"
  - "Multiline needs/fails rows (braces spanning lines) omit the patch per the plan's safe-edit fallback; contract/hint still emitted"

patterns-established:
  - "normalize_blood_diagnostic(root, raw) is the single compiler-string entry point: parse_blood_diagnostic -> needs/fails contract mapping (with declaration patch) or generic kardio::blood::error"
  - "make_verified_patch(original, edited, rel) in diagnostics.blood is shared by needs/fails and TLS patch builders; explicit diff.PatchError variant catches (NotAPatch/BadHunk/Mismatch/MultiFile)"
  - "check_root_for(path_arg) resolves PATH against cwd, then find_project_root from the directory (or a file's parent); absent paths fall back to the cwd walk"

requirements-completed: [CLI-06, EFFECT-01, TLS-01, MODE-02]

coverage:
  - id: D1
    description: "kardio check --json end-to-end pipeline (tracer): schema-exact sorted CheckResult, own checks, lowering refresh, PATH resolution, missing-blood env error"
    requirement: "CLI-06"
    verification:
      - kind: unit
        ref: "src/cli/check_tests.blood Task 1 tests (10: strict deny_unknown_fields mirror, clean fullstack/api, relative dir+file PATH, Fake missing-blood/malformed, layout handler-outside/multi-handler, route-outside, duplicate+unknown, user-edited generated)"
        status: pass
      - kind: other
        ref: "built binary: check --json on `kardio new` app -> ok:true summary 14/0/0/8 exit 0; ghost route -> ok:false exit 1; relative file/dir PATH exit 0"
        status: pass
    human_judgment: false
  - id: D2
    description: "needs/fails normalization with sorted contract diffs, apply-verified patches that clear on recheck, job declaration remapping round-trip, UI-SPEC human rendering"
    requirement: "EFFECT-01"
    verification:
      - kind: unit
        ref: "src/cli/diagnostics_tests.blood (9 tests: parser shapes, needs row-edit/insert patches apply exactly, fails insert + undeclared_failure variant, generic preservation, human empty/diagnostic blocks at 80/32 + TTY ANSI)"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood Task 2 tests (5: needs and fails patch-apply-clear round-trips via ToolRunner.Live, generic blood error, job needs and job fails declaration round-trips with manifest refresh and no user_edited)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Production TLS warnings with verified kardio.toml patches (direct + nonloopback, proxy suppression, dev/test silence) and warnings-only ok/exit 0"
    requirement: "TLS-01"
    verification:
      - kind: unit
        ref: "src/cli/tls_tests.blood (6 tests: direct warning copy/contract/patch-apply, both warnings, proxy+nonloopback silent, proxy+loopback clean, dev/test silent, run_check warnings-only ok)"
        status: pass
      - kind: other
        ref: "built binary: prod direct-dev app -> ok:true, 1 warning with patch, exit 0; human block shows hint/contract/patch and Summary line"
        status: pass
    human_judgment: false
  - id: D4
    description: "API-mode fullstack-artifact rejection (files + capability flags + admin.enabled) and fullstack view/SEO scaffold checks"
    requirement: "MODE-02"
    verification:
      - kind: unit
        ref: "src/cli/mode_tests.blood (7 tests: artifact files token set + exact copy/contract, all six capability flags, admin.enabled, fullstack clean, view missing, seo missing metadata, seo invalid lengths)"
        status: pass
    human_judgment: false

duration: 10min
completed: 2026-12-26
status: complete
---

# Phase 1 Plan 05: Check Diagnostics Summary

**`kardio check` end-to-end: schema-versioned sorted diagnostics over Blood compiler output (needs/fails contracts with apply-verified patches and job-declaration remapping), manifest-protected lowering refresh, route/layout/mode/view/SEO own checks, and production TLS warnings — warnings never fail the check, errors always do**

## Performance

- **Duration:** 10 min
- **Started:** 2026-12-26T18:50:58Z
- **Completed:** 2026-12-26T19:00:59Z
- **Tasks:** 3
- **Files modified:** 9 (7 created, 2 modified; SUMMARY.md itself excluded)

## Accomplishments
- `src/cli/diagnostics.blood`: schema structs (`Severity`, `ContractKind`, `Contract`, `Patch`, `Diagnostic`, `CheckSummary`, `CheckResult`, `BloodCheckJson`, `ParsedBloodDiag`), `parse_blood_diagnostic` (check/load headers, `-->` locations with header fallback, symbol extraction), `normalize_blood_diagnostic` (service_wiring → `kardio::needs::undeclared`, unhandled/undeclared_failure → `kardio::fails::unhandled`, everything else → `kardio::blood::error` with no patch), `make_verified_patch`, `run_check` (cwd-relative PATH resolution via `check_root_for`, lowering refresh, compiler run with missing-blood/host-refusal CliErrors, merge+sort, `checked_contracts: 8`, D-13 ok rule), and `render_check_human` (exact UI-SPEC success block with no blank line between headline and body, wrapped diagnostic blocks with hint/contract/patch, TTY-gated ANSI only)
- `src/cli/checks.blood`: `own_checks` — duplicate routes, unknown actions, handler-outside-actions and multi-handler-per-file layout rules, route declarations outside `app/routes.blood`, API-mode fullstack artifacts (view/asset files, `sitemap.xml`/`robots.txt`, explicitly enabled `capabilities.*`/`admin.enabled` keys from raw TOML), and fullstack view/SEO checks (`app/views/index.blood` + `app/assets/kardio.css` presence, `PAGE_TITLE`/`PAGE_DESCRIPTION`/`PAGE_LANG` declarations, 70–155 / ≤59 length rules)
- `src/cli/tls.blood`: `tls_warnings` — effective `[server]`+`[profiles.prod]` resolution from raw `kardio.toml`; prod-only `direct_in_prod` whenever effective `tls != "proxy"` and `nonloopback_bind` only when no proxy is declared and the effective bind host is non-loopback/non-Unix; both warnings carry UI-SPEC copy/contracts and apply-verified TOML patches (`toml.set_string_with`, `set_value` fallback); bracketed-IPv6 and Unix-socket binds parse safely
- Lowering refresh recomputes `app/generated/{models,routes,jobs}.blood` before compiling: writes only when absent or manifest-hash-matching (atomic write + manifest upsert), otherwise emits `kardio::generated::user_edited` and never writes; parse failures become `kardio::parse::invalid_declaration` diagnostics
- Job contract round-trip: diagnostics against `app/generated/jobs.blood` retarget to the owning `app/jobs/<name>.blood` declaration (enclosing lowered fn or symbol), patches edit the declaration with declaration headers, and the next check's refresh clears the diagnostic with no `kardio::generated::user_edited`
- `bin/kardio.blood`: `Command.Check` dispatch (root via `check_root_for`/`find_project_root`, `load_config`, `run_check`); `--json` emits the CheckResult, human mode renders via `render_check_human`; exit 0 when ok (warnings only), 1 on errors, envelope exit 2 for missing blood
- Repo gates green: `blood check` ok, `blood test` 164 passed / 0 failed, `blood lint --json` count 0

## Task Commits

Each task was committed atomically:

1. **Task 1: `kardio check --json` end-to-end pipeline, schema result, own checks, and lowering refresh (tracer)** - `23bfd9a` (feat)
2. **Task 2: `needs`/`fails` normalization, contract diffs, applyable patches, and human diagnostic rendering** - `794b8aa` (feat)
3. **Task 3: Production TLS warnings with patches, fullstack view/metadata checks, and exit-code integration** - `8951228` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md only; STATE/ROADMAP owned by the orchestrator per dispatch constraints).

## Files Created/Modified
- `src/cli/diagnostics.blood` - schema structs, diagnostic parser/normalizer, verified patch builder, lowering refresh, `run_check`, `normalize_blood_diagnostic`, `render_check_human`, `check_root_for`
- `src/cli/checks.blood` - `own_checks`: route duplicate/unknown, layout conventions, API-mode artifacts, fullstack view/SEO checks
- `src/cli/tls.blood` - `tls_warnings`: effective profile/bind/TLS resolution and warning patches
- `bin/kardio.blood` - `run_check_command` dispatch replacing the 01-01 check stub
- `src/cli/check_tests.blood` - 17 tests (strict schema mirror, clean apps, PATH resolution, Fake env/internal errors, layout/route rules, user-edited generated, needs/fails/job round-trips, generic preservation, mixed-source ordering, warnings-only human summary)
- `src/cli/diagnostics_tests.blood` - 9 tests (parser shapes, needs/fails normalization + patch apply, generic mapping, human renderer at 80/32 + ANSI rules)
- `src/cli/tls_tests.blood` - 6 tests (direct/nonloopback warnings, patches, proxy suppression, dev/test silence, run_check ok)
- `src/cli/mode_tests.blood` - 7 tests (artifact files/flags/admin.enabled, fullstack clean, view missing, SEO missing/invalid metadata)
- `schemas/check.schema.json` - bundled pre-existing `contract.kind` enum hunk (see disclosure below)

### Bundled pre-existing schema hunk (disclosure)

`schemas/check.schema.json` was dirty before this plan with a single phase-aligned hunk extending `contract.kind` enum with `mode|view|seo|hub`. This plan emits `mode`/`view`/`seo` contract kinds that the committed schema (`additionalProperties: false`, six-kind enum) rejects, so per dispatch constraints the file was committed bundled with Task 3 (`8951228`) and the hunk is disclosed here. No other pre-existing dirty files were staged or touched.

## Decisions Made
- Fails error extraction follows the observed compiler wording (`raises \`<Error>\``) with token fallbacks; integration fixtures use canonical `expr?` propagation, for which the row patch alone clears the diagnostic (verified against the 0.0.23 binary in probes).
- `normalize_blood_diagnostic` is public so the diagnostics test suite exercises the exact production mapping (same-package `priv` helpers are file-scoped).
- Contract wrap in the human renderer uses first-indent 13 (`"    contract: "`) so narrow-width lines respect the layout width; the Summary line itself is emitted in full by the shared `summary_line` helper.
- `check_root_for` is shared by `bin` dispatch and `run_check` so bin loads config for the same root `run_check` re-derives from the PATH argument.
- Docs surfaces (`docs/`, `README.md`, `templates/SKILLS.md`): no changes made in this plan. The dispatch constraints forbid staging/modifying the pre-existing dirty docs tree, and `docs/CLI.md` already carries the check contract text; the only contract file this plan required (`schemas/check.schema.json`) is committed bundled above. Flagged here per the AGENTS.md docs-in-step rule rather than silently skipped.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `-->` location parsing kept a leading space in the file path**
- **Found during:** Task 2 (first diagnostics/check test run)
- **Issue:** `trimmed[3..]` after `-->` starts with a space, so diagnostic `file` values were `" app/actions/extra.blood"` and declaration reads/patches silently missed their files
- **Fix:** Trim the location text before `dg_parse_location`
- **Files modified:** `src/cli/diagnostics.blood`
- **Verification:** diagnostics + check suites pass (24/24 at Task 2)
- **Committed in:** `794b8aa`

**2. [Rule 1 - Bug] Fails error token extraction matched the plan's assumed shape, not the observed compiler shape**
- **Found during:** Task 2 (probes against the 0.0.23 binary before writing fixtures)
- **Issue:** For bare calls the compiler emits `` `<call>` raises `<Error>`, which is not handled here `` — the first backticked token is the callee, not the error; a first-token extraction ("off by one" backtick search included) produced garbage contracts/hints
- **Fix:** Extract the token after `raises` (searching from the `raises` keyword so the opening backtick is the opener), falling back to second/first tokens; integration fixtures use canonical `expr?` propagation whose message names the error first, so row patches clear diagnostics end-to-end
- **Files modified:** `src/cli/diagnostics.blood`, `src/cli/check_tests.blood`, `src/cli/diagnostics_tests.blood`
- **Verification:** needs/fails/job round-trip tests apply patches with `diff.apply_unified` and re-check clean; synthetic raises-shape normalization test passes
- **Committed in:** `794b8aa`

**3. [Rule 1 - Test expectation] Corrected wrap expectations to the greedy wrapper output**
- **Found during:** Task 2 (human renderer tests at width 80/32)
- **Issue:** Expected contract/hint breaks assumed UI-SPEC example placement; the shared greedy `wrap_words` breaks later (`missing` stays on line 1 at width 80; `the` wraps at width 32)
- **Fix:** Assertions only; renderer matches the shared wrapping helpers used by all commands
- **Files modified:** `src/cli/diagnostics_tests.blood`
- **Verification:** renderer tests pass at both widths with no truncation
- **Committed in:** `794b8aa`

**4. [Rule 1 - Lint] Removed ~150 needless clones and fixed silent catches in the new files**
- **Found during:** Tasks 1–3 (lint gates: 91 + 104 + 37 findings initially)
- **Issue:** Defensive `.clone()` calls on borrow parameters/literals, plus catch-all `_` arms in patch-apply helpers (`silent_catch`)
- **Fix:** Span-driven removal of exactly the lint-flagged clone spans (recompile-verified after each pass), explicit `diff.PatchError` variant catches (`NotAPatch`/`BadHunk`/`Mismatch`/`MultiFile`), `Copy` derives on all-u64 summary structs (`CheckSummary`, test mirror)
- **Files modified:** `src/cli/diagnostics.blood`, `src/cli/checks.blood`, `src/cli/tls.blood`, `src/cli/check_tests.blood`, `src/cli/diagnostics_tests.blood`, `src/cli/tls_tests.blood`, `src/cli/mode_tests.blood`, `bin/kardio.blood`
- **Verification:** `blood check` ok and `blood lint --json` count 0 after each pass; suites green
- **Committed in:** `23bfd9a`, `794b8aa`, `8951228`

---

**Total deviations:** 4 auto-fixed (4 Rule 1)
**Impact on plan:** No scope change. Fixes were required by observed compiler wording, a location-parsing bug, correct wrap expectations, and the 0-finding lint gate; the bundled `check.schema.json` hunk is disclosed above per dispatch constraints. Docs surfaces were intentionally untouched per dispatch constraints (see Decisions).

## Known Stubs

| Stub | File | Line | Description |
|------|------|------|-------------|
| Remaining command dispatch | `bin/kardio.blood` | 340 | `check` is fully wired; `test` still emits the intentional 01-01 `kardio::internal::error` stub until Plan 01-06 replaces it |
| Bare-call fails patch | `src/cli/diagnostics.blood` (`dg_edit_row` callers) | — | For a bare failing call (`expr` without `?`), the patch adds the `fails` row (correct contract/hint) but Blood also requires `?` at the call site, so the diagnostic reappears on recheck and the second patch is omitted as a no-op; canonical `expr?` call sites (seed style) clear fully. Plan 01-06/test-phase work may revisit call-site edits |
| Multiline needs/fails rows | `src/cli/diagnostics.blood` (`dg_edit_row`) | — | Rows whose braces span multiple lines omit the patch (contract/hint still emitted), per the plan's safe-edit fallback |

## Issues Encountered
- Live `blood check --json` diagnostics are rendered multi-line strings (verified shapes for `service_wiring`, both `unhandled_failure` wordings, refusal exit 2, and the `-->` location lines); the raises-shape wording differs from the plan's first-token assumption (see Deviations).
- `toml.set_string_with` edits in place and creates missing keys under existing sections (verified by probe), so prod patches work even when `[profiles.prod]` omits a key.
- Pre-existing dirty files (docs/, README.md, ROADMAP.md, .planning/PROJECT.md, .planning/REQUIREMENTS.md, .planning/STATE.md, AGENTS.md, CONTRIBUTING.md, untracked state.json/reports/research_notes) were left untouched per dispatch constraints; only this plan's files were staged, explicitly per path. The cross-phase WINDOWS.md ledger does not exist and `gsd_run` is unavailable in this environment, so no ledger append was made (best-effort per executor rules).
- AGENTS.md gained a docs-in-step section mid-execution; doc surfaces were not modified per the stricter dispatch constraints and are disclosed under Decisions.

## Verification

| Check | Result |
|-------|--------|
| `blood test --json src/cli/diagnostics_tests.blood src/cli/check_tests.blood` | ok, 24 passed / 0 failed (Task 2 gate) |
| `blood test --json src/cli/tls_tests.blood src/cli/check_tests.blood src/cli/mode_tests.blood` | ok, 30 passed / 0 failed (Task 3 gate) |
| `blood test --json` (all four plan suites) | ok, 39 passed / 0 failed |
| `blood check && blood lint --json` | ok, lint `"count":0` |
| `blood test` (full suite) | ok, 164 passed / 0 failed |
| `kardio check --json` (built binary, generated app) | clean exit 0 `ok:true` 14/0/0/8; ghost route exit 1 `ok:false`; prod direct-dev exit 0 with 1 warning + patch; human block exact copy/contract/patch/Summary; relative PATH (dir and file) resolves |
| Patch apply round-trips (tests) | needs/fails/job patches applied with `diff.apply_unified` clear diagnostics on recheck; TLS patches yield `tls = "proxy"` / loopback bind |

## Threat Flags

None — no new network endpoints, auth paths, or schema surfaces beyond the plan's threat register (T-01-16..19 mitigations implemented: verified patches, prod-only TLS resolution, ANSI only from fixed SGR set, manifest-gated atomic lowering writes).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Plan 01-06 (`test`) faces one remaining bin stub (`test` command); `check` is fully dispatched with schema-valid JSON, human rendering, and exit mapping reusable by test failure mapping patterns.
- The bundled `schemas/check.schema.json` kind enum now covers mode/view/seo/hub contracts emitted by this plan.
- Known limitation carried forward: bare-call `fails` diagnostics get a correct row patch but also need `?` at the call site to clear (see Known Stubs).

## Self-Check: PASSED

- All 9 created/modified files verified on disk (`src/cli/{diagnostics,checks,tls,diagnostics_tests,check_tests,tls_tests,mode_tests}.blood`, `bin/kardio.blood`, `schemas/check.schema.json`) plus this SUMMARY.md
- Commits `23bfd9a`, `794b8aa`, `8951228` verified ancestors of HEAD; `git rev-list --count e4fc35d..HEAD` = 3 (measured from the persisted plan ledger)
- `blood check` ok; plan suites 39/39; full suite 164/164; `blood lint --json` count 0; binary smokes (clean/warning/error exits, PATH resolution, human block with TLS patch) verified
- Working tree contains only the pre-existing unrelated dirty files listed by the orchestrator; no `STATE.md`/`ROADMAP.md` changes were made by this plan

---
*Phase: 01-cli-and-agent-contract*
*Completed: 2026-12-26*
