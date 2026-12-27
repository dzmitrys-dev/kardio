---
phase: 02-http-routing-and-channels
plan: 22
subsystem: http
tags: [realtime, websocket, poller, partial-write, wouldblock, fd-reuse, zero-cap, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-16
    provides: "Poll-based Live realtime multiplexer (rt_live_poll_loop, rt_io_flush), RealtimeFrameDecoder caps, rt_append_outbound zero-guard"
provides:
  - "rt_io_flush loops Net.send_from from a per-connection outbound_offset: partial writes keep the exact unsent suffix, WouldBlock/EINTR waits writable (zero-byte sends stop like backpressure), only genuine I/O errors close with IoError"
  - "Pure rt_poll_reconcile(registered, targets) -> Register/Modify/Deregister applied in rt_live_poll_loop via std.sys.Poll register/modify/deregister; closed fds deregister and fd reuse starts with a fresh Register"
  - "WebSocket decoder zero-cap contract: max_frame_bytes/max_message_bytes = 0 means unbounded at the frame-decode, incomplete-buffer, and fragmented/single message checks; positive-cap enforcement unchanged"
affects: [02-28, 02-30]

actuals:
  tokens: 8518
  tasks: 3
  commits: 6
  plan_head_before: 5abb3ba22298e7337fc3557ddab128050f85513a
  plan_head_after: 93dfde46afb484cdd20868bdae30589af19060c8

tech-stack:
  added: []
  patterns:
    - "Offset-tracked flush: peek the unsent suffix, loop send_from(f, tx, offset) advancing by the returned count, trim the sent prefix once after the loop (bytes appended mid-flush stay queued after the offset)"
    - "No silent drops under backpressure: transient WouldBlock/EINTR and zero-byte sends stop the loop and keep the suffix; only classified genuine errors close the connection"
    - "Pure poller reconcile: registration identity is fd + write-interest only; Deregister closed, Modify on interest change (grow or shrink), Register new/reused — failed calls leave bookkeeping retryable next iteration"
    - "Zero-cap helper contract: rt_cap_exceeded/rt_projected_exceeds/rt_frame_cap encode cap 0 = unbounded (D-19) at every decoder site, mirroring rt_append_outbound's queue guard"

key-files:
  created: []
  modified:
    - src/http/realtime.blood
    - src/http/realtime_tests.blood

key-decisions:
  - "Flush keeps outbound_offset on RealtimeConn instead of take-and-requeue: rt_peek_outbound_inner clones the unsent suffix for sending, rt_advance_outbound_inner advances/drains by the accepted total, and take_outbound/archive/append-cap/snapshot all operate on the unsent suffix (offset 0 in Memory layer = unchanged semantics)"
  - "Send classification lives in rt_send_attempt_of/rt_io_error_is_would_block: std.sys.IoKind.WouldBlock (EAGAIN/EWOULDBLOCK/WSAEWOULDBLOCK in Blood 0.0.24) and EINTR (per the 0.0.24 kqueue_server example) retry when writable; BrokenPipe and everything else fail closed"
  - "Poll apply uses std.sys.Poll.modify directly (exists in Blood 0.0.24 std.sig) — no deregister+register fallback; a failed modify drops the bookkeeping entry so the next iteration re-registers, a failed register stays unrecorded, and a failed deregister keeps the entry for retry"
  - "Decoder zero-cap mapping passes literals through config unchanged (limits mapping owned by 02-28); the decoder layer now interprets 0 as unbounded via rt_frame_cap (u64::MAX for pkg/http) and guarded comparisons, so 02-28's table can assert the semantics"

patterns-established:
  - "Unsent bytes are never silently dropped on partial writes, and transient backpressure never closes a connection (CR-01 closed)"
  - "A closed connection's fd never stays registered; a reused fd number never inherits the previous connection's interest (WR-12 closed)"

requirements-completed: [RT-02, RT-03, HTTP-10]

coverage:
  - id: D1
    description: "Live flush preserves unsent suffix on partial writes; WouldBlock waits writable; genuine errors close"
    requirement: "RT-02"
    verification:
      - kind: unit
        ref: "src/http/realtime_tests.blood#flush partial send keeps unsent suffix and WouldBlock waits writable"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#flush chunks across retries deliver bytes exactly once in order"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#flush genuine io error closes connection"
        status: pass
    human_judgment: false
  - id: D2
    description: "Poller deregisters closed fds, modifies on write-interest change, fd reuse registers fresh"
    requirement: "RT-03"
    verification:
      - kind: unit
        ref: "src/http/realtime_tests.blood#poll reconcile deregisters closed fd exactly once"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#poll reconcile modifies interest when want_write changes both ways"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#poll reconcile fd reuse registers fresh after deregister"
        status: pass
    human_judgment: false
  - id: D3
    description: "WS decoder frame/message cap 0 means unbounded; positive caps unchanged at-cap/cap+1"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/realtime_tests.blood#decoder zero cap message accepts fragmented oversized message"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#decoder zero cap frame accepts oversized frame and incomplete header"
        status: pass
      - kind: unit
        ref: "src/http/realtime_tests.blood#decoder positive caps unchanged at-cap accepted cap-plus-one rejected"
        status: pass
    human_judgment: false

duration: 4 min
completed: 2026-12-27
status: complete
commits: 6
plan_head_before: 5abb3ba22298e7337fc3557ddab128050f85513a
plan_head_after: 93dfde46afb484cdd20868bdae30589af19060c8
---

# Phase 2 Plan 22: Realtime Flush/Poll Correctness (CR-01 + WR-12, WS Zero-Cap) Summary

**Live WebSocket flush now loops from a per-connection sent offset with WouldBlock discrimination so partial writes never drop bytes, the poller deregisters closed fds and modifies write-interest (fd-reuse safe), and decoder cap 0 means unbounded.**

## Performance

- **Duration:** 4 min
- **Started:** 2026-12-27T16:53:02Z
- **Completed:** 2026-12-27T16:57:04Z
- **Tasks:** 3
- **Files modified:** 2

## Accomplishments
- CR-01 closed: `rt_io_flush` peeks the unsent suffix and loops `std.sys.Net.send_from(f, tx, offset)` advancing by each returned count; `RealtimeConn.outbound_offset` records accepted bytes across flushes (reset on drain/take); partial writes keep exactly the unsent suffix in order with no duplication. `std.sys.IoKind.WouldBlock` (EAGAIN/EWOULDBLOCK in Blood 0.0.24) and zero-byte sends stop the loop and wait for writable; only genuine `IoError`s close with the IoError reason.
- WR-12 closed: pure `rt_poll_reconcile` computes Register/Modify/Deregister from the current snapshot each poll iteration; `rt_live_poll_loop` applies them via `std.sys.Poll.register/modify/deregister` (all present in 0.0.24, cited in code). Closed fds deregister exactly once, write-interest changes modify in both directions, and a reused fd gets a fresh Register — the old register-only `registered.contains` block is gone.
- WR-02 (WS part) closed: decoder frame/message cap `0` is unbounded at every site — `pkg/http` frame decode (`rt_frame_cap` → `u64::MAX`), the incomplete-buffer guard, and the fragmented/single message checks (`rt_cap_exceeded`/`rt_projected_exceeds`, D-19 zero contract). Positive-cap enforcement is byte-identical (at-cap accepted, cap+1 rejected with 1009).
- Offset plumbing keeps older paths exact: `take_outbound` returns the unsent suffix and resets offset, cleanup archives only the unsent suffix, the queue cap counts unsent bytes, and snapshot `want_write` reflects unsent bytes. Memory-layer behavior (offset always 0) is unchanged.

## Task Commits

Each task was executed test-first (RED test commit → GREEN fix commit):

1. **Task 1 (tracer): End-to-end partial-write path — unsent suffix survives, WouldBlock waits writable**
   - `3643e62` test(02-22): add failing partial-write and WouldBlock flush tests
   - `47eb0f7` fix(02-22): preserve unsent suffix on partial writes, wait on WouldBlock
2. **Task 2: Poller reconcile — deregister closed fds, modify on write-interest change, fd-reuse safe**
   - `179f5b4` test(02-22): add failing poll reconcile and fd-reuse tests
   - `4641b69` fix(02-22): deregister closed fds and modify poll interest on change
3. **Task 3: WebSocket decoder zero-cap guards (0 = unbounded) for frame/message caps**
   - `0f4b01c` test(02-22): add failing zero-cap decoder tests
   - `93dfde4` fix(02-22): treat WS frame/message cap zero as unbounded in decoder

**Plan metadata:** recorded in git log as `docs(02-22): complete realtime flush/poll correctness plan`

_Note: TDD tasks have multiple commits (test → fix). Tracer gate: after Task 1 GREEN, the tracer verify was re-run end-to-end (realtime tests 19/19, `blood check` ok, lint 0) before expanding — automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized._

## Files Created/Modified
- `src/http/realtime.blood` — `RealtimeConn.outbound_offset` + suffix plumbing in append/take/archive/snapshot; `rt_outbound_after_send`, `rt_io_error_is_would_block`, `rt_send_attempt_of`, `rt_flush_advance`, `rt_peek_outbound_inner`, `rt_advance_outbound_inner`; rewritten offset-loop `rt_io_flush`; `RtRegisteredFd`/`RtPollAction`/`rt_poll_reconcile`/`rt_poll_interest` and its application in `rt_live_poll_loop`; decoder zero-cap helpers `rt_cap_exceeded`/`rt_projected_exceeds`/`rt_frame_cap` at all cap sites; zero-contract comment on `realtime_config_from_limits`.
- `src/http/realtime_tests.blood` — 9 regression tests: partial-send suffix + WouldBlock classification + zero-send + clamp, chunked exactly-once delivery, genuine-error close; reconcile deregister/modify-both-ways/fd-reuse; zero-cap fragmented message, zero-cap frame + incomplete header, positive-cap boundary pin.

## Decisions Made
- **Offset-kept flush, not take-and-requeue.** Flush sends from a peeked suffix clone and records the accepted total via `rt_advance_outbound_inner`; bytes appended mid-flush remain queued after the offset, so ordering holds without front-requeue churn.
- **EINTR retries like WouldBlock.** `rt_send_attempt_of` follows the Blood 0.0.24 `kqueue_server` example (`Other{EINTR}` → Blocked); `rt_io_error_is_would_block` stays strictly `IoKind.WouldBlock` per its name/docs.
- **`Poll.modify` used directly.** It exists in Blood 0.0.24 (`std.sys.Poll.modify` in std.sig), so the plan's deregister+register fallback was unnecessary. Failed modify drops the entry (next iteration re-registers); failed register stays unrecorded; failed deregister keeps the entry for retry.
- **Zero-cap interpretation lives in the decoder layer only.** Config mapping still passes `0` literally (02-28 owns `to_ws_limits`); `rt_frame_cap` maps `0` → `u64::MAX` for `pkg/http`, and message checks short-circuit on `cap > 0u64` before any projected-size addition.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] EINTR classified as retryable alongside WouldBlock**
- **Found during:** Task 1
- **Issue:** A send interrupted by a signal returns `IoKind.Other{EINTR}` on Linux; treating it as fatal would close healthy connections under exactly the transient conditions CR-01 targets.
- **Fix:** `rt_send_attempt_of` maps `Other{code == std.os.EINTR}` to Blocked, citing the Blood 0.0.24 `kqueue_server` example's `step_of` precedent.
- **Files modified:** src/http/realtime.blood
- **Verification:** `flush genuine io error closes connection` (BrokenPipe → Failed) and WouldBlock tests pass; full suite 551/551.
- **Committed in:** `47eb0f7` (Task 1 GREEN)

