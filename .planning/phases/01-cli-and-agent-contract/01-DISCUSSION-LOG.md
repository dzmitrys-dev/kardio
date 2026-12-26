# Phase 1: CLI and Agent Contract - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-26
**Phase:** 01-CLI and Agent Contract
**Areas discussed:** Стек CLI, Генерация и sync, Границы check, test --changed

---

## Стек CLI

### На чём реализовать CLI-бинарник `kardio`?

| Option | Description | Selected |
|--------|-------------|----------|
| Blood 0.0.23 (Recommended) | CLI на самом Blood: есть `cli.Command`, `std.json`, `std.sys.Fs`, `std.sys.Process.run(...)`; dogfooding, один тулчейн, сборка `blood build`. Риск — ограничения pre-alpha Blood. | ✓ |
| Rust | Отдельный бинарник на Rust: зрелые CLI/JSON-библиотеки и стабильность; но второй тулчейн в репо. | |
| Go | Отдельный бинарник на Go: простой single-binary и быстрый старт; второй тулчейн в репо. | |
| TypeScript/Node | Быстрая итерация, общий JSON; для single-binary нужна сборка/упаковка Node-рантайма. | |

**User's choice:** Blood 0.0.23 (Recommended)
**Notes:** В Blood 0.0.23 доступны `std.os.args()`, `std.sys.Fs`, `std.sys.Process.run`, `std.json`, derive `cli.Command`.

### Как `kardio` CLI должен работать с внешним тулчейном `blood` (`blood check --json`, `blood map --json`, `blood test`, `blood build`)?

| Option | Description | Selected |
|--------|-------------|----------|
| PATH + проверка 0.0.23 (Recommended) | Запускать `blood` из PATH (переопределяемо env-переменной), проверять совместимость с 0.0.23 и давать понятную ошибку (exit 2/3) при отсутствии или несовпадении. | |
| Жёсткий пин 0.0.23 | Только точно `blood 0.0.23`; любое отличие версии — ошибка. | |
| Без проверки версии | Запускать `blood` из PATH как есть; ошибки выводить из ответа компилятора. | ✓ |

**User's choice:** Без проверки версии
**Notes:** —

### Где разместить исходники CLI и как его собирать в этом репозитории?

| Option | Description | Selected |
|--------|-------------|----------|
| Отдельный пакет `cli/` (Recommended) | `cli/package.blood` (Blood-пакет/workspace) зависит от библиотеки `kardio`; `src/` остаётся чистой библиотекой; бинарник собирается `blood build`. | |
| Внутри пакета `kardio` | Добавить CLI entrypoint в существующий `package.blood` рядом с `src/` — одна единица сборки. | ✓ |
| Решит планировщик | Не фиксировать layout сейчас; важно только, чтобы `blood check`, `blood test`, `blood lint` проходили. | |

**User's choice:** Внутри пакета `kardio`
**Notes:** —

### Что делать `kardio`, если бинарник `blood` не найден в PATH при выполнении команды, которой он нужен (`check`, `test`, `new`...)?

| Option | Description | Selected |
|--------|-------------|----------|
| Exit 2 + JSON error (Recommended) | Ошибка окружения/конфигурации: сообщение в stderr; при `--json` — error-envelope с `error.code` вида `kardio::env::...`, message и hint, exit 2. | ✓ |
| Exit 3 + JSON error | Считать внутренней ошибкой (unexpected I/O), exit 3. | |
| Решит планировщик | Не фиксировать сейчас — определить в плане по `docs/CLI.md`. | |

**User's choice:** Exit 2 + JSON error (Recommended)
**Notes:** —

---

## Генерация и sync

### Что должен содержать стартовый проект, который создаёт `kardio new <app>`?

| Option | Description | Selected |
|--------|-------------|----------|
| Пример из seed (Recommended) | Переиспользовать знакомый по README сценарий: Email/User/create_user, Db.Memory/Queue.Inline и in-memory smoke-тесты; доказанно проходит blood check/test/lint, но в шаблоне больше кода. | |
| Минимальный health-скелет | Только тонкий каркас (health action/route, начальная миграция, smoke test) без домена users; меньше кода, но не демонстрирует модели/очереди. | ✓ |
| Пустой каркас | Только файлы-заглушки из дерева приложения (`app/routes.blood`, пустые `actions/models/jobs`, migration, smoke test) без примера. | |

