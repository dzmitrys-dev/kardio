---
gsd_state_version: "1.0"
milestone: v0.4.1
current_phase: "03.1"
current_phase_name: Local Development
status: executing
stopped_at: Phases 2.1 and 2.2 closed 2026-12-31 (PASS_WITH_DISCLOSED_DEBT, owner-approved)
last_updated: "2026-12-31T08:30:00.000Z"
last_activity: 2026-12-31
last_activity_desc: "Phases 2.1 and 2.2 closed: full verify list green on HEAD 1dea38d (blood test 814/814 incl. live PostgreSQL lane); blockers (workspace_tests, home-page text, PG lane) fixed/verified, demo stamp and first v0.1.0 cut remain disclosed debt (owner-approved)"
state_head: 1dea38d
progress:
  total_phases: 19
  completed_phases: 5
  total_plans: 84
  completed_plans: 84
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-12-27)

**Core value:** A developer or coding agent can scaffold, check, test, and ship a full-stack Blood web app through one canonical layout and a stable machine-readable CLI, with every effect and failure declared in the function signature.
**Current focus:** Phase 3.1 — Local Development

## Current Position

Phases 2.1 and 2.2 closed 2026-12-31 (PASS_WITH_DISCLOSED_DEBT, owner-approved).
Phase: 3.1 — Local Development — next
Status: Phases 1, 2, 2.1, 2.2, 3 complete; 814 tests passed (incl. live PostgreSQL lane), check ok, lint 0, full verify list green on HEAD 1dea38d
Last activity: 2026-12-31 — Phases 2.1/2.2 closed: verify list (15 items) green; PG lane 814/814; smoke-new-app with empty HOME green; disclosed debt: demo `kardio_version` stamp empty, first `v0.1.0` cut deferred (owner decision)

Progress: [███░░░░░░░] 26%

## Performance Metrics

**Velocity:**
- Total plans completed: 63
- Average duration: 0 min
- Total execution time: 0.0 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 01 | 7 | - | - |
| 2 | 30 | - | - |
| 2.1 | 8 | - | - |
| 03 | 22 | - | - |

**Recent Trend:**
- Last 5 plans: -
- Trend: Stable

