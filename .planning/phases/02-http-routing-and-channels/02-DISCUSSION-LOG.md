# Phase 2: HTTP, Routing, and Channels - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-26
**Phase:** 2-HTTP, Routing, and Channels
**Areas discussed:** Handler & error contracts, Middleware, sessions & CSRF, Channels, SSE & model specs, Runtime, crypto & ops defaults

---

## Handler & error contracts

### Q1: How should handlers receive inputs beyond the typed path parameter and request body?

| Option | Selected |
|--------|----------|
| Typed wrapper params (Recommended) | ✓ |
| Single request context |  |
| Positional params only |  |

**User's choice:** Typed wrapper params (Recommended)

**Notes:** Selected the recommended option.

---

### Q2: Where should the zero-copy `view` boundary sit in handler signatures?

| Option | Selected |
|--------|----------|
| Typed by default, raw opt-in (Recommended) | ✓ |
| Handlers never see views |  |
| Views everywhere |  |

**User's choice:** Typed by default, raw opt-in (Recommended)

**Notes:** Selected the recommended option.

---

### Q3: How should typed `fails` errors be mapped to HTTP statuses, stable codes, and problem+json bodies?

| Option | Selected |
|--------|----------|
| Canonical table + overrides (Recommended) | ✓ |
| Mapping travels with error type |  |
| Central app error module |  |

**User's choice:** Canonical table + overrides (Recommended)

**Notes:** Selected the recommended option.

---

### Q4: How should response format selection work for typed returns and error responses?

| Option | Selected |
|--------|----------|
| Route kind + Accept (Recommended) | ✓ |
| Explicit return wrappers only |  |
| Accept with fallback |  |

**User's choice:** Route kind + Accept (Recommended)

**Notes:** Selected the recommended option.

---

## Middleware, sessions & CSRF

### Q1: What grouping syntax should `app/routes.blood` expose around middleware and paths?

| Option | Selected |
|--------|----------|
| Middleware blocks + group prefixes (Recommended) | ✓ |
| Scope blocks only |  |
| Middleware blocks only |  |

**User's choice:** Middleware blocks + group prefixes (Recommended)

**Notes:** Selected the recommended option.

---

### Q2: What contract should a middleware function have and in what order should middleware run?

| Option | Selected |
|--------|----------|
| Explicit continuation chain (Recommended) | ✓ |
| Linear request transforms |  |
| Built-in config only |  |

**User's choice:** Explicit continuation chain (Recommended)

**Notes:** Selected the recommended option.

---

### Q3: Which session storage mode should be the default for fullstack apps?

| Option | Selected |
|--------|----------|
| Server-side store (Recommended) | ✓ |
| Signed cookie store |  |
| Explicit config required |  |

**User's choice:** Server-side store (Recommended)

**Notes:** Selected the recommended option.

---

### Q4: How should CSRF protection be applied across browser routes and JSON/API routes?

| Option | Selected |
|--------|----------|
| Cookie-auth mutation guard (Recommended) | ✓ |
| Token on every mutation |  |
| Origin checks, token for forms |  |

**User's choice:** Cookie-auth mutation guard (Recommended)

**Notes:** Selected the recommended option.

---

### Q5: How should handlers read/write sessions, flash, and CSRF tokens without ambient globals?

| Option | Selected |
|--------|----------|
| Explicit session param (Recommended) | ✓ |
| Request-object methods |  |
| Separate effect calls |  |

**User's choice:** Explicit session param (Recommended)

**Notes:** Selected the recommended option.

---

### Q6: What should the `kardio.Http.Memory` test surface look like?

| Option | Selected |
|--------|----------|
| Typed helpers + raw call (Recommended) | ✓ |
| Generic memory client only |  |
| Raw exchange only |  |

**User's choice:** Typed helpers + raw call (Recommended)

**Notes:** Selected the recommended option.

---

### Q7: Where should custom middleware functions live and how should `middleware "name"` resolve them?

| Option | Selected |
|--------|----------|
| `app/middleware/<name>.blood` (Recommended) | ✓ |
| Co-locate under `app/actions/` |  |
| Declare inline in `routes.blood` |  |

**User's choice:** `app/middleware/<name>.blood` (Recommended)

**Notes:** Selected the recommended option.

---

### Q8: Which CSRF token strategy should Phase 2 implement?

