#!/usr/bin/env bash
# blood profile --compare gate for request parsing and routing (Phase 03.2,
# LOAD-01 criterion 9, D-13).
#
# The gate measures instruction / allocation / copy counts, never wall time:
# free-runner timings are noisy (2.66% variation, docs/research/
# load-and-production-readiness.md), so a timing gate would false-alarm.
#
#   scripts/profile-gate.sh verify   # free-runner verification (CI job)
#   scripts/profile-gate.sh gate     # failure gate; exit 2 on a rise
#
# verify: saves a profile, then compares it against itself on this runner.
# The gate is only usable if --compare reports PMU instruction counts. If
# the runner reports wall-only / NOISE / INCONCLUSIVE (no PMU insns), the
# criterion is recorded as not working and NO gate is enabled (D-13).
# verify always records the decision in the result file and exits 0, so the
# verification job never blocks the load baseline.
#
# gate: compares the current tree against a previously saved baseline tag
# (PROFILE_TAG, default kardio-routing-baseline, saved by a verified run).
# `blood profile --compare` exits 2 on an instruction, allocation or copy
# rise; this script propagates that. Do not wire gate into CI until a
# free-runner verify has passed and a baseline has been seeded.
set -euo pipefail

ENTRY="kardio_cli.cli.main" # binary that ships the HTTP request-parsing/routing code
TAG="${PROFILE_TAG:-kardio-routing-baseline}"
RESULT="${PROFILE_GATE_RESULT:-.planning/gate-evidence/3.2/profile-gate-result.txt}"
OUT=$(mktemp)
trap 'rm -f "$OUT"' EXIT

record() { # verdict line
  mkdir -p "$(dirname "$RESULT")"
  {
    echo "status: $1"
    echo "gate: disabled"
    echo "entry: $ENTRY"
    echo "blood: $(blood --version 2>/dev/null || echo unknown)"
    echo "recorded: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "detail: $2"
  } > "$RESULT"
}

verify() {
  echo "profile-gate: verifying blood profile --save/--compare on $ENTRY"
  if ! blood profile "$ENTRY" --save "$TAG" > "$OUT" 2>&1; then
    record "not-working" "blood profile --save failed on this runner (see $OUT); criterion 9 recorded as not working, no gate."
    cat "$OUT"; return 0
  fi
  if blood profile "$ENTRY" --compare "$TAG" > "$OUT" 2>&1; then
    if grep -q 'wall-only\|NOISE\|INCONCLUSIVE' "$OUT"; then
      record "not-working" "blood profile --compare returned wall-only/NOISE/INCONCLUSIVE (no PMU instruction counts) on this runner; criterion 9 recorded as not working, no gate. Raw output kept in $OUT."
      cat "$OUT"; return 0
    fi
    if grep -qE 'insns [0-9]' "$OUT"; then
      record "verified" "blood profile --save/--compare reported PMU instruction counts on this runner; failure gate may be wired (seed baseline tag $TAG first)."
      cat "$OUT"; return 0
    fi
    record "not-working" "blood profile --compare did not report PMU instruction counts on this runner; criterion 9 recorded as not working, no gate."
    cat "$OUT"; return 0
  fi
  local code=$?
  record "not-working" "blood profile --compare exited $code on this runner; criterion 9 recorded as not working, no gate."
  cat "$OUT"; return 0
}

gate() {
  echo "profile-gate: comparing $ENTRY against baseline tag $TAG"
  blood profile "$ENTRY" --compare "$TAG"
}

case "${1:-verify}" in
  verify) verify ;;
  gate)   gate ;;
  *) echo "usage: $0 {verify|gate}" >&2; exit 2 ;;
esac
