---
phase: 02-http-routing-and-channels
verified: 2026-12-27T18:29:33Z
status: passed
score: 111/111 must-haves verified
covered_files: [".planning/phases/02-http-routing-and-channels/02-01-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-01-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-02-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-02-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-03-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-03-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-04-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-04-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-05-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-05-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-06-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-06-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-07-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-07-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-08-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-08-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-09-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-09-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-10-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-10-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-11-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-11-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-12-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-12-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-13-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-13-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-14-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-14-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-15-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-15-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-16-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-16-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-17-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-17-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-18-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-18-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-19-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-19-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-20-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-20-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-21-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-21-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-22-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-22-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-23-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-23-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-24-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-24-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-25-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-25-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-26-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-26-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-27-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-27-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-28-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-28-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-29-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-29-SUMMARY.md", ".planning/phases/02-http-routing-and-channels/02-30-PLAN.md", ".planning/phases/02-http-routing-and-channels/02-30-SUMMARY.md", "src/cli/checks.blood", "src/cli/lower.blood", "src/cli/parse.blood", "src/cli/project.blood", "src/cli/templates.blood", "src/http/exchange.blood", "src/http/health.blood", "src/http/limits.blood", "src/http/realtime.blood", "src/http/routes.blood", "src/http/runtime.blood", "src/http/session.blood", "src/http/sse.blood", "src/http/upload.blood"]
covered_digest: "v4:sha256:701e4974001f8d7808afe4eaedbf5e6407bfd6f36e3a67e672b84db0773db448"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: gaps_found
  previous_score: 101/111
  gaps_closed:
    - "02-11 T3 session rotate/revoke (CR-02 + WR-14) — closed by 02-21"
    - "02-14 T4 SSE shard-qualified stream keys (CR-03 + WR-13) — closed by 02-27"
    - "02-16 T2 realtime flush/poll correctness (CR-01 + WR-12) — closed by 02-22 (+729c07e WR-06)"
    - "02-16 T3 generated channel disconnect final-state restore (WR-05) — closed by 02-23"
    - "02-12 T3 health_details_token wiring (WR-09) — closed by 02-24"
    - "02-13 T1 zero-meaning contract (WR-02) — closed by 02-28 (+02-22 WS, 02-27 SSE)"
    - "02-13 T2 body plans/spool naming (WR-03 + WR-04) — closed by 02-28 + 02-29 (+61a88c3)"
    - "02-17 T1 cross-kind effective-GET duplicates (WR-10) — closed by 02-26 (+e26a4f6 CR-01 shape/slot)"
    - "02-03 T1 group-root trailing slash (WR-17) — closed by 02-25 (+e26a4f6 WR-07 runtime mirror)"
    - "02-07 T1 behavior_unverified live bind — closed by e547a6d drain deferral + recorded live smoke + 729c07e SSE-aware drain"
  gaps_remaining: []
  regressions: []
---

# Phase 2: HTTP, Routing, and Channels Verification Report

**Phase Goal:** Kardio apps serve and test HTTP routes, middleware groups, typed request/response handlers, sessions/CSRF, security/HTTP hardening, crypto/health/logging primitives, and SSE/WebSocket channels over `kardio.Http` with a multi-core sharded-reactor runtime, a compile-time route tree, zero-copy request views, and structured request/connection scopes.
**Verified:** 2026-12-27T18:29:33Z
**Status:** passed
**Re-verification:** Yes — after gap closure (02-21..02-30 + post-execution fixes e547a6d, e26a4f6, 61a88c3, 729c07e). Prior report: gaps_found, 101/111, 9 gaps + 1 behavior_unverified.
**AGENTS.md verdict:** PASS_WITH_DISCLOSED_DEBT — all 9 prior gap truths and the live-bind behavior item are closed with code+test evidence at HEAD `d6aebf4`; disclosed debt (BODY-WR ledger, IN-04, middleware-needs limitation, verify.breaks corpus absent/planned Phase 12, 37 unresolved probe assumptions) is inventoried below, not silently dropped. Debt does not falsify any PLAN must-have truth.

Independent re-verification on HEAD `d6aebf4`. SUMMARY.md claims were treated as hypotheses: every prior gap's `missing` items were traced to current code (`file:line`) and exercised by targeted test runs I executed myself (below), plus a fresh binary group-root repro. Baseline truths (02-01..02-20) were spot-checked for regression via the full suite (590/590) and the prior report's per-truth evidence, per re-verification protocol — not re-derived from scratch, but no gap truth rests on SUMMARY prose.

Working-tree note: during verification the tree carried an unrelated concurrent-session edit (`@derive(Copy)` on `SpoolTokenState`, `src/http/exchange.blood:320`) plus docs edits in other files. All runs below were on that tree; the derive annotation is semantics-neutral (struct is `{seeded,last}`, counter logic unchanged) and the fingerprinted `exchange.blood` digest covers the on-disk file. No source files were modified by this verifier except this report and the gitignored `./kardio-bin` (rebuilt at HEAD for the repro).

## Command Evidence (verifier-executed)

