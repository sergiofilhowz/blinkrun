#!/bin/bash
# The program of specs in Kova is built again when anything that it is made of has changed, and only then.
#   BLINKRUN=<program> kova_build.test.sh
# Each case changes one thing, runs the spec and looks at what it said and whether the program was built.
D=$(cd "$(dirname "$0")" && pwd); FAILED=0; OUT=$(mktemp -d /var/tmp/blinkrun-kova.XXXX)
BLINKRUN=$(readlink -f "${BLINKRUN:-$D/../../../../kova-out/dev/blinkrun}"); export BLINKRUN_LIBRARY=${BLINKRUN_LIBRARY-$D/..}
unset KOVA_CACHE; REAL=$(readlink -f "$(command -v "${KOVA:-kova}")"); export KOVA=$REAL
say() { if [ "$2" = "$3" ]; then echo "ok $1"; else FAILED=1; echo "FAIL $1"; diff <(echo "$2") <(echo "$3") | head -20; fi; }
PACK=$OUT/pack; PROGRAM=$PACK/kova-out/blinkrun/kova-out/dev/specs; MARK=$PACK/kova-out/blinkrun/built
mkdir -p "$PACK"/src/{cases,words} "$OUT"/{prices,taxes}/src; cd "$PACK" || exit 1
printf "import { defineConfig } from '@playwright/test';\nexport default defineConfig({ testDir: 'src' });\n" > playwright.config.ts
printf 'name    = "pack"\nversion = "0.1.0"\n\n[deps]\nblinkrun = { path = "blinkrun" }\nprices   = { path = "../prices" }\n' > kova.toml
printf 'name    = "prices"\nversion = "0.1.0"\n\n[deps]\ntaxes = { path = "../taxes" }\n' > ../prices/kova.toml
printf 'name    = "taxes"\nversion = "0.1.0"\n' > ../taxes/kova.toml
printf 'pub const WORD: String = "a"\n' > src/words/words.kova
printf 'import taxes\n\npub const PRICE: String = "1"\n\npub fn with_tax() String {\n    return "${PRICE}+${taxes::TAX}"\n}\n' > ../prices/src/prices.kova
printf 'pub const TAX: String = "1"\n' > ../taxes/src/taxes.kova
spec() { printf 'import blinkrun\nimport pack::words\nimport prices\nimport std\nimport std::stdout\n\npub fn %s(t: blinkrun::Test, io: std::Io) !blinkrun::Failure {\n    if t.it("says it", io) {\n        if stdout::print("%s says ${words::WORD} ${prices::with_tax()}\\n", io).error != null {}\n    }\n}\n' "$1" "$1" > "src/cases/$1_spec.kova"; }
spec first
"$BLINKRUN" kova-library > /dev/null || exit 1
look() { stat -c '%i %.Z' "$PROGRAM" 2> /dev/null; }
run() { timeout 100 "$BLINKRUN" test "$@" 2>&1 | grep -oE '[a-z]+ says [a-z] [0-9]\+[0-9]|[0-9]+ failed' | sort | paste -sd,; }
# What the specs said, and whether the program is another one than before.
now() { local before; before=$(look); echo "$(run "$@"), $([ "$before" = "$(look)" ] && echo kept || echo built)"; }
# Its time says nothing: a checkout and an editor give any.
change() { local time; time=$(stat -c %y "$2"); sed -i "$1" "$2"; touch -d "$time" "$2"; }

say 'the first run builds it' 'first says a 1+1, built' "$(now)"
say 'the next one keeps it' 'first says a 1+1, kept' "$(now)"
change 's/"a"/"b"/' src/words/words.kova
say 'a source has changed' 'first says b 1+1, built' "$(now)"
say '… once' 'first says b 1+1, kept' "$(now)"
change 's/PRICE: String = "1"/PRICE: String = "2"/' ../prices/src/prices.kova
say 'a dependency has changed' 'first says b 2+1, built' "$(now)"
change 's/"1"/"3"/' ../taxes/src/taxes.kova
say 'a dependency of a dependency has changed' 'first says b 2+3, built' "$(now)"
say '… once' 'first says b 2+3, kept' "$(now)"
echo '// A note.' >> ../taxes/kova.toml; sed -i '$d' ../taxes/kova.toml; say 'the same text again' 'first says b 2+3, kept' "$(now)"
sed -i 's/0\.1\.0/0.1.1/' ../taxes/kova.toml; say 'the version of a dependency has changed' 'first says b 2+3, built' "$(now)"

