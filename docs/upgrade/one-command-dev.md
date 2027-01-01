# Upgrade Kardio: One command starts the app (Phase 3.3)

`kardio dev` really starts the app and its database, `kardio db seed` runs the
author's factories in one transaction, and `kardio console` / `kardio run` /
`kardio eval` evaluate a model DSL on the app's real layers. Nothing in this
phase breaks an existing app; the only public-surface change is an internal
one, listed below.

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Read the `## Changed without a break` section below.
3. To go back: re-run `kardio upgrade` on the previous version, or check out
   the previous tag; no data migration is involved.

## Changed without a break

- `kardio.Db.Memory` now provides `DbStore.Memory(state, false)` instead of
  `DbStore.Memory(state)`: the internal store layer gained a read-only flag
  (used by the generated console entry's `--read-only` mode via
  `kardio.Db.MemoryReadOnly`). The layer's behaviour for normal apps is
  unchanged; app authors still provide `kardio.Db.Memory` and never see
  `DbStore.Memory`.
- New generated entries `app/generated/seed.blood` and
  `app/generated/console.blood` are added to new apps; existing apps get them
  on the next `kardio gen`/`kardio sync`. `kardio db seed` and the console
  read-only guard use the new entries.
