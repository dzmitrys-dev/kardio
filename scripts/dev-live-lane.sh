#!/usr/bin/env bash
# The live proof of Phase 3.3: `kardio dev`, seeds and the console, on apps of their own.
#   bash scripts/dev-live-lane.sh [SCENARIO...]
# It builds the CLI, makes one SQLite and one PostgreSQL app with `kardio new`, gives both the models of
# tests/fixtures/live_app, and runs scripts/dev-loop-proof.py on copies of them. It needs Docker, or
# Podman with ENGINE=podman, and python3 with the package pyte. `blood test` stays without all of these.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
python=${PYTHON:-python3}
"$python" -c 'import pyte' || { echo "dev-live-lane: install pyte, or set PYTHON to a Python that has it" >&2; exit 2; }
"${ENGINE:-docker}" version >/dev/null || { echo "dev-live-lane: ${ENGINE:-docker} does not run" >&2; exit 2; }

cd "$repo"
blood build kardio_cli.cli.main -o "$work/kardio"
rev=$(git rev-parse HEAD)
for db in sqlite postgres; do
  cd "$work"
  ./kardio new "$db" --db "$db" > /dev/null
  cd "$db"
  # The library of this checkout: the commit that new apps name can be older.
  sed -i -E "s#https://github.com/dzmitrys-dev/kardio.git\", rev: \"[0-9a-f]+\"#file://$repo\", rev: \"$rev\"#" package.blood
  blood pkg lock > /dev/null
  cp -r "$repo/tests/fixtures/live_app/app/." app/
  cp "$repo/tests/fixtures/live_app/$db"/*.sql migrations/
  sed -i 's/Placeholder.Default,/Placeholder.Default, app.Pricing.Flat,/; s/Placeholder.Default }/Placeholder.Default, app.Pricing.Flat }/' app/startup.blood
  grep -q 'app.Pricing.Flat' app/startup.blood
  ../kardio sync > /dev/null
  ../kardio check
done
"$python" -I "$repo/scripts/dev-loop-proof.py" "$work/kardio" "$work/sqlite" "$work/postgres" "$@"
