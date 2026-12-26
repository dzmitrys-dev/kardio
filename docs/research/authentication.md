# Authentication for Kardio: generator, OAuth/OIDC and SSO

Researched 2026-12-26 against Blood 0.0.23. This note builds on AUTH-01..06, SEC, CRYPTO and ECO-04. Linked statements are **verified facts**. Statements marked *inference* are our reasoning. Unchecked items are listed at the end.

## Summary

- **Least boilerplate:** the library serves working auth routes and pages. The app owns only its user model, policy and migration, and ejects a handler or view when it needs to change one.
- **This changes AUTH-02**, which currently generates all handlers and views into the app. The owner must approve it.
- **OIDC:** RS256 and ES256 providers are not blocked, but need an adapter that `pkg/jwt` does not ship.
- **SAML:** do not implement it. Connect an OIDC broker.
- **Production:** every path depends on unaudited Blood cryptography. OIDC also adds outbound TLS, which the inbound proxy does not cover.

## What the author writes

This is proposed syntax; none of it exists yet. Counts exclude generated files, secrets and provider consoles.

| Task | Written by hand | Files edited |
|---|---|---|
| Add login | Nothing: run `kardio gen auth`. Production also needs mail settings | 0 (1 for mail) |
| Add Google or GitHub | A section with two values; the button appears automatically | 1: `kardio.toml` |
| Add another OIDC provider | The same, plus `issuer` | 1: `kardio.toml` |
| Protect a route | Nothing: routes require login by default | 0 |
| Make a route public | Move it into a `public` group | 1: `app/routes.blood` |
| Use the current user | One typed `scope` parameter | 1: the handler |
| Restrict by role or owner | One policy function and one call | 2 |
| Tenant SSO through a broker (v1) | One OIDC provider section | 1: `kardio.toml` |
| Native tenant SSO (later) | One setting naming the organization model, plus a generated migration | 1; then 0 per tenant, because connections are data |
| Change the login page | `kardio gen auth --eject login`, then edit | 1 |

```toml
[auth.providers.google]
client_id = "env:GOOGLE_CLIENT_ID"
client_secret = "env:GOOGLE_CLIENT_SECRET"
```

Library routes must stay visible: `kardio routes` and `kardio map` list them with a built-in marker, as already decided for health routes.

## What Blood allows today

