#!/usr/bin/env bash
# Checks `programs/refused/*.swift` and compares the lines that our compiler refuses with those that
# Apple's Swift 6.4 refuses, which end with `// refused` in the program. What it says of them is its
# own.
#
#   tools/refused.sh [name...]       IN=<folder of `swift` and `check`>, by default the development ones
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
in=${IN:-kova-out/dev}
names=("$@")
if [ $# -eq 0 ]; then
    for file in programs/refused/*.swift; do names+=("$(basename "$file" .swift)"); done
fi
bad=0
for name in "${names[@]}"; do
    file=programs/refused/$name.swift
    # The first looks at what a file declares, the second at what it does.
    libs=(--lib=../../ios/lib)
    if grep -qE '^import (SwiftUI|Testing)' "$file"; then libs+=(--lib=../../ios/modules); fi
    said=$(for one in check swift; do timeout -k 2 20 "$in/$one" "${libs[@]}" "$file" 2>&1 </dev/null; done)
    ours=$(grep -o "^$file:[0-9]*:" <<<"$said" | cut -d: -f2 | sort -nu)
    theirs=$(grep -n '// refused$' "$file" | cut -d: -f1)
    if [ "$ours" != "$theirs" ]; then
        bad=$((bad + 1))
        echo "=== $name"
        diff <(echo "$theirs") <(echo "$ours")
        head -5 <<<"$said"
    fi
done
echo "${#names[@]} programs refused, $bad differ"
[ "$bad" -eq 0 ]
