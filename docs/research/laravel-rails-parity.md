# What is missing next to Laravel and Rails

Research note, 2026-12-31. Labels: **[V]** read in the linked source, mostly through a tool that summarizes pages, so check
the wording before you quote it; **[I]** our inference; **[N]** not verified.

## Short answer

- No phase alone makes Kardio "as productive as Laravel or Rails". That needs a measurement and apps of other people.
- "A complete framework" is honest after Phase 10, with the additions below.
- Phase 8 (brokers) and Phase 11 (microservices) are not needed for it, so they come last.

## The market moved

- [Laravel for Rust](https://laravel.com/blog/introducing-laravel-for-rust) went into beta on 1 December 2026, with compile-time checks and
  skills for agents. **[V]**
- [Loco](https://github.com/loco-rs/loco/blob/master/CHANGELOG.md), the "Rails of Rust", reached 1.0 on 25 July 2026. **[V]**
- So "like Laravel, compiled, made for agents" is not unique. Effects and failures visible in the signature still are different. **[I]**

## Gaps

| Capability | Rails | Laravel | Kardio |
|---|---|---|---|
| Error page in development | [console, breakpoints](https://guides.rubyonrails.org/debugging_rails_applications.html) | [Telescope](https://laravel.com/docs/13.x/telescope) | added to Phase 5 |
| Tests in a browser | [system tests](https://guides.rubyonrails.org/testing.html) | Dusk | added to Phase 5.1 |
| Teams and invitations | no | [starter kits](https://laravel.com/docs/13.x/starter-kits) | added to Phase 6 |
| Tutorial from an empty folder to a deployed app | [yes](https://guides.rubyonrails.org/getting_started.html) | not checked | added to Phase 7 |
| Load and failure tests | not checked | not checked | new Phase 7.1 |
| Packages of other people | gems | packages | contract added to Phase 10 |
| Seeds and console | yes | yes | moved from Phase 7 to 3.1: authors need them daily |
| MySQL | yes | yes | later (`DBX-01`); Blood has no driver |
| Search, payments | gems | Scout, Cashier | guides first, no core module |

## What users say

- [Rails survey 2026](https://railsdeveloper.com/survey/2026): 49% work alone or in teams of 2 to 4. Weak spots are JavaScript, jobs and login. **[V]**
- [State of Laravel 2026](https://stateoflaravel.com): MySQL 79%, Filament 49%, debug toolbars 62%. **[V]**
- No survey was found that asks why these frameworks are productive. **[N]**

## What is known about agents

- On the same API, agents did [better with Express and Flask than with Django and FastAPI](https://arxiv.org/html/2605.06445). Conventions do not help
  agents by themselves. **[V/I]**
- In a [test of 12 frameworks](https://nolanlawson.com/2026/10/28/the-ai-cost-of-javascript-frameworks/) unknown ones cost more. Expect this for Kardio. **[V/I]**
- Rails published [504 runs for $491](https://rubyonrails.org/2026/8/13/agents-on-rails-the-first-benchmark-report). **[V]**
- Developers [felt 20% faster and were 19% slower](https://metr.org/blog/2025-07-10-early-2025-ai-experienced-os-dev-study/). Measure, do not ask. **[V]**

## What we may say, and when

| After | Claim |
|---|---|
| Phase 5.2 | "Usable for a hobby app"; with accounts after Phase 6 |
| Phase 7 with its additions | "Small production apps, with stated risks" |
| Phase 10 with its additions | "A complete framework", still before 1.0 |
| Phase 12, the study below, three apps of other people | "Comparable with Laravel and Rails on these tasks" |

What we may say about load is in [Load tests and "production-ready"](load-and-production-readiness.md).

Outside our control: Blood is [pre-alpha and promises no compatibility before 1.0](https://github.com/anomalyco/blood/blob/v0.0.28/README.md). We found
no framework that was accepted for production on a language this young. **[V/N]**

## The study

Take the five reference tasks of Phase 12, and add a file upload, a webhook and a planted bug.

- Kardio, Rails and Laravel; two fixed models; five runs per task; the same hidden tests; the official agent tools of each.
- Count passed tasks, help from people, cost, time, files, hand-written lines and security defects.
- "Comparable" means: at most 15 points fewer passed tasks than the better rival, including the confidence interval; at most
  1.5 times its cost and time; no more hand-written lines and no more security defects.
- Publish failures too. Run a pilot after Phase 6. The full study costs roughly $230 to $1,200 **[I]**; the owner approves it first.

**An app of our own.** Proposal: a board that rebuilds public Blood packages for each Blood release and shows what broke. It
needs login, jobs, webhooks, mail and an admin. Where it runs is an open decision of the owner, because the project pays for no hosting.
