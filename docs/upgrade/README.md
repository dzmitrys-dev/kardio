# Upgrade guides

One file for each version that breaks something: `0.2.md` leads from 0.1 to 0.2. If you skip versions, read the
guides in order. `0.1.md` is the baseline for the first release (0.1.0). [STABILITY.md](../../STABILITY.md) says what can break
and when.

People and coding agents read the same text. `kardio upgrade` plans or applies one version step;
a guide names each step it cannot apply automatically.

## Guides

- [0.1.0 first release (baseline)](0.1.md) — the breaking changes carried by the first release,
  with links to the detailed guides.
- [CLI output environment hardening (Phase 2.1)](cli-output-env.md) —
  shard-qualified trace keys, fail-closed profiles, long placeholder secrets, `NO_COLOR` empty-value
  behaviour, and real terminal width without the old clamp.
- [Startup bundle, database readiness and 500 diagnostics (Phase 2.2)](startup-bundle.md) —
  `app/startup.blood` `pub bundle Services`, database-aware `/health/ready`, and 500 logging
  with `dev` response detail.
- [Middleware with a closure, profiles and logs of a deploy](middleware-and-deploy.md) — `next(req)`,
  `[profiles.<name>.db]`, `KARDIO_PROFILE`, a stricter `check --deploy`, and events on stdout.
- [Log events on stdout and the `[log] level` setting (Phase 3.1)](log-stdout.md) —
  log events on stdout, the `[log] level` filter and `KARDIO_LOG_LEVEL` override.
- [Production foundations (Phase 3.2)](production-foundations.md) — production-start
  refusal with exit 2, PID spool naming, the `pool_size` default, and the `crypto.Crypto`
  (AWS-LC) backend move.
- [Blood 0.0.30](blood-0.0.30.md) — `caps: [.Random]` for `crypto.awslc`, and `adopt_buffered` without `fd`.
- [One command starts the app (Phase 3.3)](one-command-dev.md) — `kardio dev`
  starts the app and its database, `kardio db seed` runs author factories,
  and the console read-only guard; no breaks, one internal `kardio.Db.Memory`
  change.

## Owner release procedure

The owner cuts a release. The workflow never publishes.

1. Promote `## Unreleased` in `CHANGELOG.md` to `## <version> - <date>`.
   Add `docs/upgrade/<major.minor>.md` when the section has `**Breaking:**`
   entries. `release-notes.mjs --check` enforces this for released headings.
2. Run every command in `verify` in `presentation.json`, then
   `node scripts/release-notes.mjs --check --tag v<version>`,
   `node scripts/api-snapshot.mjs --check`,
   `node scripts/upgrade-last-release.mjs`, and
   `node scripts/check-schemas.mjs`.
3. Create an annotated, signed tag yourself. Tag signing is an owner
   process and a repository ruleset matter. The workflow verifies the tag
   exists with `--verify-tag`; it cannot verify the signature without the
   owner's public key. That limitation is recorded here. Machine signature
   verification is a separate owner-approved task.
4. Push the branch and the tag together:
   `git push --atomic origin main v<version>`.
5. The `Release` workflow runs all checks in a read-only `verify` job and
   then creates a draft GitHub Release from the changelog section, with
   `STABILITY.md` and `docs/upgrade/*.md` attached. Nothing is published
   automatically.
6. Read the draft, check the notes and the attached files, and publish it
   yourself. Never move or delete a published tag.

## Write a guide

- An entry comes in the same push as the change.
- A new file gets a link under "Guides" above.
- An id is `kardio-<version-or-area>-<what>` with hyphens only, because it is also the link. It never changes
  and is never reused. Use `kardio-cli-<what>` for the pre-release CLI area and `kardio-0-2-<what>` for a
  later 0.2 release; existing anchors such as `cli-output-env.md` keep their published ids.
- Inside a group of the same impact, silent changes come first. Silent: it compiles and then behaves differently.
- State a time only if you measured it, with the name of the app.

## Template

````markdown
# Upgrade Kardio from <old> to <new>

Needs Blood <version>. <n> breaks, <n> of them silent. Tested on <app and commit>.

| Entry | Affects you if you use | Impact | Silent | Fix |
|---|---|---|---|---|
| [<id>](#<id>) | <exact name> | high, medium or low | yes or no | automatic, partly or manual |

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Install the new version. Run `kardio check` and apply its patches.
3. Search for each entry of the table and change your code. Look at wrappers and tests too. Then run
   `kardio check` and `kardio test`.
4. Do the "Verify" step of each silent change.
5. To go back: <command>. <What cannot be undone.>

## <id>

**Changed:** <one sentence with the exact name>

**Search:** `<rg pattern>`. It does not find <aliases, wrappers>.

**Before:** <sample and its result>

**After:** <sample and its result>

**Keep the old behavior:** <code, or "not possible">

**Verify:** <command or test, and what you see>

**Why:** <one sentence and a link>

**Decision:** <the four answers from STABILITY.md>

## Changed without a break

- `<name>`: <what changed, and why it breaks nobody>
````
