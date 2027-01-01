#!/usr/bin/env bash
# Checks `programs/refused/*.swift` and compares the lines that our compiler refuses with those that
# Apple's Swift 6.4 refuses, which end with `// refused` in the program. Where that is followed by
# words, as in `// refused: 'f()' is unavailable`, ours have them as well. A program that begins with
# `// ways: --language=6 --warnings` is checked with those options, and modules that it imports are in
# `<name>.lib`, each in a folder of its name.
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
    if grep -qE '^import (SwiftUI|UIKit|CoreGraphics|Testing|CoreTransferable|UniformTypeIdentifiers)' "$file"; then libs+=(--lib=../../ios/modules); fi
    if [ -d "programs/refused/$name.lib" ]; then libs+=("--lib=programs/refused/$name.lib"); fi
    read -ra ways < <(sed -n '1s,^// ways: ,,p' "$file")
    if [ ${#ways[@]} -gt 0 ]; then
        said=$(timeout -k 2 20 "$in/check" "${libs[@]}" "${ways[@]}" "$file" 2>&1 </dev/null)
    else
        said=$(for one in check swift; do timeout -k 2 20 "$in/$one" "${libs[@]}" "$file" 2>&1 </dev/null; done)
    fi
    ours=$(grep -o "^$file:[0-9]*:" <<<"$said" | cut -d: -f2 | sort -nu)
    theirs=$(grep -nE '// refused(:.*)?$' "$file" | cut -d: -f1)
    other=""
    while IFS=: read -r line rest; do
        words=${rest#*// refused: }
        if ! grep "^$file:$line:" <<<"$said" | grep -qF -- "$words"; then other+="$line: $words"$'\n'; fi
    done < <(grep -n '// refused: ' "$file")
    if [ "$ours" != "$theirs" ] || [ -n "$other" ]; then
        bad=$((bad + 1))
        echo "=== $name"
        diff <(echo "$theirs") <(echo "$ours")
        printf '%s' "$other"
        head -5 <<<"$said"
    fi
done
echo "${#names[@]} programs refused, $bad differ"
[ "$bad" -eq 0 ]
