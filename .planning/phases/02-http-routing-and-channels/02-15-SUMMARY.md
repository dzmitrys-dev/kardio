---
phase: 02-http-routing-and-channels
plan: 15
subsystem: http
tags: [channels, websocket, channel-contract, channel-outcome, close-codes, model-spec, pkg-verify, realtime-mode, generator, manifest, test-discovery, widening, blood-0.0.24]

requires:
  - phase: 02-http-routing-and-channels
    plan: 03
    provides: "DX-01 arrow route/channel/stream parser, handler/channel contract resolution and declaration-order middleware"
  - phase: 02-http-routing-and-channels
    plan: 04
    provides: "channel module scaffold path and arrow-only generator baseline"
  - phase: 02-http-routing-and-channels
    plan: 05
    provides: "RouteKind/RouteSpec/Routes dispatch and channel Upgrade route kind"
  - phase: 02-http-routing-and-channels
    plan: 09
    provides: "handshake middleware chain ordering and built-in pipeline boundary for channels"
provides:
  - "kardio.ChannelParams/ChannelParam/ChannelCtx/ChannelOutcome<State, ServerEvent>/ChannelClose/ChannelError/ChannelErrorKind public types and deterministic close/fatal helpers (auth/policy 1008, validation 4400, protocol 1002, internal 1011, sanitized 123-byte reasons)"
  - "parse_channel_module and parse_model_spec_binding static parsers for app/channels contracts and pkg/verify companion spec type binding"
  - "ChannelInfo module-resolved state/client/server/event types, module path and deterministic lifecycle needs/fails unions read once from app/channels"
  - "kardio::channel::missing_module, kardio::channel::invalid_contract and kardio::channel::missing_model_spec checks with .Hub contracts, hints and missing-spec scaffold patches"
  - "[channels] mode parsing/default resolution (absent -> basic, generated template explicit realtime, unknown rejected)"
  - "gen channel manifest-tracked app/channels module + tests/channels pkg/verify model spec + arrow marker (no app/actions placeholder or second signature)"
  - "templates/SKILLS.md mirror channel contract docs, sync channel module path output and test discovery/--changed widening for channels/middleware/startup"
affects: [02-16, 02-17, 02-18, 02-19, 02-20, phase-09-realtime-hub]

actuals:
  tokens: 35742
  tasks: 3
  commits: 3
  plan_head_before: cb958b395794ccaded88bc3ba2ba7c72b92a6387
  plan_head_after: 848366e90d7afcafdc4378d0aebbf36c3e2b7aae

tech-stack:
  added: []
  patterns:
    - "Channel modules under app/channels/<name>.blood: typed State, @derive(std.Json) ClientEvent/ServerEvent enums and explicit connect/handle_event/disconnect with own needs/fails; state threaded explicitly, no ambient writer"
    - "ChannelOutcome carries next state, direct replies to current socket and optional typed close; broadcasts only via explicit needs { kardio.Hub }"
    - "Deterministic channel failure mapping: auth/policy -> 1008, validation -> 4400, protocol -> 1002, internal -> 1011; connect/disconnect always close, handle_event keeps connection unless fatal; sanitized 123-byte close reasons"
    - "Realtime [channels] mode requires tests/channels/<name>_model_tests.blood using real pkg/verify verify.Model/verify.spec bound to app.channels.<name>.State/ClientEvent/ServerEvent; basic mode permits missing specs"
    - "Generator-created channel module and model spec are manifest-tracked generator-owned files with user-edit refusal without --force; routes.blood stays user-owned arrow-only"
    - "Conservative test widening: app/channels, app/middleware and app/startup.blood edits force a full --changed run; tests/channels model specs are first-class discovered tests"

key-files:
  created:
    - src/http/channel.blood
    - src/cli/channel_tests.blood
  modified:
    - src/types.blood
    - src/cli/parse.blood
    - src/cli/analysis.blood
    - src/cli/checks.blood
    - src/cli/errors.blood
    - src/cli/project.blood
    - src/cli/gen.blood
    - src/cli/templates.blood
    - templates/SKILLS.md
    - src/cli/sync.blood
    - src/cli/testcmd.blood
    - src/cli/teststate.blood
    - src/cli/check_tests.blood
    - src/cli/gen_tests.blood
    - src/cli/map_tests.blood
    - src/cli/routes_tests.blood
    - src/cli/sync_tests.blood
    - src/cli/templates_tests.blood
    - src/cli/mode_tests.blood
    - src/cli/new_tests.blood
    - src/cli/manifest_tests.blood
    - src/cli/testcmd_tests.blood
    - src/cli/teststate_tests.blood
    - src/http/limits_tests.blood
    - docs/IMPLEMENTATION-NOTES.md
    - docs/CLI.md

