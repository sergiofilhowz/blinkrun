#!/usr/bin/env bash
# Runs each of `programs/*.swift` with our compiler and compares what it writes with what Apple's
# Swift 6.4 wrote on a Mac, which is kept beside it (`.out`, with the exit code at the end).
#
#   tools/programs.sh [name...]      SWIFT=<binary>, by default the development one; OUT=<folder>;
#                                    JOBS=<how many at once>, by default 6; WAYS=<options for all>
#
# A program whose first line is `// with X Y` has `programs/with/X.swift` and `Y.swift` before it, and
# one whose first line is `// Swift 6` is in that language, not in Swift 5.
#
# Each has a folder of its own for what is temporary, as an app has, and nothing stays in the machine's.
set -u
# A program keeps the mask of who starts it, and a Mac's is this one.
umask 022
cd "$(dirname "${BASH_SOURCE[0]}")/.."
swift=${SWIFT:-kova-out/dev/swift}
. tools/out.sh
names=("$@")
if [ $# -eq 0 ]; then
    for file in programs/*.swift; do names+=("$(basename "$file" .swift)"); done
fi

# What a program has in C is in the folder `programs/<name>.c`, and modules in Swift that it imports are
# in `programs/<name>.lib`, each in a folder of its name.
run() {
    local c=()
    [ -d "programs/$1.c" ] && c=("--c=programs/$1.c")
    [ -d "programs/$1.lib" ] && c+=("--lib=programs/$1.lib")
    [ "$(head -1 "programs/$1.swift")" = "// Swift 6" ] && c+=(--swift-6)
    local file=programs/$1.swift with name
    with=$(sed -n '1s|^// with ||p' "$file")
    if [ -n "$with" ]; then
        mkdir -p "$out/made"
        for name in $with; do cat "programs/with/$name.swift"; done >"$out/made/$1.swift"
        cat "$file" >>"$out/made/$1.swift"
        file=$out/made/$1.swift
    fi
    mkdir -p "$out/tmp/$1"
    TMPDIR=$out/tmp/$1 timeout -k 2 "${LIMIT:-20}" "$swift" ${WAYS:-} --lib=../../ios/lib --lib=../../ios/modules "${c[@]}" "$file" >"$out/$1.out" 2>"$out/$1.err" </dev/null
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
