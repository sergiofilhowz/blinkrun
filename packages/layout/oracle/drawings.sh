#!/bin/bash
# drawings.sh page.html…: asks Chromium for the answers that `cmd/drawings` compares with, and writes `page.txt` beside
# each page.
set -euo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"
here="$(cd "$(dirname "$0")" && pwd)"
for page in "$@"; do
    page="$(realpath "$page")"
    python3 -I "$here/drawings.py" ask "$page" > "${page%.html}.job"
    (cd "$root" && bash tools/oracle/oracle.sh < "${page%.html}.job") | python3 -I "$here/drawings.py" write > "${page%.html}.txt"
    rm "${page%.html}.job"
done
