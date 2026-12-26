# Kardio agent notes

Kardio is a Blood web framework. The compilable seed is in `src/`; the target design is
`docs/SPEC.md`, the CLI contract is `docs/CLI.md`, and current Blood 0.0.23 limitations are in
`docs/IMPLEMENTATION-NOTES.md`.

## Workflow

- Before editing Blood code, read Blood's built-in skill:
  `~/.blood/toolchains/v0.0.23/share/skill/SKILL.md` (or run `blood guide language`,
  `blood guide effects`, `blood guide testing`).
- Keep one canonical style: explicit `needs` / `fails`, validation through `where` refinements,
  services/layers instead of global state, tests through `provide { ... }`.
- Blood 0.0.23 has no package-defined attributes/derives. Do not put `@kardio.*` or
  `@derive(kardio.Table)` in `src/`; those are target-surface examples in docs only.
- JSON schemas in `schemas/` are stable contracts; bump `schema_version` for breaking changes.

## Verify

```sh
blood check
blood test
blood lint
```

All three must pass and `blood lint` should report 0 findings before a commit.
