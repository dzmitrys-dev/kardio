# Kardio agent notes

Kardio is a Blood web framework. The compilable seed is in `src/`; the target design is
`docs/SPEC.md`, the CLI contract is `docs/CLI.md`, and current Blood 0.0.30 limitations are in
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
| Limit found or lifted | `docs/IMPLEMENTATION-NOTES.md`, and `README.md` or the site if they promise more than works |
| Blood upgrade | each hit of `git grep -F <old version>` read one by one (history keeps its number), all `package.lock` files, templates, fixtures, a guide in `docs/upgrade/` |
| Any of these | the pages in `site/src/content/docs/`, `npm run record` in `site/`, `CHANGELOG.md` |

- Do not describe planned behavior as working. Write "planned" and the phase.
- Do not make a claim without proof: a command you ran, a test or a recording.
- What may be said about load and security, and after which evidence:
  `docs/research/load-and-production-readiness.md`. Blood's cryptography bindings are unaudited.
- Do not edit generated files: `site/src/recorded/`, `llms.txt`, `GENERATED` blocks in `SKILLS.md`.
- If a file in the table needs no change, say so in your summary.

## Breaking changes and releases

- Before you change or remove anything public, and before a release, follow
  `.agents/skills/release-and-break/SKILL.md`. `STABILITY.md` says what is public and what is allowed now.
- A break needs an entry in `docs/upgrade/` and a `**Breaking:**` line in `CHANGELOG.md` in the same push.
- Code that compiles and then behaves differently is a break. Mark it as silent.
- The API baseline is `api/public.txt` and `api/cli.txt`, checked by `scripts/api-snapshot.mjs --check`;
  `scripts/upgrade-last-release.mjs` checks the last release.
- Never move or delete a published tag. The owner approves each version, tag and release.

## Workflow

- Several agents work in this tree at once. Commit your own files by name, and leave other changes as they are.
- Before editing Blood code, read Blood's built-in skill:
  `~/.blood/toolchains/v0.0.30/share/skill/SKILL.md` (or run `blood guide language`,
  `blood guide effects`, `blood guide testing`).
- Every UI task (UI spec, admin panel, views, CLI output, site, design review) uses the skills
  `ui-ux-pro-max` and `anti-slop-design`: run `scripts/search.py --design-system` of the first, then
  check the result against `references/anti-slop-law.md` of the second. They are not in this repository;
  `CLAUDE.local.md` (not in git) has their paths on the maintainer's machine.
- Judge every feature by how much code the author of an app must write. State each fact once, derive
  the rest at build time, and let any piece be inspected and overridden (`docs/SPEC.md` §2.0). A
  convenience that costs speed is opt-in.
- Apps follow the twelve factors, with the differences in `docs/research/twelve-factor.md`: a value that differs between
  deploys is a setting read at start, never a constant or a rebuild, and a setting that nothing reads is an error.
