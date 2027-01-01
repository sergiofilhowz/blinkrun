#!/usr/bin/env python3
"""Writes modules/CoreText/Letters.swift: how wide the letters of the system's fonts are.

An iPhone's own fonts aren't free to use, but how far the pen goes on after a letter is a number that anybody may measure. The
gallery (gallery/App/Measures.swift) asks Apple's simulator for them and writes letters.json; no outline leaves it.

What it says there comes to little: a letter is as wide as between three weights (ultra light, regular, black) and two optical
sizes (up to 17 points, from 28 on), and to that comes a space that the size alone says. Kerning is given for pairs of letters
at both sizes, regular and bold.

    python3 tools/letters.py letters.json
"""
import base64
import json
import os
import struct
import sys

RANGES = [(0x20, 0x180), (0x370, 0x400), (0x400, 0x460), (0x2010, 0x2050), (0x2070, 0x2095), (0x20A0, 0x20C0), (0x2100, 0x2150), (0x2190, 0x2200), (0x2200, 0x2300), (0x2460, 0x2500), (0x2500, 0x2600)]
FEW = 'nHo e0i'


def main():
    read = json.load(open(sys.argv[1]))
    letters = read['letters']
    place = {c: i for i, c in enumerate(letters)}

    def units(design, weight, size):
        """The advances in 2048ths of the size, by letter."""
        one = read[f'{design} {weight} {size}']['advances']
        which = letters if len(one) > len(FEW) else [ord(c) for c in FEW]
        return {c: a * 2048 / size for c, a in zip(which, one) if a >= 0}

    def whole(design, weight, size, ranges):
        a = units(design, weight, size)
        return [round(a.get(c, 0) * 8) for lo, hi in ranges for c in range(lo, hi)]

    def spaces(design, near, far):
        """For each size how far it is from one optical size to the other, and the space that comes to all letters."""
        text, display = units(design, 'regular', near), units(design, 'regular', far)
        a, b = ord('H'), ord(' ')
        out = []
        for size in sorted(int(k.split()[2]) for k in read if k.startswith(f'{design} regular ')):
            here = units(design, 'regular', size)
            gap = (display[a] - text[a]) - (display[b] - text[b])
            t = 0 if abs(gap) < 1 else min(1, max(0, ((here[a] - text[a]) - (here[b] - text[b])) / gap))
            out.append((size, round(t, 4), round(here[a] - text[a] - (display[a] - text[a]) * t, 2)))
        return out

    pairs = {}
    for i, name in enumerate(['regular 17', 'regular 28', 'bold 17', 'bold 28']):
        for both, k in read['pairs ' + name].items():
            pairs.setdefault(both, [0, 0, 0, 0])[i] = max(-128, min(127, round(k * 2048 / int(name.split()[1]) / 4)))

    def text(data):
        t = base64.b64encode(data).decode()
        return '"""\n' + '\n'.join('        ' + t[i:i + 180] + '\\' for i in range(0, len(t), 180)) + '\n\n        """\n'

    latin = [(0x20, 0x180), (0x2010, 0x2050)]
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Letters.swift')
    with open(out, 'w') as f:
        w = f.write
        w('import Foundation\n\n// Written by tools/letters.py: how wide the letters of an iPhone\'s own fonts are, as its simulator says.\n\nenum Letters {\n')
        w('    /// What the letters of a table are: from where to where, one after the other.\n')
        w(f"    static let ranges: [UInt32] = [{', '.join(f'0x{a:X}, 0x{b:X}' for a, b in RANGES)}], latin: [UInt32] = [{', '.join(f'0x{a:X}, 0x{b:X}' for a, b in latin)}]\n")
        w('    /// In 16384ths of the size, 0 where the font has no such letter: ultra light, regular and black for small letters, then for large ones.\n')
        data = b''.join(struct.pack(f'<{len(v)}H', *v) for v in [whole('default', weight, size, RANGES) for size in (17, 28) for weight in ('ultraLight', 'regular', 'black')])
        w('    static let system = numbers(' + text(data)[:-1].replace('\n        """', '\n        """)', 1) + '\n')
        data = b''.join(struct.pack(f'<{len(v)}H', *v) for v in [whole('serif', weight, size, latin) for size in (17, 28) for weight in ('ultraLight', 'regular', 'black')])
        w('    static let serif = numbers(' + text(data)[:-1].replace('\n        """', '\n        """)', 1) + '\n')
        w('    /// By size: the part of the way from small letters to large ones, and what comes to every width, in 2048ths.\n')
        for name, design, near, far in (('systemSizes', 'default', 17, 28), ('serifSizes', 'serif', 17, 28)):
            w(f"    static let {name}: [(size: CGFloat, large: CGFloat, more: CGFloat)] = [{', '.join(f'({s}, {t:g}, {k:g})' for s, t, k in spaces(design, near, far))}]\n")
        # The rounded letters are the large ones at every size.
        n = ord('H')
        rounded = [(int(k.split()[2]), units('rounded', 'regular', int(k.split()[2]))[n] - units('default', 'regular', 28)[n]) for k in read if k.startswith('rounded regular ')]
        w(f"    static let roundedSizes: [(size: CGFloat, large: CGFloat, more: CGFloat)] = [{', '.join(f'({s}, 1, {k:g})' for s, k in sorted(rounded))}]\n")
        w('    /// Pairs that stand nearer together or farther apart: both letters, then by how much, in 512ths, small and regular, large and regular, small and bold, large and bold.\n')
        data = b''.join(struct.pack('<HH4b', ord(p[0]), ord(p[1]), *k) for p, k in sorted(pairs.items()) if any(k))
        w('    static let pairs: [UInt32: [Int8]] = {\n        let d = numbers(' + text(data)[:-1].replace('\n        """', '\n        """)', 1) + '\n')
        w('        var out: [UInt32: [Int8]] = [:]\n        for i in stride(from: 0, to: d.count, by: 4) { out[UInt32(d[i]) << 16 | UInt32(d[i + 1])] = [d[i + 2], d[i + 3]].flatMap { [Int8(truncatingIfNeeded: $0), Int8(truncatingIfNeeded: $0 >> 8)] } }\n        return out\n    }()\n')
        w('    static func numbers(_ text: String) -> [UInt16] { let d = [UInt8](Data(base64Encoded: text)!); return stride(from: 0, to: d.count, by: 2).map { UInt16(d[$0]) | UInt16(d[$0 + 1]) << 8 } }\n}\n')


main()