*Updated after each plan completion*
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 02 P01 | 7min | 3 tasks | 17 files |
| Phase 02 P02 | 9min | 3 tasks | 14 files |
| Phase 02 P03 | 18min | 3 tasks | 19 files |
| Phase 02 P06 | 13 min | 3 tasks | 8 files |
| Phase 02 P04 | 4 min | 3 tasks | 8 files |
| Phase 02 P05 | 22min | 3 tasks | 21 files |
| Phase 02 P07 | 53 min | 3 tasks | 7 files |
| Phase 02 P08 | 15 min | 3 tasks | 21 files |
| Phase 02 P09 | 36 min | 3 tasks | 24 files |
| Phase 02 P10 | 10 min | 2 tasks | 13 files |
| Phase 02 P12 | 14 min | 2 tasks | 15 files |
| Phase 02 P11 | 14min | 3 tasks | 24 files |
| Phase 02 P13 | 20min | 3 tasks | 18 files |
| Phase 02 P15 | 25min | 3 tasks | 28 files |
| Phase 02 P14 | 13min | 3 tasks | 23 files |
| Phase 02 P16 | 26min | 3 tasks | 24 files |
| Phase 02 P17 | 19min | 3 tasks | 16 files |
| Phase 02 P18 | 32 min | 3 tasks | 17 files |
| Phase 02 P19 | 41 min | 3 tasks | 30 files |
| Phase 02 P20 | 45 min | 3 tasks | 73 files |
| Phase 02 P21 | 8 min | 3 tasks | 2 files |
| Phase 02 P22 | 4 min | 3 tasks | 2 files |
| Phase 02 P23 | 6 min | 2 tasks | 4 files |
| Phase 02 P24 | 8 min | 3 tasks | 9 files |
| Phase 02 P25 | 5 min | 2 tasks | 2 files |
| Phase 02 P27 | 8 min | 3 tasks | 4 files |
| Phase 02 P26 | 3 min | 2 tasks | 2 files |
| Phase 02 P28 | 6 min | 3 tasks | 8 files |
| Phase 02 P29 | 6 min | 2 tasks | 2 files |
| Phase 02 P30 | checkpointed multi-session | 3 tasks | 6 files |
| Phase 02.1 P01 | 11 min | 3 tasks | 8 files |
| Phase 02.1 P02 | 8 min | 3 tasks | 17 files |
| Phase 02.1 P03 | 15m | 3 tasks | 21 files |
| Phase 02.1 P04 | 6 min | 3 tasks | 3 files |
| Phase 02.2 P04 | 17 min | 2 tasks | 5 files |

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- Phase 0 seed: deterministic `Db.Memory` / `Queue.Inline` layers with explicit `needs`/`fails`; 6 tests pass under `blood check`, `blood test`, `blood lint`
- Ingest: no ADR-locked decisions (0 ADRs); design contract comes from `docs/SPEC.md` and `docs/CLI.md`
- App modes: fullstack is the default (`kardio new <app>`); `--mode api` generates a JSON-only app; both share core layout, effects, tests, and CLI.
- Data access: default `[db] style = "mapper"`; optional `active_record` style over `pkg/sql` with no lazy loading, callbacks, or dynamic finders; shared `kardio.Table` metadata and `kardio db`/`sql.migrate` migrations.
- Fullstack: typed Blood HTML views over `pkg/html` (no separate template DSL), fingerprinted assets, explicit forms/sessions/CSRF, typed SEO metadata, sitemap/robots, redirects, and SEO checks.
- Realtime: basic channels in Phase 2; Action Cable-style `kardio.Hub` in Phase 9 with memory and PostgreSQL `LISTEN/NOTIFY` adapters, presence/auth/backpressure, and generated browser client.
- Query layer: reuse separate Blood package `linq` over `pkg/sql` as the single typed query DSL for Phase 4 once pinned; `kardio.Table` lowers to `sql.Table`/`sql.Row`; generated wrappers delegate filters/order/joins/aggregates to `linq`; resolve `needs { kardio.Db }` vs `linq`'s `needs { sql.Db }` via bridge/wrappers; explicit preloads/joins stay Kardio-generated; no second DSL; `linq` in-memory ops are not `Db.Memory` parity. Reference: `https://github.com/dzmitrys-dev/linq-blood-lang` (`AGENTS.md`).
- Runtime (SPEC §2.6, HTTP-07/HTTP-08/RT-03, PROC-01): default one process with sharded `pkg/http` reactors (SO_REUSEPORT) + bounded `std.tasks.PoolTasks` worker pool; sync handlers in request scopes, 503 + `Retry-After` backpressure, graceful drain, first-class SSE/WebSocket; `kardio.Db`/`Queue`/`Hub` and test layers are `shareable service`s; process-per-core mode deferred to a config/flag with unchanged app API.
- Research incorporation (2026-12-26): gap analysis mapped into roadmap phases starting from Phase 2 (Phase 1 was planned before the research): DOCS-01, HTTP-09..13, CRYPTO/SEC/AUTH/AUTHZ/MAIL/NOTIF/FILE/CACHE/RATE/OBS/HEALTH, MOD/DB/AR/HUB-05/JOB-04..08/DEPLOY/API/ADMIN-08, and v2 ECO-01..05; Blood cryptography trusted via `kardio.Crypto` over `std.crypto` (TLS proxy boundary unchanged).
- [Phase 02]: SUPPORTED_BLOOD_VERSION = "0.0.24" is the single CLI constant behind the Blood-missing hint
- [Phase 02]: Observed Blood 0.0.24 blood lint --json uses numeric schema_version/counts and findings with rule/severity/message (no code field); decoded by LintReport/LintFinding/lint_report_ok
- [Phase 02]: site/src/data/status.ts had no target-version literal, so the Blood 0.0.24 bump left it unchanged
- [Phase 02]: Frozen schemas stay schema_version 1 (check/map) with existing contract.kind values and strict additionalProperties false; any new field requires a coordinated v2 bump with mirror tests and docs in the same commit
- [Phase 02]: templates/kardio.toml locks Phase 2 keys: [channels] mode=realtime, [server] runtime=generated + allowlists + [server.limits] safe defaults with zero-meaning contract, [security] crypto=live + secret_refs=[], [profiles.prod.security] secret_refs=["env:KARDIO_SECRET_KEY"], no literal secrets
- [Phase 02]: Effective profile resolution = base tables + selected [profiles.<profile>] nested overrides; one shared resolver for runtime startup, kardio check and check --deploy
- [Phase 02]: templates/kardio.toml and templates/SKILLS.md are mirrored byte-for-byte into KARDIO_TOML/SKILLS_MD with drift assertions; SPEC §4.4 locks DX-01 grammar and handler-owned signatures
- [Phase 02]: DX-01 route/channel/stream declarations resolve handler contracts from app/actions or app/channels; no signature types in routes.blood
- [Phase 02]: D-19 limits blocks resolve by group scope span and targeted method/path with outer-inner and targeted precedence; strict parse rejects invalid entries, lenient scan feeds kardio::route::invalid_limits
- [Phase 02]: Legacy inline declarations produce kardio::route::legacy_signature verified patches applied by line span; lowering skips legacy/invalid-limit routes until fixed
- [Phase 02]: CRYPTO-01: kardio.Crypto is a shareable service over std.crypto with bounded Argon2id (19 MiB,t=2,p=1), CSPRNG tokens, HMAC/HKDF, AES-GCM/ChaCha20-Poly1305 envelopes, ct_equal, SHA-2 hex, wipe and raw helpers; Crypto.Live takes startup CryptoKeyMaterial and test-only Crypto.Memory uses keys test/test-old
- [Phase 02]: CRYPTO-01: [security] secret_refs accepts only env:VAR/file:path (literal/invalid rejected with redacted kardio::config::invalid_secret_ref); resolve_secret_ref_with/resolve_secret_sources pure startup seam preserves reference order (index 0 active) and fails typed kardio::security::secret_missing
- [Phase 02]: DX-01 templates: GENERATED_ROUTES/GENERATED_ROUTES_API mirror lower_routes (GeneratedLimits, route_table) so fresh apps are check-clean; gen resource arrow markers use get_<name>(id: u64) handlers and gen channel writes app/channels/<name>.blood modules.
- [Phase 02]: Gen channel establishes app/channels/<name>.blood with State/ClientEvent/ServerEvent and connect/handle_event/disconnect needs/fails plus arrow channel marker; Plan 02-15 wires kardio.ChannelOutcome and companion verify model spec.
- [Phase 02]: kardio.Request wraps a read-only pkg/http Request view for one exchange call; HttpExchange swaps and restores allow/pattern/rx so pkg/http receive-buffer reuse is preserved
- [Phase 02]: Typed Query/Headers/Cookies decode @derive(std.Json) structs from string pairs via bounded std.json.Bad-guided scalar coercion; duplicates last-wins, unknown fields ignored unless deny_unknown_fields, headers normalized snake_case
- [Phase 02]: DX-01 lowering emits GeneratedRoute summary plus a monomorphic kardio.Routes layer with deterministic 1..N ids, normalized pkg/http patterns, Reply/Sse/Upgrade kinds, RouteLimits and match-route-id extractor dispatch; HandlerSig carries ordered params
- [Phase 02]: Generated handler return mapping is Created<T> 201 JSON, Html 200 HTML, () 204, str 200 text, other typed 200 JSON; handler fails catch sanitized 500 until Plan 02-08; PKG_BLOOD temporarily unloads app/generated/routes.blood until kardio dependency lands in 02-19/02-20
- [Phase 02]: Shared WorkerBroker over one http.OffloadGate with per-shard completion lanes and linear permits carried into completions for exactly-once slot release
- [Phase 02]: RequestScopes registry keyed by shard/conn/request with bounded capacity; HttpExchange.Shard cancels on close and removes on send; broker registers scope before enqueue
- [Phase 02]: RuntimeDrain ordered idempotent lifecycle (draining flag before listener shutdown, bounded drain_ms wait, deadline scope cancel, force-close hook, handle release); signal_action maps Int/Term to drain and Hup to reload
- [Phase 02]: Unix bind targets use one reactor shard because pkg/http BoundServer.bind_unix has no SO_REUSEPORT; TCP uses one reuseport reactor per logical core
- [Phase 02]: Canonical fails mapping matches final type-name segment; prod/test problem bodies omit detail/error_type/location/hint while dev sanitizes and redacts cookie/secret markers; group errors blocks override outer→inner and lower to sanitized catch arms
- [Phase 02]: kardio.Next is a Copy handle wrapping a single advance fn(view Request, mut HttpOutcome) -> () (no closures/ambient state); lowering emits per-route/per-index static advance continuations and run_handshake_middleware for Sse/Upgrade
- [Phase 02]: Middleware fails are mapped at the chain boundary through resolved MiddlewareSig.fails catch arms (problem_for_fail) with sanitized middleware_unexpected_outcome fallback
- [Phase 02]: Security baseline: Security service with CSPRNG per-response CSP nonce, strict security headers (no overwrite, HSTS https-only), fail-closed pkg/http CORS with exact allowlists, Host/Origin allowlists per profile (400 invalid_host / 403 invalid_origin)
- [Phase 02]: Trusted proxy CIDR derivation (right-most untrusted X-Forwarded-For hop) is pure/tested; Exchange passes peer_ip=None fail-closed because pkg/http 0.0.24 exposes no peer address; built-in order request_id->host/origin/proxy->security_headers->session_csrf->rate_limit->user middleware->handler
- [Phase 02]: Telemetry in-flight request contexts live on kardio.Telemetry (put/take/peek) and are stored by every layer including Telemetry.None so X-Request-ID echo and cleanup work regardless of sink
- [Phase 02]: Inbound X-Request-ID/traceparent are trusted only via SecuritySettings.trust_inbound_ids or peer_is_trusted_proxy with peer_ip=None fail-closed in Exchange today; IDs require [A-Za-z0-9._-]{1,128} and duplicate traceparent is ignored
- [Phase 02]: Deterministic telemetry: Memory/MemoryBounded ring sinks (drop-oldest + dropped count), JSON-lines and ANSI-free pretty sinks, profile mapping test=Memory dev=Pretty prod=JsonLines, injected std.sys.Clock timestamps
- [Phase 02]: kardio.Health registry uses typed HealthCheck descriptors (no closures) with 64-check cap and duplicate replace-in-place; deterministic per-check timeouts use injected Clock sleep/now (timeout bound) instead of with_timeout because 0.0.24 native Deterministic forks run inline
- [Phase 02]: Built-in /health/live and /health/ready use reserved high route ids below http.NO_ROUTE, RouteSpec.builtin=true, inline Buffer{max_bytes:0} policy, no-store status-only bodies; details require Health.Custom token matched in constant time via X-Health-Token
- [Phase 02]: RuntimeDrain sets Health draining before admission stop/ListenerSet.shutdown_all, ListenerSet records health_observed_draining, and run_drain marks Health stopped after RuntimeState.mark_stopped
- [Phase 02]: HTTP-09 SessionStore is a shareable service defaulting to SessionStore.Memory with explicit opt-in SessionStore.Cookie AES-256-GCM sealed payloads; Session is a Copy explicit handle bound to Request by the exchange (no ambient session state)
- [Phase 02]: Session Set-Cookie commits at the response boundary only for non-5xx replies (success/redirect/4xx); 5xx/Abort and CSRF failures close the draft with no cookie or rotation
- [Phase 02]: Session cookies use __Host-kardio_session when Secure else kardio_session with HttpOnly, Secure from cookie_secure, SameSite Lax default and Path=/; expiry is now>=expires or idle age>=idle with injected Clock
- [Phase 02]: CSRF is a per-session 128-bit CSPRNG token rotated with Session.rotate, accepted via X-CSRF-Token or bounded _csrf form/multipart scan, plus Origin/Sec-Fetch-Site policy; safe/bearer/stateless/off exemptions; 403 problem+json stable codes before handler
- [Phase 02]: Effective config resolver in project.blood merges base + selected profile (nested/flat) with zero_flags and crypto live|memory validation; limits.blood exclusively maps server limits to pkg/http configs with bounded compression and route body-plan thresholds
- [Phase 02]: BodyPlan/BodyStore enforces caps and deterministic spool cleanup with base Fs-free exchange/memory layers and explicit spooling/asset layers; multipart parser enforces boundary/count/size/header/MIME/magic/filename/duplicate rules with 413/422 problem mapping
- [Phase 02]: Manifest-driven static assets use strong content-hash ETag, immutable cache, 304, Range 206/416, HEAD SizedEmpty length, full-GET-only br>zstd>gzip precompressed selection with Vary/variant ETag, SRI helper/header, SymlinkPolicy.Forbid and manifest-only lookup
- [Phase 02]: Channel contract public types live in src/types.blood with close/fatal helpers in src/http/channel.blood; auth/policy->1008, validation->4400, protocol->1002, internal->1011; connect/disconnect close, handle_event closes only when fatal
- [Phase 02]: Channel modules require app.channels.<handler> namespace, State and std.Json ClientEvent/ServerEvent enums, connect/handle_event/disconnect signatures with explicit needs/fails; checks emit .Hub contract diagnostics with stable channel codes
- [Phase 02]: Realtime [channels] mode requires tests/channels/<name>_model_tests.blood bound via pkg/verify Model/spec to channel State/ClientEvent/ServerEvent; absent mode defaults basic, generated template explicit realtime; gen channel writes manifest-tracked module+spec and arrow marker
- [Phase 02]: kardio test --changed widens for app/channels, app/middleware and app/startup.blood edits; tests/channels model specs are first-class discovered tests
- [Phase 02]: kardio.Hub is a shareable typed-topic pub/sub service; Hub.Memory keeps bounded per-subscription FIFO queues, topic/connection caps, serialize-before-enqueue, typed overflow and per-shard wake attachment
- [Phase 02]: SseFilter is a typed declarative predicate (fn pointers are not Portable in shareable service state); topic constructors/table are generated from channel/stream routes for handlers and jobs
- [Phase 02]: SSE descriptors stage in handler dispatch, activate Hub subscriptions in Exchange.on_send, clean up in on_close; HubSseHub keys connections by (shard_id, conn_id) and drain queues a typed server-draining event
- [Phase 02]: SSE-aware exchange layers isolate SseRuntime from base HttpExchange/Http.Memory providers; routes --json exposes channel/stream route_kind and topic constructor
- [Phase 02]: WebSocket upgrade handshake validates RFC 6455 headers/key/Host-Origin/TLS at Exchange (no 101 on rejection), staged by ShardSpoolingAssetsSse with DetachedConn handed to RealtimeRuntime.on_upgrade
- [Phase 02]: RealtimeRuntime is a shareable registry with Memory and Poll-driven Live layers; per-connection scopes use RequestKey.for_connection and per-job byte/limit caps outside request workers
- [Phase 02]: Generated channel lifecycle adapters decode/encode typed events, map declared fails to 1008/4400/1011 close codes, emit typed error events, and keep direct replies distinct from explicit Hub broadcasts
- [Phase 02]: Drain uses RuntimeDrainHooks for SSE and realtime: sends kardio.server_draining/reconnect, rejects upgrades, force-closes at drain_ms with 1012; TLS direct-dev WebSockets unsupported and TLS terminates at proxy
- [Phase 02]: Built-in health routes are part of ProjectGraph.routes (builtin=true, route_kind=reply, file=kardio) sorted by (path, method, handler); routes --json exposes builtin/route_kind/limits/channel lifecycle metadata while map --json stays strict schema v1.
- [Phase 02]: Phase 2 diagnostics use stable codes/contracts with verified patches (health line removal, sql.Db -> kardio.Db, legacy arrow rewrite, empty secret-ref removal) and normal check rejects literal/invalid secret_refs with redacted messages.
- [Phase 02]: Worker-reachable needs accept known kardio/std shareable services, app shareable services and plain app services with Mutex/Shared/Atomic/Channel/Semaphore layer state; Env/Process/sql.Db/unknown/non-shareable are rejected.
- [Phase 02]: kardio check --deploy forces the effective prod profile, emits fail-closed security/secrets/crypto/cookie/CSP/CSRF/TLS/allowlist/proxy/limits diagnostics with stable codes, .Tls/.Route contracts and verified patches, and preserves normal check warning exit-0/schema v1 semantics
- [Phase 02]: Deploy secret resolution mirrors startup via parse_secret_ref/resolve_secret_ref_with with live or injected env/file lookups (never echoing values); route/group limit overrides use .Route removal patches and server limits use safe maxima with template-default patches
- [Phase 02]: Plan 02-19: generated server/startup bootstrap selects Crypto.Live only for prod/dev (key-0 active; SHA-256 32-byte keys), rejects crypto=memory fail-closed, dev empty refs emits ephemeral_key_dev warning, prod fails closed with stable codes, test profile selects Crypto.Memory
- [Phase 02]: Plan 02-19: [server] runtime generated|custom parsing/checks with kardio::startup::invalid_contract/invalid_entry; startup contract_version stale literal gets verified patch; managed generated refresh covers server/http_helpers, deleted tracked files regenerate and hand-edited files refuse with generated::user_edited
- [Phase 02]: Plan 02-19: deprecation registry stores deprecated_since/deprecated_on/remove_not_before/removed_in; deprecated config/symbol usage warns exit 0, removed/past-removal errors exit 1 with hint+verified patch; stale generated markers warn without overwrite, template_version=0 errors with marker patch; unknown config keys stay accepted
- [Phase 02]: Plan 02-19: generated Http.Memory helpers (<verb>_<handler>, HelperResponse, helper_decode/text, query/header/cookie encoding, call/call_with) lowered from handler contracts; lowering fixes dispatch_advance SessionStore needs and exhaustive fails catch arms (no unreachable fallback)
- [Phase 02]: Workspace fixture uses root workspace.blood + v0.0.24 package.lock; temp-copy materializer copies real kardio package/fixture app with no symlinks
- [Phase 02]: Scaffolds include JSON create example (kardio.Json/Created 201, ValidationError 422) in both fullstack and API modes; 25/22 files
- [Phase 02]: Phase 2 acceptance gate enforces routes/map/deploy/template/schema checks and 22 requirement-to-test mappings; docs/site/recordings refreshed
- [Phase 02]: Open limitations: native Http.run build fork-capture ownership error/entry mismatch blocks socket smoke; middleware non-empty needs needs continuation redesign; std.crypto unaudited
- [Phase 02]: Pending Session.revoke is applied on 5xx (clear-cookie attached) and Abort (server-side) via SessionStore.is_revoked; non-revoked 5xx/Abort discard unchanged (02-21)
- [Phase 02]: cookie_deny is total: a full 1024-entry denylist evicts the smallest expires_ns entry (tie lowest index) instead of returning false (02-21)
- [Phase 02]: Rotation retains the first superseded id within a request; stale loaded drafts whose entry/jti vanished cannot resurrect a revoked session at finish (02-21)
- [Phase 02]: Realtime flush keeps per-connection outbound_offset: peek suffix, loop send_from from offset, WouldBlock/EINTR waits writable, only genuine errors close (02-22, CR-01)
- [Phase 02]: Poller registration identity is fd + write-interest; rt_poll_reconcile deregisters closed fds and modifies on interest change via std.sys.Poll.modify (02-22, WR-12)
- [Phase 02]: WS decoder cap 0 means unbounded (rt_cap_exceeded/rt_projected_exceeds/rt_frame_cap); positive-cap enforcement unchanged (02-22, WR-02 WS part)
- [Phase 02]: Generated handle_event adapters clone-before-move and restore state via state_put in every event catch arm (scoped to fallible channels), so fatal failures run disconnect(state) exactly once with final state (WR-05 closed)
- [Phase 02]: Http.run needs Health with no internal provide; generated server selects Health.Custom in the Http.run provide (instantiation-site binding), resolved after Startup.configure
- [Phase 02]: normalize_route_pattern rejects any // before stripping one trailing slash, so /api/ canonicalizes to /api while // and /api// stay invalid_pattern (WR-17, D-06/D-34)
- [Phase 02]: decl_join_path root branch strips prefix trailing slashes instead of appending one; grouped get / under /api joins to /api, prefix / still returns /
- [Phase 02]: Runtime kardio.normalize_route_pattern copy (src/http/routes.blood:149) left unedited per revised plan confinement; recorded in WINDOWS.md as deviation follow-up since generated RouteSpec patterns are pre-normalized by lowering
- [Phase 02]: Worker handler stages no SSE descriptor: pkg/http stream routes are Buffer-plan/inline-only (add_stream), so the shard exchange handle is the single shard-qualified staging point; worker staging with a guessed shard would reintroduce CR-03
- [Phase 02]: ConfiguredSse takes shard_id explicitly; Http.Memory.Sse passes shard 0 as its single in-memory shard identity
- [Phase 02]: No new [server.limits] key for the SSE message cap: dedicated SSE_MAX_MESSAGE_BYTES constant used; plan 02-28 owns limits.blood/to_sse_config surface
- [Phase 02]: Activate/open_descriptor check initial-frame overflow before subscribing, so a failed QueueOverflow replacement leaves the old connection untouched
- [Phase 02]: Duplicate-route check keys on effective method (CHANNEL/STREAM/HEAD -> GET) via ck_effective_route_key in src/cli/checks.blood, closing WR-10
- [Phase 02]: Zero timeouts rejected at effective-config parse; deploy-only prod parse stays lenient so check --deploy flags them with patches (02-28)
- [Phase 02]: Spool single rule: spool_cap shared by route_policy_for registration and select_body_plan dispatch; spool-zero fails boot as RouteConflict.InvalidPattern (02-28)
- [Phase 02]: Worker spool token: shard-less spooling layers pass a Crypto-seeded monotonic counter token in the spool_file_name shard slot (lazy-once seed on first draw); configured exchanges remember it in an in-flight map so on_close removes only its own file (02-29, WR-04)
- [Phase 02]: 02-07 T1 disposition: live bind/SO_REUSEPORT/Unix/PoolTasks/drain-deadline verified live by manual smoke; externally-visible /health/ready 503 flip during SIGTERM drain NOT observed (listeners close at drain start) - recorded as deviation for verifier/human follow-up, not passed (02-30 Task 3)
- [Phase 02]: Assumption-delta scan detected:true on word second (DX-01 no second copy sentence) is a false positive; no contract change, no assumption_delta_decision block (02-30)
- [Phase 02 gap closure]: All 9 verification gaps closed by plans 02-21..02-30; re-verification passed 111/111 (PASS_WITH_DISCLOSED_DEBT); security threats_open 0 (114 closed incl. gap T-02-99..113)
- [Phase 02]: Graceful drain order — readiness flips first, admitted work (broker jobs, SSE streams, realtime connections) drains up to drain_ms, only then listeners shut down; live /health/ready 503 observable during drain (fix e547a6d + WR-02 in 729c07e; supersedes the 02-30 Task 3 not-observed disposition above)
- [Phase 02]: Duplicate detection keys on normalized param-erased shape + cross-method param-slot registry; reserved health routes tested on normalized path (e26a4f6, CR-01/CR-02); spool in-flight token map deleted as dead code — dispatch cleans its own spool file (61a88c3, WR-04)
- [Phase 02.1]: Corpus home confirmed as tests/corpus/ in the main kardio package (spike item e); default blood test lane discovers it
- [Phase 02.1]: Split layout fixed for Plan 05: root workspace.blood members [".", "cli"], single root lock, entry kardio_cli.cli.main, ffi: Ffi {} in CLI manifest only
- [Phase 02.1]: No tui.printer at Blood 0.0.25; Wave 5 printed blocks build over tui.Runtime.new/render and tui.TestApp
- [Phase 02.1]: Criterion 9 budget gate measures child CPU time median (not wall clock); thresholds +1 ms / 1 MB unchanged
- [Phase 02.1]: Worker handlers peek shard 0 only (pkg/http handle carries no shard): sharded worker_offload telemetry is dropped rather than misattributed; residual in IMPLEMENTATION-NOTES
- [Phase 02.1]: Placeholder substring containment limited to distinctive tokens (change-me/changeme/change_me/placeholder); test/secret match exactly or repeated-token only
- [Phase 02.1]: New-app smoke passed against existing KARDIO_GIT_REV pin f0a31a9 (no shift this branch; shift requires a pushed commit per templates.blood, re-run smoke after shift at push)
- [Phase 02.1]: WR-15 needed no lower.blood change; static GENERATED_ROUTES template carried the str arm
- [Phase 02.1]: IN-04 classified no-break refactor: signatures unchanged, sse_tests green pre/post, no disclosure entry
- [Phase 02.1]: New-app smoke passed against existing KARDIO_GIT_REV pin; no pin shift (02.1-03)
- [Phase 02.1]: Criterion 11 closed binary: 36 proof + 1 cited strike (A-37 TOOL-01 0.0.24 pin superseded by Blood 0.0.25)
- [Phase 02.1]: Plan 05 HALTED at Task 1 checkpoint (owner stop-return-owner, not complete): branch was behind main; Phase 3 SUMMARYs were 0/6 on this branch and src/cli refs totaled 195. CLI-12 not completed; nothing moved
- [Phase 02.1]: Owner signal 2026-12-29: local main merged into phase-02.1-cli-output (Blood 0.0.26; db/migrations/drift logic from main, CLI output/questions from branch, one shared ct_detach_kardio helper, actor model stays removed); restart Plan 05 from Task 1 after all presentation verify commands pass
- [Phase 02.1]: Owner-added phase scope 2026-12-29: `schema_version` and `command` in `db validate --json` and `db diff --json`; a test comparing `--json` output with files in `schemas/`; clear `kardio db status` output instead of "drift: 1"
- [Phase 02.1]: KARDIO_GIT_REV remains main's de7d0e2 pin (never downgrade to the old pin after merge)
- [Phase 02.1]: Plan 08 complete: recordings regenerated from real binary (help.json + db.json), CLI/README/SKILLS mirror/CHANGELOG/upgrade/status docs true, two silent breaks disclosed, Phase Gate evidence appended without verdict; presentation/record/site/smoke/budget/full-test green
- [Phase 02.1]: Plan 07 complete (CLI-15/17): inline pkg/tui new dialog missing-only asks, equal-command echo, cancel Esc/Ctrl-C exit 2 no writes plain line; star hint marker-first once per user stderr; pty proof exit 2/terminal sane; new_dialog_tests 6 + star_hint_tests 5 passed
- [Phase 02.1]: Plan 06 complete (CLI-13/14): Facts/Mode/mode_of pure decision; --plain/--no-input everywhere; print.blood pkg/tui C16 blocks with raw patches, sanitize, real width, check excerpt; contract matrix + full suite 746 passed, lint 0
- [Phase 02.1]: Plan 05 complete (CLI-12): workspace.blood members [".","cli"], cli/package.blood kardio_cli entry kardio_cli.cli.main with tui/terminal/ffi only; root library keeps shared kardio.cli modules and no tui/terminal; single 20-dep root lock, 14-dep app fixture lock; CI builds both, named CLI test lane, budget gate, extended smoke green
- [Phase 02.2]: Quickstart Blood install pinned to --version 0.0.26; unpinned installer pulled 0.0.28 and broke package.blood Grant parsing

