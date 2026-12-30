#!/bin/bash
# tools/tabs.sh NAME …: asks Chromium for the answers in pages/tabs/NAME.txt, in a container without network.
web=$(cd "$(dirname "$0")/.." && pwd)
exec docker run --rm --init --cpus 1 --network none --memory 3g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$web/tools:/tools:ro" -v "$web/pages/tabs:/tabs" \
  -v "${PLAYWRIGHT_CORE:-$web/../../.suites/playwright-core}:/pw/node_modules/playwright-core:ro" \
  mcr.microsoft.com/playwright:v1.58.2-noble node /tools/tabs.mjs "$@"
