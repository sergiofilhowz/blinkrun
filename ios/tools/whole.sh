#!/usr/bin/env bash
# Checks the whole of `blinkrun ios`, all parts at the same time, and prints one line for each.
#
#   ios/tools/whole.sh [--suites] [--since COMMIT] [--note NAME] [part...]
#
#   embedded   packages/ios/library.c has every file of ios/lib and ios/modules
#   types      the types of every line of our modules, and what each gives on to who imports it alone (exports.txt)
#   example    the types of ios/example, and its tests, each that is announced being in what is reported; and those of ios/bound
#   said       what tests that fail are told with, beside Apple's words (ios/tools/said)
#   programs, c, refused, offline     the scripts of these names in packages/swift/tools, and deep.py with the third
#   macros     what macros of a package write, and what they may not do (ios/tools/macros)
#   cases      what Foundation and Regex answer beside Apple's: the test.sh of both in ios/lib
#   tests      `kova check --release` and `kova test` of ios, swift and what else changed since COMMIT
#              (default: origin/ios-stage-1)
#   suites     the packages of SUITES.md: only when it is named, or with --suites
#   nio        programs that use swift-nio, of the packages that suites has: with it
#   apps       other people's apps (ios/tools/apps.sh): only when it is named, and only with LONGE, where they are shut in
#
# What each part wrote is in kova-out/whole/<part>.log. With --note, when all is well, the last line says how the tests of the
# example do beside those of the last time it was given, in processor time, memory and the program's size: both programs run
# the same tests at the same moment, three times each, so that whatever else the machine does weighs on both; and once more in
# one process after the other, for the memory. That
# goes to ios/tools/SPEED.md under NAME.
#
# What it and all that it starts make for themselves is in a folder of its own under TMPDIR (default: ~/.cache/blinkrun/tmp), which
# is gone when it ends or is stopped.
#
# LONGE=<command> runs parts elsewhere: `longe --on vps|vps2 [--with PATH] [--get PATH] -- COMMAND…` has to run COMMAND in a
# copy of this worktree. Programs that talk to each other stay here, as the address of a machine belongs to what they write.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
root=$PWD
out=$root/kova-out/whole
parts=() suites= since=origin/ios-stage-1 note= there=
while [ $# -gt 0 ]; do case $1 in
    --suites) suites=1; shift ;;
    --since) since=$2; shift 2 ;;
    --note) note=$2; shift 2 ;;
    --there) there=1; shift ;;
    -h|--help) sed -n '2,/^set /s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) parts+=("$1"); shift ;;
