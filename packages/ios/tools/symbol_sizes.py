#!/usr/bin/env python3
"""Writes packages/ios/symbols/sizes.txt out of what Apple's simulator answered about its symbols: names, lengths and years, no outline.

    python3 packages/ios/tools/symbol_sizes.py ANSWERS

ANSWERS is a folder with exact.txt (`name look width,height,line top,left,bottom,right` in pixels at 10000 points, for the looks uS to bL: the
thinnest, the usual and the boldest weight in the small, the medium and the large scale; `name sizes` has rooms of the usual look at the points of
`POINTS`), rooms.txt (rooms at 300 points in the nine looks, and in the medium scale the box of what is covered), sides.txt (`name left,right,…` at 3000 points, what
alignmentRectInsets leaves out at the sides, each third one in the medium scale), layers.txt (years), ways.txt (from right to left), aliases.txt (`old new` a line), palette.txt (`name - box box box`, where each rank is in a palette), draws.txt (`name size a b c d color e`: what
is another at a variable value of 0, a quarter, a half and 1 than without one where a line is asked for, and at 0 where a colour is, or 0) and
colours.txt (`name rrggbbaa,left,top,right,bottom,count …`, where each colour is that it has by itself, ff00ff for the one it is given).
"""
import collections
import math
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# How much of the thinnest, the usual and the boldest drawing is in each in the small and the large scale: ios/modules/UIKit/SymbolLaw.swift
SCALES = {'uS': (0.723537, 0.060156, 0), 'rS': (-0.161072, 0.944768, 0), 'bS': (0.01942, -0.090894, 0.855176),
          'uL': (1.388874, -0.098124, 0), 'rL': (0.273489, 1.017278, 0), 'bL': (-0.026081, 0.293892, 1.022945)}
# Most have one of these margins: what is measured as nearly the same is rounded.
USUAL = (0, 1735, 2617, 2991, 3364, 3738, 5607)
POINTS = (11, 13, 15, 17, 20, 22, 28, 34)
UNIT, MARGIN, MIDDLE = 30000, 2617.07, 1443 / 4096
MIXES = {**SCALES, 'uM': (1, 0, 0), 'rM': (0, 1, 0), 'bM': (0, 0, 1)}


def snapped(x):
    return next((u for u in USUAL if abs(x - u) <= 2), x)


def near(x):
    return math.floor(x + 0.5)


def wrong(l, more, seen, up):
    """How many of the rooms that were seen come out otherwise by these numbers (three weights of width, height, depth, left and right): of the
    widths, or of the heights and lines"""
    out = 0
    for look, e, w, h, b in seen:
        m, k = MIXES[look], e / UNIT
        a, c, d = m
        if up:
            free = near(MARGIN * (a + c + d) * k)
            out += math.ceil((a * l[0][1] + c * l[1][1] + d * l[2][1] - 0.5 * (a + c + d)) * k - 0.001) + 2 * free != h
            out += near((a * l[0][2] + c * l[1][2] + d * l[2][2] + MIDDLE * (a + c + d - 1) * UNIT) * k) + free != b
        else:
            i = {'S': 0, 'L': 3}.get(look[1])
            x, y = (a * l[0][j] + c * l[1][j] + d * l[2][j] + (0 if i is None else more[i + 'urb'.index(look[0]) + 6 * (j - 3)]) for j in (3, 4))
            out += near(x * k) + near(y * k) + math.ceil((a * l[0][0] + c * l[1][0] + d * l[2][0] - 0.5 * (a + c + d)) * k - 0.001) != w
    return out


def settled(l, more, seen):
    """What was measured is right to a 30000th; within that, numbers by which all rooms come out that were seen, and round ones if they do."""
    for up, parts in ((False, (3, 4, 0)), (True, (1, 2))):
        best = wrong(l, more, seen, up)
        raw = [x[:] for x in l]
        for x in l:
            x[3:5] = map(snapped, x[3:5]) if not up else x[3:5]
        if wrong(l, more, seen, up) > best:
            l[:] = raw
        best = wrong(l, more, seen, up)
        for turn in range(2):
            for w in (1, 0, 2):
                for c in parts:
                    for step in (1, -1):
                        if best == 0:
                            break
                        l[w][c] += step
                        now = wrong(l, more, seen, up)
                        if now < best:
                            best = now
                            break
                        l[w][c] -= step
    return l


