# verify.breaks — deferred

No `verify.breaks` call sites and no seeded 12-defect corpus exist in this repo.
Phase 2 verification disclosed this as planned for Phase 12. Phase 3 therefore
records no TP/FP/FN numbers rather than fabricating them. Negative evidence
available instead: `kardio check` rejects dynamic SQL, `sql.Db` in `needs`,
and hand-edited `app/generated/db.blood` (src/cli/check_tests.blood), and
drift diagnostics fail check when a migration column is missing.
