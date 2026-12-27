---
phase: 02-http-routing-and-channels
reviewed: 2026-12-27T18:16:05Z
depth: standard
files_reviewed: 29
files_reviewed_list:
  - src/cli/checks.blood
  - src/cli/checks_phase2_tests.blood
  - src/cli/lower.blood
  - src/cli/lower_tests.blood
  - src/cli/parse.blood
  - src/cli/parse_tests.blood
  - src/cli/project.blood
  - src/cli/templates.blood
  - src/cli/templates_tests.blood
  - src/cli/workspace_tests.blood
  - src/http/exchange.blood
  - src/http/health_tests.blood
  - src/http/limits.blood
  - src/http/limits_tests.blood
  - src/http/memory.blood
  - src/http/realtime.blood
  - src/http/realtime_tests.blood
  - src/http/runtime.blood
  - src/http/runtime_host_tests.blood
  - src/http/runtime_tests.blood
  - src/http/session.blood
  - src/http/session_tests.blood
  - src/http/sse.blood
  - src/http/sse_tests.blood
  - src/http/upload.blood
  - src/http/upload_tests.blood
  - tests/fixtures/app_workspace/app/app/generated/routes.blood
  - tests/fixtures/app_workspace/app/app/generated/server.blood
  - tests/fixtures/app_workspace/app/.kardio/generated.json
findings:
  critical: 2
  warning: 7
  info: 5
  total: 14
  necessity: 2
status: issues_found
---

# Phase 02: Code Review Report

**Reviewed:** 2026-12-27T18:16:05Z
**Depth:** standard
**Files Reviewed:** 29
**Status:** issues_found

## Summary

Gap-closure scope only: diff `427276e..HEAD` (plans 02-21..02-30 plus drain
fix `e547a6d`) in the 29 listed files. The necessity rubric
(`necessity-review.md`) was read and applied at standard depth; two findings
carry `Category: necessity`. No `<structural_findings>` block and no external
reviewer evidence were provided, so every finding below is a narrative
(AI reviewer) finding from direct code reading, cross-referenced into callees
(`src/http/routes.blood`, `src/http/health.blood`, `src/cli/analysis.blood`)
where a changed line's correctness depends on them. Per instructions, the
security register audit (T-02-99..113, already SECURED) was not re-litigated;
session/health-token security behavior is only noted where a code bug
contradicts its own documented contract.

The suite is green at HEAD, but two check-time defects survive it: duplicate
and reserved-health detection key on the raw declared path while lowering
canonicalizes it, so apps that `kardio check` accepts fail at
`RouterBuilder.compile`/registration during boot — and one Phase 2 test
(checks_phase2_tests.blood:344) pins the wrong expectation. The remaining
warnings are in the new spool-token, SSE staging, poll-reconcile, drain-deferral
and zero-limit paths.

## Narrative Findings (AI reviewer)

All findings in the sections below are narrative findings from direct review
of the gap-closure diff; there is no structural (fallow) pre-pass section
because none was provided.

## Critical Issues

### CR-01: Duplicate-route detection keys on the raw declared path, not the normalized, param-name-erased shape pkg/http compiles

**File:** `src/cli/checks.blood:3453-3469, 3530-3545, 3630-3645`
**Issue:** The new `ck_effective_route_key` (checks.blood:316-321) is fed the
raw `r.path`/`c.path`/`st.path`, although its own comment (311-315) promises
"the normalized pattern". Three concrete collisions therefore pass
`kardio check` and fail at boot (`http.RouteConflict` is caught as a startup
failure at runtime.blood:1569-1571, exit 1 at 1577-1582):

1. Trailing slash: `get "/api"` and `get "/api/"` (or grouped `get "/"` under
   `/api` vs literal `get "/api/"`) key as `GET /api` vs `GET /api/`, but
   `normalize_route_pattern` now strips one trailing slash
   (parse.blood:2708-2714) and lowering registers both with pattern `/api`
   (lower.blood:1257-1270) — compile-time `Duplicate`.
2. Param renames, same effective method: `channel "/a/:id"` +
   `stream "/a/:other"` key differently, yet both lower to GET
   `/a/{id}` / `/a/{other}`. pkg/http's compiler treats same-method routes
   differing only in param name as `Duplicate` (normalized path erases param
   names). checks_phase2_tests.blood:344 currently asserts this pair is clean,
   pinning the bug.
3. Param-slot name mismatches across methods: `get "/users/:id"` +
   `post "/users/:user_id"` (also `/users/:a/posts` GET vs
   `/users/:b/comments` POST) are keyed apart by effective method, but the
   pkg/http trie has one method-agnostic param slot per position, so a name
   mismatch fails compile with `AmbiguousParam` regardless of method or
   suffix.

