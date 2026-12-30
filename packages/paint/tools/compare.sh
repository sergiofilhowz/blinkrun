#!/bin/bash
# Usage: tools/compare.sh [--dark] [--scale n] [--size WxH] [--full] <case.html or directory> ...
# Paints cases and compares them with Chromium's pictures, which are made when they are older than the case. A comment in a
# case may say how to take it: `<!-- shot {"width": 400, "height": 300, "scale": 2, "dark": true} -->`.
R=$(cd "$(dirname "$0")/../../.." && pwd); D=${PAINT_DIR:-/var/tmp/paintwork}; mkdir -p "$D"
python3 -I - "$D" "$R" "$@" <<'P' || exit 1
import sys, os, re, json, subprocess
D, R, args = sys.argv[1], sys.argv[2], sys.argv[3:]
base = {'width': 800, 'height': 600, 'scale': 1}
files = []; i = 0
while i < len(args):
    a = args[i]
    if a == '--dark': base['dark'] = True
    elif a == '--full': base['fullPage'] = True
    elif a == '--scale': i += 1; base['scale'] = float(args[i])
    elif a == '--size': i += 1; base['width'], base['height'] = map(int, args[i].split('x'))
    elif os.path.isdir(a):
        for root, _, names in sorted(os.walk(a)):
            files += [os.path.join(root, n) for n in sorted(names) if n.endswith(('.html', '.htm', '.xht')) and '-ref' not in n]
    else: files.append(a)
    i += 1
jobs = []; lines = []
for f in files:
    f = os.path.abspath(f)
    job = dict(base)
    m = re.search(r'<!-- shot (\{.*?\}) -->', open(f, errors='replace').read(4000))
    if m: job.update(json.loads(m[1]))
    flags = [n for n, k in (('dark', 'dark'), ('full', 'fullPage'), ('transparent', 'transparent')) if job.get(k)]
    tag = '-'.join([f"{job['width']}x{job['height']}", str(job['scale'])] + flags)
    out = os.path.join(D, 'cases', os.path.relpath(f, R if f.startswith(R) else '/')) + '.' + tag
    job.update(file=f, png=out + '.png')
    if not os.path.exists(job['png']) or os.path.getmtime(job['png']) < os.path.getmtime(f): jobs.append(job)
    lines.append('\t'.join([f, job['png'], out, str(job['width']), str(job['height']), str(job['scale']), ','.join(flags)]))
open(os.path.join(D, 'jobs.txt'), 'w').write('\n'.join(lines) + '\n')
if jobs: subprocess.run([os.path.join(R, 'packages/paint/tools/chromium.sh')], input='\n'.join(map(json.dumps, jobs)), text=True, check=True)
P
cd "$R/packages/paint" && { (ulimit -v 6291456; kova build ${KOVA_FLAGS} cmd/compare 2>&1) | grep -A8 "error\[" && exit 1; }
cd "$R" && exec systemd-run --user --scope -q -p MemoryMax=4G "$R/packages/paint/kova-out/${KOVA_BUILD:-dev}/compare" --root "$R/.suites/wpt" --fonts "$R/fonts" "$D/jobs.txt" | sed "s#^$R/packages/paint/##"
