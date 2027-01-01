#!/usr/bin/env python3
"""Writes modules/CoreText/Signs.swift: how wide signs, emoji and the squares of East Asia are.

The system's fonts lack most of them, and an iPhone takes them out of other fonts. tools/signs.swift asks Apple's simulator how far
the pen goes on after each; no outline leaves it.

    python3 tools/signs.py signs.txt
"""
import base64
import os
import struct
import sys

FIRST, LAST = 0x2100, 0x2C00
EMOJI = 0xFFFF


def main():
    signs, mono, sizes = {}, {}, {}
    for line in open(sys.argv[1]):
        kind, at, *rest = line.split()
        if kind in ('sign', 'mono'):
            font, wide = rest[0], float(rest[1])
            (signs if kind == 'sign' else mono)[int(at)] = EMOJI if 'Emoji' in font else 0 if font == 'LastResort' else round(wide / 17 * 16384)
        elif kind != 'other':
            sizes.setdefault(kind, []).append((float(at), float(rest[0]), float(rest[1]), float(rest[2]), float(rest[5])))

    def table(d):
        t = base64.b64encode(struct.pack(f'<{LAST - FIRST}H', *(d.get(c, 0) for c in range(FIRST, LAST)))).decode()
        return '"""\n' + '\n'.join('        ' + t[i:i + 180] + '\\' for i in range(0, len(t), 180)) + '\n\n        """'

    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Signs.swift')
    with open(out, 'w') as f:
        w = f.write
        w('import CoreGraphics\n\n// Written by tools/signs.py: how wide signs, emoji and the squares of East Asia are, as an iPhone\'s simulator says.\n\nenum Signs {\n')
        w(f'    static let first: UInt32 = 0x{FIRST:X}, emoji: UInt16 = 0x{EMOJI:X}\n')
        w('    /// In 16384ths of the size, from `first` on: 0 where no font has the sign. Beside the system\'s letters, then beside those that are all as wide.\n')
        w('    static let signs = Letters.numbers(' + table(signs) + ')\n')
        w('    static let mono = Letters.numbers(' + table(mono) + ')\n')
        w('    /// By size, how far the pen goes on after an emoji, beside the system\'s letters and beside others, and how far from the pen its picture is.\n')
        w('    static let pictures: [(size: CGFloat, system: CGFloat, other: CGFloat, from: CGFloat, fromOther: CGFloat)] = [' + ', '.join(f'({s:g}, {a:g}, {b:g}, {x:.3g}, {y:.3g})' for s, a, b, x, y in sizes['emoji']) + ']\n')
        for name, kind in (('squares', 'square'), ('kana', 'kana')):
            w(f'    /// By size, how wide one is beside the system\'s letters, as a part of the size. Beside others it is as wide as the size.\n')
            w(f'    static let {name}: [(size: CGFloat, part: CGFloat)] = [' + ', '.join(f'({s:g}, {a / s:.4f})' for s, a, *_ in sizes[kind]) + ']\n')
        w('}\n')


main()
