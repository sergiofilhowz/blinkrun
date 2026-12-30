#!/bin/bash
# check_bodies.sh [out]: a page with all kinds of files, context after context, with the store of `net::bodies` and without it.
# A test must see the same to the byte; only the server sees questions. Playwright with Chromium runs the same spec, for what
# Blinkrun shows of a whole answer. BLINKRUN is the program, PROJECT a folder with Playwright in it (tools/project).
D=$(cd "$(dirname "$0")" && pwd); R=$(cd "$D/../../.." && pwd); OUT=${1:-$(mktemp -d /var/tmp/net-bodies.XXXX)}
K=${BLINKRUN:-$R/kova-out/release/blinkrun}; B=$(cd "${PROJECT:-$R/tools/project}" && pwd)
export BLINKRUN_PACKAGES=$B PORT=${PORT:-18734}
for way in on off; do
  mkdir -p "$OUT/$way"
  (cd "$D/bodies" && OUT=$OUT/$way BLINKRUN_CACHE=$OUT/cache BLINKRUN_SHARED_BODIES=$([ $way = off ] && echo 0) systemd-run --user --scope -q -p MemoryMax=4G timeout 120 "$K" test -c playwright.config.ts > "$OUT/$way/log.txt" 2>&1) || { echo "the spec fails, $way:"; tail -30 "$OUT/$way/log.txt"; exit 1; }
done
# Playwright takes its own module from beside the spec.
mkdir -p "$OUT/chromium" "$OUT/spec/node_modules/@playwright"; cp "$D"/bodies/*.ts "$OUT/spec/"
docker run --rm --init --memory 3g --network none --shm-size 256m -u "$(id -u):$(id -g)" -e HOME=/tmp -e OUT="$OUT/chromium" -e PORT="$PORT" -v "$OUT:$OUT" -v "$B:$B:ro" -w "$OUT/spec" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c "ln -sfn $B/node_modules/@playwright/test node_modules/@playwright/test; node node_modules/@playwright/test/cli.js test -c playwright.config.ts --output /tmp/results" > "$OUT/chromium/log.txt" 2>&1 || { echo "the spec fails in Chromium:"; tail -30 "$OUT/chromium/log.txt"; }
python3 -I "$D/compare_bodies.py" "$OUT"
