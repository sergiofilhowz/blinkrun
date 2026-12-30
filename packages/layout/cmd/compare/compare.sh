#!/bin/bash
# Usage: compare.sh <dumps> <results> [options of compare] < paths of pages
# Compares every page and goes on after one that stops the program (`stop`). Writes a line per page to <results> and
# prints how many are right by folder.
R=${BLINKRUN:-$(cd "$(dirname "$0")/../../../.." && pwd)}; dumps=$(realpath "$1"); results=$2; shift 2
list=$(mktemp); while read -r p; do [ -f "$dumps/$p.dump" ] && echo "$dumps/$p.dump"; done > "$list"
total=$(wc -l < "$list"); at=0; : > "$results"
cd "$R" || exit 1
ulimit -v 4000000; ulimit -c 0
while [ "$at" -lt "$total" ]; do
  timeout 600 "${COMPARE:-packages/layout/kova-out/dev/compare}" --from "$at" "$@" --list "$list" >> "$results" 2> "$list.err"
  at=$(grep -c -E '^(ok|bad|skip|stop) ' "$results")
  if [ "$at" -lt "$total" ]; then
    echo "stop $(sed -n "$((at + 1))p" "$list") $(head -c 200 "$list.err" | head -1)" >> "$results"
    at=$((at + 1))
  fi
done
rm -f "$list" "$list.err"
sed -E "s#$dumps/##" "$results" | awk '$1 ~ /^(ok|bad|stop)$/ { path = $1 == "bad" ? $3 : $2; split(path, p, "/"); f = p[1] == "css" ? p[2] : p[1]; n[f]++; if ($1 == "ok") ok[f]++; if ($1 == "stop") st[f]++ }
  END { for (f in n) printf "%-14s %5d of %5d  %5.1f%%  (%d stops)\n", f, ok[f], n[f], 100 * ok[f] / n[f], st[f] }' | sort
