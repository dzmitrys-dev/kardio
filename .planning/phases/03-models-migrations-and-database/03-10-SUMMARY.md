---
phase: 03-models-migrations-and-database
plan: 10
subsystem: database
tags: [blood, db, pagination, cursor, hmac, decimal, outbox, gap-closure]
status: complete
date: 2026-12-28
requires:
  - phase: 03
    provides: "Db bridge, pagination (Page/PageParams), db_types wrappers, outbox (03-03..03-05)"
provides:
  - "Numeric (sort_key, id) ordering for sort_key \"id\" in sort_users_by_key and the paginate_users cursor after-test"
  - "Keyed HMAC-SHA256-signed CursorPayload (signature field); tampered, wrong-key and unkeyed-sha256 re-signed cursors rejected with kardio::pagination::invalid_cursor"
  - "Canonical-only is_decimal_format: no leading zeros, no trailing fraction zeros, no negative zero; parse_decimal still normalizes 1.0/1.00 to 1"
  - "validate_db_config_prod rejects busy_timeout_ms == 0 in prod only; templates include busy_timeout_ms = 5000"
  - "Outbox dedupe against pending and delivered: a delivered dedupe_key is never delivered a second time"
affects: [03-11, phase-04]
actuals:
  tokens: 11987
  tasks: 3
  commits: 3
plan_head_before: 57aabf65655dfc817ab0a39f12d538a6c071056d
plan_head_after: 3176786c4045735b743546c844b39d45ee1b121f
tech-stack:
  added: []
  patterns:
    - "Keyed HMAC-SHA256 signature (std.crypto.hmac_sha256 / hmac_sha256_verify + ct_eq on hex) over (sort_key, id, sort_value, filter_hash), never a public hash"
    - "Split Decimal syntax (parse boundary) from canonical form (where predicate), so parse_decimal normalizes before construction"
    - "Outbox dedupe checks pending and delivered (outbox_enqueue / outbox_deliver take the delivered list; bridge_enqueue_outbox early-returns on a delivered key)"
key-files:
  created: []
  modified:
    - src/db_pagination.blood
    - src/db_pagination_tests.blood
    - src/db_types.blood
    - src/db_types_tests.blood
    - src/db.blood
    - src/db_outbox.blood
    - src/db_tests.blood
    - templates/kardio.toml
    - src/cli/templates.blood
    - src/effects.blood
    - src/db_sqlite.blood
key-decisions:
  - "paginate_users / paginate_items / validate_page_params / encode_cursor / decode_cursor take signing_key first; Db.Memory and Db.Sqlite pass pagination_signing_key(), a deterministic 32-byte bridge constant, since those layers hold no Crypto state — production layers must supply a KARDIO_SECRET_KEY / kardio.Crypto-derived key"
  - "cursor_filter_hash is keyed HMAC (not sha256) so `! grep std.crypto.sha256` passes and the filter binding cannot be recomputed publicly"
  - "is_decimal_format is a single totality-friendly scan (no find(), no try/catch) so the `where` predicate compiles; Decimal.check is unsupported for refined str, so tests assert the predicate directly"
  - "outbox_enqueue / outbox_deliver take the delivered list and bridge_enqueue_outbox early-returns on delivered or pending duplicates, preserving first-wins"
patterns-established:
  - "Cursor integrity is a keyed signature, not a hash of public inputs; decode verifies signature before sort/filter checks"
  - "Parse boundary normalizes, direct construction traps on canonical form only"
  - "Dedupe is checked against the full lifecycle (pending + delivered), not just the current transaction"
requirements-completed: [DB-04, DB-06, MOD-05, DB-03, DB-01]
coverage:
  - id: D1
    description: "Pagination id ordering is numeric (1, 2, 10, 20) in offset and cursor modes; cursor after id 2 returns id 10 next"
    requirement: DB-04
    verification:
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination id sort is numeric in offset mode"
        status: pass
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination id cursor after id 2 returns id 10 next"
        status: pass
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination id sort via paginate_items is numeric in offset and cursor modes"
        status: pass
    human_judgment: false
  - id: D2
    description: "Cursors are HMAC-SHA256-signed; tampered id/sort_value, unkeyed-sha256 re-signing, and wrong-key minting are rejected with invalid_cursor"
    requirement: DB-04
    verification:
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination signed cursor rejects tampered id or sort_value with original signature"
        status: pass
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination signed cursor rejects re-signing with public sha256 or a different key"
        status: pass
      - kind: unit
        ref: "src/db_pagination_tests.blood#pagination signed cursor rejects a short signing key"
        status: pass
    human_judgment: false
  - id: D3
    description: "Decimal direct construction enforces canonical form (001.20, 1.0, -0 rejected); parse_decimal normalizes 1.00 to 1"
    requirement: MOD-05
    verification:
      - kind: unit
        ref: "src/db_types_tests.blood#decimal canonical form is enforced on direct construction"
        status: pass
    human_judgment: false
  - id: D4
    description: "validate_db_config_prod rejects busy_timeout_ms == 0 only in prod; templates include busy_timeout_ms = 5000 byte-identically"
    requirement: DB-06
    verification:
      - kind: unit
        ref: "src/db_tests.blood#db config prod rejects busy_timeout_ms 0 and dev accepts it"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#embedded templates match templates files byte-for-byte"
        status: pass
    human_judgment: false
  - id: D5
    description: "Outbox dedupe covers delivered records: re-enqueueing a delivered key in or out of a transaction never delivers it a second time"
    requirement: DB-03
    verification:
      - kind: unit
        ref: "src/db_tests.blood#db bridge outbox delivered dedupe key is not delivered a second time"
        status: pass
    human_judgment: false
