# Upgrade Kardio: log events on stdout and the `[log] level` setting

Needs Blood 0.0.30. 1 break, 1 of them silent. Tested on this repository, on the demo
`site/demo/shop` and on a new `kardio new shop` app (`scripts/smoke-new-app.sh`).

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-log-stdout](#kardio-log-stdout) | a log collector or script that reads the server's stderr | medium | yes | manual |
| [kardio-log-level](#kardio-log-level) | `[log] level` or `KARDIO_LOG_LEVEL` in `kardio.toml` or the environment | low | no | none needed |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install the new version. Run `kardio check` and apply its patches.
3. Do the "Verify" step of the silent change below, then run `kardio check` and `kardio test`.
4. To go back: reinstall the previous version and restore your commit. Stored data does not change.

## kardio-log-stdout

**Changed:** log events (`request_start`, `request_end`, `kardio::http::handler_error`, and the
other telemetry events) go to stdout. They went to stderr. Start messages, warnings and the reason
of a stop stay on stderr. The format is text in `dev` and one JSON object per line in `prod`.

**Search:** `2>` and `stderr` in your service files and scripts. It does not find a collector that
is set up elsewhere.

**Before:** `./server 2> events.log`

**After:** `./server > events.log`

**Keep the old behavior:** `./server >&2`

**Verify:** start the server with `> events.log`, send one request and look for
`"name":"request_start"` in the file (in `prod`; `dev` writes `name=request_start`).

**Why:** a log collector reads stdout, and one JSON object per line stays valid when nothing else
is written there. When stdout is closed or full, the server drops events, says so once on stderr
and goes on.

**Decision:** 1. Everybody who runs a server gains it. 2. A setting would keep a wrong default.
3. One character in a service file. 4. Tried with a file, a closed pipe and a full disk (test layer).

The detailed before/after for the original stderr-to-stdout move is in
[`middleware-and-deploy.md`](middleware-and-deploy.md#kardio-events-on-stdout).

## kardio-log-level

**Changed:** `[log] level` filters the events on stdout. The levels are `debug`, `info`, `warn`
and `error`. `KARDIO_LOG_LEVEL` overrides the file value; precedence is env over file over default
(`info`). The format does not change: text in `dev`, JSON in `prod`.

**Search:** `[log]` in `kardio.toml` and `KARDIO_LOG_LEVEL` in your environment or scripts.

**Before:** the server prints every event at every level.

**After:** with `[log] level = "warn"`, only `warn` and `error` events reach stdout; with
`KARDIO_LOG_LEVEL=error`, only `error` events reach stdout, whatever the file says.

**Keep the old behavior:** set `[log] level = "debug"` or `KARDIO_LOG_LEVEL=debug`.

**Verify:** start the server with `KARDIO_LOG_LEVEL=error`, send one request and look for no
`request_start` event; start it again without the variable and look for the event.

**Why:** a single setting, readable in the file and overridable per deploy without a rebuild, is
the only place a log level should be set.

**Decision:** 1. A level is needed in every deploy. 2. The default `info` keeps today's output.
3. One key and one environment variable. 4. Tested in `src/http/telemetry_tests.blood` and
`src/config_tests.blood`.

## Changed without a break

- `kardio dev` line log and `--tui` render the same event stream as the server log; worker shows
  as absent in Phase 3.1.
