---
phase: 03-models-migrations-and-database
plan: 16
status: complete
subsystem: database config / generated startup
tags: [DbConfig, parse_db_config_text, select_db_layer, sqlite, postgres, memory, CR-05]
dependency_graph:
  requires:
    - phase: 03-15
      provides: live Db.Sqlite/Db.Postgres layers (path/url set by hand in tests only)
  provides:
    - DbConfig.path/url populated from [db] driver/url/path
    - select_db_layer (DbLayerKind) config-driven layer selection
    - GENERATED_SERVER startup_main parsing [db] and branching the Db provide
  affects:
    - generated apps (kardio.toml [db] path, startup Db layer)
    - 03-19 live transactions (gate: live lanes reachable from config)
tech_stack:
  added: []
  patterns:
    - "driver-url-path decision: driver sqlite derives path from sqlite:// url, postgres sets url, memory:// maps to both .None, unknown driver fails typed"
    - "parse_db_config_text owns driver/url/path; parse_db_config propagates the DbConfig unchanged and maps DbConfigError to CliError"
    - "GENERATED_SERVER branches the provide block on select_db_layer; parse failure returns exit 2, never silent Db.Memory"
key_files:
  created: []
  modified:
    - src/db.blood
    - src/cli/project.blood
    - src/cli/templates.blood
    - templates/kardio.toml
    - src/db_tests.blood
    - src/cli/templates_tests.blood
    - src/cli/startup_tests.blood
decisions:
  - "Task 1 (checkpoint:decision, auto_select=driver-url-path): parse driver + url, derive path. driver=sqlite with url=sqlite://<path> (or sqlite:./<path>) sets path and leaves url .None; an explicit path key overrides the derived path; driver=postgres (or postgresql://) sets url to the full string and leaves path .None; driver=memory or url=memory:// sets both .None; unknown driver / malformed url fail DbConfigError naming driver/url. Timeout defaults unchanged (30000/10000/60000/120000/5000)."
  - "select_db_layer precedence: url set -> Postgres, else path set -> Sqlite, else Memory; Postgres wins when both are set (parse_db_config_text never produces both)."
  - "GENERATED_SERVER startup_main reads kardio.toml via std.sys.Fs and parses with kardio.cli.parse_db_config(text, eff.profile) after load_startup_config; parse failure returns exit 2 like the existing load_startup_config error arm."
requirements-completed: [DB-01, DB-06, MOD-01]
coverage:
  - id: D1
    description: "parse_db_config_text populates DbConfig.path/url from [db] driver/url/path with typed errors"
    requirement: DB-01
    verification:
      - kind: unit
        ref: "src/db_tests.blood#db config parses driver/url/path into DbConfig path and url"
        status: pass
      - kind: unit
        ref: "src/db_tests.blood#db config rejects unknown driver and malformed url/path with typed error naming the key"
        status: pass
    human_judgment: false
  - id: D2
    description: "select_db_layer maps path->Sqlite, url->Postgres, both .None->Memory and rendered [db] round-trips"
    requirement: DB-06
    verification:
      - kind: unit
        ref: "src/db_tests.blood#db select_db_layer maps path to Sqlite, url to Postgres, both .None to Memory"
        status: pass
      - kind: unit
        ref: "src/cli/templates_tests.blood#rendered [db] block parses back through parse_db_config_text and GENERATED_SERVER wires select_db_layer"
        status: pass
    human_judgment: false
  - id: D3
    description: "GENERATED_SERVER startup_main wires parse_db_config + select_db_layer unconditionally (no hardcoded Db.Memory-only provide)"
    requirement: MOD-01
    verification:
      - kind: unit
        ref: "src/cli/startup_tests.blood#generated server startup and prelude templates embed safe wiring and markers"
        status: pass
    human_judgment: false
actuals:
  tokens: 6160
  tasks: 3
  commits: 2
duration: 18 min
completed: 2026-12-28T17:43:45Z
status: complete
---

# Phase 3 Plan 16: Parse [db] Driver/Url/Path and Select Live Db Layers Summary

**`[db]` driver/url/path now populate `DbConfig.path`/`url`, `select_db_layer` picks Sqlite/Postgres/Memory from the parsed config, and the generated `startup_main` branches its `Db` provide on that kind instead of hardcoding `Db.Memory` (CR-05 closed).**

## Performance

- **Duration:** 18 min
- **Started:** 2026-12-28T17:25:25Z
- **Completed:** 2026-12-28T17:43:45Z
- **Tasks:** 3 (Task 1 decision recorded and applied in Tasks 2-3; no separate code commit for the decision-only task)
- **Files modified:** 7

## Accomplishments

