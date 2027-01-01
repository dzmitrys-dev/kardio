# Upgrade Kardio: One command starts the app (Phase 3.3)

`kardio dev` starts the app and its database, `kardio db seed` fills the tables of your models, and
`kardio console`, `run` and `eval` call your models and services. None of these commands was in 0.1.0, so nothing
breaks an app that runs on 0.1.0.

## Order of work

1. Commit your work. Run your tests and keep the result.
2. Move the app to the new version of Kardio and run `kardio check`. It writes `app/generated/seed.blood` and
   `app/generated/console.blood` from your models. Commit both.
3. To go back, check out the previous version. No data changes.

## If you used these commands from the main branch before 1 January 2027

- `kardio::generated::user_edited` for one of the two files means that it was edited by hand. Delete the file and
  run `kardio check`. Put your own rows into `app/seeds.blood`.
- `kardio eval '1 + 2'` is an error now: a call has the form `model.method(name=value)`.
- `create` and `update` print the whole row, and so does `find`. `create` printed only the id.
- `--seed N` has an effect. Before, every run used the seed 42, so the rows change when you gave another number.
- `kardio dev prune` deletes only the databases of folders that are gone. Before, it deleted the database of every
  other app that did not run. A database that no later `kardio dev` started is not known to it: delete such a volume
  with `docker volume rm`.
- The library functions `kardio.eval_expression`, `kardio.run_script` and `kardio.cli.run_seed_orders` are gone. Only the
  two generated files called them.
- A PostgreSQL app that has `url` in `kardio.toml` keeps its own database. To let `kardio dev` start one, remove
  that line and set `DATABASE_URL` in production.

## Changed without a break

- `kardio.Db.Memory` provides `DbStore.Memory(state, false)` instead of `DbStore.Memory(state)`: the internal layer
  has a read-only flag, which `kardio.Db.MemoryReadOnly` sets for `--read-only`. Your tests do not change.
- A server that refuses to start because of a secret writes `<code>: <message>` to stderr. It wrote only the code.
- `kardio.Db.Memory` returns the columns that a query asks for, in that order. It returned the columns of the insert.
  The generated model code asks for the same columns each time, so it sees no difference.
