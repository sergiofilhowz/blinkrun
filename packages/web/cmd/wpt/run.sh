#!/bin/bash
# Usage: cmd/wpt/run.sh OPTIONS AND PLACES…      as `kova run cmd/wpt -- …`, built in a folder of its own, so that a build next to it
# doesn't change the program while it runs. The program keeps its own limits: `--memory=GB`, `--time=SECONDS`.
set -u
cd "$(dirname "$0")/../.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
ulimit -c 0
kova check cmd/wpt >&2 && kova build --release --out-dir="$out" cmd/wpt >&2 || exit 1
"$out/wpt" "$@"
