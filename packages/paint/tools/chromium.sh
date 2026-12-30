#!/bin/bash
# Usage: tools/chromium.sh < jobs     Runs chromium.mjs in the oracle's image. Paths are absolute: pages inside the repository
# or under $PAINT_DIR (default /var/tmp/paintwork), pictures under $PAINT_DIR.
R=$(cd "$(dirname "$0")/../../.." && pwd); S=$(readlink -f "$R/.suites"); PW=${PLAYWRIGHT_CORE:-$S/playwright-core}
D=${PAINT_DIR:-/var/tmp/paintwork}; mkdir -p "$D"
exec docker run --rm -i --init --network none --cpus "${PAINT_CPUS:-2}" --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp -e WPT="$R/.suites/wpt" \
  -v "$R:$R:ro" -v "$S:$S:ro" -v "$D:$D" -v "$PW:/pw/node_modules/playwright-core:ro" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c "mkdir -p /tmp/x; cd /tmp; node '$R/packages/paint/tools/chromium.mjs'"
