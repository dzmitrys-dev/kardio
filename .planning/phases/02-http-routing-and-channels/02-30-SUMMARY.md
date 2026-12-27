---
phase: 02-http-routing-and-channels
plan: 30
subsystem: http
tags: [gap-closure, phase-gate, docs-reconciliation, presentation-gate, live-smoke, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-21
    provides: "session rotate-then-revoke fail-closed"
  - phase: 02-http-routing-and-channels
    plan: 02-22
    provides: "realtime flush/poll correctness + WS zero-cap"
  - phase: 02-http-routing-and-channels
    plan: 02-23
    provides: "generated channel disconnect restore on fatal handle_event failure"
  - phase: 02-http-routing-and-channels
    plan: 02-24
    provides: "health_details_token wiring into generated server Health.Custom"
  - phase: 02-http-routing-and-channels
    plan: 02-25
    provides: "group-root trailing-slash normalization (WR-17)"
  - phase: 02-http-routing-and-channels
    plan: 02-26
    provides: "cross-kind effective-GET duplicate-route rejection (WR-10)"
  - phase: 02-http-routing-and-channels
    plan: 02-27
    provides: "shard-qualified SSE stream keys (CR-03)"
  - phase: 02-http-routing-and-channels
    plan: 02-28
    provides: "zero-meaning contract + explicit buffer cap (WR-02/WR-03)"
  - phase: 02-http-routing-and-channels
    plan: 02-29
    provides: "process-unique worker spool token (WR-04)"
provides:
  - "Phase-gate re-verification that all 9 VERIFICATION gaps[] truths are green at HEAD (repo gate, verify_app fixture, demo shop, copied-quickstart group-root repro exit 0)"
  - "Docs/presentation reconciliation for the 02-21..02-29 fixes with COVERAGE.md no-external-API declaration"
  - "Auditable disposition ledgers with no silent drops: BODY-WR warnings, 46-item specless-probe ledger (9 authored + 37 unresolved), untouched requirements, assumption-delta decision"
  - "02-07 T1 behavior_unverified dispositioned by recorded manual live-smoke evidence: live bind/SO_REUSEPORT/Unix/PoolTasks/drain-deadline verified live; externally-visible ready-503 flip NOT observed (recorded as deviation for verifier/human follow-up)"
affects: [02-verification]

actuals:
  tokens: 3815
  tasks: 3
  commits: 1
  plan_head_before: 33004a94bb1e94c432e83b2a57e2a43057d66cab
  plan_head_after: 3a8b8f66cadcd982fa424a12d81a95f31a900017

tech-stack:
  added: []
  patterns:
    - "Gap-closure gate pattern: verification-only tracer + docs reconciliation + blocking-human manual checkpoint for OS-level behavior that hermetic tests cannot cover (no ports/network in the default provide prelude)"
    - "No silent drops: every body warning and probe item gets an explicit ledger row in SUMMARY; unclassified/unresolved rows stay unresolved"

key-files:
  created:
    - .planning/phases/02-http-routing-and-channels/COVERAGE.md
  modified:
    - docs/IMPLEMENTATION-NOTES.md
    - docs/SPEC.md
    - CHANGELOG.md
    - templates/SKILLS.md
    - src/cli/templates.blood

key-decisions:
  - "02-07 T1 disposition: live bind/SO_REUSEPORT/Unix/PoolTasks/drain-deadline verified live by manual smoke; the plan-expected externally-visible /health/ready 503 flip during drain was NOT observed by any probe (listeners close at drain start) — recorded as a deviation for verifier/human follow-up, not upgraded to a pass claim"
  - "Assumption-delta scan detected:true on the word 'second' is a false positive (DX-01 'no second copy' sentence); no contract change, no assumption_delta_decision block added"
  - "Requirements stay with the verifier: this is a gap_closure plan, so requirements.ready-ids returns none (#6698) and no requirements are marked complete by the executor (same pattern as 02-21..02-29)"
  - "SPEC.md staged as partial hunks only (index patch); the concurrent session's unstaged linq SPEC hunks were left byte-identical and unstaged"

patterns-established:
  - "Manual live-smoke evidence is recorded verbatim (commands, exit codes, counts, elapsed) including deviations, never edited into a pass"

requirements-completed: [HTTP-01, HTTP-02, HTTP-07, HTTP-09, HTTP-10, HTTP-13, HEALTH-01, RT-01, RT-02, RT-03, DX-01, DOCS-01]

coverage:
  - id: D1
    description: "All 9 VERIFICATION gaps[] truths re-verified green at HEAD: repo gate (check/test/lint-0), verify_app fixture, demo shop, and copied-quickstart group-root repro exit 0 with ok:true and 0 diagnostics (WR-17 binary repro closed)"
    requirement: "DOCS-01"
    verification:
      - kind: other
        ref: "blood check && blood test --json && blood lint --json (584 picked / 584 passed / 0 failed / 0 refused; lint count 0) — Task 1 and re-confirmed on resume at HEAD 3a8b8f6"
        status: pass
      - kind: other
        ref: "quickstart group-root repro: kardio-bin check --json exit 0, ok:true, diagnostics [] (repo-root ./kardio-bin pinning HEAD)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Docs/presentation reconciled in the same push for every user-visible fix (health token wiring, zero-limit semantics, trailing-slash rule, cross-kind duplicate rejection); COVERAGE.md no-external-API declaration filed (131 bytes)"
    requirement: "DOCS-01"
    verification:
      - kind: other
        ref: "node scripts/check-presentation.mjs origin/main — final 0 errors / 0 warnings (Task 2, commit 3a8b8f6)"
        status: pass
      - kind: other
        ref: ".planning/phases/02-http-routing-and-channels/COVERAGE.md (131 bytes, contains 'No external API integration')"
        status: pass
    human_judgment: false
  - id: D3
    description: "Live loopback/Unix bind, SO_REUSEPORT per logical core, PoolTasks sizing, and SIGTERM drain deadline verified live; externally-visible /health/ready 503 flip during drain NOT observed (listeners close at drain start) — deviation recorded for verifier/human follow-up"
    requirement: "HTTP-07"
    verification:
      - kind: manual_procedural
        ref: "Live smoke steps 1-6 (/tmp/opencode/phase02-gap-plan/live-smoke-evidence.md): scaffold check ok, server built, /health/live+/health/ready 200 no-store, ss listeners 20 == nproc 20, Unix single socket + curl --unix-socket 200, workers auto=44 vs workers=2=26 threads (delta 18)"
        status: pass
      - kind: manual_procedural
        ref: "Live smoke step 7 SIGTERM drain: drain_start logged; attempt B hit 5000ms deadline (duration_ns=5000060872 timed_out, exit ~5034ms) — but the externally-visible ready-503 flip was NOT observed by any probe in attempts A/B/C"
        status: unknown
    human_judgment: true
    rationale: "OS-level socket/drain behavior cannot be covered by the hermetic default prelude (02-VALIDATION.md manual-only rows; AGENTS.md no ports/network); the 503-flip expectation is contradicted by observed behavior (new conns refused 000 after listener close, keep-alive closed without 503), so a human/verifier must disposition whether listeners closing at drain start satisfies the readiness contract or needs a follow-up fix"

duration: checkpointed multi-session (Tasks 1-2 pre-checkpoint; Task 3 resumed 2026-12-27)
completed: 2026-12-27
status: complete
commits: 1
plan_head_before: 33004a94bb1e94c432e83b2a57e2a43057d66cab
plan_head_after: 3a8b8f66cadcd982fa424a12d81a95f31a900017
---

# Phase 2 Plan 30: Phase Gate, Docs Reconciliation, and Live Smoke Summary

**All 9 Phase 2 VERIFICATION gaps re-verify green at HEAD (584/584 tests, lint 0, group-root quickstart repro exit 0), docs/presentation reconciled in the same push, and 02-07 T1 live OS behavior verified by recorded manual smoke — with the readiness 503-flip during drain explicitly recorded as NOT externally observed.**

## Performance

- **Duration:** checkpointed multi-session (Tasks 1–2 executed before the blocking-human checkpoint; Task 3 resumed and closed 2026-12-27)
- **Started:** 2026-12-27 (pre-checkpoint segment, Tasks 1–2)
- **Completed:** 2026-12-27 (Task 3 resume; quick gate re-confirmed at HEAD `3a8b8f6`)
- **Tasks:** 3
- **Files modified:** 6 (Task 2 docs commit `3a8b8f6`); Task 1 verification-only, Task 3 checkpoint-only

## Accomplishments
- Phase gate green end-to-end at HEAD: repo `blood check` ok, `blood test --json` 584 picked / 584 passed / 0 failed / 0 refused, `blood lint --json` count 0; `tests/fixtures/verify_app` and `site/demo/shop` check/test/lint all exit 0; copied-quickstart group-root repro (`group "/api" { get "/" => index }`) exits 0 with `ok:true` and zero `kardio::route::invalid_pattern` diagnostics — the WR-17 binary repro that failed at verification is closed.
- Docs/presentation true again: zero-limit contract and health-wiring notes corrected where text claimed the broken behavior (code aligned to already-documented contracts where docs were right); CHANGELOG Fixed entries for session revoke, SSE shard isolation, WS flush/disconnect cleanup, health token, zero limits, spool naming, duplicate check, group-root; presentation gate final 0 errors / 0 warnings; `COVERAGE.md` filed (131 bytes, ≤200).
- 02-07 T1 `behavior_unverified` dispositioned with live manual evidence (bind/reuseport/unix/PoolTasks/drain-deadline proven live) and one explicitly recorded deviation: the externally-visible `/health/ready` 503 flip during SIGTERM drain was not observed by any probe — left for verifier/human follow-up, not papered over.

## Task 1 evidence (tracer, verification-only)

Task 1 produced no repo commit (evidence-only); its gate table, folded in from the checkpoint return annex, is:

| Step | Command | Exit | Result |
|------|---------|------|--------|
| 1 | `blood check` | 0 | ok |
| 1 | `blood test --json` | 0 | ok:true, picked 584, passed 584, failed 0, refused 0 |
| 1 | `blood lint --json` | 0 | `{"count":0,...}` |
| 2 | `(cd tests/fixtures/verify_app && blood check && blood test && blood lint --json)` | 0 | all exit 0 |
| 3 | `(cd site/demo/shop && blood check && blood test && blood lint --json)` + `kardio routes --json` sanity | 0 | all exit 0 |
| 4 | quickstart group-root repro: scaffold `shop`, append `group "/api" { get "/" => index }` to `app/routes.blood`, `kardio-bin check --json` | 0 | `{"ok":true,"summary":{"files":19,"errors":0,"warnings":0,"checked_contracts":8},"diagnostics":[]}` — 0 `invalid_pattern` diagnostics (pre-fix: exit 1, invalid route pattern `/api/`) |

9-gap → plan green mapping (each gap truth re-verified by the full-suite gate above, which includes the owning plan's targeted regression tests):

| VERIFICATION gap truth | Owning gap plan | Gate evidence |
|------------------------|-----------------|---------------|
| 02-11 T3 (session rotate/revoke/revoke_all) | 02-21 | full suite green incl. session tests |
| 02-14 T4 (SSE shard-qualified Outcome.Sse/Hub) | 02-27 | full suite green incl. SSE tests |
| 02-16 T2 (poll multiplexer, bounded queues, correct socket I/O) | 02-22 | full suite green incl. realtime tests |
| 02-16 T3 (shard-keyed conn scope cancel; disconnect final state) | 02-23 | full suite green incl. channel adapter tests |
| 02-12 T3 (health_details_token constant-time opt-in) | 02-24 | full suite green incl. health tests |
| 02-13 T1 (single zero-meaning contract) | 02-28 | full suite green incl. limits tests |
| 02-13 T2 (body caps; spool explicit max_bytes; safe names/cleanup) | 02-28 (buffer cap) + 02-29 (spool token) | full suite green incl. upload tests |
| 02-17 T1 (duplicate routes incl. group-prefixed/cross-kind) | 02-26 | full suite green incl. checks tests |
| 02-03 T1 (group blocks nest/accumulate prefixes; group-root) | 02-25 | full suite green + step-4 binary repro exit 0 |

Tracer note: Task 1 is the plan's tracer (verification-only end-to-end slice). Its verify was re-run green before Task 2 expanded (automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized at the tracer gate).

## Task 2 docs disposition (commit `3a8b8f6`)

- `docs/IMPLEMENTATION-NOTES.md` — limitation notes corrected only where now false: health token wiring (generated composition now resolves the token; `Http.run` no longer provides `Health.Memory`), zero-limit contract (caps translate 0 to unbounded, zero timeouts rejected by name, spool needs a positive cap), group-root trailing slash (now normalized).
- `docs/SPEC.md` — zero-limit/deploy statements corrected in scoped hunks only. Staged via index patch: a concurrent session's unstaged SPEC hunks (linq v0.4.1 prose) were left byte-identical and unstaged post-commit — verified on resume (`git diff -- docs/SPEC.md` shows only the other session's linq hunks).
- `CHANGELOG.md` — one Fixed entry per user-visible fix group: session revoke, SSE shard isolation, WS flush, disconnect cleanup, health token, zero limits, spool naming, duplicate check, group-root.
- `templates/SKILLS.md` + `src/cli/templates.blood` — zero-limit contract line corrected in both (SKILLS.md is mirrored byte-for-byte into `templates.blood`; see Deviation 2).
- `site/src/data/status.ts`, `README.md`, `docs/CLI.md`, root `ROADMAP.md` — no change: no claim in these files was made false by 02-21..02-29 (behaviors were documented as working; code was aligned to the docs). Presentation gate confirms.
- Presentation gate: `node scripts/check-presentation.mjs origin/main` — final 0 errors / 0 warnings.
- `COVERAGE.md` — "No external API integration: gap plans fix internal Blood framework code only; no new external API, SDK, or service is integrated." (131 bytes).
- Where the docs were right and code was wrong (zero contract in SPEC/template, health token contract), SUMMARY/commit record this explicitly: fixes align code to already-documented contracts; text was corrected only where text itself claimed the broken behavior (IMPLEMENTATION-NOTES limitation entries).

## Assumption-delta decision

Re-ran `gsd_run query assumption-delta scan` for phase 02. Output verbatim (from `/tmp/opencode/phase02-gap-plan/assumption-scan.json`):

```json
{
  "detected": true,
  "signals": [
    {
      "kind": "pluralization",
      "term": "second",
      "snippet": "…ract from the handler, and `kardio gen` writes no second copy."
    }
  ],
  "terms": {
    "pluralization": [
      "second",
      "alternative",
      "alternate",
      "fallback",
      "also",
      "additional",
      "another",
      "supplementary",
      "alongside",
      "multiple",
      "plural",
      "2nd"
    ],
    "optional": [
      "optional",
      "optionally"
    ],
    "chosen": [
      "chosen",
      "choose",
      "selectable",
      "configurable",
      "parameterized",
      "parameterise",
      "parameterize",
      "parameterise",
      "custom"
    ]
  }
}
```

Decision: **false positive — no `assumption_delta_decision` block added.** The only signal is the word "second" in the pre-existing DX-01 sentence "`kardio gen` writes no second copy" (handler-contract-from-handler, no duplicate signature copy). No contract changed in 02-21..02-30; this plan is defect repair on existing contracts (expected no-change per plan Task 2).

## BODY-WR disposition ledger

Not in VERIFICATION `gaps[]`; these remain open warnings for re-verification. No tasks created, no silent drops:

- WR-01 — telemetry `RequestTraceKey` lacks `shard_id`.
- WR-06 — secret/crypto deploy edge (padded placeholder length gate).
- WR-07 — secret/crypto deploy edge (padded placeholder length gate).
- WR-08 — health `Clock.sleep` blocking reactor in readiness checks.
- WR-11 — assets `q=0` edge.
- WR-18 — assets `If-Match`/`If-Range` edges.
- WR-16 — pending WS upgrade leak when `on_upgrade` never runs.

## SPECLSS-PROBE ledger (46 items, coverage.json)

Authored resolved-explicit into `must_haves` (9 items):

- HTTP-09 concurrency (02-21)
- HTTP-10 boundary + adjacency + empty (02-28 / 02-29)
- DX-01 adjacency + empty (02-25)
- RT-03 concurrency (02-27)
- RT-01 concurrency (02-23)
- HEALTH-01 idempotency (02-24)

Unresolved flagged assumptions (37 items, never auto-resolved; unclassified rows stay unresolved):

- HTTP-01 concurrency; HTTP-02 unclassified; HTTP-03 unclassified; HTTP-04 boundary/precision/concurrency; HTTP-05 adjacency/empty/ordering; HTTP-06 concurrency; HTTP-07 idempotency/concurrency; HTTP-08 adjacency/empty/ordering; HTTP-10 encoding/ordering/precision/concurrency; HTTP-11 unclassified; HTTP-12 unclassified; HTTP-13 adjacency/empty/ordering/concurrency; CRYPTO-01 unclassified; HEALTH-01 concurrency; OBS-01 concurrency; RT-02 concurrency; RT-03 empty/encoding; DOCS-01 empty/encoding/concurrency; DX-01 encoding/ordering; TOOL-01 unclassified.

9 + 37 = 46; equality holds.

## Untouched requirements

Verified by executed plans 02-01..02-20, no gap tasks, not re-litigated (dispositioned here per probe instructions): HTTP-03, HTTP-04, HTTP-05, HTTP-06, HTTP-08, HTTP-11, HTTP-12, CRYPTO-01, OBS-01, TOOL-01. HTTP-01/HTTP-07 live behavior is dispositioned by the Task 3 live smoke below.

## Live smoke (manual)

Provenance: checkpoint:human-verify, gate=blocking-human. The user was presented with options and explicitly selected "Run it for me (Recommended)"; the orchestrator ran plan steps 1–7 itself on 2026-12-27 (HEAD `3a8b8f6`, blood 0.0.24) and recorded evidence verbatim at `/tmp/opencode/phase02-gap-plan/live-smoke-evidence.md`. That file is the primary source for this section; its substance is recorded here:

- **Step 1 — build CLI + scaffold + check:** `blood build kardio.cli.main -o ./kardio-bin` → exit 0, "ok: built kardio.cli.main -> ./kardio-bin"; `./kardio-bin new shop` → exit 0, "Summary: 26 created, 0 updated, 0 skipped"; `package.blood` pins kardio `.Git` rev `3a8b8f6…`; `kardio-bin check --json` → exit 0, ok:true, summary `{files:19, errors:0, warnings:0, checked_contracts:8}`.
- **Step 2 — build server:** `blood build app.generated.main -o ../shop-server` → exit 0, "ok: built app.generated.main -> ../shop-server".
- **Step 3 — loopback bind default** (`bind = "127.0.0.1:4000"` from template `kardio.toml`): `curl -s -i http://127.0.0.1:4000/health/live` → HTTP/1.1 200 OK, `Cache-Control: no-store`, Content-Length 15; `curl -s -i http://127.0.0.1:4000/health/ready` → HTTP/1.1 200 OK, `Cache-Control: no-store`, body `{"status":"ok"}` (status-only, no token configured in the smoke app).
- **Step 4 — SO_REUSEPORT per logical core:** `ss -ltnp | grep :4000` → 20 LISTEN lines, all `127.0.0.1:4000`, same pid, distinct fds; ss_count 20 == nproc 20 (one TCP port, reuseport).
- **Step 5 — Unix socket:** `kardio.toml` bind changed to `unix:/tmp/opencode/phase02-gap-plan/live-smoke/shop.sock` (runtime.blood:65 parse form), server restarted; socket file `srwxrwxr-x 1 dzmitry dzmitry 0 ... shop.sock` (exactly one socket file); `ss -x | grep shop.sock` count 0 (recorded as observed; `ss -x` did not list it in this environment); `curl -s -i --unix-socket .../shop.sock http://localhost/health/live` → HTTP/1.1 200 OK, `Cache-Control: no-store`; server stopped cleanly (drain_stop completed).
- **Step 6 — PoolTasks sizing:** `workers="auto"` → Threads 44 (`/proc/<pid>/status`), ss listeners 20; `workers=2` (kardio.toml edited, same binary, restarted) → `/health/ready` 200, Threads 26, ss listeners still 20; delta 44→26 = −18 = worker pool 20 (auto=nproc) → 2; reactor listeners unchanged.
- **Step 7 — SIGTERM drain (three attempts, recorded exactly):**
  - Attempt A (idle server, curl loop new connections): log `drain_start` → `drain_stop` duration_ns=1073627 outcome=completed (~1ms); loop saw 200s then 000 (connection refused after listener close); no 503 observed; port free after, no lingering server (pgrep hit was the probing shell's own command string).
  - Attempt B (held partial request in-flight): pre-term ready 200; SIGTERM; server exited after elapsed_ms 5034; log `drain_stop` "runtime drain timed out" duration_ns=5000060872 outcome=timed_out (= drain_ms 5000 deadline enforced, then force-close); rapid new-connection loop: 120× 000 (listeners closed at drain start); SERVER_EXITED.
  - Attempt C (persistent keep-alive connection polling `/health/ready` every 50ms + held partial request): ready_codes_sequence 200 ×30 then ERR (connection closed); log `drain_stop` duration_ns=41734712 outcome=completed (~42ms); SERVER_EXITED.
  - **Deviation observed (recorded exactly, not papered over): the plan-expected externally-visible 503 flip on `/health/ready` during drain was NOT observed by any probe** (new connections refused 000 once drain starts; keep-alive connection closed without a 503 response). What IS proven live: SIGTERM triggers `drain_start`, readiness/listener close immediately, in-flight work drains or is force-closed at the 5000ms deadline, process exits cleanly, port is freed, no lingering process.

Disposition for 02-07 T1: **live bind / SO_REUSEPORT / Unix / PoolTasks / drain-deadline verified live; ready-503-flip not externally observed (listeners close at drain start) — verifier/human may follow up** on whether closing listeners at drain start satisfies the readiness contract (02-12 T4 in-process flip) or needs a follow-up fix. This SUMMARY does not claim the 503 flip as passed.

## Task Commits

Each task was committed atomically where it produced repo changes:

1. **Task 1 (tracer): End-to-end phase gate — full suite, fixtures, demo, quickstart group-root repro exit 0** — verification-only, no repo commit (evidence in the Task 1 section above; scratch in `/tmp/opencode/phase02-gap-plan/`).
2. **Task 2 (auto): Docs/presentation reconciliation + COVERAGE declaration + disposition ledgers** — `3a8b8f6` docs(02-30): reconcile presentation for phase 2 gap fixes.
3. **Task 3 (checkpoint:human-verify, gate=blocking-human): Live loopback/Unix/SO_REUSEPORT + PoolTasks + SIGTERM smoke (02-07 T1 manual-only)** — manual checkpoint closed with the recorded evidence above (provenance: run by orchestrator at the user's explicit checkpoint direction); no production commit.

**Plan metadata:** the `docs(02-30): complete … plan` commit carrying this SUMMARY plus STATE/ROADMAP tracking (explicit paths only), recorded in git log.

## Files Created/Modified
- `.planning/phases/02-http-routing-and-channels/COVERAGE.md` — created; no-external-API declaration (131 bytes) for the gap set.
- `docs/IMPLEMENTATION-NOTES.md` — limitation entries corrected where now false (health token wiring, zero-limit contract, group-root trailing slash).
- `docs/SPEC.md` — scoped hunks only (zero-limit contract); concurrent session hunks left unstaged.
- `CHANGELOG.md` — Fixed entries for the 02-21..02-29 user-visible fix groups.
- `templates/SKILLS.md` — zero-limit contract line corrected.
- `src/cli/templates.blood` — byte-mirror of the SKILLS correction.

## Decisions Made
- **02-07 T1 closed as manual evidence with one open deviation.** Live OS behavior is proven except the externally-visible ready-503 flip, which no probe observed because listeners close at drain start. Recorded verbatim; verifier/human follow-up owns the disposition (see Deviation 3).
- **Assumption-delta `detected:true` is a false positive.** Single signal is the word "second" in DX-01's "no second copy" sentence; no contract change, so no `assumption_delta_decision` block.
- **Requirements left to the verifier.** `gap_closure: true` plans return no ready IDs (#6698) — `requirements.ready-ids` was consulted and no requirements were marked complete by this executor, matching 02-21..02-29.
- **Partial-hunk SPEC staging.** Only this plan's SPEC hunks were committed (`3a8b8f6` via index patch); the other session's unstaged linq hunks remain byte-identical in the working tree.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Scratch CLI binary pinned a stale rev; repo-root binary used instead**
- **Found during:** Task 1 (quickstart group-root repro)
- **Issue:** The `/tmp` scratch `kardio-bin` pinned stale rev `f3c31f2` (pre-fix), so the repro check failed with `kardio::internal::error` "blood check did not return diagnostics" instead of exercising HEAD code.
- **Fix:** Built the CLI at repo root (`./kardio-bin`, pinning then-HEAD `33004a9`; rebuilt at `3a8b8f6` for the Task 3 live smoke) and re-ran: exit 0, ok:true, 0 diagnostics. Scratch-only deviation; no repo files changed by it.
- **Files modified:** none in repo (scratch `/tmp/opencode/phase02-gap-plan/`)
- **Verification:** `quickstart-check-rootbin.json` ok:true with diagnostics []; WR-17 binary repro closed.
- **Committed in:** n/a (verification-only Task 1)

**2. [Rule 2 - Missing critical] SKILLS zero-line corrected in both SKILLS.md and its templates.blood mirror**
- **Found during:** Task 2 (docs reconciliation)
- **Issue:** `templates/SKILLS.md` is mirrored byte-for-byte into `src/cli/templates.blood` (`SKILLS_MD`); correcting the zero-limit line in only one copy would drift the mirror and fail template tests.
- **Fix:** Applied the zero-limit contract correction to both files in the same commit.
- **Files modified:** templates/SKILLS.md, src/cli/templates.blood
- **Verification:** full gate green incl. templates tests; presentation gate 0/0.
- **Committed in:** `3a8b8f6`

**3. [Observed deviation, not auto-fixed] Externally-visible ready-503 flip during SIGTERM drain NOT observed**
- **Found during:** Task 3 (live smoke step 7, attempts A/B/C)
- **Issue:** Plan expected `/health/ready` flips 503 during drain. No probe observed a 503: new connections were refused (000) once listeners closed at drain start, and the keep-alive connection was closed without a 503 response. In-flight drain and the 5000ms deadline enforcement ARE proven (attempt B: duration_ns=5000060872, timed_out, exit ~5034ms).
- **Fix:** None applied in this plan (docs/gate plan; no code edits beyond Task 2 docs). Recorded exactly in "Live smoke (manual)" as a deviation for verifier/human follow-up.
- **Files modified:** none
- **Verification:** three recorded attempts with logs/counts in the live-smoke evidence.
- **Committed in:** n/a (checkpoint evidence; this SUMMARY)

---

**Total deviations:** 2 auto-fixed (Rule 3, Rule 2) + 1 observed checkpoint deviation recorded for follow-up (Deviation 3)
**Impact on plan:** Deviations 1–2 are scratch/process corrections with no scope change. Deviation 3 does not block the phase gate re-verification (9 gaps green, docs true), but leaves one sub-expectation of 02-07 T1 — the externally-visible 503 flip — dispositioned as "not externally observed", for the verifier/human to accept or re-plan. It is deliberately not claimed as passed.

## Issues Encountered
- Concurrent dirty tree: other sessions' unstaged changes (root `ROADMAP.md`, `docs/SPEC.md` linq hunks, `.planning/PROJECT.md`, research docs) were present throughout. All staging for this plan used explicit paths only; the other session's SPEC hunks remained byte-identical and unstaged after `3a8b8f6`.
- `ss -x | grep shop.sock` count was 0 in the live smoke (recorded as observed; the socket file existed and `curl --unix-socket` returned 200).
- Authentication gates: none occurred.

## Verification

Task 1 gate (pre-checkpoint, folded from checkpoint annex) plus resume re-confirmation at HEAD `3a8b8f6` (`2026-12-27T17:58:30Z`, blood 0.0.24):

| Command | Exit | Result |
|---------|------|--------|
| `blood check` | 0 | ok: check |
| `blood test --json` | 0 | ok:true, picked 584, passed 584, failed 0, refused 0 |
| `blood lint --json` | 0 | `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |
| verify_app check/test/lint (Task 1) | 0 | all exit 0 |
| site/demo/shop check/test/lint (Task 1) | 0 | all exit 0 |
| quickstart group-root repro `kardio-bin check --json` (Task 1, repo-root binary) | 0 | ok:true, errors 0, diagnostics [] |
| `node scripts/check-presentation.mjs origin/main` (Task 2) | 0 | 0 errors, 0 warnings |
| COVERAGE.md size/declaration | 0 | 131 bytes, contains "No external API integration" |
| Live smoke steps 1–7 (Task 3, manual) | — | see "Live smoke (manual)"; 503-flip deviation recorded |

Docs-Impact: none - this SUMMARY/metadata commit changes no user-visible surface; the user-visible docs reconciliation landed in `3a8b8f6` (Task 2) and was presentation-gated there (0/0).

## Known Stubs
None — Task 2's realized diff is docs/text corrections plus the COVERAGE declaration; no placeholder values, TODO/FIXME markers, or unwired components. `.planning/WINDOWS.md` unchanged: 2 open deviations (runtime `normalize_route_pattern` copy, src/http/routes.blood:149; 02-27 `ConfiguredSse` shard_id caller, src/http/memory.blood).

## Threat Flags
None beyond the plan threat register — no new endpoints, auth paths, or trust-boundary surface. T-02-113 (accept): live smoke bound loopback/`/tmp` Unix only, short-lived, killed via SIGTERM steps with port-free/no-lingering-process proof. T-02-SC (mitigate): no new packages; existing toolchain/scripts only.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Ready for `/gsd-verify-work 2`: the 9 `gaps[]` truths re-verify green; recommend the verifier close gaps on this evidence and disposition the Task 3 deviation (ready-503-flip not externally observed) explicitly.
- Requirements marking stays with the verifier (`gap_closure: true` — ready-ids returns none for this plan; none marked complete by the executor).
- Body WRs (WR-01/06/07/08/11/18/16) and the 37 unresolved probe assumptions carry forward as disclosed open items, not silently dropped.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Post-Execution Addendum (2026-12-27, fix e547a6d)

The Task 3 deviation above (externally-visible /health/ready 503 flip NOT observed) was fixed post-execution at user direction ("fix" / "both, drain first"): root cause was `run_drain` calling `ListenerSet.shutdown_all()` before waiting for in-flight work, so pkg/http closed listeners/idle keep-alive connections at drain start and masked the already-flipped readiness. Fix `e547a6d` (`src/http/runtime.blood` reorder + regression test in `runtime_host_tests.blood`): readiness flips first, admitted work drains up to `drain_ms`, then listeners shut down. Re-smoke evidence (fresh scaffold, scratch-only 3s `/slow` handler): SIGTERM at 1501ms with slow request in-flight → ready 200 until 1499ms, then **503 ×660 (1501–3002ms)**, slow request completes `200 'slow'` at 3002ms, drain_stop completed ~1.5s, server exits, port freed. Full gate after fix: 585 passed, lint 0. The deviation is therefore closed by code+test+live evidence; the original recorded disposition above remains as the pre-fix record.

## Self-Check: PASSED

- Files exist: `.planning/phases/02-http-routing-and-channels/COVERAGE.md`, `02-30-SUMMARY.md`, `docs/IMPLEMENTATION-NOTES.md`, `docs/SPEC.md`, `CHANGELOG.md`, `templates/SKILLS.md`, `src/cli/templates.blood` — FOUND.
- Commits exist as ancestors of HEAD: `3a8b8f6` (Task 2) — FOUND (1 measured from plan ledger `33004a9..HEAD` at SUMMARY write time, matching SUMMARY `commits: 1`; Task 1 verification-only and Task 3 checkpoint produced no production commits).
- Quick gate re-confirmed on resume at HEAD `3a8b8f6`: check ok, tests 584/584, lint count 0 — FOUND.
