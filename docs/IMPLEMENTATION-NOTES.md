# Implementation notes: Blood 0.0.30

Kardio's spec is the target. This file records what the installed Blood toolchain
(`blood 0.0.30`, skill snapshot in `~/.blood/toolchains/v0.0.30/share/skill/`) supports today and
how the seed works around gaps. Kardio, its templates, CI and fixtures target Blood 0.0.30.

## Blood 0.0.30 target

- **Single target version:** `SUPPORTED_BLOOD_VERSION` in `src/tools.blood` is the one
  `"0.0.30"` constant behind the Blood-missing hint; `package.lock` and the verify fixture pin
  v0.0.30 at commit `c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`, and CI's
  `.github/actions/setup-blood/action.yml` installs `VERSION: 0.0.30` with the verified release
  archive SHA-256 `634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab`. No generated
  `package.blood` gets `toolchain: "0.0.30"` by default: Blood refuses silent auto-downloads in
  CI/agents, so apps document requiring 0.0.30 instead.
- **Compiler JSON on 0.0.30:** `blood check --json` (`ok`/`diagnostics`), `blood map --json`
  (outline/deps/module fields) and `blood test --json` (`ok`, `exit_code`, `picked`, `passed`,
  `failed`, `skipped`, `choices`, `refusals`) remain compatible with the Phase 1 normalizers.
  `blood lint --json` changed shape to
  `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}`: numeric
  `schema_version`/counts and a `findings` array, with no `diagnostics` field. Observed finding
  entries carry `rule` (the stable code), `severity`, `message` and optional `tier`, `def_name`,
  `site`, `span`, `suggestion` and `fixable` fields — there is no `code` field. Unknown
  `blood-lint.json` keys exit 2 and `is_and_fallthrough` is retired. `kardio` consumers decode this
  shape (`LintReport`/`LintFinding`/`lint_report_ok` in `src/tools.blood`), never the retired
  `diagnostics` field.
- **`http.Config` header limits:** since 0.0.24 it has `max_head` and `max_headers` (defaults
  `MAX_HEAD = 8192`, `MAX_HEADERS = 32`) beside `max_body`, `max_chunked_wire`, `idle_ms`,
  `read_progress_ms`, `write_ms`, `linger_ms`, `linger_max_bytes`, `max_requests` and
  `queue_at_cap`; `[server.limits]` can map header caps per server.
- **`std.log` trace context:** `http.RequestMeta.trace` is `Option<std.log.SpanContext>`;
  `std.log.SpanContext`/`TraceId`/`SpanId` expose `from_u64s`/`from_bytes`/`from_hex`,
  `to_bytes`/`to_hex`/`as_u64`, `parse_traceparent([u8])`, `to_traceparent()` and `child(...)`.
  Duplicate `traceparent` headers decode to `.None`.
- **Removed HTTP client helpers:** `http.Pool`, `http.FetchRequest`, `http.FetchReply`,
  `http.FETCH_*` and `http.from_fetch_headers` are gone; redirect callers match
  `http.RequestError` variants and future generated clients target `http.Client`/
  `ClientRequest`/`ClientReactorConfig`.
- **Raw `std.tasks.Tasks` lifecycle restricted:** raw lifecycle operations
  (`scope_enter`/`scope_exit`/`fork`/`join_raw`) require `std`/compiler or a local `ffi` package
  with `needs { std.Unsafe }`; Kardio code uses the high-level `scope {}`, `fork {}`,
  `with_timeout` and `CancelSource`/`CancelToken` API.
- **Ownership and read-only slices:** taking an owning/linear part from a borrowed value needs
  `.clone()`; writing through a returned read-only slice is refused (use `.view_of_mut()` on owned
  buffers); generic `mut` root clones keep wrapped views read-only. Extractors own values they
  store and keep borrowed `view` slices only for the call.
- **`blood rewrite` migration model:** `blood rewrite --to X --from Y [--json]` previews versioned
  migration rules (for example `to-0.0.24.blood`); on this repository the preview reports
  `applied:false`, `files:[]`. `blood --frozen` now means `--locked` + `--offline` with caching;
  use `--read-only-store` for a read-only store.

- **New in 0.0.29:** `crypto.awslc` needs `.Random` on its `Dep`. `crypto.Error` has the variant `InvalidKey`, so an
  exhaustive `catch` names it. `std.os.from_raw` and `watch.Watch.attach` need `std.os.Libc`, which only a package with
  `ffi` may provide: the CLI has it, the library and an app do not. `sql.where_all` puts brackets around each condition.
- **New in 0.0.27 and 0.0.28:** every `Grant` names its `source`, and `bsqlite` and `sql.sqlite` need `.Random`. A PostgreSQL pool
  asks for `crypto.Crypto` and `tls.Tls`, so `kardio.Db.Postgres` does too. The library stays free of C code: the `main` of
  the CLI and of an app provides `crypto.awslc` and `tls.awslc`, and the library's own tests use `crypto.Unaudited` and
  `tls.Disabled`. Only the body of `main` or of a test may provide a C service, and its package must be in `deps`, not in
  `test_deps`. `http.open_static_file` answers 404 for hidden files; Kardio allows `/.well-known`.
- **New in 0.0.26:** a package declares every package that it names, also one that a dependency brings
  (`undeclared_dep`), and the rights of a direct dependency stay on its own `Dep`. A value of a type parameter
  that moves into a callback needs `std.Storable`. A statement on a missing SQLite table gives `sql.Error.Usage`.

## Models, migrations and the database (Phase 3)

Checked on Blood 0.0.28 with `Db.Memory`, a SQLite file and PostgreSQL 17.12. The tests are
`tests/conformance/conformance_tests.blood` (one suite for the three layers) and the tests
"models of every field type work in a new app" in `cli/src/cli/new_tests.blood`, which create an app, migrate its
database and run its own tests. The PostgreSQL part runs only when `KARDIO_TEST_PG_URL` is set. CI sets it only in the separate `postgres` job
in `.github/workflows/ci.yml`, which runs on `main` pushes only against a pinned `postgres:17.12`
service container (`pg_isready` healthcheck, database `kardio_test`). The job passes `KARDIO_TEST_PG_URL`
through the environment only — the credential is the ephemeral service-container password for the test
database and no secret is committed to the repo. `scripts/check-pg-lane.mjs` fails the job unless
`picked > 0`, `skipped == 0` and `failed == 0`, so a skipped green cannot pass. The default hermetic
`blood test` lane stays Docker-free. `KARDIO_PG_URL` remains the real-app override for the server and
`kardio db` (below).

- **One store, three layers.** `Db.Memory`, `Db.Sqlite` and `Db.Postgres` give the same services:
  `kardio.Db` (users, transactions, row locks), `DbPaged`, `DbModel` (generated models) and `DbStore`. The shared code is
  in `src/db_ops.blood`; a layer only runs one typed operation (`src/db_store.blood`). A write touches the
  rows it names and nothing else.
- **Configuration.** `[db]` in `kardio.toml` names the driver. `KARDIO_PG_URL` replaces the PostgreSQL `url`, for the
  server and for `kardio db`, so a password stays out of the file. A PostgreSQL pool opens its connections on first
  use: a server starts while the database is away, and answers 503 until it is back. `/health/ready` asks the
  database through a bounded `Db.probe` (via `Health.Database`); `/health/live` stays independent.
- **Timeouts.** PostgreSQL gets the statement, lock, idle and transaction limits with the first message of a session.
  SQLite cannot stop a running statement, so there only the wait for locks and the whole transaction are limited.
  `kardio db migrate` runs without a statement limit, because building an index may take long.
- **Transactions.** `kardio.Db.transaction({ tx => provide { kardio.Db.InTx(tx) } { ... } })?`. The inner `provide` is needed:
  Blood does not rebind a service for a closure that the caller wrote. After a failed statement PostgreSQL
  refuses every further statement of that transaction; SQLite and memory do not.
- **Outbox.** `kardio db migrate` creates the table `kardio_outbox`. Records are written in the transaction of the data. Nothing
  sends them yet: the worker is planned for Phase 7.
- **Applied migrations** are recorded in the database only (`schema_migrations`, by `sql.migrate`). `validate` compares the
  checksum of each applied `.sql` file. A `.down.sql` file has no recorded checksum, so an edit of it is not noticed.
- **Drift.** `kardio check` reads `CREATE TABLE`, `ALTER TABLE` and `DROP TABLE` of all migration files
  (`src/dbschema.blood`); `kardio db status` also reads the live database. Both compare column names. Types are compared by
  `kardio db diff` against the files. A table without a model is not drift, but `diff` lists it.
- **Field types.** `kardio.DbField` says how a type becomes a database value:

  | Field | PostgreSQL | SQLite |
  |---|---|---|
  | `u64` as `id` | `BIGINT` identity | `INTEGER PRIMARY KEY` |
  | `u64`, `i64` | `BIGINT` | `INTEGER` |
  | `f64` | `DOUBLE PRECISION` | `REAL` |
  | `bool` | `BOOLEAN` | `INTEGER` |
  | `Decimal` | `NUMERIC` | `TEXT` |
  | `Timestamp` | `TIMESTAMPTZ` | `TEXT` |
  | `Uuid` | `UUID` | `TEXT` |
  | `JsonValue`, `Vec<T>` | `JSONB` | `TEXT` |
  | `str`, `Email`, an enum | `TEXT` | `TEXT` |

  `Option<T>` is a nullable column. SQLite sorts a `Decimal` as text. A `Timestamp` has whole seconds, so a fraction
  that another program wrote is dropped. `created_at` and `updated_at` of `timestamps` are columns, but a model sees
  them only if it declares them as fields.
- **Differences that stay.** Rows with a missing value come first in SQLite and memory and last in PostgreSQL.
  `Db.Memory` checks unique values for users only, not for other models. Table names must be plain identifiers.
- **`sql` in the app.** Generated model code writes `sql.Val`. Blood has no name for the type of another package, so
  `kardio new` declares `sql` in `package.blood` of the app. Handlers still use `kardio.Db`; `kardio check` refuses `sql.*` in them.
- **Not there yet:** relations in queries, joins and aggregates (Phase 4), typed
  migrations, and the reason of a `500` in the server log. Seeds are implemented in Phase 3.3
  (`app/seeds.blood` factories, `_kardio_seeds` bookkeeping); `kardio dev` starts the app and
  its database in Phase 3.3, with Podman support still disclosed debt (Docker only).

## Known limits of deploy settings (measured 2026-12-31)

- `KARDIO_PROFILE`, `KARDIO_PG_URL` and the `env:` references of secrets are the only variables. `PORT` and `DATABASE_URL`
  are not read.
- `kardio check --deploy` sees its own environment, not the one of the server. Set the same variables for both.
- Each event is one unbuffered write. A slow reader of stdout slows the requests down, and events are lost only when
  stdout is closed or full. There is no level setting.
- An unused setting stops `check --deploy`, but not the start: the server warns and goes on.

Planned: Phases 3.1 and 3.2 (`docs/research/twelve-factor.md`).

## Supported today (used by the seed)

- **Refinement types** — `type Email = str where <pure total bool>`; construction traps on violation.
- **Effects** — `needs { services }` and `fails { error types }` are checked by `blood check`.
- **Services and layers** — `service`, `layer`, `provide { ... }`; layers can be stateful using typed
  `let` steps and `std.sync.Mutex`.
- **Borrowed views** — `view T`, `view str`, `view [u8]`, borrowed slices.
- **Built-in derives** — `Copy, Eq, Ord, Hash, Show, Default, std.Draw, std.bind.Pack,
  cli.Command, abi.C` and others listed by `blood guide language`.
- **Package-defined derives** — a package can declare a trait with `@deriver(fn, attrs: ...)`, where
  the function turns `std.meta.Schema` into a `std.meta.DerivePlan`. Checked on 2026-12-26 with a
  trial `Table` derive used from another package: field attributes (`primary_key`, `unique`) worked
  and it produced a `CREATE TABLE` string. Kardio does not use this yet.
- **Testing** — `test "..." { ... }` in `*_tests.blood`, `provide { ... }` with `Db.Memory`,
  `Queue.Inline`, `std.sys.Clock.Fixed`, `std.sys.MemFs`, `pkg/verify` property/model checking.
- **Compiler JSON** — `blood check --json` and `blood map --json` already emit machine-readable
  payloads, but their shape is compiler-native, not Kardio's stable schema.
- **Cryptography (trusted backend)** — Blood `std.crypto` ships Argon2id (`argon2id`,
  `Argon2Params`), AES-GCM and ChaCha20-Poly1305 AEAD, HMAC/HKDF, SHA-2/3, `ct_eq`, CSPRNG/Wipe,
  and `pkg/jwt` exists. Project decision (2026-12-26): trust Blood cryptography for Kardio's crypto
  backend via `kardio.Crypto` (no custom algorithms). Blood marks these primitives as unaudited, and
  the docs must say so. TLS is terminated by the web server in front of Kardio.
  These crypto primitives are available for auth/session/token/encrypted-field requirements
  (`CRYPTO-01`/`CRYPTO-02`, `AUTH-*`, `SEC-*`).

### `kardio.Crypto` on `crypto.Crypto` (Phase 3.2, CRYPTO-03, D-01..D-04)

`kardio.Crypto` (`src/http/crypto.blood`) declares `needs { crypto.Crypto }`
(`Crypto.Live` also needs `std.sys.Random`). The generated `main` provides
`crypto.awslc.Sys` / `crypto.awslc.Live` (AWS-LC FFI, `allow_ffi`); tests
provide `crypto.Unaudited` (pure Blood, no C code) only. The library links no
C code for cryptography. Decisions D-04 (hard failure) and D-02 (ChaCha
retention) are recorded in
`.planning/phases/03.2-production-foundations/03.2-CRYPTO-DECISIONS.md`.

| Operation | Disposition | Why |
|---|---|---|
| Argon2id (`hash_password` / `verify_password` / `needs_rehash`) | Delegates to `crypto.Crypto.argon2_hash_into` with `crypto.argon2.Params { variant: .Argon2id }` | Covered by the layer; encoded-hash format `argon2id$m=...,t=...,p=...$<salt>$<tag>` stays byte-identical |
| HMAC-SHA-256 (`hmac_sign` / `hmac_verify`) | Delegates to `crypto.Crypto.hmac_sha256`; constant-time compare retained | Covered by the layer; 32-byte tag unchanged |
| AES-GCM (`seal` / `open`, envelope version 1; `raw_aes_gcm_*`) | Delegates to `crypto.Crypto.aes_gcm_seal_into` / `aes_gcm_open_into` | Covered by the layer; envelope header, nonce and tag layout unchanged |
| HKDF (`hkdf_derive`, `hkdf_sha256`) | Rebuilt from `crypto.Crypto.hmac_sha256` only (RFC 5869 extract/expand; empty salt = 32 zero bytes; cap `CRYPTO_MAX_HKDF_LEN` = 4096) | `crypto.Crypto` has no HKDF primitive; the construction is HMAC-only |
| SHA-256 / SHA-512 hex (`sha256_hex` / `sha512_hex`) | Retained on `std.crypto` | `crypto.Crypto` has no raw digest primitive; these are unkeyed hex digests |
| ChaCha20-Poly1305 (`seal_chacha` / `open_chacha`, envelope version 2; `raw_chacha20_poly1305_*`) | Retained on `std.crypto` (D-02 keep-chacha, removal deferred past Phase 6) | `crypto.Crypto` has no ChaCha20-Poly1305; removing it would break stored version 2 envelopes |
| Constant-time compare (`ct_equal`) | Retained as `std.crypto.ct_eq` | Stateless, no key material |
| In-place wipe (`wipe`) | Retained as `std.crypto.Wipe.wipe_in_place` | No `crypto.Crypto` wipe primitive |
| Random (`random_token` / `random_bytes`) | Unchanged: `std.sys.Random` (live) / SplitMix64 (memory) | CSPRNG is not a `crypto.Crypto` operation |

After this phase the library never calls the covered primitives directly:
`grep -nE 'std\.crypto\.(argon2id|hmac_sha256|aes_gcm|hkdf)' src/http/crypto.blood`
finds no call. Every `crypto.Error` is mapped to the single `CryptoError`
message struct; no backend diagnostics or key material leak. Stored
pre-change Argon2id, HMAC, AES-GCM version 1 and ChaCha20-Poly1305 version 2
fixtures still verify/open (D-03). A build target without an AWS-LC archive
(musl, Windows on ARM, WASM) stops with
`kardio: AWS-LC archive unavailable for target ${triple}: refusing to build
without AWS-LC (no std.crypto or Unaudited fallback)` via
`aws_lc_supported_target` / `aws_lc_target_error` in the generated `main` and
`scripts/check-aws-lc-target.sh` (D-04, no fallback in any profile). Blood
0.0.30 `crypto` / `crypto.awslc` bindings remain unaudited.

### Database pool, `direct_url` and the pooler lane (Phase 3.2, DB-07/DB-08)

