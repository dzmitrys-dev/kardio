---
phase: 02-http-routing-and-channels
plan: 21
subsystem: http
tags: [session, revocation, rotation, cookie-denylist, response-boundary, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-11
    provides: "kardio.SessionStore (Memory + Cookie layers), Session handle rotate/revoke, session_apply_boundary, cookie_deny denylist"
provides:
  - "Rotate-then-revoke invalidates both the pre-rotation and current session ids in SessionStore.Memory (entry removal after expiry pruning) and SessionStore.Cookie (denied jtis)"
  - "Pending Session.revoke applied at the response boundary on 5xx replies (clear-cookie header attached) and Abort outcomes (applied server-side) via the new SessionStore.is_revoked query; non-revoked 5xx/Abort drafts keep discard/no-cookie semantics"
  - "cookie_deny is total: on a full 1024-entry denylist it deterministically evicts the smallest expires_ns entry (tie: lowest index) and always records the new denial — no fail-open revocation"
  - "Stale-draft hardening: a loaded draft whose entry/jti was already rotated away or revoked by another draft cannot resurrect the session at finish; rotation retains the first superseded id within a request"
affects: [02-30]

actuals:
  tokens: 9198
  tasks: 3
  commits: 6
  plan_head_before: 427276ec9f3713079f26e6b0638fe247220c469d
  plan_head_after: b52b3662f9de34941cb5de817f8493138ba56de3

tech-stack:
  added: []
  patterns:
    - "Fail-closed revocation: a requested revoke is applied through finish() even when the outcome is 5xx/Abort; only the clear-cookie carrier differs (attached on 5xx Reply, discarded on Abort)"
    - "Bounded denylist with deterministic eviction: prune expired, raise-on-duplicate, evict smallest expires_ns (tie lowest index), then record — never silently drop a revocation"
    - "Stale-draft finish guard: loaded drafts verify their entry/jti still exists (memory entry present / cookie jtis not denied) before committing"

key-files:
  created: []
  modified:
    - src/http/session.blood
    - src/http/session_tests.blood

key-decisions:
  - "Pending revoke on 5xx attaches the clear-cookie header finish() returns; on Abort it is applied server-side with no carrier — non-revoked 5xx/Abort keep byte-for-byte close/discard behavior"
  - "Boundary reuses finish() behind a new SessionStore.is_revoked query instead of a shared priv helper across both stores (the two layers have distinct Mutex state types; finish() is the shared revoked-application path)"
  - "Rotation keeps the first superseded id/jti in a request (later rotates do not overwrite old_id), so finish always invalidates the originally stored entry"
  - "cookie_deny stays capped at SESSION_COOKIE_MAX_DENIED (1024) and becomes total: eviction of the earliest-expiring entry replaces the silent false"

patterns-established:
  - "Revocation is never silently dropped: not on rotate-then-revoke, not on 5xx/Abort, not on a full denylist"

requirements-completed: [HTTP-09]

coverage:
  - id: D1
    description: "Rotate-then-revoke invalidates old and current ids in both session stores; stale drafts cannot resurrect revoked ids"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/session_tests.blood#session rotate then revoke memory store invalidates old and current ids"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session rotate then revoke cookie store invalidates old and current ids"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session revoke then rotate stale draft cannot resurrect revoked ids"
        status: pass
    human_judgment: false
  - id: D2
    description: "Pending revoke is applied on 5xx and Abort outcomes; non-revoked 5xx/Abort discard semantics unchanged"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/session_tests.blood#session revoke then 5xx boundary persists revocation memory store"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session revoke then abort boundary persists revocation memory store"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session revoke then 5xx boundary persists revocation cookie store"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session boundary applies pending revoke on 5xx and abort outcomes directly"
        status: pass
    human_judgment: false
  - id: D3
    description: "Full cookie denylist deterministically evicts the earliest-expiring entry and records the new denial (no fail-open)"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/session_tests.blood#session cookie denylist full evicts earliest expiry deterministically"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session cookie deny on full denylist evicts smallest expiry and duplicate raises expiry"
        status: pass
    human_judgment: false

duration: 8 min
completed: 2026-12-27
status: complete
commits: 6
plan_head_before: 427276ec9f3713079f26e6b0638fe247220c469d
plan_head_after: b52b3662f9de34941cb5de817f8493138ba56de3
---

# Phase 2 Plan 21: Session Revocation Fail-Closed (CR-02 + WR-14) Summary

**Rotate-then-revoke now kills both session ids in memory and cookie stores, pending revocations survive 5xx/Abort at the response boundary, and a full cookie denylist evicts its earliest-expiring entry instead of silently failing open.**

## Performance

- **Duration:** 8 min
- **Started:** 2026-12-27T16:42:53Z
- **Completed:** 2026-12-27T16:50:46Z
- **Tasks:** 3
- **Files modified:** 2

## Accomplishments
- CR-02 closed: `memory_finish` revoked branch prunes expired entries and removes both `draft.session_id` and `draft.old_id` entries; `cookie_finish` revoked branch denies both the current and pre-rotation jtis. Same-request rotate→revoke (sign-out right after rotation) no longer leaves the old id valid in either store.
- WR-14 (boundary) closed: `session_apply_boundary` checks the new `SessionStore.is_revoked` query on 5xx Reply and Abort arms; a pending revocation is applied via `finish()` (clear-cookie attached on 5xx, server-side on Abort) while non-revoked drafts keep the existing `close` discard with no cookie.
- WR-14 (denylist) closed: `cookie_deny` no longer returns `false` on a full list — after pruning and the duplicate scan it evicts the smallest `expires_ns` entry (tie: lowest index) and records the new denial; cap stays 1024.
- Concurrency probe resolved explicitly: revoke-then-rotate on one draft stays revoked, and a stale draft (rotated or not) finishing after another draft's revocation cannot resurrect the session in either store.

## Task Commits

Each task was executed test-first (RED test commit → GREEN fix commit):

1. **Task 1 (tracer): End-to-end rotate-then-revoke repro — both stores invalidate old and current IDs**
   - `e2afda4` test(02-21): add failing rotate-then-revoke regression tests
   - `6a4cde6` fix(02-21): invalidate old session id on rotate-then-revoke
2. **Task 2: Apply pending revoke on 5xx/Abort at the response boundary**
   - `43e87b8` test(02-21): add failing revoke-on-5xx/abort boundary tests
   - `d1ef7f6` fix(02-21): apply pending session revoke on 5xx and abort
3. **Task 3: Fail-closed deterministic eviction when cookie denylist is full**
   - `5118c1d` test(02-21): add failing full-denylist eviction tests
   - `b52b366` fix(02-21): evict earliest-expiry entry when cookie denylist is full

**Plan metadata:** recorded in git log as `docs(02-21): complete session revocation fail-closed plan`

_Note: TDD tasks have multiple commits (test → fix). Tracer gate: after Task 1 GREEN, the tracer verify was re-run end-to-end (session tests 23/23, `blood check` ok, lint 0) before expanding — automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized._

## Files Created/Modified
- `src/http/session.blood` — revoked-branch old_id invalidation in both stores; first-superseded-id retention in `memory_rotate`/`cookie_rotate`; stale-draft finish guards; `SessionStore.is_revoked` service op + `Session.is_revoked` wrapper + both layer impls; boundary 5xx/Abort pending-revoke application; total `cookie_deny` with earliest-expiry eviction and updated doc comment.
- `src/http/session_tests.blood` — 9 regression tests: rotate-then-revoke (memory, cookie), revoke-then-rotate stale draft (both stores + same-draft order swap), revoke-then-5xx (memory, cookie), revoke-then-Abort (memory pub/cookie), direct `session_apply_boundary` outcomes incl. non-revoked discard pins, full-denylist public fill/eviction, direct `cookie_deny` eviction-order/duplicate test; new `st_rotate_revoke_boom`/`st_rotate_revoke_abort`/`st_abort_plain` handlers and routes 27–30.

## Decisions Made
- **5xx revoked draft attaches the clear cookie.** `finish()` on a revoked draft returns the Max-Age=0 header; on a 5xx Reply the boundary attaches it so the client jar clears too, while Abort (no carrier) applies server-side only. Non-revoked 5xx/Abort behavior is byte-for-byte unchanged (`SessionStore.close`, no Set-Cookie) — pinned by tests.
- **`is_revoked` + `finish()` instead of a shared priv helper.** The plan sketched `session_apply_revoked_draft` shared by both finishes and the boundary; the two stores hold distinct Mutex state types behind one service, so the shared path is the service itself: boundary queries `is_revoked` and reuses each layer's `finish()` revoked branch (which now invalidates old+current ids). No session ids/tokens are logged anywhere in the new code.
- **Rotation retains the first superseded id.** Without this, a second `rotate()` in one request overwrote `old_id` with the never-stored intermediate id, losing the stored entry/jti that finish must invalidate (pre-existing leak, made visible by the stale guard below).
- **Denylist cap unchanged (1024)**; eviction is by smallest `expires_ns` with lowest-index tie-break, looping until there is room.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Stale rotated draft could resurrect a revoked session under a fresh id**
- **Found during:** Task 1 (tracer behavior Test 3 / must-have truth 4)
- **Issue:** A stale draft opened before another draft revoked the session could `rotate()` + `finish()` and mint a brand-new stored entry / sealed cookie carrying the stale data (memory pushed a new entry; cookie sealed a fresh jti), resurrecting the revoked session even though the revoked id itself stayed invalid.
- **Fix:** Fail-closed finish guards — memory: a loaded+rotated draft whose `old_id` entry is no longer present (rotated away/revoked/expired by another draft) returns no cookie and stores nothing; cookie: a loaded draft whose current or superseded jti is already denied returns no cookie. Combined with retaining the first superseded id on repeated rotation so legitimate double-rotate still invalidates the stored entry.
- **Files modified:** src/http/session.blood
- **Verification:** `session revoke then rotate stale draft cannot resurrect revoked ids` (memory + cookie) passes; pre-existing stale-draft and rotation-alone tests stay green (23/23 file run).
- **Committed in:** `6a4cde6` (Task 1 GREEN)

**2. [Rule 2 - Missing critical] `Session.is_revoked` wrapper for service-op symmetry**
- **Found during:** Task 2
- **Issue:** Adding the `SessionStore.is_revoked` service op without the `Session.*` handle wrapper would leave the new query unreachable through the explicit-handle surface every other op exposes.
- **Fix:** Added `pub fn Session.is_revoked(s) -> bool needs { SessionStore }` delegating to the service op, next to `Session.revoke`.
- **Files modified:** src/http/session.blood
- **Verification:** `blood check` ok; full suite green.
- **Committed in:** `d1ef7f6` (Task 2 GREEN)

---

**Total deviations:** 2 auto-fixed (1 Rule 1 bug, 1 Rule 2 missing-critical)
**Impact on plan:** Both directly serve the plan's must-have truths (stale-draft non-resurrection is truth 4; the wrapper completes the new service op). No scope creep beyond the two plan files.

## Issues Encountered
- New Task 2 tests initially produced 4 `needless_clone` lint advice findings (`st_cookie_request(cookie.clone())`); removed the clones in the Task 2 GREEN commit — final lint count 0.
- The direct `cookie_deny` test first hit a linear-value refusal (`Mutex` state must be consumed); fixed by consuming via `std.sync.Mutex.into_inner` + destructure at test end, before the RED commit.
- TDD evidence classifier (`gsd_run check tdd-red-evidence`) returns `INVALID_RED/invalid_record` for Blood `--json` reports (unsupported format — supported adapters are TAP/JUnit/go/swift/unittest). RED was instead proven semantically per task (exact target tests failing on planned assertions, zero refused, all pre-existing tests passing) and recorded under `.gsd/tdd-evidence/02-21/` (gitignored). See TDD Gate Compliance below.
- Authentication gates: none occurred.

## TDD Gate Compliance

| Task | RED commit | GREEN commit | RED evidence (semantic) |
|------|-----------|-------------|-------------------------|
| 1 | `e2afda4` test(02-21) | `6a4cde6` fix(02-21) | exit 1, passed=20 failed=3 — exactly the 3 new tests, assert failures on old-id acceptance/stale resurrection |
| 2 | `43e87b8` test(02-21) | `d1ef7f6` fix(02-21) | exit 1, passed=23 failed=4 — exactly the 4 new boundary tests (revoke discarded, active_count stays 1) |
| 3 | `5118c1d` test(02-21) | `b52b366` fix(02-21) | exit 1, passed=27 failed=2 refused=0 — both full-denylist tests (new denial silently dropped) |

No REFACTOR commits (no cleanup beyond the lint fix folded into Task 2 GREEN). Each GREEN follows its RED in ancestry. Machine classifier limitation (Blood JSON unsupported) is disclosed above; semantic RED assessment: every RED run executed the target tests and failed on the planned assertions for the intended reason, with no compile/load/fixture faults.

## Verification

| Command | Exit | Result |
|---------|------|--------|
| `blood test --json src/http/session_tests.blood` (Task 1 GREEN) | 0 | ok:true, picked 23, passed 23, failed 0 |
| `blood test --json src/http/session_tests.blood src/http/csrf_tests.blood` (Task 2 GREEN + final) | 0 | ok:true, picked 37, passed 37, failed 0 |
| `blood check && blood test && blood lint --json` (Tasks 2–3 GREEN) | 0 | check ok; picked 542 passed 542 failed 0; lint `{"count":0,...}` |
| `node scripts/check-presentation.mjs origin/main` | 0 | 0 errors, 0 warnings — Docs-Impact: none (SPEC already specifies this revocation behavior; the fix makes code match it). Phase presentation gate remains owned by plan 02-30. |
| `grep -c "draft.old_id" src/http/session.blood` | — | 7 (> HEAD's 2), incl. both revoked branches |
| cookie_deny region scan | — | `SESSION_COOKIE_MAX_DENIED` referenced, min-`expires_ns` eviction scan before push, no `return false` remains |

## Known Stubs
None — stub scan (TODO/FIXME/placeholder/empty-value patterns) over the realized diff is clean; all new code paths are wired to the SessionStore service ops and exercised by tests.

## Threat Flags
None — no new network endpoints, auth paths, or logging of session ids/tokens; the only surface change is the internal `SessionStore.is_revoked` query op, covered by threat T-02-100. No new packages (T-02-SC respected).

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Gap 02-11 T3 (CR-02 + WR-14) is closed at HEAD with regression tests; HTTP-09 requirements marking stays with the verifier (`gap_closure: true` — ready-ids gate returns none for this plan).
- Ready for the remaining Phase 2 gap-closure plans (02-22..02-30); 02-30 still owns the phase docs/presentation gate.
- Note for readers of `src/http/exchange.blood`: its step-5 comment still summarizes the boundary as "5xx/Abort discard the draft without a cookie" — the canonical rule now lives in the `session_apply_boundary` doc comment (pending revoke is applied). Left untouched per this plan's two-file scope.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Files exist: `src/http/session.blood`, `src/http/session_tests.blood`, `02-21-SUMMARY.md` — FOUND.
- Commits exist as ancestors of HEAD: `e2afda4`, `6a4cde6`, `43e87b8`, `d1ef7f6`, `5118c1d`, `b52b366` — FOUND (6 measured from the plan ledger, matching SUMMARY `commits: 6`).