**Fix:** Key duplicates on the pkg/http-normalized, param-name-erased shape
plus a param-slot registry, e.g. build `shape` by erasing each `:name`/`*name`
segment of `normalize_route_pattern(path)` to `{}`/`{*}`, flag
`(effective_method, shape)` collisions as today, and additionally record
`(erased_prefix_shape, slot_index, slot_kind) -> param_name` across *all*
routes/channels/streams (any method): a name mismatch at the same slot is a
duplicate diagnostic. Update the test at checks_phase2_tests.blood:344 to
expect a diagnostic for the `:id`/`:other` pair, and add trailing-slash and
cross-method slot-mismatch cases. Keep same-name-different-method pairs
(`get`+`post "/users/:id"`) and literal-vs-param slots allowed.

### CR-02: Reserved health-route check is bypassed by a trailing slash the new normalization accepts

**File:** `src/cli/checks.blood:3470, 3546, 3646`
**Issue:** `health_route_reserved` (health.blood:571-576) compares the raw
path for exact equality with `/health/live` / `/health/ready`. Since
02-25, `get "/health/live/"` is a *valid* pattern (`normalize_route_pattern`
strips the single trailing slash, parse.blood:2708-2714) — so it draws
neither an invalid-pattern nor a reserved-route diagnostic — but lowering
registers it with pattern `/health/live` (lower.blood:1257-1265), colliding
with the built-in spec (health.blood:581-606) at route registration and
failing startup. The grouped form (`group "/health" { get "/live/" => ... }`,
joined path `/health/live/`) bypasses the same way, for routes, channels and
streams alike.

**Fix:** Test reservation against the normalized path at all three call
sites, e.g. compute `let np = normalize_route_pattern(r.path) ?? r.path.clone()`
in `kardio.cli` (the namespace that owns the stripping implementation) and
pass `np` to `health_route_reserved`; add check tests for
`get "/health/live/" => x` and the grouped spelling for each kind.

## Warnings

### WR-01: `route_policy_for`/`select_body_plan` silently map unknown body plans to Worker/auto instead of returning the new error

**File:** `src/http/limits.blood:757-781, 694-723`
**Issue:** `route_policy_for` became fallible in this diff so registration can
reject a spool-zero plan (`LimitError` is propagated as
`InvalidPattern` at exchange.blood:76-84), but an unknown plan name falls into
the final `else` and registers as `Worker`; `select_body_plan` likewise falls
through to threshold auto-selection for any name other than
buffer/spool/pipe/worker. The routes.blood parse path validates names earlier
(and `merge_route_limits` at limits.blood:610-618 validates its input), but
`EffectiveRouteLimits` is a public struct with public fields, so programmatic
callers bypassing `merge_route_limits` get silent misconfiguration instead of
the named `body_plan` error the new `Result` channel exists to surface.

**Fix:** Validate `plan_name` in both functions: at the top of
`route_policy_for`, `if !validate_body_plan_name(plan_name) { return Result.Err(LimitError { field: "body_plan", message: "unknown body_plan; expected buffer, spool, pipe or worker" }) }`, and in `select_body_plan` return the same `Err` for an explicit unknown name instead of falling through.

### WR-02: Drain deferral (e547a6d) only waits for broker and realtime work — SSE streams and inline reactor requests still hit immediate listener shutdown

**File:** `src/http/runtime.blood:1648-1660`
**Issue:** The new pre-shutdown loop breaks when
`WorkerBroker.in_flight() == 0 && RealtimeRuntime.active_count() == 0`.
SSE streams live in `SseRuntime` (`active_count`, sse.blood:1221-1223) and
are invisible to both counters, and inline reactor requests (explicit
buffer/pipe/spool plans, health routes) never register with the broker —
`RequestScopes.register` is only called on broker admission
(runtime.blood:505). So with only an SSE stream or only an inline handler in
flight, `run_drain` calls `ListenerSet.shutdown_all()` immediately — the
exact unobservable-readiness window e547a6d set out to remove, just not for
the broker-job case its new test covers (runtime_host_tests.blood:1003+).
`RuntimeDrain.Live` does not even declare `SseRuntime` in its needs
(runtime.blood:1601-1611).

**Fix:** Add `SseRuntime` to `RuntimeDrain.Live` needs and include
`SseRuntime.active_count() == 0u64` in the first-loop predicate; for inline
work, either register an in-flight counter/scope in the exchange handle path
(counted by the same loop) or explicitly narrow the comment/test claim to
broker+realtime work and add an SSE-only drain test proving the chosen
semantics.

### WR-03: SSE staging-cap rejection silently opens a dead 200 stream instead of aborting

