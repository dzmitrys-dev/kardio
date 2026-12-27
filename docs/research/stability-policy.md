# Stability policy

Research note, 2026-12-27. **[I]** marks inference or a proposal. The table of breaking changes was compiled
with Blood 0.0.24. The policy that follows from this note is in [STABILITY.md](../../STABILITY.md).
The owner approved its periods, immutable releases and signed tags on 2026-12-27.

## Short answer

- Stay on 0.x while Blood breaks between releases. Publish tiers and a deprecation procedure now. **[I]**
- Count calendar time as well as releases. The [six newest Blood releases](https://github.com/anomalyco/blood/releases) are dated 22 to 26 December. **[I]**
- After 1.0, remove things only in a major release, after two minor releases and six months of warnings. **[I]**
- Add one key, `[app] defaults = "0.4"`, for new defaults. **[I]**
- Promise no LTS. **[I]**

## What others do

| Project | Rule |
|---|---|
| [Rails](https://guides.rubyonrails.org/maintenance_policy.html) | Minor releases may break, with a notice in the previous release. Bug fixes one year, security two. |
| Django | Deprecated APIs stay for [at least two feature releases](https://docs.djangoproject.com/en/stable/misc/api-stability/). From 2028, [yearly releases, three years of security fixes, no separate LTS](https://docs.djangoproject.com/en/dev/internals/release-process/). |
| [Laravel](https://laravel.com/docs/12.x/releases) | Yearly majors that should take a day or less. Named arguments are not covered. |
| [Elixir](https://elixir.hexdocs.pm/compatibility-and-deprecations.html) | Soft deprecation in docs, then warnings once the replacement has existed for three minor versions. Removal only in a major. |
| [Phoenix](https://raw.githubusercontent.com/phoenixframework/phoenix/main/SECURITY.md) | Bug fixes for the newest minor, security for four. |
| [Go](https://go.dev/doc/go1compat) | Source compatibility, except security, bugs and unspecified behaviour. |
| Rust | Opt-in [editions](https://doc.rust-lang.org/edition-guide/editions/index.html) that interoperate. Minor breakage must be [fixable locally](https://rust-lang.github.io/rfcs/1105-api-evolution.html). |
| [Angular](https://angular.dev/reference/releases) | Deprecated APIs stay at least one major. [`ng update`](https://angular.dev/cli/update) runs migrations. |
| [React](https://react.dev/community/versioning-policy) | New development warnings are not breaking. Canary and experimental are separate channels. |
| [Next.js](https://nextjs.org/support-policy) | Each major is supported for two years. |
| [Symfony](https://symfony.com/doc/current/contributing/community/releases.html) | A major equals the last minor minus deprecated code. LTS: three years of bug fixes, four of security. |
| [Spring Boot](https://github.com/spring-projects/spring-boot/wiki/Supported-Versions) | Minors at least 12 months, majors at least three years. A [migrator](https://docs.spring.io/spring-boot/upgrading.html) reports renamed settings. |
| .NET | Separates [behaviour, binary and source breaks](https://learn.microsoft.com/en-us/dotnet/core/compatibility/categories). [LTS three years, STS two](https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core). |
| [Kubernetes](https://kubernetes.io/docs/reference/using-api/deprecation-policy/) | Stable CLI elements work for 12 months or two releases after deprecation, whichever is longer. Alpha has no notice. |
| [Stripe](https://docs.stripe.com/api/versioning) | Clients pin a version. Monthly releases do not break; two majors a year may. |
| Ember | [Majors only remove deprecated features](https://emberjs.com/releases/). Deprecations are first ["available", then "enabled"](https://rfcs.emberjs.com/id/0649-deprecation-staging). |

**Evidence that promises fail by accident:**
- Rust: [172 of the top 1,000 crates](https://predr.ag/blog/semver-violations-are-common-better-tooling-is-the-answer/) had a release that violated SemVer. The author blames missing tools, not maintainers.
- npm: breaking changes hit [about 12% of dependent packages](https://arxiv.org/abs/2301.04563) on non-major updates.
- Maven: 83.4% of upgrades complied, and [7.9% of clients](https://arxiv.org/abs/2110.07889) were affected.
- [Hyrum's law](https://www.hyrumslaw.com/): with enough users, every observable behaviour is depended on.

## 1. Public API

### What breaks callers in Blood

Each row is a small library and an app that calls it, compiled with `blood check` 0.0.24.

| Change in the library | Breaks the caller? | Error |
|---|---|---|
| Add an error to `fails` | Yes, unless the caller catches everything with `_` | `unhandled_failure` |
| Remove an error from `fails` | Yes, if the caller catches it by name | `unreachable_catch_arm` |
| Add a service to `needs` | Yes, unless the caller already has it | `service_wiring` |
| Remove a service from `needs` | No | |
| Add a struct field | In a literal: yes without a default, no with one. A pattern without `..` still compiles | `missing_struct_field` |
| Add an enum variant | Yes, for a `match` without `_` | `non_exhaustive_match` |
| Add a trait method | Yes for implementers, no with a default body | `type_mismatch` |
| Add a service operation | Yes for custom layers, no with a default body | `layer_service_mismatch` |
| Add a last parameter with a default | Calls: no. The function used as a value: yes | `argument_arity_mismatch` |
| Rename a parameter | No | |

A new host capability can also change the user's
[`caps` and `grants`](https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/docs/guide/packages.md).
A [label never names a parameter](https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/docs/guide/language.md), so parameter names are free to change. Fields of an options struct are API. **[I]**

**Design rules that follow [I]:**
- Give each service one error struct with a stable `code` field. A new failure is then a new code, not a new type.
- Put optional settings in an options struct with defaults.
- Keep fields `priv` unless users must build the value.
- Write `pub` on every export. Blood plans to make unmarked items private.

### What Blood lacks

- No `@deprecated` attribute: the compiler answers `not_built_yet`. No edition appears in the documentation.
- The packages guide describes tags, branches and commits, but no version ranges and no conflict rule. There is no central registry.
- Public names must be unique across packages, so two versions of `linq` in one app probably cannot coexist. **[I]**
- `.Blood` dependencies are fetched at the user's compiler version. `linq` exposes `sql.Error` and `sql.Db`, so a break in `pkg/sql` is a break in `linq`. **[I]**
- [`blood rewrite RULES.blood`](https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/docs/guide/upgrading.md)
  works for a Git package. Tested with linq v0.1.0: see [upgrades and releases](upgrades-and-releases.md).

### Surfaces and promises after 1.0 [I]

| Surface | Promised | Not promised |
|---|---|---|
| Documented `pub` functions and types | Source compatibility within a major, including `needs` and `fails` | Undocumented items, generated names, speed |
| Route grammar and app layout | Old form works or gets a patch | Internal parsing |
| CLI commands and flags | Names and meaning | Human text, colours, `--help` layout |
| Exit codes 0 to 3 | Fixed meaning | Which finding comes first |
| JSON output | Fields are not removed or retyped within a `schema_version` | Absence of new fields, message text |
| Diagnostic codes | A code keeps its meaning and is never reused | Wording, number of findings; new checks start as warnings |
| `kardio.toml` keys | Old key works through the deprecation period | Undocumented keys |
| Default values | Fixed for a given `defaults` version | Security defaults |
| User-owned generated files | Never overwritten without `--force` | Same output from a newer generator |
| `app/generated/` | Can always be regenerated | Content; do not edit or import |
| Framework tables | Forward migrations; data kept | Direct SQL access, column layout |
| Job payloads | New code reads payloads of the previous major | Old code reading new payloads after a major |
| Sessions and cookies | Minor upgrades keep users logged in | Cookie content; security fixes may log users out |
| HTTP behaviour | Status for each error type, problem code, health paths | Header order, error text, exact limits |
| Minimum Blood version | Named in each release; raised only in a minor | Support for older Blood versions |
| Databases | Listed versions tested in CI | Others; dropping a version its vendor ended needs a minor |

For jobs and sessions, follow the Kubernetes storage rule: ship a release that reads both formats before one that writes the new format. Rollback then works.

For `linq`, documented result order, NULL handling, ties and error cases are API. Exact SQL text is not. **[I]**

**Fix now [I]:**
- Tell JSON consumers to ignore unknown fields. Keep the strict schema for Kardio's own tests and publish an open one.
- Give each schema version its own URL. Today `$id` points at `main`.

## 2. Tiers [I]

| Tier | Promise | Where the user sees it |
|---|---|---|
| Experimental | May change in any release, with a changelog entry | Docs badge, `experimental` in `kardio map --json`, one note in `kardio check` |
| Stable | Full policy | No mark |
| Deprecated | Works until the named version and date | Warning with a patch, docs badge, changelog |
| Internal | None | `priv`, `app/generated/`, or undocumented |

- A stable function must not expose an experimental type.
- Decide on each experimental feature within two minor releases: promote, change or remove. Symfony allows [one](https://symfony.com/doc/current/contributing/code/experimental.html).
- Do not deprecate something in favour of a less stable replacement. Kubernetes has the same rule.
- `linq` has no CLI. It shows tiers in docs, doc comments and the changelog only.

## 3. Deprecation procedure

Steps **[I]**:

1. Ship the replacement.
2. Mark the old form in docs and changelog, with no warning.
3. Warn in the next minor release, exit code 0.
4. Remove, and keep an error with a patch for one more major.

| Surface | Minimum time with a warning, after 1.0 [I] |
|---|---|
| Functions, config keys, CLI, JSON, routes | 2 minor releases **and** 6 months, then the next major |
| Job, session and table formats | One full major **and** 12 months of reading the old format |
| Experimental | None; changelog entry required |

**A warning must contain:** the old name, the replacement, the version that deprecated it, the earliest removal version and date, the file and line, a patch or link, and a stable code. Django puts the [removal version in the warning class](https://docs.djangoproject.com/en/dev/internals/contributing/writing-code/submitting-patches/).

The registry planned in 02-19 has `deprecated_since` and `removed_in`. Add `deprecated_on` and `remove_not_before` dates. **[I]**

**Exceptions [I]:**
- **Security:** break at once if needed. Publish an advisory and the shortest safe path.
- **Blood break:** follow Blood in a minor release. Hide the change behind Kardio's own API where possible. Label it "caused by Blood".
- **Bug fix:** allowed in a patch if the documentation described the correct behaviour. Otherwise treat it as a change.
- **Accidental break:** restore the old behaviour in a new release. [SemVer](https://semver.org/) forbids changing a published version.

## 4. Releases and support

What one maintainer can honestly promise **[I]**:

| Topic | Promise |
|---|---|
| Cadence | None. Patches when needed, minors when ready, majors at most once in 12 months. |
| Before 1.0 | Only the newest release gets fixes. |
| After 1.0 | The newest minor gets all fixes. The previous major gets security fixes for 6 months. |
| Backports | Security and data loss only. |
| LTS | None. Reconsider with a second maintainer who can release. |
| Blood versions | The one named in the release. |
| Security reports | A goal of a reply within 14 days, not a guarantee. |

Do not promise fix times, long support, or support for several Blood versions.

**Bus factor [I].** Publish a statement like this:

> One person maintains this project with AI agents. If there is no commit or reply for 90 days, treat it as unmaintained. If it ends, the README will say so, a last release will list known problems, and the repository will be archived.

GitHub recommends [updating the README before archiving](https://docs.github.com/en/repositories/archiving-a-github-repository/archiving-repositories).

## 5. Before 1.0, and when 1.0 comes

SemVer lets [anything change in 0.y.z](https://semver.org/). [Cargo](https://doc.rust-lang.org/cargo/reference/semver.html) is stricter: it treats a new `y` as major. Use the Cargo reading. **[I]**

| Level | Starts when | Rules [I] |
|---|---|---|
| 0 | Now | Break freely in 0.y, never in 0.y.z. Each break needs a changelog entry and a patch or a written step. |
| 1 | An outside app is known to run in production, **or** three outside repositories depend on the project | Warn for one minor release and 30 days. Tiers apply. At most three manual steps per minor. |
| 2 | 1.0 | Full policy. |

**Conditions for both 1.0 releases [I]:**
- Blood is 1.0, or has published a written compatibility promise. Blood promises [none before 1.0](https://raw.githubusercontent.com/anomalyco/blood/v0.0.24/README.md), so an earlier 1.0 here would promise source stability that Blood can break.
- CI compares public signatures with the last release and fails on an unapproved change.
- Two minor releases in a row, over at least 90 days, with no break in a stable surface.

**Kardio also needs:**
- Phases 2, 3, 5, 6 and 7 finished; every other feature marked experimental or stable.
- Three outside apps in production for three months.
- Apps generated by the last three minors upgrade in CI using only documented steps.
- A tested upgrade with waiting jobs and live sessions, and a tested rollback.

**linq also needs:**
- The four known defects fixed.
- Tests on a live PostgreSQL server.
- Two outside users, or one plus Kardio Phase 4.

SemVer says software used in production [should probably already be 1.0.0](https://semver.org/). If Blood stays at 0.x for long, say this openly and keep Level 1. **[I]**

## 6. New defaults without breaking

| Mechanism | How it works | Fit [I] |
|---|---|---|
| Rails [`load_defaults`](https://guides.rubyonrails.org/configuring.html) | The app names a version and gets its defaults. A [generated file](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html) enables new ones one by one. | Best fit |
| Go [`GODEBUG`](https://go.dev/doc/godebug) | Defaults follow the version in `go.mod`. Settings stay at least two years. Security changes apply to all versions. | Take the security and time rules |
| Rust editions | Opt-in syntax changes per crate | No. Blood has no editions, and Kardio wants one style |

Proposal **[I]**:

```toml
[app]
defaults = "0.4"   # behaviour defaults of this Kardio version
```

- `kardio new` writes the current version. An upgrade never changes it.
- If it is missing, use the oldest supported set and warn.
- An ordinary config key overrides one default, so no second flag system is needed.
- `kardio check` lists defaults that differ from the newest set, with a patch.
- It changes behaviour only, never syntax or types.
- Security fixes ignore it, and the release notes say so.
- Keep each set for 12 months after its replacement. Drop it only in a major.

`linq` is a library and has no config. A changed behaviour gets a new function name or an option with the old default. **[I]**

## 7. Is a break worth it?

Break only if all answers are yes **[I]**:

1. Does it fix a security, correctness or data problem, or remove a frequent mistake?
2. Did an additive solution fail, and is the reason written down?
3. Is there a patch, or a manual step under ten minutes?
4. Was it tried on the example apps and on public code that uses the feature?

**Budget per major [I]:** at most five breaks that need manual work. The reference app upgrades in under an hour. Ship no new features in the release that removes old ones, as Ember does.

**Record [I]:** one ADR per break with the problem, alternatives, evidence of use, migration, and removal version and date. Leave it open for 14 days once there are outside users.

**Evidence without telemetry [I]:** GitHub code search, issues, example apps, and a small list of public apps rebuilt before each release. [Crater](https://github.com/rust-lang/crater) does this for Rust. Finding no use is weak evidence, because private apps are invisible.

**Version numbers.** Critics say a major number shows only that [a break was intended](https://hynek.me/articles/semver-will-not-save-you/), not its impact. [EffVer](https://jacobtomlinson.dev/effver/) encodes upgrade effort instead. Keep SemVer, and start each release note with "Upgrade effort: none, minutes or hours". **[I]**

## 8. What small projects typically miss [I]

- A list of what is **not** public.
- Data that outlives a deploy: jobs, sessions, tables.
- Rollback, not only upgrade.
- Warnings that name a version but no date.
- Effect rows and capabilities as part of the signature.
- Dependency types that leak into the public API.
- Tests that upgrade an old generated app.
- JSON schemas that forbid new fields.
- New lint errors that break a user's CI.
- Old documentation for old versions.
- An end-of-support statement.
- Experimental features that never leave that state.

## First steps [I]

1. Done: the Blood cases above are compiled.
2. Resolve the D-32 wording: deprecated means warning, removed means error.
3. Open the JSON schemas and give them versioned URLs.
4. Add dates to the deprecation registry before plan 02-19 runs.
5. Add a signature snapshot to both CI pipelines.
6. Add `defaults` before the first release with an HTTP server.
7. Publish a one-page `STABILITY.md` in both repositories.

## Not verified

- How Blood handles two versions of one package, or a dependency that pins another toolchain.
- Stripe's own list of compatible changes was not found on the pages read.
- Most policy pages were read through a summarising tool. Check exact wording before quoting.
- All times, budgets and thresholds marked **[I]** are proposals, not measured values.