key-decisions:
  - "Public channel value types live in src/types.blood (ChannelParam/Params, ChannelErrorKind/Error, ChannelClose, ChannelOutcome<State, ServerEvent>) while src/http/channel.blood owns ChannelCtx, constructors, sanitized reasons and close/fatal helpers"
  - "Channel contract checks require namespace app.channels.<handler>, State + std.Json ClientEvent/ServerEvent, connect -> State, handle_event -> kardio.ChannelOutcome<State, ServerEvent> receiving State+ClientEvent, disconnect -> () receiving State, and explicit needs/fails rows"
  - "Analysis reads lifecycle modules once from app/channels/<handler>.blood, qualifies state/client/server/event types as app.channels.<handler>.*, unions lifecycle needs/fails deterministically and preserves middleware order; streams still resolve from app/actions"
  - "Realtime gate statically verifies verify.Model/verify.spec generic args bind State+ClientEvent and requires a ServerEvent reference; missing specs emit .Hub missing_model_spec with a create-file scaffold patch, unbound specs emit no patch"
  - "Absent [channels] mode resolves to basic in ProjectConfig/ChannelsConfig; generated kardio.toml explicitly sets mode = realtime; unknown modes fail kardio::config::invalid"
  - "gen channel writes app/channels/<snake>.blood and tests/channels/<snake>_model_tests.blood as manifest-tracked generator-owned files plus channel \"/<snake>\" => <snake> marker; no app/actions file and no second signature"
  - "Generated model spec uses real pkg/verify Model/spec/Temporal/Sut with explore, conform and try_liveness over a deterministic bounded channel state machine"
  - "tests/channels/<name>_model_tests.blood is an explicit test file kind; --changed widens to full runs for app/channels, app/middleware and app/startup.blood edits without changing test-state JSON/fingerprint format"

patterns-established:
  - "One parser/analysis/check chain for channel modules: parse_channel_module -> ChannelInfo -> own_checks contracts + realtime model-spec gate"
  - "Companion verification without custom DSL: real pkg/verify generics plus static symbol-binding metadata"
  - "Generator-owned channel artifacts protected by manifest hashes; routes.blood remains user-owned"

requirements-completed: [RT-01]

coverage:
  - id: D1
    description: "Channel module contract types, close/fatal mapping, parser/analysis resolution from app/channels, and missing/invalid module checks with .Hub diagnostics"
    requirement: "RT-01"
    verification:
      - kind: unit
        ref: "src/cli/channel_tests.blood#channel contract types close mapping and fatal classification"
        status: pass
      - kind: unit
        ref: "src/cli/channel_tests.blood#parse channel module resolves state events lifecycle needs fails and lines"
        status: pass
      - kind: unit
        ref: "src/cli/channel_tests.blood#channel analysis resolves module contract once from app channels"
        status: pass
      - kind: unit
        ref: "src/cli/channel_tests.blood#channel checks reject missing invalid and out of place modules"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood (legacy channel fixture and existing checks green)"
        status: pass
    human_judgment: false
  - id: D2
    description: "[channels] mode default/gate: basic permits channels without specs; realtime requires bound pkg/verify model specs with scaffold patch; absent mode basic and generated template explicit realtime"
    requirement: "RT-01"
    verification:
      - kind: unit
        ref: "src/cli/channel_tests.blood#realtime mode requires bound verify model spec while basic allows missing"
        status: pass
      - kind: unit
        ref: "src/cli/channel_tests.blood#generated app template explicitly selects realtime channels mode"
        status: pass
      - kind: unit
        ref: "src/cli/check_tests.blood#realtime channel check requires bound model spec and passes when present"
        status: pass
      - kind: unit
        ref: "src/http/limits_tests.blood#effective config merges base and selected profile with nested overrides (basic default)"
        status: pass
    human_judgment: false
  - id: D3
    description: "gen channel emits manifest-tracked channel module and real pkg/verify model spec with arrow marker; templates/SKILLS mirror and sync module path updated"
    requirement: "RT-01"
    verification:
      - kind: unit
        ref: "src/cli/gen_tests.blood#gen channel scaffolds module companion verify spec and lowered routes (real blood check and blood test pass in fixture)"
        status: pass
      - kind: unit
        ref: "src/cli/manifest_tests.blood#manifest tracks generated channel module and model spec but not routes"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#render_template renders both modes without leftover tokens (channel contract and mode wording, byte-identical mirror)"
        status: pass
      - kind: unit
        ref: "src/cli/sync_tests.blood#sync routes block reflects group prefixes channels streams and stream services"
        status: pass
      - kind: unit
        ref: "src/cli/channel_tests.blood#generated channel module and companion spec pass realtime check"
        status: pass
    human_judgment: false
  - id: D4
    description: "Test discovery/widening for channels/middleware/startup, map/routes contract-update coverage, and full repository gate on Blood 0.0.24"
    requirement: "RT-01"
    verification:
      - kind: unit
        ref: "src/cli/teststate_tests.blood#channel middleware and startup dirty fingerprints are deterministic and widen"
        status: pass
      - kind: unit
        ref: "src/cli/testcmd_tests.blood#channel module edits widen test changed to the full run and record fingerprints"
        status: pass
      - kind: unit
        ref: "src/cli/map_tests.blood#map channel contract reads lifecycle module once without route edits"
        status: pass
      - kind: unit
        ref: "src/cli/routes_tests.blood#changing a channel lifecycle module updates routes without editing routes"
        status: pass
      - kind: other
        ref: "blood check && blood test --json -> 429 passed, 0 failed, 0 skipped, 0 refused; blood lint --json -> count 0"
        status: pass
    human_judgment: false

