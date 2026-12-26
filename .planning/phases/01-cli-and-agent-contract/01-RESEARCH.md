# Phase 1: CLI and Agent Contract - Research

**Researched:** 2026-12-26
**Domain:** Blood 0.0.23 CLI implementation, scaffolding/lowering, static project analysis, stable JSON agent contract
**Confidence:** HIGH for Blood 0.0.23 toolchain behavior and contract shapes (verified locally); MEDIUM for design choices left open by CONTEXT.md (lowering layout, prelude vs. dependency wording, exact non-schema JSON shapes)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Стек CLI

- **D-01:** CLI-бинарник `kardio` реализуется на **Blood 0.0.23** внутри существующего пакета `kardio` (entrypoint рядом с `src/`, без отдельного пакета `cli/` и без второго тулчейна); сборка/проверка — `blood build`/`blood check`/`blood test`/`blood lint`. — **Reversibility:** costly — смена стека CLI означает переписывание всего CLI-модуля и его интеграции со сборкой/тестами.
- **D-02:** Внешний `blood` вызывается из `PATH` как есть, **без проверки версии**; его ошибки пробрасываются из ответа компилятора. Если бинарник `blood` не найден в `PATH` — ошибка окружения: в `--json` вернуть error-envelope (`schema_version: "1"`, `command`, `ok: false`, `error: { code, message, hint }`) и выйти с **exit 2**; в human-режиме — сообщение в stderr.

### Генерация и sync

- **D-03:** `kardio new <app>` создаёт **минимальный health-скелет** (health action/route, начальная миграция, smoke test), а не копию seed-домена users.
- **D-04:** Сверх перечня `docs/CLI.md` команда `kardio new` также создаёт `package.blood` (имя пакета/entry) и `.gitignore` (`var/`, артефакты сборки); перечень файлов в `docs/CLI.md` считается дополненным, чтобы свежий app проходил `blood check`, `blood test`, `blood lint`.
- **D-05:** Сгенерированное приложение **не зависит от пакета `kardio`**: health-скелет использует только Blood stdlib. Зависимость на `kardio` появится позже — когда генерируемые handlers начнут использовать `kardio.Db`/`kardio.Json` (Phase 2+) или после публикации пакета (Phase 5/HARD-04).
- **D-06:** `kardio new` выполняет `git init`, только если целевая папка находится **вне** существующего git-репозитория; внутри репозитория вложенный `.git` не создаётся. (При запуске без `--json` и вне git-репо — см. D-03/CLI.md; флаг `--dry-run` не инициализирует git.)
- **D-07:** Генерируемые файлы сочетают целевую поверхность и Blood 0.0.23 так: **декларации** (`app/routes.blood`, модели/jobs в целевой записи) парсит `kardio`, а `kardio gen`/`kardio check` **понижают** их в plain Blood-файлы, валидные для Blood 0.0.23; `.blood`-файлы сгенерированного приложения должны проходить `blood check`/`blood test`/`blood lint`. — **Reversibility:** costly — каждый сгенерированный проект и логика lowering зависят от этого разделения; переход на прямые `@kardio.*`/`@derive(kardio.Table)` позже потребует перегенерации проектов.
- **D-08:** Миграции именуются последовательным номером: `0001_<slug>.sql`, следующий номер = max+1 (не timestamp).
- **D-09:** Для защиты пользовательских правок ведётся **манифест сгенерированных файлов в git** (например, `.kardio/generated.json`) с путями и SHA-256. В манифест попадают **только перегенерируемые** файлы (результаты `gen action|model|job|channel|resource`, сгенерированные миграции/тесты/smoke от `new`); `kardio.toml`, `package.blood` и `SKILLS.md` в манифест не входят. Перед записью `kardio gen`: хэш совпал — файл можно обновить (`update`), изменён пользователем — `skip`/отказ без `--force`; `--dry-run` ничего не пишет.
- **D-10:** В `SKILLS.md` используется **несколько GENERATED-блоков** (routes, models, services, migration status, command cheatsheet) в маркерах `<!-- BEGIN GENERATED: ... -->` / `<!-- END GENERATED: ... -->`; проза вне блоков сохраняется. `kardio sync` при отсутствии `SKILLS.md` создаёт файл из шаблона, при отсутствии блоков — добавляет недостающие; `kardio sync --check` при любом расхождении только сообщает о нём и выходит с **exit 1**, ничего не записывая.

### Границы check

- **D-11:** В Phase 1 `kardio check` полноценно проверяет: `needs`/`fails`-контракты у handlers и jobs (и функций моделей, если они объявлены), layout-конвенции (`app/actions/`, `app/routes.blood`), TLS-warning (TLS-01) и базовые проверки route table. Полный анализ моделей/типизированных операций (EFFECT-01 для моделей) и SQL/schema-vs-migrations — по мере Phase 2–3 (MIG-02/HTTP-02).
- **D-12:** Диагностики `blood check --json` нормализуются так: известные случаи (`needs`, `fails` и др.) → стабильные коды `kardio::<area>::<slug>` с `contract` (`expected`/`found`/`missing`/`unexpected`), `hint` и applyable unified-diff `patch`, где применимо; прочие ошибки Blood сохраняются с `file`/`line`/`column`/`message` и generic-кодом (например, `kardio::blood::error`) **без** `patch`.
- **D-13:** `kardio check` возвращает **exit 1 только при наличии хотя бы одной диагностики `severity: "error"`** (`ok: false`). Только warnings (включая TLS-предупреждение) или пустой список → `ok: true`, **exit 0**; warnings остаются в JSON и human-выводе.
- **D-14:** `kardio map`, `kardio routes`, `kardio sync` строят данные на **собственном статическом разборе** Kardio-деклараций и `.blood`-файлов, а `blood check --json`/`blood map --json` используют как дополнительный источник compiler-данных (сопоставление `needs`/`fails`, модульный граф).
- **D-15:** Production-профилем для TLS-warning считается эффективная конфигурация активного `[app] profile = "prod"` с настройками из `[profiles.prod]`: warning, если `tls != "proxy"` (например, `direct-dev`) или bind на non-loopback plaintext без proxy; профили dev/test не предупреждают.

### test --changed

- **D-16:** База «последнего зелёного прогона» хранится локально в `.kardio/test-state.json` (**в `.gitignore`**): sha последнего зелёного коммита + отпечаток dirty/untracked файлов. Обновляется только после полностью зелёного прогона.
- **D-17:** Маппинг изменённых файлов на затронутые тесты идёт по **графу зависимостей** (`kardio map`/статический разбор + `blood map`). Незнакомые и конфигурационные файлы (`kardio.toml`, `package.blood`, общие типы) → консервативно широкий набор/все тесты.
- **D-18:** `kardio test [TARGET...]` принимает **файлы/папки** с семантикой `blood test`: не-тестовый файл запускает sibling `*_tests.blood` + 1-hop callers, тестовый файл — напрямую; `--changed` расширяет набор затронутыми тестами. Отдельный фильтр по именам тестов в Phase 1 не добавляется. `pkg/verify`-инварианты и shrinking/replay-токены приходят из `blood test`.
- **D-19:** Если state-файла или записанного зелёного коммита ещё нет (первый запуск, свежий клон), `kardio test --changed` делает **полный прогон**; после зелёного прогона baseline записывается.

### the agent's Discretion

- Точное имя/путь манифеста (например, `.kardio/generated.json`) и схема его JSON; точные имена GENERATED-блоков в `SKILLS.md`.
- Точные slug'и новых кодов: generic-код для ошибок Blood (например, `kardio::blood::error`), код ошибки отсутствующего `blood` (например, `kardio::env::blood_missing`), точные коды для остальных известных диагностик.
- Внутренняя модульная структура CLI внутри пакета `kardio`, формат/имя entrypoint, детали сборки `blood build`.
- Алгоритм генерации unified-diff `patch` для needs/fails и детали атомарной записи файлов.
- Схема `.kardio/test-state.json`, формат dirty-отпечатка и конкретный алгоритм обхода графа зависимостей.
- Точные поля `package.blood` для сгенерированного приложения и содержание начальной миграции health-скелета.
- Конкретные имена/размеры GENERATED-блоков и формулировки секций `SKILLS.md`.

### Deferred Ideas (OUT OF SCOPE)

None — discussion stayed within phase scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| CLI-01 | Every command except `kardio dev` accepts `--json`, emitting a single schema-versioned JSON object on stdout with no banner or ANSI escapes, human logs on stderr, deterministic ordering (files by path; diagnostics by file, line, column, code). | JSON derive/value facts, deterministic sorting rules, envelope/result split, UI-SPEC human-output rules; see Summary, Architecture Patterns, Pitfalls 6, 19. |
| CLI-02 | Exit codes `0` success, `1` findings, `2` usage/config error, `3` internal error; JSON failures before a result exists emit an error envelope with stable `kardio::<area>::<slug>` code, message, hint. | Verbatim `docs/CLI.md:13-19,191-208`; proposed code taxonomy and exit-code mapping from `std.sys.Exit`; see Architecture Patterns, Code Examples. |
| CLI-03 | `kardio new <app> [--mode fullstack\|api] [--db sqlite\|postgres]` (default fullstack) creates `kardio.toml`, `SKILLS.md`, `app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`, initial migration, smoke test; fullstack also `app/views/`, `app/assets/`; api omits them; refuses non-empty target; `--dry-run --json` matches `schemas/gen.schema.json`. | Verified `unloaded` mechanism + generated-app prototype passing Blood check/test/lint; template contents; UI-SPEC scaffold/CSS/metadata copy; see Architecture Patterns, Code Examples, Pitfalls 1-3, 13. |
| CLI-04 | `kardio sync [--check] [--json]` regenerates machine-maintained sections of `SKILLS.md` (routes, models, services, migration status, command cheatsheet); `--check` exits `1` if file would change. | `docs/CLI.md:90-94`, D-10, current template single `project-map` block needing expansion; proposed block algorithm, no-write check behavior. |
| CLI-05 | `kardio gen <action\|model\|job\|channel\|resource> <Name>` scaffolds from single template; `--dry-run --json` returns planned files, unified diffs, `create`/`update`/`skip`, next commands without writing; real runs write atomically and refuse user-edited generated files unless `--force`. | `schemas/gen.schema.json`, D-08/D-09; verified `pkg/diff` format/apply, `write_atomic`, SHA-256; proposed manifest and shared-file strategy; pitfalls 5, 7, 8, 11, 14. |
| CLI-06 | `kardio check [PATH] [--json]` runs Blood checks plus route table, SQL/schema, `needs`/`fails`, mode, layout, view/SEO, hub stream, safety diagnostics with stable codes/contract/hint/patch conforming `check.schema.json`. | D-11 limits Phase 1 scope; verified Blood diagnostic string shapes; normalization table; patch algorithm; schema strict fields; see Architecture Patterns, Pitfalls 4, 9, 10, 16. |
| CLI-07 | `kardio map [--json]` returns app mode, routes, channels, models, jobs, migrations, and graph conforming `schemas/map.schema.json`. | Full schema read; required field/enum quotes; proposed static parser/declaration model and graph rules; deterministic ordering. |
| CLI-08 | `kardio routes [--json]` lists routes, channels, hub stream declarations as compiled: method/stream, path, handler, input/output type, `needs`, `fails`, mode metadata, middleware. | `docs/CLI.md:172-175`; no schema file — proposed shape in Open Questions/A7; reuses map finding rules. |
| CLI-09 | `kardio test [TARGET...] [--changed] [--json]` runs reachable tests/invariants, reports shrunk counterexamples with replay tokens, exits `2` on zero matches. | Verified `blood test --json` shapes, target semantics, zero-match exit 2, seeded tape `original`/`reduced`, verify property `replay token`; proposed state file and mapping; pitfalls 12, 18. |
| MODE-01 | `kardio new <app> [--mode fullstack\|api]` defaults fullstack, persists mode, generates mode-appropriate templates and `SKILLS.md`; both generated apps pass blood check/test/lint. | Verified prototype passes; mode field in `kardio.toml`; capability flags; fullstack view/asset/metadata stubs per UI-SPEC. |
| MODE-02 | Both modes share routes/actions/models/jobs/migrations/effects/tests/CLI; api omits views/assets/forms/sessions/SEO; fullstack includes; `kardio check` rejects fullstack-only artifacts in api with contract diagnostic. | D-11/D-15, UI-SPEC exact copy `kardio::mode::fullstack_artifact`; proposed artifact predicate. |
| MODE-03 | `gen`, `sync`, `map --json`, `routes --json` reflect selected mode; fullstack `gen resource` also view/route metadata/SEO fields; api stays JSON-only. | Mode read from kardio.toml; generator outputs per kind; template placeholders; see Architecture Patterns, Open Questions. |
| EFFECT-01 | Every handler, job, model declares external access `needs` and failures `fails`; `check` rejects undeclared service use and unhandled failure with contract diagnostic and patch hint; effects never fetched from ambient state. | Blood compiler codes `service_wiring`/`unhandled_failure` verified; mapping to `kardio::needs::undeclared`/`kardio::fails::unhandled`; contract diff/patch algorithm; Phase 1 scope D-11. |
| TLS-01 | `check` reports production profiles requesting direct TLS or non-loopback plaintext bind without proxy as warning with patch hint; `tls = "direct-dev"` honored only for local dev. | `templates/kardio.toml` lines 8-11, 46-50; D-15 active `profile = "prod"` + `[profiles.prod]`; UI-SPEC exact copy; `pkg/toml` edit + `pkg/diff` patch. |
| TEST-01 | `new` and generators ship deterministic test prelude (`kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory`, `std.sys.Clock.Fixed`, `std.sys.MemFs`) and smoke test; tests need no Docker/ports/network. | Prototype `tests/prelude.blood` bundle works with Blood stdlib; conflict between literal prelude names and D-05 no-kardio-dependency flagged as Open Question 2; test runner/verify evidence; pitfalls 12, 18. |
</phase_requirements>

