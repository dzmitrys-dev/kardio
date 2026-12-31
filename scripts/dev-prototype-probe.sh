#!/usr/bin/env bash
# Phase 3.1 Plan 01 prototype probe (opt-in, needs Docker + Compose).
# Generates the same compose text as cli/src/cli/dev_prototype.blood,
# runs `docker compose up -d`, polls health by `compose ps` and by a TCP
# probe to the published loopback port, then `docker compose down`
# without deleting volumes. Exit codes and timings are printed; the
# password is taken from $KARDIO_DEV_PG_PASSWORD and never printed.
# No-engine: exit 2, like the D-05 guard. No SQLite/memory fallback.
set -uo pipefail

PROJECT="kardio-prototype"
PORT="15432"
VOLUME="kardio_pg17_kardio-prototype"
DIR="$(mktemp -d)"
trap 'docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down >/dev/null 2>&1 || true' EXIT

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
    echo "dev-prototype-probe: docker / docker compose missing (exit 2)" >&2
    exit 2
fi
export KARDIO_DEV_PG_PASSWORD="${KARDIO_DEV_PG_PASSWORD:-prototype-only}"
export COMPOSE_PROJECT_NAME="$PROJECT"

cat > "$DIR/compose.yaml" <<'EOF'
services:
  db:
    image: postgres:17
    environment:
      POSTGRES_USER: "kardio_dev"
      POSTGRES_DB: "kardio_dev"
      POSTGRES_PASSWORD: "${KARDIO_DEV_PG_PASSWORD}"
    ports:
      - "127.0.0.1:15432:5432"
    volumes:
      - "kardio_pg17_kardio-prototype:/var/lib/postgresql/data"
    labels:
      - "kardio.dev.project=kardio-prototype"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 2s
      timeout: 3s
      retries: 10
      start_period: 30s
volumes:
  kardio_pg17_kardio-prototype:
EOF

echo "probe: docker=$(docker --version) compose=$(docker compose version | head -1)"
echo "probe: compose file $DIR/compose.yaml"
grep -q 'pg_isready -h 127.0.0.1' "$DIR/compose.yaml" || { echo "probe: healthcheck missing" >&2; exit 1; }
grep -q "127.0.0.1:${PORT}:5432" "$DIR/compose.yaml" || { echo "probe: loopback binding missing" >&2; exit 1; }

start_ns=$(date +%s%N)
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d
up_code=$?
up_ms=$(( ($(date +%s%N) - start_ns) / 1000000 ))
echo "probe: docker compose up -d exit=$up_code after ${up_ms}ms"
if [ "$up_code" -ne 0 ]; then exit 1; fi

first_tcp=""; first_ps=""; healthy=0
for attempt in $(seq 1 30); do
    if [ -z "$first_tcp" ]; then
        if (exec 3<>/dev/tcp/127.0.0.1/"$PORT") 2>/dev/null; then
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

if [ -n "$first_tcp" ] && [ -n "$first_ps" ]; then
    if [ "$first_tcp" -lt "$first_ps" ]; then
        echo "probe: first success TCP after $(( (first_tcp - start_ns) / 1000000 ))ms (ps after $(( (first_ps - start_ns) / 1000000 ))ms)"
    else
        echo "probe: first success compose ps after $(( (first_ps - start_ns) / 1000000 ))ms (TCP after $(( (first_tcp - start_ns) / 1000000 ))ms)"
    fi
else
    echo "probe: health not reached in 30 attempts: first_tcp=${first_tcp:-none} first_ps=${first_ps:-none}" >&2
    healthy=0
fi
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" ps --format '{{.Service}} {{.Health}} {{.Ports}}' || true
if [ "$healthy" -ne 1 ]; then exit 1; fi

docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down
down_code=$?
echo "probe: docker compose down (volumes kept) exit=$down_code"
[ "$down_code" -eq 0 ] || exit 1
trap - EXIT
echo "probe: OK"
exit 0