esac; done
if [ ${#parts[@]} -eq 0 ]; then parts=(embedded types example said macros programs c refused offline cases tests ${suites:+suites nio}); fi
[ -n "$there" ] || rm -rf "$out"
mkdir -p "$out"

# The first of the folders that are written to which has no room left; nothing else says it as plainly, and then every part fails
# in words of its own.
full() {
    local where free files all
    for where in "$TMPDIR" "$out" /tmp; do
        read -r free files all < <(df --output=avail,iavail,itotal "$where" 2>/dev/null | tail -1)
        if [ "${free:-0}" -lt 20000 ] || { [ "${all:-0}" -gt 0 ] && [ "$files" -lt 200 ]; }; then
            echo "$where"
            return 0
        fi
    done
    return 1
}
export TMPDIR=${TMPDIR:-$HOME/.cache/blinkrun/tmp}
mkdir -p "$TMPDIR"
if where=$(full); then echo "BAD room      no room for files in $where: nothing was run"; exit 1; fi
# There, where a worktree has a TMPDIR of its own and does one thing at a time, a round that is stopped has no time to clean up.
[ -z "$there" ] || rm -rf "${TMPDIR:?}"/*
TMPDIR=$(mktemp -d "$TMPDIR/whole.XXXXXX") || exit 1
# Ends what this started and is still there: first those that would start more.
below() { local one; for one in $(pgrep -P "$1"); do echo "$one"; below "$one"; done; }
# shellcheck disable=SC2046
stop() { kill $(below $$) 2>/dev/null; wait; }
trap 'rm -rf "$TMPDIR"' EXIT
trap 'stop; exit 130' INT
trap 'stop; exit 143' TERM HUP
swift=$root/packages/swift/kova-out/release
ios=$root/packages/ios/kova-out/release/ios

# The programs are built once, for whichever parts of this machine want them.
build() { (cd "packages/$1" && for one in "${@:2}"; do kova build --release "cmd/$one" || exit 1; done) >"$out/build-$1.log" 2>&1; }
wants() { [[ " ${parts[*]} " =~ \ ($1)\  ]]; }

# Each test that a round announces has to be in all that it reports. One that gets lost is missed by nobody else: two bundles with a
# class and a test of the same names once made 17 of 19.
counted() {
    python3 - "$1" "$2" <<'END'
import json, re, sys
log, folder = sys.argv[1:]
said = open(log, errors='replace').read()
announced = re.search(r'^Running (\d+) tests? ', said, re.M)
if not announced:
    sys.exit(f'{log}: no round was announced')
announced = int(announced.group(1))
found = {'in its last lines': sum(int(n) for n in re.findall(r'^  (\d+) (?:passed|skipped|failed)\b', said, re.M)),
         'in results.json': len(json.load(open(f'{folder}/results.json'))),
         'in junit.xml': len(re.findall(r'<testcase\b', open(f'{folder}/junit.xml', errors='replace').read()))}
# A class may make more of them as it starts (SQLite.swift has two that do). Then all three know of those.
lost = [f'{n} {where}' for where, n in found.items() if n != max(announced, *found.values())]
if lost:
    sys.exit(f'LOST: {log} announced {announced} tests, and there are {", ".join(lost)}')
END
}

part() {
    case $1 in
    embedded)
        cp packages/ios/library.c "$out/library.c"
        python3 packages/ios/tools/embed.py
        cmp "$out/library.c" packages/ios/library.c ;;
    types) "$swift/check" --lib=ios/lib --lib=ios/modules && SWIFT=$swift ios/tools/exports.py ;;
    example)
        # What no test calls is never made, so that its types are looked at by themselves.
        "$ios" check ios/example >"$out/example-types.log" 2>&1 || { tail -30 "$out/example-types.log"; return 1; }
        { "$ios" check ios/bound && BLINKRUN_NETWORK=off "$ios" test ios/bound --offline --output "$out/bound"; } >"$out/bound.log" 2>&1 || { tail -30 "$out/bound.log"; return 1; }
        BLINKRUN_NETWORK=off "$ios" test ios/example --offline -j "${JOBS:-8}" --output "$out/example"
        local code=$?
        counted "$out/example.log" "$out/example" && return $code ;;
    said) python3 ios/tools/said/said.py --ios "$ios" ;;
    macros) IOS=$ios ios/tools/macros/test.sh ;;
    programs)
        SWIFT=$swift/swift JOBS=${JOBS:-4} packages/swift/tools/programs.sh && return 0
        # Some measure time, which a busy machine has less of: what differs is run again by itself, and it is told.
        local again
        again=$(sed -n 's/^=== //p' "$out/programs.log")
        [ "$(wc -w <<<"$again")" -le 5 ] || return 1
        for _ in 1 2 3; do
            sleep 2
            # shellcheck disable=SC2086
            SWIFT=$swift/swift JOBS=1 packages/swift/tools/programs.sh $again && echo "0 differ, but not at once: "$again && return 0
        done
        return 1 ;;
    c) CC=$swift/cc packages/swift/tools/programs-c.sh ;;
    refused) IN=$swift packages/swift/tools/refused.sh && IN=$swift packages/swift/tools/deep.py ;;
    offline) SWIFT=$swift/swift CC=$swift/cc packages/swift/tools/offline.sh ;;
    cases)
        local code=0
        for one in Foundation Regex; do
            echo "== $one"
            SWIFT=$swift/swift OUT=$out/cases-$one "ios/lib/$one/test.sh" || code=1
        done
        return $code ;;
    tests) for one in $PACKAGES; do
            echo "== $one"
            (cd "packages/$one" && kova check --release . && kova test .) || return 1
        done ;;
    suites) BLINKRUN_NETWORK=off IOS=$ios JOBS=${JOBS:-4} OUT=$out/suites packages/swift/tools/suites.sh
        local code=$? one
        for one in "$out"/suites/*.log; do counted "$one" "${one%.log}" || code=1; done
        return $code ;;
    nio)
        local from=$TMPDIR/nio have=${SUITES:-$HOME/.cache/blinkrun/ios/suites} one
        mkdir -p "$from"
        for one in swift-nio swift-atomics swift-collections; do ln -s "$(ls -d "$have/$one"-[0-9]* | sort -V | tail -1)" "$from/$one"; done
        BLINKRUN_IOS_PACKAGES=$from SWIFT=$swift/swift packages/swift/tools/nio.sh ;;
    apps) BLINKRUN_NETWORK=off IOS=$ios OUT=$out/apps JOBS=${JOBS:-4} ios/tools/apps.sh
        local code=$?
        rm -rf "$out"/apps/*.out
        return $code ;;
    speed) speed ;;
    *) echo "there is no part $1"; return 2 ;;
    esac
}

# The last program and this one over the tests that the last one had. What is here is the last one from now on.
speed() {
    local last=$root/kova-out/last who i one
    local pids=()
    if [ ! -x "$last/ios" ]; then
        mkdir -p "$last"
        cp "$ios" "$last/ios"
        cp -r ios/example "$last/example"
    fi
    for i in 1 2 3; do for who in last now; do
        one=$ios
        [ $who = last ] && one=$last/ios
        # The program itself says minutes where there are some; what the shell counts is exact.
        (TIMEFORMAT='%U %S'; time BLINKRUN_NETWORK=off "$one" test "$last/example" --offline -j 4 --output "$out/speed/$who-$i" >"$out/speed-$who-$i.log" 2>&1) 2>"$out/speed-$who-$i.time" &
        pids+=($!)
    done; done
    # Of several processes the most that one has goes up and down by a third, by which tests met in it. Of one alone it stays within 1 %.
    for who in last now; do
        one=$ios
        [ $who = last ] && one=$last/ios
        BLINKRUN_NETWORK=off "$one" test "$last/example" --offline -j 1 --output "$out/speed/$who-alone" >"$out/alone-$who.log" 2>&1 &
        pids+=($!)
    done
    for one in "${pids[@]}"; do wait "$one"; done
    # The least of three is the one that others disturbed least.
    processor() { awk 'NF == 2 {n = $1 + $2; if (!least || n < least) least = n} END{printf "%.1f", least}' "$out/speed-$1"-*.time; }
    memory() { sed -n 's/.*of processor, \([0-9]*\) MB at most.*/\1/p' "$out/alone-$1.log"; }
    # How long every line of two projects takes to check, and what an app has of memory that nobody touches: the one that speed.sh has.
    # Checking takes a quarter of a second, so it takes many runs until the least of them is the same each time.
    env -u BLINKRUN_NETWORK python3 ios/tools/speed.py check --runs 15 --ios "$ios" --against "$last/ios" --json "$out/check.json" >"$out/rest.log" 2>&1
    env -u BLINKRUN_NETWORK python3 ios/tools/speed.py idle --runs 3 --ios "$ios" --against "$last/ios" --json "$out/idle.json" >>"$out/rest.log" 2>&1
    rest() { python3 -c 'import json, sys; print("%.3f" % min(json.load(open(sys.argv[1]))[sys.argv[2]][int(sys.argv[3])][sys.argv[4]]))' "$out/$1.json" "$@"; }
    awk -v p="$(processor last)" -v q="$(processor now)" -v m="$(memory last)" -v n="$(memory now)" -v s="$(stat -c %s "$last/ios")" -v t="$(stat -c %s "$ios")" \
        -v c="$(rest check 1 'processor s')" -v d="$(rest check 0 'processor s')" -v r="$(rest idle 1 'memory MB')" -v i="$(rest idle 0 'memory MB')" '
        function by(new, old) { return old > 0 ? (new/old-1)*100 : 0 }
        BEGIN {
            printf "%+.1f %% processor (%s s), %+.1f %% memory (%s MB), %+.1f %% size (%.1f MB), %+.1f %% check (%s s), %+.1f %% at rest (%.0f MB)", by(q, p), q, by(n, m), n, by(t, s), t/1e6, by(d, c), d, by(i, r), i
            print (q > p*1.05 || n > m*1.05 || t > s*1.05 || d > c*1.05 || i > r*1.05) ? " GROWN" : ""
        }'
    rm -rf "$last/example" "$out/speed"
    cp "$ios" "$last/ios"
    cp -r ios/example "$last/example"
}

# What a part says of itself, out of what it wrote.
words() {
    local log=$out/$1.log
    case $1 in
    embedded) grep ' files$' "$log" ;;
    types) grep -oE '^[0-9]+ files, .* problems|^[0-9]+ modules, .* lacking' "$log" | paste -sd ';' | sed 's/;/; /g' ;;
    example) grep -E '^  [0-9]+ (passed|failed|skipped|not ready)|of processor' "$log" | sed 's/^ *//' | paste -sd ';' | sed 's/;/; /g' ;;
    tests) awk '/^== /{name=$2} /^[0-9]+ tests: /{printf "%s%s %d of %d", comma, name, $3, $1; comma=", "}' "$log" ;;
    offline|macros) tail -1 "$log" ;;
    cases) awk '/^== /{name=$2} / that shouldn/{printf "%s%s %d lines, %d differ", comma, name, $1, $3; comma="; "}' "$log" ;;
    suites) grep 'packages, .* differ$' "$log" ;;
    # The first count is of all of them, those after it of what was run again.
    programs) { grep -m1 ' differ$' "$log"; sed -n 's/^0 differ, but/but/p' "$log"; } | paste -sd ' ' ;;
    speed) tail -1 "$log" ;;
    apps) awk -F ' *[|] *' '/^[|] \[/{n++; if ($4 ~ /^[0-9]+$/) p += $4; else q++; if ($5 == "yes") s++; if (split($6, t, " of ") == 2) {x += t[1]; y += t[2]}}
        END{printf "%d apps, %d not read, %d problems, %d first screens, %d of %d tests\n", n, q, p, s, x, y}' "$log" ;;
    *) grep ' differ$' "$log" ;;
    esac
}

