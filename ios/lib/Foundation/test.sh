#!/bin/bash
# Runs the cases of this Foundation, compiled by our own compiler, and shows where it isn't as Apple's.
#   test.sh [Area…]     every area when none is said
# What Apple's gives is in Tests/Apple, made once on a Mac. KNOWN.txt has the lines that are meant to differ.
#   SWIFT=…/swift       the program that runs one; packages/swift's own when it isn't said
#   JOBS=4              so many areas at the same time
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-${TMPDIR:-$HOME/.cache/blinkrun/tmp}/blinkrun-foundation}; mkdir -p "$out"
umask 022; ulimit -c 0
swift=${SWIFT:-$root/packages/swift/kova-out/release/swift}
[ -x "$swift" ] || { echo "there is no $swift: (cd $root/packages/swift && kova build --release cmd/swift)"; exit 2; }
# What changes from run to run, as the half of the day that Korean says beside today, or only by the name that Apple gives to a type, isn't a difference.
plain() { sed -E '/^style ko_KR relative/s/오전/오후/g; s/NSDecimal\b/Decimal/g; s/such as 20[0-9][0-9]\./such as <this year>./g; s/\{NSJSONSerializationErrorIndex=([0-9]+), NSDebugDescription=([^}]*)\}/{NSDebugDescription=\2, NSJSONSerializationErrorIndex=\1}/g' "$1"; }
one() {
    local area=$1 d=$out/$1; mkdir -p "$d"; cat "$here/Tests/Cases/Say.swift" "$here/Tests/Cases/$area.swift" > "$d/main.swift"
    local from=$(date +%s%N) end
    (cd "$d" && TZ=UTC LANG=en_US.UTF-8 timeout -k 2 "${LIMIT:-100}" "$swift" "--lib=$root/ios/lib" "$d/main.swift" > own.txt 2> own.err); end=$?
    local took=$(( ($(date +%s%N) - from) / 1000000 ))
    # A type of the program is one of the area's own module there.
    sed -E "s/\bmain\.([A-Z])/$area.\1/g" "$d/own.txt" > "$d/named.txt"
    diff -a <(plain "$here/Tests/Apple/$area.txt") <(plain "$d/named.txt") > "$d/diff.txt"
    grep -a '^>' "$d/diff.txt" | sed 's/^> //' | grep -avxFf "$here/Tests/KNOWN.txt" > "$d/new.txt"
    echo "$area: $(wc -l < "$here/Tests/Apple/$area.txt") lines, $(grep -ac '^<' "$d/diff.txt") differ, $(wc -l < "$d/new.txt") of them not known, $took ms"
    [ $end = 0 ] || { echo "  ended with $end:"; head -c 600 "$d/own.err"; echo; }
}
areas=(${@:-$(cd "$here/Tests/Cases" && ls *.swift | grep -v Say.swift | sed 's/\.swift//')})
for area in "${areas[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-4}" ]; do wait -n; done
    mkdir -p "$out/$area"; one "$area" > "$out/$area/said.txt" &
done; wait
for area in "${areas[@]}"; do cat "$out/$area/said.txt"; done | tee "$out/all.txt"
echo "$(grep -o '[0-9]* lines' "$out/all.txt" | awk '{n += $1} END {print n}') lines, $(grep -o '[0-9]* of them' "$out/all.txt" | awk '{n += $1} END {print n}') that shouldn't differ (the differences are in $out/<area>/diff.txt)"
! grep -q 'ended with\|[1-9][0-9]* of them' "$out/all.txt"
