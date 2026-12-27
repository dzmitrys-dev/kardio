---
phase: 02-http-routing-and-channels
plan: 23
subsystem: http
tags: [channels, websocket, codegen, lowering, disconnect-restore, wr-05, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-16
    provides: "generated channel adapters in src/cli/lower.blood (lower_channel_call catch arms, state_put/state_take helpers, connect/event/disconnect arms)"
provides:
  - "Generated handle_event adapters clone-before-move (state_for_event = state.clone()) for channels with declared event fails, keep the original state live across the call, and restore it via state_put(slot, connection_id, move state) in every event catch arm before returning the mapped failure"
  - "Fatal handle_event failures now queue disconnect with the restored final state, so app disconnect(state) runs exactly once (second disconnect still sees None and no-ops); recoverable failures continue with pre-event state; success path unchanged (next_state put, original discarded)"
  - "Workspace fixture generated routes regenerated in step (tool-refresh via kardio check), diff confined to the WR-05 emission lines"
affects: [02-30]

actuals:
  tokens: 4048
  tasks: 2
  commits: 3
  plan_head_before: 80782fac12035aab8fb4152d0cc3a943704fd42c
  plan_head_after: 40e2616

tech-stack:
  added: []
  patterns:
    - "Clone-before-move + put-back-in-catch: when a lifecycle call can fail and its input state must survive failure, pass a clone into the call and restore the original via the storage put in every catch arm before the failure return"
    - "Block catch arms for restore-then-return: `Pattern { .. } => { state_put(...); return failure },` keeps single-expression arms for connect/disconnect (restore empty) byte-identical"

key-files:
  created: []
  modified:
    - src/cli/lower.blood
    - src/cli/lower_tests.blood
    - tests/fixtures/app_workspace/app/app/generated/routes.blood
    - tests/fixtures/app_workspace/app/.kardio/generated.json

key-decisions:
  - "Restore snippet threaded through lower_channel_call/lower_channel_catch_arms as a new `restore` parameter: event-kind calls pass `ch_<name>_state_put(ch_<name>_states, connection_id, move state)`, connect/disconnect pass empty and keep their exact previous emission"
  - "Clone/restore/discard scoped to channels with non-empty event fails: infallible handle_event channels keep the previous `handle_event(move state, ...)` shape with no clone, no discard, and byte-identical output (avoids a needless clone where failure is impossible)"
  - "Success path emits `let _ = state` after the try/catch (plan contingency) so the original state is consumed exactly once on the success fallthrough while catch arms move it into the restore put; fixture app lint stays 0"
  - "Workspace fixture generated snapshot regenerated with the tool (kardio check manifest-guarded refresh on a materialized copy), never hand-edited; room.blood app code untouched"

patterns-established:
  - "A failed generated lifecycle call never silently consumes per-connection state: failure arms restore it before returning, so disconnect cleanup receives final state exactly once and never twice"

requirements-completed: [RT-01, RT-02]

coverage:
  - id: D1
    description: "Fatal handle_event failure restores state so disconnect(state) runs exactly once with final state"
    requirement: "RT-01"
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lowering restores state on fatal handle_event failure so disconnect runs exactly once"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime close codes error events cleanup and idempotent disconnect"
        status: pass
    human_judgment: false
  - id: D2
    description: "Recoverable handle_event failure continues with restored pre-event state; peer-close disconnect and connect/disconnect/success shapes unchanged"
    requirement: "RT-02"
    verification:
      - kind: unit
        ref: "src/cli/lower_tests.blood#lowering emits typed channel lifecycle adapters state storage and fail mapping"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#runtime recoverable validation failure keeps connection and reinitializes state"
        status: pass
      - kind: integration
        ref: "src/cli/workspace_tests.blood#generated server entry of the workspace fixture builds"
        status: pass
    human_judgment: false

duration: 6 min
completed: 2026-12-27
status: complete
commits: 3
plan_head_before: 80782fac12035aab8fb4152d0cc3a943704fd42c
plan_head_after: 40e2616
---

# Phase 2 Plan 23: Generated Channel Disconnect Restore (WR-05) Summary

**Generated channel adapters now clone state before `handle_event` and restore it via `state_put` in every failure catch arm, so fatal failures invoke `disconnect(state)` exactly once with final state instead of silently skipping cleanup.**

## Performance

- **Duration:** 6 min
- **Started:** 2026-12-27T16:57:38Z
- **Completed:** 2026-12-27T17:03:11Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- WR-05 closed at HEAD (generated adapter path): `lower_channel_event_arms` emits `let state_for_event = state.clone()` and calls `handle_event(move state_for_event, event, ctx)` for channels with declared event fails, threading a restore snippet (`ch_<name>_state_put(ch_<name>_states, connection_id, move state)`) through `lower_channel_call` into `lower_channel_catch_arms`. Every event catch arm is now a block that restores before `return kardio.realtime_event_failed(...)`.
- Fatal path: the runtime queues disconnect after the mapped fatal failure; the disconnect adapter's `state_take` now finds the restored state and calls the module `disconnect(state)` exactly once — a second disconnect still sees `None` and no-ops (unchanged idempotent semantics). Recoverable path: the connection continues and the next event sees the restored pre-event state. Success path unchanged: `next_state` is put via the existing `state_put` and the original is discarded with `let _ = state`.
- Connect/disconnect emission shapes untouched (restore empty, single-expression arms preserved); infallible event channels (empty `event_fails`) keep the previous `handle_event(move state, ...)` shape byte-identical.
- Behavioral proof beyond string assertions: on a materialized workspace copy in `/tmp/opencode/ws23` with tool-regenerated routes, a probe test driving the generated `Routes` ops passed — recoverable Validation failure resumed with restored state, fatal Internal failure at 64 events led to `disconnect` observing the final state (`sixtyfour` marker) exactly once (second call no-op), and peer-close at count 2 invoked disconnect once (`saw two` marker). The regenerated fixture app also passes `blood check/test/lint` and builds `app.generated.main`.

## Task Commits
Each task was executed test-first where applicable (RED test commit → GREEN fix commit):

1. **Task 1 (tracer): End-to-end fatal handle_event — disconnect runs exactly once with final state**
   - `5a313b5` test(02-23): add failing generated-channel fatal-disconnect restore test
   - `717a1e7` fix(02-23): restore event state on handle_event failure for disconnect cleanup
2. **Task 2: Regression sweep — connect/disconnect adapters and fixture channel unchanged in shape**
   - `40e2616` chore(02-23): regenerate workspace fixture routes for disconnect restore

**Plan metadata:** recorded in git log as `docs(02-23): complete generated channel disconnect restore plan`

_Note: TDD task has multiple commits (test → fix). Tracer gate: after Task 1 GREEN, the tracer verify was re-run end-to-end (`blood test --json src/cli/lower_tests.blood src/http/realtime_tests.blood` 29/29, `blood check` ok, lint 0) before expanding — automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized. ⚡ Tracer verified end-to-end — expanding._

## Files Created/Modified
- `src/cli/lower.blood` — `lower_channel_catch_arms` gains a `restore` parameter and emits block arms (`state_put` restore then `return`) when non-empty; `lower_channel_call` threads `restore` (new parameter); connect/disconnect call sites pass `""`; `lower_channel_event_arms` emits clone-before-move + restore snippet + success-path `let _ = state` discard, scoped to non-empty `event_fails`. `grep -n state_put` in this file: baseline 3 emission lines → 6 (def, connect, success, restore construction, plus WR-05 comments in the catch-arm/event-arm regions).
- `src/cli/lower_tests.blood` — new test `lowering restores state on fatal handle_event failure so disconnect runs exactly once` asserting clone-before-move, per-channel restore strings ordered before the mapped `realtime_event_failed` returns (fatal `ChannelError` and recoverable `ValidationError` channels), success-path `next_state` put + discard, unchanged disconnect `None` no-op shape, and unchanged single-expression connect/disconnect arms; existing adapter test updated to the new `move state_for_event` call text.
- `tests/fixtures/app_workspace/app/app/generated/routes.blood` — tool-regenerated fixture snapshot; diff confined to clone line, call change, catch-arm restore block, and discard line.
- `tests/fixtures/app_workspace/app/.kardio/generated.json` — manifest hash refreshed by the tool for the regenerated routes file.

## Decisions Made
- **Restore threaded as a snippet string** built in `lower_channel_event_arms` from the existing prefix/slot vars (`pfx` + `state_put(` + slot var + `, connection_id, move state)`), passed through `lower_channel_call` to `lower_channel_catch_arms`. Connect/disconnect pass `""`, so their emission is byte-identical to before.
- **Scoped to fallible channels.** Clone + restore + discard are emitted only when `event_fails` is non-empty. A channel that cannot fail needs no restore path, and the unconditional variant would add a needless clone (lint advice) plus a dead discard to generated code paths that cannot fail.
- **Success discard `let _ = state`** emitted after the try/catch only in the clone path, per the plan contingency, so ownership is exactly-once on every path (catch arms move `state` into the restore; fallthrough discards it). Verified by the regenerated fixture app passing check/build with lint 0.
- **Fixture snapshot regenerated, not hand-edited.** The committed fixture `app/generated/routes.blood` was refreshed by running the rebuilt `kardio check` on a materialized workspace copy (manifest-guarded `dg_refresh_lowering` path), then copied back; `room.blood` app code is untouched.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Regenerated committed workspace fixture snapshot beyond the plan's two files**
- **Found during:** Task 2 (regression sweep)
- **Issue:** The plan's `files_modified` lists only `src/cli/lower.blood` and `src/cli/lower_tests.blood`, but the committed workspace fixture carries a generated `app/generated/routes.blood` (plus manifest hash) produced by this emitter. Leaving it stale would drift the fixture from the emitter; the next in-place `kardio check` on the fixture would silently rewrite it.
- **Fix:** Rebuilt the kardio binary at HEAD, materialized the workspace fixture in `/tmp/opencode/ws23`, ran `kardio check` (tool refresh), verified the diff is confined to the WR-05 emission lines (clone, call, catch-arm restore block, discard), ran `blood check/test/lint/build` green on the regenerated app, and committed only the two tool-produced files. Fixture app code (`room.blood`) unchanged, per the plan.
- **Files modified:** tests/fixtures/app_workspace/app/app/generated/routes.blood, tests/fixtures/app_workspace/app/.kardio/generated.json
- **Verification:** regenerated-copy `blood test --json app` 6/6, lint count 0, `blood build app.generated.main` ok; repo `src/cli/workspace_tests.blood` 4/4 against the committed regenerated fixture.
- **Committed in:** `40e2616` (Task 2)

---

**Total deviations:** 1 auto-fixed (Rule 3)
**Impact on plan:** Keeps the committed generated fixture consistent with the emitter, which the plan's Task 2 sweep requires ("fixture channel unchanged in shape" — app code unchanged; generated snapshot updated only in the restore lines). No scope creep beyond the generated snapshot.

## Issues Encountered
- TDD evidence classifier (`gsd_run check tdd-red-evidence`) returns `INVALID_RED/invalid_record` for Blood `--json` reports (unsupported format — verified on Task 1 evidence, same limitation as 02-21/02-22). RED was instead proven semantically (exact target test failing on its planned assertion, zero refused, all pre-existing tests passing) and recorded under `.gsd/tdd-evidence/02-23/` (gitignored). See TDD Gate Compliance below.
- Nothing else: the emitted block catch-arm syntax (`Pattern => { restore; return ... },`), multi-arm move of `state`, and success-path discard compiled cleanly on the first generated-app build; no fix attempts beyond the planned GREEN were needed.
- Authentication gates: none occurred.

## TDD Gate Compliance

| Task | RED commit | GREEN commit | RED evidence (semantic) |
|------|-----------|-------------|-------------------------|
| 1 (tracer) | `5a313b5` test(02-23) | `717a1e7` fix(02-23) | exit 1, passed=28 failed=1 refused=0 — exactly the new test (line 133, `state.clone()` absent) |

Task 2 is verification-only plus the fixture regeneration (`40e2616`, chore). No REFACTOR commits (no cleanup needed). GREEN follows RED in ancestry. Machine classifier limitation (Blood JSON unsupported) is disclosed above; semantic RED assessment: the target test executed and failed on the planned assertion for the intended reason, with no compile/load/fixture faults.

## Verification

| Command | Exit | Result |
|---------|------|--------|
| `blood test --json src/cli/lower_tests.blood src/http/realtime_tests.blood` (RED) | 1 | ok:false, picked 29, passed 28, failed 1, refused 0 — exactly the new test |
| `blood test --json src/cli/lower_tests.blood src/http/realtime_tests.blood` (GREEN + tracer gate) | 0 | ok:true, picked 29, passed 29, failed 0 |
| `blood check && blood lint --json` (tracer gate / final) | 0 | check ok; lint `{"count":0,...}` |
| `blood test --json src/cli/lower_tests.blood src/cli/channel_tests.blood src/http/realtime_tests.blood src/http/realtime_scope_tests.blood` (Task 2) | 0 | ok:true, picked 40, passed 40, failed 0 |
| `blood test --engine vm --json src/http/realtime_scope_tests.blood` (Task 2) | 0 | ok:true, picked 4, passed 4 |
| `blood test --json src/cli/workspace_tests.blood` (Task 2, regenerated fixture) | 0 | ok:true, picked 4, passed 4 |
| `blood check && blood test && blood lint --json` (final full gate) | 0 | check ok; picked 552 passed 552 failed 0; lint count 0 |
| Regenerated fixture copy (`/tmp/opencode/ws23`): `blood check/test/lint app`, `blood build app.generated.main` | 0 | check ok; test 6/6; lint 0; build ok |
| Behavioral probe on generated adapter (copy only, not committed): fatal disconnect-once with final state, recoverable resume, peer-close once | 0 | picked 1, passed 1, failed 0 |
| `grep -n "state_put" src/cli/lower.blood` | — | 6 lines (baseline 3): def ~1012, connect ~1090, success ~1161, restore construction ~1130, WR-05 comments in catch-arm (~888) and event-arm (~1118) regions |
| `node scripts/check-presentation.mjs origin/main` | 0 | 0 errors, 0 warnings — Docs-Impact: none (SPEC already documents disconnect(state) receiving final state, D-13/D-15; the fix makes generated adapters match it). Phase presentation gate remains owned by plan 02-30. |

## Known Stubs
None — stub scan (TODO/FIXME/placeholder patterns) over the realized diff is clean; all new emission paths are wired into the generated event adapter and exercised by the new test, the runtime lifecycle tests, and the regenerated-fixture probe.

## Threat Flags
None — no new network endpoints, auth paths, or logging; the only surface change is generated-adapter state restore on failure arms, which implements threat mitigation T-02-103 (disconnect cleanup runs exactly once so per-connection state is released). No new packages (T-02-SC respected; Blood built-in `.clone()` only).

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Gap 02-16 T3 (WR-05, generated adapter part) is closed at HEAD: fatal `handle_event` failures restore state and `disconnect(state)` runs exactly once with final state; recoverable and peer-close paths pinned. Requirements marking stays with the verifier (`gap_closure: true` — ready-ids gate returns none for this plan).
- Ready for the remaining Phase 2 gap-closure plans (02-24..02-30); 02-30 still owns live-socket manual verification and the phase docs/presentation gate.
- Note for readers of regenerated apps: existing apps pick this up on their next `kardio check` refresh (manifest-guarded), which rewrites `app/generated/routes.blood` in place because the new emitter output replaces the old — no hand-editing needed.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Files exist: `src/cli/lower.blood`, `src/cli/lower_tests.blood`, `tests/fixtures/app_workspace/app/app/generated/routes.blood`, `tests/fixtures/app_workspace/app/.kardio/generated.json`, `02-23-SUMMARY.md` — FOUND.
- Commits exist as ancestors of HEAD: `5a313b5`, `717a1e7`, `40e2616` — FOUND (3 measured from the plan ledger `80782fac..HEAD`, matching SUMMARY `commits: 3`).
