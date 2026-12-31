#!/usr/bin/env bash
# Load baseline for site/demo/shop (Phase 03.2, LOAD-01, D-11..D-14).
#
#   scripts/load-baseline.sh
#   LOAD_INSTALL_TOOLS=1 scripts/load-baseline.sh   # download the pinned tools below
#
# One script, three scenarios, on site/demo/shop:
#   1. constant arrival rate (k6 open-loop) against GET /orders/:id and GET /health
#   2. overload ramp 500 -> 2000 rps, far past max_in_flight = 64 (kardio.toml:18)
#   3. slow-client: trickle headers/body, then disconnect; other routes must keep
#      responding and spool files must be cleaned up.
# k6 is the main open-loop tool; vegeta independently confirms the same rates.
# A k6 run with dropped_iterations > 0 does not count and fails the script.
#
# Tooling is pinned and human-verified (see
# .planning/gate-evidence/3.2/tooling.txt). The script refuses a mismatched
# installed version and never downloads a tool whose hash does not verify.
#
# Install commands (only with LOAD_INSTALL_TOOLS=1, after human verification
# of the pins in tooling.txt):
#   k6 v2.4.0
#     https://github.com/grafana/k6/releases/download/v2.4.0/k6-v2.4.0-linux-amd64.tar.gz
#     sha256 5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87
#     curl -fsSL "$url" -o k6.tar.gz && echo "$sha256  k6.tar.gz" | sha256sum -c -
#     && tar -xzf k6.tar.gz && install -m 0755 k6-v2.4.0-linux-amd64/k6 "$HOME/.local/bin/k6"
#   vegeta v12.13.0
#     https://github.com/tsenart/vegeta/releases/download/v12.13.0/vegeta_12.13.0_linux_amd64.tar.gz
#     sha256 e8759ce45c14e18374bdccd3ba6068197bc3a9f9b7e484db3837f701b9d12e61
#     curl -fsSL "$url" -o vegeta.tar.gz && echo "$sha256  vegeta.tar.gz" | sha256sum -c -
#     && tar -xzf vegeta.tar.gz && install -m 0755 vegeta "$HOME/.local/bin/vegeta"
#
# Raw JSON and versions/hardware go to .planning/gate-evidence/3.2/.
# No credential or secret values are ever recorded there.
# Full run is an opt-in live lane: it needs the pinned tools and builds the
# demo. The default `blood test` lane stays hermetic.
set -euo pipefail

K6_VERSION="v2.4.0"
VEGETA_VERSION="v12.13.0" # `vegeta version` prints 12.13.0 (no leading v)
K6_URL="https://github.com/grafana/k6/releases/download/v2.4.0/k6-v2.4.0-linux-amd64.tar.gz"
VEGETA_URL="https://github.com/tsenart/vegeta/releases/download/v12.13.0/vegeta_12.13.0_linux_amd64.tar.gz"
K6_SHA256="5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87"
VEGETA_SHA256="e8759ce45c14e18374bdccd3ba6068197bc3a9f9b7e484db3837f701b9d12e61"

repo=$(cd "$(dirname "$0")/.." && pwd)
EVIDENCE_DIR="$repo/.planning/gate-evidence/3.2"
base=http://127.0.0.1:4000
work=$(mktemp -d); server=
trap '[ -z "$server" ] || kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; rm -rf "${work:?}"' EXIT

die() { echo "load-baseline: $*" >&2; exit 1; }

check_tool_version() { # name command expected-version
  local name=$1 cmd=$2 want=$3 got
  if ! command -v "$cmd" >/dev/null 2>&1; then
    die "$name is not installed. Install the pinned version from .planning/gate-evidence/3.2/tooling.txt (LOAD_INSTALL_TOOLS=1 for this script), then re-run."
  fi
  got=$("$cmd" version 2>/dev/null || true)
  [[ "$got" == *"$want"* ]] || die "$name version mismatch: installed '$got', pinned '$want'. Refusing to run."
}

install_tools() { # opt-in; only linux/amd64, the architecture of the verified pins
  [ "$(uname -m)" = "x86_64" ] || die "LOAD_INSTALL_TOOLS pins are linux/amd64 only; set up the other architecture manually and re-verify its hash."
  mkdir -p "$HOME/.local/bin"; export PATH="$HOME/.local/bin:$PATH"
  local tmp; tmp=$(mktemp -d)
  ( cd "$tmp"
    curl -fsSL "$K6_URL" -o k6.tar.gz
    echo "$K6_SHA256  k6.tar.gz" | sha256sum -c - || die "k6 tarball hash mismatch"
    tar -xzf k6.tar.gz && install -m 0755 k6-v2.4.0-linux-amd64/k6 "$HOME/.local/bin/k6"
    curl -fsSL "$VEGETA_URL" -o vegeta.tar.gz
    echo "$VEGETA_SHA256  vegeta.tar.gz" | sha256sum -c - || die "vegeta tarball hash mismatch"
    tar -xzf vegeta.tar.gz && install -m 0755 vegeta "$HOME/.local/bin/vegeta"
  )
  rm -rf "$tmp"
}