**User's choice:** Минимальный health-скелет
**Notes:** —

### Как `kardio gen`/`sync` должны определять, что сгенерированный файл отредактирован пользователем (чтобы не перезаписывать без `--force`)?

| Option | Description | Selected |
|--------|-------------|----------|
| Манифест хэшей в git (Recommended) | Служебный файл (например, `.kardio/generated.json`) с путями и SHA-256, коммитится в git; `SKILLS.md` — через GENERATED-маркеры. Неизменённые файлы обновляются, изменённые — `skip`/отказ. | ✓ |
| Хэши в заголовках файлов | Каждый генерируемый файл получает заголовок с метаданными/хэшем; отдельного служебного файла нет, но заголовки попадают в исходники/миграции. | |
| Решит планировщик | Механизм не фиксировать в CONTEXT.md — выбрать в плане с учётом `docs/CLI.md`. | |

**User's choice:** Манифест хэшей в git (Recommended)
**Notes:** —

### Какая гранулярность машиночитаемых блоков `SKILLS.md` для `kardio sync`?

| Option | Description | Selected |
|--------|-------------|----------|
| Несколько GENERATED-блоков (Recommended) | Отдельные маркированные блоки под routes, models, services, migration status и command cheatsheet (как перечислено в `docs/CLI.md`); проза вне блоков сохраняется. | ✓ |
| Один блок project-map | Оставить один `<!-- BEGIN GENERATED: project-map -->` из текущего шаблона и всё генерируемое класть в него. | |
| Решит планировщик | Не фиксировать структуру маркеров сейчас. | |

**User's choice:** Несколько GENERATED-блоков (Recommended)
**Notes:** —

### Как генерируемые `kardio new`/`gen` файлы должны сочетать целевую поверхность (`@kardio.*`, `@derive(kardio.Table)`) с тем, что Blood 0.0.23 их не компилирует?

| Option | Description | Selected |
|--------|-------------|----------|
| Декларации + plain Blood (Recommended) | Сгенерированные `.blood`-файлы — валидный Blood 0.0.23 (проходят blood check/test/lint); целевые декларации (routes/models/jobs) живут в Kardio-файлах, которые `kardio check/gen` понижает в plain Blood. | ✓ |
| Только plain Blood | В генерируемом проекте никаких целевых деклараций: только plain Blood-код и `kardio.toml`, маршруты/модели извлекаются соглашениями из кода. | |
| Решит планировщик | Не фиксировать подход в CONTEXT.md — решить в плане на основе `docs/IMPLEMENTATION-NOTES.md`. | |

**User's choice:** Декларации + plain Blood (Recommended)
**Notes:** —

### Как сгенерированное приложение должно подключать пакет `kardio` (он ещё не опубликован — публикация в Phase 5/HARD-04)?

| Option | Description | Selected |
|--------|-------------|----------|
| Пока без зависимости (Recommended) | Минимальный health-скелет использует только Blood stdlib и не импортирует `kardio`; зависимость добавится, когда handlers начнут использовать `kardio.Db`/`kardio.Json` (Phase 2+) или после публикации. | ✓ |
| Локальная .Path-зависимость | `kardio new` прописывает `Dep { name: "kardio", source: .Path { path: "..." } }` на этот репозиторий (или workspace); работает локально до публикации, но зависит от пути к репо/флагу. | |
| Вендорить в приложение | Копировать нужные исходники `kardio` в сгенерированное приложение; самодостаточно, но дублирует библиотеку и усложняет обновление. | |

**User's choice:** Пока без зависимости (Recommended)
**Notes:** —

### Какую схему именования использовать для миграций, которые создают `kardio new` и `kardio gen model/resource`?

| Option | Description | Selected |
|--------|-------------|----------|
| Номер `0001_...` (Recommended) | `0001_init.sql`, `0002_create_invoice.sql`; следующий номер = max+1. Детерминированно, совпадает с детерминированным выводом/тестами. | ✓ |
| Timestamp-префикс | `20261226_1600_create_invoice.sql` в стиле Rails; уникальнее при параллельных ветках, но менее детерминированно. | |
| Решит планировщик | Не фиксировать схему именования сейчас — выбрать в плане с учётом `pkg/sql`/CLI. | |

