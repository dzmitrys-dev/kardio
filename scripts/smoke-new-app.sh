#!/usr/bin/env bash
# The path of a new user: create an app, check, test, build, start it, send real requests, stop it.
#   scripts/smoke-new-app.sh ./kardio-bin
#   KARDIO_URL=file://$PWD scripts/smoke-new-app.sh ./kardio-bin    before the pinned commit is on GitHub
set -euo pipefail
bin=$(realpath "${1:-./kardio-bin}")
work=$(mktemp -d); server=
trap '[ -z "$server" ] || kill "$server" 2>/dev/null || true; rm -rf "${work:?}"' EXIT
cd "$work"
"$bin" new shop > new.log
cd shop
[ -z "${KARDIO_URL:-}" ] || sed -i "s#https://github.com/dzmitrys-dev/kardio.git#$KARDIO_URL#" package.blood package.lock
# Criterion 7: a scaffolded app depends on the kardio library only, never tui/terminal.
if grep -Eq '(^|[^A-Za-z])(tui|terminal)([^A-Za-z]|$)' package.blood package.lock; then
  echo "scaffolded app names tui or terminal" >&2; exit 1
fi
blood pkg lock
if grep -Eq '"tui"|"terminal"' package.lock; then
  echo "scaffolded lock includes tui or terminal" >&2; exit 1
fi
blood pkg fetch
"$bin" gen model Product --fields "title:str,price:Decimal,code:Uuid,sold_at:Timestamp,extra:JsonValue" > gen.log
"$bin" db migrate
"$bin" db status
"$bin" check
"$bin" test
blood build -o ./shop-server
./shop-server > server.log 2>&1 & server=$!

base=http://127.0.0.1:4000
expect() { # expect CODE curl-arguments...
  local want=$1 got; shift
  got=$(curl -s -o body -m 5 -w '%{http_code}' "$@") || true
  [ "$got" = "$want" ] || { echo "want $want, got $got: $*"; cat body server.log; exit 1; }
  echo "$want ${*: -1}"
}
for _ in $(seq 50); do curl -s -o body -m 1 $base/health/ready && break; sleep 0.1; done
expect 200 $base/
expect 200 $base/health
expect 404 $base/nope
json='content-type: application/json'
expect 201 -H "$json" -d '{"id":1,"name":"Ann","email":"ann@example.com"}' $base/users
expect 422 -H "$json" -d '{"id":1,"name":"","email":"ann@example.com"}' $base/users

kill -TERM "$server"; code=0; wait "$server" || code=$?; server=
[ "$code" = 0 ] || { echo "server stopped with code $code"; exit 1; }
echo "ok: a new app serves requests and stops cleanly"
