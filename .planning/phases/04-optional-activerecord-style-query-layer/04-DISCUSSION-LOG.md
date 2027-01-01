# Phase 4: Optional ActiveRecord-Style Query Layer - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2027-01-01
**Phase:** 4-Optional ActiveRecord-Style Query Layer
**Areas discussed:** Форма AR-API, Preloads / joins, Pin linq и bridge, Conformance / пагинация, REL-07 / WebSocket / переключение стиля

---

## Форма AR-API

| Option | Description | Selected |
|--------|-------------|----------|
| Fluent-цепочка | User.where(...).order(...).limit(...).all(); generated wrapper делегирует в linq; SQL при check/build | ✓ |
| Методы на kardio.Db | Db.find_user / Db.query_user как в Phase 3 D-02 | |
| Оба слоя | Цепочка для чтения + Db-методы для записи | |

**User's choice:** Fluent-цепочка
**Notes:** Терминалы find/where/order/limit/offset + all/first + insert/save/update/delete; find и first -> Option<T>; фильтры typed + явный raw opt-in вне generated ops; SQL — типовая проверка при check/build + runtime linq; Query<T> с all/first/page; агрегаты count/sum/avg + upsert + RETURNING в Phase 4; транзакции через kardio.Db.transaction; Db.Memory — те же терминалы.

---

## Preloads / joins

| Option | Description | Selected |
|--------|-------------|----------|
| В декларации модели, typed | Relation в kardio.Table; codegen генерирует typed preload/join | ✓ |
| На месте вызова строкой | .preload("author") без проверки компилятором | |
| Только joins в цепочке | Joins typed, preloads — отдельные Db-методы | |

**User's choice:** В декларации модели, typed (вариант 1)
**Notes:** Free-text: "надо чтобы агенты об этом знали и пользователю было понятно и вообще энфорсить наш орм как идиоматический и давать максимальную гибкость". Both preload (batch) + join (in-chain), nested preloads; kardio check запрещает доступ к relation без preload; результат — typed структура с заполненным полем; idiom visibility via SKILLS.md + kardio explain + generated docs, как для всех аспектов фреймворка.

---

## Pin linq и bridge

| Option | Description | Selected |
|--------|-------------|----------|
| Да, pin v0.5.0 сейчас | ROADMAP: upstream condition met; sql beside linq, без Grant | ✓ |
| Отложить pin | AR на pkg/sql напрямую, linq позже | |
| Pin, но сначала prototype | Pin только после проверки API v0.5.0 | |

**User's choice:** Да, pin v0.5.0 сейчас
**Notes:** Generated wrappers скрывают linq; handlers только Query<T>/Db-методы с needs { kardio.Db }; package.blood — sql + linq без старого Grant. where_required: сначала "Нет требования", уточнено — Kardio enforce'ит без where — check error, linq fail-closed — bonus, не gate.

---

## Conformance / пагинация

| Option | Description | Selected |
|--------|-------------|----------|
| Полный AR subset на всех трёх | CRUD + фильтры/order/limit + preload/join + агрегаты + upsert/RETURNING + транзакции на SQLite/PG/Db.Memory | ✓ |
| Только CRUD + фильтры/order/limit | Preload/join/агрегаты — только SQL lane | |
| Только Db.Memory | Conformance только in-memory | |

**User's choice:** Полный AR subset на всех трёх
**Notes:** Пагинация — единая Page<T>/PageParams (D-20), linq keyset — только внутренний механизм; Db.Memory — полная parity в документированном подмножестве; транзакции/outbox — commit/rollback + enqueue-after-commit одинаково.

---

## REL-07 / WebSocket / переключение стиля

| Option | Description | Selected |
|--------|-------------|----------|
| Тест сравнивает с tag v0.1.0 | Frozen текст + git show сверка; upgrade 0.1.0 -> next | ✓ |
| Только snapshot в репозитории | Без git tag | |
| Minor, одобряет владелец | Breaks с v0.1.0 -> minor по STABILITY.md; live-proof | ✓ |
| Regeneration без ручных правок | [db] style + kardio gen; mixed-style — check error | ✓ |

**User's choice:** Все три области
**Notes:** Freeze release_template_table() перед query layer; WebSocket-фикс e6422c6 — minor, владелец одобряет версию/tag/release; переключение mapper -> active_record — regeneration only, mixed-style — check error с диагностикой/hint/patch.

---

## the agent's Discretion

- Exact fluent-chain syntax, preload/join codegen shapes, diagnostic codes/patches, linq v0.5.0 API mapping, Db.Memory subset wording, frozen-template test mechanics (bounded in CONTEXT.md).

## Deferred Ideas

- Full relational Db.Memory parity beyond documented AR subset; raw SQL in handlers; lazy loading/callbacks/dynamic finders; pooler enum; views/forms for AR models (Phase 5).
