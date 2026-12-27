# What to borrow from Spring Cloud, Consul and similar systems

Research note, 2026-12-27. Nothing was compiled or run. Linked statements are sourced. **[I]** marks inference. Sketches are not implemented.

## Short answer

- **Borrow habits, not servers.** A Kardio app on one to ten servers needs no config server, registry or gateway **[I]**.
- **Most patterns are already planned:** jobs, outbox, health, tracing, rate limits, contracts.
- **The real gaps are ordinary:** an outbound HTTP client, typed app settings, error reports, translations, CSV, webhooks and idempotency keys.
- **No new phase is needed.** 17 draft requirements fit Phases 3, 5, 7, 10, 11 and 12.
- **Consul, Kubernetes, Vault and meshes connect through DNS, files and HTTP.** Kardio needs no client for them.

## 1. What to take

"Default" means always on. "Optional" adds nothing until used.

| Pattern | From | Already covered? | Proposal | Author writes | Phase |
|---|---|---|---|---|---|
| Outbound calls: timeout, retry budget, bulkhead | Polly, Laravel | Only between services (SVC-04) | **Default.** One client for outside APIs (OUT-01) | One config block | 5 |
| Database timeouts | PostgreSQL | No | **Default.** All four are [off in PostgreSQL](https://www.postgresql.org/docs/current/runtime-config-client.html) (DB-06) | Nothing | 3 |
| Load shedding | go-zero, SRE | HTTP-07 | Keep | Nothing | 2 |
| Typed settings | Spring Boot | Partly: SEC-03 | **Default.** Checked at start (CONF-01) | One line per value | 5 |
| Secret rotation | Vault | SEC-03 | Keep; restart to rotate | `file:` or `env:` | 5 |
| Cache stampede protection | .NET HybridCache | No | **Default.** One loader per key per process (CACHE-03) | Nothing | 5 |
| HTTP idempotency keys | Stripe, IETF draft | Jobs only (JOB-05) | **Optional** per route (HTTP-14) | One word | 5 |
| Translations | Rails | v2 (ECO-02) | **Move to v1** (I18N-01) | One file per language | 5 |
| Webhooks, both ways | Standard Webhooks | No | **Optional** (HOOK-01, HOOK-02) | One function, one secret | 7 |
| Metrics, build info, log level | Actuator | Partly: OBS-02 | **Default**, on a private address (OBS-04) | Nothing | 7 |
| Error reports | Sentry, Pulse | Dev only (OBS-03) | **Optional** (OBS-05) | One line | 7 |
| One-off data tasks | Spring Cloud Task, [Shopify](https://github.com/Shopify/maintenance_tasks) | Partly: JOB-06 | **Optional** (JOB-11) | One function | 7 |
| Feature flags | Pennant, OpenFeature | v2 (ECO-03) | **Optional** small core (FLAG-01) | One line | 7 |
| Audit log | Laravel packages | Admin only (ADMIN-05) | **Optional** for app writes (AUDIT-01) | One word on the model | 10 |
| Module boundaries | Spring Modulith | Partly: SVC-06 | **Default** check (SVC-07) | Nothing | 11 |
| Service identity | Consul intentions | No | **Optional** signed calls (SVC-08) | One line | 11 |
| API deprecation | [RFC 9745](https://www.rfc-editor.org/rfc/rfc9745.html) | Partly: API-01 | **Optional** headers (API-03) | One date | 12 |

**Already planned, nothing to add:**

| Pattern | Requirement |
|---|---|
| Live and ready checks | HEALTH-01, HEALTH-02 |
| Tracing | OBS-01, OBS-02 |
| Contract tests | SVC-05, SVC-06, EVT-04 |
| Outbox, inbox, event bus | DB-03, JOB-08, EVT-01..04 |
| Scheduled jobs | JOB-02, JOB-04 |
| Tenant scoping | AUTHZ-02 |
| Files | FILE-01..03 |

### Details that matter

- **Retries.** .NET's standard handler [retries every HTTP method by default](https://learn.microsoft.com/en-us/dotnet/core/resilience/http-resilience), including POST. Kardio should retry only safe or marked calls, in one layer.
- **Outbound safety.** Blood's client already [blocks private addresses and has timeouts](https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/pkg/http/README.md). Build on it.
- **Cache.** HybridCache protects [one instance, not the whole cluster](https://learn.microsoft.com/en-us/aspnet/core/performance/caching/hybrid?view=aspnetcore-10.0). With ten servers that means at most ten loads **[I]**, which is enough.
- **Idempotency.** The header is still [an IETF draft](https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/). It suggests 400 for a missing key, 409 for a running request and 422 for a changed body. Save the key in the same transaction as the change **[I]**.
- **Webhooks.** Follow [Standard Webhooks](https://raw.githubusercontent.com/standard-webhooks/standard-webhooks/main/spec/standard-webhooks.md): signed id, timestamp and body, with retries over days. Stripe warns of [duplicates and changed order](https://docs.stripe.com/webhooks). Verify, store, answer 2xx, then run a job.
- **Readiness.** Spring adds [no external checks by default](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html). If every server checks one shared database, one fault removes them all **[I]**. Optional services should never fail readiness.
- **Flags.** Pennant [stores the first answer per user](https://laravel.com/docs/13.x/pennant), so a rollout stays stable. Kardio needs on, off, percentage and an allow list.

## 2. What to refuse

| Pattern | Why |
|---|---|
| Config server, live reload of everything | Restart with drain is simpler **[I]**. Spring's own refresh is [unsupported in native images and can break a connection pool](https://docs.spring.io/spring-cloud-commons/reference/spring-cloud-commons/application-context-services.html). Only flags and log level change live. |
| Own service registry | DNS and the web server do this. |
| Client-side load balancing | A proxy or the platform balances. |
| API gateway | Caddy, nginx or Traefik already sit in front. |
| Circuit breaker in v1 | It can [turn partial failures into complete ones](https://brooker.co.za/blog/2022/02/16/circuit-breakers.html). AWS prefers [a local retry limit](https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter). |
| Hedging, adaptive concurrency | Need tuning; see [microservices](microservices.md). |
| General distributed lock | DX-02, unique jobs and the cron leader lock cover common cases. A safe lock needs [fencing tokens](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html). |
| Saga or workflow engine | JOB-06 checkpoints first. DBOS shows it [can work with only PostgreSQL](https://docs.dbos.dev/architecture), but requires deterministic code. |
| Automatic fallback | Amazon [avoids it](https://builder.aws.com/content/3EuS9Sakq7L3VLQIF3qzfMfke1Y/avoiding-fallback-in-distributed-systems) because it is hard to test. `fails` makes the author choose. |
| mTLS in Kardio | Blood has no client certificates. |
| Billing | Provider rules change often **[I]**. OUT-01 and HOOK-01 give the base for a package. |
| Search engine | PostgreSQL has [stemming, ranking and indexes](https://www.postgresql.org/docs/current/textsearch-intro.html). Write a guide; ECO-01 stays. |

## 3. Integration points only

| System | How it connects | Kardio code |
|---|---|---|
| Kubernetes | [Service DNS names](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/), health routes, mounted files | None |
| Consul | [DNS](https://developer.hashicorp.com/consul/docs/discover/dns), or [Traefik reading its catalog](https://doc.traefik.io/traefik/providers/consul-catalog/) | None |
| etcd, ZooKeeper, Nacos, Eureka | Only behind a proxy or platform | None |
| Vault, OpenBao | [Vault Agent writes secrets to files](https://developer.hashicorp.com/vault/docs/agent-and-proxy/agent); OpenBao's agent was not checked | `file:` |
| systemd | [Credentials](https://systemd.io/CREDENTIALS/); fixed while the service runs | `file:` |
| Istio, Linkerd | Istio ambient mode adds mTLS [without changing pods](https://istio.io/latest/docs/ambient/overview/) | None |
| Temporal, Restate | An external service called through OUT-01 | None |
| Prometheus | Reads `/metrics` | OBS-04 |

**Licence.** HashiCorp's BSL [allows production use](https://www.hashicorp.com/en/bsl) but not a paid competing product, hosted or embedded. Each version becomes MPL 2.0 after four years. [OpenBao](https://github.com/openbao/openbao) is MPL 2.0. Kardio should link neither.

**Spring's lesson.** Hystrix, Ribbon and Zuul 1 went into [maintenance mode in 2018](https://spring.io/blog/2018/12/12/spring-cloud-greenwich-rc1-available-now). Sleuth's core [moved to Micrometer](https://github.com/spring-cloud/spring-cloud-sleuth). Apps tied to those APIs had to migrate **[I]**. DNS, files and HTTP last longer.

## 4. Failures caused by hidden magic

| Failure | Lesson |
|---|---|
| Roblox was [down for 73 hours](https://about.roblox.com/newsroom/2022/01/roblox-return-to-service-10-28-10-31-2021). One Consul cluster served discovery, health, locks and KV, and monitoring depended on it. | No shared control service; monitoring must not depend on what it watches |
| Cloudflare spread [an oversized generated file to every machine](https://blog.cloudflare.com/18-november-2025-outage/), and the proxy crashed. | Validate live values; keep the last good one |
| Google Cloud replicated [a policy with blank fields within seconds](https://status.cloud.google.com/incidents/ow5i3PPK96RduMcb1SsW). There was no flag, and restarts had no random backoff. | Gradual rollout; jitter everywhere |
| Three attempts at each of five layers give [243 times the load](https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter). | Retry in one layer, with a budget |
| Wiz found misconfigured Actuators in [24% of environments that expose them](https://www.wiz.io/blog/spring-boot-actuator-misconfigurations). | Private address; never serve memory dumps or environment values |
| Spring Boot [allows lazy loading in views by default](https://docs.spring.io/spring-boot/reference/data/sql.html). | Already refused in Kardio |
| A library on the classpath can [create an in-memory database](https://docs.spring.io/spring-boot/reference/using/auto-configuration.html). | DEPLOY-04 draft refuses this in production |

## 5. Sketch of `kardio.toml`

```toml
# SKETCH: not implemented, names not final
[settings]                          # the app's own typed values
support_email = "help@example.test"

[http_client.stripe]
url = "https://api.stripe.com"
token = "env:STRIPE_KEY"

[webhooks.stripe]
secret = "env:STRIPE_WEBHOOK_SECRET"

[flags]
new_checkout = "off"                # start value; changed with the CLI or admin

[ops]
bind = "127.0.0.1:4001"             # /metrics and /info

[services.billing]
run = "process"
url = "http://billing:4000"         # any DNS name
```

## 6. Missing batteries, ranked

The last column compares monthly Packagist installs with [Laravel itself (33.4M)](https://packagist.org/packages/laravel/framework/stats). Installs include CI and indirect use, so this is weak evidence. The order is a judgement **[I]**.

| # | Gap | Signal |
|---|---|---|
| 1 | Outbound HTTP client with test fakes | [Built into Laravel](https://laravel.com/docs/13.x/http-client) |
| 2 | Typed app settings | Built into Spring Boot |
| 3 | Production error reports | [Sentry, 33%](https://packagist.org/packages/sentry/sentry-laravel/stats) |
| 4 | Translations | [Built into Rails](https://guides.rubyonrails.org/i18n.html) |
| 5 | CSV import and export | [Excel package, 25%](https://packagist.org/packages/maatwebsite/excel/stats) |
| 6 | Audit log outside admin | [Activity log, 20%](https://packagist.org/packages/spatie/laravel-activitylog/stats) |
| 7 | Webhooks and idempotency keys | [Webhook client, 4%](https://packagist.org/packages/spatie/laravel-webhook-client/stats) |
| 8 | Feature flags | [Pennant, 9%](https://packagist.org/packages/laravel/pennant/stats) |
| 9 | One-off data tasks | Shopify's gem |

Outside core: [search, 12%](https://packagist.org/packages/laravel/scout/stats), and [billing, 10%](https://packagist.org/packages/laravel/cashier/stats).

Translations should come before login pages and admin. Adding them later means editing every screen **[I]**.

## 7. Plan

Phase 2 is already being built, so it stays unchanged.

| Phase | New success criterion |
|---|---|
| 3 | A slow query or forgotten transaction ends at a default limit with a typed error. |
| 5 | With an outside API down, retries stay within budget and other routes keep responding. Tests fail on any call that is not faked. |
| 5 | A missing or mistyped setting stops the start and names its key. |
| 5 | A hundred parallel misses on one key run one load per process. |
| 5 | Repeating a request with the same key changes data once. |
| 7 | A webhook delivered twice runs its job once. |
| 7 | A flag changes on all servers within seconds without a restart; if the database is down, the last value stays. |
| 10 | A model marked as audited records who changed what, in the same transaction. |
| 11 | `kardio check` rejects module cycles and use of another module's tables, even in one process. |

### Draft requirements

- **DB-06**: Statement, lock, idle and transaction timeouts have safe defaults.
- **OUT-01**: `kardio.HttpClient` appears in `needs` and has typed errors. It has a deadline, a per-host limit and a retry budget. It retries only safe or marked calls and has a memory layer.
- **CONF-01**: `[settings]` becomes a typed value at build time and is validated at start.
- **CACHE-03**: `get_or_load` runs one loader per key per process; serving old data on error is an explicit option.
- **HTTP-14**: A route marked idempotent stores key, body hash and response with the data change.
- **I18N-01**: One catalog file per language; `kardio check` reports missing keys. Replaces ECO-02.
- **HOOK-01**: Incoming webhooks are verified on the raw body, stored once and handled by a job.
- **HOOK-02**: Outgoing webhooks use the outbox, signatures, retries with jitter, and replay.
- **OBS-04**: `/metrics` and `/info` listen on a private address; a log level change expires by itself.
- **OBS-05**: Production errors are grouped, redacted and sent by mail or an optional package.
- **JOB-11**: One-off tasks run once, resume after a deploy and can be slowed down.
- **FLAG-01**: Typed flags live in the app database, with percentage rollout and an owner. An OpenFeature adapter is a separate package. Replaces the core of ECO-03.
- **AUDIT-01**: The admin audit log also covers marked models changed by app code.
- **DATA-01** (Phase 10): CSV import and export stream rows, reuse model validation and report errors by row.
- **SVC-07**: Module cycles and foreign table access fail `kardio check`.
- **SVC-08**: Calls between services can carry a short-lived signed identity.
- **API-03**: A route group can declare deprecation and end dates.

**If time is short:** take DB-06, OUT-01, CONF-01, CACHE-03 and I18N-01 first. Later phases build on them **[I]**.

## 8. Risks and prototypes

**Risks**

- **Outbound TLS.** Blood's TLS is unaudited, and its README says not to use it in production. The web server in front does not protect outgoing calls. One option is a local proxy that adds TLS, set through `url` **[I]**.
- **Signed calls** prove the caller but do not encrypt. They also use unaudited code.
- **Phase 7** already has 20 requirements. Moving `DEV-01` to Phase 3.1 helps, but it still needs several plans.
- **Flags grow old.** `kardio check` should report flags past their end date.
- **Live values** need a small background database query. It must be off when flags are unused.

**Prototype first**

1. OUT-01 over Blood's pooled client, including cancellation and a TLS proxy.
2. Typed settings generated from `kardio.toml`.
3. An idempotency key and response saved in one transaction, on PostgreSQL and SQLite.

## 9. Not verified

- Whether Blood's HTTP client works with a local TLS proxy.
- Consul's DNS rules for unhealthy services, and current Consul Community Edition support terms.
- Nacos, Nomad, Linkerd, NATS, Encore, NestJS and go-zero were not studied again for this note.
- Real demand among Blood developers; install counts come from PHP.
- All default limits; they need load tests.
