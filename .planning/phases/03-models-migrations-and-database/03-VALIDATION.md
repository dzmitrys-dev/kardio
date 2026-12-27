---
phase: "03"
slug: "models-migrations-and-database"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-27"
---

# Phase 3 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Source: `03-RESEARCH.md` `## Validation Architecture` (2026-12-27).

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Blood 0.0.24 `blood test` + `pkg/verify` (property/model specs) |
| **Config file** | `package.blood` (deps/grants); generated apps keep `app/models` unloaded |
| **Quick run command** | `blood test` |
| **Full suite command** | `blood check && blood test && blood lint` (0 findings) |
| **Estimated runtime** | ~30 seconds |

---

## Sampling Rate

- **After every task commit:** `blood check && blood test && blood lint` (0 findings)
- **After every plan wave:** Full `blood test` + conformance suite (SQLite + `Db.Memory` lanes; PostgreSQL opt-in)
- **Before `/gsd-verify-work`:** Full suite must be green, plus `## Phase Gate` in `03-VERIFICATION.md` with `verify.breaks` seeded-defect corpus and `.planning/gate-evidence/03/`
- **Max feedback latency:** ~30 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 03-01-01 | 01 | 1 | MOD-01, MOD-02, MOD-04 | T-03-01 | Refinement parse boundary; no dynamic SQL in handlers | unit (lowering) | `blood test src/cli/lower_tests.blood` | ❌ W0 | ⬜ pending |
| 03-01-02 | 01 | 1 | MOD-03, DB-02 | T-03-01 | Generated ops validate before side effects | integration | `blood test` (generated model tests via `provide { Db.Memory }`) | ❌ W0 | ⬜ pending |
| 03-02-01 | 02 | 2 | DB-03, DB-06, DX-02 | T-03-02 | Transaction timeouts → typed `DbError`; lock-update in one tx | integration | `blood test` (transaction/outbox tests, Memory + SQLite) | ❌ W0 | ⬜ pending |
| 03-02-02 | 02 | 2 | DB-04 | — | Mandatory max limit; deterministic ordering | unit + integration | `blood test` (pagination tests) | ❌ W0 | ⬜ pending |
| 03-03-01 | 03 | 3 | MOD-06, MIG-01, MIG-02 | — | Checksums; `check` exits 1 on drift | unit + CLI | `blood test src/cli/checks_tests.blood` | ⚠️ partial | ⬜ pending |
| 03-03-02 | 03 | 3 | MOD-05, MOD-07, DB-01 | T-03-03 | Constraint violations map to typed `ValidationError` | conformance | `blood test tests/conformance/` (SQLite+Memory default; PG opt-in) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `src/db.blood` — `kardio.Db` shareable service + bridge (nested tx/savepoints, outbox, timeouts, lock-update)
- [ ] `src/db_types.blood` — UUID / Timestamp / Decimal / Json wrappers + `ToVal`/`FromVal`
- [ ] `src/db_pagination.blood` — `Page<T>` / `PageParams` (limit/offset + cursor)
- [ ] `src/db_outbox.blood` — transactional outbox record + enqueue-after-commit
- [ ] `src/cli/dbcmd.blood` — `kardio db migrate|rollback|status|validate|diff|squash`
- [ ] Extend `src/cli/parse.blood` `ModelField`/`ModelDecl` with refinement, FK, index, enum, default, timestamps, composite PK
- [ ] Extend `src/cli/lower.blood` `lower_models` to emit per-model `Db` ops + `sql.Table`/`sql.Row` helpers + metadata
- [ ] Replace `gen_sql_type`/`gen_migration_content` with dialect-aware DDL generator + `down` generation
- [ ] Multi-error `ValidationError` shape decision + update Phase 2 catch arms
- [ ] Shared conformance suite skeleton under `tests/conformance/` (documented subset, D-13/D-16)
- [ ] Bridge prototype probe: `sql.savepoint` nesting, `sql.migrate` return, `Dialect.caps`, `FOR UPDATE`, wrapper `ToVal`/`FromVal`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Two processes changing same row on PostgreSQL never lose an update | DX-02 | Requires live PostgreSQL (opt-in lane, no `psql`/`sqlite3` in CI default) | Run conformance lock-update test against PG with two concurrent processes; assert no lost update |
| Live PostgreSQL/SQLite dialect probe results | DB-01, DB-06 | No live databases in hermetic default prelude | Run opt-in PG/SQLite lane after Wave 0 bridge prototype; record probe evidence in `03-VERIFICATION.md` |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