### Roadmap Evolution

- Roadmap restructured 2026-12-26: added Phase 4 (Optional ActiveRecord-Style Query Layer), Phase 5 (Fullstack Views, Assets, Forms, and SEO), Phase 7 (Realtime Hub and Broadcasts); existing Jobs/Dev/Build moved from Phase 4 to Phase 6; Hardening moved from Phase 5 to Phase 8; Phase 1 extended with MODE-01..03.
- Phase 8 added: Automatic Admin Panel (Alpine.js; auto-discovered resources + ActiveAdmin-style widgets/actions/views; auth/CSRF/masking/audit; research-first, borrowing from sqlx-admin); Hardening and Ecosystem renumbered to Phase 9
- 2026-12-27, approved by the owner: login and access rules split out of Phase 5 into Phase 6; Phase 8 (Redis, events, brokers) and Phase 11 (microservices) added; old Phases 6, 7, 8, 9 are now 7, 9, 10, 12. Older notes use the old numbers.
- 2026-12-27: Phase 5 split into 5 (views, forms, SEO), 5.1 (interactivity, drop-in JavaScript) and 5.2 (mail, storage, cache, limits); Phase 2.1 (CLI output over `pkg/tui`) added; the admin panel no longer uses Alpine.js. Phase 2 plans that name Alpine are history.
- 2026-12-27: Phase 2.2 (releases and upgrades) added with REL-01..10; `STABILITY.md` holds the policy. D-32 says that already deprecated APIs give an error; the policy and plan 02-19 say warning, exit 0. The policy wins. Plan 02-19 should also store `deprecated_on` and `remove_not_before`.
- 2026-12-27: Phase 2 gained DX-01 (a handler signature is written only in the handler) and TOOL-01 (Blood 0.0.24 before Phase 3).
- 2026-12-31, approved by the owner: Phase 3.2 (AWS-LC, pool settings, load baseline) and Phase 7.1 (load and failure) added; seeds and console moved from Phase 7 to 3.1; Phases 8 and 11 now come after 12 and keep their numbers. An outside security review is not a condition for 1.0.

