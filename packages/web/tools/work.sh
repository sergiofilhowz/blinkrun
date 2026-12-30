#!/bin/bash
# Several people write `web`, which is one Kova module: a half-written file of one would break the build of all. So each works
# in a clone and brings home what builds.
#
#   packages/web/tools/work.sh start DIR     a clone in DIR, with .suites and fonts linked; work and commit there as usual
#   packages/web/tools/work.sh check         generate the bindings, then `kova check` (from within the clone)
#   packages/web/tools/work.sh land          take in what others landed, generate, check, and fast-forward the repository
#
# The generated files never conflict: they are written again.
set -euo pipefail
here=$(cd "$(dirname "$0")/../../.." && pwd)

prepare() {
    cd "$here"
    python3 tools/idl/generate.py
    cd packages/web
    # The development check formats what the generator wrote.
    kova check . || { echo "work.sh: the check failed"; exit 1; }
    # What is unused is an error there, and `tools/check.sh` looks at what is committed that way.
    kova check --release . || { echo "work.sh: the release check failed"; exit 1; }
}

case "${1:-}" in
start)
    dir=$2
    git clone --quiet "$here" "$dir"
    cd "$dir"
    git config user.name "$(git -C "$here" config user.name)"
    git config user.email "$(git -C "$here" config user.email)"
    git config merge.generated.driver true
    printf 'packages/web/src/idl_*.kova merge=generated\npackages/web/idl/MISSING.md merge=generated\n' > .git/info/attributes
    for shared in .suites fonts; do
        [ -e "$here/$shared" ] && ln -sfn "$(readlink -f "$here/$shared")" "$shared"
        echo "/$shared" >> .git/info/exclude
    done
    echo "ready: $dir"
    ;;
check)
    prepare
    ;;
land)
    cd "$here"
    home=$(git config remote.origin.url)
    branch=$(git -C "$home" symbolic-ref --short HEAD)
    [ -z "$(git status --porcelain -uno)" ] || { echo "work.sh: commit first"; exit 1; }
    for _ in 1 2 3 4 5; do
        git fetch --quiet origin "$branch"
        # Only commits that nobody else has seen are moved.
        git rebase --quiet FETCH_HEAD
        prepare
        cd "$here"
        if [ -n "$(git status --porcelain -uno)" ]; then
            git commit --quiet -am "web: bindings"
        fi
        git -C "$home" fetch --quiet "$here" HEAD
        if git -C "$home" merge --ff-only --quiet FETCH_HEAD; then
            git log --oneline -1
            exit 0
        fi
    done
    echo "work.sh: others were faster five times, or a file of web is changed in $home"
    exit 1
    ;;
*)
    sed -n '2,10p' "$0"
    exit 1
    ;;
esac