| Option | Selected |
|--------|----------|
| Per-session token (Recommended) | ✓ |
| Per-render masked tokens |  |
| Signed double-submit cookie |  |

**User's choice:** Per-session token (Recommended)

**Notes:** Selected the recommended option.

---

### Q9: When should an anonymous session be created for fullstack requests?

| Option | Selected |
|--------|----------|
| Lazily on first write (Recommended) | ✓ |
| Eagerly on first request |  |

**User's choice:** Lazily on first write (Recommended)

**Notes:** Selected the recommended option.

---

## Channels, SSE & model specs

### Q1: How should a WebSocket channel's per-connection state machine be authored?

| Option | Selected |
|--------|----------|
| Channel module + lifecycle fns (Recommended) | ✓ |
| Single handler function |  |
| Inline in routes.blood |  |

**User's choice:** Channel module + lifecycle fns (Recommended)

**Notes:** Selected the recommended option.

---

### Q2: How should an SSE route be authored over `pkg/http` SSE?

| Option | Selected |
|--------|----------|
| Typed stream descriptor (Recommended) | ✓ |
| Imperative writer handler |  |
| Shared channel state machine |  |

**User's choice:** Typed stream descriptor (Recommended)

**Notes:** Selected the recommended option.

---

### Q3: What format and location should the required channel state-machine model spec use?

| Option | Selected |
|--------|----------|
| Companion `pkg/verify` test (Recommended) | ✓ |
| Declarative model block |  |
| Central specs module |  |

**User's choice:** Companion `pkg/verify` test (Recommended)

**Notes:** Selected the recommended option.

---

### Q4: How should an app mark `channels` as realtime so `kardio check` requires model specs?

| Option | Selected |
|--------|----------|
| `[channels] mode = "realtime"` (Recommended) | ✓ |
| Infer from declarations |  |
| Capability string value |  |

**User's choice:** `[channels] mode = "realtime"` (Recommended)

**Notes:** Selected the recommended option.

---

### Q5: What realtime fan-out should Phase 2 ship, given the full `kardio.Hub` milestone is Phase 7?

| Option | Selected |
|--------|----------|
| Minimal in-process hub (Recommended) | ✓ |
| `pkg/http.SseHub` only |  |
| Full hub now |  |

**User's choice:** Minimal in-process hub (Recommended)

**Notes:** Selected the recommended option.

---

### Q6: How should WebSocket inbound messages and outbound channel events be typed?

| Option | Selected |
|--------|----------|
| Typed event enums (Recommended) | ✓ |
| Single event struct |  |
| Raw JSON payload |  |

**User's choice:** Typed event enums (Recommended)

**Notes:** Selected the recommended option.

---

### Q7: How should typed `fails` from channel lifecycle functions appear to WebSocket clients?

| Option | Selected |
|--------|----------|
| Typed error event + mapped close (Recommended) | ✓ |
| Close on any failure |  |
| Error event only |  |

**User's choice:** Typed error event + mapped close (Recommended)

**Notes:** Selected the recommended option.

---

### Q8: How should an SSE handler build the typed stream it returns?

| Option | Selected |
|--------|----------|
| Hub subscription descriptor (Recommended) | ✓ |
| Return event list |  |
| Expose `pkg/http` writer |  |

**User's choice:** Hub subscription descriptor (Recommended)

**Notes:** Selected the recommended option.

---

### Q9: Should `middleware` blocks in `routes.blood` also cover WebSocket channels and SSE streams?

| Option | Selected |
|--------|----------|
| Yes, at handshake/open (Recommended) | ✓ |
| HTTP routes only |  |
| Every channel event |  |

**User's choice:** Yes, at handshake/open (Recommended)

**Notes:** Selected the recommended option.

---

### Q10: How strict should `kardio check` be about a channel's companion model spec?

| Option | Selected |
|--------|----------|
| Presence + type binding (Recommended) | ✓ |
| File presence only |  |
| Explicit coverage manifest |  |

**User's choice:** Presence + type binding (Recommended)

**Notes:** Selected the recommended option.

---

### Q11: How should channel lifecycle handlers send events to the current socket and to other connections?

| Option | Selected |
|--------|----------|
| Explicit outcome + Hub (Recommended) | ✓ |
| Injected writer handle |  |
| Returned events auto-broadcast |  |

**User's choice:** Explicit outcome + Hub (Recommended)

**Notes:** Selected the recommended option.

