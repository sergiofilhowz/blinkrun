#!/usr/bin/env python3
"""Writes the table of modules/CoreText/Scripts.swift: how wide letters are that neither Letters.swift nor a rule of Font.swift has right.

Answers of Apple's simulator say it: a line has a font (17, 17 bold, 34, light 17, black 17, serif 17, serif bold 17, serif 34, the same of rounded, mono 17, mono bold 17, Helvetica for what an app's fonts lack), the
first letter of a block in hexadecimal and the width of each of its letters in thousandths of a point; what has a plus is a mark. What our
library says to the same questions while the table is empty lies beside each answer (answer/ and ours/), and what is the same isn't written.

In digits.txt a line has a font, arabic or persian, the code of a digit and how much farther than its width the pen goes after it before each of the
ten of its kind.

    python3 tools/scripts.py --empty                 # makes the table empty: then ask our library
    python3 tools/scripts.py QUESTION-FOLDER...

It writes the one of modules/CoreText/Writers.swift too, from the answer that says which font writes what the system's lacks.
"""
import base64
import collections
import os
import re
import sys
import textwrap
import unicodedata

WRITERS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Writers.swift')
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Scripts.swift')
FONTS = ['17', '17 bold', '34', 'serif 17', 'serif bold 17', 'serif 34', 'Helvetica', 'light 17', 'black 17', 'serif light 17', 'rounded 17', 'rounded bold 17', 'rounded 34', 'mono 17', 'mono bold 17']


def read(folder):
    out = {}
    for name in ('letters.txt', 'signs.txt', 'serif.txt', 'marks.txt', 'others.txt', 'weights.txt', 'designs.txt'):
        path = os.path.join(folder, name)
        for line in open(path) if os.path.exists(path) else []:
            m = re.match(r'(%s) ([0-9a-f]+) (.*)' % '|'.join(sorted(FONTS, key=len, reverse=True)), line)
            row = m[3].split() if m else []
            # A mark behind a letter of another script stands on a circle there, as wide as what those that take no room come to.
            none = collections.Counter(float(x[1:]) for i, x in enumerate(row) if re.fullmatch(r'\+\d+', x) and unicodedata.category(chr(int(m[2], 16) + i)) == 'Mn').most_common(1) if name == 'marks.txt' else []
            circle = none[0][0] if none and none[0][0] > 5000 else 0
            for i, x in enumerate(row):
                if re.fullmatch(r'\+?-?\d[\d.]*', x):
                    c = int(m[2], 16) + i
                    # Only marks that stand beside a letter have a width; a font that lacks one shows a box for it.
                    if x[0] != '+' or unicodedata.category(chr(c)) == 'Mc' and int(float(x[1:])) not in (18702, 37403, 10098, 20196):
                        out.setdefault(c, {})[m[1]] = (float(x.lstrip('+')) - (circle if x[0] == '+' else 0)) / 1000
    return out


def digits(folder):
    """How near digits stand to each other: usual ones, what comes to that in bold, and in large sizes."""
    out, path = {}, os.path.join(folder, 'digits.txt')
    for line in open(path) if os.path.exists(path) else []:
        m = re.match(r'(17|17 bold|34) (arabic|persian) (6[6f][0-9]) ([-\d ]+)', line)
        if m:
            size = int(m[1].split()[0])
            out.setdefault((m[2], m[1]), {})[m[3]] = [units(int(x) / 1000, size) for x in m[4].split()[:10]]
    if not out:
        return b''
    look = {k: [x for d in sorted(v) for x in v[d]] for k, v in out.items()}
    return b''.join(number(signed(v)) for s in ('arabic', 'persian') for f in ('17', '17 bold', '34') for v in (x - (0 if f == '17' else y) for x, y in zip(look[s, f], look[s, '17'])))


def number(v):
    out = bytearray()
    while v > 127:
        out.append(v & 127 | 128)
        v >>= 7
    return bytes(out) + bytes([v])


def signed(v):
    return v * 2 if v >= 0 else -v * 2 - 1


