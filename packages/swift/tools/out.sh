# Read by the scripts beside it: `out` is where one keeps what it makes for itself. That is OUT, which stays, or else a folder
# under TMPDIR that is gone when the script ends. Not /tmp: it has room for so many files only, and everybody's are there.
if [ -n "${OUT:-}" ]; then
    out=$OUT
    mkdir -p "$out"
else
    export TMPDIR=${TMPDIR:-$HOME/.cache/blinkrun/tmp}
    mkdir -p "$TMPDIR"
    out=$(mktemp -d "$TMPDIR/out.XXXXXX") || exit 2
    trap 'rm -rf "$out"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
fi
