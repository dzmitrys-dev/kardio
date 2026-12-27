---
phase: 02-http-routing-and-channels
plan: 11
subsystem: http
tags: [session, session-store, csrf, cookies, flash, security, explicit-handle, shareable-service, pkg-http, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 02-05
    provides: "kardio.Request/Response/HttpOutcome, Routes/RouteSpec, HttpExchange, Http.Memory, RouteLimits lowering and typed extractors"
  - phase: 02-http-routing-and-channels
    plan: 02-06
    provides: "kardio.Crypto shareable service (random_token/random_bytes, hmac_sign/hmac_verify, seal/open, ct_equal) and Crypto.Memory test layer"
  - phase: 02-http-routing-and-channels
    plan: 02-07
    provides: "Http.run/HttpExchange.Shard/HttpWorkerHandler runtime wiring and request dispatch"
  - phase: 02-http-routing-and-channels
    plan: 02-09
    provides: "SecuritySettings/Security service, security headers, Host/Origin allowlists, built-in pipeline order with SessionCsrf slot"
provides:
  - "kardio.SessionStore shareable service with default deterministic SessionStore.Memory and explicit opt-in SessionStore.Cookie signed-cookie store"
  - "kardio.Session explicit request handle (get/set/delete/has/flash_set/flash_consume/rotate/revoke/bind_subject/csrf_token) bound to the request boundary; no ambient session/flash/CSRF state"
  - "Secure session cookies (opaque CSPRNG >=128-bit ids, HMAC-signed server cookie / AES-256-GCM sealed cookie payload), HttpOnly/Secure/SameSite/Path/__Host- flags, lazy anonymous creation, response-boundary Set-Cookie commit, rotation/revocation/revoke_all, injected-clock expiry/idle boundaries"
  - "Per-session CSPRNG CSRF token (rotated with Session.rotate) and csrf_middleware SessionCsrf stage: X-CSRF-Token or _csrf form/multipart field plus Origin/Sec-Fetch-Site policy on unsafe session-cookie requests; 403 problem+json stable codes and safe/stateless/bearer exemptions"
  - "Http.Memory per-client cookie jar + Http.client(host, https) handle sharing session state across calls; extract_session lowering and SessionStore layer needs in generated Routes"
affects: [02-13, 02-17, 02-19, 02-20]

actuals:
  tokens: 55999
  tasks: 3
  commits: 3
  plan_head_before: 4a45e0523aef784012ebbe2735130ffb9da48ed3
  plan_head_after: f5af43850e3d5fca904a811a5804db841018a063

tech-stack:
  added: []
  patterns:
    - "Explicit request-scoped session handle: exchange opens SessionStore.open_request(kreq), binds the Copy handle to Request, generated extract_session(req) yields it to session: kardio.Session handlers; no ambient current-session global"
    - "Response-boundary cookie commit: session_apply_boundary commits Set-Cookie via SessionStore.finish only for Reply status < 500 (success, redirects, 4xx); 5xx/Abort and CSRF failures close the draft without save/rotation"
    - "SessionStore.Memory: layer-local Mutex state, sessions keyed by opaque CSPRNG id, cookie carries id + base64url HMAC tag verified constant-time via kardio.Crypto; injected std.sys.Clock expiry/idle; lazy draft creation; caps (keys/values/entries/total/stored/drafts)"
    - "SessionStore.Cookie: AES-256-GCM Crypto.seal/open with active key id + versioned AAD, base64url cookie value, JSON payload inside ciphertext, bounded header/plain/data caps, denied-jti denylist for rotation/revoke, per-subject epoch for revoke_all"
    - "Cookie policy from Security service: __Host-kardio_session when Secure else kardio_session; HttpOnly always; Secure from cookie_secure; SameSite Lax default (configurable strict/none, none-without-Secure fails closed to Lax); Path=/"
    - "CSRF: 16-byte random_token (22-char url-safe base64 >128 bits) stored in session, constant-time ct_equal verify, X-CSRF-Token or urlencoded/multipart _csrf bounded scan, Origin allowlist or Sec-Fetch-Site same-origin (same-site opt-in), stable codes csrf_missing/csrf_token_invalid/csrf_origin_missing/csrf_cross_site/invalid_origin"
    - "Http.Memory per-client cookie jar: Vec<MemoryCookie> keyed by client id, default client localhost/https=true, explicit Http.client(host, https) for scheme policy, explicit Cookie header wins over jar"

key-files:
  created:
    - src/http/session.blood
    - src/http/session_tests.blood
    - src/http/csrf_tests.blood
  modified:
    - src/types.blood
    - src/http/request.blood
    - src/http/extract.blood
    - src/http/exchange.blood
    - src/http/memory.blood
    - src/http/middleware.blood
    - src/http/security.blood
    - src/http/crypto.blood
    - src/http/runtime.blood
    - src/cli/analysis.blood
    - src/cli/lower.blood
    - src/cli/parse_tests.blood
    - src/http/extract_tests.blood
    - src/http/health_tests.blood
    - src/http/middleware_tests.blood
    - src/http/negotiation_tests.blood
    - src/http/runtime_host_tests.blood
    - src/http/runtime_tests.blood
    - src/http/scope_host_tests.blood
    - src/http/security_tests.blood
    - src/http/telemetry_tests.blood

key-decisions:
  - "SessionStore is a shareable service defaulting to SessionStore.Memory; SessionStore.Cookie is explicit opt-in via provide and uses Crypto.seal/open (AES-256-GCM) with active key id and AAD 'kardio.session.cookie.v1', never plaintext values in cookies"
  - "Session is a Copy opaque handle id into SessionStore layer state; exchange binds it onto Request (Request.with_session / Request.session) so extract_session(req) needs no service and no ambient state; Session methods require needs { kardio.SessionStore } on the handler"
  - "SessionStore.finish commits at the response boundary for non-5xx replies (success, redirects, 4xx), returning the formatted Set-Cookie header; 5xx replies, Abort and CSRF failures close the draft with no cookie; failed CSRF attempts never rotate token/session"
  - "Cookie names: __Host-kardio_session when Secure (cookie_secure true, default) else kardio_session; HttpOnly always, Path=/, SameSite Lax default; same_site strict/none configurable, SameSite=None without Secure downgrades to Lax"
  - "Memory store cookie carries opaque CSPRNG session id + base64url HMAC-SHA256 tag verified constant-time; tampered/unknown/expired cookies are ignored without creating a session"
  - "Expiry boundary: expired when now >= expires_ns or now - last_seen >= idle_ns (now >= last_seen); defaults TTL 24h, idle 2h; injected std.sys.Clock.Test proves exact boundaries"
  - "Rotation replaces the session id/jti, removes the old Memory entry or denies the old jti in Cookie store, clears the CSRF token, and preserves session data/expiry; revoke clears the cookie with Max-Age=0 and invalidates the session; revoke_all removes matching Memory sessions or advances the Cookie store subject epoch"
  - "Cookie store bounds: header value <= 4096, plaintext <= 2048, data+flash <= 1024 bytes, denied-jti list <= 1024 (fail closed when full), header/plain/data caps enforced on both read and write"
  - "CSRF token is 16 CSPRNG bytes (>=128 bits) lazy-created with the session; csrf_token is stable across requests, cleared on rotate, compared via Crypto.ct_equal with bounded supplied input; never logged/echoed"
  - "CSRF gate applies only to unsafe methods on valid session-cookie requests (SessionStore.is_loaded); safe methods, bearer-token requests, stateless requests without a valid session cookie and csrf='off' are exempt; Host/Origin baseline remains in Exchange.check_head"
  - "CSRF Origin/Sec-Fetch-Site rule: Origin present must match allowlist (invalid_origin); Origin absent requires Sec-Fetch-Site same-origin (same-site only when csrf_allow_same_site), otherwise csrf_origin_missing; cross-site/same-site default rejects csrf_cross_site"
  - "CSRF middleware runs once per request/handshake in exchange_dispatch_with_session before run_builtin_pipeline user middleware/handler; never per socket event; worker and inline paths share the same session/CSRF boundary"
  - "Http.Memory default client models https on localhost so Secure session cookies round-trip; Http.client(host, https) models plaintext hosts whose jar withholds Secure cookies; explicit Cookie header wins over the jar"
  - "Crypto gains active_key_id() -> Option<str> so session layers select the configured active key id without exposing key material or hardcoding test key ids"
  - "Lowering emits needs { kardio.SessionStore } on route_N_dispatch and the Routes layer only when a handler declares a kardio.Session parameter; templates for non-session handlers are unchanged"

patterns-established:
  - "Boundary-owned explicit handles (Session) plus total functional helpers (session_apply_boundary, csrf_gate_request) instead of ambient request context"
  - "Shareable layer state via std.sync.Mutex with bounded Vec tables; deterministic order and caps; expired pruning on open/cleanup"
  - "Cookie store revocation via bounded jti denylist and subject epochs embedded in the sealed payload"
  - "Stable CSRF problem codes returned via problem_response_for_mapping (hidden detail in test/prod, code retained)"

requirements-completed: [HTTP-09]

coverage:
  - id: D1
    description: "kardio.SessionStore shareable service with deterministic SessionStore.Memory and explicit opt-in encrypted SessionStore.Cookie; explicit session: kardio.Session parameter extraction; csrf_token service; Secure cookie flags and lazy anonymous sessions"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/session_tests.blood#session lazy anonymous reads set no cookie and writes create secure cookie"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session cookie flags honor configured secure and same-site policy"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session tampered cookie is ignored without creating or setting a session"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#signed cookie store round trips encrypted session and flash with same contract"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#signed cookie store rejects tampered expired oversized and wrong key cookies"
        status: pass
      - kind: unit
        ref: "src/cli/parse_tests.blood#lower_routes extracts kardio Session parameter and propagates SessionStore needs"
        status: pass
    human_judgment: false
  - id: D2
    description: "Session lifecycle: response-boundary Set-Cookie commit rules, rotation/revocation/revoke_all invalidation, exact injected-clock expiry/idle boundaries, bounded caps, shareable concurrent safety"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/session_tests.blood#session rotation replaces id invalidates old cookie and keeps data"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session revoke clears the cookie and invalidates the session"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session revoke all subjects invalidates every session for that subject"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session absolute expiry boundary is exact under the injected clock"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session idle timeout boundary is exact under the injected clock"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session commit boundary commits redirects and 4xx but never 5xx errors"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session http memory cookie jar is shared per client and respects scheme policy"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session empty values round trip and caps reject invalid writes"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session store is shareable and rotation invalidates a concurrent stale draft"
        status: pass
    human_judgment: false
  - id: D3
    description: "Read-once flash values stored in the session, session-isolated, bounded, committed at the response boundary; Memory/Cookie layer parity and signed-cookie rotation/revocation"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/session_tests.blood#session flash values are read once and committed at the response boundary"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session flash is session isolated ordered and supports empty values"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#session flash caps are bounded and read once at the store level"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#signed cookie store rotation changes ciphertext and invalidates the old cookie"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#signed cookie store revoke clears cookie and revoke all advances subject epoch"
        status: pass
      - kind: unit
        ref: "src/http/session_tests.blood#memory and signed cookie session stores satisfy the same handler contract"
        status: pass
    human_judgment: false
  - id: D4
    description: "CSRF per-session token + Origin/Sec-Fetch-Site middleware: header/form/multipart acceptance, missing/wrong/wrong-length rejection before handler with stable codes, safe/stateless/bearer exemptions, rotation, handshake-once, no echo/log"
    requirement: "HTTP-09"
    verification:
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf token header and form fields accepted on unsafe session requests"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf missing wrong and wrong-length tokens are rejected before handler without echo"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf exemptions safe methods stateless routes and bearer tokens"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf origin and sec-fetch-site policy enforced on session requests"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf token rotates with session is distinct per session and never echoed or logged"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf applies once at handshake and constant-time compare handles unequal lengths"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf token lazily creates the session on first token request and is stable"
        status: pass
      - kind: unit
        ref: "src/http/csrf_tests.blood#csrf mode off disables token and fetch metadata checks"
        status: pass
    human_judgment: false
  - id: D5
    description: "Full repository gate on Blood 0.0.24: targeted session/CSRF suites, full blood test suite, blood check and blood lint all green"
    requirement: "HTTP-09"
    verification:
      - kind: other
        ref: "blood test --json src/http/csrf_tests.blood src/http/session_tests.blood -> 28 passed, 0 failed; blood test --json -> 394 passed, 0 failed, 0 skipped, 0 refused; blood check -> ok: check; blood lint --json -> count 0"
        status: pass
    human_judgment: false

duration: 14min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 11: Sessions, Flash, CSRF and Secure Cookie Stores Summary

**Explicit `kardio.Session`/`SessionStore` with deterministic Memory server-side sessions, opt-in AES-GCM signed-cookie store, read-once flash values, and per-session CSRF token + Origin/Sec-Fetch-Site middleware with response-boundary cookie commit**

## Performance

- **Duration:** 14 min
- **Started:** 2026-12-27T10:10:52Z
- **Completed:** 2026-12-27T10:25:15Z
- **Tasks:** 3
- **Files modified:** 24 (3 created, 21 modified)

## Accomplishments

- `src/http/session.blood` defines `kardio.SessionStore` as a shareable service (default `SessionStore.Memory`) and `kardio.Session` as a Copy explicit request handle. Session ids are opaque 128-bit CSPRNG tokens (`Crypto.random_token(16)`); the Memory cookie carries the id plus a base64url HMAC-SHA256 tag verified constant-time via `kardio.Crypto`. Cookies are `HttpOnly`, `Secure` from `[security] cookie_secure` (default true), `SameSite=Lax` default (configurable strict/none; none-without-Secure fails closed to Lax), `Path=/`, and use `__Host-` prefix when Secure. Anonymous sessions are created lazily only on first write/token request; read-only anonymous requests set no cookie.
- Exchange `exchange_dispatch_with_session` opens the session at the request boundary, binds it to `Request` (`Request.with_session`), runs `csrf_middleware`, dispatches through the built-in pipeline, and commits `Set-Cookie` at the response boundary via `session_apply_boundary`: non-5xx replies (success, redirects, 4xx) commit changed state; 5xx replies, `Abort` and CSRF failures close the draft with no cookie and no rotation. `HttpWorkerHandler` and `HttpExchange` share the same boundary. `extract_session(req)` yields the handle to `session: kardio.Session` handler parameters; lowering classifies `session` params, emits `kardio.extract_session(req)`, and adds `needs { kardio.SessionStore }` to affected route dispatch functions and the `Routes` layer.
- `SessionStore.Memory` implements `get/set/delete/has`, read-once `flash_set`/`flash_consume`, `rotate` (new id, old id invalidated, CSRF token cleared, data preserved), `revoke` (Max-Age=0 cookie clear + invalidation), `revoke_all(subject)` (removes subject sessions and drafts), `cleanup_expired`, `active_count`, and `csrf_token`/`csrf_verify`, all under layer-local `Mutex` state with key/value/entry/total/stored/draft caps and injected-clock TTL (24h) / idle (2h) boundaries (`now >= expires` / `age >= idle` exact). A stale concurrent draft cannot resurrect a rotated/revoked id.
- `SessionStore.Cookie` (explicit opt-in via `provide`) encrypts/authenticates the full session payload with `Crypto.seal`/`open` (AES-256-GCM, active key id from new `Crypto.active_key_id()`, AAD `kardio.session.cookie.v1`) and base64url-encodes it; no plaintext session values or CSRF tokens appear in the cookie. It enforces header/plain/data caps, rejects tampered/wrong-key/expired/oversized cookies, uses fresh nonce+ciphertext and a bounded denied-jti denylist on rotation/revoke, and uses per-subject epochs for `revoke_all`. Flash and the same handler contract work across both stores.
- CSRF uses a per-session 16-byte CSPRNG token (>=128 bits, 22-char token), constant-time verified (`Crypto.ct_equal` with bounded supplied token), rotated with `Session.rotate()`, never logged or echoed. `csrf_middleware` (SessionCsrf stage) runs once per request/handshake after session load and before user middleware/handler: unsafe methods on valid session-cookie requests require the token via `X-CSRF-Token` or `_csrf` (urlencoded or multipart, bounded scan) plus `Origin` allowlist or `Sec-Fetch-Site: same-origin` (same-site only with `csrf_allow_same_site`). Failures return 403 `application/problem+json` with stable codes `csrf_missing`, `csrf_token_invalid`, `csrf_origin_missing`, `csrf_cross_site`/`invalid_origin`; safe methods, bearer-token requests, stateless requests without a valid session cookie (Host/Origin baseline still applies), and `csrf = "off"` are exempt.
- `Http.Memory` now keeps per-client cookie jars in layer-local state across calls: `Http.call` uses a default client modeling `https` on `localhost` (Secure cookies round-trip), `Http.client(host, https)` creates isolated clients and models plaintext hosts whose jar withholds Secure cookies; explicit `Cookie` headers win over the jar. `TestResponse.headers_all` added. Existing HTTP test providers were updated with `SessionStore.Memory`, and `Http.run`/`runtime_start_server`/worker/exchange layers declare the new SessionStore dependency.

## Task Commits

Each task was committed atomically:

1. **Task 1: SessionStore shareable service, SessionStore.Memory, explicit kardio.Session param and cookie commit boundary** - `59ca148` (feat)
2. **Task 2: Flash read-once values and opt-in signed-cookie session store** - `d55fc80` (feat)
3. **Task 3: CSRF token + Origin/Sec-Fetch-Site middleware and exemptions** - `f5af438` (feat)

**Plan metadata:** committed separately as docs (this SUMMARY.md; STATE.md/ROADMAP.md/REQUIREMENTS.md updated via `gsd_run query`)

## Files Created/Modified

- `src/http/session.blood` — `SessionStore` service, `Session` methods, `SessionStore.Memory` and `SessionStore.Cookie` layers, cookie policy/format helpers, `session_apply_boundary`, CSRF token/gate/form/multipart parsing helpers
- `src/http/session_tests.blood` — 20 tests for lazy cookies, flags, tampering, rotation/revocation/revoke_all, exact clock TTL/idle boundaries, commit boundary rules, cookie jar/scheme policy, caps, shareability, flash read-once, signed-cookie store round-trip/tamper/expiry/oversize/wrong-key/rotation/revoke, layer swap
- `src/http/csrf_tests.blood` — 8 tests for header/form/multipart token acceptance, missing/wrong/wrong-length rejection, exemptions, Origin/Sec-Fetch-Site policy, rotation/distinct tokens, no echo/log, handshake-once, constant-time unequal lengths, lazy token creation, csrf=off
- `src/http/exchange.blood` — session boundary in `exchange_dispatch_with_session`, SessionCsrf gate before pipeline, SessionStore needs for Exchange/Shard/WorkerHandler, shared worker/inline dispatch
- `src/http/memory.blood` — `TestClient`, `Http.client`/`Http.call_client`, per-client cookie jar with Secure/scheme policy, `TestResponse.headers_all`, SessionStore need
- `src/http/extract.blood` — `extract_session(req)` explicit parameter extractor
- `src/http/middleware.blood` — `csrf_middleware` SessionCsrf stage wired to `csrf_gate_request`; pipeline comments updated
- `src/http/security.blood` — `cookie_same_site`, `csrf_allow_same_site` settings fields; CSRF comment update
- `src/http/crypto.blood` — new `active_key_id() -> Option<str>` op on `Crypto` and its Live/Memory/Memory.Seeded layers
- `src/http/request.blood` — Request carries boundary-bound `Session` (`with_session`/`session`)
- `src/types.blood` — public `Session` Copy handle type
- `src/http/runtime.blood` — SessionStore needs on `Http.run`/`runtime_start_server` for worker/exchange layers
- `src/cli/analysis.blood` — `an_param_wrapper_kind` classifies `kardio.Session` as `session`
- `src/cli/lower.blood` — session parameter extraction lowering + `needs { kardio.SessionStore }` on route dispatch and Routes layer
- `src/cli/parse_tests.blood` — lowering test for session parameter extraction and SessionStore needs
- `src/http/{extract,health,middleware,negotiation,runtime_host,runtime,scope_host,security,telemetry}_tests.blood` — `SessionStore.Memory` added to Http.Memory/HttpExchange/HttpWorkerHandler providers

## Decisions Made

- `SessionStore` is a shareable service defaulting to `SessionStore.Memory`; `SessionStore.Cookie` is explicit opt-in and uses `Crypto.seal`/`open` (AES-256-GCM) with active key id and AAD `kardio.session.cookie.v1`.
- `Session` is a Copy opaque layer handle bound to `Request` by the exchange; `extract_session` is a pure accessor and handler calls to `Session.*` require `needs { kardio.SessionStore }` — no ambient session/flash/CSRF globals.
- Cookie commit happens at the response boundary for non-5xx replies (success/redirect/4xx) and never for 5xx, `Abort`, or failed CSRF; failed CSRF attempts close the draft without rotating token/session.
- Cookie name is `__Host-kardio_session` when `Secure` (`cookie_secure` default true) else `kardio_session`; `SameSite=None` without `Secure` fails closed to `Lax`.
- Expiry boundary: `now >= expires_ns` or `now - last_seen_ns >= idle_ns`; defaults 24h TTL, 2h idle; injected `Clock.Test` proves both boundaries exactly.
- Signed-cookie store uses a bounded denied-jti list (1024, no silent eviction: fail closed when full) and per-subject epochs; header/plain/data caps 4096/2048/1024 bytes.
- CSRF is enforced only for unsafe methods on valid session-cookie requests; safe methods, bearer tokens, stateless no-session-cookie requests (Host/Origin baseline still applies) and `csrf="off"` are exempt; `Sec-Fetch-Site: same-site` only with `csrf_allow_same_site`.
- CSRF gate runs once per request/handshake in `exchange_dispatch_with_session` before user middleware/handler; never per socket event.
- `Http.Memory` default client models `https` on `localhost` so Secure session cookies round-trip; `Http.client(host, https)` models plaintext hosts and per-client isolation.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Added `Crypto.active_key_id()` and `Request` session binding**
- **Found during:** Task 1 (signing session cookies without hardcoding a key id; passing the boundary-opened handle to `extract_session`)
- **Issue:** `Crypto.hmac_sign`/`seal` require a key id, but `Crypto.Live` key ids come from startup bootstrap and cannot be hardcoded; generated/`extract_session` also needed the boundary-opened handle without ambient state.
- **Fix:** Added `active_key_id() -> Option<str>` to the `Crypto` service and all three layers (no key material exposed); added `priv session: Session` to `Request` with `Request.with_session`/`Request.session` so the exchange binds the handle and `extract_session(req)` is pure.
- **Files modified:** `src/http/crypto.blood`, `src/http/request.blood`, `src/types.blood`
- **Verification:** `blood check`; `src/http/session_tests.blood` (20 passed); full suite 394 passed; lint count 0.
- **Committed in:** `59ca148` (Task 1)

**2. [Rule 3 - Blocking] Wired SessionStore dependency through Exchange/Memory/runtime and existing HTTP test providers**
- **Found during:** Task 1 (`HttpExchange`, `HttpExchange.Shard`, `HttpWorkerHandler`, `Http.Memory` need the session boundary)
- **Issue:** Adding `SessionStore` to these layers required providers in existing test suites and runtime provider frames; generated session dispatch also needed `needs { kardio.SessionStore }` and analysis classification.
- **Fix:** Added `SessionStore` needs to runtime/worker/exchange/memory layers, added `SessionStore.Memory` to existing HTTP `provide` blocks, classified `kardio.Session` as `session` in `an_param_wrapper_kind`, and emitted extraction + layer/route needs in lowering (templates unchanged for non-session handlers).
- **Files modified:** `src/http/exchange.blood`, `src/http/memory.blood`, `src/http/runtime.blood`, `src/cli/analysis.blood`, `src/cli/lower.blood`, existing HTTP test providers (9 files)
- **Verification:** `blood check`; full `blood test --json` 394 passed/0 failed; lint count 0.
- **Committed in:** `59ca148` (Task 1)

**3. [Rule 2 - Missing Critical] Added configurable `cookie_same_site` / `csrf_allow_same_site` to `SecuritySettings`**
- **Found during:** Task 1/3 (configurable SameSite and opt-in same-site fetch metadata)
- **Issue:** `SecuritySettings` had `cookie_secure` and `csrf` but no SameSite or same-site fetch-metadata controls required by D-09/D-11; `[security]` config parsing for a same-site key is not in Plan 02-13's key list.
- **Fix:** Added defaulted fields `cookie_same_site: "lax"` and `csrf_allow_same_site: false` (all existing literals remain valid) and used them in `session_cookie_options`/`sec_fetch_site_allowed`; documented for Plan 02-13/19.
- **Files modified:** `src/http/security.blood`, `src/http/session.blood`
- **Verification:** cookie flag tests, same-site CSRF tests pass; `blood lint --json` count 0.
- **Committed in:** `59ca148`, `f5af438`

---

**Total deviations:** 3 auto-fixed (2 blocking, 1 missing critical)
**Impact on plan:** All are compile/correctness requirements for production-correct signing, explicit handle binding, configurable SameSite and CSRF fetch metadata; no scope creep beyond session/CSRF primitives.

## Issues Encountered

- Blood 0.0.24 generated static continuation function pointers (`Next.from_advance`) cannot reference functions that declare `needs { ... }` (callback capture restriction). Session lowering therefore emits `needs { kardio.SessionStore }` on `route_N_dispatch` and the `Routes` layer (compile-tested via hand-written dispatch in `session_tests.blood`/`extract_tests.blood`), but a session handler wrapped by generated middleware chains will need the general needs-propagation refactor owned by Plans 02-19/20 (pre-existing for any handler with `needs`).
- `Http.Memory` default client models `https` on `localhost` because `Secure` session cookies are the default and must round-trip in-memory; plaintext hosts are modeled with `Http.client(host, false)`.
- Blood 0.0.24 `str.push` takes a borrowed argument and `str` literals in tuple/Vec contexts require ownership; lint findings were resolved via owned parameters/`clone()` at owning call sites and `Option`-based catch arms.

## Threat Flags

None — changes stay within T-02-47..T-02-51/T-02-SC: opaque >=128-bit CSPRNG ids, constant-time HMAC/CSRF verification, encrypted signed-cookie payloads with AEAD, HttpOnly/Secure/SameSite/Path/__Host- flags, rotation/revocation/revoke_all, bounded session/flash/cookie/denylist caps with fail-closed behavior, shareable Mutex state, no secret/session values in errors or telemetry, and no new dependencies.

## Known Stubs

None in plan files.

## Documentation Notes (for Plan 02-19 `docs/IMPLEMENTATION-NOTES.md`)

- Cookie contract: `__Host-kardio_session` when `SecuritySettings.cookie_secure` is true (default) else `kardio_session`; attributes `HttpOnly`, `Secure` from `cookie_secure`, `SameSite=Lax` default (`SecuritySettings.cookie_same_site` accepts `lax`/`strict`/`none`, unknown -> Lax, `None` without Secure -> Lax), `Path=/`; clear uses `Max-Age=0` + empty value. Optional `[security] cookie_same_site` can be mapped by Plan 02-13 if desired (default `"lax"`).
- Commit boundary rule: `Set-Cookie` is committed via `SessionStore.finish` for response status `< 500` (success, redirects, 4xx); 5xx replies and `Abort` call `SessionStore.close` (no cookie); failed CSRF closes the draft with no rotation or commit.
- Session ids: 128-bit CSPRNG (`Crypto.random_token(16)`, 22 chars URL-safe base64). `SessionStore.Memory` cookie = `<id>.<base64url(HMAC-SHA256(id))>` using `Crypto.hmac_sign` with `Crypto.active_key_id()`; `SessionStore.Cookie` cookie = base64url(`Crypto.seal(active_key_id, AAD "kardio.session.cookie.v1", JSON payload)`), caps header 4096 / plain 2048 / data+flash 1024 bytes, denied-jti denylist 1024 (fail closed), subject epochs for `revoke_all`.
- Defaults: TTL 24h (`SESSION_DEFAULT_TTL_NS`), idle 2h (`SESSION_DEFAULT_IDLE_NS`), key 64 / value 1024 / 64 data entries / 16 flash entries / 16 KiB total / 4096 stored sessions / 4096 drafts.
- `SessionStore` is `default SessionStore.Memory`; `SessionStore.Cookie` is explicit opt-in via `provide`; Plan 02-19/20 prelude and generated server must provide `kardio.SessionStore.Memory` (and HTTP tests now need it wherever `Http.Memory`/`HttpExchange`/`HttpWorkerHandler` are provided).
- CSRF: header `X-CSRF-Token` or body field `_csrf` (application/x-www-form-urlencoded or multipart/form-data, scan cap 64 KiB); 403 problem codes `csrf_missing`, `csrf_token_invalid`, `csrf_origin_missing`, `csrf_cross_site`, `invalid_origin`; token is 16 CSPRNG bytes (>=128 bits); exemptions: GET/HEAD/OPTIONS/TRACE, `Authorization: Bearer <non-empty>`, requests without a valid session cookie (Host/Origin baseline remains in `check_head`), and `csrf = "off"`; `Sec-Fetch-Site: same-site` only when `SecuritySettings.csrf_allow_same_site` is true (default false).
- `Http.Memory` test policy: default client `localhost`/https=true sends `Secure` cookies; `Http.client(host, https)` creates isolated clients and plaintext clients withhold `Secure` cookies; explicit `Cookie` headers override the jar.
- `Crypto` adds `active_key_id() -> Option<str>` (active first key ring id; never key material).
- Generated lowering: `kardio.Session` params extract via `kardio.extract_session(req)`; `route_N_dispatch` and `Routes` layer get `needs { kardio.SessionStore }` when any session param exists; middleware-chain function pointers cannot carry needs (Blood 0.0.24).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02-13 can map `[security] cookie_secure`, `csrf`, and optional `cookie_same_site` into `SecuritySettings` and pass `Security.Custom(settings)` + `SessionStore.Memory` providers into `Http.run`; `Http.run`/`runtime_start_server` now declare `SessionStore` needs.
- Plan 02-17 can enforce `kardio.SessionStore` in handler `needs` for session parameters and include it in the shareable kardio services list (already named in plan); check can accept `SessionStore.Cookie` as explicit opt-in.
- Plans 02-19/20 must provide `kardio.SessionStore.Memory` in the generated server/test prelude (templates already name it), map the optional same-site config, and solve general handler-`needs` propagation through generated middleware chains (fn-pointer callback restriction).
- Plan 02-15 multipart parser can replace the bounded `_csrf` multipart scan; the current scan is cold-path bounded and tested.
- `docs/IMPLEMENTATION-NOTES.md` was not edited by this plan (same-wave ownership); the Documentation Notes above are ready for Plan 02-19.

## Verification Evidence

- `blood test --json src/http/csrf_tests.blood src/http/session_tests.blood` -> `ok: true`, picked 28, passed 28, failed 0, skipped 0, refused 0
- `blood test --json` -> `ok: true`, picked 394, passed 394, failed 0, skipped 0, refused 0
- `blood check` -> `ok: check`
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0}`

## Self-Check: PASSED

- Key files exist: `src/http/session.blood`, `src/http/session_tests.blood`, `src/http/csrf_tests.blood`, `src/http/exchange.blood`, `src/http/memory.blood`, `src/http/extract.blood`, `src/http/middleware.blood`, `src/http/security.blood`, `src/http/crypto.blood`, `src/http/request.blood`, `src/types.blood`, `src/http/runtime.blood`, `src/cli/lower.blood`, `src/cli/analysis.blood`, `src/cli/parse_tests.blood`
- Task commits verified ancestors of HEAD: `59ca148`, `d55fc80`, `f5af438` (3 commits measured from ledger `4a45e05..f5af438`)
- Re-ran plan verification: targeted 28 passed/0 failed; full 394 passed/0 failed/0 refused; check ok; lint count 0
