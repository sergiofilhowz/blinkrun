#!/usr/bin/env python3
"""Writes the table of modules/CoreText/Scripts.swift: how wide letters are that neither Letters.swift nor a rule of Font.swift has right.

Answers of Apple's simulator say it: a line has a font (17, 17 bold, 34, serif 17, serif bold 17, serif 34, Helvetica for what an app's fonts lack), the
first letter of a block in hexadecimal and the width of each of its letters in thousandths of a point; what has a plus is a mark. What our
library says to the same questions while the table is empty lies beside each answer (answer/ and ours/), and what is the same isn't written.

In digits.txt a line has a font, arabic or persian, the code of a digit and how much farther than its width the pen goes after it before each of the
ten of its kind.

    python3 tools/scripts.py --empty                 # makes the table empty: then ask our library
    python3 tools/scripts.py QUESTION-FOLDER...
"""
import base64
import os
import re
import sys
import textwrap
import unicodedata

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Scripts.swift')
FONTS = ['17', '17 bold', '34', 'serif 17', 'serif bold 17', 'serif 34', 'Helvetica']


def read(folder):
    out = {}
    for name in ('letters.txt', 'serif.txt', 'marks.txt', 'others.txt'):
        path = os.path.join(folder, name)
        for line in open(path) if os.path.exists(path) else []:
            m = re.match(r'(%s) ([0-9a-f]+) (.*)' % '|'.join(sorted(FONTS, key=len, reverse=True)), line)
            for i, x in enumerate(m[3].split() if m else []):
                if re.fullmatch(r'\+?-?[\d.]+', x):
                    c = int(m[2], 16) + i
                    # Only marks that stand beside a letter have a width; a font that lacks one shows a box for it.
                    if x[0] != '+' or unicodedata.category(chr(c)) == 'Mc' and int(float(x)) not in (18702, 37403, 10098, 20196):
                        out.setdefault(c, {})[m[1]] = float(x) / 1000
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
    """Runs of letters: for each its usual width, what comes to it in bold, whether it is the system's own, and what comes to it in large sizes."""
    out, last, before, order, i = bytearray(), 0, (0, 0, 0, 0), sorted(letters), 0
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
                out += number(signed(one[0] - before[0]) * 2) + number(signed(one[1] - before[1]) * 2 + one[2])
                if one[2]:
                    out += number(signed(one[3] - before[3]))
                if n > 1:
                    out += number((n - 1) * 2 - 1)
            before = one if one[2] else (one[0], one[1], 0, before[3])
            i += n
    return bytes(out)


def units(width, size):
    return round(width / size * 2048)


def one(w, usual, bold, large):
    # What fills a square goes by a rule of its own.
    if usual == '17' and all(abs(w[f] - v) < 0.003 for f, v in (('17', 16.851), ('17 bold', 16.851), ('34', 32.211))):
        return 0, 0, 1, 0
    a = units(w[usual], 17)
    own = large in w and abs(w[large] - 2 * w[usual]) > 0.003
    return a, units(w.get(bold, w[usual]), 17) - a, int(own), units(w[large], 34) + (5 if usual == '17' else 0) - a if own else 0


def write(names):
    s = open(OUT).read()
    for name, data in names.items():
        i = s.index('let %s = """\n' % name) + len('let %s = """\n' % name)
        rows = ''.join('        ' + r + '\\\n' for r in textwrap.wrap(base64.b64encode(data).decode(), 240))
        s = s[:i] + (rows or '\n') + ('\n' if rows else '') + s[s.index('        """', i):]
    open(OUT, 'w').write(s)


def main():
    if sys.argv[1:] == ['--empty']:
        return write({'text': b'', 'serifs': b'', 'foreigners': b''})
    said, ours, near = {}, {}, b''
    for folder in sys.argv[1:]:
        near = digits(os.path.join(folder, 'answer')) or near
        for to, name in ((said, 'answer'), (ours, 'ours')):
            for c, w in read(os.path.join(folder, name)).items():
                to.setdefault(c, {}).update(w)
    system, serif, foreign = {}, {}, {}
    for c, w in said.items():
        def differs(fonts):
            return any(f in w and abs(w[f] - ours.get(c, {}).get(f, -99)) > 0.005 * (2 if f.endswith('34') else 1) for f in fonts)
        if all(f in w for f in FONTS[:3]) and differs(FONTS[:3]):
            system[c] = one(w, *FONTS[:3])
        if 'serif 17' in w and (abs(w['serif 17'] - w['17']) > 0.005 if c in system else differs(FONTS[3:4])):
            serif[c] = one(w, *FONTS[3:6])
        # Arabic letters have four forms, of which only one was asked there.
        if 'Helvetica' in w and not 0x600 <= c < 0x700 and abs(w['Helvetica'] - (w['17'] if c in system else ours.get(c, {}).get('Helvetica', -99))) > 0.005:
            foreign[c] = one(w, 'Helvetica', '', '')
    data = {'text': pack(system), 'serifs': pack(serif), 'foreigners': pack(foreign)}
    write(data | ({'digits': near} if near else {}))
    print(len(said), 'letters known,', len(system), 'written in', len(data['text']), 'bytes,', len(serif), 'of the serif font in', len(data['serifs']), 'and', len(foreign), 'for an app\'s fonts in', len(data['foreigners']))


if __name__ == '__main__':
    main()
