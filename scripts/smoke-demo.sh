#!/usr/bin/env bash
# Live smoke for site/demo/shop: copy it to a temp dir, build, start, send real requests, stop.
#   scripts/smoke-demo.sh ./kardio-bin
#   KARDIO_URL=file://$PWD scripts/smoke-demo.sh ./kardio-bin
set -euo pipefail

bin=$(realpath "${1:-./kardio-bin}")
repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); server=
trap '[ -z "$server" ] || kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; rm -rf "${work:?}"' EXIT

cp -r "$repo/site/demo/shop" "$work/shop"
cd "$work/shop"

if [ -n "${KARDIO_URL:-}" ]; then
  sed -i "s#https://github.com/dzmitrys-dev/kardio.git#$KARDIO_URL#" package.blood package.lock
fi
blood pkg lock
blood pkg fetch

blood build -o ./shop-server
# A free port: another program on 4000 would answer in place of this app.
port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
export KARDIO_SERVER_BIND=127.0.0.1:$port
./shop-server > server.log 2>&1 & server=$!

base=http://127.0.0.1:$port
expect() { # expect CODE curl-arguments...
  local want=$1 got; shift
  got=$(curl -s -o body -m 5 -w '%{http_code}' "$@") || true
  [ "$got" = "$want" ] || { echo "want $want, got $got: $*"; cat body server.log; exit 1; }
  echo "$want ${*: -1}"
}

for _ in $(seq 50); do curl -s -o body -m 1 "$base/health/ready" >/dev/null 2>&1 && break; sleep 0.1; done

expect 200 "$base/"
expect 200 "$base/health"

# POST /orders saves an order and returns its id
post_code=$(curl -s -o body -m 5 -w '%{http_code}' -H 'content-type: application/json' -d '{"id":0,"title":"Tea","total":4}' "$base/orders") || true
[ "$post_code" = "200" ] || { echo "POST want 200, got $post_code"; cat body server.log; exit 1; }
order_id=$(python3 -c 'import json,sys; print(json.load(open("body"))["id"])')
echo "200 /orders (id=$order_id)"

expect 200 "$base/orders/$order_id"
expect 404 "$base/orders/999999"

# content-type of /
curl -s -o body -m 5 -D headers "$base/" >/dev/null 2>&1 || true
grep -iq 'content-type:.*text/html' headers || { echo "missing text/html content-type"; cat headers server.log; exit 1; }
echo "200 / (text/html)"

kill -TERM "$server"; code=0; wait "$server" || code=$?; server=
[ "$code" = "0" ] || { echo "server stopped with code $code"; cat server.log; exit 1; }
echo "ok: demo serves requests and stops cleanly"