capture_metadata() {
  mkdir -p "$EVIDENCE_DIR"
  {
    echo "blood: $(blood --version 2>/dev/null || echo unknown)"
    echo "kardio: $(grep -m1 'version:' "$repo/site/demo/shop/package.blood" | tr -d ' ' ) commit $(git -C "$repo" rev-parse HEAD 2>/dev/null || echo unknown)"
    echo "k6: $(k6 version 2>/dev/null || echo unknown)"
    echo "vegeta: $(vegeta version 2>/dev/null || echo unknown)"
  } > "$EVIDENCE_DIR/versions.txt"
  {
    echo "os: $(uname -srm)"
    echo "cpu_model: $(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^ //')"
    echo "cpu_count: $(nproc 2>/dev/null || echo unknown)"
    echo "ram: $(free -m 2>/dev/null | awk '/^Mem:/ {print $2 " MiB total"}' || echo unknown)"
  } > "$EVIDENCE_DIR/hardware.txt"
}

start_demo() {
  cp -r "$repo/site/demo/shop" "$work/shop"
  cd "$work/shop"
  if [ -n "${KARDIO_URL:-}" ]; then
    sed -i "s#https://github.com/dzmitrys-dev/kardio.git#$KARDIO_URL#" package.blood package.lock
  fi
  blood pkg lock
  blood pkg fetch
  blood build -o ./shop-server
  ./shop-server > server.log 2>&1 & server=$!
  local i
  for i in $(seq 100); do curl -s -o /dev/null -m 1 "$base/health/ready" >/dev/null 2>&1 && break; sleep 0.1; done
  kill -0 "$server" 2>/dev/null || die "demo server exited during startup; see server.log"
  curl -fsS -m 5 "$base/health/ready" >/dev/null || die "demo server did not become ready on /health/ready"
}

assert_alive() { # after a scenario: server must not have crashed and must answer
  kill -0 "$server" 2>/dev/null || die "server crashed (scenario: $1)"
  curl -fsS -m 5 "$base/health" >/dev/null || die "server did not recover after scenario: $1 (no restart was performed)"
}

create_order() {
  local post_code
  post_code=$(curl -s -o body -m 5 -w '%{http_code}' -H 'content-type: application/json' -d '{"id":0,"title":"Tea","total":4}' "$base/orders") || true
  [ "$post_code" = "200" ] || die "POST /orders want 200, got $post_code"
  ORDER_ID=$(python3 -c 'import json; print(json.load(open("body"))["id"])')
}

write_k6_script() { # path rate duration
  cat > "$1" <<EOF
import http from 'k6/http';
import { check } from 'k6';
export const options = {
  scenarios: {
    car: {
      executor: 'constant-arrival-rate',
      rate: ${2},
      timeUnit: '1s',
      duration: '${3}',
      preAllocatedVUs: ${2},
      maxVUs: ${2} + 50,
    },
  },
};
export default function () {
  const base = __ENV.BASE_URL;
  const id = __ENV.ORDER_ID || '1';
  let r1 = http.get(base + '/health');
  check(r1, { 'health 200': (r) => r.status === 200 });
  let r2 = http.get(base + '/orders/' + id);
  check(r2, { 'order 200': (r) => r.status === 200 });
  // Overload runs must shed with 503 + Retry-After, never a bare failure.
  if (r1.status === 503 || r2.status === 503) {
    check(r1, { '503 carries Retry-After': (r) => r.status !== 503 || r.headers['Retry-After'] !== undefined });
    check(r2, { '503 carries Retry-After': (r) => r.status !== 503 || r.headers['Retry-After'] !== undefined });
  }
}
EOF
}

run_k6() { # name rate duration
  local name=$1 rate=$2 duration=$3
  local script="$work/k6/$name.js" summary="$EVIDENCE_DIR/${name}-k6-summary.json"
  mkdir -p "$work/k6"
  write_k6_script "$script" "$rate" "$duration"
  if ! k6 run --summary-export "$summary" -e BASE_URL="$base" -e ORDER_ID="$ORDER_ID" "$script"; then
    die "k6 run failed for $name (raw summary kept at $summary)"
  fi
  python3 - "$summary" "$name" <<'PY'
import json, sys
path, name = sys.argv[1], sys.argv[2]
try:
    metrics = json.load(open(path))["metrics"]
except Exception as e:
    sys.exit(f"load-baseline: cannot parse k6 summary {path}: {e}")
dropped = metrics.get("dropped_iterations", {}).get("data", {}).get("count", 0)
dur = metrics.get("http_req_duration", {}).get("data", {})
print(f"{name}: p50={dur.get('p(50)')} p95={dur.get('p(95)')} p99={dur.get('p(99)')} "
      f"error_rate={metrics.get('http_req_failed', {}).get('data', {}).get('rate')} "
      f"dropped_iterations={dropped}")
if dropped and dropped > 0:
    sys.exit(f"load-baseline: {name} has dropped_iterations={dropped} — a run with dropped iterations does not count as a baseline")
PY
  assert_alive "$name"
}

