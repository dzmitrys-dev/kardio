# Context

## Scope and Blood toolchain version
- source: docs/IMPLEMENTATION-NOTES.md
- content:
DATA_66ff987e_START
Kardio's spec is the target. This file records what the installed Blood toolchain (`blood 0.0.23`, skill snapshot in `~/.blood/toolchains/v0.0.23/share/skill/`) supports today and how the seed works around gaps.
DATA_66ff987e_END

## Supported today (used by the seed)
- source: docs/IMPLEMENTATION-NOTES.md
- content:
DATA_84dd917d_START
- **Refinement types** — `type Email = str where <pure total bool>`; construction traps on violation.
- **Effects** — `needs { services }` and `fails { error types }` are checked by `blood check`.
- **Services and layers** — `service`, `layer`, `provide { ... }`; layers can be stateful using typed `let` steps and `std.sync.Mutex`.
- **Borrowed views** — `view T`, `view str`, `view [u8]`, borrowed slices.
- **Built-in derives** — `Copy, Eq, Ord, Hash, Show, Default, std.Draw, std.bind.Pack, cli.Command, abi.C` and others listed by `blood guide language`. Custom package derives are not supported.
- **Testing** — `test "..." { ... }` in `*_tests.blood`, `provide { ... }` with `Db.Memory`, `Queue.Inline`, `std.sys.Clock.Fixed`, `std.sys.MemFs`, `pkg/verify` property/model checking.
- **Compiler JSON** — `blood check --json` and `blood map --json` already emit machine-readable payloads, but their shape is compiler-native, not Kardio's stable schema.
DATA_84dd917d_END

## Gaps versus the target surface
- source: docs/IMPLEMENTATION-NOTES.md
- content:
DATA_d58bc0eb_START
| Target | Gap in Blood 0.0.23 | Current approach |
|---|---|---|
| `@kardio.post` / `@kardio.job` attributes | No package-defined attributes or macros | `kardio check` will derive routes/jobs from `app/routes.blood` and generate plain Blood wrappers; seed uses plain functions |
| `@derive(kardio.Table)` | Only built-in derives exist | Generate typed SQL wrappers from model declarations in `kardio gen` / `kardio check` |
| Generic `kardio.Db.insert<T>` | Generic CRUD ops are not expressible as a simple service op | Seed uses concrete typed ops (`insert_user`, `get_user`); per-model generated layers planned |
| `std.sys.MemFs` in tests | Supported (`provide { std.sys.MemFs }`) | Used directly |
| `where` email rule with `str.contains` | `contains` is not accepted by the totality checker for `where` | `has_at` pure loop helper in `src/types.blood`; untrusted input goes through `parse_email` returning `ValidationError` |
| `where` `.check()` on `str` | `Email.check(s)` is refused for `str` (`unsupported_type`) | `parse_email` validates with the same rule before constructing `Email` |
| Stable diagnostic JSON with contract/patch | `blood check --json` gives compiler diagnostics | Kardio CLI will normalize into `schemas/check.schema.json` |
DATA_d58bc0eb_END

## Seed design decisions
- source: docs/IMPLEMENTATION-NOTES.md
- content:
DATA_e1884e12_START
- **Stateful layers and initialization.** A layer's `let` step must call a non-generic helper (not a generic method call inline). `new_db_state()` / `new_queue_state()` wrap `std.sync.Mutex.new(...)`.
- **Errors are explicit value structs.** `ValidationError`, `DbError`, `QueueError` derive `Show, Eq` and are listed in action `fails` rows.
- **Validation happens before side effects.** `create_user` validates inside `Db.insert_user` before allocating an id or touching the queue; the integration test asserts count and queue stay at zero on invalid input.
- **No host capabilities required for the library.** `src/` needs only the `std.sys.Clock` service in `create_user`; tests provide `std.sys.Clock.Fixed`.
- **Tests are deterministic.** Each test gets fresh `Db.Memory` and `Queue.Inline` state from `provide`; no filesystem, network or wall-clock dependencies.
DATA_e1884e12_END

## Verification
- source: docs/IMPLEMENTATION-NOTES.md
- content:
DATA_9376ddce_START
```sh
blood check
blood test
blood lint
```

All three pass on the seed (6 tests at the time of writing).
DATA_9376ddce_END
