#!/bin/bash
# Opens a page of a built app (a directory, single-page) in Chromium 145 and in `packages/web/cmd/open`, without network, and
# compares the boxes of all elements and the px of the viewport. Prints Chromium's time and CPU for each load too.
#   tools/compare/app.sh <directory of the app> [text to wait for]
set -euo pipefail
R=$(cd "$(dirname "$0")/../.." && pwd); out=$(mktemp -d "${TMPDIR:-/var/tmp}/blinkrun-app.XXXXXX"); cp "$R/tools/compare/chrome.mjs" "$out/"
docker run --rm --init --network none --memory 4g --shm-size 512m -u "$(id -u):$(id -g)" -e HOME=/tmp -e WAIT_FOR="${2:-Sign in or sign up}" -v "$out:/out" -v "$1:/dist:ro" \
  -v "$R/.suites/playwright-core:/pw/node_modules/playwright-core:ro" mcr.microsoft.com/playwright:v1.58.2-noble node /out/chrome.mjs
(cd "$R/packages/web" && kova build --release cmd/open >/dev/null)
/usr/bin/time -f 'ours: %es, %Us+%Ss of CPU, %M KB' "$R/packages/web/kova-out/release/open" --fonts="$(readlink -f "$R/fonts")" --png="$out/ours.png" --rects "$1" http://localhost:5200/ > "$out/ours.txt"
grep '^--' "$out/ours.txt"; python3 -I "$R/tools/compare/rects.py" "$out/chrome.txt" "$out/ours.txt"; python3 -I "$R/tools/compare/pixels.py" "$out/chrome.png" "$out/ours.png" "$out/differ.png"; echo "$out"
