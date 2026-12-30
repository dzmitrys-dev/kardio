# Upgrade Kardio: Blood 0.0.28 and AWS-LC (Phase 2.2)

Needs Blood 0.0.28. Blood 0.0.26 cannot build this version. 2 breaks, none silent. Tested on this repository and on a
new app with SQLite and with PostgreSQL 17.

Since Blood 0.0.27 a PostgreSQL connection asks for two services: `crypto.Crypto` for the login and `tls.Tls` for an
encrypted connection. The program chooses who does that work. A Kardio app now chooses
[AWS-LC](https://github.com/aws/aws-lc), a C library that Blood downloads and links into your program.

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-blood-0-0-28](#kardio-blood-0-0-28) | any app | high | no | manual |
| [kardio-db-postgres-crypto](#kardio-db-postgres-crypto) | `kardio.Db.Postgres` in your own code | low | no | manual |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install Blood 0.0.28 and the new version of Kardio.
3. Change `package.blood` as the first entry says. Run `blood pkg lock`, then `blood pkg fetch`: it also downloads AWS-LC,
   so later builds need no network.
4. Run `kardio sync`. It writes `app/generated/server.blood` again, with AWS-LC in `main`.
5. Run `kardio check`, `kardio test` and `blood lint`.
6. To go back: restore `package.blood`, `package.lock` and `app/generated/`, and install Blood 0.0.26. No stored data
   changes.

## kardio-blood-0-0-28

**Changed:** every `Grant` names its `source`, SQLite needs the right `.Random`, and an app declares the packages for
cryptography and TLS.

**Search:** `Grant {` and `deps:` in `package.blood`.

**Before:**

```blood
    deps: [
        Dep { name: "sql", source: .Blood, caps: [.Clock] }
    ]
    grants: [
        Grant { via: ["kardio", "http", "tls"], caps: [.Fs] },
        Grant { via: ["kardio", "sql.sqlite"], caps: [.Clock, .Fs, .Stdio] },
    ]
```

**After:** add `source: .Blood` to every `Grant`, delete the `Grant` for `tls`, and add four packages.

```blood
    deps: [
        Dep { name: "crypto", source: .Blood },
        Dep { name: "crypto.awslc", source: .Blood, allow_ffi: true },
        Dep { name: "tls", source: .Blood, caps: [.Fs] },
        Dep { name: "tls.awslc", source: .Blood, allow_ffi: true, caps: [.Fs, .Random] },
        Dep { name: "sql", source: .Blood, caps: [.Clock] }
    ]
    grants: [
        Grant { source: .Blood, via: ["kardio", "sql.sqlite"], caps: [.Clock, .Fs, .Random, .Stdio] },
    ]
```

The `package.blood` of a new app (`kardio new`) has the complete list.

**Keep the old behavior:** stay on Blood 0.0.26 and the older Kardio.

**Verify:** `blood check` passes.

## kardio-db-postgres-crypto

**Changed:** the layer `kardio.Db.Postgres` needs `crypto.Crypto` and `tls.Tls`. The generated `main` provides them. Your
own `main`, script or test must do it too.

**Search:** `Db.Postgres(` outside `app/generated/`.

**After:**

```blood
provide { std.sys.Host, crypto.awslc.Sys, crypto.awslc.Live, tls.awslc.Sys, tls.awslc.Live } {
    provide { kardio.Db.Postgres(config) } { work()? }
}
```

A test can use `crypto.Unaudited` and `tls.Disabled` instead. They are written in Blood, need no download, and
`tls.Disabled` refuses every encrypted connection.

**Verify:** `blood check` passes, and your PostgreSQL tests pass.

## What AWS-LC does not change

- `kardio.Crypto` (passwords, cookies, tokens) still uses Blood's own `std.crypto`, which is unaudited.
- Blood says that its bindings to AWS-LC are unaudited, and it claims no FIPS validation for this build.
- TLS for your visitors stays the job of the web server in front of Kardio.
- There is no AWS-LC build for musl Linux, Windows on ARM and WASM. An app does not link there.

## Changed without a break

- `kardio.Crypto` and `kardio.HttpWorkerHandler.SpoolingSse`: only the Blood version in their comments changed.
- Asset files: Blood now answers 404 for hidden files by default. Kardio still serves `/.well-known`.
