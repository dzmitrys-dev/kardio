---
phase: 02-http-routing-and-channels
plan: 29
subsystem: http
tags: [spool, worker-handler, wr-04, cross-shard-collision, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-27
    provides: "exchange.blood SSE threading and shard-qualified identity patterns for shard-less layers"
  - phase: 02-http-routing-and-channels
    plan: 02-28
    provides: "spool_cap single rule (spool requires positive explicit max_bytes) at registration and dispatch"
provides:
  - "Process-unique spool token in the spool_file_name shard slot for every shard-less spooling layer (HttpWorkerHandler.SpoolingSse, HttpWorkerHandler.Spooling, HttpExchange.ConfiguredSpooling, HttpExchange.ConfiguredSpoolingAssets): a Mutex counter seeded once from Crypto CSPRNG bytes, so identical reactor-local conn/request ids on different shards can no longer collide on one .part path"
  - "Exchange on_close cleanup keyed by the in-flight token map (spool_token_begin/end/cleanup): a shard-less exchange removes exactly its own request's spool file, never another request's"
  - "Shard-knowing inline spool paths unchanged: ShardSpooling/ShardSpoolingAssets/ShardSpoolingAssetsSse still pass real shard_id and spool_file_name format `kardio-<shard>-<conn>-<request>.part` is untouched"
affects: [02-30]

actuals:
  tokens: 5316
  tasks: 2
  commits: 4
  plan_head_before: 808430bcd872833b3c2bf08b9dde69502ed288ae
  plan_head_after: 9f1eb6596a895c9589d8ccec6d61d62823095eb6

tech-stack:
  added: []
  patterns:
    - "Shard-less spool identity is a process-unique token, not a guessed shard: worker handlers and configured non-shard exchanges pass next_spool_token(...) in the shard slot of spool_file_name; layers that know their shard keep passing shard_id"
    - "Lazy-once CSPRNG seed: the token counter draws its 64-bit seed from Crypto.random_bytes on first use (rechecked under the Mutex lock), because layer construction has no fails context for the Crypto call; production provides one shared worker-handler layer, so the counter is process-unique there and the seed space separates instances"
    - "Exchange cleanup reconstructs its own path from an in-flight (conn,request)->token map populated at handle and drained at handle exit/on_close, instead of recomputing a shard-0 path that no longer exists"

key-files:
  created: []
  modified:
    - src/http/exchange.blood
    - src/http/upload_tests.blood

key-decisions:
  - "Token state is Mutex<SpoolTokenState> { seeded, last, in_flight } rather than the plan's bare Mutex<u64>: the seeded flag implements lazy-once CSPRNG seeding inside handle's needs scope (typed CryptoError catch, fallback seed 1), and the in_flight map is what makes Task 2's acceptance (no literal-0 cleanup_spool_for_request) satisfiable for exchanges, whose on_close cannot recompute a counter token"
  - "All four shard-less spooling layers tokenized, not only the two named in the plan artifacts: HttpWorkerHandler.Spooling (plain) and HttpExchange.ConfiguredSpoolingAssets carry the identical hardcoded-0 bug (found by the Task 2 cleanup grep); leaving either would keep a live cross-shard collision path"
  - "Wrapping counter skips 0 and MAX (last >= MAX -> 1): no overflow trap, never emits the old shard-0 token value, monotonic for all practical request counts"
  - "Test level: Task 1 meets the PRIMARY bar (identical manual-meta WorkerHandler.handle dispatches, handler-encoded live spool paths distinct in MemFs); Task 2 meets its pinned bar at the enumerated path level (two held stores, own-file cleanup isolation) plus direct spool_token_cleanup coverage, because synchronous dispatch creates and cleans its file within one call so two in-flight dispatches cannot be held open in one thread"

patterns-established:
  - "Probe-handler evidence pattern: a test route handler encodes BodyState.Spooled{path,len} into its reply, letting tests observe spool identity during dispatch (before the unconditional cleanup) through the real worker-handler surface"

requirements-completed: [HTTP-13, HTTP-10]

coverage:
  - id: D1
    description: "Cross-shard worker spool collision closed: two worker-handler dispatches with identical manual conn/request ids produce distinct token-keyed .part paths (never kardio-0-), each cleaned up after its own dispatch"
    requirement: "HTTP-13"
    verification:
      - kind: unit
        ref: "src/http/upload_tests.blood#cross-shard identical ids worker spool distinct paths"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#spool token counter seeded from crypto distinct and monotonic"
        status: pass
    human_judgment: false
  - id: D2
    description: "Cleanup isolation on every exit: existing success/error/Abort/oversize spool cleanup suite green through the tokenized configured exchange, plus path-level own-file isolation and direct spool_token_cleanup coverage"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/upload_tests.blood#worker spool cleanup isolation identical ids remove only own file"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#configured exchange spool token cleanup removes only own file"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#spooling Http.Memory cleans temp files on success error abort and oversize"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#exchange close hook cleans deterministic spool file for request"
        status: pass
    human_judgment: false
  - id: D3
    description: "Inline shard spool naming unchanged: spool_file_name(3u64-class shard ids) format and existing shard-path assertions pass in the same run"
    requirement: "HTTP-13"
    verification:
      - kind: unit
        ref: "src/http/upload_tests.blood#body store plans enforce caps spool max and cleanup"
        status: pass
    human_judgment: false

duration: 6 min
completed: 2026-12-27
status: complete
commits: 4
plan_head_before: 808430bcd872833b3c2bf08b9dde69502ed288ae
plan_head_after: 9f1eb6596a895c9589d8ccec6d61d62823095eb6
---

# Phase 2 Plan 29: Worker Spool Unique Token (WR-04) Summary

**Worker-spooled bodies can no longer collide across shards: every shard-less spooling layer now puts a process-unique, Crypto-seeded counter token in the spool filename's shard slot instead of hardcoded 0, exchange cleanup removes only its own token-keyed file via an in-flight map, and shard-knowing paths keep their real shard ids.**

## Performance

- **Duration:** 6 min
- **Started:** 2026-12-27T17:39:04Z
- **Completed:** 2026-12-27T17:43:33Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments
- WR-04 closed at the two cited sites and the two same-class sites found by grep: `HttpWorkerHandler.SpoolingSse` (the production worker handler, one shared layer instance in `Http.run`), plain `HttpWorkerHandler.Spooling`, `HttpExchange.ConfiguredSpooling`, and `HttpExchange.ConfiguredSpoolingAssets` no longer pass literal `0u64` as shard_id. `grep -n "0u64" src/http/exchange.blood` shows no shard-slot literal in any worker/configured dispatch or cleanup region; `next_spool_token` has a definition plus the worker call sites (941, 1125), and `spool_token_begin` feeds both configured exchanges.
- Token discipline: `Mutex<SpoolTokenState>` seeded once from `Crypto.random_bytes(8)` big-endian on first draw (rechecked under lock; typed catch falls back to seed 1 only if the CSPRNG call itself fails), then monotonic `+1` skipping 0/MAX (no overflow trap). `spool_file_name` signature/format in upload.blood untouched (Test 3: existing `kardio-1-2-3.part` assertions green).
- Cleanup correctness (Task 2): dispatch still cleans its own `BodyStore` unconditionally on success/error/Abort; exchange `on_close` now resolves the request's token from the in-flight map and removes only that file (`spool_token_cleanup`), so a close for identical local ids on another shard cannot delete this request's body. No literal-0 `cleanup_spool_for_request` call remains (sites use token `t` or real `shard_id`).

## Test level achieved (pinned acceptance bars)

- **Task 1 — PRIMARY bar met:** `cross-shard identical ids worker spool distinct paths` drives `http.WorkerHandler.handle` twice through one provided `HttpWorkerHandler.SpoolingSse` layer in MemFs with a manually constructed identical `RequestMeta` (same ConnId slot/gen, same request_id 9) and different body lengths (5 vs 9). A probe route handler encodes the live `BodyState.Spooled{path,len}` into its reply, so the test observes the spool path *during* dispatch: paths are distinct, both end `-9.part`, neither contains `kardio-0-`, lens are 5/9 respectively, and the spool dir is empty after each dispatch. RED evidence: same test failed pre-fix with both paths equal to `spool/kardio-0-4294967303-9.part`. Supplementary direct test added: `spool token counter seeded from crypto distinct and monotonic` (priv fns are package-visible to the test file, proven by the passing compile/test).
- **Task 2 — pinned bar met at the enumerated fallback level, recorded here:** `worker spool cleanup isolation identical ids remove only own file` holds two token-keyed stores with identical conn/request, cleans the first by path, and asserts the second's file and bytes intact until its own cleanup; `configured exchange spool token cleanup removes only own file` drives the exact `spool_token_begin`/`spool_token_cleanup` helpers the `on_close` hooks call. Why not two in-flight *dispatches*: worker dispatch is synchronous (create → handler → unconditional cleanup inside one `handle` call), so a second dispatch cannot be held open while the first is in flight in one thread; the probe-handler evidence in Task 1 covers during-dispatch identity, and the existing success/error/Abort/oversize suite (now through tokenized `ConfiguredSpoolingAssets`) covers the exit paths. No production literal-0 cleanup caller remained after Task 1, so Task 2 needed no production change.

## Task Commits

Each task was executed test-first where applicable (RED test commit → GREEN fix commit):

1. **Task 1 (tracer): End-to-end cross-shard worker spool — identical local ids, distinct .part paths, isolated cleanup**
   - `aecc406` test(02-29): add failing cross-shard worker spool test
   - `287dcf9` fix(02-29): process-unique spool token for shard-less spooling layers
2. **Task 2: Spool cleanup regression — success/error/cancel/disconnect exits remove only own file**
   - `91545bd` test(02-29): add worker spool cleanup isolation regression
   - `9f1eb65` test(02-29): cover spool_token_cleanup own-file removal

**Plan metadata:** recorded in git log as `docs(02-29): complete worker spool unique token plan`

_Note: Tracer gate: after Task 1 GREEN, the tracer verify was re-run end-to-end (`blood test --json` upload+runtime 23/23, `blood check` ok, lint count 0) before expanding — automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized. ⚡ Tracer verified end-to-end — expanding._

## Files Created/Modified
- `src/http/exchange.blood` — `SpoolTokenState{seeded,last,in_flight}` + `new_spool_token_state`/`spool_token_seed`/`next_spool_token` (Crypto-seeded, lazy-once, monotonic), `spool_token_key`/`spool_token_begin`/`spool_token_end`/`spool_token_cleanup`; token state added to `SpoolingSse`, `Spooling`, `ConfiguredSpooling`, `ConfiguredSpoolingAssets`; configured `handle`/`on_close` rewired to begin/end/cleanup; shard layers untouched.
- `src/http/upload_tests.blood` — `ut_handle_spool` probe handler (encodes live spool path/len), `ut_worker_request`/`ut_empty_http_request`/`ut_outcome_text`/`ut_spool_path_of` helpers, cross-shard identical-id primary test, direct token test, cleanup-isolation test, `spool_token_cleanup` test.

## Decisions Made
- **Lazy-once seed instead of construction-time seed.** Layer construction has no `fails` context for `Crypto.random_bytes` (which fails with `CryptoError`); seeding on first draw inside `handle`'s needs scope keeps the failing call typed, with a recheck under the lock so racing first draws seed exactly once. The counter (not the seed timing) is what guarantees uniqueness for the single shared production layer; across instances the 64-bit CSPRNG seed separates them (Crypto.Memory remains deliberately deterministic, D-30).
- **In-flight map for exchanges only.** Worker handlers need no map (dispatch cleans its own store synchronously). Configured exchanges have `on_close`, which fires after/outside `handle` and cannot recompute a counter value — the map keyed by `conn-request` stores the token allocated in `handle`, drained at handle exit and consumed by `on_close`. Within one exchange instance conn/request are reactor-unique, so the key cannot alias a concurrent own request.
- **Tokenized all four shard-less layers.** The plan artifacts named two call sites; the Task 2 grep found plain `HttpWorkerHandler.Spooling` and `ConfiguredSpoolingAssets` (the `Http.Memory.Spooling` path) carrying the same literal 0. Fixing only the named two would leave live collision paths and literal-0 cleanup sites, failing Task 2 acceptance.
- **No upload.blood change.** The token occupies the existing shard slot of `spool_file_name(shard_or_token, conn, request)`; format, validation, and shard-path determinism (close-hook test at shard 4) are unchanged. Uniqueness never depends on reactor-local ids alone (counter) or wall-clock time (none used), per prohibitions.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical] Tokenized HttpWorkerHandler.Spooling and HttpExchange.ConfiguredSpoolingAssets in addition to the two named sites**
- **Found during:** Task 1 read_first grep + Task 2 cleanup grep
- **Issue:** Plan artifacts name `SpoolingSse` and `ConfiguredSpooling` (~1063 at planning time), but current HEAD also passes literal `0u64` shard in plain worker handler `Spooling` (exchange.blood ~1011 pre-edit) and in `ConfiguredSpoolingAssets` handle + on_close (the layer behind `Http.Memory.Spooling`). Leaving them keeps cross-shard .part collisions reachable and fails Task 2's "no literal 0u64 cleanup argument at any call site" criterion.
- **Fix:** Same token discipline on both layers (worker: counter only; configured exchange: begin/end/cleanup map).
- **Files modified:** src/http/exchange.blood
- **Verification:** full gate 584 picked / 584 passed (see Verification; final count includes Tasks 1–2 tests), lint count 0; `grep cleanup_spool_for_request` shows only token/shard arguments.
- **Committed in:** `287dcf9` (Task 1 GREEN)

