---
phase: 03-models-migrations-and-database
plan: 20
subsystem: db
tags: [pagination, hkdf, signing-key, cursor, fail-closed]
dependency_graph:
  requires: []
  provides: [hkdf-signing-key-derivation, fail-closed-prod-key, length-framed-cursor-payload, numeric-after-test]
  affects: [Db.Sqlite, Db.Postgres, Db.Memory, DbModel, generated-server]
tech_stack:
  added: []
  patterns: [hkdf-secret-derivation, startup-secret-resolution, length-framing, single-signature-verification]
key_files:
  created: []
  modified:
    - src/db_pagination.blood
    - src/db.blood
    - src/db_sqlite.blood
    - src/db_postgres.blood
    - src/effects.blood
    - src/cli/lower.blood
    - src/cli/templates.blood
    - src/db_pagination_tests.blood
    - src/db_sqlite_tests.blood
    - src/db_tests.blood
    - src/cli/lower_tests.blood
    - src/cli/startup_tests.blood
decisions:
  - "Task 1 (auto-selected `hkdf-from-secret`): HKDF-SHA256 from `KARDIO_SECRET_KEY` at layer construction with fixed info `kardio-pagination-v1` and fixed salt `kardio-pagination-v1-salt`; rotation invalidates previously issued cursors (accepted — cursors are short-lived and re-minted). Non-test profiles without a derived key fail typed, naming `KARDIO_SECRET_KEY`; never a silent constant fallback."
  - "Carry the derived key through `DbConfig` (`profile` + `signing_key: Option<[u8; 32]>`, default profile `test`) instead of adding `std.sys.Env` to layer `needs`, which would break every existing `provide { Db.Sqlite(DbConfig {}) }` / `Db.Postgres` / `Db.Memory` site. `GENERATED_SERVER` reads `KARDIO_SECRET_KEY` once at startup, derives the key, and exits 2 for non-test profiles without it; layers resolve the stored key (or the gated test key) once at construction into `BridgeState`/`DbState`."
  - "`DbConfig` no longer derives `Show`, so derived key material cannot be printed via a config dump."
  - "Cursor payload and filter hash are length-framed (`<decimal length>\\0<bytes>`) before HMAC; `decode_cursor` verifies the signature exactly once via `hmac_sha256_verify` (IN-03)."
  - "`paginate_model_rows` after-test parses the cursor's `Int`/`Real` string form numerically, mirroring `compare_model_vals` / `sort_model_rows` (WR-04)."
metrics:
  duration: ~48min
  completed: 2026-12-28
  tasks: 3
  commits: 2
  plan_head_before: 6c1fc63
  plan_head_after: 200a792
actuals:
  tokens: 13264
  tasks: 3
  commits: 2
status: complete
requirements-completed: [DB-04, DB-01, DB-02]
---

# Phase 03 Plan 20: Secret-Derived Pagination Signing Keys Summary

Production pagination cursors are now signed with a key derived from `KARDIO_SECRET_KEY` via HKDF-SHA256, fail closed in production, and the public constant `[0x4bu8; 32]` is used only by explicitly gated test lanes. Cursor payloads are length-framed before signing (WR-05) and the model-row after-test compares `Int`/`Real` numerically (WR-04).

## What Was Built

**Task 1 — decision (auto-selected `hkdf-from-secret`).** Derivation via HKDF-SHA256 with fixed info `kardio-pagination-v1` / fixed salt; `KARDIO_SECRET_KEY` read once at startup into layer state; non-test profiles without it fail typed naming the variable; test lanes gated explicitly.

