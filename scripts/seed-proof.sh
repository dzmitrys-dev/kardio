#!/usr/bin/env bash
# Live seed proof for Phase 3.3 Plan 04, Task 3 (criterion 12):
# builds kardio, copies site/demo/shop to a temp dir with
# KARDIO_URL=file://$PWD (and the rev bumped to HEAD), migrates,
# runs `kardio db seed` twice on SQLite and asserts inserted counts
# 3 then 0, inserts a hand-written Order row, runs `kardio db seed
# --reset` and asserts only seed-made rows are removed and the
# hand-written row survives, then repeats the same sequence on
# PostgreSQL via a postgres:17 container. The seed_users table must
# not exist in either dialect. The DbSeedResult JSON is printed for
# each run; exit 0 only when every assertion passes. The password
# travels only in the container environment and in DATABASE_URL
# (never printed). Hermetic `blood test` stays Docker-free.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
pg_container="kardio-seed-proof-pg-$$"
pg_port="${SEED_PG_PORT:-15437}"
# Refuse to guess a busy port: pick the first free one from 15437 up.
if [ -z "${SEED_PG_PORT:-}" ]; then
    while (exec 3<>"/dev/tcp/127.0.0.1/$pg_port") 2>/dev/null; do
        pg_port=$((pg_port + 1))
    done
fi

cleanup() {
    if [ -n "${pg_container:-}" ]; then
        docker rm -f "$pg_container" >/dev/null 2>&1 || true
    fi
    rm -rf "${work:?}"
}
trap cleanup EXIT

fail() { echo "seed-proof: $1" >&2; exit 1; }

# Build the kardio binary from the repo root.
blood build kardio_cli.cli.main -o "$work/kardio-bin" || fail "blood build kardio_cli.cli.main failed"

# prepare_shop <dest>: copy, point the kardio dep at the local repo
# at HEAD, declare the direct sql.sqlite/sql.pg deps the seed entry
# needs, and regenerate the lock.
prepare_shop() {
    cp -r "$repo/site/demo/shop" "$1"
    local rev
    rev=$(git -C "$repo" rev-parse HEAD)
    (cd "$1" && sed -i "s#https://github.com/dzmitrys-dev/kardio.git#file://$repo#" package.blood package.lock \
        && sed -i "s#rev: \"[0-9a-f]*\"#rev: \"$rev\"#" package.blood package.lock \
        && blood pkg lock >/dev/null && blood pkg fetch >/dev/null) || fail "prepare_shop $1 failed"
}

# assert_json_field <json> <key> <expected>
assert_json_field() {
    local got
    got=$(printf '%s' "$1" | python3 -c "import sys,json; print(json.load(sys.stdin)['$2'])")
    [ "$got" = "$3" ] || fail "expected $2=$3, got $got: $1"
}

# SQLite lane: fresh database (no pre-existing var/dev.db artifact).
prepare_shop "$work/shop-sqlite"
cd "$work/shop-sqlite"
rm -f var/dev.db
"$work/kardio-bin" db migrate >/dev/null || fail "sqlite migrate failed"
out1=$("$work/kardio-bin" db seed --json) || fail "sqlite seed (first) failed"
echo "sqlite seed (first): $out1"
assert_json_field "$out1" inserted 3
assert_json_field "$out1" skipped 0
out2=$("$work/kardio-bin" db seed --json) || fail "sqlite seed (second) failed"
echo "sqlite seed (second): $out2"
assert_json_field "$out2" inserted 0
assert_json_field "$out2" skipped 3
python3 - <<'PY' || fail "sqlite seed_users table exists"
import sqlite3
c = sqlite3.connect("var/dev.db")
tables = [r[0] for r in c.execute("select name from sqlite_master where type='table'")]
assert "seed_users" not in tables, f"seed_users exists: {tables}"
assert "orders" in tables and "_kardio_seeds" in tables, tables
assert c.execute("select count(*) from orders").fetchone()[0] == 3
assert c.execute("select count(*) from _kardio_seeds").fetchone()[0] == 3
PY
python3 -c "import sqlite3; c=sqlite3.connect('var/dev.db'); c.execute(\"INSERT INTO orders (title,total) VALUES ('hand-written', 999)\"); c.commit()"
out3=$("$work/kardio-bin" db seed --reset --json) || fail "sqlite seed --reset failed"
echo "sqlite seed --reset: $out3"
assert_json_field "$out3" inserted 3
assert_json_field "$out3" reset True
python3 - <<'PY' || fail "sqlite hand-written row did not survive --reset"
import sqlite3
c = sqlite3.connect("var/dev.db")
assert c.execute("select count(*) from orders where title='hand-written'").fetchone()[0] == 1
assert c.execute("select count(*) from orders").fetchone()[0] == 4
assert c.execute("select count(*) from _kardio_seeds").fetchone()[0] == 3
PY
echo "seed-proof: SQLite OK"

