# Phase 02.2 Gate Log

HEAD at run: `c885fb4` (initial battery) — `git rev-parse --short HEAD`
Date: 2026-12-30T20:00:44Z–2026-12-30T20:07:49Z (initial battery), post-fix reruns
2026-12-30T20:21:45Z. Working tree: main, sequential execution (no worktree).

Commands were run from the repo root in order. Excerpts are short; full
`blood test --json` output was not stored (JSON reports are large). Every
command below was actually run; no exit code was fabricated. Two commands
failed on the first run; both were investigated and the first was fixed
(see "Failures and fixes"). The second remains disclosed debt.

## Verify battery (presentation.json `verify` + plan battery)

| Command | exit | Excerpt / note |
|---|---|---|
| `blood check` | exit 0 | `ok: check` |
| `blood lint --json` | exit 0 | `{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}` |
| `blood test` | exit 1 (first run) | `listed=0 picked=802 executed=551 passed=788 failed=11 skipped=3` — 9 `checks_phase2_tests` + 2 `workspace_tests` failures. Fixed: see below. Post-fix rerun: `picked=802 executed=547 passed=797 failed=2 skipped=3` (only the 2 workspace-fixture failures remain, disclosed debt). |
| `blood build kardio_cli.cli.main -o ./kardio-bin` | exit 0 | `ok: built kardio_cli.cli.main -> ./kardio-bin` |
| `scripts/check-cli-budget.sh ./kardio-bin .planning/gate-evidence/02.1/baseline.json` | exit 0 | `ok: within Criterion 9 budget (+1 ms median --help, <1 MB growth)` |
| `KARDIO_URL=file://$PWD scripts/smoke-new-app.sh ./kardio-bin` | exit 0 | `ok: a new app serves requests and stops cleanly` (incl. `201 /users`, `422` empty name, `404 /nope`, `text/html` home) |
| `scripts/smoke-demo.sh ./kardio-bin` | exit 0 | `ok: demo serves requests and stops cleanly` (incl. `200 /orders` with id, `200 /orders/<id>`, `404 /orders/999999`, `text/html` home) |
| `node site/scripts/record.mjs --check` | exit 0 | record check passed |
| `(cd site/demo/shop && ../../../kardio-bin check && blood lint --json && ../../../kardio-bin sync --check)` | exit 0 (each) | demo-check exit 0, demo-sync exit 0, demo-lint exit 0 |
| `npm run build --prefix site` | exit 0 | `15 page(s) built`, `541 local links are valid` |
| `node scripts/check-presentation.mjs origin/main` | exit 0 | `0 errors, 0 warnings` |
| `node scripts/check-schemas.mjs` | exit 0 | `Checked 8 schema/fixture pairs (8 schemas).` |
| `node scripts/api-snapshot.mjs --check` | exit 0 | `ok: 1388 public lines and 122 cli lines match the baseline` |
| `node scripts/upgrade-last-release.mjs` | exit 0 | `no previous release tag; skipping upgrade gate` (first release not yet tagged — owner approval pending, see `owner-approvals.md`) |
| `node scripts/release-notes.mjs --self-test` | exit 0 | `release-notes --self-test: ok` |
| `node scripts/quickstart-check.mjs --check-docs` | exit 0 | `ok: 7 sh blocks, install block matches README and home page` |
| `node scripts/check-pg-lane.mjs --self-test` | exit 0 | `check-pg-lane --self-test: ok` |

## Live PostgreSQL lane — CI main-push only

Not run in this environment: `psql`, `postgres` and `pg_ctl` are not
installed (`which` → not found), and `KARDIO_TEST_PG_URL` is unset (the
full `blood test` run skipped the PG conformance test for that reason).
Exact CI job (`.github/workflows/ci.yml`, `postgres` job, main-push only):

```sh
KARDIO_TEST_PG_URL=postgres://postgres:postgres@localhost:5432/kardio_test \
  blood test --json tests/conformance/conformance_tests.blood \
  src/dbstate_tests.blood cli/src/cli/new_tests.blood -k Postgres > pg-lane.json || true
node scripts/check-pg-lane.mjs pg-lane.json
```

