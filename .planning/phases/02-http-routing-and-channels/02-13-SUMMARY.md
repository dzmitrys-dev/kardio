---
phase: 02-http-routing-and-channels
plan: 13
subsystem: http
tags: [http-hardening, effective-config, profiles, limits, compression, body-plans, spool, multipart, upload, static-assets, asset-manifest, range, etag, precompressed, sri, pkg-http, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02
    provides: "Phase 2 config template keys, effective-profile merge contract, assets schema and Blood 0.0.24 target"
  - phase: 02-http-routing-and-channels
    plan: 06
    provides: "kardio.Crypto, SecretRef parsing/validation and security config conventions"
  - phase: 02-http-routing-and-channels
    plan: 07
    provides: "ServerSettings, WorkerBroker/HttpExchange.Shard/HttpWorkerHandler, Http.run wiring and request scopes"
  - phase: 02-http-routing-and-channels
    plan: 09
    provides: "SecuritySettings/Security service, Host/Origin/proxy validation, Exchange check_head/on_send hooks"
  - phase: 02-http-routing-and-channels
    plan: 11
    provides: "SessionStore/CSRF pipeline and Http.Memory cookie jar/multipart CSRF scan"
provides:
  - "EffectiveConfig resolver (base + selected profile nested/flat overrides, isolated profiles, zero_flags, crypto live|memory validation) and tls.blood using the shared resolver"
  - "src/http/limits.blood: ServerLimits mapped to pkg/http Config/ServerConfig/OffloadOptions/H2Config/SseConfig/SseHubConfig/WsLimits/SlowClientConfig, bounded gzip/deflate/zstd decode/encode and compression negotiation, route-limit merge/validation/body-plan thresholds"
  - "src/http/upload.blood: BodyPlan/BodyStore bounded memory/spool storage with deterministic safe temp names and cleanup, multipart parser with boundary/count/size/header/MIME/magic/filename/duplicate rules, MultipartForm/UploadedFile and kardio.Multipart typed parameter"
  - "Exchange/Memory body-plan and spooling layers (ShardSpooling/ConfiguredSpooling/ShardSpoolingAssets), 413 body/part caps before handlers, disconnect spool cleanup and Http.Memory multipart pipeline"
  - "src/http/assets.blood: schema-matching AssetManifest/AssetEntry loader, SRI validation/default derivation, safe manifest-only static serving with strong ETag, immutable cache, 304, Range 206/416, HEAD, precompressed br/zstd/gzip selection, Vary/variant ETag, symlink denial, reserved asset routes and Http.Memory.Assets/runtime manifest injection"
affects: [02-14, 02-16, 02-17, 02-18, 02-19, 02-20, phase-05-assets, phase-07-observability]

actuals:
  tokens: 68010
  tasks: 3
  commits: 3
  plan_head_before: 0ad902dd400502fd245fa0e79a578ec9fdec200e
  plan_head_after: 296abdb9caced2bbee7df9ce372918022006ea4c

tech-stack:
  added: []
  patterns:
    - "Shared effective config: base tables + selected [profiles.<profile>] nested/flat overrides with deepest-wins merge, profile isolation, typed validation and zero-meaning flags; no ad-hoc per-command TOML profile reads"
    - "Limits are mapped once in limits.blood and consumed by runtime/exchange via ServerSettings.limits: ServerLimits (0 passed through literally, no hidden defaults)"
    - "Bounded compression: http.decode_content/std.compress guarded by input*max_ratio and max_output_bytes, deterministic zstd>gzip>deflate negotiation, 413/400 problem mapping"
    - "Body plans: inclusive buffer/spool/worker thresholds, explicit Spool max_bytes required, deterministic per-request temp names under spool root, cleanup on every exit and on_close deterministic path removal"
    - "Multipart parser over bounded byte views: strict boundary headers/caps, MIME allowlist + magic/content checks, basename filename sanitization, duplicate dangerous-field policy, typed 413/422 problem responses"
    - "Manifest-only static serving: strong content-hash ETag, immutable cache, check_conditions 304/412, pkg/http static Range 206/416 and SymlinkPolicy.Forbid, full-GET-only precompressed variants with Vary and variant ETag, SRI helper/header"
    - "Base Exchange/Memory stay filesystem-free; spooling/asset layers declare std.sys.Fs so existing deterministic providers keep working"
    - "ResponseBody.SizedEmpty(u64) preserves pkg/http Body.SizedEmpty HEAD Content-Length framing through kardio wrappers"

key-files:
  created:
    - src/http/limits.blood
    - src/http/limits_tests.blood
    - src/http/upload.blood
    - src/http/upload_tests.blood
    - src/http/assets.blood
    - src/http/assets_tests.blood
  modified:
    - src/cli/project.blood
    - src/cli/tls.blood
    - src/cli/analysis.blood
    - src/cli/lower.blood
    - src/http/exchange.blood
    - src/http/memory.blood
    - src/http/request.blood
    - src/http/extract.blood
    - src/http/runtime.blood
    - src/http/runtime_tests.blood
    - src/http/problem_tests.blood
    - docs/IMPLEMENTATION-NOTES.md

key-decisions:
  - "Effective profile resolution in project.blood: base tables + selected [profiles.<profile>] with nested (server.limits/channels/security/server) and legacy flat profile server keys; unselected profiles never leak; unknown crypto/csp/csrf/mode/runtime/cookie_same_site/workers/negative values reject with kardio::config::invalid"
  - "Zero-meaning contract: explicit 0 for any [server.limits] key is accepted, passed literally to pkg/http (never replaced by hidden defaults), and recorded in EffectiveConfig.zero_flags via zero_limit_flags; templates keep positive safe defaults (max_chunked_wire 16384, read_progress_ms 30000, sse_heartbeat_ms 15000)"
  - "EffectiveConfig exposes effective_server_settings/effective_security_settings; tls_warnings uses parse_effective_config so legacy [profiles.prod] and nested [profiles.prod.server] overrides behave identically while warning copy/codes/patches stay unchanged"
  - "Limits mapping in limits.blood: Config (8 connection fields), ServerConfig (max_conns/drain/handshake), OffloadOptions, H2Config (streams clamped to u32.MAX, body, buffered), SseConfig (queue, positive heartbeat, write_timeout), bounded fixed SseHub caps (1024 pending/conn, 4096 topics, 64 topics/conn), WsLimits, SlowClientConfig, CompressLimits"
  - "Compression: bounded_decode_content enforces output <= input*compress_max_ratio (when nonzero) and <= max_body ceiling; ratio/oversize map 413, malformed 400; deterministic response negotiation preference zstd > gzip > deflate respecting q=0/identity and >=1024-byte compressible bodies; callers add Vary"
  - "BodyPlan thresholds inclusive: <= body_buffer_bytes -> Buffer, buffer < n <= body_spool_bytes -> Spool (explicit positive max_bytes mandatory), > spool -> Worker, streaming/chunked -> Pipe, > max_body rejected; RouteLimits merge with server limits and validation in limits.blood; default Reply registration uses Worker"
  - "Base HttpExchange/Http.Memory do not require std.sys.Fs: memory body store enforces caps/plans; Spooling layers (ShardSpooling/ConfiguredSpooling/ShardSpoolingAssets, HttpWorkerHandler.Spooling, Http.Memory.Spooling/Assets) declare Fs and spill files; runtime uses Spooling layers"
  - "Spool temp files use deterministic safe basename kardio-<shard>-<conn>-<request>.part under configured root (default var/spool; '..' rejected), are written via create_body_store_spooling, cleaned after dispatch on success/error/Abort and by on_close deterministic path cleanup/disconnect"
  - "Multipart boundary 1..70 allowed chars, CRLF delimiters, preamble skipped, closing-only body = valid empty form, empty body/missing boundary rejected 422; caps at-exact accepted/one-over 413 for parts/part size/body/header bytes/header count"
  - "Multipart default MIME allowlist text/plain, text/csv, application/json, application/pdf, image/png, image/jpeg, image/gif, image/webp; magic checks for PNG/JPEG/GIF/WEBP/PDF, JSON object/array UTF-8, text UTF-8/no-NUL/not HTML/PHP/SVG/MZ/ELF; filename strips path components and rejects NUL/control/empty/dot segments; duplicate file names and dangerous fields (_csrf, csrf, password, token, secret, action, method, redirect, next) rejected"
  - "Upload error mapping: BodyTooLarge/Spool plan size/TooManyParts/PartTooLarge/HeaderTooLarge/TooManyHeaders -> 413; malformed boundary/part/MIME/magic/filename/duplicate/UTF-8 -> 422; spool I/O -> 500; never echoes raw upload bytes or filenames"
  - "kardio.Multipart wrapper with extract_multipart Result<Multipart, UploadError>; analysis classifies kardio.Multipart/Multipart params as multipart; lowering emits match extract_multipart with upload_problem mapping; raw view [u8] body access unchanged"
  - "Asset manifest matches schemas/assets.schema.json strictly; entries sorted by logical path; malformed JSON/wrong schema_version/unknown or missing fields/duplicate keys/invalid URL/hash/MIME/SRI/variant -> typed AssetError codes kardio::assets::invalid_manifest or kardio::assets::invalid_sri; absent source/file -> empty version-1 manifest; asset files load once (no per-request scanning)"
  - "Asset URLs restricted to rooted safe [A-Za-z0-9._~-] segments (no dot-segments/encoded slash/control/query/backslash); exact manifest delivery-URL match only; symlink escapes/missing files/unknown URLs -> 404"
  - "Static delivery uses pkg/http open_static_file with SymlinkPolicy.Forbid/index None/no trailing-slash redirect/max_buffered_bytes/nosniff/no sniff; strong ETag from manifest content_hash; immutable Cache-Control; Content-Type from manifest; Integrity SRI header; Accept-Ranges; last-modified from opened file; conditional check_conditions -> 304/412; Range identity-only 206/416; HEAD identity headers no body with SizedEmpty Content-Length"
  - "Precompressed variants selected only for full GET with matching Accept-Encoding, preference br > zstd > gzip (q=0 respected); variant ETag/bytes + Content-Encoding + Vary: Accept-Encoding; identity fallback keeps Vary while variants exist; Range/HEAD always identity"
  - "Reserved asset route ids ASSET_ROUTE_ID_BASE (3e9) + sorted manifest index registered as GET Reply Buffer{0}; runtime Http.run loads .kardio/assets.json at startup (absent empty, malformed exit 2) and injects AssetServer into ShardSpoolingAssets; Http.Memory.Assets provides deterministic in-memory pipeline"
  - "ResponseBody.SizedEmpty(u64) added to preserve pkg/http HEAD Content-Length framing through kardio Response conversion"

patterns-established:
  - "One resolver/mapping owner per fact: project.blood owns effective config/profile merge, limits.blood owns pkg/http conversion, assets.blood owns manifest/static policy"
  - "Conditional Fs layers: base deterministic exchange/memory layers stay effect-free while spooling/asset variants declare std.sys.Fs"
  - "Cli-configured limits flow to handlers through Copy request-bound limits (UploadLimits on Request), avoiding new services in the handler signature"
  - "Static asset URL routing is compile/manifest driven via reserved route-id ranges and injected immutable AssetServer"

requirements-completed: [HTTP-10, HTTP-13]

coverage:
  - id: D1
    description: "Effective config resolver (base + profile nested/flat merge, isolation, validation, crypto live/memory, zero flags), tls common resolver and pkg/http limit struct mappings plus bounded compression guards"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/limits_tests.blood#effective config merges base and selected profile with nested overrides"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#effective config validates crypto limits workers and zero semantics"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#route limits merge validates body plans and selects threshold boundaries"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#server limits map to pkg http config structs and slow client settings"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#bounded compression decode and encode enforce ratio and size guards"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#tls warnings consume merged effective prod values"
        status: pass
      - kind: unit
        ref: "src/cli/tls_tests.blood (5 existing TLS tests unchanged)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Bounded BodyPlan/BodyStore memory/spool handling, caps and cleanup on success/error/Abort/disconnect, multipart parser rules, typed kardio.Multipart extraction/lowering, Exchange/Memory multipart pipeline"
    requirement: "HTTP-10"
    verification:
      - kind: unit
        ref: "src/http/upload_tests.blood#body store plans enforce caps spool max and cleanup"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#body store defaults bind to server limits and zero is unbounded only where stated"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#multipart parser accepts valid forms preserves order and handles boundaries"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#multipart parser enforces boundaries caps MIME magic and duplicate rules"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#upload extraction and Http.Memory multipart pipeline"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#multipart handler error and permission responses map to problem responses"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#spooling Http.Memory cleans temp files on success error abort and oversize"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#exchange close hook cleans deterministic spool file for request"
        status: pass
      - kind: unit
        ref: "src/http/upload_tests.blood#multipart lowering classifies Multipart parameter and emits upload_problem extraction"
        status: pass
    human_judgment: false
  - id: D3
    description: "Schema-matching asset manifest loader, SRI validation/derivation, manifest-only static delivery with ETag/304/Range/206/416/HEAD/immutable cache/precompressed/Vary/symlink denial and Http.Memory.Assets integration"
    requirement: "HTTP-13"
    verification:
      - kind: unit
        ref: "src/http/assets_tests.blood#asset manifest loader decodes valid manifests deterministically"
        status: pass
      - kind: unit
        ref: "src/http/assets_tests.blood#asset manifest loader rejects malformed and invalid manifests"
        status: pass
      - kind: unit
        ref: "src/http/assets_tests.blood#static assets serve full GET conditional HEAD and Range semantics"
        status: pass
      - kind: unit
        ref: "src/http/assets_tests.blood#static assets select precompressed variants only for full GET"
        status: pass
      - kind: unit
        ref: "src/http/assets_tests.blood#static assets deny escaping symlinks and missing files"
        status: pass
      - kind: unit
        ref: "src/http/assets_tests.blood#asset route ids are reserved and deterministic"
        status: pass
    human_judgment: false
  - id: D4
    description: "Full repository gate on Blood 0.0.24: targeted suites, full test suite, blood check and blood lint all green"
    requirement: "HTTP-10"
    verification:
      - kind: other
        ref: "blood test --json src/http/limits_tests.blood src/http/upload_tests.blood src/http/assets_tests.blood src/http/runtime_tests.blood -> 32 passed, 0 failed; blood test --json -> 416 passed, 0 failed, 0 refused; blood check ok; blood lint --json count 0"
        status: pass
    human_judgment: false

duration: 20min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 13: Effective Config, HTTP Hardening, Uploads and Static Assets Summary

**One shared effective-profile config resolver with pkg/http limit mapping and bounded compression, BodyPlan/BodyStore spool cleanup plus multipart upload transport with typed handler extraction, and manifest-driven secure static asset delivery with ETag/304/Range/HEAD/precompressed/SRI**

## Performance

- **Duration:** 20 min
- **Started:** 2026-12-27T10:32:00Z
- **Completed:** 2026-12-27T10:52:00Z
- **Tasks:** 3
- **Files changed:** 18 (6 created, 12 modified)

## Accomplishments

- `src/cli/project.blood` now resolves one `EffectiveConfig` from base tables plus the selected `[profiles.<profile>]` with nested/flat overrides and profile isolation: `ServerSettingsConfig`, `SecurityConfig`, `ChannelsConfig`, `kardio.ServerLimits`, `zero_flags`, `crypto` live|memory validation, workers/max_conns/max_in_flight bounds, unknown/negative rejection with `kardio::config::invalid`, `parse_prod_effective_config`/`load_prod_effective_config` for `--deploy`, and `effective_server_settings`/`effective_security_settings` mapping. `src/cli/tls.blood` now consumes this shared resolver while preserving warning copy, severity, patches and exit-0 behavior.
- `src/http/limits.blood` maps all `[server]`/`[server.limits]` keys to verified pkg/http 0.0.24 `http.Config`, `ServerConfig`, `OffloadOptions`, `H2Config`, `SseConfig`, bounded `SseHubConfig`, `WsLimits` and `SlowClientConfig`; adds bounded `http.decode_content`/`std.compress` gzip/deflate/zstd encode/decode with ratio/output guards and 413/400 mapping, deterministic zstd>gzip>deflate negotiation, route `RouteLimits` merge/validation/body-plan threshold selection (`buffer`/`spool`/`pipe`/`worker`, inclusive boundaries, spool max_bytes required) and `route_policy_for`. `runtime.blood` `ServerSettings.limits` and `http_config`/`offload_options`/`server_config` delegate to these helpers.
- `src/http/upload.blood` provides `BodyPlan`/`BodyStore` (memory or deterministic spooled temp file under configured root) with max_body/spool max enforcement, `read_bytes`, `state`, idempotent cleanup and request-scope deterministic path cleanup; `create_body_store_spooling` writes `kardio-<shard>-<conn>-<request>.part` under the spool root. The multipart parser enforces boundary syntax (1..70), CRLF framing, part count/size/total/header caps at exact boundary, MIME allowlist plus PNG/JPEG/GIF/WEBP/PDF/JSON/text magic checks (rejecting HTML/script/MZ/ELF disguise), filename basename sanitization with NUL/control/dot rejection, duplicate file/dangerous-field rejection and preserves part order. `kardio.Multipart { form }` with `MultipartForm`/`UploadedFile`, `extract_multipart` in `extract.blood`, `multipart` classification in `analysis.blood` and lowering in `lower.blood` map failures to 413/422 RFC 9457 problem responses.
- `src/http/exchange.blood` enforces resolved route/server body caps before handlers (413 problem without handler invocation), selects body plans, binds `UploadLimits` to `Request`, and adds `HttpExchange.ShardSpooling`/`ConfiguredSpooling`/`ShardSpoolingAssets` plus `HttpWorkerHandler.Spooling` that spill and always cleanup temp files (success, handler error, validation error, `Abort`, and `on_close` disconnect cleanup). `Http.Memory.Spooling` exercises the same pipeline in memory; `Http.Memory` itself stays filesystem-free while supporting multipart handlers.
- `src/http/assets.blood` implements the strict version-1 asset manifest loader (`load_asset_manifest`/`load_asset_manifest_file`, sorted entries, typed `AssetError`, SRI algorithm/base64 digest validation, `sri_for_content_hash`, strong content-hash ETags) and manifest-only static serving via pkg/http `open_static_file`/`FileOptions`/`SymlinkPolicy.Forbid`/`check_conditions`/`parse_byte_range`: immutable cache headers, 304 conditional GET, Range 206/416 identity-only, HEAD with `SizedEmpty` Content-Length, full-GET-only precompressed br/zstd/gzip with variant ETag + `Vary: Accept-Encoding`, identity fallback, SRI `Integrity` header/helper, traversal/symlink/unknown 404s. Reserved asset route ids are registered in Exchange and served through `Http.Memory.Assets`; `Http.run` loads `.kardio/assets.json` once at startup and injects the `AssetServer` into `ShardSpoolingAssets`.
- `docs/IMPLEMENTATION-NOTES.md` documents chosen defaults/rationale, zero contract, pkg/http Spooled/multipart gaps, upload/asset rules and wiring seams; `ResponseBody.SizedEmpty(u64)` was added to preserve HEAD Content-Length framing through kardio wrappers.

## Task Commits

Each task was committed atomically:

1. **Task 1: Effective profile config resolver and pkg/http limits mapping (tracer)** - `fab18e8` (feat)
2. **Task 2: Bounded body plans, spool cleanup, and multipart upload transport** - `6bf63a6` (feat)
3. **Task 3: Static asset manifest loader and secure static delivery (Range, ETag, precompressed, SRI)** - `296abdb` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/limits.blood` — `ServerLimits`, pkg/http config conversions, H2/SSE/SSE-hub/WS/slow-client/compression mappings, bounded compression helpers, route limit merge/validation/body-plan selection/route policy.
- `src/http/limits_tests.blood` — 7 tests: effective merge/isolation/defaults, validation/zero semantics, route limits/precedence/thresholds, mapping tests, compression ratio/output/bomb/negotiation, runtime/security helpers, TLS effective warnings.
- `src/http/upload.blood` — `BodyPlan`, `BodyStore`, `UploadLimits`/multipart options/parser, `MultipartForm`/`MultipartField`/`UploadedFile`/`Multipart`, upload errors/problem mapping, spool naming/cleanup helpers.
- `src/http/upload_tests.blood` — 9 tests: body store caps/spool/cleanup, default limits/zero, valid multipart forms/boundaries/order/empty/encoding, boundary/header/size/MIME/magic/filename/duplicate rejections, Http.Memory multipart pipeline, error mapping, spooling cleanup on success/error/Abort/oversize, exchange on_close cleanup, lowering classification.
- `src/http/assets.blood` — `AssetManifest`/`AssetEntry`/`PrecompressedVariant`, loader/validation/SRI helpers, `AssetServer`, `serve_asset`/`serve_asset_outcome`, route id helpers.
- `src/http/assets_tests.blood` — 6 tests: manifest decode/sorted/empty/lookups/validation failures/file loader, full GET headers/304/HEAD/Range 206/416/empty/traversal/405, precompressed selection/Vary/variant ETag/identity/Range/HEAD, symlink/missing denial, reserved route ids.
- `src/cli/project.blood` — effective config structs/resolver/loaders/helpers, `zero_limit_flags` usage.
- `src/cli/tls.blood` — shared effective resolver, preserved warning behavior.
- `src/cli/analysis.blood` — classifies `kardio.Multipart`/`Multipart` as `multipart`.
- `src/cli/lower.blood` — extracts `kardio.Multipart` via `extract_multipart` + `upload_problem`.
- `src/http/exchange.blood` — route limit/body plan/body cap enforcement, assets routing, spooling/asset layers, worker spooling, cleanup hooks.
- `src/http/memory.blood` — spooling and asset layers, refactored call helpers.
- `src/http/request.blood` — `UploadLimits` on `Request`, `path_text`, `http_clone`, `ResponseBody.SizedEmpty`.
- `src/http/extract.blood` — `extract_multipart`.
- `src/http/runtime.blood` — `ServerSettings.limits` mapping, Spooling/Asset shard+worker wiring, startup manifest load.
- `src/http/runtime_tests.blood` — default max_body assertion updated to `limits.max_body`.
- `src/http/problem_tests.blood` — `ResponseBody.SizedEmpty` match arm.
- `docs/IMPLEMENTATION-NOTES.md` — Plan 02-13 documentation notes for config/limits/compression/body/spool/multipart/assets.

## Decisions Made

- Single shared effective config resolver in `project.blood` owns the merge/precedence/zero/crypto validation (base + selected profile nested and legacy flat overrides; other profiles isolated); `tls.blood` uses it without changing warning contracts. `zero_flags` exposes explicit `0` limits for Plan 02-18 deploy checks.
- `limits.blood` is the single mapping owner to pkg/http 0.0.24 structs; zero values pass through literally and defaults stay positive/template-aligned. Compression guards enforce `input * max_ratio` and `max_output_bytes` with deterministic negotiation and 413/400 mapping.
- Body plan thresholds are inclusive; explicit `Spool` requires positive `body_spool_bytes`; `max_body` is checked before handlers; default route registration uses Worker while exchange chooses thresholds for body store handling.
- Filesystem spooling/static serving live in layers that declare `std.sys.Fs`; the default in-memory exchange/memory layers stay filesystem-free so existing deterministic providers remain unchanged, while runtime and `Http.Memory.Spooling`/`Assets` exercise real file spill/cleanup.
- Spool temp names are deterministic and request-scoped; cleanup runs after dispatch on all outcomes and `on_close` removes the deterministic path on disconnect/cancellation.
- Multipart parser rules are strict and deterministic (boundary length/allowed chars, CRLF framing, preamble, whole-part/header/size caps, allowlist + magic/content checks, basename filename sanitization, dangerous duplicate policy, part order) with typed 413/422 problem responses.
- Asset manifest matches `schemas/assets.schema.json` and loads once; URLs are restricted to safe rooted segments and resolved only by exact manifest match; static replies use strong manifest ETag/immutable caching and pkg/http conditional/Range/symlink helpers; precompressed selection is full-GET-only with br>zstd>gzip preference, variant ETag and Vary; Range/HEAD/identity fallback never serve compressed bytes. `sri_for_content_hash` derives default `sha384-<base64>` for views/Phase 5 and `Integrity` is emitted on asset responses.
- `Http.run` loads `.kardio/assets.json` relative to the working directory once at startup and injects the immutable `AssetServer` into shards; malformed manifest fails startup with exit 2.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `ServerSettings` duplicate limit fields replaced by `ServerLimits`**
- **Found during:** Task 1 (`limits.blood` mapping + runtime consumption)
- **Issue:** Keeping both `ServerSettings.max_body/max_head/...` and `ServerLimits` would duplicate defaults and violate the "no hardcoded duplicate defaults" requirement; `runtime_tests.blood` asserted the old field.
- **Fix:** `ServerSettings` now carries `limits: ServerLimits`; `http_config`/`offload_options`/`server_config` delegate to `limits.blood`; `runtime_tests.blood` assertion updated to `defaults.limits.max_body`.
- **Files modified:** `src/http/runtime.blood`, `src/http/runtime_tests.blood`, `src/http/limits.blood`
- **Commit:** `fab18e8`

**2. [Rule 3 - Blocking] `ResponseBody.SizedEmpty(u64)` needed to preserve HEAD Content-Length**
- **Found during:** Task 3 (HEAD asset response test expected `Content-Length: 11`; kardio `response_from_http` mapped pkg/http `Body.SizedEmpty` to `ResponseBody.Empty`, so pkg emitted length 0)
- **Issue:** pkg/http static HEAD replies use `Body.SizedEmpty(n)` and pkg write_response derives Content-Length from `Body.len()`, ignoring an explicit header.
- **Fix:** Added `ResponseBody.SizedEmpty(u64)` and round-tripped it through `response_to_http`/`response_from_http`; mapped the exhaustive match in `problem_tests.blood`.
- **Files modified:** `src/http/request.blood`, `src/http/problem_tests.blood`
- **Verification:** asset HEAD test asserts Content-Length 11; full suite 416 passed; lint 0.
- **Commit:** `296abdb`

**3. [Rule 3 - Verified design constraint] Filesystem effect kept on reversible spooling/asset layers**
- **Found during:** Task 2/3 (multipart/spool and static serving require `std.sys.Fs`, while 100+ existing `Http.Memory`/`HttpExchange` provider blocks do not provide Fs)
- **Issue:** Adding `std.sys.Fs` to base `HttpExchange`/`Http.Memory` would force filesystem providers into every existing deterministic HTTP test; static asset routes also need manifest-injected routing.
- **Fix:** Base exchange/memory paths remain Fs-free (in-memory BodyStore, caps enforced); `HttpExchange.ShardSpooling`/`ConfiguredSpooling`/`ShardSpoolingAssets`, `HttpWorkerHandler.Spooling`, `Http.Memory.Spooling` and `Http.Memory.Assets` declare `std.sys.Fs`; `Http.run` uses the spooling+asset layers and loads `.kardio/assets.json` at startup.
- **Files modified:** `src/http/exchange.blood`, `src/http/memory.blood`, `src/http/runtime.blood`, `src/http/upload.blood`, `src/http/assets.blood`
- **Verification:** existing suite unchanged and green; new spooling/asset tests pass with `std.sys.MemFs`.
- **Commit:** `6bf63a6`, `296abdb`

---

**Total deviations:** 3 auto-fixed/verified constraints (2 blocking, 1 verified design constraint)
**Impact on plan:** No scope creep; all HTTP-10/HTTP-13 behaviors are implemented and tested, with existing deterministic HTTP providers preserved and the runtime exercising the filesystem-backed spooling/asset paths.

## Issues Encountered

- Concurrent unrelated documentation/release work in the shared working tree (modified `.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, `ROADMAP.md`, `docs/SPEC.md`, `docs/research/*`, and untracked `.planning/state.json`) was left untouched and unstaged per the scope boundary.
- `blood lint` required removing needless clones from new helpers/tests and hoisting per-loop clones in the multipart parser; final `blood lint --json` count is 0.
- Additional user-facing docs/status updates for the Phase 2 feature set are coordinated by later Phase 2 plans (02-17/18/19/20) per the phase file-ownership split; this plan updated `docs/IMPLEMENTATION-NOTES.md` as its documentation surface.

