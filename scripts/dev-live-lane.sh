#!/usr/bin/env bash
# Opt-in live lane for Phase 3.1 (Plan 07): starts PostgreSQL through the real
# generated compose path (the same compose text as
# cli/src/cli/dev_orchestrate.blood / scripts/dev-prototype-probe.sh), waits
# for health, runs the PostgreSQL test subset against the live database, and
# shuts down with `docker compose down` without deleting volumes.
# Default `blood test` stays hermetic (no Docker, no network). The password
# is taken from $KARDIO_DEV_PG_PASSWORD (or generated) and never printed.
# No-engine: exit 2, like the D-05 guard. No SQLite/memory fallback.
set -uo pipefail

PROJECT="kardio-dev-live"
PORT="${DEV_LIVE_PORT:-15432}"
VOLUME="kardio_pg17_kardio-dev-live"
DIR="$(mktemp -d)"

cleanup() {
    docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down >/dev/null 2>&1 || true
    rm -rf "$DIR" 2>/dev/null || true
}
trap cleanup EXIT

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
    echo "dev-live-lane: docker / docker compose missing (exit 2)" >&2
    exit 2
fi

# A published port must be free before we start; refuse to guess.
if (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; then
    echo "dev-live-lane: port $PORT is already in use (exit 2)" >&2
    exit 2
fi

export KARDIO_DEV_PG_PASSWORD="${KARDIO_DEV_PG_PASSWORD:-$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')}"
export COMPOSE_PROJECT_NAME="$PROJECT"

cat > "$DIR/compose.yaml" <<EOF
services:
  db:
    image: postgres:17
    environment:
      POSTGRES_USER: "kardio_dev"
      POSTGRES_DB: "kardio_dev"
      POSTGRES_PASSWORD: "\${KARDIO_DEV_PG_PASSWORD}"
    ports:
      - "127.0.0.1:$PORT:5432"
    volumes:
      - "$VOLUME:/var/lib/postgresql/data"
    labels:
      - "kardio.dev.project=$PROJECT"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U \$\${POSTGRES_USER} -d \$\${POSTGRES_DB}"]
      interval: 2s
      timeout: 3s
      retries: 10
      start_period: 30s
volumes:
  $VOLUME:
EOF

echo "dev-live-lane: docker=$(docker --version) compose=$(docker compose version | head -1)"
echo "dev-live-lane: compose file $DIR/compose.yaml (port $PORT, volume $VOLUME)"
grep -q 'pg_isready -h 127.0.0.1' "$DIR/compose.yaml" || { echo "dev-live-lane: healthcheck missing" >&2; exit 1; }
grep -q "127.0.0.1:$PORT:5432" "$DIR/compose.yaml" || { echo "dev-live-lane: loopback binding missing" >&2; exit 1; }

start_ns=$(date +%s%N)
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d
up_code=$?
up_ms=$(( ($(date +%s%N) - start_ns) / 1000000 ))
echo "dev-live-lane: docker compose up -d exit=$up_code after ${up_ms}ms"
if [ "$up_code" -ne 0 ]; then exit 1; fi

first_tcp=""; first_ps=""; healthy=0
for attempt in $(seq 1 30); do
    if [ -z "$first_tcp" ]; then
        if (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; then
            first_tcp=$(date +%s%N); exec 3>&-
        fi
    fi
    ps_out="$(docker compose -p "$PROJECT" -f "$DIR/compose.yaml" ps --format '{{.Service}} {{.Health}}' 2>/dev/null)"
    if [ -z "$first_ps" ] && printf '%s\n' "$ps_out" | grep -q ' healthy'; then
        first_ps=$(date +%s%N)
    fi
    if [ -n "$first_tcp" ] && [ -n "$first_ps" ]; then healthy=1; break; fi
    sleep 1
done

if [ "$healthy" -ne 1 ]; then
    echo "dev-live-lane: health not reached in 30 attempts: first_tcp=${first_tcp:-none} first_ps=${first_ps:-none}" >&2
    exit 1
fi
echo "dev-live-lane: healthy (TCP ${first_tcp}, compose ps ${first_ps})"
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" ps --format '{{.Service}} {{.Health}} {{.Ports}}' || true

# Run the PostgreSQL subset against the live database. The URL is passed
# through the environment only and never printed.
export KARDIO_TEST_PG_URL="postgres://kardio_dev:${KARDIO_DEV_PG_PASSWORD}@127.0.0.1:$PORT/kardio_dev"
echo "dev-live-lane: running PostgreSQL test subset against the live database"
blood test --json tests/conformance/conformance_tests.blood src/dbstate_tests.blood src/dbseed_tests.blood -k Postgres > "$DIR/pg-lane.json" 2> "$DIR/pg-lane.stderr"
test_code=$?
echo "dev-live-lane: blood test (Postgres subset) exit=$test_code"
cat "$DIR/pg-lane.stderr" || true
if [ "$test_code" -ne 0 ]; then
    echo "dev-live-lane: PostgreSQL test subset failed (exit $test_code)" >&2
    exit 1
fi
if [ -x "node" ] && [ -f scripts/check-pg-lane.mjs ]; then
    node scripts/check-pg-lane.mjs "$DIR/pg-lane.json" || { echo "dev-live-lane: pg-lane check failed" >&2; exit 1; }
fi

echo "dev-live-lane: docker compose down (volumes kept)"
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down
down_code=$?
echo "dev-live-lane: docker compose down exit=$down_code"
[ "$down_code" -eq 0 ] || exit 1
trap - EXIT
echo "dev-live-lane: OK"
exit 0
