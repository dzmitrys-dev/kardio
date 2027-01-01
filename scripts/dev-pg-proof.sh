#!/usr/bin/env bash
# Live PostgreSQL proof for Phase 3.3 Plan 03, Task 3 (criteria 2 and 7):
# build kardio, copy site/demo/shop to a temp dir, convert it to a
# PostgreSQL app without a url, and assert `kardio dev` writes
# .kardio/dev/compose.yaml, starts the container, reaches health,
# migrates in-process, and answers /health 200. Then the url-configured
# variant (no container, no migration), then the D-06 negatives:
# app_port in use, missing/invalid setting, and health timeout each
# print one clear `kardio dev:` error and the process keeps waiting
# for a save (SIGTERM then exits 0).
#   bash scripts/dev-pg-proof.sh
# Expected: exit 0. Hermetic `blood test` stays Docker-free; this
# script is the opt-in live lane.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
dev_pid=
listener_pid=
fail() { echo "dev-pg-proof: $1" >&2; [ -n "${dev_pid:-}" ] && kill -TERM "$dev_pid" 2>/dev/null || true; [ -n "${listener_pid:-}" ] && kill "$listener_pid" 2>/dev/null || true; exit 1; }
trap '[ -n "${dev_pid:-}" ] && kill -TERM "$dev_pid" 2>/dev/null || true; [ -n "${listener_pid:-}" ] && kill "$listener_pid" 2>/dev/null || true; rm -rf "${work:?}"' EXIT

# Build the kardio binary from the repo root.
blood build kardio_cli.cli.main -o "$work/kardio-bin" || fail "blood build kardio_cli.cli.main failed"

# copy_shop <dest> <mode>: pg (postgres, no url/path), url (postgres
# with a configured url), broken (invalid TOML: missing setting).
copy_shop() {
  cp -r "$repo/site/demo/shop" "$1"
  (cd "$1" && KARDIO_URL="file://$repo" && rev=$(git -C "$repo" rev-parse HEAD) && sed -i "s#https://github.com/dzmitrys-dev/kardio.git#$KARDIO_URL#" package.blood package.lock && sed -i "s#rev: \"[0-9a-f]*\"#rev: \"$rev\"#" package.blood package.lock && blood pkg lock >/dev/null && blood pkg fetch >/dev/null) || fail "copy_shop $1 setup failed"
  case "$2" in
    pg)
      python3 - "$1/kardio.toml" <<'PY' || fail "pg conversion failed"
import pathlib, sys
p = pathlib.Path(sys.argv[1]); lines = p.read_text().splitlines()
out = []
for line in lines:
    if line.startswith('driver = "sqlite"'):
        out.append('driver = "postgres"')
    elif line.startswith('url = "sqlite://') or line.startswith('path = "var/'):
        continue
    else:
        out.append(line)
p.write_text("\n".join(out) + "\n")
PY
      ;;
    url)
      # Keep the shipped sqlite url: the auto-migrate/container gate
      # is has_url (driver-independent), proved hermetically for a
      # postgres url in dev_tests. A postgres url with no server
      # would correctly fail the child, so the live url case uses
      # the configured-url branch that can answer /health.
      :
      ;;
    broken)
      sed -i 's#^driver = "sqlite"#driver "sqlite"#' "$1/kardio.toml" || fail "broken conversion failed"
      ;;
  esac
}

# start_dev <dir> <log>: run `kardio dev` in the background.
# Must run in the main shell (not a subshell) so `wait` in stop_dev
# sees it as a child.
start_dev() {
  cd "$1"
  "$work/kardio-bin" dev >"$2" 2>&1 &
  dev_pid=$!
  cd "$repo"
}

# stop_dev <dir>: SIGTERM and assert exit 0 (or already exited 0).
stop_dev() {
  if kill -0 "$dev_pid" 2>/dev/null; then
    kill -TERM "$dev_pid" || true
  fi
  local code=0
  wait "$dev_pid" || code=$?
  dev_pid=
  [ "$code" = "0" ] || fail "kardio dev in $1 stopped with code $code; log: $(cat "$2")"
}

