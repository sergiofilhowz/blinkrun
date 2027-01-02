#!/usr/bin/env bash
# Macros that a package brings: what they write, what they may not do, and that what they wrote is kept.
#
#   ios/tools/macros/test.sh [-v]
#
# IOS is the program (default: packages/ios/kova-out/release/ios). What it makes is in a folder of its own under TMPDIR
# (default: ~/.cache/blinkrun/tmp), never /tmp, and gone at the end. The last of them runs until it has had its minute.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ios=${IOS:-$here/../../../packages/ios/kova-out/release/ios}
export TMPDIR=${TMPDIR:-$HOME/.cache/blinkrun/tmp}
mkdir -p "$TMPDIR"
work=$(mktemp -d "$TMPDIR/macros.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
export BLINKRUN_NETWORK=off XDG_CACHE_HOME=$work/cache
bad=0
say() { echo "$1"; [ "${2:-}" = ok ] || bad=$((bad + 1)); }

run() { "$ios" test "$1" --unit --offline --output "$work/out" >"$work/said" 2>&1; }
kept() { find "$work/cache/blinkrun/ios/macros" -type f 2>/dev/null | wc -l; }

if run "$here"; then say "ok   what they write" ok; else say "BAD  what they write"; cat "$work/said"; fi
many=$(kept)
[ "$many" -gt 10 ] && say "ok   $many answers are kept" ok || say "BAD  only $many answers are kept"

run "$here"
[ "$(kept)" = "$many" ] && say "ok   the same again asks nobody" ok || say "BAD  the same again asks for $(($(kept) - many))"

# In another file, a line further down, only the macro that asks where it is hasn't been told yet: it is there twice.
cp -r "$here" "$work/one"
sed -i '1i // one more' "$work/one/Tests/WrittenTests/WrittenTests.swift"
run "$work/one"
[ "$(kept)" = $((many + 2)) ] && say "ok   in another place asks for what depends on it" ok || say "BAD  in another place asks for $(($(kept) - many)), not 2"

# A test alone, with a macro that doesn't go well, and what is said of it
ends() {
    printf 'import Written\nimport XCTest\nfinal class WrittenTests: XCTestCase { func testIt() { print(#tries("%s")) } }\n' "$1" >"$work/one/Tests/WrittenTests/WrittenTests.swift"
    if run "$work/one"; then say "BAD  $1: it went well"; elif grep -qF "$2" "$work/said"; then say "ok   $1" ok; else say "BAD  $1, for which was said:"; head -20 "$work/said"; fi
    [ "${3:-}" != -v ] || head -5 "$work/said"
}
printf 'import Written\nimport XCTest\nfinal class WrittenTests: XCTestCase { func testIt() { XCTAssertEqual(#tries("to write %s"), "refused") } }\n' "$work/wrote" >"$work/one/Tests/WrittenTests/WrittenTests.swift"
run "$work/one" && [ ! -e "$work/wrote" ] && say "ok   a file by its path isn't written" ok || say "BAD  a file by its path isn't refused"
ends "to say what is wrong" "WrittenTests.swift:3:62: that isn't how it is used" "$@"
ends "nothing" "wrote nothing" "$@"
ends "memory" "used all the memory there is for it" "$@"
ends "to end" "it had enough" "$@"
ends "time" "gave no answer within" "$@"
[ -z "$(find "$PWD" -maxdepth 1 -name blinkrun-macro-wrote; find "$here" "$work" -name blinkrun-macro-wrote)" ] || say "BAD  a macro wrote a file where it stands"
echo "macros: $bad wrong"
[ "$bad" = 0 ]
