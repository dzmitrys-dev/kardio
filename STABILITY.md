# Stability

What can change in Kardio, how you hear about it, and how much time you get.

**Now: level 0.** There is no release yet. Kardio and Blood are both before 1.0, and Blood gives
[no compatibility promise before its own 1.0](https://github.com/anomalyco/blood/blob/v0.0.28/README.md).

## Levels

| Level | Starts when | What you can rely on |
|---|---|---|
| 0 | now | A patch (0.y.**z**) breaks nothing. A minor (0.**y**) can break, without a warning before. Each break is in the changelog and in the [upgrade guide](docs/upgrade/README.md), with a rewrite rule or a written step. |
| 1 | we know from a public issue or repository that an app of someone else runs in production, or three public repositories of other people depend on Kardio | Also: a warning at least one minor release **and** 30 days before removal. At most three manual steps in a minor release. |
| 2 | version 1.0 | Everything below. |

A level never goes down. The maintainer checks the conditions before each release and changes the line at
the top of this file.

## At every level

- **Security.** A fix may break at once. It comes with an advisory and the shortest safe path.
- **Blood.** If a new Blood version breaks code, we follow it in a minor release and say so.
- **A bug.** A fix that gives other results, because the old ones contradicted the documentation, comes in a
  minor release and is in the upgrade guide. After 1.0 too.
- **A published version stays as it is.** GitHub locks its tag and files, and the maintainer signs the tag.
  This holds from the first release on.
- **An accident.** If a release breaks something that it should not, the next patch restores it.

## After 1.0

Kardio follows [Semantic Versioning](https://semver.org/). A major release comes at most once in 12 months.

| What | Shortest time between the first warning and removal |
|---|---|
| Functions, routes, config keys, commands, flags, JSON fields | 2 minor releases **and** 6 months; removal only in a major |
| Formats of jobs, sessions and tables | one full major **and** 12 months, in which the old format is still read |
| Experimental parts | no warning; a changelog entry |

A warning names the old form, the new form, the version and the date of removal, and the way to change it.
`kardio check` prints it with exit code 0. A removed form is an error with exit code 1 and a patch.
Deprecation warnings and removed-form errors are implemented by `kardio check`.

## What is public

| Part | Kept | Not kept |
|---|---|---|
| Documented functions and types | names, types and order of parameters, `needs`, `fails` | names of parameters; anything undocumented |
| Routes and app layout | the old form works or gets a patch | how they are parsed |
| Commands and flags | names, meaning, exit codes | text for people, colors, the layout of `--help` |
| JSON output | fields within one `schema_version` | no new fields: **ignore fields that you do not know** |
| Diagnostic codes | the meaning; a code is never reused | wording, the number of findings |
| `kardio.toml` | documented keys, and defaults of your version | security defaults |
| Your files made by `kardio gen` | never overwritten without `--force` | the same output from a newer generator |
| `app/generated/` | can always be made again | its content; do not edit or import it |
| Tables of the framework | migrations forward, your data | columns; do not query them |
| Jobs, sessions, cookies | the previous format is read | their content |
| Blood and databases | the versions named in the release | older ones |

Many of these parts do not exist yet; the [status page](https://dzmitrys-dev.github.io/kardio/docs/status/)
says what works.

A part whose documentation starts with the word "Experimental" can change in any release. Today no part is
marked so. Within two minor releases it becomes stable, changes
or leaves. A stable part does not expose an experimental one.

## Support

One person maintains Kardio, with AI agents.

- Fixes go to the newest release. After 1.0, the previous major also gets security fixes for 6 months.
- There is no long-term support version and no promise about fix times.
- The goal is to answer a [security report](SECURITY.md) within 14 days.
- No commit and no answer for 90 days means: treat the project as unmaintained. If the
  maintainer ends it on purpose, the README will say so and the repository will be archived.

## When 1.0 comes

All of these, not a date:

- Blood is 1.0 or gives a written compatibility promise.
- CI fails when a public signature changes without a line in the upgrade guide, and tests pin the documented
  behavior.
- Two minor releases in a row, over at least 90 days, break nothing stable.
- Phases 2, 3, 5, 6 and 7 of the [roadmap](ROADMAP.md) are done, and each other part is marked stable or
  experimental.
- Three apps of other people run in production for three months.
- CI upgrades apps made by the last three minor releases with the documented steps only.
- An upgrade and a rollback are tested with waiting jobs and live sessions.
- The load and failure tests of Phase 7.1 pass on the release candidate, and their results are public.

An outside security review is not on this list, so 1.0 will not mean that Kardio was audited.

## Is a break worth it?

A break needs four yes answers. They stand under "Decision" in the upgrade guide. A break that Blood forces
needs only the last two.

1. It fixes a security, correctness or data problem, or removes a frequent mistake or a confusing
   name.
2. An addition does not solve it.
3. A tool can change the code, or a person can do it in ten minutes.
4. It was tried on the example apps, and on public code that uses the part if a search finds any.

After 1.0, a major release has at most five breaks that need manual work.
