# Upgrade Kardio: production foundations (Phase 3.2)

Needs Blood 0.0.30. 4 breaks, 3 of them silent. Tested on `site/demo/shop` and with
`scripts/smoke-new-app.sh` on a new `kardio new` app. Blood's cryptography bindings are
unaudited; this guide does not change that.

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-prod-refusal](#kardio-prod-refusal) | the generated server started directly, or a deploy script that starts it | high | yes | manual |
| [kardio-spool-naming](#kardio-spool-naming) | code or scripts that name, list or clean spool files by their old pattern | medium | yes | manual |
| [kardio-pool-size-default](#kardio-pool-size-default) | SQLite apps that relied on the old idle cap of 8 | low | yes | none needed |
| [kardio-crypto-backend](#kardio-crypto-backend) | builds for musl, Windows on ARM or WASM, or code that called `std.crypto` covered primitives directly | medium | no | manual |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install the new version. Run `kardio check` and apply its patches.
3. Do the "Verify" step of each silent change below, then run `kardio check` and `kardio test`.
4. To go back: reinstall the previous version and restore your commit. Stored password hashes,
   sessions, cookies and sealed values keep their formats and still verify.

## kardio-prod-refusal

**Changed:** the generated server now refuses a production start (effective profile `prod`)
with exit code `2` and no server started. It refuses when the `base_url` is loopback or no
`[db]` driver (`url` or `path`) is configured. The message names the offending setting.
`dev`/`test` starts proceed. Before, `kardio check --deploy` failed on the same conditions
but the start only warned.
`kardio check --deploy` itself still exits `1` on error diagnostics.

**Search:** `KARDIO_PROFILE` and `base_url` in your deploy scripts and CI jobs. It does not
find a start that a wrapper runs without a profile set.

**Before:** the server starts on a loopback `base_url` and serves requests.

**After:** the server prints, for example, `production start refused: [app] base_url is
loopback (http://127.0.0.1:4000) — set [app] base_url to the public URL` and exits `2`.

**Keep the old behavior:** not possible. Set the public `base_url` and a real profile.

**Verify:** start the server with `KARDIO_PROFILE=prod` on a loopback `base_url` and confirm
exit code `2` and no listening socket; then set the public `base_url` and confirm it starts.

**Why:** a deploy that would run in `dev` should fail at the start, not at the first
production request. The predicates are the same ones `kardio check --deploy` already uses.

**Decision:** 1. Every production deploy gains it. 2. A warning was already tried and was
ignored. 3. One exit code, named in the message. 4. Proved in
`src/http/bootstrap_tests.blood` and the Phase 3.2 gate on `site/demo/shop`.

## kardio-spool-naming

**Changed:** spool files are named `kardio-<pid>-<shard>-<conn>-<request>.part` instead of
`kardio-<shard>-<conn>-<request>.part`, and `[server.limits] spool_root` (default
`var/spool`, env `KARDIO_SERVER_LIMITS_SPOOL_ROOT`) is the setting. At startup the process
removes files whose PID is no longer alive; files of a live process are never touched.

**Search:** `kardio-` and `.part` in your scripts, and any hard-coded `var/spool` path.
It does not find a cleanup routine that deletes by age.

**Before:** two processes in one spool root could write the same file name, and a file left
after SIGKILL stayed until the next request touched it.

**After:** two processes never write the same file, and a dead process's files are gone
after the next start.

**Keep the old behavior:** not possible. Set `spool_root` to a private folder per process
if you need the old single-file-per-request behaviour.

**Verify:** start two servers on one `spool_root` and send a spooled upload to each.
Confirm distinct file names. Kill one with SIGKILL, start the other again, and confirm
the dead process's files are gone.

**Why:** one directory can hold two processes; the name must say which one wrote the file.

**Decision:** 1. Every spooled upload gains it. 2. A separate folder per process would
waste disk and still need the dead-file cleanup. 3. One PID segment in the name. 4. Proved
in `src/http/upload_tests.blood` and the Phase 3.2 gate.

## kardio-pool-size-default

**Changed:** the SQLite idle cap of `8` is replaced by `[db] pool_size` (default `10` for
both drivers), with `acquire_wait_ms` (default `5000`) bounding the wait for a free
connection. `KARDIO_DB_POOL_SIZE` and `KARDIO_DB_ACQUIRE_WAIT_MS` win over the file; `0` for
either is rejected in `prod`. Pool exhaustion answers `503` with `Retry-After: 1`.

**Search:** `pool_size` and `acquire_wait_ms` in `kardio.toml` and `KARDIO_DB_*` in your
environment.

**Before:** SQLite kept at most `8` idle connections, with no bounded wait.

**After:** SQLite and PostgreSQL keep at most `pool_size` connections, and a request that
waits longer than `acquire_wait_ms` fails typed instead of blocking indefinitely.

**Keep the old behavior:** set `pool_size = 8` in `kardio.toml`.

**Verify:** set `pool_size = 1` and `acquire_wait_ms = 1`, hold the connection in a
transaction, and confirm the next request answers `503` with `Retry-After: 1`.

**Why:** one setting for both drivers, with a bounded wait, instead of a hard-coded cap
and an unbounded block.

**Decision:** 1. Every database app gains it. 2. The default `10` keeps today's behaviour
close. 3. One key and one environment variable each. 4. Proved in `src/db_tests.blood`.

## kardio-crypto-backend

**Changed:** `kardio.Crypto` now declares `needs { crypto.Crypto }` and delegates Argon2id,
HMAC-SHA-256 and AES-GCM to it. The generated `main` provides `crypto.awslc` (AWS-LC); tests
provide `crypto.Unaudited` only, and the library links no C code for cryptography. HKDF is
rebuilt from HMAC alone (RFC 5869). SHA-256/512 hex, ChaCha20-Poly1305 (envelope version 2)
and constant-time compare stay on `std.crypto`, as documented in
`docs/IMPLEMENTATION-NOTES.md`. Stored Argon2id hashes, HMAC tags, AES-GCM version 1 and
ChaCha20-Poly1305 version 2 envelopes still verify. A build target without an AWS-LC archive
(musl, Windows on ARM, WASM) stops with
`kardio: AWS-LC archive unavailable for target <triple>: refusing to build without AWS-LC
(no std.crypto or Unaudited fallback)` before anything is linked; there is no fallback in
any profile.

**Search:** `std.crypto` in your app code. It does not find the library's own retentions.

**Before:** the library called `std.crypto` directly for the covered primitives.

**After:** the same formats verify, through `crypto.Crypto`; unsupported targets refuse
loudly instead of falling back.

Your tests need one more layer. In `tests/prelude.blood` add `crypto.Unaudited` after `kardio.Crypto.Memory`, or
`blood check` stops with "layer `kardio.Crypto.Memory` needs `crypto.Crypto`".

**Keep the old behavior:** not possible. The formats are unchanged, so stored data needs
no migration.

**Verify:** run `scripts/check-aws-lc-target.sh --target wasm32-unknown-unknown` and
confirm it exits non-zero with the AWS-LC-named error; run the crypto fixture tests and
confirm the pre-change values still verify.

**Why:** one backend, provided by the app, instead of the library calling `std.crypto`
itself; a silent fallback would hide a missing backend.

**Decision:** 1. Every password, session and sealed value gains it. 2. Keeping
`std.crypto` for the covered primitives would keep two backends. 3. One `needs` row and
one generated provide. 4. Proved with the stored fixtures in `src/http/crypto_tests.blood`.

## Public API changes in this phase

**Changed:** `kardio.Crypto.Live` now declares `needs { crypto.Crypto }`; provide-blocks add `crypto.awslc` in the generated `main` and `crypto.Unaudited` in tests.
**Changed:** `kardio.Crypto.Memory` now declares `needs { crypto.Crypto }`.
**Changed:** `kardio.Crypto.Memory.Seeded` now declares `needs { crypto.Crypto }`.
**Changed:** `kardio.raw_aes_gcm_open` now declares `needs { crypto.Crypto }`.
**Changed:** `kardio.raw_aes_gcm_seal` now declares `needs { crypto.Crypto }`.
**Changed:** `kardio.spool_file_name` gains a `pid` parameter, so spool file names carry the process PID.
**Changed:** `kardio.spool_path_for` gains a `pid` parameter, so spool file names carry the process PID.
**Changed:** `kardio.cleanup_spool_for_request` gains a `pid` parameter, so spool file names carry the process PID.
**Changed:** `kardio.Http.run` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.Http.Memory.Spooling` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.Http.Memory.Assets` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.HttpExchange.ConfiguredSpooling` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.HttpExchange.ConfiguredSpoolingAssets` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.HttpExchange.ShardSpooling` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.HttpExchange.ShardSpoolingAssets` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.HttpExchange.ShardSpoolingAssetsSse` now declares `needs { std.sys.Process }` for PID-named spool files.
**Changed:** `kardio.DbConfig` gains `pool_size` (default `10`), `acquire_wait_ms` (default `5000`) and `direct_url`.
**Changed:** `kardio.DbError` gains the `pool_timeout` kind for pool exhaustion.
**Changed:** `kardio.ServerLimits` gains `spool_root` (default `var/spool`).

## Changed without a break

- `[db] direct_url` (env `KARDIO_DB_DIRECT_URL`) is used by `kardio db` only, for all seven
  actions; runtime layers keep using `url`, and an unavailable `direct_url` exits `1` naming
  it, without fallback. Two concurrent `migrate` runs hold a database or file lock and
  re-check applied state, so each migration applies once.
- Behind a transaction pooler, the time limits are passed as startup parameters and the
  pooler must list them in `track_extra_parameters` (see `scripts/pooler-lane.sh`).
