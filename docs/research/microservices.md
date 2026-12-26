# Microservices on Kardio: research note

Date: 2026-12-27. Read-only research; nothing was compiled or benchmarked. Blood READMEs were read on the `dev` branch and may differ from 0.0.23.

## Summary

- **Stance:** monolith-first. Module boundaries are Blood `service`s that can later run in another process.
- **The key idea looks feasible.** Blood already derives a router and typed client from a `service`. The missing piece is a generated *remote layer*.
- **Remoteness must be in the signature from day one.** A layer can narrow `fails` but never widen it, so a boundary service declares `kardio.RemoteError` even while it is local.
- **Do not copy** Service Weaver's hidden retries, or any promise that splitting is free. Data ownership, transactions and version skew still cost work.

## 1. What others made easy, and what it cost

Verified facts, unless marked otherwise.

| System | What is easy | Cost or regret |
|---|---|---|
| Encore | Calls [look like function calls](https://encore.dev/docs/go/primitives/api-calls); [one process or one per service](https://encore.dev/docs/platform/infrastructure/configuration) is a setting | That model is now "v1". The newer SDK uses [manifests and generated clients](https://encore.dev/docs/migrate-from-v1.md) |
| Service Weaver | Components run locally or remotely from one binary | [Archived](https://github.com/ServiceWeaver/weaver): adoption required rewriting large parts of existing applications |
| Dapr | Language-neutral, with [built-in invocation retries](https://docs.dapr.io/operations/resiliency/policies/default-policies/) | A sidecar per service |
| Aspire | [One AppHost file, one command, one dashboard](https://aspire.dev/get-started/first-app/) | [Not a production runtime](https://aspire.dev/get-started/what-is-aspire/) |
| Spring Cloud OpenFeign | Annotated interface as client | [Feature-complete; retries off by default](https://docs.spring.io/spring-cloud-openfeign/reference/spring-cloud-openfeign.html) |
| Quarkus | Interface client; [annotations for timeout and retry](https://quarkus.io/guides/smallrye-fault-tolerance) | [Base URL is mandatory](https://quarkus.io/guides/rest-client) |
| go-zero | [Shedding and breaking with little configuration](https://raw.githubusercontent.com/zeromicro/go-zero/master/readme.md) | Own `.api` contract language |
| Kratos | Generates [HTTP, gRPC and OpenAPI](https://go-kratos.dev/docs/getting-started/start/) | Hand-written DTO conversion across service, biz and data layers |
| goa | [Design DSL generates transport and clients](https://goa.design/docs/) | Design and implementation are separate sources |
| Connect | One server speaks [gRPC, gRPC-Web and curl-friendly JSON](https://connectrpc.com/docs/introduction/) | Schema and codegen step |
| Twirp, Tonic | [Generated clients and servers](https://twitchtv.github.io/twirp/docs/intro.html) | [Codegen toolchain](https://raw.githubusercontent.com/hyperium/tonic/master/README.md) |
| Smithy | [Protocol-agnostic models](https://smithy.io/2.0/index.html) | Another language to learn |
| tRPC | [Designed for TypeScript monorepos](https://trpc.io/docs/concepts) | Weaker guarantees [outside a monorepo](https://trpc.io/docs/faq) |
| NestJS | [Swappable transports](https://raw.githubusercontent.com/nestjs/docs.nestjs.com/master/content/microservices/basics.md) | Response type asserted by the caller; timeouts are opt-in |
| Moleculer | Many resilience features | [Retry, breaker and bulkhead are off by default](https://moleculer.services/docs/0.14/fault-tolerance) |
| Ballerina | [Remote calls have their own `->` syntax](https://ballerina.io/why-ballerina/cloud-native/) | A whole new language |
| Erlang | Location-transparent pids | [Clear text by default; cookies are not cryptographic security](https://www.erlang.org/doc/system/distributed.html) |
| Spring Modulith | [Verified module dependencies](https://docs.spring.io/spring-modulith/reference/fundamentals.html); [durable events](https://docs.spring.io/spring-modulith/reference/events.html) | Splitting is still manual (inference) |

**Experience reports**

- Shopify [splits only for good reasons](https://shopify.engineering/shopify-monolith), such as read-heavy storefront traffic and card data. Packwerk checks boundaries but [ignores method calls](https://raw.githubusercontent.com/Shopify/packwerk/main/README.md).
- Prime Video merged *one* monitoring tool into a single process and [reported 90% lower cost](https://www.infoq.com/news/2023/05/prime-ec2-ecs-saves-costs) (secondary source; the original post now redirects).
- Fowler advises [monolith first](https://martinfowler.com/bliki/MonolithFirst.html), but calls the evidence sparse.

**The HotOS paper.** [Ghemawat et al.](https://sigops.org/s/conferences/hotos/2023/papers/ghemawat.pdf) propose a modular monolith, runtime placement and atomic rollouts. For an 11-service demo at 10,000 QPS:

| Setup | Cores | Median latency |
|---|---|---|
| gRPC baseline | 78 | 5.47 ms |
| Prototype, not co-located | 28 | 2.66 ms |
| Prototype, one process | 9 | 0.38 ms |

The paper says its model does *not* solve the fundamental problems of distributed systems.

## 2. Local or remote, chosen in config

### Where transparency fails

[Waldo et al.](https://dthain.github.io/distsys-fa21/papers/Waldo1997_Chapter_ANoteOnDistributedComputing.pdf) name latency, memory access, partial failure and concurrency. Latency is the least fundamental. Partial failure cannot be masked, because the caller may not know whether the work happened. They also warn that treating *every* interface as remote makes local code needlessly hard.

Service Weaver confirms this. A `RemoteCallError` [does not mean the method never ran](https://raw.githubusercontent.com/ServiceWeaver/weaver/main/website/docs.md), and calls may be retried automatically unless marked otherwise.

### What Blood already has (verified)

- [`@derive(http.Api)`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/http/README.md) on a `service` generates a router, a typed client and socket-free tests through `http.Call.Loopback`.
- A deriver [can emit layers](https://raw.githubusercontent.com/anomalyco/blood/dev/std/meta.blood), including one that implements the deriving service. It cannot emit a new service.
- Layer operations [may narrow or omit `fails`](https://raw.githubusercontent.com/anomalyco/blood/dev/docs/guide/effects.md), and a `catch` must be exhaustive.
- Blood 0.0.23 signatures include `http.ApiContract`, which holds endpoints, parameters and errors and has an `openapi` function.

### Design that follows (inference)

1. Only *boundary* services carry `kardio.RemoteError`. Internal services stay plain, which answers Waldo's objection.
2. The local layer omits the error; the generated `Remote` layer uses it. Callers compile unchanged in both placements.
3. The error separates `NotSent`, `Overloaded`, `TimedOut`, `OutcomeUnknown` and `Incompatible`. Only the first is always safe to retry.
4. The deriver refuses borrowed views and non-serialisable types in boundary signatures.
5. `kardio check` rejects boundary calls inside `kardio.Db.transaction`, because a remote call cannot join it.

**Versioning.** One binary with several roles gives one build, not atomic rollout: old and new pods still meet during a rolling update. Send a contract hash, and apply compatibility rules when hashes differ.

## 3. Contracts

**Recommendation:** code-first. The Blood `service` is the only source, and JSON over HTTP is the v1 wire format.

- `kardio sync` writes a contract snapshot, which is committed. `kardio check` compares it with the main branch, as [`buf breaking`](https://buf.build/docs/breaking/) does with Git.
- Breaking changes: removing an operation, changing a type, or adding a required field. An unknown new failure decodes to `RemoteError`.
- Protobuf suits a later binary format, but [field numbers must never be reused](https://protobuf.dev/programming-guides/proto3/), so numbers would have to live in the snapshot.
- Clients in other languages come from OpenAPI (API-01, API-02). [AsyncAPI](https://www.asyncapi.com/docs/concepts/asyncapi-document) can follow once events exist.
- Across a workspace, `kardio map` adds `service -> operation -> caller -> tables`. `kardio check` adds cycles, tables used by two services, and call chains deeper than a limit.

## 4. Reliability defaults

| Concern | What sources say | Proposed Kardio default |
|---|---|---|
| Deadline | gRPC [sets none](https://grpc.io/docs/guides/deadlines/); SRE says [set it high in the stack and propagate](https://sre.google/sre-book/addressing-cascading-failures/) | Always on; send the remaining time |
| Retries | SRE: [3 attempts, 10% client budget](https://sre.google/sre-book/handling-overload/). Finagle: [about 20% plus 10/s](https://twitter.github.io/finagle/guide/Clients.html). Envoy: [20% budget](https://www.envoyproxy.io/docs/envoy/latest/api-v3/config/cluster/v3/circuit_breaker.proto). AWS: [one layer only, jitter, token bucket](https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter) | One retry, 10% budget, only for `NotSent` or idempotent operations |
| Idempotency | [Caller-supplied key, recorded atomically with the change](https://aws.amazon.com/builders-library/making-retries-safe-with-idempotent-APIs/) | Generated key; stored with the outbox tables |
| Overload | [Reject early](https://builder.aws.com/content/3Eun1EEyX6p2e3VYNyRLSJzLuMV/using-load-shedding-to-avoid-overload) | HTTP-07 limits, plus an in-flight cap per dependency (bulkhead) |
| Circuit breaker | AWS warns of modal behaviour that is hard to test | None in v1 |
| Adaptive concurrency | Envoy's filter [needs tuning](https://www.envoyproxy.io/docs/envoy/latest/configuration/http/http_filters/adaptive_concurrency_filter) | Later |
| Hedging | gRPC: [per-method configuration](https://grpc.io/docs/guides/request-hedging/) | Later, opt-in, reads only |
| Events | [Outbox, with idempotent consumers](https://microservices.io/patterns/data/transactional-outbox.html) | JOB-08 |
| Sagas | Durable execution [requires deterministic code](https://docs.temporal.io/workflows) | Not in v1; use jobs |

**Load balancing.** Kubernetes balances connections, so [one HTTP/2 connection pins a client to one pod](https://kubernetes.io/blog/2018/11/07/grpc-load-balancing-on-kubernetes-without-tears/), and gRPC's default policy [does not balance](https://grpc.io/docs/guides/custom-load-balancing/). Start with pooled HTTP/1.1 or a mesh.

## 5. Kardio versus the platform

| Kardio | Platform |
|---|---|
| Typed calls, deadlines, retry budget | Scheduling, scaling, rollout |
| Trace propagation, health, drain | DNS and load balancing |
| Logical service names in config | Workload identity and mTLS |
| Local multi-service run, tests | Edge TLS, secrets storage |

- **Identity:** `pkg/tls` has [no client certificates](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/tls/README.md), so Kardio cannot offer mTLS itself. A mesh can [add it without code changes](https://istio.io/latest/docs/concepts/security/), and a sidecar fits Kardio's loopback default. Istio defaults to permissive mode, so document `STRICT`. Encore instead [signs calls with HMAC](https://encore.dev/docs/service-communication). Signing proves the caller but does not encrypt.
- **Drain:** Kubernetes allows [30 seconds by default](https://kubernetes.io/docs/concepts/workloads/pods/pod-termination/), so `drain_ms` must be shorter.

## 6. Blood building blocks

| Package | Useful | Real limits |
|---|---|---|
| [`http`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/http/README.md) | Derived APIs, pooling, timeouts, HTTP/2 | No load balancing documented; **a trap in a handler exits the whole process** |
| [`grpc`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/grpc/README.md) | Deadlines, streaming | No pooling, retry, balancing, health checks or handler parallelism; single-owner channels |
| [`proto`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/proto/README.md) | Codec, unknown fields | No JSON mapping documented |
| [`otel`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/otel/README.md) | `traceparent`, OTLP/HTTP | Traces only; no metrics or logs |
| [`jsonrpc`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/jsonrpc/README.md) | Codec, batching | No transport or timeouts |
| [`jwt`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/jwt/README.md) | HMAC, EdDSA | No JWKS; unaudited |
| [`workspace.blood`](https://raw.githubusercontent.com/anomalyco/blood/dev/docs/guide/packages.md) | Members, capability limits | No codegen hooks documented |

**Inference:** `pkg/grpc` does not fit Kardio's worker pool today; use `pkg/http`. The trap behaviour is a genuine reason to isolate risky modules in their own process.

## 7. Performance

- Co-location is the largest gain: see the HotOS table.
- Fan-out multiplies the tail. If 1% of calls are slow, a request that waits for 100 of them is slow 63% of the time (1 − 0.99^100). [The Tail at Scale](https://research.google/pubs/the-tail-at-scale/) covers mitigations.
- Retries multiply too: AWS gives [243x load](https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter) for five layers with three retries each.
- `kardio check` should flag boundary calls inside loops and suggest a batch operation.

## 8. Recommendation

### What the author writes

This is the target design; file counts exclude tests.

| Task | Written by hand | Files edited | Generated |
|---|---|---|---|
| Create a service | Signatures and bodies | 1 | Router, remote layer, memory-test wiring, contract |
| Call it | Name in `needs`, error in `fails`, the call | 1 | Deadline, trace, retry, HTTP error mapping |
| Split it out | One config line | 1 | Role entry point, deploy manifest |
| Run everything | Nothing | 0 | Process supervision, ports, merged logs |

`kardio check` offers the `needs`/`fails` edits as patches. The split row assumes the module already owns its tables; otherwise moving the data is the real work.

### Sketch (not compiled; names are proposals)

```blood
// app/services/billing.blood: the only file for this service
@derive(kardio.Service)
pub service Billing {
    @kardio.idempotent
    fn quote(plan: str) -> Quote fails { NotFound, kardio.RemoteError }
    fn charge(order: u64, cents: u64) -> Receipt fails { CardDeclined, kardio.RemoteError }
}

pub layer Billing.Live: Billing needs { kardio.Db } {
    fn quote(plan: str) -> Quote fails { NotFound } { /* ... */ }
    fn charge(order: u64, cents: u64) -> Receipt fails { CardDeclined } { /* ... */ }
}

// caller, in app/actions/
let receipt = Billing.charge(order.id, order.total)?
```

```toml
[services.billing]
run = "process"   # default: "local"
```

```text
kardio gen service Billing
kardio dev            # everything in one process
kardio dev --split    # real processes, as configured
```

**Overrides:** per-operation attributes, `[services.*]` settings, a wrapping layer, or a hand-written layer through `provide`.

### Scope and prerequisites

| Phase | Work |
|---|---|
| 2 | `RemoteError`, boundary services (local only), deadline and trace context |
| 3 | Table ownership and transaction checks |
| 6 | Remote layer, `run = "process"`, `dev --split`, idempotency, outbox events |
| 9 | Contract snapshots, OpenAPI, workspace `map` and `check` |
| After v1 | Binary format, gRPC interop, hedging, adaptive limits, sagas |

### Testable requirements

1. A generated service passes `check` and `test` with one hand-edited file.
2. Changing `run` requires no edit to any `.blood` file.
3. A boundary operation without `RemoteError` fails `check` with a patch.
4. One test suite passes against the local layer and the loopback remote layer.
5. Fault tests can inject every `RemoteError` variant without a network.
6. A callee never receives more time than its caller has left.
7. Non-idempotent operations are never retried after bytes are sent.
8. With a dependency down, retries stay within 10% of requests.
9. A boundary call inside a transaction fails `check`.
10. A breaking contract change fails `check` against the main branch.
11. One trace spans caller, callee and outbox job.
12. Local placement adds no serialisation, confirmed by benchmark.

### Risks

- Easy splitting encourages too many services. `kardio check` should report chatty boundaries.
- Blood is pre-1.0, and its derive API may change.
- Local tests can hide latency, so loopback tests need injected delay.
- `RemoteError` adds noise to services that never split.

### Not verified

- A derived remote layer compiling on 0.0.23, including how it receives the request deadline and trace context.
- Whether `std.Json` ignores unknown fields, and whether Blood's HTTP client re-resolves DNS.
- Blood RPC latency, and current Dapr sidecar overhead.
- The paper's hedging figures. Micronaut, go-micro, go-kit and Finatra were not studied in enough depth to compare.

### Open questions for the owner

1. Is `RemoteError` on every boundary service acceptable from day one?
2. Should a split ship as one binary with roles, or one binary per service?
3. Is a mesh an acceptable requirement for encrypted internal traffic?
4. Should `app/services/` join the canonical layout?
5. Must v1 interoperate with existing gRPC services?