**File:** `src/http/sse.blood:948-966; src/http/exchange.blood:680-695, 895-901`
**Issue:** `SseRuntime.Memory.stage` drops the descriptor silently once
`SSE_MAX_STAGED` is reached (sse.blood:959-963) and returns `()` — the
contract at sse.blood:31-35 claims "activation of a rejected key fails
`NoDescriptor` and the stream aborts safely". It does not abort: `stage`
cannot signal, `exchange_stage_sse` returns the `Sse` outcome regardless
(exchange.blood:689-690, unlike the draining branch right above it which
converts to 503), the 200 SSE head is produced by `outcome_to_http`, and
`on_send`'s `discard_staged` after a failed `sse_open_stream` removes
nothing (see WR-05). The client gets an open, heartbeat-only stream with its
initial frames and subscription silently lost.

**Fix:** Make staging report admission (e.g. `stage(...) -> bool`, or check
`SseRuntime.has_staged(key)` immediately after staging in
`exchange_stage_sse`) and convert a rejected stage to the same 503
`server_draining`-style problem the draining branch already returns, before
`outcome_to_http` runs. Add an exchange-level test at the cap, not only the
runtime-level `activate == NoDescriptor` assertion (sse_tests.blood:530-548).

### WR-04: Already-defended-elsewhere — spool-token in-flight map and on_close cleanup can never fire

**File:** `src/http/exchange.blood:372-407, 1205-1218, 1238-1251`
**Category:** necessity
**Issue:** `ConfiguredSpooling`/`ConfiguredSpoolingAssets.handle` call
`spool_token_begin` (inserts `(conn,request) -> token`), run dispatch, then
immediately call `spool_token_end` (removes the same key) before returning.
The `on_close` hook's `spool_token_cleanup` therefore always looks up a
missing key. It is doubly dead: `exchange_dispatch_with_session_spooling`
already cleans the spool file synchronously on every path that creates one
(`BodyStore.cleanup(move store)`, exchange.blood:440-442), so there is never
a leftover file for `on_close` to remove — and simply deleting `spool_token_end`
would leak a map entry per request, since `on_close` is not invoked on normal
completion. The counter (`next_spool_token`, used correctly by the worker
handlers) is the real WR-04 fix; the in-flight map defends against a state
dispatch already prevents. The direct helper test
(upload_tests.blood:903-937) exercises begin/cleanup in isolation and masks
that the integrated handle path removes the entry first.

**Fix:** Delete `SpoolTokenState.in_flight`, `spool_token_begin`,
`spool_token_end` and `spool_token_cleanup`; in the two configured exchanges
pass `next_spool_token(spool_tokens)` straight into dispatch (as the worker
handlers do) and revert `on_close` to `exchange_on_close` only. Keep the
cross-request path-distinctness tests, which exercise the counter, not the map.

### WR-05: Already-defended-elsewhere — `discard_staged` after a failed SSE open is always a no-op

**File:** `src/http/exchange.blood:895-899, 969-973`
**Category:** necessity
**Issue:** Both SSE `on_send` hooks call
`SseRuntime.discard_staged(...)` when `sse_open_stream` returns false.
Tracing `SseRuntime.Memory.activate` (sse.blood:993-1072): the draining
branch takes the staged descriptor (996-999), every other failure return
(`NoDescriptor`, `TopicLimit`, `QueueOverflow`, Hub subscribe error) happens
after `sse_take_staged` (1002) has already removed it, and the
stage-cap-rejected case never had an entry. The discard therefore always
removes nothing; it only misleads a reader into believing a stale descriptor
is cleaned up at this layer. (If a staged entry can survive to `on_send`, it
is because activation was never attempted — not this branch.)

**Fix:** Remove both `discard_staged` calls (and the `opened` binding if it
becomes unused), or restructure `activate` to leave the staged entry in place
on failure if a later retry/discard is genuinely intended — and test that
path. Do not keep a cleanup call that cannot clean anything.

### WR-06: Poll modify-failure drops bookkeeping, contradicting the stated retry contract and wedging the fd on the Register path

**File:** `src/http/realtime.blood:3252-3253, 3268-3291`
**Issue:** The reconcile loop's own comment promises "Failed calls leave the
bookkeeping unchanged so the next iteration retries the action"
(realtime.blood:3252-3253) — true for Register (not pushed on failure) and
Deregister (kept on failure), but the Modify arm's failure branch rebuilds
`registered` *without* the fd (3281-3290). A failed `Poll.modify` leaves the
poller's previous registration in place, so next iteration `rt_poll_reconcile`
sees an unregistered fd and emits `Register`; on the epoll-backed
`Poll.Live` (Linux target) `register` (EPOLL_CTL_ADD) on an already-registered
fd fails, the fd is never pushed back, and every loop retries Register while
the new write-interest is never applied. The pure-function tests
(realtime_tests.blood poll-reconcile cases) cover `rt_poll_reconcile` only,
not this live-loop failure path.