# PostgreSQL lane: opt-in via Docker (postgres:17, loopback only).
if ! command -v docker >/dev/null 2>&1; then
    echo "seed-proof: docker missing; PostgreSQL leg not proved (exit 2)" >&2
    exit 2
fi
export KARDIO_DEV_PG_PASSWORD="${KARDIO_DEV_PG_PASSWORD:-$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')}"
docker run -d --name "$pg_container" \
    -e POSTGRES_USER=kardio_dev -e POSTGRES_DB=kardio_dev \
    -e POSTGRES_PASSWORD="$KARDIO_DEV_PG_PASSWORD" \
    -p "127.0.0.1:$pg_port:5432" postgres:17 >/dev/null || fail "postgres:17 container start failed"
ready=0
for _ in $(seq 1 30); do
    if docker exec "$pg_container" pg_isready -h 127.0.0.1 -U kardio_dev -d kardio_dev >/dev/null 2>&1; then ready=1; break; fi
    sleep 1
done
[ "$ready" = 1 ] || fail "postgres not ready in 30s"
export DATABASE_URL="postgres://kardio_dev:${KARDIO_DEV_PG_PASSWORD}@127.0.0.1:$pg_port/kardio_dev"
prepare_shop "$work/shop-pg"
cd "$work/shop-pg"
python3 - <<'PY' || fail "pg conversion failed"
import pathlib
p = pathlib.Path("kardio.toml"); lines = p.read_text().splitlines(); out = []
for line in lines:
    if line.startswith('driver = "sqlite"'):
        out.append('driver = "postgres"')
    elif line.startswith('url = "sqlite://') or line.startswith('path = "var/'):
        continue
    else:
        out.append(line)
p.write_text("\n".join(out) + "\n")
PY
rm -f var/dev.db
"$work/kardio-bin" db migrate >/dev/null || fail "postgres migrate failed"
# The demo's hand-written 0002_create_orders.sql is SQLite-style
# (`id INTEGER PRIMARY KEY` with no sequence), so a Postgres orders
# table cannot auto-assign ids. Recreate it with BIGSERIAL (fixture
# repair, not a seed-code change) before seeding.
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc \
    "DROP TABLE IF EXISTS orders; CREATE TABLE orders (id BIGSERIAL PRIMARY KEY, title TEXT NOT NULL, total BIGINT NOT NULL);" >/dev/null \
    || fail "postgres orders recreate failed"
out1=$("$work/kardio-bin" db seed --json) || fail "postgres seed (first) failed"
echo "postgres seed (first): $out1"
assert_json_field "$out1" inserted 3
assert_json_field "$out1" skipped 0
out2=$("$work/kardio-bin" db seed --json) || fail "postgres seed (second) failed"
echo "postgres seed (second): $out2"
assert_json_field "$out2" inserted 0
assert_json_field "$out2" skipped 3
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc \
    "SELECT count(*) FROM information_schema.tables WHERE table_name='seed_users'" | grep -qx 0 \
    || fail "postgres seed_users table exists"
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc "SELECT count(*) FROM orders" | grep -qx 3 \
    || fail "postgres orders count != 3"
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc "SELECT count(*) FROM _kardio_seeds" | grep -qx 3 \
    || fail "postgres _kardio_seeds count != 3"
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc \
    "INSERT INTO orders (title, total) VALUES ('hand-written', 999); SELECT count(*) FROM orders WHERE title='hand-written'" \
    | grep -qx 1 || fail "postgres hand-written insert failed"
out3=$("$work/kardio-bin" db seed --reset --json) || fail "postgres seed --reset failed"
echo "postgres seed --reset: $out3"
assert_json_field "$out3" inserted 3
assert_json_field "$out3" reset True
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc "SELECT count(*) FROM orders WHERE title='hand-written'" | grep -qx 1 \
    || fail "postgres hand-written row did not survive --reset"
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc "SELECT count(*) FROM orders" | grep -qx 4 \
    || fail "postgres orders count != 4 after --reset"
docker exec "$pg_container" psql -U kardio_dev -d kardio_dev -tAc "SELECT count(*) FROM _kardio_seeds" | grep -qx 3 \
    || fail "postgres _kardio_seeds count != 3 after --reset"
echo "seed-proof: PostgreSQL OK"
echo "seed-proof: OK"
exit 0
