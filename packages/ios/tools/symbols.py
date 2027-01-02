#!/usr/bin/env python3
"""Packs what blinkrun knows of the system's symbols into packages/ios/symbols/table.bin, which the program has in itself:

    python3 packages/ios/tools/symbols.py

sizes.txt has facts, measured by asking Apple's simulator (tools/symbol_sizes.py writes it): the names, how much room each takes, since
when it is there. drawings.txt has our own drawings, in the language that ios/modules/UIKit/SymbolParts.swift explains. Nothing of Apple's
drawings is in either. words.txt has what symbols are called by who reads the screen, as far as the parts of a name don't say it.

The table, all numbers little-endian. It begins with six of four bytes: how many names, measures and drawings there are, and where the
indexes of their blocks begin; the last two lie together, and after them are where the rest of the measures begins, the words begin, and the words end. Everything else
is compressed in small blocks (deflate), so that a question unpacks two or three of them and nothing is unpacked before.
  names      1024 a block, in the order of their bytes. Its index has for each block where its entry is (4 bytes each), an entry is where
             the block begins (4), how many bytes it has (2), how many measures (2) and drawings (2) come before it, and its first name
             (a byte for the length). In a block: for each name how many bytes it has in common with the one before, how many follow, and
             these; then for each name the low bytes and then the high bytes of a number: 0 the next measure, 1 a part of a drawing that
             is no symbol, from 2 on a measure, and after the last of them the number of the name it has now; then for each a byte, the
             year's place in `YEARS` and 32 times how it turns (0 not, 1 as in a mirror, 2 in part); then for each a byte, which of the colourings
             in `rest` it has, from 1 on, or 0; then the same of what stays free; then a bit for each that has a drawing.
  measures   512 a block, of 15 numbers in 30000ths of the letters' size: outline's width, height, how far it goes below the line and 12000
             (and 32768, if 65536 are to be added to the width), left margin, right margin, in the usual weight, and how much more each is in
             the thinnest and in the boldest. All first numbers of the block, low bytes and then high bytes, then all second ones, and so on.
  drawings   512 a block, in the order of the names, each ended by 0: 1 to 200 is a number from -20 to 179, 201 and a byte half that byte,
             202 and two bytes that number less 10000 in tenths, 203 a length and a word, from 210 on a word of `WORDS`.
  rest       one block. How many colourings there are (1), and each with four letters and one for a variable value (s: steps, d: a line that is drawn, b: both), those that most have first. Then the measures that have 18
             numbers more (sizes.txt says which): how many they are (2), how much further the number of
             each is than that of the one before, and the numbers, again column by column. Then what stays free within the outline: how many
             there are (1), and of each the twelve numbers of sizes.txt, column by column; those that are nearly the same are one.
  words      one block: words.txt without its first lines.
"""
import collections
import os
import re
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLACE = os.path.join(HERE, 'symbols')
NAMES, MEASURES, DRAWINGS = 1024, 512, 512
YEARS = ['2019', '2019.1', '2020', '2020.1', '2020.2', '2021', '2021.1', '2021.2', '2021.3', '2022', '2022.1', '2022.2', '2023', '2023.1', '2023.2', '2023.3', '2023.4', '2024', '2024.1', '2024.2', '2024.3', '2024.4', '2025', '2025.1', '2026', '2026.1', '2026.2']
WORDS = 'M L H V Q C Z O E R A s t w f g x y z i j k h # % ~ $ &'.split()


def read_sizes():
    """{name: (measures, year, turn, colours and what a value does, what stays free)}, {old name: the one it has now}"""
    names, old, now = {}, {}, None
    for line in open(os.path.join(PLACE, 'sizes.txt'), encoding='utf-8'):
        words = line.split()
        if not words or words[0] == '//':
            continue
        if not line.startswith(' '):
            if words[1:2] == ['=']:
                old[words[0]] = words[2]
            else:
                now = tuple(int(x) for x in words)
        else:
            names[words[0]] = (now, words[1], 1 if 'mirrored' in words else 2 if 'partly' in words else 0, (next((w[1:] for w in words if w[0] == '#'), '').ljust(4, '.') + ('b' if 'steps' in words and 'drawn' in words else 's' if 'steps' in words else 'd' if 'drawn' in words else '.')).replace('.....', ''), next((tuple(map(int, w[1:].split(','))) for w in words if w[0] == '@'), None))
    return names, old


def read_drawings():
    out = {}
    for line in open(os.path.join(PLACE, 'drawings.txt'), encoding='utf-8'):
        name, _, text = line.strip().partition(' ')
        if name and name != '//':
            if name in out:
                sys.exit(f'{name} is drawn twice')
            out[name] = text.strip()
    return out


def squeezed(raw):
    z = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
    return z.compress(bytes(raw)) + z.flush()


def halves(all_of_them):
    b = b''.join(struct.pack('<H', x & 0xFFFF) for x in all_of_them)
    return b[0::2] + b[1::2]


def fewer(rows, most):
    """At most so many of them, and which of these is nearest to each one, or -1 for none of them where that is as near: those that are about the same
    as one that more symbols have are left out."""
    often = collections.Counter(rows).most_common()
    for far in range(20):
        kept = [(0,) * len(rows[0])]
        for r, _ in often:
            if all(max(abs(a - b) for a, b in zip(r, k)) > far for k in kept):
                kept.append(r)
        if len(kept) <= most + 1:
            return kept[1:], {r: min(range(len(kept)), key=lambda i: (max(abs(a - b) for a, b in zip(r, kept[i])), sum(abs(a - b) for a, b in zip(r, kept[i])))) - 1 for r, _ in often}


