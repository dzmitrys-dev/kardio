# Local development and deployment: does Kardio need an Aspire?

Research note, 2026-12-27. Nothing was compiled or run. Linked statements are sourced. **[I]** marks inference. Sketches are not implemented.

## Short answer

- **Local development: yes, without an app host file.** `kardio dev` reads `kardio.toml`, starts the missing databases and brokers in containers, and wires their URLs.
- **Production: never run this orchestrator there.** Generate standard systemd files that the user owns, plus the Dockerfile already planned in `DEPLOY-01`.
- **No `kardio deploy` over SSH for now.** Kamal already does that job.
- **Dashboard: do not build a separate one.** Use the terminal, JSON status and an optional existing trace viewer first.

## 1. What Aspire is today

| Question | Finding |
|---|---|
| Is it a production runtime? | No. It ["isn't a cloud provider or production runtime"](https://aspire.dev/get-started/what-is-aspire/). The AppHost is a ["development-time orchestration tool"](https://aspire.dev/architecture/overview/). |
| Is the product dev-only? | No. [Publish and deploy](https://aspire.dev/deployment/deploy-with-aspire/) cover Compose, Kubernetes, AKS, Azure Container Apps and App Service. Kubernetes packages are [stable since version 17](https://aspire.dev/whats-new/aspire-17/). |
| How does it deploy? | Publish mode emits files and [orchestrates nothing](https://aspire.dev/architecture/overview/). For Compose, `aspire deploy` [runs `docker compose up`](https://aspire.dev/deployment/docker-compose/). |
| Is the dashboard for production? | It is designed for ["development and short-term diagnostics"](https://aspire.dev/dashboard/standalone/). Yet the Compose integration [includes it](https://aspire.dev/integrations/compute/docker/). |
| What is a warning for us? | Deployment state keeps [secrets in plain text](https://aspire.dev/deployment/deployment-state-caching/) on the developer's machine. |

**Complaints.** One team reported [slow start, hard partial runs and Podman trouble](https://dev.to/nikiforovall/10-lessons-i-learned-from-using-aspire-in-production-5780). A 2023 critic disliked [the extra projects and a private control plane](https://event-driven.io/en/nay_to_aspire/). Both are old, and some points have since been fixed.

## 2. What others teach

| Tool | Take | Avoid |
|---|---|---|
| [Quarkus](https://quarkus.io/guides/dev-services) | A service starts only when no connection is configured | Broad container sharing between apps |
| [Spring Boot](https://docs.spring.io/spring-boot/reference/features/dev-services.html) | Waits for readiness; off in tests; left out of packaged apps | A Compose file the author must write |
| [Encore](https://encore.dev/docs/local-development.md) | Infrastructure comes from code; [each worktree gets its own session](https://encore.dev/docs/local-validation.md) | A large custom platform **[I]** |
| [Compose](https://docs.docker.com/reference/cli/docker/compose/up/) | `--wait`; volumes survive recreation | Repeating facts from `kardio.toml` |
| [process-compose](https://f1bonacc1.github.io/process-compose/health/), [devenv](https://devenv.sh/services/) | Health probes for plain processes | A second required tool |
| [Herd](https://herd.laravel.com/docs/macos/migration-guides/sail) | Native services without Docker | Shipping database builds ourselves |
| [Kamal](https://kamal-deploy.org/docs/installation/) | Health check before traffic switches | Copying it |
| [Score](https://github.com/score-spec/spec) | One model, several outputs | Another file to write |
| [SST](https://sst.dev/docs/live/) | – | Local work that needs AWS |
| [Dagger](https://docs.dagger.io/) | Same checks on laptop and CI | Not a dev environment; `kardio ci` covers this |

[Tilt](https://docs.tilt.dev/product_faq), Skaffold and Garden focus on Kubernetes. That is too heavy for a single-binary app **[I]**.

**Coding agents** need isolation, a ready signal and readable state. Aspire has [`--isolated`](https://aspire.dev/reference/cli/commands/aspire-run/) for worktrees. Its [MCP server](https://aspire.dev/get-started/aspire-mcp-server/) gives logs, traces and restart, but not secret values.

## 3. Proposed design

### Resources come from existing facts

| Fact in `kardio.toml` | `kardio dev` starts |
|---|---|
| `[db] driver = "sqlite"` | Nothing |
| `[db] driver = "postgres"`, no `url` | PostgreSQL |
| `[queue] driver = "db"`, `[channels] adapter = "postgres"` | Nothing extra; same database |
| Redis queue, no `url` (Phase 8) | Valkey |
| RabbitMQ or Kafka events, no `url` (Phase 8) | That broker |
| `[mail] driver = "smtp"`, no server | [Mailpit](https://mailpit.axllent.org/docs/install/docker/) |
| `[services.x] run = "process"` (Phase 11) | A second app process |

```toml
# Sketch
[db]
driver = "postgres"          # no url: kardio dev starts one

[events]
driver = "rabbitmq"

[profiles.prod.db]
url = "env:DATABASE_URL"     # required in production

[profiles.prod.events]
url = "env:EVENTS_URL"

[dev.db]
image = "postgres:17"        # optional; match production
```

```text
# Sketch
kardio dev                   check, start services, migrate, run
kardio dev --split           separate service processes (Phase 11)
kardio dev --traces          add a trace viewer
kardio dev plan --json       what would start, and why
kardio dev status --json     state, ports, health
kardio dev logs [name] --json
kardio dev stop | reset | prune
```

`CLI.md` says `kardio dev` has no `--json`. That rule must allow these subcommands.

### How it works **[I]**

1. Kardio writes `.kardio/dev/compose.yaml` and calls `docker compose` or `podman compose`. It needs no container client of its own, and the file is readable.
2. It waits for health checks. Compose alone waits only until a container is [running, not ready](https://docs.docker.com/compose/how-tos/startup-order/).
3. App processes run directly on the host, so rebuilds stay fast.
4. Pending migrations run automatically only on a database that Kardio started, never on a configured URL.
5. On exit, containers stop and volumes stay. `reset` deletes only volumes with Kardio's label.
6. For other services, an optional user-owned `compose.dev.yaml` is added. Kardio invents no container language.

### Ports, projects and worktrees **[I]**

- The project name is the app name plus a hash of the full path. Compose's default is only [the directory name](https://docs.docker.com/compose/how-tos/project-name/), which can collide.
- Each worktree gets its own containers, volumes and ports. Free ports are chosen once and saved.
- Tests need no containers, so most parallel agents start none.
- `prune` removes leftovers of deleted worktrees.
- Volume names include the PostgreSQL major version. The image [changed its data path in version 18](https://hub.docker.com/_/postgres).

### Without Docker or Podman

- SQLite apps work fully. SQLite stays the default.
- If a server exists, set its URL in the environment or a local file outside git.
- Otherwise `kardio dev` stops with an error that lists these choices. It never swaps PostgreSQL for SQLite or memory, because that hides real differences.
- Podman needs [an external Compose provider](https://docs.podman.io/en/stable/markdown/podman-compose.1.html). `kardio doctor` should check for it.
- Docker Desktop is [paid for larger companies](https://docs.docker.com/subscription/desktop-license/), so Podman must be tested too.
- macOS should work natively. Windows should use WSL2, because the planned runtime uses epoll and kqueue. Neither is verified.

### Dashboard

| Option | Good | Limit |
|---|---|---|
| Own dashboard | Can show jobs and mail | High cost; overlaps `OBS-03` |
| [Aspire standalone](https://aspire.dev/dashboard/standalone/) | Logs, traces, metrics; one container | No process control or jobs view |
| [Jaeger](https://www.jaegertracing.io/docs/latest/getting-started/) | Simple start; in-memory | Trace-focused |
| [otel-tui](https://github.com/ymtdzzz/otel-tui) | Runs in the terminal | Small buffer |

Blood's OpenTelemetry package [exports traces only](https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/pkg/otel/README.md). External viewers will therefore not show Kardio logs or metrics yet.

**Recommendation:** merged terminal logs and JSON status first. `--traces` starts the Aspire dashboard. Jobs, mail and slow queries stay in `kardio.Debug` (`OBS-03`). API-mode apps have no admin panel, so they need a small read-only page there.

## 4. Production decision

| Option | Verdict | Reason **[I]** |
|---|---|---|
| (a) Forbid everything | No | Authors would repeat ports, workers and timeouts by hand |
| **(b) Generate files the user owns** | **Yes** | Standard tools run them; Kardio can disappear |
| (c) Run the orchestrator | **Refuse** | It has no reboot recovery, backups, failover or safe upgrades |
| (d) `kardio deploy` over SSH | Not now | It would own root access, secrets, rollback and server state |

**The one supported option:** one Linux server with systemd, behind Caddy or nginx. `kardio gen deploy` writes units for web, worker, scheduler and split services. A single binary does not need containers there. The Dockerfile serves Kamal, Kubernetes and hosting platforms.

| Concern | Who handles it |
|---|---|
| Crash and reboot | systemd |
| Secrets | [systemd credentials](https://systemd.io/CREDENTIALS/), read through `file:` references; unlike environment variables, child processes do not inherit them |
| Database and backups | The user or a managed service. Kardio generates no production database. |
| TLS | The web server in front |
| Upgrade | New binary, `kardio db migrate`, restart, readiness check. Migrations must also work with the previous version. |
| Rollback | Previous binary; no automatic schema rollback |
| Scaling | Beyond one server, use the Dockerfile and a platform |

Databases are excluded on purpose. Kamal's own accessories are [not updated on deploy and have no zero-downtime path](https://kamal-deploy.org/docs/configuration/accessories/). Fly [no longer maintains](https://docs.fly.io/postgres/getting-started/what-you-should-know) its unmanaged PostgreSQL.

### What is refused

| Rule | Where checked |
|---|---|
| `kardio dev` with a production profile; no override | CLI start, exit 2 |
| `kardio dev` against a remote container engine, unless a flag allows it | CLI start, after resolving the Docker context |
| Production driver without a `url` | `check --deploy` and app start |
| Memory database, inline queue, or log/memory mail in production | `check --deploy` and app start |
| Credentials created by `kardio dev` (reserved user `kardio_dev`) | `check --deploy` and app start |
| Debug page or trace viewer enabled without login | `check --deploy` and app start |
| Orchestrator code or `[dev]` settings in a release binary | `build --release` |

App start must repeat the checks, because `check` cannot see the server's real environment.

**Honest limit:** Kardio cannot know that a machine is "production". Someone can still run `kardio dev` with a dev profile on a server. Loopback-only ports reduce the damage.

## 5. Security notes

- Bind every container port to `127.0.0.1`. Docker publishing is [insecure by default](https://docs.docker.com/engine/network/port-publishing/) and [bypasses ufw](https://docs.docker.com/engine/network/packet-filtering-firewalls/).
- Docker before 28.0.0 can [expose loopback ports to the local network](https://docs.docker.com/engine/network/port-publishing/). `doctor` should warn.
- Never mount the container socket. Control of the Docker daemon is [for trusted users only](https://docs.docker.com/engine/security/).
- Create a random password per project in `.kardio/dev/`. Add that folder to the generated `.gitignore`; today only `test-state.json` is listed.
- Redact passwords in `plan`, `status` and `logs`.
- Pin image versions.

## 6. Phased plan

| Phase | Work |
|---|---|
| 2 | `url` optional in dev; production rules in `check --deploy`; reserve `[dev]` |
| **3.1 (new)** | Local development, below |
| 7 | Worker and scheduler in `kardio dev`; `kardio gen deploy`; `--traces` |
| 8 | Valkey, RabbitMQ, Kafka |
| 10 | `OBS-03` page, including API mode |
| 11 | `--split`; one unit per service |
| 12 | Read-only status and logs in `kardio mcp` |

### Phase 3.1: Local development

**Goal:** after cloning an app, one command gives a running app with its database.
**Depends on:** Phases 2 and 3. **Takes `DEV-01` from Phase 7**, because every later phase benefits from it.

**Success criteria**

1. A new PostgreSQL app runs with `kardio dev` and no edits.
2. A SQLite app runs with no container engine installed.
3. A configured `url` means no container starts and no automatic migration runs.
4. Two worktrees of one app run together with separate data and ports.
5. Data survives a restart; `reset` removes only this project's volumes.
6. A failed check keeps the last working app running.
7. Without an engine, the error names each fix and exits 2.
8. All published ports are loopback-only, verified by a test.
9. A production profile is refused, and a release binary contains no orchestrator code.

**Requirement drafts**

- **DEV-02**: `kardio dev` derives services from `kardio.toml` and starts only those without a URL.
- **DEV-03**: Projects and worktrees have separate names, ports, volumes and passwords.
- **DEV-04**: `plan`, `status` and `logs` have stable, redacted JSON.
- **DEV-05**: `kardio dev` refuses production profiles and, by default, remote engines.
- **DEV-06**: `compose.dev.yaml` adds services Kardio does not know.
- **DEPLOY-03**: `kardio gen deploy` writes user-owned systemd and web server files that match `kardio.toml`.
- **DEPLOY-04**: Release apps refuse to start with missing URLs, dev credentials or memory drivers.

## 7. Limits

It must not become:

- a container engine, a Compose replacement or a plugin marketplace;
- a cloud provisioning tool or a Kubernetes generator;
- a production supervisor or database manager;
- a requirement for tests or `kardio check`.

A new built-in service is added only when a Kardio driver uses it.

## 8. Risks, and what to prototype first

**Prototype**

1. Start, health wait and port discovery through both Docker and Podman.
2. Clean child-process shutdown from Blood after Ctrl+C and after a crash.
3. systemd socket activation with Blood's HTTP server, to queue requests during a restart. WebSockets will still reconnect.

**Risks**

- Podman Compose providers may behave differently.
- Many worktrees with brokers may use much memory. Measure it.
- A container must bind to a non-loopback address. The planned TLS check rejects that unless a proxy is declared, so the Dockerfile needs a clear rule.
- Generated deploy files can go stale. Use the existing manifest hashes.

**Not verified**

- Blood on Windows, and socket activation in Blood.
- `file:` references with systemd credentials.
- Current developer opinion on Aspire 17.
- Railway and Skaffold in depth.

**Open questions**

1. Should local URLs live in environment variables or a git-ignored `kardio.local.toml`?
2. Is WSL2 enough for Windows?
