#!/usr/bin/env python3
"""Compares two lists of `tag x y width height`, one line for each element: rects.py <chromium> <ours> [tolerance in px]"""
import difflib, sys
a, b = ([l.split() for l in open(p) if len(l.split()) == 5] for p in sys.argv[1:3]); near = float(sys.argv[3]) if len(sys.argv) > 3 else .11
same, bad = 0, []
for kind, i, j, k, l in difflib.SequenceMatcher(None, [x[0] for x in a], [x[0] for x in b], autojunk=False).get_opcodes():
    if kind != 'equal': print(kind, 'chromium', [x[0] for x in a[i:j]][:12], 'ours', [x[0] for x in b[k:l]][:12]); continue
    for x, y in zip(a[i:j], b[k:l]):
        off = max(abs(float(p) - float(q)) for p, q in zip(x[1:], y[1:]))
        if off <= near: same += 1
        else: bad.append((x, y))
print(f'{same} equal, {len(bad)} differ')
for x, y in bad[:40]: print(*x, '|', *y[1:])
