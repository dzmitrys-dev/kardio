---
phase: 02-http-routing-and-channels
plan: 27
subsystem: http
tags: [sse, shard-key, sse-runtime, hub, wr-13, cr-03, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-14
    provides: "SSE descriptors map to http.Outcome.Sse with Hub-backed SseRuntime.Memory shared across shards (T4 truth left CR-03/WR-13 open)"
provides:
  - "Shard-qualified SseStreamKey { shard_id, conn_id, request_id, start_ns }: sse_stream_key(meta, shard_id) and sse_close_stream(meta, shard_id, reason) at every stage/activate/close site, so identical reactor-local ids on different shards can never cross-activate or cross-close through the one shared SseRuntime.Memory"
  - "Replacement ordering fixed (WR-13): activate/open_descriptor remove the old SseConnState and Hub.clear_connection(old) before subscribing the replacement and pushing its state, so a replacement's new subscription survives and receives broadcasts"
  - "Staged descriptors bounded (SSE_MAX_STAGED=1024, reject-new, never evict) and discarded on every non-open exit: sse_close_stream + Memory.close_request drop never-activated entries, exchange on_send hooks discard on failed activation"
  - "Dedicated SSE message cap: sse_runtime_config maps max_message_bytes from SSE_MAX_MESSAGE_BYTES and max_pending_bytes separately from limits.sse_max_queue_bytes; queue 0 means unbounded pending in all pending-byte guards"
affects: [02-28]

actuals:
  tokens: 11262
  tasks: 3
  commits: 3
  plan_head_before: 5b9209b99430b40767f6da8391dbc905eb81f121
  plan_head_after: 5ed7567a99a451124cbff75188e2470d989bb3f8

tech-stack:
  added: []
  patterns:
    - "Stream identity is shard-qualified end to end: the shard that stages a descriptor is the shard that activates/closes it (key shard == activating shard); the single staging point is the shard-knowing exchange handle, never the shard-less worker handler"
    - "Replacement clears before it subscribes: old connection state is removed and its Hub subscriptions cleared before the new Hub.subscribe and SseConnState push, in both activate and open_descriptor"
    - "Bounded staging is reject-new: a full staged list refuses new keys without evicting in-flight descriptors, and activation of a rejected key fails NoDescriptor instead of opening with a foreign descriptor"

key-files:
  created: []
  modified:
    - src/http/sse.blood
    - src/http/exchange.blood
    - src/http/sse_tests.blood
    - src/http/memory.blood

key-decisions:
  - "Worker handler staging removed after hook trace: pkg/http 0.0.24 registers stream routes with the default Buffer body plan (RouterBuilder.add_stream) and answer_stream offloads only BodyPlan.Worker requests, so SSE requests dispatch inline through the shard exchange and never reach HttpWorkerHandler.SpoolingSse in production; the shard exchange handle is therefore the single shard-qualified staging point (activate in its on_send), and the worker returns Outcome.Sse unstaged with the trace recorded in its layer doc. If stream routes ever become Worker-plan, the handler must gain the owning shard (broker lane) before it may stage"
  - "ConfiguredSse gained an explicit shard_id parameter (Http.Memory.Sse passes shard 0): staging, activation and close all use the exchange instance's shard instead of a hardcoded 0u64 literal in exchange.blood"
  - "No new [server.limits] key and no limits.blood/to_sse_config change: the dedicated SSE_MAX_MESSAGE_BYTES constant already exists; plan 02-28 owns the config surface (WR-02 remainder)"
  - "Overflow/initial-frame collection now runs before subscribing in activate/open_descriptor, so a QueueOverflow replacement leaves the old connection untouched and never subscribes a descriptor it will not open"

patterns-established:
  - "Exchange-level two-shard drive pattern: sequential inner provide blocks of HttpExchange.ConfiguredSse(shard 0/1) over one shared outer Hub/SseRuntime, driven by http.call_exchange with identical fresh-session metas (NO_CONN_ID, request_id from 1) — only the shard_id differs"

requirements-completed: [RT-03, HTTP-10]

coverage:
  - id: D1
    description: "Multi-shard identical-local-id SSE isolation: two descriptors with identical (conn, request, start) differing only in shard_id stage through one shared SseRuntime.Memory, activate in reverse order with only their own topic/filter/initial frame, and close_request tears down only its own shard"
    requirement: "RT-03"
    verification:
      - kind: unit
        ref: "src/http/sse_tests.blood#sse multi-shard identical local ids stage activate and close isolated per shard"
        status: pass
      - kind: integration
        ref: "src/http/sse_tests.blood#sse exchange shards with identical meta open only their own descriptors"
        status: pass
    human_judgment: false
  - id: D2
    description: "Replacement never wipes new subscriptions; staged descriptors are discarded on close/failure exits and capped at SSE_MAX_STAGED=1024 with reject-new semantics"
    requirement: "RT-03"
    verification:
      - kind: unit
        ref: "src/http/sse_tests.blood#sse replacement activation keeps new subscription and discards old topic"
        status: pass
      - kind: unit
        ref: "src/http/sse_tests.blood#sse staged descriptor discarded on close and explicit discard"
        status: pass
      - kind: unit
        ref: "src/http/sse_tests.blood#sse staged list capped at SSE_MAX_STAGED rejects new without evicting"
        status: pass
    human_judgment: false
  - id: D3
    description: "SSE message cap is dedicated (SSE_MAX_MESSAGE_BYTES) and distinct from the queue cap; sse_max_queue_bytes=0 means unbounded pending, never reject-all"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/sse_tests.blood#sse runtime config dedicated message cap distinct from queue cap"
        status: pass
      - kind: unit
        ref: "src/http/sse_tests.blood#sse zero queue cap means unbounded pending not reject-all"
        status: pass
    human_judgment: false

duration: 8 min
completed: 2026-12-27
status: complete
commits: 3
plan_head_before: 5b9209b99430b40767f6da8391dbc905eb81f121
plan_head_after: 5ed7567a99a451124cbff75188e2470d989bb3f8
---

# Phase 2 Plan 27: Shard-Qualified SSE Stream Keys (CR-03 + WR-13) Summary

**SSE stream identity is now shard-qualified end to end: identical reactor-local conn/request/start ids on different shards stage, activate, and close independently through the one shared SseRuntime.Memory, replacement activation no longer wipes its own new Hub subscription, staged descriptors are capped (1024, reject-new) and discarded on failure exits, and the SSE message cap is dedicated with queue-0 meaning unbounded pending.**

## Performance

- **Duration:** 8 min
- **Started:** 2026-12-27T17:18:40Z
- **Completed:** 2026-12-27T17:26:00Z
- **Tasks:** 3
- **Files modified:** 4

## Accomplishments
- CR-03 closed: `SseStreamKey` carries `shard_id`; `sse_stream_key(meta, shard_id)` / `sse_close_stream(meta, shard_id, reason)` threaded through `exchange_stage_sse`, shard exchange handle/on_send/on_close, and `ConfiguredSse` (now shard-parameterized). Zero meta-only `sse_stream_key(meta)` calls remain; no `sse_open_stream(meta, 0u64)` literal remains in exchange.blood (3 shard-qualified call sites).
- WR-13 closed: in both `activate` and `open_descriptor` the old `SseConnState` is removed and `Hub.clear_connection(old)` runs before the replacement subscribes and its state is pushed; a replaced connection receives broadcasts on the new topic only, with exactly one conn state.
- Staged-descriptor lifecycle closed: `SSE_MAX_STAGED = 1024` reject-new cap in `stage`/`open_descriptor` (never evicts; rejected activation fails `NoDescriptor`); `discard_staged` wired at `sse_close_stream`, `Memory.close_request`, and both exchange `on_send` failure exits; every activate non-Opened arm consumes the staged entry.
- HTTP-10 SSE zero/message-cap probe resolved: `sse_runtime_config` maps `max_message_bytes` from `SSE_MAX_MESSAGE_BYTES` and `max_pending_bytes` from `limits.sse_max_queue_bytes` as two distinct sources; pending-byte guards (`sse_collect_initial`, `adapter_push_to`, `begin_drain`) treat 0 as unbounded (`cap > 0u64 &&`, mirroring hub.blood:563).

## Test level achieved (pinned acceptance bar)

The pinned bar is met and exceeded: **both** levels run.

- **Runtime level (pinned minimum):** `sse multi-shard identical local ids stage activate and close isolated per shard` stages A (shard 0) and B (shard 1) with keys identical except `shard_id` (conn=7-raw, req=9, start=1 via `st_meta` + `sse_stream_key(meta, shard)`) through one shared `SseRuntime.Memory`, activates shard 1 first (old first-equal `sse_take_staged` would have handed it A's descriptor), asserts B's topic/initial frame only, then A's, then `close_request(key0)` isolates shard 1's live subscription/broadcasts.
- **Exchange level (attempted first, achieved):** hook order traced in pkg/http 0.0.24 source (`answer_stream` offloads only `BodyPlan.Worker`; `add_stream` routes default to `Buffer`), then driven end-to-end: `sse exchange shards with identical meta open only their own descriptors` runs two sequential `ConfiguredSse(shard 0/1)` inner provides over one shared Hub/SseRuntime with identical fresh-session metas from `http.call_exchange`. Harness limitation encountered and recorded: the `StSseRoutes` test double's direct-`call_exchange` path-param extraction returns its default id=1 for `/orders/2/events` (both calls would legitimately subscribe topic orders/1), so shard 1 drives `/guarded/events` (own guarded topic, broadcast-proven per shard) instead; the simultaneous-staging race itself is proven at runtime level above, since any exchange handle+on_send pair stages and activates atomically per call.

## Task Commits

Each task was committed atomically:

1. **Task 1: End-to-end multi-shard identical-local-id SSE — stage/activate/close isolated per shard** - `33f5177` (feat)
2. **Task 2: Replacement ordering + staged discard on failure + staged cap** - `375ebbf` (fix)
3. **Task 3: SSE dedicated message cap distinct from queue cap + zero-queue semantics** - `5ed7567` (fix)

**Plan metadata:** recorded in the separate docs commit for this plan.

## Files Created/Modified
- `src/http/sse.blood` - `SseStreamKey.shard_id`, `sse_stream_key(meta, shard_id)`, `sse_close_stream(meta, shard_id, reason)`, shard-inclusive `sse_stream_key_eq`, clear-before-subscribe ordering in activate/open_descriptor, `SSE_MAX_STAGED` cap, `close_request` staged-drop, dedicated message cap + zero-unbounded pending guards in `sse_runtime_config` consumers
- `src/http/exchange.blood` - `exchange_stage_sse(meta, shard_id, outcome)` threaded from shard-knowing hooks only; `ConfiguredSse(limits, shard_id)`; worker handler unstaged with hook-trace doc; `discard_staged` on failed `on_send` in both SSE exchanges
- `src/http/sse_tests.blood` - multi-shard identical-id runtime test, exchange-level two-shard test, replacement-delivery, discard-on-close, staged-cap, dedicated-message-cap, and zero-queue tests; `st_key` now shard-qualified
- `src/http/memory.blood` - `Http.Memory.Sse` passes its single in-memory shard (0) to `ConfiguredSse` (Rule 3 caller update, see Deviations)

## Decisions Made
- Worker handler (`HttpWorkerHandler.SpoolingSse`) no longer stages descriptors. Executor hook trace in pkg/http 0.0.24 (`server/exchange.blood` `answer_stream` + `app/router.blood` `add_stream`): stream routes carry the default `Buffer` body plan and offload fires only for `BodyPlan.Worker`, so SSE dispatch is inline on the owning reactor and the shard exchange `handle` is the single shard-qualified staging point (activation in that shard's `on_send`). A worker handle has no shard identity; staging there with any guessed shard would reintroduce CR-03. The trace and the precondition for any future Worker-plan stream routes are recorded in the layer doc comment.
- `ConfiguredSse` takes `shard_id` explicitly rather than hardcoding shard 0 at its hooks; the in-memory `Http.Memory.Sse` layer passes 0 as its defined single-shard identity.
- Initial-frame overflow is now detected before subscribing in activate/open_descriptor, so a failed (`QueueOverflow`) replacement leaves the existing connection untouched instead of subscribing then unsubscribing.
- No new `[server.limits]` key and no `limits.blood`/`to_sse_config` change (plan 02-28 owns that surface; noted in code comment and here per plan scoping).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Parameterized HttpExchange.ConfiguredSse with shard_id; updated its sole caller in memory.blood**
- **Found during:** Task 1 (multi-shard staging)
- **Issue:** `ConfiguredSse` hardcoded shard 0 in `on_send` and staged meta-only; threading a real shard identity through it (acceptance: no `sse_open_stream(meta, 0u64)` in exchange.blood) requires a layer parameter, whose only caller is `Http.Memory.Sse` in `src/http/memory.blood` (outside the plan's files_modified).
- **Fix:** `HttpExchange.ConfiguredSse(limits, shard_id)`; `memory.blood` passes `0u64` with a comment naming it the single in-memory exchange's shard.
- **Files modified:** src/http/memory.blood, src/http/exchange.blood
- **Verification:** `blood test --json src/http/sse_tests.blood src/http/hub_tests.blood` passes (Http.Memory.Sse suites included); full `blood test` 567 passed.
- **Committed in:** `33f5177` (Task 1 commit)

---

**Total deviations:** 1 auto-fixed (1 Rule 3 blocking)
**Impact on plan:** Caller signature update only; no scope creep. The worker-handler unstaging is the plan's own traced alternative branch, recorded under Decisions.

## Issues Encountered
- Exchange-drive first attempt used `/orders/2/events` for shard 1 and failed `subscription_count(topic1) == 1` (actual 2): the `StSseRoutes` test double defaults the extracted path id to 1 on the direct `call_exchange` path, so both shards legitimately carried the orders/1 descriptor. Switched shard 1 to `/guarded/events` (distinct hardcoded topic) and proved isolation by per-shard broadcast/drain; recorded above under Test level. No production code was affected.
- TDD RED evidence per task was captured before each implementation: Task 1 compile rejection of the unknown `shard_id` field; Task 2 compile failure on missing `SSE_MAX_STAGED`; Task 3 two clean assertion failures (`1024 != 65536`, `0 != 65536`) on the conflated message cap.

## Verification

- `blood test --json src/http/sse_tests.blood src/http/hub_tests.blood` — ok:true, 27 passed, 0 failed (final run).
- `blood check && blood test && blood lint --json` — check ok; picked 567, passed 567, failed 0; lint `{"count":0,...}` (final run).
- Greps: `sse_stream_key(meta)` 0 matches in sse/exchange; `pub shard_id` at sse.blood:503; `sse_stream_key(meta, ` 3 call sites; `sse_open_stream(meta, 0u64)|sse_close_stream(meta, reason)` 0 matches; activate region line order clear_connection → subscribe → push verified.

Docs-Impact: none - internal pre-alpha runtime key/lifecycle fix (SseStreamKey has no stability guarantee); no CLI, public generated-app surface, docs, template, site or schema changes, so no presentation files needed updating.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- CR-03 and WR-13 closed at HEAD; 02-14 T4 and the SSE part of 02-13 T1 (WR-02) truths satisfied. Remaining WR-02 surface (limits.blood zero mapping, `to_sse_config`) belongs to plan 02-28 per scope notes in both plans.
- No blockers. Worker-plan SSE stream routes would need broker-lane shard threading before staging (recorded in the worker layer doc); not reachable with current `add_stream` registration.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- All modified files exist on disk: src/http/sse.blood, src/http/exchange.blood, src/http/sse_tests.blood, src/http/memory.blood.
- All task commits are ancestors of HEAD: 33f5177, 375ebbf, 5ed7567.