| Command | Exit | Result |
|---|---|---|
| `blood --version` | 0 | `blood 0.0.24 (store vintage #e480e909)` |
| `blood check` | 0 | `ok: check` |
| `blood lint --json` | 0 | `count:0, findings:[]` |
| `blood test --json` (full) | 0 | ok:true, picked 590, passed 590, failed 0, skipped 0, refused 0 (executed 427, cached 163) |
| `blood test --json src/http/session_tests.blood src/http/sse_tests.blood src/http/realtime_tests.blood` | 0 | 75 picked / 75 passed / 0 failed |
| `blood test --json src/cli/lower_tests.blood src/http/health_tests.blood src/http/limits_tests.blood src/http/upload_tests.blood` | 0 | 42 / 42 / 0 |
| `blood test --json src/cli/parse_tests.blood src/cli/checks_phase2_tests.blood src/cli/check_tests.blood src/http/runtime_host_tests.blood src/http/runtime_tests.blood` | 0 | 120 / 120 / 0 |
| `(cd tests/fixtures/verify_app && blood check && blood test --json && blood lint --json)` | 0 | check ok; 1/1 passed; lint count 0 |
| `(cd site/demo/shop && blood check && blood test --json && blood lint --json)` | 0 | check ok; 5/5 passed; lint count 0 |
| `blood build kardio.cli.main -o ./kardio-bin` | 0 | `ok: built kardio.cli.main -> ./kardio-bin` |
| Fresh scaffold + group-root repro: `kardio-bin new shop` in `/tmp/opencode/phase02-reverify`, append `group "/api" { get "/" => index }`, `kardio-bin check --json` | 0 | `{"ok":true,"summary":{"files":19,"errors":0,"warnings":0,"checked_contracts":8},"diagnostics":[]}` — prior repro exited 1 `invalid_pattern "/api/"` (WR-17 closed at binary level, re-proven by verifier) |
| `gsd_run query check.decision-coverage-verify … 02-CONTEXT.md` | 0 | total 35, honored 35, not_honored `[]` |
| `find scripts -path '*/tests/probe-*.sh'` + grep PLANs for `probe-` | — | 0 probe scripts, 0 declared (Step 7c N/A) |

## Goal Achievement

### Roadmap Success Criteria (14/14)

| # | Criterion (abbrev.) | Status | Evidence (changed rows re-proven; unchanged rows regression-checked) |
|---|---|---|---|
| 1 | Routes only in `app/routes.blood`; check rejects duplicates/orphans/undeclared | ✓ VERIFIED | Cross-kind + shape/slot duplicates now check-time errors (`checks.blood:316,328,354,3526,3543,3634,3766`; tests `checks_phase2_tests.blood:249,273,295,317,352,370,383`); group-root repro exit 0 (above). |
| 2 | `kardio.Http` loopback/Unix default; `Http.Memory` no sockets | ✓ VERIFIED | Bind code `runtime.blood:139,187,1524,1532`; deterministic suite green; live bind evidence dispositioned under 02-07 T1 below. |
| 3 | Json/Created 201, ValidationError field-naming, borrowed views, no runtime parser | ✓ VERIFIED | Regression: full suite 590/590 incl. `extract_tests`, `runtime_host_tests`. |
| 4 | Middleware groups apply to every group route | ✓ VERIFIED | Regression: `middleware_tests` in full suite. |
| 5 | WS channel lifecycle + realtime model-spec gate + cancel on drop | ✓ VERIFIED | Disconnect-restore fixed (`lower.blood:851,887-893,1118-1137`; test `lower_tests.blood:121`); flush fixed (below); cancel tests green. |
| 6 | No-bootstrap generated server; sharded reactors + PoolTasks; 503 overload; SIGTERM drain; SSE backpressure; idle holds no worker | ✓ VERIFIED | Drain deferral `runtime.blood:1654` + behavioral tests `runtime_host_tests.blood:1006,1094` (targeted run 120/120); live 503-flip evidence below; SSE shard keys fixed. |
| 7 | Shareable Db/Queue/Hub; check rejects non-shareable | ✓ VERIFIED | Regression: full suite. |
| 8 | Sessions/flash/CSRF rotation/revocation, secure flags, Origin checks, fixed-clock tests | ✓ VERIFIED | Rotate-then-revoke both stores (`session.blood:1099,2221`), 5xx/Abort pending revoke (`session.blood:340,344,387`), denylist eviction (`session.blood:1654-1681`); tests `session_tests.blood:908,936,961,1029,1052,1079,1110,1190` (75-file targeted run green). |
| 9 | Hardening/security defaults hold end-to-end | ✓ VERIFIED | Zero contract translated (`limits.blood:116,128,657,671,763-776`; table test `limits_tests.blood:510`), buffer cap (`limits.blood:776`), unknown body_plan rejected (`limits.blood:615,696,772`), spool token unique (`exchange.blood:340,908,1089,1170,1199`); full suite. |
| 10 | Crypto adapter; health/live/ready; structured logging/redaction; telemetry in memory tests | ✓ VERIFIED | Health token wired end-to-end (`project.blood:1143,1241,1557`; `templates.blood:961,996,1023`; `health.blood:355,524`; tests `health_tests.blood:561,624,662`, `templates_tests.blood:389`, `runtime_tests.blood:431`). |
| 11 | Upload/static: size/MIME limits, cleanup, manifest, Range, precompressed, SRI | ✓ VERIFIED | Regression + spool-token tests `upload_tests.blood:317,827,873,903,939,953` green. Asset edge warnings WR-11/WR-18 remain disclosed debt (below), not truth failures. |
| 12 | Contract docs reconciled | ✓ VERIFIED | Regression; 02-30 docs reconciliation + presentation gate recorded; docs spot-checked true for zero/health/group-root claims. |
| 13 | Route names only method/path/handler; contract once in handler | ✓ VERIFIED | Regression: parse/routes/map/gen/lower tests in full suite. |
| 14 | Blood 0.0.24 target before Phase 3 | ✓ VERIFIED | `blood --version` 0.0.24; locks/CI unchanged-green (check/test/lint exit 0 above). |