| Fact | Consequence |
|---|---|
| `pkg/jwt` has HMAC and EdDSA. RSA and NIST ECDSA are out of scope, but `verify_with` accepts a caller's verifier ([README, v0.0.23](https://raw.githubusercontent.com/anomalyco/blood/v0.0.23/pkg/jwt/README.md)) | RS256 and ES256 ID tokens cannot be verified out of the box |
| `pkg/tls` has public [`rsa_pkcs1_verify`](https://raw.githubusercontent.com/anomalyco/blood/v0.0.23/pkg/tls/rsa.blood) and, on the dev branch, [`ecdsa_verify`](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/tls/ecdsa.blood) | *Inference:* a small adapter closes the gap. JWS `r‖s` signatures need conversion to DER |
| `pkg/jwt` does not fetch JWKS ([README](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/jwt/README.md)) | Kardio owns key fetching, caching and rotation |
| `std.crypto` has Argon2id, HMAC, HKDF, AEAD and Ed25519, and says not to use it in production ([directory](https://github.com/anomalyco/blood/tree/dev/std/crypto), [README](https://raw.githubusercontent.com/anomalyco/blood/dev/std/crypto/README.md)) | Local passwords are feasible but unaudited |
| `pkg/tls` is unaudited; its x509-limbo suite lists 21 `false_accept` cases ([README](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/tls/README.md)) | Calls to identity providers inherit this risk |
| The `pkg/xml` README mentions neither canonicalization nor XML signatures ([README](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/xml/README.md)) | SAML would need a new security-critical stack |

OIDC Core lets a client rely on TLS server validation instead of the signature when the ID token comes directly from the token endpoint ([section 3.1.3.7](https://openid.net/specs/openid-connect-core-1_0.html)). We advise against relying on this, because it puts all trust in the unaudited TLS client. It also does not cover back-channel logout, whose tokens [must be signature-checked](https://openid.net/specs/openid-connect-backchannel-1_0.html).

## Comparison

The last column is *inference* unless linked.

| System | Best idea | Cost or regret |
|---|---|---|
| [Rails 8 generator](https://www.bigbinary.com/blog/rails-8-introduces-a-basic-authentication-generator) | Small, readable, database sessions | No sign-up flow |
| [Devise](https://github.com/heartcombo/devise) | Works from the library; copies views and controllers on demand | Its README tells Rails beginners not to use it |
| [Phoenix `phx.gen.auth`](https://phoenix.hexdocs.pm/mix_phx_gen_auth.html) | Magic links, scopes, sudo mode | Generated code is not updated; enumeration is not prevented by default |
| [Laravel starter kits + Fortify](https://laravel.com/docs/13.x/starter-kits) | Logic in a library, small app-owned actions; optional WorkOS variant | UI code still lives in the app |
| [Socialite](https://laravel.com/docs/13.x/socialite) | Small OAuth API | Account linking is left to the app |
| [Better Auth](https://better-auth.com/docs/plugins/sso) | Plugins, including OIDC and SAML SSO | [Five pages of advisories](https://github.com/better-auth/better-auth/security/advisories) |
| Auth.js | Provider catalogue | Now receives [security fixes from the Better Auth team](https://better-auth.com/blog/better-auth-joins-vercel) |
| [Lucia](https://github.com/lucia-auth/lucia/discussions/1707) | Teaches sessions as ordinary code | Retired: adapters were a burden, and the library was too thin to justify upkeep |
| [Ory Kratos](https://www.ory.com/docs/kratos/ory-kratos-intro) / [Hydra](https://www.ory.com/docs/hydra) | Headless identity / OAuth2 and OIDC server | You build the UI and run more services |
| [Keycloak](https://www.keycloak.org/docs/latest/server_admin/index.html) | Brokering, organizations, domain routing | Heavy beside a single-binary app |
| [Zitadel](https://zitadel.com/docs/guides/integrate/identity-providers/introduction) | Per-organization OIDC and SAML brokering | A separate service |
| [SuperTokens](https://supertokens.com/docs/references/how-supertokens-works) | The app's backend fronts a private core | Two SDKs and a service |
| [WorkOS](https://workos.com/docs/sso/guide) | One API for enterprise SSO | Hosted dependency |
| [django-allauth](https://docs.allauth.org/en/latest/socialaccount/configuration.html) | Safe defaults: no email-based login, tokens not stored | Many settings |
| [Spring Security](https://docs.spring.io/spring-security/reference/servlet/oauth2/login/core.html) | Presets need only client ID and secret | Large configuration surface |
| [ASP.NET Core Identity](https://learn.microsoft.com/en-us/aspnet/core/security/authentication/customize-identity-model?view=aspnetcore-10.0) | Default UI in a library; [scaffold to customise](https://learn.microsoft.com/en-us/aspnet/core/security/authentication/scaffold-identity?view=aspnetcore-10.0) | Schema tied to its ORM model |

**Best models to borrow:** library defaults with ejection (ASP.NET Core Identity, Devise), small policy hooks (Fortify), scopes and sudo mode (Phoenix), two-value presets (Spring), and linking defaults (allauth).

**Which split ages best.** Phoenix developers must port fixes to generated code themselves. For example, [1.8.12](https://raw.githubusercontent.com/phoenixframework/phoenix/v1.8/CHANGELOG.md) fixed a `return_to` key that survived login; a dependency upgrade does not fix existing apps. *Inference:* the less code is generated, the more fixes arrive through an upgrade. Minimal boilerplate and safe ageing point to the same design.

## OAuth and OIDC login

[RFC 9700](https://www.rfc-editor.org/rfc/rfc9700.html) (BCP 240, January 2025) is the baseline. OAuth 2.1 is still an [Internet-Draft, revision 18](https://datatracker.ietf.org/doc/draft-ietf-oauth-v2-1/), dated 11 December 2026.

- **Flow:** always use the code flow with S256 PKCE, one-time `state`, and `nonce` for OIDC. RFC 9700 only recommends PKCE for confidential clients.
- **Mix-up defence:** store the expected issuer with each attempt and abort on mismatch.
- **GitHub:** it needs its own preset, because its guide documents [PKCE and a user API call](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps), not an ID token.
- **Token purpose:** type every one-time token by purpose. A critical Better Auth flaw accepted an [OAuth state value as a magic-link token](https://github.com/better-auth/better-auth/security/advisories/GHSA-965c-763c-88jm).
- **Identity key:** use `(connection, issuer, subject)`, never email. Google says to [use `sub`](https://developers.google.com/identity/openid-connect/openid-connect). Microsoft says [never to use `email` for authorization](https://learn.microsoft.com/en-us/entra/identity-platform/claims-validation). Better Auth omitted the connection, so a [copied issuer could sign in as another provider's user](https://github.com/better-auth/better-auth/security/advisories/GHSA-mx9r-x6ww-qjw9).
- **Linking:** if the email already exists, require sign-in and explicit linking after recent authentication.
- **Provider tokens:** discard by default. If kept, encrypt them and serialise refreshes, because reuse of a rotated token can [revoke the active one](https://www.rfc-editor.org/rfc/rfc9700.html).
- **Back-channel logout:** store `iss`, `sub` and `sid` with each session, shared between processes. Spring's in-memory default [needs replacing in a cluster](https://docs.spring.io/spring-security/reference/servlet/oauth2/login/logout.html).

## Enterprise SSO

| Concern | Kardio | Broker |
|---|---|---|
| OIDC login | Generic client | Optional |
| Tenant connections, domain routing, JIT provisioning | Later | Until then |
| SAML | Never in core | Yes |
| SCIM | Later, as a package | Yes |

SAML's risk is structural. In ruby-saml, two XML parsers read one document differently, which [allowed authentication bypass](https://blog.github.com/security/sign-in-as-anyone-bypassing-saml-sso-authentication-with-parser-differentials/). Later research found [further bypasses](https://portswigger.net/research/the-fragile-lock) through canonicalization errors and namespace confusion.

[Ory Polis](https://github.com/ory/polis) (Apache-2.0) exposes SAML as OAuth 2.0 or OIDC and supports SCIM. *Inference:* one broker gives v1 apps SAML with a single provider section.

For native tenant connections, only organization administrators may create them, and domains must be proven by DNS. Authorize by organization ID, not email domain, as [WorkOS advises](https://workos.com/docs/sso/guide). JIT provisioning grants the lowest role. It does not remove departed employees; that is [SCIM's](https://www.rfc-editor.org/rfc/rfc7644.html) job (*inference*).

## High load

| Session storage | Read cost | Revocation | Use |
|---|---|---|---|
| Signed cookie only | None | Not until expiry | Opt-in |
| Database | One indexed read | Immediate | **Default** |
| Redis | One network read | Immediate | Later |
| Database + short in-process cache | Mostly memory | Bounded by TTL | One setting for high load |

Better Auth documents the same trade-off: revoked sessions [may stay active until the cache expires](https://better-auth.com/docs/concepts/session-management). Sensitive actions must bypass the cache.

- **Argon2id:** OWASP's minimum is [19 MiB, two iterations, one lane](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html). Blood runs lanes [on the calling thread](https://raw.githubusercontent.com/anomalyco/blood/dev/std/crypto/argon2.blood), so extra lanes bring no speed-up. Give hashing its own concurrency limit; eight hashes use about 152 MiB. Waiting requests still hold workers, so keep the queue short and return 503 on overflow.
- **Rate limits:** OWASP ties the failure counter [to the account, not the IP](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), and warns that lockout enables denial of service. Use both keys, growing delays and atomic updates, and check before hashing.
- **Stampedes:** share one in-flight load per session or JWKS key, limit refreshes caused by unknown key IDs, and keep previous signing keys during rotation.

## Recommendation

| Stage | Content |
|---|---|
| v1 core | Password or magic-link login, verification, reset, session revocation, sudo mode, API tokens |
| v1, by configuration | Generic OIDC, Google and GitHub presets, TOTP with recovery codes |
| v1, gated | Passkeys, once ES256 is proven; WebAuthn's example [accepts EdDSA, ES256 and RS256](https://www.w3.org/TR/webauthn-3/) |
| Later | Tenant connections, back-channel logout, SCIM, Redis sessions |
| Not in core | SAML, acting as an identity provider |

### What `kardio gen auth` writes

```text
app/routes.blood                 updated: mounts auth, adds a public group
app/models/user.blood            app-owned user
app/models/auth_policy.blood     who may register, sign in or link
migrations/NNNN_create_auth.sql  users, sessions, identities, one-time tokens
tests/auth_tests.blood           lifecycle smoke test
kardio.toml                      updated: [auth]
```

Identities are in the first migration, so adding a provider never needs another one. Handlers, pages, mail, hashing, tokens, OIDC and rate limits stay in the library.

**Override in this order:** configuration, `auth_policy.blood`, ejecting one handler or view, then replacing `kardio.Auth` through `provide`. Ejected handlers still call library functions, so protocol fixes keep arriving.

**Opt out** by not running the generator. Sessions and OIDC also work alone.

**Updates:** the generated-files manifest already stores hashes. Add a template version, `--diff`, and security notices in `kardio check` for outdated ejected files.

### Phase dependencies

Phase 2 provides sessions, CSRF, crypto and the hashing limiter. Phase 3 provides tables and the outbox. Phase 5 delivers auth, Phase 6 queued mail and pruning, and Phase 7 faster cross-process revocation.

There is one ordering problem. Sending reset mail inline makes known addresses respond more slowly, which reveals accounts (*inference*). Phase 5 needs a minimal outbox sender before Phase 6 queues exist.

### Testable requirements

1. After `kardio gen auth`, login works in tests, and the app passes check, test and lint with no edits.
2. Adding a preset provider changes only `kardio.toml`.
3. A new route requires login unless it is in a public group.
4. Library auth routes appear in `kardio routes` and `kardio map`.
5. Ejecting one screen changes only that screen's files; others stay in the library.
6. `kardio check` rejects a route whose `needs` chain reaches password hashing without a rate limit.
7. `kardio check` rejects credential changes outside a sudo group.
8. `kardio check` rejects non-HTTPS issuers, literal secrets and email-based auto-linking.
9. One-time tokens fail for any other purpose, and concurrent use succeeds once.
10. Login, registration and reset respond identically for known and unknown accounts.
11. Session IDs change on login and privilege change; password reset revokes other sessions.
12. OIDC rejects a wrong issuer, audience, nonce, state, expiry, algorithm or signature.
13. RS256 and ES256 adapters pass published vectors, including malformed signatures.
14. Under a login flood, hashing stays within its limit and other routes keep serving.
15. A revoked session stops working within the configured cache TTL.

Static checks cannot prove provider behaviour, equal timing or correct custom policies.

## Risks

- **Unaudited cryptography:** correct flows do not make auth production-ready. Delegating login removes password hashing but adds outbound TLS.
- **Hidden behaviour:** library routes are less visible than generated code. Introspection and ejection are therefore mandatory parts of the design.
- **Adapter ownership:** `pkg/tls` describes PKCS#1 v1.5 as certificate-only. Agree JWT use upstream, or preferably add native support to `pkg/jwt`.
- **Private brokers:** Blood's HTTP client [refuses private addresses and plain HTTP by default](https://raw.githubusercontent.com/anomalyco/blood/dev/pkg/http/README.md), so internal brokers need a narrow exception.

## Open questions for the owner

1. May AUTH-02 change from generating everything to library defaults with ejection?
2. Is password or magic link the default? We suggest password, because magic links make mail delivery a login dependency.
3. Should `kardio check --deploy` warn or fail while Blood cryptography is unaudited?
4. May v1 ship OIDC on the adapter, or must it wait for upstream support?
5. Should tenant OIDC leave ECO-04 for a named post-v1 milestone?
6. In API mode, should the generator offer only bearer tokens?

## Not verified

- No adapter or proposed syntax was compiled. `ecdsa_verify` was read on the dev branch, not at the 0.0.23 tag.
- Whether Blood can lower library-mounted routes and ejected overrides as described needs a prototype.
- Argon2id speed in Blood was not measured.
- Sign in with Apple is believed to need an ES256-signed client secret; Apple's page could not be read. It is not counted among the two-value presets.
- The Socialite entry comes from earlier project research. The Keycloak entry is based on its documentation outline.
- Login UX in ChatGPT, Gemini and Claude.ai was not benchmarked. Do this before designing the default pages.
