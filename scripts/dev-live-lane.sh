#!/usr/bin/env bash
# Opt-in live lane for Phase 3.3 (Plan 07): fixes D-13, then asserts
# criteria 1-9 on a live process in site/demo/shop.
#   - D-13 (criterion 11): the PostgreSQL password is persisted in
#     $HOME/.kardio/dev-live/password (outside the mktemp dir, mode 0600,
#     never printed). If it exists it is reused, so the fixed volume keeps
#     the same password and the second run in a row passes.
#   - Criteria 1, 2 and 7 come from scripts/dev-tracer-proof.sh and
#     scripts/dev-pg-proof.sh; criteria 3, 4, 5 and 6 from
#     scripts/dev-watch-proof.sh; criterion 8's non-TTY guard is checked
#     here (the TTY rendering leg is manual, see 03.3-VERIFICATION.md);
#     criterion 9 (two worktrees on different app_ports) is checked here.
#   - The original compose-health + PostgreSQL test subset below is kept.
# Default `blood test` stays hermetic (no Docker, no network). The
# password is never printed. No-engine: exit 2, like the D-05 guard.
set -uo pipefail

PROJECT="kardio-dev-live"
VOLUME="kardio_pg17_kardio-dev-live"
DIR="$(mktemp -d)"
dev1_pid=
dev2_pid=
fail() { echo "dev-live-lane: $1" >&2; [ -n "${dev1_pid:-}" ] && kill -TERM "$dev1_pid" 2>/dev/null || true; [ -n "${dev2_pid:-}" ] && kill -TERM "$dev2_pid" 2>/dev/null || true; exit 1; }

cleanup() {
    [ -n "${dev1_pid:-}" ] && kill -TERM "$dev1_pid" 2>/dev/null || true
    [ -n "${dev2_pid:-}" ] && kill -TERM "$dev2_pid" 2>/dev/null || true
    wait "${dev1_pid:-}" 2>/dev/null || true
    wait "${dev2_pid:-}" 2>/dev/null || true
    docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down >/dev/null 2>&1 || true
    rm -rf "$DIR" 2>/dev/null || true
}
trap cleanup EXIT

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
    echo "dev-live-lane: docker / docker compose missing (exit 2)" >&2
    exit 2
fi

# D-13: reuse the persisted password if present; otherwise create it once
# outside the mktemp dir, with mode 0600, and never print it.
PW_FILE="$HOME/.kardio/dev-live/password"
mkdir -p "$(dirname "$PW_FILE")"
if [ -s "$PW_FILE" ]; then
    KARDIO_DEV_PG_PASSWORD="$(cat "$PW_FILE")"
    pw_state="reused"
else
    if [ -n "${KARDIO_DEV_PG_PASSWORD:-}" ]; then
        pw_state="persisted from environment"
    else
        KARDIO_DEV_PG_PASSWORD="$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')"
        pw_state="generated once"
    fi
    ( umask 077; printf '%s' "$KARDIO_DEV_PG_PASSWORD" > "$PW_FILE.tmp" && mv "$PW_FILE.tmp" "$PW_FILE" )
    chmod 0600 "$PW_FILE"
fi
export KARDIO_DEV_PG_PASSWORD
[ -s "$PW_FILE" ] || fail "password file was not created at $PW_FILE"
[ "$(stat -c %a "$PW_FILE")" = "600" ] || fail "password file mode is not 0600"
echo "dev-live-lane: password $pw_state at $PW_FILE (mode 600, never printed)"

