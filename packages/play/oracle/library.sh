#!/bin/bash
# The library's own suites (packages/play/lib/testing) on this engine instead of Node:
#   library.sh node|expect|runner [case or project…]
#   library.sh pages [pages|native]   the projects with pages, beside real Chromium in Playwright's container
# BLINKRUN is the program, REALM the one of packages/play/cmd/realm; OUT keeps what they printed.
D=$(cd "$(dirname "$0")" && pwd); T=$D/../lib/testing; R=$(cd "$D/../../.." && pwd)
BLINKRUN=${BLINKRUN:-$R/kova-out/release/blinkrun}; REALM=${REALM:-$R/packages/play/kova-out/dev/realm}
B=${PROJECT:-$R/tools/project}; OUT=${OUT:-$(mktemp -d /var/tmp/blinkrun-library.XXXX)}; mkdir -p "$OUT"
export BLINKRUN_PACKAGES=${BLINKRUN_PACKAGES:-$B}
status=0; what=$1; shift; ulimit -c 0
case $what in
node)
  for case in ${@:-$(ls "$T"/node/*.mjs | xargs -n1 basename -s .mjs)}; do
    (cd "$T/node" && node --no-warnings "$T/node/$case.mjs" > "$OUT/$case.node" 2>&1; timeout "${LIMIT:-60}" "$REALM" "file://$D/node.ts" "$T/node/$case.mjs" > "$OUT/$case.ours" 2>&1)
    if diff -a "$OUT/$case.node" "$OUT/$case.ours" > "$OUT/$case.diff"; then echo "ok   $case ($(wc -l < "$OUT/$case.node") lines)"; else echo "FAIL $case: $(grep -ac '^<' "$OUT/$case.diff") of $(wc -l < "$OUT/$case.node") lines, $OUT/$case.diff"; status=1; fi
  done ;;
expect)
  export PLAYWRIGHT=${PLAYWRIGHT:-$(ls -d "$B"/node_modules/.pnpm/playwright@1.58.2*/node_modules/playwright | head -1)}
  FORCE_COLOR=1 node --experimental-vm-modules --expose-internals --no-warnings "$T/expect.ts" playwright "$OUT/playwright.txt"
  FORCE_COLOR=1 timeout 60 "$REALM" "file://$D/values.ts" "$T/expect/values.mjs" "$OUT/blinkrun.txt" || status=1
  if cmp -s "$OUT/playwright.txt" "$OUT/blinkrun.txt"; then echo "ok expect"; else diff -a "$OUT/playwright.txt" "$OUT/blinkrun.txt" > "$OUT/expect.diff"; echo "FAIL expect: $(grep -ac '^<' "$OUT/expect.diff") of $(wc -l < "$OUT/playwright.txt") lines, $OUT/expect.diff"; status=1; fi ;;
runner|pages)
  # The same script, with the program where it starts the library on Node.
  sed -e "s#node --experimental-vm-modules --expose-internals --no-warnings \"\$D/host.ts\"#\"$BLINKRUN\"#" -e "s#^D=.*; B=#D=$(cd "$T" && pwd); B=#" -e "s#\$D/projects#$OUT/given#g" "$T/runner.test.sh" > "$OUT/runner.sh"
  rm -rf "$OUT/given"; mkdir -p "$OUT/given"; cp -r "$T/projects/." "$D/projects/." "$OUT/given/"
  # How often something was tried is a matter of time: Playwright asks again and again, Blinkrun when the page has changed.
  sed -i 's#^clean() { sed -E#& -e "s/[0-9]+ × //; s/^( +)  - (locator resolved|unexpected value)/\\1- \\2/"#' "$OUT/runner.sh"
  grep -q "$BLINKRUN" "$OUT/runner.sh" || { echo "runner.test.sh has changed: nothing to replace"; exit 1; }
  if [ $what = pages ]; then
    STORE=$(cd "$B/node_modules/.pnpm" && pwd); mkdir -p "$OUT/projects"
    MOUNT=$STORE:$OUT:$(dirname "$BLINKRUN") DOCKER_ARGS="-e PROJECT=$B -e OUT=$OUT/projects -e ONLY=$ONLY -e LINES_SHOWN=$LINES_SHOWN -e FORCE_COLOR=0" "$T/container.sh" bash "$OUT/runner.sh" "${@:-pages}" || status=1
  else
    PROJECT=$B OUT="$OUT/projects" bash "$OUT/runner.sh" "$@" || status=1
  fi ;;
*) sed -n 2,5p "$0"; exit 2 ;;
esac
exit $status
