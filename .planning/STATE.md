---
gsd_state_version: "1.0"
current_phase: 1
current_phase_name: CLI and Agent Contract
status: planning
stopped_at: Phase 1 context gathered
last_updated: "2026-12-26T13:52:32.145Z"
last_activity: 2026-12-26
last_activity_desc: "Recorded linq integration plan as AR-05/Phase 4: single typed query DSL over pkg/sql, kardio.Db/sql.Db bridge, explicit joins/preloads, no second DSL"
state_head: 8025864d32bb57dcd9052cbda209a1a8d2bbad14
progress:
  total_phases: 8
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-12-26)

**Core value:** A developer or coding agent can scaffold, check, test, and ship a full-stack Blood web app through one canonical layout and a stable machine-readable CLI, with every effect and failure declared in the function signature.
**Current focus:** Phase 1 — CLI and Agent Contract

## Current Position

Phase: 1 of 8 (CLI and Agent Contract)
Plan: 0 of 0 in current phase
Status: Ready to plan
Last activity: 2026-12-26 — Recorded linq integration plan as AR-05/Phase 4: single typed query DSL over pkg/sql, kardio.Db/sql.Db bridge, explicit joins/preloads, no second DSL

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

**Velocity:**
- Total plans completed: 0
- Average duration: 0 min
- Total execution time: 0.0 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| - | - | - | - |

**Recent Trend:**
- Last 5 plans: -
- Trend: Stable

*Updated after each plan completion*

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- Phase 0 seed: deterministic `Db.Memory` / `Queue.Inline` layers with explicit `needs`/`fails`; 6 tests pass under `blood check`, `blood test`, `blood lint`
- Ingest: no ADR-locked decisions (0 ADRs); design contract comes from `docs/SPEC.md` and `docs/CLI.md`
- App modes: fullstack is the default (`kardio new <app>`); `--mode api` generates a JSON-only app; both share core layout, effects, tests, and CLI.
- Data access: default `[db] style = "mapper"`; optional `active_record` style over `pkg/sql` with no lazy loading, callbacks, or dynamic finders; shared `kardio.Table` metadata and `kardio db`/`sql.migrate` migrations.
- Fullstack: typed Blood HTML views over `pkg/html` (no separate template DSL), fingerprinted assets, explicit forms/sessions/CSRF, typed SEO metadata, sitemap/robots, redirects, and SEO checks.
- Realtime: basic channels in Phase 2; Action Cable-style `kardio.Hub` in Phase 7 with memory and PostgreSQL `LISTEN/NOTIFY` adapters, presence/auth/backpressure, and generated browser client.
- Query layer: reuse separate Blood package `linq` over `pkg/sql` as the single typed query DSL for Phase 4 once pinned; `kardio.Table` lowers to `sql.Table`/`sql.Row`; generated wrappers delegate filters/order/joins/aggregates to `linq`; resolve `needs { kardio.Db }` vs `linq`'s `needs { sql.Db }` via bridge/wrappers; explicit preloads/joins stay Kardio-generated; no second DSL; `linq` in-memory ops are not `Db.Memory` parity. Reference: `https://github.com/dzmitrys-dev/linq-blood-lang` (`AGENTS.md`).

### Roadmap Evolution

- Roadmap restructured 2026-12-26: added Phase 4 (Optional ActiveRecord-Style Query Layer), Phase 5 (Fullstack Views, Assets, Forms, and SEO), Phase 7 (Realtime Hub and Broadcasts); existing Jobs/Dev/Build moved from Phase 4 to Phase 6; Hardening moved from Phase 5 to Phase 8; Phase 1 extended with MODE-01..03.

### Pending Todos

None yet.

### Blockers/Concerns

- Open questions from docs/SPEC.md §9: `kardio.Table` as compiler derive vs codegen step; `kardio check --json` envelope shape; pin `linq` version/API and resolve `kardio.Db` vs `sql.Db` bridge plus join/preload coverage before Phase 4; documented `Db.Memory` parity subset; hub browser-client packaging/presence semantics; channel/hub model-spec format; WASM packaging for pure routes.
- Blood 0.0.23 limitations (no package-defined attributes/derives, no generic CRUD service op) must be handled by codegen/plain wrappers.

## Deferred Items

Items acknowledged and deferred at milestone close, most recent first:

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| *(none)* | | | | |

## Session Continuity

Last session: 2026-12-26T13:52:32.123Z
Stopped at: Phase 1 context gathered
Resume file: /home/dzmitry/Coding/kardio/.planning/phases/01-cli-and-agent-contract/01-CONTEXT.md
