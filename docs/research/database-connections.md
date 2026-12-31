# Database connections, poolers and deploy settings

Research note, 2026-12-31. Nothing was run against a pooler. Labels: **[V]** read in source code or documentation,
**[I]** our inference, **[N]** not verified.

## Short answer

- Do not recommend PgBouncer to everyone. One Kardio process already has a pool.
- The advice depends on the stack: the database, the provider and the number of processes. `kardio check --deploy` works it
  out from declared facts, and product names stay in the documentation.
- Today a PgBouncer with default settings refuses a Kardio app **[I, from its source]**.

## What Kardio does today

- It sends `timezone`, `statement_timeout`, `lock_timeout` and `idle_in_transaction_session_timeout` in the startup parameter
  `options` (`src/db_postgres.blood`). **[V]**
- PgBouncer closes a connection with an option that it neither tracks nor ignores
  ([client.c](https://github.com/pgbouncer/pgbouncer/blob/master/src/client.c)). By default it tracks only `TimeZone` of these four. **[V]**
- **Silent trap:** `ignore_startup_parameters = options` makes the connection work and drops all three time limits. **[V]**
- The pool has 10 connections and no maximum lifetime, and `[db]` has no key for its size. Migrations use the same URL as the app. **[V]**
- Blood's `sql.migrate` "assumes a single concurrent migrator". **[V]**

## When to use a pooler

```text
peak   = processes (web + worker + scheduler) x pool size x 2 if old and new versions overlap in a deploy
budget = max_connections - reserved connections - 10 for admin and migrations
```

1. SQLite, or `peak <= budget`: no pooler.
2. `peak > budget`: make the pool smaller first, but not below the measured number of busy connections.
3. Still too many, or serverless: a transaction pooler, the provider's own first.

With PostgreSQL's defaults (100 connections, 3 reserved) and a pool of 10 this allows 8 processes, or 4 when deploys overlap.
The margin of 10 is ours. **[I]** Few connections are enough: 1,000 queries per second of 5 ms each keep 5 busy. The
formula is documentation only (D-10): no `kardio check` gate blocks on it. The opt-in `scripts/pooler-lane.sh`
and `scripts/concurrent-migrate-lane.sh` lanes prove the timeout and locking behaviour instead.
[PostgreSQL wiki](https://wiki.postgresql.org/wiki/Number_Of_Database_Connections) and
[HikariCP](https://github.com/brettwooldridge/HikariCP/wiki/About-Pool-Sizing) give about `cores x 2 + disks`. **[V]**

| Stack | First choice | Alternatives |
|---|---|---|
| SQLite, one server | No pooler; Litestream for backups | none |
| PostgreSQL, one process | No pooler; set the pool size | none |
| PostgreSQL, many processes, own servers | PgBouncer, if the rule asks for it | [PgDog](https://docs.pgdog.dev/features/connection-pooler/transaction-mode/), Odyssey |
| Neon | [Pooled URL, direct URL for migrations](https://neon.com/docs/connect/connection-pooling) | direct |
| Supabase | [Direct for long-running servers](https://supabase.com/docs/guides/database/connecting-to-postgres) | its PgBouncer, Supavisor |
| RDS, Aurora | Direct; RDS Proxy for surges | PgBouncer |
| Cloud SQL | Direct | [managed pooling](https://docs.cloud.google.com/sql/docs/postgres/managed-connection-pooling), Enterprise Plus only |
| Azure | Direct | [built-in PgBouncer](https://learn.microsoft.com/en-us/azure/postgresql/connectivity/concepts-pgbouncer), not on Burstable |
| DigitalOcean | Direct | [its pools](https://docs.digitalocean.com/products/databases/postgresql/how-to/manage-connection-pools/) near the limit |
| Serverless | The provider's transaction pooler | RDS Proxy |

How these providers treat Kardio's `options`: **[N]**.

### Other databases

Kardio supports SQLite and PostgreSQL only, and Blood has drivers for no other SQL database. For later:

- **MySQL, MariaDB:** [ProxySQL](https://proxysql.com/documentation/multiplexing/) shares connections.
  [MySQL Router](https://dev.mysql.com/doc/mysql-router/8.4/en/mysql-router-general-features-connection-sharing.html) cannot share one that has prepared statements. **[V]**
- **SQL Server:** [a pool in each process](https://learn.microsoft.com/en-us/sql/connect/ado-net/sql-server-connection-pooling) is normal. We found no general
  need for an outside pooler. **[V/I]**

## What breaks behind a transaction pooler

`SET`, `LISTEN`, advisory locks of a session, SQL `PREPARE` and most temporary tables
([PgBouncer](https://www.pgbouncer.org/features.html)). **[V]** So migrations and the realtime hub (Phase 9) need a direct connection. Laravel has
[a pooled and a direct address](https://laravel.com/docs/13.x/database) and sends migrations to the direct one by itself: copy that. **[V]**

## Model: facts, not products

A driver declares once: how it sets session limits, whether it names prepared statements, whether it needs a session for
`LISTEN` and locks, and whether migrations are transactional. A deployment declares `pooler` (`none`, `session` or
`transaction`), `direct_url`, `pool_size` and `max_processes`. The check then reports a need, such as "a transaction pooler is
required", with its numbers and a patch. `check --deploy` uses no network, so it only calculates. `kardio doctor` asks the server.

The skill file for agents says only: run the command, fix, run it again. A person approves the installation of a pooler and a
restart of PostgreSQL.

## A PgBouncer file to test

Tested in `scripts/pooler-lane.sh` (opt-in Docker lane). Use 1.26.2 or newer, which [fixes ten CVEs](https://www.pgbouncer.org/changelog.html). **[V]**
No Docker Hub tag for 1.26.2 exists at writing time; the lane uses `pgbouncer/pgbouncer:latest`
(verified 1.25.2) and warns when below 1.26.2. The lane also found that 1.25.2 accepts
`track_extra_parameters` without disconnecting but does not apply `statement_timeout` /
`lock_timeout` from the client's `options` startup parameters, so the lane enforces the
limits as role defaults and asserts the options connection is rejected when tracking is
dropped.

```ini
[databases]
app = host=DB_HOST dbname=app
[pgbouncer]
listen_addr = 127.0.0.1
auth_type = scram-sha-256
auth_file = /etc/pgbouncer/userlist.txt
pool_mode = transaction
default_pool_size = 20
max_client_conn = 500
query_wait_timeout = 5
server_tls_sslmode = verify-full
server_tls_ca_file = /etc/ssl/certs/ca-certificates.crt
track_extra_parameters = statement_timeout, lock_timeout, idle_in_transaction_session_timeout
```

The last line keeps Kardio's time limits. A pooler that you cannot configure needs another way: limits set on the database
role, plus `SET LOCAL` in transactions.

## Other deploy settings

- **Always:** time limits per role, not in `postgresql.conf`; the same body limit in the web server and in Kardio; SSE
  heartbeats more often than [nginx's 60 seconds](https://nginx.org/en/docs/http/ngx_http_proxy_module.html); a local disk for SQLite.
- **Measure first:** `shared_buffers`, `max_connections`, the pool size, autovacuum per table, open file limits.
- **Do not touch:** `fsync`, a global `synchronous_commit = off`, autovacuum off, retries of requests that change data.
