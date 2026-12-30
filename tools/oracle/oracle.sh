#!/bin/bash
# Usage: tools/oracle/oracle.sh < jobs.jsonl > answers.jsonl     (see oracle.mjs for the fields of a job)
# Runs Chromium 145 (Playwright 1.58.2) in a container without network. The repository is mounted at its own path, so
# `file` and `png` take absolute paths inside it; anything else goes under $ORACLE_DIR, also mounted at its own path.
R=$(cd "$(dirname "$0")/../.." && pwd); PW=${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}
D=${ORACLE_DIR:-$R}
exec docker run --rm -i --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$R:$R" -v "$D:$D" -v "$PW:/pw/node_modules/playwright-core:ro" -v "$R/tools/oracle:/oracle:ro" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c 'mkdir -p /tmp/x; cd /tmp; node /oracle/oracle.mjs'
