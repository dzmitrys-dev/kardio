#!/usr/bin/env bash
# Live console proof for Phase 3.3 Plan 06, Task 3 (criterion 13):
# builds kardio, copies site/demo/shop to a temp dir with
# KARDIO_URL=file://$PWD (and the rev bumped to HEAD), migrates,
# seeds, then exercises the generated console entry through the
# CLI: `kardio eval orders.count()`, `kardio run` with a script
# calling a model and a service (app.Orders), a `kardio console`
# session fed orders.find(id=1) then q, a read-only
# `kardio eval --read-only orders.create(...)` refusal by the
# database layer, and `kardio eval --json orders.count()`.
# Exit 0 only when every assertion passes. The hermetic
# `blood test` lane stays Docker-free; this script needs only
# the local SQLite path.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)

cleanup() {
    rm -rf "${work:?}"
}
trap cleanup EXIT

fail() { echo "console-proof: $1" >&2; exit 1; }

# Build the kardio binary from the repo root.
blood build kardio_cli.cli.main -o "$work/kardio-bin" || fail "blood build kardio_cli.cli.main failed"

# prepare_shop <dest>: copy, point the kardio dep at the local repo
# at HEAD, and regenerate the lock.
prepare_shop() {
    cp -r "$repo/site/demo/shop" "$1"
    local rev
    rev=$(git -C "$repo" rev-parse HEAD)
    (cd "$1" && sed -i "s#https://github.com/dzmitrys-dev/kardio.git#file://$repo#" package.blood package.lock \
        && sed -i "s#rev: \"[0-9a-f]*\"#rev: \"$rev\"#" package.blood package.lock \
        && blood pkg lock >/dev/null && blood pkg fetch >/dev/null) || fail "prepare_shop $1 failed"
}

prepare_shop "$work/shop"
cd "$work/shop"
rm -f var/dev.db
"$work/kardio-bin" db migrate >/dev/null || fail "migrate failed"
seed_out=$("$work/kardio-bin" db seed --json) || fail "seed failed"
echo "seed: $seed_out"
printf '%s' "$seed_out" | python3 -c "import sys,json; d=json.load(sys.stdin); assert d['inserted']==3, d" || fail "seed inserted != 3"

order_count() {
    python3 -c "import sqlite3; print(sqlite3.connect('var/dev.db').execute('select count(*) from orders').fetchone()[0])"
}
[ "$(order_count)" = "3" ] || fail "orders count != 3 after seed"

# eval: one expression against the real Db layer.
eval_out=$("$work/kardio-bin" eval 'orders.count()') || fail "eval orders.count() failed"
echo "eval orders.count(): $eval_out"
printf '%s\n' "$eval_out" | grep -q '^orders\.count() => 3$' || fail "eval orders.count() did not print 'orders.count() => 3'"

# run: a script line by line, calling a model (DB) and a service
# (app.Orders, an in-memory layer) and asserting both results.
script=$'orders.create(title="via-run", total=9)\napp.Orders.save(title="via-service", total=7)\napp.Orders.count()'
run_out=$("$work/kardio-bin" run "$script") || fail "run script failed"
echo "run: $run_out"
printf '%s\n' "$run_out" | grep -q '^orders\.create(title="via-run", total=9) => ' || fail "run did not create via the model"
printf '%s\n' "$run_out" | grep -q '^app\.Orders\.save(title="via-service", total=7) => ' || fail "run did not save via the service"
printf '%s\n' "$run_out" | grep -q '^app\.Orders\.count() => 1$' || fail "run did not count 1 via the service"
[ "$(order_count)" = "4" ] || fail "orders count != 4 after run"

# console: REPL session until q.
console_out=$(printf 'orders.find(id=1)\nq\n' | "$work/kardio-bin" console) || fail "console session failed"
echo "console: $console_out"
printf '%s\n' "$console_out" | grep -q '^orders\.find(id=1) => ' || fail "console session did not return the row"

# read-only negative: orders.create has no SQL word, so only the
# database layer (DbStore.run) can refuse it (D-12).
set +e
ro_out=$("$work/kardio-bin" eval --read-only 'orders.create(title="x", total=1)' 2>&1)
ro_exit=$?
set -e
echo "read-only eval: exit=$ro_exit output=$ro_out"
[ "$ro_exit" = "1" ] || fail "read-only eval exit != 1 (got $ro_exit)"
printf '%s\n' "$ro_out" | grep -q 'kardio::console::read_only' || fail "read-only refusal did not name the read-only layer"
[ "$(order_count)" = "4" ] || fail "read-only eval inserted a row"

# --json: a single JSON object on stdout.
json_out=$("$work/kardio-bin" eval --json 'orders.count()') || fail "eval --json failed"
echo "eval --json: $json_out"
printf '%s' "$json_out" | python3 -c "import sys,json; d=json.load(sys.stdin); assert d['value']=='4', d; assert d['command']=='eval', d; assert d['read_only']==False, d; assert d['json']==True, d" || fail "eval --json did not return the expected single object"

echo "console-proof: OK"
exit 0
