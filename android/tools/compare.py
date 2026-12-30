#!/usr/bin/env python3
"""compare.py SUITE EMULATOR [-v]: the same tests here and on the emulator (tools/emulator.sh), one by one, and what each side cost."""
import json, re, sys
k = json.load(open(sys.argv[1] + '/results.json')); emu = sys.argv[2]; same = fewer = 0; other = []; T = [0.0] * 4; n = 0
for l in open(emu + '/classes.txt'):
    c, code, wall, cpu = l.split(); n += 1; t = None; e = {}
    for l in open(f'{emu}/{c}.txt', errors='replace').read().replace('\r', '').split('\n'):
        if l.startswith('INSTRUMENTATION_STATUS: test='): t = l.split('=', 1)[1]
        m = re.match(r'INSTRUMENTATION_STATUS_CODE: (-?\d+)$', l)
        if m and m[1] != '1': e[t] = {'0': 'pass', '-1': 'fail', '-2': 'fail'}.get(m[1], 'skipped')
    mine = k[c]['tests']
    for t in sorted(set(e) | set(mine)):
        a, b = e.get(t), mine.get(t)
        if a is None: fewer += 1
        elif a == b: same += 1
        else: other.append((c.split('.')[-1], t, a, b))
    for i, v in enumerate((float(wall), float(cpu), k[c]['wall'], k[c]['cpu'])): T[i] += v
print(f'{n} classes: {same} tests with the same result, {len(other)} with another, {fewer} the emulator had no time for')
for x in other: print('  %s.%s: emulator %s, here %s' % x)
print(f'emulator {T[0]:.0f} s, {T[1]:.0f} s cpu | here {T[2]:.0f} s, {T[3]:.0f} s cpu')
