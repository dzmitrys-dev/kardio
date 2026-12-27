---
phase: "02"
slug: "http-routing-and-channels"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-27"
---

# Phase 02 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Blood built-in tests (`test "..." { ... }` in `*_tests.blood`/`tests/`) + `pkg/verify` v0.0.24 model/property checking; `kardio test` wraps `blood test --json` |
| **Config file** | None — `package.blood` (`test_deps` for `verify`; `unloaded` declarations) and sibling test-file convention |
| **Quick run command** | `blood test <changed *_tests.blood paths>` |
| **Full suite command** | `blood check && blood test && blood lint` (repo); generated workspace fixture: `kardio check --json && kardio test --changed --json` |
| **Estimated runtime** | ~30–120 seconds for targeted tests; full repo suite at phase close: 531 tests passed |

---

## Sampling Rate

- **After every task commit:** Run targeted `blood test <changed test files>` plus `blood check` and `blood lint`
- **After every plan wave:** Run full repo `blood check && blood test && blood lint` and generated-app fixture checks
- **Before `/gsd-verify-work`:** Full suite must be green on Blood v0.0.24, including generated fullstack/API fixture, channel model spec, and schema/CLI contract tests
- **Max feedback latency:** 120 seconds for targeted task loops

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 01 | 1 | TOOL-01 | — | Repo/CI/fixture locks target Blood 0.0.24 with rewrite no-op and check/test/lint green | toolchain/CI | `blood test src/cli/toolchain_tests.blood` | ✅ | ✅ green |
| 02-02-01 | 02 | 2 | DOCS-01 | — | Docs/schemas/templates/planning contracts reconciled; drift tests green | doc/drift | `blood test src/cli/templates_tests.blood` | ✅ | ✅ green |
| 02-03-01 | 03 | 3 | DX-01 | — | Arrow route/channel/stream entries resolve contracts once from handler/module; legacy inline signatures error with verified patch | unit/codegen/contract | `blood test src/cli/parse_tests.blood src/cli/check_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood src/cli/gen_tests.blood` | ✅ | ✅ green |
| 02-03-02 | 03 | 3 | HTTP-02 | — | Sole route table; rejects duplicate routes, orphan handlers, undeclared handlers, invalid patterns | unit | `blood test src/cli/check_tests.blood src/cli/checks_phase2_tests.blood src/cli/parse_tests.blood` | ✅ | ✅ green |
| 02-03-03 | 03 | 3 | HTTP-03 | — | Compile-time dispatch lowering; declaration order preserved; no runtime router | unit/codegen | `blood test src/cli/routes_tests.blood src/cli/map_tests.blood` | ✅ | ✅ green |
| 02-05-02 | 05 | 5 | HTTP-04 | T-02-04 | Typed JSON/Created decode; invalid payload returns ValidationError/422, never traps | unit/property | `blood test src/http/extract_tests.blood` | ✅ | ✅ green |
| 02-09-01 | 09 | 7 | HTTP-05 | T-02-05 | Middleware groups/order/Next short-circuit and post-processing | unit/integration | `blood test src/http/middleware_tests.blood` | ✅ | ✅ green |
| 02-07-02 | 07 | 6 | HTTP-06 | T-02-06 | Request/connection disconnect cancels scope children and in-flight needs | deterministic concurrency | `blood test --engine vm src/http/scope_tests.blood` | ✅ | ✅ green |
| 02-07-01 | 07 | 6 | HTTP-07 | T-02-07 | Sharded reactors + bounded pool; overload 503/Retry-After; drain; generated startup | integration/prototype | `blood test src/http/runtime_tests.blood src/http/runtime_host_tests.blood` | ✅ | ✅ green |
| 02-05-01 | 05 | 5 | HTTP-08 | T-02-08 | Shareable worker-reachable services; non-shareable/Env/sql.Db rejected | unit/check | `blood test src/cli/check_tests.blood src/cli/contract_tests.blood` | ✅ | ✅ green |
| 02-11-01 | 11 | 8 | HTTP-09 | T-02-09 | Sessions/flash/CSRF explicit, rotating/revocable, secure cookies, Origin checks | unit/property | `blood test src/http/session_tests.blood src/http/csrf_tests.blood` | ✅ | ✅ green |
| 02-13-01 | 13 | 8 | HTTP-10 | T-02-10 | Safe limit defaults, body plans, timeouts, compression/H2/WS caps, slow-client protection | unit/config/fuzz | `blood test src/http/limits_tests.blood src/http/upload_tests.blood` | ✅ | ✅ green |
| 02-08-01 | 08 | 6 | HTTP-11 | T-02-11 | Canonical fails→status/problem+json, negotiation, sanitized prod errors | unit/integration | `blood test src/http/problem_tests.blood src/http/negotiation_tests.blood` | ✅ | ✅ green |
| 02-09-02 | 09 | 7 | HTTP-12 | T-02-12 | CSP/security headers, CORS/Host/Origin/trusted-proxy allowlists, deploy diagnostics | unit/check | `blood test src/http/security_tests.blood src/cli/tls_tests.blood` | ✅ | ✅ green |
| 02-13-03 | 13 | 8 | HTTP-13 | T-02-13 | Multipart/body limits + cleanup; static manifest/Range/ETag/precompressed/SRI | unit/integration | `blood test src/http/upload_tests.blood src/http/assets_tests.blood` | ✅ | ✅ green |
| 02-06-01 | 06 | 3 | CRYPTO-01 | T-02-14 | Crypto adapter over std.crypto; Argon2id/AEAD/HMAC/HKDF/ct_eq; deterministic Memory | unit/property | `blood test src/http/crypto_tests.blood` | ✅ | ✅ green |
| 02-12-01 | 12 | 7 | HEALTH-01 | T-02-15 | Built-in live/ready endpoints, no-store, drain flip, check registry, protected details | unit/integration | `blood test src/http/health_tests.blood` | ✅ | ✅ green |
| 02-10-01 | 10 | 7 | OBS-01 | T-02-16 | Structured telemetry, request/trace IDs, redaction, deterministic sinks | unit | `blood test src/http/telemetry_tests.blood` | ✅ | ✅ green |
| 02-15-01 | 15 | 8 | RT-01 | T-02-17 | Channel modules/state/events/lifecycle; realtime gate requires verify model spec | unit/check/codegen | `blood test src/cli/channel_tests.blood src/cli/gen_tests.blood src/cli/check_tests.blood` | ✅ | ✅ green |
| 02-16-02 | 16 | 10 | RT-02 | T-02-18 | Channel disconnect cancels in-flight work; drain closes realtime cleanly | deterministic concurrency | `blood test --engine vm src/http/realtime_scope_tests.blood` | ✅ | ✅ green |
| 02-14-02 | 14 | 9 | RT-03 | T-02-19 | SSE descriptor/hub fan-out/backpressure; WS upgrade/limits; idle no worker | unit/integration | `blood test src/http/sse_tests.blood src/http/hub_tests.blood src/http/realtime_tests.blood` | ✅ | ✅ green |
| 02-21-01 | 21 | 1 | HTTP-09 | T-02-99, T-02-100 | Gap CR-02/WR-14: rotate-then-revoke invalidates old id (both stores); revoke applied on 5xx/Abort; denylist fail-closed eviction | unit | `blood test src/http/session_tests.blood src/http/csrf_tests.blood` | ✅ | ✅ green |
| 02-22-01 | 22 | 1 | RT-02, RT-03, HTTP-10 | T-02-101, T-02-102 | Gap CR-01/WR-12: WS flush preserves unsent suffix, WouldBlock waits; poll deregister/modify; WS zero caps unbounded | unit/integration | `blood test src/http/realtime_tests.blood` | ✅ | ✅ green |
| 02-23-01 | 23 | 1 | RT-01, RT-02 | T-02-103 | Gap WR-05: generated handle_event failure restores state; disconnect(final state) runs exactly once | unit/codegen | `blood test src/cli/lower_tests.blood src/http/realtime_tests.blood` | ✅ | ✅ green |
| 02-24-01 | 24 | 1 | HEALTH-01 | T-02-104, T-02-105 | Gap WR-09: health_details_token wired config→generated Health.Custom; Http.run unshadowed; generated-composition e2e test | integration | `blood test src/http/health_tests.blood src/http/runtime_tests.blood src/cli/templates_tests.blood src/cli/workspace_tests.blood` | ✅ | ✅ green |
| 02-25-01 | 25 | 1 | DX-01, HTTP-02 | T-02-106 | Gap WR-17: group-root and trailing-slash normalization single rule; quickstart binary repro exit 0 | unit | `blood test src/cli/parse_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood` | ✅ | ✅ green |
| 02-26-01 | 26 | 2 | HTTP-02, DX-01 | T-02-107 | Gap WR-10: duplicate keys by effective method (channel/stream=GET, HEAD→GET) incl. group-prefixed collisions | unit | `blood test src/cli/check_tests.blood src/cli/checks_phase2_tests.blood` | ✅ | ✅ green |
| 02-27-01 | 27 | 1 | RT-03, HTTP-10 | T-02-108, T-02-109 | Gap CR-03/WR-13: shard-qualified SSE stream keys, replacement ordering, staged discard+cap; SSE zero queue unbounded | unit/integration | `blood test src/http/sse_tests.blood src/http/hub_tests.blood` | ✅ | ✅ green |
| 02-28-01 | 28 | 2 | HTTP-10, HTTP-13 | T-02-110, T-02-111 | Gap WR-02/WR-03: zero caps unbounded per layer, zero timeouts rejected by name, buffer cap enforced, single spool_cap rule at both layers | unit/config | `blood test src/http/limits_tests.blood src/http/upload_tests.blood` | ✅ | ✅ green |
| 02-29-01 | 29 | 3 | HTTP-13, HTTP-10 | T-02-112 | Gap WR-04: process-unique spool token for shard-less layers; own-file cleanup isolation | unit/integration | `blood test src/http/upload_tests.blood src/http/runtime_tests.blood src/http/runtime_host_tests.blood` | ✅ | ✅ green |
| 02-30-01 + fix e547a6d | 30 | 4 | HTTP-01, HTTP-02, HTTP-07, HTTP-09, HTTP-10, HTTP-13, HEALTH-01, RT-01, RT-02, RT-03, DX-01, DOCS-01 | T-02-113 | Final gate + docs/presentation; live-smoke manual evidence (see Manual-Only); post-execution drain fix: listeners shut down only after in-flight drains, ready-503 observable live (regression test `runtime_host_tests.blood` drain-deferral) | integration/manual | `blood test src/http/runtime_host_tests.blood` + full suite `blood check && blood test && blood lint` | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [x] **TOOL-01 first plan**: Blood v0.0.24 lock migration for repo/fixtures with `blood rewrite` no-op check and `blood check`/`blood test`/`blood lint` green
- [x] **DX-01 route syntax migration**: parser/analysis/lower/check/gen/map/sync/templates tests for arrow syntax, handler signature extraction, legacy error + verified patch, group/middleware order preserved
- [x] Dependency/workspace fixture with a real copy of `kardio` + generated app; generated-app `kardio check/test/lint` runner (`src/cli/workspace_tests.blood`, `tests/fixtures/app_workspace/`)
- [x] Schema version decision + tests (`schemas/check.schema.json`, `schemas/map.schema.json`, `schemas/assets.schema.json`)
- [x] Runtime test modules under `src/http/`: runtime, extract, middleware, scope, session, csrf, limits, problem, negotiation, security, upload, assets, crypto, health, telemetry, sse, hub, realtime, realtime_scope (+ host suite variants)
- [x] CLI/parser/lowering/check/gen/sync/map/templates test updates for Phase 1 placeholders and new declarations
- [x] Channel/verify fixture with `verify.Model`/`Spec` and `[channels] mode = "realtime"` gate tests
- [x] Generated app fixture uses DX-01 single-declaration route table and handler-owned signature without duplicate declarations
- [x] Deterministic in-memory transport/layers (`Http.Memory`, `SessionStore.Memory`, `Crypto.Memory`, `Hub.Memory`, `Telemetry.Memory`, fixed clock/RNG/MemFs)
- [x] Bootstrap/deprecation fixtures for `app/startup.blood`, custom opt-out, warning/error diagnostics
- [x] Benchmark/record hardening defaults in docs/config templates

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Real socket/SO_REUSEPORT multi-shard smoke and SIGTERM drain under OS signals | HTTP-07 / HTTP-06 | Deterministic unit tests run without ports/network; final OS-level binding and signal behavior needs a local smoke probe | Executed 2026-12-27 (02-30 live smoke + post-fix re-smoke `e547a6d`): loopback 200/no-store, 20 SO_REUSEPORT listeners == nproc, Unix socket 200, PoolTasks auto=44 vs workers=2=26 threads, SIGTERM with slow in-flight → ready 503 ×660 during drain, in-flight completes, drain deadline enforced, port freed. Evidence: `02-30-SUMMARY.md` live-smoke section + post-execution addendum |
| Production proxy/TLS boundary preflight against real proxy config | HTTP-12 / TLS-01 | `check --deploy` tests validate rules; real Caddy/nginx deployment config is operational | Run `kardio check --deploy --json` on generated prod profile and inspect patch hints; verify direct TLS refused without override and proxy bind warning behavior |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 120s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** approved 2026-12-27

---

## Validation Audit 2026-12-27

| Metric | Count |
|--------|-------|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |

## Validation Audit 2026-12-27

| Metric | Count |
|---|---|
| Gaps found | 10 |
| Resolved | 10 |
| Escalated | 0 |