duration: 24min
completed: 2026-12-28T10:09:02Z
---

# Phase 03 Plan 10: Numeric Pagination, Signed Cursors, Canonical Decimal, Prod Busy Timeout, Delivered Outbox Dedupe Summary

**Numeric `(sort_key, id)` ordering, HMAC-SHA256-signed cursors, canonical-only Decimal, prod `busy_timeout_ms` rejection, and delivered-aware outbox dedupe — closing WR-02, WR-03, WR-04 and the Decimal / busy-timeout warnings.**

## Performance

- **Duration:** 24 min
- **Started:** 2026-12-28T09:45:10Z
- **Completed:** 2026-12-28T10:09:02Z
- **Tasks:** 3 completed
- **Files modified:** 11

## Accomplishments

- Special-cased `sort_key == "id"` in `sort_users_by_key` to compare `a.id.cmp(b.id)` numerically and used the same numeric comparison in the `paginate_users` cursor after-test, so a cursor after id 2 returns id 10 next instead of skipping it lexically. Added tests with ids 1, 2, 10, 20 out of order in offset and cursor modes for both `paginate_users` and `paginate_items`.
- Added a `signature: str` field to `CursorPayload` and threaded `signing_key: [u8]` through `encode_cursor`, `decode_cursor`, `validate_page_params`, `validate_page_params_errors`, `paginate_users` and `paginate_items`. Encode computes a keyed HMAC-SHA256 over `sort_key \0 id \0 sort_value \0 filter_hash`; decode verifies it with `std.crypto.hmac_sha256_verify` plus a constant-time `std.crypto.ct_eq` comparison on the hex form, failing with `kardio::pagination::invalid_cursor` on any mismatch. `cursor_filter_hash` is itself keyed HMAC, so no `std.crypto.sha256` remains in `src/db_pagination.blood`. Added tests for tampered id/sort_value with the original signature, re-signing with the old unkeyed sha256 formula, minting under a different key, a short signing key, and a legitimate re-mint.
- Strengthened `is_decimal_format` to reject leading zeros (except a lone `0`), trailing fraction zeros, and negative zero (`-0`, `-0.0`), splitting the loose syntax check into `is_decimal_syntax` used by `parse_decimal`, which still normalizes `1.0`/`1.00` to `1` before construction. Added canonical-form tests.
- Added `busy_timeout_ms == 0` rejection to `validate_db_config_prod` (prod only) and added `busy_timeout_ms = 5000` to both `templates/kardio.toml` and the byte-identical `KARDIO_TOML` mirror in `src/cli/templates.blood`.
- Changed `outbox_enqueue` and `outbox_deliver` to check the delivered list as well as pending, and made `bridge_enqueue_outbox` early-return on a delivered or pending duplicate. Added tests: prod busy-timeout rejection / dev acceptance, and delivered dedupe across transactions (outside-transaction and new-transaction re-enqueue deliver nothing a second time).

## Task Commits

1. **Task 1: Numeric id sort and cursor comparison** - `d17a2a9` (feat)
2. **Task 2: Signed cursor payload and canonical Decimal** - `4390264` (feat)
3. **Task 3: Prod busy_timeout_ms rejection and outbox delivered dedupe** - `3176786` (feat)

## Files Created/Modified

- `src/db_pagination.blood` - numeric id sort/cursor comparison; HMAC-signed CursorPayload
- `src/db_pagination_tests.blood` - numeric order and signed-cursor tamper tests
- `src/db_types.blood` - canonical-only `is_decimal_format`, syntax split for `parse_decimal`
- `src/db_types_tests.blood` - canonical Decimal tests
- `src/db.blood` - `validate_db_config_prod` busy-timeout rejection; delivered-aware `bridge_enqueue_outbox` / `bridge_commit`
- `src/db_outbox.blood` - `outbox_enqueue` / `outbox_deliver` check delivered
- `src/db_tests.blood` - prod busy-timeout and delivered-dedupe tests
- `templates/kardio.toml` - `busy_timeout_ms = 5000` in `[db]`
- `src/cli/templates.blood` - byte-identical `KARDIO_TOML` mirror with the same line
- `src/effects.blood` - `Db.Memory` `paginate_users` call passes `pagination_signing_key()`
- `src/db_sqlite.blood` - `Db.Sqlite` `paginate_users` call passes `pagination_signing_key()`

