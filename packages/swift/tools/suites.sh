#!/usr/bin/env bash
# Runs the tests of the packages in `SUITES.md` and compares how many pass with what is written there.
#
#   tools/suites.sh [name...]        IOS=<binary>, by default the one that packages/ios builds for release;
#                                    SUITES=<folder>, where the packages are fetched to; OUT=<folder>;
#                                    JOBS=<how many at once>, by default 4; LIMIT=<seconds for a package>, in which
#                                    a test may take five minutes: Xcode knows no limit;
#                                    WAYS=<more options of `blinkrun ios test`>;
#                                    FETCH=1 only fetches them, and prints where each is
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ios=${IOS:-../ios/kova-out/release/ios}
from=${SUITES:-$HOME/.cache/blinkrun/ios/suites}
out=${OUT:-$HOME/.cache/blinkrun/suites}
mkdir -p "$from" "$out/tmp"
# A test of swift-system's wants it elsewhere than in /tmp, as it is on a Mac.
export TMPDIR=${TMPDIR:-$out/tmp}
bad=0
count=0
while IFS='|' read -r _ package version tests pass fail _; do
    name=$(sed 's/.*\[\(.*\)\].*/\1/' <<<"$package")
    url=$(sed 's/.*(\(.*\)).*/\1/' <<<"$package")
    version=${version// /}
    if [ $# -gt 0 ] && [[ " $* " != *" $name "* ]]; then continue; fi
    count=$((count + 1))
    folder=$from/$name-$version
    if [ ! -d "$folder" ]; then
        git clone -q -c advice.detachedHead=false --depth 1 --branch "$version" "$url.git" "$folder" || exit 1
    fi
    what=$folder/Package.swift
    # The tests of one read a file that only its Xcode project carries, and those of the other are only there.
    case $name in SwiftyJSON | DeepDiff) what=$(echo "$folder"/*.xcodeproj) ;; esac
    if [ -n "${FETCH:-}" ]; then
        echo "$folder"
        continue
    fi
    timeout -k 5 "${LIMIT:-900}" "$ios" test "$what" ${WAYS:-} -j "${JOBS:-4}" --timeout 300 --output "$out/$name" >"$out/$name.log" 2>&1 </dev/null
    passed=$(sed -n 's/^  \([0-9]*\) passed (.*/\1/p' "$out/$name.log" | tail -1)
    failed=$(sed -n 's/^  \([0-9]*\) failed, by reason:/\1/p' "$out/$name.log" | tail -1)
    all=$(sed -n 's/^Running \([0-9]*\) tests\{0,1\} .*/\1/p' "$out/$name.log" | head -1)
    now="${all:-0} tests, ${passed:-0} pass, ${failed:-0} fail"
    kept="${tests// /} tests, ${pass// /} pass, ${fail// /} fail"
    if [ "$now" = "$kept" ]; then
        echo "$name $version: $now"
    else
        bad=$((bad + 1))
        echo "$name $version: $now; $kept is written down ($out/$name.log)"
    fi
done < <(grep '^| \[' SUITES.md)
if [ -n "${FETCH:-}" ]; then exit 0; fi
echo "$count packages, $bad differ"
[ "$bad" -eq 0 ]
