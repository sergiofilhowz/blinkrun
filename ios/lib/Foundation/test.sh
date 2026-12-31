#!/bin/bash
# Runs the same cases with this Foundation and with the one that Swift has for Linux, and shows where ours isn't as Apple's.
#   test.sh [Area…]     every area when none is said
# What Apple's gives is in Tests/Apple, made once on a Mac; an area without it is held against Linux's. KNOWN.txt has the lines that are meant to differ.
set -e
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-${TMPDIR:-/tmp}/blinkrun-foundation}; mkdir -p "$out"
if [ ! -x "$(command -v swiftc)" ]; then exec docker run --rm --name blinkrun-ios-foundation-test -v "$root:$root" -v "$out:$out" -e OUT="$out" -e HOME=/tmp swift:6.4.2-noble "$here/test.sh" "$@"; fi
lib=$here/..
own() { # the module, again only when a source is newer
    [ -e "$out/libFoundation.a" ] && [ -z "$(find "$lib" -name '*.swift' -newer "$out/libFoundation.a" -not -path '*/Tests/*' | head -1)" ] && return
    (cd "$out" && swiftc -swift-version 5 -parse-as-library -module-name Native -emit-module -emit-module-path "$out/Native.swiftmodule" -O -wmo -suppress-warnings -c "$lib/Native/Linux.swift" "$lib/Native/Unready.swift" -o "$out/Native.o" &&
    swiftc -swift-version 5 -parse-as-library -module-name Foundation -emit-module -emit-module-path "$out/Foundation.swiftmodule" ${OPT:--Onone} -wmo -num-threads 4 -suppress-warnings -I "$out" -emit-library -static -o "$out/libFoundation.a" "$out/Native.o" "$here"/*.swift &&
    # Linux keeps the requests in a module of their own; here it is one that gives this one.
    echo '@_exported import Foundation' > "$out/FoundationNetworking.swift" && swiftc -parse-as-library -module-name FoundationNetworking -emit-module -emit-module-path "$out/FoundationNetworking.swiftmodule" -suppress-warnings -I "$out" "$out/FoundationNetworking.swift")
}
# Native.swift is what the compiler reads and Linux.swift what swiftc does: both have to say the same.
names() { grep -hoE '^public func _native_[^{]*' "$1" | sed 's/ *$//' | sort; }
diff <(names "$lib/Native/Native.swift") <(names "$lib/Native/Linux.swift") > "$out/native.diff" || { echo "Native.swift and Linux.swift differ:"; cat "$out/native.diff"; }
own
# What changes from run to run, or only by the name that Apple gives to a type, isn't a difference.
plain() { sed -E 's/NSDecimal\b/Decimal/g; s/\{NSJSONSerializationErrorIndex=([0-9]+), NSDebugDescription=([^}]*)\}/{NSDebugDescription=\2, NSJSONSerializationErrorIndex=\1}/g' "$1"; }
bad=0; all=0
for area in ${@:-$(cd "$here/Tests/Cases" && ls *.swift | grep -v Say.swift | sed 's/\.swift//')}; do
    d=$out/$area; mkdir -p "$d"; cat "$here/Tests/Cases/Say.swift" "$here/Tests/Cases/$area.swift" > "$d/main.swift"
    swiftc -D OWN -swift-version 5 -Onone -suppress-warnings -module-name $area "$d/main.swift" -I "$out" "$out/libFoundation.a" -Xlinker --no-as-needed -ldl -o "$d/own" 2>&1 | grep -E 'error' | sort -u | head -20 || true
    (cd "$d" && TZ=UTC LANG=en_US.UTF-8 timeout 100 ./own > own.txt 2> own.err) || echo "$area: ended before its time, after $(tail -n 1 "$d/own.txt" | cut -c1-90) $(grep -aE "Fatal|not ready| in .* at .*Foundation/[A-Z]" "$d/own.err" | head -5)"
    like=$here/Tests/Apple/$area.txt
    if [ ! -e "$like" ]; then
        swiftc -D JUDGE -swift-version 5 -Onone -suppress-warnings -module-name $area "$d/main.swift" -o "$d/linux" && (cd "$d" && TZ=UTC LANG=en_US.UTF-8 timeout 100 ./linux > linux.txt 2> /dev/null) || true
        like=$d/linux.txt
    fi
    diff -a <(plain "$like") <(plain "$d/own.txt") > "$d/diff.txt" || true
    grep -a '^>' "$d/diff.txt" | sed 's/^> //' | grep -avxFf "$here/Tests/KNOWN.txt" > "$d/new.txt" || true
    n=$(wc -l < "$like"); w=$(grep -ac '^<' "$d/diff.txt" || true); k=$(wc -l < "$d/new.txt"); all=$((all + n)); bad=$((bad + k))
    echo "$area: $n lines, $w differ, $k of them not known"
done
echo "$all lines, $bad that shouldn't differ (the differences are in $out/<area>/diff.txt)"
[ $bad = 0 ]