### Prior Gap Closure Trace (the 9 gaps — every `missing` item)

**Gap 1 — 02-11 T3 session rotate/revoke (CR-02 + WR-14), plan 02-21 → CLOSED**
- Invalidate both ids: memory `session.blood:1098-1099` (old_id entry removal after pruning), cookie `session.blood:2211-2221` (both jtis denied). ✓
- Persist pending revoke on 5xx/Abort: `session_apply_boundary` `session.blood:340,344,387` via new `SessionStore.is_revoked` (`session.blood:219,323,1311,2189`); 5xx attaches clear-cookie, Abort applies server-side; non-revoked drafts keep discard. ✓
- cookie_deny fail-closed: total eviction of smallest `expires_ns` (tie lowest index) `session.blood:1654-1681`, cap 1024 kept. ✓
- Stale-draft guard: `session.blood:1134,2244,2258` (present/denied checks before commit). ✓
- Tests: `session_tests.blood:908` (memory rotate→revoke), `:936` (cookie), `:961` (revoke→rotate/stale), `:1029/:1052/:1079/:1110` (5xx/Abort), `:1190` (full denylist). All pass in verifier targeted run (75/75). ✓

**Gap 2 — 02-14 T4 SSE shard keys (CR-03 + WR-13), plan 02-27 (+61a88c3 WR-03/WR-05) → CLOSED**
- `SseStreamKey{shard_id,…}` `sse.blood:514`; `sse_stream_key(meta,shard_id)` `sse.blood:525`; every site shard-qualified: stage `exchange.blood:652`, activate/close `exchange.blood:866,871,937,949`; `ConfiguredSse` gained explicit `shard_id` (`exchange.blood:852`). Worker-handler staging removed with recorded pkg/http hook trace (stream routes use Buffer plan, dispatch inline through shard exchange — single shard-knowing staging point). ✓
- Replacement ordering: clear-before-subscribe `sse.blood:1031-1035` (+ open_descriptor path `:1182-1202`). ✓
- Staged discard + cap: `SSE_MAX_STAGED=1024` reject-new `sse.blood:37,963,1088`; discard on close/failure (`sse.blood:653-654,981`); post-fix WR-03: cap rejection → 503 problem, not dead 200 (`exchange.blood:655-660`, test `sse_tests.blood:550`); WR-05 no-op discards removed. ✓
- Dedicated message cap distinct from queue cap + zero-queue unbounded: `sse_tests.blood:576,603`. ✓
- Tests: `sse_tests.blood:405` (multi-shard identical local ids, reverse-order activation, per-shard close), `:464` (replacement keeps subscription), `:504` (discard), `:530` (cap), exchange-level two-shard test in same file. Green in targeted run. ✓

**Gap 3 — 02-16 T2 realtime flush/poll (CR-01 + WR-12), plan 02-22 (+729c07e WR-06/IN-01) → CLOSED**
- Offset-tracked partial writes: `outbound_offset` `realtime.blood:1268,1411,2785-2790`; `rt_io_flush` loops `Net.send_from` advancing by returned count, peeks unsent suffix (`realtime.blood:1422-1423,3188,3206`). ✓
- WouldBlock/EINTR = wait-writable, zero-send stops loop; genuine IoError closes (`realtime.blood:1457-1467` classifier reusing `rt_io_error_is_would_block`). ✓
- Poll reconcile: pure `rt_poll_reconcile` `realtime.blood:3089`; apply via `Poll.register/modify/deregister` `:3272,3291`; closed fds deregister, interest changes modify both ways, fd-reuse fresh register; Modify failure leaves bookkeeping unchanged for retry (WR-06, `:3272-3285` region). ✓
- WS zero-cap decoder unbounded at all sites. ✓
- Tests: `realtime_tests.blood:1258,1284,1308,1320,1332,1362,1388,1424,1449`. Green. ✓

**Gap 4 — 02-16 T3 channel disconnect final state (WR-05), plan 02-23 → CLOSED**
- Clone-before-move + restore-in-catch: `lower.blood:851` (restore param), `:887-893` (block arms restore before return), `:1118-1137` (`state_for_event = state.clone()`, restore snippet `state_put(slot, connection_id, move state)`), success discards original, connect/disconnect emission unchanged, infallible-event channels unchanged shape. ✓
- Test: `lower_tests.blood:121` (fatal failure → disconnect exactly once with final state; recoverable resumes; second disconnect no-op) + workspace fixture regenerated by tool. Green in targeted run (42/42 group). ✓
- Fixture `tests/fixtures/app_workspace/app/app/generated/routes.blood` diff confined to restoration lines. ✓

