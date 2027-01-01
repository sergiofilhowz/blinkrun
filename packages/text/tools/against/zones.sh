#!/usr/bin/env bash
# Compares the zones that are in the program with the machine's, by what the tz database's own `zdump` reads in both: every change
# of every zone, its offset and its name, from 1800 to 2100. The machine may have another release of the database.
#
#   tools/against/zones.sh [folder, by default /usr/share/zoneinfo]
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
theirs=${1:-/usr/share/zoneinfo}
ours=$(mktemp -d)
trap 'rm -r "$ours"' EXIT
mkdir "$ours/zones"
kova run cmd/zones -- "$ours/zones"
cd "$ours/zones"
same=0 other=0
while read -r name; do
    name=${name#./}
    [ -f "$theirs/$name" ] || continue
    if cmp -s <(zdump -i -c 1800,2100 "$theirs/$name" | tail -n +3) <(zdump -i -c 1800,2100 "$PWD/$name" | tail -n +3); then same=$((same + 1)); else
        other=$((other + 1)); echo "$name differs"
    fi
done < <(find . -type f)
echo "$same zones are the same, $other differ"