**User's choice:** Номер `0001_...` (Recommended)
**Notes:** —

### Что делать `kardio sync`, если `SKILLS.md` отсутствует или в нём нет GENERATED-маркеров?

| Option | Description | Selected |
|--------|-------------|----------|
| Восстанавливать из шаблона (Recommended) | Нет файла — создать из шаблона; нет блоков — добавить недостающие GENERATED-блоки. `sync --check` в таком случае только сообщает о расхождении и выходит с exit 1, ничего не записывая. | ✓ |
| Ошибка без изменений | Считать это ошибкой (exit 2 или 1) и ничего не писать; пользователь чинит `SKILLS.md` вручную. | |
| Решит планировщик | Не фиксировать поведение сейчас. | |

**User's choice:** Восстанавливать из шаблона (Recommended)
**Notes:** —

### Что именно должен отслеживать манифест сгенерированных файлов (`gen`/`new`)?

| Option | Description | Selected |
|--------|-------------|----------|
| Только перегенерируемые (Recommended) | В манифест попадают только файлы, которые генераторы реально перезаписывают (`gen action/model/job/channel/resource`, миграции, сгенерированные тесты/smoke). `kardio.toml`, `package.blood` и `SKILLS.md` — вне манифеста. | ✓ |
| Все файлы из `new` | Включая `kardio.toml`, `package.blood` и smoke test; любая правка пользователя помечает файл как edited → обновление только с `--force`. | |
| Решит планировщик | Не фиксировать состав манифеста сейчас. | |

**User's choice:** Только перегенерируемые (Recommended)
**Notes:** —

### `docs/CLI.md` для `kardio new` перечисляет `kardio.toml`, `SKILLS.md`, `app/`, `migrations/`, `tests/`, но не `package.blood` (без него Blood-пакет не проверить). Что ещё нужно генерировать?

| Option | Description | Selected |
|--------|-------------|----------|
| `package.blood` + `.gitignore` (Recommended) | Добавить `package.blood` (name/entry, без зависимости от `kardio`) и `.gitignore` (`var/`, артефакты сборки); перечень файлов в CLI.md считается дополненным — свежий app проходит blood check/test/lint. | ✓ |
| Только `package.blood` | Добавить только обязательный манифест пакета; `.gitignore` оставить пользователю. | |
| Строго по списку CLI.md | Ничего сверх перечисленного не генерировать; `package.blood` создаёт пользователь. | |
| Решит планировщик | Не фиксировать состав файлов сейчас. | |

**User's choice:** `package.blood` + `.gitignore` (Recommended)
**Notes:** —

### Должен ли `kardio new` инициализировать git-репозиторий в новом приложении?

| Option | Description | Selected |
|--------|-------------|----------|
| `git init` вне репо (Recommended) | Если целевая папка не внутри существующего git-репозитория — выполнить `git init`; если внутри — не создавать вложенный репо. | ✓ |
| Не трогать git | Только файлы; инициализацию VCS оставить пользователю/агенту. | |
| Всегда `git init` | Всегда создавать репо (при нахождении внутри чужого — ошибка/предупреждение). | |
| Решит планировщик | Не фиксировать поведение сейчас. | |

**User's choice:** `git init` вне репо (Recommended)
**Notes:** —

---

## Границы check

### Какие проверки `kardio check` должны быть полноценными уже в Phase 1, а какие можно оставить заготовками/минимумом до Phase 2–3?

| Option | Description | Selected |
|--------|-------------|----------|
| Ядро Phase 1 (Recommended) | Полноценно: `needs`/`fails` контракты (EFFECT-01), layout (`app/actions/`, `app/routes.blood`), TLS-warning (TLS-01), базовые route-table проверки; SQL/schema-vs-migrations и полный route/model-анализ — по мере Phase 2–3. | ✓ |
| Всё сразу | Реализовать в Phase 1 и SQL/schema-vs-migrations, и полный route/channel/model-анализ — CLI-06 буквально, но опережает Phase 2–3. | |
| Решит планировщик | Определить объём в плане по REQUIREMENTS/ROADMAP. | |

**User's choice:** Ядро Phase 1 (Recommended)
**Notes:** —