- The research of every phase checks what to borrow from [blood-web](https://github.com/anomalyco/blood-web), the framework
  of the Blood team. Follow `docs/research/blood-web.md`: fresh clone, a `## From blood-web` section in `<NN>-RESEARCH.md`, a
  verdict for each find. The owner approves it as a dependency.
- Keep one canonical style: explicit `needs` / `fails`, validation through `where` refinements,
  services/layers instead of global state, tests through `provide { ... }`.
- Do not put `@kardio.*` or `@derive(kardio.Table)` in `src/`; those are target-surface examples in
  docs only. Blood 0.0.30 does support package-defined derives (`@deriver`), but derive versus
  codegen for `kardio.Table` is an open decision (`docs/SPEC.md` §9): do not switch without approval.
- JSON schemas in `schemas/` are stable contracts; bump `schema_version` for breaking changes.

## No silent debt

Debt is allowed only as disclosed debt, and only with an owner and a phase that closes it. A
shortcut, stub, TODO, workaround, skipped or disabled test, deferred check, or an incomplete
requirement that is not written down in the same push is a defect, not debt.

- Record debt in the same push that creates it: the phase's `<NN>-VERIFICATION.md` under
  `## Disclosed debt`, a `Partly done` row in `.planning/REQUIREMENTS.md`, and a `Carry-over`
  line in the closing phase's `**Requirements**` section of `.planning/ROADMAP.md` stating what
  remains. Chat, memory and "known issues" notes do not count.
- Debt without an owner approval and a phase assignment blocks the verdict: the phase is
  `BLOCK`, not `PASS_WITH_DISCLOSED_DEBT`.
- Debt is closed by evidence, not by a note: a `Partly done` requirement becomes `Complete`
  only with `file:line` proof and a passing test in the phase gate.
- At every phase close, re-audit all open `Partly done` items. Debt older than one phase must
  be fixed, or re-approved by the owner in the same push with a new closing phase.
- A skipped test is an unchecked one. Disabling a check, a lane or a gate to make a push green
  is debt and must be recorded as such, with its exit code and reason.

## Sceptical phase verification

Every phase criterion is a hypothesis: try to break it on one realistic `site/demo/shop` path before closing the phase. Record the command, exit code and `file:line` proof in `<NN>-VERIFICATION.md` under `## Phase Gate`.

- Cover happy, boundary, invalid multi-error, authz/tenant isolation, timeout/cancellation, downstream outage, concurrency, dialect parity, upgrade/rollback and contract/budget paths; `N/A` needs one-line justification.
- Prove checks fail on a real defect: use `verify.breaks` (`BreakOptions{op, kind}`) with the seeded 12-defect corpus, and log TP/FP/FN plus patch rechecks under `.planning/gate-evidence/<phase>/`.
- Fail each added `needs` service with a down layer; assert the `fails` error and no partial write escapes.
- Keep the default `provide { ... }` prelude hermetic: no Docker, ports, network or wall-clock; live SQL and chaos stay opt-in lanes.
- Review `src/` and generated `app/` with hard contract checks, a diff ratchet and negative fixtures: one handler per file, routes only in `app/routes.blood`, `where` refinements, explicit `needs`/`fails`, no repeated facts or hand-edited `app/generated/`.
- Express SOLID through those seams: one fact owner, config to override to eject ladder, conformance-substitutable layers, narrow services, static inversion by `needs`/`provide`; no inheritance or DI container.
- Check the agent surface: stable `--json`, exit codes 0/1/2/3, `kardio explain`/`map`/`routes`, zero `blood lint` findings, no drift in `SKILLS.md` or frozen schemas.
- Verdict is `PASS`, `PASS_WITH_DISCLOSED_DEBT` or `BLOCK`; debt needs owner approval and an issue/ADR link, and follows the `No silent debt` rules above. Mark unimplemented items `planned (Phase N)`.

## Verify

```sh
blood check
blood test
blood lint
```

All three must pass, with 0 lint findings, before a commit.

**Done means the whole `verify` list in `presentation.json` ran on the final commit.** The three commands above
miss the API baseline, the recordings and the start of a new app. In your report give each command, its result and
the counts.

- A skipped test is an unchecked one. For the PostgreSQL tests start a container of your own and set
  `KARDIO_TEST_PG_URL` to it: the tests drop tables.
- An app on this machine can work only because its packages are cached. For changes in `kardio new`, locks or CI,
  run `scripts/smoke-new-app.sh` with an empty `HOME`.

## New apps name a commit

`kardio new` pins Kardio to one commit, `KARDIO_GIT_REV` in `src/templates.blood`. The steps to move it are in the
comment there.

- Move it after every change in `src/` that a new app needs. Before that commit is on GitHub, test with
  `KARDIO_URL=file://$PWD`.
- Join branches by fast-forward or a merge commit. A rebase or a squash removes the pinned commit.