`[db] pool_size` (default `10`) and `acquire_wait_ms` (default `5000`) are parsed into `DbConfig`
with `KARDIO_DB_POOL_SIZE` / `KARDIO_DB_ACQUIRE_WAIT_MS` winning over the file; `0` for either is
rejected in `prod`. PostgreSQL wires them into `sql.pg.PoolConfig` (`max_size` / `acquire_timeout_ms`)
with `stmt_cache = .Off`; SQLite caps its idle list and bounds the acquire wait. Pool exhaustion is
a typed `DbError` kind `pool_timeout`, answered `503` with `Retry-After: 1`. `direct_url`
(`KARDIO_DB_DIRECT_URL`) is used by `kardio db` for all seven actions (`migrate`, `rollback`,
`status`, `validate`, `diff`, `squash`, `seed`); an unavailable `direct_url` exits `1` naming it,
with no fallback to `url`; runtime layers keep `url`. Concurrent `migrate` runs hold a PostgreSQL
advisory lock (`pg_advisory_lock(20260302)`, dedicated single-connection pool) or a SQLite file lock
(`migrations/.kardio-migrate.lock`, 5_000 ms) for the whole run and re-check applied state after
acquiring it. Behind a transaction pooler (opt-in `scripts/pooler-lane.sh`), the three time limits
(`statement_timeout`, `lock_timeout`, `idle_in_transaction_session_timeout`) are passed as startup
parameters and the pooler must list them in `track_extra_parameters`; PgBouncer 1.25.2 accepts the
tracking but does not apply the timeouts from `options`, so the lane enforces them as PostgreSQL role
defaults and asserts the negative (without `track_extra_parameters` the options connection is
rejected). The peak-connection formula (`processes × pool_size × 2`) is documentation only in
`docs/research/database-connections.md`; `kardio check` does not block on it.

### Production-start refusal and spool root (Phase 3.2, CONF-05/CONF-06)

The generated `main` calls `kardio.startup_production_refusal` before `Http.run` and returns exit `2`
with no server started when the effective profile is `dev`, the `base_url` is loopback, or no `[db]`
driver (`url` or `path`) is set, naming the offending setting; `kardio check --deploy` is unchanged
(exit `1` on error diagnostics). `[server.limits] spool_root` (default `var/spool`, env
`KARDIO_SERVER_LIMITS_SPOOL_ROOT`) replaces the hardcoded root: spool files are named
`kardio-<pid>-<shard>-<conn>-<request>.part`, and `Http.run` scans the root at startup removing only
cleanly parsed files whose PID is dead (`kill(pid, 0)`; `EPERM` counts as alive).

## Gaps versus the target surface

| Target | Gap in Blood 0.0.30 | Current approach |
|---|---|---|
| Package-defined attributes on plain functions | A package cannot add its own attributes to a plain function, but it can offer a derive for one: `@derive(http.Route)` on functions is tested in Blood 0.0.28 (`pkg/http/route_derive_tests.blood`). Not tried in Kardio | `kardio` parsers read the DX-01 arrow route/channel/stream entries from `app/routes.blood` and `@kardio.job` declarations from `app/jobs/`, lowering them to plain Blood wrappers under `app/generated/`; seed uses plain functions |
| `@derive(kardio.Table)` | `@derive(sql.Table)` refuses fields with a refinement (`email: Email`): "refined fields are not supported by sql.Table". A package derive itself works; relations and row decoding are untested | Generate typed SQL wrappers from model declarations in `kardio gen` / `kardio check`; derive versus codegen is an open decision (SPEC §9) |
| Generic `kardio.Db.insert<T>` | Generic CRUD ops are not expressible as a simple service op | `kardio gen` writes typed operations for each model (`app.generated.Db.insert_product`) |
| `std.sys.MemFs` in tests | Supported (`provide { std.sys.MemFs }`) | Used directly |
| `where` email rule with `str.contains` | `contains` is not accepted by the totality checker for `where` | `has_at` pure loop helper in `src/types.blood`; untrusted input goes through `parse_email` returning `ValidationError` |
| `where` `.check()` on `str` | `Email.check(s)` is refused for `str` (`unsupported_type`) | `parse_email` validates with the same rule before constructing `Email` |
| Stable diagnostic JSON with contract/patch | `blood check --json` gives compiler-native diagnostics | Kardio CLI normalizes into `schemas/check.schema.json` (see "Implemented CLI (Phase 1)" below) |
| Shareable effects for worker-pool handlers | `shareable service` layers may `needs` only shareable services; `sql.Db` and `std.sys.Env` are not shareable (while `std.sys.Clock/Fs/Net/Random` are) | `kardio.Db`/`Queue`/`Hub` (and memory/inline test layers) are `shareable service`s over `Shared`/`Mutex`/pool state; env is read at startup; handlers expose only shareable effects (SPEC §2.6) |

## Seed design decisions

- **Stateful layers and initialization.** A layer's `let` step must call a non-generic helper (not a
  generic method call inline). `new_db_state()` / `new_queue_state()` wrap `std.sync.Mutex.new(...)`.
- **Errors are explicit value structs.** `ValidationError`, `DbError`, `QueueError` derive `Show, Eq`
  and are listed in action `fails` rows.
- **Validation happens before side effects.** `create_user` validates inside `Db.insert_user` before
  allocating an id or touching the queue; the integration test asserts count and queue stay at zero
  on invalid input.
- **No host capabilities required for the library.** `src/` needs only the `std.sys.Clock` service in
  `create_user`; tests provide `std.sys.Clock.Fixed`.
- **Tests are deterministic.** Each test gets fresh `Db.Memory` and `Queue.Inline` state from
  `provide`; no filesystem, network or wall-clock dependencies.

## Implemented CLI (Phase 1)

The `kardio` binary is Blood code in the `cli/` sibling package: entrypoint
`kardio_cli.cli.main` (`cli/bin/kardio.blood`), implementation in `cli/src/cli/`.
The library package keeps shared config/diagnostic/parse/DB logic under
`src/` and depends on no CLI-only package (`tui`, `terminal`, FFI). `package.lock` pins the first-party
dependencies `toml`, `diff` and `http` (with its grants and transitive packages) to the v0.0.30 tag commit
`c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`; `blood-lint.json` carries the repo lint allow-list.
There is no version check on the external `blood` binary in `PATH`; a missing `blood` is an
environment error envelope with exit `2`.

- **Package split (Phase 2.1 Plan 05).** `workspace.blood` lists the two packages: the root
  `kardio` library and the `cli/` package (`kardio_cli`, entry `kardio_cli.cli.main`). Pure
  parsing, analysis, lowering, codegen, templates, checks, DB helpers and shared diagnostics walk
  live under `src/` under namespace `kardio.cli`; CLI presentation, argument parsing and command
  dispatch live under `cli/src/cli/`, and `cli/bin/kardio.blood` is a wrapper that calls
  `kardio.cli.run_main()`. `cli/package.blood` is the only manifest with `tui`, `terminal` and
  `ffi: Ffi {}`; it depends on `kardio` by path. `blood pkg lock` produces the single root
  `package.lock` with 20 workspace dependencies (14 for generated apps, which depend only on the
  library). Build the binary with `blood build kardio_cli.cli.main -o ./kardio-bin`; run the full
  test suite from the repository root with `blood test`.

- **Output/error contract.** `--json` prints a single JSON object on stdout (no banner, no ANSI);
  human output goes to stderr. Failures before a result exists use the error envelope
  (`schema_version`, `command`, `ok: false`, `error: { code, message, hint }`) with stable
  `kardio::<area>::<slug>` codes. Exit codes: `0` success, `1` findings/failures/drift, `2`
  usage/config/environment, `3` internal. Human styling is TTY-gated ANSI from a fixed SGR set;
  piped/`--json` output has zero escapes. Ordering is deterministic (files by path, diagnostics
  by `(file, line, column, code)`).
- **Template embedding.** `src/templates.blood` mirrors `templates/kardio.toml` and
  `templates/SKILLS.md` byte-for-byte; a drift test (`cli/src/cli/templates_tests.blood`) fails when
  the embedded constants and the template files diverge and asserts the Phase 2 config keys,
  DX-01 grammar and layout tokens. `kardio sync` regenerates only the GENERATED blocks of an app's
  `SKILLS.md`; template prose lives in the templates above.
- **Lowering layout.** Generated apps keep target-surface declarations `unloaded` in
  `package.blood` (`app/routes.blood`, `app/models`, `app/jobs`); `kardio gen`/`kardio check`
  lower them to plain Blood under `app/generated/{models,routes,jobs}.blood` so the app passes
  `blood check`/`blood test`/`blood lint` on Blood 0.0.30. Generated apps are stdlib-only and do
  not depend on the `kardio` package yet (D-05; the dependency arrives with Phase 2+ handlers or
  package publication). Whether `kardio.Table` becomes a package derive (`@deriver`) or stays
  codegen remains an open decision (SPEC §9) — neither is settled.
- **Manifest.** `.kardio/generated.json` (`schema_version` + sorted `files[]` of
  `{path, sha256}`) tracks only regenerable files; `kardio.toml`, `package.blood`, and
  `SKILLS.md` are excluded. Lowering refresh and `gen` writes are manifest-gated: absent or
  hash-matching files are written atomically, user-edited files yield
  `kardio::generated::user_edited` and are never overwritten.
- **Test state.** `.kardio/test-state.json` (gitignored) records `green_commit`, per-file dirty
  SHA-256 entries (`"deleted"` for missing files), and their fingerprint. It is written
  atomically only after a `--changed` run that covered the change set, actually invoked
  `blood test`, and finished fully green (`failed == 0`, `skipped == 0`,
  `passed == selected`, inside a git repo). Missing/corrupt/unresolvable state runs the full
  suite; zero-change `--changed` returns `selected: 0` without invoking `blood`. Dirty files are
  collected with `git status --porcelain --untracked-files=all` so new files in brand-new
  directories are fingerprinted instead of collapsing to a `dir/` entry; `app/jobs/**` edits
  widen to a full run because job declarations lower into generated code. Observed Blood 0.0.28
  `blood test --json` shapes handled by the mapper: `observation: null` on refused choices,
  `[check]` refusals duplicated in both `choices` and `refusals` (deduplicated), and
  seeded-tape/`verify.property` failures whose detail carries no path (locations come from the
  test-location index; replay tokens/minimized draws are parsed from `original`/`reduced` and
  from `detail`).
- **Diagnostics and patches.** Known compiler cases normalize to stable codes with
  `contract` (`expected`/`found`/`missing`/`unexpected`), `hint`, and an apply-verified
  unified-diff `patch` (attached only when `diff.apply_unified` reproduces the edited bytes);
  everything else keeps `file`/`line`/`column`/`message` under `kardio::blood::error` with no
  patch. Contract diagnostics against lowered jobs retarget to the owning `app/jobs/`
  declaration. Known limits: for a bare failing call the row patch adds the `fails` declaration
  but Blood also requires `?` at the call site, so that diagnostic can persist on recheck
  (canonical `expr?` call sites clear fully); multiline `needs`/`fails` rows omit the patch
  (contract/hint still emitted) per the safe-edit fallback.
- **TLS profile rules.** The effective profile (`[app] profile`, overridden by
  `[profiles.<active>]`, read from raw `kardio.toml`) drives production warnings: in `prod`,
  effective `tls != "proxy"` warns (`kardio::tls::direct_in_prod`) and a non-loopback,
  non-Unix-socket bind without a proxy warns (`kardio::tls::nonloopback_bind`), each with a
  verified `kardio.toml` patch. Dev/test profiles are silent; warnings never fail normal
  `check` (Plan 02-18 `check --deploy` escalates the same codes/copy/patches to errors).
- **Frozen schema policy (Phase 2, D-34/AGENTS).** `schemas/check.schema.json` and
  `schemas/map.schema.json` stay at `"schema_version": "1"` with their existing strict shapes
  (`additionalProperties: false`, code pattern `^kardio::[a-z0-9_]+::[a-z0-9_]+$`). Phase 2
  diagnostics reuse the existing `contract.kind` enum values: `route` for route, middleware,
  legacy-signature, health-route and security-route issues; `hub` for channel, realtime and topic
  issues; `needs` for shareable-service/worker-reachable issues; `tls` for TLS and deploy security;
  `mode` for layout/mode artifacts. No new required fields and no unlisted fields are added. The
  `kardio routes --json` fields `builtin`, `route_kind`, route `limits`, channel lifecycle types
  (`state_type`/`client_event_type`/`server_event_type`) and `topic` are documented CLI-shape
  fields only, not a `map.schema.json` change (`map --json` remains strict and excludes them).
  If an implementation later finds a new field unavoidable, bump **both**
  schemas to `"schema_version": "2"`, update mirror tests and docs in the same commit.
  `schemas/assets.schema.json` is a separate, new version-1 contract (draft 2020-12) for the
  static asset manifest at `.kardio/assets.json`: logical asset path to a strict entry
  (`url`, `content_hash`, `size`, `mime`, `sri` with SHA-384 default, optional `precompressed`
  `br`/`gzip`/`zstd` variants). Phase 2 loads an embedded/provided manifest without per-request
  directory scans; Phase 5 writes/fingerprints it.
- **Phase 2 config template contract (`templates/kardio.toml`, mirrored in `KARDIO_TOML`).**
  `templates/kardio.toml` is the canonical config surface and `src/templates.blood`
  `KARDIO_TOML`/`SKILLS_MD` mirror both templates byte-for-byte (enforced by
  `cli/src/cli/templates_tests.blood`). It adds:
  - `[channels] mode = "realtime"` (`basic` | `realtime`; realtime requires
    `tests/channels/<name>_model_tests.blood`). Since 2026-12-31 the template holds only settings that
    something reads: `unused_settings` in `src/config_keys.blood` is the list of the others.
  - `[server] runtime = "generated"` (`generated` | `custom`), `allowed_hosts = []`,
    `allowed_origins = []`, `trusted_proxy_cidrs = []` (empty defaults; production derives
    Host/Origin from `[app] base_url` plus explicit lists; CORS deny-by-default; `X-Forwarded-*`
    trusted only from listed proxy CIDRs), and the `[server.limits]` table with positive safe
    defaults (`max_head`, `max_headers`, `max_body`, `max_chunked_wire`, `idle_ms`,
    `read_progress_ms`, `write_ms`, `linger_ms`, `body_buffer_bytes`, `body_spool_bytes`,
    `compress_max_ratio`, `ws_max_frame_bytes`, `ws_max_message_bytes`, `ws_max_queue_bytes`,
    `sse_max_queue_bytes`, `sse_heartbeat_ms`, `h2_max_streams`, `h2_max_body`, `h2_max_buffered`).
    Zero-meaning contract (Plan 02-28): `0` for a byte/count cap means explicitly
    disabled/unbounded, translated at the Kardio mapping layer to that layer's unbounded
    representation (`None`, `std.u64.MAX`, or a `cap > 0` guard) — never a hidden default and
    never a literal `0` into a literal-cap target; `0` timeouts (`idle_ms`, `read_progress_ms`,
    `write_ms`, `linger_ms`) are rejected by name at config load, and `body_plan = "spool"`
    always requires a positive cap. The template never uses `0` for security-relevant
    caps/timeouts and `check --deploy` rejects zero/weakened prod values. Route/group `limits { ... }` and targeted `limits <verb> "<path>" { ... }` blocks
    override these per route (D-19).
  - `[security] crypto = "live"` (`live` default | `memory` test only, rejected for production),
    base `secret_refs = []` (`"env:VAR"` / `"file:/path"` references only; literal secrets are
    rejected; dev may run empty with an ephemeral key + warning), and
    `[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]` as the explicit required
    production reference — `KARDIO_SECRET_KEY` must be set to a non-placeholder value (32+ bytes)
    before production startup or `kardio check --deploy`; a pristine/unconfigured prod profile
    fails closed with `kardio::security::secret_missing`.
  - **Effective profile merge rule.** The effective config is the base tables plus the selected
    `[profiles.<profile>]` tables with nested overrides (base table keys retained unless overridden,
    deepest key wins). Runtime startup, `kardio check` and `kardio check --deploy` must resolve
    through one shared resolver; normal `check` reports syntax/secret-ref errors and warnings exit
    `0`, while `--deploy` evaluates the merged prod profile and emits `severity: "error"` (exit
    `1`) for insecure defaults above. Plans 02-13/02-18/02-19 implement against this contract.
- **Phase 1 `check` scope boundary.** Phase 1 covers types (via `blood check`), route/layout
  validity, `needs`/`fails` contracts for handlers and jobs, mode artifacts, fullstack
  view/SEO scaffolds, and TLS warnings. Full model/typed-operation analysis and SQL/schema-vs-
  migrations checks land with Phases 3/5. `map`/`routes`/`sync` use Kardio's static analysis as
  the primary source and `blood map --json` only as optional supplementary compiler data.
- **Tests run without a network.** Kardio's tests check, build and test generated apps, and those use `verify`. `blood pkg fetch`
  gets only what `package.blood` declares, so `verify` is a `test_deps` entry of Kardio itself. Before 2026-12-29 it was
  missing: CI fetched it in a separate step, and 5 tests failed for anyone who builds Kardio offline. CI now runs
  `blood test` without a network.
- **Verify fixture.** `tests/fixtures/verify_app/` is a minimal offline Blood package with a
  pinned first-party `verify` test_dep (`package.lock` at the v0.0.30 commit above) and one
  deterministic `verify.property` invariant spec; it runs through both `blood test --json` and
  the built `kardio test --json` with no Docker, ports, or network.

