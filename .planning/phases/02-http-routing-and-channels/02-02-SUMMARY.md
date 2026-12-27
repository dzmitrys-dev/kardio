---
phase: 02-http-routing-and-channels
plan: 02
subsystem: docs
tags: [docs-01, dx-01, tool-01, spec, cli, templates, config, schemas, assets-manifest, site-status]

requires:
  - phase: 02-http-routing-and-channels
    plan: 01
    provides: "Blood 0.0.24 target toolchain, http dep/grants, lint JSON decoder and docs baseline"

provides:
  - "docs/SPEC.md locked DX-01 grammar, §4.3 fails mapping, §4.4 group/limits grammar, startup/limits/security/assets/hub contracts and 12-phase references"
  - "docs/CLI.md scope-aware check/--deploy contract, DX-01 legacy diagnostic, builtin health routes shape, browser-client scope, TLS/WASM flag naming"
  - "README.md and root ROADMAP.md reconciled with admin/Mail contract, config keys, 12-phase order, prod channels.adapter and research links"
  - "templates/kardio.toml Phase 2 keys ([channels].mode, [server].runtime/allowlists/[server.limits], [security].crypto/secret_refs, [profiles.prod.security].secret_refs) mirrored byte-identically in src/cli/templates.blood"
  - "templates/SKILLS.md DX-01/layout/planned-status guide mirrored byte-identically in SKILLS_MD and asserted by templates_tests.blood"
  - "schemas/assets.schema.json version-1 strict asset manifest contract for .kardio/assets.json"
  - "Frozen v1 check/map schema policy with coordinated v2 escalation rule recorded in docs/IMPLEMENTATION-NOTES.md"
  - "Planning docs (.planning/PROJECT.md, REQUIREMENTS.md, STATE.md) and site status aligned to 12-phase numbering and DX-01/TOOL-01/DOCS-01"

affects: [02-03, 02-04, 02-05, 02-06, 02-13, 02-18, 02-19, 02-20, site]

actuals:
  tokens: 27287
  tasks: 3
  commits: 3
plan_head_before: 9dafe4de639cdf9a98863762ef299ed3347b1906
plan_head_after: 4a821cd68d84eabbaeaee52a4ad1fc2854d4b834

tech-stack:
  added:
    - "schemas/assets.schema.json (JSON Schema draft 2020-12, schema_version 1)"
  patterns:
    - "template/key contract documented in templates and mirrored byte-for-byte into src/cli/templates.blood with drift assertions"
    - "strict JSON schemas kept at schema_version 1 with explicit coordinated version-2 escalation rule"
    - "effective profile = base tables + selected [profiles.<profile>] nested overrides"

key-files:
  created:
    - schemas/assets.schema.json
  modified:
    - docs/SPEC.md
    - docs/CLI.md
    - README.md
    - ROADMAP.md
    - docs/IMPLEMENTATION-NOTES.md
    - templates/kardio.toml
    - templates/SKILLS.md
    - src/cli/templates.blood
    - src/cli/templates_tests.blood
    - .planning/PROJECT.md
    - .planning/REQUIREMENTS.md
    - .planning/STATE.md
    - site/src/data/status.ts

key-decisions:
  - "Frozen schemas stay schema_version 1 (check/map) with existing contract.kind values and strict additionalProperties: false; any unavoidable new field requires bumping both to schema_version 2 with mirror tests and docs in the same commit"
  - "templates/kardio.toml locks Phase 2 config keys with positive safe defaults: [channels] mode=realtime, [server] runtime=generated, allowed_hosts/allowed_origins/trusted_proxy_cidrs=[], [server.limits] caps, [security] crypto=live and secret_refs=[], [profiles.prod.security] secret_refs=[\"env:KARDIO_SECRET_KEY\"]; no literal secrets"
  - "Zero-meaning contract: 0 means explicitly disabled/unbounded for every numeric [server.limits] cap/timeout, never a hidden default; templates use positive values and check --deploy rejects weakened prod caps"
  - "Effective profile resolution is one shared rule: base tables + selected [profiles.<profile>] nested overrides; runtime startup/check/check --deploy read that merged view"
  - "templates/kardio.toml and templates/SKILLS.md remain the source of truth, mirrored byte-for-byte into KARDIO_TOML/SKILLS_MD with drift assertions in templates_tests.blood"
  - "docs/SPEC.md §4.4 locks DX-01 arrow declarations (get/post/... \"...\" => handler, channel, stream), handler-owned signatures, declaration-order group/middleware accumulation, legacy legacy_signature errors with verified patches, and route/group limits blocks"
  - "site/src/pages/index.astro already correctly labeled the missing HTTP server and Blood 0.0.24, so it needed no change; site/src/data/status.ts planned list was updated to the 12-phase roadmap"

