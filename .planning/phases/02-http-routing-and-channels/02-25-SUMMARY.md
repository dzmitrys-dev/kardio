---
phase: 02-http-routing-and-channels
plan: 25
subsystem: cli
tags: [routes, group-root, trailing-slash, normalize-route-pattern, wr-17, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-03
    provides: "Single-declaration routes.blood grammar (D-34) with nested group/middleware prefix accumulation (D-06); group \"/api\" { get \"/\" } was the failing T1 edge (WR-17)"
provides:
  - "decl_join_path group-root branch returns the prefix with trailing slashes stripped: group \"/api\" { get \"/\" => index } joins to \"/api\" (nested groups and streams/channels share the join)"
  - "normalize_route_pattern applies the one canonical trailing-slash rule: any \"//\" is rejected first, then exactly one trailing \"/\" is stripped (root \"/\" exempt), so literal \"/api/\" and grouped root both normalize to Some(\"/api\") while \"//\" and \"/api//\" stay invalid_pattern"
affects: [02-30]

actuals:
  tokens: 1718
  tasks: 2
  commits: 3
  plan_head_before: 99bc83738ed2c8ddf599f88f332fad971becda14
  plan_head_after: 84e0e2d8d14670a61679d9d11e3f35ff2a8e49fc

tech-stack:
  added: []
  patterns:
    - "Single trailing-slash canonicalization at the parse.blood source: decl_join_path never emits a trailing slash for a root child, and normalize_route_pattern strips exactly one trailing slash after a \"//\" pre-reject, so check (checks.blood) and lowering (lower.blood) consume one rule with no divergent copy"

key-files:
  created: []
  modified:
    - src/cli/parse.blood
    - src/cli/parse_tests.blood

key-decisions:
  - "Reject any \"//\" before stripping: stripping one trailing slash from \"//\" alone would otherwise produce \"/\" and wrongly validate; the pre-reject keeps double slashes invalid_pattern while \"/api/\" canonicalizes"
  - "decl_join_path root branch strips all trailing slashes from the prefix (while len > 1), mirroring the existing non-root base branch; prefix \"/\"/empty keep the early return so root stays \"/\""
  - "parse.blood only, per the revised plan: checks.blood and lower.blood already call the parse.blood copy at every site (recorded below); the runtime kardio.normalize_route_pattern copy in src/http/routes.blood:149 is recorded as a follow-up (WINDOWS.md deviation) instead of edited, keeping the diff confined to files_modified"

patterns-established:
  - "One trailing slash is canonicalized away everywhere a declared pattern is validated (parse join, check, lowering); double slashes and empty segments are never silently collapsed"

requirements-completed: [DX-01, HTTP-02]

coverage:
  - id: D1
    description: "group \"/api\" { get \"/\" => index } joins and normalizes to \"/api\" through parse+check; literal get \"/api/\" denotes the same route; root \"/\" stays \"/\"; \"//\" and \"/api//\" stay invalid"
    requirement: "DX-01"
    verification:
      - kind: unit
        ref: "src/cli/parse_tests.blood#grouped root joins prefix without trailing slash and literal trailing slash normalizes"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#route pattern normalization and param extraction"
        status: pass
    human_judgment: false
  - id: D2
    description: "Normalized \"/api\" parity through lowering: grouped root lowers to pattern/path \"/api\" (never \"/api/\"), literal trailing-slash route lowers to the same pattern, and the quickstart routes shape plus the group-root entry normalizes clean for every route"
    requirement: "HTTP-02"
    verification:
      - kind: unit
        ref: "src/cli/parse_tests.blood#grouped root lowered pattern parity with literal trailing slash"
        status: pass
      - kind: integration
        ref: "blood test --json src/cli/parse_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood (53 passed, 0 failed)"
        status: pass
    human_judgment: false

duration: 5 min
completed: 2026-12-27
status: complete
commits: 3
plan_head_before: 99bc83738ed2c8ddf599f88f332fad971becda14
plan_head_after: 84e0e2d8d14670a61679d9d11e3f35ff2a8e49fc
---

# Phase 2 Plan 25: Group-Root Trailing Slash (WR-17) Summary

**Grouped root routes now work end-to-end: `group "/api" { get "/" => index }` joins to `/api` and literal `get "/api/"` normalizes to the same `/api`, under one canonical single-trailing-slash rule in `parse.blood` — while `//` stays invalid.**

## Performance

- **Duration:** 5 min
- **Started:** 2026-12-27T17:13:23Z
- **Completed:** 2026-12-27T17:18:00Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- WR-17 fixed at the single source: `decl_join_path`'s `path == "/"` branch strips trailing slashes from the prefix instead of appending one, and `normalize_route_pattern` rejects any `//` first, then strips exactly one trailing `/` (root exempt) before segment validation. `blood test` RED proved the defect semantically first: `decl_join_path("/api", "/")` yielded `"/api/" != "/api"` (parse_tests:160, 38 passed / 1 failed).
- Parse/check/lowering parity pinned: grouped root lowers to `pattern: "/api"` and `path: "/api"` (never `"/api/"`), literal `"/api/"` lowers to the same pattern, grouped stream root joins to `/api`, and the quickstart `ROUTES_BLOOD` shape plus the group-root entry parses with every route normalizing `Some` (zero invalid_pattern at parse level; binary repro exit 0 is plan 02-30's final gate).
- Full gate green: `blood check` ok, `blood test` 560 passed / 0 failed, `blood lint --json` count 0. Diff confined to `src/cli/parse.blood` (+16/-4) and `src/cli/parse_tests.blood` (+74).

## Task Commits

Each task was executed test-first where applicable (RED test commit → GREEN fix commit; Task 2 is a pin test on the Task 1 fix):

1. **Task 1 (tracer): End-to-end group-root path — group "/api" { get "/" } normalizes to "/api" through parse+check**
   - `0bab92a` test(02-25): add failing grouped-root trailing-slash tests (RED: assert at parse_tests:160 `"/api/" != "/api"`, 38 passed / 1 failed)
   - `e4b9c91` fix(02-25): normalize group-root and single trailing slash to prefix
   - Tracer feedback gate: re-ran Task 1 `<verify>` end-to-end after GREEN (targeted tests 39 passed / 0 failed, check ok, lint count 0) — ⚡ Tracer verified end-to-end — expanding
2. **Task 2: Check/lowering parity tests — normalized "/api" flows to routes/map output**
   - `84e0e2d` test(02-25): pin lowered parity for grouped-root trailing slash (pin on Task 1 fix; pre-fix `normalize("/api/")` was `None` so lowering omitted the entry entirely)

**Plan metadata:** committed with this SUMMARY (docs(02-25)).

## Files Created/Modified

- `src/cli/parse.blood` — `decl_join_path` root branch strips prefix trailing slashes (`ends_with` loop, len > 1 guard); `normalize_route_pattern` gains the `//` pre-reject and single-trailing-slash strip on `effective` before segment validation; doc comments state the D-06/D-34 rule.
- `src/cli/parse_tests.blood` — two new tests: grouped-root join/literal-trailing-slash/root/double-slash cases (incl. nested group root) and lowered-pattern parity incl. grouped stream root and quickstart-shape normalization.

## Normalize call sites (grepped this plan, HEAD)

Single source is `src/cli/parse.blood` (`decl_join_path` callers at parse.blood:1537 targeted limits, 1658 nested group prefix, 1738 arrow entries, 1903/1913/1915 legacy pending paths). Consumers of `normalize_route_pattern`:

- `src/cli/checks.blood:3487` (routes), `:3567` (channels), `:3665` (streams) — `invalid_pattern` gate
- `src/cli/lower.blood:1257`, `:1276`, `:1295` (route/channel/stream lowering to RouteSpec patterns) and `:1713`, `:1725`, `:1737` (Http.Memory helper lowering)
- `src/cli/analysis.blood` — no sites (no re-derivation)

No caller file was edited (revised plan: parse.blood only; lower.blood is owned by plan 02-23 in this wave).

## Decisions Made

- `//` pre-reject before the strip: without it, `"//"` minus one trailing slash becomes `"/"` and would wrongly validate; with it, `"/api/"` canonicalizes while `"//"`, `"/api//"`, and `"/users//x"` all stay `None`.
- Root-branch join strips *all* prefix trailing slashes (mirrors the non-root branch's base handling); prefix `"/"` or empty still returns the child path verbatim via the early return, so root stays `"/"`.
- Runtime copy left untouched and recorded (see Deviations): edits stay confined to `files_modified` per the revised plan's explicit record-instead-of-edit instruction.

## Deviations from Plan

### Disclosed follow-ups (not edited, per plan)

**1. Runtime `kardio.normalize_route_pattern` copy still divergent**
- **Found during:** Task 1/2 grep sweep (`grep -rn normalize_route_pattern src/`)
- **Issue:** `src/http/routes.blood:149` carries a second, runtime-namespace copy of the normalizer that still rejects a single trailing slash (`"/api/"` → `None`), unlike the CLI copy fixed here.
- **Impact:** Generated flow cannot diverge at boot — `RouteSpec.pattern` is produced by lowering through the CLI copy, and runtime dispatch matches on route id with no runtime path parser (`src/http/routes.blood:76-78`). Direct callers of the public runtime helper with a trailing-slash declared path would still see `None`. Recorded in `.planning/WINDOWS.md` (kind=deviation, phase 02) as a follow-up to align the public helper; binary-level repro remains plan 02-30's gate.
- **Files modified:** none for this item.

---

**Total deviations:** 0 auto-fixed code deviations; 1 disclosed follow-up recorded (above).
**Impact on plan:** None on the WR-17 generated-app path (parse → check → lowering → RouteSpec all share the fixed copy). The runtime-helper alignment is tracked in WINDOWS.md for a future plan.

## Issues Encountered

None. RED failed on the planned assertion (not a load/syntax fault); GREEN passed the targeted suite, full suite (560), check, and lint on first run.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- WR-17 closed at parse/check/lowering level; plan 02-30's final gate re-runs the binary quickstart-copy repro (exit 0 expected) and the full phase gate.
- Follow-up (WINDOWS.md): align `src/http/routes.blood:149` runtime helper with the single-trailing-slash rule when that file is next in scope.

## Self-Check: PASSED

- Files exist: `src/cli/parse.blood`, `src/cli/parse_tests.blood`, this SUMMARY — FOUND, FOUND, FOUND.
- Commits are ancestors of HEAD: `0bab92a`, `e4b9c91`, `84e0e2d` — FOUND ×3 (`git merge-base --is-ancestor`).
- Measured commits: `git rev-list --count 99bc837..HEAD` = 3, matching frontmatter `commits: 3`.
- Final gate re-run before metadata commit: targeted parse+routes `--json` ok (40 passed / 0 failed), `blood check` ok, full `blood test` 560 passed / 0 failed, `blood lint --json` count 0.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
