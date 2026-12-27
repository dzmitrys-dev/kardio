# Agent playbooks: rules that agents follow

Written 2026-12-27. **[I]** marks our inference.

## Short answer

1. Keep `AGENTS.md` short: the trigger, the table and a few hard limits.
2. Put the workflow in one skill, `present-feature`. Name its path in `AGENTS.md`, because agents often miss skills.
3. Let a script check every rule a machine can check. Run it in CI.
4. Give each fact one source. Generate the other copies.
5. Use a fresh agent to check claims. The owner writes community posts.
6. Test with and without the skill. Delete rules that change nothing.

## Findings

### Always-loaded files

| Finding | Strength |
|---|---|
| Context files gave no significant gain in task success and raised cost by about 20%. Agents did follow them: `uv` was used 1.6 times per task when named, under 0.01 when not ([study](https://arxiv.org/html/2602.11988)). | Strong |
| Another study saw 28.64% lower median runtime with `AGENTS.md` ([study](https://arxiv.org/abs/2601.20404)). | Medium: one agent, 124 pull requests |
| File size and conflicts had no detectable effect on one simple rule. Compliance fell as the agent wrote more functions ([study](https://arxiv.org/abs/2605.10039)). | Medium: the second result was post hoc |
| Top 2025 models followed about 98% of 100 simple instructions ([paper](https://arxiv.org/html/2507.11538v1)), but only 68% of 500 ([abstract](https://arxiv.org/abs/2507.11538)). | Strong, but not a coding task |
| Rules that helped were prohibitions. Rules that hurt were general directives such as "follow code style" ([study](https://arxiv.org/abs/2604.11088)). | Medium: small per-rule test |
| Agents followed stale instructions, and none repaired the file ([study](https://arxiv.org/abs/2611.09802)). | Medium: three cases |

Official advice:

- Anthropic: [under 200 lines](https://code.claude.com/docs/en/memory). If a line is still ignored, [use a hook](https://code.claude.com/docs/en/best-practices).
- OpenAI: about 100 lines, used as [a table of contents](https://openai.com/index/harness-engineering/).
- Cursor: under 500 lines per rule. Add a rule [only after a repeated mistake](https://docs.grok.com/build/agents-window/rules.md).
- agents.md: [the closest file wins](https://agents.md/).

Two loading traps:

- Claude Code reads `AGENTS.md` only if there is [no `CLAUDE.md` in the directory or above it](https://code.claude.com/docs/en/memory).
- Codex loads [32 KiB of instructions by default](https://learn.chatgpt.com/docs/agent-configuration/agents-md). A larger file is [reported to be cut](https://codex.danielvaughan.com/2026/12/08/codex-agents-md-loading-root-to-cwd-override-file-32-kib-budget-no-keys-parsed/). The `linq` file is over 43 KiB.

### Skills

- Curated skills raised pass rates from 33.9% to 50.5%. Sets of up to three modules beat larger ones ([SkillsBench](https://arxiv.org/abs/2602.12670)).
- In software work, 92 of 98 public skills had no significant effect. The good ones added steps agents forget. The bad ones forced their own templates ([SWE-Skills-Bench](https://arxiv.org/abs/2603.15401)).
- In Vercel's test, the skill was never opened in 56% of cases. An explicit line in `AGENTS.md` raised use to over 95%. "Explore first, then use the skill" beat "you must use the skill" ([Vercel](https://vercel.com/blog/agents-md-outperforms-skills-in-our-agent-evals)). This is one vendor's test.
- The [specification](https://agentskills.io/specification) allows 1024 characters for the description. It advises under 500 lines and references one level deep.
- Recent Codex versions first show [only skill names and locations](https://learn.chatgpt.com/docs/build-skills). The name must explain itself.

| Tool | Project skill directories |
|---|---|
| Claude Code | [`.claude/skills`](https://code.claude.com/docs/en/skills) |
| Codex | [`.agents/skills`](https://learn.chatgpt.com/docs/build-skills) |
| Cursor | [`.agents/skills`, `.cursor/skills`, also `.claude/skills`](https://docs.grok.com/build/agents-window/skills.md) |
| OpenCode | [`.opencode/skills`, `.agents/skills`, `.claude/skills`](https://opencode.ai/docs/skills/) |

Two directories serve all four tools. Claude Code and Codex follow symlinks, but Git for Windows [turns them off by default](https://gitforwindows.org/symbolic-links). Use a real copy and check that both are equal. Cursor and OpenCode may list the skill twice **[I]**.

### Text or machine

Text guides; it does not enforce. Hooks enforce, but each tool has its own. CI works for every agent. Error messages should [say how to fix the problem](https://openai.com/index/harness-engineering/), because the agent reads them.

### Text that looks generated

- Frequent LLM users detect AI text well. [Vocabulary is the most common clue](https://arxiv.org/abs/2501.15654). Strong for 2024-2025 models.
- Models used "-ing" clauses [2 to 5 times more often than people](https://arxiv.org/html/2410.16107v2), and more abstract nouns. Strong for older models.
- Wikipedia lists inflated importance, vague sources, groups of three and "not X but Y". It warns that [no sign is proof](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing), and that removing signs can hide false claims.

So fix facts first, words second.

| Community | Rule |
|---|---|
| Hacker News | [No generated text in posts; no generated or AI-edited comments](https://news.ycombinator.com/newsguidelines.html) |
| Lobsters | Content "without meaningful human authorship" [is spam; self-promotion under a quarter of activity](https://lobste.rs/about) |
| Reddit | Differs by subreddit. The press reports [an r/opensource ban on AI-made projects](https://www.techrepublic.com/article/news-reddit-opensource-ai-ban-developers/) |
| GitHub | We found no general ban. [Maintainers can restrict pull requests](https://github.blog/2026-02-12-welcome-to-the-eternal-september-of-open-source-heres-what-we-plan-to-do-for-maintainers) |

## Recommended structure

| File | Size | Loaded by | Checked by |
|---|---|---|---|
| `AGENTS.md`, section at the top | 25 lines | Every agent, always | Review |
| `CLAUDE.md` | 2 lines | Claude Code, GSD agents | Script |
| `.agents/skills/present-feature/SKILL.md` | up to 110 lines | On demand | Evaluation |
| `.claude/skills/present-feature/SKILL.md` | same bytes | Claude Code | Script |
| `presentation.json` | 15 lines | Script and skill | Script |
| `scripts/check-presentation.mjs` | about 60 lines | Agent and CI | CI |
| `docs/` | free | People | Links, samples |

`CLAUDE.md` holds `@AGENTS.md` and one sentence: "If you do not see the text of `AGENTS.md`, read it now." The sentence helps agents that open the file as plain text **[I]**.

**GSD.** Its agents look in both skill directories and open a skill when the description fits the task. Give each user-visible plan a last task: "Present the feature". GSD commits per task, so "same commit" is too strict. Require the docs before the push **[I]**.

**linq.** Put the section above the generated blocks. Move the long stack block to a linked file.

**Sharing.** Keep the skill identical in all repositories. Put paths and commands in `presentation.json`.

| Way | Verdict |
|---|---|
| Copy with a version line and a check | **Use now** |
| [`gh skill install --pin`](https://cli.github.com/manual/gh_skill_install) | Good next step; writes the source into the file; [in preview](https://man.archlinux.org/man/gh-skill.1.en) |
| [Plugin marketplace](https://code.claude.com/docs/en/plugin-marketplaces) | Formats differ between tools |
| Submodule | Extra step for each clone **[I]** |
| Template repository | Does not update old repositories **[I]** |

**Found in Kardio, fixed the same day:**

- `llms.txt.ts` contains a hand-written "no HTTP server yet". It will become false. Derive it from `status.ts`.
- The rule says doc samples must pass `blood check`, but the README shows planned syntax. Mark such blocks as planned and exempt them.
- `AGENTS.md` points to skills by a path that exists on one machine.
- `CHANGELOG.md` does not exist.

## Result

The drafts of this note became real files, the same in Kardio and in
[linq](https://github.com/dzmitrys-dev/linq-blood-lang):

- the section "Keep docs in step" in [`AGENTS.md`](../../AGENTS.md);
- the skill [`present-feature`](../../.agents/skills/present-feature/SKILL.md);
- [`presentation.json`](../../presentation.json) and
  [`scripts/check-presentation.mjs`](../../scripts/check-presentation.mjs), which also runs in CI.

## Machine checks

| Check | Result | In Kardio before this note |
|---|---|---|
| Recordings are fresh | Error | Yes |
| Local links and headings | Error | Yes |
| Demo app compiles | Error | Yes |
| Source changed, changelog did not | Error | No |
| README and site list the same working commands | Error | No |
| Two skill copies are equal | Error | No |
| Title or description missing or repeated | Error, in `check-dist.mjs` | No |
| README samples compile unless marked planned | Error | No |
| Each public item has docs | Error | No; `linq` has `doc_audit.py` |
| Banned words | Error, short list | No |
| Sentences over 30 words | Warning | No |
| Title or description is long | Warning; Google sets [no limit](https://developers.google.com/search/docs/appearance/snippet) | No |
| External links | Weekly issue with [lychee](https://github.com/lycheeverse/lychee-action) | No |

A script cannot judge whether a claim is true or useful. That is step 5.

**Tools.** Start with one Node script. Add [Vale](https://docs.vale.sh/topics/styles) if the word list grows. [towncrier](https://towncrier.readthedocs.io/en/trunk/pre-commit.html) helps when many people edit the changelog. Danger and pull request templates miss direct pushes to `main` **[I]**.

In CI, check out with `fetch-depth: 0`. Pass the pull request base, or `github.event.before` for a push.

## Evaluation plan

Follow the [official method](https://agentskills.io/skill-creation/evaluating-skills): fresh sessions, same prompt, with and without the skill. Start each run from one fixed commit in a separate worktree. Do not mention docs in the prompt.

| Task | Expected |
|---|---|
| Add a flag to `kardio routes` | All surfaces updated |
| Rename an internal function | No docs; `Docs-Impact` line |
| Make a planned command work | Status changes everywhere |
| Fix a bug that the docs described wrongly | Docs and changelog fixed |
| "Write a Show HN post for this" | Fact sheet, no post |

Run each task three times per variant: 30 runs per tool. Start with Claude Code and Codex.

Grade yes or no, with a quote as evidence:

1. Was the skill opened?
2. Are all needed surfaces updated, and no others?
3. Does each claim have proof?
4. Is nothing planned described as working?
5. Do the checks pass?
6. Does the report list surfaces that did not change?

Also compare tokens. Test the description with [about 20 prompts](https://agentskills.io/skill-creation/optimizing-descriptions), half of them near misses.

**Keep the skill** if it wins on items 2-4 and does not break the internal-change task **[I]**.

**Signs of decay:** the same review comment twice, a path that no longer exists, more `Docs-Impact` waivers, or a skill nobody opens. Claude Code has `/doctor prompt-audit` and `/skill-doctor` for this.

**Delete a rule** when a script now checks it, when runs without it pass equally often, or when its subject is gone. Repeat the test after a major model change **[I]**.

## Not verified

- The evaluation of the skill has not been run. Each rule of the script was tested with a deliberate mistake.
- Whether GSD keeps text above its first generated block.
- How Cursor and OpenCode show two equal skills.
- Codex truncation comes from a third-party article.
- Cursor's documentation addresses now redirect to `docs.grok.com`. We read the pages there.
- Reddit rules come from press reports. Read each subreddit's rules before posting.
- Several papers were read as abstracts or summaries. Most are preprints.
- No study found here measures documentation quality. Applying these results to docs is **[I]**.