### Как нормализовать диагностики `blood check --json` в `schemas/check.schema.json`, если для конкретной ошибки нет прямого кода `kardio::...`?

| Option | Description | Selected |
|--------|-------------|----------|
| Известные + generic fallback (Recommended) | `needs`/`fails` и другие известные случаи → стабильные `kardio::<area>::<slug>` + contract/hint/patch; прочие ошибки Blood сохраняются с file/line/column и generic-кодом (например, `kardio::blood::error`) без patch. | ✓ |
| Только известные | Нормализовать только needs/fails/routes/TLS-проверки; остальные диагностики Blood в JSON не попадают (только человекочитаемый вывод). | |
| Решит планировщик | Не фиксировать стратегию нормализации сейчас. | |

**User's choice:** Известные + generic fallback (Recommended)
**Notes:** —

### При каком результате `kardio check` должен возвращать exit 1?

| Option | Description | Selected |
|--------|-------------|----------|
| Только errors → 1 (Recommended) | Есть хоть одна диагностика severity=error → `ok:false`, exit 1. Только warnings (например, TLS для prod) или пусто → `ok:true`, exit 0; warnings остаются в JSON/выводе. | ✓ |
| Любые findings → 1 | Warnings тоже валят проверку: exit 1 и `ok:false` при любой диагностике. | |
| Решит планировщик | Не фиксировать семантику сейчас. | |

**User's choice:** Только errors → 1 (Recommended)
**Notes:** —

### Откуда `kardio map` / `kardio routes` / `kardio sync` должны брать данные о маршрутах, моделях, сервисах и связях в Phase 1?

| Option | Description | Selected |
|--------|-------------|----------|
| Свой разбор + blood (Recommended) | Свой статический разбор Kardio-деклараций (`app/routes.blood`, `app/models/`, `app/jobs/`, `.blood`) + сопоставление с `needs`/`fails` из `blood check --json`; `blood map --json` — дополнительный источник compiler-данных. | ✓ |
| Только `blood map --json` | Строить граф только из нативного вывода `blood map --json`; меньше своего парсера, но данных о routes/models/jobs может не хватать. | |
| Только свой разбор | Не зависеть от `blood map --json`; всё извлекать собственным парсером. | |
| Решит планировщик | Не фиксировать источник данных сейчас. | |

**User's choice:** Свой разбор + blood (Recommended)
**Notes:** —

### `EFFECT-01` (Phase 1) требует `needs`/`fails` для handlers, jobs и моделей, но в Blood 0.0.23 нет атрибутов/derive для моделей. Как проверять модели в Phase 1?

| Option | Description | Selected |
|--------|-------------|----------|
| Handlers/jobs сейчас; модели — в Phase 3 | В Phase 1 `kardio check` проверяет `needs`/`fails` у handlers и jobs (и функций моделей, если объявлены); требования к моделям/typed-операциям закрываются в Phase 3 вместе с `@derive(kardio.Table)` lowering. | ✓ |
| Модели уже сейчас | Уже в Phase 1 требовать явные `needs`/`fails` в Kardio-декларациях моделей и валидировать их, чтобы EFFECT-01 был буквально закрыт в Phase 1. | |
| Решит планировщик | Не фиксировать сейчас — определить в плане. | |

**User's choice:** Handlers/jobs сейчас; модели — в Phase 3
**Notes:** —

### Какие условия считать production-профилем для TLS-warning в `kardio check`?

| Option | Description | Selected |
|--------|-------------|----------|
| profile=prod + [profiles.prod] (Recommended) | Считать эффективную конфигурацию: `[app] profile = "prod"` с настройками из `[profiles.prod]`; warning если `tls != "proxy"` (например, `direct-dev`) или non-loopback plaintext bind без proxy. dev/test не предупреждают. | ✓ |
| Все профили кроме dev/test | Предупреждать для любой секции профиля, кроме dev/test, если указан direct TLS или non-loopback bind. | |
| Решит планировщик | Не фиксировать условия сейчас. | |

**User's choice:** profile=prod + [profiles.prod] (Recommended)
**Notes:** —

---

## test --changed

### Где и как хранить «последний зелёный прогон» для `kardio test --changed`?

