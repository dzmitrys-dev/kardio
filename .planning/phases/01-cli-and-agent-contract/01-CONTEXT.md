# Phase 1: CLI and Agent Contract - Context

**Gathered:** 2026-12-26
**Status:** Ready for planning

<domain>
## Phase Boundary

Фаза 1 даёт разработчику и кодирующему агенту рабочий CLI `kardio` поверх компилятора Blood 0.0.23: команды `new`, `check`, `gen`, `map`, `routes`, `sync`, `test` с машиночитаемым `--json`-контрактом из `docs/CLI.md` и `schemas/*.schema.json` (`schema_version: "1"`, детерминированный вывод, коды выхода 0/1/2/3, коды ошибок `kardio::<area>::<slug>`).

В скоуп входят: стабильный JSON-контракт и коды выхода (CLI-01, CLI-02), `kardio new` (CLI-03), `kardio sync` (CLI-04), `kardio gen` (CLI-05), `kardio check` (CLI-06), `kardio map` (CLI-07), `kardio routes` (CLI-08), `kardio test` (CLI-09), проверка `needs`/`fails` (EFFECT-01), TLS-предупреждение (TLS-01) и детерминированный тестовый prelude (TEST-01).

Вне скоупа: HTTP/runtime-маршрутизация, каналы, модели/типизированные SQL-операции и миграции в рантайме (Phase 2–3), `kardio dev`/`kardio build` (Phase 4), статические шаблоны/`pkg/verify`-стори/бенчмарки/публикация пакета (Phase 5). Требования из `docs/CLI.md` и `docs/SPEC.md` считаются залоченными; ниже — только принятые решения о том, **как** их реализовать.

</domain>

<decisions>
## Implementation Decisions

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

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Product and requirements
- `.planning/PROJECT.md` — продукт, Core Value, ограничения, Key Decisions и открытые вопросы.
- `.planning/REQUIREMENTS.md` — требования Phase 1: CLI-01…CLI-09, EFFECT-01, TLS-01, TEST-01; v2 и Out of Scope.
- `.planning/ROADMAP.md` — Phase 1: цель, success criteria, зависимости и место среди фаз.
- `docs/SPEC.md` — архитектура, принципы (no hidden dependencies, canonical style, TLS boundary), CLI summary, Compatibility with Blood 0.0.23, §9 open questions.
- `README.md` — статус проекта, принципы, CLI surface, состав репозитория.

### CLI contract and JSON schemas
- `docs/CLI.md` — контракт всех команд, флагов, кодов выхода 0/1/2/3, JSON-форматов и кодов ошибок `kardio::<area>::<slug>`.
- `schemas/check.schema.json` — точная форма `kardio check --json` (diagnostics, contract diff, hint, patch, severity).
- `schemas/gen.schema.json` — точная форма `kardio gen`/`new` `--dry-run --json` (files/actions/diff/summary/next_commands).
- `schemas/map.schema.json` — точная форма `kardio map --json` (app/routes/channels/models/jobs/migrations/graph/summary).

### Blood toolchain and existing seed code
- `docs/IMPLEMENTATION-NOTES.md` — что поддерживает Blood 0.0.23, gap-list, workarounds seed, команды верификации.
- `AGENTS.md` — обязательные `blood check`, `blood test`, `blood lint` (0 findings); запрет `@kardio.*`/`@derive(kardio.Table)` в `src/`.
- `src/types.blood` — `ValidationError`, `DbError`, `QueueError`, `Created<T>`, `Email`, `NewUser`, `User`, `Task`.
- `src/actions.blood` — образец `create_user` с `needs`/`fails`.
- `src/effects.blood` — образцы `service`/`layer`/`provide` (`Db.Memory`, `Queue.Inline`).
- `src/validation.blood` — образец validating boundary (`parse_email`).
- `package.blood` — манифест пакета `kardio` (name/version).

