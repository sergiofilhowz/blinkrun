#!/usr/bin/env python3
"""Writes modules/CoreText/FaceTables.swift: the fonts that an iPhone has by name, with the numbers that lay out text with them.

None of these fonts is ours to give away, and nothing of them is in here but what anybody may measure: their names, how high and how
far apart their lines are, how far the pen goes on after a letter, and how near pairs of letters stand. The simulator says it all in
lines of text:

    letters 32 33 …                 the letters that were asked for
    pairs 65 66 …                   those whose pairs were
    font family|name|full name|style|upm … up … down … lead … line … cap … x … slant … under … … weight … width … lean … traits …
    wide 277.83 …                   at 1000 points, by the letters above; - where the font lacks one
    near 65,86,-74 …                pairs, and by how much they stand nearer together
    families …, …                   those that it lists: one that isn't among them is found by its name, and never named

    python3 tools/faces.py answer.txt …
"""
import base64
import os
import struct
import sys
import unicodedata

NONE = 0xFFFF


def base(c):
    """The letter that one with a mark is made of: it is nearly always as wide."""
    d = unicodedata.normalize('NFD', chr(c))
    return ord(d[0]) if len(d) > 1 else None


def ranges(numbers):
    out = []
    for n in numbers:
        if out and out[-1][1] == n:
            out[-1][1] = n + 1
        else:
            out.append([n, n + 1])
    return out


def main():
    letters, close, faces, listed = [], [], [], None
    for line in [line for name in sys.argv[1:] for line in open(name, encoding='utf-8')]:
        kind, _, rest = line.rstrip('\n').partition(' ')
        if kind == 'letters':
            letters = [int(x) for x in rest.split()]
        elif kind == 'pairs':
            close = [int(x) for x in rest.split()]
        elif kind == 'font':
            names = rest.split('|')
            words = names[4].split()
            said, last = {}, None
            for w in words:
                if w[0].isalpha():
                    last = w
                    said[w] = []
                else:
                    said[last].append(float(w))
            faces.append({'names': names[:4], 'said': said, 'near': ''})
        elif kind == 'wide':
            faces[-1]['wide'] = [None if x == '-' else float(x) for x in rest.split()]
        elif kind == 'near':
            faces[-1]['near'] = rest
        elif kind == 'families':
            listed = set(rest.split(', '))
    place = {c: i for i, c in enumerate(letters)}
    bases = [place.get(base(c), i) if base(c) else i for i, c in enumerate(letters)]
    lines, wide, near, had = [], [], [], {}
    for f in faces:
        s = f['said']
        one = [s['upm'][0], s['up'][0], -s['down'][0], s['lead'][0], s['cap'][0], s['x'][0], s['slant'][0], *s['under'], s['weight'][0], s['width'][0], s['lean'][0], s['traits'][0]]
        n = [NONE if w is None else min(NONE - 1, round(w * 16.384)) for w in f['wide']]
        own = [i for i in range(len(n)) if bases[i] == i or n[bases[i]] != n[i]]
        bits = bytearray((len(n) + 7) // 8)
        for i in own:
            bits[i // 8] |= 1 << i % 8
        data = base64.b64encode(bytes(bits) + struct.pack(f'<{len(own)}H', *(n[i] for i in own))).decode()
        if data not in had:
            had[data] = len(wide)
            wide.append(data)
        rows = {}
        for p in f['near'].split():
            a, b, k = (int(x) for x in p.split(','))
            rows.setdefault(close.index(a), []).append(bytes([close.index(b)]) + (struct.pack('<b', k) if abs(k) < 128 else struct.pack('<bh', -128, k)))
        pairs = b''.join(bytes([a, len(r)]) + b''.join(r) for a, r in sorted(rows.items()))
        text = base64.b64encode(pairs).decode()
        if text not in near:
            near.append(text)
        lines.append('|'.join(f['names']) + '|' + ' '.join(f'{x:.10g}' for x in one) + f'|{had[data]}|{near.index(text)}' + ('|hidden' if listed is not None and f['names'][0] not in listed else ''))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'FaceTables.swift')
    with open(out, 'w', encoding='utf-8') as f:
        w = f.write
        w("// Written by tools/faces.py: the fonts that an iPhone has by name, as its simulator measures them.\n\nenum FaceTables {\n")
        w('    /// What the letters of a table are: from where to where, one after the other. Then for each the one it is as wide as, unless a font says otherwise.\n')
        w(f"    static let ranges: [UInt32] = [{', '.join(f'0x{a:X}, 0x{b:X}' for a, b in ranges(letters))}]\n")
        w(f"    static let bases: [UInt16] = [{', '.join(map(str, bases))}]\n")
        w('    /// The letters whose pairs were measured.\n')
        w(f"    static let close: [UInt16] = [{', '.join(map(str, close))}]\n")
        w('    /// Family, name, full name, style; units, up, down, between lines, capitals, small letters, angle, the line under words and how thick it is, weight, width, lean, traits, all at 1000 points; which widths, which pairs; and whether it is found by its name alone.\n')
        w('    static let faces = """\n' + ''.join(f'        {x}\n' for x in lines) + '        """\n')
        w('    /// Which letters have a width of their own, a bit for each, and then those, in 16384ths of the size.\n')
        w('    static let wide: [String] = [\n' + ''.join(f'        "{x}",\n' for x in wide) + '    ]\n')
        w('    /// Of each first letter: which it is, how many follow, and of each which that is and by how many thousandths of the size it stands nearer or farther: in two bytes more where that is -128.\n')
        w('    static let near: [String] = [\n' + ''.join(f'        "{x}",\n' for x in near) + '    ]\n}\n')
    print(f'{len(faces)} fonts, {len(wide)} tables of widths, {len(near)} of pairs, {os.path.getsize(out) // 1024} KB')


if __name__ == '__main__':
    main()
