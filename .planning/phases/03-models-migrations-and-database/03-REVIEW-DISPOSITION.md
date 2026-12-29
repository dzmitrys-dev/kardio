---
phase: 03-models-migrations-and-database
reviewed: 2026-12-28T15:51:49Z
status: issues_found
findings:
  critical: 5
  warning: 12
  info: 5
  total: 22
disposition: closed
---

> **Closed on 2026-12-29.** The database layers were rewritten; see [`03-REVIEW-2.md`](03-REVIEW-2.md). The table below is the old state.

# Phase 03 Code Review Disposition

Source: `03-REVIEW.md` (gap-closure delta since `8e4bb15`, standard depth, 29 files).
All findings default to `open` — none fixed yet. This is advisory; it does not block
phase completion, but Critical findings must be addressed before claiming live-lane
correctness beyond the hermetic/bridge lanes proven in 03-15.

| ID | Severity | Title | Disposition | Source |
|----|----------|-------|-------------|--------|
| CR-01 | critical | Live Db.Sqlite/Db.Postgres transactions and lock_update run only on the in-memory bridge while CRUD writes go live | open | 03-REVIEW.md |
| CR-02 | critical | Hardcoded, public pagination signing key used in all production paths | open | 03-REVIEW.md |
| CR-03 | critical | kardio db rollback never executes down SQL against the live database | open | 03-REVIEW.md |
| CR-04 | critical | Generated Db.* operations are broken for composite primary keys and no-PK models | open | 03-REVIEW.md |
| CR-05 | critical | DbConfig.path/url are never populated from kardio.toml, so live lanes are unreachable from configuration | open | 03-REVIEW.md |
| WR-01 | warning | Live query_user / user_count silently swallow sql.Error and return empty / 0 | open | 03-REVIEW.md |
| WR-02 | warning | ensure_model_table creates the schema from the first caller, including reads | open | 03-REVIEW.md |
| WR-03 | warning | ensure_model_table DDL built by string concatenation with unescaped identifiers | open | 03-REVIEW.md |
| WR-04 | warning | paginate_model_rows Int/Real cursor after-test is inconsistent with the numeric sort | open | 03-REVIEW.md |
| WR-05 | warning | Cursor signature payload uses unframed \0 separators, so tampered payloads can verify | open | 03-REVIEW.md |
| WR-06 | warning | CLI db diff never reports changed — db_diff_typed is unreachable from the binary | open | 03-REVIEW.md |
| WR-07 | warning | Migration ordering and applied-check use lexicographic / string equality, not numeric versions | open | 03-REVIEW.md |
| WR-08 | warning | parse_decimal rejects large finite decimals via f64 | open | 03-REVIEW.md |
| WR-09 | warning | db_squash concatenates files without separators and deletes old files before persisting the ledger | open | 03-REVIEW.md |
| WR-10 | warning | lock_update_with_state retries 3 immediate attempts, not lock_ms | open | 03-REVIEW.md |
| WR-11 | warning | insert_model/update_model trap on empty columns | open | 03-REVIEW.md |
| WR-12 | warning | SQLite users migration lacks IF NOT EXISTS, unlike Postgres, and is re-run on every live operation | open | 03-REVIEW.md |
| IN-01 | info | Stale header comments claiming sql is unbound / live wiring deferred | open | 03-REVIEW.md |
| IN-02 | info | DbVal mirror is only used by tests, not by production lanes | open | 03-REVIEW.md |
| IN-03 | info | decode_cursor verifies the signature twice | open | 03-REVIEW.md |
| IN-04 | info | postgres_lock_sql / postgres_advisory_lock_sql are test-only helpers that build SQL by concatenation | open | 03-REVIEW.md |
| IN-05 | info | admin_resources in kardio map --json is not in schemas/map.schema.json | open | 03-REVIEW.md |

## Next action

Run `/gsd-code-review 03 --fix` (Critical + Warning scope) or create follow-up plans
for CR-01..CR-05. Do not claim live transaction / rollback correctness until CR-01
and CR-03 are fixed.
