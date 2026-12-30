#!/bin/bash
# Specs in Kova, beside those in TypeScript.
#   BLINKRUN=<program> kova.test.sh           both kinds in one run: what one finds, the other finds too
#   FAULTS='0 3'                              only these of the mistakes that kova/server.mjs can make; none with FAULTS=
#   JUDGE=<folder with @playwright/test> …    the TypeScript ones over Chromium as well
D=$(cd "$(dirname "$0")" && pwd); FAILED=0; OUT=$(mktemp -d /var/tmp/blinkrun-kova.XXXX); export PORT=${PORT:-5391}
BLINKRUN=$(readlink -f "${BLINKRUN:-$D/../../../../kova-out/dev/blinkrun}"); export BLINKRUN_LIBRARY=${BLINKRUN_LIBRARY-$D/..}
plain() { sed -E -e 's/\x1b\[[0-9;]*[mGKAE]//g'; }
failed() { plain < "$1" | grep -E '^  ✘ ' | sed -E 's/^.*[0-9]+:[0-9]+ › //; s/ \([0-9.]+m?s\)$//' | sort -u; }
say() { if [ "$2" = "$3" ]; then echo "ok $1"; else FAILED=1; echo "FAIL $1"; diff <(echo "$2") <(echo "$3") | head -20; fi; }
cd "$D/kova" || exit 1
for fault in ${FAULTS-0 1 2 3 4 5}; do
  for kind in src twins; do FAULT=$fault timeout 120 "$BLINKRUN" test --workers=2 --output="$OUT/results" "$kind/" > "$OUT/$kind" 2>&1; done
  say "fault $fault: $(failed "$OUT/twins" | wc -l) tests fail in both kinds" "$(failed "$OUT/twins")" "$(failed "$OUT/src")"
  [ $fault = 0 ] || [ -n "$(failed "$OUT/src")" ] || say "fault $fault is found" 1 0
  [ -z "$JUDGE" ] && continue
  mkdir -p "$OUT/judge"; cp -r server.mjs playwright.config.ts twins "$OUT/judge/"; [ -e "$OUT/judge/node_modules" ] || ln -s "$(readlink -f "$JUDGE")/node_modules" "$OUT/judge/node_modules"
  (cd "$OUT/judge" && FAULT=$fault timeout 120 node node_modules/@playwright/test/cli.js test --workers=2 --reporter=list > "$OUT/chromium" 2>&1)
  say "fault $fault: Chromium says the same" "$(failed "$OUT/chromium")" "$(failed "$OUT/twins")"
done
# Each case of kova_wrong: its result, what it printed before that, and the lines of its failure that a person looks for.
cd "$D/kova_wrong" || exit 1
timeout 170 "$BLINKRUN" test --output="$OUT/results" 2>&1 | plain > "$OUT/wrong"
story() { sed -E -e 's/ \([0-9.]+m?s\)//' -e '/^  [✓✘-] /s/^(  .) +[0-9]+ /\1 /' | grep -E '^(begin|end|adds|tries)|^  [✓✘-] |^  [0-9]+ (passed|failed|skipped|did)|^    (Error:|Test timeout|Expected|Received|panic)|^    > |^        at \w+ \(|^    \S+\.kova:[0-9]+:[0-9]+: ' | sed -E -e "s#$D/##" -e 's/(Error: This spec).*/\1/'; }
say 'what goes wrong' "$(cat wrong.txt)" "$(story < "$OUT/wrong")"
say 'a line picks its test' '1 passed' "$(timeout 60 "$BLINKRUN" test --output="$OUT/results" src/cases/ways_spec.kova:13 2>&1 | plain | grep -oE '[0-9]+ passed')"
say 'without a compiler' '  1 passed' "$(KOVA=/nowhere/kova timeout 60 "$BLINKRUN" test --output="$OUT/results" 2>&1 | plain | tee "$OUT/none" | grep -oE '^ +[0-9]+ passed')"
grep -q "There is no compiler of Kova: \`/nowhere/kova\`" "$OUT/none" || say 'names the compiler' 1 0
# The workers are killed while their tests run. `after` is what the shop's server still has.
mkdir -p "$OUT/gone"; cat > "$OUT/gone/playwright.config.ts" << END
import { defineConfig } from '@playwright/test';
export default defineConfig({ testDir: '$D/kova', testMatch: ['src/**/*.spec.ts'], use: { baseURL: process.env.SHOP } });
END
export SHOP=http://127.0.0.1:$PORT; node "$D/kova/server.mjs" & server=$!
(cd "$OUT/gone" && exec "$BLINKRUN" test --repeat-each=50 --workers=2 > run 2>&1) & run=$!
for _ in $(seq 60); do sleep .5; during=$(curl -s "$SHOP/api/shops"); [[ $during == *,* ]] && break; done
sleep 1; kill -KILL $(pgrep -P $run) $run; wait $run 2> /dev/null; sleep 3
[[ $during == *,* ]] || say 'the workers have begun' 1 "$during"
say 'without a worker, all is cleared away' '[]' "$(curl -s "$SHOP/api/shops")"; kill $server
[ $FAILED = 1 ] && echo "kept in $OUT" || rm -rf "$OUT"
exit $FAILED
