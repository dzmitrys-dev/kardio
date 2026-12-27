---
phase: 02-http-routing-and-channels
plan: 06
subsystem: http
tags: [crypto, argon2id, csprng, aead, hmac, hkdf, secret-refs, security, std-crypto]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02
    provides: "DOCS-01 config/template contract and Blood 0.0.24 toolchain target"
provides:
  - "kardio.Crypto shareable service over std.crypto with Crypto.Live, Crypto.Memory and Crypto.Memory.Seeded layers and CryptoKeyMaterial key ring"
  - "Argon2id password hash/verify/needs_rehash, CSPRNG random_token/random_bytes, HMAC-SHA256, HKDF-SHA256, AES-GCM and ChaCha20-Poly1305 sealed envelopes, ct_equal, SHA-256/512 hex, in-place wipe and raw pass-through helpers"
  - "SecretRef parsing/validation for env:VAR and file:/path only, ProjectConfig.secret_refs, invalid_secret_ref diagnostics with verified empty-entry patch and resolve_secret_ref_with/resolve_secret_sources startup seam"
affects: [02-11, 02-17, 02-18, 02-19]

actuals:
  tokens: 20036
  tasks: 3
  commits: 4
  plan_head_before: b26787ec000fd3d910762070439509b3f5634b35
  plan_head_after: cff0a8e34655da617379394cd8ce615114cc35a1

tech-stack:
  added: []
  patterns:
    - "shareable service layered over std.crypto with thread-safe Mutex state and no custom cryptographic algorithms"
    - "deterministic test-only layer (Crypto.Memory/Memory.Seeded) with fixed test keys and a seeded SplitMix64 stream under provide"
    - "AEAD sealed envelope version byte + key-id length + key id + 96-bit nonce + ciphertext + 16-byte tag, header+caller AAD authenticated"
    - "strict secret reference syntax validation (env:VAR/file:/path) with stable error codes, redacted diagnostics and verified mechanical patches"
    - "startup-only pure secret resolution seam taking already-read env/file maps; no schema_version changes"

key-files:
  created:
    - src/http/crypto.blood
    - src/http/crypto_tests.blood
    - src/cli/secret_ref_tests.blood
  modified:
    - src/cli/project.blood
    - src/cli/errors.blood
    - src/cli/gen_tests.blood
    - src/cli/sync_tests.blood
    - src/cli/testcmd.blood

key-decisions:
  - "kardio.Crypto is a shareable service over std.crypto; Argon2id preset is mem_kib=19456, iterations=2, parallelism=1 (never rfc9106_first 2 GiB) with bounded verifier params (m<=65536, t<=10, p<=4), fresh 16-byte salts, 32-byte tags and constant-time comparison"
  - "Crypto.Live(material: CryptoKeyMaterial) holds the ordered key ring from startup bootstrap (first entry active, later entries reserved for rotation); Crypto.Memory uses fixed test keys \"test\"/\"test-old\" and is test-only, rejected for prod by Plans 02-18/02-19"
  - "Crypto.Memory and Crypto.Memory.Seeded share a deterministic SplitMix64 counter stream (fresh provide restarts at seed) so tokens/salts/nonces are reproducible; sequential draws advance state"
  - "Sealed envelopes use version byte 1 (AES-256-GCM) or 2 (ChaCha20-Poly1305), key id, 12-byte random nonce, ciphertext and 16-byte tag; header+caller AAD are authenticated and plaintext/AAD/key-id lengths are capped"
  - "Crypto exposes hmac_sign/verify (32-byte tags), hkdf_derive (len <= 4096), seal/open and seal_chacha/open_chacha, ct_equal via std.crypto.ct_eq, sha256_hex/sha512_hex, in-place wipe via std.crypto.Wipe, and raw std.crypto pass-through helpers"
  - "SecretRef accepts only env:VAR ([A-Za-z_][A-Za-z0-9_]*, <=128 bytes) and file:path (non-empty, no NUL/control bytes); literal or invalid entries emit error kardio::config::invalid_secret_ref with redacted found value, never echoing the secret"
  - "validate_secret_refs(root) scans [security] and [profiles.<name>.security] secret_refs arrays; only empty-string entries get a verified patch when all other entries are valid, literal entries never get a patch"
  - "resolve_secret_ref_with/resolve_secret_sources take already-read env Map<str,str> and file Map<str,Vec<u8>>; entry order is preserved (index 0 active key, later entries future rotation); missing sources fail typed kardio::security::secret_missing without echoing values"
  - "ProjectConfig.secret_refs carries base [security] secret_refs strings (default empty) and existing test constructors were updated"