patterns-established:
  - "docs/templates/schemas are the contract; every Phase 2 runtime plan reads one config/contract source instead of re-declaring keys"
  - "Embedded template mirrors are verified byte-identical and rendered-token-free by templates_tests.blood"

requirements-completed: [DOCS-01]

coverage:
  - id: D1
    description: "docs/SPEC.md, docs/CLI.md, README.md and root ROADMAP.md reconciled with locked DX-01 grammar, 12-phase numbering, scope-aware check/--deploy, admin/Mail contracts and research links"
    requirement: "DOCS-01"
    verification:
      - kind: other
        ref: "grep token checks over docs/SPEC.md docs/CLI.md README.md ROADMAP.md (all >=1; 'phases 2–9' = 0; legacy @kardio.<verb>( examples = 0)"
        status: pass
      - kind: other
        ref: "blood check && blood lint --json -> ok: check; count 0 findings"
        status: pass
    human_judgment: false
  - id: D2
    description: "templates/kardio.toml and templates/SKILLS.md carry Phase 2 keys, DX-01/layout guidance and library-served auth wording, mirrored byte-for-byte in src/cli/templates.blood"
    requirement: "DOCS-01"
    verification:
      - kind: unit
        ref: "src/cli/templates_tests.blood#embedded templates match templates files byte-for-byte"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#render_template renders both modes without leftover tokens"
        status: pass
      - kind: other
        ref: "grep token checks over templates/kardio.toml and templates/SKILLS.md + node mirror equality check -> byte-identical"
        status: pass
    human_judgment: false
  - id: D3
    description: "schemas/assets.schema.json version-1 strict asset manifest contract added; check/map schemas stay v1 strict with policy recorded in IMPLEMENTATION-NOTES"
    requirement: "DOCS-01"
    verification:
      - kind: other
        ref: "node -e JSON.parse on check/map/assets schemas -> all parse; strictness/schema_version/kind enum assertions pass"
        status: pass
      - kind: other
        ref: "grep assets schema tokens schema_version/precompressed/sri/const 1 -> pass"
        status: pass
    human_judgment: false
  - id: D4
    description: "Planning docs and site status aligned with 12-phase numbering, DX-01/TOOL-01/DOCS-01 decisions and planned-only status labels"
    requirement: "DOCS-01"
    verification:
      - kind: other
        ref: "grep checks over .planning/PROJECT.md, REQUIREMENTS.md, STATE.md and site/src/data/status.ts -> pass"
        status: pass
    human_judgment: false

# Metrics
duration: 9min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 02: DOCS-01 Contract Reconciliation Summary

**Reconciled SPEC, CLI, README, root ROADMAP, config/SKILLS templates with byte-identical mirrors, new assets schema and frozen v1 schema policy for the 12-phase, DX-01, TOOL-01 contract**

## Performance

- **Duration:** 9 min
- **Started:** 2026-12-27T05:36:00Z
- **Completed:** 2026-12-27T05:45:00Z
- **Tasks:** 3
- **Files modified:** 14 (1 created, 13 modified)

## Accomplishments