**2. [Rule 2 - Missing Critical] Suffix plumbing in take/archive/append/snapshot paths**
- **Found during:** Task 1
- **Issue:** Adding `outbound_offset` without updating its readers would resurrect already-sent bytes via `take_outbound`/archived outbound, over-count the queue cap by sent bytes, and keep `want_write` true after a full drain.
- **Fix:** `rt_take_outbound_inner` returns the unsent suffix and resets offset; cleanup archives only the unsent suffix; `rt_append_outbound` caps on unsent bytes; `rt_poll_snapshot`'s `want_write` uses unsent length. Memory layer (offset 0) behavior is unchanged.
- **Files modified:** src/http/realtime.blood
- **Verification:** all 16 pre-existing realtime runtime tests pass unchanged (25/25 file run, 551/551 full suite).
- **Committed in:** `47eb0f7` (Task 1 GREEN)

---

**Total deviations:** 2 auto-fixed (Rule 2 ×2)
**Impact on plan:** Both complete the plan's must-have truths (transient-vs-genuine discrimination; per-connection offset bookkeeping). No scope creep beyond the two plan files.

## Issues Encountered
- New Task 1 tests initially produced 4 `needless_clone` lint advice findings (`bytes.clone()` into borrow params); removed the clones in the Task 1 GREEN commit — final lint count 0.
- RED commits for Tasks 1–2 included minimal signature stubs in `realtime.blood` returning pre-fix behavior (drop-all suffix / false WouldBlock / no-op reconcile), so `blood test` compiled and the new tests failed on their planned assertions instead of a load error. Task 3 RED was test-only against the existing decoder.
- TDD evidence classifier (`gsd_run check tdd-red-evidence`) returns `INVALID_RED/invalid_record` for Blood `--json` reports (unsupported format — verified on Task 1 evidence). RED was instead proven semantically per task (exact target tests failing on planned assertions, zero refused, all pre-existing tests passing) and recorded under `.gsd/tdd-evidence/02-22/` (gitignored). See TDD Gate Compliance below.
- Authentication gates: none occurred.