patterns-established:
  - "CryptoError messages are generic and never contain passwords, plaintext, key ids or key material; CryptoKey/CryptoKeyMaterial/CryptoState have no Show/Json derive"
  - "Crypto.Memory/Memory.Seeded are marked test-only in doc comments; production/deploy selection enforcement lands in Plans 02-18/02-19"
  - "Cap constants live next to the service (CRYPTO_MAX_*); oversized random/password/token/HKDF/AAD/AEAD inputs fail typed before allocation"
  - "Secret-reference diagnostics use ContractKind.Tls at kardio.toml line/column 1 with hint listing only env:VAR and file:/path"

requirements-completed: [CRYPTO-01]

coverage:
  - id: D1
    description: "kardio.Crypto shareable Argon2id password hashing, CSPRNG tokens/bytes and deterministic Crypto.Live/Crypto.Memory layers"
    requirement: "CRYPTO-01"
    verification:
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto argon2id preset is bounded and never the 2 GiB default"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto password hash round trips with fresh salts and constant-time verify"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto memory is deterministic across fresh provide and advances on calls"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto random caps return typed CryptoError"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto memory seeded layer differs by seed and matches default seed repeated"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto live layer constructs from key material and uses host random"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto memory service is shareable across concurrent tasks"
        status: pass
      - kind: other
        ref: "blood test --json src/http/crypto_tests.blood -> 15 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D2
    description: "HMAC/HKDF, AES-GCM and ChaCha20-Poly1305 envelopes with key ids/AAD, ct_equal, SHA-256/512 hex, wipe and raw pass-through helpers"
    requirement: "CRYPTO-01"
    verification:
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto hmac sign verify round trips and rejects tampering"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto hkdf derive is deterministic and purpose separated"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto aead aes gcm seal open round trips and rejects tampering"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto aead chacha20 poly1305 envelope round trips and separates versions"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto constant time compare hashes known vectors and wipe"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto memory nonce sequence is reproducible across fresh provide and advances"
        status: pass
      - kind: unit
        ref: "src/http/crypto_tests.blood#crypto raw aead pass through helpers round trip"
        status: pass
      - kind: other
        ref: "blood test --json src/http/crypto_tests.blood -> 15 passed, 0 failed"
        status: pass
    human_judgment: false
  - id: D3
    description: "SecretRef parsing/validation, ProjectConfig.secret_refs, redacted diagnostics with empty-entry verified patch, and injected lookup resolution seam"
    requirement: "CRYPTO-01"
    verification:
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#secret ref parser accepts only env vars and file paths"
        status: pass
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#validate secret refs accepts valid base and profile refs and empty lists"
        status: pass
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#validate secret refs rejects literals and invalid refs without echoing values"
        status: pass
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#validate secret refs patches only empty entries and rechecks clean"
        status: pass
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#validate secret refs scans profile tables with accurate line numbers"
        status: pass
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#load_config parses security secret_refs and defaults missing key empty"
        status: pass
      - kind: unit
        ref: "src/cli/secret_ref_tests.blood#resolve secret refs uses injected lookups and typed missing errors"
        status: pass
      - kind: other
        ref: "blood test --json src/cli/secret_ref_tests.blood src/http/crypto_tests.blood -> 22 passed, 0 failed"
        status: pass
      - kind: other
        ref: "blood test --json -> 238 passed, 0 failed; blood check ok; blood lint --json count 0"
        status: pass
    human_judgment: false

