---
phase: 01-cli-and-agent-contract
verified: 2026-12-26T19:16:58Z
status: passed
score: 6/6 must-haves verified
covered_files: [".planning/phases/01-cli-and-agent-contract/01-01-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-01-SUMMARY.md", ".planning/phases/01-cli-and-agent-contract/01-02-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-02-SUMMARY.md", ".planning/phases/01-cli-and-agent-contract/01-03-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-03-SUMMARY.md", ".planning/phases/01-cli-and-agent-contract/01-04-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-04-SUMMARY.md", ".planning/phases/01-cli-and-agent-contract/01-05-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-05-SUMMARY.md", ".planning/phases/01-cli-and-agent-contract/01-06-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-06-SUMMARY.md", ".planning/phases/01-cli-and-agent-contract/01-07-PLAN.md", ".planning/phases/01-cli-and-agent-contract/01-07-SUMMARY.md", "bin/kardio.blood", "blood-lint.json", "docs/CLI.md", "docs/IMPLEMENTATION-NOTES.md", "package.blood", "schemas/check.schema.json", "schemas/gen.schema.json", "schemas/map.schema.json", "src/cli/analysis.blood", "src/cli/args.blood", "src/cli/checks.blood", "src/cli/codegen.blood", "src/cli/diagnostics.blood", "src/cli/errors.blood", "src/cli/gen.blood", "src/cli/lower.blood", "src/cli/manifest.blood", "src/cli/map.blood", "src/cli/output.blood", "src/cli/parse.blood", "src/cli/project.blood", "src/cli/sync.blood", "src/cli/templates.blood", "src/cli/testcmd.blood", "src/cli/teststate.blood", "src/cli/tls.blood", "src/cli/tools.blood", "templates/SKILLS.md", "templates/kardio.toml", "tests/fixtures/verify_app/kardio.toml", "tests/fixtures/verify_app/package.blood", "tests/fixtures/verify_app/package.lock", "tests/fixtures/verify_app/tests/property_tests.blood"]
covered_digest: "v4:sha256:c39c0ad645d7f7ae89e5e5d1f5bf939aa4ae53ea6ba02af574071d5142e6982d"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 1: CLI and Agent Contract Verification Report

**Phase Goal:** A developer or coding agent can scaffold fullstack-default or API-mode Kardio apps, check, generate, introspect, sync, and selectively test them through a stable, machine-readable `kardio` CLI over the Blood compiler.
**Verified:** 2026-12-26T19:16:58Z
**Status:** passed
**Re-verification:** No — initial verification (no prior VERIFICATION.md existed)

Independent goal-backward verification. SUMMARY.md claims were treated as hypotheses and
re-proven against the codebase and a freshly built binary
(`blood build --release -o /tmp/opencode/verify01/kardio`, exit 0). All smokes ran in
`/tmp/opencode/verify01/`; no source files were modified.

## Verdict per Success Criterion (ROADMAP.md Phase 1)

