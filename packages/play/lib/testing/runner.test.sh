#!/bin/bash
# Whole projects under @playwright/test and under the library: what a reporter is told, what the terminal shows, exit codes.
#   runner.test.sh [project…]         without pages, on this machine
#   BLINKRUN=<program> runner.test.sh  the program in place of the library on Node
#   PAGES=1 runner.test.sh pages      in the container, over real Chromium
# A project's `runs` has a command line per row; `; again …` in it is another run in the same folder.
D=$(cd "$(dirname "$0")" && pwd); B=${PROJECT:-$D/../../../../tools/project}; FAILED=0
STORE=$(cd "$B/node_modules/.pnpm" && pwd); PT=$(ls -d "$STORE"/@playwright+test@1.58.2*/node_modules/@playwright/test | head -1); PW=$(ls -d "$STORE"/playwright@1.58.2*/node_modules/playwright | head -1)
OUT=${OUT:-$(mktemp -d /var/tmp/blinkrun-runner.XXXX)}; W=$OUT/work; mkdir -p "$W"
if [ -n "$PAGES" ]; then
  MOUNT=$STORE:$OUT DOCKER_ARGS="-e PROJECT=$B -e OUT=$OUT -e STAND_IN=chromium -e ONLY=$ONLY -e LINES_SHOWN=$LINES_SHOWN -e FORCE_COLOR=0" "$D/container.sh" "$D/runner.test.sh" "$@" || exit 1
  rm -rf "$OUT"; exit
fi
MINE=(node --experimental-vm-modules --expose-internals --no-warnings "$D/host.ts"); [ -n "$BLINKRUN" ] && MINE=("$BLINKRUN")
# How often something was tried until its time was over (`14 × locator resolved to`) is a matter of time.
clean() { sed -E -e 's/\x1b\[[0-9;]*[mGKAE]//g' -e "s#$W#<work>#g" -e 's/\(?([0-9]+ms|[0-9]+(\.[0-9]+)?(s|m))\b\)?/<time>/g' -e 's/"(startTime|timestamp)": "[^"]*"/"\1": 0/; s/"duration": [0-9.]+/"duration": 0/; s/(timestamp|time)="[^"]*"/\1=""/g' -e 's/ *([0-9]+ × |- )?(locator resolved to|unexpected value|waiting for element to be|element is not|retrying [a-z ]+ action|waiting <time>)/ \2/g' -e 's/─+/─/g' -e 's#file://##g' -e 's/at [^(]+ \((.*)\)$/at \1/' | grep -vE 'node:(internal|events)|/node_modules/|blinkrun:' | uniq; }
run() { # kind project number arguments
  rm -rf "$W"; mkdir -p "$W/node_modules/@playwright"; cp -r "$D/projects/." "$W/"; ln -s "$PT" "$W/node_modules/@playwright/test"; ln -s "$PW" "$W/node_modules/playwright"
  local to="$OUT/$2.$3.$1"
  (
    cd "$W/$2" || exit 1
    [ -f env ] && { set -a; . ./env; set +a; }
    export DUMP_FILE=$to.dump PLAYWRIGHT_HTML_OPEN=never
    if [ "$1" = playwright ]; then again() { timeout 120 node "$PW/cli.js" "$@"; }; else again() { timeout 120 "${MINE[@]}" "$@"; }; fi
    eval "again $4" > "$to.out" 2> "$to.err"
    echo "exit $?" >> "$to.out"
    [ -f after ] && . ./after >> "$to.out" 2>&1
  )
  { clean < "$to.out"; echo '--- stderr'; clean < "$to.err"; } > "$to.txt"
  [ -f "$to.dump" ] && clean < "$to.dump" > "$to.dump.txt"
  rm -f "$to.out" "$to.err" "$to.dump"
}
for project in ${@:-$(cd "$D/projects" && ls -d */ | tr -d / | grep -v pages)}; do
  number=0
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    number=$((number + 1))
    [ -n "$ONLY" ] && [ "$ONLY" != "$number" ] && continue
    for kind in playwright blinkrun; do run $kind "$project" $number "$line"; done
    same=1
    for part in txt dump.txt; do
      a="$OUT/$project.$number.playwright.$part"; b="$OUT/$project.$number.blinkrun.$part"
      [ -f "$a" ] || [ -f "$b" ] || continue
      if ! diff "$a" "$b" > "$OUT/diff" 2>&1; then same=0; echo "FAIL $project $number ($line) $part"; head -"${LINES_SHOWN:-40}" "$OUT/diff"; fi
    done
    [ $same = 1 ] && echo "ok $project $number: $line" || FAILED=1
  done < "$D/projects/$project/runs"
done
[ $FAILED = 1 ] && echo "kept in $OUT" || rm -rf "$OUT" 2> /dev/null
exit $FAILED
