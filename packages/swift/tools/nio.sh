#!/usr/bin/env bash
# Runs each of `programs/nio/*.swift`, which use swift-nio over our sockets, and compares what it writes with what it
# wrote on a Mac, with swift-nio 2.104.0. The packages (swift-nio, swift-atomics, swift-collections) are only read.
#
#   tools/nio.sh [name...]           BLINKRUN_IOS_PACKAGES=<folder with the packages>; SWIFT=<binary>, by default the
#                                    development one; OUT=<folder>
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
from=${BLINKRUN_IOS_PACKAGES:?where the packages are}
. tools/out.sh
names=("$@")
if [ $# -eq 0 ]; then
    for file in programs/nio/*.swift; do names+=("$(basename "$file" .swift)"); done
fi
# In flight mode (src/raw/flight.kova) nobody is there to refuse what goes to a port of nobody's: there is no way to it.
there() { if [ "${BLINKRUN_NETWORK:-}" = off ]; then sed 's/^refused 61$/refused 51/' "programs/nio/$1.out"; else cat "programs/nio/$1.out"; fi; }
bad=0
for name in "${names[@]}"; do
    timeout -k 2 "${LIMIT:-30}" "${SWIFT:-kova-out/dev/swift}" --lib=../../ios/lib --lib=../../ios/modules \
        --c="$from/swift-nio/Sources/CNIOAtomics" --c="$from/swift-nio/Sources/CNIOPosix" --c="$from/swift-nio/Sources/CNIODarwin" --c="$from/swift-atomics/Sources/_AtomicsShims" \
        --lib="$from/swift-nio/Sources" --lib="$from/swift-atomics/Sources" --lib="$from/swift-collections/Sources" \
        "programs/nio/$name.swift" >"$out/nio-$name.out" 2>"$out/nio-$name.err" </dev/null
    echo "exit $?" >>"$out/nio-$name.out"
    if ! there "$name" | cmp -s - "$out/nio-$name.out"; then
        bad=$((bad + 1))
        echo "=== $name"
        there "$name" | diff - "$out/nio-$name.out" | head -20
        head -5 "$out/nio-$name.err"
    fi
done
echo "${#names[@]} programs, $bad differ"
[ "$bad" -eq 0 ]
