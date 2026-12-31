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
# Install commands (only with LOAD_INSTALL_TOOLS=1; never before human
# verification of the pins in tooling.txt):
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
#
# Task 1 (pinning) only: the scenario runners are added in Task 2.
set -euo pipefail

K6_VERSION="v2.4.0"
VEGETA_VERSION="v12.13.0" # `vegeta version` prints 12.13.0 (no leading v)
K6_URL="https://github.com/grafana/k6/releases/download/v2.4.0/k6-v2.4.0-linux-amd64.tar.gz"
VEGETA_URL="https://github.com/tsenart/vegeta/releases/download/v12.13.0/vegeta_12.13.0_linux_amd64.tar.gz"
K6_SHA256="5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87"
VEGETA_SHA256="e8759ce45c14e18374bdccd3ba6068197bc3a9f9b7e484db3837f701b9d12e61"

die() { echo "load-baseline: $*" >&2; exit 1; }

check_tool_version() { # name command expected-version
  local name=$1 cmd=$2 want=$3 got
  if ! command -v "$cmd" >/dev/null 2>&1; then
    die "$name is not installed. Install the pinned version from .planning/gate-evidence/3.2/tooling.txt (LOAD_INSTALL_TOOLS=1 for this script), then re-run."
  fi
  got=$("$cmd" version 2>/dev/null || true)
  case "$want" in
    v*) [[ "$got" == *"$want"* ]] || die "$name version mismatch: installed '$got', pinned '$want'. Refusing to run." ;;
    *)  [[ "$got" == *"$want"* ]] || die "$name version mismatch: installed '$got', pinned '$want'. Refusing to run." ;;
  esac
}

main() {
  check_tool_version k6 k6 "$K6_VERSION"
  check_tool_version vegeta vegeta "$VEGETA_VERSION"
  # Scenario runners (constant-arrival-rate, overload, slow-client) land in
  # Task 2; until then this script only enforces the verified pins.
  echo "load-baseline: pinned tools verified (k6 $K6_VERSION, vegeta $VEGETA_VERSION); scenario runners not yet implemented"
  exit 1
}

main "$@"
