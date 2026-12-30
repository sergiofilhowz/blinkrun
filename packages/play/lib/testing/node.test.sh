#!/bin/sh
# The Node shims against Node itself: the same scripts must print the same.
here=$(cd "$(dirname "$0")" && pwd); out=$(mktemp -d); status=0
export BLINKRUN_PACKAGES=${BLINKRUN_PACKAGES:-$(cd "$here/../../../../tools/project" 2>/dev/null && pwd)}
for case in "$here"/node/*.mjs; do
  name=$(basename "$case" .mjs)
  (cd "$here/node" && node --no-warnings "$case" > "$out/$name.node" 2>&1; timeout 60 "$here/shims.sh" "$case" > "$out/$name.shim" 2>&1)
  if diff "$out/$name.node" "$out/$name.shim" > "$out/$name.diff"; then echo "ok   $name ($(wc -l < "$out/$name.node") lines)"; else echo "FAIL $name: $out/$name.diff"; status=1; fi
done
exit $status