duration: 25min
completed: 2026-12-27
status: complete
---

# Phase 02 Plan 15: Channel Module Contract, Realtime Model-Spec Gate and Channel Generator Summary

**Typed `app/channels/<name>.blood` state-machine modules with `kardio.ChannelOutcome`/close-code mapping, realtime `pkg/verify` companion model-spec enforcement, manifest-tracked generation, and widened channel test discovery**

## Performance

- **Duration:** 25 min
- **Started:** 2026-12-27T10:54:26Z
- **Completed:** 2026-12-27T11:20:19Z
- **Tasks:** 3
- **Files changed:** 28 files across task commits (2 created, 26 modified)

## Accomplishments

- Added the public channel contract types (`ChannelParams`/`ChannelParam`, `ChannelCtx`, `ChannelOutcome<State, ServerEvent>`, `ChannelClose`, `ChannelError`/`ChannelErrorKind`) and deterministic helpers: close mapping auth/policy → 1008, validation → 4400, protocol → 1002, internal → 1011; fatal/recoverable classification; connect/disconnect close behavior vs recoverable `handle_event` validation; sanitized 123-byte close reasons; no ambient writer (broadcasts stay explicit `needs { kardio.Hub }`).
- Implemented `parse_channel_module` (namespace, State/ClientEvent/ServerEvent declarations + `std.Json` derive flags + line numbers, lifecycle signatures with explicit `needs`/`fails` rows) and `parse_model_spec_binding` (real `verify.Model`/`verify.spec` generic binding to `app.channels.<handler>.State`/`.ClientEvent` plus `.ServerEvent` reference). Analysis now resolves channel contracts once from `app/channels/<handler>.blood`, records module file, qualified state/event types and deterministic lifecycle needs/fails unions while preserving middleware order.
- Added `[channels] mode` parsing/defaults (`basic` when absent, generated template explicit `realtime`, invalid rejected) and the realtime companion-spec check gate with stable codes `kardio::channel::missing_module`, `kardio::channel::invalid_contract`, `kardio::channel::missing_model_spec`, `.Hub` contracts, hints and a create-file spec scaffold patch when missing.
- Upgraded `gen channel` to write the manifest-tracked `app/channels/<snake>.blood` module (real `kardio.ChannelOutcome`/`ChannelError`/`ChannelClose`, lifecycle + `close_for_error`) and manifest-tracked `tests/channels/<snake>_model_tests.blood` using real `pkg/verify` `verify.Model`/`verify.spec` with `explore`, `conform` and `try_liveness`; arrow route marker only, no `app/actions` placeholder, no second signature; user edits refused without `--force`.
- Updated `templates/SKILLS.md` + embedded mirror, `sync` channel module path output, `docs/IMPLEMENTATION-NOTES.md`, `docs/CLI.md`, test discovery (`tests/channels` first-class) and `--changed` widening for `app/channels/`, `app/middleware/`, `app/startup.blood`; added acceptance coverage for generated check/test, map/routes contract updates and dirty fingerprints.

## Task Commits

Each task was committed atomically:

1. **Task 1: Channel module contract types, parsing/analysis and realtime model-spec check gate** - `f35b8be` (feat)
2. **Task 2: Channel generator (app/channels module + companion pkg/verify model spec) and templates** - `4c7e4de` (feat)
3. **Task 3: Test discovery/widening for channels and middleware; channel contract acceptance tests** - `848366e` (test)

**Plan metadata:** committed separately as docs (SUMMARY.md, STATE.md, ROADMAP.md, REQUIREMENTS.md).

