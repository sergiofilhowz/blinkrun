#!/bin/bash
# Writes what Chromium answers to the probes: tools/expect.sh messages → tools/probes/messages.expected
# A probe is a line of JavaScript, or the whole file when that is one function that gives a list.
# LOCALE and ZONE set the browser's locale and time zone.
D=$(cd "$(dirname "$0")" && pwd)
for name in "$@"; do
  python3 - "$D" "$name" <<'P' | "$D/../../../tools/oracle/oracle.sh" | python3 -c 'import json,sys
for l in sys.stdin:
    a = json.loads(l)
    if a["errors"] and "eval" not in a: sys.exit(str(a["errors"]))
    print("\n".join(json.dumps(x) for x in a["eval"]))' > "$D/probes/$name.expected"
import json, os, sys
d, name = sys.argv[1:]
source = open(f"{d}/probes/{name}.js", encoding="utf-8").read()
lines = source.splitlines()
js = open(f"{d}/probe.js", encoding="utf-8").read()
run = f"(() => {{ {js}\nreturn {json.dumps(lines)}.map(probe) }})()"
if source.rstrip().endswith("\n})()"): run = source
print(json.dumps({"html": "<p>", "origin": "http://localhost:5200", "locale": os.environ.get("LOCALE", "en-US"),
                  "timezone": os.environ.get("ZONE", "UTC"), "eval": run}))
P
done
