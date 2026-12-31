#!/bin/bash
# Times Tests/Speed.swift by this Foundation and by the one that Swift has for Linux: microseconds of ours, of theirs, and how many times theirs ours is.
set -e
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-${TMPDIR:-/tmp}/blinkrun-foundation-speed}; mkdir -p "$out"
if [ ! -x "$(command -v swiftc)" ]; then exec docker run --rm --name blinkrun-ios-foundation-speed -v "$root:$root" -v "$out:$out" -e OUT="$out" -e HOME=/tmp swift:6.4.2-noble "$here/speed.sh" "$@"; fi
cd "$out"; how="-swift-version 5 -O -suppress-warnings"; mkdir -p speed; cp "$here/Tests/Speed.swift" speed/main.swift
swiftc $how -parse-as-library -wmo -module-name Native -emit-module -emit-module-path "$out/Native.swiftmodule" -c "$here/../Native/Linux.swift" "$here/../Native/Unready.swift" -o Native.o
swiftc $how -parse-as-library -wmo -num-threads 4 -module-name Foundation -emit-module -emit-module-path "$out/Foundation.swiftmodule" -I "$out" -emit-library -static -o libFoundation.a Native.o "$here"/*.swift
swiftc $how speed/main.swift -I "$out" libFoundation.a -o own; swiftc $how speed/main.swift -o like
./own > own.txt; ./like > like.txt
paste own.txt like.txt | awk -F'\t' '{printf "%-42s %9.1f %9.1f  %5.2f\n", $1, $2 / 10, $4 / 10, $2 / $4}'
