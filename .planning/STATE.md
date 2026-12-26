---
gsd_state_version: "1.0"
current_phase: 01
current_phase_name: CLI and Agent Contract
status: executing
stopped_at: Phase 1 UI-SPEC approved
last_updated: "2026-12-26T17:35:16.744Z"
last_activity: 2026-12-26
last_activity_desc: Incorporated 2026 batteries-included research report into GSD roadmap/requirements/docs across phases; decided to trust Blood cryptography via kardio.Crypto
state_head: 6b1512f91afb260e5b94265b140e3f56dd26360d
progress:
  total_phases: 9
  completed_phases: 0
  total_plans: 7
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-12-26)

**Core value:** A developer or coding agent can scaffold, check, test, and ship a full-stack Blood web app through one canonical layout and a stable machine-readable CLI, with every effect and failure declared in the function signature.
**Current focus:** Phase 1 — CLI and Agent Contract

## Current Position

Phase: 01 (CLI and Agent Contract) — READY TO EXECUTE
Plan: 0 of 0 in current phase
Status: Ready to execute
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
- Runtime (SPEC §2.6, HTTP-07/HTTP-08/RT-03, PROC-01): default one process with sharded `pkg/http` reactors (SO_REUSEPORT) + bounded `std.tasks.PoolTasks` worker pool; sync handlers in request scopes, 503 + `Retry-After` backpressure, graceful drain, first-class SSE/WebSocket; `kardio.Db`/`Queue`/`Hub` and test layers are `shareable service`s; process-per-core mode deferred to a config/flag with unchanged app API.
- Research incorporation (2026-12-26): [reports/Заимствования у Rails Laravel Phoenix Loco.md](../reports/Заимствования%20у%20Rails%20Laravel%20Phoenix%20Loco.md) mapped into roadmap phases starting from Phase 2 (Phase 1 was planned before the research): DOCS-01, HTTP-09..13, CRYPTO/SEC/AUTH/AUTHZ/MAIL/NOTIF/FILE/CACHE/RATE/OBS/HEALTH, MOD/DB/AR/HUB-05/JOB-04..08/DEPLOY/API/ADMIN-08, and v2 ECO-01..05; Blood cryptography trusted via `kardio.Crypto` over `std.crypto` (TLS proxy boundary unchanged).

### Roadmap Evolution

- Roadmap restructured 2026-12-26: added Phase 4 (Optional ActiveRecord-Style Query Layer), Phase 5 (Fullstack Views, Assets, Forms, and SEO), Phase 7 (Realtime Hub and Broadcasts); existing Jobs/Dev/Build moved from Phase 4 to Phase 6; Hardening moved from Phase 5 to Phase 8; Phase 1 extended with MODE-01..03.
- Phase 8 added: Automatic Admin Panel (Alpine.js; auto-discovered resources + ActiveAdmin-style widgets/actions/views; auth/CSRF/masking/audit; research-first, borrowing from sqlx-admin); Hardening and Ecosystem renumbered to Phase 9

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

Last session: 2026-12-26T14:26:18.713Z
Stopped at: Phase 1 UI-SPEC approved
Resume file: /home/dzmitry/Coding/kardio/.planning/phases/01-cli-and-agent-contract/01-UI-SPEC.md