# read_app_port <dir>: wait for .kardio/dev/state and print app_port.
read_app_port() {
  local port=
  for _ in $(seq 50); do
    if [ -f "$1/.kardio/dev/state" ]; then
      port=$(awk -F= '/^app_port=/{print $2}' "$1/.kardio/dev/state" || true)
      [ -n "$port" ] && break
    fi
    sleep 0.2
  done
  [ -n "$port" ] || fail "no app_port in $1/.kardio/dev/state; log: $(cat "$2")"
  echo "$port"
}

# --- Criterion 2: PostgreSQL without a url -------------------------------
copy_shop "$work/shop-pg" pg
start_dev "$work/shop-pg" "$work/shop-pg.log"
app_port=$(read_app_port "$work/shop-pg" "$work/shop-pg.log")
echo "pg: app_port=$app_port"
code=000
for _ in $(seq 900); do
  code=$(curl -s -o "$work/body" -m 2 -w '%{http_code}' "http://127.0.0.1:$app_port/health" || true)
  [ "$code" = "200" ] && break
  sleep 0.2
done
[ "$code" = "200" ] || fail "pg: /health want 200, got $code; log: $(cat "$work/shop-pg.log")"
[ -f "$work/shop-pg/.kardio/dev/compose.yaml" ] || fail "pg: .kardio/dev/compose.yaml missing"
grep -Fq '${KARDIO_DEV_PG_PASSWORD}' "$work/shop-pg/.kardio/dev/compose.yaml" || fail "pg: compose.yaml lacks the password placeholder"
grep -Fq 'database: migrated postgres:17' "$work/shop-pg.log" || fail "pg: no 'database: migrated postgres:17' line; log: $(cat "$work/shop-pg.log")"
password=$(awk -F= '/^password=/{print $2}' "$work/shop-pg/.kardio/dev/state" || true)
[ -n "$password" ] && ! grep -Fq "$password" "$work/shop-pg/.kardio/dev/compose.yaml" || fail "pg: password leaked into compose.yaml"
[ -n "$password" ] && ! grep -Fq "$password" "$work/shop-pg.log" || fail "pg: password leaked into dev log"
stop_dev "$work/shop-pg" "$work/shop-pg.log"
echo "pg: ok (health+migrate, /health 200 on $app_port)"

# --- Criterion 2: url configured, no container, no migration --------------
copy_shop "$work/shop-url" url
start_dev "$work/shop-url" "$work/shop-url.log"
# The url path runs the build-then-spawn tracer directly; wait for
# the built app file (build takes longer than a few seconds).
for _ in $(seq 300); do
  [ -f "$work/shop-url/.kardio/dev/app" ] && break
  kill -0 "$dev_pid" 2>/dev/null || break
  sleep 0.2
done
[ -f "$work/shop-url/.kardio/dev/app" ] || fail "url: .kardio/dev/app never built; log: $(cat "$work/shop-url.log")"
# Wait until the child is actually supervisable (listening), as in
# the PG case; stopping during the health poll would kill it by
# default disposition before the supervise loop runs.
url_port=$(read_app_port "$work/shop-url" "$work/shop-url.log")
code=000
for _ in $(seq 300); do
  code=$(curl -s -o "$work/body" -m 2 -w '%{http_code}' "http://127.0.0.1:$url_port/health" || true)
  [ "$code" = "200" ] && break
  sleep 0.2
done
[ "$code" = "200" ] || fail "url: /health want 200, got $code; log: $(cat "$work/shop-url.log")"
[ ! -f "$work/shop-url/.kardio/dev/compose.yaml" ] || fail "url: .kardio/dev/compose.yaml was created"
! grep -Fq 'database: migrating' "$work/shop-url.log" || fail "url: migration event present; log: $(cat "$work/shop-url.log")"
if kill -0 "$dev_pid" 2>/dev/null; then stop_dev "$work/shop-url" "$work/shop-url.log"; else
  code=0; wait "$dev_pid" || code=$?
  dev_pid=
  [ "$code" = "0" ] || fail "url: dev exited $code before stop; log: $(cat "$work/shop-url.log")"
fi
echo "url: ok (no container, no migration)"

