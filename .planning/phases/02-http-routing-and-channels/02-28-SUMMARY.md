---
phase: 02-http-routing-and-channels
plan: 28
subsystem: http
tags: [limits, zero-meaning, wr-02, wr-03, spool-cap, buffer-cap, gap-closure, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-24
    provides: "project.blood/templates wiring patterns and effective-config parse surface"
  - phase: 02-http-routing-and-channels
    plan: 02-22
    provides: "WS decoder zero-cap guards (ws caps 0 = unbounded at decoder layer)"
  - phase: 02-http-routing-and-channels
    plan: 02-27
    provides: "SSE dedicated message cap and zero queue = unbounded pending semantics"
provides:
  - "Single zero-meaning contract at every Kardio mapping layer: byte/count cap 0 translates to unbounded (None in Option policies, std.u64.MAX sentinel in plain-u64 pkg/http config fields, cap>0 guards in upload/SSE/WS layers); no field passes literal 0 into a literal-cap target and no hidden defaults are invented"
  - "route_policy_for returns Result<http.RoutePolicy, LimitError>: explicit buffer plans enforce body_buffer_bytes via plan_cap_option (WR-03), and spool resolves through one shared spool_cap helper used by both registration and select_body_plan dispatch — spool-zero (including both-zero) fails boot by name via RouteConflict.InvalidPattern instead of registering Spool{0}"
  - "Zero timeouts (idle_ms/read_progress_ms/write_ms/linger_ms) rejected by name at effective-config parse; h2_max_streams=0 translated to u32::MAX; 19-field disposition table documented above zero_limit_flags"
  - "Upload parser treats max_part_bytes=0 as unbounded: max_body=0 accepts non-empty parts, positive caps still reject at cap+1"
affects: [02-29, 02-30]

actuals:
  tokens: 6913
  tasks: 3
  commits: 5
  plan_head_before: ebfe2f5461eba2a68b0f66f8c4ed706bfbe8f875
  plan_head_after: 6869247350bc46ef2703a082b8047ea50d04a0bb

tech-stack:
  added: []
  patterns:
    - "Zero translation helpers: limit_option (0->None) for Option caps, limit_or_unbounded (0->std.u64.MAX) only for plain-u64 pkg/http byte/count caps, plan_cap_option for budget-vs-other Option composition"
    - "One spool rule, two layers: a single spool_cap helper (explicit positive cap only) backs both route_policy_for registration and select_body_plan dispatch so they cannot diverge"
    - "Deploy-lenient prod parse: check --deploy forces prod through parse_prod_effective_config with allow_zero_timeouts so weakened-limit diagnostics with patches fire instead of a pre-diagnostic parse death"

key-files:
  created: []
  modified:
    - src/http/limits.blood
    - src/http/exchange.blood
    - src/http/upload.blood
    - src/http/limits_tests.blood
    - src/http/upload_tests.blood
    - src/cli/project.blood
    - templates/kardio.toml
    - src/cli/templates.blood

key-decisions:
  - "Timeouts stay literal in to_http_config/to_sse_config mapping fns (parse rejects config-path zeros by name in Task 2); only byte/count caps get limit_or_unbounded, per plan action scope"
  - "h2_max_streams=0 translated (not rejected): probe showed no Kardio consumer allocates sized by it (mapping + deploy rule only), so limit_or_unbounded before the u32 clamp yields u32::MAX unbounded streams, pinned by test"
  - "Deploy prod parse (parse_prod_effective_config/load_prod_effective_config, used only by check --deploy) stays lenient on zero timeouts: the existing deploy matrix sets idle/read_progress/write_ms=0 one at a time and expects CODE_LIMITS_WEAKENED diagnostics with verified patches; strict rejection applies to every non-deploy effective parse"
  - "spool_cap returns LimitError{field: body_spool_bytes, message: spool body_plan requires a positive max_bytes} verbatim at both layers; exchange_register_one maps it to RouteConflict.InvalidPattern{index, path, reason} exactly like the merge_route_limits Err arm"

patterns-established:
  - "Every [server.limits] field has one documented zero disposition (table above zero_limit_flags): MAX-sentinel / None / layer-guard / parse-rejected — inspectable in code and pinned by the all-19 table test"

requirements-completed: [HTTP-10, HTTP-13]

coverage:
  - id: D1
    description: "All-19-fields zero table: caps translate 0 to unbounded at mapping layers (None/MAX/layer-guard), minimal positive 1 stays exact"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/limits_tests.blood#zero limits table translated unbounded disabled or rejected at every mapping layer"
        status: pass
    human_judgment: false
  - id: D2
    description: "Explicit buffer plan enforces body_buffer_bytes; spool single rule at registration (route_policy_for Result -> boot InvalidPattern) and dispatch (select_body_plan), spool-zero both-zero and spool-positive cases named"
    requirement: "HTTP-13"
    verification:
      - kind: unit
        ref: "src/http/limits_tests.blood#route policy zero max_body unbounded and explicit buffer plan enforces buffer cap"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#spool zero rejected at registration and dispatch with named field"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#spool positive cap accepted at registration and dispatch"
        status: pass
    human_judgment: false
  - id: D3
    description: "Upload zero: max_body=0 accepts non-empty part; 33-byte part under 32 cap rejected, at-cap accepted; zero timeouts rejected by name at parse with deploy leniency preserved"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/upload_tests.blood#upload zero max body accepts non-empty part and positive cap still rejects"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#zero timeouts rejected by name at effective config parse"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#deploy check rejects zero and oversized server limits with patches"
        status: pass
    human_judgment: false

duration: 6 min
completed: 2026-12-27
status: complete
commits: 5
plan_head_before: ebfe2f5461eba2a68b0f66f8c4ed706bfbe8f875
plan_head_after: 6869247350bc46ef2703a082b8047ea50d04a0bb
---

# Phase 2 Plan 28: Zero-Meaning Contract Core + Buffer Cap (WR-02/WR-03) Summary

**Literal-0 pass-through is gone: every `[server.limits]` cap now translates 0 to unbounded at its Kardio mapping layer (or is rejected by name for timeouts/spool), explicit buffer plans enforce `body_buffer_bytes`, and one shared `spool_cap` rule fails spool-zero routes at boot instead of registering `Spool{0}`.**

## Performance

- **Duration:** 6 min
- **Started:** 2026-12-27T17:31:24Z
- **Completed:** 2026-12-27T17:37:18Z
- **Tasks:** 3
- **Files modified:** 8

## Accomplishments
- WR-03 closed: `route_policy_for` buffer branch now uses `plan_cap_option(max_body_opt, body_buffer_bytes)` — explicit buffer with `body_buffer_bytes=100` yields `Buffer{max_bytes: Some(100)}` (was `Some(max_body)`), both-zero yields `None`, buffer-zero with positive max_body yields the max_body.
- WR-02 core closed at the config/mapping/upload layers: `limit_or_unbounded` in `to_http_config` (max_body/max_chunked_wire/max_head/max_headers), `to_h2_config` (h2_max_body/h2_max_buffered, h2_max_streams clamped to u32), `to_sse_config` (sse queue bytes); `limit_option` in `route_policy_for`; upload part check guarded `max_part_bytes > 0u64 &&` mirroring the total-body guard. WS/SSE-runtime zero semantics from 02-22/02-27 are documented by reference in the disposition table.
- Spool single rule: `spool_cap(limits) -> Result<u64, LimitError>` (spool_bytes>0 AND plan_cap>0) is called by both `route_policy_for` (now `Result`, spool-zero → `Err{field: body_spool_bytes}`) and `select_body_plan` (forced-spool branch refactored onto it). `exchange_register_one` maps the Err to `RouteConflict.InvalidPattern` before `RouterBuilder.add`, so a both-zero spool never reaches pkg/http.
- Timeout disposition: `eff_read_timeout` rejects explicit `idle_ms/read_progress_ms/write_ms/linger_ms = 0` at effective-config parse naming the field; caps and `h2_max_streams=0` (→ u32::MAX) still parse. Deploy prod parse stays lenient so `check --deploy` keeps flagging zero timeouts with patches (full 41-test check_tests suite green).
- Template zero-contract comment rewritten to the implemented rule in `templates/kardio.toml`, its byte-identical `KARDIO_TOML` mirror, and the `limits.blood` module doc; the stale "passes 0 through untouched" phrase is absent from all three. No template values changed.

## Task Commits

Each task was executed test-first where applicable (RED test commit → GREEN fix commit):

1. **Task 1 (tracer): End-to-end zero path — route_policy_for + upload + to_http_config table for every field**
   - `1c29f71` test(02-28): add failing zero-meaning and spool-cap tests
   - `0c51df4` fix(02-28): translate zero caps, enforce buffer cap, single spool rule
2. **Task 2: Timeout/zero disposition at effective-config parse (reject unsupported zeros by name)**
   - `96c8aba` test(02-28): add failing zero-timeout parse rejection tests
   - `c3affe3` fix(02-28): reject zero timeouts by name at config parse
3. **Task 3: Template zero-contract comment correction (template + mirror)**
   - `6869247` docs(02-28): correct zero-contract comment in template and mirror

**Plan metadata:** recorded in git log as `docs(02-28): complete zero-meaning contract core plan`

_Note: TDD tasks have multiple commits (test → fix). Tracer gate: after Task 1 GREEN, the tracer verify was re-run end-to-end (limits+upload tests 21/21, `blood check` ok, lint 0) before expanding — automated-only verify under end-of-phase human-verify mode, so no checkpoint was synthesized. ⚡ Tracer verified end-to-end — expanding._

## Files Created/Modified
- `src/http/limits.blood` — `limit_option`/`limit_or_unbounded` helpers applied in `to_http_config`/`to_h2_config`/`to_sse_config`; `plan_cap_option` + shared `spool_cap`; `route_policy_for -> Result` (Buffer via plan_cap_option, Spool via spool_cap, Worker/max_body via limit_option); `select_body_plan` forced-spool on spool_cap; 19-field disposition table above `zero_limit_flags`; module doc corrected.
- `src/http/exchange.blood` — `exchange_register_one` matches the `route_policy_for` Result; Err maps to `fail http.RouteConflict.InvalidPattern { index, path, reason: err.message }` before registration.
- `src/http/upload.blood` — part-size check guarded with `max_part_bytes > 0u64 &&` (0 = unbounded); `upload_limits_from_server` doc states both caps disabled at zero.
- `src/cli/project.blood` — `eff_read_timeout` used for the 4 timeout fields in `eff_read_limits`; strict/lenient parse modes threaded through resolve/parse/load (`parse_prod_effective_config`/`load_prod_effective_config` lenient for deploy flagging).
- `templates/kardio.toml` + `src/cli/templates.blood` — zero-contract comment rewritten identically in both.
- `src/http/limits_tests.blood` — all-19 zero table test (incl. minimal-positive-1), buffer-cap tests, spool-zero/spool-positive both-layers tests, zero-timeout parse-rejection + h2_max_streams + deploy-leniency test; call sites unwrapped to Result.
- `src/http/upload_tests.blood` — zero max_body non-empty-part acceptance + 32/33-byte boundary test.

## Decisions Made
- **Timeouts literal in mapping fns, rejected at parse.** `to_http_config`/`to_sse_config` pass timeout fields through unchanged: the config path (the only documented source of zeros) now rejects them by name, and inventing a MAX timeout at the mapping layer would contradict Task 2's rejection contract. The disposition table states this explicitly.
- **`h2_max_streams=0` translated, not rejected.** Probe: consumers in-repo are only the mapping fn and the deploy rule (max 4096, zero_disallowed) — nothing allocates sized by it. `limit_or_unbounded` → clamp gives `u32::MAX`; deploy still flags prod zero via zero_flags.
- **Deploy prod parse lenient on zero timeouts.** The existing deploy matrix (`check_tests` "deploy check rejects zero and oversized server limits with patches") zeroes idle/read_progress/write_ms in kardio.toml and expects `CODE_LIMITS_WEAKENED` diagnostics with verified patches; a strict prod parse would die with CliError before diagnostics. Lenient-prod + strict-everywhere-else satisfies both Task 2 Test 1 and Test 4; pinned by test.
- **Spool error identity preserved.** `spool_cap` reuses select_body_plan's exact field/message (`body_spool_bytes` / "spool body_plan requires a positive max_bytes") so registration and dispatch failures are indistinguishable by design.
- **pkg/http clamp awareness recorded.** `Config.max_head`/`max_headers` docs state values above u32/u16 MAX clamp inside pkg/http, and `max_chunked_wire=0` derives from max_body there — mapping 0 to MAX at the Kardio layer (per plan Test 3) is safe under those clamps/comparisons; spool is deliberately never mapped to MAX.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Deploy prod parse made lenient on zero timeouts (strict rejection kept for all non-deploy parses)**
- **Found during:** Task 2 (read_first: deploy path in checks.blood/project.blood)
- **Issue:** The plan requires both (a) effective-config parse rejects zero timeouts and (b) the existing deploy zero-flag matrix stays green. But `deploy_checks_with` parses via `parse_prod_effective_config` (= strict parse after (a)) and the matrix test zeroes idle/read_progress/write_ms expecting weakened-limit diagnostics with patches — a strict prod parse would fail the whole check with CliError before any diagnostic, breaking Test 4 and the matrix.
- **Fix:** Threaded an `allow_zero_timeouts` mode through resolve/parse/load; only the deploy-only prod entry points (`parse_prod_effective_config`, `load_prod_effective_config` — sole consumers are the deploy checks) pass lenient. Normal `parse_effective_config`/`load_effective_config`/bootstrap/tls paths reject by name. Pinned in the new parse test (prod parse Ok + zero_flags; dev parse Err naming the field).
- **Files modified:** src/cli/project.blood, src/http/limits_tests.blood
- **Verification:** new zero-timeout test green; `blood test --json src/cli/check_tests.blood` 41/41 (deploy matrix + patches intact); limits+tls tests 19/19.
- **Committed in:** `c3affe3` (Task 2 GREEN)

**2. [Rule 2 - Missing critical] SPEC zero-contract lines not updated in this plan (concurrent dirty tree + 02-30 gate ownership)**
- **Found during:** Task 3 (docs-in-step check)
- **Issue:** `docs/SPEC.md:421-423` still says 0 is "(passed through untouched)" and `:678` states the generic disabled rule without the timeout/spool exceptions. AGENTS.md (docs in step) would normally require fixing them here, but SPEC.md carries unrelated uncommitted edits from a concurrent session (linq v0.4.1 sections) and the dispatch requires staging only this plan's files; committing SPEC would sweep the other session's hunks.
- **Fix:** Left SPEC untouched; recorded here as disclosed debt for the presentation gate. Template, mirror, and limits module doc (the plan-scoped surfaces) are corrected and drift-guarded.
- **Files modified:** none (deferred)
- **Verification:** `node scripts/check-presentation.mjs origin/main` → 0 errors, 0 warnings.
- **Committed in:** n/a — tracked for plan 02-30 (phase docs/presentation gate)

---

**Total deviations:** 2 auto-fixed/deferred (Rule 3, Rule 2-deferred)
**Impact on plan:** Deviation 1 is the only implementation consistent with both halves of Task 2 (reject-by-name + deploy matrix green); user-visible behavior matches the plan's Test 4 ("deploy-path zeros unchanged"). Deviation 2 affects only SPEC prose, owned by 02-30.

## Issues Encountered
- TDD evidence classifier (`gsd_run check tdd-red-evidence`) returns `INVALID_RED/invalid_record` for Blood `--json` reports (unsupported format — same limitation documented in 02-22/02-24/02-27). RED was proven semantically per task (exact target tests failing on planned assertions, zero refused) — see TDD Gate Compliance.
- Task 1 GREEN initially produced 4 `needless_clone` lint advice findings (`.clone()` into read-borrow params in the new spool tests); removed in the same GREEN commit — final lint count 0.
- Task 1 RED commit includes the `route_policy_for -> Result` signature change and its exchange.blood consumer wiring as a minimal stub returning pre-fix behavior (same pattern as 02-22), so RED failures are semantic assertion failures, not compile refusals.
- Authentication gates: none occurred.

## TDD Gate Compliance

| Task | RED commit | GREEN commit | RED evidence (semantic) |
|------|-----------|-------------|-------------------------|
| 1 (tracer) | `1c29f71` test(02-28) | `0c51df4` fix(02-28) | exit 1, picked 21, passed 13, failed 8, refused 0 — zero table, buffer cap, spool both-layers, upload zero-part and updated existing expectations |
| 2 | `96c8aba` test(02-28) | `c3affe3` fix(02-28) | exit 1, picked 12 (limits file), passed 11, failed 1, refused 0 — exactly the new zero-timeout parse test (parse accepted 0) |

Task 3 is `type="auto"` without `tdd` (single docs commit `6869247`). No REFACTOR commits (no cleanup needed beyond the lint fix folded into Task 1 GREEN). Each GREEN follows its RED in ancestry. Machine classifier limitation (Blood JSON unsupported) is disclosed above; semantic RED assessment: target tests executed and failed on planned assertions for the intended reasons, with no compile/load faults in the new tests.

## Verification

| Command | Exit | Result |
|---------|------|--------|
| `blood test --json src/http/limits_tests.blood src/http/upload_tests.blood` (Task 1 RED) | 1 | ok:false, picked 21, passed 13, failed 8, refused 0 |
| `blood test --json src/http/limits_tests.blood src/http/upload_tests.blood` (Task 1 GREEN + tracer gate) | 0 | ok:true, picked 21, passed 21, failed 0 |
| `blood test --json src/http/limits_tests.blood` (Task 2 RED) | 1 | ok:false, picked 12, passed 11, failed 1, refused 0 |
| `blood test --json src/http/limits_tests.blood src/cli/tls_tests.blood` (Task 2 GREEN) | 0 | ok:true, picked 19, passed 19, failed 0 |
| `blood test --json src/cli/check_tests.blood` (Task 2 deploy matrix) | 0 | ok:true, picked 41, passed 41, failed 0 |
| `blood test --json src/cli/templates_tests.blood src/http/limits_tests.blood` (Task 3) | 0 | ok:true, picked 20, passed 20, failed 0 (mirror byte-identity) |
| `blood check && blood test && blood lint --json` (final full gate) | 0 | check ok; picked 580 passed 580 failed 0; lint `{"count":0,...}` |
| `grep -c "passes 0 through untouched" templates/kardio.toml src/cli/templates.blood src/http/limits.blood` | — | 0 in all three files |
| `grep -n "must be positive" src/cli/project.blood` | — | eff_read_timeout helper (line 940) + max_conns/max_in_flight precedents |
| `grep -n "disposition" src/http/limits.blood` | — | module-doc pointer + 19-field table above zero_limit_flags; every zero_limit_flags field name present in the table |
| `sed -n '/pub fn route_policy_for/,/^}/p' src/http/limits.blood` | — | no `Option.Some(limits.max_body)` literal-0 path; Buffer branch references body_buffer_bytes via plan_cap_option; Spool via spool_cap |
| `node scripts/check-presentation.mjs origin/main` | 0 | 0 errors, 0 warnings (SPEC prose lines deferred to 02-30, see Deviations) |

Docs-Impact: template zero-contract comment corrected (template + mirror + module doc in this plan); SPEC.md:421/678 prose is tracked for the 02-30 presentation gate (concurrent dirty SPEC, Deviation 2). No CLI command/flag/exit-code, schema, site, or generated-layout changes.

## Known Stubs
None — stub scan (TODO/FIXME/placeholder patterns) over the realized diff is clean; every new helper/path (translation, spool_cap, timeout rejection, upload guard) is wired and exercised by the named tests above.

## Threat Flags
None — no new endpoints, auth paths, or trust-boundary surface beyond the plan's threat register; mitigations T-02-110 (zero pass-through DoS) and T-02-111 (discarded buffer cap) are implemented by this diff. No new packages (T-02-SC respected).

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Gap 02-13 T1 core (WR-02) closed at HEAD for config/mapping/upload layers (WS decoder part in 02-22, SSE part in 02-27 — integrated by reference in the disposition table); gap 02-13 T2 buffer part (WR-03) closed. The spool cross-shard part is plan 02-29. Requirements marking stays with the verifier (`gap_closure: true` — ready-ids gate returns none for this plan).
- Ready for the remaining Phase 2 gap-closure plans (02-29, 02-30); 02-30 still owns live-socket manual verification, the phase docs/presentation gate, and the deferred SPEC zero-contract prose (Deviation 2).
- Note for config authors: `idle_ms/read_progress_ms/write_ms/linger_ms = 0` in kardio.toml (any profile) now fails config load by name — omit the key for the safe default. Byte/count cap zeros remain valid and now truly mean unbounded; `check --deploy` still rejects zero/weakened prod values with patches.

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*

## Self-Check: PASSED

- Files exist: `src/http/limits.blood`, `src/http/exchange.blood`, `src/http/upload.blood`, `src/http/limits_tests.blood`, `src/http/upload_tests.blood`, `src/cli/project.blood`, `templates/kardio.toml`, `src/cli/templates.blood`, `02-28-SUMMARY.md` — FOUND.
- Commits exist as ancestors of HEAD: `1c29f71`, `0c51df4`, `96c8aba`, `c3affe3`, `6869247` — FOUND (5 measured from the plan ledger `ebfe2f5..HEAD`, matching SUMMARY `commits: 5`).