## Files Created/Modified

- `src/types.blood` — public `ChannelParam`, `ChannelParams`, `ChannelErrorKind`, `ChannelError`, `ChannelClose`, `ChannelOutcome<State, ServerEvent>`.
- `src/http/channel.blood` — `ChannelCtx`, constructors, sanitized reason/error helpers, close-code/fatal classification (`channel_should_close`, `channel_fail_close_code`, `channel_fail_is_fatal`).
- `src/cli/parse.blood` — `ChannelLifecycleInfo`/`ChannelModuleInfo`, `parse_channel_module`, `ChannelModuleInfo` namespace/lifecycle parsing, `ModelSpecBinding`/`parse_model_spec_binding`, `HandlerSig` row flags.
- `src/cli/analysis.blood` — module-contract `ChannelContract`, qualified `ChannelInfo` state/client/server/event fields, module `file`, lifecycle needs/fails union, outline supplement for lifecycle entries.
- `src/cli/checks.blood` — channel module contract validators, out-of-place module rejection, realtime companion model-spec binding gate with `.Hub` contracts/hints/scaffold patch.
- `src/cli/errors.blood` — `CODE_CHANNEL_MISSING_MODULE`, `CODE_CHANNEL_INVALID_CONTRACT`, `CODE_CHANNEL_MISSING_MODEL_SPEC`.
- `src/cli/project.blood` — `ProjectConfig.channels_mode` parsing/validation, `ChannelsConfig.mode` default `basic`.
- `src/cli/gen.blood` — `gen_channel_module_content` new contract, `gen_channel_model_spec_content`, `gen_plan_channel` companion spec and tracked manifest writes.
- `src/cli/templates.blood`, `templates/SKILLS.md` — byte-identical channel contract/model-spec/mode guidance.
- `src/cli/sync.blood` — routes block includes channel module path.
- `src/cli/teststate.blood`, `src/cli/testcmd.blood` — explicit widening for channel/middleware/startup edits and `tests/channels` test-file discovery.
- `src/cli/channel_tests.blood` — new contract/parser/analysis/check gate/generator/acceptance suite.
- `src/cli/{check,gen,map,routes,sync,templates,mode,new,manifest,testcmd,teststate,limits}_tests.blood` — updated channel fixtures/expectations and new coverage.
- `docs/IMPLEMENTATION-NOTES.md`, `docs/CLI.md` — channel contract, mode default, generator, sync and test-widening documentation.

## Decisions Made

- Public value types live in `src/types.blood`; connection context/helpers live in `src/http/channel.blood` (both `namespace kardio`).
- Channel lifecycle checks require explicit `needs`/`fails` rows and exact signature shapes; missing/invalid modules and out-of-place channel definitions fail with `.Hub` contracts.
- Realtime model-spec gate verifies generic binding of `State`/`ClientEvent` in both `verify.Model` and `verify.spec`, plus a `ServerEvent` reference; no custom DSL.
- Absent `[channels] mode` is `basic` in config/effective config; generated template explicitly selects `realtime`; unknown values fail `kardio::config::invalid`.
- Generated channel files are generator-owned/manifest-tracked and user-edit protected; `app/routes.blood` remains user-owned.
- `--changed` widening treats channel, middleware and startup files as generated-dispatch inputs, forcing a full run so model specs execute; test-state schema/fingerprint format is unchanged.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Added model-spec scaffold helper during Task 1**
- **Found during:** Task 1 (missing realtime model-spec diagnostic patch)
- **Issue:** Task 1 required a scaffold patch for missing `tests/channels/<name>_model_tests.blood`, which needed the shared pkg/verify template before Task 2 rewired the generator.
- **Fix:** Added `gen_channel_model_spec_content` in `src/cli/gen.blood` in Task 1; Task 2 completed module/generator wiring and lifecycle helper output.
- **Files modified:** `src/cli/gen.blood`, `src/cli/checks.blood`
- **Verification:** `src/cli/channel_tests.blood` missing-spec patch assertions and Task 2 generated-spec `blood check`/`blood test` pass.
- **Committed in:** `f35b8be` (helper) and `4c7e4de` (generator wiring).