# --- Criterion 7: app_port in use ------------------------------------------
copy_shop "$work/shop-port" pg
python3 -c "
import socket, time
s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(('127.0.0.1', 4000))
s.listen(1)
time.sleep(3600)
" &
listener_pid=$!
sleep 0.5
start_dev "$work/shop-port" "$work/shop-port.log"
sleep 3
kill -0 "$dev_pid" 2>/dev/null || fail "port-in-use: dev exited instead of waiting; log: $(cat "$work/shop-port.log")"
grep -Fq 'kardio dev: app port 4000 is already in use' "$work/shop-port.log" || fail "port-in-use: error line missing; log: $(cat "$work/shop-port.log")"
[ "$(grep -c '^kardio dev:' "$work/shop-port.log" || true)" = "1" ] || fail "port-in-use: expected exactly one 'kardio dev:' error line; log: $(cat "$work/shop-port.log")"
stop_dev "$work/shop-port" "$work/shop-port.log"
kill "$listener_pid" 2>/dev/null || true; listener_pid=
echo "port-in-use: ok (one error, waited for save)"

# --- Criterion 7: missing setting ------------------------------------------
copy_shop "$work/shop-broken" broken
start_dev "$work/shop-broken" "$work/shop-broken.log"
sleep 3
kill -0 "$dev_pid" 2>/dev/null || fail "missing-setting: dev exited instead of waiting; log: $(cat "$work/shop-broken.log")"
grep -Fq 'kardio dev:' "$work/shop-broken.log" || fail "missing-setting: error line missing; log: $(cat "$work/shop-broken.log")"
[ "$(grep -c '^kardio dev:' "$work/shop-broken.log" || true)" = "1" ] || fail "missing-setting: expected exactly one 'kardio dev:' error line; log: $(cat "$work/shop-broken.log")"
stop_dev "$work/shop-broken" "$work/shop-broken.log"
echo "missing-setting: ok (one error, waited for save)"

# --- Criterion 7: health timeout (stop the container mid-health-wait) -----
# Down the container as soon as it appears, and keep downing it for
# the whole 30-attempt health window: the health loop needs both a
# TCP accept and a `compose ps` healthy observation, so a container
# killed before `pg_isready` passes can never satisfy it.
copy_shop "$work/shop-health" pg
start_dev "$work/shop-health" "$work/shop-health.log"
project=
for _ in $(seq 100); do
  project=$(grep '^project:' "$work/shop-health.log" 2>/dev/null | head -1 | awk '{print $2}' || true)
  [ -n "$project" ] && [ -f "$work/shop-health/.kardio/dev/compose.yaml" ] && break
  sleep 0.1
done
[ -n "$project" ] || fail "health-timeout: no project in log; log: $(cat "$work/shop-health.log")"
# Wait for the container itself (not the compose file), so the down
# lands after `compose up -d` returns but during the health wait.
seen=
for _ in $(seq 100); do
  if docker ps -q --filter "name=${project}-db-1" >/dev/null 2>&1 && [ -n "$(docker ps -q --filter "name=${project}-db-1")" ]; then seen=1; break; fi
  sleep 0.1
done
[ -n "$seen" ] || fail "health-timeout: container never appeared; log: $(cat "$work/shop-health.log")"
# Pause the container as soon as it appears and keep it paused:
# a paused container cannot run pg_isready, so `compose ps` never
# reports healthy and the 30-attempt health wait times out. The
# TCP probe alone never migrates (both firsts required).
found=
for _ in $(seq 200); do
  cid=$(docker ps -q --filter "name=${project}-db-1" | head -1)
  if [ -n "$cid" ]; then docker pause "$cid" >/dev/null 2>&1 || true; fi
  if grep -Fq 'PostgreSQL did not become healthy' "$work/shop-health.log"; then found=1; break; fi
  sleep 0.2
done
cid=$(docker ps -aq --filter "name=${project}-db-1" | head -1)
if [ -n "$cid" ]; then docker unpause "$cid" >/dev/null 2>&1 || true; fi
[ -n "$found" ] || fail "health-timeout: timeout error missing; log: $(cat "$work/shop-health.log")"
kill -0 "$dev_pid" 2>/dev/null || fail "health-timeout: dev exited instead of waiting; log: $(cat "$work/shop-health.log")"
stop_dev "$work/shop-health" "$work/shop-health.log"
# The health-timeout path enters the watch loop without a compose
# down, so the paused container would otherwise leak and hold 15432
# for the next run. Take it down explicitly (volumes kept).
docker compose -p "$project" -f "$work/shop-health/.kardio/dev/compose.yaml" down >/dev/null 2>&1 || true
echo "health-timeout: ok (one error, waited for save)"

echo "ok: dev-pg-proof passes (pg, url, port-in-use, missing-setting, health-timeout)"
