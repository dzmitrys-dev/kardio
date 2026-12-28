---
phase: 03
plan: 07
subsystem: database
tags: [blood, sql, bsqlite, pg, proof-spike]
status: complete
date: 2026-12-28
---

# Phase 03 Plan 07: SQL Binding Proof Summary

Proved whether real `sql` / `bsqlite` / `pg` can be bound in Blood 0.0.25
before live wiring. Both proof tasks pass and the feasibility decision
(Task 3) was recorded as **feasible** — live `sql` wiring is unblocked.
Plans 03-08 through 03-15 are unblocked by the decision record in
`.planning/gate-evidence/03/proof-sql-2026-12-28.md`.

## Tasks Completed

| # | Task | Commit | Files |
|---|------|--------|-------|
| 1 | SQLite / `sql.migrate` proof | `3856b5c` | `.planning/gate-evidence/03/proof-sql-2026-12-28.md`, `package.blood`, `package.lock` |
| 2 | PostgreSQL / `Dialect.caps` / wrappers proof | `b55baf7` | `.planning/gate-evidence/03/proof-sql-2026-12-28.md`, `package.blood`, `package.lock` |
| 3 | Decision checkpoint | (this commit) | `.planning/gate-evidence/03/proof-sql-2026-12-28.md`, `docs/IMPLEMENTATION-NOTES.md`, `03-07-SUMMARY.md` — decision recorded: **feasible** |

## Proof Results

### Task 1 — SQLite / `sql.migrate` (throwaway `/tmp/opencode/phase03-proof/proof2`)

- `sql.sqlite.Memory` + `sql.migrate` (one `sql.Migration`), insert/select via
  `sql.exec` / `sql.scalar` / `sql.query_as` with `@derive(sql.Row)`, and a
  `sql.Query` fragment build (`sql.join_queries` + `sql.eq` + `sql.ident`).
- `blood check` → `ok: check` (exit 0); `blood test` → 2 passed (exit 0).
- The prior "unbound" claim was a missing-dependency result: `sql` alone does
  not expose `sql.sqlite.*`; the separate `sql.sqlite` package (deps
  `[bsqlite, sql]`) is required. `blood pkg add` without `--caps` refuses with
  exit 3 and prints the exact caps.
- Repo deps added (proof compiled): `sql` (`.Clock`), `bsqlite`
  (`.Clock, .Fs, .Stdio`), `sql.sqlite` (`.Clock, .Fs, .Stdio`);
  `blood pkg lock` → 10 verified dependencies; `blood check` → ok.

### Task 2 — PostgreSQL / `Dialect.caps` / wrappers

- Compile-only `sql.pg.PoolConfig.from_pg(pg.Config { ... })`; `sql.pg.Pool.open`
  rejects `max_size: 0` with `sql.Error.Usage` (no live PostgreSQL claim).
- `sql.Dialect.caps` asserted for both dialects: Sqlite (`dollar_params: false`,
  `has_returning: true`, `has_any_array: false`, `has_on_conflict: true`) and
  Postgres (`dollar_params: true`, `has_returning: true`, `has_any_array: true`,
  `has_on_conflict: true`, `has_set_default: true`).
- Wrapper `ToVal`/`FromVal` impls for proof-local `Uuid` / `Decimal` /
  `Timestamp` / `JsonValue` types compile via the existing `Val::Text` /
  `Val::Ext` fallback; `src/db_types.blood` was **not** changed.
- `blood check` → `ok: check` (exit 0); `blood test` → 5 passed (exit 0).
- Repo deps added (proof compiled): `sql.pg` (`.Clock, .Fs, .Net, .Random`)
  plus a `pg` grant; `pg` is transitive-only in the lock. `blood pkg lock` →
  13 verified dependencies; `blood check` → ok. Grants are keyed per target
  package, so duplicate `tls`/`tls.io` grants were refused — the existing
  `http` grants already cover those targets.

Verbatim commands, exit codes and compiler/tool output are recorded in
`.planning/gate-evidence/03/proof-sql-2026-12-28.md`.

## Deviations from Plan

None for Tasks 1–2. Task 3, as resumed, changed only the proof file,
`docs/IMPLEMENTATION-NOTES.md` and this SUMMARY (no `src/*` Blood code
changed; no `src/cli/*` file moved, renamed, or deleted). The pre-existing
`package.blood` comment still says live wiring "stays deferred until Blood
0.0.25 exposes those packages" — intentionally left untouched in Task 3
(no Blood code change; the docs correction above supersedes it).

## Known Stubs

None.

## Threat Flags

None — proof-only throwaway package and dependency additions; no new
network/auth surface added to `src/`.

## Decision: Task 3

**Decision: feasible** — proceed with live `sql` wiring.

Evidence: `sql.sqlite.Memory` + `sql.migrate` insert/select passed
(`blood check` ok, `blood test` 2 passed); `sql.pg` compile-only +
`Dialect.caps` + wrapper `ToVal`/`FromVal` passed (`blood check` ok,
`blood test` 5 passed). The prior "unbound" claim was a missing-dependency
result: `sql` alone does not expose `sql.sqlite.*`; the separate
`sql.sqlite` package is required. The decision record is in
`.planning/gate-evidence/03/proof-sql-2026-12-28.md` and
`docs/IMPLEMENTATION-NOTES.md` was corrected in this commit. Plans
03-08 through 03-15 are unblocked. No live PostgreSQL connection was
claimed (compile-only).

## Self-Check: PASSED

- Proof file `.planning/gate-evidence/03/proof-sql-2026-12-28.md` exists and
  contains `sql.migrate`, `sql.pg`, `Dialect.caps`, `has_returning` evidence.
- Commits `3856b5c` (Task 1) and `b55baf7` (Task 2) are on `HEAD`; Task 3 is
  this commit.
- Proof file contains a `feasible` decision record (`grep -qiE "feasible"`).
- Repo `blood check` passes with the added `sql` / `bsqlite` / `sql.sqlite` /
  `sql.pg` dependencies.
- `docs/IMPLEMENTATION-NOTES.md` no longer claims `sql` is unbound without
  the proof result; the Wave 0 / Wave 1 probes are corrected to state the
  proven result.
- `STATE.md` and `ROADMAP.md` were intentionally **not** updated (orchestrator
  owns those, per resume instructions).
