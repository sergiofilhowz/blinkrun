#!/bin/bash
# Usage: packages/net/tools/oracle/serve_check.sh <built app>     (after `kova build --release`)
# Chromium 145 against `preview` and `echo`, in a container without network: a built app has to load, and sockets have to talk.
R=$(cd "$(dirname "$0")/../../../.." && pwd); PW=${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}
exec docker run --rm -i --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PW:/pw/node_modules/playwright-core:ro" -v "$R/packages/net/tools/oracle:/oracle:ro" -v "$R/packages/net/kova-out/release:/bin2:ro" \
  -v "$(realpath "$1"):/site:ro" mcr.microsoft.com/playwright:v1.58.2-noble bash -c '
    /bin2/echo 7000 > /dev/null & /bin2/preview /site --port 7001 --proxy /api=http://127.0.0.1:7000 > /dev/null & sleep 1; node /oracle/serve_check.mjs'
