#!/usr/bin/env python3
"""Writes packages/ios/symbols/sizes.txt out of what Apple's simulator answered about its symbols: names, lengths and years, no outline.

    python3 packages/ios/tools/symbol_sizes.py ANSWERS    a folder with rooms.txt (rooms at 300 points in nine looks, and the ink at 100), exact.txt (rooms at more
    sizes), layers.txt (years), ways.txt (from right to left), aliases.txt (`old new` a line)
"""
import collections
import itertools
import math
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIT = 16384
MARGIN = 178.7 / 2048
USUAL = [round(x * 8) for x in (178.7, 255, 204, 229.65, 127.6, 280.75, 382.8)]


# How much of the thinnest, the usual and the boldest is in each of them in the small, the usual and the large scale: ios/modules/UIKit/SymbolLaw.swift
SMALL, LARGE = [(0.72352, 0.06018, 0), (-0.16106, 0.94476, 0), (0.01943, -0.09089, 0.85516)], [(1.3888, -0.09804, 0), (0.27353, 1.01723, 0), (-0.02612, 0.29396, 1.02292)]
USUALLY = [(1, 0, 0), (0, 1, 0), (0, 0, 1)]
MIDDLE = 1443 / 4096


def near(x):
    return math.floor(x + 0.5)


def mixed(m, v):
    return m[0] * v[0] + m[1] * v[1] + m[2] * v[2]


def roundest(fits, start):
    """Three numbers that fit all that was measured: of those, some with few digits, since they pack better. And how much doesn't fit."""
    v = list(start)
    for turn in range(3000):
        off = [(m, a, b) for m, a, b in fits if not a <= mixed(m, v) <= b]
        if not off:
            break
        inner = 0.1 if turn < 100 else 0.01
        for m, a, b in off:
            x, size = mixed(m, v), sum(k * k for k in m)
            go = (a + (b - a) * inner if x < a else b - (b - a) * inner) - x
            v = [y + k * go / size for y, k in zip(v, m)]

    def worst(v):
        return max(max(a - mixed(m, v), mixed(m, v) - b, 0) for m, a, b in fits)
    for step in (128, 64, 32, 16, 8, 4, 2, 1):
        places = [[near(x * UNIT / step) * step / UNIT + k * step / UNIT for k in (0, 1, -1)] for x in v]
        best = min(([x, y, z] for x in places[0] for y in places[1] for z in places[2]), key=worst)
        if worst(best) == 0:
            break
    # Each by itself may have fewer digits yet.
    for i in range(3):
        for step in (512, 256, 128, 64, 32, 16, 8, 4, 2):
            tries = [near(v[i] * UNIT / step) * step / UNIT + k * step / UNIT for k in (0, 1, -1)]
            good = [t for t in tries if worst(best[:i] + [t] + best[i + 1:]) <= worst(best)]
            if good:
                best[i] = good[0]
                break
    return best, sum(not a <= mixed(m, best) <= b for m, a, b in fits)


def margins(seen, left, right):
    """Of one weight: margins about those that were guessed, with which one width of the outline fits all rooms (how many pixels the letters are
    high, and how wide the room is), as (left, right, the least width, the most), in units"""
    out, seen, floor = [], sorted(seen, reverse=True), math.floor
    few = len(seen) < 4
    # The outline's box has room for the handles of its curves too, so it may begin well before the ink.
    lefts, rights = range(max(0, left - 720), left + 41), range(max(0, right - 720), right + 100)
    if few:
        # One room says little: then most have one of a few margins.
        lefts, rights = ([u for u in USUAL if abs(u - x) < 58] or [x] for x in (left, right))
        rights = [*rights, *range(right - 24, right + 25, 8)]
    for a in lefts:
        rest = [(e / UNIT, w - floor(a * e / UNIT + 0.5)) for e, w in seen]
        for z in rights:
            low, high = 0, 1e9
            for e, w in rest:
                k = (w - floor(z * e + 0.5)) / e
                if k < high:
                    high = k
                if k - 1 / e > low:
                    low = k - 1 / e
                if low >= high - 1e-6:
                    break
            else:
                out.append((a, z, low + 1e-6, high))
    return sorted(out, key=lambda p: min(abs(p[0] - u) for u in USUAL) + min(abs(p[1] - u) for u in USUAL))


