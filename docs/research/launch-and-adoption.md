# Launch and adoption

Research note, 2027-01-01, from four separate searches: benchmarks, launch channels, agent and ecosystem channels, and how
other frameworks grew. **[V]** we opened the page ourselves. **[R]** the page was read through a summarizing tool. **[S]** only a search
result or a third party. **[I]** our inference. Rules and numbers change: read each page again on the day you use it.

## Short answer

- A launch gives attention, not users. Plan waves with entry conditions, not one wide mailing.
- The first outside apps come **before** 1.0. [`STABILITY.md`](../../STABILITY.md) asks for three of them, in production for three months.
- TechEmpower [is archived](https://github.com/TechEmpower/FrameworkBenchmarks/issues/10932) **[V]**. Enter
  [HttpArena](https://github.com/MDA2AV/HttpArena) instead, and do not lead with speed.
- The Blood team has its own framework, [blood-web](https://github.com/anomalyco/blood-web). Say honestly how Kardio differs, first.
- The owner writes every post by hand. Several places refuse generated text.

## What brings users

| Finding | Source |
|---|---|
| Influence on choosing a library: maturity 62 %, documentation 51 %, maintenance 44 %, performance 32 % | [115 developers, 2020](https://arxiv.org/abs/2005.12574) **[R]** |
| After Hacker News a project gains 289 stars in a week on average; the median is much lower | [138 launches, 2025](https://arxiv.org/html/2511.04453v1) **[R]** |
| Bought stars had no effect on downloads | [Field experiment](https://arxiv.org/abs/2603.07919) **[R]** |
| Being replaced by a competitor was the most common cause of death: 27 of 104 failed projects | [Study, 2017](https://ar5iv.labs.arxiv.org/html/1707.02327) **[R]** |
| Coding agents read the repository first; 85 % of file reads came before the first product name | [2,877 runs, by a vendor](https://www.tryprofound.com/blog/how-claude-code-recommends-developer-tools) **[R]** |

We found no controlled evidence that `llms.txt`, Context7 or similar indexes make an agent choose a framework. They may help an
agent that already uses it `[I]`.

## Benchmarks

| Place | State on 2027-01-01 | Entry | Watch out |
|---|---|---|---|
| [HttpArena](https://github.com/MDA2AV/HttpArena) | Active; three Blood engines, no Blood framework **[V]** | Pull request with Dockerfile, `meta.json` and source | Without [public production use by others](https://www.http-arena.com/docs/add-framework/implementation-rules/frameworks/) the tier is "experimental" **[V]**, hidden by default **[R]** |
| [Http11Probe](https://github.com/MDA2AV/Http11Probe) | Active, 261 tests, also request smuggling **[R]** | Pull request | Failures are public: run it privately first |
| [the-benchmarker](https://github.com/the-benchmarker/web-frameworks) | Active, no Blood **[R]** | Six routes on port 3000 | No database test |
| [RealWorld](https://docs.realworld.show/implementation-creation/expectations/) | Active **[R]** | Full specification | Asks for 300 stars |
| [sharkbench](https://github.com/sharkbench/sharkbench) | Active **[R]** | Pull request | Asks for three months of age and production use |

- Our page names hardware, versions, flags, source, median and confidence intervals, p99, errors, and the tests we lose.
  What may be said: [Load tests and "production-ready"](load-and-production-readiness.md).
- Each entry needs new versions, or old numbers stay public.

## Launch channels

| Place | Rule that matters | When |
|---|---|---|
| [Show HN](https://news.ycombinator.com/showhn.html) | People can try it; no asking for votes **[V]**. [No generated or AI-edited text](https://news.ycombinator.com/newsguidelines.html) **[V]** | Launch day |
| Blood Discord | Read the channel rules after joining | Launch day |
| [Product Hunt](https://help.producthunt.com/en/articles/17734646-8-launch-faq-and-myths) | Own product allowed, no asking for votes **[R]** | Another day |
| r/webdev | Showoff Saturday only **[S]** | Next Saturday |
| r/programming | A technical article, not a project post **[S]** | First month |
| [Changelog News](https://changelog.com/news/submit) | Own work is welcome **[R]** | First week |
| [Lobsters](https://lobste.rs/about) | By invitation; no self-promotion for 70 days **[R]** | After taking part |
| [Habr](https://habr.com/ru/docs/help/rules/) | Advertising only once, in one hub; only a small share of generated text, in large technical articles **[V]** | A technical article, first month |
| [LINUX.ORG.RU](https://www.linux.org.ru/help/rules-news.md) | Needs users and some months of age **[R]** | Later |
| r/selfhosted | Older than three months **[S]** | Later, with an app |
| [HelloGitHub](https://github.com/521xueweihan/HelloGitHub), [Qiita](https://help.qiita.com/ja/articles/qiita-community-guideline), [dev.to](https://dev.to/terms) | Own work allowed as technical content **[R]** | First month |

**Not now:** r/opensource refuses projects made with AI **[S]**. daily.dev refuses generated text **[R]**. Homebrew core asks for 225 stars, 90
forks or 90 watchers when the author submits **[R]**. The issue tracker of Blood is not a showcase **[R]**. Wikipedia needs independent coverage **[R]**.

## Agents, catalogs and deployment

1. **One skill for users of Kardio**, apart from our own maintainer skills. The same source feeds an own
   [Claude Code marketplace](https://code.claude.com/docs/en/plugins/publish.md), [skills.sh](https://skills.sh/docs/faq) and the
   [Gemini CLI gallery](https://geminicli.com/docs/extensions/releasing/) **[R]**.
2. **[Context7](https://context7.com/docs/adding-libraries)** with a `context7.json` that leaves out `docs/SPEC.md`, `.planning/` and
   `docs/research/`. Otherwise it would teach planned syntax as real.
3. **A deploy template**, for example [Railway](https://docs.railway.com/templates/publish-and-share), from the Dockerfile of Phase 7 **[R]**.
4. **A public test of agents** on tasks with Kardio: without our docs, with `SKILLS.md`, and with `SKILLS.md` and contract patches.
   [next-evals-oss](https://github.com/vercel/next-evals-oss) and [convex-evals](https://github.com/get-convex/convex-evals) are
   models **[R]**. It tests our own claim "made for agents", so failures are published too.

We do not build an MCP server only to be listed.

## How we measure, without telemetry

Best first: outside repositories that use Kardio and had a commit in the last 30 days; the share of them that moves to a new release;
people who come back with a second issue; users who agreed to be named; searches for the name. Stars are not a goal.

## Traps

- **Too early.** Show HN says to come back when the work is ready **[V]**.
- **Overload.** The maintainer of Leptos [stepped back](https://github.com/leptos-rs/leptos/issues/4707), naming repeated questions and replies
  written by agents **[R]**. Set limits for contributions before the launch.
- **List spam.** No more bulk requests to lists.
- **Claims ahead of the code.** Everything shown works on a clean machine.

## Not verified

Reddit could not be opened, so its rules come from a third-party site. Product Hunt's help page refused our own request. Which launches
kept users months later: no data found. The thresholds in Phase 13 are our proposals, no source gives them.
