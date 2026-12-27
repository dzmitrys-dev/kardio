---
phase: 02
review: 02-REVIEW.md
titles: json
findings:
  - id: CR-01
    severity: critical
    disposition: open
    title: "Live WebSocket flush drops partially sent bytes and treats backpressure as a fatal I/O error"
  - id: CR-02
    severity: critical
    disposition: open
    title: "`Session.rotate()` followed by `Session.revoke()` leaves the previous session valid"
  - id: CR-03
    severity: critical
    disposition: open
    title: "SSE staged descriptor key is not shard-qualified, allowing cross-shard stream takeover"
  - id: WR-01
    severity: warning
    disposition: open
    title: "Telemetry request context key is not shard-qualified, mixing trace contexts across shards"
  - id: WR-02
    severity: warning
    disposition: open
    title: "The documented “0 = disabled/unbounded” limits contract is broken for pkg/http and SSE/WS/upload mappings"
  - id: WR-03
    severity: warning
    disposition: open
    title: "Explicit `body_plan = \"buffer\"` discards `body_buffer_bytes` cap"
  - id: WR-04
    severity: warning
    disposition: open
    title: "Worker spool paths hardcode `shard_id = 0`, causing cross-shard temp-file collisions"
  - id: WR-05
    severity: warning
    disposition: open
    title: "Generated channel adapters consume state before `handle_event`, so failed events skip `disconnect` cleanup"
  - id: WR-06
    severity: warning
    disposition: open
    title: "Unknown profiles fail open to the development ephemeral-key path"
  - id: WR-07
    severity: warning
    disposition: open
    title: "Placeholder-secret detection comparisons are unreachable and accept padded placeholders"
  - id: WR-08
    severity: warning
    disposition: open
    title: "Readiness checks block the reactor thread with `Clock.sleep`"
  - id: WR-09
    severity: warning
    disposition: open
    title: "`[server] health_details_token` is parsed but never wired; `Http.run` also shadows custom `Health` layers"
  - id: WR-10
    severity: warning
    disposition: open
    title: "`kardio check` duplicate-route validation misses cross-kind `GET` collisions"
  - id: WR-11
    severity: warning
    disposition: open
    title: "Asset content negotiation ignores explicit `q=0` when a wildcard accepts the encoding"
  - id: WR-12
    severity: warning
    disposition: open
    title: "Live realtime poller never deregisters closed fds and never updates interest"
  - id: WR-13
    severity: warning
    disposition: open
    title: "SSE runtime replacement clears newly added hub subscriptions, and staged descriptors are never discarded on failure"
  - id: WR-14
    severity: warning
    disposition: open
    title: "Session revocation is lost on 5xx/Abort and can silently fail when the cookie denylist is full"
  - id: WR-15
    severity: warning
    disposition: open
    title: "Generated fullstack scaffold HTML is served as `text/plain`"
  - id: WR-16
    severity: warning
    disposition: open
    title: "Pending WebSocket upgrades are never cleaned up when `on_upgrade` is not invoked"
  - id: WR-17
    severity: warning
    disposition: open
    title: "Group-root routes (`group \"/api\" { get \"/\" ... }`) are rejected by the pattern normalizer"
  - id: WR-18
    severity: warning
    disposition: open
    title: "Asset conditional requests re-check `If-Match`/`If-Range` against a different file ETag"
  - id: IN-01
    severity: info
    disposition: open
    title: "Binary channel frames reject valid UTF-8 because decoding uses `to_str_ascii`"
  - id: IN-02
    severity: info
    disposition: open
    title: "`accept_encoding_rank` assigns duplicate wildcard score to `best` instead of `wildcard`"
  - id: IN-03
    severity: info
    disposition: open
    title: "Topic keys silently truncate at 256 bytes and can collide distinct channels"
open: 24
total: 24
recorded: 2026-12-27T15:50:18.480Z
---

# Phase 02: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| CR-01 | critical | open | - |
| CR-02 | critical | open | - |
| CR-03 | critical | open | - |
| WR-01 | warning | open | - |
| WR-02 | warning | open | - |
| WR-03 | warning | open | - |
| WR-04 | warning | open | - |
| WR-05 | warning | open | - |
| WR-06 | warning | open | - |
| WR-07 | warning | open | - |
| WR-08 | warning | open | - |
| WR-09 | warning | open | - |
| WR-10 | warning | open | - |
| WR-11 | warning | open | - |
| WR-12 | warning | open | - |
| WR-13 | warning | open | - |
| WR-14 | warning | open | - |
| WR-15 | warning | open | - |
| WR-16 | warning | open | - |
| WR-17 | warning | open | - |
| WR-18 | warning | open | - |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