# A published port must be free before we start. If DEV_LIVE_PORT is set
# it is honoured strictly (exit 2 when busy, as before); otherwise pick
# the first free port from 15432, so a leftover container holding 15432
# does not make the second run fail for an external reason.
if [ -n "${DEV_LIVE_PORT:-}" ]; then
    PORT="$DEV_LIVE_PORT"
    if (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; then
        echo "dev-live-lane: port $PORT is already in use (exit 2)" >&2
        exit 2
    fi
else
    PORT=15432
    while (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; do
        PORT=$((PORT + 1))
        [ "$PORT" -le 15451 ] || { echo "dev-live-lane: no free port in 15432-15451 (exit 2)" >&2; exit 2; }
    done
    echo "dev-live-lane: using first free PG port $PORT"
fi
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
grep -Fq "$KARDIO_DEV_PG_PASSWORD" "$DIR/compose.yaml" && fail "password leaked into compose.yaml"

wait_healthy() {
    local first_tcp="" first_ps="" healthy=0 attempt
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
        return 1
    fi
    echo "dev-live-lane: healthy (TCP ${first_tcp}, compose ps ${first_ps})"
    docker compose -p "$PROJECT" -f "$DIR/compose.yaml" ps --format '{{.Service}} {{.Health}} {{.Ports}}' || true
}

start_ns=$(date +%s%N)
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d
up_code=$?
up_ms=$(( ($(date +%s%N) - start_ns) / 1000000 ))
echo "dev-live-lane: docker compose up -d exit=$up_code after ${up_ms}ms"
if [ "$up_code" -ne 0 ]; then exit 1; fi
wait_healthy || exit 1

# A volume initialised by the old (pre-D-13) lane kept a password that
# was never persisted. pg_hba trusts 127.0.0.1, so an in-container psql
# never notices a wrong password; host connections get scram-sha-256
# and fail. Reset the volume's password to the persisted one through
# the trusted socket (password via stdin, never in argv or output),
# then verify with a real TCP connection from another container.
printf "ALTER USER kardio_dev WITH PASSWORD '%s';\n" "$KARDIO_DEV_PG_PASSWORD" | docker exec -i "${PROJECT}-db-1" psql -U kardio_dev -d postgres >/dev/null 2>&1 || { echo "dev-live-lane: ALTER USER failed" >&2; exit 1; }
# Connect through the compose network by service name: the source IP
# is then a bridge address, so pg_hba applies scram-sha-256, unlike
# a 127.0.0.1 connection which pg_hba trusts.
if docker run --rm --network "${PROJECT}_default" -e PGPASSWORD="$KARDIO_DEV_PG_PASSWORD" postgres:17 psql -h "${PROJECT}-db-1" -U kardio_dev -d kardio_dev -tAc 'SELECT 1' >/dev/null 2>&1; then
    echo "dev-live-lane: persisted password verified over TCP against the volume"
else
    echo "dev-live-lane: persisted password rejected over TCP; recreating the volume once"
    docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down -v >/dev/null 2>&1 || true
    docker compose -p "$PROJECT" -f "$DIR/compose.yaml" up -d || exit 1
    wait_healthy || exit 1
    printf "ALTER USER kardio_dev WITH PASSWORD '%s';\n" "$KARDIO_DEV_PG_PASSWORD" | docker exec -i "${PROJECT}-db-1" psql -U kardio_dev -d postgres >/dev/null 2>&1 || exit 1
    echo "dev-live-lane: volume recreated with the persisted password"
fi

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
if grep -Fq "$KARDIO_DEV_PG_PASSWORD" "$DIR/pg-lane.json" "$DIR/pg-lane.stderr" 2>/dev/null; then
    fail "password leaked into the PostgreSQL lane output"
fi
if [ -x "node" ] && [ -f scripts/check-pg-lane.mjs ]; then
    node scripts/check-pg-lane.mjs "$DIR/pg-lane.json" || { echo "dev-live-lane: pg-lane check failed" >&2; exit 1; }
fi

echo "dev-live-lane: docker compose down (volumes kept)"
docker compose -p "$PROJECT" -f "$DIR/compose.yaml" down
down_code=$?
echo "dev-live-lane: docker compose down exit=$down_code"
[ "$down_code" -eq 0 ] || exit 1

# --- Criteria 1-9 live legs -----------------------------------------------
# The dedicated proof scripts assert their criteria on a live process in
# a copied site/demo/shop; this lane runs them and fails if any fails.
echo "dev-live-lane: criterion 1 (SQLite dev tracer) via scripts/dev-tracer-proof.sh"
bash scripts/dev-tracer-proof.sh || fail "criterion 1: dev-tracer-proof failed"
echo "dev-live-lane: criteria 2 and 7 (PostgreSQL / url / start failures) via scripts/dev-pg-proof.sh"
bash scripts/dev-pg-proof.sh || fail "criteria 2/7: dev-pg-proof failed"
echo "dev-live-lane: criteria 3, 4, 5 and 6 (watch / TUI stream / shutdown) via scripts/dev-watch-proof.sh"
bash scripts/dev-watch-proof.sh || fail "criteria 3-6: dev-watch-proof failed"

# Criterion 8 (automated part): --tui without a terminal exits 2 before
# any side effect. The TTY rendering / terminal-restore leg is manual
# (VALIDATION.md) and is recorded in 03.3-VERIFICATION.md.
blood build kardio_cli.cli.main -o "$DIR/kardio-bin" || fail "criterion 8: blood build failed"
repo="$(cd "$(dirname "$0")/.." && pwd)"
prepare_shop() {
    cp -r "$repo/site/demo/shop" "$1"
    local rev
    rev=$(git -C "$repo" rev-parse HEAD)
    (cd "$1" && sed -i "s#https://github.com/dzmitrys-dev/kardio.git#file://$repo#" package.blood package.lock \
        && sed -i "s#rev: \"[0-9a-f]*\"#rev: \"$rev\"#" package.blood package.lock \
        && blood pkg lock >/dev/null && blood pkg fetch >/dev/null) || fail "prepare_shop $1 failed"
}
prepare_shop "$DIR/shop-tui"
cd "$DIR/shop-tui" || fail "cd shop-tui failed"
set +e
"$DIR/kardio-bin" dev --tui > "$DIR/tui.log" 2>&1
tui_code=$?
set -e
[ "$tui_code" = "2" ] || fail "criterion 8: --tui without a terminal exit=$tui_code, want 2; log: $(cat "$DIR/tui.log")"
grep -Fq 'needs a terminal' "$DIR/tui.log" || fail "criterion 8: --tui guard message missing; log: $(cat "$DIR/tui.log")"
[ ! -f .kardio/dev/app ] || fail "criterion 8: --tui without a terminal created .kardio/dev/app"
echo "criterion 8: --tui without a terminal exits 2 before side effects"

# Criterion 9: two worktrees at the same time on different app_ports.
# First worktree uses its persisted default; the second uses the
# --port temporary override (D-03), so both answer at the same time.
# Resetting the first (docker volumes only) must leave the second's
# SQLite data and its health answer untouched.
prepare_shop "$DIR/shop-a"
prepare_shop "$DIR/shop-b"
wait_health() {
    local port=$1
    for _ in $(seq 200); do
        code=$(curl -s -o /dev/null -m 2 -w '%{http_code}' "http://127.0.0.1:$port/health" || true)
        [ "$code" = "200" ] && return 0
        sleep 0.2
    done
    fail "criterion 9: /health on $port never answered 200"
}
read_app_port() {
    local port=
    for _ in $(seq 50); do
        [ -f "$1/.kardio/dev/state" ] && port=$(awk -F= '/^app_port=/{print $2}' "$1/.kardio/dev/state" || true)
        [ -n "$port" ] && break
        sleep 0.2
    done
    [ -n "$port" ] || fail "criterion 9: no app_port in $1/.kardio/dev/state"
    echo "$port"
}
# start_dev <dir> <log> [args...]: background `kardio dev` directly in
# the main shell (not via a subshell, so $! is the dev process, SIGTERM
# exits 0, and `wait` sees it as a child). Sets dev_pid.
start_dev() {
    local dir=$1 log=$2; shift 2
    cd "$dir" || fail "criterion 9: cd $dir failed"
    "$DIR/kardio-bin" dev "$@" >"$log" 2>&1 &
    dev_pid=$!
    cd "$repo" || fail "criterion 9: cd back to repo failed"
}
start_dev "$DIR/shop-a" "$DIR/shop-a.log"; dev1_pid=$dev_pid
port_a=$(read_app_port "$DIR/shop-a")
wait_health "$port_a" || fail "criterion 9: first worktree did not answer on $port_a"
start_dev "$DIR/shop-b" "$DIR/shop-b.log" --port 4001; dev2_pid=$dev_pid
wait_health 4001 || fail "criterion 9: second worktree did not answer on 4001"
[ "$port_a" != "4001" ] || fail "criterion 9: both worktrees on 4001"
echo "criterion 9: two worktrees answering at once: $port_a and 4001"
kill -TERM "$dev1_pid"; code=0; wait "$dev1_pid" || code=$?; dev1_pid=
[ "$code" = "0" ] || fail "criterion 9: first dev stopped with code $code; log: $(cat "$DIR/shop-a.log")"
(cd "$DIR/shop-a" && "$DIR/kardio-bin" dev reset > "$DIR/shop-a-reset.log" 2>&1) || fail "criterion 9: dev reset in first worktree failed; log: $(cat "$DIR/shop-a-reset.log")"
wait_health 4001 || fail "criterion 9: second worktree lost /health after reset of the first"
[ -f "$DIR/shop-b/var/dev.db" ] || fail "criterion 9: second worktree SQLite data gone after reset of the first"
echo "criterion 9: reset of the first worktree leaves the second's data and /health intact"
kill -TERM "$dev2_pid"; code=0; wait "$dev2_pid" || code=$?; dev2_pid=
[ "$code" = "0" ] || fail "criterion 9: second dev stopped with code $code; log: $(cat "$DIR/shop-b.log")"
if pgrep -f "$DIR/shop-b/.kardio/dev/app" >/dev/null 2>&1; then fail "criterion 9: child still running after SIGTERM"; fi
echo "criterion 9: both worktrees stopped cleanly"

trap - EXIT
echo "dev-live-lane: OK"
exit 0