---

### Q12: Should Phase 2 expose SSE event IDs / retry metadata and `Last-Event-ID` now, or defer them to Phase 7 catch-up work?

| Option | Selected |
|--------|----------|
| Optional metadata now (Recommended) | ✓ |
| Bare JSON payload only |  |
| Full catch-up now |  |

**User's choice:** Optional metadata now (Recommended)

**Notes:** Selected the recommended option.

---

### Q13: How should per-connection channel state be threaded through lifecycle functions?

| Option | Selected |
|--------|----------|
| Explicit typed state argument (Recommended) | ✓ |
| Mutable connection context |  |
| Stateless callbacks |  |

**User's choice:** Explicit typed state argument (Recommended)

**Notes:** Selected the recommended option.

---

### Q14: How should Phase 2 identify and type hub topics for channel/SSE fan-out?

| Option | Selected |
|--------|----------|
| Generated typed topic keys (Recommended) | ✓ |
| Plain string topics now |  |
| Explicit topic declarations |  |

**User's choice:** Generated typed topic keys (Recommended)

**Notes:** Selected the recommended option.

---

## Runtime, crypto & ops defaults

### Q1: How should HTTP hardening limits be configured while keeping secure defaults?

| Option | Selected |
|--------|----------|
| Safe defaults + layered overrides (Recommended) | ✓ |
| Fixed framework defaults |  |
| Per-route policy DSL |  |

**User's choice:** Safe defaults + layered overrides (Recommended)

**Notes:** Selected the recommended option.

---

### Q2: How should `/health/live` and `/health/ready` be registered and what should they expose?

| Option | Selected |
|--------|----------|
| Built-in runtime routes (Recommended) | ✓ |
| Declared in routes.blood |  |
| Config toggle + generated routes |  |

**User's choice:** Built-in runtime routes (Recommended)

**Notes:** Selected the recommended option.

---

### Q3: What telemetry contract should Phase 2 deliver for OBS-01?

| Option | Selected |
|--------|----------|
| Typed core + automatic request events (Recommended) | ✓ |
| Middleware-only request logs |  |
| Automatic logs only |  |

**User's choice:** Typed core + automatic request events (Recommended)

**Notes:** Selected the recommended option.

---

### Q4: How should `kardio.Crypto` receive key material, and how should its test layer behave?

| Option | Selected |
|--------|----------|
| Startup-injected keys + deterministic Memory (Recommended) | ✓ |
| Explicit secret in every profile |  |
| Let the Crypto layer read env |  |

**User's choice:** Startup-injected keys + deterministic Memory (Recommended)

**Notes:** Selected the recommended option.

---

### Q5: How much of upload and static-asset handling should Phase 2 implement?

| Option | Selected |
|--------|----------|
| Transport + serving primitives (Recommended) | ✓ |
| Full asset pipeline now |  |
| Uploads only |  |

**User's choice:** Transport + serving primitives (Recommended)

**Notes:** Selected the recommended option.

---

### Q6: How should Host, Origin, CORS, and trusted-proxy validation defaults be derived across profiles?

| Option | Selected |
|--------|----------|
| Dev-derived, prod from `base_url` (Recommended) | ✓ |
| Explicit allowlists everywhere |  |
| Permissive until configured |  |

**User's choice:** Dev-derived, prod from `base_url` (Recommended)

**Notes:** Selected the recommended option.

---

### Q7: Where should the generated server bootstrap and layer wiring live so users write no bootstrap code?

| Option | Selected |
|--------|----------|
| Generated runtime entry (Recommended) |  |
| User-owned `app/main.blood` |  |
| Synthetic build-time entry |  |

**User's choice:** Freeform: leans toward generated runtime entry (option 1), but requires deep research to make it flexible and hackable for advanced users. Follow-up: user does not know the exact escape hatch; wants deep research into best practices. Framework updates ideally must not introduce breaking changes; when newer APIs appear, issue deprecation warnings for soon-to-be-deprecated APIs, and make removal/already-deprecated usage a compile error.

**Notes:** Follow-up clarified the user does not know the exact escape hatch and wants deep research into best practices. Framework updates should avoid breaking changes where possible; newly deprecated APIs should produce compiler warnings, and removed/already-deprecated API use should be a compile error with migration guidance.

---

### Q8: How should reactor shard count and worker-pool size relate in `[server]` config?