## TDD Gate Compliance

| Task | RED commit | GREEN commit | RED evidence (semantic) |
|------|-----------|-------------|-------------------------|
| 1 | `3643e62` test(02-22) | `47eb0f7` fix(02-22) | exit 1, passed=16 failed=3 refused=0 — exactly the 3 new flush tests (suffix dropped, WouldBlock misclassified) |
| 2 | `179f5b4` test(02-22) | `4641b69` fix(02-22) | exit 1, passed=19 failed=3 refused=0 — exactly the 3 new reconcile tests (stub returned no actions) |
| 3 | `0f4b01c` test(02-22) | `93dfde4` fix(02-22) | exit 1, passed=23 failed=2 refused=0 — the 2 zero-cap tests (0 treated as literal cap); positive-cap pin already passed |

No REFACTOR commits (no cleanup beyond the lint fix folded into Task 1 GREEN). Each GREEN follows its RED in ancestry. Machine classifier limitation (Blood JSON unsupported) is disclosed above; semantic RED assessment: every RED run executed the target tests and failed on the planned assertions for the intended reason, with no compile/load/fixture faults.

## Verification

| Command | Exit | Result |
|---------|------|--------|
| `blood test --json src/http/realtime_tests.blood` (each task GREEN + final) | 0 | ok:true, picked 25, passed 25, failed 0, refused 0 |
| `blood test --engine vm --json src/http/realtime_scope_tests.blood` (Task 2 + final) | 0 | ok:true, picked 4, passed 4 |
| `blood check && blood test && blood lint --json` (final full gate) | 0 | check ok; picked 551 passed 551 failed 0; lint `{"count":0,...}` |
| `grep -n "send_from" src/http/realtime.blood` | — | flush call uses running `offset` variable, returned count drives `rt_flush_advance` |
| `grep -n "rt_poll_reconcile" src/http/realtime.blood` | — | definition + use in `rt_live_poll_loop`; `registered.contains` register-only block absent |
| `grep -n "max_message_bytes" src/http/realtime.blood` | — | all decoder comparisons via `rt_cap_exceeded`/`rt_projected_exceeds` (cap `0` = unbounded, D-19 comment) |
| `node scripts/check-presentation.mjs origin/main` | 0 | 0 errors, 0 warnings — Docs-Impact: none (SPEC already documents this socket/zero-cap behavior; the fix makes code match it). Phase presentation gate remains owned by plan 02-30. |