**2. [Rule 1 - Bug] Lazy-once seeding replaces plan's construction-time seed wording**
- **Found during:** Task 1 (crypto API read)
- **Issue:** `Crypto.random_bytes` fails with `CryptoError`; a layer `let` initializer has no `fails` context to handle that, so construction-time seeding as literally described in the plan action is not expressible without an untyped fallback at construction.
- **Fix:** Seed drawn on first `next_spool_token` call from within `handle` (Crypto in layer needs), typed catch, rechecked under the Mutex lock — seeded exactly once per layer instance, documented in code.
- **Files modified:** src/http/exchange.blood
- **Verification:** primary + direct token tests pass under both Crypto.Memory (test) and the needs wiring used by Crypto.Live in runtime provide (check/lint/full suite green).
- **Committed in:** `287dcf9` (Task 1 GREEN)

---

**Total deviations:** 2 auto-fixed (Rule 2, Rule 1)
**Impact on plan:** Both deviations widen/strengthen the planned fix without changing any planned surface: same files, same `spool_file_name` slot, same acceptance greps (now stronger: zero literal-0 shard sites anywhere in exchange.blood spooling paths). No architectural change (Rule 4 not triggered): no new table/service/dependency; Mutex + existing Crypto API only (T-02-SC).

## Issues Encountered
- TDD evidence classifier (`gsd_run check tdd-red-evidence`) returns `INVALID_RED/invalid_record` for Blood `--json` reports (unsupported format — same limitation documented in 02-22/02-24/02-27/02-28). RED was proven semantically: exactly the target test failed on the planned assertion (`"spool/kardio-0-4294967303-9.part" == "spool/kardio-0-4294967303-9.part"`, upload_tests.blood:867 pre-fix), 21 passed / 1 failed / 0 refused on the combined suite.
- Direct token test initially refused `linear_not_consumed` (Mutex is linear): consumed via `Mutex.into_inner(move tokens)`; the cleanup-isolation test additionally had to consume before any `?` early-exit paths (reordered; refusal recorded in session, final suite green).
- Authentication gates: none occurred.

