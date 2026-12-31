#!/bin/bash
# Runs the same cases by the Regex that comes with Swift, which is the one that Apple has, and by ours; shows where they differ.
set -e
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-${TMPDIR:-/tmp}/blinkrun-regex}; mkdir -p "$out"
if [ ! -x "$(command -v swiftc)" ]; then exec docker run --rm --name blinkrun-ios-regex-test -v "$root:$root" -v "$out:$out" -e OUT="$out" -e HOME=/tmp swift:6.4.2-noble "$here/test.sh" "$@"; fi
cd "$out"; alone="-swift-version 5 -suppress-warnings -disable-implicit-string-processing-module-import"
swiftc $alone -parse-as-library -module-name OwnRegex -emit-module -emit-module-path "$out/OwnRegex.swiftmodule" -O -wmo -emit-library -static -o "$out/libOwnRegex.a" "$here/Regex.swift" "$here/../Foundation/RegexParser.swift" "$here/../Foundation/RegexEngine.swift"
mkdir -p own like; (echo "import OwnRegex"; cat "$here/Tests/Cases.swift") > own/main.swift; cp "$here/Tests/Cases.swift" like/main.swift
swiftc $alone own/main.swift -I "$out" "$out/libOwnRegex.a" -o own/run; swiftc -swift-version 5 -suppress-warnings like/main.swift -o like/run
own/run > own.txt || echo "ours ended before its time"; like/run > like.txt || echo "Swift's ended before its time"
diff -a like.txt own.txt > diff.txt || true
grep -a '^>' diff.txt | sed 's/^> //' | grep -avxFf "$here/Tests/KNOWN.txt" > new.txt || true
echo "$(wc -l < like.txt) lines, $(wc -l < new.txt) that shouldn't differ (the differences are in $out/diff.txt)"; [ ! -s new.txt ]