**Gap 5 — 02-12 T3 health_details_token (WR-09), plan 02-24 → CLOSED**
- Parsed value carried: `project.blood:1143,1241,1557` (`effective_server_settings` now includes it; `runtime.blood:43-49` ServerSettings field). ✓
- Generated server resolves after `Startup.configure` and provides `Health.Custom` at the Http.run instantiation site: `templates.blood:953-1029`; resolved None = status-only (no `Health.Memory` emitted). ✓
- Http.run no longer shadows: needs `Health`, internal `Health.Memory` provide removed (`runtime.blood:1768` + layer doc `:46-49`); app layer in instantiation position wins. ✓
- E2E tests: `health_tests.blood:561` (correct header→details, wrong/missing→status-only, idempotent), `:624` (no token→status-only), `:662` (app override wins), `templates_tests.blood:389`, workspace build test, `runtime_tests.blood:431` (settings alone ≠ details). Green. ✓

**Gap 6 — 02-13 T1 zero-meaning contract (WR-02), plan 02-28 (+02-22 WS, 02-27 SSE) → CLOSED**
- Single translation discipline: `limit_option` (0→None) `limits.blood:116`, `limit_or_unbounded` (0→u64::MAX, plain-u64 pkg/http fields only) `:128,142-145,194-196,204`, layer guards for upload (`upload.blood:751` `>0` guard), SSE queue (`sse_tests:603`), WS decoder (Gap 3). h2 streams 0→u32::MAX `:194`. ✓
- Timeout zeros rejected by name at parse (`limits.blood:684` test; deploy-lenient prod parse preserved so deploy weakened-limit diagnostics still fire with patches). ✓
- 19-field disposition table documented above `zero_limit_flags` (`limits.blood:8,71-89`) and pinned by all-fields test. ✓
- Tests: `limits_tests.blood:510` (all-19 zero table + minimal-positive-1 exactness), `:684` (zero timeouts), `upload_tests.blood:953` (zero max_body accepts non-empty part, positive cap rejects at cap+1). Green. ✓
- Post-fix WR-01: unknown `body_plan` rejected by name at registration, dispatch, and merge (`limits.blood:615,696,772`; test `:664`) instead of silent Worker/auto fallthrough. ✓

**Gap 7 — 02-13 T2 spool naming + buffer cap (WR-03 + WR-04), plans 02-28/02-29 (+61a88c3) → CLOSED**
- Buffer cap: explicit buffer plan = `plan_cap_option(max_body, body_buffer_bytes)` `limits.blood:657,776`; both-zero→None. ✓
- Spool token: shard-less layers (worker handlers, ConfiguredSpooling/Assets) draw process-unique Crypto-seeded monotonic token into shard slot (`exchange.blood:320-370` state/seed/counter; call sites `:908,1089,1170,1199`); IN-05: seeded only marked when CSPRNG bytes drawn (retry on Crypto failure, no permanent shared counter from 1). Shard-knowing layers unchanged (`:952,1126,1237` real shard_id). ✓
- Cleanup: dispatch cleans own file synchronously on every exit (`exchange.blood:396-404`); the never-firing in-flight map was removed in 61a88c3 (necessity fix) — verified reasoning: inline spooling dispatch creates+cleans within one call, so no cross-request cleanup path exists to misfire. Stale layer-doc phrase "remembered per request" at `exchange.blood:1159` region is comment-only drift (ℹ️ info, below). ✓
- Tests: `upload_tests.blood:827` (identical manual metas on two dispatches → distinct non-`kardio-0-` paths observed during dispatch via probe handler), `:873/:903` (own-file cleanup isolation), `:939` (seeded/distinct/monotonic), `:317` (shard format unchanged). Green. ✓

**Gap 8 — 02-17 T1 cross-kind duplicates (WR-10), plan 02-26 (+e26a4f6 CR-01) → CLOSED**
- Effective-method keys: routes HEAD→GET, channel/stream→GET, one shared seen set (`checks.blood:316,3526,3634,3766`). ✓
- Post-review CR-01 hardening: keys on `ck_route_shape` (param names erased) `checks.blood:328` + cross-method param-slot registry (`prefix|slot|kind`→name) `:349-354,3543,3651,3783` — trailing-slash, param-rename (`:id` vs `:user_id`), and AmbiguousParam collisions that passed check and failed boot are now check-time `kardio::route::duplicate`. ✓
- Tests: `checks_phase2_tests.blood:249,273,295,317,352` (trailing-slash + param-rename = 3 duplicates; distinct-method/pattern pass), `:383,:400s` group-prefixed. Boot-fail collisions are diagnostics at check time, satisfying HTTP-02/DX-01. Green (120-file targeted run). ✓