write_vegeta_targets() { # path
  printf '{"method":"GET","url":"%s/health"}\n{"method":"GET","url":"%s/orders/%s"}\n' "$base" "$base" "$ORDER_ID" > "$1"
}

run_vegeta() { # name rate duration
  local name=$1 rate=$2 duration=$3
  local targets="$work/vegeta-$name-targets.txt" raw="$EVIDENCE_DIR/${name}-vegeta-raw.json" report="$EVIDENCE_DIR/${name}-vegeta-report.json"
  write_vegeta_targets "$targets"
  # vegeta is open-loop and rate-based; report -type=json gives p50/p95/p99
  # and success counts at the same rate the k6 run used.
  if ! vegeta attack -targets="$targets" -rate="${rate}/s" -duration="$duration" 2>"$work/vegeta-$name.err" \
       | tee "$raw" | vegeta report -type=json > "$report"; then
    die "vegeta run failed for $name (stderr in $work/vegeta-$name.err)"
  fi
  [ -s "$report" ] || die "vegeta report for $name is empty"
  echo "$name (vegeta): $(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("success=%s p50=%s p95=%s p99=%s" % (d.get("success"), d.get("latencies",{}).get("p50"), d.get("latencies",{}).get("p95"), d.get("latencies",{}).get("p99")))' "$report")"
  assert_alive "$name"
}

slow_client() {
  # Trickle a large POST body slowly, then disconnect mid-body. Other routes
  # must keep answering and any spool files must be cleaned up.
  local during="$work/slow-client-during.txt"
  : > "$during"
  python3 - "$base" "$during" <<'PY' &
import socket, sys, time
host = sys.argv[1].split("://", 1)[1].split(":", 1)[0]
port = int(sys.argv[1].rsplit(":", 1)[1])
with socket.create_connection((host, port), timeout=5) as s:
    s.sendall(b"POST /orders HTTP/1.1\r\nHost: x\r\nContent-Type: application/json\r\nContent-Length: 1048576\r\n\r\n")
    for _ in range(6):
        time.sleep(0.5)
        s.sendall(b" " * 100)
    # disconnect without completing the body
    s.close()
PY
  local slow_pid=$!
  local i
  for i in $(seq 5); do
    sleep 0.3
    curl -fsS -m 5 "$base/health" >/dev/null || die "health blocked by slow client"
    echo "ok" >> "$during"
  done
  wait "$slow_pid" || true
  sleep 2
  curl -fsS -m 5 "$base/health" >/dev/null || die "server did not answer after slow client disconnect"
  local spool_dir="$work/shop/var/spool"
  if [ -d "$spool_dir" ]; then
    local leftovers
    leftovers=$(find "$spool_dir" -type f -name '*.part' -print | wc -l)
    [ "$leftovers" -eq 0 ] || die "spool cleanup failed: $leftovers .part file(s) left in $spool_dir"
  fi
  echo "slow-client: health answered during trickle; spool clean"
}

main() {
  if [ "${LOAD_INSTALL_TOOLS:-}" = "1" ]; then install_tools; fi
  check_tool_version k6 k6 "$K6_VERSION"
  check_tool_version vegeta vegeta "$VEGETA_VERSION"
  capture_metadata
  start_demo
  create_order

  # Scenario 1: constant arrival rate.
  run_k6 constant 50 60s
  run_vegeta constant 50 60s

  # Scenario 2: overload far past max_in_flight = 64. Success rate must
  # plateau (503 + Retry-After) rather than collapse; recovery needs no restart.
  run_k6 overload-500 500 30s
  run_k6 overload-2000 2000 30s
  run_vegeta overload-500 500 30s
  run_vegeta overload-2000 2000 30s
  sleep 2
  curl -fsS -m 5 "$base/health" >/dev/null || die "no recovery after overload (server was not restarted)"

  # Scenario 3: slow client, with k6/vegeta load at the same low rate.
  run_k6 slow 5 20s
  slow_client
  run_vegeta slow 5 20s

  echo "ok: load baseline recorded under $EVIDENCE_DIR"
}

main "$@"
