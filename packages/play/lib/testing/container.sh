#!/bin/bash
# Runs a command in the container of Playwright 1.58.2 (Chromium 145, Node 24), without network. The repository and the
# directories of $MOUNT (separated by :) are there at their own paths.
R=$(cd "$(dirname "$0")/../../../.." && pwd); PW=${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}
VOLUMES=(); IFS=: read -ra LIST <<< "$MOUNT"; for d in "${LIST[@]}"; do VOLUMES+=(-v "$d:$d"); done
exec docker run --rm -i --init --network none --memory 3g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp -e PLAYWRIGHT_CORE=/pw/node_modules/playwright-core \
  -v "$R:$R" "${VOLUMES[@]}" -v "$PW:/pw/node_modules/playwright-core:ro" -w "$PWD" $DOCKER_ARGS mcr.microsoft.com/playwright:v1.58.2-noble "$@"
