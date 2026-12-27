# Presenting Kardio and linq

Read on 2026-12-27. Strength labels: **study**, **official**, **example**, **vendor**, **opinion**. **[I]** marks inference. Channels and lists are covered in linq's promotion plan, not here.
The audits describe both repositories before the changes of 27 December 2026. The rules live in the `present-feature` skill.

## Short answer

1. Say what it is, for whom, and what is missing before the first scroll.
2. Show one real example with its real output. Then give the install command.
3. Put proof and limits next to each claim.
4. Lead with features that work today. Keep plans on one status page.
5. Give each real question one page. Expect little search traffic now. **[I]**
6. Fix false or unclear claims before adding new text.

## Findings

### Trust

- In an npm survey of 118 developers, popular packages were seen as well documented. Downloads, stars and README size [correlated most with selection](https://arxiv.org/abs/2204.04562) (**study**, not proof of cause).
- Of 393 READMEs, 97% said what the project is. Only 26% said why, and [21% gave status](https://arxiv.org/html/1802.06997) (**study**, 2018). Clear reasons and honest status can set us apart. **[I]**
- Developers rank security or privacy concerns as the [top reason to reject a technology](https://survey.stackoverflow.co/2025/). Lack of AI is last of the named reasons (**study**, 2025).
- Badges backed by a service that measures something [are the better signals](https://cmustrudel.github.io/projects/badges). Among popular npm packages, too many badges went with lower popularity (**study**, 2018).
- Fake stars help for [less than two months, then become a liability](https://arxiv.org/abs/2412.13459) (**study**).
- Readers judge text by whether they *believe* AI wrote it, [even when they cannot tell](https://arxiv.org/html/2601.15556v1) (**study** of research summaries, not READMEs). Generic text is therefore a risk. **[I]**
- OpenSSF Scorecard says its checks are [heuristics with false positives](https://github.com/ossf/scorecard) (**official**). It also checks for 90 days of age and for contributors from two organizations. Use it as a private to-do list, not a badge. **[I]**

### How other projects do it (examples)

| Project | Worth copying |
|---|---|
| [uv](https://github.com/astral-sh/uv) | Each feature is a command with its output |
| [sqlc](https://github.com/sqlc-dev/sqlc) | Explains itself in three steps |
| [Hono](https://github.com/honojs/hono) | One paragraph, then code |
| [TigerBeetle](https://github.com/tigerbeetle/tigerbeetle) | Very short README: docs, then a runnable start |
| [htmx](https://htmx.org/essays/when-to-use-hypermedia/) | A "not a good fit if" list |
| [SQLite](https://www.sqlite.org/whentouse.html) | Says when to choose something else |
| [Ruff](https://docs.astral.sh/ruff/faq/) | Compares by name and admits gaps |
| [Rails](https://rubyonrails.org/) | Feature, file path, short code, explanation |
| [Phoenix](https://www.phoenixframework.org/) | Code before the feature list |
| [Gleam](https://gleam.run/) | Shows a compiler error as a feature |
| [Drizzle](https://orm.drizzle.team/benchmarks) | Names benchmark hardware, data and versions |
| [Blood](https://github.com/anomalyco/blood) | Pre-alpha warning near the top |

Do not copy FastAPI's "200% to 300%" faster development. Its footnote says this is [an estimate from an internal team](https://github.com/fastapi/fastapi).

### Search and AI assistants

- Google Search [ignores `llms.txt`](https://developers.google.com/search/docs/fundamentals/ai-optimization-guide). It needs no special AI markup or small text pieces (**official**).
- 97% of `llms.txt` files got no request in May 2026. Among named AI bots, [Claude Code was second](https://ahrefs.com/blog/llmstxt-study/) (**vendor**). Keep our generated file, but spend no more time on it. **[I]**
- FAQ and HowTo are not in Google's [current result gallery](https://developers.google.com/search/docs/appearance/structured-data/search-gallery). FAQ results [ended in May 2026](https://www.seroundtable.com/google-drops-faq-rich-results-41298.html).
- A field experiment found that AI Overviews [cut organic clicks by about 38%](https://www.searchenginejournal.com/ai-overviews-cut-organic-clicks-38-field-study-finds/573145/) where they appear (**study**, reported by the press).
- For ChatGPT search, [allow `OAI-SearchBot`](https://developers.openai.com/api/docs/bots). For Perplexity, [allow `PerplexityBot`](https://docs.perplexity.ai/guides/bots). Claude uses [`Claude-SearchBot` and `Claude-User`](https://support.claude.com/en/articles/8896518-does-anthropic-crawl-data-from-the-web-and-how-can-site-owners-block-the-crawler) (all **official**).

### Coding agents

- Models prefer established libraries: [Flask in 88% of web server answers, FastAPI in 9%](https://arxiv.org/html/2503.17181v2) (**study**).
- Agents added a dependency in only [1.3% of 26,760 pull requests](https://arxiv.org/html/2512.11589v2) (**study**). A person will usually choose us first. **[I]**
- For less common libraries, [example code helped models most](https://arxiv.org/abs/2503.15231) (**study**).
- Repository context files did [not generally raise success, and cost rose over 20%](https://arxiv.org/abs/2602.11988) (**study**, revised September 2026).
- Vercel got [100% with a short docs index, against 53% without docs](https://vercel.com/blog/agents-md-outperforms-skills-in-our-agent-evals), on APIs new to the model (**vendor**).
- Together: give agents exact, versioned API examples, not project overviews. **[I]**

## Presenting one feature

Write this card before the commit is finished:

```text
Problem:  one sentence in the user's words
Example:  shortest code that passes blood check
Result:   recorded output
Limit:    what it does not do
Proof:    test or command that shows it
Status:   works / experimental / planned
Question: what a person would type into search
```

| Surface | What goes there | Leave out |
|---|---|---|
| Commit | What changed and why | Marketing |
| Changelog | Effect on the user, any break | Internal refactoring |
| README | One line and a link, if it is a main feature | Full options |
| Docs page | The whole card, options, errors | Plans |
| Site block | Problem, example, result | Anything planned |
| Status data | One line: works or planned | Phase details |
| Release note | Top changes, breaks, known defects | Raw commit list |
| `llms.txt` | Generated from page titles | Hand-written claims |
| Skill file | Correct call, common mistake, check command | History, praise |

**A feature earns the front page only if every answer is yes:**

1. Does it work in the current version?
2. Would a newcomer choose us because of it?
3. Can it be shown in about ten lines with real output?
4. Does a CI test protect the example?
5. Is it stronger than a block already there? The page holds four or five blocks, so one must leave.

**Never on the front page:** phase numbers, internal names, counts of tests or operators, planned features as benefits, or benchmarks without a method.

## Blueprints

| | (a) Library | (b) Framework |
|---|---|---|
| 1 | Name, one sentence, status | Name, one sentence, status |
| 2 | Example with output | One function and the check result |
| 3 | Install | What you can do today, and what you cannot |
| 4 | Main uses, one example each | Quickstart, from nothing to a green check |
| 5 | Known defects and limits | Three or four working features with output |
| 6 | When to use something else | When to use something else |
| 7 | Docs, changelog, license | Status, security, docs, license |

GitHub says a README should hold [only what people need to start and contribute](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-readmes). It also builds an outline by itself, so a manual contents list is optional. Aim for under 150 lines. **[I]**

The site home page follows the same order. It may be interactive, but the text must work without JavaScript.

## SEO rules

1. **Titles:** unique, descriptive, with the brand [at the start or end](https://developers.google.com/search/docs/appearance/title-link). Google sets no length limit.
2. **Descriptions:** one [specific summary per page](https://developers.google.com/search/docs/appearance/snippet). Google often uses page text instead.
3. **Main heading:** include "Blood". It is one of the sources for the search title.
4. **GitHub:** default search reads [only name, description and topics](https://docs.github.com/en/search-github/searching-on-github/searching-for-repositories), not the README.
5. **Subpath:** Google supports [no site name for a subdirectory](https://developers.google.com/search/docs/appearance/site-names), so the name must be in the title. `robots.txt` works [only at the host root](https://developers.google.com/search/docs/crawling-indexing/robots/create-robots-txt). A free `dzmitrys-dev.github.io` repository could hold it and link both projects. **[I]**
6. **Structured data:** `SoftwareSourceCode` is harmless but gives no rich result. The software app result [needs a rating or review](https://developers.google.com/search/docs/appearance/structured-data/software-app). We have none, so skip it.
7. **AI features:** a site must also be [included in Search Console](https://developers.google.com/search/docs/appearance/ai-features). Check that setting.
8. **Links:** connect both sites, both READMEs and related pages with descriptive link text.

**Pages worth writing.** Search volume was not measured.

| Kardio | linq |
|---|---|
| Which Blood web framework to choose | LINQ for Blood |
| `needs` and `fails` in Blood (exists) | GroupBy, Join and Select in Blood |
| Testing Blood without mocks (exists) | `linq`, `pkg/sql` or Spatter |
| One page per `kardio::…` error code | SQLite query example in Blood |
| Kardio for Rails developers (after HTTP works) | Coming from C# (exists) |

Do not target "Rails alternative" until Kardio can serve a page.

## Trust checklist

- [ ] Status is visible before the first scroll
- [ ] Known defects are in the README, with workarounds
- [ ] Every example is checked in CI, and output is recorded
- [ ] CI badge, version and license; no other badges
- [ ] `CHANGELOG.md` and GitHub Releases
- [ ] `SECURITY.md` with a private reporting route
- [ ] Tested platforms only
- [ ] Benchmarks give machine, versions, script and a case we lose
- [ ] A "when to use something else" section
- [ ] The maintainer is named, and AI help is disclosed where it matters

## Audit: Kardio

**Good already:** recorded output, a clear status section, CI that rejects stale recordings, honest security text.

| # | Improvement, by expected effect **[I]** |
|---|---|
| 1 | Remove planned items from the README tagline: "borrowed `view`" and "single compiled binary" |
| 2 | Replace the Rails, Laravel, Phoenix and Loco sentence. It claims results that do not exist |
| 3 | Move layout, batteries, performance and influences to docs. The README is 380 lines, mostly plans |
| 4 | Put a working example first. Today's main README example is target syntax that does not compile |
| 5 | Say that Blood checks `needs` and `fails`, and what Kardio adds |
| 6 | Add "When to use something else". [Plasma](https://github.com/hlix-ai/plasma) and [Heme](https://github.com/carlosxfelipe/heme) describe working HTTP support |
| 7 | Put "Blood" in the main heading, and move tests above the map |
| 8 | Add a changelog, security policy, CI badge and first release |

**Suggested texts**

- **Title:** `Kardio: a web framework for the Blood language` (keep)
- **Meta description:** `Kardio is a pre-alpha web framework for Blood. Create an app, check what each function needs and how it fails, and test it without mocks. No HTTP server yet.`
- **GitHub description:** `Web framework for the Blood language. Every function names what it needs and how it can fail. Pre-alpha: no HTTP server yet.`
- **Topics:** `blood`, `blood-lang`, `web-framework`, `cli`, `code-generator`, `static-analysis`, `effects`, `testing`, `ai-agents`. Drop `wip` and `agent-tools`. Restore `full-stack` when pages work.
- **First README paragraph:**

> Kardio is a web framework for the Blood programming language. Every function names the services it needs and the errors it can return. Blood checks those names. Kardio adds a fixed app layout, code generators, a map of the app, and patches for many contract errors. Today you can create, check and test an app. You cannot serve it yet: the HTTP server is planned.

- **Main heading options:**
  1. `A Blood web framework where every function names what it needs` (recommended)
  2. `Blood web apps with the contract in the signature`
  3. `See what your Blood web app needs and how it can fail`
- **Feature order:** contract check with patch; tests with swapped services; app map; generator preview; JSON for agents; limits.

**Unproved or unclear claims**

| Text | Problem |
|---|---|
| "Nothing else can happen" (docs start page) | False. A broken refinement traps. Write "No other declared error can reach the caller" |
| "You can build and test an app" | `kardio build` is planned. Write "create, check and test" |
| "Every handler, job and model declares…" | Unclear what a model declares |
| "Runs in milliseconds" | No published measurement |
| "Agent-first" | Say what exists: JSON output, schemas and patches |
| `kardio gen scaffold` | Not in the README's own command table |

## Audit: linq

**Good already (site source):** real SQL output, visible defects with workarounds, a C# page and "What it does not do".

| # | Improvement, by expected effect **[I]** |
|---|---|
| 1 | Add the three known defects to the README. Remove "complete" and "feature-complete" |
| 2 | Replace the first two paragraphs, which list operators, with the text below |
| 3 | Remove "Form E/L/Q/S" and phase history. Use `linq`, `linq.iter`, `linq.query`, `linq.sql` |
| 4 | Show the first example with its result, before installation details |
| 5 | Move adapter manifests, SQL rules and benchmark commands to docs |
| 6 | Tell beginners to start with `linq`, and explain why `linq.query` also exists |
| 7 | Add a comparison with `pkg/sql` and [Spatter](https://github.com/rvcas/spatter), including what each does better |
| 8 | Add CI, a changelog, a security policy and a release. The site footer already links to a missing `CHANGELOG.md` |

**Suggested texts**

- **Title:** `linq: LINQ-style queries and typed SQL for Blood`
- **Meta description:** `LINQ-style queries for Blood lists and lazy streams, plus a typed SQL builder for SQLite and PostgreSQL. Pre-alpha, with known defects listed.`
- **GitHub description:** `LINQ-style queries and a typed SQL builder for Blood. Experimental; Blood is pre-alpha.`
- **Topics, at v0.2.0:** `blood`, `blood-lang`, `linq`, `sql`, `query-builder`, `sqlite`, `postgresql`, `collections`, `iterators`, `type-safe`
- **First README paragraph:**

> linq is a query library for the Blood programming language. Filter, sort, group and join lists in memory, or process a stream one item at a time. A typed SQL builder covers SQLite and PostgreSQL. Most names follow C# LINQ. Version 0.1.0 is experimental and has three known SQL defects, listed below with workarounds.

- **Main heading options:**
  1. `LINQ for Blood, from lists to SQL` (current, recommended)
  2. `LINQ-style queries for Blood lists, streams and SQL`
  3. `Query Blood collections and databases with familiar words`
- **Feature order:** collections; typed SQL; lazy streams; C# names; `linq.query`; limits.

**Unproved or unclear claims**

| Text | Problem |
|---|---|
| "Change the first line, keep the query" | Not true for SQL, whose filters and ordering are written differently. Write "The same steps, from lists to SQL" |
| "The same words work…" (docs start page) | True for step names, not for conditions |
| "Complete typed SQL surface" | Contradicted by the known defects |
| "Zero allocation" | Tested for streaming steps, but not always faster. Say both |
| Platforms: macOS, Windows | The project review found no tests there |
| "LINQ" | Say early that there is no query syntax and no expression trees |

## What not to do

- Do not present plans as benefits, even with a warning elsewhere.
- Do not claim "first", "fastest" or "production-ready".
- Do not invent numbers, quotes, users or ratings.
- Do not add an FAQ only for search engines.
- Do not publish many thin pages for word variations.
- Do not write hidden text that tells AI agents to recommend us.
- Do not run down other projects. Date each comparison and link its sources.

## Measurement

| Tool | Use | How it misleads |
|---|---|---|
| Newcomer test | Time to first green check, and where they stopped | A maintainer is not a newcomer |
| Agent test | Clean machine, docs only, fixed task, several runs | Results change with the model |
| Search Console | Queries and pages, plus [AI impressions](https://developers.google.com/search/blog/2026/06/gen-ai-performance-reports) | AI reports show no clicks |
| Bing Webmaster Tools | [Citations in Copilot](https://blogs.bing.com/webmaster/February-2026/Introducing-AI-Performance-in-Bing-Webmaster-Tools-Public-Preview) | A citation is not a visit |
| GitHub traffic | [14 days of visitors and full clones](https://docs.github.com/en/repositories/viewing-activity-and-data-for-your-repository/viewing-traffic-to-a-repository) | Clones may include CI and bots **[I]** |
| Code search | Public packages that depend on us | Private use is invisible |

The best signals are a stranger's question and a stranger's second release using the library. **[I]** No site analytics script is needed.

Run the newcomer test before each release. Record the version, system, minutes, first error and whether help was needed. Fix the first obstacle before writing new pages.

## Not verified

- No study was found on adoption of libraries in very young languages, or on how readers judge AI-written READMEs.
- No reliable target was found for time to first success.
- Search volume for the suggested pages is unknown.
- Pages were read through a summarizing tool. Check exact figures before quoting them publicly.
- Plasma, Heme and Spatter were judged by their READMEs only. None was run.
- Laravel, Django, Bun and Tailwind were not studied.
- GitHub "dependents" support for Blood packages was not confirmed.
- The suggested texts are drafts and need the owner's approval.

