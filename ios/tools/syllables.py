#!/usr/bin/env python3
"""Writes the table of modules/CoreText/Syllables.swift: how much wider or narrower a syllable of an Indian script, of Burmese or of Khmer is than the rules of
Beside.swift make it, and how much nearer some of them stand to the letter after them.

Answers of Apple's simulator say it, one text for each script: `17: syllable=width …` and `bold: …` in 2048ths of the size, and `pair: syllable|letter=more …`, where a pair that
isn't told stands as far apart as alone. In others.txt there are only pairs, those of Ethiopic, and how much nearer an Arabic letter stands to a lam with its alef before it, if that
joins what is before or not (`17 arab بلا: …`, for the letters of ARABIC). What our library says while the table is empty lies beside that (answer/ and ours/), and the pairs that were asked are in a file of Swift.

    python3 tools/syllables.py --empty                   # makes the table empty: then ask our library
    python3 tools/syllables.py QUESTION-FOLDER ASKED.swift
"""
import base64
import os
import re
import sys
import textwrap
import unicodedata

ARABIC = [*range(0x621, 0x63B), *range(0x641, 0x64B), 0x67E, 0x686, 0x6A9, 0x6AF, 0x6CC]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Syllables.swift')
SCRIPTS = ['deva', 'beng', 'guru', 'gujr', 'orya', 'taml', 'telu', 'knda', 'mlym', 'sinh', 'mymr', 'khmr']
# What nobody sees: a fiftieth of a point in letters of 17
LEAST = 2
# How much more than a headline's the letters are bold that were asked for, and the scripts that have only one kind of bold letters
BOLD = 0.5 / 0.317
STEPS = {'sinh', 'mymr', 'khmr'}


def read(path):
    wide, near = {}, {}
    for line in open(path):
        font, _, rest = line.rstrip('\n').partition(': ')
        for one in rest.split(' '):
            name, _, value = one.rpartition('=')
            if name and font == 'pair':
                near[name] = int(value)
            elif name:
                wide[font, name] = int(value)
    return wide, near


def shorter(s):
    """The same without its last mark, if that takes no room: it is as the one without it, unless it says otherwise."""
    return s[:-1] if len(s) > 1 and unicodedata.category(s[-1]) == 'Mn' else None


def found(s, table):
    while s:
        if s in table:
            return table[s]
        s = shorter(s)
    return None


def number(v):
    out = bytearray()
    while v > 127:
        out.append(v & 127 | 128)
        v >>= 7
    return bytes(out + bytes([v]))


def signed(v):
    return number(v * 2 if v >= 0 else -v * 2 - 1)


def pack(table):
    out, last = bytearray(number(len(table))), ''
    for s in sorted(table):
        same = len(os.path.commonprefix([s, last]))
        out += number(same) + number(len(s) - same)
        at = ord(last[same - 1]) if same else ord(last[0]) if last else 0x900
        for c in s[same:]:
            out += signed(ord(c) - at)
            at = ord(c)
        for v in table[s]:
            out += signed(v)
        last = s
    return base64.b64encode(bytes(out)).decode()


def write(name, text):
    s = open(OUT).read()
    lines = '\n'.join(' ' * 8 + one for one in textwrap.wrap(text, 250))
    s, n = re.subn(r'(static let %s = """\n).*?( {8}""")' % name, lambda m: m.group(1) + (lines + '\n' if lines else '') + m.group(2), s, flags=re.S)
    assert n == 1
    open(OUT, 'w').write(s)


def main():
    if sys.argv[1:] == ['--empty']:
        write('widths', '')
        write('pairs', '')
        return
    folder, asked = sys.argv[1:]
    asked, widths, pairs = open(asked).read(), {}, {}
    for script in SCRIPTS:
        by = 1 if script in STEPS else BOLD
        (apple, near), (ours, close) = (read(os.path.join(folder, of, script + '.txt')) for of in ('answer', 'ours'))
        for s in sorted({s for _, s in apple}, key=len):
            a, b = (apple[font, s] - ours[font, s] for font in ('17', 'bold'))
            usual, bold = found(s, widths) or (0, 0)
            if max(abs(a - usual), abs(b - usual - (bold - usual) * by)) > LEAST:
                widths[s] = (a, round(a + (b - a) / by))
        for p in sorted(re.search(r'let %sPairs = """\n(.*?)\n"""' % script, asked, re.S).group(1).split(), key=len):
            s, c = p.split('|')
            v, usual = near.get(p, 0) - close.get(p, 0), (found(s, {k[:-1]: v for k, v in pairs.items() if k[-1] == c}) or (0,))[0]
            if abs(v - usual) > LEAST:
                pairs[s + c] = (v, v)
    others, close = os.path.join(folder, 'answer', 'others.txt'), read(os.path.join(folder, 'ours', 'others.txt'))[1]
    for p, v in read(others)[1].items():
        v -= close.pop(p, 0)
        if abs(v) > LEAST:
            pairs[p.replace('|', '')] = (v, v)
    pairs |= {p.replace('|', ''): (-v, -v) for p, v in close.items()}
    said = {tuple(k.split(' arab ')): v.split() for k, _, v in (line.partition(': ') for line in open(others)) if ' arab ' in k}
    for (font, front), all in said.items():
        for c, a, b in zip(ARABIC, all, said['bold', front]):
            if font == '17' and max(abs(int(a)), abs(int(b))) > LEAST:
                pairs[front.replace('\u0628', '\u0640') + chr(c)] = (int(a), round(int(a) + (int(b) - int(a)) / BOLD))
    a, b = pack(widths), pack(pairs)
    write('widths', a)
    write('pairs', b)
    print(len(widths), 'syllables in', len(a), 'letters,', len(pairs), 'pairs in', len(b))


if __name__ == '__main__':
    main()
