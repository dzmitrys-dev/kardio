#!/usr/bin/env bash
# Live watch proof for Phase 3.3 Plan 05 (criteria 3, 4, 5, 6):
# build kardio, copy site/demo/shop to a temp dir at HEAD, start
# `kardio dev` in the background, and read its output while it runs:
#   - first events appear before any Ctrl-C (criterion 3)
#   - a green save rebuilds and answers with the new value, with
#     exactly one `server: restarting` (criteria 4, 5)
#   - a red save shows `check: failed` and the old app keeps
#     answering (criterion 4)
#   - a build failure after a green check shows `log: build failed`
#     and the old app keeps answering, no `restarting` (criterion 5)
#   - restoring the file rebuilds again and answers (criterion 4)
# Then SIGTERM: exit 0, no child remains, and a restart reuses the
# same persisted app_port and password (criterion 6). A PostgreSQL
# leg (when Docker is available) asserts `compose down` without `-v`:
# the container is gone but the named volume survives, and the
# restart reuses the same state. The --tui quit/Ctrl-C/SIGTERM
# terminal-restore leg is manual per VALIDATION.md (real TTY) and
# is recorded as such in 03.3-05-SUMMARY.md.
#   bash scripts/dev-watch-proof.sh
# Expected: exit 0. Hermetic `blood test` stays Docker-free; this
# script is the opt-in live lane.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
dev_pid=
fail() { echo "dev-watch-proof: $1" >&2; [ -n "${dev_pid:-}" ] && kill -TERM "$dev_pid" 2>/dev/null || true; exit 1; }
trap '[ -n "${dev_pid:-}" ] && kill -TERM "$dev_pid" 2>/dev/null || true; wait "${dev_pid:-}" 2>/dev/null || true; rm -rf "${work:?}"' EXIT

blood build kardio_cli.cli.main -o "$work/kardio-bin" || fail "blood build kardio_cli.cli.main failed"

# prepare_shop <dest>: copy, point the kardio dep at this checkout
# at HEAD, regenerate the lock (the pinned commit predates SeedOrder).
prepare_shop() {
    cp -r "$repo/site/demo/shop" "$1"
    local rev
    rev=$(git -C "$repo" rev-parse HEAD)
    (cd "$1" && sed -i "s#https://github.com/dzmitrys-dev/kardio.git#file://$repo#" package.blood package.lock \
        && sed -i "s#rev: \"[0-9a-f]*\"#rev: \"$rev\"#" package.blood package.lock \
        && blood pkg lock >/dev/null && blood pkg fetch >/dev/null) || fail "prepare_shop $1 failed"
}

# wait_health <port> <want_substring>: poll /health until 200 and,
# when given, until the body contains the substring.
wait_health() {
    local port=$1 want=${2:-}
    local code=000 body=""
    for _ in $(seq 200); do
        body=$(curl -s -m 2 "http://127.0.0.1:$port/health" || true)
        code=$(curl -s -o /dev/null -m 2 -w '%{http_code}' "http://127.0.0.1:$port/health" || true)
        if [ "$code" = "200" ] && { [ -z "$want" ] || printf '%s' "$body" | grep -Fq "$want"; }; then
            echo "$body"
            return 0
        fi
        sleep 0.2
    done
    fail "wait_health $port want $want: last code=$code body=$body"
}

# wait_log <file> <fixed_string>: poll the dev log for a line.
wait_log() {
    local file=$1 needle=$2
    for _ in $(seq 150); do
        grep -Fq "$needle" "$file" 2>/dev/null && return 0
        sleep 0.2
    done
    fail "wait_log: '$needle' not in $file; log: $(cat "$file")"
}

count_log() { grep -cF "$2" "$1" || true; }

# wait_count <file> <fixed_string> <n>: poll until the string occurs n times.
wait_count() {
    local file=$1 needle=$2 n=$3
    for _ in $(seq 150); do
        [ "$(count_log "$file" "$needle")" -ge "$n" ] && return 0
        sleep 0.2
    done
    fail "wait_count: '$needle' x$n not in $file; log: $(cat "$file")"
}

# try_wait_log <file> <fixed_string>: like wait_log, but returns 1
# instead of failing, so a missed watcher event can be re-applied.
try_wait_log() {
    local file=$1 needle=$2
    for _ in $(seq 50); do
        grep -Fq "$needle" "$file" 2>/dev/null && return 0
        sleep 0.2
    done
    return 1
}

