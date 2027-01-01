#!/usr/bin/env bash
# Runs each of `programs/*.swift` with our compiler and compares what it writes with what Apple's
# Swift 6.4 wrote on a Mac, which is kept beside it (`.out`, with the exit code at the end).
#
#   tools/programs.sh [name...]      SWIFT=<binary>, by default the development one; OUT=<folder>;
#                                    JOBS=<how many at once>, by default 6
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
swift=${SWIFT:-kova-out/dev/swift}
out=${OUT:-$(mktemp -d)}
mkdir -p "$out"
names=("$@")
if [ $# -eq 0 ]; then
    for file in programs/*.swift; do names+=("$(basename "$file" .swift)"); done
fi

# What a program has in C is in the folder `programs/<name>.c`.
run() {
    local c=()
    [ -d "programs/$1.c" ] && c=("--c=programs/$1.c")
    timeout -k 2 "${LIMIT:-20}" "$swift" --lib=../../ios/lib "${c[@]}" "programs/$1.swift" >"$out/$1.out" 2>"$out/$1.err" </dev/null
    echo "exit $?" >>"$out/$1.out"
}

for name in "${names[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-6}" ]; do wait -n; done
    run "$name" &
done
wait
bad=0
for name in "${names[@]}"; do
    if ! cmp -s "programs/$name.out" "$out/$name.out"; then
        bad=$((bad + 1))
        echo "=== $name"
        diff "programs/$name.out" "$out/$name.out" | head -20
        head -5 "$out/$name.err"
    fi
done
echo "${#names[@]} programs, $bad differ"
[ "$bad" -eq 0 ]
