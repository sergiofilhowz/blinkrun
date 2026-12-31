#!/bin/bash
# Times Tests/Speed.swift by this Foundation and our own compiler, beside what Swift 6.4's Foundation for Linux took with `swiftc -O` on the machine that
# Speed.txt was made on: microseconds of ours, of theirs, and how many times theirs ours is.
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../../.." && pwd); out=${OUT:-${TMPDIR:-/tmp}/blinkrun-foundation}; mkdir -p "$out"
umask 022; ulimit -c 0
swift=${SWIFT:-$root/packages/swift/kova-out/release/swift}
[ -x "$swift" ] || { echo "there is no $swift: (cd $root/packages/swift && kova build --release cmd/swift)"; exit 2; }
timeout -k 2 "${LIMIT:-300}" "$swift" "--lib=$root/ios/lib" "$here/Tests/Speed.swift" > "$out/speed.txt" || echo "ended with $?"
join -t "$(printf '\t')" <(sort "$out/speed.txt") <(sort "$here/Tests/Speed.txt") | awk -F'\t' '{printf "%-42s %11.1f %11.1f  %6.2f\n", $1, $2 / 10, $3 / 10, $2 / $3}' | sort -k1,1
