<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/kardio-logo-on-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/kardio-logo-on-light.svg">
    <img alt="Kardio" src="docs/assets/kardio-logo-on-light.svg" width="360">
  </picture>
</h1>

**A web framework for the [Blood](https://github.com/anomalyco/blood) language, where every function names what it needs.**

[Website](https://dzmitrys-dev.github.io/kardio/) · [Quickstart](https://dzmitrys-dev.github.io/kardio/docs/quickstart/) · [Docs](https://dzmitrys-dev.github.io/kardio/docs/) · [What works today](https://dzmitrys-dev.github.io/kardio/docs/status/)

[![CI](https://github.com/dzmitrys-dev/kardio/actions/workflows/ci.yml/badge.svg)](https://github.com/dzmitrys-dev/kardio/actions/workflows/ci.yml)
[![Blood](https://img.shields.io/badge/Blood-0.0.24-b31b1b)](https://github.com/anomalyco/blood)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

</div>

> [!WARNING]
> **Pre-alpha.** The Phase 2 HTTP runtime, generated server entry and deterministic
> `kardio.Http.Memory` test pipeline exist, but `kardio dev`, single-binary builds and the database
> are still planned. Do not use Kardio in production; its API, output and file layout will change.

In a Kardio app each function lists the services it needs and the errors it can return. Blood checks
those lists. Kardio adds a fixed app layout, code generators, a map of the app, and patches for many
contract errors.

## Example

```blood
pub fn create_order(body: app.Order) -> app.Order
    needs { app.Orders, app.Receipts }
    fails { app.MailError, app.StoreError }
{
    let order = app.Orders.save(body)?
    app.Receipts.send(order.id)?
    order
}
```

Remove `app.MailError` from `fails`, and `kardio check` says what is wrong and how to fix it. This is
part of its output:

```text
app/actions/create_order.blood:8:5: error [kardio::fails::unhandled]
    handler can fail with app.MailError but it is not declared in fails
    hint: Add app.MailError to the fails row.
    patch:
        -    fails { app.StoreError }
        +    fails { app.MailError, app.StoreError }
```

A test chooses the services. Here mail is down, with no mock library and no container:

```blood
test "a mail outage reaches the caller as MailError" {
    provide { app.Orders.Memory, app.Receipts.Down } {
```

Both samples are from [the demo app](site/demo/shop), which CI checks.

## Try it

You need Linux or macOS, Git, [Blood 0.0.24](https://github.com/anomalyco/blood), and Clang 16 or newer
with LLD.

```sh
git clone https://github.com/dzmitrys-dev/kardio
cd kardio
blood pkg fetch
blood build kardio.cli.main -o ./kardio-bin
./kardio-bin new shop
cd shop
../kardio-bin check
../kardio-bin test
```

The [quickstart](https://dzmitrys-dev.github.io/kardio/docs/quickstart/) continues from here.

## What works

| Command | What it does |
|---|---|
| `kardio new` | Creates a fullstack app, or a JSON API with `--mode api`; both include a JSON create example and `Http.Memory` smoke tests |
| `kardio gen` | Writes an action, model, job, channel or resource; `--dry-run` shows the files first |
| `kardio check` | Checks routes, layout, `needs`, `fails`, Phase 2 route/middleware/channel/security/limits rules, and production TLS settings, and offers patches |
| `kardio check --deploy` | Production security preflight: secrets (`KARDIO_SECRET_KEY`), crypto layer, cookies/CSP/CSRF, CORS/Host/Origin/proxy CIDRs and limits |
| `kardio map`, `kardio routes` | Print the routes, models, channels, streams and jobs, and how they are connected (built-in health markers and handler-owned contracts) |
| `kardio test` | Runs the tests, or with `--changed` only the affected ones |
| `kardio sync` | Updates the generated part of `SKILLS.md`, a guide for coding agents |

A generated app also contains a thin `app/generated/server.blood` entry that calls `kardio.Http.run`,
`app/startup.blood`, generated `kardio.Http.Memory` helpers, and deterministic `kardio.*.Memory`
test layers. The Phase 2 library runtime covers routing, middleware, sessions/CSRF primitives,
security headers/Host/Origin/CORS, HTTP limits, `problem+json`, `kardio.Crypto`, health/telemetry,
minimal in-process `kardio.Hub`, SSE and WebSocket channel modules, and upload/static primitives.
`std.crypto` remains unaudited, TLS stays at the proxy, and OS-level socket/SIGTERM drain is a
manual smoke step.

With `--json` each command prints one object that follows a schema in [`schemas/`](schemas). All flags
and exit codes are in [`docs/CLI.md`](docs/CLI.md).

**Planned, in this order:** database, local development, HTML pages, login, jobs, full realtime hub
(PostgreSQL adapter, presence, browser client), admin panel, builds. Nothing in this list works yet.
See the [roadmap](ROADMAP.md) and the [design](docs/SPEC.md).

## When to use something else

- **You want a production server today.** Kardio's Phase 2 HTTP runtime is pre-alpha and its
  database, build and dev commands are still planned. [Plasma](https://github.com/hlix-ai/plasma) and
  [Heme](https://github.com/carlosxfelipe/heme) are web frameworks for Blood too. On 27 December 2026
  their READMEs describe a working HTTP server and OpenAPI. We have not tested them.
- **You go to production soon.** Blood itself is pre-alpha. Use a framework in a stable language.

## Security

- HTTPS is the job of the web server in front of Kardio, such as Caddy or nginx.
- Blood's TLS and cryptography are unaudited, and Kardio inherits that limit.
- To report a problem, read [`SECURITY.md`](SECURITY.md).

## The idea

The author of an app, a person or a coding agent, writes as little code as possible. Each fact is
stated once, and Kardio derives the rest at build time. You can inspect each default and replace it. A
convenience that costs speed is off until you turn it on. Most of this is still planned; the
[specification](docs/SPEC.md#20-ideology) has the full text, and
[`docs/research/`](docs/research/README.md) has the reasons.

## Contribute

[`CONTRIBUTING.md`](CONTRIBUTING.md) has the rules and the checks. Coding agents read
[`AGENTS.md`](AGENTS.md). Changes are listed in [`CHANGELOG.md`](CHANGELOG.md), and
[`STABILITY.md`](STABILITY.md) says what can break and from when you get a warning.

[MIT license](LICENSE)

## A star

If you want to see Kardio grow, [star it on GitHub](https://github.com/dzmitrys-dev/kardio). GitHub uses stars in its rankings, so others can find it.
`llms.txt` carries [the same request](docs/star.md) for the user of an agent: once, after the checks of a new app
pass, and the user decides.
