# Background jobs and broker messaging

Research note, December 2026. Labels: **Verified** = read in the linked source; **Inference** = our conclusion; **Not verified** = open. Throughput figures are vendors' own, mostly no-op jobs on different hardware, so do not rank systems by them.

## Conclusion

- Keep one durable job API, `kardio.Queue`, with PostgreSQL, SQLite and Redis/Valkey backends.
- Add a separate typed API, `kardio.Events`, for brokers. Kafka is not a queue backend.
- PostgreSQL and SQLite ship in core. Redis and each broker are optional packages.
- An author writes one function in one file. The enqueue call, payload codec, retry table and worker registration are generated.

## 1. Existing systems

**Verified** unless marked.

| System | Borrow | Weakness |
|---|---|---|
| [Sidekiq](https://github.com/sidekiq/sidekiq/wiki/Reliability) | Small API; poison-job detection | Default fetch loses a job if the process crashes. Pro `super_fetch` uses `LMOVE`; recovery "might" take 5 minutes or 3 hours |
| [Oban Pro](https://oban.pro/docs/pro/overview.html) | Global and rate limits, partitions, workflows | [Table and index bloat](https://oban.hexdocs.pm/scaling.html) needs tuning; uniqueness adds work to each insert |
| [Solid Queue](https://github.com/rails/solid_queue) | Separate ready and scheduled tables | Concurrency limits add overhead and gain nothing from bulk enqueue |
| [GoodJob](https://github.com/bensheldon/good_job) | `NOTIFY` plus fallback polling | One connection per thread; FIFO not strict |
| [River](https://riverqueue.com/docs/transactional-enqueueing) | Enqueue inside the data transaction | PostgreSQL-centred (inference) |
| [Graphile Worker](https://worker.graphile.org/docs/performance) | Local prefetch, batched completion | A crash can leave prefetched jobs locked for up to 4 hours |
| [pg-boss](https://github.com/timgit/pg-boss), [PGMQ](https://pgmq.github.io/pgmq/latest/) | Dead-letter redrive; visibility timeout and archive | PGMQ's "exactly once" holds only within the visibility window |
| [BullMQ](https://docs.bullmq.io/guide/going-to-production) | [Deduplicate, throttle, debounce](https://docs.bullmq.io/guide/jobs/deduplication) | Breaks unless Redis uses `noeviction` |
| [Asynq](https://github.com/hibiken/asynq) | Weighted queues | Some Lua scripts may not work on Redis Cluster |
| [Faktory](https://github.com/contribsys/faktory) | Server-side retries for any language | Another server to run (inference) |
| [Celery](https://github.com/celery/celery/blob/main/docs/getting-started/backends-and-brokers/redis.rst) | Breadth | On Redis, a delay longer than the visibility timeout can re-run in a loop |
| [Dramatiq](https://dramatiq.io/motivation.html) | Acknowledge only after completion | No built-in cron |
| [Quartz](https://www.quartz-scheduler.org/documentation/quartz-2.3.0/configuration/ConfigJDBCJobStoreClustering.html) | Clustered schedules | Needs synchronised clocks; cluster lock hurts beyond about three nodes |
| [Wolverine](https://wolverinefx.net/guide/durability/) | Inbox and outbox in the app database | Many modes to choose from (inference) |
| [Temporal](https://docs.temporal.io/workflow-definition), [Restate](https://docs.restate.dev/concepts/durable_execution), [DBOS](https://docs.dbos.dev/architecture) | Resume from completed steps | Temporal and DBOS require deterministic workflow code; Temporal and Restate need a server |

Sidekiq [sells](https://sidekiq.org/) batches and reliable fetch in Pro, and unique jobs, cron and rate limits in Enterprise. **Inference:** crash safety must be Kardio's default. Durable execution is a different product; JOB-06 checkpoints are enough for v1.

## 2. Backends

### PostgreSQL

**Verified**

- `SKIP LOCKED` is documented for [queue-like tables](https://www.postgresql.org/docs/current/sql-select.html).
- Long transactions stop dead rows being removed, which [slows claims badly](https://brandur.org/postgres-queues).
- `NOTIFY` payloads must be [under 8000 bytes](https://www.postgresql.org/docs/current/sql-notify.html), and a full queue fails the commit.
- PostgreSQL 19 [wakes only relevant listeners](https://www.postgresql.org/docs/19/release-19.html). [DBOS](https://www.dbos.dev/blog/postgres-listen-notify-scalability) says the global commit lock remains; [Recall.ai](https://www.recall.ai/blog/postgres-listen-notify-does-not-scale) says the bottleneck is gone.

| Published result | Jobs/s | Conditions |
|---|---|---|
| [Graphile Worker](https://worker.graphile.org/docs/performance) | 184,000 batched; 15,600 unbatched | Local i9 |
| [River](https://riverqueue.com/docs/benchmarks) | 46,000 | M2 laptop |
| [DBOS](https://www.dbos.dev/blog/benchmarking-workflow-execution-scalability-on-postgres) | 12,100 on one queue; 30,600 on several | 96 vCPU RDS, four writes per workflow |

**Inference:** batching matters more than the claim query. Use `NOTIFY` only as a coalesced wake-up, always with polling. Keep live rows in a small table and finished rows in time partitions that can be dropped.

### SQLite

**Verified**

- [One writer at a time, one host, no network filesystem](https://www.sqlite.org/wal.html).
- Upgrading a read transaction can [return `SQLITE_BUSY`](https://www.sqlite.org/lang_transaction.html); `BEGIN IMMEDIATE` takes the write lock at the start.
- One Go queue [measured](https://github.com/maragudk/goqite) about 18,500 messages/s with one worker and 12,500 with sixteen.

**Inference:** use one writer that batches claims and completions. More processes will not add queue throughput.

### Redis and Valkey

**Verified**

- [`BLMOVE`](https://redis.io/docs/latest/commands/blmove/) moves an item to a processing list atomically.
- `appendfsync everysec` can [lose one second](https://redis.io/docs/latest/operate/oss_and_stack/management/persistence/) of writes.
- Redis Cluster can [lose acknowledged writes](https://redis.io/docs/latest/operate/oss_and_stack/reference/cluster-spec/) on failover. Multi-key work needs one hash slot, so BullMQ requires [hash tags](https://docs.bullmq.io/bull/patterns/redis-cluster).
- Redis is [BSD up to 7.2, RSALv2/SSPL in 7.4, and adds AGPLv3 from 8](https://redis.io/legal/licenses/). [Valkey](https://github.com/valkey-io/valkey) is BSD-3-Clause.

**Inference**

| Technique | Verdict |
|---|---|
| `BLMOVE` | Simple, but no delay, priority or lease expiry |
| Streams | Good for events; weak on delay and priority |
| Short Lua scripts | Best fit: claim, lease and dedupe in one atomic step |

Test against Valkey first and use only commands both servers share.

### What the API can promise

**Inference.** Every backend promises at-least-once execution after an accepted enqueue, within its declared durability, plus leases, retries, delay, a few priority levels and a failed-job record. None promises exactly-once execution or strict global order.

| Capability | PostgreSQL | SQLite | Redis/Valkey |
|---|---|---|---|
| Enqueue in the data transaction | Yes, same database | Yes, same file | No; use the outbox |
| Survives power loss | Yes, default settings | Yes, full sync | Depends on AOF |
| Workers on several hosts | Yes | No | Yes |
| Uniqueness | Constraint | Constraint | Key with expiry |
| Global rate limit | Row or advisory lock | Single writer | Script |
| Batches | Yes | Yes | Yes, in one slot |
| Order per key | One running job per key | Same | Same, in one slot |

## 3. Jobs, events and streams

**Verified**

- MassTransit gives Kafka a [separate "rider" model](https://masstransit.massient.com/documentation/concepts/riders): logs retain events and consumers track position.
- Kafka [share groups](https://cwiki.apache.org/confluence/display/KAFKA/KIP-932%3A+Queues+for+Kafka) add per-record acknowledgement and a default limit of 5 deliveries, but no order across batches. Kafka 4.2 calls them [production-ready](https://kafka.apache.org/blog/2026/02/17/apache-kafka-4.2.0-release-announcement/).
- [Watermill](https://watermill.io/docs/pub-sub/) keeps a tiny publish/subscribe interface and requires acknowledgement after processing.
- [Broadway](https://broadway.hexdocs.pm/Broadway.html) offers batching and partitioning but no built-in retries, and a failed message can break partition order.
- [Dapr](https://docs.dapr.io/developing-applications/building-blocks/pubsub/pubsub-overview/) wraps messages in CloudEvents and lets you disable it. It also warns that its retries [stack on the broker's own](https://docs.dapr.io/reference/components-reference/supported-pubsub/).
- [CloudEvents](https://github.com/cloudevents/spec/blob/main/cloudevents/spec.md) makes `source` + `id` unique, a ready dedupe key. [AsyncAPI](https://www.asyncapi.com/docs/reference/specification/v3.0.0) separates channels from operations and isolates protocol settings in bindings.
- [Debezium's outbox router](https://debezium.io/documentation/reference/stable/transformations/outbox-event-router.html) uses the aggregate id as the Kafka key to keep order.

**Inference:** a shared interface would hide replay, partitions and offsets, or fake delay and priority.

| | `kardio.Queue` | `kardio.Events` | `kardio.Hub` |
|---|---|---|---|
| Meaning | Do this work | This happened | Tell connected browsers |
| Receivers | One worker | Every group | Current subscribers |
| Position | Job state | Offset or acknowledgement | None or cursor |
| Failure | Retry, then failed table | Retry, then dead letter | Reconnect |

Publishing goes through the outbox by default. Consumers use an inbox table keyed by event id. Change data capture stays an external option on the same outbox table.

## 4. Brokers and Blood

### Protocols

| Broker | Verified | Verdict (inference) |
|---|---|---|
| RabbitMQ | 4.x supports [AMQP 1.0 natively; 0-9-1 remains supported](https://www.rabbitmq.com/docs/amqp). Quorum queues [default to 20 deliveries](https://www.rabbitmq.com/docs/quorum-queues) | First, over 0-9-1 |
| Kafka | [About 79 API keys](https://kafka.apache.org/44/design/protocol). [KIP-848](https://cwiki.apache.org/confluence/display/KAFKA/KIP-848%3A+The+Next+Generation+of+the+Consumer+Rebalance+Protocol) moves assignment to the broker | Second |
| NATS JetStream | [12 text operations](https://docs.nats.io/reference/reference-protocols/nats-protocol). Default [fsync every two minutes](https://jepsen.io/analyses/nats-2.12.1) can lose acknowledged writes | Third; smallest client |
| SQS | [15-minute maximum delay, batches of 10](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/quotas-messages.html) | Later, over HTTP |
| Pulsar, MQTT | [Protobuf in custom frames](https://pulsar.apache.org/docs/next/developing-binary-protocol/); [15 packet types](https://docs.oasis-open.org/mqtt/mqtt/v5.0/mqtt-v5.0.html) | On demand |

**Inference:** a minimal Kafka client needs about nine calls: ApiVersions, Metadata, Produce, Fetch, ListOffsets, FindCoordinator, OffsetCommit, OffsetFetch and ConsumerGroupHeartbeat. Idempotence and SASL add three. The hard part is batching, reconnects and fencing, not the call count.

| Route | Gain | Cost |
|---|---|---|
| Pure Blood client | One binary, cancellation, `needs` tracking | We own protocol bugs |
| [librdkafka](https://github.com/confluentinc/librdkafka) | Mature; [KIP-848 ready, share consumers in preview](https://github.com/confluentinc/librdkafka/blob/master/INTRODUCTION.md) | C dependency and its own threads |
| HTTP bridge | Little code | Another service and network hop |

Prefer pure Blood, with librdkafka as the fallback if conformance tests fail.

### What exists in Blood

**Verified** in package READMEs and source; nothing was run.

| Package | State |
|---|---|
| [`redis`](https://github.com/anomalyco/blood/tree/dev/pkg/redis) | `EVAL`, `MULTI`, pub/sub, pipelines, raw commands. No typed `BLMOVE`, `EVALSHA` or streams; no pooling or automatic cluster routing |
| [`pg`](https://github.com/anomalyco/blood/tree/dev/pkg/pg) | `LISTEN/NOTIFY`, pipelining, `COPY`. `SKIP LOCKED` is not mentioned, but [`sql`](https://github.com/anomalyco/blood/tree/dev/pkg/sql) accepts SQL text |
| [`bsqlite`](https://github.com/anomalyco/blood/tree/dev/pkg/bsqlite) | WAL and `RETURNING`; `sql.tx_write` takes the write lock first |
| [`schedule`](https://github.com/anomalyco/blood/tree/dev/pkg/schedule) | Cron, backoff, retry budgets; no persistence described |
| [`pool`](https://github.com/anomalyco/blood/tree/dev/pkg/pool), [`proto`](https://github.com/anomalyco/blood/tree/dev/pkg/proto) | Bounded pools; Protobuf codecs with a separate generator |
| [`amqp.blood`](https://github.com/infinitytmbots/amqp.blood) | Community, MIT, AMQP 0-9-1, confirms, recovery; tested on 0.0.23 |
| [`blood-kafka`](https://github.com/oneslash/blood-kafka) | Community, MIT, idempotent producer; **no automatic partition sharing**; needs 0.0.22 |

Both community clients say not for production. We found a [NATS server](https://github.com/pnocera/nats-blood) in Blood but no client.

## 5. What the author writes

Illustrative syntax, not compiled:

```blood
// app/jobs/send_welcome.blood
@kardio.job
fn send_welcome(user_id: u64)
    needs { kardio.Db, kardio.Mail }
    fails { kardio.DbError, kardio.MailError }
{ /* work */ }

// at the call site
jobs.send_welcome.enqueue(user.id)?
```

| Task | Written by hand | Files | Generated or defaulted | Override |
|---|---|---|---|---|
| Add a job | The function | 1, plus the call site | Payload type, codec, enqueue call, registration, queue `default`, retries, timeout | Attribute arguments |
| Schedule it | `schedule: "0 9 * * *"` on the job | 0 extra | Leader lock, one run per tick, UTC | Time zone and missed-run policy |
| Switch backend | `driver` and `url` in `kardio.toml` | 1; Redis also needs a package dependency | Layer wiring, migrations, capability check | A custom layer through `provide` |
| Publish an event | One struct with topic and key; one `publish` call | 1, plus the call site | Envelope, id, outbox row, relay | Raw payload, direct publish |
| Consume an event | One function taking the event type | 1 | Group name, inbox, commit, dead letter | Group, concurrency, start position |
| Connect a broker | `driver` and `url` | 1, plus the dependency | Topology in development | Declared topology in production |

`kardio check` already offers patches for simple `needs`/`fails` omissions, so an agent can write the body first.

**Retry policy.** `fails` lists what can go wrong, not whether retrying helps. Classify each error type once as `transient` or `permanent`. Kardio classifies its own errors; an unclassified app error retries to the limit, and `check` notes it. A job may override.

**Deploy compatibility.** During a rolling deploy, old code reads new payloads and new code reads old ones, so the default must be [full compatibility](https://docs.confluent.io/platform/current/schema-registry/fundamentals/schema-evolution.html). `kardio sync` records payload shapes in a committed snapshot, and `kardio check` compares against every retained shape:

- adding an optional field passes;
- removing, renaming or retyping a field fails with a patch hint;
- each stored job carries a shape fingerprint, and workers leave unknown shapes unclaimed.

Compile time cannot see jobs already queued, so `kardio doctor` must check the live queue.

**Gap today:** the Phase 1 generator lowers every job to a function without parameters and records only its name. Payloads, queue and retry settings must be carried through first.

## 6. Recommendation

| Step | Scope | Reason |
|---|---|---|
| 1. Phase 6 | Queue API, Inline, PostgreSQL, SQLite, outbox and inbox | Covers JOB-01..08 with no new service |
| 2. After 1 passes conformance | Redis/Valkey package | Proves the API is not SQL-shaped |
| 3. | Events API: Memory and database transport | Useful with no broker |
| 4. | RabbitMQ, then Kafka | RabbitMQ's client is closer; Kafka needs group assignment |
| Later | NATS, SQS, workflows, Redis Cluster, share groups | Wait for demand |

This changes the current plan in two ways: Redis becomes optional rather than absent, and JOB-02's separate schedules file becomes unnecessary for simple schedules.

### Requirements

1. A job with default settings needs exactly one hand-written file.
2. Changing backend changes no file under `app/`.
3. `check` fails when an app uses a capability its production backend lacks.
4. Killing a worker mid-job causes redelivery after lease expiry on every backend.
5. A rolled-back transaction leaves no job, or no outbox row on Redis.
6. A worker whose lease expired cannot complete the job.
7. Permanent errors are not retried; transient errors use backoff with jitter.
8. Repeated crashes move a job to the failed table.
9. An incompatible payload change fails `check`.
10. Two schedulers produce one job per tick.
11. PostgreSQL workers progress with `NOTIFY` disabled.
12. Redis startup fails if eviction is enabled, and warns if AOF is off.
13. A redelivered event does not repeat database effects committed with its inbox row.
14. Consumers commit position only after success or dead-lettering.
15. Apps without Redis or a broker link none of their code.

**Conformance suite.** Run 4–8 and 10 against every queue backend with a fixed clock, fault injection and a `pkg/verify` state model. Real-server tests belong in Kardio's CI, not in app tests.

**Measure, do not promise.** Record enqueue and completion rates, p50/p99 start latency, database CPU, WAL bytes per job, dead rows with one long transaction open, recovery time after `kill -9`, and binary size. Vary batch size, payload, workers and a one-million-job backlog. Publish hardware and scripts.

**Opting out.** Override one job by attribute, replace the layer with `provide`, use a broker client directly, or set `jobs = false`.

## 7. Risks and open questions

**Risks**

- Community clients may lag Blood releases or be abandoned.
- `pkg/redis` is one blocking connection per client, so each waiting worker needs its own.
- Blood TLS is unaudited, which affects remote Redis and brokers.
- High job volume in the main database competes with requests; a separate database loses transactional enqueue.

**Not verified**

- `SKIP LOCKED`, blocking raw Redis commands and multi-process SQLite in Blood were not executed.
- We did not confirm Inngest behaviour, Hangfire's handling of changed signatures, or Spring Cloud Stream binder details.
- No comparable published SQLite, Redis and PostgreSQL benchmark was found.

**Questions for the owner**

1. May simple schedules live on the job, with the schedules file kept only for exceptions?
2. Is Redis required for v1, or acceptable straight after it?
3. Adopt and contribute to the community AMQP and Kafka clients, or fork them?
4. Should the queue share the app database by default? We recommend yes.
5. Is CloudEvents the default event envelope? We recommend yes, with a raw option.