# try_wait_count <file> <fixed_string> <n>: like wait_count, returning 1.
try_wait_count() {
    local file=$1 needle=$2 n=$3
    for _ in $(seq 50); do
        [ "$(count_log "$file" "$needle")" -ge "$n" ] && return 0
        sleep 0.2
    done
    return 1
}

# --- SQLite leg ---------------------------------------------------------------
prepare_shop "$work/shop"
cd "$work/shop"
cp app/actions/health.blood "$work/health.orig"
cp app/generated/server.blood "$work/server.orig"
"$work/kardio-bin" dev >dev.log 2>&1 &
dev_pid=$!
app_port=
for _ in $(seq 50); do
    [ -f .kardio/dev/state ] && app_port=$(awk -F= '/^app_port=/{print $2}' .kardio/dev/state || true)
    [ -n "$app_port" ] && break
    sleep 0.2
done
[ -n "$app_port" ] || fail "no app_port in .kardio/dev/state; log: $(cat dev.log)"
wait_health "$app_port" '"status":"ok"' >/dev/null || fail "initial /health did not answer ok"
# Criterion 3: the first events are in the log before any signal.
grep -Fq "server: starting on port $app_port" dev.log || fail "no 'server: starting' line before Ctrl-C; log: $(cat dev.log)"
echo "sqlite: first events present before Ctrl-C; app_port=$app_port"

# Green save: the new status answers, exactly one restarting.
# Re-apply the write if the watcher missed it (watch events are
# coalesced; a rewrite forces a fresh batch).
for attempt in 1 2 3 4 5; do
    python3 -c "import pathlib; p=pathlib.Path('app/actions/health.blood'); p.write_text(p.read_text().replace('status: \"ok\"', 'status: \"watch-green\"'))"
    if try_wait_count dev.log 'server: restarting' 1; then break; fi
    [ "$attempt" = "5" ] && fail "green save never restarted; log: $(cat dev.log)"
done
wait_health "$app_port" 'watch-green' >/dev/null || fail "green save did not answer watch-green"
[ "$(count_log dev.log 'server: restarting')" = "1" ] || fail "green save: expected exactly one restarting, got $(count_log dev.log 'server: restarting'); log: $(cat dev.log)"
echo "sqlite: green save rebuilt, exactly one restarting"

# Red save: check fails, old app (watch-green) keeps answering.
for attempt in 1 2 3; do
    printf '\npub fn unused_broken() -> u64 { let x: u64 = "not a number"; x }\n' >> app/actions/health.blood
    if try_wait_log dev.log 'check: failed'; then break; fi
    [ "$attempt" = "3" ] && fail "red save never failed check; log: $(cat dev.log)"
done
sleep 1
[ "$(count_log dev.log 'server: restarting')" = "1" ] || fail "red save emitted restarting; log: $(cat dev.log)"
wait_health "$app_port" 'watch-green' >/dev/null || fail "red save changed the running app"
echo "sqlite: red save kept the old app answering"

# Build failure after a green check: restore health, delete the
# generated server entry (check passes, build refuses).
for attempt in 1 2 3; do
    cp "$work/health.orig" app/actions/health.blood
    sed -i 's#status: "ok"#status: "watch-green"#' app/actions/health.blood
    rm -f app/generated/server.blood
    if try_wait_log dev.log 'log: build failed'; then break; fi
    [ "$attempt" = "3" ] && fail "build failure never reported; log: $(cat dev.log)"
done
sleep 1
[ "$(count_log dev.log 'server: restarting')" = "1" ] || fail "build failure emitted restarting; log: $(cat dev.log)"
wait_health "$app_port" 'watch-green' >/dev/null || fail "build failure changed the running app"
grep -Fq 'log: build failed keeping last working app' dev.log || fail "build-failed event wording missing; log: $(cat dev.log)"
echo "sqlite: build failure kept the old app answering"

# Restore: the rebuild answers again, second restarting.
for attempt in 1 2 3; do
    cp "$work/server.orig" app/generated/server.blood
    if try_wait_count dev.log 'server: restarting' 2; then break; fi
    [ "$attempt" = "3" ] && fail "restore never restarted; log: $(cat dev.log)"
done
wait_health "$app_port" 'watch-green' >/dev/null || fail "restore did not rebuild"
echo "sqlite: restore rebuilt"

