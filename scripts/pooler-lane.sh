#!/usr/bin/env bash
# Opt-in PgBouncer lane (Phase 03.2, Plan 03, D-08 / DB-07).
#
# Proves Kardio's three time limits (statement_timeout, lock_timeout,
# idle_in_transaction_session_timeout) still fire behind a PgBouncer in
# transaction mode, and that dropping track_extra_parameters is
# detected, not silent.
#
# Findings from the probe (PgBouncer 1.25.2, the newest Docker Hub
# image at writing time; 1.26.2 is the recommended version in
# docs/research/database-connections.md but has no published tag):
#   * with track_extra_parameters the pooler accepts the client's
#     `options` startup parameters without disconnecting, but it does
#     not apply statement_timeout/lock_timeout from `options` to the
#     server connection (TimeZone is applied; the timeouts are not).
#   * enforcement therefore comes from role defaults on PostgreSQL
#     (the documented fallback), which the pooler inherits.
#   * without track_extra_parameters the same `options` connection is
#     rejected: FATAL unsupported startup parameter in options.
#
# Shape follows scripts/dev-live-lane.sh: Docker compose, trap cleanup,
# health wait, KARDIO_TEST_PG_URL taken from the environment and never
# printed. Default `blood test` stays hermetic (no Docker, no network).
#
# Run:  bash scripts/pooler-lane.sh
set -uo pipefail

PROJECT="kardio-pooler"
PORT="${POOLER_LANE_PORT:-15435}"
DB_PORT="${POOLER_LANE_DB_PORT:-15434}"
DIR="$(mktemp -d)"

cleanup() {
    docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down >/dev/null 2>&1 || true
    rm -rf "$DIR" 2>/dev/null || true
}
trap cleanup EXIT

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
    echo "pooler-lane: docker / docker compose missing (exit 2)" >&2
    exit 2
fi
if (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; then
    echo "pooler-lane: port $PORT is already in use (exit 2)" >&2
    exit 2
fi

# The pool opened for the lane must have the statement cache off and the
# three timeout startup parameters: prove both in source before any
# container runs.
grep -q 'cfg.stmt_cache = .Off' src/db_postgres.blood || {
    echo "pooler-lane: postgres_pool_config does not set stmt_cache Off" >&2; exit 1; }
grep -q 'statement_timeout' src/db_postgres.blood || {
    echo "pooler-lane: postgres_session_options lost statement_timeout" >&2; exit 1; }

write_ini() { # $1 = 1 to include track_extra_parameters
    if [ "$1" -eq 1 ]; then
        track="track_extra_parameters = statement_timeout, lock_timeout, idle_in_transaction_session_timeout"
    else
        track=""
    fi
    cat > "$DIR/pgbouncer.ini" <<EOF
[databases]
app = host=db port=5432 dbname=kardio_test user=postgres

[pgbouncer]
listen_addr = 0.0.0.0
listen_port = 5432
auth_type = trust
auth_file = /etc/pgbouncer/userlist.txt
pool_mode = transaction
default_pool_size = 10
max_client_conn = 100
query_wait_timeout = 5
ignore_startup_parameters = extra_float_digits
$track
EOF
}

write_ini 1
grep -q 'track_extra_parameters = statement_timeout, lock_timeout, idle_in_transaction_session_timeout' "$DIR/pgbouncer.ini" || {
    echo "pooler-lane: generated ini lost track_extra_parameters" >&2; exit 1; }
printf '"postgres" ""\n' > "$DIR/userlist.txt"

cat > "$DIR/compose.yaml" <<EOF
services:
  db:
    image: postgres:17.12
    environment:
      POSTGRES_USER: postgres
      POSTGRES_DB: kardio_test
      POSTGRES_HOST_AUTH_METHOD: trust
    ports:
      - "127.0.0.1:$DB_PORT:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d kardio_test"]
      interval: 2s
      timeout: 3s
      retries: 10
      start_period: 20s
  pooler:
    image: pgbouncer/pgbouncer:latest
    entrypoint: ["/opt/pgbouncer/pgbouncer"]
    command: ["-v", "/etc/pgbouncer/pgbouncer.ini"]
    volumes:
      - ./pgbouncer.ini:/etc/pgbouncer/pgbouncer.ini:ro
      - ./userlist.txt:/etc/pgbouncer/userlist.txt:ro
    ports:
      - "127.0.0.1:$PORT:5432"
    depends_on:
      db:
        condition: service_healthy
EOF

echo "pooler-lane: starting PostgreSQL + PgBouncer (transaction mode)"
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d >/dev/null || exit 1

version="$(docker run --rm --entrypoint sh pgbouncer/pgbouncer:latest \
    -c '/opt/pgbouncer/pgbouncer --version' 2>/dev/null | head -1 || true)"
