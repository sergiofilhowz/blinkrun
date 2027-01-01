#!/usr/bin/env python3
"""Writes packages/ios/symbols/sizes.txt out of what Apple's simulator answered about its symbols: names, lengths and years, no outline.

    python3 packages/ios/tools/symbol_sizes.py ANSWERS    a folder with rooms.txt, layers.txt, ways.txt, aliases.txt (`old new` a line)
"""
import collections
import math
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIT = 16384
MARGIN = 178.7 / 2048
USUAL = [178.7 / 2048, 255 / 2048, 204 / 2048, 229.65 / 2048, 127.6 / 2048, 280.75 / 2048, 382.8 / 2048]


def near(x):
    return math.floor(x + 0.5)


def rough(room, big, small):
    """From the room at 300 points and the ink at 100, in pixels of a third of a point"""
    w, h, b = big
    left, top, right, bottom = small
    height = (bottom - top) / 300
    low = (h - 2 * near(MARGIN * 900) - 1) / 900
    height = min(low + 1 / 900, max(low + 0.0002, height))
    width = (right - left) / 300
    rest = (w - math.ceil(width * 900 - 0.02)) / 900
    a = left / 300
    a = min(USUAL, key=lambda u: abs(u - a)) if min(abs(u - a) for u in USUAL) < 0.0035 else a
    z = rest - a
    z = min(USUAL, key=lambda u: abs(u - z)) if min(abs(u - z) for u in USUAL) < 0.002 else z
    return [width, height, (b - near(MARGIN * 900)) / 900, a, z]


def main(folder):
    def lines(name):
        with open(os.path.join(folder, name), encoding='utf-8') as f:
            return [line.split() for line in f if line.strip()]
    sizes = {}
    for p in lines('rooms.txt'):
        row, i = [], 1
        for weight in ('thin', 'usual', 'bold'):
            big, small = [float(x) for x in p[i + 3:i + 6]], [float(x) for x in p[i + 6:i + 10]]
            row.append(rough(weight, big, small))
            i += 13
        sizes[p[0]] = tuple(round(x * UNIT) for x in row[1] + row[0] + row[2])
    years = {p[0]: p[1] for p in lines('layers.txt')}
    turns = {}
    for p in lines('ways.txt'):
        straight, mirrored = int(p[1]), int(p[2])
        if straight != 0:
            turns[p[0]] = ' mirrored' if 0 <= mirrored < max(12, straight * 0.15) else ' partly'
    old = {a: b for a, b in lines('aliases.txt') if b in sizes and a != b and '.' in a + '.' and not (a.isupper() and len(a) == 32)}
    groups = collections.OrderedDict()
    for n in sorted(sizes, key=str.encode):
        if n not in old:
            groups.setdefault(sizes[n], []).append(n)
    with open(os.path.join(HERE, 'symbols', 'sizes.txt'), 'w', encoding='utf-8') as f:
        f.write(f'''// Written by tools/symbol_sizes.py: how much room the system's symbols take, as Apple's simulator of iOS 27 says; facts, and no drawing.
// A line of numbers, in {UNIT}ths of the letters' size: how wide and how high the outline is, how far it goes below the line that letters stand
// on, what is free at its left and at its right, in the usual weight, then in the thinnest and in the boldest. Below it are the symbols that
// measure this, each with the year since when it is there, and whether it is turned over where words go from right to left. At the end are
// names of before, and those that they have now.
''')
        for row, names in groups.items():
            f.write(' '.join(map(str, row)) + '\n')
            for n in names:
                f.write(f' {n} {years.get(n, "2019")}{turns.get(n, "")}\n')
        for a, b in sorted(old.items(), key=lambda p: p[0].encode()):
            f.write(f'{a} = {b}\n')
    print(f'{len(sizes)} symbols, {len(old)} old names, {len(groups)} measures')


if __name__ == '__main__':
    main(sys.argv[1])
