# Contributing to Kardio

Kardio is early WIP. Issues and small focused pull requests are welcome.

## Development

Requirements:

- Blood 0.0.23+ (`blood --version`) and Clang 16+ for builds;
- read Blood's built-in skill (`skills/blood/SKILL.md` in the Blood repository) or run
  `blood guide` before changing Blood code.

Run checks before sending a change:

```sh
blood check
blood test
blood lint
```

## Ground rules

- Keep the canonical style: explicit `needs` / `fails` contracts, validation in `where` types,
  one handler per file in generated apps, no hidden global state.
- The design spec is [`docs/SPEC.md`](docs/SPEC.md). If you change architecture, update the spec and
  [`docs/IMPLEMENTATION-NOTES.md`](docs/IMPLEMENTATION-NOTES.md).
- JSON output schemas in `schemas/` are versioned contracts; additive changes bump
  `schema_version` only when breaking.
- New features need tests under `src/*_tests.blood` using `provide { ... }` layers.
- Blood `std.crypto` is the trusted crypto backend via `kardio.Crypto`; never hand-roll crypto
  algorithms or store secrets in committed config. Do not add direct TLS defaults; Kardio listens
  locally behind a proxy.
- New batteries follow the research/roadmap shape: typed effect contract, default adapter,
  deterministic memory test layer, app-owned generated code, `kardio check`/`--deploy` diagnostics;
  link affected docs to the 2026 research report when scope changes.

## License

By contributing, you agree your contributions are licensed under the MIT License (see `LICENSE`).
