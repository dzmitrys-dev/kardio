# Kardio and the twelve-factor app

Research note, 2026-12-31. Labels: **[R]** run on a new app from `kardio new` (Blood 0.0.28), **[V]** read in source code or
documentation, **[I]** our inference, **[N]** not verified.

## Short answer

- Follow the twelve factors, with four written differences (below).
- Kardio does not meet the third factor, config, today. Do not call it "twelve-factor" yet.
- Fixed on the same day, after this note: `KARDIO_PROFILE`, `[profiles.*.db]`, a stricter `check --deploy`, no unused
  settings in the template, and events on stdout. The tables below show the state before.
- Worst finding: `kardio check --deploy` ends with 0 errors for an app that then runs in the `dev` profile, or refuses its
  real host name. **[R]**

## The text itself

- The maintained version is the [`next` branch](https://github.com/twelve-factor/twelve-factor). It has no release and
  [still twelve factors](https://raw.githubusercontent.com/twelve-factor/twelve-factor/next/UPDATE_FAQ.md). **[V]**
- [Config](https://raw.githubusercontent.com/twelve-factor/twelve-factor/next/content/config.md) still asks for environment
  variables and not for named groups such as "staging". **[V]**
- [Identity](https://github.com/twelve-factor/twelve-factor/issues/9) and
  [telemetry](https://github.com/twelve-factor/twelve-factor/issues/3) are proposals. **[V]**
- [OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html) prefers mounted files to
  variables for secrets; [systemd](https://systemd.io/CREDENTIALS/) notes that child processes inherit variables. **[V]**
- [Phoenix](https://phoenix.hexdocs.pm/releases.html) is the closest model: configuration is read at start, and the release
  runs its own migrations without the build tool. [Spring Boot](https://docs.spring.io/spring-boot/reference/features/external-config.html)
  and [.NET](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/configuration/) let variables override files. **[V]**

## What we found by running an app (before the fixes)

| Setup | Result |
|---|---|
| New app, `KARDIO_SECRET_KEY` set, `profile = "dev"` in the file | `check --deploy`: 0 errors. The server starts in `dev` with a temporary key **[R]** |
| `profile = "prod"`, `base_url` left at `http://127.0.0.1:4000` | `check --deploy`: 0 errors. A request with `Host: shop.example.com` gets 400 **[R]** |
| `path` in `[profiles.dev.db]` and `[profiles.prod.db]` | No error. The server uses the file from `[db]` **[R]** |
| `PORT=4999` | Ignored **[R]** |
| Log events | All on stderr, nothing on stdout, in `dev` and `prod` **[R]** |

The template itself has a `[profiles.test.db]` that does nothing, and `queue = "db"` and `channels = "postgres"` for
production, while the generated server always uses the inline queue and the memory hub (`src/templates.blood`). **[V]**

## Factor by factor

| Factor | Today | Missing | Phase |
|---|---|---|---|
| Codebase | Met | | |
| Dependencies | Lock file with hashes | The app does not pin the Blood version | open |
| Config | Read at start, not compiled in; secrets by `env:` and `file:`; `KARDIO_PROFILE`, `KARDIO_PG_URL` | Variables for the other settings | 3.1 |
| Backing services | Database by URL | Mail, storage, cache, queue | 5.2, 7 |
| Build, release, run | `blood build` gives one binary | Assets and migrations inside it | 7 |
| Processes | Sessions and hub in memory | Shared state | 6, 7, 9 |
| Port binding | Own HTTP server | `PORT` | 3.1 |
| Concurrency | One process, many cores | Separate worker | 7 |
| Disposability | SIGTERM finishes open requests | Durable jobs, proof under load | 7, 7.1 |
| Dev and prod alike | PostgreSQL tests in CI | A local database with one command | 3.1 |
| Logs | One event per line on stdout, JSON in production | A level | 3.1 |
| Admin processes | `kardio db migrate` runs once and ends | From the same release, without the CLI | 7 |

Two processes in one directory also share `var/spool`, where some file names use only shard, connection and request
numbers, so they could collide. **[I]**

## Differences we keep and write down

1. **Defaults stay in a file.** `kardio.toml` is committed and typed, and a variable overrides it. Secrets are better as `file:`.
2. **`dev`, `test` and `prod` stay**, as levels of safety and not as a list of servers. Staging is `prod` with other values.
3. **SQLite on one server is supported.** It keeps state on a local disk and does not grow to a second server.
4. **One process with many cores is the default.** A second process is for a worker or for availability.

TLS stays with the web server in front. Containers are not required.

## What `kardio check --deploy` can and cannot know

- It can see a loopback `base_url`, a key that nothing reads, a driver that does not exist yet, a password in `[db] url`, and a
  file profile other than `prod` when nothing overrides it.
- It cannot see the environment of the real server, connections or applied migrations. The app checks these at start
  (`DEPLOY-04`), and `kardio doctor` does (`HEALTH-02`).

## What we may say

| When | Text |
|---|---|
| Today | "Reads its configuration at start, keeps secrets out of the file, writes one event per line to stdout and finishes open requests on SIGTERM" |
| After 3.1 and 3.2 | "Every framework setting can be changed for each deploy without a rebuild" |
| After 7.1 | "Follows the twelve-factor method, with documented differences", without realtime across processes |
| After 9 | The same without the exception, once two processes share login, jobs and broadcasts in a test |

Requirements: `CONF-02`..`CONF-06`, `OBS-06`, `SCALE-01`. Already planned: `DB-07`, `DB-08`, `BUILD-01`, `DEPLOY-01`,
`DEPLOY-04`, `HEALTH-02`, `OBS-04`, `AUTH-08`, `JOB-09`, `HUB-02`, `LOAD-04`.