spec second; say 'a spec is new' 'first says b 2+3,second says b 2+3, built' "$(now)"
say 'only one of them is run' 'first says b 2+3, built' "$(now first_spec)"
rm src/cases/second_spec.kova; say 'a spec is gone' 'first says b 2+3, built' "$(now)"
printf 'pub const MORE: String = "m"\n' > src/words/more.kova; say 'a file is new' 'first says b 2+3, built' "$(now)"
rm src/words/more.kova; say 'a file is gone' 'first says b 2+3, built' "$(now)"
printf 'pub const MORE: String = "m"\n' > ../taxes/src/more.kova; say 'a file of a dependency is new' 'first says b 2+3, built' "$(now)"
rm ../taxes/src/more.kova; say 'a file of a dependency is gone' 'first says b 2+3, built' "$(now)"
printf 'pub const WORD:   String = "b"\n' > src/words/words.kova; say 'a source is formatted' 'first says b 2+3, built' "$(now)"
say '… and is the one that was built' 'pub const WORD: String = "b", first says b 2+3, kept' "$(cat src/words/words.kova), $(now)"
sed -i 's/WORD/WORT/' src/words/words.kova; say 'a source is wrong' '1 failed' "$(run)"; say '… and stays so' '1 failed' "$(run)"
sed -i 's/WORT/WORD/' src/words/words.kova; say '… until it is right' 'first says b 2+3, built' "$(now)"

rm "$PROGRAM"; say 'the program is gone' 'first says b 2+3, built' "$(now)"
printf 'x' | dd of="$PROGRAM" bs=1 seek=4000 conv=notrunc status=none; say 'the program is damaged' 'first says b 2+3, built' "$(now)"
truncate -s 5000 "$PROGRAM"; say 'the program is cut off' 'first says b 2+3, built' "$(now)"
truncate -s 70 "$MARK"; say 'the mark is cut off' 'first says b 2+3, built' "$(now)"
say '… once' 'first says b 2+3, kept' "$(now)"
rm -r kova-out/blinkrun; say 'all of it is gone' 'first says b 2+3, built' "$(now)"
if [ "$(id -u)" != 0 ]; then
  chmod 000 ../taxes/src/taxes.kova; say 'a file that nobody may read is for the compiler to tell' '1 failed' "$(run)"
  chmod 644 ../taxes/src/taxes.kova; run > /dev/null; say '… until it is right' 'first says b 2+3, kept' "$(now)"
fi

