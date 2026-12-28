# Deferred items — Phase 03

## 03-21

- **Pre-existing live PG flush bug**: `postgres_live_flush_users` in
  `src/db_postgres.blood` fails with generic `db_error` when a live
  `Db.Postgres` outermost commit flushes the overlay. Reproduced on
  unmodified `6936090` (pre-03-21 HEAD) with a temporary
  begin/insert/commit debug test; not caused by 03-21 timeout work.
  The 03-21 SC9 test proves handle release via rollback + a live
  non-transaction insert instead. Owner: whoever takes the next
  Postgres live-lane fix; do not close SC9 on flush success.