def pack(letters):
    """Runs of letters: for each its usual width, what comes to it in bold, how it goes between weights (see Scripts.swift), what comes to it in large sizes and in the lightest ones."""
    out, last, before, order, i = bytearray(), 0, (0, 0, 0, 0, 0), sorted(letters), 0
    while i < len(order):
        j = i
        while j + 1 < len(order) and order[j + 1] == order[j] + 1:
            j += 1
        out += number(order[i] - last) + number(j - i + 1)
        last = order[j] + 1
        while i <= j:
            one, n = letters[order[i]], 1
            while i + n <= j and letters[order[i + n]] == one:
                n += 1
            if one == before:
                out += number(n * 2 - 1)
            else:
                out += number(signed(one[0] - before[0]) * 2) + number(signed(one[1] - before[1]) * 4 + one[2])
                if one[2] == 1:
                    out += number(signed(one[3] - before[3]))
                out += number(signed(one[4] - before[4]))
                if n > 1:
                    out += number((n - 1) * 2 - 1)
            before = one if one[2] == 1 else one[:3] + (before[3], one[4])
            i += n
    return bytes(out)


def units(width, size):
    return round(width / size * 2048)


def one(w, usual, bold, large, arabic=False, evenly=False, steps=False):
    # What fills a square goes by a rule of its own.
    if usual == '17' and all(abs(w[f] - v) < 0.003 for f, v in (('17', 16.851), ('17 bold', 16.851), ('34', 32.211))):
        return 0, 0, 1, 0, 0
    # So does what is as wide as kana are.
    if usual == '17' and all(abs(w[f] - v) < 0.003 for f, v in (('17', 16.126), ('17 bold', 16.126), ('34', 32.081))):
        return 1, 0, 1, 0, 0
    a = units(w[usual], 17)
    own = large in w and abs(w[large] - 2 * w[usual]) > 0.003
    more, light = units(w.get(bold, w[usual]), 17) - a, units(w.get('light 17', w['17']), 17) - a if usual == '17' else 0
    # The other two were asked in a real bold, which goes farther than what the system calls bold.
    if usual in ('serif 17', 'rounded 17') and own:
        more = round(more * 0.317 / 0.5)
    even = own or evenly or not steps and usual == '17' and 'black 17' in w and abs(w['black 17'] - w[bold]) > 0.02
    # Light letters are a third of the way to the lightest ones where there are any between.
    # It counts all letters of the rounded font as large ones, which at 17 points are so much farther from each other.
    by = 17 if own and usual == 'rounded 17' else 0
    return a - by, more, 1 if own else 2 if even else 0, units(w[large], 34) + (13 if usual == 'serif 17' else 5) + by - a if own else 0, round(light / (0.333 if arabic else 0.341)) if even else light


def same(w, one, fonts, ours):
    """Whether a letter of the rounded font or the one for code is as wide as what stands there without its own table: as the system's `one` says, or else as `ours`."""
    if one and (one[0] > 1 or one[2] != 1):
        a, bold, way, large, _ = one
        bold = a + bold * (1 if way == 0 else 0.5 / 0.317)
        by = [(a, 17), (bold, 17), (a, 34)] if way != 1 or len(fonts) < 3 else [(a + large + 17, 17), (bold + large + 17, 17), (a + large - 5, 34)]
        ours = {f: v / 2048 * s for f, (v, s) in zip(fonts, by)}
    return all(abs(w[f] - ours.get(f, -99)) < 0.009 * (2 if f.endswith('34') else 1) for f in fonts)