run() {
    local from=$EPOCHREALTIME state=ok to
    part "$1" >"$out/$1.log" 2>&1 </dev/null || state=BAD
    to=$EPOCHREALTIME
    printf '%-3s %-9s %6.1f s  %s\n' "$state" "$1" "$(((${to/[.,]/} - ${from/[.,]/}) / 100000))e-1" "$(words "$1" | tail -1)"
    [ $state = ok ] && return 0
    wrong "$1" | head -12 | sed 's/^/      /'
    return 1
}

# The names of what went wrong in a part, or how it ended.
wrong() {
    case $1 in
    types) grep -m8 -E '^[^ ]*:[0-9]*:[0-9]*: | lacks: ' "$out/$1.log" ;;
    example) sed -n '/ failed, by reason:/,$p; / not ready/p; /LOST/p' "$out/$1.log" ;;
    macros) grep '^BAD' "$out/$1.log" ;;
    said|programs|c|refused|nio) grep '^===' "$out/$1.log" ;;
    suites) grep -E 'is written down|LOST' "$out/$1.log" ;;
    cases) grep -E -A1 '[1-9][0-9]* of them not|ended with' "$out/$1.log" | grep -v '^--' ;;
    tests) grep -A1 -E '^FAIL|error\[' "$out/$1.log" ;;
    esac | grep . || tail -5 "$out/$1.log"
}