| Option | Description | Selected |
|--------|-------------|----------|
| Локальный state-файл (Recommended) | `.kardio/test-state.json` (в `.gitignore`): sha зелёного коммита + отпечаток dirty/untracked файлов; обновляется только после полностью зелёного прогона. На свежем клоне/без state — полный прогон. | ✓ |
| Git-ref в репо | Хранить baseline как локальную git-ссылку (например, `refs/kardio/last-green`); не создаёт файлов в рабочем дереве, но зависит от git. | |
| Без состояния | Не хранить state: «изменённые» = незакоммиченные + относительно HEAD~1/merge-base. | |
| Решит планировщик | Не фиксировать механизм сейчас. | |

**User's choice:** Локальный state-файл (Recommended)
**Notes:** —

### Как `kardio test --changed` должен определять, какие тесты затронуты изменениями?

| Option | Description | Selected |
|--------|-------------|----------|
| Граф зависимостей + fallback (Recommended) | Обратные связи «изменённый файл → модели/routes/actions/тесты» из `kardio map`/статического разбора и `blood map`; незнакомые/конфиг-файлы (`kardio.toml`, `package.blood`, общие типы) → консервативно широкий набор/все тесты. | ✓ |
| По имени тестового файла | Сопоставлять `foo.blood` ↔ `foo_tests.blood` по соглашению имён + прямой TARGET; проще, но пропускает транзитивные зависимости. | |
| Всегда полный прогон | `--changed` только учитывает git-изменения, но запускает все тесты. | |
| Решит планировщик | Не фиксировать стратегию сейчас. | |

**User's choice:** Граф зависимостей + fallback (Recommended)
**Notes:** —

### Что должен принимать `kardio test [TARGET...]`?

| Option | Description | Selected |
|--------|-------------|----------|
| Файлы/папки как в blood (Recommended) | TARGET — пути файлов/папок: для не-тестового файла запускаются sibling `*_tests.blood` + 1-hop callers (семантика `blood test`), а `--changed` расширяет набор; тестовый файл запускается напрямую. | ✓ |
| Файлы/папки + имена тестов | Кроме путей поддержать фильтр по имени (`-k`/имя теста в TARGET), пробрасываемый в `blood test`. | |
| Только имена тестов | TARGET — только имена/паттерны тестов (`-k`), без путей. | |
| Решит планировщик | Не фиксировать семантику TARGET сейчас. | |

**User's choice:** Файлы/папки как в blood (Recommended)
**Notes:** `blood test` также поддерживает `-k`, `--list`, `--replay TOKEN`, `--json`.

### Что делать `kardio test --changed`, если state-файла или записанного зелёного коммита ещё нет (первый запуск, свежий клон)?

| Option | Description | Selected |
|--------|-------------|----------|
| Полный прогон (Recommended) | Считать затронутыми все тесты; после полностью зелёного прогона записать baseline в `.kardio/test-state.json`. | ✓ |
| Ошибка exit 2 | Сообщить об отсутствии baseline и попросить сначала выполнить полный `kardio test`. | |
| Сравнить с HEAD | Без baseline использовать изменения относительно HEAD/merge-base, а базу записать при зелёном. | |
| Решит планировщик | Не фиксировать fallback сейчас. | |

**User's choice:** Полный прогон (Recommended)
**Notes:** —

---

## the agent's Discretion

- Точное имя/путь манифеста (например, `.kardio/generated.json`) и схема его JSON; точные имена GENERATED-блоков в `SKILLS.md`.
- Точные slug'и новых кодов: generic-код для ошибок Blood (например, `kardio::blood::error`), код ошибки отсутствующего `blood` (например, `kardio::env::blood_missing`), коды остальных известных диагностик.
- Внутренняя модульная структура CLI внутри пакета `kardio`, формат/имя entrypoint, детали сборки `blood build`.
- Алгоритм генерации unified-diff `patch` для needs/fails и детали атомарной записи файлов.
- Схема `.kardio/test-state.json`, формат dirty-отпечатка и конкретный алгоритм обхода графа зависимостей.
- Точные поля `package.blood` для сгенерированного приложения и содержание начальной миграции health-скелета.
- Конкретные имена/размеры GENERATED-блоков и формулировки секций `SKILLS.md`.

## Deferred Ideas

None — discussion stayed within phase scope.