duration: 13min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 06: kardio.Crypto and Secret References Summary

**`kardio.Crypto` shareable service over `std.crypto` with bounded Argon2id/CSPRNG/HMAC/HKDF/AEAD/wipe, deterministic `Crypto.Memory`, and `env:`/`file:` secret-reference validation plus startup resolution seam**

## Performance

- **Duration:** 13 min
- **Started:** 2026-12-27T06:18:11Z
- **Completed:** 2026-12-27T06:31:00Z
- **Tasks:** 3
- **Files changed:** 8 (3 created, 5 modified)

## Accomplishments

- `src/http/crypto.blood` now provides `pub shareable service Crypto` with `hash_password` (Argon2id `m=19456,t=2,p=1`, fresh 16-byte salt, fixed 32-byte tag, encoded `argon2id$m=...,t=...,p=...$<b64salt>$<b64tag>`, bounded parser/rehash), `verify_password` (constant-time `std.crypto.ct_eq`, malformed/out-of-range returns false), `needs_rehash`, CSPRNG `random_token` (≥16 bytes URL-safe base64) / `random_bytes` (cap 4096), `hmac_sign`/`hmac_verify`, `hkdf_derive`, AES-GCM `seal`/`open` (version 1 envelope), ChaCha20-Poly1305 `seal_chacha`/`open_chacha` (version 2 envelope), `ct_equal`, `sha256_hex`/`sha512_hex`, and in-place `wipe` via `std.crypto.Wipe`.
- Layers: `Crypto.Live(material: CryptoKeyMaterial)` needs only shareable `std.sys.Random` and holds the ordered key ring from startup (no `Env`/`Fs` reads); `Crypto.Memory` uses fixed test keys `"test"`/`"test-old"` and a seeded deterministic SplitMix64 stream; `Crypto.Memory.Seeded(seed)` allows explicit seeds. `CryptoKey`/`CryptoKeyMaterial` never derive `Show`/`Json`, and `CryptoError` messages are generic.
- Raw pass-through helpers `raw_aes_gcm_seal/open` and `raw_chacha20_poly1305_seal/open` are documented as unaudited `std.crypto` access for advanced callers.
- `src/cli/project.blood` adds `SecretRef` (`Env`/`File`), `parse_secret_ref` (strict `env:VAR` / `file:path`, rejects literals, control characters, bad names), `ProjectConfig.secret_refs` parsing, `validate_secret_refs(root)` scanning `[security]` and `[profiles.<name>.security]` with redacted `kardio::config::invalid_secret_ref` errors (`.Tls` contract, hint, line numbers, verified empty-entry patch only), `validate_secret_refs_list`, and pure `resolve_secret_ref_with` / `resolve_secret_sources` over already-read env/file maps returning typed `kardio::security::secret_missing` errors without echoing values.
- `src/cli/errors.blood` adds `CODE_CONFIG_INVALID_SECRET_REF`.
- Tests cover password round-trip/tamper/caps, bounded preset, deterministic Memory sequences/seeds/live layer/shareability, HMAC/HKDF/AEAD/ChaCha tamper and wrong key/AAD cases, known SHA-256/512 vectors, wipe, raw helpers, secret syntax/validation/patch/recheck, profile scanning, config loading and resolution ordering/errors.

## Task Commits

Each task was committed atomically:

