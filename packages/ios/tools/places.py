#!/usr/bin/env python3
"""Packs where the ink of the letters of an iPhone's own fonts is, for packages/ios/src/paint/places.kova:

    python3 packages/ios/tools/places.py ANSWER-FOLDER
    python3 packages/ios/tools/places.py --none

The second takes the file away, and the program built after that has letters where its own fonts have them. packages/ios/fonts/Places.md says what is in the file.

The folder is an answer of Apple's simulator, with plain.txt, slanted.txt, rounded.txt, mono.txt and digits.txt: in all but the last a line for each letter, its code and then of each font left,
bottom, width, height and how far the pen goes on, in 2048ths of the size. plain and slanted have the lightest weight, regular and the heaviest at 17 points and then
at 48, the other two the lightest, regular, bold and the heaviest, and mono then regular and bold slanted. Every weight and size between is on a line between two of
these. digits.txt has a line for each digit where all have the same room: a design, a size, a weight, the digit, and its numbers. They come after the letters, as U+E030
and on. packages/ios/fonts/Places.bin is packed by zlib: how many letters there are, their codes, and then a row of numbers after the other, 16 bits each. They are left,
bottom, width and height of a letter in each font: six of `plain` with regular as the first, six of `slanted`, three of `rounded`, three of `mono`, and the two slanted
ones of that. All but the first four are how much they differ from those. What a font hasn't is -32768.
"""
import os
import struct
import sys
import zlib

NONE = -32768
FILE = os.path.join(os.path.dirname(__file__), '../fonts/Places.bin')
# Where the digits are that have the same room each
EVEN = 0xE000


def read(folder, name):
    out = {}
    for line in open(os.path.join(folder, name + '.txt'), encoding='utf-8'):
        code, _, rest = line.rstrip('\n').partition(' ')
        if rest and all(c in '0123456789abcdef' for c in code):
            out[int(code, 16)] = [None if f.startswith(('none', '-  ', '- ')) else [int(v) for v in f.split(' ')] for f in rest.split(' | ')]
    return out


def evened(folder, fonts):
    """Adds the digits that have the same room each to the fonts that have them. Slanted ones are as far from the usual ones as upright ones are."""
    seen = {}
    for line in open(os.path.join(folder, 'digits.txt'), encoding='utf-8'):
        design, size, weight, digit, *rest = line.split(' ')
        if design in ('plain', 'rounded'):
            seen[design, round(float(size)), round(float(weight), 2), digit] = [int(v) for v in rest[:5]]
    plain, slanted, rounded = fonts
    for d in '0123456789':
        own, to = ord(d), EVEN + ord(d)
        plain[to] = [seen.get(('plain', s, w, d)) for s in (17, 48) for w in (-0.8, 0, 0.62)]
        slanted[to] = [now and [v + e - u for v, e, u in zip(s, now, p)] for s, now, p in zip(slanted[own], plain[to], plain[own])]
        rounded[to] = [seen.get(('rounded', 17, w, d)) for w in (-0.8, 0, 0.4, 0.62)]


def main(folder):
    plain, slanted, rounded, mono = (read(folder, n) for n in ('plain', 'slanted', 'rounded', 'mono'))
    evened(folder, (plain, slanted, rounded))
    letters = sorted(c for c, fonts in plain.items() if c < 0x10000 and all(fonts) and fonts[1][2] > 0)
    rows = []
    for c in letters:
        def fonts(of, which):
            all_ = (of.get(c) or []) + [None] * 6
            return [all_[i] for i in which]
        row = [(f or [NONE] * 4)[:4] for f in fonts(plain, (1, 0, 2, 3, 4, 5)) + fonts(slanted, range(6)) + fonts(rounded, (0, 1, 3)) + fonts(mono, (0, 1, 3, 4, 5))]
        rows.append(row[0] + [v if v == NONE else v - b for f in row[1:] for v, b in zip(f, row[0])])
    columns = [v for column in zip(*rows) for v in column]
    data = struct.pack('<2I', len(letters), len(rows[0])) + struct.pack(f'<{len(letters)}H', *letters)
    numbers = struct.pack(f'<{len(columns)}h', *columns)
    data += numbers[::2] + numbers[1::2]
    packed = zlib.compress(data, 9)
    with open(FILE, 'wb') as out:
        out.write(packed)
    print(len(letters), 'letters,', len(rows[0]), 'numbers each,', len(packed), 'bytes')


if sys.argv[1:] == ['--none']:
    if os.path.exists(FILE):
        os.remove(FILE)
else:
    main(sys.argv[1])
