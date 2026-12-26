# Implementation notes: Blood 0.0.23

Kardio's spec is the target. This file records what the installed Blood toolchain
(`blood 0.0.23`, skill snapshot in `~/.blood/toolchains/v0.0.23/share/skill/`) supports today and
how the seed works around gaps.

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

## Gaps versus the target surface

| Target | Gap in Blood 0.0.23 | Current approach |
|---|---|---|
| `@kardio.post` / `@kardio.job` attributes | No known way to attach package attributes to plain functions (`@deriver` attributes cover type fields and service operations) | `kardio check` will derive routes/jobs from `app/routes.blood` and generate plain Blood wrappers; seed uses plain functions |
| `@derive(kardio.Table)` | None known for the derive itself; relations and row decoding are untested | Generate typed SQL wrappers from model declarations in `kardio gen` / `kardio check`; derive versus codegen is an open decision (SPEC §9) |
| Generic `kardio.Db.insert<T>` | Generic CRUD ops are not expressible as a simple service op | Seed uses concrete typed ops (`insert_user`, `get_user`); per-model generated layers planned |
| `std.sys.MemFs` in tests | Supported (`provide { std.sys.MemFs }`) | Used directly |
| `where` email rule with `str.contains` | `contains` is not accepted by the totality checker for `where` | `has_at` pure loop helper in `src/types.blood`; untrusted input goes through `parse_email` returning `ValidationError` |
| `where` `.check()` on `str` | `Email.check(s)` is refused for `str` (`unsupported_type`) | `parse_email` validates with the same rule before constructing `Email` |
| Stable diagnostic JSON with contract/patch | `blood check --json` gives compiler diagnostics | Kardio CLI will normalize into `schemas/check.schema.json` |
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

## Verification

```sh
blood check
blood test
blood lint
```

All three must pass before a commit.