## Summary

Phase 1 is a self-contained Blood 0.0.23 CLI package addition. Blood 0.0.23 can build a `kardio` binary from an entrypoint in the existing package (`package.blood` `entry: "kardio.cli.main"`, entrypoint file next to `src/`); `blood build`, `blood check`, `blood test`, and `blood lint` all work with this arrangement once two lint realities are handled: adding a binary entry turns public seed functions into `unwired_export` warnings (suppress with `blood-lint.json` `{"allow":["unwired_export"]}`), and unused `needs` entries produce lint advice (avoid by keeping `needs` exact). All external work (compiler checks, git, test execution) is available through `std.sys.Process` (`std.sys.command` + `arg`, `run_status`) and `std.sys.Fs` (`write_atomic`, `list`, `make_dir_all`).

The two largest technical traps are (1) **Blood 0.0.23 rejects the target surface**: `@kardio.*` attributes fail with `not_built_yet` and `@derive(kardio.Table)` fails with `derive_attr`. Blood's `package.blood` `unloaded` list ignores declaration `.blood` files/directories for check/test/lint/map/build; I verified a prototype that keeps target declarations in `app/routes.blood`, `app/models/`, `app/jobs/` (listed as `unloaded`) and compiles plain Blood lowered outputs in `app/generated/` — the fresh app passes `blood check`, `blood test`, and `blood lint` with zero findings. Hidden directories like `.kardio` are skipped by Blood, so lowered `.blood` outputs must live in a non-hidden directory. (2) **`blood check --json` has no structured diagnostic fields**: it returns rendered strings like `[check] rejected service_wiring: ... (eff.needs_missing) at eff.blood:6:5 (expr 0)` plus a `--> file:line:col` line. `kardio` must parse those strings, then build contract diffs and applyable unified-diff patches itself. `pkg/diff` (first-party Blood package) is verified to format/apply standard unified diffs; `pkg/toml` parses/edits `kardio.toml` while preserving comments. Both need `package.lock`; `pkg/diff` requires `allow_ffi: true` plus 10 named callbacks.

`std.json` derive handles all required output shapes when optional fields use `@std.Json(omit_empty)` and enums use `@std.Json(rename_all: "snake_case")` (verified: `Option.None` encodes as `null` without `omit_empty`; `Severity.Warning` encodes as `"Warning"` unless renamed). No compile-time file embedding exists in Blood 0.0.23, so `templates/kardio.toml` and `templates/SKILLS.md` must be mirrored as Blood string constants (with a drift test). One requirement tension must be resolved by the planner/user: TEST-01 names `kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory` in the generated prelude, while D-05 forbids the generated app from depending on package `kardio` in Phase 1. The workable Phase 1 reading is a stdlib-only generated prelude (`std.sys.Clock.Fixed`, `std.sys.MemFs`) plus documented future kardio layers; see Open Question 2.

**Primary recommendation:** Implement a custom Blood CLI dispatcher in `bin/kardio.blood`/`src/cli/*` using pure command functions plus an injectable tool-runner service, add `toml` and (if FFI is allowed) `diff` Blood packages with pinned `package.lock`, generate target declarations as `unloaded` files that `kardio` lowers into `app/generated/*.blood`, and normalize `blood check --json`/`blood test --json` output in a dedicated parser/normalizer with strict schema-shaped JSON structs and deterministic sorting.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| CLI argument parsing, help, exit codes, stdout/stderr split | CLI process (Blood binary) | — | Owns argv, error envelope vs. result selection, 0/1/2/3 exit codes. |
| Project discovery and config (`kardio.toml`, `package.blood`) | CLI process (Blood binary) | Filesystem | Reads config, resolves profile/mode/style, validates inputs before any write. |
| Target declaration parsing and lowering | CLI process (Blood binary) | Filesystem (`app/generated/`) | Parses `unloaded` target `.blood` declarations and emits plain Blood 0.0.23 files. |
| Type/ownership/effects checking | External compiler subprocess (`blood check`) | CLI normalizer | Blood is authoritative for type/ownership/needs/fails; `kardio` only normalizes and adds Kardio-native checks. |
| Static introspection (`map`, `routes`, `sync`) | CLI process static parser | `blood map --json --outline` / `blood check --json` (supplementary) | D-14 requires own parser for declarations and `.blood` files; compiler data cross-checks needs/fails/modules. |
| Code generation, manifest, atomic writes | CLI process (Blood binary) | Filesystem | Templates live in CLI; writes go through `std.sys.Fs.write_atomic`; manifest in `.kardio/generated.json`. |
| Test selection and baseline state | CLI process (Blood binary) | Git subprocess + `blood test` subprocess | Git change detection/state in `.kardio/test-state.json`; `blood test` performs compilation, shrinking, replay tokens. |
| Mode and TLS policy checks | CLI process (Blood binary) | Config file (`kardio.toml`) | `kardio check` combines own config/layout rules with Blood diagnostics. |
| Generated application runtime/tests | Generated project tree (Blood project) | Blood compiler/test runner | Health skeleton is stdlib-only; generated tests run through `provide` prelude with no external services. |

## Project Constraints (from AGENTS.md)

- Read Blood's built-in skill before editing Blood code: `~/.blood/toolchains/v0.0.23/share/skill/SKILL.md` (or run `blood guide language`, `blood guide effects`, `blood guide testing`). `[VERIFIED: AGENTS.md:9-11]`
- Every UI task — including CLI presentation — must load `ui-ux-pro-max` (`/home/dzmitry/Coding/softchat/.claude/skills/ui-ux-pro-max/SKILL.md`), run `scripts/search.py` (`--design-system` first, then domain/UX queries), and apply the companion anti-slop law (`/home/dzmitry/Coding/softchat/.claude/skills/anti-slop-design/references/anti-slop-law.md`). Phase 1's CLI presentation contract is already captured in `01-UI-SPEC.md`; implementation must honor it. `[VERIFIED: AGENTS.md:12-16]`
- Keep one canonical style: explicit `needs`/`fails`, validation through `where` refinements, services/layers instead of global state, tests through `provide { ... }`. `[VERIFIED: AGENTS.md:17-18]`
- Blood 0.0.23 has no package-defined attributes/derives: do **not** put `@kardio.*` or `@derive(kardio.Table)` in `src/`; they are target-surface examples in docs only. `[VERIFIED: AGENTS.md:19-20]`
- JSON schemas in `schemas/` are stable contracts; bump `schema_version` for breaking changes. `[VERIFIED: AGENTS.md:21]`
- Before a commit, `blood check`, `blood test`, and `blood lint` must all pass, and `blood lint` should report 0 findings. `[VERIFIED: AGENTS.md:23-31]`
- CONTRIBUTING adds: new features need tests under `src/*_tests.blood` using `provide { ... }` layers; update `docs/IMPLEMENTATION-NOTES.md` when architecture changes; no direct TLS defaults. `[VERIFIED: CONTRIBUTING.md:19-28]`

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Blood toolchain (`blood`) | 0.0.23 (`#304e45c1`, store vintage `#ce5d0f30`) | Implementation language, compiler, test runner, build tool | Locked by D-01; installed on PATH at `/home/dzmitry/.blood/bin/blood`; verified `blood build`, `check`, `test`, `lint`, `pkg`. `[VERIFIED: blood --version output]` |
| Blood `std` — `std.sys.{Fs,Process,Stdio,Env,Clock,Tty}`, `std.os.args`, `std.path`, `std.text`, `std.json`, `std.crypto.sha256`, `std.enc.hex_32`, `std.perf.now_ns` | bundled with 0.0.23 | File/process/JSON/text/hash/time primitives | Standard library only; exact signatures verified in `std.sig` and local probes. `[VERIFIED: ~/.blood/toolchains/v0.0.23/share/skill/std.sig]` |
| `toml` (Blood first-party package) | 0.1.0, tag `v0.0.23`, commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` | Parse and edit `kardio.toml` preserving comments | First-party package; no FFI/callbacks; `blood pkg add toml` resolved and locked; `toml.parse`/`get_table`/`get_str`/`set_value`/`set_string_with` verified. `[VERIFIED: local probe + package.lock]` |
| `diff` (Blood first-party package) | 0.1.0, tag `v0.0.23`, commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` | Unified diff generation and patch apply for `gen`/`new`/`check` | Standard Blood package; `diff.format_unified` emits standard `--- a/...`/`+++ b/...`/`@@` hunks and `diff.apply_unified` applies them (verified in local probe). Requires `allow_ffi: true` and 10 `allow_callbacks` entries; `blood pkg lock` required. `[VERIFIED: blood pkg add diff --dry-run; local probe]` |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `pkg/verify` | 0.1.0 `v0.0.23` | `verify.property`/model-checking specs | Not a CLI runtime dependency; only used in test fixtures/acceptance projects that exercise `kardio test` replay-token reporting (generated apps stay stdlib-only per D-05). `[VERIFIED: blood pkg add verify --dry-run]` |
| `git` CLI | 2.53.0 (system) | `git init`, repository detection, status/diff for `--changed` | Invoked through `std.sys.Process` (`std.sys.command` + `std.sys.arg`). `pkg/git` exposes read-only object/index/ref APIs, not `git init`/worktree status. `[VERIFIED: git --version; pkg.sig git section]` |
| Existing `src/` seed (`kardio` namespace) | package 0.1.0 | Public library API (`Email`, `parse_email`, `Db`, `Queue`, `create_user`, types) | Keep compiling and tested; CLI entry addition must not break seed tests/lint. `[VERIFIED: blood check/test/lint on repo]` |
| `std.cli` derive (`@derive(cli.Command)`) | 0.0.23 | Optional flat argument parsing | Available and verified on a flat args struct; **not recommended** as primary parser because UI-SPEC requires custom help layout, stable `kardio::usage::*` codes, and JSON error envelopes. `[VERIFIED: local cliparse probe]` |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Blood 0.0.23 CLI (D-01) | Rust/Go/TypeScript CLI | Mature CLI/JSON libs, but violates D-01 and adds a second toolchain. `[VERIFIED: 01-CONTEXT.md:22]` |
| Custom Blood argument parser | `@derive(cli.Command)` | Derive gives robust flags/help but generated help/error formatting conflicts with approved UI-SPEC copy/layout and error envelopes; hand-rolling over `std.os.args` is small for 7 commands. `[VERIFIED: UI-SPEC; local probe]` |
| `pkg/diff` | Hand-written LCS/unified diff | `pkg/diff` is first-party and verified; requires FFI/callback manifest flags. If FFI is disallowed, a constrained line-diff emitter is the fallback (documented as risk). |
| `pkg/toml` | Hand-written TOML line parser | TOML comments/profile nesting/quoting edge cases; `pkg/toml` preserves comments and handles edits. `[VERIFIED: local toml_probe]` |
| `git` CLI via Process | `pkg/git` | `pkg/git` is read-only object/index/ref parsing; no init or working-tree status operation. |
| `std.json` derive / `Value` | Manual JSON string building | Escaping/key ordering/schema conformance bugs; derive + `omit_empty` + `rename_all` verified. `[VERIFIED: probe output]` |

**Installation (repo root):**

```bash
blood pkg add toml
blood pkg add diff --allow-ffi \
  --allow-callback blood_diff_abi_version \
  --allow-callback blood_diff_lines \
  --allow-callback blood_diff_patch \
  --allow-callback blood_diff_unified \
  --allow-callback blood_differ_free \
  --allow-callback blood_differ_lines \
  --allow-callback blood_differ_new \
  --allow-callback blood_differ_unified \
  --allow-callback blood_edit_find \
  --allow-callback blood_edit_replace
blood pkg lock
```

Add to `package.blood`: `entry: "kardio.cli.main"` and the resulting `deps: [...]`. Add `blood-lint.json` with `{"allow": ["unwired_export"]}` because setting `entry` makes existing public seed functions (`kardio.create_user`, `kardio.parse_email`) produce `unwired_export` warnings. `[VERIFIED: entrytest local probe]`

**Version verification (executed this session):**

```sh
blood --version          # blood 0.0.23 (#304e45c1, store vintage #ce5d0f30)
git --version            # git version 2.53.0
clang --version          # Ubuntu clang version 21.1.8 (requires Clang 16+ per Blood skill)
blood pkg add toml --dry-run       # resolves first-party toml 0.1.0 (f3fc22cb0bea) from anomalyco/blood v0.0.23
blood pkg add diff --dry-run       # requires allow_ffi + 10 allow_callbacks; same tag/commit
```