## Known Stubs
None — stub scan (TODO/FIXME/placeholder/empty-value patterns) over the realized diff is clean; all new helpers are wired into the Live flush/poller/decoder paths and exercised by tests.

## Threat Flags
None — no new network endpoints, auth paths, or logging; the only surface changes are the internal flush offset loop, poller bookkeeping, and decoder cap guards, covered by threats T-02-101/T-02-102. No new packages (T-02-SC respected; Blood 0.0.24 `std.sys.Poll`/`Net` APIs only).

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Gap 02-16 T2 (CR-01 + WR-12) is closed at HEAD with hermetic regression tests; the WS zero-cap decoder semantics are in place for plan 02-28's limits table to assert. Requirements marking stays with the verifier (`gap_closure: true` — ready-ids gate returns none for this plan).
- Ready for the remaining Phase 2 gap-closure plans (02-23..02-30); 02-30 still owns live-socket manual verification and the phase docs/presentation gate.
- Note for readers of `RealtimeRuntime.Live.take_outbound`: it still returns the taken suffix to its caller and then flushes any newly queued bytes — pre-existing semantics, unchanged by this plan (the poll loop owns socket flushing).

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Files exist: `src/http/realtime.blood`, `src/http/realtime_tests.blood`, `02-22-SUMMARY.md` — FOUND.
- Commits exist as ancestors of HEAD: `3643e62`, `47eb0f7`, `179f5b4`, `4641b69`, `0f4b01c`, `93dfde4` — FOUND (6 measured from the plan ledger, matching SUMMARY `commits: 6`).
