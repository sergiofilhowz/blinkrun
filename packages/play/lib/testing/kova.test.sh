#!/bin/bash
# Specs in Kova, beside those in TypeScript.
#   BLINKRUN=<program> kova.test.sh           both kinds in one run: what one finds, the other finds too
#   FAULTS='0 3'                              only these of the mistakes that kova/server.mjs can make; none with FAULTS=
#   JUDGE=<folder with @playwright/test> …    the TypeScript ones over Chromium as well
D=$(cd "$(dirname "$0")" && pwd); FAILED=0; OUT=$(mktemp -d /var/tmp/blinkrun-kova.XXXX); export PORT=${PORT:-5394}
BLINKRUN=$(readlink -f "${BLINKRUN:-$D/../../../../kova-out/dev/blinkrun}"); export BLINKRUN_LIBRARY=${BLINKRUN_LIBRARY-$D/..}
plain() { sed -E -e 's/\x1b\[[0-9;]*[mGKAE]//g'; }
# -a: what a test says of a PDF has zeros in it.
failed() { plain < "$1" | grep -aE '^  ✘ ' | sed -E 's/^.*[0-9]+:[0-9]+ › //; s/ \([0-9.]+m?s\)$//' | sort -u; }
say() { if [ "$2" = "$3" ]; then echo "ok $1"; else FAILED=1; echo "FAIL $1"; diff <(echo "$2") <(echo "$3") | head -20; fi; }
cd "$D/kova" || exit 1
for fault in ${FAULTS-$(seq 0 27)}; do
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
say 'a line picks its test' '1 passed' "$(timeout 60 "$BLINKRUN" test --output="$OUT/results" src/cases/ways_spec.kova:17 2>&1 | plain | grep -oE '[0-9]+ passed')"
say 'without a compiler' '  1 passed' "$(KOVA=/nowhere/kova timeout 60 "$BLINKRUN" test --output="$OUT/results" 2>&1 | plain | tee "$OUT/none" | grep -oE '^ +[0-9]+ passed')"
grep -q "There is no compiler of Kova: \`/nowhere/kova\`" "$OUT/none" || say 'names the compiler' 1 0
# A package far from here gets its library from the program.
mkdir -p "$OUT/pack/src/cases"; cd "$OUT/pack" || exit 1
printf 'name    = "pack"\nversion = "0.1.0"\n' > kova.toml; cp "$D/kova_wrong/src/apart/second_spec.kova" src/cases/
printf "import { defineConfig } from '@playwright/test';\nexport default defineConfig({ testDir: 'src' });\n" > playwright.config.ts
VERSION=$("$BLINKRUN" --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
tried() { timeout 60 "$BLINKRUN" test 2>&1 | plain | grep -oE '[0-9]+ (passed|failed)|(There is no|The) library for specs in \S+ (is of Blinkrun [0-9.]+, and this|is not the one)|kova.toml of this package doesn.t name' | sort -u | paste -sd,; }
library() { "$BLINKRUN" kova-library "$@" 2>&1 | head -1 | sed "s/$VERSION/<version>/g"; }
say 'a package without the library is told' "1 failed,kova.toml of this package doesn't name" "$(tried)"
say 'writes the library' 'Wrote the library for specs in Kova of Blinkrun <version> to blinkrun.' "$(library)"
printf '\n[deps]\nblinkrun = { path = "blinkrun" }\n' >> kova.toml
say 'a package with the library of the program' '3 passed' "$(tried)"
say 'writes it once' 'The library for specs in Kova in blinkrun is of Blinkrun <version> already.' "$(library)"
sed -i 's/^version = .*/version = "0.0.9"/' blinkrun/kova.toml; echo '// older' >> blinkrun/src/page.kova; echo 'fn gone() {}' > blinkrun/src/gone.kova
say 'names both versions when they differ' '1 failed,The library for specs in blinkrun is of Blinkrun 0.0.9, and this' "$(tried)"
say 'writes it anew' 'The library for specs in Kova in ../blinkrun was of Blinkrun 0.0.9. Now it is of <version>.' "$(cd src && library)"
say 'as it was' '3 passed' "$([ -e blinkrun/src/gone.kova ] || tried)"
# Two builds of one version may have another library: its text decides, not the number.
sed -i 's/^pub fn .*goto.*/\/\/ of another build\n&/' blinkrun/src/page.kova
say 'another text of the same version is told' '1 failed,The library for specs in blinkrun is not the one' "$(tried)"
say 'and written anew' 'Wrote the library for specs in Kova of Blinkrun <version> to blinkrun.' "$(library)"
say 'as it was, again' '0 3 passed' "$(grep -c 'of another build' blinkrun/src/page.kova) $(tried)"
say 'leaves other folders alone' "src has something else in it than a library that Blinkrun wrote. It stays as it is." "$(library src | sed 's/^Error: //')"
cd "$D/kova_wrong" || exit 1
# Two runs at once, each with other specs of one package. Each builds a program and plays its own.
both() { for turn in 1 2 3; do timeout 60 "$BLINKRUN" test --config="$OUT/shared" --output="$OUT/results-$1" --repeat-each=3 "$1_spec" > "$OUT/both-$1-$turn" 2>&1; done; }
config() { mkdir -p "$OUT/$1"; printf "import { defineConfig } from '@playwright/test';\nexport default defineConfig({ testDir: '%s', testMatch: ['%s'], use: { baseURL: process.env.SHOP } });\n" "$2" "$3" > "$OUT/$1/playwright.config.ts"; }
config shared "$D/kova_wrong" '**/{first,second}.spec.ts'; config gone "$D/kova" 'src/**/*.spec.ts'; config left "$D/kova_wrong" '**/left.spec.ts'
both first & both second & wait
say 'two runs at once in one package' "$(yes '9 passed' | head -6)" "$(cat "$OUT"/both-* | plain | grep -oE '[0-9]+ (passed|failed)')"
say 'they leave no program behind' '' "$(ls kova-out/blinkrun/programs)"
# The workers are killed while their tests run.
export SHOP=http://127.0.0.1:$PORT; node "$D/kova/server.mjs" & server=$!
killed() { sleep 1; kill -KILL $(pgrep -P $run) $run; wait $run 2> /dev/null; sleep 3; }
(cd "$OUT/gone" && exec "$BLINKRUN" test --repeat-each=50 --workers=2 > run 2>&1) & run=$!
for _ in $(seq 60); do sleep .5; during=$(curl -s "$SHOP/api/shops"); [[ $during == *,* ]] && break; done
killed
[[ $during == *,* ]] || say 'the workers have begun' 1 "$during"
say 'without a worker, all is cleared away' '[]' "$(curl -s "$SHOP/api/shops")"; kill $server
export LEFT=$OUT/left; (cd "$LEFT" && exec "$BLINKRUN" test > run 2>&1) & run=$!
for _ in $(seq 60); do sleep .5; [ -e "$LEFT/made" ] && break; done
[ -e "$LEFT/made" ] || say 'it has begun' 1 0
killed; say 'without a worker, what `end` prints stops nothing' gone "$([ -e "$LEFT/made" ] && echo there || echo gone)"
[ $FAILED = 1 ] && echo "kept in $OUT" || rm -rf "$OUT"
exit $FAILED