def words(folder):
    """What is between two Arabic letters in a word beyond what our library says, by whether the first joins the one before it and the second the one after it.

    In pairs.txt a line has a font, where the two stand (alone, after a beh, before one, or between two), the first letter and how wide that is with each of the letters
    as the second, in 2048ths of the size."""
    beh, before, said, letters = 'ب', set('اأإآةدروؤژ'), {}, []
    for name in ('answer', 'ours'):
        path = os.path.join(folder, name, 'pairs.txt')
        for line in open(path) if os.path.exists(path) else []:
            font, size, place, a, *w = line.split()
            if len(w) > 20:
                said.setdefault((font, size), {}).setdefault((place, a), []).append([float(x) for x in w])
                if a not in letters:
                    letters.append(a)
    if not said:
        return b''

    def both(c):
        return c not in before and c != 'ء'
    fonts = []
    for font in (('regular', '17'), ('black', '17'), ('regular', '34')):
        off = {k: [x - y for x, y in zip(*w)] for k, w in said[font].items()}
        # A beh and the letter after it are told only with what follows them: that is what most have in common.
        first = {a: sorted(off['after', a])[len(letters) // 2] if both(a) else None for a in letters}
        k = {(0, 0, a, x): off['alone', a][i] for a in letters for i, x in enumerate(letters)}
        for a in letters:
            for i, x in enumerate(letters):
                k[1, 0, a, x] = off['after', a][i] - (first[a] if both(a) and x != 'ء' else k[0, 0, beh, a])
        for a in letters:
            for i, x in enumerate(letters):
                if both(x):
                    last = k[int(both(a)), 0, x, beh]
                    k[0, 1, a, x] = off['before', a][i] - last
                    k[1, 1, a, x] = off['between', a][i] - k[1, 0, x, beh] - first[a] if both(a) else off['between', a][i] - k[0, 0, x, beh] - k[0, 0, beh, a]
        fonts.append(k)
    out, last, count, many = bytearray(), -1, 0, len(letters)
    for (f, g, a, x) in sorted(fonts[0], key=lambda t: (t[0], t[1], letters.index(t[2]), letters.index(t[3]))):
        v, heavy, large = (k[f, g, a, x] for k in fonts)
        # A lam and an alef are one letter.
        if a == 'ل' and x in 'اأإآ' or max(abs(v), abs(heavy) / 2, abs(large) / 2) <= 2.5:
            continue
        at = ((f * 2 + g) * many + letters.index(a)) * many + letters.index(x)
        out += number(at - last - 1) + number(signed(round(v))) + number(signed(round(heavy - v))) + number(signed(round(large - v)))
        last, count = at, count + 1
    print(count, 'pairs in Arabic words in', len(out), 'bytes')
    return bytes(out)


def writers(folder):
    """Which font writes what the system's lacks: in answer.txt a line has `lacks system17`, the first letter in hexadecimal, a font, and how wide each letter from there on is."""
    of, path = {}, os.path.join(folder, 'answer.txt')
    for line in open(path) if os.path.exists(path) else []:
        m = re.match(r'lacks system17 ([0-9a-f]+) (\S+): (.*)', line)
        if m:
            name = re.sub(r'^(\..*)-Regular$', r'\1', m[2])
            of.update({int(m[1], 16) + i: '' if name in ('.SFUI', 'LastResort') else name for i in range(len(m[3].split()))})
    if not of:
        return None
    names, out, last, before = [n for n, _ in collections.Counter(n for n in of.values() if n).most_common()], bytearray(), 0, ''
    # What nobody asked is as what has no name.
    for c in sorted(set(of) | {c + 1 for c in of}):
        name = of.get(c, '')
        if name != before:
            out += number(c - last) + number(names.index(name) + 1 if name else 0)
            last, before = c, name
    return {'names': names, 'table': bytes(out)}


def write(names, to=OUT):
    s = open(to).read()
    for name, data in names.items():
        i = s.index('let %s = """\n' % name) + len('let %s = """\n' % name)
        rows = ''.join('        ' + r + '\\\n' for r in textwrap.wrap(base64.b64encode(data).decode(), 240)) if isinstance(data, bytes) else '        ' + ' '.join(data) + '\\\n'
        s = s[:i] + (rows or '\n') + ('\n' if rows else '') + s[s.index('        """', i):]
    open(to, 'w').write(s)


def main():
    if sys.argv[1:] == ['--empty']:
        return write({'text': b'', 'serifs': b'', 'rounds': b'', 'codes': b'', 'foreigners': b'', 'words': b''})
    said, ours, near, inside = {}, {}, b'', b''
    for folder in sys.argv[1:]:
        near = digits(os.path.join(folder, 'answer')) or near
        inside = words(folder) or inside
        fonts = writers(os.path.join(folder, 'answer'))
        if fonts:
            write(fonts, WRITERS)
        for to, name in ((said, 'answer'), (ours, 'ours')):
            for c, w in read(os.path.join(folder, name)).items():
                # What an earlier question said of a letter goes first: it was asked by itself.
                to[c] = w | to.get(c, {})
    system, serif, rounded, code, foreign = {}, {}, {}, {}, {}
    for c, w in said.items():
        # It has nothing lighter than its regular letters.
        if 'serif light 17' in w:
            w.setdefault('serif 17', w['serif light 17'])
        def differs(fonts):
            return any(f in w and abs(w[f] - ours.get(c, {}).get(f, -99)) > 0.005 * (2 if f.endswith('34') else 1) for f in fonts)
        if all(f in w for f in FONTS[:3]) and (differs(FONTS[:3]) or differs(FONTS[7:9])):
            system[c] = one(w, *FONTS[:3], arabic=0x600 <= c < 0x700 or 0x750 <= c < 0x780 or 0x8A0 <= c < 0x900 or c >= 0xFB50, evenly=0xB80 <= c < 0xC00 or 0xD00 <= c < 0xD80, steps=0x1200 <= c < 0x1380)
        if 'serif 17' in w:
            s = one(w, *FONTS[3:6])
            # Two that differ by one are as wide as each other, rounded.
            n = 4 if 'serif 34' in w else 1
            if any(abs(a - b) > 1 for a, b in zip((s[0], s[1], (s[2] == 1) * 9, s[3])[:n], (system[c][0], system[c][1], (system[c][2] == 1) * 9, system[c][3]))) if c in system else differs(FONTS[3:6]):
                serif[c] = s
        # Pictures go by a rule of their own.
        if all(f in w for f in FONTS[10:13]) and abs(w['rounded 17'] - 23) > 0.01 and not same(w, system.get(c), FONTS[10:13], ours.get(c, {})):
            rounded[c] = one(w, *FONTS[10:13])
        elif 'rounded 17' in w and c in system and (0x530 <= c < 0x590 or 0x10A0 <= c < 0x1100) and abs(w['rounded 17'] - w['17']) > 0.01:
            # Of these only the regular ones at 17 points are known: bold and large ones differ from those as the system's do.
            _, more, way, large, _ = system[c]
            rounded[c] = (units(w['rounded 17'], 17) - 17, more, 1, large + 17 if way == 1 else 22, 0)
        if all(f in w for f in FONTS[13:]):
            of = system.get(c)
            if not same(w, of if of and (of[2] != 1 or 0x530 <= c < 0x1D00 or c >= 0x2E80) else None, FONTS[13:], ours.get(c, {})):
                code[c] = one(w, *FONTS[13:], '')
        # Arabic letters have four forms, of which only one was asked there.
        if 'Helvetica' in w and not 0x600 <= c < 0x700 and abs(w['Helvetica'] - (w['17'] if c in system else ours.get(c, {}).get('Helvetica', -99))) > 0.005:
            foreign[c] = one(w, 'Helvetica', '', '')
    data = {'text': pack(system), 'serifs': pack(serif), 'rounds': pack(rounded), 'codes': pack(code), 'foreigners': pack(foreign)}
    write(data | ({'digits': near} if near else {}) | ({'words': inside} if inside else {}))
    print(len(said), 'letters known, written:', ', '.join('%d %s in %d bytes' % (len(of), name, len(data[name])) for name, of in (('text', system), ('serifs', serif), ('rounds', rounded), ('codes', code), ('foreigners', foreign))))


if __name__ == '__main__':
    main()
