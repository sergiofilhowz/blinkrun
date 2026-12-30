#!/usr/bin/env python3
"""peek.py [thread]: what every thread of the newest device does, from outside; with a name, makes that thread say its native stack
(it dies of it: shim/crash.c)."""
import ctypes, os, sys
mine = []
for p in os.listdir('/proc'):
    try:
        if p.isdigit() and os.readlink(f'/proc/{p}/exe').endswith('/app_process64') and ' /data/kova ' in open(f'/proc/{p}/mountinfo').read(): mine.append((int(open(f'/proc/{p}/stat').read().rsplit(')', 1)[1].split()[19]), p))
    except OSError: pass
if not mine: sys.exit('no device')
p = max(mine)[1]
for t in sorted(os.listdir(f'/proc/{p}/task'), key=int):
    b = f'/proc/{p}/task/{t}/'; n = open(b + 'comm').read().strip(); print(t, n, open(b + 'syscall').read().strip()[:80], open(b + 'wchan').read())
    if sys.argv[1:] == [n]: ctypes.CDLL(None).syscall(234, int(p), int(t), 11); break