1. **Task 1: kardio.Crypto service with Argon2id password hashing, CSPRNG tokens and Crypto.Memory (tracer)** - `fdde981` (feat)
2. **Task 2: HMAC, HKDF, AEAD seal/open with key IDs, constant-time compare, hashes and wipe** - `37c6063` (feat)
3. **Task 3: Secret reference parsing/validation (`env:` / `file:`) and startup resolution helpers** - `e61eef7` (feat)
4. **Task 3 follow-up: ProjectConfig test constructor compatibility** - `cff0a8e` (test)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/crypto.blood` — `Crypto` shareable service, `Crypto.Live`/`Crypto.Memory`/`Crypto.Memory.Seeded`, `CryptoKey`/`CryptoKeyMaterial`, `CryptoError`, all CRYPTO-01 operations, caps and raw pass-through helpers
- `src/http/crypto_tests.blood` — 15 deterministic/no-network tests for Crypto operations and layers
- `src/cli/project.blood` — `SecretRef`, parser, validation, diagnostics/verified patch, injected resolution seam, `ProjectConfig.secret_refs` parsing
- `src/cli/errors.blood` — `CODE_CONFIG_INVALID_SECRET_REF = "kardio::config::invalid_secret_ref"`
- `src/cli/secret_ref_tests.blood` — 7 tests for parsing, validation, patches, profiles, config and resolution
- `src/cli/gen_tests.blood`, `src/cli/sync_tests.blood`, `src/cli/testcmd.blood` — add `secret_refs: []` to `ProjectConfig` literal fixtures

## Decisions Made

- Argon2id verifier accepts only bounded stored params (`m` 19456..65536, `t` 2..10, `p` 1..4) and fixed 16/32-byte salt/tag lengths; encoded hashes never contain plaintext, and `needs_rehash` catches malformed or non-preset encodings.
- Test layer uses `"test"` and `"test-old"` key ids; `Crypto.Memory` is documented test-only (Plan 02-18 deploy check `kardio::security::crypto_memory_in_prod` and Plan 02-19 bootstrap select `Crypto.Live` only for prod/dev).
- Sealed envelope binds version, key-id length/key id, caller AAD, random 96-bit nonce and ciphertext/tag; opening verifies key id match, key existence and constant-time tag; all failures are typed `CryptoError`.
- File secret references are normalized via `std.path.normalize` during resolution with raw-path fallback; env/file values are provided by startup bootstrap only (never read inside shareable layers/handlers).

## Documentation Notes (for Plan 02-19 `docs/IMPLEMENTATION-NOTES.md`)

- `[security] secret_refs` entries accept only `env:VAR` (`VAR` matches `[A-Za-z_][A-Za-z0-9_]*`, ≤128 bytes) or `file:/path` / `file:relative-path` (non-empty, no NUL/control bytes). Literal secret values are rejected with `kardio::config::invalid_secret_ref`; messages/hints never echo the value and literal entries never receive a patch (empty entries get a verified removal patch when no other entry is invalid).
- Secret values are resolved once at startup by bootstrap (`src/http/bootstrap.blood`, Plan 02-19) using `std.sys.Env`/`std.sys.Fs` only in `main`, then passed as `CryptoKeyMaterial` to `Crypto.Live`; handlers/layers never touch env/files or hold raw keys.
- Resolution returns key material in reference order: entry 0 is the active key; later entries are reserved for Phase 5 rotation/previous keys (key ids assigned by bootstrap, distinct from Memory test ids `"test"`/`"test-old"`). Missing/unresolved prod refs fail closed; dev may auto-generate a 32-byte ephemeral key with one warning (`kardio::security::ephemeral_key_dev`) without logging key material; prod placeholders/`crypto = "memory"` fail closed (`secret_placeholder` / `crypto_memory_in_prod`).
- `Crypto` envelope formats are versioned (1 = AES-256-GCM, 2 = ChaCha20-Poly1305) with key id, 12-byte nonce, ciphertext and 16-byte tag; fixed caps: password 1024 bytes, random/token 16..4096 bytes, HKDF 4096 bytes, AAD 65536 bytes, AEAD plaintext 1 MiB, key id 128 bytes. All key material remains unaudited pre-alpha `std.crypto` behind `kardio.Crypto`; the unaudited warning stays required in docs.
- `templates/kardio.toml` and `docs/IMPLEMENTATION-NOTES.md` were intentionally not edited by this plan (same-wave ownership; notes recorded here for Plan 02-19).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Updated existing `ProjectConfig` test constructors for the new `secret_refs` field**
- **Found during:** Task 3 (`blood check` after adding `ProjectConfig.secret_refs`)
- **Issue:** `ProjectConfig` is constructed by value in `src/cli/gen_tests.blood`, `src/cli/sync_tests.blood` and `src/cli/testcmd.blood`, which are outside the plan's files list; adding the parsed `secret_refs` field broke those literals.
- **Fix:** Added `secret_refs: []` to those three constructors; committed separately as `cff0a8e` to keep the Task 3 library/diagnostic commit atomic.
- **Files modified:** `src/cli/gen_tests.blood`, `src/cli/sync_tests.blood`, `src/cli/testcmd.blood`
- **Verification:** `blood check` ok; full `blood test --json` 238 passed, 0 failed; `blood lint --json` count 0
- **Committed in:** `cff0a8e`

---

**Total deviations:** 1 auto-fixed (1 blocking)
**Impact on plan:** No scope creep; required for the `ProjectConfig` contract to compile across existing tests.

## Issues Encountered

- Concurrent work in another session left unrelated uncommitted documentation/release changes in the shared working tree; task commits staged only this plan's files and left the rest untouched.
- `blood lint` initially flagged clone warnings/advice in the new validate/patch helpers and tests; removed redundant copies until `blood lint --json` reported `count: 0`.

## Threat Flags

None — all changes stay within the plan threat model (T-02-22 bounded Argon2id/AEAD/params and constant-time compare, T-02-23 key material in layer state and redacted errors, T-02-24 test-only `Crypto.Memory` marked and deferred to Plan 02-18/19 enforcement, T-02-25 strict secret reference allowlist/resolution seam, T-02-26 input caps).

## User Setup Required

None - no external service configuration required.

## Verification Evidence

- `blood test --json src/http/crypto_tests.blood` -> `ok: true`, `picked: 15`, `passed: 15`, `failed: 0`, `refused: 0`
- `blood test --json src/cli/secret_ref_tests.blood src/http/crypto_tests.blood` -> `ok: true`, `picked: 22`, `passed: 22`, `failed: 0`, `refused: 0`
- `blood test --json` -> `ok: true`, `picked: 238`, `passed: 238`, `failed: 0`, `skipped: 0`, `refused: 0`
- `blood check` -> `ok: check`
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Next Phase Readiness

- Plan 02-11 (sessions/CSRF) can use `Crypto.random_token`, `Crypto.hmac_sign`/`hmac_verify`, `Crypto.seal`/`open`, `Crypto.ct_equal` and `Crypto.Memory` (`"test"`/`"test-old"` keys) deterministically.
- Plan 02-17 can call `validate_secret_refs(root)` from normal `own_checks` (scans base and profile security tables, emits `kardio::config::invalid_secret_ref`, no value echo).
- Plan 02-18 can call `validate_secret_refs` / `validate_secret_refs_list` and `resolve_secret_ref_with` / `resolve_secret_sources` for prod fail-closed secret checks and reject `crypto = "memory"` with `kardio::security::crypto_memory_in_prod`.
- Plan 02-19 can build `CryptoKeyMaterial` (`CryptoKey { key_id, bytes: [u8;32] }`, entry 0 active) from startup-resolved refs and provide `Crypto.Live(material)` for prod/dev (only `Crypto.Memory` for test), and write the documentation notes recorded above into `docs/IMPLEMENTATION-NOTES.md`.

## Self-Check: PASSED

- Key files exist: `src/http/crypto.blood`, `src/http/crypto_tests.blood`, `src/cli/project.blood`, `src/cli/errors.blood`, `src/cli/secret_ref_tests.blood`
- Task commits verified ancestors of HEAD: `fdde981`, `37c6063`, `e61eef7`, `cff0a8e`
- Re-ran plan verification: targeted 22 passed/0 failed; full 238 passed/0 failed; `blood check` ok; `blood lint --json` count 0

---
*Phase: 02-http-routing-and-channels*
*Completed: 2026-12-27*
