---
phase: "02"
slug: "http-routing-and-channels"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-27"
---

# Phase 02 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| release archive -> CI toolchain | Downloaded Blood 0.0.24 archive must match the pinned SHA-256 |  |
| Blood package fetch -> package.lock | First-party `.Blood` deps must stay pinned to the v0.0.24 tag commit |  |
| compiler/lint JSON -> kardio CLI | Observed `blood lint --json` payload is untrusted external input |  |
| docs/site/AGENTS -> developers/agents | Toolchain guidance drives the environment agents install |  |
| docs/templates/schemas -> generators/devs | Contract text and schemas drive generated apps and agent behavior |  |
| embedded mirrors -> template files | Drift lets released binaries generate different apps than docs/templates |  |
| config template -> app secrets | Template key shape determines how secrets are referenced |  |
| schema consumers -> kardio JSON output | Frozen schemas constrain check/map output shape |  |
| `app/routes.blood` -> parser/lowering/checks | Untrusted project text enters declaration parsing and patch generation |  |
| handler files -> analysis/map/routes | Contract data is read from action/channel files, not route lines |  |
| verified patch -> user routes.blood | Generated rewrite must touch only the declaration span |  |
| route patterns -> runtime router | Declared paths must normalize/validate before dispatch generation |  |
| generator input (name/fields) -> written app files | User input becomes generated Blood route/handler content |  |
| marker blocks -> existing `app/routes.blood` | Marker replacement must preserve user bytes outside markers |  |
| templates -> generated app | Embedded templates and files must not drift |  |
| site recordings -> published docs | Recorded JSON must match real CLI output |  |
| network/memory request bytes -> extractors | Untrusted path/query/header/cookie/body data crosses the validation boundary |  |
| handler parameters -> borrow of request buffers | Borrowed `view` slices must not outlive request storage |  |
| route table lowering -> compiled Router | Declared paths normalize into pkg/http patterns |  |
| worker-reachable services -> handlers | Handler `needs` must be shareable services with thread-safe state |  |
| untrusted passwords/tokens/ciphertext -> Crypto | Attacker-controlled lengths, malformed encodings, tampered tags |  |
| config secret refs -> startup bootstrap -> Crypto layer | Secret values cross from env/file into shareable layer state |  |
| Crypto.Memory -> tests | Deterministic keys/RNG must never enter production profiles |  |
| logs/errors -> operators | Secret material and plaintext must never leak |  |
| client connections -> reactor shards | Untrusted request rate/connection floods, malformed/early-closed sockets |  |
| reactor shard -> worker pool | Work crosses tasks; non-shareable values must not leak |  |
| concurrent shards/workers -> shared services | Shared state must use thread-safe primitives and shard-safe keys |  |
| runtime process -> OS signals/handles | SIGTERM/SIGINT, listeners, fd lifecycle |  |
| handler error values -> HTTP responses | Internal failure details cross into client-visible bodies |  |
| Accept/header values -> negotiation | Untrusted header text parsed by the Accept parser |  |
| routes.blood group blocks -> lowering | Project text becomes generated catch arms/mapping tables |  |
| fullstack HTML errors -> browser | Dynamic error text rendered into HTML |  |
| client headers/Origin/Host/X-Forwarded-* -> Exchange/security middleware | Untrusted host/origin/proxy headers cross early checks |  |
| declared middleware modules -> request chain | Project middleware may short-circuit or fail |  |
| CSP nonce -> response headers/HTML | Nonce must be per-response and unpredictable |  |
| handshake request -> upgrade/SSE open | Middleware must gate before connection upgrade/stream |  |
| incoming headers -> request/trace IDs | Untrusted X-Request-ID/traceparent headers can spoof or inject logs |  |
| request/error data -> telemetry sinks | Secrets/cookies/tokens must be redacted at source |  |
| handlers -> Telemetry service | Custom telemetry crosses explicit `needs`; runtime auto-events bypass handler needs |  |
| concurrent workers -> shared sink | Thread-safe bounded capture required |  |
| cookie header / form body / headers -> session + CSRF checks | Untrusted session IDs, tokens, Origin/Sec-Fetch-Site headers |  |
| session store state -> concurrent requests | Shared session data across requests/threads |  |
| signed-cookie payload -> Crypto verify/decrypt | Tampered/expired/oversized cookie data |  |
| response boundary -> Set-Cookie | Cookie flags/commit timing and session fixation risk |  |
| orchestrator/probe -> health routes | Unauthenticated endpoint reveals liveness/readiness (and optionally details) |  |
| registered dependency checks -> readiness | Slow/failing checks could hang readiness |  |
| health details token config -> response | Protected diagnostic details must require a valid secret token |  |
| request body/multipart -> BodyStore/upload parser | Untrusted sizes, boundaries, filenames, MIME/content |  |
| compression compressed input -> inflate/compress helpers | Untrusted compressed data can bomb CPU/memory |  |
| static URL/path -> manifest/file resolution | Traversal, symlink escape, Range/conditional header abuse |  |
| config profiles -> effective server limits | Weakened production values could disable protections |  |
| stream handler/topic -> Hub fan-out | Untrusted clients subscribe/broadcast through declared typed topics |  |
| Hub queues -> SSE connections | Slow consumers can grow memory/queues if unbounded |  |
| SSE framing -> client EventSource | Event/id/data content could inject lines/control chars |  |
| multi-shard Hub/SseHub -> connections | Cross-shard identity/wakeups must not collide or lose events |  |
| drain/signal -> streams | Closing streams must not hang exit or drop cleanup |  |
| app/channels modules -> runtime channel adapters | Project-supplied channel state/lifecycle code |  |
| realtime mode check -> model spec | A missing/misbound spec would let unverified state machines ship |  |
| generator input -> app/channels + tests/channels writes | User-provided Name drives generated paths/content |  |
| channel route table -> module resolution | Mismatched handler/module paths must be rejected |  |
| client WebSocket handshake/frames -> runtime | Untrusted upgrade headers/keys/Origin/frames/UTF-8/flood |  |
| detached connection -> multiplexer -> worker broker | Connection work crosses tasks; cancellation must propagate |  |
| channel handlers -> Hub/current socket | Broadcasts vs direct replies; auth/policy failures |  |
| drain signal -> open connections | Forced close deadline and cleanup |  |
| project source -> `kardio check`/analysis | Untrusted app source parsed into diagnostics/graphs |  |
| graph -> JSON outputs (`map`/`routes`/`sync`) | Agents consume deterministic machine-readable contracts |  |
| diagnostic patches -> user files | Patches must be verified and scoped |  |
| generated/route table -> runtime topic/worker safety | Check enforces shareability/topic/model-spec invariants |  |
| kardio.toml/prod profile -> deploy checks | Untrusted/misconfigured production config drives security decisions |  |
| secret refs/env/file values -> diagnostics | Secret values must never leak into errors/patches |  |
| generated kardio.toml patches -> user config | Patches must edit only intended values and be verified |  |
| CLI flag/args -> check dispatch | `--deploy` must only affect check and fail closed |  |
| generated templates/codegen -> app files | Generated bootstrap/helper content becomes app behavior |  |
| app/startup.blood -> generated provide list | User extension layer wraps/replaces framework services |  |
| deprecation registry -> user source/config/templates | Untrusted project text scanned for deprecated/removed surfaces |  |
| generated version markers -> regeneration | Stale/hand-edited generated files risk silent drift |  |
| temp workspace copy -> Blood compiler/tests | Real kardio package copied into a temp workspace; path/lock rules must hold |  |
| fixture app -> generated app acceptance | Fixture/generated files are compiled and executed by Blood |  |
| test runner -> subprocesses | `blood`/`kardio` invocations must be bounded and deterministic |  |
| accepted output -> phase seal | Requirement-to-test mapping and schema validation decide pass/fail |  |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-02-01 | Tampering | `.github/actions/setup-blood/action.yml`, `package.lock`, fixture lock | high | mitigate | Pin `VERSION: 0.0.24` with release archive SHA-256 verified before commit; generate locks with `blood pkg update`/`blood pkg lock` (never hand-edit hashes); first-party Blood packages only; T-02-SC gate applies. | closed |
| T-02-02 | Tampering | `src/cli/tools.blood` lint decoder | medium | mitigate | Decode only via `std.json` into typed structs; require `schema_version` and counts; old `diagnostics`-only payload fails decode; no string splitting of compiler output. | closed |
| T-02-03 | Spoofing | AGENTS/docs/site target statements | medium | mitigate | One `SUPPORTED_BLOOD_VERSION` constant for code hints and a repo-wide grep gate for stale target versions; update docs/CI/locks in the same commit. | closed |
| T-02-04 | Denial of Service | version/lock token assertions | low | mitigate | Tests read bounded fixture files/literals with linear search; no unbounded process or network calls. | closed |
| T-02-05 | Tampering | `templates/kardio.toml`, `templates/SKILLS.md` vs `src/cli/templates.blood` | high | mitigate | Byte-identical `KARDIO_TOML`/`SKILLS_MD` mirrors enforced by `src/cli/templates_tests.blood` drift test; `render_template` rejects leftover `{{` tokens. | closed |
| T-02-06 | Spoofing / Transparency | `docs/SPEC.md`, `docs/CLI.md`, `README.md`, `ROADMAP.md`, `site/src/data/status.ts` | medium | mitigate | Planned behavior explicitly labeled planned; 12-phase audit and DOCS-01 checklist reviewed in the task; tests assert template/layout wording; site status arrays mark planned items not working. | closed |
| T-02-07 | Tampering | `schemas/check.schema.json`, `schemas/map.schema.json` | high | mitigate | Keep `schema_version: "1"` with existing contract kinds only; any unavoidable new field requires a coordinated `"2"` bump, strict mirror test updates and docs in the same commit; schemas keep `additionalProperties: false`. | closed |
| T-02-08 | Information Disclosure | `templates/kardio.toml` `[security]` keys | medium | mitigate | Template demonstrates only `env:VAR`/`file:/path` secret references and existing `cookie_secure`/`csp`/`csrf` safe defaults; zero literal secrets; no wildcard CORS/trusted-proxy defaults. | closed |
| T-02-09 | Tampering | `src/cli/checks.blood`/`diagnostics.blood` legacy patch | high | mitigate | Patch built against exact `app/routes.blood` bytes via line spans; applied in memory with `diff.apply_unified` and attached only when resulting bytes equal the edit; never touches handler files; verified by apply+recheck tests. | closed |
| T-02-10 | Tampering | `src/cli/parse.blood` declaration scanner/pattern validator | medium | mitigate | Bounds-safe scanning without unchecked indexing; bounded group/middleware stacks; reject invalid/duplicate params and malformed prefixes with parse/check errors rather than traps or SQL/code interpolation. | closed |
| T-02-11 | Spoofing | `src/cli/analysis.blood` handler contract resolution | medium | mitigate | Contracts resolve only from `app/actions/<handler>.blood` or `app/channels/<handler>.blood`; missing/mismatched handlers yield explicit diagnostics; legacy declaration types are ignored, never used as a silent fallback. | closed |
| T-02-12 | Denial of Service | parser/lowering input size | low | mitigate | Linear scans over bounded project files; no recursive descent beyond bounded nested blocking; deterministic vector operations. | closed |
| T-02-13 | Tampering | `src/cli/gen.blood` markers/manifest writes | high | mitigate | Keep `apply_marker_block` byte-preserving edits between `BEGIN/END GENERATED` markers; validated identifier/field allowlists before interpolation; `write_atomic_text`; manifest hash/user-edit refusal without `--force`. | closed |
| T-02-14 | Tampering | `src/cli/templates.blood` vs `templates/*` | medium | mitigate | Byte-identical embedded mirror constants enforced by `src/cli/templates_tests.blood`; tests assert arrow-only route templates; no leftover `{{` tokens after rendering. | closed |
| T-02-15 | Spoofing | `site/src/recorded/*.json`, `site/demo/shop/**` | low | mitigate | Recordings regenerated via `npm --prefix site run record` from the real demo and CLI; `record:check` verifies freshness; no hand-edited recorded output. | closed |
| T-02-16 | Denial of Service | generated fixture tests with real compiler | medium | mitigate | Reuse small temp fixtures with `TempDir`, bounded file sets; no network/ports/Docker; CLI subprocesses stubbed with `ToolRunner.Fake` where compiler is not under test. | closed |
| T-02-17 | Tampering | `src/http/extract.blood` body/path/query/header/cookie decode | high | mitigate | Decode inside `try` with `std.json.decode_bytes<T>`; map `std.json.Bad` to `ValidationError` with field only; bounds-safe integer/enum parsing; never echo raw body or secrets; typed errors instead of traps. | closed |
| T-02-18 | Spoofing | `src/cli/lower.blood`/`src/http/routes.blood` route table and patterns | high | mitigate | Route ids and normalized patterns generated at check/lower time; `match route_id` dispatch; no runtime string parser/reflection; duplicate/invalid patterns rejected by checks; pattern normalization tested. | closed |
| T-02-19 | Information Disclosure | borrowed views in extractors/handlers | medium | mitigate | Borrowed `view` slices stay within the handler call; generated extractors clone/own before storing/returning; raw `view [u8]` is opt-in; 0.0.24 ownership rules exercised by tests. | closed |
| T-02-20 | Denial of Service | JSON/body/query parsing | medium | mitigate | Body size capped by pkg/http `Config.max_body`; JSON decode bounded via std.json; extraction linear/bounds-safe; no unbounded allocation from untrusted field names. | closed |
| T-02-21 | Tampering | `src/effects.blood` shareable layers | medium | mitigate | `shareable service` + Mutex/Shared state; no `std.sys.Env`/`Process` in layers; tests keep deterministic fresh state per `provide`. | closed |
| T-02-22 | Tampering | `src/http/crypto.blood` Argon2id/AEAD/HKDF/HMAC parameters | high | mitigate | Bounded OWASP-safe Argon2id preset (never RFC 9106 2 GiB default), fresh CSPRNG salts, unique 96-bit nonces, key-ID+AAD authenticated AEAD envelope, `std.crypto.ct_eq` comparisons, parameter/size caps, typed `CryptoError` on tamper/malformed input. | closed |
| T-02-23 | Information Disclosure | key material, passwords, encoded hashes | high | mitigate | Keys live in `Crypto` layer state/`Secret`/`Wipe`; encoded hashes carry only params/salt/tag; error messages never include secret/plaintext; no raw key access op; redaction hooks available to telemetry. | closed |
| T-02-24 | Spoofing | `Crypto.Memory` test keys/RNG | medium | mitigate | Marked test-only deterministic layer with fixed key id distinct from live keys; Plan 02-18 deploy check rejects prod `[security] crypto = "memory"` with `kardio::security::crypto_memory_in_prod` + verified patch; Plan 02-19 bootstrap constructs `Crypto.Live` only for prod/dev and rejects memory selection fail-closed. | closed |
| T-02-25 | Tampering | `src/cli/project.blood` secret reference parsing + startup seam | medium | mitigate | Strict `env:VAR`/`file:/path` allowlist; literal values rejected; newline/NUL rejected; resolution only at startup via injected sources (Plan 02-19 `src/http/bootstrap.blood` into `Crypto.Live` key material; dev ephemeral-key warning, prod fail-closed); missing source yields typed error without echoing values. | closed |
| T-02-26 | Denial of Service | Argon2/token/AEAD input sizes | medium | mitigate | Fixed bounded Argon2 params; password/AEAD/token/HKDF size caps return `CryptoError` before allocation; no user-supplied params uncapped. | closed |
| T-02-27 | Denial of Service | `src/http/runtime.blood` worker broker/offload | high | mitigate | Bounded `PoolTasks` worker count, shared `OffloadGate` with `max_in_flight`, overload 503 + `Retry-After`, bounded per-shard queues, `max_conns`, no unbounded queueing, slot release exactly once. | closed |
| T-02-28 | Tampering | cross-shard state / `ConnId` keys / non-shareable capture | high | mitigate | Per-shard Exchange/WorkerLane instances; no shared `WorkerPool`/`SseHub.Memory`; RequestScopes keys include shard id; shareable services use `std.sync` primitives; compile-checked shareable contracts. | closed |
| T-02-29 | Spoofing | default bind / TLS profile | medium | mitigate | Default bind loopback `127.0.0.1` or Unix socket; direct TLS remains `direct-dev` only; production non-loopback/TLS warnings and `--deploy` errors handled in Plan 02-18; no public bind default. | closed |
| T-02-30 | Denial of Service | cancellation scope leak / lingering tasks after disconnect | medium | mitigate | Register CancelSource before offload; `on_close`/timeout/drain cancel and remove entries; queued work skipped; bounded registry; tests assert active count 0 and no post-cancel execution. | closed |
| T-02-31 | Denial of Service | drain hang / leaked handles | medium | mitigate | Monotonic `drain_ms` deadline, cancel/force-close at deadline, idempotent shutdown, `ServerHandle.release` on all paths, deterministic drain tests. | closed |
| T-02-32 | Information Disclosure | `src/http/negotiation.blood` problem bodies/sanitizer | high | mitigate | Production/test profiles emit only safe title/message + stable code + request ID; dev extras never include secrets/cookies; use `http.ProblemPolicy` semantics; internal errors map to generic 500 body; HTML errors escaped and omit internals. | closed |
| T-02-33 | Tampering | Accept negotiation/headers | medium | mitigate | Bounded pure Accept parser with strict media-token/q parsing; unsupported Accept returns fixed 406 problem+json with `Vary: Accept`; never echo raw Accept text into bodies; content types come from fixed renderer table. | closed |
| T-02-34 | Tampering / Spoofing | `src/cli/checks.blood` fails mapping validation | high | mitigate | Every declared fails type must resolve to canonical or group status 400..599; unknown/internal maps to 500, never 2xx; mapping blocks validated at check time; catch arms generated only for declared types. | closed |
| T-02-35 | Denial of Service | Accept parser/Markdown renderer | low | mitigate | Bounded header length/range count; linear parse; renderer budgets on typed structures; no unbounded recursion/format guessing. | closed |
| T-02-36 | Tampering | group mapping parse/lowering | medium | mitigate | Mapping blocks live only in group scope, status/type validated, deterministic outer→inner precedence, no raw interpolation into generated code beyond validated identifiers/numbers. | closed |
| T-02-37 | Spoofing | Host/Origin/trusted-proxy validation in `src/http/security.blood`/`exchange.blood` | high | mitigate | Fail-closed host/origin allowlists built from base_url/bind/test host or explicit prod lists; `X-Forwarded-*` honored only from configured CIDR ranges (empty default); reject spoofed Host/Origin before dispatch; deterministic error responses. | closed |
| T-02-38 | Tampering | CORS configuration/helpers | high | mitigate | Use pkg/http `CorsConfig`/`cors_preflight`/`apply_cors`; deny-by-default exact allowlist; never wildcard with credentials; Vary: Origin; deploy check rejects wildcard prod config. | closed |
| T-02-39 | Tampering / XSS | CSP nonce/security headers/HTML error pages | high | mitigate | Per-response CSPRNG nonce, strict CSP default (`default-src 'self'`, nonce script/style, `object-src 'none'`, `frame-ancestors 'none'`), nosniff/frame/referrer headers, HSTS only on HTTPS; `csp = off` dev-only rejected in prod deploy check. | closed |
| T-02-40 | Tampering | middleware order/short-circuit/handshake bypass | high | mitigate | Static generated chain in declaration order outer→inner; built-in order fixed; handshake wrapper runs before upgrade/SSE open and rejects with HTTP errors; middleware not rerun per event; tests cover short-circuit and handshake rejection. | closed |
| T-02-41 | Denial of Service | header/CORS/Origin parsing and middleware errors | low | mitigate | Bounded header/IP/CIDR parsing via pkg/http/std helpers; deterministic error mapping; no unbounded loops. | closed |
| T-02-42 | Information Disclosure | `src/http/telemetry.blood` redaction/sinks | high | mitigate | Source-level allowlist redacts cookie/Authorization/token/password/secret/session fields to `[redacted]`; values cloned/sanitized before enqueue; runtime never logs headers/cookies/body; error messages never include secrets. | closed |
| T-02-43 | Spoofing / Tampering | request ID & traceparent handling in `exchange.blood`/`telemetry.blood` | high | mitigate | Generate IDs by CSPRNG; accept inbound X-Request-ID/traceparent only from configured trusted-proxy CIDRs/opt-in; strict charset/length sanitize; reject control chars/newlines; duplicate traceparent treated as absent; `SpanContext.parse_traceparent` validation. | closed |
| T-02-44 | Denial of Service | telemetry sink buffering | medium | mitigate | Bounded Memory sink/ring and bounded event sizes; deterministic drop/count behavior; no unbounded channels/strings; no synchronous blocking I/O in hot path (sink writes bounded). | closed |
| T-02-45 | Tampering | `std.log.Field` borrow / concurrency | medium | mitigate | Clone fields into owned strings before enqueue; `shareable service` + Mutex/Shared state; tests run deterministic concurrent requests and assert no view escape/no lost events. | closed |
| T-02-46 | Spoofing | test-profile timestamps/ordering | low | mitigate | Injected Clock/RNG under `provide`; Memory sink deterministic ordering; JSON/pretty sinks deterministic field order; no wall-clock values in test profile snapshots. | closed |
| T-02-47 | Spoofing | `src/http/session.blood` session IDs/cookies | high | mitigate | Opaque ≥128-bit CSPRNG IDs; signed cookie verified with constant-time compare; HttpOnly/Secure/SameSite/Path/__Host- flags; rotation/revocation; reject invalid/tampered cookies; no session fixation via unvalidated ID acceptance. | closed |
| T-02-48 | Tampering | CSRF middleware in `src/http/middleware.blood` | high | mitigate | Per-session CSPRNG token compared via ct_eq; token + Origin + Sec-Fetch-Site on unsafe cookie-auth requests; safe/stateless/bearer exemptions minimal and explicit; 403 stable problem response before handler; safe methods only exempt. | closed |
| T-02-49 | Information Disclosure | session IDs/tokens/cookies in logs/errors | high | mitigate | Never log session IDs/cookie/CSRF token; errors return stable code only; signed-cookie payload encrypted/authenticated via Crypto; no plaintext session values in cookies. | closed |
| T-02-50 | Denial of Service | session/flash/cookie size and lifetime | medium | mitigate | Bounded session key/value/count caps, flash caps, signed-cookie payload cap; expiry/idle cleanup with injected Clock; bounded Memory store cleanup; no unbounded cookie parsing. | closed |
| T-02-51 | Tampering | concurrent session access/rotation | medium | mitigate | Shareable SessionStore with Mutex/Shared state; deterministic rotation invalidates old ID; tests exercise concurrent/sequential consistency; cookie commit only at response boundary. | closed |
| T-02-52 | Information Disclosure | `src/http/health.blood` `/health/ready` body | high | mitigate | Default status-only body; detailed diagnostics disabled unless `health_details_token` configured and request header matches constant-time; details list check names/statuses only, never secrets/internal errors/env; `Cache-Control: no-store`. | closed |
| T-02-53 | Spoofing | readiness during drain | medium | mitigate | Draining flag set before listener shutdown; readiness returns 503 throughout drain; live 200 while serving; ordering covered by tests. | closed |
| T-02-54 | Denial of Service | health check evaluation | medium | mitigate | Per-check `timeout_ms` bound using deterministic tasks/clock; timed-out check makes ready false without hanging; unregistered dependencies ignored; bounded check registry. | closed |
| T-02-55 | Tampering | built-in route shadowing | medium | mitigate | Reserved built-in route ids/paths; user duplicates rejected by `kardio check` (Plan 02-17); Exchange registers built-ins with reserved ids. | closed |
| T-02-56 | Denial of Service | `src/http/limits.blood`/`upload.blood` body/decompression/queue caps | high | mitigate | Bounded pkg/http `Config` caps, body plans with total caps and mandatory Spool `max_bytes`, bounded `std.compress`/`http.decode_content` ratio/output guards, timeouts (idle/read-progress/write), H2/SSE/WS caps enforced; 413/431 mappings. | closed |
| T-02-57 | Tampering | multipart parser/upload cleanup | high | mitigate | Bounded part count/headers/sizes, safe boundary/header parsing, MIME allowlist + magic checks, filename sanitization, no execution, temp files under configured root with deterministic names, cleanup via defer/errdefer on success/error/cancel/disconnect. | closed |
| T-02-58 | Information Disclosure | `src/http/assets.blood` static serving | high | mitigate | Manifest-only logical paths, `safe_join`/root containment, `SymlinkPolicy` deny escaping symlinks, no directory scans per request, fixed content types + nosniff, bounded Range/conditional parsing, 304/206/416 correct semantics. | closed |
| T-02-59 | Tampering | precompressed variants/ETag/Vary | medium | mitigate | Precompressed only for full GET when Accept-Encoding matches, variant-specific ETag + `Vary: Accept-Encoding`; Range always identity; SRI algorithm validated on manifest load. | closed |
| T-02-60 | Tampering | effective config/profile merge | medium | mitigate | Single resolver base + selected profile with nested overrides; bounds validated; TLS warnings preserved; deploy checks (Plan 02-18) reject weakened production limits. | closed |
| T-02-61 | Denial of Service | `src/http/hub.blood`/`sse.blood` queues/fan-out | high | mitigate | Bounded per-subscription/per-connection queues, topic/connection caps, message-size limits, serialize-before-enqueue, overflow closes slow consumers (`StreamCloseReason.Overflow`), heartbeats/timeouts configured positive; tests assert caps at boundary. | closed |
| T-02-62 | Information Disclosure | topic keys/subscriptions | high | mitigate | Typed route-derived topic keys validated by `kardio check` (Plan 02-17); no runtime wildcard/string unsubscribe bypass; handshake middleware/auth gate before open (Phase 9 adds presence/authz hooks); no ambient server handle. | closed |
| T-02-63 | Tampering | SSE framing (`event`/`id`/`data`) | medium | mitigate | Use `http.SseWriter`/`sse_event` framing; strip/escape line breaks and control chars; enforce UTF-8/message-size limits; metadata validated; tests cover injection strings. | closed |
| T-02-64 | Tampering | multi-shard Hub/SseHub adapter keys/wakeups | medium | mitigate | Registry keys include shard id + connection identity; single shareable Hub registry; adapter honors claim_reactor/drain_pending contract; no single-reactor SseHub.Memory across shards; tests cover multi-shard key isolation. | closed |
| T-02-65 | Denial of Service | idle SSE connections/workers & drain hang | high | mitigate | Handler returns descriptor; stream lifecycle handled by reactor/Hub adapter outside request workers; drain stops new subscriptions, sends close event, force-closes at deadline; no worker held; deterministic tests. | closed |
| T-02-66 | Tampering | stream route lowering/topic validation | medium | mitigate | `RouteKind.Sse` and topic constructors generated from declarations; handler contract read once from action file; no runtime parser; template drift tests. | closed |
| T-02-67 | Tampering | channel module resolution/contract checks | high | mitigate | Resolution only from `app/channels/<handler>.blood`; missing/invalid State/events/lifecycle emits stable error diagnostics; legacy inline channel declarations remain errors; no silent contract fallback. | closed |
| T-02-68 | Spoofing | realtime model-spec gate | high | mitigate | Realtime mode requires companion `tests/channels/<name>_model_tests.blood`; check verifies type binding to actual State/ClientEvent/ServerEvent via symbol metadata (not just file presence); basic mode explicit; exit 1 on violation. | closed |
| T-02-69 | Tampering | channel generator writes/paths | medium | mitigate | Validated identifier → snake path under `app/channels`/`tests/channels`; `safe_join`/atomic writes; manifest/user-edit protection with `--force`; no second route signature. | closed |
| T-02-70 | Information Disclosure | channel error close codes/messages | medium | mitigate | Stable close-code mapping (1008/4400/1011) and typed error events without stack traces/secrets; lifecycle fails mapped consistently (runtime implementation Plan 02-16). | closed |
| T-02-71 | Denial of Service | test discovery/widening | low | mitigate | Bounded deterministic file walk/sorted outputs; widening is conservative and tested; no network/ports. | closed |
| T-02-72 | Spoofing | WebSocket handshake in `src/http/exchange.blood`/`realtime.blood` | high | mitigate | Require GET/HTTP1.1 Upgrade/Connection/version 13/canonical key via pkg/http helpers; Host/Origin/trusted-proxy + middleware chain before 101; reject with HTTP status/problem and no upgrade; TLS proxy boundary documented. | closed |
| T-02-73 | Tampering / DoS | frame codecs/limits in `realtime.blood` | high | mitigate | `http.ws_decode_frame` + client masking/fragment/control/UTF-8/close-code validation; frame/message caps (at-cap accepted, +1 rejected); bounded outbound queue/heartbeat/slow-consumer close; pong/ping handling; protocol errors map to close codes. | closed |
| T-02-74 | Denial of Service | idle connections/worker pool | high | mitigate | Dedicated Poll-based multiplexer outside request worker pool; idle connections hold no worker; short lifecycle calls dispatched via bounded workers; connection/job caps; drain force-close deadline. | closed |
| T-02-75 | Tampering | disconnect cancellation/scope cleanup | high | mitigate | Per-connection CancelSource in RequestScopes keyed with shard id; peer close/protocol/overflow/drain cancels scope/children/needs; queued events skipped; disconnect receives final state; cleanup idempotent and removes subscriptions/entries. | closed |
| T-02-76 | Information Disclosure | close frames/error events | medium | mitigate | Stable close codes (1008/4400/1011) and typed error events without stack traces/secrets; sanitized error payloads; no ambient writer/ephemeral internal messages exposed. | closed |
| T-02-77 | Spoofing | direct-dev/TLS upgrade support | medium | mitigate | Do not claim/allow TLS detached upgrade in 0.0.24; document TLS terminates at proxy; handshake rejects/does not silently upgrade over TLS direct-dev. | closed |
| T-02-78 | Tampering | `src/cli/checks.blood` rule bypass | high | mitigate | Deterministic source checks cover duplicates/patterns/middleware/channel/realtime/health/topics/shareability; no silent legacy acceptance; stable codes/contracts/hints; tests cover each violation and patch verification via diff.apply_unified. | closed |
| T-02-79 | Tampering | generated file drift/user edits | medium | mitigate | Manifest hash checks unchanged; lowering refresh never overwrites user-edited generated/channel/middleware/routes files; built-in health duplicates rejected; patches only when verified. | closed |
| T-02-80 | Spoofing | `map`/`routes`/`sync` output accuracy | medium | mitigate | All contract metadata derived from handler/channel modules/analysis once; strict schema mirror tests (`map.schema.json` unchanged); deterministic ordering; sync preserves bytes outside GENERATED markers. | closed |
| T-02-81 | Denial of Service | analysis/check scanning cost | low | mitigate | Bounded file walk (skips hidden/symlinks), linear parsers without unchecked indexing, no network/ports; sorted outputs bounded by project size. | closed |
| T-02-82 | Information Disclosure | diagnostics/diffs containing secrets | medium | mitigate | Diagnostics include source locations/code snippets only as existing CLI does (no secret values/config secrets echoed); summaries never dump env; contract arrays controlled. | closed |
| T-02-83 | Tampering / Transparency | `src/cli/checks.blood` deploy policy | high | mitigate | Fail closed with severity error/exit 1 for insecure prod secrets/cookies/CSP/CSRF/crypto-layer/TLS/CORS/hosts/proxies/limits; effective prod profile resolved including nested overrides; no warning downgrade; tests cover positive/negative boundaries and configured vs pristine prod. | closed |
| T-02-84 | Information Disclosure | deploy diagnostics/hints/patches vs secrets | high | mitigate | Never echo resolved secret values/placeholders from env/file; diagnostics report key names/codes only; patches insert reference syntax (`env:`/`file:`) or safe defaults, never literal secret values; a patch is omitted when its diff would repeat a literal secret; startup bootstrap (Plan 02-19) fails closed in prod and dev ephemeral key only emits a non-secret warning; `Crypto.Memory` is rejected for prod with `crypto_memory_in_prod`. | closed |
| T-02-85 | Tampering | `kardio.toml` patch builder | medium | mitigate | Use existing toml helpers + `make_verified_patch`; apply diff in memory with `diff.apply_unified` equality check before attaching; scoped edits only; recheck test clears diagnostic. | closed |
| T-02-86 | Spoofing | `check --deploy` flag wiring / profile selection | medium | mitigate | Parse `--deploy` only for check (usage error otherwise); deploy always evaluates `[profiles.prod]` over base; normal check unchanged warnings exit 0; args/contract tests cover. | closed |
| T-02-87 | Denial of Service | config parsing/CIDR/limit checks | low | mitigate | Bounded parsing of config arrays/CIDRs/numbers; overflow-safe numeric comparisons; deterministic diagnostics. | closed |
| T-02-88 | Tampering | generated file overwrite/hand edits (`codegen.blood`/`diagnostics.blood`) | high | mitigate | Manifest SHA-256 checks; user-edited generated files produce `kardio::generated::user_edited` and are never overwritten; atomic writes; user-owned startup/middleware excluded from manifest; generator-owned `app/channels/*` and `tests/channels/*` from `gen channel` are manifest-tracked per Plan 02-15 (refuse overwrite without `--force`); tests cover refusal. | closed |
| T-02-89 | Spoofing | `[server] runtime = custom` opt-out/bypass | medium | mitigate | Custom mode validates user entry/Startup contract and still runs route/security checks; generated mode requires generated server; no silent fallback; tests cover invalid custom config. | closed |
| T-02-90 | Tampering | deprecation registry bypass/exit semantics | medium | mitigate | Deprecated usage emits warning exit 0 with replacement/removal; removed/beyond-removal emits error exit 1 with hint + verified patch; scanner deterministic; JSON warnings retained; tests cover both transitions. | closed |
| T-02-91 | Information Disclosure | generated server/config secrets + Startup contract | high | mitigate | Generated server contains no secrets; startup-only `src/http/bootstrap.blood` resolves `[security] secret_refs` via injected `std.sys.Env`/`std.sys.Fs` once into `Crypto.Live` key material; dev auto-generates an ephemeral key with a warning (key never logged), prod fails closed on missing/unresolved/placeholder/literal refs; no `std.sys.Env` in worker layers; templates contain only `env:`/`file:` reference syntax; prod/dev provide `Crypto.Live` only and reject `crypto = "memory"` fail-closed (test profile uses `Crypto.Memory`). | closed |
| T-02-92 | Tampering | generated http_helpers/startup contract versions | medium | mitigate | Version/generated markers checked by `kardio check`; stale markers warn without overwrite; template drift tests keep embedded mirrors exact; helpers use same pipeline (no test-only bypasses). | closed |
| T-02-93 | Denial of Service | scaffold file counts/scan cost | low | mitigate | Bounded deterministic template rendering/file walks; hidden marker files skipped by walkers; no network/ports. | closed |
| T-02-94 | Tampering | workspace copy/path/lock resolution (`src/cli/workspace_tests.blood`) | high | mitigate | Copy real package directory (no symlinks), validate member paths inside temp root, generate root lock via `blood pkg lock` pinned v0.0.24; never hand-edit hashes; clean temp dirs via `TempDir.close_quiet`. | closed |
| T-02-95 | Denial of Service | acceptance subprocesses/network/ports | medium | mitigate | No Docker/ports/network in automated tests; memory layers/fixed clock; bounded temp fixtures; `ToolRunner.Fake` where compiler not needed; explicit failures on non-zero/refused/failed exits. | closed |
| T-02-96 | Spoofing / Transparency | acceptance gate correctness | high | mitigate | Fail tests on non-zero exit, missing lint `count:0`, failed/refused tests, missing mapped test files, schema-invalid output, template drift; no silent skip/defaults; manual-only rows documented explicitly with commands. | closed |
| T-02-97 | Information Disclosure | fixture templates/docs | medium | mitigate | No literal secrets in fixture config/templates (env:/file:/test fixed keys only); docs/templates status labels remain honest; mirrors byte-identical. | closed |
| T-02-98 | Tampering | package legitimacy in generated app deps | high | mitigate | Generated app `kardio`/`verify` deps are first-party workspace/locked v0.0.24 packages; no new external registries; workspace fixture lock committed/verified. | closed |
| T-02-99 | Tampering | session rotate-then-revoke leaving old ID valid (`src/http/session.blood`) | critical | mitigate | Revoked branches invalidate both `draft.session_id` and `draft.old_id` (memory entry removal; cookie jti denials); regression tests `session_tests.blood:908,936`. | closed |
| T-02-100 | Tampering | pending revoke lost on 5xx/Abort; full cookie denylist fail-open (`src/http/session.blood`) | high | mitigate | Revoke applied through `finish()` on 5xx (clear-cookie attached) and Abort (server-side); `cookie_deny` total with deterministic earliest-expiry eviction; tests `session_tests.blood:1038,1061,1190,1248`. | closed |
| T-02-101 | Tampering | live WebSocket flush drops partial sends, WouldBlock fatal (`src/http/realtime.blood`) | high | mitigate | `rt_io_flush` offset loop advances only by returned byte count; Blocked = wait-for-writable; unsent implies want_write; test `realtime_tests.blood:1258`. | closed |
| T-02-102 | Tampering | poller fd leaks / stale write-interest (`src/http/realtime.blood`) | high | mitigate | `rt_poll_reconcile` deregisters unwanted fds, modifies on interest change, registers new; fd-reuse test `realtime_tests.blood:1362`. | closed |
| T-02-103 | Information Disclosure | generated channel disconnect skipped after fatal `handle_event` (`src/cli/lower.blood`) | medium | mitigate | Clone-before-move + `state_put` restore in every event catch arm; disconnect receives final state exactly once; test `lower_tests.blood:121`. | closed |
| T-02-104 | Information Disclosure | health details token unwired in generated runtime (`src/cli/templates.blood`, `src/http/health.blood`) | high | mitigate | Token resolved (env:/file:) after `Startup.configure`, provided as `Health.Custom`; constant-time compare via `health_token_matches`; tests `health_tests.blood:583-610`, `templates_tests.blood:389`. | closed |
| T-02-105 | Spoofing | `Http.run` shadowing app Health layer (`src/http/runtime.blood`) | medium | mitigate | `Http.run` needs `Health` with no internal `Health.Memory` provide; generated server provides `Health.Custom`; ordering test `health_tests.blood:664-726`. | closed |
| T-02-106 | Tampering | group-root trailing-slash parse/check divergence (`src/cli/parse.blood`) | medium | mitigate | Single canonical normalization (group root strips to prefix; single trailing `/` stripped) consumed by checks/lowering; tests `parse_tests.blood`. | closed |
| T-02-107 | Tampering | cross-kind effective-GET duplicate routes pass check (`src/cli/checks.blood`) | high | mitigate | Duplicate keys by effective method (channel/stream as GET; HEAD folds to GET) in one shared seen set; tests `checks_phase2_tests.blood:249,273,295`. | closed |
| T-02-108 | Spoofing | SSE stream key collisions across shards (`src/http/sse.blood`, `src/http/exchange.blood`) | critical | mitigate | `SseStreamKey` includes `shard_id` at stage/activate/close; tests `sse_tests.blood:405,610`. | closed |
| T-02-109 | Denial of Service | SSE replacement clearing new subscriptions; staged descriptor leak (`src/http/sse.blood`) | medium | mitigate | Replacement ordering fixed; staged descriptors discarded on failure/abort and capped (`SSE_MAX_STAGED=1024`); test `sse_tests.blood:530`. | closed |
| T-02-110 | Denial of Service | zero limits passed literally as caps/timeouts (`src/http/limits.blood`, `src/cli/project.blood`) | high | mitigate | Cap 0 translated to unbounded per layer; buffer/spool rules single-sourced (`spool_cap`); zero timeouts rejected by name at parse; tests `limits_tests.blood:483-532,664`. | closed |
| T-02-111 | Denial of Service | explicit buffer plan discarding `body_buffer_bytes` (`src/http/limits.blood`) | high | mitigate | Buffer plan cap = `plan_cap_option(max_body, body_buffer_bytes)`; test `limits_tests.blood:598`. | closed |
| T-02-112 | Tampering | worker spool cross-shard path collisions (`src/http/exchange.blood`) | high | mitigate | Process-unique Crypto-seeded token in shard slot for shard-less layers; own-file cleanup via in-flight token map; tests `upload_tests.blood:827,873`. | closed |
| T-02-113 | Information Disclosure | live-socket manual smoke evidence (02-07 T1) | low | accept | Loopback/`/tmp`-Unix only manual smoke recorded verbatim in `02-30-SUMMARY.md` (bind/reuseport/Unix/PoolTasks/drain); hermetic default prelude stays socket-free per AGENTS.md. Post-execution fix `e547a6d` additionally proved live ready-503 flip during drain. | closed |
| T-02-SC | Tampering | Blood package dependency installs (`http`, `toml`, `diff`, `verify`) | high | mitigate | Package legitimacy audit in RESEARCH.md approves first-party `.Blood` packages only, pinned to v0.0.24 commit `41b020de0f8213cccfbd1d538d937ca0eb4b9c1a`; no `[ASSUMED]`/`[SUS]` external installs. No dependency files changed by gap plans 02-21..02-30 or fix `e547a6d`. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-02-01 | T-02-113 | Live OS socket behavior (bind/SO_REUSEPORT/Unix/PoolTasks/drain) is verified by recorded manual smoke only; the hermetic default prelude must stay socket-free (AGENTS.md), so no automated socket test exists. Evidence: `02-30-SUMMARY.md` live-smoke section + post-fix addendum (`e547a6d` ready-503 live proof). | project owner (checkpoint direction 2026-12-27) | 2026-12-27 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-27 | 99 | 99 | 0 | gsd-secure-phase |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-27

## Security Audit 2026-12-27

| Metric | Count |
|---|---|
| Threats found | 114 |
| Closed | 114 |
| Open | 0 |