### Pending Todos

- Alpine.js left the plan on 2026-12-27. Remove the `alpine` key and the Alpine lines from `templates/kardio.toml`, `templates/SKILLS.md` and `src/cli/templates.blood`, then record `site/demo/shop` again. Nothing reads the key. It waits because Phase 2 plans are changing these files.
- Once generated apps depend on Kardio, replace the two views built from strings in `src/cli/templates.blood` with `html.strict` (WEB-07).
- Phase 2.1: which exit code means "cancelled" (the contract allows 0 to 3).

### Blockers/Concerns

- Open questions from docs/SPEC.md §9: `kardio.Table` as compiler derive vs codegen step; `kardio check --json` envelope shape; pin `linq` version/API and resolve `kardio.Db` vs `sql.Db` bridge plus join/preload coverage before Phase 4; documented `Db.Memory` parity subset; hub browser-client packaging/presence semantics; channel/hub model-spec format; WASM packaging for pure routes.
- [Phase 02.1-05 RESTART] Local main merged into `phase-02.1-cli-output` on 2026-12-29 (Blood 0.0.26; Phase 3 complete). Plan 05 restarts from Task 1 with paths checked against the new `src/cli` (`dbcmd/dbstate/dbschema` present). Plans 06-07 remain blocked until the split wave completes.
- Blood 0.0.24 limitations (no package-defined attributes on functions, `sql.Table` refuses refined fields, no generic CRUD service op) must be handled by codegen/plain wrappers.
- [Phase 2 disclosed debt] Body-WR warnings remain open for re-verification: WR-01 telemetry shard key, WR-06 profile fail-open, WR-07 placeholder secret, WR-08 health Clock.sleep reactor blocking, WR-11/WR-18 asset edges, WR-15 scaffold mime, WR-16 pending WS upgrade leak; code-review IN-04 (SSE activate/open_descriptor dedupe) deferred; non-empty middleware `needs` fn-pointer limitation (pre-existing disclosed). Assigned by the owner on 2026-12-27: defects, open assumptions and the `verify.breaks` set to Phase 2.1 (criteria 10-12, before the CLI work); middleware `needs` to Phase 6; real Caddy/nginx check to Phase 7 (criterion 17).

## Deferred Items

Items acknowledged and deferred at milestone close, most recent first:

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| *(none)* | | | | |

## Session Continuity

Last session: 2026-12-30T19:02:55.022Z
Stopped at: Completed 02.2-04-PLAN.md (quickstart runner, demo section, docs drift check)
Resume file: None

## Rebuild Log

- timestamp: 2026-12-26T21:14:58.390Z
  kind: by-phase-table-reconciled
  section: ## Performance Metrics
  before: | Phase | Plans | Total | Avg/Plan | \n |-------|-------|-------|----------| \n | 01 | 7 | - | - |
  after: | Phase | Plans | Total | Avg/Plan | \n |-------|-------|-------|----------| \n | 01 | 7 | - | - | \n | 02 | 0 | - | - |
  reason: phase dirs on disk are canonical; rows for missing phases dropped, missing phases added