**Fix:** On modify failure leave `registered` unchanged (retry Modify next
iteration, as the comment says), or explicitly deregister-then-drop only
after a successful deregister. Apply the same treatment symmetrically so all
three arms keep the documented invariant.

### WR-07: Two `normalize_route_pattern` implementations diverge after the trailing-slash change

**File:** `src/cli/parse.blood:2701-2715; src/http/runtime_tests.blood:3-14`
**Issue:** The canonicalization added in 02-25 lives only in
`kardio.cli.normalize_route_pattern` (single trailing slash stripped, `//`
pre-rejected). The older public `kardio.normalize_route_pattern`
(src/http/routes.blood:149-162, not in the reviewed set but called by
runtime_tests.blood:3-14) was not updated: `kardio.normalize_route_pattern("/api/")`
still returns `None` (empty final segment) while
`kardio.cli.normalize_route_pattern("/api/")` returns `Some("/api")`, and the
runtime-side test has no trailing-slash cases to notice. Two same-named
public helpers with different semantics for the same pattern language is a
drift trap — CR-02's fix must pick the cli one deliberately.

**Fix:** Give both implementations the identical trailing-slash/`//` rule
(or delete one and re-export the other through the owning namespace), and
mirror the parse_tests trailing-slash assertions (parse_tests.blood:165-171)
in runtime_tests.blood so the two cannot silently diverge again.

## Info

### IN-01: `rt_io_error_is_would_block` is dead in production code; the classifier duplicates its match

**File:** `src/http/realtime.blood:1458-1473`
**Issue:** `rt_send_attempt_of` re-implements the `IoKind.WouldBlock` match
inline (adding the EINTR case) instead of calling `rt_io_error_is_would_block`;
the helper's only callers are its own unit tests (realtime_tests.blood:1261,
1310). Two definitions of "would block" can drift (e.g. a future
`Interrupted` kind added to one only).

**Fix:** Have `rt_send_attempt_of` start from `rt_io_error_is_would_block(err)`
and layer the EINTR check on top, or delete the helper and assert on
`rt_send_attempt_of` directly in tests.

### IN-02: `spool_cap`'s second zero check is unreachable

**File:** `src/http/limits.blood:642-652, 671-686`
**Issue:** After the `body_spool_bytes == 0` early return,
`plan_cap(limits.max_body, limits.body_spool_bytes)` is the spool bytes when
`max_body == 0` and `min(max_body, spool_bytes)` otherwise — positive in
both cases — so the `cap == 0u64` re-check (683-685) can never fire.

**Fix:** Remove the second check (keep the single named-field error), or
leave it as a one-line defensive comment stating the invariant it guards.

### IN-03: Zero-timeout positive-value assertion in limits tests is vacuous for three of four fields

**File:** `src/http/limits_tests.blood:682-690`
**Issue:** The loop sets each timeout field to `1` in turn, but then asserts
only `eff1.limits.idle_ms >= 1u64` (689) — true from the positive default
even if `read_progress_ms`/`write_ms`/`linger_ms` parsing were broken. The
rejection half of the loop (674-680) does verify each field by name; the
acceptance half does not.

**Fix:** Assert the just-set field's value per iteration (match on `field`
and compare `read_progress_ms`/`write_ms`/`linger_ms` respectively), not
`idle_ms` unconditionally.

### IN-04: `SseRuntime.Memory.activate` and `open_descriptor` are ~80-line duplicate bodies, patched twice in this diff

**File:** `src/http/sse.blood:993-1072, 1075-1169`
**Issue:** The replacement-ordering fix (WR-13), topic-parse deferral and
queue-overflow handling were applied identically to both functions; they now
differ only in how the descriptor is staged. Any future activation fix must
again be made twice, and the two copies have already shown they can drift
(the staging half differs).

**Fix:** Extract the shared post-staging activation body into one private
helper taking the taken descriptor, with `activate` = take-then-activate and
`open_descriptor` = stage-then-activate.

### IN-05: Spool-token seeding silently degenerates to a shared counter starting at 1 when Crypto fails

**File:** `src/http/exchange.blood:330-360`
**Issue:** `next_spool_token` catches `CryptoError` into `bytes = []`,
seeds from `spool_token_seed([])` = 1, and permanently marks the state
seeded. Every layer instance whose first `random_bytes` call fails therefore
walks the identical token sequence (2, 3, …), reintroducing exactly the
cross-instance path collision WR-04 exists to prevent — silently, and with
no retry of the CSPRNG on later calls.

**Fix:** Only mark `seeded = true` when at least one byte was drawn (retry
next call), or document the degraded counter explicitly at the catch site so
the "process-unique" claim (exchange.blood:303-317) is not made for the
failure path.

---

_Reviewed: 2026-12-27T18:16:05Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