- **Phase 2 HTTP extraction boundary (Plan 02-05).** `src/http/extract.blood` decodes
  handler inputs from `kardio.Request` and returns typed `ValidationError`s instead of trapping:
  - **JSON bodies:** `decode_json<T>` / `extract_json<T>` call `std.json.decode_bytes<T>` inside a
    `try`, catch `std.json.Bad` (including refined `where` field violations reported by the
    `std.Json` derive) and map it to `ValidationError { field, message }` with
    `field = bad.field` (or `"body"` when absent/empty) and
    `message = "invalid value for <field>: expected <expected>"`. Raw request bytes are never
    echoed. Validated refined fields never call `.check()` (unsupported for `str` in 0.0.30).
    `validation_problem` renders that error as a `422 application/problem+json` RFC 9457 body
    with `code: "validation_error"` and optional `field`.
  - **Path params:** `extract_path_str/u64/i64/f64/bool/enum` percent-decode with
    `std.url.decode_segment`, reject empty/control/slash/dot-ending segments, parse integers with
    overflow-safe `std.num` parsers (negative/overflow rejected for unsigned), accept a finite
    `f64`, and accept only `true`/`false`/`1`/`0` (ASCII case-insensitive) for `bool`. Failures
    return `ValidationError { field: <param name>, message: "expected <type>" }`.
  - **Query/Headers/Cookies:** `extract_query<T>`, `extract_headers<T>` and `extract_cookies<T>`
    wrap a `@derive(std.Json)` target with snake_case fields into `kardio.Query<T>`,
    `Headers<T>` or `Cookies<T>`. Query strings split via `http.parse_query_pairs`
    (`application/x-www-form-urlencoded`: `+` is space, strict `%XX`/UTF-8). Header names are
    matched ASCII case-insensitively and normalized to snake_case (`X-Request-Id` ->
    `x_request_id`). Cookies come from the `Cookie` header through `http.Cookie.get` (trimmed,
    unquoted). Duplicate keys are last-wins. Unknown/extra keys are **ignored** unless the target
    struct opts into `@std.Json(deny_unknown_fields)`, which rejects them naming the key. Scalar
    target fields are coerced from string values with bounded parsing; missing required fields or
    invalid scalar values return `ValidationError` naming the field (never echoing the value).
    `pkg/http` rejects malformed `%` escapes in the request target with `400` before dispatch.
  - **Raw views:** `extract_raw_body/path/query` return borrowed `view [u8]` slices valid only for
    the handler call; handlers that keep values clone/own them before returning. `view [u8]` body
    opt-in is the true zero-copy path. `pkg/http` 0.0.30 has no public zero-copy `view str`
    accessor for headers or path params (they return owned `str`), so raw `view str` header/param
    views are not offered.
  - **Route lowering (Plan 02-05):** `lower_routes` emits `app/generated/routes.blood` with the
    deterministic `GeneratedRoute`/`GeneratedLimits` summary plus a plain-Blood
    `pub layer Routes: kardio.Routes`. `route_specs()` carries deterministic ids, method,
    `kardio.RouteKind`, declared path, normalized `pkg/http` pattern, handler, declaration-order
    middleware and `kardio.RouteLimits` overrides; `dispatch` matches route id, extracts handler
    parameters with the helpers above, calls the handler once (using `?` when the handler has
    `fails`), maps `kardio.Created<T>` to 201 JSON, `kardio.Html` to 200 HTML, `()` to 204, `str`
    to 200 text/plain and other typed values to 200 JSON, and catches failures as sanitized 500
    problem responses until Plan 02-08 adds canonical mappings. No handler signature appears in
    `routes.blood`. Until generated apps gain the `kardio` dependency (Plans 02-19/02-20),
    `PKG_BLOOD` lists `app/generated/routes.blood` as `unloaded` so stdlib-only generated apps
    still pass `blood check`.

- **Middleware (Plan 02-09, closures since 2026-12-31).**
  - A module at `app/middleware/<name>.blood` (names: ASCII letters, digits, `_`, `-`) declares
    `pub fn run(req: kardio.Request, next: kardio.Request -> kardio.HttpOutcome) -> kardio.HttpOutcome
    needs { .. } fails { .. }`. It returns `next(req)`, a changed outcome of it, or an outcome of its own.
  - `next` is a Blood closure parameter. It can be called and passed on, but not stored. The compiler
    carries the `needs` of the inner steps through it, so a middleware names only its own. Before,
    `kardio.Next` held an `fn` pointer, which cannot have `needs`: a handler with a service behind
    middleware did not compile.
  - Every call of `next` runs the inner steps again. Nothing stops a second call, so call it once.
  - Lowering emits `route_<id>_dispatch` for the handler and one `route_<id>_after_<i>` for each
    middleware, `after_0` outermost in declaration order. A step needs what it and all inner steps need.
    Replies, streams and channels use the same chain; for a stream or a channel it runs once, before the
    open, and never for a socket event.
  - A step catches the declared `fails` of its middleware and answers with the canonical problem
    response, so the step outside it always gets an outcome. A failure that ends in a 500 is logged as
    `kardio::http::handler_error`, like one of a handler.
  - `provide` around `next(req)` does not reach the handler: Blood does not rebind a service for a
    closure that the caller wrote. Signatures are read by
    `resolve_middleware_sigs` (missing/invalid modules and misplaced
    `middleware` blocks are reported by `kardio check` as
    `kardio::middleware::missing` / `kardio::middleware::invalid_contract`;
    lowering falls back to a direct call).
  - Built-in pipeline order is fixed and shared: `request_id` ->
    `host_origin_proxy` -> `security_headers` -> `session_csrf` -> `rate_limit`
    -> `user_middleware` -> `handler` (after-steps unwind in reverse as the
    continuation stack returns). `builtin_pipeline_order()`/`pipeline_stage_name`
    expose the order; `run_builtin_pipeline(req, hooks, dispatch)` runs the
    built-in pre-dispatch hook slots (default pass-through; Exchange performs
    Host/Origin/proxy checks in `check_head` and security headers/CSP/request
    ID in `on_send`; Plans 02-11/Phase 5 fill session/CSRF and rate-limit).
    `Exchange.handle` runs `run_builtin_pipeline` around `Routes.dispatch`
    (which executes the generated declaration-order user middleware chain).
  - Continuation capacity is bounded (`NEXT_MAX_STEPS = 32`; extra steps are
    dropped fail-closed and nesting stays well below the cap).
- **Phase 2 security baseline (Plan 02-09).** `src/http/security.blood`:
  - `SecuritySettings` (safe defaults: `csp = Nonce`, `cookie_secure = true`,
    `csrf = "token_origin"`, empty `allowed_hosts`/`allowed_origins`/
    `trusted_proxy_cidrs`, `base_url = http://127.0.0.1:4000`, `bind =
    127.0.0.1:4000`, `memory_host = "localhost"`, `tls = "proxy"`, profile
    `Test`) is provided through the shareable `Security` service
    (`Security.Default` for safe defaults; `Security.Custom(settings)` for
    resolved config, stacked on `kardio.Crypto`). Plan 02-13 maps
    `EffectiveConfig` into `Security.Custom`; `Http.run`/`runtime_start_server`
    now `needs { Security }`.
  - Host validation runs early in `Exchange.check_head` before body/worker:
    dev/test derive the allowlist from `base_url`, `bind`, and the in-memory
    test host (`memory_host`, plus loopback aliases when applicable); prod uses
    `base_url` plus explicit `allowed_hosts` only. Hosts are case-insensitive,
    host-only derived entries accept any port, explicit `host:port` entries
    match the exact port; malformed/missing/spoofed Host is rejected with a
    deterministic `400 application/problem+json` (`code: "invalid_host"`).
  - Origin validation on unsafe methods (POST/PUT/PATCH/DELETE) in `check_head`:
    the Origin must exactly match the normalized allowlist (`base_url` origin,
    explicit `allowed_origins`, dev/test derived origins); missing Origin is
    allowed for the baseline (CSRF token rules arrive Plan 02-11); safe methods
    are exempt; `null`/malformed/mismatched origins are rejected with `403
    application/problem+json` (`code: "invalid_origin"`). `allowed_origins`
    entries are exact origins; `*` is rejected/filtered (never wildcard).
  - `on_send` applies security headers to every exchange-produced response
    head (success, errors, 404/405, `check_head` rejections, SSE/101 heads):
    deterministic order `Content-Security-Policy` (when `csp = "nonce"`),
    `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`,
    `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy:
    camera=(), microphone=(), geolocation=(), payment=()`, and
    `Strict-Transport-Security: max-age=31536000; includeSubDomains` only when
    the configured transport is HTTPS (`base_url` scheme `https`; plaintext
    loopback never gets HSTS). Existing handler-set headers are never
    overwritten (security headers are added only when absent; documented
    precedence). `csp = "off"` omits CSP (dev only; Plan 02-18 rejects in
    prod). The default CSP is `default-src 'self'; script-src 'self'
    'nonce-<nonce>'; style-src 'self' 'nonce-<nonce>'; object-src 'none';
    base-uri 'self'; frame-ancestors 'none'`; if CSPRNG nonce generation fails
    a strict self-only policy without nonce is emitted (fail closed). Nonces
    are 16 bytes from `kardio.Crypto.random_token` (URL-safe base64; unique
    per response, deterministic under `Crypto.Memory` sequences);
    `csp_nonce_from_header` is the typed extraction hook for later views.
  - CORS uses `http.CorsConfig`/`http.cors_preflight`/`http.apply_cors`
    fail-closed: `cors_config_for` builds an exact `allowed_origins` list
    (filtering `*`/invalid entries), `allow_credentials = true` only with that
    explicit list (never `*` with credentials), `allow_methods` includes
    standard verbs and `allow_headers` `Authorization, Content-Type,
    X-CSRF-Token` (`max_age 600`). `check_head` answers `OPTIONS`+`Origin`
    preflights via `http.cors_preflight` (204; no ACAO/ACAM/ACAH for denied
    origins; `Vary: Origin` when an explicit allowlist is active). Responses
    from `handle` (including 404/405 and handler replies, inline and worker)
    receive `http.apply_cors` headers; `Vary: Origin` is preserved without
    duplicating existing `Vary` tokens. Default allowlist is empty (no ACAO).
  - Trusted proxy derivation (`peer_is_trusted_proxy`, `derive_client_info`,
    `client_info_for_request`): `trusted_proxy_cidrs` is empty by default, so
    `X-Forwarded-*` is ignored; CIDR matching supports IPv4/IPv6 and silently
    ignores malformed entries; `X-Forwarded-For` is parsed bounded and, when
    the immediate peer is trusted, selects the right-most untrusted hop (or
    left-most when all hops are trusted); a malformed chain or proto is
    ignored safely, falling back to the peer/base scheme. `pkg/http` 0.0.30
    `Exchange.check_head` does not surface the socket peer address, so the
    Exchange passes `peer_ip = None` today (all peers untrusted, fail closed);
    Plan 02-10 uses the same helpers for trusted `X-Request-ID`/`traceparent`
    acceptance and Plan 02-13/19 wire peer/config sources.
  - `on_send` echoes the validated `X-Request-ID` from the request context
    (CSPRNG-generated by default; see Plan 02-10 below).
  - Exchange integration: `HttpExchange`/`HttpExchange.Shard` override
    `check_head` (Host/Origin + CORS preflight) and `on_send` (security
    headers + telemetry request end; shard also removes request scope);
    `HttpWorkerHandler` applies CORS to worker replies. `Http.Memory` requires
    `{ Routes, Security, Telemetry, Crypto, std.sys.Clock }` (tests provide
    `Crypto.Memory`, `Security.Default`/`Security.Custom`, `Telemetry.*` and
    a clock layer). `templates.blood`'s
    `GENERATED_ROUTES`/`GENERATED_ROUTES_API` mirror the new lowering output
    (per-route dispatch/advance functions and direct dispatch arms).
  - `src/http/runtime_tests.blood` stays VM-pure (order/handshake pure tests);
    native middleware/security suites live in `middleware_tests.blood` and
    `security_tests.blood`.
- **Phase 2 observability (Plan 02-10, OBS-01).** `src/http/telemetry.blood`:
  - `kardio.Telemetry` is a shareable service (`emit`/`record_span`/
    `add_counter`, captured accessors `events`/`spans`/`counters`/`snapshot`/
    `clear`, and in-flight request-context ops `put_context`/`take_context`/
    `peek_context`). Typed `TelemetryEvent`, `SpanRecord`, `CounterEvent`,
    `SpanStatus`, `TelemetryLevel`, `TelemetrySnapshot`, `TelemetryField`
    derive `Show, Eq, std.Json`; field lists keep insertion order.
  - Layers: `Telemetry.Memory` (bounded 256-record drop-oldest ring buffers,
    `snapshot().dropped` counts evictions) and `Telemetry.MemoryBounded(n)`
    deterministic test sinks; `Telemetry.Json` JSON-lines stdout sink
    (`std.json` encoding, struct declaration order, escaped strings);
    `Telemetry.Pretty` single-line human stdout sink without ANSI codes;
    `Telemetry.None` no-op sink that still stores in-flight contexts so
    `X-Request-ID` works. `telemetry_sink_for_profile` maps test -> Memory,
    dev -> Pretty, prod -> JsonLines. Timestamps always come from the
    injected `std.sys.Clock` (fixed/test) or the caller.
  - Source-level redaction: `redact_name` denies (case-insensitive substring)
    cookie, authorization, token, password/passwd, secret, csrf, session,
    api_key/api-key/apikey/x-api-key, credential, private_key/private-key;
    `redact_fields` replaces sensitive values with `[redacted]` and clones/
    sanitizes every string into owned storage (ASCII controls escaped, field
    count and length bounds) before enqueue. Runtime lifecycle events never
    include headers, cookies or bodies; handlers that emit custom telemetry
    declare `needs { kardio.Telemetry }`.
  - Handler 500 telemetry (Plan 02.2-11, OBS-01): `kardio.handler_error_event(code, error_type,
    handler, request_id)` builds a sanitized structured error event with kind
    `error`, name `handler_error`, level `error`, message `handler error`,
    stable code `kardio::http::handler_error`, and fields `code`, `error_type`,
    `handler` (`file:line`). It is emitted from generated catch arms on every
    handler 500 (declared fails mapped to >=500, `DbError` whose kind maps to
    500, middleware unexpected). The generated server selects the telemetry sink
    by effective profile (`telemetry_sink_for_profile`: dev Pretty, test Memory,
    prod Json). `HandlerSig.line` (and `MiddlewareSig.line`) carry the handler's
    1-based line so catch arms use `location = "<file>:<line>"`.
  - IDs/trace: `generate_request_id` draws 16 CSPRNG bytes via
    `kardio.Crypto` as 32 lowercase hex chars (deterministic under
    `Crypto.Memory`; clock-hex fallback if the CSPRNG errors);
    `sanitize_request_id` accepts only `[A-Za-z0-9._-]{1,128}`;
    `new_request_context(existing, trace, trusted)` uses inbound values only
    when trusted, validates IDs and creates a `SpanContext.child` span;
    `parse_traceparent_header` accepts exactly one valid W3C `traceparent`
    (duplicate/malformed/absent -> None); `build_request_trace_context`
    snapshots method/path/route/start with injected `std.sys.Clock`.
  - Exchange/runtime wiring: `check_head` creates and installs the context
    and emits `request_start` (method, path, route_id when matched,
    request/trace/span ids); `on_send` echoes the validated `X-Request-ID`
    on every response (success/error/404/405/check_head rejection),
    optionally returns `traceparent` when `SecuritySettings.trace_response_header`
    is true, emits `request_end` (`status`, `duration_ns`, `outcome`, optional
    `reason`), records the `http.request` span and increments
    `http.server.requests`; `on_close` emits cancelled (`499`,
    `peer_closed`/`overflow`/`write_timeout`/`io_error`/`closed`) or drained
    (`503`, `shutdown`) `request_end` plus error span. Inbound ids are
    trusted only from configured proxy CIDRs or
    `SecuritySettings.trust_inbound_ids` (pkg/http exposes no peer address in
    `check_head` so Exchange passes `peer_ip = None`, fail closed). Worker
    dispatch peeks the shared context and emits `worker_offload` +
    `worker.offloaded`; broker admission rejection emits `worker_overload` +
    `worker.overloads`; `RuntimeDrain.run_drain` emits `runtime`
    `drain_start`/`drain_stop` events with duration/outcome.

