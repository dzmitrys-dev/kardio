# Research notes

Background for planned features, written in December 2026. These notes compare other systems and
propose options. They are not decisions and do not describe what Kardio does today: see
[`docs/SPEC.md`](../SPEC.md) for the design and [`ROADMAP.md`](../../ROADMAP.md) for the plan.

The notes use the phase numbers of the time. On 2026-12-27 login and access rules moved from Phase 5
to Phase 6, and old Phases 6, 7, 8 and 9 became 7, 9, 10 and 12. Later that day Phase 5 was split into 5, 5.1 and 5.2,
and Phases 2.1 and 2.2 were added. On 2026-12-31 Phases 3.2 and 7.1 were added, and Phases 8 and 11 moved to the end of the order.
On 2027-01-01 Phase 13 was added.

Code samples are sketches and have not been compiled, unless a note marks them as compiled.

| Note | Question |
|---|---|
| [Magic and performance](magic-and-performance.md) | How to leave app authors and coding agents as little code to write as possible |
| [Views and interactivity](views-and-interactivity.md) | How pages are written, generated and updated, which JavaScript fits in, and why the admin has no Alpine.js |
| [Terminal UI in the CLI](cli-tui.md) | Where the CLI uses `pkg/tui`, and what scripts and agents get instead |
| [Authentication](authentication.md) | Login generator, OAuth, OIDC and enterprise SSO |
| [Authorization](authorization.md) | One rule for both a record check and a list filter |
| [Jobs and messaging](jobs-and-messaging.md) | Job queue backends, events and message brokers |
| [Local development and deployment](local-development.md) | Whether Kardio needs an analogue of .NET Aspire, and what must never run in production |
| [Cloud patterns](cloud-patterns.md) | What to borrow from Spring Cloud, Consul and similar systems, and which batteries are missing |
| [Presenting Kardio and linq](presentation.md) | How to write a README, a site and release notes that people trust and find |
| [Stability policy](stability-policy.md) | What may change, how long a warning lasts, and when 1.0 comes |
| [Upgrades and releases](upgrades-and-releases.md) | Upgrade guides for people and agents, `kardio upgrade`, changelog, releases and CI checks |
| [Launch and adoption](launch-and-adoption.md) | Where Kardio can be shown, compared and listed, in which order, and what really brings users |
| [Star invitations](star-invitations.md) | Where and how we may ask for a GitHub star, also through coding agents, and what we never do |
| [Agent playbooks](agent-playbooks.md) | How to write rules and skills that coding agents really follow |
| [Load tests and "production-ready"](load-and-production-readiness.md) | How to test load and failure, and what we may claim at each step |
| [Database connections](database-connections.md) | When an app needs a connection pooler, which one, and what Kardio must change first |
| [Twelve-factor](twelve-factor.md) | Which of the twelve factors an app meets, and what we change or refuse |
| [Next to Laravel and Rails](laravel-rails-parity.md) | What is missing for a complete framework, and how to compare honestly |
| [Microservices](microservices.md) | Moving a module out of the monolith by configuration |
| [What to borrow from blood-web](blood-web.md) | What the research of each phase checks in the framework of the Blood team |

## Reports from the research blocks

The block reports and the cross-index synthesize the notes in `research_notes/`. They are research
inputs, not decisions: none of the new requirement IDs they propose is approved
(`.planning/REQUIREMENTS.md`: 232 v1 requirements, 0 unmapped).

| Report | Question |
|---|---|
| [Borrowing from Rails, Laravel, Phoenix and Loco](../../reports/Заимствования у Rails Laravel Phoenix Loco.md) | What Kardio borrows from mature frameworks, and what it rejects |
| [Validation, pipes, interceptors and guards](../../reports/Валидация пайпы перехватчики гарды.md) | Where validation and request boundaries live in Blood |
| [Blazor approaches for Kardio](../../reports/Подходы из Blazor для Kardio.md) | What Kardio borrows from Blazor components, forms and WASM, and why no server circuit |
| [State management for Blood views](../../reports/Стейт менеджмент для Blood views.md) | Who owns view state without a client store or server-held UI state |
| [Multitenancy, annotations, i18n, CMS and ABP](../../reports/Мультитенантность аннотации i18n CMS ABP.md) | Tenant scope, model descriptors, SEO-aware i18n and CMS boundaries |
| [ORM over linq-blood-lang](../../reports/ORM на базе linq-blood-lang.md) | What `linq` v0.4.1 gives Phase 4 and the remaining Kardio-side gaps |
| [Resolving ID collisions](../../reports/Разрешение коллизий идентификаторов.md) | One canonical register for the proposed IDs and resolved design conflicts |
| [Sceptical phase verification](../../reports/Дисциплина проверки каждой фазы.md) | How each phase is checked on a realistic app with adverse paths, architecture and agent gates |
