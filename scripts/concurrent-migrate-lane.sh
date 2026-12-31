#!/usr/bin/env bash
# Concurrent-migrate lane (Phase 03.2, Plan 03, D-07 / DB-08).
#
# Proves two concurrent `kardio db migrate` runs apply each migration
# exactly once: one migrator applies everything, the other applies
# nothing, and `db status --json` shows each version exactly once.
#
#   SQLite:     two parallel invocations against the same file, using
#               the Fs.lock_path migration lock. No Docker needed.
#   PostgreSQL: two parallel invocations against the same database,
#               using pg_advisory_lock. Opt-in via KARDIO_TEST_PG_URL
#               (taken from the environment, never printed).
#
# When KARDIO_TEST_PG_URL is set and Docker can create a fresh
# database on the same host/port, the lane creates a unique database
# first so a previous run cannot mask a double-apply; otherwise it
# uses the URL as given.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 2
WORK="$(mktemp -d)"
BIN="$WORK/kardio-bin"

cleanup() { rm -rf "$WORK" 2>/dev/null || true; }
trap cleanup EXIT

blood build kardio_cli.cli.main -o "$BIN" >/dev/null || {
    echo "concurrent-migrate-lane: blood build failed" >&2; exit 2; }

make_project() { # $1 = project dir, $2 = dialect ("sqlite" or "postgres"), $3 = pg url (postgres only)
    mkdir -p "$1/migrations"
    if [ "$2" = postgres ]; then
        cat > "$1/kardio.toml" <<EOF
[app]
name = "concurrent"
[db]
driver = "postgres"
url = "${3:-$KARDIO_TEST_PG_URL}"
EOF
    else
        cat > "$1/kardio.toml" <<EOF
[app]
name = "concurrent"
[db]
path = "var/app.db"
EOF
    fi
    printf 'CREATE TABLE one (id BIGINT PRIMARY KEY, title TEXT);\n' > "$1/migrations/0001_one.sql"
    printf 'DROP TABLE one;\n' > "$1/migrations/0001_one.down.sql"
    printf 'CREATE TABLE two (id BIGINT PRIMARY KEY);\n' > "$1/migrations/0002_two.sql"
    printf 'DROP TABLE two;\n' > "$1/migrations/0002_two.down.sql"
}

# Run two migrators concurrently in $1; assert exactly-once on exit.
run_two() { # $1 = project dir, $2 = label
    local dir="$1" label="$2"
    local out1="$WORK/$label.1.json" out2="$WORK/$label.2.json"
    local err1="$WORK/$label.1.err" err2="$WORK/$label.2.err"
    ( cd "$dir" && "$BIN" db migrate --json > "$out1" 2> "$err1" ) &
    local p1=$!
    ( cd "$dir" && "$BIN" db migrate --json > "$out2" 2> "$err2" ) &
    local p2=$!
    wait "$p1"; local rc1=$?
    wait "$p2"; local rc2=$?
    echo "concurrent-migrate-lane: $label migrator1 exit=$rc1 migrator2 exit=$rc2"
    cat "$out1"; cat "$out2"
    if [ "$rc1" -ne 0 ] || [ "$rc2" -ne 0 ]; then
        cat "$err1" "$err2" >&2
        echo "concurrent-migrate-lane: FAIL: $label migrator exited non-zero" >&2
        return 1
    fi
    python3 - "$out1" "$out2" "$dir" "$BIN" "$label" <<'PY'
import json, subprocess, sys
o1 = json.load(open(sys.argv[1])); o2 = json.load(open(sys.argv[2]))
applied1, applied2 = o1.get("applied_now", []), o2.get("applied_now", [])
all_applied = applied1 + applied2
if sorted(all_applied) != ["0001", "0002"]:
    print(f"FAIL: {sys.argv[4]} applied across both migrators = {all_applied} (expected each of 0001, 0002 once)", file=sys.stderr); sys.exit(1)
if applied1 and applied2:
    print(f"FAIL: {sys.argv[4]} both migrators applied migrations", file=sys.stderr); sys.exit(1)
status = json.loads(subprocess.run(
    [sys.argv[4], "db", "status", "--json"], cwd=sys.argv[3],
    capture_output=True, text=True, check=True).stdout)
applied = status.get("applied", [])
if sorted(applied) != ["0001", "0002"] or status.get("drift") or status.get("pending"):
    print(f"FAIL: {sys.argv[4]} status applied={applied} pending={status.get('pending')} drift={status.get('drift')}", file=sys.stderr); sys.exit(1)
print(f"OK: {sys.argv[4]} exactly-once (one migrator applied {all_applied}, the other applied nothing)")
PY
}

# ---- SQLite (always runs) ----
sqlite_dir="$WORK/sqlite"
make_project "$sqlite_dir" sqlite
run_two "$sqlite_dir" sqlite || exit 1

# ---- PostgreSQL (opt-in) ----
if [ -z "${KARDIO_TEST_PG_URL:-}" ]; then
    echo "concurrent-migrate-lane: KARDIO_TEST_PG_URL not set; PostgreSQL section skipped"
    echo "concurrent-migrate-lane: OK (SQLite only)"
    exit 0
fi

pg_url="$KARDIO_TEST_PG_URL"
# Try a unique fresh database on the same host/port (never printed).
if command -v docker >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    fresh=$(python3 - "$pg_url" <<'PY'
import sys
from urllib.parse import urlparse, urlunparse
u = urlparse(sys.argv[1])
if u.hostname in ("localhost", "127.0.0.1", "::1"):
    print(urlunparse(u._replace(path="/postgres")))
    print("kardio_conc_%d" % (hash(sys.argv[1]) % 100000))
PY
)
    if [ -n "$fresh" ]; then
        base=$(printf '%s\n' "$fresh" | sed -n '1p')
        dbname=$(printf '%s\n' "$fresh" | sed -n '2p')
        if docker run --rm --network host postgres:17.12 psql "$base" \
            -v ON_ERROR_STOP=1 -c "CREATE DATABASE \"$dbname\"" >/dev/null 2>&1; then
            pg_url="$(python3 -c 'import sys; from urllib.parse import urlparse,urlunparse; u=urlparse(sys.argv[1]); print(urlunparse(u._replace(path="/"+sys.argv[2])))' "$pg_url" "$dbname")"
            echo "concurrent-migrate-lane: using a fresh PostgreSQL database for the concurrent run"
        else
            echo "concurrent-migrate-lane: could not create a fresh database; using KARDIO_TEST_PG_URL as given"
        fi
    fi
fi

pg_dir="$WORK/postgres"
make_project "$pg_dir" postgres "$pg_url"
run_two "$pg_dir" postgres || exit 1
echo "concurrent-migrate-lane: OK"
exit 0
