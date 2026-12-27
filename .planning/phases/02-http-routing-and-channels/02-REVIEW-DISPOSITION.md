---
phase: 02
review: 02-REVIEW.md
titles: json
findings:
  - id: CR-01
    severity: critical
    disposition: fixed
    title: "Duplicate-route detection keys on the raw declared path, not the normalized, param-name-erased shape pkg/http compiles"
  - id: CR-02
    severity: critical
    disposition: fixed
    title: "Reserved health-route check is bypassed by a trailing slash the new normalization accepts"
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "`route_policy_for`/`select_body_plan` silently map unknown body plans to Worker/auto instead of returning the new error"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "Drain deferral (e547a6d) only waits for broker and realtime work — SSE streams and inline reactor requests still hit immediate listener shutdown"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "SSE staging-cap rejection silently opens a dead 200 stream instead of aborting"
  - id: WR-04
    severity: warning
    disposition: fixed
    title: "Spool-token in-flight map and on_close cleanup can never fire (necessity)"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "`discard_staged` after a failed SSE open is always a no-op (necessity)"
  - id: WR-06
    severity: warning
    disposition: fixed
    title: "Poll modify-failure drops bookkeeping, wedging the fd on the Register path"
  - id: WR-07
    severity: warning
    disposition: fixed
    title: "Two `normalize_route_pattern` implementations diverge after the trailing-slash change"
  - id: IN-01
    severity: info
    disposition: fixed
    title: "`rt_io_error_is_would_block` is dead in production code; the classifier duplicates its match"
  - id: IN-02
    severity: info
    disposition: fixed
    title: "`spool_cap`'s second zero check is unreachable"
  - id: IN-03
    severity: info
    disposition: fixed
    title: "Zero-timeout positive-value assertion in limits tests is vacuous for three of four fields"
  - id: IN-04
    severity: info
    disposition: deferred
    title: "`SseRuntime.Memory.activate` and `open_descriptor` are ~80-line duplicate bodies"
  - id: IN-05
    severity: info
    disposition: fixed
    title: "Spool-token seeding silently degenerates to a shared counter starting at 1 when Crypto fails"
---

# Phase 02 — Review Disposition (gap-closure review, 2026-12-27)

Scope: `02-REVIEW.md` gap-scope review (diff 427276e..HEAD, plans 02-21..02-30 + drain fix e547a6d). This ledger supersedes the baseline disposition (same filename/IDs reused by the new review for different findings — title-matching rule applies). Baseline findings fixed by gap plans: CR-01..03, WR-02..05, WR-09, WR-10, WR-12..14, WR-17. Baseline findings still open and carried forward as disclosed warnings (see 02-30 body-WR ledger): WR-01 telemetry shard key, WR-06 profile fail-open, WR-07 placeholder secret, WR-08 health Clock.sleep, WR-11/WR-18 asset edges, WR-15 scaffold mime, WR-16 pending upgrade leak. Baseline review text remains in git history.

| ID | Severity | Disposition | Source |
|----|----------|-------------|--------|
| CR-01 | critical | fixed | ck_route_shape + param-slot registry in checks.blood; tests checks_phase2_tests (trailing-slash, param-rename, cross-method slot) |
| CR-02 | critical | fixed | health_route_reserved against normalized path at all 3 sites; test reserved trailing slash |
| WR-01 | warning | fixed | unknown body_plan rejected by name in route_policy_for and select_body_plan; limits test |
| WR-02 | warning | fixed | RuntimeDrain.Live now needs SseRuntime; first-loop predicate includes SseRuntime.active_count (streams notified at begin_drain stay counted until close); SSE-active drain deferral test; inline health served while listeners up |
| WR-03 | warning | fixed | exchange_stage_sse checks has_staged after stage; cap -> 503 problem; exchange-level cap test in sse_tests |
| WR-04 | warning | fixed | in-flight map deleted; configured exchanges use next_spool_token counter directly; upload test rewritten to counter+cleanup_spool_for_request |
| WR-05 | warning | fixed | discard_staged no-op calls removed from both SSE on_send hooks (activate always takes staged first) |
| WR-06 | warning | fixed | poll Modify failure leaves registered unchanged (retry Modify next iteration); realtime tests green |
| WR-07 | warning | fixed | routes.blood normalize mirrors cli trailing-slash// rule; runtime_tests cases |
| IN-01 | info | fixed | rt_send_attempt_of starts from rt_io_error_is_would_block + EINTR layer |
| IN-02 | info | fixed | unreachable second spool_cap zero check removed (invariant comment) |
| IN-03 | info | fixed | limits zero-timeout test asserts the just-set field per iteration |
| IN-04 | info | deferred | ~80-line activate/open_descriptor dedupe deferred: both copies patched identically in this diff and covered by sse_tests; refactor risk outweighs benefit at phase close — follow-up candidate |
| IN-05 | info | fixed | next_spool_token only marks seeded when CSPRNG bytes drawn (retries next call) |