**2. [Rule 3 - Blocking] Updated existing channel fixtures and removed channel from one generated-project check fixture before Task 2**
- **Found during:** Task 1 checks/analysis contract changes
- **Issue:** Existing map/routes/sync/check/limits fixtures used the pre-Plan-15 handler-shaped channel modules (`namespace app.channels` single function); generated apps had no `kardio` dependency yet, so the old `check_tests` generated-project test could not compile a generated `kardio.ChannelOutcome` module before Plans 02-19/20.
- **Fix:** Updated fixtures to typed module contracts and moved generated channel compile coverage into Task 2/3 tests (`gen_tests` with shared kardio type stubs and pinned verify lock, plus `channel_tests`/`check_tests`). Updated `limits_tests` mode default expectation to `basic`.
- **Files modified:** `src/cli/{check,map,routes,sync}_tests.blood`, `src/http/limits_tests.blood`, `src/cli/check_tests.blood`
- **Verification:** all targeted and full suites pass.
- **Committed in:** `f35b8be` (fixtures), `4c7e4de`/`848366e` (generated check coverage).

**3. [Rule 1 - Lint] Removed needless clones and loop clones in new code**
- **Found during:** Task 1/3 `blood lint --json` checks
- **Issue:** Initial new code produced needless clone and clone-in-loop findings.
- **Fix:** Removed redundant clones on read-borrow parameters, reused owned values, and moved outline/channel loops to indexed traversal.
- **Files modified:** `src/cli/{parse,analysis,checks,channel_tests,teststate_tests}.blood`
- **Verification:** `blood lint --json` count 0.
- **Committed in:** `f35b8be`, `848366e`.

---

**Total deviations:** 3 auto-fixed/verified constraints (2 blocking, 1 lint)
**Impact on plan:** No scope creep; all RT-01 acceptance criteria are met and generated channel artifacts are proven with real Blood 0.0.24 check/test in a hermetic fixture.

## Issues Encountered

- Concurrent unrelated documentation/release edits in the shared working tree (`.planning/PROJECT.md`, `AGENTS.md`, `CONTRIBUTING.md`, `ROADMAP.md`, `docs/SPEC.md`, `docs/research/*`, and untracked `.planning/state.json`) were left untouched and unstaged.
- Generated app compile/test coverage copies shared `kardio` channel contract files and the pinned `verify` fixture lock into a temp fixture, because generated app `kardio`/verify dependencies land in Plans 02-19/20.
- Blood 0.0.24 `namespace` is a keyword, so the module namespace field is named `module_namespace`.

## Threat Flags

None — changes stay within the plan threat model T-02-67..T-02-71/T-02-SC: channel modules resolve only from `app/channels/<handler>.blood` with missing/invalid contracts rejected; realtime model-spec gate verifies real type binding rather than file presence; generator paths are validated snake names with manifest/user-edit protection; close reasons are sanitized and mapped to deterministic codes without stack traces/secrets; no new dependencies or registries.

## Verification Evidence

- `blood test --json src/cli/channel_tests.blood src/cli/check_tests.blood` -> `ok: true`, picked 36, passed 36, failed 0, refused 0
- `blood test --json src/cli/gen_tests.blood src/cli/templates_tests.blood src/cli/mode_tests.blood src/cli/new_tests.blood src/cli/channel_tests.blood` -> `ok: true`, picked 68, passed 68, failed 0, refused 0
- `blood test --json src/cli/testcmd_tests.blood src/cli/teststate_tests.blood src/cli/channel_tests.blood src/cli/check_tests.blood src/cli/map_tests.blood src/cli/routes_tests.blood` -> `ok: true`, picked 91, passed 91, failed 0, refused 0
- `blood check` -> `ok: check`
- `blood test --json` -> `ok: true`, picked 429, passed 429, failed 0, skipped 0, refused 0
- `blood lint --json` -> `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`

## Next Phase Readiness

- Plan 02-16 can consume `kardio.ChannelParams`/`ChannelCtx`/`ChannelOutcome`/`ChannelError`/`ChannelClose` and `channel_error_close`/`channel_should_close` for the WebSocket multiplexer/lifecycle adapter, building on module parsing and generated specs.
- Plans 02-17/18 can use `parse_channel_module`/`parse_model_spec_binding`, channel contract diagnostics and `channels_mode` defaults for scope/check/deploy coverage.
- Plans 02-19/20 should add `kardio` and `verify` dependencies/locks and `tests/channels/` to generated app/workspace fixtures; generator/module/spec files and manifest expectations are already aligned.

## Self-Check: PASSED

- Created files exist on disk: `src/http/channel.blood`, `src/cli/channel_tests.blood`, `.planning/phases/02-http-routing-and-channels/02-15-SUMMARY.md`
- Task commits verified ancestors of HEAD: `f35b8be`, `4c7e4de`, `848366e`; commits measured from ledger `cb958b3..848366e` = 3
- Re-ran targeted suites (36/68/91 passed), full suite (429 passed, 0 failed, 0 refused), `blood check` ok, `blood lint --json` count 0
