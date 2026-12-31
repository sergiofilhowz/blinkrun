#!/usr/bin/env bash
# Runs each of `programs/*.swift` with our compiler and compares what it writes with what Apple's
# Swift 6.4 wrote on a Mac, which is kept beside it (`.out`, with the exit code at the end).
#
#   tools/programs.sh [name...]      SWIFT=<binary>, by default the development one; OUT=<folder>
#
# A program whose first line is `// with X` has `programs/with/X.swift` before it.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
swift=${SWIFT:-kova-out/dev/swift}
out=${OUT:-$(mktemp -d)}
mkdir -p "$out"
names=("$@")
if [ $# -eq 0 ]; then
    for file in programs/*.swift; do names+=("$(basename "$file" .swift)"); done
fi
bad=0
for name in "${names[@]}"; do
    file=programs/$name.swift
    with=$(sed -n '1s|^// with ||p' "$file")
    if [ -n "$with" ]; then
        mkdir -p "$out/made"
        cat "programs/with/$with.swift" "$file" >"$out/made/$name.swift"
        file=$out/made/$name.swift
    fi
    timeout -k 2 "${LIMIT:-20}" "$swift" --lib=../../ios/lib "$file" >"$out/$name.out" 2>"$out/$name.err" </dev/null
    echo "exit $?" >>"$out/$name.out"
    if ! cmp -s "programs/$name.out" "$out/$name.out"; then
        bad=$((bad + 1))
        echo "=== $name"
        diff "programs/$name.out" "$out/$name.out" | head -20
        head -5 "$out/$name.err"
    fi
done
echo "${#names[@]} programs, $bad differ"
[ "$bad" -eq 0 ]