- `parse_db_config_text` reads `driver`, `url` and `path` from `[db]`: sqlite derives `path` from `sqlite://`/`sqlite:` urls (explicit `path` overrides), postgres sets the full `url`, `memory`/`memory://` maps to both `.None`; unknown drivers and malformed/non-string values fail `DbConfigError` naming the key. Timeout defaults unchanged.
- `parse_db_config` propagates the parsed `DbConfig` unchanged and maps `DbConfigError` to `CliError` kind `.Config` / `CODE_CONFIG_INVALID` with hint "fix the [db] driver/url/path in kardio.toml".
- `select_db_layer` (`DbLayerKind`) added: `path` -> `Sqlite`, `url` -> `Postgres`, both `.None` -> `Memory` (Postgres precedence when both set).
- `GENERATED_SERVER` `startup_main` reads `kardio.toml`, parses it with `kardio.cli.parse_db_config(text, eff.profile)` and branches the `provide` block on `select_db_layer` to `Db.Sqlite(db_config)` / `Db.Postgres(db_config)` / `Db.Memory`; a bad driver/url/path returns exit 2, never a silent `Db.Memory` fallback.
- `templates/kardio.toml` and `KARDIO_TOML` now declare `path` (byte-identical); `render_template` derives `db_path = "var/dev.db"` (postgres ignores `path`; its `url` selects the lane).

## Task Commits

1. **Task 1: Decide DbConfig driver/url/path contract** - decision recorded (auto-selected `driver-url-path` per dispatch); applied in Task 2. No separate commit (decision-only, no files).
2. **Task 2: Parse driver/url/path into DbConfig** - `6235c2f` (feat)
3. **Task 3: Select live layers from parsed config** - `43e8242` (feat)

**Plan metadata:** (this SUMMARY commit)

## Files Created/Modified

- `src/db.blood` - `db_config_str`, `sqlite_path_from_url`, `resolve_db_location`, extended `parse_db_config_text`, `DbLayerKind` + `select_db_layer`.
- `src/cli/project.blood` - `parse_db_config` hint/doc updated; parsed `DbConfig` propagated unchanged.
- `src/cli/templates.blood` - `KARDIO_TOML` `path` line; `render_template` derives `db_path`; `GENERATED_SERVER` startup parses `[db]` and branches the `Db` provide on `select_db_layer`.
- `templates/kardio.toml` - `[db] path` line (mirrors `KARDIO_TOML`).
- `src/db_tests.blood` - parse driver/url/path, typed failures, `select_db_layer` mapping tests.
- `src/cli/templates_tests.blood` - rendered `[db]` round-trip through `parse_db_config_text` + `GENERATED_SERVER` wiring assertions.
- `src/cli/startup_tests.blood` - `GENERATED_SERVER` assertions updated from the hardcoded `Db.Memory` literal to the `select_db_layer` branch.

## Decisions Made

- Task 1 decision: `driver-url-path` (see frontmatter). `memory://` -> both `.None`; `path` is derived from `sqlite://`/`sqlite:` urls and an explicit `path` key overrides it; postgres keeps the full url; unknown/malformed values fail typed. No new config key beyond `path` in the template.
- `select_db_layer` precedence: `Postgres` over `Sqlite` when both `path` and `url` are set (defensive; the parser never produces both).
- Docs impact: no CLI command/flag/exit-code/output changed, so `docs/CLI.md`, `README.md` and schemas need no change. `templates/kardio.toml` gains a `path` key and the generated startup selects the `Db` layer from config (already the documented `Db.Sqlite`/`Db.Postgres` lanes); `docs/SPEC.md` and `templates/SKILLS.md` are not updated in this plan's scope — the parser/template mirror is the contract, covered by tests.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed `path ?? derived` type error in `resolve_db_location`**
- **Found during:** Task 2 (`blood check`)
- **Issue:** `path ?? derived` returned `str` instead of `Option<str>`, and returning a read parameter `path` directly tripped `moved_read_param`.
- **Fix:** Replaced with explicit `match path { .Some(p) => .Some(p.clone()), .None => derived }` (and `path.clone()` on the sqlite no-url branch).
- **Files modified:** `src/db.blood`
- **Verification:** `blood check` ok; `blood test --json src/db_tests.blood src/cli/templates_tests.blood` 36/36.
- **Committed in:** `6235c2f` (part of Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 bug)
**Impact on plan:** Necessary for compilation; no scope change. No auth gates. No stubs introduced.

## Issues Encountered

None. `blood check`, targeted tests (43/43) and full `blood test` (737/737) pass; `blood lint --json` reports `count: 0`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

CR-05 is closed: live `Db.Sqlite`/`Db.Postgres` lanes are now reachable from `kardio.toml` via parsed `DbConfig` in the generated startup path. Gate for 03-19 live-transaction work. `STATE.md`/`ROADMAP.md` were not updated (orchestrator-owned per dispatch).

## Self-Check: PASSED

Created files exist (SUMMARY.md); commits `6235c2f`, `43e8242` are ancestors of HEAD; `blood check` ok, targeted `blood test --json` 43/43, full `blood test` 737/737, `blood lint --json` count 0.

---
*Phase: 03-models-migrations-and-database*
*Completed: 2026-12-28*
