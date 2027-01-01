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
for _ in $(seq 50); do curl -s -o body -m 1 $base/health/ready && break; sleep 0.1; done
expect 200 $base/
expect 200 $base/health
expect 404 $base/nope
json='content-type: application/json'
expect 201 -H "$json" -d '{"id":1,"name":"Ann","email":"ann@example.com"}' $base/users
expect 422 -H "$json" -d '{"id":1,"name":"","email":"ann@example.com"}' $base/users

stop() { # stop NAME: SIGTERM ends the server with exit code 0
  local code=0
  kill -TERM "$server"; wait "$server" || code=$?; server=
  [ "$code" = 0 ] || { echo "$1 stopped with code $code"; exit 1; }
}
stop "the dev server"

# The same build as a production deploy: the preflight, then only settings change.
export KARDIO_SECRET_KEY=smoke-0123456789abcdef0123456789abcdef
"$bin" check --deploy > deploy.log && { echo "check --deploy passed an app that starts in dev on a local URL"; exit 1; }
grep -q 'kardio::config::deploy_profile' deploy.log && grep -q 'host_origin_missing' deploy.log || { cat deploy.log; exit 1; }
sed -i 's|^\[profiles.prod\]$|&\nbase_url = "https://shop.example.com"|' kardio.toml
export KARDIO_PROFILE=prod
"$bin" check --deploy
./shop-server > events.log 2> notes.log & server=$!
for _ in $(seq 50); do curl -s -o body -m 1 -H 'Host: shop.example.com' $base/health/ready && break; sleep 0.1; done
expect 200 -H 'Host: shop.example.com' $base/health
expect 400 $base/health
stop "the production server"
grep -q 'profile prod' notes.log || { echo "the start does not name the profile"; cat notes.log; exit 1; }
python3 -c 'import json; n = [json.loads(l) for l in open("events.log")]; assert n; print(len(n), "events on stdout, each one JSON object")'

# A reader of the log that goes away must not stop the server.
mkfifo pipe; head -c 1 pipe > /dev/null & reader=$!
./shop-server > pipe 2> notes.log & server=$!
for _ in $(seq 50); do curl -s -o body -m 1 -H 'Host: shop.example.com' $base/health/ready && break; sleep 0.1; done
wait "$reader"
expect 200 -H 'Host: shop.example.com' $base/health
expect 200 -H 'Host: shop.example.com' $base/health
stop "the server without a log reader"
grep -q 'log events are lost' notes.log || { echo "lost events are not reported"; cat notes.log; exit 1; }
echo "ok: a new app serves requests and stops cleanly"
