#!/bin/bash
# controls.sh page.html…: asks Chromium for the boxes that `cmd/controls` compares with, and writes `page.txt` beside
# each page.
set -euo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"
here="$(cd "$(dirname "$0")" && pwd)"
for page in "$@"; do
    page="$(realpath "$page")"
    docker run --rm -i --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp \
        -v "$(dirname "$page"):/pages:ro" -v "$here:/oracle:ro" -v "$root/.suites/playwright-core:/pw/node_modules/playwright-core:ro" \
        mcr.microsoft.com/playwright:v1.58.2-noble \
        bash -c "mkdir -p /tmp/x; ln -s /pw/node_modules /tmp/x/; cp /oracle/controls.mjs /tmp/x; node /tmp/x/controls.mjs '/pages/$(basename "$page")'" > "${page%.html}.txt"
done
