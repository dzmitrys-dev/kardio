#!/usr/bin/env bash
# Criterion 9 budget gate (D-03): the CLI binary must stay within +1 ms of
# median `--help` time and grow by less than 1 MB versus the pre-split
# baseline recorded in .planning/gate-evidence/blood-0.0.28/cli-baseline.json.
# A new baseline needs a reason in that file.
# Rebuilds nothing; measures the given binary the same way the baseline
# was captured (20 `--help` runs, median child CPU time user+sys via
# getrusage — wall-clock medians on a shared host swung 0.5-4 ms with an
# unchanged binary under load, so the gate measures work, not scheduling).
#
# Usage: scripts/check-cli-budget.sh [binary] [baseline]
#   binary    default ./kardio-bin
#   baseline  default .planning/gate-evidence/blood-0.0.28/cli-baseline.json
set -euo pipefail

bin="${1:-./kardio-bin}"
baseline="${2:-.planning/gate-evidence/blood-0.0.28/cli-baseline.json}"

if [ ! -x "$bin" ]; then
  echo "check-cli-budget: binary not executable: $bin" >&2
  exit 1
fi
if [ ! -f "$baseline" ]; then
  echo "check-cli-budget: baseline not found: $baseline" >&2
  exit 1
fi

python3 - "$bin" "$baseline" <<'PY'
import json
import os
import resource
import statistics
import subprocess
import sys

bin_path, baseline_path = sys.argv[1], sys.argv[2]
with open(baseline_path) as f:
    base = json.load(f)
base_ms = float(base["median_help_ms"])
base_bytes = int(base["binary_bytes"])

runs = []
for _ in range(20):
    before = resource.getrusage(resource.RUSAGE_CHILDREN)
    subprocess.run(
        [bin_path, "--help"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    after = resource.getrusage(resource.RUSAGE_CHILDREN)
    runs.append(((after.ru_utime - before.ru_utime) + (after.ru_stime - before.ru_stime)) * 1000.0)
measured_ms = statistics.median(runs)
measured_bytes = os.path.getsize(bin_path)

print(f"measured: median_help_ms={measured_ms:.3f} binary_bytes={measured_bytes}")
print(f"baseline: median_help_ms={base_ms:.3f} binary_bytes={base_bytes}")

failed = False
if measured_ms > base_ms + 1.0:
    print(
        f"FAIL: median --help time {measured_ms:.3f} ms exceeds baseline "
        f"{base_ms:.3f} ms by more than 1 ms"
    )
    failed = True
if measured_bytes - base_bytes >= 1048576:
    print(
        f"FAIL: binary grew by {measured_bytes - base_bytes} bytes "
        f"(>= 1048576 bytes / 1 MB)"
    )
    failed = True
if failed:
    sys.exit(1)
print("ok: within Criterion 9 budget (+1 ms median --help, <1 MB growth)")
PY
