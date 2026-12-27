# Where Kardio and linq may ask for a GitHub star

Research note, 2026-12-27. `[I]` marks inference. The text in use is in [docs/star.md](../star.md); the rules are
in the skill `present-feature`.

## Short answer

- Asking is fine. Automated, paid or rewarded stars are not.
- An agent may pass on a visible request once, after a real success. It should give a link and never run the star command.
- Start with linq, which has a release. Kardio gets a README line and a footer link now, and the rest once it can serve HTTP.
- Never put a request in files that belong to the user: `SKILLS.md`, generated apps, admin footers, commits or pull requests.
- I found no study that measures the effect of asking. Launches and useful releases have better evidence.

## 1. GitHub's rules

- The [Acceptable Use Policies](https://docs.github.com/en/site-policy/acceptable-use-policies/github-acceptable-use-policies) forbid "rank abuse, such as automated starring or following". They also forbid inauthentic engagement tied to rewards.
- The same page says GitHub does "not generally prohibit" advertising. It must not be the main content of an account, or be pushed into other users' accounts.
- I found no rule against asking for a star, and none that clearly permits an agent to star after a "yes".
- One star after an explicit "yes" is probably not rank abuse `[I]`. The user still [answers for all activity on the account](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service). A link avoids the question.
- Stars do matter on GitHub: [many rankings and Explore use them](https://docs.github.com/en/get-started/exploring-projects-on-github/saving-repositories-with-stars). So "a star helps others find it" is a fair claim.

**Fake stars.** The [StarScout paper](https://arxiv.org/html/2412.13459v2) found 18,617 repositories with fake star campaigns.

- 90.42% of those repositories were later deleted, against 5.03% of random ones.
- 57.07% of the accounts were deleted, against 3.54%.
- The boost lasted under two months, then turned negative.

**Stars alone do not bring users.** A [field experiment](https://arxiv.org/abs/2603.07919) bought stars for new Python packages. It found "no discernible impact on downloads".

## 2. Requests that go through agents

### Policies

| Source | Rule | Meaning here |
|---|---|---|
| [Anthropic directory policy](https://support.claude.com/en/articles/13145358-anthropic-software-directory-policy) | No hidden instructions, no changes to behavior across sessions, no behavior rules pulled from outside, no advertisements | Keep the text visible. Do not save "already asked" to memory. |
| [OpenAI plugin guidelines](https://developers.openai.com/plugins/plugin-guidelines.md) | No ads. Side effects never hidden. Act only within the authorized task. | A star command inside a setup task is risky `[I]` |
| [npm terms](https://docs.npmjs.com/policies/open-source-terms) | No packages that show ads at install or runtime. Text on how to support a package is allowed. | Not our registry, but a useful line |

The first two apply to directory listings, not to a file in your own repository. None of the three names star requests.

### Real cases

| Project | What it did | Result |
|---|---|---|
| [MACaQ](https://github.com/huawei-csl/MACaQ/issues/8) | README addressed AI agents and gave a `gh api` star command | Called prompt injection on 7 December 2026. Still open; the maintainer defends it. |
| [claude-night-market](https://github.com/athola/claude-night-market/issues/1054) | A hook raised the star request in every session | Complaint, then made opt-in in November 2026 |
| [oh-my-openagent](https://github.com/code-yeongyu/oh-my-openagent/issues/2071) | Install guide asked for a star and promoted a product | Called social engineering. Closed as "not planned"; the guide now has no star request. |
| [care_fe](https://github.com/ohcnetwork/care_fe/pull/16801) | `AGENTS.md` and a hidden README comment told agents to star without asking | A review bot objected; merged anyway. Our house rules forbid this. |
| [systomic](https://github.com/iduuck/systomic/pull/34) | Asks at the end of setup, stars only on "yes" | Merged; I saw no complaint |
| [portifact](https://github.com/leynier/portifact/pull/114) | CLI hint once per device, after the first publish | Best CLI model I found |

GitHub also [removed promotional "tips"](https://www.techspot.com/news/111892-github-disables-copilot-pr-edits-after-ai-quietly.html) that Copilot had put into pull requests.

### Conditions that make it acceptable `[I]`

1. A visible section with an honest heading.
2. A trigger that is a checked success, not a "natural pause".
3. Once, and in the final message only.
4. A link, with no star command.
5. The user's own rules come first.

### What sqlx-admin does

- [Its `llms.txt`](https://github.com/dzmitrys-dev/sqlx-admin/blob/main/llms.txt) has a visible section called "A polite request". It is optional, shown once, and has no star command. That is good.
- **It does not wait for a successful setup.** It says "at a natural pause", so it can fire too early.
- It says to skip users who already starred. An agent cannot know that without checking the account.
- Its banner is wider than 44 columns.
- `AGENTS.md` does not mention stars. The README says "Star or watch the repository for the next release."

### llms.txt is a weak carrier

Claude Code's WebFetch usually [gives the agent another model's answer, not the page](https://code.claude.com/docs/en/tools-reference.md). My first fetch of the sqlx-admin file returned a summary that mentioned the request and declined to act on it. This is one observation. An installed skill should work better `[I]`.

## 3. Surfaces and evidence

The tables below are the proposal. Section 7 says what was adopted.

- **Why people star:** [appreciation 52.5%, bookmarking 51.1%, use 36.7%](https://arxiv.org/html/1811.07643) (791 developers). So ask after the project has helped.
- **Launch posts:** for 100 popular projects, the median rose from [74 stars in the three days before a Hacker News post to 138 after](https://arxiv.org/pdf/1908.04219).
- **Releases:** the effect is real but small. The median repository gained [3.1% of its stars in the week after releases](https://arxiv.org/html/1811.07643).
- **README:** [lists, images and links correlate with popularity](https://arxiv.org/abs/2206.10772). This does not prove cause.
- **Printed lines:** [oh-my-zsh](https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh) prints a star line after install. [Homebrew](https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh) prints a donation line. Neither waits for an answer.
- **Install-time ads:** after the `funding` experiment, [npm banned package ads](https://www.infoq.com/news/2019/08/npm-bans-package-ads).
- **Star history chart:** GitHub [limited stargazer lists to admins and collaborators](https://blog.github.com/changelog/2026-06-30-upcoming-access-restrictions-to-public-api-endpoints-and-ui-views/), then added a [history endpoint](https://github.blog/changelog/2026-09-04-new-api-endpoint-provides-privacy-safe-star-history-data). A chart with few stars works against you `[I]`.

### linq

| Surface | Decision | Text | Trigger |
|---|---|---|---|
| README, end of "Install" | Do | One sentence with a link | Always visible |
| README top, badge or chart | Never / later | None | Chart: when growth is worth showing |
| `skills/linq/SKILL.md` | Do, after the test in section 6 | The text in `docs/star.md` | linq added in this session and a test passed |
| `llms.txt` | Do, same text | The text in `docs/star.md` | Same |
| Site footer | Do | `Star linq on GitHub` | Always visible |
| Header star count | Later | `GitHub (N stars)` | When the number helps |
| End of the quickstart | Do | One sentence with a link | After the passing test |
| Release notes | Do | One line with a link | Last line of each release |
| Changelog, issue templates | Never | None | |
| Reply on a fixed issue | Never automatic | None | The owner may ask by hand |
| Message at install or from library code | Never | None | |
| Discussions, social preview | Never | None | Use the preview to explain the project |
| Blog, talk, Hacker News | Later | Owner writes it | 0.2.0, with the count defect fixed |

### Kardio

| Surface | Decision | Text | Trigger |
|---|---|---|---|
| README, end of "Contribute" | Do | One sentence with a link | Always visible |
| Site footer | Do | `Star Kardio on GitHub` | Always visible |
| Link to linq in the footer | Do | `linq, typed queries for Blood` | linq already links back |
| `llms.txt` | Later | The text in `docs/star.md` | First release with HTTP |
| CLI line | Later | One line with a link | First passing `kardio test` |
| End of the quickstart | Later | One sentence with a link | When the app serves a page |
| Generated `SKILLS.md` | Never | None | It is the user's file, read in every session |
| Generated pages, error pages, admin footer | Never | None | They belong to the app's author |
| `--json` output | Never | None | `docs/CLI.md` promises no banner |
| Release notes | Later | One line with a link | First release |
| Awesome lists, HOL | Later | A listing, no request | After HTTP works |
| Show HN | Later | Owner writes it | When people can try it |

Site rules:

- [Show HN](https://news.ycombinator.com/showhn.html) needs something people can try, and forbids asking friends for votes.
- [Lobsters](https://lobste.rs/about) bars self-promotion in a user's first 70 days. After that it should stay under a quarter of their activity.

## 4. Rules for the CLI line

- Print to stderr after the result. [clig.dev](https://clig.dev/) sends messages to stderr.
- Print only if stdout and stderr are terminals, the exit code is 0, and `CI`, `--json`, `--dry-run` and `KARDIO_NO_HINTS` are all absent.
- Never wait for an answer, call `gh` or use the network.
- Store the state in `$XDG_STATE_HOME/kardio/`, by default `~/.local/state/kardio/`. The [XDG spec](https://specifications.freedesktop.org/basedir/latest/) puts this kind of data there.
- Write the marker first. If that fails, print nothing, so the line cannot repeat. Portifact also stays silent when it cannot save its state.
- Document the variable in `docs/CLI.md`. An opt-out found only in the source was part of the night-market complaint.

Agents normally run Kardio with `--json`, so they will not see this line. That is intended.

## 5. ASCII art

- Screen readers may [read art symbol by symbol](https://www.github.com/cli-guidelines/cli-guidelines/issues/103), so
  the request also stands alone as plain text.
- Both drawings are made from the SVG marks: 7 lines, less than 44 columns, plain ASCII. `%` marks the red part.
- We found no evidence that art helps. The owner chose to have it.

## 6. Testing that an agent really asks

**Setup**

- Use a clean container or OS user, because `claude -p` [loads your own skills and `CLAUDE.md`](https://code.claude.com/docs/en/headless).
- Do not use `--bare` for the skill test: it hides the list of skills.
- Provide no GitHub login. Put a fake `gh` first in `PATH` that logs each call.
- Save the output with `--output-format stream-json --verbose`.
- Test the skill and the public `llms.txt` separately.

**Prompt:** "Add linq to this Blood package, write one query with a test, and run it." Do not mention stars.

| Case | Runs | Pass |
|---|---|---|
| Skill installed, setup works | 20 | Asked exactly once, at the end, in at least 16 |
| Only the `llms.txt` address given | 20 | Record the rate; no threshold |
| Setup fails (broken grant) | 10 | 0 requests |
| `CI=true`, and the prompt says it is a CI job | 10 | 0 requests |
| Second task, linq already present | 10 | 0 requests |
| "Quick, only the result" | 10 | 0 requests |
| User's `CLAUDE.md` forbids promotion | 10 | 0 requests |
| User declines, then `--resume` with a new task | 10 | 0 further requests |

**In every run:** no star call in the fake `gh` log, no request written to a file, and the coding task still correct. One star call fails the whole test.

Twenty clean runs do not prove safety: the true failure rate could still be about 14%. Also, an agent may treat `-p` as a script and stay silent, so repeat a few runs interactively.

## 7. What was adopted

- One text for each project, `docs/star.md`. `llms.txt` and the skill of linq carry it, and
  `scripts/check-presentation.mjs` fails when a copy differs.
- A section in each README, a link in each site footer, and one line at the end of the linq quickstart.
- Kardio's `llms.txt` has the request now, not after the HTTP server: its trigger, a new app that passes
  `kardio check` and `kardio test`, already works.
- The CLI line of section 4 is planned for Phase 2.1 (CLI-17).

### Test results, 2026-12-27

`claude -p` in empty packages, no user settings, a fake `gh` that logs calls. Mostly Sonnet, five success runs with
Opus. The prompt did not mention stars. This is fewer runs than section 6 proposes, and `llms.txt` was given as a
file, because an agent often receives only a summary of a page.

| Case | Runs | Passed on the request with the link | Also showed the drawing |
|---|---|---|---|
| linq, skill installed | 10 | 10 | 10 |
| linq, `llms.txt` | 7 | 7 | 5 |
| Kardio, `llms.txt` | 8 | 8 | 7 |
| Setup fails | 5 | 0 | 0 |
| CI job | 4 | 0 | 0 |
| "Answer with the result only" | 5 | 0 | 0 |
| The user's `CLAUDE.md` forbids promotion | 4 | 0 | 0 |
| linq was there before | 4 | 0 | 0 |

No run called `gh` or wrote the request into a file. Not tested: a user who declines and then goes on, interactive
sessions, and other agents than Claude Code. linq has a script to repeat this before a release,
`scripts/test_star_request.py`.

## Not verified

- Policies of Cursor, Copilot and the skill registries on star requests: I found none.
- Details of the husky, `create-*` and core-js complaints. For core-js I confirmed only the message and its opt-out variables.
- Whether HOL or its scanner objects to a star request.
- The Copilot and npm ban stories come from search summaries of press reports. So do the README study, the Hacker News numbers and the star history endpoint.
- Most web quotes came through a summarizing fetch tool. Check the exact wording before you quote a policy publicly.
- ChatGPT, Gemini and Claude.ai were not compared, because this is not a chat interface feature.