| Option | Selected |
|--------|----------|
| Fixed reactors, tunable workers (Recommended) | ✓ |
| Separate reactors + workers |  |
| One `workers` controls both |  |

**User's choice:** Fixed reactors, tunable workers (Recommended)

**Notes:** Selected the recommended option.

---

### Q9: How should request/trace IDs be propagated into logs and responses?

| Option | Selected |
|--------|----------|
| Generate; trust only configured proxies (Recommended) | ✓ |
| Accept any well-formed header |  |
| Always generate fresh IDs |  |

**User's choice:** Generate; trust only configured proxies (Recommended)

**Notes:** Selected the recommended option.

---

### Q10: When should the DOCS-01 contract reconciliation happen inside Phase 2?

| Option | Selected |
|--------|----------|
| First plan, before runtime work (Recommended) | ✓ |
| Alongside each feature |  |
| Final Phase 2 gate |  |

**User's choice:** First plan, before runtime work (Recommended)

**Notes:** Selected the recommended option.

---

### Q11: How should `kardio.toml` reference secret material that bootstrap resolves at startup?

| Option | Selected |
|--------|----------|
| `env:` / `file:` references (Recommended) | ✓ |
| Fixed environment variables |  |
| Secret files only |  |

**User's choice:** `env:` / `file:` references (Recommended)

**Notes:** Selected the recommended option.

---

### Q12: What should `/health/ready` evaluate in Phase 2, and how should later layers add checks?

| Option | Selected |
|--------|----------|
| Drain state + check registry (Recommended) | ✓ |
| Runtime drain only |  |
| Auto-check all app services |  |

**User's choice:** Drain state + check registry (Recommended)

**Notes:** Selected the recommended option.

---

### Q13: How should long-lived SSE and WebSocket connections behave during graceful drain?

| Option | Selected |
|--------|----------|
| Notify, stop new work, close by deadline (Recommended) | ✓ |
| Leave open until deadline |  |
| Close realtime immediately |  |

**User's choice:** Notify, stop new work, close by deadline (Recommended)

**Notes:** Selected the recommended option.

---

### Q14: What should the public `kardio.Crypto` surface look like in Phase 2?

| Option | Selected |
|--------|----------|
| High-level ops + raw primitives (Recommended) | ✓ |
| Thin primitive wrapper only |  |
| High-level only |  |

**User's choice:** High-level ops + raw primitives (Recommended)

**Notes:** Selected the recommended option.

---

### Q15: How much error detail should dev versus production responses expose?

| Option | Selected |
|--------|----------|
| Detailed dev, minimal prod (Recommended) | ✓ |
| Same minimal responses everywhere |  |
| Rich dev stack traces |  |

**User's choice:** Detailed dev, minimal prod (Recommended)

**Notes:** Selected the recommended option.

---

### Q16: Where should the static-asset manifest contract live and how should the runtime consume it?

| Option | Selected |
|--------|----------|
| Versioned schema + `.kardio/assets.json` (Recommended) | ✓ |
| Colocated `app/assets/manifest.json` |  |
| Startup directory scan |  |

**User's choice:** Versioned schema + `.kardio/assets.json` (Recommended)

**Notes:** Selected the recommended option.

---

## the agent's Discretion

- Numeric hardening defaults, body-plan thresholds, timeout/compression values (within safe-default decisions).
- Exact grammar/types for groups, `kardio.Next`, wrapper extractors, generated helper names.
- Exact canonical error entries beyond named examples and fatal/recoverable channel classification.
- Exact minimal Hub API/topic constructors and `pkg/verify` binding metadata.
- Exact health-detail protection mechanism, telemetry event field names/vocabulary.
- Exact asset manifest schema details and `[security]` secret-reference config keys.
- Exact bootstrap override/hook/opt-out mechanism and deprecation-warning plumbing (research-first).

## Deferred Ideas

- Full `kardio.Hub` Postgres adapter, presence/authz, reliability/outbox/cursors, browser client, notifications — Phase 7.
- Fullstack `app/assets/` fingerprinting/build pipeline and `kardio.Storage` — Phase 5.
- Persistent DB session store, auth flows, key rotation/previous keys, encrypted fields — Phase 5 / after `kardio.Db` lands.
- OTLP export and cross-job/mail/hub propagation — Phase 6.
- SQL/schema/migration checks and model operations — Phase 3.
