#!/usr/bin/env bash
# Runs each of `programs/c/*.c` with our compiler and our C library and compares what it writes with
# what it wrote when GCC 15 compiled it (-std=gnu17 -O1 -fwrapv) and the C library was glibc, which
# is kept beside it (`.out`, with the exit code at the end). What is called `apple-…` is from a Mac, with Apple's clang and its
# library: that is who our library follows, and where the two say different things the Mac is right.
#
#   tools/programs-c.sh [name...]    CC=<binary>, by default the development one; OUT=<folder>;
#                                    JOBS=<how many at once>, by default 4
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../programs/c"
cc=${CC:-../../kova-out/dev/cc}
out=${OUT:-$(mktemp -d)}
mkdir -p "$out"
names=("$@")
if [ $# -eq 0 ]; then
    for file in *.c; do names+=("${file%.c}"); done
    for folder in */; do names+=("${folder%/}"); done
fi

run() {
    # A folder is a program of several files.
    local files=("$1.c")
    if [ -d "$1" ]; then files=("$1"/*.c); fi
    (ulimit -f 100000; timeout -k 2 "${LIMIT:-20}" "$cc" --lib=../../../../ios/lib/C "${files[@]}" >"$out/$1.out" 2>"$out/$1.err" </dev/null
        echo "exit $?" >>"$out/$1.out")
}

for name in "${names[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-4}" ]; do wait -n; done
    run "$name" &
done
wait
bad=0
for name in "${names[@]}"; do
    if ! cmp -s "$name.out" "$out/$name.out"; then
        bad=$((bad + 1))
        echo "=== $name"
        diff "$name.out" "$out/$name.out" | head -20
        head -5 "$out/$name.err"
    fi
done
echo "${#names[@]} programs, $bad differ"
[ "$bad" -eq 0 ]