# Another compiler: its own files, and what it says of itself.
mkdir "$OUT/other"; cp -r "$REAL" "$(dirname "$REAL")/kova-runtime" "$OUT/other"
export KOVA=$OUT/other/kova; say 'another compiler' 'first says b 2+3, built' "$(now)"
say '… once' 'first says b 2+3, kept' "$(now)"
touch "$KOVA"; say 'a compiler that was built anew' 'first says b 2+3, built' "$(now)"
patch() { local at time; time=$(stat -c %y "$1"); for at in $(LC_ALL=C grep -abo "${2//./\\.}" "$1" | cut -d: -f1); do printf '%s' "$3" | dd of="$1" bs=1 seek="$at" conv=notrunc status=none; done; touch -d "$time" "$1"; }
said=$("$KOVA" version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'); patch "$KOVA" "$said" "${said%?}x"
[[ $("$KOVA" version) == *"${said%?}x"* ]] || say 'it says another version' 1 0
say 'a compiler of another version' 'first says b 2+3, built' "$(now)"
printf '#!/bin/sh\nexec "%s" "$@"\n' "$REAL" > "$OUT/script"; chmod +x "$OUT/script"
KOVA=$OUT/script; say 'a script could start any compiler' 'first says b 2+3, built' "$(now)"; say '… each time' 'first says b 2+3, built' "$(now)"
KOVA=$REAL; say 'the first compiler again' 'first says b 2+3, built' "$(now)"
say 'a setting of the compiler' 'first says b 2+3, built' "$(KOVA_CACHE_MIB=4000 now)"
say 'without the cache of the compiler' 'first says b 2+3, built' "$(KOVA_CACHE=0 now)"; say '… each time' 'first says b 2+3, built' "$(KOVA_CACHE=0 now)"
run > /dev/null; say 'as before' 'first says b 2+3, kept' "$(now)"

# What the system has goes into C, and nobody here looks at that.
echo '#include <stdint.h>' > ../taxes/c.h; say 'a dependency with C' 'first says b 2+3, built' "$(now)"; say '… each time' 'first says b 2+3, built' "$(now)"
rm ../taxes/c.h; printf '\n[c]\nlibs = ["m"]\n' >> ../taxes/kova.toml; say 'a dependency that names C' 'first says b 2+3, built' "$(now)"; say '… each time' 'first says b 2+3, built' "$(now)"
printf 'name    = "taxes"\nversion = "0.1.0"\n' > ../taxes/kova.toml
ln -s ../src/taxes.kova ../taxes/src/linked.kova; say 'a link among the sources' 'first says b 2+3, built' "$(now)"; say '… each time' 'first says b 2+3, built' "$(now)"
rm ../taxes/src/linked.kova; run > /dev/null; say 'as before that' 'first says b 2+3, kept' "$(now)"

# Another Blinkrun: its version, with the same library, and its library.
cp "$BLINKRUN" "$OUT/other/blinkrun"; said=$("$BLINKRUN" --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1); patch "$OUT/other/blinkrun" "$said" "${said%?}x"
[[ $("$OUT/other/blinkrun" --version) == *"${said%?}x "* ]] || say 'Blinkrun says another version' 1 0
say 'another version of Blinkrun' 'first says b 2+3, built' "$(BLINKRUN=$OUT/other/blinkrun now)"; run > /dev/null
mkdir -p "$OUT/theirs/packages/play"; cp -r "$BLINKRUN_LIBRARY" "$OUT/theirs/packages/play/lib"; cp -r "$D/../../../blinkrun" "$OUT/theirs/packages/"
echo '// Another one.' >> "$OUT/theirs/packages/blinkrun/src/page.kova"; ours=$BLINKRUN_LIBRARY; BLINKRUN_LIBRARY=$OUT/theirs/packages/play/lib
"$BLINKRUN" kova-library > /dev/null; say 'another library for specs' 'first says b 2+3, built' "$(now)"
BLINKRUN_LIBRARY=$ours; "$BLINKRUN" kova-library > /dev/null; run > /dev/null

# While the compiler works: it is stopped there, and goes on with `on`.
begin() {
  local kid
  for _ in 1 2 3 4 5 6; do
    echo '// Once more.' >> src/words/words.kova
    "$BLINKRUN" test > "$OUT/begun" 2>&1 & run=$!
    while kill -0 $run 2> /dev/null; do
      for kid in $(cat /proc/$run/task/*/children 2> /dev/null); do
        [[ $(tr '\0' ' ' < /proc/$kid/cmdline) == *" build $PACK/"* ]] && kill -STOP "$kid" && [[ $(cut -d' ' -f3 /proc/$kid/stat) == [TRS] ]] && its=$kid && return
      done 2> /dev/null
    done
    wait $run
  done
  say 'the compiler is found at work' 1 0
}
on() { kill -CONT "$its"; }
sed -i 's/"b"/"c"/' src/words/words.kova; begin; kill -KILL $run "$its"; wait $run 2> /dev/null
say 'a run that was cut short leaves no mark' '' "$(ls "$MARK" 2> /dev/null)"
say '… and the next one plays what is there now' 'first says c 2+3, built' "$(now)"
sed -i 's/"c"/"d"/' src/words/words.kova; begin; kill -KILL $run; wait $run 2> /dev/null; on; while kill -0 "$its" 2> /dev/null; do sleep .05; done
say 'a compiler that outlives its run' 'first says d 2+3, built' "$(now)"
sed -i 's/"d"/"e"/' src/words/words.kova; begin; sed -i 's/"2"/"4"/' ../prices/src/prices.kova; on; wait $run
say 'a dependency that changes meanwhile' 'first says e 4+3, built' "$(now)"
sed -i 's/"e"/"f"/' src/words/words.kova; begin; sed -i 's/"4"/"5"/' ../prices/src/prices.kova; sed -i 's/"5"/"4"/' ../prices/src/prices.kova; on; wait $run
say '… and changes back' 'first says f 4+3, built' "$(now)"
sed -i 's/"f"/"g"/' src/words/words.kova; run > "$OUT/one" & one=$!; run > "$OUT/two" & wait $one $!
say 'two runs at once' 'first says g 4+3 first says g 4+3' "$(cat "$OUT/one" "$OUT/two" | paste -sd' ')"
say '… leave one program that both have played' 'first says g 4+3, kept' "$(now)"
say '… and none of their own' '' "$(ls kova-out/blinkrun/programs)"
[ $FAILED = 1 ] && echo "kept in $OUT" || rm -rf "$OUT"
exit $FAILED