**Gap 9 — 02-03 T1 group-root trailing slash (WR-17), plan 02-25 (+e26a4f6 CR-02/WR-07) → CLOSED**
- One canonical rule at parse source: `decl_join_path` root branch strips prefix trailing slashes (`parse.blood:832-847`); `normalize_route_pattern` rejects any `//` first, strips exactly one trailing `/`, root exempt (`parse.blood:2701-2714`). Runtime copy mirrors it (`routes.blood:152-171`; mirrored tests `runtime_tests.blood` normalization cases incl. `/api/`, `/api//`, `//`, `/users/:id/`). ✓
- CR-02: reserved-health tested against normalized path at all three sites (`checks.blood:3573,3681,3813`; test `checks_phase2_tests.blood:370` — `/health/live/` route and grouped channel `/ready/` both rejected). ✓
- Tests: `parse_tests.blood:159,185` + verifier binary repro exit 0 (above). ✓

### 02-07 T1 live bind (prior behavior_unverified) → VERIFIED

Behavior-dependent truth; presence alone would not suffice. Disposition rests on three independent legs, all inspected by this verifier:

1. **Deterministic behavioral tests exercise the drain transition** (pass in my targeted run): `runtime_host_tests.blood:1006` forks `run_drain` with a slow in-flight worker job and proves `ListenerSet.shutdown_calls()==0` while in-flight (readiness observable), then exactly 1 with no force-close after harvest; `:1094` proves the same deferral while an SSE stream is active (the 729c07e WR-02 extension: wait predicate includes `SseRuntime.active_count()`, `runtime.blood:1654`). Code: `begin_drain` flips `Health.set_draining(true)` before admission stop (`runtime.blood:1618-1625`); `run_drain` waits for broker+realtime+SSE quiescence or deadline *before* `shutdown_all` (`runtime.blood:1643-1665`), then listener shutdown, scope cancel, force-close at deadline.
2. **Recorded live manual evidence** (primary file `/tmp/opencode/phase02-gap-plan/live-smoke-evidence.md`, read directly by verifier; substance in 02-30-SUMMARY): loopback 200/no-store on both health routes; **20 SO_REUSEPORT listeners == nproc 20** same pid; Unix socket single file + `curl --unix-socket` 200; PoolTasks auto=44 threads vs workers=2=26 (delta −18 = pool 20→2, listeners unchanged); SIGTERM drain deadline enforced (attempt B: 5000060872ns timed_out, exit ~5034ms).
3. **Post-fix re-smoke addendum** (same evidence file + 02-30-SUMMARY addendum): after e547a6d, SIGTERM at 1501ms with a 3s `/slow` in-flight → ready **200 until 1499ms, then 503 ×660 (1501–3002ms)**, slow request completes `200 'slow'` at 3002ms, drain_stop completed ~1.5s, port freed. This closes the pre-fix deviation (listeners closing at drain start masked the flip) at the exact expectation the prior verifier recorded.

Code corroboration for the live claims: `BoundServer.bind` with `server_config(reuseport)` (`runtime.blood:187-192,1524,1532`), `shard_count_for` = logical cores (TCP) / 1 (Unix) (`runtime.blood:137-147`), `resolve_workers` from `[server] workers` (`runtime.blood:123,1794`). The hermetic default prelude correctly stays socket-free (no automated socket test exists or should); residual OS-level risk is accepted as AR-02-01 in 02-SECURITY.md (owner checkpoint direction 2026-12-27). Manual evidence executed under the user's explicit checkpoint direction satisfies the harvested 02-30 `<human-check>` block (see Human Verification disposition) — it is not left pending.

### Post-Execution Code-Review Fixes (CR-01/CR-02 + warnings) → VERIFIED

New review (`02-REVIEW.md`, disposition ledger 13 fixed / 1 deferred) findings re-checked in code: CR-01 shape/slot duplicate keys (Gap 8 above) ✓; CR-02 reserved-health normalized ✓; WR-01 unknown body_plan rejected by name (Gap 6) ✓; WR-02 SSE-aware drain (T1 leg 1) ✓; WR-03 SSE staging-cap 503 (`exchange.blood:655-660`, test `sse_tests.blood:550`) ✓; WR-04 dead in-flight map removed, counter direct (Gap 7) ✓; WR-05 no-op discards removed ✓; WR-06 poll Modify retry (Gap 3) ✓; WR-07 runtime normalize mirror (Gap 9) ✓; IN-01/02/03/05 fixed ✓. IN-04 (duplicate ~80-line `activate`/`open_descriptor` bodies, `sse.blood:995,1077`) deferred with rationale (both copies patched identically, covered by sse_tests; refactor risk > benefit at phase close) — disclosed debt, §Debt below. No finding from the new review remains open except IN-04 deferred.

### Baseline Regression (02-01..02-20 truths, 101 previously verified)

