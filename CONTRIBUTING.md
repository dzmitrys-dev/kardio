# Contributing to Kardio

Kardio is early WIP. Issues and small focused pull requests are welcome.

## Development

Requirements:

- Blood 0.0.30+ (`blood --version`) and Clang 16+ for builds (on ARM Clang 18+ or Apple Clang 17+);
- read Blood's built-in skill (`skills/blood/SKILL.md` in the Blood repository) or run
  `blood guide` before changing Blood code.

Run checks before sending a change:

```sh
blood check
blood test
blood lint
```

A change that users can see also changes the texts about it: follow "Keep docs in step" in
[`AGENTS.md`](AGENTS.md). For a phase, follow "Sceptical phase verification" there too.
Prove each success criterion on the evolving `site/demo/shop` with adverse paths, fail-first
`verify.breaks` and a deterministic `provide { ... }` prelude, then record the proof in
`NN-VERIFICATION.md` under `## Phase Gate`.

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
  deterministic memory test layer, app-owned generated code, `kardio check`/`--deploy` diagnostics.

## License

By contributing, you agree your contributions are licensed under the MIT License (see `LICENSE`).
