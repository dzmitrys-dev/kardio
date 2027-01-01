# Load tests and "production-ready"

Research note, 2026-12-31. Nothing was run for it. Labels: **[V]** read in the linked source, mostly through a tool
that summarizes pages, so check the wording before you quote it; **[I]** our inference; **[N]** not verified.

## Short answer

- No phase of the roadmap measures Kardio under load. Phase 7.1 adds that. A small baseline starts in Phase 3.2.
- "Optimized for high load" needs published measurements. None exist today.
- "Production-ready" needs more than speed: a stable Blood, real apps, and tested upgrades and recovery.

## How others measure

- **Open loop.** Requests arrive at a fixed rate, whether or not the server keeps up. Envoy asks for this, and warns to
  [never measure latency at maximum load](https://www.envoyproxy.io/docs/envoy/latest/faq/performance/how_to_benchmark_envoy). **[V]**
- **Long and repeated runs.** PostgreSQL asks for [minutes, sometimes hours](https://www.postgresql.org/docs/current/pgbench.html).
  Go compares [10 or more interleaved runs](https://pkg.go.dev/golang.org/x/perf/cmd/benchstat) with confidence intervals. **[V]**
- **Named hardware.** ASP.NET Core [runs daily](https://github.com/aspnet/Benchmarks) on machines it lists. **[V]**
- **More client machines.** Phoenix used [about 45](https://phoenixframework.org/blog/the-road-to-2-million-websocket-connections) for its
  test with two million connections. **[V]**
- **After TechEmpower.** Its archive notice [names no successor](https://github.com/TechEmpower/FrameworkBenchmarks/issues/10932).
  [HttpArena](https://github.com/MDA2AV/HttpArena) is an active candidate. It runs server and load
  [on one host](https://www.http-arena.com/docs/hardware/), so it is outside evidence, not proof. **[V/I]** On
  2027-01-01 it had three Blood entries, all of them engines and none a framework. **[V]**

## Tools

| Tool | Open loop | HTTP/2 | SSE, WebSocket | For CI |
|---|---|---|---|---|
| [k6](https://grafana.com/docs/k6/latest/using-k6/scenarios/concepts/open-vs-closed/) | yes | yes | extension, built in | [thresholds and exit code](https://grafana.com/docs/k6/latest/using-k6/thresholds/) |
| [vegeta](https://github.com/tsenart/vegeta) | yes | yes, also h2c | not mentioned | JSON |
| [oha](https://github.com/hatoo/oha) | with `-q --latency-correction` | yes | not mentioned | JSON |
| [h2load](https://nghttp2.org/documentation/h2load.1.html) | rate per client | yes | not mentioned | JSON |

**Choice [I]:** k6 is the main tool and vegeta checks its numbers. A k6 run with
[dropped iterations](https://grafana.com/docs/k6/latest/using-k6/scenarios/concepts/dropped-iterations/) does not count, because the
planned load never arrived. `pgbench` shows the ceiling of the database alone.

## What to test besides speed

- **Overload.** Go [far past the breaking point](https://builder.aws.com/content/3Eun1EEyX6p2e3VYNyRLSJzLuMV/using-load-shedding-to-avoid-overload).
  Successful requests per second must level off, not collapse. Google also checks
  [recovery without help](https://sre.google/sre-book/addressing-cascading-failures/). **[V]**
- **Slow clients.** [slowhttptest](https://github.com/shekyan/slowhttptest) sends slow headers, bodies and reads. **[V]**
- **A slow or absent database.** [Toxiproxy](https://github.com/Shopify/toxiproxy) adds delays, resets and outages. **[V]**
- **HTTP/2.** [h2spec](https://github.com/summerwind/h2spec) checks the protocol. **[V]**
- **Hours of load.** A [soak test](https://learn.microsoft.com/en-us/azure/well-architected/performance-efficiency/performance-test) finds leaks. **[V]**

No published pass limits were found for connection storms or for one busy route that slows the others. **[N]**

**First suspect [I].** Kardio allows 64 requests at once (`max_in_flight`, `src/config.blood`). One slow query pattern could
take every place, so the whole app answers 503.

## A gate on free GitHub runners

- Public repositories get [4 CPUs and 16 GB](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), and
  [6 hours per job](https://docs.github.com/en/actions/reference/limits). **[V]**
- Timings are noisy. CodSpeed, a vendor, measured [2.66% variation](https://codspeed.io/blog/benchmarks-in-ci-without-noise): a 2% gate gives
  45% false alarms. **[V]**
- Counted instructions are [nearly constant](https://pythonspeed.com/articles/consistent-benchmarking-in-ci/), but do not show waiting. **[V/I]**
- `blood profile --compare` [exits 2](https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/perf.md) when instructions, allocations or
  copies rise. **[V]** Whether it works on a GitHub runner: **[N]**, check this first.
- One free runner is not a separate load machine. Claims about high load need a second machine.

## What we may say, and when

| Evidence | Claim |
|---|---|
| Today | "Bounded queues and timeouts. Not load tested." |
| Baseline of Phase 3.2 | "Measured: X requests per second at p99 Y on this hardware", with raw data |
| Phase 7.1 passed | "Tested under overload, slow clients and database failure", with links |
| Separate load machine and an outside run | "Tested for high load", with the workload named |
| Apps of other people | "Used in production by ...", with permission |
| Conditions for 1.0 in `STABILITY.md` met | "Production-ready", for a stated scope |

Never "fastest", and never "production-grade" without a scope.

## AWS-LC does not review Kardio

- Blood 0.0.28 calls crypto, TLS "and their bindings" unaudited, and says
  [do not use in production](https://github.com/anomalyco/blood/releases/tag/v0.0.28). The README of its development branch calls AWS-LC audited. **[V]**
- We found formal proofs for [parts of AWS-LC](https://github.com/awslabs/aws-lc-verification) and FIPS certificates for some releases, but no
  public third-party audit, and Blood claims no FIPS validation for its build. **[V/N]**
- Whatever its status, a cryptography library covers hashes, signatures and encryption. It says nothing about Kardio's own
  sessions, CSRF, access rules, SQL, uploads or HTTP parsing, where web apps are usually attacked. **[I]**
- Blood says its ownership checker
  ["still accepts some unsafe programs"](https://github.com/anomalyco/blood/blob/v0.0.26/.github/SECURITY.md). **[V]**

The CNCF asks graduating projects for [a third-party security review](https://github.com/cncf/toc/blob/main/.github/ISSUE_TEMPLATE/template-graduation-application.md)
and three independent adopters. **Decision of the owner, 2026-12-31:** an outside security review is not a condition for Kardio
1.0. Therefore Kardio never says or implies that it was audited.