Status: **CI main-push only — not run locally; no local pass is claimed.**
`check-pg-lane.mjs --self-test` exit 0 proves the checker rejects
skipped/failed reports, not that the live lane passed.

## Targeted Phase 2.2 / HTTP / template tests

| Command | exit | Result |
|---|---|---|
| `blood test --json cli/src/cli/upgrade_tests.blood cli/src/cli/defaults_tests.blood cli/src/cli/config_keys_tests.blood cli/src/cli/deprecation_tests.blood src/startup_tests.blood cli/src/cli/release_templates_tests.blood` | exit 0 | ok (JSON report, all picked passed) |
| `blood test --json src/http/health_tests.blood src/http/problem_tests.blood src/http/telemetry_tests.blood` | exit 0 | ok |
| `blood test --json cli/src/cli/templates_tests.blood cli/src/cli/new_tests.blood cli/src/cli/workspace_tests.blood` | exit 1 (first run) | 38 passed, 2 failed — the same 2 workspace-fixture failures; all other 39 picked passed after the `checks_phase2_tests` fix (post-fix rerun: `picked=41 passed=38 failed=2`). |
| `blood test cli/src/cli/checks_phase2_tests.blood` (post-fix rerun) | exit 0 | `picked=21 executed=21 passed=21 failed=0` |
| `(cd site/demo/shop && blood test --json)` | exit 0 | `picked=11 executed=11 passed=11 failed=0 ok:true` (incl. mail-outage 502, 404 unknown id, HTML home) |

## Seeded verify.breaks corpus

`blood test --json tests/corpus/breaks_corpus_tests.blood` — exit 0,
`picked=13 executed=13 passed=13 failed=0 skipped=0 ok:true`. Full
per-mutant TP/FP/FN record: `verify-breaks.md`.

## Failures and fixes

1. **`blood test` 11 failures (9 in `checks_phase2_tests.blood`, 2 in
   `workspace_tests.blood`)** — pre-existing at HEAD `c885fb4`, introduced
   by Phase 2.2 changes, not by this gate run.
   - 9 `checks_phase2_tests` failures: the fixture `p2_base_project` wrote
     actions needing `app.Items` etc. but left the generated
     `pub bundle Services = { Placeholder.Default }`, so the new
     `kardio::startup::missing_layer` / `invalid_bundle` checks fired.
     Fix (test fixture only): list the shareable layers in the bundle and
     declare them fully-qualified (`pub layer app.Items.Memory: app.Items`,
     as in `site/demo/shop/app/effects.blood`), because `ck_qualify`
     leaves dotted names unqualified. Also corrected one test expectation:
     `run_check` deduplicates identical redacted `invalid_secret_ref`
     diagnostics, so two invalid entries on one line yield one diagnostic
     (the dedup was added in 02.2-10; the test predated it). Result:
     `checks_phase2_tests` 21/21, full `blood test` 797 passed / 2 failed.
   - 2 `workspace_tests` failures remain: the committed fixture
     `tests/fixtures/app_workspace/app/app/generated/{routes,server}.blood`
     are stale against current templates (manifest hashes do not match the
     files, so `kardio check` reports `kardio::generated::user_edited`).
     Deleting and regenerating them with the current binary produces
     `route_2_after_0 ... needs { kardio.Security }` passed to
     `kardio.Next.from_advance`, which Blood rejects (a `needs`-declaring
     fn cannot be a continuation pointer) — the documented pre-existing
     lowering limitation recorded in the 02-11 summary. Fixing that
     lowering refactor is out of scope for this gate plan and is disclosed
     as debt in `02.2-VERIFICATION.md`. No generated file was hand-edited
     to force a pass.

## Gate run recorded

This log was written in Plan 02.2-17 Task 1 and updated in Task 2 with
the sceptical demo-gate results (see `02.2-VERIFICATION.md`).
