#!/bin/bash
# check_kept.sh [out]: what a page sees of answers that the cache keeps (`kept`), how much each one weighs (`sizes`), how often a write
# reaches a server that hangs up (`once`), which answers of other origins are kept from it (`orb`), and what a link with `download`
# saves (`download`): Blinkrun beside Playwright with Chromium, the same specs in both. BLINKRUN is the program, PROJECT a folder with Playwright in it (tools/project).
D=$(cd "$(dirname "$0")" && pwd); R=$(cd "$D/../../.." && pwd); OUT=${1:-$(mktemp -d /var/tmp/net-kept.XXXX)}
K=${BLINKRUN:-$R/kova-out/release/blinkrun}; B=$(cd "${PROJECT:-$R/tools/project}" && pwd)
export PORT=${PORT:-18738}
mkdir -p "$OUT/ours" "$OUT/chromium" "$OUT/spec/node_modules/@playwright"; cp "$D"/kept/*.ts "$OUT/spec/"
(cd "$D/kept" && OUT=$OUT/ours BLINKRUN_PACKAGES=$B BLINKRUN_CACHE=$OUT/cache systemd-run --user --scope -q -p MemoryMax=4G timeout 120 "$K" test -c playwright.config.ts > "$OUT/ours/log" 2>&1) || { echo "a spec fails:"; tail -30 "$OUT/ours/log"; }
# Playwright takes its own module from beside the spec.
docker run --rm --init --memory 3g --network none --shm-size 256m -u "$(id -u):$(id -g)" -e HOME=/tmp -e OUT="$OUT/chromium" -e PORT="$PORT" -v "$OUT:$OUT" -v "$B:$B:ro" -w "$OUT/spec" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c "ln -sfn $B/node_modules/@playwright/test node_modules/@playwright/test; node node_modules/@playwright/test/cli.js test -c playwright.config.ts --output /tmp/results" > "$OUT/chromium/log" 2>&1 || { echo "a spec fails in Chromium:"; tail -30 "$OUT/chromium/log"; }
bad=0
for f in "$OUT"/chromium/*.txt; do
  n=$(basename "$f"); differs=$(diff "$f" "$OUT/ours/$n" | grep -c '^[<>]')
  echo "${n%.txt}: $(wc -l < "$f") lines, $differs differ"; [ "$differs" = 0 ] || { bad=1; diff "$f" "$OUT/ours/$n" | head -20; }
done
exit $bad