## Authentication Gates

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None in plan files. `Http.run` starts with an empty asset manifest when `.kardio/assets.json` is absent (documented contract), and base in-memory exchange handles `Spool` plans in memory while runtime/spooling layers perform real file spill.

## Threat Flags

None — changes stay within the plan threat model T-02-56..T-02-60/T-02-SC: bounded body/compression/H2/SSE/WS caps, bounded multipart parsing with allowlist/magic/filename/duplicate rules, deterministic cleanup on all exits, manifest-only static serving with SymlinkPolicy.Forbid/traversal rejection/Range/conditional safety, single effective-profile resolver with zero flags for deploy checks, and no new dependencies (pkg/http + std.compress/std.json/std.path only).

## Verification Evidence

- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, `picked: 416`, `passed: 416`, `failed: 0`, `skipped: 0`, `refused: 0`
- `blood test --json src/http/limits_tests.blood src/cli/tls_tests.blood` -> `ok: true`, 13 passed, 0 failed
- `blood test --json src/http/upload_tests.blood src/http/runtime_tests.blood` -> `ok: true`, 19 passed, 0 failed
- `blood test --json src/http/assets_tests.blood` -> `ok: true`, 6 passed, 0 failed
- `blood test --json src/http/limits_tests.blood src/http/upload_tests.blood src/http/assets_tests.blood src/http/runtime_tests.blood` -> `ok: true`, 32 passed, 0 failed
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Next Phase Readiness

