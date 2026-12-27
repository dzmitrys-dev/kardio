# Upgrade Kardio: CLI output environment hardening (Phase 2.1 batch A)

Needs Blood 0.0.25. 4 breaks, 3 of them silent. Tested on this repository
(`blood check`, `blood test`, `blood lint` green; see the Phase 2.1 Plan 02
summary for the recorded runs). Later Phase 2.1 plans extend this guide.

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-cli-shard-trace-key](#kardio-cli-shard-trace-key) | `request_trace_key(...)` or `RequestTraceKey { ... }` literals | high | no | manual |
| [kardio-cli-fail-closed-profiles](#kardio-cli-fail-closed-profiles) | a profile name outside `dev`/`test`/`prod` (for example `staging` or `production`) | high | yes | manual |
| [kardio-cli-placeholder-secret](#kardio-cli-placeholder-secret) | a `secret_refs` entry resolving to a padded or repeated placeholder of 32+ bytes | high | yes | manual |
| [kardio-cli-start-page-html](#kardio-cli-start-page-html) | a fullstack app whose rendered start page is served at `/` | medium | yes | manual |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install the new version. Run `kardio check` and apply its patches.
3. Search for each entry of the table and change your code. Look at wrappers
   and tests too. Then run `kardio check`, `kardio test`, `blood lint`.
4. Do the "Verify" step of each silent change.
5. To go back: reinstall the previous version. Nothing here changes stored
   data; only startup/config acceptance changes.

## kardio-cli-shard-trace-key

**Changed:** `RequestTraceKey` gains a `pub shard_id: u64` field (last, so
positional literals fail loudly) and `request_trace_key` becomes
`request_trace_key(meta, shard_id: u64)`.

**Search:** `request_trace_key(`. It does not find aliased wrappers.

**Before:**

```blood
let key: RequestTraceKey = request_trace_key(meta)
```

**After:**

```blood
let key: RequestTraceKey = request_trace_key(meta, shard_id)
```

**Keep the old behavior:** not possible — identical conn/request/start ids on
two shards could swap trace contexts, which is the defect being removed.

**Verify:** `blood check` passes; two shards with identical ids keep distinct
contexts (see the `trace keys are shard qualified` test).

**Why:** Telemetry keys crossed shards and trace ids could swap between
requests (WR-01).

**Decision:** 1. Security/correctness fix — yes. 2. An addition cannot
distinguish colliding keys — yes. 3. Manual edit per call site, minutes —
yes. 4. Tried on this repository's seed and tests — yes.

## kardio-cli-fail-closed-profiles

**Changed:** A selected profile outside `dev`/`test`/`prod` is rejected by
`kardio check` effective-config resolution (`kardio::config::invalid`) and
fails closed at startup (`kardio::config::unknown_profile`) instead of
starting with a temporary ephemeral key. Only exactly `dev` may use an
ephemeral key.

**Search:** `profile = "` in `kardio.toml`, and `Some("staging")` /
`Some("production")` overrides in code. It does not find profiles chosen by
generated code outside this repo.

**Before:** `[app] profile = "staging"` with no secret refs starts with a
generated ephemeral key.

**After:** the same config is rejected before startup; use `prod` with
`secret_refs`, or `dev` for local ephemeral keys.

**Keep the old behavior:** not possible — an unrecognised profile must never
silently weaken the startup security posture.

**Verify:** `kardio check` reports the invalid profile; a `staging` app
process fails at startup with `kardio::config::unknown_profile` and never
issues an ephemeral key.

**Why:** Unknown profiles (`staging`, `production`) silently received a
temporary key (WR-06).

**Decision:** 1. Security fix — yes. 2. No addition preserves both the name
and fail-closed startup — yes. 3. Rename the profile or add refs — minutes —
yes. 4. Tried on this repository's seed and tests — yes.

## kardio-cli-placeholder-secret

**Changed:** Placeholder detection in bootstrap and `kardio check --deploy`
now catches padded and repeated placeholders of 32+ bytes. It matches exact
literals, repeated tokens such as `change-me-change-me-...` or `testtest...`,
and distinctive-token substrings. The secret value is never printed.

**Search:** your `env:` variable names for `secret_refs` entries. Search
cannot see environment values.

**Before:** `change-me-change-me-change-me-change-me` (39 bytes) passes both
startup and `check --deploy`.

**After:** startup fails with `kardio::security::secret_placeholder` and
`kardio check --deploy` reports the same code; the value appears in neither
the message, the hint, nor any patch.

**Keep the old behavior:** not possible — accepting a known placeholder as a
production secret is the defect.

**Verify:** `kardio check --deploy` fails closed with
`kardio::security::secret_placeholder` and no echo of the value; a real
32+ byte secret passes.

**Why:** Long placeholder secrets were accepted as production secrets
(WR-07).

**Decision:** 1. Security fix — yes. 2. No addition makes a placeholder safe
— yes. 3. Set a real secret — minutes — yes. 4. Tried on this repository's
seed and tests — yes.

## kardio-cli-start-page-html

**Changed:** The scaffolded fullstack index action now returns
`kardio.Html`, so `/` is served as `text/html; charset=utf-8` instead of
`text/plain`. Code that compiled and ran before now serves a different
content type at the same route.

**Search:** `pub fn index() -> str` in `app/actions/index.blood`, and any
client, cache or test that expects `text/plain` from `/`.

**Before:**

```blood
pub fn index() -> str {
    app.views.render()
}
```

**After:**

```blood
pub fn index() -> kardio.Html {
    kardio.Html { body: app.views.render() }
}
```

**Keep the old behavior:** return `str` from the handler. Lowering then
serves the body as text again.

**Verify:** `GET /` carries `Content-Type: text/html`; the scaffold smoke
test asserts it.

**Why:** The start page is an HTML document but was served as plain text,
so browsers received the wrong document type (WR-15).

**Decision:** 1. Correctness fix — yes. 2. No addition changes the content
type of a `str` return without breaking the text contract — yes. 3. Change
one signature and wrap the body — minutes — yes. 4. Tried on this
repository's seed, its tests and a new-app smoke build — yes.

## Changed without a break

- Readiness evaluation (WR-08): a check slower than its timeout now reports
  `timeout` by deadline comparison instead of sleeping on the caller thread.
  Status text and detail shape are unchanged, so nothing breaks.
