---
phase: 02-http-routing-and-channels
plan: 18
subsystem: cli
tags: [deploy-preflight, check, security, secrets, limits, tls, effective-config, patches, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02
    provides: "Template prod profile ([profiles.prod.security] secret_refs = [env:KARDIO_SECRET_KEY]), limits keys and zero-meaning contract"
  - phase: 02-http-routing-and-channels
    plan: 06
    provides: "SecretRef parsing/validation, resolve_secret_ref_with and redacted invalid_secret_ref diagnostics"
  - phase: 02-http-routing-and-channels
    plan: 13
    provides: "EffectiveConfig shared resolver, zero_flags, TLS shared resolver usage and pkg/http limits safe defaults"
  - phase: 02-http-routing-and-channels
    plan: 17
    provides: "Phase 2 check diagnostics shape/sorting, secret_refs normal check and events.patch verification"
provides:
  - "ParsedCommand.deploy and check-only --deploy parsing/help/usage wired through bin/kardio.blood to run_check"
  - "run_check deploy mode: effective prod profile resolution, deterministic merged/sorted diagnostics, exit/ok semantics (checked_contracts 8 normal / 9 deploy)"
  - "Deploy policy in checks.blood: fail-closed production secrets (env/file resolution seam, placeholders/short values), crypto = memory rejection, cookie/CSP/CSRF, base_url/Host/Origin/CORS allowlists, trusted proxy CIDRs, server limits zero/oversized, route/group limits overrides with verified patches"
  - "Severity-aware shared TLS diagnostics (warnings normal check, errors deploy) and effective TOML key-site/edit/insert helpers in project.blood/tls.blood"
  - "Stable security/limits diagnostic code constants and docs/CLI.md + docs/IMPLEMENTATION-NOTES.md deploy policy tables"
  - "Deploy args/policy/profile-merge/TLS/JSON-purity/end-to-end patch-clearing tests"
affects: [02-19, 02-20, phase-05-views-forms-components-seo]

actuals:
  tokens: 40744
  tasks: 3
  commits: 3
  plan_head_before: d78278467eda8d0fd1929b2a1d7521044772d86d
  plan_head_after: 617c2c2436def569f5a23ba19fc2bd12c735e078

tech-stack:
  added: []
  patterns:
    - "Deploy checks resolve EffectiveConfig with profile_override prod (base + nested [profiles.prod.*]) via parse_prod_effective_config; normal check keeps its warning/exit-0 contract"
    - "Deploy diagnostics are errors with stable codes, existing .tls/.route contract kinds, kardio.toml/app/routes.blood line pointers, hints and make_verified_patch patches"
    - "Secret resolution mirrors startup: parse_secret_ref -> resolve_secret_ref_with over env/file maps; deploy_checks builds live maps at the CLI boundary, deploy_checks_with/run_check_with_lookups inject deterministic fixtures; values never echoed"
    - "Patch the winning effective source (profile nested -> profile flat -> base) determined by toml_key_site; insert missing keys with toml_insert_assignment; arrays sanitized keeping valid entries"
    - "Route/group limit overrides in app/routes.blood flagged with .route contracts and verified removal patches; server limits use template defaults and safe maxima with .tls contracts"

key-files:
  created: []
  modified:
    - src/cli/args.blood
    - bin/kardio.blood
    - src/cli/diagnostics.blood
    - src/cli/checks.blood
    - src/cli/errors.blood
    - src/cli/project.blood
    - src/cli/tls.blood
    - src/cli/args_tests.blood
    - src/cli/check_tests.blood
    - src/cli/tls_tests.blood
    - src/cli/contract_tests.blood
    - docs/CLI.md
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "kardio check --deploy forces the effective prod profile regardless of [app] profile; --deploy is accepted only for check (usage error exit 2 elsewhere); normal check unchanged (checked_contracts 8, warnings exit 0)"
  - "Deploy mode merges own_checks + deploy checks, dedupes identical diagnostics (notably invalid_secret_ref shared with normal check) and sorts by (file, line, column, code); checked_contracts is 9 in deploy mode"
  - "Production secrets resolve through the Plan 02-06 startup seam with live env/file lookups (deploy_checks) or injected DeployLookups (deploy_checks_with/run_check_with_lookups); empty effective refs get a verified env:KARDIO_SECRET_KEY reference patch, unresolved/placeholder values get hints only and never echo values"
  - "Deploy policy covers crypto = memory (Crypto.Memory test-only, patch sets live), cookie_secure=false, csp!=nonce, csrf!=token_origin/csrf_allow_same_site=true, wildcard/empty/invalid allowed_hosts/allowed_origins, missing/invalid base_url, invalid/broad trusted_proxy_cidrs, zero/oversized server limits, and weakened routes.blood limits overrides"
  - "Security/secret/crypto/cookie/CSP/CSRF/CORS/Host/Origin/proxy/server-limits diagnostics use .Tls contracts; routes.blood route/group limit overrides use .Route; no schema_version change"
  - "Safe server-limit maxima: max_head 65536, max_headers 256, max_body 1073741824, max_chunked_wire 16777216, idle/read_progress/write_ms 600000, compress_max_ratio 1000, ws_max_frame_bytes 16777216, ws_max_message_bytes 67108864, ws_max_queue_bytes/sse_max_queue_bytes 16777216, sse_heartbeat_ms 600000, h2_max_streams 4096, h2_max_body/h2_max_buffered 1073741824; zero is rejected for these 16 keys"
  - "Route/group max_body compares to effective prod server cap (safe max fallback), max_chunked_wire likewise, read_progress_ms/write_ms zeros rejected; spool without positive body_spool_bytes and unknown keys stay kardio::route::invalid_limits with verified line/block removal patches"
  - "TLS diagnostics use tls_diagnostics_from(text, eff, severity): normal check emits warnings, --deploy emits errors with identical codes/copy/hints/patches from the shared effective resolver"
  - "secret_policy_diagnostics emits kardio::security::ephemeral_key_dev warning for a dev effective config with empty refs; normal check leaves generated dev apps clean (existing behavior) and deploy forces prod"
  - "Missing/invalid base_url patch uses deterministic https://127.0.0.1:4000 with a hint to replace the host; secret placeholders/unresolved refs omit patches because no deterministic secret edit exists"

patterns-established:
  - "Effective TOML key sites: toml_key_site maps resolver precedence to winning path/line so diagnostics and patches target the override that actually controls the effective value"
  - "Deploy diagnostics never echo secret values; patches are verified through make_verified_patch/diff.apply_unified and rechecked to clear"
  - "Deterministic test seam DeployLookups plus run_check_with_lookups keeps env/file secret fixtures hermetic without mutating process environment"

requirements-completed: [HTTP-10, HTTP-12]

coverage:
  - id: D1
    description: "check --deploy flag parsing/help/wiring, effective prod resolution, fail-closed secrets/crypto/cookie/CSP/CSRF checks with verified patches"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/cli/args_tests.blood#deploy flag parses only for check"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check secure template prod passes and pristine fails closed"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check rejects literal secret refs and crypto memory with patches"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check enforces cookie csp csrf and profile overrides with patches"
        status: pass
    human_judgment: false
  - id: D2
    description: "Deploy policy for TLS escalation/proxy, base_url/Host/Origin/CORS, trusted proxies, safe server limits and weakened route/group limits overrides"
    requirement: "HTTP-12"
    verification:
      - kind: unit
        ref: "src/cli/tls_tests.blood#deploy check escalates prod tls warnings to errors"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check validates base_url allowlists and trusted proxies with patches"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check rejects zero and oversized server limits with patches"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check rejects weakened route and group limits overrides"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#effective prod profile merges nested overrides and isolates profiles"
        status: pass
    human_judgment: false
  - id: D3
    description: "End-to-end deploy diagnostics contract: stable codes/sorting/.tls/.route contracts/hints/verified patches clearing, JSON purity, no secret echo, normal TLS warning exit 0"
    requirement: "HTTP-10"
    verification:
      - kind: e2e
        ref: "src/cli/check_tests.blood#deploy diagnostics have stable codes contracts and verified patches that clear"
        status: pass
      - kind: e2e
        ref: "src/cli/check_tests.blood#deploy errors never echo secrets and normal check keeps tls warnings exit 0"
        status: pass
      - kind: unit
        ref: "src/cli/contract_tests.blood#deploy check JSON stays one schema v1 object without ANSI or banner"
        status: pass
      - kind: unit
        ref: "src/cli/args_tests.blood#deploy flag parses only for check"
        status: pass
    human_judgment: false
  - id: D4
    description: "Documentation accuracy and full repository acceptance on Blood 0.0.24"
    requirement: "HTTP-12"
    verification:
      - kind: other
        ref: "blood test --json src/cli/args_tests.blood src/cli/check_tests.blood src/cli/tls_tests.blood src/cli/contract_tests.blood -> 79 passed, 0 failed, 0 refused"
        status: pass
      - kind: other
        ref: "blood check && blood test --json -> 502 passed, 0 failed, 0 refused; blood lint --json count 0"
        status: pass
    human_judgment: false

duration: 32min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 18: `kardio check --deploy` Production Preflight Summary

**`kardio check --deploy` wired end to end with effective prod profile resolution, fail-closed production security/secrets/crypto/cookie/CSP/CSRF/TLS/allowlist/proxy/limits checks, and verified patches that clear on recheck**

## Performance

- **Duration:** 32 min
- **Started:** 2026-12-27T12:57:00Z
- **Completed:** 2026-12-27T13:29:00Z
- **Tasks:** 3/3
- **Files modified:** 17 (0 created)

## Accomplishments

- `ParsedCommand.deploy` plus check-only `--deploy` parsing/help/usage (`Usage: kardio check [PATH] [--deploy] [options]`, `--deploy` rejected for other commands with `kardio::usage::unknown_flag` exit 2); `bin/kardio.blood` dispatches `pc.deploy` into `run_check(root, config, path, deploy)`.
- `run_check` deploy mode evaluates `parse_prod_effective_config` (base + nested `[profiles.prod.server|server.limits|security|channels]` and profile/base `base_url`), merges `own_checks` + `deploy_checks` (deduped/sorted by `(file, line, column, code)`), sets `ok = errors == 0`, reports `checked_contracts: 9` in deploy mode while normal check keeps `8` / warning exit 0; `run_check_with_lookups` gives deterministic injected env/file secret fixtures.
- `checks.blood` deploy policy emits stable error diagnostics with `.Tls`/`.Route` contracts, `kardio.toml`/`app/routes.blood` lines, hints and verified patches:
  - secrets: effective prod `secret_refs` resolved through `parse_secret_ref`/`resolve_secret_ref_with` with live or injected env/file lookups; literal/malformed refs reuse `kardio::config::invalid_secret_ref` without echoing, empty refs add `[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]`, unresolved env/file fails `kardio::security::secret_missing`, empty/short (<32 bytes)/placeholder values (`change-me`, `changeme`, `example`, `test`, etc.) fail `kardio::security::secret_placeholder`; a configured template prod profile passes while pristine/placeholder fails closed; dev effective config yields `kardio::security::ephemeral_key_dev` warning in the shared secret-policy helper.
  - crypto layer: prod/dev `crypto = "memory"` fails `kardio::security::crypto_memory_in_prod` with hint naming `Crypto.Memory` test-only and patch setting `crypto = "live"`; `crypto = "live"` passes.
  - cookie/CSP/CSRF: `cookie_secure = false` → `cookie_insecure`; `csp != "nonce"` → `csp_disabled`; `csrf != "token_origin"` and `csrf_allow_same_site = true` → `csrf_weak`; patches set safe values and clear on recheck.
  - Host/Origin/CORS/base_url: missing/invalid `[app] base_url`, empty/invalid `allowed_hosts`/`allowed_origins` entries → `host_origin_missing` (patches set deterministic `https://127.0.0.1:4000` or sanitize arrays); wildcard entries → `cors_wildcard`; deny-by-default template passes.
  - trusted proxies: invalid CIDR syntax or prefix 0 (`0.0.0.0/0`, `::/0`) → `trusted_proxy_invalid`; valid ranges (`10.0.0.0/8`, `192.168.1.7/32`, `fd00::/8`, `::1/128`) pass; patch removes invalid/broad entries.
  - TLS: `tls_diagnostics_from(text, eff, severity)` shares the resolver and emits normal warnings vs deploy errors with identical codes/copy/hints/patches for `direct_in_prod` and `nonloopback_bind`.
  - server limits: 16 security-relevant `[server.limits]` keys reject `0` (explicitly disabled/unbounded) and values above safe maxima with `kardio::limits::weakened` and a patch restoring the template default.
  - route/group limits overrides: `max_body` above effective server/safe cap or `0`, `max_chunked_wire` above cap or `0`, `read_progress_ms = 0`, `write_ms = 0` emit `kardio::limits::weakened` with `.Route` contracts and verified block-removal patches; Spool without positive `body_spool_bytes` and unknown keys emit `kardio::route::invalid_limits` with verified line/block removal patches.
- `project.blood` adds `prod_key_paths` / `toml_key_site` / `toml_edit_string_value` / `toml_edit_raw_value` / `toml_insert_assignment` so diagnostics point at and patches edit the winning effective source; `tls.blood` now consumes these helpers and stays behavior-compatible for normal checks.
- `errors.blood` adds stable constants for all new `kardio::security::*`, `kardio::security::ephemeral_key_dev` and `kardio::limits::weakened` codes.
- `docs/CLI.md` and `docs/IMPLEMENTATION-NOTES.md` document check vs deploy semantics, code table, contract mapping, profile merge, secret resolution/fail-closed rules, crypto exclusion, safe maxima, patch verification and Phase 5 doctor scope.

## Task Commits

Each task was committed atomically:

1. **Task 1: Parse/wire `check --deploy`, resolve effective prod profile, first fail-closed secret/security checks (tracer)** - `bb9abe2` (feat)
2. **Task 2: Deploy policy for TLS/proxy, CORS/Host/Origin, trusted proxies, limits and route overrides** - `006c6da` (feat)
3. **Task 3: Document deploy policy and add end-to-end acceptance tests** - `617c2c2` (test)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/cli/args.blood` — `ParsedCommand.deploy`, check-only `--deploy` parsing, help signature/option/example.
- `bin/kardio.blood` — passes `pc.deploy` to `run_check`.
- `src/cli/diagnostics.blood` — `run_check(..., deploy)` with `run_check_with_lookups`, deploy merge/dedupe/sort, checked_contracts 8/9.
- `src/cli/checks.blood` — `DeployLookups`, secret policy/crypto/cookie/CSP/CSRF/base_url/allowlists/trusted proxies/server limits/route limits diagnostics and verified patch helpers; spool/unknown limit patch enhancements.
- `src/cli/errors.blood` — stable security/limits diagnostic code constants.
- `src/cli/project.blood` — effective TOML key-site/edit/insert helpers and prod key candidate paths.
- `src/cli/tls.blood` — severity-aware `tls_diagnostics_from`, shared resolver and winning-key patches.
- `src/cli/args_tests.blood` — deploy parsing/help/code-constant tests and updated golden help.
- `src/cli/check_tests.blood` — deploy policy, profile merge, limits/route overrides, patch apply/recheck, no-echo and compound end-to-end tests.
- `src/cli/tls_tests.blood` — normal warning vs deploy error escalation tests.
- `src/cli/contract_tests.blood` — deploy check JSON single-object purity/shape test.
- `docs/CLI.md` — check vs deploy contract, deploy stable code areas, exit semantics, doctor scope boundary.
- `docs/IMPLEMENTATION-NOTES.md` — deploy diagnostic table, contract-kind mapping, profile merge/secret/crypto rules, safe limit maxima and patch verification rules.

## Decisions Made

- Deploy mode always forces `prod` regardless of `[app] profile`; normal check behavior, warning semantics and `checked_contracts: 8` are preserved.
- Diagnostic codes follow `kardio::<area>::<slug>`; security/secret/crypto/cookie/CSP/CSRF/allowlist/proxy/TLS/server-limit diagnostics use `.Tls` contracts, routes.blood route/group limit overrides use `.Route`; schema_version stays `"1"` with no new fields.
- Secret values are never echoed; patches are attached only through `make_verified_patch` and omitted when no deterministic non-secret edit exists (unresolved/placeholder secret values).
- Server limit safe maxima and template defaults are the single documented table; route override caps compare to the effective server cap (safe max fallback) so equal passes and one-over fails.
- Patch target selection uses the winning effective source path (profile nested -> profile flat -> base) so applying a patch clears the diagnostic on recheck; missing `base_url` patches to `https://127.0.0.1:4000` with a hint to replace the host.
- `secret_policy_diagnostics` exposes the dev ephemeral-key warning code for Plan 02-19 bootstrap symmetry while normal check leaves generated dev apps clean.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Extended `run_check` signature required updating existing test call sites**
- **Found during:** Task 1 (`run_check` deploy parameter wiring)
- **Issue:** Adding `deploy: bool` (and `std.sys.Env` needs for live secret lookups) to `run_check` broke existing call sites in `src/cli/{tls,check,checks_phase2,diagnostics,channel,mode}_tests.blood`, some outside the plan's listed files.
- **Fix:** Passed `false` at existing call sites; added `run_check_with_lookups` for deterministic deploy secret fixtures.
- **Files modified:** `src/cli/tls_tests.blood`, `src/cli/check_tests.blood`, `src/cli/checks_phase2_tests.blood`, `src/cli/diagnostics_tests.blood`, `src/cli/channel_tests.blood`, `src/cli/mode_tests.blood`
- **Verification:** `blood check` ok; full `blood test --json` 502 passed.
- **Committed in:** `bb9abe2`

**2. [Rule 3 - Blocking] Normal limit diagnostics lacked verified removal patches for one-line blocks**
- **Found during:** Task 2 (route/group override deploy policy)
- **Issue:** `ck_limits_issue_diag`/`ck_limits_spool_diag` attached patches only when the offending line was brace-free, so one-line `limits { unknown_key = 1 }` / spool blocks had no verified patch.
- **Fix:** Added `ck_remove_lines_patch`/`ck_block_removal_patch` and fall back to block removal when line removal cannot reproduce exact bytes; spool diagnostics now carry verified patches.
- **Files modified:** `src/cli/checks.blood`
- **Verification:** `check_tests` route/unknown/spool tests apply patches and clear on recheck.
- **Committed in:** `006c6da`

**3. [Rule 3 - Blocking] Lint-required clone cleanups and `toml_insert_assignment` ownership**
- **Found during:** Task 1/2 (`blood lint --json` findings on new code)
- **Issue:** New helpers/tests produced `needless_clone` and `clone_in_loop` findings (`blood lint` must report 0).
- **Fix:** Removed redundant clones, rewrote line rewrite and assignment insertion to avoid loop clones, and made `toml_insert_assignment` take `move assignment: str`.
- **Files modified:** `src/cli/checks.blood`, `src/cli/project.blood`, `src/cli/args_tests.blood`, `src/cli/check_tests.blood`, `src/cli/contract_tests.blood`
- **Verification:** `blood lint --json` -> `{"count":0,...}`.
- **Committed in:** `bb9abe2`, `006c6da`, `617c2c2`

---

**Total deviations:** 3 auto-fixed (3 blocking)
**Impact on plan:** No functional scope creep; all HTTP-10/HTTP-12 deploy policy behaviors are implemented and tested, with existing test files updated only to keep the `run_check` signature compiling.

## Issues Encountered

- `ToolRunner.Fake` queue fixtures cannot be reused across repeated `run_check` deploy iterations; deploy policy tests use `deploy_checks_with` for matrix loops and `ToolRunner.Live`/`run_check_with_lookups` for end-to-end paths, keeping tests deterministic without environment mutation.
- Concurrent unrelated working-tree edits (`.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, root `ROADMAP.md`, `docs/SPEC.md`, `docs/research/*`, untracked `.planning/state.json`) were left untouched and unstaged per the scope boundary.
- `site/demo/shop` recordings/status/docs refresh remains with Plan 02-20 per the phase file-ownership split; this plan updated `docs/CLI.md` and `docs/IMPLEMENTATION-NOTES.md`.

## Authentication Gates

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None in plan files. Secret placeholder/unresolved diagnostics intentionally have no patch (user must configure the referenced env/file secret; patches never embed secret values), and missing/invalid `base_url` patches to a deterministic loopback placeholder with a hint to replace it with the public origin.

## Threat Flags

None — changes stay within the plan threat model (T-02-83..T-02-87/T-02-SC): fail-closed prod policy with stable diagnostics/patches, effective prod profile resolution including nested overrides, no secret value echo (tests use sentinels and injected lookups), verified patch application only, bounded CIDR/limit parsing and no new dependencies.

## Verification Evidence

- `blood test --json src/cli/args_tests.blood src/cli/check_tests.blood src/cli/tls_tests.blood src/cli/contract_tests.blood` -> `ok: true`, picked 79, passed 79, failed 0, refused 0
- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, picked 502, passed 502, failed 0, skipped 0, refused 0
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Next Phase Readiness

- Plan 02-19 bootstrap can reuse the same effective prod secret policy codes (`kardio::security::secret_missing`, `secret_placeholder`, `crypto_memory_in_prod`, `ephemeral_key_dev`), `parse_secret_ref`/`resolve_secret_ref_with` seam and template prod `env:KARDIO_SECRET_KEY` contract; `deploy_checks_with`/`secret_policy_diagnostics` keep fixtures hermetic.
- Plan 02-20 can refresh recorded site/demo docs and status referencing the implemented `check --deploy` behavior documented in `docs/CLI.md`/`docs/IMPLEMENTATION-NOTES.md`.
- Normal `kardio check` warning exit-0 behavior and schema_version 1 shape are preserved for downstream consumers.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Created/modified files exist on disk: `src/cli/args.blood`, `bin/kardio.blood`, `src/cli/checks.blood`, `src/cli/diagnostics.blood`, `src/cli/errors.blood`, `src/cli/project.blood`, `src/cli/tls.blood`, `docs/CLI.md`, `docs/IMPLEMENTATION-NOTES.md`, `.planning/phases/02-http-routing-and-channels/02-18-SUMMARY.md`
- Task commits verified ancestors of HEAD: `bb9abe2`, `006c6da`, `617c2c2`; `commits` measured from ledger `d782784..617c2c2` = 3
- Re-ran targeted suite (79 passed), full suite (502 passed, 0 failed, 0 refused), `blood check` ok, `blood lint --json` count 0
