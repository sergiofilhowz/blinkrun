#!/bin/bash
# Runs scripts of tools/compare in Chromium and here, and shows the lines that differ: tools/compare.sh dates pt-BR
# America/Sao_Paulo. The scripts write with `print`. Without a name it runs them all.
D=$(cd "$(dirname "$0")" && pwd)
name=${1:-all} locale=${2:-en-US} zone=${3:-UTC}
(cd "$D/.." && kova build --release cmd/run > /dev/null 2>&1) || { echo "cmd/run doesn't build" >&2; exit 1; }
t=$(mktemp -d "${TMPDIR:-/var/tmp}/compare.XXXXXX"); trap 'rm -rf "$t"' EXIT
if [ "$name" = all ]; then files=("$D"/compare/*.js); else files=("$D/compare/$name.js"); fi
for file in "${files[@]}"; do
    python3 -I - "$file" "$locale" "$zone" <<'P' | "$D/../../../tools/oracle/oracle.sh" | python3 -I -c 'import json,sys
print("\n".join(json.loads(sys.stdin.readline())["eval"]))' > "$t/chromium"
import json, sys
script = open(sys.argv[1], encoding="utf-8").read()
run = "const out = []; const print = (x) => out.push(String(x)); try {" + script + "\n} catch (e) { print('threw ' + e) } out"
print(json.dumps({"html": "<p>", "origin": "http://localhost:5200", "locale": sys.argv[2], "timezone": sys.argv[3], "eval": run}))
P
    # A script's own value comes last: an empty line.
    "$D/../kova-out/release/run" --locale="$locale" --zone="$zone" "$file" | sed '$ { /^$/d }' > "$t/ours"
    echo "$(basename "$file" .js): $(diff "$t/chromium" "$t/ours" | grep -c '^<') of $(wc -l < "$t/chromium") lines differ"
    diff "$t/chromium" "$t/ours" | cut -c1-240 | head -40
done
