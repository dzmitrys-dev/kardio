---
phase: 02-http-routing-and-channels
plan: 04
subsystem: cli
tags: [dx-01, arrow-routes, generators, templates, channel-module, recordings, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 03
    provides: "DX-01 arrow parser/analysis/lowering, handler-sourced contracts and legacy-signature diagnostics"
provides:
  - "Arrow-only ROUTES_BLOOD/ROUTES_BLOOD_API and lower_routes-aligned GENERATED_ROUTES/GENERATED_ROUTES_API templates"
  - "gen resource arrow markers with id-carrying handler; gen channel app/channels module and arrow marker; gen action signature-once output"
  - "Refreshed site gen recording and legacy-free demo/recorded outputs verified by record:check"
  - "Regression coverage for no second signature, generated own_checks pass and legacy patch migration"
affects: [02-05, 02-15, 02-20, site]

actuals:
  tokens: 10279
  tasks: 3
  commits: 3
  plan_head_before: dff162e796b0ea5dd4a7482882d2074ff60128fa
  plan_head_after: 6b0314dfe9cab8b9f37fd40207923d470df95cf7

tech-stack:
  added: []
  patterns:
    - "Route templates and generated route tables contain only arrow entries; handler/channel modules own signatures once"
    - "Generated channel modules declare State, ClientEvent/ServerEvent and lifecycle connect/handle_event/disconnect with explicit needs/fails (local ChannelOutcome-compatible shape until Plan 02-15)"
    - "Recorded site outputs refreshed through npm --prefix site run record from the repo-root ./kardio-bin"

key-files:
  created: []
  modified:
    - src/cli/templates.blood
    - src/cli/gen.blood
    - src/cli/gen_tests.blood
    - src/cli/templates_tests.blood
    - src/cli/new_tests.blood
    - src/cli/map_tests.blood
    - src/cli/check_tests.blood
    - site/src/recorded/gen.json

key-decisions:
  - "GENERATED_ROUTES/GENERATED_ROUTES_API mirror lower_routes exactly (GeneratedRoute middleware+GeneratedLimits, route_table()) so fresh apps are check-clean without a refresh write"
  - "gen resource emits arrow markers get \"/<table>/:id\" => get_<snake> and post \"/<table>\" => create_<snake>, and generates get_<snake>(id: u64) assigning the path id into the model literal"
  - "gen channel writes app/channels/<snake>.blood with State, ClientEvent/ServerEvent enums, local ChannelOutcome-compatible types and connect/handle_event/disconnect needs/fails lifecycle; route marker is channel \"/<snake>\" => <snake> (Plan 02-15 wires kardio.ChannelOutcome and the companion verify spec)"
  - "site demo arrow routes, get_order(id), order_tests and routes/map/contract recordings were already current via concurrent commit 44e9ee1; this plan refreshed gen.json and verified record:check"
  - "templates/SKILLS.md intentionally unchanged (DOCS-01 owns wording); template drift assertion remains green"

patterns-established:
  - "Arrow-only route tables enforced by tests over templates, generated apps, fixtures and recorded outputs, with handler signatures asserted once"
  - "Generator outputs verified end-to-end through kardio check/own_checks and legacy patch apply/recheck"

requirements-completed: [DX-01, HTTP-02, HTTP-03]

coverage:
  - id: D1
    description: "Arrow-only route templates (fullstack/API) with handler-owned single signatures and lower_routes-aligned generated route tables"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/templates_tests.blood#route templates are arrow-only with handler-owned signatures"
        status: pass
      - kind: unit
        ref: "src/cli/new_tests.blood#scaffolded route tables are arrow-only with handler-owned signatures"
        status: pass
      - kind: other
        ref: "blood test --json src/cli/gen_tests.blood src/cli/templates_tests.blood src/cli/new_tests.blood -> picked 51 passed 51 failed 0"
        status: pass
    human_judgment: false
  - id: D2
    description: "gen action/resource/channel emit arrow-only route markers, single handler signatures and app/channels channel modules"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen channel scaffolds module route marker and lowered routes"
        status: pass
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen resource fullstack scaffolds everything and passes blood check and test"
        status: pass
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen action dry-run and real run scaffold a compiling handler"
        status: pass
      - kind: other
        ref: "blood test --json src/cli/gen_tests.blood src/cli/templates_tests.blood src/cli/new_tests.blood src/cli/mode_tests.blood src/cli/routes_tests.blood src/cli/check_tests.blood -> picked 94 passed 94 failed 0"
        status: pass
    human_judgment: false
  - id: D3
    description: "Fixtures, demo shop routes and recorded site outputs use arrow syntax with refreshed gen recording and record:check green"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/templates_tests.blood#demo routes and recorded site outputs contain no legacy route signatures"
        status: pass
      - kind: other
        ref: "blood test --json src/cli/mode_tests.blood src/cli/sync_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood -> picked 38 passed 38 failed 0"
        status: pass
      - kind: integration
        ref: "KARDIO_BIN=$PWD/kardio-bin npm --prefix site run record:check -> exit 0"
        status: pass
    human_judgment: false
  - id: D4
    description: "Generated project passes own_checks and legacy declarations yield a working verified migration patch"
    requirement: "HTTP-02"
    verification:
      - kind: unit
        ref: "src/cli/check_tests.blood#generated project passes own checks and legacy route patch migrates cleanly"
        status: pass
      - kind: other
        ref: "blood check && blood test && blood lint --json -> 242 passed, 0 failed, lint count 0"
        status: pass
    human_judgment: false
  - id: D5
    description: "Full repository check/test/lint acceptance gate green on Blood 0.0.24 with no legacy route output in generators/demo/recordings"
    requirement: "HTTP-03"
    verification:
      - kind: other
        ref: "blood check -> ok: check; blood test -> 242 passed, 0 failed, 0 refused; blood lint --json -> count 0"
        status: pass
      - kind: other
        ref: "src/cli/templates_tests.blood#demo routes and recorded site outputs contain no legacy route signatures"
        status: pass
    human_judgment: false

duration: 4min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 04: DX-01 Generators, Templates, and Recorded Demo Summary

**Arrow-only route templates and generators with app/channels channel modules, handler-owned signatures, refreshed site gen recording, and regression tests proving no second signature**

## Performance

- **Duration:** 4 min
- **Started:** 2026-12-27T06:36:43Z
- **Completed:** 2026-12-27T06:41:39Z
- **Tasks:** 3
- **Files modified:** 8 (across this plan's task commits)

## Accomplishments

- `src/cli/templates.blood` keeps arrow-only `ROUTES_BLOOD`/`ROUTES_BLOOD_API` entries with `HEALTH_ACTION`/`INDEX_ACTION` as the single signature sources, updates the unloaded-route comments to DX-01, and aligns `GENERATED_ROUTES`/`GENERATED_ROUTES_API` byte-for-byte with `lower_routes` output (`GeneratedLimits`, `route_table()`).
- `src/cli/gen.blood` `gen resource` writes only `get "/<table>/:id" => get_<snake>` and `post "/<table>" => create_<snake>` markers while generating `get_<snake>(id: u64)` / `create_<snake>(body)` handlers and tests that call `get_<snake>(0)`; `gen channel` writes `channel "/<snake>" => <snake>` and an `app/channels/<snake>.blood` module (`namespace app.channels.<snake>`, `State`, `ClientEvent`/`ServerEvent` `@derive(std.Json)`, lifecycle `connect`/`handle_event`/`disconnect` with `needs`/`fails` and local `ChannelOutcome`-compatible types), never an `app/actions/` placeholder or signature in routes; marker preservation, manifest tracking, atomic writes and `--force` protection are unchanged.
- `gen_tests`/`templates_tests`/`new_tests` now assert arrow-only route tables, handler signatures once, template content and drift; `check_tests` adds an end-to-end generated-project test proving `own_checks` passes with no legacy diagnostic and that injecting a legacy declaration produces the error plus a patch that applies and rechecks clean.
- `site/src/recorded/gen.json` was regenerated through `npm --prefix site run record` using the repo-root `./kardio-bin`, reflecting arrow resource markers and `get_<name>(id)`; all declared recordings pass `record:check` and no recorded output contains legacy route attributes.
- The last legacy-shaped malformed map fixture now uses malformed arrow syntax instead of writing a `fn` signature into `app/routes.blood`.

## Task Commits

Each task was committed atomically:

1. **Task 1: Switch templates and generators to arrow-only route entries (tracer)** - `a2e52c6` (feat)
2. **Task 2: Align fixtures, demo and recorded outputs** - `7d54779` (test)
3. **Task 3: Prove no second signature and run DX-01 acceptance gate** - `6b0314d` (test)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/cli/templates.blood` — arrow route templates with DX-01 comments; lower_routes-aligned `GENERATED_ROUTES`/`GENERATED_ROUTES_API`
- `src/cli/gen.blood` — arrow resource markers + id-carrying get handler; channel module generator/path; channel outcome helper content
- `src/cli/gen_tests.blood` — arrow resource/channel/action expectations, channel module assertions, arrow-only route helper, signature-once checks
- `src/cli/templates_tests.blood` — route-template arrow/signature assertions, demo/recorded legacy scan
- `src/cli/new_tests.blood` — scaffolded fullstack/api arrow-only route and handler assertions
- `src/cli/map_tests.blood` — malformed fixture converted to malformed arrow route syntax (no fn signature)
- `src/cli/check_tests.blood` — generated project `own_checks` pass + legacy patch migration end-to-end test
- `site/src/recorded/gen.json` — refreshed `gen resource` recording (arrow markers, `get_invoice(id: u64)`, `get_invoice(0)` test)

Verified current (already landed in concurrent commit `44e9ee1` before this plan's ledger): `site/demo/shop/app/routes.blood`, `site/demo/shop/app/actions/get_order.blood`, `site/demo/shop/tests/order_tests.blood`, `site/demo/shop/app/generated/routes.blood`, `site/demo/shop/.kardio/generated.json`, `site/src/recorded/routes.json`, `site/src/recorded/map.json`, `site/src/recorded/contract.json`. `./kardio-bin check --json` on the demo is ok with zero diagnostics and `record:check` is green.

## Decisions Made

- `GENERATED_ROUTES`/`GENERATED_ROUTES_API` must mirror `lower_routes` exactly so fresh scaffolded apps are check-clean without a refresh write.
- `gen resource` route paths use the existing table naming (`/<table>/:id`, `/<table>`) and handler names `get_<snake>`/`create_<snake>`; the get handler takes `id: u64` and carries it into the model literal.
- `gen channel` establishes the `app/channels/<snake>.blood` path and route-only marker now; Plan 02-15 wires the final `kardio.ChannelOutcome` contract and companion `pkg/verify` model spec.
- `templates/SKILLS.md` was intentionally not modified (DOCS-01 owns its route/layout wording); the byte-identical template drift test stays green.
- Recorded site outputs are refreshed only via the record script from the repo-root binary; no hand-edited JSON.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Generated resource get handler now takes the path `id` parameter**
- **Found during:** Task 1 (arrow resource generator implementation)
- **Issue:** `gen resource` emitted `get "/<table>/:id" => get_<snake>` but the generated `get_<snake>()` handler had no parameters, so a generated app would fail `kardio check` with `kardio::route::param_mismatch` (missing `id`).
- **Fix:** Generated `pub fn get_<snake>(id: u64) -> app.<Name>` assigning `id: id` into the model literal, generated tests call `get_<snake>(0)`, and the recorded site `gen.json` reflects the new handler signature.
- **Files modified:** `src/cli/gen.blood`, `src/cli/gen_tests.blood`, `site/src/recorded/gen.json`
- **Verification:** Gen/new/template tests pass; end-to-end check test passes `own_checks`; full suite 242 passed/0 failed.
- **Committed in:** `a2e52c6` (generator + tests) and `7d54779` (recording refresh)

---

**Total deviations:** 1 auto-fixed (1 bug)
**Impact on plan:** Required for generated resources to clear the DX-01 route/param checks; no scope creep.

## Issues Encountered

- Concurrent session commit `44e9ee1` (`docs(site): move the demo app to one-line routes`) and `dff162e` (stability docs) landed just before this plan started; `44e9ee1` already migrated the demo routes/actions/tests/generated routes and baseline `routes.json`/`map.json`/`contract.json`. Task 2 verified those outputs and refreshed only `gen.json` after the generator changes.
- Other concurrent edits in the shared working tree (`.planning/REQUIREMENTS.md`, `.planning/ROADMAP.md`, `CHANGELOG.md`, `README.md`, presentation/site files) were left unstaged during task commits. The concurrent session had already removed its stale CHANGELOG "Known defect" note about `kardio gen resource` by summary time.
- `blood lint` initially reported 4 `needless_clone` advice findings on the new helpers/assertions; redundant clones were removed and `blood lint --json` reports `count: 0`.

## Threat Flags

None — changes stay within the plan threat model T-02-13..T-02-16 (marker preservation and manifest/`--force` protection unchanged, template mirrors verified by tests, recordings regenerated by the real recorder, small temp fixtures); no dependency changes (T-02-SC unaffected).

## Known Stubs

None. The generated channel module uses a local `ChannelOutcome`-compatible shape and sample `Ping`/`Pong` events as the task's established contract seam; Plan 02-15 replaces it with `kardio.ChannelOutcome` and adds the companion `pkg/verify` model spec as planned.

## User Setup Required

None - no external service configuration required.

## Verification Evidence

- `blood test --json src/cli/gen_tests.blood src/cli/templates_tests.blood src/cli/new_tests.blood` -> `ok: true`, picked 51, passed 51, failed 0 (Task 1; tracer gate re-ran identical verify)
- `blood check` -> `ok: check`; `blood lint --json` -> `count: 0`
- `blood test --json src/cli/mode_tests.blood src/cli/sync_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood` -> `ok: true`, picked 38, passed 38, failed 0
- Demo route check (`get "/health" => health`, `post "/orders" => create_order`, no `^fn ` lines) -> pass; `kardio-bin check --json` in demo -> `ok: true`, 0 diagnostics
- `KARDIO_BIN=$PWD/kardio-bin npm --prefix site run record:check` -> exit 0 (also re-verified after Task 3)
- `blood test --json src/cli/gen_tests.blood src/cli/templates_tests.blood src/cli/new_tests.blood src/cli/mode_tests.blood src/cli/routes_tests.blood src/cli/check_tests.blood` -> `ok: true`, picked 94, passed 94, failed 0
- Full acceptance gate: `blood check` ok; `blood test` -> 242 passed, 0 failed, 0 skipped, 0 refused; `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Next Phase Readiness

- Plan 02-05 can consume `GeneratedRoute`/`GeneratedLimits` and the aligned templates; freshly scaffolded apps are check-clean without a generated-file rewrite.
- Plan 02-15 can replace the generated channel module's local outcome types with `kardio.ChannelOutcome` and add `tests/channels/<name>_model_tests.blood`; the `app/channels/<name>.blood` path and `channel "/<name>" => <name>` marker are established.
- Plan 02-20 should re-run `KARDIO_BIN=$PWD/kardio-bin npm --prefix site run record:check` when CLI output changes; `templates/SKILLS.md` remains DOCS-01's contract.

## Self-Check: PASSED

- Key files exist: `src/cli/templates.blood`, `src/cli/gen.blood`, `src/cli/gen_tests.blood`, `src/cli/templates_tests.blood`, `src/cli/new_tests.blood`, `src/cli/map_tests.blood`, `src/cli/check_tests.blood`, `site/src/recorded/gen.json`
- Task commits verified ancestors of HEAD: `a2e52c6`, `7d54779`, `6b0314d`
- Re-ran plan verification after writing SUMMARY: `blood check` ok, `blood test` 242 passed/0 failed/0 refused, `blood lint --json` count 0, `record:check` exit 0

---

*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
