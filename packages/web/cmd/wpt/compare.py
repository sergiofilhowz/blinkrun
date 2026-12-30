#!/usr/bin/env python3
"""Usage: cmd/wpt/compare.py OURS.tsv CHROMIUM.tsv [-v] [-m]

How many of the subtests that Chromium passes pass here, by folder. -v names the others, -m with their messages.
"""
import collections, os, sys


def read(name):
    out = {}
    for line in open(name, errors='replace'):
        part = line.rstrip('\n').split('\t')
        if part[0] == 'killed':
            print('killed by', part[1])
            out[part[1], ''] = ('killed', '')
        if part[0] == 'never':
            out[part[1], ''] = ('never', '')
        elif len(part) > 2:
            out[part[1], part[2]] = (part[0], part[3] if len(part) > 3 else '')
    return out


files = [a for a in sys.argv[1:] if not a.startswith('-')]
ours, theirs = read(files[0]), read(files[1])
wanted, good, missed = collections.Counter(), collections.Counter(), collections.defaultdict(list)
for (file, name), (status, _) in theirs.items():
    if status != '0':
        continue
    folder = os.path.dirname(file)
    wanted[folder] += 1
    mine = ours.get((file, name)) or ours.get((file, '')) or ('missing', '')
    if mine[0] == '0':
        good[folder] += 1
    else:
        missed[file].append((name, *mine))
if '-v' in sys.argv or '-m' in sys.argv:
    for file, those in missed.items():
        print(f'{file}  {len(those)}')
        for name, status, message in those:
            print(f'    {status} {name}' + (f'  {message[:260]}' if '-m' in sys.argv else ''))
for folder in sorted(wanted):
    print(f'{good[folder]:6} of {wanted[folder]:6}  {folder}')
print(f'{sum(good.values()):6} of {sum(wanted.values()):6}  all')
