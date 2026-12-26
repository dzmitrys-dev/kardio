---
phase: "1"
slug: "cli-and-agent-contract"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-26"
---

# Phase 1 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Blood 0.0.23 built-in test runner (`test "..." { ... }` blocks in `*_tests.blood`; `provide { ... }` layers; `blood test --json`) |
| **Config file** | None — tests discovered by suffix (`*_tests.blood`, `tests.blood`, `*_spec.blood`); existing seed tests in `src/*_tests.blood` |
| **Quick run command** | `blood check && blood test src/cli/<module>_tests.blood` (per changed module) |
| **Full suite command** | `blood check && blood test && blood lint` |
| **Estimated runtime** | ~30 seconds (per-module quick run); full suite with generated-app fixtures runs longer |

---

## Sampling Rate

- **After every task commit:** Run `blood check && blood test src/cli/<module>_tests.blood` (targeted changed module)
- **After every plan wave:** Run `blood check && blood test && blood lint` (0 lint findings)
- **Before `/gsd-verify-work`:** Full suite must be green; build the `kardio` binary and run end-to-end acceptance in temp dirs (new fullstack/api, check diagnostics + patch apply, gen resource dry-run/real + manifest conflict, map/routes/sync, test --changed/replay, generated app blood check/test/lint)
- **Max feedback latency:** 30 seconds for per-module quick runs

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| TBD-01 | 01 | 1 | CLI-01 | T-1-01 / — | JSON output is one schema-versioned object, no ANSI/banner, deterministic ordering | unit + integration | `blood test src/cli/contract_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-02 | 01 | 1 | CLI-02 | T-1-01 / — | Exit codes 0/1/2/3; error envelope with stable `kardio::area::slug`; missing blood → exit 2 | unit + integration | `blood test src/cli/args_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-03 | 01 | 1 | CLI-03 | T-1-02 / — | `new` plans/writes fullstack and api layouts, refuses non-empty target, safe paths | integration | `blood test src/cli/new_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-04 | 01 | 1 | CLI-04 | T-1-05 / — | `sync` updates only GENERATED blocks, preserves prose, `--check` writes nothing | unit + integration | `blood test src/cli/sync_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-05 | 01 | 1 | CLI-05 | T-1-06 / — | `gen` dry-run writes nothing; atomic writes; manifest hash protects user edits without `--force` | unit + integration | `blood test src/cli/gen_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-06 | 01 | 1 | CLI-06 | T-1-03 / — | `check --json` schema strict decode, normalized diagnostics with contract/hint/patch, warnings-only exit 0 | unit + integration | `blood test src/cli/check_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-07 | 01 | 1 | CLI-07 | T-1-03 / — | `map --json` conforms `map.schema.json`; deterministic accurate data | unit + integration | `blood test src/cli/map_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-08 | 01 | 1 | CLI-08 | T-1-03 / — | `routes --json` lists routes/channels/streams with needs/fails/mode/middleware deterministically | unit + integration | `blood test src/cli/routes_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-09 | 01 | 1 | CLI-09 | T-1-08 / — | `test` targets, `--changed` baseline/full-run, zero-match exit 2, replay tokens | unit + integration | `blood test src/cli/testcmd_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-10 | 01 | 1 | MODE-01 | T-1-06 / — | `new` defaults fullstack, persists mode; both generated apps pass blood check/test/lint | integration | `blood test src/cli/new_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-11 | 01 | 1 | MODE-02 | T-1-03 / — | API mode omits fullstack artifacts; `check` rejects them with `kardio::mode::fullstack_artifact` | integration | `blood test src/cli/mode_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-12 | 01 | 1 | MODE-03 | T-1-06 / — | `gen`/`sync`/`map`/`routes` reflect selected mode | integration | `blood test src/cli/mode_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-13 | 01 | 1 | EFFECT-01 | T-1-03 / — | Undeclared needs / unhandled failure → stable code, contract diff, hint, applyable patch | unit + integration | `blood test src/cli/diagnostics_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-14 | 01 | 1 | TLS-01 | T-1-07 / — | Active prod direct TLS / non-loopback warns with patch hint, exit 0; dev/test quiet | unit + integration | `blood test src/cli/tls_tests.blood` | ❌ W0 | ⬜ pending |
| TBD-15 | 01 | 1 | TEST-01 | T-1-08 / — | Generated smoke/prelude is deterministic (fixed clock/MemFs), no Docker/ports/network | integration | `blood test src/cli/new_tests.blood src/cli/testcmd_tests.blood` (generated fixture) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

*Task IDs/plans/waves are provisional seeds; the planner maps final task IDs to these requirements.*

---

## Wave 0 Requirements

- [ ] `src/cli/*_tests.blood` — no CLI tests exist yet; create per-module sibling tests for args, errors, output/ANSI, parser, templates/codegen, diagnostics, TLS, map/routes, sync, test command
- [ ] Test helpers/fixtures (`src/cli/test_support.blood` or similar): TempDir project builder, `provide { std.sys.Stdio.Capture }` output assertions, `ToolRunner.Fake` layer (since `std.sys.Process.Test` only returns exit 0/empty output), temporary git repo helper, generated-app fixture builder
- [ ] Strict schema-shape structs with `@derive(std.Json, deny_unknown_fields)` mirroring `check.schema.json`, `gen.schema.json`, `map.schema.json` (Blood-native schema-conformance assertion without external JSON Schema library)
- [ ] Fixture packages: `tests/fixtures/verify_app` (or generated temp package) with committed `package.lock` for `verify` property test; `tests/fixtures/dirty_app` with `pkg/verify`/config-error cases; no network fetch at test time
- [ ] `templates` sync test comparing embedded `src/cli/templates.blood` constants to `templates/kardio.toml` and `templates/SKILLS.md`
- [ ] CLI entry/build smoke test (build `kardio` binary from `kardio.cli.main`, run `--help`, `--json` error path) — separate acceptance task to keep unit runs <30s
- [ ] Update repo verification expectations after adding `package.lock`/`blood-lint.json`/entry: `blood check`, `blood test`, `blood lint` all green including existing 6 seed tests

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| TTY-only ANSI style / non-TTY zero-escape rendering (once, at release gate) | CLI-01 | Requires a real terminal stream (`is_tty`), not reproducible in headless tests | Run `kardio check --json` and human output in a TTY; confirm only allowed SGR (0,1,31,32,33,36) and zero escapes when piped or `NO_COLOR`/`--json` |

*All other phase behaviors have automated verification.*

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