| # | Success criterion (short) | Verdict | Evidence (binary-level) |
|---|---------------------------|---------|--------------------------|
| 1 | `new --dry-run --json` previews all files+diffs without writing; real `new` defaults fullstack, `mode="fullstack"`, views/assets, generated app passes blood check/test/lint | **PASSED** | Dry-run: exit 0, 17 files, every file has unified diff, target dir NOT created, no ANSI in stdout. Real: `kardio.toml` has `mode = "fullstack"`, `app/views/index.blood` + `app/actions/index.blood` + `app/assets/kardio.css` present; `blood check` ok, `blood test` picked=2 passed=2, `blood lint` 0 findings. |
| 2 | api dry-run JSON-only (no views/assets/SEO); `map`/`routes` report mode; `check` rejects fullstack artifacts in api app | **PASSED** | Dry-run: 14 files, no `app/views/`, `app/assets/`, `GET /`, sitemap/robots. Real api `kardio.toml`: capabilities `views/assets/seo/forms/sessions/admin = false`, `[admin] enabled = false`. `map --json` → `app.mode="api"`; `routes --json` → `app.mode="api"`, routes carry `"mode":"api"`. Adding `app/views/bogus.blood` → `check --json` exit 1, `kardio::mode::fullstack_artifact` with contract diff. `--db postgres` dry-run renders `driver="postgres"`, `url="postgres://localhost:5432/pgapp"`. |
| 3 | `check --json` schema-versioned diagnostics: undeclared needs / unhandled fails → stable code, contract diff, hint, applyable patch, exit 1; prod direct-TLS → warning with patch hint | **PASSED** (canonical shapes; see caveats) | Needs: `kardio::needs::undeclared` exit 1, contract `missing=[std.sys.Clock]`, hint `Add std.sys.Clock to the needs row.`, patch applied with external `patch -p1` → recheck exit 0 `diagnostics:[]`. Fails (canonical `boom()?`): `kardio::fails::unhandled`, patch applied → recheck exit 0. TLS prod `direct-dev`: warning `kardio::tls::direct_in_prod` exit 0 (warnings-only `ok:true`), patch to `proxy`; plaintext non-loopback prod: both TLS warnings with patches. Human clean output exact: `No diagnostics` / 4-space body / blank / `Summary: 12 files, 0 errors, 0 warnings, 8 contracts checked`. |
| 4 | `gen resource Invoice --fields … --dry-run --json` writes nothing, returns files/diffs/create-update-skip/next commands; real run atomic, refuses user-edited without `--force`; fullstack scaffolds view+metadata, api JSON-only | **PASSED** | Dry-run exit 0, 10 files (create/update actions), `app/views/invoice.blood` NOT created; gen schema-valid (below). Real run creates model/view/migration `0002_create_invoices.sql`/tests, `blood check`+`blood test` pass after. Hand-editing the generated view → re-gen exit 1 `kardio::gen::user_edited`; `--force` exit 0 (9 skip/1 update). Api dry-run: same resource, zero view/asset/SEO files. Other kinds (action/model/job/channel) dry-runs also smoke-passed. |
| 5 | `map --json`, `routes --json`, `sync --check` expose accurate data; `sync --check` exits 1 when SKILLS.md would change | **PASSED** | Fullstack `map`: `mode=fullstack`, 2 routes (GET / → index, GET /health → health), Health model → `health_reports`, migration `0001_init`, graph nodes/edges; api `map`: 1 route. `routes --json` lists method/path/handler/input/output/needs/fails/middleware/mode. After `sync`, tampering a GENERATED block → `sync --check --json` exit 1 `SKILLS.md is out of date` + hint, nothing written; `sync` fixes (exit 0); re-check exit 0 `updated:false`. (Fresh `new` apps are sync-dirty until first `sync` — see Warnings.) |
| 6 | `test --changed --json` runs only affected tests + `pkg/verify` invariants, shrunk counterexamples with replay tokens; generated tests run via deterministic in-memory prelude, no Docker/ports/network | **PASSED** | Committed generated app (3 tests): 1st `--changed` full run writes `.kardio/test-state.json` (green_commit 40-hex, fingerprint 64-hex); 2nd (zero change) `selected:0` exit 0; editing `tests/extra_tests.blood` → `selected:1`; editing `app/actions/health.blood` → conservative module-level selection (selected 3 — see Warnings). `kardio test --json` in `tests/fixtures/verify_app` → `ok:true, selected:1, passed:1`. Seeded-tape failure → exit 1, failure `{test, file:"tests/tape_tests.blood", line:3, message:"assertion_failed: 35 >= 10", minimized/replay:"bt1_…"}`. Zero-match target → exit 2 `kardio::test::no_matches` envelope. Prelude: `TestEnv = { std.sys.Clock.Fixed, std.sys.MemFs }`, smoke tests pass offline. |

**Score:** 6/6 roadmap success criteria verified (0 present-behavior-unverified).

Cross-cutting contract checks: unknown command `--json` → single envelope
`kardio::usage::unknown_command` exit 2, human mode same on stderr exit 2; invalid
`--mode` → `kardio::usage::invalid_value` exit 2; non-empty `new` target →
`kardio::new::target_not_empty` exit 2; clean `--json` objects/exit 0 vs findings
exit 1 all observed directly. Exit 3 (internal) is unit-proven (`exit_code` mapping +
malformed-blood-output → `kardio::internal::error` tests), not binary-triggerable
without fault injection.

## Disclosed Caveats — Assessment

