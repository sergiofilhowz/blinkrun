#!/bin/bash
# Usage: dump.sh <root> <out> < paths under the root     Writes <out>/<path>.dump for each (see dump.mjs).
R=$(cd "$(dirname "$0")/../../../.." && pwd); H=$R/packages/layout/cmd/compare
PW=${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}
root=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2")
exec docker run --rm -i --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp -e WPT="$R/.suites/wpt" \
  -v "$root:$root:ro" -v "$R/.suites/wpt:$R/.suites/wpt:ro" -v "$out:$out" -v "$PW:/pw/node_modules/playwright-core:ro" -v "$H:/compare:ro" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c "mkdir -p /tmp/x; cd /tmp; node /compare/dump.mjs '$root' '$out'"
