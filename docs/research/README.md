# Research notes

Background for planned features, written in December 2026. These notes compare other systems and
propose options. They are not decisions and do not describe what Kardio does today: see
[`docs/SPEC.md`](../SPEC.md) for the design and [`ROADMAP.md`](../../ROADMAP.md) for the plan.

The notes use the phase numbers of the time. On 2026-12-27 login and access rules moved from Phase 5
to Phase 6, and old Phases 6, 7, 8 and 9 became 7, 9, 10 and 12. Later that day Phase 5 was split into 5, 5.1 and 5.2,
and Phases 2.1 and 2.2 were added.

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
| [Star invitations](star-invitations.md) | Where and how we may ask for a GitHub star, also through coding agents, and what we never do |
| [Agent playbooks](agent-playbooks.md) | How to write rules and skills that coding agents really follow |
| [Microservices](microservices.md) | Moving a module out of the monolith by configuration |
| [Virtual actors](virtual-actors.md) | Whether Kardio needs an analogue of Microsoft Orleans |