def solved(rooms, ink):
    """Width, height, how deep, and both margins, each in three weights, from rooms (the mix, how many pixels the letters are high, width,
    height, line) and from where the ink lies at 100 points"""
    height, deep = {}, {}

    def narrow(fits, m, a, b):
        a, b = max(a, fits.get(m, (-9, 9))[0]), min(b, fits.get(m, (-9, 9))[1])
        fits[m] = (a, b)
    for m, e, w, h, b in rooms:
        free, grown = near(MARGIN * sum(m) * e), MIDDLE * (sum(m) - 1)
        narrow(height, m, (h - 2 * free - 1) / e + 1e-7, (h - 2 * free) / e)
        narrow(deep, m, (b - free - 0.5) / e - grown + 1e-7, (b - free + 0.5) / e - grown - 1e-7)
    high, low = (roundest([(m, *ab) for m, ab in fits.items()], [sum(fits[m]) / 2 for m in USUALLY]) for fits in (height, deep))
    ways = []
    for m, (l, t, r, _) in zip(USUALLY, ink):
        seen = [(e, w) for n, e, w, h, b in rooms if n == m]
        e, w = max(seen)
        a = near(l / 300 * UNIT)
        ways.append(margins(seen, a, near((w / e - (r - l) / 300) * UNIT) - a)[:12] or [(a, near((w / e - (r - l) / 300) * UNIT) - a, near((r - l) / 300 * UNIT), near((r - l) / 300 * UNIT) + 1)])
    others, best = [r for r in rooms if r[0] not in USUALLY], None
    for some in itertools.product(*ways):
        off = 0
        for m, e, w, h, b in others:
            k = w - near(mixed(m, [x[0] for x in some]) * e / UNIT) - near(mixed(m, [x[1] for x in some]) * e / UNIT)
            least, most = (sum(k * x[2 + (k < 0) ^ up] for k, x in zip(m, some)) for up in (0, 1))
            off += not (least * e / UNIT <= k and k - 1 < most * e / UNIT)
        if best is None or off < best[0]:
            best = (off, some)
            if off == 0:
                break
    some = best[1]
    width = [(m, x[2] / UNIT, x[3] / UNIT) for m, x in zip(USUALLY, some)]
    for m, e, w, h, b in others:
        k = w - near(mixed(m, [x[0] for x in some]) * e / UNIT) - near(mixed(m, [x[1] for x in some]) * e / UNIT)
        width.append((m, (k - 1) / e + 1e-7, k / e))
    start = [(a + b) / 2 for m, a, b in width[:3]]
    wide = roundest(width, start)
    if wide[1]:
        # Some symbols are of another width in the small and the large scale: theirs is right in the usual one.
        wide = roundest(width[:3], start)[0], wide[1]
    return [[near(x * UNIT) for x in v] for v in (wide[0], high[0], low[0])] + [[x[i] for x in some] for i in (0, 1)], (wide[1], high[1], low[1])


def main(folder):
    def lines(name):
        with open(os.path.join(folder, name), encoding='utf-8') as f:
            return [line.split() for line in f if line.strip()]
    sizes = {}
    bad, known, more = collections.Counter(), {}, collections.defaultdict(list)
    for n, weight, *some in lines('exact.txt'):
        for x in some:
            size, _, room = x.partition(':')
            more[n].append((USUALLY['urb'.index(weight)], round(float(size) * 3, 6), *map(int, room.split(','))))
    for p in lines('rooms.txt'):
        rooms, ink, v = [], [], [float(x) for x in p[1:]]
        for k in range(3):
            some = v[k * 13:k * 13 + 13]
            ink.append(some[6:10])
            for m, at in ((USUALLY[k], 3), (SMALL[k], 0), (LARGE[k], 10)):
                rooms.append((m, 900, *some[at:at + 3]))
        rooms += more[p[0]]
        key = repr((rooms, ink))
        if key not in known:
            known[key] = solved(rooms, ink)
        row, off = known[key]
        for what, x in zip(('width', 'height', 'depth'), off):
            bad[what] += x
        sizes[p[0]] = tuple(row[c][k] for k in (1, 0, 2) for c in range(5))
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
    print(f'{len(sizes)} symbols, {len(old)} old names, {len(groups)} measures; of 9 rooms each, so many lie outside of the law: {dict(bad)}')


if __name__ == '__main__':
    main(sys.argv[1])
