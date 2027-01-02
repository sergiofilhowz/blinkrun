#!/usr/bin/env bash
# Runs the tests of four packages that compare pictures with Apple's, and counts how far each picture is off.
#
# A test fails as soon as one pixel of one of its pictures does, so how many pass says little. "Off" is the share of a picture's
# pixels in which red, green or blue differs by more than 25 of 255, both pictures on white and in sRGB (ios/tools/pictures.py).
# Only the pictures that a test refused are measured: those that it took are within what that test allows, and aren't counted.
# Letters can't be equal: our font isn't San Francisco unless one gives it with --system-font. So wherever there are words, some of
# a picture is always off, and what is under 1% is mostly that.
#
#   ios/tools/pictures.sh [name...]   IOS=<binary>, by default the one that packages/ios builds for release;
#                                     SUITES=<folder>, where the packages are fetched to, as tools/suites.sh has it;
#                                     OUT=<folder>, for our pictures, what was said and <name>.sizes, by default kova-out/pictures;
#                                     JOBS=<how many processes at once>, by default 4; LIMIT=<seconds for a package>;
#                                     MEASURE=1 only measures what is in OUT
#   LONGE=<command> runs the tests elsewhere, as ios/tools/whole.sh has it; they are measured here, which needs Python's Pillow.
#
# Each row is compared with the one in packages/swift/SUITES.md. A picture that a package doesn't bring is written by the tests the
# first time and then agrees with itself: what isn't in the package's repository is deleted before they run.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
there=
[ "${1:-}" != --there ] || { there=1; shift; }
from=${SUITES:-$HOME/.cache/blinkrun/ios/suites}
out=${OUT:-kova-out/pictures}
ios=${IOS:-packages/ios/kova-out/release/ios}
export TMPDIR=${TMPDIR:-$HOME/.cache/blinkrun/tmp}
mkdir -p "$from" "$out" "$TMPDIR"

# name | repository | version | project | the phone that its pictures were taken on, as far as it is one | their folder
suites='
lottie-ios | airbnb/lottie-ios | 4.6.1 | Lottie.xcodeproj | 375x667@2 | Tests/__Snapshots__
Charts | ChartsOrg/Charts | 5.1.0 | Charts.xcodeproj | 390x844@3 | Tests/ChartsTests/__Snapshots__AppleSilicon__
swift-markdown-ui | gonzalezreal/swift-markdown-ui | 2.4.1 | Package.swift | 375x667@2 | Tests/MarkdownUITests/__Snapshots__
swift-snapshot-testing | pointfreeco/swift-snapshot-testing | 1.19.7 | Package.swift | 402x874@3 | Tests/SnapshotTestingTests/__Snapshots__
'
# each <command> [name...]: runs it with the fields of every package that is asked for
each() {
    local what=$1 name repository version project phone pictures
    shift
    while IFS='|' read -r name repository version project phone pictures; do
        name=${name// /}
        if [ -z "$name" ] || { [ $# -gt 0 ] && [[ " $* " != *" $name "* ]]; }; then continue; fi
        "$what" "$name" "${repository// /}" "${version// /}" "${project// /}" "${phone// /}" "${pictures// /}" </dev/null || return 1
    done <<<"$suites"
}

with=()
fetch() {
    local folder=$from/$1-$3
    if [ ! -d "$folder" ]; then
        git clone -q -c advice.detachedHead=false --depth 1 --branch "$3" "https://github.com/$2.git" "$folder" || return 1
    fi
    git -C "$folder" ls-files -z -- '*__Snapshots__*' | tr '\0' '\n' | LC_ALL=C sort >"$out/$1.kept"
    with+=(--with "$folder")
}
run() {
    local folder=$from/$1-$3 kept=$PWD/$out/$1.kept
    (cd "$folder" && find . -path '*__Snapshots__*' -type f | sed 's|^\./||' | LC_ALL=C sort | LC_ALL=C comm -13 "$kept" - | tr '\n' '\0' | xargs -0 -r rm -f)
    rm -rf "${out:?}/$1.pictures"
    BLINKRUN_PHONE=$5 BLINKRUN_NETWORK=off timeout -k 5 "${LIMIT:-1500}" "$ios" test "$folder/$4" -e SNAPSHOT_ARTIFACTS="$PWD/$out/$1.pictures" \
        --offline --unit -j "${JOBS:-4}" --timeout 600 --output "$out/$1.out" >"$out/$1.log" 2>&1 </dev/null
    echo "$1: $(tail -2 "$out/$1.log" | head -1)" >&2
}
bad=0
measure() {
    local passed failed sizes now kept
    passed=$(sed -n 's/^  \([0-9]*\) passed (.*/\1/p' "$out/$1.log" 2>/dev/null | tail -1)
    failed=$(sed -n 's/^  \([0-9]*\) failed, by reason:/\1/p' "$out/$1.log" 2>/dev/null | tail -1)
    if [ -z "$passed$failed" ]; then echo "$1: no test was run ($out/$1.log)"; bad=1; return 0; fi
    sizes=$(python3 -I ios/tools/pictures.py "$out/$1.pictures" "$from/$1-$3/$6" "$out/$1.sizes") || { bad=1; return 0; }
    now="| $1 | $3 | ${passed:-0} | ${failed:-0} | $sizes |"
    kept=$(grep -F "| $1 | " packages/swift/SUITES.md)
    echo "$now"
    if [ "$now" != "$kept" ]; then bad=1; echo "    ${kept:-nothing} is written down ($out/$1.sizes)"; fi
}

if [ -n "$there" ]; then
    (cd packages/ios && python3 tools/embed.py >/dev/null && kova build --release >/dev/null 2>"$OLDPWD/$out/build.log") || { cat "$out/build.log" >&2; exit 1; }
    each run "$@"
    exit
fi
if [ -z "${MEASURE:-}" ]; then
    each fetch "$@" || exit 1
    if [ ${#with[@]} -eq 0 ]; then echo "pictures.sh: there is no package of that name" >&2; exit 2; fi
    if [ -n "${LONGE:-}" ]; then
        "$LONGE" --on vps --limit 5000 "${with[@]}" --with "$HOME/.cache/blinkrun/ios/packages" --with "$PWD/$out" --get "$out" -- env OUT="$out" JOBS="${JOBS:-4}" ios/tools/pictures.sh --there "$@" || exit 1
    else each run "$@"; fi
fi
each measure "$@"
exit $bad
