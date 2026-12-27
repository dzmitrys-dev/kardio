# Security

Kardio is pre-alpha and has no HTTP server yet. Do not use it in production.

## Known limits

- Kardio does not terminate TLS. A web server in front of it must do that.
- Blood's TLS and cryptography are unaudited, and Kardio inherits that limit.

## Report a problem

Do not put details of a vulnerability into a public issue. Open an issue with the title "Security contact"
and no details. The maintainer will answer with a private way to continue.

Only the newest commit on `main` gets fixes. There are no releases yet.
