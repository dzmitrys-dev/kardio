# Upgrade Kardio: middleware with a closure, profiles and logs of a deploy

Needs Blood 0.0.28. 5 breaks, 2 of them silent. Tested on this repository, on the demo `site/demo/shop` and on a new
`kardio new shop` app that ran in `dev` and in `prod` (`scripts/smoke-new-app.sh`).

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-events-on-stdout](#kardio-events-on-stdout) | a log collector or script that reads the server's stderr | medium | yes | manual |
| [kardio-profile-db](#kardio-profile-db) | `[profiles.<name>.db]` in `kardio.toml` | medium | yes | manual |
| [kardio-middleware-next](#kardio-middleware-next) | `app/middleware/*.blood`, `kardio.Next` | high | no | manual |
| [kardio-check-deploy-strict](#kardio-check-deploy-strict) | `kardio check --deploy` | medium | no | manual |
| [kardio-config-functions](#kardio-config-functions) | `kardio.load_startup_config`, `kardio.parse_db_config_with` in your own code | low | no | manual |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install the new version. Run `kardio check` and apply its patches. It also writes the new `app/generated/`.
3. Change your middleware, then search for the other entries. Run `kardio check`, `kardio test` and `blood lint`.
4. Do the "Verify" step of each silent change.
5. To go back: reinstall the previous version and restore your commit. Stored data does not change, but look at
   [kardio-profile-db](#kardio-profile-db) before you start: the server may open another database.

## kardio-events-on-stdout

**Changed:** `kardio.Telemetry.Json` and `kardio.Telemetry.Pretty` write to stdout; they wrote to stderr.
Start messages, warnings and the reason of a stop stay on stderr.

**Search:** `2>` and `stderr` in your service files and scripts. It does not find a collector that is set up elsewhere.

**Before:** `./server 2> events.log`

**After:** `./server > events.log`

**Keep the old behavior:** `./server >&2`

**Verify:** start the server with `> events.log`, send one request and look for `"name":"request_start"` in the file (in
`prod`; `dev` writes `name=request_start`).

**Why:** a log collector reads stdout, and one JSON object per line stays valid when nothing else is written there. When
stdout is closed or full, the server drops events, says so once on stderr and goes on.

**Decision:** 1. Everybody who runs a server gains it. 2. A setting would keep a wrong default. 3. One character in a
service file. 4. Tried with a file, a closed pipe and a full disk (test layer).

## kardio-profile-db

**Changed:** `[profiles.<name>.db]` now replaces `[db]`. It was accepted and ignored. `driver`, `url` and `path` are
replaced together when the profile sets one of them, and each timeout on its own. `kardio db` uses the same rule.

**Search:** `[profiles.` with `.db]` in `kardio.toml`.

**Before:** the server opens the database of `[db]` in each profile.

**After:** with `[profiles.prod.db] url = "postgres://..."` the `prod` profile opens PostgreSQL. The `sqlite` driver of
`[db]` does not apply to it.

**Keep the old behavior:** delete the `[profiles.<name>.db]` table.

**Verify:** `KARDIO_PROFILE=prod kardio db status` before you start the server. It shows the migrations of the database
that the server will open.

**Why:** a setting that looks active and does nothing sends the author to the wrong database.

**Decision:** 1. A correctness fix. 2. A refused table would take away a useful feature. 3. Few apps have the table: the
template has it only for `test`. 4. Tried with SQLite, PostgreSQL and memory in `src/db_tests.blood`.

## kardio-middleware-next

**Changed:** `next` is a closure; `kardio.Next`, `kardio.Next.run`, `kardio.Next.dispatch`, `kardio.Next.from_advance` and `kardio.run_handshake_middleware` are gone.

**Search:** `kardio.Next` in `app/` and `tests/`.

**Before:**

```blood
pub fn run(req: kardio.Request, next: kardio.Next) -> kardio.HttpOutcome
    needs {}
    fails { kardio.Unauthorized }
{
    kardio.Next.run(next, req)
}
```

**After:**

```blood
pub fn run(req: kardio.Request, next: kardio.Request -> kardio.HttpOutcome) -> kardio.HttpOutcome
    needs {}
    fails { kardio.Unauthorized }
{
    next(req)
}
```

Call `next` once, or return another outcome and do not call it. Each call runs the handler again. `next` cannot be
stored in a variable or a struct.

**Keep the old behavior:** not possible.

**Verify:** `kardio check` names each old signature with `kardio::middleware::invalid_contract`.

**Why:** the old handle held a function pointer, which cannot have `needs` in Blood. A handler that used the database did
not compile behind middleware. Now middleware and handler each name only their own services.

**Decision:** 1. Middleware could not be used in a real app. 2. A second kind of middleware would leave two forms. 3. Two
lines for each middleware. 4. Tried on the fixture app: the middleware and the handler use different services.

## kardio-check-deploy-strict

**Changed:** `kardio check --deploy` has three new errors, and normal `kardio check` warns about the last one:

- `kardio::config::deploy_profile`: the server would start in `dev` or `test`;
- `kardio::security::host_origin_missing`: `base_url` names this machine, such as `http://127.0.0.1:4000`. There is no
  patch any more, because only you know the public URL;
- `kardio::config::unused_setting`: `kardio.toml` sets something that this version does not do, such as
  `[profiles.prod.queue] driver = "db"`.

**Search:** `check --deploy` in your CI.

**Before:** a new app with only `KARDIO_SECRET_KEY` set passes.

**After:** put this into `kardio.toml`, and set `KARDIO_PROFILE=prod` for the check and for the server:

```toml
[profiles.prod]
base_url = "https://shop.example.com"
```

Delete the settings that the check names. Old templates have many of them: `[mail]`, `[storage]`, `[cache]`,
`[rate_limit]`, `log`, and the `queue`, `storage`, `cache` and `channels` tables of `prod`.

**Keep the old behavior:** not possible.

**Verify:** `KARDIO_PROFILE=prod kardio check --deploy` ends with exit code 0, and the server prints
`kardio: profile prod, bind ...` at start.

**Why:** the check was green for an app that then ran with development settings, or answered 400 to every real request.

**Decision:** 1. The check gave a wrong answer. 2. A second flag would leave the wrong answer as the default. 3. Two
settings. 4. Tried on a new app, see `scripts/smoke-new-app.sh`.

## kardio-config-functions

**Changed:** `kardio.load_startup_config` needs `std.sys.Env`, `kardio.parse_db_config_with` takes the profile second.

**Search:** both names in your own code. The generated server is updated by `kardio check`.

**Before:** `kardio.parse_db_config_with(text, url)`

**After:** `kardio.parse_db_config_with(text, "prod", url)`

**Keep the old behavior:** pass `""` as the profile.

**Verify:** `blood check`.

**Why:** both must know the profile to read the right settings.

**Decision:** 1. Needed for `KARDIO_PROFILE`. 2. A second function would let the old one give the wrong database. 3. Only
for a custom runtime. 4. Compiled in this repository.