- `docs/SPEC.md` §4.3/§4.4 now state the locked DX-01 single-declaration grammar (`get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`), handler-owned parameters/result/`needs`/`fails`, declaration-order group/middleware accumulation, legacy `@kardio.*` errors with verified patches, and route/group `limits` blocks; §4.3 fixes deterministic `fails` → HTTP status mapping; §2.6/§3/§4.8/§4.9/§4.11/§5 document `kardio.Startup`/`app/startup.blood`, `[server] runtime`, `[server.limits]` with the zero-meaning contract, allowlists, `[security] secret_refs` (`env:VAR`/`file:/path`, prod `env:KARDIO_SECRET_KEY`), `crypto = "live"|"memory"`, `schemas/assets.schema.json`/`.kardio/assets.json`, and the Phase 2-vs-Phase 9 Hub boundary; §9's resolved route-syntax question is gone and §2.0 links `docs/research/magic-and-performance.md`.
- `docs/CLI.md` uses 12-phase numbering (no "phases 2–9"), documents scope-aware `kardio check` (warnings exit 0; `--deploy` evaluates the merged prod profile and fails closed on secrets/crypto/limits/TLS with stable codes and verified patches), DX-01 `kardio::route::legacy_signature` error+patch, `routes --json` builtin health marker and stream/channel shapes, `app/assets/kardio-client.js` scope, and `--target wasm32` / `--allow-direct-tls` naming.
- `README.md` and root `ROADMAP.md` reconcile the admin contract (`[admin]`, `app/admin/`, Phase 10), `kardio.Mail`/`kardio.MailError` (Phase 5), `[app] base_url`, capability/profile keys, production `channels.adapter = "postgres"`, `--allow-direct-tls`, `--target wasm32`, scope-aware `check`, 12-phase order and research links, keeping planned features labeled planned.
- `templates/kardio.toml` adds `[channels] mode = "realtime"`, `[server] runtime = "generated"`, `allowed_hosts`/`allowed_origins`/`trusted_proxy_cidrs`, the 19-key `[server.limits]` safe-default table + zero-meaning comment, `[security] crypto = "live"`/`secret_refs = []`, and `[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]` with no literal secrets; `templates/SKILLS.md` adds the DX-01 Routes section and Phase 2 layout while keeping library-served auth + `--eject <screen>` wording. Both are mirrored byte-for-byte into `KARDIO_TOML`/`SKILLS_MD` and asserted by `src/cli/templates_tests.blood`.
- `schemas/assets.schema.json` defines the strict version-1 `.kardio/assets.json` manifest (logical path → `url`, `content_hash`, `size`, `mime`, `sri` SHA-384 default, optional `precompressed` `br`/`gzip`/`zstd`); `schemas/check.schema.json` and `schemas/map.schema.json` stay strict at `schema_version: "1"` with the coordinated v2 escalation rule recorded in `docs/IMPLEMENTATION-NOTES.md` (which also records the config template contract and effective-profile merge rule).
- Planning docs (`PROJECT.md`, `REQUIREMENTS.md`, `STATE.md`) updated to Blood 0.0.24 and DX-01/TOOL-01/DOCS-01 decisions; `site/src/data/status.ts` planned entries label the Phase 2–12 roadmap without promoting planned work.

## Task Commits

Each task was committed atomically:

1. **Task 1: Reconcile SPEC, CLI, README and root ROADMAP contract docs (tracer)** - `a36088c` (docs)
2. **Task 2: Extend config templates, SKILLS guide and embedded mirrors for Phase 2 keys and layout** - `e9db8cb` (docs)
3. **Task 3: Lock schema policy, add assets schema, and sync planning/site status** - `4a821cd` (docs)

**Plan metadata:** committed separately as `docs(02-02): complete DOCS-01 ... plan` (SUMMARY.md, STATE.md, ROADMAP.md, REQUIREMENTS.md via `gsd_run query`)

## Files Created/Modified

- `schemas/assets.schema.json` — new strict draft 2020-12 asset manifest schema (schema_version 1, `precompressed` variants)
- `docs/SPEC.md` — DX-01 grammar, fails mapping, startup/limits/security/assets/hub contracts, 12-phase and research links
- `docs/CLI.md` — scope-aware check/--deploy, DX-01 legacy diagnostic/patch, builtin routes shape, flags, 12-phase numbering
- `README.md` — admin/Mail/MailError/config contract, 12-phase roadmap and research links, planned labels preserved
- `ROADMAP.md` — root roadmap cross-cutting DOCS-01 items, research links, Phase 2–12 contract notes
- `docs/IMPLEMENTATION-NOTES.md` — Phase 2 config template contract, effective-profile merge rule, frozen v1 schema policy
- `templates/kardio.toml` — Phase 2 server/channels/security/limits/prod-security keys
- `templates/SKILLS.md` — DX-01 Routes section, Phase 2 layout tree, planned-status note
- `src/cli/templates.blood` — byte-identical `KARDIO_TOML` and `SKILLS_MD` mirrors
- `src/cli/templates_tests.blood` — assertions for new keys, layout and DX-01 grammar
- `.planning/PROJECT.md` — Blood 0.0.24 state, DX-01/TOOL-01/DOCS-01 decisions
- `.planning/REQUIREMENTS.md` — D-33/D-34/D-35 traceability annotations on DOCS-01/DX-01/TOOL-01
- `.planning/STATE.md` — 0.0.24 limitation note updated
- `site/src/data/status.ts` — planned list aligned to Phase 2–12 roadmap