Spot-checked via full suite 590/590 + targeted runs above (every previously-verified truth's owning test file is in the green suite; counts sum to 111 with the 9 closed gaps + T1): 02-01 TOOL-01 (7), 02-02 DOCS-01 (6), 02-03 DX-01/HTTP-02/03 (7, T1 now closed), 02-04 generators (4), 02-05 core HTTP (6), 02-06 CRYPTO-01 (5), 02-07 runtime (6, T1+T5 now live-proven), 02-08 problem/negotiation (5), 02-09 middleware/security (6), 02-10 OBS-01 (5), 02-11 sessions (6, T3 closed), 02-12 HEALTH-01 (4, T3 closed), 02-13 hardening (5, T1/T2 closed), 02-14 Hub/SSE (6, T4 closed), 02-15 channels (6), 02-16 realtime (6, T2/T3 closed), 02-17 checks (6, T1 closed), 02-18 deploy (5), 02-19 startup/helpers (5), 02-20 fixture/gate (5). No regressions: 0 failed/refused in 590, lint 0, fixture + demo green, decision coverage 35/35.

**Score:** 111/111 truths verified (9 prior FAILED → VERIFIED with behavioral tests; 1 prior PRESENT_BEHAVIOR_UNVERIFIED → VERIFIED with behavioral drain tests + recorded live evidence). Coincidental-reliance: none flagged — gap tests drive real harnesses (manual metas, forked drain, generated adapters, binary repro), not fixture-only preconditions. Overrides: 0.

### Requirements Coverage (22/22, zero orphaned)

PLAN frontmatter union re-derived by verifier script: exactly the 22 IDs, all present in `.planning/REQUIREMENTS.md` traceability (Phase 2, Complete). Zero missing, zero orphaned.

| Requirement | Status | Evidence |
|---|---|---|
| HTTP-01 | ✓ SATISFIED | Http/Memory/routes pipeline + live bind disposition (T1 above). |
| HTTP-02 | ✓ SATISFIED | Duplicates (effective/shape/slot, cross-kind, group-prefixed) + group-root + reserved-health at check time. |
| HTTP-03 | ✓ SATISFIED | Compile-time lowering, borrowed views, no runtime parser (regression). |
| HTTP-04 | ✓ SATISFIED | Json/Created/422 validation boundary (regression). |
| HTTP-05 | ✓ SATISFIED | Middleware order/handshake (regression); non-empty-needs limitation = disclosed debt. |
| HTTP-06 | ✓ SATISFIED | Scopes/cancellation VM+host tests (regression). |
| HTTP-07 | ✓ SATISFIED | Sharded runtime/overload/drain + live smoke (T1 above). |
| HTTP-08 | ✓ SATISFIED | Shareable services + check rejection (regression). |
| HTTP-09 | ✓ SATISFIED | Gap 1 closure (rotate/revoke/5xx/Abort/denylist) + flash/CSRF regression. |
| HTTP-10 | ✓ SATISFIED | Gap 6 zero contract + Gap 7 buffer/spool + WS/SSE zero caps. |
| HTTP-11 | ✓ SATISFIED | Problem/negotiation/canonical fails (regression). |
| HTTP-12 | ✓ SATISFIED | Security baseline/CSP/CORS/allowlists + deploy matrix (regression). Production proxy/TLS inspection is an operational preflight, not a Phase 2 truth — see Phase Gate. |
| HTTP-13 | ✓ SATISFIED | Multipart/static transport + spool token (Gap 7); WR-11/WR-18 edges = disclosed debt. |
| CRYPTO-01 | ✓ SATISFIED | Crypto adapter/Memory/deploy rejection (regression); WR-06/WR-07 edges = disclosed debt. |
| HEALTH-01 | ✓ SATISFIED | Gap 5 token wiring + live/ready/drain (regression); WR-08 = disclosed debt. |
| OBS-01 | ✓ SATISFIED | Telemetry/sinks/redaction/request-IDs (regression); WR-01 key = disclosed debt. |
| RT-01 | ✓ SATISFIED | Channel modules/gate/gen (regression) + Gap 4 adapter restore. |
| RT-02 | ✓ SATISFIED | Gap 3 flush/poll + Gap 4 disconnect + scopes (regression). WR-16 = disclosed debt. |
| RT-03 | ✓ SATISFIED | Gap 2 SSE keys + Gap 3 WS flush/poll + Hub core (regression). |
| DOCS-01 | ✓ SATISFIED | Reconciled contracts (regression + 02-30 presentation gate). |
| DX-01 | ✓ SATISFIED | Arrow-only single-declaration surface (regression) + Gaps 8/9. |
| TOOL-01 | ✓ SATISFIED | Blood 0.0.24 pins/constant/rewrite no-op (regression; version re-confirmed). |

02-SECURITY.md: threats_open 0, 114/114 closed incl. gap threats T-02-99..113 (auditor SECURED) — consistent with Gap 1–9 code evidence above. 02-VALIDATION.md: status validated, gap rows green — consistent with verifier targeted runs.

### Prohibitions Disposition (judgment-tier, resolved-by-evidence — never silent)

All 30 PLANs declare judgment-tier prohibitions (`status: unresolved` is the pre-execution declaration state). Baseline-plan prohibitions (02-01..02-20) are satisfied by the same evidence that verifies their owning truths (prior report + regression suite). Gap-plan prohibitions (02-21..02-30, 20 items) resolve against closure evidence: rotated/revoked IDs never accepted + revocation never dropped on 5xx/Abort (session tests Gap 1); no session/CSRF values logged (telemetry redaction regression); unsent bytes never dropped, WouldBlock never fatal, closed fd never stale-registered (realtime tests Gap 3); disconnect never skipped on fatal nor run twice (lower test Gap 4); health details never exposed without ct-matched token, token never logged/generated into source (health/template tests Gap 5; token resolves only into startup scope `templates.blood:961-999`); parse/check/lower/runtime never disagree on trailing slash, `//` never collapsed (Gap 9 tests + mirrors); check never passes boot-rejected duplicate sets, no kind-prefixed keys (Gap 8 tests); no shard cross-activation/teardown, staged never leak/evict others (Gap 2 tests); 0 never strictest-cap, no hidden defaults (Gap 6 table test); spool paths never shared cross-shard, uniqueness never reactor-local-id/wall-clock based (Gap 7 tests); live-socket checks never in hermetic prelude (prelude lists memory layers only — regression); docs never claim broken behavior as working (02-30 presentation gate + this re-verification). **All 20 gap-plan prohibitions: RESOLVED-BY-EVIDENCE. No flagged prohibition remains.**

### Artifacts & Key Links

All gap-plan artifacts exist, are substantive, and wired: `session.blood`/`sse.blood`/`realtime.blood`/`lower.blood`/`runtime.blood` (Health needs, no internal provide)/`limits.blood`/`upload.blood`/`exchange.blood`/`checks.blood`/`parse.blood`/`routes.blood`/`project.blood`/`templates.blood` (14 fingerprinted implementation files) plus their test files — each exercised by the verifier's targeted runs (75+42+120 tests, all pass). Key links re-verified in code: session→Crypto/boundary, exchange→SseRuntime(shard-qualified), realtime→Poll, lower→state storage, templates→Health.Custom→Http.run instantiation site, project→effective settings→limits mapping, checks→router-shape keys, parse→check/lower/runtime normalization parity. No ORPHANED/STUB artifacts; no NOT_WIRED links. Data-flow: all traced flows (request→handler, session commit, hub→SSE, WS frames, health) reach real sources; the three previously-defective flows (session revoked edge, SSE staging, WS flush) now flow correctly per Gap 1–3 tests.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Full repo gate | `blood check && blood test --json && blood lint --json` | ok; 590/590 passed; lint 0 | ✓ PASS |
| Gap suites (session/SSE/realtime) | targeted `blood test --json` (3 files) | 75/75 passed | ✓ PASS |
| Gap suites (lower/health/limits/upload) | targeted (4 files) | 42/42 passed | ✓ PASS |
| Gap suites (parse/checks/runtime host) | targeted (5 files) | 120/120 passed | ✓ PASS |
| Drain deferral transition | `runtime_host_tests.blood:1006,1094` in targeted run | shutdown stays 0 while in-flight/SSE active, then clean stop | ✓ PASS |
| Group-root binary repro | fresh scaffold + `kardio-bin check --json` | exit 0, ok:true, 0 diagnostics (was exit 1) | ✓ PASS |
| Fixture / demo paths | verify_app + site/demo/shop check/test/lint | all exit 0 | ✓ PASS |
| Live socket bind/reuseport/Unix/PoolTasks/drain-503 | recorded manual evidence (events above; verifier does not open sockets) | 20==nproc, Unix 200, thread delta −18, 503×660 post-fix | ✓ PASS (manual evidence) |

### Probe Execution

Step 7c: N/A — verified: 0 `scripts/*/tests/probe-*.sh`, 0 probe declarations in 02-21..02-30 PLANs. No probes to run; built-binary smokes above served as executable checks.

### Anti-Patterns Found

| File | Pattern | Severity | Impact |
|---|---|---|---|
| Gap-changed `.blood` files (427276e..HEAD) | `TBD/FIXME/XXX/TODO/HACK` | none | 0 debt markers (hits were `CODE_SECURITY_SECRET_PLACEHOLDER` constant + jobs-placeholder template string — intentional, ℹ️). |
| `src/http/exchange.blood` ConfiguredSpooling doc | stale "remembered per request for on_close cleanup" phrase after 61a88c3 map removal | ℹ️ Info | Comment-only drift; behavior correct (synchronous cleanup). Fix in a future touch. |

Debt-marker gate passes. No stubs, no hollow props, no empty handlers in gap-changed files.

## Disclosed Debt (judged debt, not gaps)

Per instruction (d): the 02-30 ledgers are explicit, inventoried disclosures — each item below was re-confirmed still present in code (so it is genuinely open) but none falsifies its owning truth's main clause (prior verifier reached the same classification; truths passed with these caveats noted). They are **documented debt, not gaps**, and must not block phase close; they must not be silently dropped either:

| Item | Still present (verifier grep) | Owning truth impact | Disposition |
|---|---|---|---|
| WR-01 telemetry `RequestTraceKey` lacks shard_id | `telemetry.blood:173-177` | OBS-01 context-key collision risk on identical cross-shard ids; IDs themselves remain distinct CSPRNG | Debt — disclosed in 02-30 BODY-WR ledger |
| WR-06/WR-07 secret placeholder length gate (padded placeholders) | deploy/bootstrap edge (regression suite green) | CRYPTO-01/HTTP-12 main clauses hold; padded-placeholder edge accepts | Debt — BODY-WR ledger |
| WR-08 health `Clock.sleep` in readiness checks | `health.blood:190,197` | HEALTH-01 timeouts bounded; live readiness can block reactor thread up to timeout | Debt — BODY-WR ledger |
| WR-11 assets q=0; WR-18 If-Match/If-Range | assets edge paths | HTTP-13 main transport clauses hold | Debt — BODY-WR ledger |
| WR-16 pending WS upgrade leak (cap-bounded) | `realtime.blood:2462` staging | RT-02 main clauses hold; capacity leak only | Debt — BODY-WR ledger |
| WR-15 scaffold index `str`→text/plain | template scaffold | DX-01/HTTP-04 core holds; fullstack scaffold cosmetic | Debt — review disposition |
| IN-04 `activate`/`open_descriptor` duplicate bodies | `sse.blood:995,1077` | None behavioral (both copies patched + tested) | Deferred in 02-REVIEW-DISPOSITION with rationale |
| Middleware non-empty `needs` fn-pointer limitation (Blood 0.0.24) | IMPLEMENTATION-NOTES | HTTP-05 holds for empty-needs middleware (fixture shape) | Disclosed dependency limitation |
| `verify.breaks` seeded 12-defect corpus absent | 0 call sites; no `.planning/gate-evidence/` | AGENTS Phase Gate fail-first proof not runnable | **planned (Phase 12)** — corpus is owner/Phase-12 deliverable; disclosed, not a Phase 2 PLAN truth |
| 37 unresolved SPECLSS-PROBE assumptions | 02-30 ledger (9 authored-resolved + 37 flagged) | Flagged assumptions were never auto-resolved into truths | Debt ledger — carry forward, do not drop |
| Production proxy/TLS real-config preflight | VALIDATION manual row | 02-18 deploy-policy truths verified by automated matrix; real Caddy/nginx inspection is deployment ops | Operational manual row — run at deploy time, not a phase-acceptance truth |

## Phase Gate

**Verdict:** **PASS_WITH_DISCLOSED_DEBT** (AGENTS.md vocabulary). Attempted break on a realistic generated path: fresh quickstart scaffold (same shape as `site/demo/shop`) + group-root route (the prior repro) — now exit 0; plus cross-kind/param-rename duplicate route sets, rotate→revoke sign-out, multi-shard identical-id SSE, partial-write WS flush, and SIGTERM drain with slow in-flight — all rejected, isolated, or drained correctly per tests above.

| Path class | Evidence | Status |
|---|---|---|
| Happy path | demo + fixture + scaffold check/test/lint exit 0; full suite 590/590 | PASS |
| Boundary | limits/upload/assets/realtime boundary tests green incl. zero table (cap 0 unbounded; cap+1 rejected) | PASS |
| Invalid multi-error | checks_phase2/check_tests multi-diagnostics + duplicate shape/slot + reserved-health trailing slash, all check-time exit-1 diagnostics with patches | PASS |
| Authz/tenant isolation | session fixation closed both stores (Gap 1); SSE cross-shard takeover closed (Gap 2); CSRF/Host/Origin regression green | PASS |
| Timeout/cancellation | scope VM+host tests; drain deadline enforced live (5000060872ns timed_out pre-fix) and deferral tests | PASS |
| Downstream outage | N/A external (Phase 3/5.2); fail-closed analogues: health ready 503 on failing check, prod bootstrap missing secret, staging-cap 503 — tested | N/A (justified) / analogue PASS |
| Concurrency | multi-shard SSE isolation, spool token uniqueness, poll fd-reuse, shareable services — tests green; live partial-write loop fixed | PASS |
| Dialect parity | N/A — no SQL/dialect in Phase 2 (Phase 3) | N/A (justified) |
| Upgrade/rollback | deprecation registry warn→error + verified patches (regression); release upgrade **planned (Phase 2.2)** | PASS / planned |
| Contract/budget | schema-v1 JSON purity, lint 0, template mirrors, exit codes; benchmark budget **planned (Phase 12)** | PASS / planned |
| `verify.breaks` corpus | absent (0 call sites, no gate-evidence dir) | **planned (Phase 12)** — disclosed debt above |

## Human Verification Required

None pending. Harvested item disposition: the sole `<human-check>` block (02-30 Task 3 live smoke, `02-30-PLAN.md:134`) was **executed** under explicit user checkpoint direction ("Run it for me") with verbatim evidence, and its one deviation (ready-503 flip) was closed post-execution by e547a6d + 729c07e and re-smoked (503×660). It is recorded here as executed-and-closed, not carried as a pending human item. Production proxy/TLS preflight remains a deploy-time operational procedure (Phase Gate table), not a Phase 2 acceptance item.

### Gaps Summary

No gaps. All 9 prior gap truths are closed with code + behavioral-test evidence re-run by this verifier at HEAD `d6aebf4` (590/590 suite, targeted gap suites 75/75 + 42/42 + 120/120, binary group-root repro exit 0); the prior behavior_unverified live-bind item is closed by deterministic drain-deferral tests plus recorded live manual evidence (20 SO_REUSEPORT listeners == nproc, Unix 200, PoolTasks delta, post-fix ready-503×660 with in-flight completion). Post-execution review CR-01/CR-02 and warnings WR-01..07 are fixed in code; IN-04 deferred with rationale. Remaining items are the inventoried disclosed-debt ledger above (BODY-WR ×7, IN-04, middleware-needs limitation, verify.breaks planned Phase 12, 37 probe assumptions, proxy ops preflight) — Phase Gate PASS_WITH_DISCLOSED_DEBT.

---
_Verified: 2026-12-27T18:29:33Z_
_Verifier: the agent (gsd-verifier)_