### Templates
- `templates/kardio.toml` — шаблон конфига приложения: `[app] profile`, `[server] bind/tls`, `[db]`, `[queue]`, `[capabilities]`, `[profiles.dev|test|prod]`.
- `templates/SKILLS.md` — шаблон `SKILLS.md` с `{{...}}`-плейсхолдерами и маркерами GENERATED-блока.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Seed-библиотека `src/` (`Email`+`parse_email`, value-struct ошибки, `Created<T>`, `kardio.Db`+`Db.Memory`, `kardio.Queue`+`Queue.Inline`, `create_user`, детерминированные тесты) — образцы plain-Blood конструкций для lowering и health-скелета.
- `templates/kardio.toml` и `templates/SKILLS.md` — готовые шаблоны с `{{app_name}}`, `{{profile}}`, `{{db_driver}}` и маркерами `<!-- BEGIN GENERATED: ... -->`.
- `schemas/check.schema.json`, `schemas/gen.schema.json`, `schemas/map.schema.json` — точные контракты вывода с `schema_version: "1"`, `additionalProperties: false`, кодом диагностики по regex `^kardio::[a-z0-9_]+::[a-z0-9_]+$`.
- `docs/CLI.md` — готовый дизайн-контракт всех команд Phase 1 (флаги, exit codes, JSON-формы).

### Established Patterns
- Blood namespace `kardio`; явные `needs { ... }`/`fails { ... }`; `service`/`layer`/`provide`; валидация через `where`-refinement + parse-boundary; тесты через `provide { kardio.Db.Memory, kardio.Queue.Inline, std.sys.Clock.Fixed, std.sys.MemFs }`.
- Ошибки — value structs, deriving `Show, Eq`; коды `kardio::<area>::<slug>`; JSON — один объект в stdout, human-логи в stderr, без баннеров/ANSI, детерминированный порядок (файлы по path; диагностики по `(file, line, column, code)`).
- Шаблоны используют `{{...}}`-плейсхолдеры; `SKILLS.md` — маркеры `<!-- BEGIN GENERATED: {name} -->` / `<!-- END GENERATED: {name} -->`.
- Верификация репозитория: `blood check`, `blood test`, `blood lint` (0 findings).
- В Blood 0.0.23 доступны `std.os.args()`, `std.sys.Fs`, `std.sys.Process.run`, `std.json`, derive `cli.Command`; `blood test` поддерживает `TARGET...`, `-k`, `--replay TOKEN`, `--json`; `pkg/verify` даёт shrinking/replay.

### Integration Points
- `blood` CLI в `PATH` (`/home/dzmitry/.blood/bin/blood`, 0.0.23): `blood check --json`, `blood map --json`, `blood test`, `blood build`.
- `package.blood` пакета `kardio` — сюда встраивается CLI entrypoint (D-01).
- `kardio.toml`: `[app] profile`, `[server] tls/bind`, `[profiles.prod]` — вход для TLS-проверки (D-15) и `package.blood`/`kardio.toml` — вход для `sync`/`check`.
- Генерируемое дерево приложения: `app/routes.blood`, `app/actions/`, `app/models/`, `app/jobs/`, `migrations/`, `tests/` — выход `new`/`gen`, вход `check`/`map`/`routes`/`sync`/`test`.

</code_context>

<specifics>
## Specific Ideas

- Правило нормализации диагностик: известные коды → `kardio::<area>::<slug>` + contract/hint/patch; всё остальное → generic-код с `file`/`line`/`column` без patch (D-12).
- Манифест генерируемых файлов коммитится в git; `SKILLS.md` живёт по GENERATED-маркерам, а `kardio.toml`/`package.blood` не перезаписываются генераторами (D-09/D-10).
- `kardio.test-state.json` — локальный, в `.gitignore`; sha зелёного коммита + dirty-отпечаток (D-16).
- Именование миграций `0001_<slug>.sql` (D-08).
- Production-профиль для TLS — активный `profile = "prod"` + `[profiles.prod]` (D-15).

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope.

</deferred>

---

*Phase: 1-CLI and Agent Contract*
*Context gathered: 2026-12-26*