Package lock pins commit `f3fc22cb0beab5bef698feaf274a7d472deb61af` at `refs/tags/v0.0.23`; hashes `blake3:8544f6e7...` (`toml`) and `blake3:87cbf798...` (`diff`) observed in local probe lock files. `[VERIFIED: local package.lock]`

## Package Legitimacy Audit

No npm/PyPI/crates packages are installed by this phase; the only dependencies are first-party Blood packages from the same `anomalyco/blood` `v0.0.23` release tag.

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| `toml` | Blood built-in (`source: .Blood`, v0.0.23 tag) | first-party toolchain package | n/a | `github.com/anomalyco/blood` (`pkg/toml`) | OK | Approved; pin via `package.lock` |
| `diff` | Blood built-in (`source: .Blood`, v0.0.23 tag) | first-party toolchain package | n/a | `github.com/anomalyco/blood` (`pkg/diff`) | OK (FFI/callback allowlist required) | Approved if FFI is permitted; otherwise fallback pure-Blood diff (Open Question 4) |
| `verify` (test fixtures only) | Blood built-in (`source: .Blood`, v0.0.23 tag) | first-party toolchain package | n/a | `github.com/anomalyco/blood` (`pkg/verify`) | OK | Approved for test fixtures only; not a generated-app dependency |

**Packages removed due to [SLOP] verdict:** none (no registry packages).
**Packages flagged as suspicious [SUS]:** none.
`blood pkg add --dry-run` and `blood pkg lock` were executed in scratch packages; both packages resolved and compiled locally. `[VERIFIED: local probes]`

## Architecture Patterns

### System Architecture Diagram

```text
Developer / coding agent
        |
        v
  kardio <command> [flags] --json?          (Blood binary, entry kardio.cli.main)
        |
        v
  argv parser / command dispatch
        |
        +--> project discovery: kardio.toml + package.blood + tree walk (std.sys.Fs)
        |         |
        |         +--> config parse/edit (pkg/toml)
        |
        +--> declaration analyzer (own static Blood parser)
        |         reads: app/routes.blood, app/models/*, app/jobs/* (unloaded)
        |                app/actions/*, app/generated/*, tests/*, migrations/*
        |         optional compiler cross-check: blood check --json / blood map --json
        |
        +--> command implementation
        |      new / gen: templates -> files plan -> manifest hash check
        |                  -> [dry-run?] print plan/diffs : write_atomic + lower generated
        |                  -> new: git init only outside existing repo (Process/git)
        |      check: lower/update generated -> run blood check --json
        |             parse diagnostics -> normalize contract/patch -> own mode/layout/TLS checks
        |      map/routes/sync: static project model -> deterministic JSON/human output
        |      test: select targets (explicit | --changed state+git+graph)
        |            -> run blood test --json -> map failures/replay tokens -> update state on green
        |
        v
  result object (schema_version "1") or error envelope  ---> stdout (JSON)
  human blocks/help/logs (ANSI only if TTY & !NO_COLOR)  ---> stdout/stderr
  exit code: 0 success | 1 findings | 2 usage/config/env | 3 internal
```

### Recommended Project Structure

```text
kardio/
├── package.blood              # name "kardio", version, entry: "kardio.cli.main", deps, lock
├── package.lock               # Blood lock for toml (+ diff if approved)
├── bin/kardio.blood           # entrypoint next to src/ (namespace kardio.cli, pub fn main() -> u8)
├── blood-lint.json            # {"allow": ["unwired_export"]} for existing public seed API
├── src/                       # existing seed library (unchanged/public API preserved)
├── src/cli/                   # CLI implementation modules + *_tests.blood
│   ├── args.blood             # argv parsing/help text (custom, UI-SPEC layout)
│   ├── errors.blood           # stable codes, error envelope, exit codes
│   ├── output.blood           # JSON emit + human block/wrap/ANSI (TTY rules)
│   ├── project.blood          # root/config/package discovery, mode/profile/db
│   ├── parse/                 # Blood declaration + file tokenizer/parser
│   ├── templates.blood        # embedded template constants (synced from templates/)
│   ├── codegen.blood          # new/gen file plans, manifest, atomic writes, lowering
│   ├── diagnostics.blood      # blood check string parser, contract/patch, own checks
│   ├── tls.blood              # profile resolution + TLS warnings/patches
│   ├── map.blood              # map/routes graph construction
│   ├── sync.blood             # SKILLS.md GENERATED-block updater
│   ├── testcmd.blood          # test selection, --changed state, blood test JSON mapping
│   └── tools.blood            # ToolRunner service (Live uses std.sys.Process; Fake for tests)
├── schemas/                   # unchanged stable JSON schemas
└── templates/                 # templates/kardio.toml, templates/SKILLS.md (source of truth docs)
```

Generated app layout (recommended, aligned with D-07):

```text
myapp/
├── package.blood              # name/version, unloaded: ["app/routes.blood","app/models","app/jobs"]
├── kardio.toml                # rendered template, mode/profile/db/capabilities
├── SKILLS.md                  # rendered template + GENERATED blocks
├── .gitignore                 # .blood/, var/, *.db, .kardio/test-state.json, build artifacts
├── app/
│   ├── routes.blood           # target route/channel declarations (unloaded from Blood)
│   ├── actions/               # plain Blood handlers, one per file (loaded)
│   ├── models/                # target model declarations (unloaded from Blood)
│   ├── jobs/                  # target job declarations (unloaded from Blood)
│   ├── views/                 # fullstack only: plain Blood static view/metadata stub (loaded)
│   ├── assets/                # fullstack only: kardio.css token stub
│   ├── generated/             # plain Blood lowered files (loaded): models/routes/jobs
│   └── ...
├── migrations/0001_init.sql
├── tests/
│   ├── prelude.blood          # deterministic provide bundle (phase-appropriate std layers)
│   └── smoke_tests.blood
└── .kardio/
    ├── generated.json         # committed manifest: path -> SHA-256 (after gen/new)
    └── test-state.json        # ignored local last-green baseline
```

### Pattern 1: Target declarations unloaded from Blood + lowered plain Blood files

**What:** Keep target-surface declarations (`@kardio.get`, `@derive(kardio.Table)`, `@kardio.job`) in canonical declaration files, list them under `package.blood` `unloaded`, and have `kardio new`/`gen`/`check` emit plain Blood 0.0.23 files under `app/generated/`.

**When to use:** Always for generated Kardio apps in Phase 1; this is the verified way to satisfy D-07 while keeping raw `blood check`/`blood test`/`blood lint` green.

**Verified evidence:**

- Unknown target attributes fail Blood load: `[load] rejected not_built_yet: construct: malformed ... @kardio.get("/x")`; `@derive(std.Json, kardio.Table(name: "xs"))` fails `derive_attr` + `not_built_yet`. `[VERIFIED: local targetattrs probe]`
- `unloaded: ["app/decl/routes.blood", "app/decl2"]` (file and directory) made `blood check` return `ok: true` and `blood map --outline` omit those files; hidden `.kardio/hidden.blood` was also ignored; directory `app/generated/routes.blood` remained loaded. `[VERIFIED: local unloadprobe]`
- A prototype with `package.blood` `unloaded: ["app/routes.blood", "app/models", "app/jobs"]`, target declarations, lowered `app/generated/{models,jobs,routes}.blood`, plain `app/actions/health.blood`, `app/views/index.blood`, `tests/prelude.blood` bundle `{ std.sys.Clock.Fixed, std.sys.MemFs }`, and `tests/smoke_tests.blood` passed `blood check` (`ok: true`), `blood test` (`picked: 1, passed: 1`), and `blood lint` (`count: 0, warn: 0, advice: 0`). `[VERIFIED: local appproto probe]`

**Example package manifest:**

```blood
Package {
    name: "myapp"
    version: "0.1.0"
    unloaded: ["app/routes.blood", "app/models", "app/jobs"]
}
```

**Lowering contract to define in plan:** Decide where each target declaration lowers (`app/generated/models.blood`, `app/generated/routes.blood`, `app/generated/jobs.blood` recommended), whether `kardio check` rewrites stale `app/generated/*` before running Blood (D-07 says check lowers) or reports `kardio::generated::user_edited` when lowered files were hand-edited, and ensure `gen` dry-run lists both declaration and lowered output files. `[ASSUMED: design choice — see Open Questions 1, 3, 6]`

### Pattern 2: Pure command functions + injectable ToolRunner; strict JSON structs

**What:** Keep parsing/analysis/generation as pure functions over project data, with all subprocess calls behind a Blood `service`/`layer` (`ToolRunner.Real` using `std.sys.Process`, `ToolRunner.Fake` for tests). Use `@derive(std.Json)` result structs with `@std.Json(omit_empty)` on optional fields and `@std.Json(rename_all: "snake_case")` on enums; use `std.json.Value`/`ObjectBuilder` only for genuinely dynamic graphs.

**Why:** `std.sys.Process.Test` is a dummy layer (only empty program fails; every other command returns exit 0/empty output — verified docs) and cannot simulate compiler diagnostics/exit codes. Injection also keeps unit tests fast and deterministic.

**Verified JSON behavior:**

- Struct with `@std.Json(omit_empty)` on `maybe: Option<str>` encoded `{"name":"n","list":[]}` (omitted) vs. without omit `optional_none: null`. `[VERIFIED: probe output]`
- Unit enum with `@std.Json(rename_all: "snake_case")` encoded `{"severity":"warning"}`; without rename it encodes `"Warning"`. `[VERIFIED: enumprobe output]`

### Pattern 3: Deterministic sorting, diffs, and patch construction

**What:** Sort file entries by path; diagnostics by `(file, line, column, code)`; map arrays by stable keys; sort graph nodes/edges by id/from/to/kind. Build edits in memory (modify signature bytes or TOML text), then generate unified diffs with `diff.format_unified(old, new, "a/<rel>", "b/<rel>", 3)` and verify with `diff.apply_unified`.