# SIGTERM: exit 0, no child remains, same state on restart.
password=$(awk -F= '/^password=/{print $2}' .kardio/dev/state)
kill -TERM "$dev_pid"
code=0; wait "$dev_pid" || code=$?
dev_pid=
[ "$code" = "0" ] || fail "kardio dev stopped with code $code; log: $(cat dev.log)"
if pgrep -f "$work/shop/.kardio/dev/app" >/dev/null 2>&1; then fail "child still running after SIGTERM"; fi
[ -n "$password" ] && ! grep -Fq "$password" dev.log || fail "password leaked into dev.log"
echo "sqlite: SIGTERM exit 0, no child, password not leaked"
"$work/kardio-bin" dev >dev2.log 2>&1 &
dev_pid=$!
app_port2=
for _ in $(seq 50); do
    [ -f .kardio/dev/state ] && app_port2=$(awk -F= '/^app_port=/{print $2}' .kardio/dev/state || true)
    [ -n "$app_port2" ] && break
    sleep 0.2
done
[ "$app_port2" = "$app_port" ] || fail "restart changed app_port: $app_port -> $app_port2"
password2=$(awk -F= '/^password=/{print $2}' .kardio/dev/state)
[ "$password2" = "$password" ] || fail "restart changed password"
wait_health "$app_port2" 'watch-green' >/dev/null || fail "restart did not answer"
kill -TERM "$dev_pid"; code=0; wait "$dev_pid" || code=$?; dev_pid=
[ "$code" = "0" ] || fail "restart stop code $code"
echo "sqlite: restart reuses app_port and password"

# --- PostgreSQL leg (compose down without -v) --------------------------------
# The dev container binds the fixed persisted port 15432; if a
# leftover container holds it, compose up cannot start and the leg
# is skipped (the drained-supervisor compose-down behaviour is
# proved hermetically in dev_tests).
if docker info >/dev/null 2>&1 && ! (exec 3<>"/dev/tcp/127.0.0.1/15432") 2>/dev/null; then
    prepare_shop "$work/shop-pg"
    cd "$work/shop-pg"
    python3 - <<'PY' || fail "pg conversion failed"
import pathlib
p = pathlib.Path("kardio.toml"); lines = p.read_text().splitlines()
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
    "$work/kardio-bin" dev >pg.log 2>&1 &
    dev_pid=$!
    pg_port=
    for _ in $(seq 50); do
        [ -f .kardio/dev/state ] && pg_port=$(awk -F= '/^app_port=/{print $2}' .kardio/dev/state || true)
        [ -n "$pg_port" ] && break
        sleep 0.2
    done
    [ -n "$pg_port" ] || fail "pg: no app_port; log: $(cat pg.log)"
    project=$(grep '^project:' pg.log | head -1 | awk '{print $2}')
    [ -n "$project" ] || fail "pg: no project in log"
    wait_health "$pg_port" >/dev/null || fail "pg: /health did not answer; log: $(cat pg.log)"
    pg_password=$(awk -F= '/^password=/{print $2}' .kardio/dev/state)
    kill -TERM "$dev_pid"; code=0; wait "$dev_pid" || code=$?; dev_pid=
    [ "$code" = "0" ] || fail "pg: SIGTERM code $code; log: $(cat pg.log)"
    sleep 1
    if docker ps -a --filter "name=${project}-db-1" -q 2>/dev/null | grep -q .; then fail "pg: container still exists after SIGTERM"; fi
    if ! docker volume ls -q --filter "name=kardio_pg17_${project}" 2>/dev/null | grep -q .; then fail "pg: volume kardio_pg17_${project} was deleted (compose down used -v?)"; fi
    if pgrep -f "$work/shop-pg/.kardio/dev/app" >/dev/null 2>&1; then fail "pg: child still running after SIGTERM"; fi
    echo "pg: compose down without -v (container gone, volume kept)"
    "$work/kardio-bin" dev >pg2.log 2>&1 &
    dev_pid=$!
    pg_port2=
    for _ in $(seq 50); do
        [ -f .kardio/dev/state ] && pg_port2=$(awk -F= '/^app_port=/{print $2}' .kardio/dev/state || true)
        [ -n "$pg_port2" ] && break
        sleep 0.2
    done
    [ "$pg_port2" = "$pg_port" ] || fail "pg: restart changed app_port"
    [ "$(awk -F= '/^password=/{print $2}' .kardio/dev/state)" = "$pg_password" ] || fail "pg: restart changed password"
    wait_health "$pg_port2" >/dev/null || fail "pg: restart did not answer; log: $(cat pg2.log)"
    kill -TERM "$dev_pid"; code=0; wait "$dev_pid" || code=$?; dev_pid=
    [ "$code" = "0" ] || fail "pg: restart stop code $code"
    echo "pg: restart reuses app_port and password"
else
    echo "pg: docker unavailable or 15432 busy, skipping compose-down leg"
fi

echo "ok: dev-watch-proof passes (green, red, build-failure, shutdown, restart)"
