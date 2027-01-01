#!/usr/bin/env bash
# Phase 3.3 Wave 0 probe A3/A4: `blood build [ENTRY] [-o OUT]` for a
# second `pub fn main()` in a copied demo.
#
# Proves, by running the compiler, that:
# - a second main in its own namespace (app.probe_main) can be built
#   by name with the ENTRY positional (`blood build app.probe_main.main`),
#   distinct from the default entry `app.generated.main`;
# - `-o .kardio/dev/app` writes a single executable file (not a
#   directory), creating `.kardio/dev/` as needed;
# - the built probe binary exits 0 when run.
#
# The second main exists only in a mktemp copy of site/demo/shop; the
# repository demo is never modified. Hermetic: no Docker, no ports,
# no network. Exits 0 only if every assertion holds.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT

# Toolchain precondition (Task 1): Blood 0.0.30 with the
# `build [ENTRY] [-o OUT]` surface. If this differs, the probe must
# not be assumed to hold; fail loudly so PROBES.md records it.
blood --version | grep -q '^blood 0\.0\.30' || {
  echo "probe-build: blood version is not 0.0.30" >&2
  exit 1
}
blood help build 2>&1 | grep -q 'build \[ENTRY\] \[-o OUT\]' || {
  echo "probe-build: blood help build does not show build [ENTRY] [-o OUT]" >&2
  exit 1
}

# The repository demo must not already contain the probe main: the
# probe may only ever exist in the copy.
[ ! -e "$repo/site/demo/shop/app/generated/probe_main.blood" ] || {
  echo "probe-build: probe_main.blood leaked into the repository demo" >&2
  exit 1
}

cp -r "$repo/site/demo/shop" "$work/shop"
cd "$work/shop"

# One temporary second main, in the copy only.
cat > app/generated/probe_main.blood <<'EOF'
namespace app.probe_main

pub fn main() -> u8 {
    0u8
}
EOF

# Build by ENTRY name to the .kardio/dev/app-style file path.
if ! blood build app.probe_main.main -o .kardio/dev/app; then
  echo "probe-build: blood build app.probe_main.main -o .kardio/dev/app failed" >&2
  exit 1
fi

# Output shape: a single file, executable, not a directory.
[ -f .kardio/dev/app ] || {
  echo "probe-build: .kardio/dev/app is not a single file" >&2
  exit 1
}
[ ! -d .kardio/dev/app ] || {
  echo "probe-build: .kardio/dev/app is a directory" >&2
  exit 1
}
[ -x .kardio/dev/app ] || {
  echo "probe-build: .kardio/dev/app is not executable" >&2
  exit 1
}

# The second main was selected by name: this binary exits 0 at once,
# unlike the default server entry.
timeout 10 ./.kardio/dev/app || {
  echo "probe-build: built probe binary did not exit 0" >&2
  exit 1
}

echo "ok: probe-build ENTRY=app.probe_main.main -o .kardio/dev/app -> single executable file, exit 0"
exit 0
