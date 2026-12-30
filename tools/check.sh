#!/bin/bash
# Checks what is committed, not the working tree: exports a commit and runs `kova check --release` on each package, some at a
# time. Tests too with --test.
#   tools/check.sh [--test] [commit] [package…]
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); test=0
[ "${1:-}" = --test ] && { test=1; shift; }
commit=${1:-HEAD}; shift || true
dir=$(mktemp -d "${TMPDIR:-/var/tmp}/blinkrun-check.XXXXXX"); trap 'rm -rf "$dir"' EXIT
git -C "$root" archive "$commit" | tar x -C "$dir"
for shared in .suites fonts; do ln -s "$(readlink -f "$root/$shared")" "$dir/$shared"; done
names=("$@"); [ ${#names[@]} = 0 ] && names=($(cd "$dir/packages" && ls -d */ | tr -d /))
one() {
    cd "$1/packages/$2" || exit 1
    out=$(kova check --release . 2>&1) || { printf '%-8s FAILS: %s\n%s\n' "$2" "$(tail -1 <<<"$out")" "$(command grep -m3 'error\[' <<<"$out" | cut -c1-200)"; exit 1; }
    [ "$3" = 1 ] && { out=$(kova test . 2>&1) || { printf '%-8s TESTS FAIL\n%s\n' "$2" "$(tail -4 <<<"$out")"; exit 1; }; }
    printf '%-8s ok %s\n' "$2" "$([ "$3" = 1 ] && tail -1 <<<"$out")"
}
export -f one
echo "$(git -C "$root" log -1 --format='%h %s' "$commit")"
printf '%s\n' "${names[@]}" | xargs -P 4 -I{} bash -c "one $dir {} $test"
