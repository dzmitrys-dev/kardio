---
phase: 02-http-routing-and-channels
plan: 26
subsystem: cli
tags: [duplicate-routes, effective-method, head-get, cross-kind, wr-10, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-25
    provides: "Single trailing-slash normalization in parse.blood (decl_join_path/normalize_route_pattern) consumed by checks.blood duplicate loops via already-normalized r.path/c.path/st.path"
  - phase: 02-http-routing-and-channels
    plan: 02-17
    provides: "Phase 2 check surface whose T1 truth (duplicate routes incl. group-prefixed collisions) WR-10 left failing for cross-kind effective-GET sets"
provides:
  - "ck_effective_route_key(effective_method, path) helper in src/cli/checks.blood; routes loop maps HEAD to GET, channel/stream loops pass GET, all sharing the one seen_keys registry — get+channel, get+stream, channel+stream, and HEAD+GET same-path sets now reject at kardio check with kardio::route::duplicate and the effective GET token"
  - "Group-prefixed cross-kind collisions proven rejected (group accumulation happens before checks, so effective keys collide on the joined path)"
affects: [02-30]

actuals:
  tokens: 2555
  tasks: 2
  commits: 3
  plan_head_before: 2226991957c2ada84644c4e32ad990b96b5d21b6
  plan_head_after: 56d582d3f025ea30ba472d8168bd07e412638112

tech-stack:
  added: []
  patterns:
    - "Duplicate detection keys on effective HTTP method + normalized pattern (CHANNEL/STREAM/HEAD all lower to GET in pkg/http), never kind-prefixed keys, so kardio check is a faithful predictor of RouterBuilder.compile"

key-files:
  created: []
  modified:
    - src/cli/checks.blood
    - src/cli/checks_phase2_tests.blood

key-decisions:
  - "HEAD normalized to GET at the routes-loop call site (parse already uppercases verbs via decl_method_upper, verified src/cli/parse.blood:667-677, so no case normalization in the helper); channels/streams pass \"GET\" directly"
  - "Duplicate diagnostic token is the effective key (e.g. \"GET /rooms/:id\"): message, contract found/unexpected all carry it, keeping CODE_ROUTE_DUPLICATE, .Route contract [\"unique method+path\"], hint, and sorted output unchanged"
  - "check_tests.blood needed no token updates: no existing test pinned CHANNEL/STREAM duplicate tokens (the CHANNEL/STREAM strings in checks_phase2_tests routes-listing assertions are kind labels in routes output, untouched)"

patterns-established:
  - "One shared seen_keys registry keyed by effective method+pattern across routes/channels/streams loops; pattern equality stays textual on the normalized path, matching RouterBuilder"

requirements-completed: [HTTP-02, DX-01]

coverage:
  - id: D1
    description: "Cross-kind effective-GET and HEAD+GET same-path sets (get+channel, get+stream, channel+stream, head+get) reject at check with exactly one kardio::route::duplicate carrying the effective GET token at the second declaration's line; get+post same path, distinct paths, and distinct pattern text pass"
    requirement: "HTTP-02"
    verification:
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 cross-kind duplicate get and channel same path rejected at check"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 HEAD and GET same path duplicate rejected at check"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 distinct effective methods and patterns are not duplicates at check"
        status: pass
    human_judgment: false
  - id: D2
    description: "Group-prefixed cross-kind collisions reject (group get vs channel, grouped channel vs stream) through the single shared seen_keys registry; diagnostic contract and schema_version 1 unchanged"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 group-prefixed get and channel duplicate rejected at check"
        status: pass
      - kind: unit
        ref: "src/cli/checks_phase2_tests.blood#phase2 grouped channel and stream duplicate rejected at check"
        status: pass
      - kind: integration
        ref: "blood test --json src/cli/check_tests.blood src/cli/checks_phase2_tests.blood src/cli/diagnostics_tests.blood src/cli/contract_tests.blood (91 passed, 0 failed); full gate 574 passed, lint count 0"
        status: pass
    human_judgment: false

duration: 3 min
completed: 2026-12-27
status: complete
commits: 3
plan_head_before: 2226991957c2ada84644c4e32ad990b96b5d21b6
plan_head_after: 56d582d3f025ea30ba472d8168bd07e412638112
---

# Phase 2 Plan 26: Cross-Kind Effective-GET Duplicate Keys (WR-10) Summary

**`kardio check` now rejects every route set that would fail `RouterBuilder.compile` at boot for duplicates: duplicate keys are normalized by effective method (channels, streams, and HEAD all key as GET) in the single shared `seen_keys` registry, closing WR-10 / gap 02-17 T1.**

## Performance

- **Duration:** 3 min
- **Started:** 2026-12-27T17:28:05Z
- **Completed:** 2026-12-27T17:31:00Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- WR-10 fixed at the check contract surface: `ck_effective_route_key` (src/cli/checks.blood) is used by all three duplicate loops — routes map HEAD→GET, channels/streams pass GET — replacing the `CHANNEL `/`STREAM ` kind-prefixed tokens. `grep -c ck_effective_route_key` = 4 (1 definition + 3 call sites); no `"CHANNEL "`/`"STREAM "` token construction remains (health-reserved `GET` strings untouched).
- RED proved the defect semantically first: the four new collision tests failed on the planned duplicate-count assertion (`0 != 1`, checks_phase2_tests.blood:257/281/303/325; 13 passed / 4 failed) while the negative control passed.
- Grouped sweep pinned: `group "/api" { get "/rooms/:id" }` + `channel "/api/rooms/:id"` and grouped channel vs stream at `/api/live/:id` each reject with exactly one duplicate at the second declaration's line. One `seen_keys` declaration (checks.blood:3449) shared by all three loops — confirmed, no unification needed.
- Full gate green: `blood check` ok, `blood test` 574 passed / 0 failed (567 + 7 new), `blood lint --json` count 0. `schemas/` untouched (schema_version stays 1); `check_tests.blood` unchanged (nothing pinned the old tokens).

## Task Commits

Each task was executed test-first where applicable (RED test commit → GREEN fix commit; Task 2 is a pin test on the Task 1 fix):

1. **Task 1 (tracer): End-to-end cross-kind collision — get+channel same path rejected at check with kardio::route::duplicate**
   - `16b3c4f` test(02-26): add failing cross-kind effective-GET duplicate tests (RED: 13 passed / 4 failed, duplicate count `0 != 1` at checks_phase2_tests.blood:257)
   - `54da4a7` fix(02-26): key duplicate routes by effective method
   - Tracer feedback gate: re-ran Task 1 `<verify>` end-to-end after GREEN (targeted tests 71 passed / 0 failed, check ok, lint count 0) — ⚡ Tracer verified end-to-end — expanding
2. **Task 2: Grouped-prefix and pattern-normalization collision sweep**
   - `56d582d` test(02-26): pin group-prefixed cross-kind duplicate rejection (pin on Task 1 fix; single shared `seen_keys` at checks.blood:3449 already served all three loops)

**Plan metadata:** committed with this SUMMARY (docs(02-26)).

## TDD Gate Compliance

- RED `16b3c4f` test(02-26) precedes GREEN `54da4a7` fix(02-26), which descends from it — gate sequence satisfied by commit order.
- Machine classifier note: `gsd_run check tdd-red-evidence` on the preserved Blood `--json` report returned `INVALID_RED / invalid_record / Unsupported report format` (Blood JSON has no TAP/JUnit/go/swift/unittest adapter). Semantic assessment: the target tests executed and failed on the planned duplicate-count assertions (not load/syntax/fixture faults; negative control passed), recorded under `.gsd/tdd-evidence/02-26/` (gitignored). This plan is `type: execute` with `tdd_mode: false` in init context, so the format-based gate is not enforced for it; the RED failure itself is real and reproduced above.

## Files Created/Modified

- `src/cli/checks.blood` — `ck_effective_route_key` helper beside `ck_verb_lower` with D-34/D-06 rationale; routes loop maps HEAD→GET, channel/stream loops pass GET; duplicate diagnostic shape, hint, and health-reserved checks unchanged.
- `src/cli/checks_phase2_tests.blood` — seven new tests: get+channel, get+stream, channel+stream, HEAD+GET rejections (exact message, line, contract expected/found/unexpected pinned), distinct-effective-method/pattern negative control, and two group-prefixed cross-kind pins.

## Decisions Made

- HEAD→GET mapping at the routes call site, not inside the helper: parse uppercases every verb (`decl_method_upper`, parse.blood:667), so the helper stays a pure `effective_method + " " + path` concatenation per the plan artifact spec.
- Effective token flows to message + contract found/unexpected; the streams unknown-action message therefore also reads `GET …` instead of `STREAM …` (intended: no kind-prefixed token construction anywhere in the duplicate path).
- No `check_tests.blood` edits: existing expectations (`GET /health`, `GET /v1/items`) already use effective tokens and still pass.

## Deviations from Plan

None - plan executed exactly as written.

**Total deviations:** 0.
**Impact on plan:** None. WR-10 / gap 02-17 T1 missing items closed at HEAD; `kardio check` passing now implies `RouterBuilder.compile` will not fail on duplicate method+pattern (threat T-02-107 mitigated).

## Issues Encountered

None. RED failed on the planned assertions; GREEN passed targeted (71), Task 2 (91), and full (574) suites, check, and lint on first runs.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- WR-10 closed; remaining Phase 2 gap plans (02-28..02-30) unaffected — 02-30's final gate still owns the binary quickstart-copy repro.
- Previously check-clean apps declaring cross-kind or HEAD+GET duplicates on one path now correctly error at check (locked D-34/D-06 contract; reversible by renaming one route).

## Self-Check: PASSED

- Files exist: `src/cli/checks.blood`, `src/cli/checks_phase2_tests.blood`, `src/cli/check_tests.blood`, this SUMMARY — FOUND ×4.
- Commits are ancestors of HEAD: `16b3c4f`, `54da4a7`, `56d582d` — FOUND ×3 (`git merge-base --is-ancestor`).
- Measured commits: `git rev-list --count 2226991..HEAD` = 3, matching frontmatter `commits: 3`.
- Acceptance greps: `ck_effective_route_key` count 4; no `"CHANNEL "`/`"STREAM "` tokens in checks.blood; single `let seen_keys` at checks.blood:3449; all seven test names present; `schemas/` diff empty.
- Final gate: targeted check+diagnostics+checks_phase2 71 passed, Task 2 set 91 passed, full `blood test` 574 passed / 0 failed, `blood check` ok, `blood lint --json` count 0.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
