#!/bin/bash
# Usage: cmd/wpt/chromium.sh PLACES… > results.tsv      (WPT_ROOT: another checkout of the suite)
# The tests of `.suites/wpt` in the Chromium of the oracle, without network; see chromium.mjs.
H=$(cd "$(dirname "$0")" && pwd); R=$(cd "$H/../../../.." && pwd)
S=$(realpath "${WPT_ROOT:-$R/.suites/wpt}"); PW=$(realpath "${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}")
exec docker run --rm -i --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp -e PAGES \
  -v "$S:/suite:ro" -v "$PW:/pw/node_modules/playwright-core:ro" -v "$H:/driver:ro" \
  mcr.microsoft.com/playwright:v1.58.2-noble node /driver/chromium.mjs /suite "$@"