- **Phase 2 health and readiness (Plan 02-12, HEALTH-01).** `src/http/health.blood`:
  - `kardio.Health` is a shareable service (`default Health.Memory`;
    `Health.Custom(HealthSettings)` for a startup-resolved
    `[server] health_details_token`). State is layer-local
    (`std.sync.Mutex<HealthState>`): `draining`, `serving` and a bounded
    registry of `HEALTH_MAX_CHECKS = 64` named checks. Blood services cannot
    store closures, so `register_check(name, timeout_ms, delay_ms, passing)`
    accepts a typed descriptor: invalid names (empty, >64 bytes, characters
    outside `[A-Za-z0-9_.:-]`) return `false`, an existing name deterministically
    replaces in place (order kept), and entries beyond the cap return `false`.
    `clear_checks`/`check_count` support deterministic tests.
  - Deterministic per-check timeout: `timeout_ms = 0` selects
    `HEALTH_DEFAULT_CHECK_TIMEOUT_MS = 1000`, capped at
    `HEALTH_MAX_CHECK_TIMEOUT_MS = 30000`. Since WR-08 (Phase 2.1 batch A),
    `delay_ms > timeout_ms` reports status `timeout` by pure deadline
    comparison and evaluation never sleeps on the caller (reactor) thread —
    virtual time does not advance during `ready()`/`snapshot()`. (Before
    WR-08, `health_step` called `Clock.sleep` bounded at the deadline; that
    parked the calling reactor thread for the timeout.) Checks remain typed
    descriptors: `delay_ms` is bookkeeping for the in-timeout `pass`/`fail`
    verdict, and a live check's own execution off the reactor path is not
    modeled here — the live-lane probe is a Phase 2.1 Plan 04 ledger/manual
    item, not claimed by the hermetic tests. `std.tasks.with_timeout`
    was checked in 0.0.28: it needs `std.tasks.Tasks` and native deterministic
    forks run inline, so a timer task cannot preempt a sleeping check; the
    explicit deadline bound plus injected clock is deterministic on both VM and
    native engines.
  - Readiness: `ready()`/`snapshot()` return false when draining or stopped;
    otherwise every registered check is evaluated in registration order and any
    fail/timeout makes readiness false. Unregistered dependencies never affect
    readiness. While draining/stopped, checks are skipped (`skipped` status in
    `snapshot().checks`) so probes answer fast. `live()` is true while serving
    (no dependency evaluation) and false after `mark_stopped()`.
    `set_draining`/`mark_stopped` are idempotent.
  - Database readiness (D-27, Plan 02.2-12): `Health.Database(settings)` is a
    separate `Health` layer that needs `{ Db, std.sys.Clock }` and evaluates the
    registered checks plus a bounded `Db.probe(timeout_ms)` (runs `SELECT 1`;
    `Db.Memory` passes immediately, `Db.Sqlite`/`Db.Postgres` run a bounded
    probe, `Db.InTx` delegates). When the probe fails or times out, `/health/ready`
    returns 503 with `ready` false; `/health/live` stays 200 independent of the
    database. `Health.Memory` and `Health.Custom` remain DB-free so existing
    providers keep working. The generated server provides `Health.Database` inside
    the DB branch (alongside `app.Routes`, `app.startup.Services`, `kardio.Db.*`)
    and no longer provides an outer `Health.Custom`. `Db.probe` is bounded and
    never blocks the reactor indefinitely.
  - Built-in routes: `builtin_route_specs()` exposes `GET /health/live`
    (`health_live`, id `HEALTH_LIVE_ROUTE_ID = 4294967294`) and
    `GET /health/ready` (`health_ready`, id `HEALTH_READY_ROUTE_ID = 4294967293`)
    with `RouteSpec.builtin = true`; `health_route_reserved(method, path)` and
    `is_builtin_health_route_id(id)` drive Plan 02-17 `kardio check` and
    introspection. `Exchange.routes` appends these after application specs with
    an inline `Buffer { max_bytes: 0 }` policy (never worker-offloaded), so
    readiness probes observe 503 during the pre-stop drain window and work
    through `kardio.Http.Memory` with no sockets/ports. Duplicate user
    declarations conflict at registration and are rejected earlier by
    `kardio check` with `kardio::route::health_reserved` (verified line-removal
    patch); `kardio routes --json`, `map --json` and `sync` include built-in
    entries (`kardio routes --json` marks `builtin: true`).
  - Responses: `/health/live` is 200 `{"status":"ok"}` while serving, 503
    `{"status":"unavailable"}` after stop; `/health/ready` is 200/503. Both are
    `application/json`, include `Cache-Control: no-store` (readiness always;
    live also safe), and are status-only by default. Details are added only
    when `Health.Custom` has a valid `details_token` and the request header
    `X-Health-Token` matches in constant time (`std.crypto.ct_eq` with bounded
    untrusted input first); wrong/missing tokens return the status-only body
    (no 403, so token existence is not leaked). Details list `{name,status}`
    only (`pass`/`fail`/`timeout`/`skipped`) and never include the token,
    errors, secrets or environment values. `health_details_token_for(reference,
    resolved, env_lookup, file_lookup)` resolves `env:VAR`/`file:/path` or a
    resolved value (literal references rejected; missing/invalid tokens fail
    closed) and `health_token_valid`/`health_token_matches` are pure helpers.
  - Drain wiring (D-21/D-22, T-02-53): `RuntimeDrain.begin_drain` and
    `run_drain` call `Health.set_draining(true)` before admission stop and
    `ListenerSet.shutdown_all` (`ServerHandle.shutdown`); `ListenerSet` records
    whether `Health.is_draining()` was already true when listener shutdown
    began (`health_observed_draining()`). `run_drain` ends with
    `RuntimeState.mark_stopped()` then `Health.mark_stopped()`, so readiness
    stays 503 through the drain deadline and liveness stays 200 until listeners
    stop. `Http.run` needs `Health` and provides no internal `Health` layer
    (Plan 02-24), so caller/generated `Health.Custom` is never shadowed;
    `HttpExchange`, `HttpExchange.Shard`,
    `HttpWorkerHandler`, `Http.Memory`, `ListenerSet.Memory` and
    `RuntimeDrain.Live` require `kardio.Health`; existing HTTP test providers
    supply `Health.Memory`.
  - `Http.run` takes `Health` in `needs` with no internal provide (Plan 02-24);
    the generated server resolves `[server] health_details_token` after
    `Startup.configure` and provides `Health.Custom(HealthSettings { details_token })`
    (resolved `None` = status-only) in the same provide that calls `Http.run`.
    `runtime_start_server` declares `needs { Health }` for the shard
    exchange/worker layers it provides.

- **Phase 2 effective config and HTTP limits (Plan 02-13, HTTP-10).** `src/config.blood`:
  - One shared effective-config resolver (`resolve_effective_config`/`parse_effective_config`/`load_effective_config`; `parse_prod_effective_config`/`load_prod_effective_config` force the merged `prod` profile for `check --deploy`) implements the documented rule: base tables plus the selected `[profiles.<profile>]` tables with nested overrides (deepest wins, untouched base keys retained). It parses `[server]` (`bind`, `tls`, `runtime` generated|custom, `workers` `"auto"`|N>0, `max_conns`, `max_in_flight`, `drain_ms`, `allowed_hosts`, `allowed_origins`, `trusted_proxy_cidrs`, optional `health_details_token`), all 19 `[server.limits]` keys, `[channels]` (`adapter`, `mode` basic|realtime), `[security]` (`cookie_secure`, optional `cookie_same_site`, `csp` nonce|off, `csrf` token_origin|off, optional `csrf_allow_same_site`, `crypto` live|memory, `secret_refs`, optional `trust_inbound_ids`/`trace_response_header`), `[app] name/profile/base_url`. Negative numbers, wrong types, `max_conns`/`max_in_flight` `0`, invalid `workers`, unknown `crypto`/`csp`/`csrf`/mode/runtime/`cookie_same_site` values fail `kardio::config::invalid`. Profiles are isolated: unselected profile tables never leak. `EffectiveConfig` exposes `zero_flags` (all `[server.limits]` keys set to explicit `0`) for Plan 02-18 deploy checks and helpers `effective_server_settings`/`effective_security_settings` for runtime/security wiring.
  - Zero meaning (Plan 02-28): `0` for any byte/count cap is explicit disabled/unbounded, translated at the mapping layer (`None` in `Option` policies, `std.u64.MAX` in plain-u64 `pkg/http` fields, `cap > 0` guards in upload/SSE/WS) — never passed literally into a literal-cap target and never replaced by a hidden default. Zero timeouts are rejected by name at effective-config parse (the deploy-only prod parse stays lenient so `check --deploy` flags them with patches), and spool requires a positive cap at both registration and dispatch. The 19-field disposition table above `zero_limit_flags` in `src/http/limits.blood` is the field-by-field contract. Template defaults stay positive and safe: `max_head 8192`, `max_headers 32`, `max_body 1048576`, `max_chunked_wire 16384`, `idle_ms 60000`, `read_progress_ms 30000`, `write_ms 30000`, `linger_ms 2000`, `body_buffer_bytes 65536`, `body_spool_bytes 1048576`, `compress_max_ratio 100`, `ws_max_frame_bytes 1048576`, `ws_max_message_bytes 4194304`, `ws_max_queue_bytes 262144`, `sse_max_queue_bytes 262144`, `sse_heartbeat_ms 15000`, `h2_max_streams 256`, `h2_max_body 1048576`, `h2_max_buffered 8388608`.
  - `src/tls.blood` now consumes the shared resolver (legacy flatter `[profiles.prod] tls/bind` and nested `[profiles.prod.server]` overrides both work); warning codes/severity/copy/patch text and exit-0 normal-check behavior are unchanged.
  - `src/http/limits.blood` owns the `pkg/http` 0.0.30 mappings: `to_http_config`/`apply_server_limits` -> `http.Config` (all 8 connection fields), `to_server_config`/`to_offload_options` -> `http.ServerConfig`/`http.OffloadOptions`, `to_h2_config` -> `http.H2Config` (streams clamped to `u32.MAX`, body, buffered), `to_sse_config` -> `http.SseConfig` (`max_queue_bytes`, positive default `heartbeat_ms`, `write_timeout_ms = write_ms`), `to_sse_hub_config` -> bounded fixed hub caps (pending/conn 1024, topics 4096, topics/conn 64), `to_ws_limits` (`WsLimits` frame/message/queue), `slow_client_config` (idle/read-progress/write/linger), and `compression_limits` (`compress_max_ratio`, `max_body` output ceiling). `runtime.blood` `ServerSettings.limits: ServerLimits` and `http_config`/`offload_options`/`server_config` delegate to these helpers (no duplicate defaults); `HttpExchange.ShardConfigured(shard_id, limits)` registers routes using `merge_route_limits` + `route_policy_for`.
  - Bounded compression helpers use only `std.compress` + `http.decode_content`: `bounded_decode_content` enforces decoded bytes `<= input * compress_max_ratio` (when nonzero) and `<= max_output_bytes`, mapping bombs to `CompressError.RatioExceeded`/`OutputTooLarge` (413) and malformed/supported errors to `DecodeFailed` (400); `bounded_gzip_encode`/`bounded_deflate_encode`/`bounded_zstd_encode`/`bounded_encode_content` enforce the output cap. `negotiate_compression` picks a deterministic `zstd` > `gzip` > `deflate` preference honoring q-values/`q=0`/`identity` for compressible content `>= 1024` bytes and expects callers to emit `Vary: Accept-Encoding`. Design expectation (no fabricated throughput number): idle/read-progress/write timeouts bound stalled clients, ratio/output caps bound decompression work, and H2/SSE/WS caps bound queues.
  - Route limits: `merge_route_limits(server, RouteLimits)` validates `body_plan` names (`buffer`/`spool`/`pipe`/`worker`); `select_body_plan` uses inclusive thresholds `<= body_buffer_bytes` -> `buffer`, `buffer < n <= body_spool_bytes` -> `spool` with explicit positive `max_bytes`, larger `<= max_body` -> `worker`, streaming/chunked -> `pipe`, and rejects `spool` without positive `max_bytes` and bodies over `max_body`; `route_policy_for` maps the merged result to `http.RoutePolicy`/`http.BodyPlan` for Reply registration.