# The letters of ios/modules/UIKit/SymbolPaint.swift, in light surroundings
COLOURS = {(255, 0, 255): '-', (255, 255, 255): 'w', (255, 56, 60): 'r', (0, 136, 255): 'b', (52, 199, 89): 'g', (255, 141, 40): 'o', (255, 204, 0): 'y', (0, 0, 0): 'x', (0, 192, 232): 'c',
           (97, 85, 245): 'i', (142, 142, 147): 'a', (255, 45, 85): 'k', (203, 48, 224): 'p', (38, 38, 38): 'h', (172, 127, 94): 'n', (0, 195, 208): 't', (222, 187, 147): 'e',
           (186, 235, 0): 'j', (147, 248, 173): 'v'}
# Those of letters of the second and the third kind, and a tenth of them; all with their alpha
CLEAR = {(36, 36, 40, 153): 's', (18, 18, 20, 76): 'l', (5, 5, 6, 23): 'q'}


def coloured(ranks, spots):
    """The colour of each rank, by where both are, and as a fourth letter that of what is cut out of the first where there is one colour"""
    def around(boxes):
        return [f(b[i] for b in boxes) for i, f in enumerate((min, min, max, max))]

    def alike(a, b):
        w, h = (min(a[i + 2], b[i + 2]) - max(a[i], b[i]) for i in (0, 1))
        # What is smaller to all sides is a sign in it.
        both = w * h if w > 0 and h > 0 and not all(s * (y - x) > 3 for s, x, y in zip((1, 1, -1, -1), a, b)) else 0
        return both / ((a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - both)
    found = {}
    for spot in spots:
        colour, *box, count = spot.split(',')
        rgba, box = bytes.fromhex(colour), [int(x) for x in box]
        letter = next((l for c, l in COLOURS.items() if max(abs(x - y) for x, y in zip(c, rgba)) <= 14), None)
        # What is half there is an edge.
        if rgba[3] < 0xf0 or not letter:
            letter = int(count) > 150 and CLEAR.get(tuple(rgba))
        if letter:
            old = found.get(letter)
            found[letter] = (around([old[0], box]) if old else box, int(count) + (old[1] if old else 0))
    boxes = [[float(x) for x in r.split(',')[:4]] if r != '-' else None for r in ranks]
    if not found or not any(boxes):
        return ''.join('-' if x else '.' for x in boxes).rstrip('.')
    a, b = around([x for x in boxes if x]), around([x[0] for x in found.values()])
    total, out = sum(x[1] for x in found.values()), ''
    for box in boxes:
        if box:
            # Both were drawn at another size.
            box = [(x - a[i % 2]) / max(1, a[i % 2 + 2] - a[i % 2]) * (b[i % 2 + 2] - b[i % 2]) + b[i % 2] for i, x in enumerate(box)]
            out += max(found, key=lambda l: alike(box, found[l][0]) + 0.15 * found[l][1] / total)
        else:
            out += '.'
    if 'w' in found and 'w' not in out and found['w'][1] > max(5, total * 0.01):
        out += 'w'
    return out.rstrip('.')


def main(folder):
    def lines(name):
        with open(os.path.join(folder, name), encoding='utf-8') as f:
            return [line.split() for line in f if line.strip()]
    looks, seen, sides = collections.defaultdict(dict), collections.defaultdict(list), {}
    for n, look, room, *free in lines('exact.txt'):
        if look == 'sizes':
            seen[n] += [('rM', 3 * s, *map(int, x.split(','))) for s, x in zip(POINTS, [room, *free])]
        else:
            (w, h, b), (top, left, bottom, right) = (map(int, x[0].split(',')) for x in ([room], free))
            looks[n][look] = (w - left - right, h - top - bottom, b - bottom, left, right)
    for n, *some in lines('sides.txt'):
        sides[n] = [round(int(x.split(',')[i]) * 10 / 3) for i in (0, 1) for x in (some[3], some[0], some[6])]
    for n, *some in lines('rooms.txt'):
        seen[n] += [(w + s, 900, *(int(float(x)) for x in some[13 * k + at:13 * k + at + 3])) for k, w in enumerate('urb') for s, at in (('S', 0), ('M', 3), ('L', 10))]
    sizes, known, apart, off = {}, {}, 0, 0
    inks = {}
    for n, *some in lines('rooms.txt'):
        if n in looks:
            inks[n] = []
            for k, w in enumerate('urb'):
                (w, h), box = (int(x) / 3 for x in some[13 * k + 3:13 * k + 5]), some[13 * k + 6:13 * k + 10]
                left, right = (near(x * 0.01) for x in looks[n]['urb'[k] + 'M'][3:])
                free = near(MARGIN * 0.01)
                inks[n] += [0] * 4 if '-' in box else [max(0, near(x)) for x in (float(box[0]) - left, float(box[1]) - free, w - right - float(box[2]), h - free - float(box[3]))]
    for n, l in looks.items():
        # Of some the margins are of their own in the small and in the large scale.
        more = [l[k][i] - sum(a * l[j][i] for a, j in zip(m, ('uM', 'rM', 'bM'))) for i in (3, 4) for k, m in SCALES.items()]
        more = [round(x) for x in more] if max(map(abs, more)) > 8 else [0] * 12
        apart += any(more)
        key = repr((l, more, seen[n]))
        if key not in known:
            v = settled([list(l[k]) for k in ('uM', 'rM', 'bM')], more, seen[n])
            known[key] = v, wrong(v, more, seen[n], False) + wrong(v, more, seen[n], True)
        v, bad = known[key]
        off += bad
        row = v[1] + v[0] + v[2]
        more += sides.get(n, [0] * 6)
        sizes[n] = (*row, *more) if any(more) else tuple(row)
    years = {p[0]: p[1] for p in lines('layers.txt')}
    turns = {}
    for p in lines('ways.txt'):
        straight, mirrored = int(p[1]), int(p[2])
        if straight != 0:
            turns[p[0]] = ' mirrored' if 0 <= mirrored < max(12, straight * 0.15) else ' partly'
    # By itself a value lights steps. Who asks for a line that is drawn to it gets that where there is one, else the steps.
    values = {p[0]: ' drawn' if p[7] == '0' else ' steps' if p[2] == p[7] else ' steps drawn' for p in lines('draws.txt')}
    spots = {n: some for n, *some in lines('colours.txt')}
    # Most are of one rank, or of two without colours of their own.
    colours = {n: coloured(ranks, spots.get(n, [])) for n, _, *ranks in lines('palette.txt')}
    # What is black where it is light is white where it is dark, as words are, but for what is black by itself: a ladybird.
    for n, *some in lines('dark.txt'):
        if 'x' in colours.get(n, '') and any(x.startswith('000000ff') and int(x.split(',')[5]) > 30 for x in some):
            colours[n] = colours[n].replace('x', 'd')
    old = {a: b for a, b in lines('aliases.txt') if b in sizes and a != b and '.' in a + '.' and not (a.isupper() and len(a) == 32)}
    groups = collections.OrderedDict()
    for n in sorted(sizes, key=str.encode):
        if n not in old:
            groups.setdefault(sizes[n], []).append(n)
    with open(os.path.join(HERE, 'symbols', 'sizes.txt'), 'w', encoding='utf-8') as f:
        f.write('''// Written by tools/symbol_sizes.py: how much room the system's symbols take, as Apple's simulator of iOS 27 says; facts, and no drawing.
// A line of numbers, in 30000ths of the letters' size: how wide and how high the outline is, rounded up, how far it goes below the line that
// letters stand on, what is free at its left and at its right, in the usual weight, then in the thinnest and in the boldest. Of some there are 18
// more: how much more is free at the left than the law says, in the small scale in the thinnest, the usual and the boldest weight, then in the
// large one, and the same of the right; then how much sticks out at the left and at the right of what it is lined up by, in the usual, the
// thinnest and the boldest weight. Below the numbers are the symbols that measure this, each with the year since when it is there, and whether
// it is turned over where words go from right to left, and whether a variable value lights steps of it or is drawn as a part of a line (the other way only who asks for that); after a # its ranks, a letter for the colour that each has by itself (- for the one it
// is given, . for a rank that it hasn't), and a fourth one for the sign in a badge. After an @ is how far what is covered stays away from the
// outline's left, top, right and bottom, in 300ths of the letters' size, in the thinnest, the usual and the boldest weight, if that is more than 1:
// an outline has room in it for what is cut out around a badge or a stroke. At the end are names of before, and those that they have now.
''')
        for row, names in groups.items():
            f.write(' '.join(map(str, row)) + '\n')
            for n in names:
                f.write(f' {n} {years.get(n, "2019")}{turns.get(n, "")}{values.get(n, "")}{" #" + colours[n] if colours.get(n) else ""}{" @" + ",".join(map(str, inks[n])) if max(inks.get(n, [0])) > 1 else ""}\n')
        for a, b in sorted(old.items(), key=lambda p: p[0].encode()):
            f.write(f'{a} = {b}\n')
    print(f'{len(sizes)} symbols, {len(old)} old names, {len(groups)} measures, {sum(len(r) > 15 for r in groups)} of them longer; {apart} symbols have margins that go by no law; of {3 * sum(map(len, seen.values()))} lengths that were seen, {off} come out otherwise')


if __name__ == '__main__':
    main(sys.argv[1])