## TDD Gate Compliance

| Task | RED commit | GREEN commit | RED evidence (semantic) |
|------|-----------|-------------|-------------------------|
| 1 (tracer) | `aecc406` test(02-29) | `287dcf9` fix(02-29) | exit 1, picked 22, passed 21, failed 1, refused 0 — exactly the cross-shard test, identical `kardio-0-…-9.part` paths |
| 2 (auto) | n/a (test commits `91545bd`, `9f1eb65` are regression coverage on already-fixed token paths) | n/a | existing cleanup suite + new isolation tests green in final gate |

No REFACTOR commits (no cleanup needed). Each GREEN follows its RED in ancestry. Machine classifier limitation (Blood JSON unsupported) is disclosed above; semantic RED assessment: target test executed and failed on the planned assertion for the intended reason, with no compile/load faults in the new tests (the direct WorkerHandler.handle drive compiled and ran pre-fix, proving the manual-meta surface exists — the pinned fallback was therefore not needed for Task 1).

## Verification

| Command | Exit | Result |
|---------|------|--------|
| `blood test --json src/http/upload_tests.blood src/http/runtime_tests.blood` (Task 1 RED) | 1 | ok:false, picked 22, passed 21, failed 1, refused 0 — cross-shard test: identical `kardio-0-4294967303-9.part` paths |
| `blood test --json src/http/upload_tests.blood src/http/runtime_tests.blood` (Task 1 GREEN + tracer gate) | 0 | ok:true, picked 23, passed 23, failed 0 |
| `blood test --json src/http/upload_tests.blood src/http/runtime_tests.blood src/http/runtime_host_tests.blood` (Task 2) | 0 | ok:true, picked 42, passed 42, failed 0 (incl. cleanup-isolation + spool_token_cleanup tests) |
| `blood check && blood test && blood lint --json` (full gate, final) | 0 | check ok; picked 584 passed 584 failed 0 refused 0; lint `{"count":0,...}` |
| `blood test --json src/http/upload_tests.blood src/http/runtime_tests.blood src/http/runtime_host_tests.blood` (final, after `9f1eb65`) | 0 | ok:true, picked 42, passed 42, failed 0 |
| `grep -n "cleanup_spool_for_request" src/http/exchange.blood` | — | 4 sites: token `t` (spool_token_cleanup) + 3× real `shard_id`; no literal 0u64 |
| `grep -n "next_spool_token" src/http/exchange.blood` | — | definition (340) + spool_token_begin (377) + 2 worker call sites (941 SpoolingSse, 1125 Spooling) |
| `node scripts/check-presentation.mjs origin/main` | 0 | 0 errors, 0 warnings |

