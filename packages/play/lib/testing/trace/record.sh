#!/bin/bash
# The specs of this folder with both programs, in the container of Playwright: record.sh OUT [arguments]. The traces come to
# OUT/playwright/<test>/ and OUT/blinkrun/<test>/, unpacked. compare.ts reads them. ONLY=blinkrun: that one alone.
# BLINKRUN=<program>: the program in place of the library on Node; it reads this library.
D=$(cd "$(dirname "$0")" && pwd); B=${PROJECT:-$D/../../../../../tools/project}; mkdir -p "$1"; OUT=$(cd "$1" && pwd); shift
STORE=$(cd "$B/node_modules/.pnpm" && pwd); PT=$(ls -d "$STORE"/@playwright+test@1.58.2*/node_modules/@playwright/test | head -1)
for kind in ${ONLY:-playwright blinkrun}; do
  W=$OUT/$kind; rm -rf "$W"; mkdir -p "$W/node_modules/@playwright"; cp "$D"/*.ts "$D/package.json" "$W/"; ln -s "$PT" "$W/node_modules/@playwright/test"; cd "$W"
  if [ $kind = playwright ]; then PROGRAM=(node "$PT/cli.js"); elif [ -n "$BLINKRUN" ]; then PROGRAM=("$BLINKRUN"); else PROGRAM=(node --experimental-vm-modules --expose-internals --no-warnings "$D/../host.ts"); fi
  MOUNT=$STORE:$W${BLINKRUN:+:$(dirname "$BLINKRUN")} DOCKER_ARGS="-e STAND_IN=chromium -e BLINKRUN_LIBRARY=$(cd "$D/../.." && pwd)" timeout 180 "$D/../container.sh" "${PROGRAM[@]}" test "$@"
  for zip in results/*/*.zip; do name=$(basename "$(dirname "$zip")"); [ "$(basename "$zip")" = trace.zip ] || name=$name-$(basename "$zip" .zip); mkdir -p "$name"; (cd "$name" && unzip -qo "../$zip"); done
done