| Caveat | Reproduced? | Violates a Phase 1 SC as written? |
|--------|-------------|-----------------------------------|
| Bare-call fails patch needs call-site `?` | Yes. Bare `boom()` (no `?`): correct code/contract/hint, patch applies cleanly via `patch -p1`, but recheck still exit 1 (row now present; `?` still required by Blood). Canonical `boom()?` patch clears fully (verified). | **No.** SC3 requires an applyable patch for the canonical propagation style; D-12 qualifies patch as "where applicable", and the canonical seed/template style is `expr?`. The patch is applyable (it applies); it is incomplete only for the non-canonical bare shape. Recorded as a WARNING (misleading hint on second diagnostic), not a blocker. |
| Multiline needs/fails rows omit patch | Yes. Blood accepts multiline rows; `kardio check` on a multiline `fails {…}` row + unhandled error → correct `kardio::fails::unhandled`/contract/hint, exit 1, **no `patch` field** (`dg_edit_row` returns None by design). Template/generator output is always single-line rows. | **No.** Plan 01-05 explicitly specifies the safe-edit fallback ("keep code/contract/hint and omit patch" when no safe edit exists); D-12's "where applicable" covers it. Diagnostic correctness (the SC's core) holds; only the optional patch is omitted for a non-canonical layout. WARNING. |
| Migration `applied` always false until Phase 2/3 | Yes (`src/cli/map.blood:229`; every `map` smoke shows `"applied":false`). | **No.** SC5 requires accurate project data; no DB runtime exists in Phase 1, nothing has been applied, and the schema requires the boolean. Applied/pending reporting is Phase 3 MIG-01 territory, tracked in ROADMAP. |
| Derive-vs-codegen for `kardio.Table` open (SPEC §9) | Generated declarations use `@derive(std.Json, kardio.Table(name:…))` as *unloaded* declarations lowered to plain Blood in `app/generated/`; generated apps pass `blood check/test/lint`. `src/` itself contains no compiled `@derive(kardio.Table)` (only template strings for generated apps). | **No.** No Phase 1 SC requires resolving the decision; GEN-01/Phase 3 owns it ("awaits a derive-versus-codegen decision before Phase 3"). Gen/check/map all function under the lowering design. |

## Requirements Coverage

| Requirement | Status | Evidence |
|-------------|--------|----------|
| CLI-01 (--json single object, no ANSI/banner, deterministic order) | SATISFIED | Every command smokes: one JSON object, no `\x1b` in stdout (non-TTY), files sorted by path, diagnostics sorted (unit + mixed-diagnostic tests). |
| CLI-02 (exit 0/1/2/3, error envelope) | SATISFIED | Exit 0 clean, 1 findings/user-edited/sync-drift, 2 usage/config/non-empty/zero-match — all binary-observed; exit 3 unit-proven. |
| CLI-03 (`new` layout/modes/dry-run/refusal) | SATISFIED | SC1/SC2 smokes; dry-run gen-schema-valid; non-empty refusal exit 2. |
| CLI-04 (`sync` GENERATED blocks, `--check` exit 1) | SATISFIED | SC5 smokes; missing-file creation + byte preservation unit-tested (sync_tests). Note fresh-app drift warning below. |
| CLI-05 (`gen` kinds, dry-run, atomic, user-edited refusal) | SATISFIED | SC4 smokes for all five kinds; refusal exit 1 + `--force` recovery binary-verified. |
| CLI-06 (`check` diagnostics/contracts/patches) | SATISFIED (Phase-1 scope) | SC3 smokes. SQL/schema-vs-migrations and full model analysis are explicitly deferred by decision D-11 to Phases 2–3 (documented in `docs/IMPLEMENTATION-NOTES.md` scope boundary); not required by any Phase 1 SC. |
| CLI-07 (`map --json` schema + graph) | SATISFIED | `jsonschema` validation against `schemas/map.schema.json`: PASS. |
| CLI-08 (`routes --json`) | SATISFIED | SC2/SC5 smokes; channel entries smoke-verified via gen channel lowering. |
| CLI-09 (`test --changed`, verify specs, replay, exit 2 zero-match) | SATISFIED | SC6 smokes (baseline write, zero-change 0, test-file selection 1, verify fixture, seeded-tape replay). |
| MODE-01 (default fullstack, persists mode, generated apps pass blood trio) | SATISFIED | SC1: both modes pass `blood check/test/lint` (smoked directly). |
| MODE-02 (api omits fullstack capabilities; check rejects artifacts) | SATISFIED | Api capabilities `views/assets/seo/forms/sessions/admin=false`; `kardio::mode::fullstack_artifact` binary-verified. |
| MODE-03 (gen/sync/map/routes reflect mode) | SATISFIED | Api gen resource JSON-only; map/routes report `api`; sync routes block starts `Mode: api` (unit + smoke). |
| EFFECT-01 (needs/fails declarations enforced, patch hints) | SATISFIED (handlers/jobs; models per D-11) | SC3 smokes for handlers and (unit) jobs; no ambient state anywhere in `src/cli` design. |
| TLS-01 (prod direct-TLS/non-loopback warnings, `direct-dev` local-only) | SATISFIED | Both warnings binary-verified with patches; dev profile silent (clean smokes). |
| TEST-01 (deterministic prelude + smoke, no Docker/ports/network) | SATISFIED (D-05 reading) | Generated prelude is stdlib-only `{Clock.Fixed, MemFs}` + smoke pass offline. Literal `kardio.Db.Memory/Queue.Inline/Hub.Memory` names are deferred by approved decision D-05 until generated apps gain the kardio dependency (Phase 2+); prelude comment states this. SC6's wording ("deterministic in-memory prelude") is met. |

