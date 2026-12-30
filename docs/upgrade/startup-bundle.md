# Upgrade Kardio: startup bundle, database readiness and 500 diagnostics (Phase 2.2)

Needs Blood 0.0.28. 3 breaks, 2 of them silent. Tested on this repository and on a fresh
`kardio new shop` app (`kardio check`, `kardio test`, `blood lint` green).

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-startup-bundle](#kardio-startup-bundle) | `app/startup.blood` with `pub layer Layers: kardio.Startup` | high | no | manual |
| [kardio-health-ready-database](#kardio-health-ready-database) | `/health/ready` while the database is away | medium | yes | none |
| [kardio-500-dev-response](#kardio-500-dev-response) | a handler 500 in the `dev` profile, or scripts that read 500 bodies | low | yes | none |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install the new version. Run `kardio check` and apply its patches.
3. Search for each entry of the table and change your code. Look at wrappers and tests too. Then
   run `kardio check`, `kardio test`, `blood lint`.
4. Do the "Verify" step of each silent change.
5. To go back: reinstall the previous version. Nothing here changes stored data; the startup
   bundle is a source file you own, and the readiness/500 changes are runtime behaviour only.

## kardio-startup-bundle

**Changed:** `app/startup.blood` in generated mode is now a user-owned `pub bundle Services`
of shareable app service layers (starting with the zero-op `Placeholder` layer), not a
`pub layer Layers: kardio.Startup` extension. The generated server and tests provide
`app.startup.Services`; `main()` provides the pass-through `kardio.Startup.Default`. The old
`Layers` form fails `kardio check` in generated mode.

**Search:** `pub layer Layers` in `app/startup.blood`. It does not find layers declared in other
files that the bundle should name.

**Before:**

```blood
namespace app.startup

pub layer Layers: kardio.Startup {
    fn contract_version() -> str {
        kardio.STARTUP_CONTRACT_VERSION
    }

    fn configure(move spec: kardio.ServerSpec) -> kardio.ServerSpec {
        spec
    }
}
```

**After:**

```blood
namespace app.startup

pub service Placeholder {}

pub layer Placeholder.Default: Placeholder {}

pub bundle Services = { Placeholder.Default }
```

Add your own app layers alongside `Placeholder.Default` in the bundle; `kardio check` names a
missing layer at the handler file:line.

**Keep the old behavior:** use `[server] runtime = "custom"` and keep the
`pub layer Layers: kardio.Startup` contract there, with your own `package.blood` entry.

**Verify:** `kardio check` passes and a handler with `needs { app.Orders }` builds and serves
without editing `app/generated/`.

**Why:** a fixed `provide` list in the generated server refused app services. One bundle, named
once, is used by the server and the tests (DX-05).

**Decision:** 1. Correctness fix — a handler needing its own service builds and serves. 2. An
addition (a second list for tests) does not solve it. 3. Manual edit per app, minutes. 4. Tried
on a fresh `kardio new` app and the demo app.

## kardio-health-ready-database

**Changed:** the generated server now provides `kardio.Health.Database` in its database branch,
so `/health/ready` runs a bounded `Db.probe` (`SELECT 1`) and returns 503 while the database is
away or the probe times out. Before, `/health/ready` answered 200 while the database was down.
`/health/live` is unchanged.

**Search:** `/health/ready` in your monitoring or deploy scripts. It does not find health checks
implemented inside handlers.

**Before:** `/health/ready` answers 200 while the database is away.

**After:** `/health/ready` answers 503 while the database is away; `/health/live` stays 200.

**Keep the old behavior:** not possible in generated mode. Provide `kardio.Health.Memory` or
`kardio.Health.Custom` yourself in a custom runtime.

**Verify:** stop the database and poll `/health/ready` — it answers 503 and `/health/live`
answers 200; restart the database and `/health/ready` returns 200.

**Why:** readiness that ignores the database reported a healthy service that could not answer
queries (criterion 14).

**Decision:** 1. Correctness fix — readiness reports the real database state. 2. An addition
(another health route) does not solve it. 3. No code change — the generated server changes.
4. Tried on the demo app with the database stopped.

## kardio-500-dev-response

**Changed:** a handler 500 now always emits a sanitized `kardio::http::handler_error`
telemetry event with the error type and handler `file:line`. The `dev` response exposes
sanitized `error_type` and `location`. `test` and `prod` stay `code: "internal_error"` plus
the request id, with no detail. `ProblemBody.code` stays `internal_error` in all profiles.

**Search:** `internal_error` and `handler_error` in your log handling. It does not find 500s
mapped by hand in handlers.

**Before:** the 500 response and the server log say nothing about the reason.

**After:** the log names the error type and handler location; `dev` responses include them,
`test`/`prod` do not.

**Keep the old behavior:** not possible. The detail is sanitized and limited to `dev`.

**Verify:** force a handler 500 in `dev` — the response carries `error_type` and `location`,
and the log carries a `kardio::http::handler_error` event; switch to `prod` and both details
disappear.

**Why:** a 500 that says nothing cannot be debugged (criterion 14).

**Decision:** 1. Correctness fix — the reason is logged and shown in dev. 2. An addition (a
separate debug route) does not solve it. 3. No code change — the runtime changes. 4. Tried on
the demo app in `dev` and `prod`.

## Changed without a break

- `kardio.Request` has one more private field, the profile for error answers. New: `kardio.Request.with_profile` and
  `kardio.Request.problem_profile`. The server sets it, also for routes with `body_plan = "worker"`.