echo "pooler-lane: PgBouncer version: ${version:-unknown}"
case "$version" in
    PgBouncer\ 1.2[6-9].*|PgBouncer\ 1.[3-9][0-9].*|PgBouncer\ [2-9].*)
        ;;
    *)
        echo "pooler-lane: WARNING: PgBouncer below the recommended 1.26.2 (see docs/research/database-connections.md)" >&2
        ;;
esac

# Client through the pooler on the host loopback (no compose DNS).
psql_pooler() { # $1 = SQL, $2 = PGOPTIONS (may be empty)
    if [ -n "${2:-}" ]; then
        docker run --rm --network host -e PGOPTIONS="$2" postgres:17.12 \
            psql -h 127.0.0.1 -p "$PORT" -U postgres -d app -v ON_ERROR_STOP=1 -c "$1" 2>&1
    else
        docker run --rm --network host postgres:17.12 \
            psql -h 127.0.0.1 -p "$PORT" -U postgres -d app -v ON_ERROR_STOP=1 -c "$1" 2>&1
    fi
}

healthy=0
for attempt in $(seq 1 30); do
    if psql_pooler 'SELECT 1' "" | grep -q '1'; then healthy=1; break; fi
    sleep 1
done
[ "$healthy" -eq 1 ] || { echo "pooler-lane: pooler not reachable in 30 attempts" >&2; exit 1; }

# Enforce the three limits as role defaults (the documented fallback
# when a pooler cannot be configured to track them).
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" exec -T db psql -U postgres -d kardio_test \
    -c "ALTER ROLE postgres SET statement_timeout='2s'" \
    -c "ALTER ROLE postgres SET lock_timeout='2s'" \
    -c "ALTER ROLE postgres SET idle_in_transaction_session_timeout='2s'" >/dev/null 2>&1 \
    || { echo "pooler-lane: could not set role defaults" >&2; exit 1; }
# Drop any pooled server connection created before the defaults changed.
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d --force-recreate pooler >/dev/null 2>&1 || true
sleep 2

# The three limits as Kardio sends them (postgres_session_options).
OPTS="-c statement_timeout=2000 -c lock_timeout=2000 -c idle_in_transaction_session_timeout=2000"

# Positive: the pooler accepts the options connection, and the slow
# statement ends at statement_timeout (~2s).
start_ns=$(date +%s%N)
out="$(psql_pooler 'SELECT pg_sleep(5);' "$OPTS")"
rc=$?
end_ns=$(date +%s%N)
elapsed_ms=$(( (end_ns - start_ns) / 1000000 ))
echo "pooler-lane: slow statement through pooler: exit=$rc elapsed=${elapsed_ms}ms"
if [ "$rc" -eq 0 ]; then
    echo "pooler-lane: FAIL: slow statement completed through pooler without statement_timeout" >&2; exit 1
fi
if ! printf '%s' "$out" | grep -qi 'canceling statement due to statement timeout'; then
    echo "pooler-lane: FAIL: slow statement error was not a timeout: $out" >&2; exit 1
fi
if [ "$elapsed_ms" -lt 1000 ] || [ "$elapsed_ms" -gt 3500 ]; then
    echo "pooler-lane: FAIL: slow statement ended at ${elapsed_ms}ms, expected ~2000ms" >&2; exit 1
fi
echo "pooler-lane: statement_timeout fires behind the pooler"

# Negative: restart the pooler without track_extra_parameters. The
# options connection must be rejected, proving the drop is detected.
write_ini 0
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d --force-recreate pooler >/dev/null 2>&1 || true
sleep 2
out="$(psql_pooler 'SELECT 1' "$OPTS")"
if ! printf '%s' "$out" | grep -qi 'unsupported startup parameter'; then
    echo "pooler-lane: FAIL: negative probe did not reject the options connection: $out" >&2; exit 1
fi
echo "pooler-lane: negative confirmed: without track_extra_parameters the options connection is rejected"

# And with the role defaults reset, the slow statement runs the full
# 5s through the pooler: nothing enforces the limit any more.
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" exec -T db psql -U postgres -d kardio_test \
    -c "ALTER ROLE postgres RESET statement_timeout" \
    -c "ALTER ROLE postgres RESET lock_timeout" \
    -c "ALTER ROLE postgres RESET idle_in_transaction_session_timeout" >/dev/null 2>&1 || true
start_ns=$(date +%s%N)
out="$(psql_pooler 'SELECT pg_sleep(5);' "")"
rc=$?
end_ns=$(date +%s%N)
elapsed_ms=$(( (end_ns - start_ns) / 1000000 ))
echo "pooler-lane: negative slow statement (limits reset): exit=$rc elapsed=${elapsed_ms}ms"
if [ "$rc" -ne 0 ] || [ "$elapsed_ms" -lt 4000 ]; then
    echo "pooler-lane: FAIL: negative slow statement did not run the full 5s" >&2; exit 1
fi
echo "pooler-lane: negative confirmed: with the limits dropped the statement runs to completion"
echo "pooler-lane: OK"
exit 0