## Decisions Made

- `paginate_users` / `paginate_items` take `signing_key` first. The two existing callers (`Db.Memory`, `Db.Sqlite`) hold no `Crypto`/`KARDIO_SECRET_KEY` state, so they pass `pagination_signing_key()`, a deterministic 32-byte bridge constant; production layers must supply a `KARDIO_SECRET_KEY` / `kardio.Crypto`-derived key. This keeps the deterministic lanes consistent without embedding a secret in source.
- `cursor_filter_hash` became keyed HMAC rather than sha256, preserving the distinct `cursor_filter_mismatch` / `cursor_sort_mismatch` codes while removing the public-hash binding.
- `is_decimal_format` is a single scan without `find()`/`try` so the `where` totality checker accepts it; `Decimal.check` is unsupported for refined `str`, so the test asserts `is_decimal_format` directly (the predicate the `where` clause calls).
- `outbox_enqueue` / `outbox_deliver` gained a delivered-list parameter rather than introducing a separate helper, so the bridge has one dedupe path.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Updated `paginate_users` call sites in `src/effects.blood` and `src/db_sqlite.blood`**
- **Found during:** Task 2 (Signed cursor payload)
- **Issue:** Changing `paginate_users` to take `signing_key` broke the two layer call sites, which were not listed in the plan's `files_modified`; `blood check` failed until they were updated.
- **Fix:** Both call sites now pass `pagination_signing_key()`; no service signature (`DbPaged.query_user_page`) changed.
- **Files modified:** `src/effects.blood`, `src/db_sqlite.blood`
- **Verification:** `blood check`, targeted `db_pagination_tests` / `effects_tests` / conformance via full `blood test` pass (except pre-existing failures below).
- **Committed in:** `4390264`

**2. [Rule 1 - Bug] Rewrote `is_decimal_format` as a totality-friendly scan**
- **Found during:** Task 2 (Canonical Decimal)
- **Issue:** The first version used `s.find(".")` with `try`/`catch`, which the `where` totality checker rejects (`blood check` refused the `Decimal` type).
- **Fix:** Replaced with a single range-scan tracking int/fraction length, first-digit zero, and last-digit zero; no `find`, no failing calls.
- **Files modified:** `src/db_types.blood`
- **Verification:** `blood check` passes; `db_types_tests` passes.
- **Committed in:** `4390264`

---

**Total deviations:** 2 auto-fixed (1 blocking, 1 bug)
**Impact on plan:** Both auto-fixes are necessary for the plan's own acceptance criteria to compile and pass; no scope creep. The `pagination_signing_key()` bridge constant is disclosed above as the only non-production key source.

## Issues Encountered

- `Decimal.check("001.20")` is unsupported for refined `str` (`[check] rejected unsupported_type: ... use the trap form T(s)`), and direct `Decimal("001.20")` would trap at runtime, so the canonical-form test asserts `is_decimal_format` directly instead of `.check`. The predicate is the same one the `where` clause uses.
- Full `blood test` still reports 7 failures in `src/cli/*` generated/workspace fixture tests (e.g. `src/cli/new_tests.blood:702`, `src/cli/workspace_tests.blood:179`). Verified identical on the pre-plan baseline commit `57aabf6` (same test, same failure), so these are pre-existing and unrelated to this plan. Final run: `picked=710 passed=703 failed=7 skipped=1` (1 skipped = opt-in PG live lane). Targeted suites for this plan all pass: `db_pagination_tests` (14), `db_types_tests` (11), `db_tests` + `templates_tests` (33).
- `blood check` and `blood lint --json` pass with `count: 0` findings.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Pagination ordering and cursor integrity are now numeric and signed; remaining gap-closure plans (03-11+) can build on the `signing_key` parameter and `pagination_signing_key()` bridge key.
- Production wiring of a real `KARDIO_SECRET_KEY`-derived signing key into the `Db` layers is still deferred (disclosed decision above); the bridge layers use the deterministic constant.
- Docs impact: `Docs-Impact: none - internal pagination/Decimal/outbox fixes; templates add one documented default key` (per commit bodies). No `docs/SPEC.md`, `docs/CLI.md`, `site/` or `CHANGELOG.md` change was needed for this internal gap closure; the `busy_timeout_ms` template line is a default, not a new user-facing command or flag.

## Self-Check: PASSED

All 11 modified files exist, all 3 task commits (`d17a2a9`, `4390264`, `3176786`) are ancestors of HEAD, `blood check` passes, `blood lint --json` reports `count: 0`, targeted suites pass (pagination 14, db_types 11, db_tests + templates_tests 33), and full `blood test` shows only the 7 pre-existing `src/cli/*` failures (also failing at baseline `57aabf6`) plus 1 skipped opt-in PG lane.

---

*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
