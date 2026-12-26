---
phase: "02"
slug: "http-routing-and-channels"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
status: draft
nyquist_compliant: false
wave_0_complete: false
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
| **Quick run command** | `blood test <changed *_tests.blood paths>` (after Blood v0.0.24 lock migration; use `BLOOD_TOOLCHAIN=local` while `package.lock` is updated) |
| **Full suite command** | `blood check && blood test && blood lint` (repo); generated workspace fixture: `kardio check --json && kardio test --changed --json` |
| **Estimated runtime** | ~30–120 seconds for targeted tests; full repo suite ~2–5 minutes (cached 0.0.24 baseline: 193 tests) |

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
| TBD-01 | TBD | 1 | HTTP-01 | T-02-01 | Loopback/Unix bind default; Memory exercises same route pipeline with no sockets | unit/integration | `blood test src/http/runtime_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-02 | TBD | 1 | HTTP-02 | — | Sole route table; rejects duplicate routes, orphan handlers, undeclared handlers | unit | `blood test src/cli/check_tests.blood src/cli/parse_tests.blood` | ✅ existing, add cases | ⬜ pending |
| TBD-03 | TBD | 1 | HTTP-03 | — | Compile-time dispatch lowering; declaration order preserved; no runtime router | unit/codegen | `blood test src/cli/routes_tests.blood src/cli/map_tests.blood` | ✅ existing, add cases | ⬜ pending |
| TBD-04 | TBD | 2 | HTTP-04 | T-02-04 | Typed JSON/Created decode; invalid payload returns ValidationError/422, never traps | unit/property | `blood test src/http/extract_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-05 | TBD | 2 | HTTP-05 | T-02-05 | Middleware groups/order/Next short-circuit and post-processing | unit/integration | `blood test src/http/middleware_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-06 | TBD | 3 | HTTP-06 | T-02-06 | Request/connection disconnect cancels scope children and in-flight needs | deterministic concurrency | `blood test --engine vm src/http/scope_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-07 | TBD | 2 | HTTP-07 | T-02-07 | Sharded reactors + bounded pool; overload 503/Retry-After; drain; generated startup | integration/prototype | `blood test src/http/runtime_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-08 | TBD | 2 | HTTP-08 | T-02-08 | Shareable worker-reachable services; non-shareable/Env/sql.Db rejected | unit/check | `blood test src/cli/check_tests.blood src/cli/contract_tests.blood` | ✅ existing, add cases | ⬜ pending |
| TBD-09 | TBD | 3 | HTTP-09 | T-02-09 | Sessions/flash/CSRF explicit, rotating/revocable, secure cookies, Origin checks | unit/property | `blood test src/http/session_tests.blood src/http/csrf_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-10 | TBD | 2 | HTTP-10 | T-02-10 | Safe limit defaults, body plans, timeouts, compression/H2/WS caps, slow-client protection | unit/config/fuzz | `blood test src/http/limits_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-11 | TBD | 2 | HTTP-11 | T-02-11 | Canonical fails→status/problem+json, negotiation, sanitized prod errors | unit/integration | `blood test src/http/problem_tests.blood src/http/negotiation_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-12 | TBD | 2 | HTTP-12 | T-02-12 | CSP/security headers, CORS/Host/Origin/trusted-proxy allowlists, deploy diagnostics | unit/check | `blood test src/http/security_tests.blood src/cli/tls_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-13 | TBD | 3 | HTTP-13 | T-02-13 | Multipart/body limits + cleanup; static manifest/Range/ETag/precompressed/SRI | unit/integration | `blood test src/http/upload_tests.blood src/http/assets_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-14 | TBD | 1 | CRYPTO-01 | T-02-14 | Crypto adapter over std.crypto; Argon2id/AEAD/HMAC/HKDF/ct_eq; deterministic Memory | unit/property | `blood test src/http/crypto_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-15 | TBD | 2 | HEALTH-01 | T-02-15 | Built-in live/ready endpoints, no-store, drain flip, check registry, protected details | unit/integration | `blood test src/http/health_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-16 | TBD | 2 | OBS-01 | T-02-16 | Structured telemetry, request/trace IDs, redaction, deterministic sinks | unit | `blood test src/http/telemetry_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-17 | TBD | 3 | RT-01 | T-02-17 | Channel modules/state/events/lifecycle; realtime gate requires verify model spec | unit/check/codegen | `blood test src/cli/gen_tests.blood src/cli/check_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-18 | TBD | 3 | RT-02 | T-02-18 | Channel disconnect cancels in-flight work; drain closes realtime cleanly | deterministic concurrency | `blood test --engine vm src/http/realtime_scope_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-19 | TBD | 3 | RT-03 | T-02-19 | SSE descriptor/hub fan-out/backpressure; WS upgrade/limits; idle no worker | unit/integration | `blood test src/http/sse_tests.blood src/http/realtime_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-20 | TBD | 2 | DOCS-01 | — | Docs/schemas/templates/planning contracts reconciled; drift tests green; `templates/SKILLS.md` + embedded mirror correct library-served auth + `--eject` wording | doc/drift | `blood test src/cli/templates_tests.blood` + schema validation tests | ✅ existing, update | ⬜ pending |
| TBD-21 | TBD | 1 | TOOL-01 | — | Repo, CI, fixtures, templates and docs target Blood 0.0.24; check/test/lint green; rewrite reports no needed source edits | toolchain/CI | `blood check && blood test && blood lint` on Blood 0.0.24 after `blood pkg update` | ✅ existing, add fixture/lock checks | ⬜ pending |
| TBD-22 | TBD | 2 | DX-01 | — | Route/channel/stream entries name only method/path/handler; tools read contract once from handler/module; legacy inline signatures error with verified patch | unit/codegen/contract | `blood test src/cli/parse_tests.blood src/cli/check_tests.blood src/cli/routes_tests.blood src/cli/map_tests.blood src/cli/gen_tests.blood` | ✅ existing, add cases | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] **TOOL-01 first plan**: Blood v0.0.24 lock migration for repo/fixtures (`.github/actions/setup-blood/action.yml`, `package.lock`, package manifest/grants, 0.0.23 hints/tests/templates, fixture locks, docs/AGENTS paths) with `blood rewrite` no-op check and `blood check`/`blood test`/`blood lint` green
- [ ] **DX-01 route syntax migration**: parser/analysis/lower/check/gen/map/sync/templates tests for `get/post/... "/path" => handler`, `channel "/path" => handler`, `stream "/path" => handler`; handler signature extraction; legacy `@kardio.*` inline-signature error + verified patch fixture; group/middleware order preserved
- [ ] Dependency/workspace fixture with a real copy of `kardio` + generated app; generated-app `kardio check/test/lint` runner
- [ ] Schema version decision + tests (`schemas/check.schema.json`, `schemas/map.schema.json`, new `schemas/assets.schema.json`)
- [ ] Runtime test modules under `src/http/`: runtime, extract, middleware, scope, session, csrf, limits, problem, negotiation, security, upload, assets, crypto, health, telemetry, sse, realtime, realtime_scope
- [ ] CLI/parser/lowering/check/gen/sync/map/templates test updates for Phase 1 placeholders and new declarations
- [ ] Channel/verify fixture with `verify.Model`/`Spec` and `[channels] mode = "realtime"` gate tests
- [ ] Generated app fixture uses DX-01 single-declaration route table and handler-owned signature without duplicate declarations
- [ ] Deterministic in-memory transport/layers (`Http.Memory`, `SessionStore.Memory`, `Crypto.Memory`, `Hub.Memory`, `Telemetry.Memory`, fixed clock/RNG/MemFs)
- [ ] Bootstrap/deprecation fixtures for `app/startup.blood`, custom opt-out, warning/error diagnostics
- [ ] Benchmark/record hardening defaults in docs/config templates

*If none: "Existing infrastructure covers all phase requirements."*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Real socket/SO_REUSEPORT multi-shard smoke and SIGTERM drain under OS signals | HTTP-07 / HTTP-06 | Deterministic unit tests run without ports/network; final OS-level binding and signal behavior needs a local smoke probe | Build generated app; run with a temp Unix loopback port; verify `/health/live` and `/health/ready`, send SIGTERM during an in-flight request, confirm 503 + drain deadline, no orphaned processes |
| Production proxy/TLS boundary preflight against real proxy config | HTTP-12 / TLS-01 | `check --deploy` tests validate rules; real Caddy/nginx deployment config is operational | Run `kardio check --deploy --json` on generated prod profile and inspect patch hints; verify direct TLS refused without override and proxy bind warning behavior |

*If none: "All phase behaviors have automated verification."*

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 120s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