def drawing(text):
    out = bytearray()
    for w in text.split():
        if re.fullmatch(r'-?(\d+(\.\d*)?|\.\d+)', w):
            v = round(float(w) * 10)
            if v % 10 == 0 and -20 <= v // 10 <= 179:
                out.append(v // 10 + 21)
            elif v % 5 == 0 and 0 <= v // 5 <= 255:
                out += bytes([201, v // 5])
            else:
                out += b'\xca' + struct.pack('<H', v + 10000)
        elif w in WORDS:
            out.append(210 + WORDS.index(w))
        else:
            w = w.encode()
            out += bytes([203, len(w)]) + w
    return bytes(out) + b'\0'


def pack():
    sizes, old = read_sizes()
    drawn = read_drawings()
    names = sorted({*sizes, *old, *drawn}, key=str.encode)
    place = {n: i for i, n in enumerate(names)}
    rows, blocks, drawings = {}, [], []
    dyes = [''] + [c for c, _ in collections.Counter(s[3] for s in sizes.values() if s[3]).most_common()]
    free, which = fewer([s[4] for s in sizes.values() if s[4]], 255)
    for start in range(0, len(names), NAMES):
        some, body, numbers, years, hues, inks, bits, before = names[start:start + NAMES], bytearray(), [], [], [], [], [0] * (NAMES // 8), b''
        had = (len(rows), len(drawings))
        for i, n in enumerate(some):
            b = n.encode()
            same = len(os.path.commonprefix([before, b]))
            body += bytes([same, len(b) - same]) + b[same:]
            before = b
            if n in sizes:
                row, year, turn, dye, ink = sizes[n]
                if row in rows:
                    numbers.append(2 + rows[row])
                else:
                    rows[row] = len(rows)
                    numbers.append(0)
                years.append(YEARS.index(year) + 32 * turn)
                hues.append(dyes.index(dye))
                inks.append(which[ink] + 1 if ink else 0)
            else:
                numbers.append(('old', old[n]) if n in old else 1)
                years.append(0)
                hues.append(0)
                inks.append(0)
            if n in drawn:
                bits[i // 8] |= 1 << i % 8
                drawings.append(drawing(drawn[n]))
        blocks.append((some[0].encode(), had, bytes(body), numbers, bytes(years) + bytes(hues) + bytes(inks) + bytes(bits[:(len(some) + 7) // 8])))
    head = 24
    index, data = bytearray(), bytearray()
    entries = []
    for first, (r, d), body, numbers, rest in blocks:
        numbers = [2 + len(rows) + place[x[1]] if isinstance(x, tuple) else x for x in numbers]
        z = squeezed(body + halves(numbers) + rest)
        entries.append(struct.pack('<HHHB', len(z), r, d, len(first)) + first)
        data += z
    all_rows = list(rows)
    row_at, drawing_at = [], []
    for start in range(0, len(all_rows), MEASURES):
        some, raw = all_rows[start:start + MEASURES], b''
        for c in range(5):
            usual = [r[c] for r in some]
            raw += halves([d + 12000 + (32768 if r[0] > 65535 else 0) for d, r in zip(usual, some)] if c == 2 else usual) + halves([r[5 + c] - u for r, u in zip(some, usual)]) + halves([r[10 + c] - u for r, u in zip(some, usual)])
        row_at.append(len(data))
        data += squeezed(raw)
    for start in range(0, len(drawings), DRAWINGS):
        drawing_at.append(len(data))
        data += squeezed(b''.join(drawings[start:start + DRAWINGS]))
    end = len(data)
    more = [i for i, r in enumerate(all_rows) if len(r) > 15]
    data += squeezed(bytes([len(dyes) - 1]) + ''.join(dyes[1:]).encode() + struct.pack('<H', len(more)) + halves([i - j for i, j in zip(more, [0, *more])]) + b''.join(halves([all_rows[i][c] for i in more]) for c in range(15, 33))
                     + bytes([len(free)]) + bytes(r[c] for c in range(12) for r in free))
    rest = len(data)
    with open(os.path.join(PLACE, 'words.txt'), encoding='utf-8') as f:
        words = f.read().partition('\n\n')[2].encode()
    data += squeezed(words)
    # Where everything is: first the indexes, then the blocks
    length = 4 * len(entries) + sum(4 + len(e) for e in entries)
    at_rows = head + length
    at_drawings = at_rows + 4 * len(row_at)
    base = at_drawings + 4 * len(drawing_at) + 12
    at, where, entry_at = 0, bytearray(), head + 4 * len(entries)
    for e in entries:
        index += struct.pack('<I', entry_at)
        where += struct.pack('<I', base + at) + e
        entry_at += 4 + len(e)
        at += struct.unpack('<H', e[:2])[0]
    table = struct.pack('<6I', len(names), len(rows), len(drawings), head, at_rows, at_drawings) + index + where
    table += b''.join(struct.pack('<I', base + x) for x in row_at + drawing_at + [end, rest, len(data)]) + data
    with open(os.path.join(PLACE, 'table.bin'), 'wb') as f:
        f.write(table)
    print(f'{len(names)} names, {len(old)} of them old, {len(rows)} measures, {len(drawings)} drawings: {len(table)} bytes, {row_at[0]} of them for names, {drawing_at[0] - row_at[0]} for measures, {end - drawing_at[0]} for drawings, {rest - end} for the rest of the measures, {len(data) - rest} for words')


if __name__ == '__main__':
    pack()