**Task 2 — derivation and fail-closed layers (`5810aef`).**
- `derive_signing_key(secret)` in `src/db_pagination.blood` via `std.crypto.hkdf_sha256_extract`/`hkdf_sha256_expand`, typed `PaginationKeyError` on empty/too-short (<16 bytes) secrets; `resolve_pagination_signing_key` (stored derived key wins, `"test"` profile → gated test key, otherwise typed failure) and `pagination_signing_key_for` for startup.
- `DbConfig` gains `profile` (default `"test"`) and `signing_key`; `Db.Sqlite`/`Db.Postgres` layers now `fails { PaginationKeyError }` and resolve the key once at construction into `BridgeState`; `Db.Memory` stores `pagination_test_signing_key()` in `DbState`. `DbModel.query_model_page*` no longer takes a caller-supplied signing key.
- Generated code (`src/cli/lower.blood`) no longer calls `validate_page_params_errors(kardio.pagination_signing_key(), …)` or passes a key — validation/signing runs in the layer. `GENERATED_SERVER` (`src/cli/templates.blood`) sets the profile from the effective profile, reads `KARDIO_SECRET_KEY` once via `std.sys.Env`, derives the key, and exits 2 for non-test profiles without a usable secret.
- `pagination_signing_key()` renamed to `pagination_test_signing_key()`; `DbConfig` drops `Show`.
- Tests: derivation determinism / secret-dependence / short-secret failure, fail-closed resolution for prod/dev, stored-key precedence, and cross-secret cursor rejection.

**Task 3 — framing, numeric after-test, single verification (`200a792`).**
- `cursor_payload_bytes` and `cursor_filter_hash` length-frame every field before HMAC (WR-05).
- `paginate_model_rows` after-test parses the cursor's `Int`/`Real` string form and compares numerically, mirroring `compare_model_vals` (WR-04).
- `decode_cursor` verifies the signature exactly once via `hmac_sha256_verify`; the duplicate `ct_eq` hex check was removed (IN-03).
- Tests: length-framed re-encoding (id 12 / `"34"` vs id 1 / `"2\034"`) rejected, negative-`Int` and fractional-`Real` cursor walks return each row once.

## Verification

- `blood check` — ok.
- `blood test --json src/db_pagination_tests.blood src/db_tests.blood` — 49 passed, 0 failed.
- `blood test --json src/db_sqlite_tests.blood src/cli/lower_tests.blood src/cli/startup_tests.blood src/effects_tests.blood` — 42 passed, 0 failed.
- `blood lint --json` — `{"count":0}`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `DbConfig` `Show` removal broke string interpolation in `resolve_pagination_signing_key`**
- **Found during:** Task 2
- **Fix:** Used `${config.profile}` braces; `pagination_signing_key_for` match arm propagates with `?` (no `Option.unwrap` exists in Blood 0.0.25).
- **Files modified:** `src/db_pagination.blood`

**2. [Rule 3 - Blocking issue] `BridgeState` literal in `db_tests.blood` missing new `signing_key` field**
- **Found during:** Task 2
- **Fix:** Added `signing_key: pagination_test_signing_key()`.
- **Files modified:** `src/db_tests.blood`

**3. [Rule 3 - Blocking issue] Startup test assertions expected `kardio.Db.Sqlite(db_config`**
- **Found during:** Task 2
- **Fix:** Renamed the generated binding to mutable `mut_db_config` (Blood's `mut_` naming convention) and updated the assertions plus `KARDIO_SECRET_KEY` marker assertions.
- **Files modified:** `src/cli/templates.blood`, `src/cli/startup_tests.blood`

## Docs Impact

None for user-visible surface: cursor wire format and signing are internal. No CLI command, flag, exit code, public API, or generated-layout contract changed beyond the internal signing-key derivation. `docs/CLI.md`, `docs/SPEC.md`, `README.md`, `templates/SKILLS.md`, `schemas/`, `site/src/data/status.ts`, and `CHANGELOG.md` need no change for this internal fix; the phase verification gate will record CR-02/WR-04/WR-05 closure separately.

## Known Stubs

None.

## Threat Flags

None beyond the plan's threat model (T-03-39 mitigated: HKDF-derived key, fail-closed production, gated test constant, length-framed payload, numeric after-test, single verification).
