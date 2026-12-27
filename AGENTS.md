# Kardio agent notes

Kardio is a Blood web framework. The compilable seed is in `src/`; the target design is
`docs/SPEC.md`, the CLI contract is `docs/CLI.md`, and current Blood 0.0.24 limitations are in
`docs/IMPLEMENTATION-NOTES.md`.

## Workflow

- Before editing Blood code, read Blood's built-in skill:
  `~/.blood/toolchains/v0.0.24/share/skill/SKILL.md` (or run `blood guide language`,
  `blood guide effects`, `blood guide testing`).
- Every UI task — UI-SPEC, admin panel, fullstack views, CLI presentation, design review — loads
  `ui-ux-pro-max`: `/home/dzmitry/Coding/softchat/.claude/skills/ui-ux-pro-max/SKILL.md`; run its
  `scripts/search.py` (`--design-system` first, then domain/UX queries) and apply the companion
  anti-slop law
  `/home/dzmitry/Coding/softchat/.claude/skills/anti-slop-design/references/anti-slop-law.md`.
- Judge every feature by how much code the author of an app must write. State each fact once, derive
  the rest at build time, and let any piece be inspected and overridden (`docs/SPEC.md` §2.0). A
  convenience that costs speed is opt-in.
- Keep one canonical style: explicit `needs` / `fails`, validation through `where` refinements,
  services/layers instead of global state, tests through `provide { ... }`.
- Do not put `@kardio.*` or `@derive(kardio.Table)` in `src/`; those are target-surface examples in
  docs only. Blood 0.0.24 does support package-defined derives (`@deriver`), but derive versus
  codegen for `kardio.Table` is an open decision (`docs/SPEC.md` §9): do not switch without approval.
- JSON schemas in `schemas/` are stable contracts; bump `schema_version` for breaking changes.

## Keep docs in step

A change to user-visible behavior is done only when everything that describes it is updated in the
same commit. Check each surface that exists:

| Change | Update |
|---|---|
| CLI command, flag, exit code or output | `docs/CLI.md`, `README.md`, `templates/SKILLS.md`, `schemas/` |
| Public API, syntax or generated layout | `README.md`, `docs/SPEC.md`, templates and their tests |
| Feature becomes usable, or is dropped | status labels in `README.md`, `ROADMAP.md` and `templates/SKILLS.md` |
| Blood upgrade or a limitation found or lifted | `docs/IMPLEMENTATION-NOTES.md`, this file |
| Any of the above | `site/src/content/docs/`, `site/src/data/status.ts`, `npm run record` in `site/` (see `site/README.md`); `CHANGELOG.md` once it exists |

- Never describe planned behavior as working; label it as planned.
- Code examples in docs must pass `blood check`.
- Prefer generating over hand-editing: `npm run record` refreshes demos, the site build writes `llms.txt`, `kardio sync` fills `GENERATED` blocks.
- If a surface needs no change, say so in the summary instead of skipping it silently.

## Verify

```sh
blood check
blood test
blood lint
```

All three must pass and `blood lint` should report 0 findings before a commit.
