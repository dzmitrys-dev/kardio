# Virtual actors for Kardio: research note

Date: 2026-12-27. Status: input for a decision, nothing is planned yet.

## Verdict

**Not now. Run a spike after Phase 3 and decide after Phase 6. Do not build clustering.**

- The useful part is small: one object per key, one request at a time, state saved with its messages. PostgreSQL row locks can provide this without a cluster.
- The expensive part of Orleans is keeping state in memory across servers. Kardio has no workload that proves the need.
- `blood-actor` already implements most of the small part. Study it first.

### What the author writes by hand

Both versions reserve seats for an event. **These are sketches: not compiled, and the names are not final.**

With a database row and a lock:

```sql
CREATE TABLE ticket_stock (
    event_id BIGINT PRIMARY KEY,
    seats INTEGER NOT NULL
);
```

```blood
@derive(std.Json, kardio.Table(name: "ticket_stock"))
struct TicketStock { event_id: u64, seats: u32 }

fn reserve(event_id: u64, count: u32) -> Reserved
    needs { kardio.Db }
    fails { SoldOut, kardio.NotFound, kardio.DbError }
{
    kardio.Db.transaction(|| {
        let mut row = kardio.Db.get_for_update<TicketStock>(event_id)?
        if row.seats < count { fail SoldOut {} }
        row.seats = row.seats - count
        kardio.Db.update(row)?
        Reserved { count }
    })
}
```

With an entity:

```blood
@derive(std.Json, kardio.Entity)
struct TicketStock { seats: u32 }

fn reserve(mut me: TicketStock, count: u32) -> Reserved
    fails { SoldOut }
{
    if me.seats < count { fail SoldOut {} }
    me.seats = me.seats - count
    Reserved { count }
}
```

| Written by the author | Row and lock | Entity |
|---|---|---|
| Non-blank lines above | 18 | 9 |
| Migration | Yes | No |
| Transaction, lock, load, save | Yes; forgetting the lock may still compile | No |
| Business rule | Same | Same |
| "Release unpaid seats in 10 minutes" | Job type, job handler, enqueue in the transaction, duplicate check | One message and its handler |

**What this means:** the entity halves the simple case, but that alone does not justify a new subsystem. A Phase 3 helper that locks, loads, runs a function and saves would remove most of the difference. The entity earns its place when timers, messages and retries appear. It also gives coding agents fewer steps to forget.

## Part 1. Verified facts

### Orleans

