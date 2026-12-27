# Kardio agent notes

Kardio is a Blood web framework. The compilable seed is in `src/`; the target design is
`docs/SPEC.md`, the CLI contract is `docs/CLI.md`, and current Blood 0.0.24 limitations are in
`docs/IMPLEMENTATION-NOTES.md`.

## Keep docs in step

A user-visible change is done when every text about it is true again, in the same push.

1. Make the code work. Then read `.agents/skills/present-feature/SKILL.md` and follow it.
2. Before the push, run `node scripts/check-presentation.mjs origin/main`.
3. If nothing changes for users, write `Docs-Impact: none - <reason>` in the commit body.

| Change | Update |
|---|---|
| CLI command, flag, exit code or output | `docs/CLI.md`, `README.md`, `templates/SKILLS.md`, `schemas/` |
| Public API, syntax or generated layout | `docs/SPEC.md`, templates and their tests, `README.md` if its example changes |
| Feature starts working, or is dropped | `site/src/data/status.ts`, `README.md`, `ROADMAP.md`, `templates/SKILLS.md` |
| Blood upgrade, or a limit found or lifted | `docs/IMPLEMENTATION-NOTES.md`, this file |
| Any of these | the pages in `site/src/content/docs/`, `npm run record` in `site/`, `CHANGELOG.md` |

- Do not describe planned behavior as working. Write "planned" and the phase.
- Do not make a claim without proof: a command you ran, a test or a recording.
- Do not edit generated files: `site/src/recorded/`, `llms.txt`, `GENERATED` blocks in `SKILLS.md`.
- If a file in the table needs no change, say so in your summary.

## Breaking changes and releases

- Before you change or remove anything public, and before a release, follow
  `.agents/skills/release-and-break/SKILL.md`. `STABILITY.md` says what is public and what is allowed now.
- A break needs an entry in `docs/upgrade/` and a `**Breaking:**` line in `CHANGELOG.md` in the same push.
- Code that compiles and then behaves differently is a break. Mark it as silent.
- There is no API baseline and no rules file yet: they come with the first release (Phase 2.2).
- Never move or delete a published tag. The owner approves each version, tag and release.

## Workflow

- Before editing Blood code, read Blood's built-in skill:
  `~/.blood/toolchains/v0.0.24/share/skill/SKILL.md` (or run `blood guide language`,
  `blood guide effects`, `blood guide testing`).
- Every UI task (UI spec, admin panel, views, CLI output, site, design review) uses the skills
  `ui-ux-pro-max` and `anti-slop-design`: run `scripts/search.py --design-system` of the first, then
  check the result against `references/anti-slop-law.md` of the second. They are not in this repository;
  `CLAUDE.local.md` (not in git) has their paths on the maintainer's machine.
- Judge every feature by how much code the author of an app must write. State each fact once, derive
  the rest at build time, and let any piece be inspected and overridden (`docs/SPEC.md` §2.0). A
  convenience that costs speed is opt-in.
- Keep one canonical style: explicit `needs` / `fails`, validation through `where` refinements,
  services/layers instead of global state, tests through `provide { ... }`.
- Do not put `@kardio.*` or `@derive(kardio.Table)` in `src/`; those are target-surface examples in
  docs only. Blood 0.0.24 does support package-defined derives (`@deriver`), but derive versus
  codegen for `kardio.Table` is an open decision (`docs/SPEC.md` §9): do not switch without approval.
- JSON schemas in `schemas/` are stable contracts; bump `schema_version` for breaking changes.

## Verify

```sh
blood check
blood test
blood lint
```

All three must pass and `blood lint` should report 0 findings before a commit. The full list for a push is
under `verify` in `presentation.json`.
