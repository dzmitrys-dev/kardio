# Upgrades, breaking changes and releases

Research note, 2026-12-27. Blood 0.0.24. Scope: Kardio and linq. The rules that came out of it are in
[STABILITY.md](../../STABILITY.md), the [upgrade guides](../upgrade/README.md) and the skill `release-and-break`.

**[M]** means compiled or run on 2026-12-27. **[T]** means read in the Blood 0.0.24 toolchain files or source. **[I]** means our inference. Other facts have a link.

Decided elsewhere and not repeated here: SemVer, the three policy levels, `[app] defaults = "x.y"` in `kardio.toml`, and `STABILITY.md`.

## Summary

1. Write one guide per breaking version in `docs/upgrade/`. People and agents read the same text.
2. Name the exact symbol and the exact fix. This is the best supported way to help an agent.
3. Mark every silent change. It compiles and then behaves differently.
4. Stamp the Kardio version into generated apps before the first release. It cannot be added to old apps later.
5. Ship a `blood rewrite` rules file with linq. It must run **before** the dependency is updated.
6. Compare the public API with the last tag in CI. Fail on a break that no guide names.
7. Edit `CHANGELOG.md` by hand. A tag creates a draft release, and the owner publishes it.

## What the evidence says

| Finding | Source |
|---|---|
| In 26 cases, agents fixed 27% without notes, 62% with a changelog and 92% with structured records. | [Break to Adapt, FSE 2026](https://nesa.zju.edu.cn/download/auto_20260423_yifan-2026fse.pdf) |
| In 22 migrations, one model passed validation in 98.2% of runs, but only 64.5% were correct. | [arXiv 2612.38056](https://arxiv.org/abs/2612.38056) |
| In the same study, 47.6% of failed runs involved a change or adaptation that was not explicitly documented. | same |
| The best agent solved 104 of 203 upgrade tasks. Incomplete migration was the main failure. | [DepBench](https://arxiv.org/html/2608.30300v1) |
| An API diff alone raised build success from 23% to 25%. | [Byam](https://arxiv.org/html/2505.07522v3) |
| In npm, 21.9% of breaks that hit clients were undocumented. 87.5% came in minor or patch releases. | [arXiv 2301.04563](https://arxiv.org/html/2301.04563) |
| Regression tests cannot detect 19% of documented breaks. | [arXiv 2408.14431](https://arxiv.org/abs/2408.14431) |

An API diff is therefore a check for us, not a guide for users [I]. The guide needs the affected name, the change and the adaptation.

## 1. The migration guide

**Place.** `docs/upgrade/<version>.md` in each repository, for example `docs/upgrade/0.2.md`. The site build copies it. The Blood package cache holds the docs of a dependency [T], so linq guides reach the user's machine.

**Rules**

- One guide covers one step, such as 0.1 to 0.2. A user who skips versions reads the guides in order.
- Each break has an id: `<project>-<version>-<slug> (hyphens only)`. It is also the page anchor. Never rename or reuse it.
- Order entries by impact, as [Laravel](https://laravel.com/docs/12.x/upgrade) does. Put silent changes first inside each group.
- State a time only after measuring it on an example app, and name that app. Otherwise leave it out.
- Agent steps are visible steps in "Order of work". No comments or hidden text for agents.
- Compile the "after" sample. Mark the "before" sample with the existing `<!-- not compiled: ... -->` line.

### Template

````markdown
# Upgrade <project> from <old> to <new>

Needs Blood <version>. Breaks: <n>, of which <n> are silent.
Tested on: <example app and commit>. Time: <measured, or remove this>.

| Id | Affects you if | Impact | Silent | Fix |
|---|---|---|---|---|
| [<id>](#<id>) | <exact call, flag, key or file> | high / medium / low | yes / no | automatic / partly / manual |

## Order of work

1. Commit your work. Run your tests on the old version and keep the result.
2. Preview the automatic changes: <command>. Read the diff, then apply it.
3. Update the version: <command>.
4. Search for each id in the table. Fix each hit, including wrappers and tests.
5. Run <checks>. Then do the "Verify" step of each silent change.
6. To go back: <command>. State what cannot be undone.

## <id>

**Changed:** <one sentence with the exact name>
**Kind:** removed / renamed / signature / default / behavior / config / output
**Search:** `<rg pattern>`. Not found by it: <aliases, wrappers>
**Before (<old>)** <sample and its result>
**After (<new>)** <sample and its result>
**Keep the old behavior:** <code, or "not possible">
**Verify:** <command or test, and what to see>
**Why:** <one sentence and a link>
````

### Filled entry (illustration)

linq 0.1.0 always adds `NULLS LAST` in `desc()` and lists this as a defect. The 0.2.0 behavior is **not decided**. This entry assumes `NULLS FIRST`.

````markdown
## linq-0-2-desc-nulls

**Changed:** `linq.sql.desc(col)` now writes `NULLS FIRST`. It wrote `NULLS LAST`.
**Kind:** behavior. **Silent:** yes, the code compiles. **Impact:** high if the column can be NULL.
**Fix:** manual. The rules file reports each call.

**Search:** `rg -n 'linq\.sql\.desc\(' -g '*.blood'`. Not found by it: your own functions
that return the result of `desc`. Check their callers too.

**Before (0.1.0)**

<!-- not compiled: shows the result of 0.1.0 -->
```blood
linq.sql.from<User>().order_by(linq.sql.desc(User.c().age))
// ORDER BY "age" DESC NULLS LAST
```

**After (0.2.0)**

```blood
linq.sql.from<User>().order_by(linq.sql.desc(User.c().age))
// ORDER BY "age" DESC NULLS FIRST
```

**Keep the old behavior:** `linq.sql.order(User.c().age, sql.Dir.Desc, sql.Nulls.Last)`

**Verify:** build the query and read its SQL. Then test with one row where `age` is NULL.
With `limit`, the page can hold different rows.

**Why:** PostgreSQL skipped an ordinary index for this order.
````

The best first Kardio entry is `kardio::route::legacy_signature`. `kardio check` already reports it with a verified patch.

## 2. Upgrade path

### `kardio upgrade`

Status: proposal. The planned deprecation registry should be its data source.

| Command | Effect |
|---|---|
| `kardio upgrade [--to V] [--json]` | Prints a plan and writes nothing |
| `kardio upgrade --apply` | Applies one step. Needs a clean git tree, or `--allow-dirty` |
| `kardio upgrade --verify` | Runs check, lint and test, and lists manual entries still found |

[Angular](https://angular.dev/cli/update) and `blood rewrite` [T] also refuse a dirty tree by default. Proposed exit codes: 0 done or nothing to do, 1 work remains, 2 wrong usage or dirty tree.

The JSON plan needs `from`, `to`, `next` and `steps`. Each step has `id`, `kind`, `silent`, `fix`, `files`, `guide` and `patch`. Put it in `schemas/upgrade.schema.json`.

**Order of one step**

1. Read the version stamp. If it is missing, stop and ask for `--from`.
2. Choose the next step: one minor before 1.0, one major after it. [Django](https://docs.djangoproject.com/en/dev/howto/upgrade-version/) and [Rails](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html) also advise single steps.
3. Run the Blood rules while the old names still resolve.
4. Change dependencies and `kardio.toml`. Edit text in place, so comments stay.
5. Update generated files (table below).
6. Leave `[app] defaults` unchanged. Report which behavior changes when the user raises it.
7. Mark what needs a person. [Next.js](https://nextjs.org/docs/app/guides/upgrading/codemods) leaves an error comment, and the build fails until it is resolved.
8. Verify, write the new stamp, and stop. The user commits and starts the next step.

| Generated file | Action |
|---|---|
| Hash matches the manifest | Replace it |
| User edited it, template unchanged | Keep it |
| User edited it, template changed | Three-way merge. Conflicts stay as git markers |
| User deleted it | Do not restore it. Report it |

**Gap to close now.** `.kardio/generated.json` holds only paths and hashes. A three-way merge also needs the original text. Add two things before the first release:

- `kardio_version` in `.kardio/generated.json` and a version line in `SKILLS.md`.
- A way to get the old text back. Prefer embedding the templates of each supported release in the CLI [I]. A stored copy in every app is simpler but adds files.

[ember-cli-update](https://github.com/ember-cli/ember-cli-update) applies the diff between two template versions. [PhoenixDiff](https://phoenixdiff.org/) shows such a diff on a site. Kardio can publish the diff of two `kardio new` outputs with each release.

### linq, without a CLI

Ship three files at the tag: the guide, `upgrade/to-0.2.0.blood`, and the updated skill.

Facts about `blood rewrite RULES.blood --from 0.1.0`:

- It works for a third-party Git package with `origin: .Git` [M].
- `.Rename` of a function gives a correct diff. `.Note` reports file and line [M].
- A method renamed on a type is only reported, because dot calls are not resolved [M]. Most of linq is method chains, so many breaks need manual work [I].
- It previews by default. `--apply` writes [M]. It needs Linux or macOS [T].
- After the dependency is updated, the old name fails with `unbound_name` [M].
- A rules file in the root of the app is loaded as source, and `blood check` rejects it [M].

This creates a trap. The rules ship with the new version, but must run before the update. So attach the rules file to the GitHub Release. The guide tells the user to save it outside the app:

1. Download the file to a temporary directory and read it.
2. Preview: `blood rewrite <temp>/to-0.2.0.blood --from 0.1.0`.
3. Run it again with `--apply`.
4. Update linq, then run `blood check`. The code may not compile between steps 3 and 4.

```blood
Migration {
    rules: [
        .Note {
            symbol: "linq.sql.desc"
            message: "linq-0-2-desc-nulls: NULL order changed. See docs/upgrade/0.2.md"
            origin: .Git
        }
    ]
}
```

linq sets `src: "src"`, so `upgrade/` is outside its sources. Kardio sets no `src`. Embed its rules in the CLI instead [I].

**Deprecation.** Blood has no `@deprecated` attribute [M]. For linq, keep the old function, write "Deprecated since" in its doc comment, and add a `.Note` rule. For Kardio, use a `kardio::deprecation::<slug>` warning.

## 3. How an agent finds the right guide

[Next.js](https://nextjs.org/docs/app/guides/ai-agents) puts versioned docs in the package and points to them from `AGENTS.md`. Its [own evals](https://nextjs.org/evals/agents-md) show gains for weaker models and none for the best ones. This is a vendor test.

| Entry point | Change |
|---|---|
| `SKILLS.md` in an app | First line: "Generated by Kardio X for Blood Y." Add the upgrade command and guide URL |
| `skills/linq/SKILL.md` | It has a version line. Add: "Another version in `package.lock`? Read the docs at that tag" |
| `llms.txt` | "Upgrade" section with one link per guide. Take the version from `package.blood`; linq hard-codes it |
| Error codes | A page per code, at a URL derived from the code. Put the URL in the hint text |
| Schema links | Point to a tag, not to `blob/main` |
| Changelog | Each break links to its id |

The strict JSON schemas do not allow a new field without `schema_version: "2"`. A derived URL avoids that bump.

Keep the skill short and link to the guide. Copies of migration text go stale. [Laravel Boost](https://raw.githubusercontent.com/laravel/boost/ab0aa26e0c2a134b67867eb8191d022509b1074d/src/Mcp/Prompts/UpgradeLaravelv13/upgrade-laravel-v13.blade.php) keeps a second copy of its guide.

## 4. Changelog and release

**Format.** Use [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) in both projects. linq already does. Kardio should replace "Works" and "Not yet" at its first tag, since `status.ts` holds that state. Take one rule from [Common Changelog](https://common-changelog.org/): breaks come first, with a `**Breaking:**` prefix.

```markdown
- **Breaking:** `linq.sql.desc()` puts NULL first. Queries compile but can return
  another order. [linq-0-2-desc-nulls](docs/upgrade/0.2.md#linq-0-2-desc-nulls)
```

**Method.** Edit `Unreleased` directly.

| Option | Decision |
|---|---|
| Direct edit | Yes. `check-presentation.mjs` already asks for an entry |
| Fragments ([towncrier](https://raw.githubusercontent.com/twisted/towncrier/trunk/README.rst), [changesets](https://github.com/changesets/changesets)) | Later, if parallel agents often conflict in this file |
| [release-please](https://github.com/googleapis/release-please) | No. It writes from commit messages, and our text is for users |

**Automation.** A pushed `v*` tag starts `release.yml`:

1. Check that the tag, `package.blood` and the top changelog heading agree.
2. Run all `verify` commands with read-only permissions.
3. In a separate job with `contents: write`, take the changelog section as notes.
4. Create a draft with [`gh release create --verify-tag --draft --notes-file`](https://cli.github.com/manual/gh_release_create) and attach the files.
5. The owner reads and publishes it.

**Site.** Build the changelog page from `CHANGELOG.md`. Link the Atom feed of GitHub Releases. Add [`@astrojs/rss`](https://docs.astro.build/en/recipes/rss/) only if the site gets its own news.

**Trust**

| Feature | Decision |
|---|---|
| [Immutable releases](https://docs.github.com/en/code-security/supply-chain-security/understanding-your-software-supply-chain/immutable-releases) | Turn on now. Tag and files are locked. Notes stay editable. Covers future releases only |
| [Signed tags](https://docs.github.com/en/authentication/managing-commit-signature-verification/signing-tags) | Yes. An SSH key is enough |
| [Attestations](https://docs.github.com/en/actions/concepts/security/artifact-attestations) | For the Kardio binary when it ships. Free plans have them for public repositories. Not needed for linq source |

**A bad release.** Blood has no central registry, and we found no yank command [T]. SemVer says that [released contents must not change](https://semver.org/). Blood refuses a moved tag when its hash differs from the lock file [T].

1. Never move or delete the tag.
2. Release a fix with a new number.
3. Mark the old heading `[YANKED]` and give the reason.
4. Put a warning at the top of the old release notes.
5. Check that install commands name the fixed version.

**Announcement.** The release notes are the announcement. The owner writes any posts. The release checklist is steps 5 and 6 of the skill below.

## 5. Machine checks

Cost is relative setup and upkeep, not measured time.

| Check | Fails when | Cost | linq | Kardio |
|---|---|---|---|---|
| Versions agree | Tag, manifest, changelog, skill or install text differ | small | now | now |
| API snapshot | A removed or changed symbol is not declared | medium | now | first tag |
| Output snapshot | SQL text, CLI output or exit code changes undeclared | small | now, extend SQL tests | first tag |
| Schema fixtures | Saved JSON of an old release fails its schema version | small | not needed | first tag |
| Guide samples | An "after" sample does not compile | small | first break | first break |
| Upgrade test | An app from the last release fails after the upgrade | large | examples, next release | second release |
| Downstream | An example app fails | small | now | now, `site/demo/shop` |
| linq main in Kardio | The scheduled build fails | medium | not needed | when Kardio uses linq |
| Old docs | A supported version has no docs | large | tag links now, site at 1.0 | tag links at first tag, site at 1.0 |
| Agent test of a guide | A fresh agent misses a break | medium, by hand | each breaking release | each breaking release |

**API snapshot**

- `blood map --sig --json src` lists name, kind, visibility, file and signature, with `needs` and `fails` [M].
- linq has 525 public symbols. Kardio has 468, of which 415 are in `kardio.cli` [M].
- For a struct or enum, the signature is only the header. `blood show NAME` prints the full source [M]. Use it for everything that is not a function.
- Keep the sorted result in `api/public.txt`. Leave out line numbers, caller counts and test files.
- Compare with the last tag, not with the previous commit.
- Exclude `kardio.cli`. Its contract is commands, flags, output, codes and schemas.
- Every removed or changed name must appear in the next guide. A compatible change needs a commit line: `Api-Change: compatible - <name> - <reason>`.

This copies a working model. Blood ships `UPGRADE.md`, `api-diff.txt` and a rules file per release [M]. Its CI has a strict mode that fails when a breaking symbol is missing from the upgrade notes [T]. [API Extractor](https://api-extractor.com/pages/overview/demo_api_report/) also commits a report and fails CI when it is stale.

**What breaks in Blood 0.0.24 [M]**

| Change | Break? |
|---|---|
| Add to `fails` | Yes, except for callers with a catch-all `_` |
| Remove from `fails` | Yes, for callers that catch it (`unreachable_catch_arm`) |
| Add to `needs` | Yes, unless the caller already has it |
| Remove from `needs` | No |
| Struct field without a default | Yes, for literals. Destructuring is fine |
| Struct field with a default | No |
| New enum variant | Yes, for an exhaustive match |
| Required trait method or service operation | Yes, for implementers |
| The same with a default body | No |
| New last parameter with a default | Calls are fine. Function values break |
| Rename a parameter | No |

**Schemas.** Save real `--json` outputs of each release as fixtures. Validate them against the schema with the same `schema_version`. This needs no compatibility tool.

**Upgrade test.** Keep two apps per release: one untouched from `kardio new`, one with typical user edits. CI upgrades both and runs check, lint and test. It then compares the untouched app with a new one. Create the first fixtures at the first tag.

## 6. What was adopted

The drafts of the skill, of the guide template and of the lines for `AGENTS.md` became files; read them there.
Three things differ from this note:

- Ids use hyphens only, `linq-0-2-desc-nulls`, so that the id is also the link on GitHub and on the site.
- Every changed name goes into the guide, also a compatible one, instead of an `Api-Change:` line in a commit.
- The API check is a script of linq, `scripts/api-snapshot.mjs`. Kardio gets one at its first release.

## 7. What such projects usually miss

This list is inference from the sources and the two repositories.

1. Silent changes: defaults, order, NULL handling, rounding.
2. Bug fixes that users depend on. The planned `count()` fix in linq changes results.
3. CLI output, exit codes, config keys and generated files as public API.
4. The version stamp in generated apps.
5. Users who skip versions.
6. Unknown keys. `kardio.toml` ignores them today, so a renamed key fails silently.
7. New capabilities. A dependency that needs `.Net` asks the user for a new permission.
8. The Blood version. A new minimum is a break too.
9. A break in linq becomes a break in Kardio if its types appear in the Kardio API.
10. The way back, above all after a database migration.
11. Security fixes for users who cannot upgrade yet.
12. Old docs, and links that always point to `main`.
13. Old copies of skills in user projects.
14. Wrappers, tests and fixtures, which agents often leave half migrated.
15. Private files in the package. One cached package contained a `.planning/` directory.

## Order of work

| When | Do |
|---|---|
| Now | `kardio_version` stamp, both skill copies, linq API snapshot from `v0.1.0`, version check, immutable releases |
| linq 0.2.0 | First guide, rules file, draft-release workflow, upgrade of the examples |
| First Kardio tag | API, output and schema baselines, fixture apps, changelog format |
| Second Kardio release | `kardio upgrade` with an upgrade test in CI |
| 1.0 | Docs site for each supported major version |

## Not verified

- The author of this report ran no commands. [M] facts come from a separate run on the same day.
- `.Replace` rules on a Git package.
- The exact command that moves an existing dependency to a new tag. Test it before writing the guide.
- The 0.2.0 behavior of `desc()`. The entry is an illustration.
- GitHub does not state on the page which plans have immutable releases. Check the repository settings.
- The Atom feed of GitHub Releases was confirmed only by a third-party page.
- Not read in depth: Stripe upgrade skill, japicmp, Go apidiff, django-upgrade, RailsDiff.
- The agent studies are small or preprints. They cover JavaScript, Java and quantum libraries, not Blood.
- No study measured this guide format. The agent test before each release has to show that it works.
