#!/usr/bin/env bash
# A program without a network reaches nobody: runs `programs/offline`, which tries every way out
# that there is, beside another program that listens on this machine, and looks at what each saw.
#
#   tools/offline.sh                 SWIFT=<binary>, CC=<binary>, by default the development ones;
#                                    OUT=<folder>; ON=1 has them run with a network, to see that
#                                    each of the ways leads there when nobody closes it
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
swift=$(realpath "${SWIFT:-kova-out/dev/swift}")
cc=$(realpath "${CC:-kova-out/dev/cc}")
out=${OUT:-$(mktemp -d)}
mkdir -p "$out"
libs=(--lib=../../ios/lib --lib=../../ios/modules)
network=BLINKRUN_NETWORK=off
[ -n "${ON:-}" ] && network=BLINKRUN_NETWORK=on

# The one that listens ends when nobody holds the other end of its input any more.
rm -f "$out/near" "$out/in"
mkfifo "$out/in"
"$swift" "${libs[@]}" programs/offline/listens.swift -- "$out/near" <"$out/in" >"$out/listens.out" 2>"$out/listens.err" &
exec 9>"$out/in"
for _ in $(seq 100); do [ -s "$out/listens.out" ] && break; sleep 0.05; done
read -r t4 t6 u4 u6 st su own <"$out/listens.out"
ways=("$t4" "$t6" "$u4" "$u6" "$st" "$su" "$own")
env "$network" timeout -k 2 20 "$swift" "${libs[@]}" --c=programs/offline/c programs/offline/ways.swift -- "${ways[@]}" "$out/near" "$BASH" >"$out/ways.out" 2>"$out/ways.err" </dev/null 9>&-
echo "exit $?" >>"$out/ways.out"
{
    echo "-- C by itself"
    env "$network" timeout -k 2 20 "$cc" --lib=../../ios/lib/C -Iprograms/offline/c/include programs/offline/c/ways.c -- "${ways[@]}" 2>>"$out/ways.err" </dev/null 9>&-
    echo "exit $?"
} >>"$out/ways.out"
exec 9>&-
wait
{
    echo "-- who came"
    tail -n +2 "$out/listens.out"
} >>"$out/ways.out"
if [ -n "${ON:-}" ]; then
    cat "$out/ways.out"
    ! grep -q nobody "$out/ways.out"
elif diff programs/offline/ways.out "$out/ways.out"; then
    echo "nobody was reached"
else
    head -5 "$out/listens.err" "$out/ways.err"
    exit 1
fi