Docs-Impact: none - internal spool-naming correctness fix; `spool_file_name` format, CLI surface, templates, schemas, site and generated layout unchanged, so no presentation files needed updating (checker confirms 0/0).

## Known Stubs
None — stub scan (TODO/FIXME/placeholder patterns) over the realized diff is clean; every new helper (`next_spool_token`, `spool_token_begin/end/cleanup`, probe handler) is wired into production layers and exercised by the named tests above.

## Threat Flags
None — no new endpoints, auth paths, or trust-boundary surface beyond the plan's threat register; mitigation T-02-112 (worker spool naming tampering via cross-shard collision) is implemented by this diff. No new packages (T-02-SC respected: std.sync.Mutex + existing Crypto API only).

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Gap 02-13 T2 fully closed at HEAD: buffer part in 02-28 (WR-03), spool cross-shard part here (WR-04). Requirements marking stays with the verifier (`gap_closure: true` — ready-ids gate returns none for this plan).
- Ready for plan 02-30 (phase docs/presentation gate + live verification), which still owns the deferred SPEC zero-contract prose from 02-28 Deviation 2.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Files exist: `src/http/exchange.blood`, `src/http/upload_tests.blood`, `02-29-SUMMARY.md` — FOUND.
- Commits exist as ancestors of HEAD: `aecc406`, `287dcf9`, `91545bd`, `9f1eb65` — FOUND (4 measured from the plan ledger `808430b..HEAD`, matching SUMMARY `commits: 4`).
