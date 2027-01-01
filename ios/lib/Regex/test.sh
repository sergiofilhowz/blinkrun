#!/bin/bash
# Runs Tests/Cases.swift by this Regex, compiled by our own compiler, and shows where it doesn't do as the Regex that comes with Swift.
# What that one gives is in Tests/Apple.txt; it is the same on a Mac and on Linux. KNOWN.txt has the lines that are meant to differ.
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-${TMPDIR:-$HOME/.cache/blinkrun/tmp}/blinkrun-regex}; mkdir -p "$out"
umask 022; ulimit -c 0
swift=${SWIFT:-$root/packages/swift/kova-out/release/swift}
[ -x "$swift" ] || { echo "there is no $swift: (cd $root/packages/swift && kova build --release cmd/swift)"; exit 2; }
(echo "import Regex"; cat "$here/Tests/Cases.swift") > "$out/main.swift"
timeout -k 2 "${LIMIT:-100}" "$swift" "--lib=$root/ios/lib" "$out/main.swift" > "$out/own.txt" 2> "$out/own.err"; end=$?
diff -a "$here/Tests/Apple.txt" "$out/own.txt" > "$out/diff.txt"
grep -a '^>' "$out/diff.txt" | sed 's/^> //' | grep -avxFf "$here/Tests/KNOWN.txt" > "$out/new.txt"
echo "$(wc -l < "$here/Tests/Apple.txt") lines, $(wc -l < "$out/new.txt") that shouldn't differ (the differences are in $out/diff.txt)"
[ $end = 0 ] || { echo "ended with $end:"; head -c 600 "$out/own.err"; echo; }
[ $end = 0 ] && [ ! -s "$out/new.txt" ]