**Verified output shape:** `--- a/app/actions/health.blood`, `+++ b/app/actions/health.blood`, `@@ -1,3 +1,3 @@`, context lines, `-old`, `+new`; `apply_unified` returned the new bytes. `[VERIFIED: diffprobe]

### Pattern 4: Compiler diagnostic normalization and Kardio-native checks

**What:** Parse `blood check --json` `diagnostics: Vec<str>` into `(blood_code, message, file, line, column, symbol)`; map known codes to Kardio codes/contracts; recompute `needs`/`fails` signature lists for contract diff and patch; run native checks (TLS, mode, layout, route table) and merge/sort all diagnostics.

**Observed compiler strings (verbatim first lines):**

```text
[check] rejected service_wiring: this call needs `std.sys.Clock`, which the enclosing definition does not hold — write `needs { std.sys.Clock }` on it, or provide it at the root (eff.needs_missing) at eff.blood:6:5 (expr 0)
[check] rejected unhandled_failure: `eff.Boom` is not handled here — add `eff.Boom` to this function's `fails { ... }` clause (`fails { eff.Boom }` where it has none), or handle it with `try { ... } catch { eff.Boom { .. } => ... }` (eff.missing_fails) at eff.blood:20:18 (expr 7)
[load] rejected duplicate_definition: diag.dup (first declared at errors.blood:18:1, duplicate at errors.blood:19:1) (errors.blood) at errors.blood:19:1
```

`[VERIFIED: local effectdiag / diagprobe]`. Each diagnostic also contains a `  --> file:line:col` line; use that as primary location (verified across `[load]` and `[check]` samples).

**Proposed code mapping (slugs discretion):**

| Blood condition | Kardio code | Severity | Contract | Patch |
|---|---|---|---|---|
| `service_wiring` ("this call needs `<Service>` ... does not hold") | `kardio::needs::undeclared` | error | kind `needs`; found = parsed `needs` row; missing = [service]; expected = found + missing; unexpected [] | add service to `needs` row (or insert row) |
| `unhandled_failure` / `undeclared_failure` | `kardio::fails::unhandled` | error | kind `fails`; found = parsed `fails` row; missing = [error]; expected = found + missing | add error to `fails` row (or insert row) |
| Any other Blood check/load diagnostic | `kardio::blood::error` | error | omit contract/patch (D-12); preserve `file`/`line`/`column`/message verbatim; compiler hint optional | omit |
| Prod profile direct/non-proxy TLS | `kardio::tls::direct_in_prod` | warning | kind `tls`; expected `["proxy"]`, found `[effective_tls]` | TOML edit + unified diff |
| Prod non-loopback plaintext bind | `kardio::tls::nonloopback_bind` | warning | kind `tls`; expected `[loopback]`, found `[bind]` | bind edit + diff |
| Fullstack artifact in api mode | `kardio::mode::fullstack_artifact` | error | kind `mode`; expected `[api]`, unexpected `[path]` | omit or remove patch |
| Layout/route violations | `kardio::layout::*` / `kardio::route::*` | error | kind `route`/`mode` | optional |
| Missing `blood` binary | `kardio::env::blood_missing` (error envelope) | error | n/a | n/a |

**Source quotes for exact contracts:** diagnostic code pattern `^kardio::[a-z0-9_]+::[a-z0-9_]+$` (`[VERIFIED: schemas/check.schema.json:36]`), severity enum `["error", "warning", "note"]` (`:38`), contract kinds `["needs", "fails", "route", "sql", "schema", "tls", "mode", "view", "seo", "hub"]` (`:47`), patch `format` const `"unified_diff"` (`:60`). `[VERIFIED: schemas/check.schema.json:31-64]`

### Pattern 5: SKILLS.md multi-block sync

**What:** Split `SKILLS.md` into prose and marker regions `<!-- BEGIN GENERATED: <name> -->` / `<!-- END GENERATED: <name> -->`; maintain blocks `routes`, `models`, `services`, `migrations` (status), `commands` (cheatsheet). Preserve all bytes outside blocks; create missing file from template; append missing blocks; `--check` compares would-be output without writing and exits 1 on any byte difference.

**Current template state:** `templates/SKILLS.md:62-64` currently has only one block named `project-map` with the placeholder text `(updated by kardio sync: routes, models, jobs, migrations)` plus placeholders `{{app_name}}`, `{{mode}}`, `{{db_style}}`, `{{profile}}`, `{{db_driver}}`. Phase 1 must expand it to D-10's multiple blocks while keeping prose. `[VERIFIED: templates/SKILLS.md:1-64]`

### Anti-Patterns to Avoid

- **Putting `@kardio.*`/`@derive(kardio.Table)` in loaded `.blood` files:** Blood 0.0.23 rejects them (`not_built_yet`, `derive_attr`); use `unloaded` declarations + generated plain Blood. `[VERIFIED: targetattrs probe]`
- **Parsing Blood diagnostics/JSON with naive line regexes only:** diagnostics are multi-line rendered strings with source snippets/hints; use header + `-->` parser and preserve unknown text.
- **Building JSON by string concatenation:** escaping and schema drift; use `@derive(std.Json)` + `omit_empty`/`rename_all` or `std.json.Value`.
- **Using `std.sys.argv_command` when output capture is needed:** verified stdout was empty; use `std.sys.command` + `std.sys.arg` (defaults to `Stream.Capture`) or set `stdout = .Capture`.
- **Calling `std.os.from_raw(1)` and dropping it:** `std.os.Fd` is linear; checker rejects `linear_not_consumed`. Avoid `Tty.winsize` on stdio or manage fd ownership; use `COLUMNS`/80 for width first. `[VERIFIED: ttyprobe]`
- **Making `blood check` output the source of truth for composition:** D-14 requires own parser for declarations/routes/models/jobs; compiler data is supplementary.
- **Writing generated dirs under `.kardio/`:** Blood skips hidden dirs (verified); lowered `.blood` files must be in a non-hidden loaded directory.
- **Letting `kardio gen` overwrite shared user files:** route table/custom routes; use marker/region updates or refuse on user edits.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| JSON encoding/decoding of CLI results | Manual string JSON builders | `std.json` `@derive(std.Json)` with `@std.Json(omit_empty)`/`rename_all`, `std.json.Value`/`ObjectBuilder` | Escaping, UTF-8, deterministic fields, schema shape; verified behavior. |
| TOML config parsing/editing | Hand-written key/value scanner | `pkg/toml` (`parse`, `Value.get_*`, `set_value`, `set_string_with`, `edit`) | Comments/dotted keys/quoting; comment preservation verified. |
| Unified diffs and patch application | Custom LCS/diff formatter | `pkg/diff` (`format_unified`, `apply_unified`, `diff_lines`) | Standard headers/hunks; verified output/apply. |
| Content hashes for manifest | Hand-written SHA-256 | `std.crypto.sha256` + `std.enc.hex_32` | Verified vector `abc` → `ba7816bf...`; no custom crypto. |
| Atomic file writes | Temp-file/rename scripts | `std.sys.Fs.write_atomic` (creates sibling temp `O_EXCL`, renames) | Crash-safe replacement and symlink-safe semantics documented in `std.sys.Fs.write_atomic`. |
| Process invocation/shell parsing | Shell strings / manual exec | `std.sys.command` + `std.sys.arg` + `std.sys.in_dir` + `Process.run_status` | No shell injection; captured stdout/stderr; verified. |
| Test execution/shrinking/replay | Reimplementing test runner | `blood test --json` (+ `--engine vm` behavior), target semantics | Blood owns compile/run/shrink/replay tokens; verified JSON fields. |
| Filesystem paths/directories | Manual `/` concatenation | `std.path.join/parent/normalize/relative`; `std.sys.Fs.list/exists/make_dir_all` | Cross-platform path correctness; verified path probe. |
| Dates/timing | Wall-clock strings in output | `std.perf.now_ns()` for `duration_ms`; no timestamps in deterministic JSON | Determinism and no external clock service needed. |

**Key insight:** Blood 0.0.23 already supplies filesystem/process/JSON/hash/TOML/diff primitives and the compiler/test runner; the only substantial bespoke code is the Kardio declaration parser/lowerer, diagnostic normalizer, and CLI presentation layer.

## Common Pitfalls

### Pitfall 1: Target attributes/derives break `blood check` and `blood test`

**What goes wrong:** A generated app containing `@kardio.get(...)`, `@kardio.job(...)`, or `@derive(std.Json, kardio.Table(...))` fails Blood load with `not_built_yet: construct: malformed` / `derive_attr`; `blood test` refuses tests with `incomplete reach`. `[VERIFIED: targetattrs probe]`
**Why it happens:** Blood 0.0.23 has no package-defined attributes/derives; `docs/IMPLEMENTATION-NOTES.md:14-16,26-27` documents this gap.
**How to avoid:** Keep target declarations in files listed in `package.blood` `unloaded` (`["app/routes.blood","app/models","app/jobs"]`), generate plain Blood outputs into loaded `app/generated/`, and have `kardio new`/`gen`/`check` refresh lowered files.
**Warning signs:** `blood check` reports `[load] rejected not_built_yet: construct: malformed` at an attribute line; `blood test` refuses with `incomplete reach`.

### Pitfall 2: Adding the CLI entry makes existing public seed APIs `unwired_export`

**What goes wrong:** `package.blood` `entry: "kardio.cli.main"` causes `blood lint` to warn `unwired_export` for `kardio.create_user` and `kardio.parse_email` (public and tested, unreachable from binary), exiting 1. `[VERIFIED: entrytest probe]`
**Why it happens:** Blood lint treats packages with `entry` as binary packages and flags untested/unwired public exports (`references/traps.md:216-219`).
**How to avoid:** Add `blood-lint.json` with `{"allow": ["unwired_export"]}` (verified exit 0) or wire calls; keep `needs` rows exact to avoid `unused_needs` advice; derive `Copy` on pure enums/structs to avoid `unmarked_copy` advice. `[VERIFIED: entrytest + probe lint JSON]`
**Warning signs:** `blood lint` JSON `warnings > 0`, `findings[].rule == "unwired_export"`.

### Pitfall 3: Hidden `.kardio/` `.blood` files are not compiled

**What goes wrong:** Putting lowered plain Blood files under `.kardio/generated/` makes Blood silently ignore them (hidden directory), so handlers/types are missing at check/test time. `[VERIFIED: unloadprobe: `.kardio/hidden.blood` absent from outline while check passed]`
**Why it happens:** Blood's source discovery skips hidden directories/files.
**How to avoid:** Put lowered `.blood` files in a non-hidden directory (`app/generated/`); reserve `.kardio/` for JSON state/manifest only.
**Warning signs:** `kardio map` lists a route but Blood reports unbound types/symbols; `blood map --outline` lacks generated symbols.

### Pitfall 4: `blood check --json` diagnostics are strings, not structured JSON

**What goes wrong:** Assuming fields `diagnostics[].code/span/file/line` yields empty fields; `blood --json check` returns `{"ok":..., "diagnostics":["[check] rejected ...\n --> file:line:col\n ..."]}` per `references/errors.md:5-18` and probes. `[VERIFIED: effectdiag probe]`
**Why it happens:** Compiler JSON serializes sorted rendered diagnostic strings.
**How to avoid:** Parse first line (`[check]`/`[load]` + `rejected <blood_code>: <message>`), parse the first `--> file:line:col` line for location, parse symbol from `(<symbol>)` before location; preserve verbatim message for generic errors; test with malformed/unparseable diagnostics.
**Warning signs:** Diagnostics with `file:""`/`line:1` fallback where compiler output had a location; missing needs/fails mapping.

### Pitfall 5: `blood test --json` failure data lives in different fields

**What goes wrong:** Looking for a single `failures` array or top-level replay token; actual JSON has `choices[]` with `observation.detail`/`observation.original`/`observation.reduced`/`observation.rerun`; seeded tape tests populate `reduced` while `verify.property` puts `replay token: bt1_...` and `draws [10]` inside `detail`. `[VERIFIED: seedtest/verifyvm probes]`
**How to avoid:** Map `choices` + `refusals` into Kardio's `failures[]`; extract replay token from `observation.reduced`, `observation.original`, or `detail` (`replay token: ...` / `replay bt1_...`); extract minimized value from `reduced` token/detail `draws [...]`; map test locations from own parsed test definitions (compiler detail paths may point inside `.blood/pkgs`).
**Warning signs:** Empty `failures` despite `failed > 0`; replay token absent for verify failures.

### Pitfall 6: `std.json` encodes `Option.None` as `null` and enum variants in PascalCase

**What goes wrong:** Optional schema string fields (`symbol`, `hint`, `mode`, etc.) encoded as `null` violate schema (`type: string`/enum); severity `"Warning"` violates enum `["error","warning","note"]`. `[VERIFIED: probe output OBJ={"severity":"Warning","optional_none":null}]`
**How to avoid:** Mark optional fields `@std.Json(omit_empty)`; annotate enums `@std.Json(rename_all: "snake_case")`; use `Option` only where schema allows `null` (e.g., map route `input_type/output_type` and job `schedule` allow null). `[VERIFIED: enumprobe output `{"severity":"warning"}`; schemas]`
**Warning signs:** JSON Schema validation failures on null/string enum; `jq` sees `"Warning"`/`"Error"`.

### Pitfall 7: `std.sys.argv_command` drops captured output

**What goes wrong:** `Process.run_status(std.sys.argv_command(["git","--version"]))` returned `stdout` length 0 in probe, while `std.sys.command("git")` + `std.sys.arg(mut cmd, "--version")` captured `git version 2.53.0`. `[VERIFIED: cliprobe probe]`
**Why it happens:** `argv_command` did not establish capture streams in this toolchain; `std.sys.command` doc says its default is `Stream.Capture`. `[CITED: std.sys.Command docs via blood show --docs]`
**How to avoid:** Build `std.sys.Command` with `std.sys.command(program)`, `std.sys.arg(mut cmd, arg)`, optional `std.sys.in_dir`; explicitly set `stdout = .Capture`, `stderr = .Capture` if constructing directly. Use `run_status` to inspect nonzero exit codes; `run` fails `std.sys.Nonzero` with output. `[VERIFIED: cliprobe; std.sig:5148-5154]`
**Warning signs:** Compiler JSON empty despite user code errors; `blood` version check unexpectedly blank.

### Pitfall 8: Missing binaries and compiler failures produce different failure modes

**What goes wrong:** Spawning missing `blood` fails `std.sys.Process.run_status` with `std.sys.IoError` (kind `NotFound`), not an exit code; `blood check` compile errors return exit 1 with diagnostic JSON; host refusals return exit 2 JSON like `{"ok":false,"error":"no_project",...}` or `workspace_refused`. `[VERIFIED: cliprobe; noPkg probe; errors.md:10-15]`
**How to avoid:** Wrap spawn in `try/catch std.sys.IoError`; map missing `blood` to `kardio::env::blood_missing` error envelope exit 2 (`UI-SPEC` copy); use `Output.status` match on `.Code { code }`; handle `ok:false` diagnostic list vs. `error` refusal separately; unexpected/unparseable compiler behavior → internal error exit 3.
**Warning signs:** Trap stack trace instead of error envelope; swallowing diagnostics when `blood check` exits 1.

### Pitfall 9: `std.sys.Fs.Fd` is linear and `Tty.winsize` on raw stdio fd fails check

**What goes wrong:** `let fd = std.os.from_raw(1)` then calling `std.sys.Tty.winsize(fd)` triggers `linear_not_consumed: linear value fd must be consumed before scope exit`. `[VERIFIED: ttyprobe]`
**How to avoid:** For width, read `COLUMNS` via `std.sys.Env.var` (clamp 32..100, fallback 80) and use `std.sys.Stdio.is_tty(fd)` for TTY checks (verified `is_tty(1)` works). If true terminal width is required, open/close a real `std.os.Fd` path (e.g. `/dev/tty`) or consume an owned descriptor; do not close stdio fd 1. `[VERIFIED: ttyprobe; std.sys.Stdio.is_tty doc]`
**Warning signs:** `tty=false columns=80` okay; any code calling `winsize` with `from_raw(1)` fails check.

### Pitfall 10: `blood check` uses call-site location for needs/fails, while patch edits declaration row

**What goes wrong:** Normalizing `service_wiring`/`unhandled_failure` location to the function signature line may disagree with compiler location (call site); patch hunk line numbers must be computed from the actual file text, not from diagnostic line blindly (signature may span multiple lines/multiline rows).
**How to avoid:** Parse the target function signature and existing `needs`/`fails` rows from the file; compute expected/found/missing; apply edit in memory at byte offsets (replace span or insert row), then generate diff from before/after bytes with `pkg/diff`; verify `diff.apply_unified(old, diff) == new` and re-run `blood check` in tests.
**Warning signs:** Patch fails `diff.apply_unified` or leaves invalid Blood; contract `expected` doesn't include existing declarations.

### Pitfall 11: `pkg/diff` needs FFI + callback allowlist and `package.lock`

**What goes wrong:** Adding `Dep { name: "diff", source: .Blood }` fails `blood check` with `package.lock: external dependency needs blood pkg lock` or authority approval error listing `allow_ffi` and 10 callbacks. `[VERIFIED: diffprobe; blood pkg add diff --dry-run]`
**How to avoid:** Add dependency with exactly `allow_ffi: true` and the 10 `allow_callbacks` names from the toolchain output, then `blood pkg lock` and commit `package.lock`; install requires Clang 16+ (present: clang 21.1.8). If policy forbids FFI, implement a constrained line-diff fallback and disclose it.
**Warning signs:** `external dependency needs blood pkg lock`; authority approval refusal.

### Pitfall 12: `blood test` target semantics and zero matches

**What goes wrong:** `blood test --json` on zero matches exits 2 and returns JSON `{"ok":false,"exit_code":2,"refusals":[{"name":"<target>","why":"no matching tests"}],"choices":[]}`; passing a deleted path or unknown flag causes refusal. Explicit source file target did reach `tests/smoke_tests.blood` via 1-hop caller in prototype, but `--changed` must handle deleted/config files and graph differences. `[VERIFIED: zero.json, target2.json probes]`
**How to avoid:** Forward explicit targets to `blood test --json`; for `--changed`, filter to existing paths, map via dependency graph to test files, treat unknown/config/manifest files as "run all", map `exit_code:2` refusals to `kardio::test::no_matches` (or unknown target) error envelope exit 2; never treat refused compilation diagnostics silently as zero failures.
**Warning signs:** Wrong exit code (0 instead of 2); no tests picked for an obviously changed action.

### Pitfall 13: Template files cannot be embedded at compile time; hidden drift

**What goes wrong:** `kardio new`/`sync` need `templates/kardio.toml` and `templates/SKILLS.md` contents, but Blood 0.0.23 exposes no `include_str`/embed API (searched `std.sig`/`pkg.sig`/skill docs; none). Reading `templates/` at runtime breaks when binary runs outside repo. `[VERIFIED: grep search]`
**How to avoid:** Keep templates as Blood string constants in `src/cli/templates.blood`; add a repo test comparing embedded constants (or normalized hashes) against `templates/*`; document both locations in CONTRIBUTING/IMPLEMENTATION-NOTES.
**Warning signs:** Binary run in a temp dir cannot find `templates/`; generated files drift from templates.

### Pitfall 14: Shared-file updates and manifest semantics conflict

**What goes wrong:** `gen resource` updates `app/routes.blood` (and maybe shared files) while D-09 says manifest tracks regenerable files and refuses user-edited files. If whole `app/routes.blood` is hashed after generation, any user-added route later makes future `gen resource` refuse or `--force` clobber user routes. `[ASSUMED: design risk from D-09 wording]`
**How to avoid:** Either track per-file hash only for whole-file generated outputs and update shared files by marker-delimited generated regions (e.g., `// BEGIN GENERATED: ...` / `// END GENERATED: ...`), or write generated route declarations into a dedicated generated route fragment lowered into `app/generated/routes.blood` and keep `app/routes.blood` user-editable. Document the chosen scheme in manifest schema and test user-edit+regeneration cycles.
**Warning signs:** `--force` overwrites manual routes; manifest entries for `kardio.toml`/`package.blood`/`SKILLS.md` (forbidden by D-09).

### Pitfall 15: `pkg/toml` API names differ from intuition

**What goes wrong:** `toml.set_string` is not defined in the installed package (probe got `unbound_name`), while `toml.set_value`, `toml.set_string_with(..., toml.Spec.V1_1)`, and `toml.edit` exist. `[VERIFIED: toml_probe; pkg.sig:13279-13284]`
**How to avoid:** Use `toml.set_value(text, path, raw_quoted_value)` or `toml.set_string_with(text, path, value, toml.Spec.V1_1)`, or `toml.edit(text, ops, spec)`; test result contains original comments; parse via `toml.parse` returning `toml.Value` with `get_table`/`get_str`/`get_bool` accessors. `[VERIFIED: pkg.sig:13497-13515]`
**Warning signs:** Compile error `unbound_name: toml.set_string`.

### Pitfall 16: Profile/TLS rule needs explicit effective-config resolution

**What goes wrong:** Checking only `[server].tls` misses `[profiles.prod].tls` overrides (template defines both `[server]` and `[profiles.prod]`); checking all sections warns on dev/test profiles. `[VERIFIED: templates/kardio.toml:8-11,46-50; D-15]`
**How to avoid:** Resolve effective config for active `[app].profile` (`[server]` defaults overridden by `[profiles.<profile>]`); only `profile == "prod"` triggers warnings (D-15); compare effective `tls` to `"proxy"`; parse bind host (`127.0.0.1`, `localhost`, `::1` loopback); generate patch by editing the effective source key (`toml.set_string_with` preserving comments) and diffing `kardio.toml`.
**Warning signs:** Warning fires for dev app with prod section direct-dev; no warning when `[app] profile = "prod"` + `[profiles.prod].tls = "direct-dev"`; patch doesn't apply.

### Pitfall 17: Lint/profile/package constraints on generated apps

**What goes wrong:** Generated apps with a binary `entry` or unused public helpers get lint warnings; unused `needs` produce advice; pure enums without `Copy` produce `unmarked_copy` advice; a generated app with target declarations loaded fails check. `[VERIFIED: probe lint output; appproto lint count 0 when structured correctly]`
**How to avoid:** Generated apps stay library packages (no `entry` until runtime main exists), keep target declarations unloaded, generate plain Blood with only used `needs`/`fails`, derive `Copy` where applicable, and repeat `blood check && blood test && blood lint` on both modes as acceptance.
**Warning signs:** `blood lint` JSON `warnings` nonzero; `unmarked_copy` advice in generated files.

### Pitfall 18: Test baseline state edge cases

**What goes wrong:** `--changed` first run without state file or without a recorded green commit must do a full run (D-19); dirty working tree fingerprint changes without a commit; deleted files or config changes must be handled; state file must not be committed.
**How to avoid:** Treat missing/corrupt state or missing/unresolvable green commit as full run; compute dirty fingerprint over sorted `git status --porcelain` style paths + content SHA-256; treat `kardio.toml`/`package.blood`/shared types/unknown files as all tests; update `.kardio/test-state.json` only when run exits 0 with `failed == 0` and no refusals; add `.kardio/test-state.json` to generated `.gitignore`.
**Warning signs:** `--changed` selects only one test after editing types; state file appears in git status; green partial run marks stale tests green incorrectly.

### Pitfall 19: JSON output purity and human ANSI rules

**What goes wrong:** Human logs/banners/ANSI leak onto stdout under `--json`; non-TTY human output contains ANSI; `NO_COLOR` ignored; paths/diffs wrapped/truncated violating UI-SPEC. `[VERIFIED: docs/CLI.md:9-12; UI-SPEC]`
**How to avoid:** Centralize output: when `--json`, write only the single JSON object + newline to stdout; all diagnostics/logs to stderr only in human mode; check TTY per stream, `NO_COLOR` unset, `TERM != dumb`, never style `--json`; implement wrap-except-path/diff and exact allowed SGR codes per UI-SPEC.
**Warning signs:** JSON parse fails when stdout contains `warning:` lines; raw `\x1b[` visible in piped output; lines truncated with `...`.

### Pitfall 20: Blood 0.0.23 syntax traps in new CLI code

**What goes wrong:** `let mut` is rejected (`old_syntax`), `needs`/`fails` must come after `-> Return` (before `{`), and `fails { str }`/non-error types fail (probe saw `unbound_name` for `str`/`u64`). `[VERIFIED: ttyprobe/cliprobe/effectdiag probes; SKILL.md:20-43]`
**How to avoid:** Follow Blood skill idioms: `let` locals are mutable; write `fn f(...) -> R needs { ... } fails { ... }`; declare named error types for `fails`; mark helpers `priv`/`pub` deliberately; use `provide { ... }` in tests; run `blood check` + `blood lint` frequently.
**Warning signs:** `old_syntax: let mut was removed`; `unhandled_failure` from test helpers missing `provide` services.

## Code Examples

### 1. Entrypoint and manifest (verified build)

```blood
namespace kardio.cli

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } fails { std.sys.IoError } {
    let args = std.os.args()          // program name excluded; args[0] is first argument
    let out = "args=${args.len()}\n"
    std.sys.Stdio.write_out(out)?
    0
}
```

```blood
// package.blood
Package {
    name: "kardio"
    version: "0.1.0"
    entry: "kardio.cli.main"
    deps: [Dep { name: "toml", source: .Blood }]
}
```

```json
// blood-lint.json
{"allow": ["unwired_export"]}
```

`blood build --release -o kardio` produced a working binary from an entrypoint next to `src/`; `blood check`, `blood test`, and `blood lint` passed with the allow config and exact `needs`. `[VERIFIED: entrytest probe]`

### 2. Invoking Blood with captured output and exit status

```blood
fn run_blood(root: str, args: Vec<str>) -> ToolOutput
    needs { std.sys.Process }
    fails { std.sys.IoError }
{
    let cmd = std.sys.command("blood")
    for a in args {
        std.sys.arg(mut cmd, a)
    }
    std.sys.in_dir(mut cmd, root)
    let out = std.sys.Process.run_status(cmd)?
    let code: u8 = match out.status {
        .Code { code } => code,
        _ => 255,
    }
    ToolOutput { code, stdout: out.stdout, stderr: out.stderr }
}
```

Use `std.sys.command` + `std.sys.arg` (not `argv_command`) — verified `stdout` capture works; `run_status` does not fail on nonzero status. `std.sys.Exit` variants: `.Code { code: u8 }`, `.Signal { number: u8 }`, `.Unknown`. `[VERIFIED: cliprobe; std.sig:5146-5154]`

### 3. Schema-shaped JSON with optional omission and snake_case enums

```blood
@derive(std.Json)
@std.Json(rename_all: "snake_case")
pub enum Severity { Error, Warning, Note }

@derive(std.Json)
pub struct Contract {
    pub kind: str,
    pub expected: Vec<str>,
    pub found: Vec<str>,
    pub missing: Vec<str>,
    pub unexpected: Vec<str>,
}

@derive(std.Json)
pub struct Diagnostic {
    pub code: str,
    pub severity: Severity,
    pub message: str,
    pub file: str,
    pub line: u64,
    pub column: u64,
    @std.Json(omit_empty)
    pub symbol: Option<str>,
    @std.Json(omit_empty)
    pub contract: Option<Contract>,
    @std.Json(omit_empty)
    pub hint: Option<str>,
}
```

Verified outputs: `Option` without `omit_empty` → `null`; with `omit_empty` key omitted; enum with `rename_all: "snake_case"` → `{"severity":"warning"}`. `[VERIFIED: probe/enumprobe]`

### 4. Editing TOML and generating/applying a unified diff

```blood
let text = std.sys.Fs.read_text("kardio.toml")?
let app = (toml.parse(text)?).get_table("app") ?? toml.Value.Table { entries: [] }
let mode = app.get_str("mode") ?? "fullstack"
let edited = toml.set_string_with(text, "profiles.prod.tls", "proxy", toml.Spec.V1_1)?

let patch = diff.format_unified(
    std.bytes.of_str(text),
    std.bytes.of_str(edited),
    "a/kardio.toml",
    "b/kardio.toml",
    3,
)
let applied = diff.apply_unified(std.bytes.of_str(text), patch)?
```

Verified `toml.parse`/`get_table`/`get_str`/`set_string_with` preserve comments; `diff.format_unified` output standard headers/hunks and `apply_unified` returns patched bytes; `diff.PatchError` must be in `fails` for `apply_unified`. `[VERIFIED: toml_probe/diffprobe]`

### 5. SHA-256 manifest entry

```blood
let digest = std.crypto.sha256(std.bytes.of_str(file_text))
let hex = std.enc.hex_32(digest)
```

Verified `sha256("abc")` hex equals `ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad`. `[VERIFIED: hash_probe]`

### 6. Atomic write and generated app test prelude

```blood
fn write_file(path: str, text: str) needs { std.sys.Fs } fails { std.sys.IoError } {
    let parent = std.path.parent(path) ?? ""
    if !parent.is_empty() {
        std.sys.Fs.make_dir_all(parent)?
    }
    std.sys.Fs.write_atomic(path, std.bytes.of_str(text))
}
```

```blood
// tests/prelude.blood — stdlib-only Phase 1; add kardio layers when app gains kardio dep
namespace app.tests

pub bundle TestEnv = { std.sys.Clock.Fixed, std.sys.MemFs }
```

```blood
// tests/smoke_tests.blood
namespace app.tests

test "health action returns ok" {
    provide { TestEnv } {
        let h = app.actions.health()
        assert h.status == "ok"
    }
}
```

Prototype passed `blood test --json` with `picked: 1, passed: 1` and `blood lint` 0 findings. `[VERIFIED: appproto probe]`

### 7. Parsing a Blood diagnostic header/location

```blood
// Diagnostic text observed:
// "[check] rejected service_wiring: this call needs `std.sys.Clock`, ... (eff.needs_missing) at eff.blood:6:5 (expr 0)\n --> eff.blood:6:5\n ..."
let first = lines[0]
let tag = if first.starts_with("[check]") { "check" } else { "load" }
let after = first.replace("[check] rejected ", "").replace("[load] rejected ", "")
let colon = after.find(":") ?? 0
let blood_code: view str = after[..colon]
let rest: view str = after[colon + 1..]
// primary location comes from the first line trimmed starting with "--> "
```

No regex package needed; parse header and `-->` line with `starts_with`/`find`/slice. Handle missing `-->` by defaulting location to `1:1` but retain verbatim message. `[VERIFIED: effectdiag/diagprobe diagnostic format]`

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `@kardio.*` / `@derive(kardio.Table)` in compiled files | Target declarations in `unloaded` files; `kardio` lowers into plain Blood files in `app/generated/` | Blood 0.0.23 limitation | Generated apps compile with stock Blood; lowering/codegen is required, not optional. |
| Single `project-map` GENERATED block in `SKILLS.md` | Multiple named GENERATED blocks (routes, models, services, migrations, commands) | D-10 (Phase 1) | Template must be expanded; sync updater must preserve prose and add missing blocks. |
| Wrapping Blood native check diagnostics | Normalize to schema-versioned Kardio diagnostics with contract/hint/patch; generic fallback `kardio::blood::error` | Phase 1 contract (D-12) | Agents get stable codes/patches despite compiler emitting rendered strings. |
| Ad-hoc CLI JSON/TOML/process code | `std.json` derives with `omit_empty`/`rename_all`, `pkg/toml`, `pkg/diff`, `std.sys.command` capture | Verified Blood 0.0.23 | Avoids escaping/format/write/parse bugs. |
| Generated-app test package depending on `kardio` layers | Phase 1 generated app is stdlib-only (D-05); abstract/ship std prelude now, add kardio layers when dependency arrives | Phase 1 decision | Keeps fresh app buildable without published package; requirement wording needs reconciliation. |
| `let mut` / old syntax | `let` (locals mutable by default), mut at call sites; `needs`/`fails` after return type | Blood 0.0.23 | Code must follow current Blood syntax; `blood lint`/`check` catch old forms. |

**Deprecated/outdated:**
- `let mut` local declarations: rejected with `old_syntax` in 0.0.23. `[VERIFIED: cliprobe probe]`
- `std.sys.argv_command` for captured subprocess output: use `std.sys.command`/`std.sys.arg`. `[VERIFIED: cliprobe]`
- Hidden `.kardio` directory for generated `.blood` sources: Blood skips hidden dirs. `[VERIFIED: unloadprobe]`
- `pkg/git` for repository initialization/status: only object/index/ref primitives exist; use `git` CLI via Process. `[VERIFIED: pkg.sig]`

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Generated target declarations live in `app/routes.blood`, `app/models/*.blood`, `app/jobs/*.blood`, are listed under `package.blood` `unloaded`, and lower to plain Blood in `app/generated/` (models/routes/jobs). | Architecture Patterns, Pitfalls 1/3/14 | If kardio must keep declaration files outside package tree or use another generated path, lowering/parser/file layout changes across all generators and tests. |
| A2 | Generated app `package.blood` contains name/version + `unloaded`; no `entry:` until an app `main` exists. | Architecture Patterns | If D-04 "имя пакета/entry" requires an entry, a minimal main/entry must be added and generated app lint/build behavior changes. |
| A3 | Phase 1 generated test prelude uses stdlib-only deterministic layers (`std.sys.Clock.Fixed`, `std.sys.MemFs`), with canonical kardio layers documented/commented until the app gains the `kardio` dependency; generated property tests use seeded `std.Tape` tests (no `pkg/verify` app dependency). | Summary, Open Questions 2/3 | TEST-01 literal layer names cannot compile without a kardio dependency; must choose std-only + docs, vendor layers, or relax D-05. |
| A4 | Manifest path is `.kardio/generated.json`; shared file updates (`app/routes.blood`) use generated marker regions or separate generated fragments rather than whole-file hash tracking. | Pattern 3, Pitfall 14, Open Question 6 | If whole-file hashing is required by D-09 for routes.blood, user route edits cause repeated refusals/--force clobbering. |
| A5 | Commands that do not need the Blood compiler (`new`, `gen`, `sync`, and pure static `map`/`routes`) do not fail when `blood` is absent; `check`/`test` return `kardio::env::blood_missing` exit 2. | Architecture Patterns, Pitfall 8 | If every command must probe `blood` presence, offline scaffolding changes; easy to adjust in one helper. |
| A6 | TLS non-loopback warning covers effective bind hosts outside `127.0.0.1`/`::1`/`localhost` when not behind a proxy; separate slug `kardio::tls::nonloopback_bind` is acceptable. | Pattern 4, Pitfall 16 | Exact warning set/code copy may differ from checker expectations; message/hint for direct TLS are fixed by UI-SPEC. |
| A7 | `kardio routes --json` shape: `{schema_version, command:"routes", ok, app:{name,profile,mode}, routes:[...], channels:[...], streams:[...]}` reusing map route/channel fields; `test` failure entries use fields listed in `docs/CLI.md:120-121`. | CLI-08, CLI-09 | No schema file constrains these; if an external grader expects extra keys (e.g., per-route `mode`), additive fields needed. |
| A8 | Scaffold details: health route `/health`, model `Health`/table `health_reports`, migration `0001_init.sql`, fullstack adds HTML route `/` + `app/views/index.blood` + `app/assets/kardio.css` per UI-SPEC copy; API omits fullstack files and sets capabilities false. | CLI-03, MODE-01..03 | Generated file names/copy may be checked by acceptance tests; UI-SPEC fixes scaffold page copy and CSS tokens. |
| A9 | `kardio check PATH` resolves PATH as project root when directory; file targets resolve upward to nearest `kardio.toml`/`package.blood`; `blood check` runs with `in_dir(root)`. | CLI-06 | Path-target semantics could be interpreted as compiler target; blood check accepts PATH/SYM; align tests. |
| A10 | No compile-time file embedding means embedded templates in Blood constants must be kept in sync with `templates/`; `package.blood` dependencies `toml` and `diff` are acceptable project dependencies. | Pattern 5, Pitfall 13, Standard Stack | Adding FFI `diff` may be rejected by policy; fallback pure-Blood diff needed; template drift tests catch mismatch. |
| A11 | `blood-lint.json` `{"allow": ["unwired_export"]}` is an acceptable way to keep repo `blood lint` at 0 findings after adding `entry`. | Standard Stack, Pitfall 2 | If project forbids lint allow entries, must wire public seed functions or restructure package; changes lint gate. |
| A12 | `kardio` `@kardio.*` target syntax parser can accept target attributes in unloaded files; generated plain outputs must strip target attributes/derives and copy bodies/fields. | Architecture Patterns, Pitfall 1 | If planner chooses plain-Blood-with-comments declarations instead of target attributes, lowering output shape differs (but unloaded mechanism still works). |

## Open Questions (RESOLVED)

1. **Lowering ownership and side effects during `kardio check`**
   - What we know: D-07 says `kardio gen`/`kardio check` lower declarations into plain Blood files; `unloaded` files are ignored by Blood; a prototype passes with `app/generated/` plain Blood files.
   - What's unclear: whether `kardio check` should write refreshed `app/generated/*` (and what happens if the user edited a generated file), or report a stale-generated diagnostic and require `kardio gen`/sync; also whether `--json` check must stay side-effect free.
   - Recommendation: have `gen` write lowered files; `check` regenerates changed `app/generated/*` atomically only when the lowered target matches manifest hash, otherwise emits `kardio::generated::user_edited` (or `stale`) diagnostic; test both raw `blood check` after `new` and after editing declarations.
   - **RESOLVED:** Plan 01-05 Task 1 step 3 (`run_check`) recomputes lowered `app/generated/{models,routes,jobs}.blood`; when on-disk bytes equal the lowered output it writes nothing; when the file is absent or its SHA-256 equals the `.kardio/generated.json` entry it writes atomically and updates the manifest; otherwise it emits `kardio::generated::user_edited` (Error, exit 1) without writing (D-07, D-09). `--json` check therefore may refresh manifest-matching generated files before compiling; that side effect is accepted. `gen --dry-run` remains write-free (Plan 01-03 Task 2).

2. **TEST-01 prelude names vs. D-05 no-`kardio` dependency**
   - What we know: D-05 forbids the generated app depending on package `kardio` in Phase 1; TEST-01 names `kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory`, `std.sys.Clock.Fixed`, `std.sys.MemFs`; `kardio.Hub` does not exist yet in `src/`.
   - What's unclear: whether acceptance inspects literal prelude names in generated files or only verifies deterministic/no-Docker behavior.
   - Recommendation: generate a working stdlib-only `tests/prelude.blood` bundle `{ std.sys.Clock.Fixed, std.sys.MemFs }` with a comment listing the future kardio layers and a `SKILLS.md` canonical prelude snippet; when the app gains the `kardio` dependency, extend the bundle. Flag to user/planner explicitly rather than trying to compile nonexistent layers.
   - **RESOLVED:** Locked D-05 wins in Phase 1: the generated `tests/prelude.blood` is a stdlib-only `pub bundle TestEnv = { std.sys.Clock.Fixed, std.sys.MemFs }` with a comment naming the future `kardio.Db.Memory`, `kardio.Queue.Inline`, `kardio.Hub.Memory` layers, and the generated smoke/property tests run deterministically with no Docker, ports, or network (Plan 01-02 Tasks 1-2; Plan 01-03 Task 3; Plan 01-06 Task 3 docs). **Flagged conflict / assumption requiring explicit user approval if literal prelude names are mandated:** TEST-01 names kardio layers that do not exist until Phase 2+ and would violate D-05; the stdlib-only reading is recorded as the resolved assumption in Plan 01-02's `must_haves` and `flagged_assumptions` (see `01-02-PLAN.md`), and extending the bundle happens when the generated app gains the `kardio` dependency.

3. **Generated property test scaffold dependency**
   - What we know: CLI-05 says `gen resource` scaffolds a property test; `pkg/verify` is a package dependency, and seeded `(seed: u64, mut t: std.Tape)` tests live in stdlib and emit replay tokens in `blood test --json` (`observation.original/reduced`).
   - What's unclear: whether generated apps may add `test_deps: [Dep { name: "verify", source: .Blood }]` despite D-05 "only Blood stdlib".
   - Recommendation: use a seeded `std.Tape` property test in generated apps (no dependency); keep a `pkg/verify` fixture in the repo/acceptance tests to verify `verify.property` replay-token extraction; if literal `pkg/verify` codegen is required, add `test_deps` and `package.lock`.
   - **RESOLVED:** Generated `gen resource` tests use a seeded `std.Tape` property-test scaffold with no `pkg/verify` dependency (D-05; Plan 01-03 Task 3). A separate repo fixture `tests/fixtures/verify_app` with `test_deps: verify`, `package.lock`, `kardio.toml`, and one `verify.property` test exercises invariant specs through both `blood test --json` and the built `kardio test --json` (Plan 01-06 Task 3).

4. **FFI allowlist for `pkg/diff`**
   - What we know: `pkg/diff` requires `allow_ffi: true` + 10 callbacks and `package.lock`; verified build and apply work with Clang 21.1.8.
   - What's unclear: whether the project accepts FFI in the CLI package.
   - Recommendation: accept `pkg/diff` (first-party Blood package, no external registry); otherwise implement a constrained unified-diff emitter/apply for line replacements and document the tradeoff.
   - **RESOLVED:** Accept the first-party `pkg/diff` dependency with `allow_ffi: true` and the exact 10 `allow_callbacks`, added via `blood pkg add` and pinned in committed `package.lock` (Plan 01-01 Task 1; threats T-01-02/T-01-SC). Clang 16+ is on PATH per Environment Availability; no pure-Blood fallback is planned.

5. **Exact JSON shapes without schema files**
   - What we know: `check.schema.json`, `gen.schema.json`, `map.schema.json` are exact; `routes`, `sync`, `test`, and error envelopes are described only in prose or examples (`docs/CLI.md:94,104-121,172-175,191-208`).
   - What's unclear: exact field names/types for `routes` (mode metadata, streams), `sync` result, `test` failure entries (e.g., `minimized` value type), and whether additive fields are allowed.
   - Recommendation: define strict structs matching the documented fields; keep all documented fields; include `schema_version:"1"` and `command`; validate with tests documenting the chosen shapes; avoid undocumented nested objects.
   - **RESOLVED:** Strict structs with `schema_version: "1"` and `command` are defined and tested: error envelope (Plan 01-01 Task 1/3), `routes --json` with `app`/`routes`/`channels`/`streams` and per-item `mode` (Plan 01-04 Task 2, A7), `sync --json` `{schema_version, command, ok, updated, path, message?, hint?}` (Plan 01-04 Task 3), `test --json` top-level counts plus failure entries `{test, file, line, message, minimized?, replay?}` (Plan 01-06 Task 1). `docs/CLI.md` documents these shapes and the state/manifest formats in Plan 01-06 Task 3; `schemas/*.json` stay unchanged and authoritative for `check`/`gen`/`map`.

6. **Shared-file manifest strategy (routes.blood and generated regions)**
   - What we know: D-09 says manifest contains only regenerable files with paths + SHA-256; `kardio.toml`, `package.blood`, `SKILLS.md` excluded; `gen resource` updates routes and smoke tests.
   - What's unclear: whether `app/routes.blood` is in the manifest as a whole file; how user custom routes coexist with future `gen resource`.
   - Recommendation: track whole-file generated outputs in `.kardio/generated.json`; update `app/routes.blood` via marker-delimited generated entries (e.g., `// BEGIN GENERATED: resource Invoice`) or write route declarations into a generated file loaded by kardio; never whole-file overwrite shared routes. Document manifest schema explicitly.
   - **RESOLVED:** `.kardio/generated.json` tracks only whole-file regenerable outputs (generated declaration/action files, migrations, tests, and `app/generated/*.blood`); `app/routes.blood` is never in the manifest and is exempt from the manifest user-edit refusal (Plan 01-03 Task 2). `gen channel`/`gen resource` update `app/routes.blood` only inside `// BEGIN GENERATED: <id>` / `// END GENERATED: <id>` markers, appending a new block when absent and preserving every byte outside markers, without requiring `--force` (Plan 01-03 Task 3; threat T-01-10). Manifest schema is documented in Plan 01-06 Task 3.

7. **Which commands require `blood` on PATH**
   - What we know: D-02 specifies error envelope/exit 2 when `blood` missing; `blood check`/`blood test` clearly invoke it; D-14 says `map`/`routes`/`sync` use own parser plus `blood check/map` as supplementary compiler data.
   - What's unclear: whether `map`/`routes`/`sync` should fail with `kardio::env::blood_missing` if `blood` is absent, or degrade to static data.
   - Recommendation: restrict hard dependency to `check` and `test`; keep `new`/`gen`/`sync`/static `map`/`routes` working offline; if planner wants compiler graph for `map`, make blood optional with fallback. Test missing-binary behavior for `check` at minimum.
   - **RESOLVED:** Only `check` and `test` hard-depend on `blood`: missing binary maps to `kardio::env::blood_missing` error envelope exit 2 (Plans 01-02 Task 3, 01-05 Task 1, 01-06 Task 1). `new`/`gen`/`sync`/`map`/`routes` work offline; `map`/`routes`/`sync` consume `blood map --json`/`blood map --json --outline` as optional supplementary compiler data and fall back to pure static analysis when blood is absent or fails (Plan 01-04 Tasks 1-3; A5). No `blood` version check is performed (D-02).

8. **Exact TLS predicate for non-loopback plaintext binds**
   - What we know: D-15 warns when effective prod `tls != "proxy"` or bind is non-loopback plaintext without proxy; template has `[server]` and `[profiles.prod]` defaults.
   - What's unclear: whether `tls = "proxy"` with bind `0.0.0.0:4000` should warn (proxy on another host => plaintext over network) or only `tls != "proxy"` + non-loopback.
   - Recommendation: warn on `tls != "proxy"` with `kardio::tls::direct_in_prod` (UI-SPEC copy/patch), and separately warn when effective bind host is non-loopback (regardless of proxy, unless Unix socket) with `kardio::tls::nonloopback_bind`; loopback set `127.0.0.1`, `localhost`, `::1`; dev/test profiles no warnings.
   - **RESOLVED:** Aligned to locked D-15/TLS-01 wording ("non-loopback plaintext bind without a proxy"): Plan 01-05 Task 3 emits `kardio::tls::direct_in_prod` when active profile is `prod` and effective `tls != "proxy"`; it emits `kardio::tls::nonloopback_bind` only when active profile is `prod`, effective `tls != "proxy"` (no proxy declared), and the effective bind host is outside `127.0.0.1`/`localhost`/`::1` and not a Unix socket path. With `tls = "proxy"` a non-loopback bind emits no nonloopback warning; dev/test profiles emit none. Tests cover both `tls = "direct-dev"` + `0.0.0.0:4000` (both warnings) and `tls = "proxy"` + `0.0.0.0:4000` (no warning).

9. **Fullstack artifact detection set in `kardio check`**
   - What we know: MODE-02/CLI-06 reject fullstack-only views/assets/SEO artifacts in API apps; UI-SPEC exact diagnostic message/hint for `<path>`.
   - What's unclear: whether capabilities flags in `kardio.toml` (`views/assets/seo` true) count as artifacts, and whether SEO artifacts are only `sitemap.xml`/`robots.txt`/metadata fields or any view file.
   - Recommendation: reject any path under `app/views/` or `app/assets/`, plus SEO/form/session capability flags enabled in API mode; report one diagnostic per artifact sorted by path; treat fullstack checks in Phase 1 as basic presence/metadata validation pending Phase 5.
   - **RESOLVED:** `--mode api` renders all fullstack-only capability flags false and omits their files (Plan 01-02 Task 1/2): `views`, `assets`, `seo`, `forms`, `sessions`, `admin` (both `[capabilities] admin` and `[admin] enabled`); `auth`/`authz` stay enabled in both modes as shared capabilities. `kardio check` in api mode rejects, one diagnostic per artifact sorted by path/key, any file under `app/views/**` or `app/assets/**`, root `sitemap.xml`/`robots.txt`, and any enabled fullstack-only flag (`capabilities.views|assets|seo|forms|sessions|admin`, `admin.enabled`) with `kardio::mode::fullstack_artifact` (Plan 01-05 Task 1 step 4 and Task 3 tests). Fullstack checks stay basic presence/metadata validation in Phase 1 (pending Phase 5).

10. **Route table/channel syntax details**
    - What we know: target syntax examples show `@kardio.get/post/...`, `@kardio.channel`, `@kardio.job(queue:, retries:)`, `@derive(std.Json, kardio.Table(name:))`; `schemas/map.schema.json` defines output only.
    - What's unclear: exact param/attr syntax the static parser must accept for middleware, channels, streams, jobs schedules, field PK/nullability, and how route declarations reference action implementations (duplicate signature vs. handler-only).
    - Recommendation: centralize grammar in `src/cli/parse/` with one canonical target subset; generated templates use it; parser tests cover multiline signatures, attributes with args, comments, and unknown attrs as diagnostics; use `blood map --outline` as secondary signature check.
    - **RESOLVED:** A single canonical grammar lives in `src/cli/parse.blood`: `@kardio.<get|post|put|patch|delete|head|options>("<path>")` + `fn <handler>(...) -> <Type>`; `@kardio.channel("<path>")`/`@kardio.stream("<path>")` + `fn <handler>`; `@kardio.job(queue: "<q>", retries: N[, schedule: "<cron>"])` + `fn <name>()` with optional `needs`/`fails`; `middleware "<name>" { ... }` groups concatenating outer-to-inner; `@derive(std.Json, kardio.Table(name: "<table>"))` models with field PK/nullability. Malformed/unknown `@kardio.*` fails `kardio::parse::invalid_declaration` with `file:line`; tests cover multiline signatures, attributes with arguments, comments, and middleware groups (Plan 01-03 Tasks 1/3; Plan 01-04 Task 1). `blood map --json --outline` is consulted only as supplementary signature data with static fallback (Plan 01-04 Task 1, D-14).

11. **Generated property replay extraction across engines**
    - What we know: seeded tape test (`engine: vm`) populates `observation.original`/`reduced`; `verify.property` in native/vm puts `replay token: bt1_...` and `draws [...]` in `detail` with empty `original`/`reduced`.
    - What's unclear: whether `kardio test` should force `--engine vm` for all tests or rely on automatic engine selection; whether `minimized` should be a rendered string or structured value.
    - Recommendation: do not force engine; parse both shapes into `minimized` string + `replay` token; test both a seeded tape fixture and a `pkg/verify` fixture.
    - **RESOLVED:** `kardio test` does not force `--engine`; it parses both shapes into string fields `minimized` and `replay`: `observation.reduced`/`original` first, then `detail` substrings `draws [...]` for `minimized` and `replay token: <token>`/`replay <token>` for `replay` (Plan 01-06 Task 1). Tests cover seeded tape-shaped JSON and detail-token-shaped JSON, plus the `tests/fixtures/verify_app` `pkg/verify` fixture run through both `blood test --json` and the built `kardio test --json` (Plan 01-06 Task 3).

12. **Generated fullstack smoke route composition**
    - What we know: UI-SPEC defines fullstack scaffold page copy, ledger labels, CSS tokens, metadata title/description; CLI-03 requires HTML smoke route; Phase 1 has no `kardio.Html`/`pkg/html` runtime.
    - What's unclear: exact handler/view stub representation that stays plain Blood 0.0.23 and passes check/test/lint without `kardio` dependency.
    - Recommendation: generate static plain-Blood constants/function returning the scaffold HTML string and page metadata constants in `app/views/index.blood` (or equivalent), plus a route declaration in `app/routes.blood`; smoke test asserts the rendered content/metadata invariants; keep API mode free of these files.
    - **RESOLVED:** Fullstack scaffolds a static plain-Blood HTML smoke route: `@kardio.get("/") fn index() -> str` in `app/routes.blood` (lowered into `app/generated/routes.blood`), `app/actions/index.blood` returning `app.views.render()`, and `app/views/index.blood` with `PAGE_TITLE`, `PAGE_DESCRIPTION`, `PAGE_LANG`, `render_scaffold(...)`, and `pub fn render() -> str`; the fullstack smoke test asserts health plus rendered content/metadata invariants (Plan 01-02 Tasks 1-2). API mode omits the route, action, view, and assets (Plan 01-02 Task 2); map/routes tests expect two fullstack routes (`GET /`, `GET /health`) and one api route (`GET /health`) (Plan 01-04 Tasks 1-2). No `kardio` dependency (D-05).

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Blood compiler/toolchain (`blood`) | Build/check/test/lint and CLI subprocess | ✓ (`/home/dzmitry/.blood/bin/blood`) | 0.0.23 (#304e45c1) | None — missing `blood` is `kardio::env::blood_missing`, exit 2 |
| Clang/cc | `blood build` native binary; `pkg/diff` FFI linking | ✓ (`/home/dzmitry/.local/bin/clang`, `/usr/bin/cc`) | clang 21.1.8, cc 15.2.0 (Blood requires Clang 16+) | None for build; check/test without native build may still run interpreter/native test |
| `git` CLI | `new` git init detection; `test --changed` baseline/diff | ✓ (`/usr/bin/git`) | 2.53.0 | If missing: full test run on `--changed`; skip git init with warning (decision pending) |
| `pkg/toml` | Parse/edit `kardio.toml` | ✓ via `blood pkg add`/cache | 0.1.0, commit `f3fc22cb0bea` | None; pinned `package.lock` |
| `pkg/diff` | Unified diffs/patches | ✓ via `blood pkg add` with allow flags; verified compile/run | 0.1.0, commit `f3fc22cb0bea` | Pure-Blood line diff fallback if FFI disallowed |
| `pkg/verify` | Test fixtures exercising invariant replay tokens | ✓ via `blood pkg add`/cache | 0.1.0, commit `f3fc22cb0bea` | Seeded `std.Tape` tests for generated-app scaffolds |
| Docker / ports / network | Deterministic test execution | Not needed (by design) | — | — |
| Linux x86-64-v3 host | Blood 0.0.23 target | ✓ | Linux x86_64 | — |

**Missing dependencies with no fallback:** none.
**Missing dependencies with fallback:** none currently; `pkg/diff` FFI depends on Clang being present (it is), else pure-Blood fallback.

## Validation Architecture

Nyquist validation is enabled (no `.planning/config.json` setting `workflow.nyquist_validation: false` was found; key absent → enabled).

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Blood 0.0.23 built-in test runner (`test "..." { ... }` blocks in `*_tests.blood`; `provide { ... }` layers; `blood test --json`) |
| Config file | None — tests discovered by suffix (`*_tests.blood`, `tests.blood`, `*_spec.blood`); existing seed tests in `src/*_tests.blood` |
| Quick run command | `blood check && blood test src/cli/<module>_tests.blood` (per changed module) |
| Full suite command | `blood test && blood lint` |
| Repo gate | `blood check && blood test && blood lint` (0 lint findings) |

### Phase Requirements → Test Map

| Req ID | Behavior to test | Test Type | Automated Command (runnable <30s where noted) | File Exists? |
|--------|------------------|-----------|---------------------------------------------|--------------|
| CLI-01 | Every Phase 1 command accepts `--json`; one JSON object on stdout; no ANSI/banner; deterministic order; stderr logs in human mode | unit + integration | `blood test src/cli/contract_tests.blood` | ❌ Wave 0 |
| CLI-02 | Exit codes 0/1/2/3; error envelope for usage/config/env/internal; stable `kardio::area::slug` codes; `blood` missing → exit 2 | unit + integration | `blood test src/cli/errors_tests.blood` | ❌ Wave 0 |
| CLI-03 | `new` fullstack/api file plans, dry-run `gen.schema.json`, non-empty refusal, git init only outside repo, generated app passes blood check/test/lint | integration (TempDir + real blood/git) | `blood test src/cli/new_tests.blood` | ❌ Wave 0 |
| CLI-04 | `sync` creates missing SKILLS.md, updates multiple GENERATED blocks, preserves prose, `--check` no-write exit 1, up-to-date idempotent | unit + integration | `blood test src/cli/sync_tests.blood` | ❌ Wave 0 |
| CLI-05 | `gen` dry-run no writes, schema-shaped files/diffs/actions/next_commands, atomic writes, manifest SHA-256, user-edit skip/refuse/--force, migration max+1, fullstack vs api resource | unit + integration | `blood test src/cli/gen_tests.blood` | ❌ Wave 0 |
| CLI-06 | `check --json` schema strict decode, blood diagnostics normalized, contract diffs/patches apply and fix, mode/layout/TLS checks, summary/count/order, warnings-only exit 0 | unit + integration | `blood test src/cli/check_tests.blood` | ❌ Wave 0 |
| CLI-07 | `map --json` conforms `map.schema.json` (strict decode), mode/routes/channels/models/jobs/migrations/graph deterministic and accurate | unit + integration | `blood test src/cli/map_tests.blood` | ❌ Wave 0 |
| CLI-08 | `routes --json` lists routes/channels/streams with method/path/handler/types/needs/fails/mode/middleware deterministically | unit + integration | `blood test src/cli/routes_tests.blood` | ❌ Wave 0 |
| CLI-09 | `test` targets, `--changed` baseline/full-run/no-change/config-change/graph mapping, zero-match exit 2, failure details, replay tokens from tape and verify fixtures | unit + integration | `blood test src/cli/testcmd_tests.blood` | ❌ Wave 0 |
| MODE-01 | `new` default fullstack, mode persisted, templates/SKILLS mode-specific; both modes pass blood check/test/lint | integration | `blood test src/cli/new_tests.blood` | ❌ Wave 0 |
| MODE-02 | Shared core layout/effects/tests; api omits fullstack files/capabilities; `check` rejects fullstack artifacts with `kardio::mode::fullstack_artifact` | integration | `blood test src/cli/mode_tests.blood` | ❌ Wave 0 |
| MODE-03 | `gen/sync/map/routes` reflect mode; fullstack resource adds view/page metadata, api JSON-only | integration | `blood test src/cli/mode_tests.blood` | ❌ Wave 0 |
| EFFECT-01 | Undeclared needs and unhandled failures map to stable codes, contract diff, hint, applyable patch; apply patch then check clean; no ambient state | unit + integration | `blood test src/cli/diagnostics_tests.blood` | ❌ Wave 0 |
| TLS-01 | Active prod profile direct TLS/non-loopback warns with patch hint, exit 0; dev/test profiles no warning; patch applies | unit + integration | `blood test src/cli/tls_tests.blood` | ❌ Wave 0 |
| TEST-01 | Generated smoke test/prelude deterministic, fixed clock/MemFs, no Docker/ports/network; generated property/smoke tests run under kardio test | integration | `blood test src/cli/testcmd_tests.blood` (generated fixture) | ❌ Wave 0 |

### Sampling Rate

- **Per task commit:** `blood check` plus targeted `blood test <changed _tests.blood>` (and `blood lint` for CLI code edits to keep 0 findings).
- **Per wave merge:** `blood test && blood lint` in repo; regenerate/verify both fullstack and API scaffold snapshots.
- **Phase gate:** `blood check && blood test && blood lint`; build binary with `blood build --release -o <tmp>/kardio`; run end-to-end acceptance covering all 6 roadmap success criteria in temp dirs (new fullstack/api, check diagnostics + patch apply, gen resource dry-run/real + manifest conflict, map/routes/sync, test --changed/replay, generated app blood check/test/lint).

### Wave 0 Gaps

- [ ] `src/cli/*_tests.blood` — no CLI tests exist yet; create per-module sibling tests for args, errors, output/ANSI, parser, templates/codegen, diagnostics, TLS, map/routes, sync, test command.
- [ ] Test helpers/fixtures (`src/cli/test_support.blood` or similar): TempDir project builder, `provide { std.sys.Stdio.Capture }` output assertions, `ToolRunner.Fake` layer (since `std.sys.Process.Test` only returns exit 0/empty output), temporary git repo helper, generated-app fixture builder.
- [ ] Strict schema-shape structs with `@derive(std.Json, deny_unknown_fields)` mirroring `check.schema.json`, `gen.schema.json`, `map.schema.json` (Blood native schema-conformance assertion without external JSON Schema library).
- [ ] Fixture packages: `tests/fixtures/verify_app` (or generated temp package) with committed `package.lock` for `verify` property test; `tests/fixtures/dirty_app` with `pkg/verify`/config-error cases; no network fetch at test time.
- [ ] `templates` sync test comparing embedded `src/cli/templates.blood` constants to `templates/kardio.toml` and `templates/SKILLS.md`.
- [ ] CLI entry/build smoke test (build `kardio` binary from `kardio.cli.main`, run `--help`, `--json` error path) — can be a separate acceptance task to keep unit runs <30s.
- [ ] Update repo verification expectations after adding `package.lock`/`blood-lint.json`/entry: `blood check`, `blood test`, `blood lint` all green including existing 6 seed tests.

## Security Domain

Security enforcement is enabled (absent in config = enabled).

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | Local developer CLI; no user authentication in Phase 1 (generated app auth is later phase). |
| V3 Session Management | no | No sessions/cookies in Phase 1 CLI; generated fullstack forms/sessions are Phase 5. |
| V4 Access Control | yes | Constrain all writes to explicit target/project root; validate app name/Name/field identifiers; refuse path traversal/absolute segments; skip symlinks when walking/generating; refuse non-empty target; manifest/`--force` discipline. |
| V5 Input Validation | yes | `std.os.args` parser with explicit allowlists; validate `--mode`/`--db`/Name/fields syntax before writing; bounds-safe parsing of `.blood`/TOML (use `get_view`/slice checks, avoid unchecked indexing traps on untrusted files); validate every JSON result shape via strict structs; validate compiler diagnostics safely. |
| V6 Cryptography | yes (limited) | Use `std.crypto.sha256` + `std.enc.hex_32` for manifest change detection (integrity heuristic, not a trust boundary); never hand-roll crypto; do not treat unaudited Blood crypto/TLS as production security; generated config defaults `tls = "proxy"`. |

### Known Threat Patterns for Blood CLI + code generation

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Path traversal / writing outside project via app names, `--fields`, or generated paths (`../`, absolute paths) | Tampering / Elevation | Validate identifiers against strict regex; join with `std.path.join` and reject normalized paths escaping project root; refuse non-empty/unsafe targets; never derive paths from raw user strings without validation. |
| Command injection through `blood`/`git` invocation | Tampering | Use `std.sys.command`/`std.sys.arg` argument arrays, never shell strings (`std.sys.shell_command`); pass paths via `in_dir`; no user string interpolation into shell. |
| Symlink traversal / TOCTOU when walking/writing generated tree | Tampering | Use `lstat`-style checks (`FileKind.Symlink`), do not follow symlinks when walking; write via `std.sys.Fs.write_atomic` (`O_EXCL` temp + rename); verify manifest hashes immediately before writes. |
| JSON/terminal injection from compiler messages or file paths | Tampering / Info disclosure | Encode JSON via `std.json` (no raw string interpolation); under `--json` emit zero ANSI/control escapes; human output sanitize control chars or use controlled formatting; never echo untrusted text as ANSI-pass-through. |
| Manifest tampering / overwriting user edits | Tampering | SHA-256 manifest committed; hash check before update; `--force` only explicit; dry-run never writes; temp files cleaned on failure. |
| Template/code injection from app name, fields, or Names | Tampering | Validate names/types/field identifiers; render templates with exact string replacement escaping context (`kardio.toml` strings, Blood identifiers, Markdown/SKILLS); reject invalid characters rather than escaping into code. |
| Malicious config forcing direct TLS / non-loopback binding | Spoofing / Info disclosure | `tls = "proxy"` default; `kardio check` warning + patch for prod direct TLS/non-loopback; never silently enable direct TLS; generated config uses loopback/proxy. |
| Unbounded/malformed project files causing traps or resource exhaustion | Denial of Service | Parse with explicit size limits/bounds checks; avoid unchecked `v[i]` on untrusted content; emit diagnostics instead of trapping; cap file reads (e.g., read_regular_bounded) where sensible. |

## Sources

### Primary (HIGH confidence)

- Local canonical docs read this session: `docs/CLI.md` (lines 1-208), `docs/SPEC.md` (architecture/compatibility, re-read after doc updates), `docs/IMPLEMENTATION-NOTES.md` (lines 1-57), `schemas/check.schema.json`, `schemas/gen.schema.json`, `schemas/map.schema.json`, `templates/kardio.toml`, `templates/SKILLS.md`, `AGENTS.md`, `CONTRIBUTING.md`, `.planning/PROJECT.md`, `.planning/REQUIREMENTS.md`, `.planning/ROADMAP.md`, `.planning/STATE.md`, `.planning/phases/01-cli-and-agent-contract/01-CONTEXT.md`, `01-UI-SPEC.md`.
- Blood 0.0.23 installed skill/docs: `~/.blood/toolchains/v0.0.23/share/skill/SKILL.md`, `references/language.md`, `references/errors.md`, `references/traps.md`, `std.sig`, `pkg.sig`, `examples/cli/main.blood`, `examples/io.blood`, plus `blood show --docs` outputs for `std.json.Attrs`, `std.sys.Command`, `std.sys.Output`, `std.sys.Exit`, `std.sys.Process.Test`, `std.test.MemFs`, `std.sys.Fs.write_atomic`, `std.sys.Fs.make_dir_all`, `std.sys.Fs.list`, `std.sys.Fs.exists`, `std.sys.Stdio.is_tty`, `std.sys.Tty`, `cli.Command`, `cli.parse`, `std.crypto.sha256`, `std.enc.hex_32`, `std.json.PrettyOptions`, `std.json.ObjectBuilder`, `std.json.Value`.
- Local verification probes under `/tmp/opencode/kardio-research/` (Blood 0.0.23): `entrytest` (entrypoint build/check/test/lint + lint allow), `appproto` (unloaded declarations + lowered app + tests + lint 0), `unloadprobe` (unloaded files/dirs + hidden `.kardio` ignored), `probe` (JSON omit_empty/enum rename_all, SHA-256 hex, TOML parse/edit, path ops), `effectdiag`/`diagprobe` (compiler diagnostic string formats), `cliprobe` (Process capture/exit/missing binary), `ttyprobe` (`is_tty`, COLUMNS, linear Fd check), `verifyprobe` (verify/seed tape JSON replay shapes), `diffprobe` (pkg/diff format/apply/build), `decodeprobe` (Blood report JSON decode), `cliparse` (flat `cli.Command` derive), `noPkg` (blood host refusal shape).
- Toolchain commands: `blood --version`, `git --version`, `clang --version`, `blood check|test|lint|build|map --json`, `blood pkg add --dry-run`, `blood pkg lock`.

### Secondary (MEDIUM confidence)

- None fetched (no web search providers configured: init reported `exa_search`/`brave_search`/`firecrawl`/`tavily_search` false); all conclusions grounded in installed Blood 0.0.23 docs/signatures and local probes.

### Tertiary (LOW confidence)

- Design recommendations marked `[ASSUMED]` in the Assumptions Log (lowering/generated layout details, prelude reconciliation, manifest shared-file strategy, exact non-schema shapes, TLS non-loopback predicate, offline behavior of non-blood commands).

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — Blood 0.0.23 entrypoint/build/check/test/lint, package APIs (`toml`, `diff`, `verify`), and versions verified by local commands/probes.
- Architecture: MEDIUM — unloaded-declarations + lowered `app/generated/` pattern verified in prototype, but exact generated layout, prelude vs. D-05 reconciliation, manifest shared-file strategy, and check-side lowering side effects are design choices needing plan confirmation.
- Pitfalls: HIGH — each pitfall backed by a local probe or authoritative installed doc quote (target attrs fail, diagnostics strings, JSON Option/enum encoding, argv_command capture, linear Fd, hidden dirs, lint entry behavior, diff FFI lock).

**Research date:** 2026-12-26
**Valid until:** Until Blood 0.0.23 toolchain/packages or schema/template contracts change; re-verify before changing stack (fast-moving pre-alpha; recommend re-check within ~14 days / next Blood release).
