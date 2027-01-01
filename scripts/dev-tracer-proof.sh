#!/usr/bin/env bash
# Live SQLite tracer proof for Phase 3.3 Plan 02, Task 1 (criterion 1):
# build kardio, copy site/demo/shop to a temp dir, run `kardio dev`,
# and assert /health answers on the persisted app_port with no
# container engine, then SIGTERM stops cleanly.
#   scripts/dev-tracer-proof.sh
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
dev_pid=
trap '[ -z "$dev_pid" ] || kill -TERM "$dev_pid" 2>/dev/null || true; wait "$dev_pid" 2>/dev/null || true; rm -rf "${work:?}"' EXIT

# Build the kardio binary from the repo root.
blood build kardio_cli.cli.main -o "$work/kardio-bin" || {
  echo "dev-tracer-proof: blood build kardio_cli.cli.main failed" >&2
  exit 1
}

cp -r "$repo/site/demo/shop" "$work/shop"
cd "$work/shop"

# Point the copied app at this checkout, as smoke-demo does, so the
# unpushed kardio commit is used without editing the original demo.
KARDIO_URL="file://$repo"
# Bump the rev to HEAD first: the pinned commit predates the seed/console
# generated entries (SeedOrder, Db.MemoryReadOnly), so building the demo
# against it fails to load app/generated/seed.blood and console.blood.
rev=$(git -C "$repo" rev-parse HEAD)
sed -i "s#https://github.com/dzmitrys-dev/kardio.git#$KARDIO_URL#" package.blood package.lock
sed -i "s#rev: \"[0-9a-f]*\"#rev: \"$rev\"#" package.blood package.lock
blood pkg lock
blood pkg fetch

"$work/kardio-bin" dev > dev.log 2>&1 &
dev_pid=$!

# Wait for the persisted state, then read the app_port from it.
app_port=
for _ in $(seq 50); do
  if [ -f .kardio/dev/state ]; then
    app_port=$(awk -F= '/^app_port=/{print $2}' .kardio/dev/state || true)
    if [ -n "$app_port" ]; then
      break
    fi
  fi
  sleep 0.2
done
if [ -z "$app_port" ]; then
  echo "dev-tracer-proof: no app_port in .kardio/dev/state" >&2
  cat dev.log
  exit 1
fi
echo "app_port=$app_port"

# The built child is a single file, not a directory. Wait for the
# build (state is written before the build starts, so the file
# appears later than the state file).
for _ in $(seq 150); do
  if [ -f .kardio/dev/app ]; then
    break
  fi
  sleep 0.2
done
[ -f .kardio/dev/app ] || { echo "dev-tracer-proof: .kardio/dev/app is not a file"; cat dev.log; exit 1; }
[ ! -d .kardio/dev/app ] || { echo "dev-tracer-proof: .kardio/dev/app is a directory"; exit 1; }

# Poll /health on the persisted app_port.
code=000
for _ in $(seq 100); do
  code=$(curl -s -o body -m 2 -w '%{http_code}' "http://127.0.0.1:$app_port/health" || true)
  if [ "$code" = "200" ]; then
    break
  fi
  sleep 0.2
done
[ "$code" = "200" ] || { echo "dev-tracer-proof: /health want 200, got $code"; cat body dev.log; exit 1; }
echo "200 /health on $app_port"

# The password and DATABASE_URL must never appear in the dev log.
password=$(awk -F= '/^password=/{print $2}' .kardio/dev/state || true)
if [ -n "$password" ] && grep -Fq "$password" dev.log; then
  echo "dev-tracer-proof: password leaked into dev.log" >&2
  exit 1
fi
if grep -q 'DATABASE_URL' dev.log; then
  echo "dev-tracer-proof: DATABASE_URL leaked into dev.log" >&2
  exit 1
fi

kill -TERM "$dev_pid"
code=0; wait "$dev_pid" || code=$?
dev_pid=
[ "$code" = "0" ] || { echo "dev-tracer-proof: kardio dev stopped with code $code"; cat dev.log; exit 1; }

# No child remains after the clean stop.
if pgrep -f "$work/shop/.kardio/dev/app" >/dev/null 2>&1; then
  echo "dev-tracer-proof: child still running after SIGTERM" >&2
  exit 1
fi

echo "ok: dev tracer builds, spawns, answers /health on $app_port, and stops cleanly on SIGTERM"