## Decisions Made

- Frozen JSON schemas stay `schema_version: "1"` with existing `contract.kind` values; the `routes --json` `builtin` marker is a CLI shape field, not a `map.schema.json` change; any future unavoidable field requires a coordinated v2 bump + mirror tests + docs.
- Template config keys and `[server.limits]` safe defaults are locked with the zero-meaning contract (`0` = explicitly disabled/unbounded) and dev base `secret_refs = []` vs prod `secret_refs = ["env:KARDIO_SECRET_KEY"]`.
- One effective-profile rule (base + `[profiles.<profile>]` nested overrides) is documented for Plans 02-13/02-18/02-19 to share.
- `site/src/pages/index.astro` already stated no HTTP server yet and Blood 0.0.24, so it was left unchanged; `site/src/data/status.ts` was updated instead.
- `npm run record` regeneration was intentionally deferred to Plan 02-04 per the plan.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Untracked `.planning/state.json` (orchestrator state) and a concurrent `docs/research/local-development.md` appeared in the working tree; both were left untouched and unstaged during task commits per the scope boundary.
- Commits were made on `main` under the orchestrator's sequential-execution dispatch (`branching_strategy: none`), matching the prior plan's commit convention.

## Authentication Gates

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None.

## Threat Flags

None — changes are contract docs/templates/schemas within the plan's threat model (T-02-05..T-02-08); no literal secrets, wildcard CORS or trusted-proxy defaults.

## Verification Evidence

- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, `picked: 198`, `passed: 198`, `failed: 0`, `skipped: 0`, `refused: 0`
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`
- `blood test --json src/cli/templates_tests.blood` -> `ok: true`, `passed: 4`, `failed: 0`
- `node -e` JSON.parse over `schemas/check.schema.json`, `schemas/map.schema.json`, `schemas/assets.schema.json` -> all parse; strictness, `schema_version: "1"`, code pattern and `contract.kind` enum unchanged
- Token checks: SPEC (`get "/users/:id" => get_user`, `channel "/rooms/:room_id" => room`, `stream "/orders/:id/events" => order_events`, `app/startup.blood`, `server.limits`, `kardio.Startup`, `schemas/assets.schema.json`) all present; legacy inline route examples 0; §9 route syntax question removed; `phases 2–9` in CLI 0; templates/README/ROADMAP required tokens present (`channels.adapter`, `--allow-direct-tls`, `--target wasm32`, `MailError`, `app/admin/`, `magic-and-performance.md`, etc.)
- Mirror check (`node`): `KARDIO_TOML` === `templates/kardio.toml` and `SKILLS_MD` === `templates/SKILLS.md` byte-for-byte

## Next Phase Readiness

- DOCS-01 is complete; the 12-phase, DX-01 (D-34), TOOL-01 (D-35) and Phase 2 config/startup/limits/assets contracts are one canonical source for Plans 02-03 onward.
- `schemas/assets.schema.json` and the frozen v1 policy are ready for Plan 02-13/02-18 consumers.
- `site/src/content/docs/docs/*.mdx` describes works-today behavior and needed no change; `npm run record` fixtures belong to Plan 02-04.

## Self-Check: PASSED

- Created file exists on disk: `schemas/assets.schema.json`, `.planning/phases/02-http-routing-and-channels/02-02-SUMMARY.md`
- Task commits verified ancestors of HEAD: `a36088c`, `e9db8cb`, `4a821cd`; `commits` measured from ledger `9dafe4d..4a821cd` = 3
- Re-ran all task acceptance criteria and plan verification commands (see Verification Evidence) — all pass

---

*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
