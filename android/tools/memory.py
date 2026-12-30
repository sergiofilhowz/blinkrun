#!/usr/bin/env python3
"""memory.py [seconds]: what the devices running now really take: PSS (shared pages split between who shares them) and private memory."""
import os, sys, time
def devices():
    for p in os.listdir('/proc'):
        try:
            if p.isdigit() and os.readlink(f'/proc/{p}/exe').endswith('/app_process64') and ' /data/kova ' in open(f'/proc/{p}/mountinfo').read():
                yield p, {l.split(':')[0]: int(l.split()[1]) for l in open(f'/proc/{p}/smaps_rollup').read().split('\n')[1:] if l}
        except (OSError, ValueError, IndexError): pass
end = time.time() + float(sys.argv[1] if len(sys.argv) > 1 else 0); top = None; one = {}
while True:
    d = dict(devices())
    if d:
        t = {k: sum(x.get(k, 0) for x in d.values()) for k in ('Pss', 'Pss_Anon', 'Pss_File', 'Pss_Shmem', 'Rss')}
        if top is None or t['Pss'] > top[1]['Pss']: top = (len(d), t)
        for p, x in d.items(): one[p] = max(one.get(p, 0), x['Pss_Anon'] + x['Pss_Shmem'])
    if time.time() >= end: break
    time.sleep(0.5)
if not top: sys.exit('no device')
n, t = top; print(f"{n} devices at once: PSS {t['Pss']/1024:.0f} MB in all ({t['Pss']/1024/n:.0f} each): anonymous {t['Pss_Anon']/1024:.0f}, files {t['Pss_File']/1024:.0f}, shared {t['Pss_Shmem']/1024:.0f}; RSS added up {t['Rss']/1024:.0f}")
v = sorted(one.values()); print(f"{len(v)} devices seen, the peak of what is each one's own: median {v[len(v)//2]/1024:.0f} MB, largest {v[-1]/1024:.0f} MB")
