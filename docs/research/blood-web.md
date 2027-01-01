# What to borrow from blood-web

Research note, 2027-01-01. Read at commit
[`3d09b9d`](https://github.com/anomalyco/blood-web/tree/3d09b9d3a2099c84f9745422fa05c2d1a091cdfa) of
[anomalyco/blood-web](https://github.com/anomalyco/blood-web), the web framework of the Blood team. The map comes from
its README, file list and module comments. Its code was not built or run here. `[I]` marks inference.

## Short answer

- The research of every phase looks at blood-web for what to borrow, next to its other sources.
- It is a good source: same language, same Blood version (`0.0.30`), written by the language's authors, MIT licence.
- It is a poor dependency today. Its README says "do not rely on it. It may change entirely or be removed without notice".
- It is strong where Kardio has nothing yet: islands, server HTML, passkeys, sync. It has no models, app migrations,
  jobs, mail, brokers or admin panel.

## What each phase research does

1. Make a fresh clone and write its commit in `<NN>-RESEARCH.md`. The project changes many times a day, so this map ages.
2. Open the modules in the map below, then search the whole repository for the topic of the phase. New modules may be there.
3. Add a section `## From blood-web` with one row for each thing found: module with a link to the commit, what it does,
   verdict, reason.
4. Use one of four verdicts:
   - **idea**: we write our own code after its design;
   - **code**: we copy it, with the MIT notice and the source commit in the file, and with our own tests;
   - **dependency**: the app or Kardio imports its package. The owner approves each one, and it stays optional;
   - **no**: it does not fit, with the reason.
5. Check a borrowed claim on our side: compile it, test it, and name the command. Its README is not proof.
6. If nothing fits, write that, with the searches you made.

Kardio's own rules win over a borrowed design: least code for the app author, explicit `needs` and `fails`, no cost for
unused modules, SQLite and PostgreSQL alike.

## Map

Paths are in `pkg/` of blood-web.

| Phase | Look at | Question |
|---|---|---|
| 4. Query layer | `web/auth/sql`, `sync/sql` | How one query text serves SQLite and PostgreSQL |
| 5. Views, forms, SEO | `web/ssr`, `web/ssr_stream`, `web/head`, `web/form`, `web/safe`, `web/route`, `web/build` (`assets`, `css`, `check`), `web/http` (`page`, `preload`, `prefetch`), `web/docs` | Typed forms and links, order of `<head>` tags, hashed assets, build-time checks of HTML, links and accessibility |
| 5.1. Interactivity | `web/host`, `web/slots`, `web/diff`, `web/runtime`, `web/query`, `web/remote`, `web/test_app`, `js/` | Can Kardio use its islands instead of its own? Sizes, strict CSP, tests without a browser |
| 5.2. Mail, storage, cache | `web/files`, `web/http` (caching of static files) | Uploads and cache headers; no mail, storage or rate limiter found |
| 6. Login and access | `web/auth`, `web/auth/sql`, `web/http/auth`, `tests/webauthn` | Passkeys with ES256, which Phase 6 waits for; sessions, API tokens, OAuth with PKCE, Argon2id, CSRF |
| 7. Jobs, dev loop, build | `web/dev`, `web/cli`, `web/build` (`prune`, `report`), `sync/sql` | Hot reload behind one stable port, pruning of old assets, rejecting repeated operations; no job queue found |
| 7.1. Load and failure | `examples/showcase/bench`, `sync/` model and simulation tests | How it measures and compares with rivals; tests of failure orders |
| 8. Brokers | Search only | No Redis, Kafka or AMQP code found |
| 9. Realtime | `web/http` (`ws`, `stream`, `sync`), `web/sync`, `sync/`, `crdt/` | Origin check, SSE, catching up after a reconnect, offline edits |
| 10. Admin panel | `web/ui` (`combobox`, `dialog`, `inline_edit`, `popover`, `sortable`, `toast`, `tokens`) | Accessible controls without Alpine.js |
| 11. Microservices | `web/rpc`, `web/derive_wire`, `web/http/rpc` | Typed calls and a schema fingerprint that reveals mismatched versions |
| 12. Hardening | `web/build/check`, `web/docs/llms`, `web/rpc`, `web/auth/webauthn_fuzz_tests` | Static checks, `llms.txt`, typed client, fuzz tests; no OpenAPI module found in `pkg/` |

## Cautions

- "Uses AWS-LC in its tests" does not make a login audited. What we may say is in
  [Load tests and "production-ready"](load-and-production-readiness.md).
- It accepts no outside pull requests. A fix we need there goes in as an issue, or we keep our own copy.
- Copied code is ours to maintain. Small, stable parts such as a parser or a header helper fit better than its
  core, which has "no backward compatibility before 1.0" `[I]`.
- It overlaps with Phases 5, 5.1, 6 and 9. Whether Kardio builds on it, or only learns from it, is the owner's decision
  and still open.