# All parts of this machine; the first lines are theirs, as each ends.
local_parts() {
    local one bad=0 pids=()
    if wants 'types|programs|c|refused|offline|cases|nio'; then build swift swift cc check & pids+=($!); fi
    if wants 'example|said|macros|suites|apps|speed'; then build ios ios & pids+=($!); fi
    for one in "${pids[@]+"${pids[@]}"}"; do wait "$one" || { echo "BAD build     see kova-out/whole/build-*.log"; grep -h -m5 'error' "$out"/build-*.log; return 1; }; done
    pids=()
    for one in "${parts[@]}"; do run "$one" & pids+=($!); done
    for one in "${pids[@]}"; do wait "$one" || bad=1; done
    return $bad
}

if [ -z "${PACKAGES:-}" ]; then
    PACKAGES=$({ echo ios; echo swift; git diff --name-only "$since" -- packages | cut -d/ -f2; } | sort -u | while read -r one; do [ -f "packages/$one/kova.toml" ] && echo "$one"; done | paste -sd ' ')
fi
export PACKAGES

bad=0
if [ -z "${LONGE:-}" ] || [ -n "$there" ]; then
    local_parts || bad=1
else
    all=("${parts[@]}")
    of() { local one; for one in "${all[@]}"; do [[ " $1 " == *" $one "* ]] && printf '%s ' "$one"; done; }
    away() {
        local on=$1 with=() one; shift
        [ $# -gt 0 ] || return 0
        if [[ " $* " =~ \ (suites|nio)\  ]]; then
            # There is no network there: what is missing is fetched here.
            FETCH=1 packages/swift/tools/suites.sh >"$out/fetch.log" 2>&1 || { echo "BAD fetch     see kova-out/whole/fetch.log"; return 1; }
            while read -r one; do with+=(--with "$one"); done <"$out/fetch.log"
            [ -d ~/.cache/blinkrun/ios/packages ] && with+=(--with ~/.cache/blinkrun/ios/packages)
        fi
        if [[ " $* " == *" apps "* ]]; then
            build ios ios || { echo "BAD build     see kova-out/whole/build-ios.log"; return 1; }
            FETCH=1 OUT=$TMPDIR/apps ios/tools/apps.sh >"$out/fetch-apps.log" 2>&1 || { echo "BAD fetch     see kova-out/whole/fetch-apps.log"; return 1; }
            with+=(--with "${APPS:-$HOME/.cache/blinkrun/ios/apps}" --with ~/.cache/blinkrun/ios/packages)
        fi
        for _ in 1 2; do
            LC_ALL=C "$LONGE" --on "$on" --limit 900 "${with[@]+"${with[@]}"}" --get kova-out/whole -- bash -c "rm -rf kova-out/whole; exec env PACKAGES='$PACKAGES' ios/tools/whole.sh --there $*" 2>"$out/$on.err" | tee "$out/$on.lines"
            [ "${PIPESTATUS[0]}" -eq 0 ] && return 0
            # Packages come and go in the cache while it is sent there.
            grep -q "vanished" "$out/$on.err" && [ ! -s "$out/$on.lines" ] || break
        done
        grep -q BAD "$out/$on.lines" || { echo "BAD $on       what it was to do isn't done: $*"; tail -5 "$out/$on.err"; }
        return 1
    }
    pids=()
    # Tests of the packages read fonts/ (docs/SUITES.md), which git doesn't know and so isn't there: many pass without having looked.
    # shellcheck disable=SC2046
    { away vps $(of 'example said macros suites nio apps') & pids+=($!); away vps2 $(of 'types c refused cases') & pids+=($!); }
    # shellcheck disable=SC2207
    parts=($(of 'embedded programs offline tests'))
    # The tests want some of this machine, too.
    wants tests && export JOBS=${JOBS:-3}
    if [ ${#parts[@]} -gt 0 ]; then local_parts || bad=1; fi
    for one in "${pids[@]}"; do wait "$one" || bad=1; done
    parts=("${all[@]}")
fi

if [ -n "$note" ] && [ $bad -eq 0 ]; then
    parts=(speed)
    if [ -n "${LONGE:-}" ]; then away vps speed; else local_parts; fi || exit 1
    table=ios/tools/SPEED.md
    [ -f $table ] || cat >$table <<'END'
# Time, memory and size, join by join

Written by `ios/tools/whole.sh --note`. Tests, time and memory are those of `ios/example`; what comes after them is measured against
the program of the line above, both over the same tests at the same moment. Seconds of two lines don't compare: the machine does other work too.
The memory against the line above is that of one process that runs all tests: of several it goes up and down by a third by itself.
Check is the processor's time for every line of two projects, and at rest what an app has of memory that nobody touches (`speed.sh check idle`).

| Date | What came in | Tests | Time | Memory of a process | Program | Check | At rest | Against the line above |
|---|---|---:|---:|---:|---:|---:|---:|---|
END
    awk -v date="$(date +%F\ %H:%M)" -v note="$note" -v size="$(stat -c %s "$out/../last/ios" 2>/dev/null)" -v than="$(words speed)" '
        / passed \(/ {tests = $1; time = $3; gsub(/[()]/, "", time)}
        /of processor/ {memory = $4 " MB"}
        function of(name,   at) {at = match(than, name " \\([^)]*\\)") ? substr(than, RSTART + length(name) + 2, RLENGTH - length(name) - 3) : ""; return at}
        END {size = of("size"); check = of("check"); rest = of("at rest")
            gsub(/ \([^)]*\)/, "", than); print "| " date " | " note " | " tests " | " time " | " memory " | " size " | " check " | " rest " | " than " |"}' "$out/example.log" >>$table
    tail -1 $table
fi
if [ $bad -ne 0 ]; then
    if where=$(full); then
        echo "BAD room      no room for files in $where: what is bad above may be so by that alone"
    elif line=$(grep -hm1 -iE 'no space left on device|the disk is full' "$out"/*.log); then
        echo "BAD room      no room for files while it ran, and there is some now: ${line:0:200}"
    fi
fi
exit $bad
