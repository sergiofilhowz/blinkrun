#!/bin/bash
# The page API and `expect` on Playwright and on the library (over real Chromium): both must say the same.
D=$(cd "$(dirname "$0")" && pwd); OUT=$(mktemp -d); FAILED=0
PLAYWRIGHT=${PLAYWRIGHT:-$(ls -d "$D"/../../../../tools/project/node_modules/.pnpm/playwright@1.58.2*/node_modules/playwright | head -1)}
for name in ${@:-client expect}; do
  for kind in playwright blinkrun; do
    MOUNT=$OUT DOCKER_ARGS="-v $PLAYWRIGHT:/pw/node_modules/playwright:ro -e PLAYWRIGHT=/pw/node_modules/playwright" \
      "$D/container.sh" timeout 180 node --experimental-vm-modules --expose-internals --no-warnings "$D/client.ts" $kind "$OUT" $name || { echo "FAIL $name $kind"; exit 1; }
  done
  if cmp -s "$OUT/$name.playwright.txt" "$OUT/$name.blinkrun.txt"; then echo "ok $name ($(grep -c '^[a-zA-Z][^:]*: ' "$OUT/$name.playwright.txt") lines of calls)"
  else diff "$OUT/$name.playwright.txt" "$OUT/$name.blinkrun.txt" | head -${LINES_SHOWN:-80}; echo "FAIL $name: kept in $OUT"; FAILED=1; fi
done
exit $FAILED