- Plan 02-14/16 can use `BodyPlan`/`BodyStore`, request-bound `UploadLimits`, multipart parsing/`kardio.Multipart`, spooling/asset exchange layers and disconnect cleanup; SSE/H2/WS config helpers are ready in `limits.blood`.
- Plan 02-17 can call `load_effective_config`/`parse_effective_config` for config checks, `zero_limit_flags`/limits validation, and `asset_url_valid`/manifest loading for asset checks.
- Plan 02-18 deploy checks can consume `EffectiveConfig` (`zero_flags`, `security.crypto` live|memory reject, `security.secret_refs`, profile isolation, TLS warnings via shared resolver), limits mappings and `parse_prod_effective_config`/`load_prod_effective_config`.
- Plan 02-19/20 bootstrap can call `load_effective_config` + `effective_server_settings`/`effective_security_settings` to configure `Http.run` (needs `std.sys.Fs`) and asset manifest injection; generated provider preludes must include Fs for runtime unfired paths.
- `docs/IMPLEMENTATION-NOTES.md` documents defaults/zero contract, spool/multipart behavior, asset rules and pkg/http 0.0.24 gaps for later plan notes.

## Self-Check: PASSED

- Created files exist on disk: `src/http/limits.blood`, `src/http/limits_tests.blood`, `src/http/upload.blood`, `src/http/upload_tests.blood`, `src/http/assets.blood`, `src/http/assets_tests.blood`, `.planning/phases/02-http-routing-and-channels/02-13-SUMMARY.md`
- Task commits verified ancestors of HEAD: `fab18e8`, `6bf63a6`, `296abdb`; `commits` measured from ledger `0ad902d..296abdb` = 3
- Re-ran targeted suites (32 passed), full suite (416 passed), `blood check` ok, `blood lint --json` count 0
