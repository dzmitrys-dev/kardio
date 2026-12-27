# Security

Kardio is pre-alpha. Its HTTP server is new and nobody has audited it. Do not use it in production.

## Known limits

- Kardio does not terminate TLS. A web server in front of it must do that.
- Blood's TLS and cryptography are unaudited, and Kardio inherits that limit.

## Report a problem

Do not open a public issue for a vulnerability. Send a
[private report](https://github.com/dzmitrys-dev/kardio/security/advisories/new). Only the maintainer sees it.

Only the newest commit on `main` gets fixes. There are no releases yet.
