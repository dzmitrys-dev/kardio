# Phase 02.1 Criterion 12 — verify.breaks corpus log

Standing 12-defect corpus evidence (D-15/D-16). Verdicts are transcribed
from the actual `blood test` run in the same commit as the corpus file;
a Survived mutant fails the lane itself, so this log cannot outrun the
test (T-02.1-01).

- Corpus file: `tests/corpus/breaks_corpus_tests.blood` (main `kardio`
  package, `verify` test_dep; Task 1 pilot home was provisional,
  Task 3 spike item (e) CONFIRMED this home — see `spike.md`)
- Assertion surface: `verify.BreakVerdict.assert_caught()` (guide
  `.assert_caught()` form) plus `verify.assert_all_break(...)` in the
  aggregate test, confirmed at Blood 0.0.25
- Classification: TP = seeded defect present, sound model `Proved`,
  mutant verdict `Caught` under the pinned op/kind; FP would be a
  sound model flagged (none — every sound variant asserts `Proved`
  in its test); FN would be a mutant `Survived`/`WrongFailure` (none)
- Run: `blood test tests/corpus/breaks_corpus_tests.blood`
  → `ok listed=0 picked=13 executed=13 passed=13 failed=0 skipped=0 refused=0`
  (12 per-mutant tests + 1 aggregate `assert_all_break` test)
- Patch-recheck: each mutant's `BreakVerdict` pins op+kind, so a
  mutant tripping a different failure reads `WrongFailure`, not
  `Caught`; the aggregate test rechecks all 12 verdicts together
  via `verify.all_break` (`assert_all_break`).

| # | Mutant | BreakOptions op | BreakOptions kind | Verdict | Class | Notes |
|---|--------|----------------|-------------------|---------|-------|-------|
| 1 | guard_negation | guard | Custom("negated_guard") | Caught | TP | Pilot (Task 1, provisional home then); fires while unarmed. |
| 2 | comparison_swap | compare | Custom("comparison_swap") | Caught | TP | Swapped `x > 10` misclassifies both boundary inputs. |
| 3 | dropped_shard_qualifier | shard | Custom("dropped_shard_qualifier") | Caught | TP | Unqualified read returns shard 1's entry. |
| 4 | off_by_one_256 | cap | Custom("off_by_one_256") | Caught | TP | `<= 256` admits the 257th entry. |
| 5 | wildcard_overrides_explicit_q0 | accept | Custom("wildcard_overrides_explicit_q0") | Caught | TP | `br;q=0, *` still selects br (WR-11 shape). |
| 6 | placeholder_after_length_gate | secret | Custom("placeholder_after_length_gate") | Caught | TP | Padded placeholder accepted when length gate runs first (WR-07 shape). |
| 7 | profile_allowlist_removed | profile | Custom("allowlist_removed") | Caught | TP | `staging` starts ephemeral without allowlist (WR-06 shape). |
| 8 | second_etag_check | etag | Custom("second_etag_check") | Caught | TP | Advertised etag rejected by second file-etag check (WR-18 shape). |
| 9 | text_for_html | response | Custom("text_for_html") | Caught | TP | HTML index served as text/plain (WR-15 shape). |
| 10 | pending_never_removed | pending | Custom("pending_never_removed") | Caught | TP | Broken upgrade stays pending after close (WR-16 shape). |
| 11 | blocking_sleep | readiness | Custom("blocking_sleep") | Caught | TP | Sleep on readiness evaluation path (WR-08 shape). |
| 12 | needs_dropped | needs | Custom("needs_dropped") | Caught | TP | Handler runs touching Queue absent from `needs`. |
