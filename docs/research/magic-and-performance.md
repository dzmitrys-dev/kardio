# Less code to write: boilerplate, magic and performance in Kardio

Research note, 2026-12-27. Nothing was compiled or benchmarked for it. Versions: Blood 0.0.23 (the version the note was researched against) and 0.0.24 (the project's target). Labels: **[F]** verified fact, with a source; **[I]** inference; **[N]** not verified.

## Summary

- "Magic" here means that the author, human or AI agent, writes and maintains little code. It does not mean hidden behaviour.
- Kardio's explicit contracts can stay: remove *repeated* facts and keep *new* ones. `needs` and `fails` are new facts. A signature written in two files is not.
- Blood can already do more than Kardio's notes say. Its HTTP package puts a derive on plain functions, and its SQL package derives typed CRUD.
- Recommended order: **derive first, managed codegen second, author-owned scaffolds last.**
- Set budgets from measured baselines, not promises.

## 1. Good and bad magic

**[F]**
- Rails defends convention but warns that ["the power of convention isn't without peril"](https://rubyonrails.org/doctrine).
- Laravel names ["scope creep"](https://laravel.com/docs/12.x/facades) as the main danger of facades, because dependencies stop being visible.
- Ecto [does not lazy load associations](https://ecto.hexdocs.pm/Ecto.html), calling it a source of confusion and performance issues.
- Quarkus moves metadata work [to build time](https://quarkus.io/guides/writing-extensions). Its [own benchmark](https://quarkus.io/blog/new-benchmarks/) reports 2.919 s against 6.569 s startup and 269 MB against 583 MB memory versus Spring Boot. This is a vendor result, and the article does not specify the hardware.

**[I]** Magic is good when all six answers are yes:

1. Does it remove a repeated fact, not hide a new one?
2. Is it resolved before the program runs?
3. Can one command show the result?
4. Do errors point at the author's line?
5. Can one piece be replaced without taking over the rest?
6. Are I/O and failures still in the signature?

## 2. Where boilerplate comes from

The choice of best precedent is a judgement **[I]**. The linked behaviour is **[F]**.

| Source | Strong precedent | Lesson for Kardio |
|---|---|---|
| CRUD | Rails scaffold: one command, but [17 files](https://guides.rubyonrails.org/command_line.html) | Fast to create, yet the author owns every file. Derive it instead. |
| Validation, API docs | FastAPI: [types drive both](https://fastapi.tiangolo.com/features/) | One type gives decoding, errors and OpenAPI |
| Mapping | Blood [`sql.Table`](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/sql/table.blood): columns, find, insert, update, delete, `CREATE TABLE` text | Build on it, do not duplicate it |
| Wiring | Encore: [one annotation per function](https://encore.dev/docs/go/primitives/defining-apis) | A route is stated once |
| Tests | Phoenix: [generates tests and fixtures](https://phoenix.hexdocs.pm/Mix.Tasks.Phx.Gen.Html.html) | Derive helpers, scaffold only business cases |
| Auth | Phoenix: [code generated into the app](https://dashbit.co/blog/a-new-authentication-solution-for-phoenix) | Own the screens and data, keep security logic in the library |
| Admin | Django: [one registration line](https://docs.djangoproject.com/en/stable/ref/contrib/admin/), meant for internal tools | Read model metadata |
| Clients | Blood [`http.Api`](https://github.com/anomalyco/blood/blob/v0.0.24/pkg/http/README.md): router and typed client from one service | Never write clients by hand |
| Config | Rails: [versioned defaults](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html) | Write only deviations |

Wasp claims ["10x less code"](https://wasp.sh/docs). No independent measurement was found.

**Kardio's own duplicate [F].** In the demo shop, the signature of `create_order`, including `needs` and `fails`, appears in both the route table and the action file. This is the first thing to remove.

## 3. What differs for AI agents

| Question | Evidence |
|---|---|
| Files per change | **[F]** On SWE-Bench Pro, models show ["sharp declines as file count increases"](https://arxiv.org/html/2509.16941v2). The largest categories have small samples. |
| Immediate feedback | **[F]** SWE-agent solved [18.0% with lint feedback on edits and 15.0% without](https://arxiv.org/html/2405.15793v3) |
| Better errors | **[F]** More detailed type errors [generally help agents fix them](https://arxiv.org/abs/2606.01522) |
| Tidy code | **[F]** Same pass rate, but [7–8% fewer tokens and 34% fewer file revisits](https://arxiv.org/abs/2605.20049) |
| Guide files | **[F]** Mixed. One study found [no general gain in success and over 20% more cost](https://arxiv.org/abs/2602.11988). Another found [28.64% lower median runtime](https://arxiv.org/abs/2601.20404). |
| Framework tooling | **[F]** Laravel's vendor test: all six models passed [1 to 36 more of 315 tests](https://laravel.com/blog/which-ai-model-is-best-for-laravel) with its agent tool. Reruns varied noticeably. |

**No published evidence was found for:**
- derived code compared with generated code for agents;
- the effect of "one canonical way";
- patches attached to diagnostics;
- token use compared across Rails, Laravel and Phoenix.

These remain hypotheses for Kardio to test.

**[I]** Derived code should be cheapest: it adds no file to read, edit or keep in step. Managed generated files are second, if agents are told not to open them. Scaffolds are the most expensive, because every line becomes context. `SKILLS.md` should hold only non-standard rules.

## 4. What Blood offers

**[F]**
- `@derive` is the ["sole AST extension point (no inline macros)"](https://github.com/anomalyco/blood/blob/v0.0.24/docs/style.md). Derivers can emit functions, structs, enums, layers and impls.
- `http` applies [`@derive(Route)` to plain functions](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/http/route_derive_tests.blood). It supports attributes on parameters and carries `needs` and `fails` through. Kardio's notes say no such way is known, so **they need correcting**.
- Compile-time code stops at [50 million steps or 1 million allocations](https://github.com/anomalyco/blood/blob/v0.0.24/docs/blood-defaults.md) by default.
- Tests infer `fails`; [functions declare it](https://github.com/anomalyco/blood/blob/v0.0.24/skills/blood/references/language.md). No inference of `needs` was found.
- The [package guide](https://github.com/anomalyco/blood/blob/v0.0.24/docs/guide/packages.md) describes no build scripts.

**[F] [0.0.24](https://github.com/anomalyco/blood/releases) changes that matter here:**
- Output of external derives is limited by the package's grants. A derived wrapper that calls a helper with `needs` requires a grant.
- `blood rewrite --to` applies upgrade rules, a useful model for Kardio.
- `blood lint --json` has a new format, and `http.Pool` is gone.

| Mechanism | Use for | Strength | Weakness |
|---|---|---|---|
| Derive | Mapping, CRUD, decoding, route adapters, clients | Nothing to maintain | Works from one declaration; compile-time limits |
| Managed codegen | Route table, server entry, browser client | Readable, sees the whole app | Can go stale; larger diffs |
| Checker | Duplicates, drift, missing rows | Precise errors with patches | Writes nothing unless asked |
| Layer | Replacing behaviour | Plain Blood, testable | Needs a stable service interface |

**[N]** To test first:
- a function derive defined by Kardio and used from another package;
- where its errors point;
- build time and binary size;
- editor support;
- what `blood show --expanded` prints for it.

## 5. Ladder of control

| Step | Author writes | On upgrade |
|---|---|---|
| 1. Default | Nothing | Automatic |
| 2. Config key | One line | Automatic, checked |
| 3. Override | One function or layer | Compiler reports a mismatch |
| 4. Eject one unit | Owns that unit | Diff and three-way merge |

**Known failures [F]:**
- Create React App's eject is [one-way and copies everything](https://create-react-app.dev/docs/available-scripts/).
- Phoenix's generated auth has [no automatic upgrade path](https://dashbit.co/blog/a-new-authentication-solution-for-phoenix).
- shadcn/ui's CLI offers [overwrite and diff](https://ui.shadcn.com/docs/cli), with no documented merge.

**Better models [F]:**
- Copier [regenerates the project and reapplies your diff](https://copier.readthedocs.io/en/latest/updating/).
- Rails lets an app [adopt new defaults gradually](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html).

Kardio already hashes generated files and refuses to overwrite edited ones. **[I]** It also needs to store the original version of an ejected unit, so a merge is possible.

## 6. High load

**[F]**
- Microsoft says data stores and remote services are [often the slowest parts](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/best-practices) of an app, and advises fewer round trips and pagination.
- A large SQL [`OFFSET` still computes the skipped rows](https://www.postgresql.org/docs/current/queries-limit.html).
- Go's server has [no read or write timeout](https://pkg.go.dev/net/http) at zero values.
- AWS advises [bounding time in queue and testing far past the breaking point](https://builder.aws.com/content/3Eun1EEyX6p2e3VYNyRLSJzLuMV/using-load-shedding-to-avoid-overload).
- HikariCP recommends [a small pool with threads waiting](https://github.com/brettwooldridge/HikariCP/wiki/About-Pool-Sizing).

**[I] Defaults to adopt:** keyset pagination with a maximum size, explicit batched preloads (`sql.load_many` exists), statement caching, timeouts everywhere, bounded queues and streaming for large bodies.

**[I] Magic to refuse:** lazy loading, model callbacks, unbounded lists and implicit parallel work.

**Benchmarks.** TechEmpower's project was [archived on 24 March 2026](https://github.com/TechEmpower/FrameworkBenchmarks/issues/10932), so it cannot be a living target. Use a [constant request rate](https://github.com/giltene/wrk2), which avoids hiding slow periods, and report p99, errors and overload behaviour. In CI, prefer counts to timings: [`blood profile --compare`](https://github.com/anomalyco/blood/blob/HEAD/docs/guide/perf.md) fails when instructions, allocations or copies increase.

## 7. A boilerplate metric

**Reference tasks**

| Task | Content |
|---|---|
| T1 | CRUD resource with login and an owner-only rule |
| T2 | Background job with retry |
| T3 | Filtered, sorted, paginated list |
| T4 | Add one field to T1 |
| T5 | Override one T1 operation, then upgrade the framework |

T4 and T5 matter most **[I]**: scaffolds look free until the first change.

**What to count**

| Metric | Definition | In CI |
|---|---|---|
| Hand-written lines | Non-blank, non-comment, after formatting; tests separate | Gate |
| Owned generated lines | Scaffolded code the author must maintain | Gate |
| Managed lines | Regenerated, never edited | Report |
| Files touched | Created or edited by the author | Gate |
| Repeated facts | The same field, route or signature stated again | Gate |
| Source tokens | One fixed tokenizer; fairer across languages than lines | Report |
| Agent runs | Success, turns, failed checks, tokens read and written | Nightly report |

**Fair comparison with Rails, Laravel and Phoenix**
- Use the same black-box HTTP acceptance tests for all.
- Pin versions, and use each framework's official generators and documented style.
- Ask someone experienced in each framework to review its solution.
- Publish the solutions, and compare API and HTML variants separately.

**Agent runs** need a pinned model and harness, and at least five runs per task (a starting choice), reported as median and range. Token use can [double between runs of the same task](https://arxiv.org/abs/2604.22750), so it should not block a merge.

## 8. Draft principles

| # | Principle | Forbids | Checked by |
|---|---|---|---|
| 1 | **State each fact once.** | Repeating a field, route or signature | Repeated-facts count |
| 2 | **Derive before generating; generate before scaffolding.** | Scaffolding what a derive can do | Review; owned-lines budget |
| 3 | **Magic runs before the program does.** | Runtime reflection or discovery | `kardio check` |
| 4 | **Effects stay visible.** | Hidden queries, callbacks, ambient state | Compiler rows; query-count tests |
| 5 | **Everything can be explained.** | Behaviour no command can show | Test for each convention |
| 6 | **Take over one piece at a time.** | All-or-nothing eject | T5 |
| 7 | **Safe under load by default.** | Unbounded lists, queues or waits | Overload tests; `check --deploy` |
| 8 | **One way, and errors that repair.** | Competing styles; errors without a location | Diagnostic tests; patches rechecked |

**When principles conflict:**
1. Security and data correctness win.
2. Visible effects come next.
3. Then choose less author code.
4. Performance is a gate: a convenience that breaks a budget becomes opt-in, never the default.

## 9. Proposed wording changes

| Now | Proposed |
|---|---|
| "no reflection magic" | "no runtime reflection; conventions are resolved at build time and can be inspected" |
| "drops runtime magic, hidden globals and boilerplate" | "removes boilerplate at build time, without runtime magic or hidden globals" |
| "generated DTO boilerplate" (excluded) | "no DTOs to write or maintain; request types are derived" |
| "Conventions with a transparent exit" | Keep, and add the four-step ladder |
| "hidden global state" (excluded) | Keep unchanged |

## 10. Requirements

1. A route's signature is written in exactly one place.
2. A plain CRUD resource needs a model, a policy and one route declaration.
3. T4 needs one model edit; Kardio proposes the migration.
4. `kardio explain <symbol>` shows the convention, its source and how to override it.
5. Missing `needs` or `fails` rows come with a patch that passes recheck.
6. Any single operation can be overridden without ejecting others.
7. Ejecting records the original version; upgrades offer a three-way merge.
8. New defaults are versioned and adopted explicitly.
9. List endpoints have a maximum size; relations load only through explicit preloads.
10. Tests can assert the number of queries per request.
11. CI stores T1–T5 baselines and fails on an unapproved increase in gated metrics.
12. Derived and hand-written versions of one endpoint are compared for instructions, allocations and binary size.

**Budgets to set after the first measurement:** gated metrics for T1–T5, allocations and queries per request, p99 at fixed load, successful throughput at overload, check time, clean build time and binary size.

## 11. Risks and questions for the owner

**Risks**
- Blood is pre-alpha, so derive APIs may change.
- Heavy derives may slow builds.
- Line counts can be gamed by dense code; tokens and repeated facts reduce that risk.
- "No compromise on performance" is a goal, not yet a fact.

**Questions**
1. May Kardio prototype function derives for routes, and derives for `kardio.Table`? The second is currently an open decision that needs approval.
2. Where should the single route declaration live: in the route table, or on the handler with a derived table? The second changes the "only route table" rule.
3. Should Kardio move to 0.0.24 before that prototype, given the new grant rules?
4. Is generated auth owned by the app, or are only its screens and data?
5. Who reviews the Rails, Laravel and Phoenix reference solutions?
