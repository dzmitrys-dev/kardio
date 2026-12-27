# Phase 02.1 Criterion 12 — verify.breaks corpus log

Standing 12-defect corpus evidence (D-15/D-16). Verdicts are transcribed
from the actual `blood test` run in the same commit as the corpus file;
a Survived mutant fails the lane itself, so this log cannot outrun the
test (T-02.1-01).

- Corpus file: `tests/corpus/breaks_corpus_tests.blood` (PROVISIONAL
  pilot home in Task 1; Task 3 spike item (e) confirms or relocates it)
- Assertion surface: `verify.BreakVerdict.assert_caught()` (guide
  `.assert_caught()` form) plus `verify.assert_all_break(...)`,
  confirmed at Blood 0.0.25
- Classification: TP = seeded defect present and verdict `Caught`;
  FP = sound model flagged (its `Proved` assertion would fail);
  FN = mutant `Survived`/`WrongFailure`
- Pilot run: `blood test tests/corpus/breaks_corpus_tests.blood`
  → `ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0`

| # | Mutant | BreakOptions op | BreakOptions kind | Verdict | Class | Notes |
|---|--------|----------------|-------------------|---------|-------|-------|
| 1 | guard_negation (pilot, PROVISIONAL home) | guard | Custom("negated_guard") | Caught | TP | Sound variant asserted `Proved` in the same test; mutant fires while unarmed. Home provisional until spike item (e). |
