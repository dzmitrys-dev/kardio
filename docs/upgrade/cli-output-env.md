# Upgrade Kardio: CLI output environment hardening (Phase 2.1)

Needs Blood 0.0.28. 9 breaks, 8 of them silent. Tested on this repository
(`blood check`, `blood test`, `blood lint` green; see the Phase 2.1 Plan 02
and Plan 06 summaries for the recorded runs). Later Phase 2.1 plans extend this guide.

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [kardio-cli-empty-no-color](#kardio-cli-empty-no-color) | `NO_COLOR=` exported empty in shell or CI setup, expecting plain output | medium | yes | env or flag |
| [kardio-cli-width-clamp-removed](#kardio-cli-width-clamp-removed) | scripts or tests relying on the old 32..100 column clamp or `COLUMNS` cap | low | yes | `--json` or `COLUMNS=80` |
| [kardio-cli-shard-trace-key](#kardio-cli-shard-trace-key) | `request_trace_key(...)` or `RequestTraceKey { ... }` literals | high | no | manual |
| [kardio-cli-fail-closed-profiles](#kardio-cli-fail-closed-profiles) | a profile name outside `dev`/`test`/`prod` (for example `staging` or `production`) | high | yes | manual |
| [kardio-cli-placeholder-secret](#kardio-cli-placeholder-secret) | a `secret_refs` entry resolving to a padded or repeated placeholder of 32+ bytes | high | yes | manual |
| [kardio-cli-start-page-html](#kardio-cli-start-page-html) | a fullstack app whose rendered start page is served at `/` | medium | yes | manual |
| [kardio-cli-encoding-wildcard](#kardio-cli-encoding-wildcard) | an asset client that sends an explicit `q=0` coding plus `*` | medium | yes | none |
| [kardio-cli-conditional-etag](#kardio-cli-conditional-etag) | an asset client that sends `If-Match` or `If-Range` with the advertised etag | medium | yes | none |
| [kardio-cli-pending-upgrade-cleanup](#kardio-cli-pending-upgrade-cleanup) | a WebSocket client whose handshake stalls after staging | medium | yes | none |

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

## kardio-cli-encoding-wildcard

**Changed:** In asset `Accept-Encoding` negotiation, an explicit coding
entry now overrides `*`. `br;q=0, *` no longer serves the Brotli variant;
`gzip;q=0, br;q=0, *` serves neither compressed variant. Plain `*` still
negotiates.

**Search:** nothing in your code. Clients send the header.

**Before:** the first matching entry wins, so `*` accepts `br` despite
`br;q=0`.

**After:** all entries are read first; the explicit entry decides, and `*`
applies only when the coding is absent.

**Keep the old behavior:** not possible — serving a coding the client
refused is the defect.

**Verify:** `GET` an asset with `Accept-Encoding: br;q=0, *`; the response
is not the Brotli variant.

**Why:** Clients could be served a representation they explicitly refused
(WR-11).

**Decision:** 1. Correctness fix — yes. 2. No addition preserves the old
first-match result — yes. 3. No edit needed — yes. 4. Tried on this
repository's asset tests — yes.

## kardio-cli-conditional-etag

**Changed:** Asset conditional headers are judged once, against the
advertised content-hash etag. `If-Match` carrying that etag now passes
instead of failing with 412 from a second check. `If-Range` carrying it
now yields 206 instead of a full 200.

**Search:** nothing in your code. Clients send the headers, usually from a
cache that stored our advertised etag.

**Before:** the file-open check re-judged the same headers against the
file's own etag, which clients never saw.

**After:** the asset check is the only judgement; the clone handed to the
file layer carries no conditional headers.

**Keep the old behavior:** not possible — the second judgement contradicted
the advertised etag.

**Verify:** `GET` an asset with `If-Match` set to its advertised `ETag`;
the status is 200, not 412. With `Range` and `If-Range` set to the same
etag, the status is 206.

**Why:** Two validators disagreed about one advertised etag (WR-18).

**Decision:** 1. Correctness fix — yes. 2. No addition reconciles two
judgements — yes. 3. No edit needed — yes. 4. Tried on this repository's
asset tests — yes.

## kardio-cli-pending-upgrade-cleanup

**Changed:** When a connection closes, its staged WebSocket upgrade is
discarded. Broken handshakes no longer fill the 256-entry pending registry
forever; new upgrades are accepted again once dead entries are gone.

**Search:** nothing in your code.

**Before:** a staged upgrade stayed pending after its connection died, and
the 256 cap then refused every later upgrade.

**After:** the exchange close hook removes the staged entry for that
connection.

**Keep the old behavior:** not possible — a dead entry has no connection to
adopt.

**Verify:** stage an upgrade, close its connection without adopting, then
stage again; the new upgrade is accepted.

**Why:** Broken handshakes permanently exhausted upgrade capacity (WR-16).

**Decision:** 1. Correctness fix — yes. 2. No addition frees dead entries —
yes. 3. No edit needed — yes. 4. Tried on this repository's realtime tests
— yes.

## kardio-cli-empty-no-color

**Changed:** `NO_COLOR` now disables colour only when it is present and non-empty, as
no-color.org says. `NO_COLOR=` (empty) leaves colour enabled on a terminal; previously any
presence disabled it.

**Search:** shell profiles, CI or scripts that export `NO_COLOR=` with an empty value.

**Before:** `NO_COLOR=` produced plain output.

**After:** `NO_COLOR=` produces styled output on a terminal; off a terminal output is plain anyway.

**Keep the old behavior:** set a non-empty value (`NO_COLOR=1`) or pass `--plain`.

**Verify:** with `NO_COLOR=` and a terminal, `kardio check` emits ANSI styling; with `NO_COLOR=1`
or `--plain` it emits no escape bytes. Pipes never emit escapes.

**Why:** an empty variable was treated as set, contradicting the NO_COLOR convention and D-07.

**Decision:** 1. Correctness fix — yes. 2. No addition makes empty mean disabled while
non-empty disables — yes. 3. Set one variable or flag — minutes — yes. 4. Tried on this
repository's tests and a real pty — yes.

## kardio-cli-width-clamp-removed

**Changed:** human output width is the terminal's real size first, then a positive `COLUMNS`,
then 80 columns; the 32..100 clamp is gone. `COLUMNS=500` now uses 500 columns and a narrow
terminal wraps at its real width (for example 40, or 10) instead of being clamped to 32.

**Search:** scripts and tests that assert clamped human output width, or pass `COLUMNS` above
100 or below 32 expecting a clamp. Human layout is not a public contract; use `--json` when
parsing.

**Before:** `COLUMNS=500` laid out at 100 columns and `COLUMNS=10` at 32 columns.

**After:** the real width is used with no cap; wrapping still never truncates messages or hints,
and patches and source lines print whole outside the block. For a fixed width set `COLUMNS=80`
and pipe output.

**Keep the old behavior:** not possible — the clamp ignored the terminal's real width. Use
`--json` for machine parsing or `COLUMNS=80` for the old 80-column default.

**Verify:** at 40 columns messages and hints keep every character and a printed patch still
applies; `COLUMNS=500` lays out at 500 columns.

**Why:** shells often do not export `COLUMNS`, and the clamp hid the real terminal width (D-07).

**Decision:** 1. Correctness fix — yes. 2. No addition reaches the real width while keeping a
hard clamp — yes. 3. Use `--json` or set `COLUMNS` — minutes — yes. 4. Tried on this
repository's tests and a real pty — yes.

## Changed without a break

- Readiness evaluation (WR-08): a check slower than its timeout now reports
  `timeout` by deadline comparison instead of sleeping on the caller thread.
  Status text and detail shape are unchanged, so nothing breaks.