| Topic | Fact |
|---|---|
| Model | A grain is identity, behaviour and state. It [always exists virtually](https://learn.microsoft.com/en-us/dotnet/orleans/overview) and loads on demand. A silo is a server hosting grains. |
| Placement | Since 9.2 the default [weighs CPU and memory](https://learn.microsoft.com/en-us/dotnet/orleans/grains/grain-placement). |
| Directory | Maps grains to servers. [Strongly consistent since 9.0](https://learn.microsoft.com/en-us/dotnet/orleans/implementation/grain-directory), eventually consistent earlier. |
| Membership | Servers probe each other and record deaths in a [durable shared table](https://learn.microsoft.com/en-us/dotnet/orleans/implementation/cluster-management). |
| Reentrancy | Off by default, so [call cycles can deadlock](https://learn.microsoft.com/en-us/dotnet/orleans/grains/request-scheduling) until a timeout. |
| Persistence | State loads on activation, but [code must save it](https://learn.microsoft.com/en-us/dotnet/orleans/grains/grain-persistence/). |
| Timers | Timers die with the activation. [Reminders persist](https://learn.microsoft.com/en-us/dotnet/orleans/grains/timers-and-reminders), but miss ticks while the cluster is down. |
| Streams | Guarantees [depend on the provider](https://learn.microsoft.com/en-us/dotnet/orleans/streaming/). |
| Transactions | [Opt-in ACID across grains](https://learn.microsoft.com/en-us/dotnet/orleans/grains/transactions). |
| Delivery | [At most once by default](https://learn.microsoft.com/en-us/dotnet/orleans/implementation/messaging-delivery-guarantees). |

**Duplicates.** The 2014 paper guarantees a single activation [only eventually when failures occur](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/Orleans-MSR-TR-2014-41.pdf) (section 3.9).

**Users and scale.** Microsoft lists [Azure, Xbox, Skype, Halo, PlayFab and Gears of War](https://learn.microsoft.com/en-us/dotnet/orleans/overview). In a [lab test of Halo 4 Presence code](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/Orleans-MSR-TR-2014-41.pdf), 25 servers handled about 130,000 heartbeats per second. The paper calls most production figures confidential.

**Limits.** Be wary when one grain receives [hundreds of requests per second](https://learn.microsoft.com/en-us/dotnet/orleans/resources/frequently-asked-questions). Orleans fits poorly with [shared memory, global coordination and long operations](https://learn.microsoft.com/en-us/dotnet/orleans/resources/best-practices).

### Alternatives

| System | Key fact |
|---|---|
| Akka | [BSL 1.1 since 2.7](https://akka.io/blog/why-we-are-changing-the-license-for-akka), free below $25M revenue. Releases [become Apache 2.0 after three years](https://akka.io/bsl-license-faq). |
| Pekko | Apache fork of Akka. Bad split handling [starts entities twice](https://pekko.apache.org/docs/pekko/current/typed/cluster-sharding.html). |
| Dapr | Sidecar plus placement service; HA mode [adds Raft and three replicas](https://docs.dapr.io/operations/hosting/kubernetes/kubernetes-production/). |
| Proto.Actor | [Go version in beta](https://github.com/asynkron/protoactor-go). |
| Cloudflare Durable Objects | [Unique name, single thread, own storage](https://developers.cloudflare.com/durable-objects/concepts/what-are-durable-objects/). Soft limit of [1,000 requests per second each](https://developers.cloudflare.com/durable-objects/platform/limits/). |
| Rivet | Self-hosted; [needs only an object storage bucket](https://github.com/rivet-dev/rivet). |
| Restate | [Single binary](https://docs.restate.dev/foundations/key-concepts), [one writer per key](https://docs.restate.dev/foundations/services). |
| Temporal | [One open workflow per ID](https://docs.temporal.io/workflow-execution/workflowid-runid); history capped at [51,200 events or 50 MB](https://docs.temporal.io/workflow-execution/limits). |
| Horde, Syn | Horde [may run duplicates](https://horde.hexdocs.pm/readme.html). Syn [prefers availability over consistency](https://github.com/ostinelli/syn). |
| Phoenix Presence | [No single point of failure](https://phoenix.hexdocs.pm/presence.html); tracks who is online. |
| Swift distributed actors | [Beta](https://github.com/apple/swift-distributed-actors). |
| Azure Durable Entities | Serial; favours [durability over latency](https://learn.microsoft.com/en-us/azure/azure-functions/durable/durable-functions-entities). |
| Ray | A restarted actor [does not recover its state](https://docs.ray.io/en/latest/ray-core/fault_tolerance/actors.html) by itself. |

### Blood building blocks

| Package | State |
|---|---|
| [blood-actor](https://github.com/logres-io/blood-actor) | Apache 2.0, experimental, [four commits](https://github.com/logres-io/blood-actor/commits/main.atom), needs Blood 0.0.22. |
| [blood-raft](https://github.com/logres-io/blood-raft) | Apache 2.0, experimental, one commit, needs Blood 0.0.20. No membership changes in a running cluster. |
| [pkg/grpc](https://raw.githubusercontent.com/anomalyco/blood/HEAD/pkg/grpc/README.md) | All four call types. No retries or pooling; TLS is unaudited. |
| [pkg/kv](https://raw.githubusercontent.com/anomalyco/blood/HEAD/pkg/kv/README.md) | Embedded, one writer per directory. |
| [pkg/verify](https://raw.githubusercontent.com/anomalyco/blood/HEAD/pkg/verify/README.md) | State exploration, liveness, linearizability. A search that stops early is not a proof. |

`blood-actor` in detail:

- It promises [one message at a time across any number of servers](https://raw.githubusercontent.com/logres-io/blood-actor/main/README.md), with state, messages, timers and outside calls saved together. Outside calls run at least once.
- Handlers are pure, so the compiler rejects I/O.
- It [locks the row on PostgreSQL](https://raw.githubusercontent.com/logres-io/blood-actor/main/actor/actor.blood) and reads state on every call.
- [Tests use in-memory SQLite only](https://raw.githubusercontent.com/logres-io/blood-actor/main/actor/actor_tests.blood), with no killed-process or model-checking tests.

Blood is [pre-alpha, with no backward compatibility before 1.0](https://github.com/anomalyco/blood).

## Part 2. Inference and proposal

### What it is for

When many requests change the same thing at once, someone must decide the order. A virtual actor gives each thing its own queue.

| Case | Usually enough | When an entity helps |
|---|---|---|
| Cart | Database row | Rarely |
| Ticket stock | Conditional `UPDATE` | Expiring holds, waiting lists |
| Chat room | Messages table plus Hub | Moderation or turn rules |
| Game match | Row lock if turn-based | Real-time play, state in memory |
| Device twin | Row upsert | Frequent updates with timers |
| Tenant limiter | `kardio.RateLimit` | Rarely |
| Collaborative document | Row lock for rare edits | Live editing, state in memory |
| Agent session | Job queue for one-off runs | Long life, timers, messages |

**Simplest to run.** Hosted: Durable Objects, because the platform owns placement. Self-hosted: Restate or Rivet. For Kardio: the application's own database, because it adds no service.

### Stages

| Stage | Buys | Costs |
|---|---|---|
| **A. Row-locked entity** | Serial access and atomic state. Correct across processes on PostgreSQL. | A transaction per call. SQLite serialises all writes. |
| **B. In-memory owner with a PostgreSQL lease** | Fewer reads, lower latency. | Request forwarding, failover delay, handoff, fencing. |
| **C. Real cluster** | Less dependence on PostgreSQL. | Membership, directory, rebalancing, on-call skill. |

Leases are needed only once state stays in memory.

### Correctness hazards

- **Stale owner.** A paused process can [act after its lease expires](https://martin.kleppmann.com/2016/02/08/how-to-do-distributed-locking.html). In stage B, every write must check an increasing ownership number.
- **Split brain.** Fencing protects database writes, not stale reads or outside calls. Outside calls need idempotency keys.
- **Hot key.** At 2 ms per transaction, one key handles about 500 calls per second.
- **Worker starvation.** Callers waiting on one key can fill the worker pool, so waiting needs a per-key limit.
- **Deadlock.** Entities should message each other, never call and wait.

### Fit with Blood and Kardio

- A handler without `needs` cannot do I/O while holding the lock. `fails` separates refusal from "busy" and "database failed".
- `pkg/verify` can check the lease protocol, but SQL still needs killed-process tests.
- **Hub:** broadcast after commit. PostgreSQL [limits `NOTIFY` payloads to under 8,000 bytes](https://www.postgresql.org/docs/current/sql-notify.html), so send a key and version.
- **Jobs:** entity timers should use the Phase 6 queue and outbox, not a second delivery system.

### Name

Use **Entity**, and avoid "actor", "grain" and "silo":

> An Entity is a record with behaviour: one per key, one request at a time, saved automatically.

One weakness: some ORMs call every mapped class an entity.

### Prerequisites

Phase 2: worker pool and overload responses. Phase 3: transactions and outbox. Phase 6: durable queue, retries and drain. Phase 7: Hub, only for live updates.

### Go/no-go criteria

These thresholds are proposals, not sourced figures. **Stage A needs all four:**

1. Three samples (ticket holds, turn-based game, agent session) need at least 30% less author code than the Phase 3 lock helper plus a job.
2. Uncontended throughput is at least 90% of a handwritten locked transaction.
3. 10,000 killed-process trials on PostgreSQL show no lost or doubly applied message.
4. Saturating one key raises p99 latency on unrelated routes by at most 10%.

**Stage B** needs a real application where entity loads and saves exceed 30% of database time, and a prototype that halves p99. **Stage C** is a no-go unless PostgreSQL ownership is the measured bottleneck.

### Requirements for stage A

1. Calls to one key never overlap across two PostgreSQL processes.
2. State, messages and timers commit together or not at all.
3. A refused call changes nothing.
4. A handler that performs I/O fails `kardio check`.
5. A redelivered message changes state once.
6. Outside calls keep the same idempotency key on retry.
7. Calls beyond the per-key waiting limit fail with a typed error.
8. A repeatedly failing message is set aside and replayable.
9. Old state loads after a field is added, or `kardio check` reports it.
10. Tests run in memory with a fixed clock.
11. A new entity needs no handwritten migration, lock or save call.
12. Applications without entities get no extra tables or background work.

### Risks

- Developers may use entities where a plain `UPDATE` is simpler.
- JSON state is harder to query and show in the admin panel.
- Blood and `blood-actor` may change incompatibly.
- The feature could delay core phases.

### Open questions for the owner

1. Which real application needs this first?
2. Is saving on every call acceptable, or is in-memory speed the goal?
3. Depend on `blood-actor`, contribute to it, or only learn from it?
4. Should state be JSON or `kardio.Table` columns?
5. Would the Phase 3 lock helper already be enough "magic"?

## Part 3. Not verified

- No code was run. Compatibility of `blood-actor` and `blood-raft` with Blood 0.0.23 is unknown.
- `blood-actor` source was read through a summarising tool. Check directly whether releasing a lease confirms that the caller still owns it.
- `std.tasks` documentation was not found; worker pool statements rely on Kardio's specification.
- Proto.Actor's virtual actor guarantees were not confirmed.
- No current public production throughput for Orleans was found.