No orphaned Phase 1 requirements: REQUIREMENTS.md traceability maps exactly
CLI-01..09, MODE-01..03, EFFECT-01, TLS-01, TEST-01 to Phase 1, and every plan's
`requirements:` frontmatter claims only IDs from that set (verified across all 7 plans).

## Schema Conformance (spot-checks, python `jsonschema` 4.19.2)

- `kardio new --dry-run --json` vs `schemas/gen.schema.json`: **PASS**
- `kardio check --json` (clean + needs-diagnostic) vs `schemas/check.schema.json`: **PASS**
- `kardio map --json` vs `schemas/map.schema.json`: **PASS**
- `schemas/*.json` unchanged by 01-07 docs commits (last schema commit is 01-05) — verified via git history.

## Repo Gates (re-run independently)

- `blood check` → `ok: check` (exit 0)
- `blood test` → `picked=193 executed=136 passed=193 failed=0 skipped=0 refused=0 cached=57` (exit 0) — matches the expected 193
- `blood lint` → `ok: 0 lint findings` (exit 0)
- `blood build --release -o /tmp/opencode/verify01/kardio` → built (2.5M)

## Decision Coverage

`check.decision-coverage-verify` → 19/19 CONTEXT.md decisions (D-01..D-19) honored, 0 not honored (non-blocking gate; recorded per protocol).

## Anti-Patterns & Test Quality

- No `TBD|FIXME|XXX` in `src/cli/` or `bin/`; the only "placeholder" hits are the intentional `app/jobs/placeholder.blood` seed file (plan-specified).
- No disabled/skipped tests linked to requirements (grep hits are `skipped` count assertions).
- Tests assert values/behavior (patch apply+recheck round-trips, exact codes/hints/contracts, argv recording via Fake ToolRunner), not mere existence; no circular expected-value generation found.

## Warnings (non-blocking, do not affect verdict)

1. **Fresh-app sync drift:** a just-`new`ed app's `SKILLS.md` GENERATED blocks contain `(updated by kardio sync)` placeholders, so `sync --check` exits 1 until the first `kardio sync`. SC5/CLI-04 as written are satisfied (exit 1 whenever the file would change; clean after sync), and Plan 01-04's own acceptance recorded this flow — but a scaffold that is immediately out-of-sync is a papercut worth a follow-up (render blocks during `new`, or have `new` run sync internally).
2. **`--changed` source-edit selection is module-conservative:** editing `app/actions/health.blood` in a generated app selected all 3 tests (the shared `app.tests` module graph edge), not only the 2 smoke tests. Selection never under-selects (test-file edits select exactly 1; zero-change selects 0; baseline gates are green-only), which matches D-17's conservative-widening design, but "only affected" is module-granular for source edits in generated apps. Unit fixtures (per-file namespaces) select precisely.
3. **Bare-call recheck loop:** after applying the bare-call row patch, the recheck diagnostic repeats the same hint ("Add … to the fails row") although the row now exists (found==missing). Code/contract/hint for the first diagnostic are correct; the second-pass hint is misleading. See caveats table.
4. **Uncommitted fresh apps:** `--changed` runs full and writes no baseline until the first commit establishes a resolvable green commit (documented D-19 fallback; verified: baseline written after committing).

## Behavioral Spot-Checks

All executed against the freshly built binary in disposable tmp apps: new dry-run/real
(both modes, postgres), check needs/fails patch apply+recheck, TLS warnings, gen
resource dry/real/refusal/force + all gen kinds dry-run, map/routes (both modes),
sync drift→fix→clean, test --changed (commit/change matrix), verify fixture,
seeded-tape replay, zero-match exit 2, error envelopes/exit codes, nested-git
no-init. Full logs: `/tmp/opencode/verify01/smoke*.log` (verifier workspace).

## Probe Execution

No `scripts/*/tests/probe-*.sh` probes exist in this repo and no plan declares one; the
built-binary smokes above serve as the executable probes and all passed.

## Human Verification Required

None. Every success criterion was verified programmatically (binary smokes + schema
validation + the repo's 193 tests, which pin human-rendering layout at fixed widths).
No visual/UAT-only behavior is asserted by the roadmap criteria.

---

_Verified: 2026-12-26T19:16:58Z_
_Verifier: the agent (gsd-verifier)_
