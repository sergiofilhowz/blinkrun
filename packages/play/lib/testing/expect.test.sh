#!/bin/bash
# `expect` for values: Playwright's own messages, colours included, against the library's.
D=$(cd "$(dirname "$0")" && pwd); OUT=$(mktemp -d)
export PLAYWRIGHT=${PLAYWRIGHT:-$(ls -d "$D"/../../../../tools/project/node_modules/.pnpm/playwright@1.58.2*/node_modules/playwright | head -1)}
for kind in playwright blinkrun; do
  FORCE_COLOR=1 timeout 60 node --experimental-vm-modules --expose-internals --no-warnings "$D/expect.ts" $kind "$OUT/$kind.txt" || { echo "FAIL $kind"; exit 1; }
done
cmp -s "$OUT/playwright.txt" "$OUT/blinkrun.txt" && echo "ok expect ($(grep -acE '^(not )?[a-zA-Z]+\(' "$OUT/playwright.txt") checks of values)" || { diff -a "$OUT/playwright.txt" "$OUT/blinkrun.txt" | cat -v | head -${LINES_SHOWN:-60}; echo "kept in $OUT"; exit 1; }