- **Phase 2 uploads and bounded body transport (Plan 02-13, HTTP-10/HTTP-13).** `src/http/upload.blood`:
  - `BodyPlan { Buffer, Spool { max_bytes }, Pipe, Worker }`; `Spool` requires a positive `max_bytes` (`validate_body_plan` false and creation fails typed for unbounded spool). `BodyStore` is `Memory { bytes }` or `Spooled { path, len }`; `create_body_store_memory` enforces `max_body` (0 = unbounded) and spool max; `create_body_store_spooling` writes Spool plans to deterministic safe temp names `kardio-<pid>-<shard>-<conn>-<request>.part` under the effective `[server.limits] spool_root` setting (default `var/spool`; `..` roots rejected), and `BodyStore.cleanup`/`cleanup_spool_for_request` remove files idempotently. `BodyStore.read_bytes` reads either form and fails typed when a spool file is missing or truncated.
  - pkg/http 0.0.30 gap respected: `http.CompletedBody.Spooled` is not produced by `pkg/http` and there is no multipart parser. Kardio builds `BodyStore`/spool above the buffered completed body, selecting the plan from resolved server+route limits (`select_body_plan`) and spilling only when a spooling exchange layer is in use.
  - `src/http/exchange.blood` wires body-plan selection and caps before handlers: `exchange_route_limits` merges the matched `RouteSpec.limits` with the layer's `ServerLimits`; bodies over `max_body` (or a spool cap) return a 413 problem response without invoking handlers; oversize/aborted paths write no temp file. The default in-memory exchange (`HttpExchange`, `HttpExchange.Shard`, `HttpExchange.ShardConfigured`, `HttpExchange.Configured`) uses in-memory `BodyStore` (no `std.sys.Fs` requirement); the `HttpExchange.ShardSpooling`/`ConfiguredSpooling` layers (used by `Http.run` and `Http.Memory.Spooling`) declare `std.sys.Fs`, spill Spool plans, and always clean the file after dispatch on success, validation/handler error and `Abort`; `on_close` also cancels the request scope and removes the deterministic request spool file (disconnect cleanup). `HttpWorkerHandler.Spooling` provides the same cleanup on worker dispatch. `Http.run`/`runtime_start_server` now need `std.sys.Fs`.
  - `BodyStore`/`BodyState`: `BodyStore.state()` maps memory/spooled to `BodyState`; `Request` carries Copy `UploadLimits { max_body, max_parts, max_part_bytes, max_header_bytes }` bound at the exchange boundary (`Request.with_upload_limits`/`upload_limits`, defaults safe positive), so multipart extraction inside handlers sees the configured `[server.limits]` caps without adding services. `Http.Memory` passes the same `Routes`/Exchange pipeline; `Http.Memory.Spooling(limits, root)` exercises configured spooling/cleanup with no ports or network.
  - Multipart parser (`parse_multipart(content_type, body, options)`): requires `multipart/form-data` with a validated boundary (1..=70 allowed chars, quoted or bare), parses boundary at start/end with preamble skipped and strict CRLF line endings; treats closing-boundary-only as a valid empty form and rejects missing/malformed boundaries. Enforces exact-at-cap vs one-over: total `max_body`, `max_parts` (413 `multipart_too_many_parts`), per-part `max_part_bytes` (413 `upload_part_too_large`), per-part header bytes (413 `multipart_headers_too_large`) and header count (413). Parses `Content-Disposition` `form-data` with `name`/`filename` and optional `Content-Type`; rejects duplicate/folded/malformed headers and missing disposition with 422. Enforces MIME allowlist (default safe list: `text/plain`, `text/csv`, `application/json`, `application/pdf`, `image/png`, `image/jpeg`, `image/gif`, `image/webp`; executable/HTML/binary types rejected 422 `upload_unsupported_media_type`) plus magic/content checks (`check_magic`: PNG/JPEG/GIF/WEBP/PDF signatures, JSON object/array + UTF-8, text UTF-8 without NUL and not HTML/script/PHP, MZ/ELF disguised as text rejected; 422 `upload_magic_mismatch`). Filenames are sanitized to basename (`/`/`\` stripped, NUL/control bytes, empty, `.` and `..` rejected; 422 `upload_invalid_filename`): `../evil.txt` -> `evil.txt`, `/etc/passwd` -> `passwd`. Duplicate file field names and duplicate dangerous field names (`_csrf`, `csrf`, `password`, `token`, `secret`, `action`, `method`, `redirect`, `next`) are rejected 422 `upload_duplicate_field`; ordinary duplicate fields are preserved in order. Invalid UTF-8 fields reject 422 `upload_invalid_utf8`. Parsed `MultipartForm { fields, files }` owns values and preserves part order.
  - Typed handler wrapper `kardio.Multipart { form }` (`fields()`, `files()`, `field(name)`, `file(name)`). `src/http/extract.blood` exposes `extract_multipart(req) -> Result<Multipart, UploadError>`; `src/analysis.blood` classifies `kardio.Multipart`/`Multipart` params as `multipart`, and `src/lower.blood` emits `extract_multipart` with `upload_problem(err)` mapping failures to sanitized RFC 9457 413 (`payload_too_large`, `multipart_too_many_parts`, `upload_part_too_large`, `multipart_headers_too_large`) or 422 (`multipart_missing_boundary`, `multipart_invalid`, `upload_unsupported_media_type`, `upload_magic_mismatch`, `upload_invalid_filename`, `upload_duplicate_field`, `upload_invalid_utf8`) problem responses (500 `internal_error` for spool I/O). Raw `view [u8]` body access (`extract_raw_body(req)`) is unaffected.

- **Phase 2 static asset manifest and secure delivery (Plan 02-13, HTTP-13/D-26/D-27).** `src/http/assets.blood`:
  - Manifest types match `schemas/assets.schema.json`: `AssetEntry { url, content_hash, size, mime, sri, precompressed? }`, `PrecompressedVariants { br?, gzip?, zstd? }`/`PrecompressedVariant { url, content_hash, size }` (`@std.Json(deny_unknown_fields)` on nested structs). `load_asset_manifest(source)`/`load_asset_manifest_file(root)` return an empty version-1 manifest for absent/empty input and parse `.kardio/assets.json` once (no per-request directory scans); malformed JSON, wrong `schema_version`, unknown/missing/duplicate fields, invalid URLs, invalid content hashes, invalid MIME or invalid SRI fail with typed `AssetError` (`kardio::assets::invalid_manifest`, `kardio::assets::invalid_sri`). Entries are stored sorted by logical path; helpers `asset_lookup`, `asset_lookup_url`, `asset_sri`, `asset_etag`, `asset_for_route_id` are deterministic; `asset_url_valid` restricts manifest URLs to absolute `/`-rooted literal paths with safe `[A-Za-z0-9._~-]` segments (no dot-segments, encoded slashes, controls, query/fragment/backslash). SRI validates algorithm (`sha256`/`sha384`/`sha512`) and strict base64 digest length; `sri_for_content_hash` derives default `sha384-<base64>` (or matching algorithm) from a content hash for views/Phase 5.
  - `AssetServer { root, manifest, max_buffered_bytes }` (`asset_server`, `empty_asset_server`) supplies manifest-injected static serving. `serve_asset(server, req)` / `serve_asset_outcome` own only `GET`/`HEAD` (405 otherwise), reject unsafe/traversal paths and unknown URLs with 404, and require an exact manifest delivery-URL match (never scan directories). File resolution uses `http.open_static_file` with `SymlinkPolicy.Forbid`, `index: None`, `redirect_trailing_slash: false`, `max_buffered_bytes`, `nosniff: true`, `sniff_content_type: false`; escaping symlinks and missing files return 404. Responses carry manifest `Content-Type`, strong ETag `"<content_hash>"`, `Cache-Control: public, max-age=31536000, immutable`, `X-Content-Type-Options: nosniff`, `Accept-Ranges: bytes`, `Integrity: <sri>`, and `Last-Modified` from the opened file when available. Conditional GET uses `http.check_conditions` with the manifest ETag (`If-None-Match` -> 304 with ETag/Cache-Control/Vary; `If-Modified-Since` handled by `open_static_file`); Range uses pkg/http single-byte-range semantics (`206` + `Content-Range`, `416` + `bytes */size` for unsatisfiable incl. zero-length/`-0`, malformed/inverted/multi-range ignored -> `200`), applied to identity only; HEAD mirrors identity headers without a body (`Body.SizedEmpty` preserves `Content-Length`).
  - Precompressed variants are selected only for full `GET` (no `Range`) when `Accept-Encoding` accepts the variant; deterministic preference `br` > `zstd` > `gzip` with q-value/`q=0` handling. Responses include `Content-Encoding`, `Vary: Accept-Encoding`, and the variant's own ETag/content bytes; identity fallback still carries `Vary` when variants exist. Range and HEAD always use identity (never serve compressed bytes for a Range/HEAD mismatch).
  - Wiring: `src/http/request.blood` adds `Request.path_text` and `Request.http_clone`; `ResponseBody.SizedEmpty(n)` preserves HEAD length framing through `http.Body.SizedEmpty`. Manifest entries register as reserved GET routes (`ASSET_ROUTE_ID_BASE + sorted index`, Reply with `Buffer { max_bytes: 0 }`, Router auto-HEAD); `HttpExchange.ConfiguredSpoolingAssets` / `ShardSpoolingAssets` serve asset ids before sessions/handlers, and `Http.Memory.Assets(manifest, root)` exposes the same pipeline in memory (no sockets/ports) for deterministic tests. `Http.run` loads `.kardio/assets.json` relative to the working directory at startup (absent -> empty; malformed -> exit 2) and injects the `AssetServer` into each shard via `HttpExchange.ShardSpoolingAssets`, so static delivery is configured once and immutable for the process lifetime.

- **Phase 2 channel module contract and model-spec gate (Plan 02-15, RT-01; D-13,
  D-14, D-15, D-18).** `src/types.blood` defines the public channel value types
  `ChannelParam`/`ChannelParams` (connection identity + typed path params),
  `ChannelErrorKind` (`Auth`, `Policy`, `Validation`, `Protocol`, `Internal`),
  `ChannelError`, `ChannelClose` and `ChannelOutcome<State, ServerEvent>` (next state,
  direct replies to the current socket, optional typed close; direct replies stay
  visibly distinct from broadcasts, which require explicit `needs { kardio.Hub }`).
  `src/http/channel.blood` owns the explicit `ChannelCtx` handle (identity/metadata
  only, no writer/Hub/ambient request bag), `channel_params`/`channel_ctx`/`channel_error`
  constructors, sanitized close reasons (controls stripped, line breaks flattened, capped
  at the 123-byte WebSocket limit) and deterministic close/fatal helpers: auth/policy →
  1008, validation → 4400, protocol → 1002, internal → 1011; `connect`/`disconnect`
  failures always emit a typed error event then close, while `handle_event` keeps the
  connection for recoverable validation failures and closes only on fatal kinds.
  `parse_channel_module` parses `app/channels/<name>.blood` into `ChannelModuleInfo`
  (namespace, `State`/`ClientEvent`/`ServerEvent` declarations with `std.Json` derive
  flags and line numbers, and `connect`/`handle_event`/`disconnect` signatures with
  explicit `needs`/`fails` row presence); `parse_model_spec_binding` verifies companion
  specs use `verify.Model`/`verify.spec` generics bound to
  `app.channels.<handler>.State`/`.ClientEvent` and reference `.ServerEvent`.
  `ChannelInfo` now carries `state_type`, `client_event_type`, `server_event_type`,
  `event_type` (server event), module `file` (`app/channels/<handler>.blood`) and the
  deterministic sorted union of lifecycle `needs`/`fails`; streams still resolve from
  `app/actions/`.
  `own_checks` emits stable `kardio::channel::missing_module`,
  `kardio::channel::invalid_contract` and `kardio::channel::missing_model_spec`
  diagnostics with `.Hub` contracts/hints: missing modules, modules outside
  `app/channels/`, missing `State`/events/lifecycle functions, missing `std.Json`
  derives, missing explicit `needs`/`fails`, malformed lifecycle signatures (wrong
  return types or missing state/event parameters), and wrong module namespaces are
  rejected. In `[channels] mode = "realtime"` every channel requires
  `tests/channels/<handler>_model_tests.blood` bound to its three types (presence +
  type binding via static symbol metadata, no custom DSL); missing specs carry a
  verified create-file patch scaffold when the module is present, and `kardio check`
  fails (exit 1). Basic mode permits channels without model specs.
  `ProjectConfig.channels_mode` / `load_config` and the effective config resolver
  default an absent `[channels] mode` to `"basic"` (legacy-safe) and reject unknown
  values with `kardio::config::invalid`; the generated `kardio.toml` template
  explicitly writes `mode = "realtime"`, so generated apps enabling channels default to
  the realtime gate.
- **Channel generator and templates (Plan 02-15, RT-01).** `kardio gen channel <Name>`
  now writes the arrow marker `channel "/<snake>" => <snake>` in `app/routes.blood` (never
  a second signature or an `app/actions/` placeholder), a manifest-tracked
  `app/channels/<snake>.blood` module (`kardio.ChannelParams`/`ChannelCtx`,
  `State`/`ClientEvent`/`ServerEvent`, explicit `connect`/`handle_event`/`disconnect`
  with `needs`/`fails`, `kardio.ChannelOutcome` replies/close and `close_for_error` over
  `kardio.channel_error_close`), and a manifest-tracked companion
  `tests/channels/<snake>_model_tests.blood` using real `pkg/verify`
  `verify.Model`/`verify.spec<M, S, A>` bound to `app.channels.<snake>.State`,
  `.ClientEvent` and `.ServerEvent` (deterministic `explore`, `conform` and
  `try_liveness` checks). Both generator-created channel files are generator-owned:
  user edits are refused without `--force`; `app/routes.blood` stays user-owned.
  `templates/SKILLS.md` and its embedded mirror document the channel contract,
  close-code mapping and `[channels] mode` gate; `sync` routes output includes the
  channel module path (`CHANNEL /chat -> chat (app/channels/chat.blood)`). The
  `gen.schema.json` shape is unchanged. `tests/channels/<name>_model_tests.blood` is
  discovered as a test file; `kardio test --changed` widens conservatively to a full run for
  `app/channels/`, `app/middleware/` and `app/startup.blood` edits (like model/job/generated
  edits), so channel model specs and middleware/startup coverage execute. The local
  `test-state.json` shape and dirty fingerprint format are unchanged.

- **Phase 2 minimal Hub core and typed SSE routes (Plan 02-14, RT-03; D-16/D-17).**
  `src/http/hub.blood` defines the shareable `kardio.Hub` service with typed `Topic`
  keys, explicit `ConnectionKey { shard_id, conn_id }` identities, typed `HubMessage`
  metadata, `HubSubscription` handles and `HubError`/`HubErrorKind` failures.
  `Hub.Memory` / `Hub.MemoryBounded` hold fresh `Mutex<HubState>` per `provide`: bounded
  per-subscription FIFO queues (message + byte caps), topic/subscriber/connection caps,
  serialize-before-enqueue broadcasting (payload serialized once by the caller), typed
  overflow marking instead of unbounded growth, and per-shard `OffloadWake` attachment
  that `broadcast`/`signal_wake` signals outside the lock. Linear `OffloadWake` lists use
  Blood's linear-vector API (`Vec.new_linear`, `push_linear`, `remove`, `drain_with`).
  `src/analysis.blood` derives deterministic typed topic constructors from
  `channel`/`stream` declarations (`orders_id_events_topic`, root -> `/` -> `root_topic`,
  path params escaped by `topic_escape_param`) and `src/lower.blood` exports them
  plus `topic_table()` / `Routes.topic_specs()` in `app/generated/routes.blood`;
  generated constructors take path parameters typed from the resolved stream handler
  signature (fallback `str` for channels/unknown types). `kardio routes --json` exposes
  `route_kind` (`upgrade`/`sse`) and the topic constructor per channel/stream.
- **Blood 0.0.30 limits found.** Function pointers/closures are not `Portable`, so a
  `shareable service` layer `Mutex` state cannot store a `fn` predicate. `kardio.SseFilter`
  is therefore a typed declarative predicate (`SseFilterKind` + value: `All`, `Event`,
  `Id`, `Topic`, `DataContains`) evaluated by pure `SseFilter.accepts` over
  `SseEventView`; it stays deterministic and shareable. `pkg/http` `SseFrame` has no
  `retry` field: descriptors and kardio wire frames carry `retry_ms` and
  `sse_encode_frame` (via `http.write_sse_event`) emits `retry:` lines, but live
  `http.SseHub` deliveries through `flush_sse_hub` can only carry event/id/data; retry
  metadata across the live reactor flush is a Phase 9 extension. Single-shot
  `http.call_exchange`/`TestServer` provides `SseHub.None` and never calls
  `Exchange.on_close` for `Outcome.Sse`, so live close/overflow/drain coverage lives in
  the deterministic `SseRuntime`/adapter tests; `SseConfig.heartbeat_ms = 0` disables
  heartbeats in pkg/http, so the template/server limits default remains positive and
  `to_sse_config` passes limits literals through.
- **SSE descriptors/runtime/exchange wiring.** `src/http/sse.blood` provides
  `kardio.Sse.subscribe`/`with_initial`/`with_metadata`/`empty`, `SseEventMeta`, framing
  (`sse_encode_frame` strips/neutralizes CR/LF/control bytes via `sse_sanitize_field`/
  `sse_sanitize_data` and splits data lines with `http.write_sse_event`),
  `extract_last_event_id` (header then query fallback, bounded/sanitized),
  `sse_response_head` (`Content-Type: text/event-stream`, `Cache-Control: no-cache,
  no-transform`, `X-Accel-Buffering: no`, `Vary: Accept`), and `SseRuntime.Memory`
  (staged descriptors -> Hub subscription on `on_send`, bounded direct/Hub queues,
  initial frames, typed Overflow close, `kardio.server_draining` event on drain with
  reconnect delay, telemetry `http.sse.streams` open/close counts, new-subscription
  rejection while draining). `HubSseHub(shard_id)` implements `http.SseHub` over the
  shareable `kardio.Hub` registry (multi-shard keys, claim/release reactor ownership,
  wake attach/detach, publish/push/drain, no single-reactor `http.SseHub.Memory`);
  `SseDrainHooks` wires `DrainHooks.on_drain`/`on_force_close`. `HttpOutcome.Sse` carries
  the descriptor to `http.Outcome.Sse` with `to_sse_config(limits)`;
  SSE-aware exchange layers (`HttpExchange.ConfiguredSse`, `ShardSpoolingAssetsSse`,
  `HttpWorkerHandler.SpoolingSse`, `Http.Memory.Sse`) stage in handle, activate in
  `on_send`, close in `on_close`, and add Set-Cookie/CORS/security headers to the SSE
  head. `Http.run` requires `Hub`, provides `SseRuntime.Memory`, `SseDrainHooks`,
  `HttpWorkerHandler.SpoolingSse`, per-shard `HubSseHub`, and the SSE-aware shard
  exchange. Base `HttpExchange`/`Http.Memory` layers stay unchanged so existing
  deterministic provider preludes keep working.

## Verification

```sh
blood check
blood test
blood lint
```

All three must pass before a commit.

- **Phase 2 WebSocket realtime runtime (Plan 02-16, RT-02/RT-03; D-13..D-15, D-22).**
  `src/http/realtime.blood` implements the WebSocket upgrade handshake validation
  (`realtime_check_handshake`): `GET` only, HTTP/1.1, `Upgrade: websocket` token,
  `Connection: Upgrade` token (rejecting `close`), exactly one
  `Sec-WebSocket-Version: 13` header, and a canonical 24-char base64 16-byte
  `Sec-WebSocket-Key` verified through `http.websocket_accept_key`; Host and Origin
  (when present) must match the `Security` allowlists (Origin checked on GET too,
  closing CSWSH), and duplicate security headers reject. Rejections are normal
  HTTP problem responses (400/403/405/426/501/503) with no 101: wrong method 405 +
  `Allow: GET`, missing/invalid headers/key 400, version mismatch 426 +
  `Sec-WebSocket-Version: 13`, Origin 403, `tls = "direct-dev"` 501 (see TLS note
  below), drain 503 + `Retry-After: 5`. `HttpOutcome.Upgrade(UpgradePending)` carries
  the validated accept key; `outcome_to_http` builds the 101 head
  (`Connection: Upgrade`, `Upgrade: websocket`, `Sec-WebSocket-Accept`, session
  `Set-Cookie` plus security/CORS headers from `on_send`), and unvalidated
  intents still fail closed with a `501` response on non-realtime exchanges.
  Generated lowering emits `channel` route dispatch extracting typed string path
  params into `kardio.ChannelParam` and returning `realtime_upgrade_request`;
  `Routes` gained typed `realtime_connect`/`realtime_handle_event`/`realtime_disconnect`
  adapters emitted by `lower_routes_with_channel_modules` (typed `std.json`
  decode/encode, per-connection state storage mutex helpers, catch arms mapping
  declared `fails` types, channel needs union on the generated `Routes` layer).
  `RealtimeRuntime` is a shareable connection registry: `Memory` for deterministic
  tests and `Live` for the runtime (the Poll-driven multiplexer task runs outside
  the request worker pool and never holds a worker while idle). `Exchange.on_upgrade`
  (`HttpExchange.ShardSpoolingAssetsSse`) takes the socket and the trailing bytes out of
  `DetachedConn`, sets up the connection and stages the connect lifecycle. In `Live` only the
  poll loop owns the sockets: they reach it through a `std.sync.Channel`, and the shared
  state has no descriptor. The loop takes a socket out of the poller before it closes it,
  because the system gives its number to the next connection. So the library needs no
  `std.os.from_raw`, which asks for `std.os.Libc` since Blood 0.0.29 and would make every app
  declare `ffi`; a stage/adopt key is `(shard_id, request/connection identity)` in
  `RequestScopes` under a dedicated `RequestKey.for_connection` sentinel.
  Frame codecs enforce RFC 6455 client masking, fragment order (continuations
  without start, interleaved data, control interleaving allowed), control frame
  rules, UTF-8 text (fragmented invalid UTF-8 -> 1007), valid close codes/reasons,
  and frame/message byte caps counted in payload bytes (at cap accepted, +1
  rejected -> 1009; frame cap -> `WsDecoded.TooLarge`; unfragmented invalid UTF-8
  is `ws_decode_frame` `Malformed` -> 1002). Server frames are encoded unmasked
  via `http.ws_encode_frame`; client pings get pongs; close frames are sanitized
  (<=123-byte reason, no control bytes). Channel lifecycle results map failures to
  deterministic close codes (auth/policy 1008, validation 4400, protocol 1002,
  internal 1011); connect/disconnect failures emit a typed
  `kardio.channel_error` JSON event (`{event,code,message,fatal}`, sanitized) then
  close, `handle_event` failures keep the connection unless fatal and reinitialize
  state through `connect` after a recoverable validation failure; unknown event
  JSON fails typed decoding (error event + 4400). Direct replies are framed on the
  caller socket only; Hub fan-out happens only through explicit `needs { kardio.Hub }`
  subscriptions on the route-derived topic (`realtime_topic_key_for`), drained into
  the bounded outbound queue. Every connection registers a `CancelSource` scope in
  `RequestScopes` (key includes shard + connection identity); peer close/protocol
  error/overflow/drain cancels connection scope work (active per-job cancel
  source + queued job removal), skips queued events, runs `disconnect(state, ...)`
  exactly once (bounded cleanup outside the cancelled token) and idempotently
  removes registry/scope/Hub/buffer state. Bounded limits come from
  `[server.limits]` (`ws_max_frame_bytes`/`ws_max_message_bytes`/`ws_max_queue_bytes`,
  heartbeat from `sse_heartbeat_ms`; `0` disables the corresponding limit/heartbeat
  literally): outbound queue overflow/backpressure closes with 1013, pending job/
  connection caps backpressure-close or reject staging. `RealtimeRuntime.Live` is
  wired in `Http.run` with a dedicated Poll loop and worker task;
  `RuntimeDrainHooks` replaces `SseDrainHooks` in `Http.run`: on drain both
  `SseRuntime` and `RealtimeRuntime` queue the typed `kardio.server_draining`
  close/reconnect event (realtime text frame `{"event":"kardio.server_draining",
  "reason":"server_draining","reconnect":true}`), stop new Hub subscriptions and
  reject new upgrades/handshakes; `RuntimeDrain.Live` waits for realtime cleanup up
  to `drain_ms` and force-closes remaining connections (close code 1012, cancels
  in-flight work, flushes disconnect cleanup) before exit. `on_close`/telemetry for
  the 101 exchange path come from the normal `Exchange.on_send` request events and
  security headers.
- **TLS / direct-dev WebSocket boundary.** `pkg/http` 0.0.30 `Outcome.Upgrade`
  detaches a raw fd via `DetachedConn` without TLS session keys; TLS-session
  upgrades are rejected by `pkg/http` itself. Kardio's supported boundary is a
  reverse proxy terminating TLS and forwarding plaintext HTTP/1.1 to the app, so
  the handshake stays on the reactor Exchange. `tls = "direct-dev"` handshakes are
  explicitly rejected with 501 `websocket_tls_unsupported` (no silent upgrade);
  direct-dev TLS WebSockets are documented unsupported in 0.0.30.

- **Phase 2 check and introspection scope (Plan 02-17, HTTP-02/HTTP-05/HTTP-08/
  HEALTH-01/RT-01; D-17, D-21).** `kardio check` now enforces the complete
  Phase 2 static contract before runtime:
  - **Routes and limits:** route patterns (`:param`, terminal `*catch-all`,
    unique ASCII param names, single leading slash), duplicate method+path after
    `group` prefixes, handler existence/location, orphan handlers and channels,
    DX-01 legacy inline declarations (verified arrow patch), `fails` mapping
    coverage, and D-19 `limits` overrides (keys, bounds, `body_plan` values,
    positive Spool bound, targeted uniqueness) with
    `kardio::route::invalid_limits`. User declarations of built-in
    `/health/live` or `/health/ready` emit `kardio::route::health_reserved`
    with a `.Route` contract and verified line-removal patch.
  - **Middleware:** every `middleware "<name>"` block resolves
    `app/middleware/<name>.blood` with `namespace app.middleware.<name>` and
    `pub fn run(req: kardio.Request, next: kardio.Request -> kardio.HttpOutcome) -> kardio.HttpOutcome`
    plus explicit `needs`/`fails` rows; missing modules emit
    `kardio::middleware::missing`, bad contracts/misplaced blocks in non-route
    files emit `kardio::middleware::invalid_contract` (`.Route` contracts,
    hints). Declaration order is preserved (never sorted).
  - **Channels/realtime:** `app/channels/<name>.blood` module contracts
    (`State`, `@derive(std.Json)` `ClientEvent`/`ServerEvent`, lifecycle
    signatures with explicit needs/fails) and the `[channels] mode = "realtime"`
    companion `tests/channels/<name>_model_tests.blood` binding gate remain
    enforced (`kardio::channel::missing_module` / `invalid_contract` /
    `missing_model_spec`, `.Hub`).
  - **Typed topics:** literal keys passed to `kardio.topic_from_key(...)` or
    `kardio.Hub` subscribe/broadcast must match a route-derived pattern from a
    declared `channel`/`stream` (`:param`/`*name` segments match one non-empty
    segment, `""`/`root` for `/`); wildcards and unknown keys emit
    `kardio::hub::unknown_topic` (`.Hub`, file/line/hint), while generated topic
    constructors and valid route keys pass. Phase 2 keeps this conservative
    (no new DSL).
  - **Worker-reachable shareability (HTTP-08):** `needs` rows on handlers,
    streams, middleware `run` and channel lifecycle functions accept only
    shareable services — `kardio.Db`, `kardio.Queue`, `kardio.Hub`,
    `kardio.Crypto`, `kardio.SessionStore`, `kardio.Telemetry`, `kardio.Health`,
    `std.sys.Clock`, `std.sys.Fs`, `std.sys.Net`, `std.sys.Random`,
    `std.tasks.Tasks`, app-declared `shareable service` declarations, and plain
    app `service` declarations whose layers hold only
    `std.sync.Mutex`/`Shared`/`Atomic`/`Channel`/`Semaphore` state. `std.sys.Env`,
    `std.sys.Process`, `sql.Db`, non-shareable/unverifiable/unknown services emit
    `kardio::needs::not_shareable` (`.Needs`, expected shareable services, found
    offending service, hint; `sql.Db` -> `kardio.Db` verified patch when
    mechanical). `site/demo/shop/app/effects.blood` declares `app.Orders` and
    `app.Receipts` as `shareable service` with Mutex state.
  - **Secret references (D-29):** normal `kardio check` (not only `--deploy`)
    validates `[security] secret_refs` in base and every
    `[profiles.<name>.security]` table: only `env:VAR` / `file:/path` pass;
    literals and malformed references emit `kardio::config::invalid_secret_ref`
    (`.Tls`, hint listing only allowed syntax, no value echo, no patch for literal
    values; empty entries get a verified removal patch). Empty dev/test lists and
    valid references pass; prod missing/unresolved refs, placeholder values and
    `crypto = "memory"` remain `kardio check --deploy` rules (Plan 02-18).
  - **Determinism and schema:** all diagnostics keep `schemas/check.schema.json`
    v1 (existing contract kinds, `^kardio::<area>::<slug>$` codes, optional
    verified patches via `make_verified_patch`) and `run_check` sorts by
    `(file, line, column, code)`; errors exit 1, warnings-only exit 0.
  - **Introspection:** `ProjectGraph.routes` includes built-in
    `GET /health/live` (`health_live`) and `GET /health/ready` (`health_ready`)
    with `builtin: true`, `route_kind: "reply"`, `file: "kardio"`; routes sort
    by `(path, method, handler)` (handler tie-break also keeps user duplicates
    alongside built-ins — check reports them instead of silently merging).
    `RouteInfo`/`ChannelInfo`/`StreamInfo` carry `route_kind`
    (`reply`/`sse`/`upgrade`) plus existing declaration-order middleware,
    handler-resolved needs/fails, channel lifecycle types and stream metadata;
    `ProjectGraph.topics` carries generated topic constructors.
    `kardio routes --json` documents the full shape (`builtin`, `route_kind`,
    effective `limits` object with null unset fields, channel lifecycle types,
    stream topic/needs/fails/middleware, per-item `mode`), while
    `kardio map --json` stays strict against `schemas/map.schema.json` v1 (no
    builtin/route_kind/limits fields, channels omit middleware; built-ins appear
    as ordinary route objects) with deterministic node/edge/route ordering.
    `kardio sync` marks built-in routes `(builtin)` in the routes block and
    includes channel/stream route kind + topic metadata, preserving bytes
    outside GENERATED markers and `--check` drift semantics. `kardio test`
    discovers `tests/channels/<name>_model_tests.blood` and `--changed` widens
    for `app/channels/`, `app/middleware/`, `app/startup.blood` and generated
    edits; channel model spec changes map deterministically to themselves.
  - **Remaining checks:** SQL fragment/data-access-style/schema-vs-migrations
    analysis stays with Phases 3/5; route-level authz/CSRF/rate-limit policy stays
    with later phases. Deploy-only security/limits refusals are implemented in
    Plan 02-18 below; end-to-end acceptance/docs refresh closes with Plan 02-20.
    `docs/CLI.md` documents the same `check` scope, D-19 limits block semantics,
    `routes --json` shape and `map --json` strictness.

- **Phase 2 deploy preflight (`kardio check --deploy`, Plan 02-18, HTTP-10/HTTP-12;
  D-19/D-20/D-29/D-30).** `kardio check --deploy` is wired from `ParsedCommand.deploy`
  (`kardio check [PATH] [--deploy] [--json]`; `--deploy` is accepted only for `check`,
  rejected as `kardio::usage::unknown_flag` exit 2 elsewhere) through `cli/bin/kardio.blood`
  into `run_check(root, config, path_arg, deploy)`. Normal `kardio check` keeps its
  existing warning exit-0 contract and `checked_contracts: 8`; deploy mode evaluates the
  effective prod profile via the Plan 02-13 shared resolver (`parse_prod_effective_config`,
  forcing `[profiles.prod]` over base including nested `[profiles.prod.server]`,
  `[profiles.prod.server.limits]`, `[profiles.prod.security]`, `[profiles.prod.channels]`
  and `[profiles.prod]`/`[app]` `base_url`), merges deploy diagnostics with normal check
  diagnostics deterministically sorted by `(file, line, column, code)`, sets
  `ok = errors == 0`, and reports `checked_contracts: 9`. JSON output remains one
  schema_version `"1"` object per `schemas/check.schema.json`; deploy diagnostics reuse
  existing `contract.kind` values (`.tls` for TLS/security/secrets/crypto/cookie/CSP/CSRF/
  CORS/Host/Origin/proxy/server-limits; `.route` for `app/routes.blood` route/group limits
  overrides) and add no fields or schema-version bump. Every diagnostic points at
  `kardio.toml` (or `app/routes.blood`) with a 1-based line, a contract diff and a hint;
  patches are built with the existing `toml` helpers (`set_string_with` -> `set_value`
  fallback; raw setter for numbers/booleans/arrays; section insertion for missing keys)
  and attached only through `make_verified_patch`, which applies `diff.apply_unified` and
  requires exact edited-byte equality. Secret values are never echoed in messages, hints
  or patches.

  **Deploy diagnostic table (stable codes):**

  | Code | Contract | Trigger | Patch |
  |---|---|---|---|
  | `kardio::security::secret_missing` | `tls` | Empty effective prod `secret_refs` (patch adds `[profiles.prod.security] secret_refs = ["env:KARDIO_SECRET_KEY"]`); or a ref whose env/file source is missing/unresolved (hint only; no secret value) | verified ref-array patch only for the empty-list case |
  | `kardio::security::secret_placeholder` | `tls` | Resolved secret is empty, shorter than 32 bytes, or a placeholder (`change-me`, `changeme`, `change_me`, `example`, `test`, `placeholder`, `secret`) | none (user must change the source) |
  | `kardio::config::invalid_secret_ref` | `tls` | Literal/malformed `secret_refs` entry (same validation as normal check; redacted, never echoes the literal) | none for literals; empty-entry removal patch from normal check |
  | `kardio::security::crypto_memory_in_prod` | `tls` | Effective prod/dev `[security] crypto = "memory"` (`Crypto.Memory` is test-only, D-30) | sets `crypto = "live"` at the winning key |
  | `kardio::security::cookie_insecure` | `tls` | `cookie_secure = false` in prod | sets `cookie_secure = true` |
  | `kardio::security::csp_disabled` | `tls` | `csp` is not `"nonce"` (`"off"`) | sets `csp = "nonce"` |
  | `kardio::security::csrf_weak` | `tls` | `csrf` is not `"token_origin"` or `csrf_allow_same_site = true` | sets `csrf = "token_origin"` / `csrf_allow_same_site = false` |
  | `kardio::security::cors_wildcard` | `tls` | Wildcard (`*`) entry in `[server] allowed_hosts` or `allowed_origins` | sanitizes the array, keeping valid entries (may become `[]`, deny-by-default) |
  | `kardio::security::host_origin_missing` | `tls` | Missing/invalid `[app] base_url` (requires absolute `http(s)://` URL), or empty/invalid host/origin allowlist entry | sets deterministic `https://127.0.0.1:4000` base_url (hint says replace) or removes invalid entries |
  | `kardio::security::trusted_proxy_invalid` | `tls` | Invalid CIDR entry or overly broad prefix 0 (`0.0.0.0/0`, `::/0`); valid ranges like `10.0.0.0/8`, `192.168.1.7/32`, `::1/128` pass | removes invalid/broad entries, keeping valid CIDRs |
  | `kardio::tls::direct_in_prod` | `tls` | Effective prod `tls != "proxy"`; normal `check` emits warning, `--deploy` emits error | set `tls = "proxy"` at winning server/profile key |
  | `kardio::tls::nonloopback_bind` | `tls` | Effective prod plaintext bind is non-loopback/non-Unix without proxy; warning normal, error deploy | set `bind = "127.0.0.1:<port>"` at winning key |
  | `kardio::limits::weakened` | `tls` | `[server.limits]` key is `0` (explicitly disabled/unbounded) or above the safe maximum below | sets the template default value at the winning key |
  | `kardio::limits::weakened` | `route` | `app/routes.blood` route/group `limits` override has `max_body` above effective server/safe cap or `0`, `max_chunked_wire` above cap or `0`, `read_progress_ms = 0`, or `write_ms = 0` | verified removal of the override block when exact bytes reproduce |
  | `kardio::route::invalid_limits` | `route` | Route/group `limits` unknown keys, invalid values/`body_plan`, or `body_plan = "spool"` without a positive `body_spool_bytes` (normal check too) | verified line/block removal patch where mechanical (spool and unknown-key diagnostics included) |

  The secret-policy helper also returns the stable dev-only warning
  `kardio::security::ephemeral_key_dev` for a dev effective config with an empty
  `secret_refs` list; normal `kardio check` keeps its clean generated-app result unchanged
  and deploy mode always forces prod (empty prod refs fail `secret_missing`). Plan 02-19
  bootstrap uses the same code for the runtime dev ephemeral-key warning. Secret
  resolution mirrors the startup seam: `parse_secret_ref` -> `resolve_secret_ref_with`
  with env/file maps built once at the CLI boundary (`deploy_checks`) or injected
  deterministically for tests (`deploy_checks_with` / `run_check_with_lookups`); literal
  refs reuse `validate_secret_refs_list`, and missing/placeholder values fail closed with
  the same codes as bootstrap.

  **`[server.limits]` safe maxima for prod deploy checks** (template defaults shown in
  parentheses; zero/disabled or above-max fails `kardio::limits::weakened`):

  | Key | Safe range | Key | Safe range |
  |---|---|---|---|
  | `max_head` | `1..=65536` (8192) | `max_headers` | `1..=256` (32) |
  | `max_body` | `1..=1073741824` (1048576) | `max_chunked_wire` | `1..=16777216` (16384) |
  | `idle_ms` | `1..=600000` (60000) | `read_progress_ms` | `1..=600000` (30000) |
  | `write_ms` | `1..=600000` (30000) | `compress_max_ratio` | `1..=1000` (100) |
  | `ws_max_frame_bytes` | `1..=16777216` (1048576) | `ws_max_message_bytes` | `1..=67108864` (4194304) |
  | `ws_max_queue_bytes` | `1..=16777216` (262144) | `sse_max_queue_bytes` | `1..=16777216` (262144) |
  | `sse_heartbeat_ms` | `1..=600000` (15000) | `h2_max_streams` | `1..=4096` (256) |
  | `h2_max_body` | `1..=1073741824` (1048576) | `h2_max_buffered` | `1..=1073741824` (8388608) |

  `linger_ms`, `body_buffer_bytes` and `body_spool_bytes` keep the template's positive
  defaults but are not zero-rejected as security caps; `body_plan = "spool"` always requires
  a positive `body_spool_bytes` bound. Deploy route/group cap comparisons use the effective
  prod server cap (falling back to the safe maximum when the server value is zero), so a
  route override equal to the cap passes and one step over fails. The secure-template prod
  profile (02-02 defaults plus a resolvable non-placeholder `env:KARDIO_SECRET_KEY`) passes
  `check --deploy` with exit 0; pristine/unconfigured prod fails `secret_missing`/
  `secret_placeholder`, and prod `crypto = "memory"` fails `crypto_memory_in_prod` with a
  patch that clears on recheck.

- **Phase 2 generated startup, bootstrap secrets and Startup extension (Plan 02-19, HTTP-01/HTTP-07;
  D-29/D-30/D-31/D-32).**
  - **`kardio.Startup` contract (`src/http/startup.blood`).** `STARTUP_CONTRACT_VERSION = "1"`;
    `ServerSpec { contract_version, profile, settings: kardio.ServerSettings }` (all fields pub,
    derives `Show, Eq`); `shareable service Startup` with default pass-through `contract_version()`
    returning `STARTUP_CONTRACT_VERSION` and `configure(move spec: ServerSpec) -> ServerSpec`
    returning `spec`; `Startup.Default` is the pass-through layer. New optional hooks must keep
    defaults so existing startup layers compile; required hook changes bump
    `STARTUP_CONTRACT_VERSION` and follow the deprecation policy (D-32). Generated
    `app/generated/server.blood` embeds `STARTUP_CONTRACT_VERSION`, checks
    `kardio.Startup.contract_version() == kardio.STARTUP_CONTRACT_VERSION` fail-closed (exit 2),
    and provides `kardio.Startup.Default` in `main()` and `app.startup.Services` in the database
    branches (Phase 2.2, DX-05).
  - **User-owned `app/startup.blood` template (Phase 2.2, DX-05).** `namespace app.startup` with a
    zero-op `Placeholder` app service/layer and `pub bundle Services = { Placeholder.Default }`;
    the generator always emits `app.startup.Services` into the generated server and test provide
    lists, so the app author names layers once. Never manifest-tracked or overwritten. Generated
    mode validates the bundle: `pub bundle Services` with at least one app-owned shareable layer;
    framework layers (`kardio.*`/`std.*`), extra declarations, and non-shareable layers are rejected
    with `kardio::startup::invalid_bundle` / `kardio::startup::not_shareable` at file:line. A
    handler needing an app service with no bundle layer emits `kardio::startup::missing_layer` at
    the handler file:line with a hint pointing at `app/startup.blood:<bundle_line>`; compiler
    `missing_provider` copies are retargeted/deduped so no diagnostic points into `app/generated/`.
    Custom mode still uses the `kardio.Startup` contract (`Layers`/`contract_version`/`configure`)
    and `kardio::startup::invalid_contract`. Generated
    `package.blood` uses `entry: "app.generated.main"` and
    `unloaded: ["app/routes.blood", "app/models", "app/jobs"]`; the `kardio` dependency is a
    pinned `.Git` source (`KARDIO_GIT_URL`/`KARDIO_GIT_REV` in `src/templates.blood`, one
    exact commit) with a matching generated `package.lock`;
    its caps are `.Clock .Fs .Net .Process .Random .Scheduler .Env .Stdio .Tty` and grants cover
    `kardio -> diff` (FFI plus the 10 callbacks), `kardio -> http` (`.Clock .Fs .Net .Process
    .Random .Scheduler`) and `http -> schedule` (`.Clock`), `http -> tls` (`.Fs`), `http ->
    tls.io` (`.Fs, .Net`).
    The URL is always the GitHub one, also when `kardio-bin` was built from a local checkout, so an
    app can be committed and built on another machine. To move the pin, see the comment at
    `KARDIO_GIT_REV`.
    No `toolchain` auto-download is added.
  - **`[server] runtime = "generated" | "custom"` (default `"generated"`).** Parsed by
    `ProjectConfig.runtime` (`load_config`) and the effective-config resolver. Generated mode
    requires `app/generated/server.blood` and the generated `package.blood` entry (missing server
    or wrong/missing entry = `kardio::startup::invalid_entry`; hand-edited generated files still
    fail `kardio::generated::user_edited`). Custom mode validates a non-empty app-owned
    `package.blood` entry (not `app.generated.main`) and still validates
    `app/startup.blood`; `app/generated/server.blood` is not required. Projects with no generated
    runtime artifacts (no startup file, no generated server, no generated package entry) are
    treated as legacy/partial fixtures and are not flagged.
  - **Startup-only secret resolution (`src/http/bootstrap.blood`).** `[security] secret_refs`
    entries accept only `env:VAR` (`[A-Za-z_][A-Za-z0-9_]*`, ≤128 bytes) or `file:/path` /
    `file:relative-path` (non-empty, no NUL/control bytes); literal values are rejected with
    `kardio::config::invalid_secret_ref` and messages/hints never echo the value. Secrets are
    resolved once at startup by the generated `main` through injected `std.sys.Env`/`std.sys.Fs`
    (never inside shareable layers or handlers) using the same `parse_secret_ref` /
    `resolve_secret_ref_with` seam as `kardio check --deploy`. Resolution preserves reference
    order: entry 0 is the active key with key id `"key-0"`; later entries are reserved for
    Phase 5 rotation (`"key-1"`, ...). Each resolved value must be at least 32 bytes and not a
    placeholder (`change-me`, `changeme`, `change_me`, `example`, `test`, `placeholder`,
    `secret`); key material is `SHA-256(value)` as a 32-byte `CryptoKey`, and key bytes are never
    logged, printed or included in error messages. Missing/unresolved refs fail closed with
    `kardio::security::secret_missing`; empty/short/placeholder prod values fail
    `kardio::security::secret_placeholder`. In `dev` with an empty `secret_refs` list one
    32-byte CSPRNG ephemeral key (`"dev-ephemeral"`) is generated and one stable warning
    `kardio::security::ephemeral_key_dev` is emitted without key material; `prod` with empty
    refs fails `secret_missing` (never ephemeral). The `test` profile selects deterministic
    `Crypto.Memory` (`active_key_id = "test"`, empty material, no ephemeral key/warning).
    `[security] crypto = "memory"` is rejected fail-closed for `prod` and `dev` with
    `kardio::security::crypto_memory_in_prod`; generated servers provide only
    `kardio.Crypto.Live(material)` and never reference `Crypto.Memory` (tests provide
    `Crypto.Memory` through `tests/prelude.blood`).
  - **Generated server, helpers and layout.** `plan_new` adds `app/startup.blood`,
    `app/generated/server.blood`, `app/generated/http_helpers.blood`, `app/middleware/.gitkeep`,
    `app/channels/.gitkeep` and `tests/channels/.gitkeep` (hidden markers keep empty directories
    while `walk_project_files` skips hidden entries deterministically). `app/generated/server.blood`
    is thin: it loads the effective profile via `kardio.load_startup_config(".")`, calls
    `kardio.Startup.configure`, resolves secrets through `kardio.bootstrap_crypto_material`,
    provides `app.Routes`, `Crypto.Live`, `Security.Custom`, `Telemetry.Pretty`,
    `SessionStore.Memory`, `Hub.Memory`, `Db.Memory`, `Queue.Inline` under
    `std.sys.Host`/`std.tasks.PoolTasks`/`kardio.Startup.Default` in `main()`, and
    `app.startup.Services` plus the selected `kardio.Db` and `kardio.Health.Database` layers in the
    database branches, and calls `kardio.Http.run`. It
    contains no project logic or hardcoded secrets. All generated files carry the versioned
    header `// kardio:generated generated_by=kardio kardio_version=0.1.0 template_version=1`
    (`GENERATED_MARKER`/`KARDIO_TEMPLATE_VERSION` in `templates.blood`). `tests/prelude.blood`
    now provides the deterministic bundle `app.Routes`, `Security.Default`, `Db.Memory`,
    `Queue.Inline`, `Hub.Memory`, `SessionStore.Memory`, `Crypto.Memory`, `Telemetry.Memory`,
    `Health.Memory`, `Http.Memory`, `Clock.Fixed`, `MemFs`; fullstack/API smoke tests call
    `kardio.Http.call` through `Http.Memory` (health JSON and fullstack view) with no sockets or
    network. `templates/SKILLS.md` + `SKILLS_MD` mirror the runtime/startup/custom notes
    byte-for-byte.
  - **Manifest/regenerable tracking.** `is_regenerable` tracks `app/generated/{server,routes,
    http_helpers,models,jobs}.blood`, `migrations/0001_init.sql`, `tests/prelude.blood` and
    `tests/smoke_tests.blood`; `app/startup.blood`, flat `app/routes.blood`, `app/middleware/*`,
    `app/channels/*` (except `gen channel`-created modules/specs), `.gitkeep` files and
    `package.blood` are not manifest-tracked. `dg_refresh_lowering` refreshes
    `app/generated/server.blood` and `app/generated/http_helpers.blood` alongside routes when
    managed generated artifacts exist (startup file/server/helpers present), using atomic writes
    and manifest checks; a deleted manifest-tracked generated file is regenerated, while a
    hand-edited one still yields `kardio::generated::user_edited` and is never overwritten.
    `startup_tests.blood` validates rendered templates and runtime/startup checks;
    `bootstrap_tests.blood` covers injected env/file resolution, ordering/key ids, placeholder/
    literal/missing fail-closed errors, dev ephemeral warning, test profile selection and
    `Crypto.Live` HMAC/AEAD round-trips; `new_tests.blood` compiles generated fullstack/API app
    templates in a real temporary `kardio` workspace (check/test/lint green).

- **Phase 2 deprecation registry and generated-marker enforcement (Plan 02-19 Task 2, D-32).**
  - **`cli/src/cli/deprecation.blood`.** `DeprecationEntry { surface, slug, token,
    deprecated_since, deprecated_on, remove_not_before, removed_in: Option<str>, replacement,
    message, patch_hint }` with `deprecated_on`/`remove_not_before` dates per `STABILITY.md`/
    STATE.md policy (deprecated forms emit `severity: "warning"` exit 0; removed or past
    `removed_in` forms emit `severity: "error"` exit 1 with migration hint and verified patch
    when mechanical). `default_deprecation_registry()` ships an initial config-key table
    (`webhook_secret` deprecated in favour of `secret_refs`; `legacy_router_v0` removed in
    `0.1.0` in favour of `runtime`); `sample_deprecation_registry()` provides the synthetic
    deprecated/removed entries used by tests. `deprecation_entry_valid`/
    `find_deprecation_entry` reject malformed/unknown entries without trapping
    (`deprecation_code(slug)` -> `kardio::deprecation::<slug>`, schema regex compliant);
    `version_at_least`/`deprecation_entry_removed` decide warning-vs-error from `removed_in`
    and `KARDIO_VERSION = "0.1.0"`.
  - **Scanner.** `deprecation_diagnostics(root, config)` /
    `deprecation_diagnostics_with_registry(...)` scan: user `.blood` files under `app/`
    (`symbol`/`template`/`generated_file` surfaces; `app/generated/` skipped for symbols),
    `kardio.toml` config key lines (`config_key` surface; exact key/table token match; literal
    spaces/`=` accepted), and `app/generated/*.blood` headers. Diagnostics carry the stable
    deprecation code, message with replacement/removal metadata, hint with replacement +
    `remove_not_before`/`removed_in` + `patch_hint`, and a `make_verified_patch` patch replacing
    the token on the matching line when `replacement` is a simple identifier/path token (never
    echoed with secret values). `config_key_status(section, key)` reports `current`/`deprecated`/
    `removed`/`unknown`; unknown `kardio.toml` keys stay accepted by config loading for
    compatibility (only registry-listed keys warn/error), literal secret refs still fail
    `kardio::config::invalid_secret_ref`.
  - **Generated/template markers.** `app/generated/*.blood` headers carry
    `// kardio:generated generated_by=kardio kardio_version=0.1.0 template_version=1`
    (`GENERATED_MARKER`/`KARDIO_TEMPLATE_VERSION`). Missing marker or stale/older
    `kardio_version`/`template_version` emits warning `kardio::generated::stale` with a
    `kardio gen`/`kardio sync` hint and no patch (never overwrites the file); removed
    `template_version=0` emits error `kardio::generated::stale` with a verified patch updating
    the marker line to `template_version=1` (rechecks clean). `kardio::generated::user_edited`
    keeps protecting hand-edited generated files.
  - **Check integration.** `run_check` (normal and `--deploy`) merges deprecation diagnostics
    after normal checks/own_checks/deploy using the same deterministic
    `(file, line, column, code)` sort; warnings alone keep `ok: true` / exit 0, errors set
    `ok: false` / exit 1; JSON stays schema_version `"1"` with `severity: "warning"`/`"error"`.
    `errors.blood` exports `CODE_GENERATED_STALE`, `deprecation_code` and
    `CODE_STARTUP_INVALID_CONTRACT`/`CODE_STARTUP_INVALID_ENTRY`. `deprecation_tests.blood`
    covers deprecated warning + patch apply/recheck, removed error exit 1 + patch clearing,
    registry edge cases, stale marker non-overwrite, removed template version patch, deterministic
    merge and custom registry; `check_tests`/`diagnostics_tests`/`contract_tests` verify
    warning/error JSON severity, sorting and no regression.

- **Phase 2 generated `Http.Memory` typed helpers (Plan 02-19 Task 3, D-12).**
  - **`src/http/memory.blood`.** `HelperResponse<T> { status: u16, value: Option<T>, raw:
    TestResponse }`; `helper_decode<T>(res)` decodes JSON bodies on 2xx into `Option<T>`
    (invalid/non-2xx leaves `None` while raw problem details/status remain deterministic);
    `helper_text(res)` decodes UTF-8 text/HTML; `helper_pairs<T>(value)` flattens a `std.Json`
    struct into ordered scalar `(field, text)` pairs; `query_string<T>` encodes
    `application/x-www-form-urlencoded` query text in field order; `header_pairs<T>` yields
    normalized header pairs; `cookie_header<T>` builds a `Cookie` header value. All helpers
    traverse the existing `kardio.Http` memory service (same dispatch/middleware/CSRF/session/
    validation pipeline, no sockets/ports/Docker), share a `kardio.TestClient` cookie jar/session
    state across calls and never leak raw request details.
  - **`lower_http_helpers` (`src/lower.blood`).** Generates plain-Blood
    `app/generated/http_helpers.blood` from `app/routes.blood` + handler-owned signatures for
    GET/POST/stream/channel routes in deterministic `(path, method, handler)` order:
    helper names `<verb>_<handler>` (deduplicated deterministically), first parameter
    `client: kardio.TestClient`, then typed path params (str percent-encoded via
    `std.url.encode_component`; numeric/scalar via `std.text.show`), `kardio.Json<T>` body
    (serialized JSON + `Content-Type: application/json`), `kardio.Query<T>` (encoded query
    suffix), `kardio.Headers<T>`, `kardio.Cookies<T>` (Cookie header), raw `[u8]`/`str` body
    params and fallback `str` path params; session params are carried by the client handle.
    Result types follow the route contract: `Created<Inner>`/typed data -> `HelperResponse<Inner>`
    with `helper_decode`, `str`/HTML -> `HelperResponse<str>` with `helper_text`, unit/Response/
    HttpOutcome/SSE/channel/stream -> `TestResponse`. Every file also exports generic
    `call(method, path, headers, body)` and `call_with(client, method, path, headers, body)`
    escape hatches. Generated files carry the versioned marker, are manifest-tracked/refreshed
    by `dg_refresh_lowering` (deleted regenerated; hand-edited refused with
    `kardio::generated::user_edited`) and drift-match `GENERATED_HTTP_HELPERS`/
    `GENERATED_HTTP_HELPERS_API` in `templates.blood`. Lowering also fixes generated dispatch
    completeness: `route_<id>_dispatch` declares `needs { kardio.SessionStore }` for
    session routes, and handler `fails` catch blocks omit the unreachable `_` fallback when all
    declared fail types have exhaustive arms.
  - **Tests.** `http_helpers_tests.blood` covers helper encoding/decoding, typed lowering for
    GET/POST/stream/channel + query/header contracts, deterministic ordering, handler-signature
    change propagation without editing `routes.blood`, manifest tracking/user-edit refusal, and a
    real temporary `kardio` workspace compile/run (`blood check`, `blood test`) exercising
    `POST /users` `kardio.Json<CreateUser>`/`Created<User>` → 201 typed value, invalid body → 422
    with `value: None`, path helper, raw `call_with`/`call` escape hatches, shared cookie
    jar/session state across helper calls (`Session.set` then `Session.get`), and typed
    query/header encoding. `templates_tests.blood` asserts template/lowering drift for
    `GENERATED_HTTP_HELPERS`, `GENERATED_HTTP_HELPERS_API` and `GENERATED_SERVER`.

- **Phase 2 generated-app workspace fixture, scaffold sync and acceptance gate (Plan 02-20,
  HTTP-01/HTTP-07/DX-01/RT-01/TOOL-01/DOCS-01).**
  - **Committed workspace fixture (`tests/fixtures/app_workspace/`).** Blood 0.0.30 workspaces use
    a `workspace.blood` root manifest (not `package.blood`) plus one root `package.lock`; the
    fixture therefore commits `workspace.blood` (members `kardio`, `app`; `http` grants) and a
    generated v0.0.30 root `package.lock` (8 locked deps including `verify`). `app/` is a fullstack
    generated app with DX-01 arrow routes (`GET /health`, `GET /`, `POST /users`,
    group `/api` + `middleware "auth"` + `GET /profile`, `channel "/rooms/:room_id" => room`,
    `stream "/events" => events`), `app/actions/{health,index,create_user,profile,events}.blood`,
    `app/models/{health,user}.blood`, `app/channels/room.blood` (State/events/lifecycle),
    `app/middleware/auth.blood`, `app/startup.blood`, generated routes/helpers/models/server/jobs,
    `kardio.toml` template defaults and deterministic `tests/prelude.blood` (all Phase 2 memory
    layers). `tests/http_memory_tests.blood` covers `POST /users` 201 Created JSON, 422 validation
    field errors (empty name, bad email, malformed JSON), `/api/profile` 401/200 middleware
    short-circuit and pass-through, and built-in `/health/live` + `/health/ready` 200 with
    `Cache-Control: no-store`; `tests/channels/room_model_tests.blood` is the `pkg/verify`
    `verify.Model`/`verify.spec` companion spec proving explore/conform/liveness. No symlinks;
    copied to a temp workspace as real files.
  - **Runner (`cli/src/cli/workspace_tests.blood`).** `ws_materialize` copies the repo `kardio`
    package (`src/`, `bin/`, `package.blood` with workspace grants moved to the root
    `workspace.blood`), the fixture app and the committed root lock into a `TempDir`, then asserts
    `blood check`/`blood test`/`blood lint --json` (count 0), channel model spec + Http.Memory
    tests execution, `kardio check`/`routes`/`map`/`test --changed` JSON shapes, builtin health
    markers, DX-01 contract fields, strict map schema shape, template byte-identity, schema JSON
    validity, the deploy pass/fail matrix and requirement-to-test coverage. Heavy translated
    compiler tests carry `@timeout(ms: 120000)` because Blood spawns the compiler per command.
  - **Lowering fixes found by real generated-app compilation.** Channel event JSON decode uses
    `try { std.json.decode<T>(event_json)? } catch { ... }` (no bogus `match try`);
    `topic_from_key(key)` drops the forbidden `move`; middleware and channel catch blocks emit
    no unreachable `_` arm when declared `fails` is exhaustive; `needs` from handlers and
    middleware propagate to generated route dispatch/advance/wrapper functions and the
    `kardio.Routes` layer; channel lifecycle calls use `?` inside `try`; channel event state
    writes avoid a needless `connection_id.clone()`. Fixture channel lifecycle functions raise
    `kardio.ChannelError` on invalid state/connection so `fails { kardio.ChannelError }` is
    exercised; scaffolded routes add `app/models/user.blood` + `app/actions/create_user.blood`
    (`kardio.Json<app.User>` → `kardio.Created<app.User>`, empty name → 422) and
    `tests/smoke_tests.blood` exercises `Http.Memory` 201/422 in both modes (25 fullstack / 22 API
    scaffold files).
  - **Known limitations (honest status).**
    - `std.crypto` / TLS are unaudited in Blood 0.0.30; production TLS terminates at the proxy,
      and direct-dev TLS WebSockets are refused (501 `websocket_tls_unsupported`).
    - `pkg/http` 0.0.30 produces no `CompletedBody.Spooled` and has no multipart parser; Kardio
      implements `BodyStore` spool/cleanup and multipart parsing above buffered bodies.
    - OTel export/trace propagation is deferred to Phase 7 (Phase 2 ships deterministic
      `Telemetry.Memory`/JSON/pretty sinks); full production `kardio.Hub` (PostgreSQL
      `LISTEN/NOTIFY`, presence/authz, reliability/outbox, browser client) is deferred to Phase 9
      (Phase 2 ships the minimal in-process `Hub.Memory` core); persistent DB sessions and full
      login/authz are Phase 6 (`SessionStore.Memory` in Phase 2).
    - Production secrets: the template prod profile references `secret_refs =
      ["env:KARDIO_SECRET_KEY"]`; unset/placeholder values fail closed with
      `kardio::security::secret_missing` / `secret_placeholder`, literal refs fail
      `kardio::config::invalid_secret_ref`, and `crypto = "memory"` is rejected in prod/dev with
      `kardio::security::crypto_memory_in_prod` (`Crypto.Memory` is test-only). `check --deploy`
      is a static config/security/limits preflight (no network, ports or DB).
    - Middleware modules must declare both `needs { ... }` and `fails { ... }`, also when empty.
    - An app gives the server its own services through `app/startup.blood`: name the layer once in
      `pub bundle Services` and the generated server and tests provide `app.startup.Services`. A
      handler needing a service with no bundle layer is refused by `kardio check` with
      `kardio::startup::missing_layer` at the handler file:line (DX-05, Phase 2.2). Hand-editing
      `app/generated/server.blood` still reports `kardio::generated::user_edited`.
    - `kardio build --release`, `kardio doctor`, `kardio ci` and the manager
      commands are planned (Phases 7/12); `kardio dev` is implemented in Phase 3.3 (Docker only,
      Podman disclosed debt); generated apps include the server entry that calls
      `kardio.Http.run`. `scripts/smoke-new-app.sh` runs in CI: it builds a new app, sends requests to
      its port and stops it with SIGTERM. Behavior behind a real proxy is not tested.
      A test now builds the generated server; before 2026-12-27 `blood build` refused the third
      `fork` site in `Http.run` that needed the same service, and `package.blood` named an entry
      that does not exist. All background tasks now start from one `fork` in `run_server_task`.
  - **Phase 2 requirement-to-test checklist** (enforced by `workspace_tests.blood`; each listed
    file must exist and contain the named test):
    `HTTP-01` runtime_tests; `HTTP-02` check_tests; `HTTP-03` routes_tests; `HTTP-04`
    extract_tests; `HTTP-05` middleware_tests; `HTTP-06` scope_tests; `HTTP-07` runtime_tests;
    `HTTP-08` checks_phase2_tests; `HTTP-09` session_tests (+ csrf_tests); `HTTP-10` limits_tests;
    `HTTP-11` problem_tests (+ negotiation_tests); `HTTP-12` security_tests (+ tls_tests);
    `HTTP-13` upload_tests (+ assets_tests); `CRYPTO-01` crypto_tests; `HEALTH-01` health_tests;
    `OBS-01` telemetry_tests; `RT-01` channel_tests; `RT-02` realtime_scope_tests; `RT-03`
    sse_tests (+ realtime_tests); `DOCS-01` templates_tests; `DX-01` parse_tests (+ check/routes/
    gen_tests); `TOOL-01` toolchain_tests.

## Phase 2.1 split spike at Blood 0.0.25 (no files moved)

Full evidence: `.planning/gate-evidence/02.1/spike.md`. Verdicts recorded
2026-12-27 from a throwaway `cli/` skeleton (deleted; no `src/cli` file moved):

- A `cli/` sibling package builds and runs entry `kardio_cli.cli.main`
  (`cli/package.blood` name `kardio_cli`, `cli/bin/kardio.blood`,
  `cli/src/cli/*.blood`), depending on the `kardio` library by
  `.Path { path: ".." }` — but only under a root
  `workspace.blood` (`members: [".", "cli"]`); without it `blood pkg lock`
  refuses the path dep. The workspace has one root `package.lock`.
  The library Dep must carry `caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]`.
- `blood pkg lock` generates the `tui` transitives (`ansi`, `ui.tokens`,
  `ui.doc`, `fuzzy`) at the pinned v0.0.25 commit; `tui`/`terminal` Deps
  need `caps: [.Env], allow_ffi: true`. No hand-written hashes.
- FFI placement: `ffi: Ffi {}` in the CLI manifest (needed to provide
  `std.os.Libc` from `main`, the same shape `pkg/tui` declares); the
  library manifest carries no `tui`/`terminal` deps and no FFI section
  for them, so library apps stay grant-clean.
- Spellings proved by a compile/run probe: `tui.RunConfig { alt_screen: false, inline_rows: 5u16, mouse: false }`,
  `tui.TestApp.new<u8>(...)` + `draw`, `tui.Runtime.new` + `render`,
  `terminal.sanitize` (strips escapes), `std.sys.ColorMode.Auto.is_enabled(1)`,
  `std.os.term_winsize(1)` returning `std.sys.Winsize { rows, cols, x_pixels, y_pixels }`.
  **Limit found:** there is no `tui.printer` at 0.0.25 — the research
  prototype's printer was its own helper over `Runtime.render`; printed
  blocks must be built over `Runtime`/`TestApp`, not a pkg one-shot printer.
- Build/test commands: `blood build kardio_cli.cli.main -o ./kardio-bin`;
  tests by named target (`blood test 'kardio_cli.cli.<title>'`). Bare
  `blood test` inside `cli/` runs the whole workspace (593 tests in the
  spike) and root-relative fixture tests fail on cwd, so CI must not run
  bare tests from `cli/`.
- Corpus home confirmed: `tests/corpus/breaks_corpus_tests.blood` in the
  main package (`verify` test_dep) is discovered by the default
  `blood test` lane; the 12-mutant `verify.breaks` corpus stands there
  (`.planning/gate-evidence/02.1/corpus-log.md`).

## Phase 2.1 batch A debt fixes (WR-01/06/07/08)

From the first Phase 2 review (`cacd351`, roadmap D-13 descriptions); each fix
landed fail-first. Break classification and upgrade entries:
`docs/upgrade/cli-output-env.md`.

- **WR-01 (shard-less trace key).** `RequestTraceKey` gains `pub shard_id: u64`
  (last field) and `request_trace_key(meta, shard_id)` threads the executing
  shard through every exchange put/take/peek; unsharded exchanges use shard 0
  consistently on all hooks. Residual: `pkg/http`'s
  `WorkerHandler.handle(meta, ...)` carries no shard and the handler is one
  shared instance, so the three worker handlers peek shard 0 only —
  `worker_offload` telemetry for contexts stored under shard > 0 is dropped
  rather than misattributed across shards. Threading the owning shard through
  the worker seam needs a `pkg/http` interface change; until then the drop is
  the disclosed behavior.
- **WR-06 (unknown profiles).** The effective-config resolver rejects profiles
  outside `dev`/`test`/`prod` (`kardio::config::invalid`), bootstrap requires
  refs for every non-`dev`/`test` profile and issues the ephemeral key only
  for exactly `dev`; unknown profiles fail with
  `kardio::config::unknown_profile`. `staging`/`production` can never start
  ephemeral in either seam.
- **WR-07 (long placeholder secrets).** Both placeholder predicates
  (`boot_secret_placeholder`, `ck_secret_value_placeholder`) now detect exact
  literals, repeated-token forms, and distinctive-token substrings on the
  normalized value independent of the 32-byte gate; `test`/`secret` match only
  exactly or repeated so real secrets containing them still pass. The value is
  never echoed in message, hint, or patch (asserted in both test files).
- **WR-08 (reactor-blocking readiness).** `health_step` no longer calls
  `Clock.sleep`; timeout/pass/fail come from deadline comparison on the check
  descriptor. Residual: checks are descriptors, not live executions — proving
  a genuinely slow live check runs off the reactor needs a live-lane probe
  (Phase 2.1 Plan 04 ledger/manual item); the hermetic lane proves zero
  virtual-time advance and unchanged statuses only.

## Defaults pin (REL-03, Phase 2.2)

- `[app] defaults = "x.y"` pins behavior defaults; only `0.1` is a supported set today.
  `src/defaults.blood` owns the sets and pure diff/lookup helpers; the resolver routes
  non-security fallbacks through the selected set and security defaults through the latest set.
- Unknown/newer/invalid `[app] defaults` values fail config load with `kardio::config::invalid_defaults` (exit 2).
- `kardio check` emits `kardio::defaults::pending` notes (exit 0) for pinned apps when a newer set changes a non-security default.

## Release template snapshots and version record (REL-01, Phase 2.2)

- `KARDIO_VERSION` is owned by the library in `src/templates.blood`
  (`pub const KARDIO_VERSION: str = "0.1.0"`); the CLI no longer defines its own
  copy (`cli/src/cli/deprecation.blood` references the shared namespace value).
- `GeneratedManifest` gained `kardio_version: str = ""`. `write_generated_manifest`
  stamps `KARDIO_VERSION`; `manifest_upsert`/`save_manifest` preserve an existing
  non-empty stamp; `manifest_set_version` updates it. Old manifests without the
  field decode with `""` (never guessed from `package.lock`).
- `templates/SKILLS.md` and the `SKILLS_MD` mirror carry a
  `Generated by Kardio 0.1.0 for Blood 0.0.30.` line after the heading;
  `compute_synced` replaces or inserts it deterministically and `sync --check`
  reports drift when stale.
- `src/release_templates.blood` ships `ReleaseTemplateFile`/`ReleaseTemplates`,
  `RELEASE_TEMPLATE_VERSION_0_1`, `current_release_templates()`,
  `release_template_table()`, `release_templates_for(version)`, and
  `render_release_scaffold(...)` with a `0.1.0` snapshot of every template-rendered
  scaffold path (excluding `.kardio/generated.json`). Dynamic lowered files
  (`app/generated/models.blood`, `app/generated/db.blood`,
  `migrations/0001_init.sql`, `migrations/0001_init.down.sql`) are captured as
  rendered reference output and are not reconstructible for arbitrary parameters;
  upgrade reports a manual conflict instead of a silent merge (OQ #3).
- Future releases append a new `ReleaseTemplates` entry to
  `release_template_table()` with the prior version's frozen snapshot; do not edit
  the `0.1.0` entry.

- `kardio upgrade --json` result follows `schemas/upgrade.schema.json` (schema_version "1", open consumer schema): top-level `schema_version`, `command`, `ok`, `from`, `to`, `next`, `steps[]`; each step has `id`, `kind`, `silent`, `fix`, `files`, `guide`, `patch`.
- The `kardio upgrade` command (Plan 02.2-07) parses `--apply`, `--verify`, `--allow-dirty`,
  `--from VERSION` and `--to VERSION` on the post-2.1 CLI contract (`Command.Upgrade`,
  `ParsedCommand` fields, help/allowed-option tables; `--apply` + `--verify` rejected with
  `kardio::upgrade::conflicting_flags`). Default prints the plan and writes nothing (exit `1`
  when steps remain, `0` when up to date); `--apply` does one step with the dirty-tree,
  missing-stamp and multi-step guards (exit `2`), reporting conflicts/manual entries as exit `1`;
  `--verify` runs `blood check --json`, `blood lint --json` and `blood test --json` through
  `ToolRunner`, lists the sorted deduped files of `fix: "manual"` plan steps as
  `verify.manual_entries` (exit `0` only when all three pass and none remain), and never writes.
  `--json` emits the one deterministic `UpgradeResult` object (optional `verify` object with
  `check`/`lint`/`test` `{ok, exit_code}` statuses, `lint.count` and `manual_entries`); human
  output goes through `print_document`/`print_clean` with patches only through `print_raw`, and
  failures use the standard error envelope with exit codes `0/1/2/3`.

## Public API and CLI snapshot gate (REL-07, Phase 2.2)

- `scripts/api-snapshot.mjs` (Node built-ins only) writes and checks
  `api/public.txt` and `api/cli.txt`. `api/public.txt` is built from
  `blood map --sig --json src`, keeping `visibility === "pub"` entries,
  excluding `*_tests.blood` paths and `kardio.cli.*` names. Function
  lines use the compiler `sig`; non-function kinds (`struct`, `enum`,
  `service`, `layer`, `trait`, `refined`, `impl`, `const`) use batched
  `blood show NAME... --json` text with volatile fields dropped and
  whitespace collapsed. Lines are sorted and end with a trailing newline.
- `kardio.cli.*` exclusion is a policy decision, not a claim that those
  names are stable: many root `src/` library modules declare
  `namespace kardio.cli` (templates, checks, config, parse, lower,
  errors, ...), so renames or removals of their `pub` names are excluded
  from `api/public.txt` and are not caught by the symbol snapshot.
  `api/cli.txt` covers the command surface instead: command names,
  accepted `--flag` tokens per command, the documented exit codes
  `0`/`1`/`2`/`3`, and each `schemas/*.schema.json` `schema_version`
  const and `$id`. No raw help prose is recorded.
- `--check` diffs the current snapshots against the baseline at the last
  release tag (`git describe --tags --abbrev=0`, read via
  `git show <tag>:api/...`); a missing baseline at the tag fails with a
  baseline-missing message. When no tag exists, the committed baseline
  (`git show HEAD:api/...`, falling back to the file on disk) is used.
  Added lines are allowed. Removed or changed lines fail exit `1` unless
  the exact name/command/flag/exit/schema token appears on a
  `**Changed:**` line or in a `## Changed without a break` bullet in some
  `docs/upgrade/*.md` (excluding `README.md`). `--write` refreshes the
  baselines at a release; `--self-test` proves the gate in temp-free
  fixtures. Snapshot lines compare as exact UTF-8 bytes after newline
  normalization; an empty baseline fails as baseline-missing.

## Upgrade-from-last-release gate (REL-07, Phase 2.2)

- `scripts/upgrade-last-release.mjs` (Node built-ins only) locates the
  last tag and runs the documented upgrade steps on committed fixture
  apps. With no tag it prints `no previous release tag; skipping upgrade
  gate` and exits `0` — the honest first-release state; there is no tag
  yet, so no fixture upgrade can be required. With a tag it requires
  `tests/fixtures/upgrade/<version>/{untouched,edited}` and fails
  explicitly (`missing upgrade fixture for <version>`) when absent.
- The `0.1.0` fixtures are real apps: `untouched` is a fresh
  `kardio new shop` output with `.git` removed; `edited` adds an
  app-owned `app.startup.Orders` service/layer to the bundle, a handler
  comment, and a comment in the manifest-tracked `tests/smoke_tests.blood`.
  Both carry `kardio_version: "0.1.0"` in `.kardio/generated.json`.
  Create a new version's fixtures at its tag from a fresh `kardio new`
  plus typical user edits, and commit them with the tag.
- For each fixture the script copies the app to a temp dir, runs
  `kardio upgrade --apply --from <version>` then `kardio upgrade --verify`,
  then `blood check`, `blood lint --json` (0 findings) and `blood test`,
  and compares the upgraded `untouched` app with a fresh `kardio new`
  after normalizing the version stamp (`kardio_version` in generated
  headers, `SKILLS.md` and the manifest) and ignoring `.git`, `var/`,
  build outputs and `.kardio/test-state.json`. A `kardio.toml` manual
  entry (the defaults-pending step) is reported as a warning when
  check/lint/test pass, not a gate failure; check/lint/test failures
  fail the gate. `--self-test` covers the no-tag skip, missing-fixture
  failure, tag resolution, no-op flow and comparison normalization.
