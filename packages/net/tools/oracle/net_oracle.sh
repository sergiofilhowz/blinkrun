#!/bin/bash
# Usage: packages/net/tools/oracle/net_oracle.sh < jobs.jsonl > answers.jsonl     (see net_oracle.mjs for a job's fields)
# Chromium 145 against a server inside the same container, which has no network: every name leads to that server.
R=$(cd "$(dirname "$0")/../../../.." && pwd); PW=${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}
exec docker run --rm -i --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PW:/pw/node_modules/playwright-core:ro" -v "$R/packages/net/tools/oracle:/oracle:ro" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c 'mkdir -p /tmp/x; cd /tmp; node /oracle/net_oracle.mjs'
