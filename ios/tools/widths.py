#!/usr/bin/env python3
"""Writes modules/CoreText/Widths.swift: how wide the system's letters are with another `UIFont.Width`.

An answer of Apple's simulator says it, in two files: widths.txt has a line for each width, weight and size with the width of every
letter in 2048ths of the size, and pairs.txt a line for each width and letter with the letters that stand nearer to it, or farther.

    python3 tools/widths.py ANSWER-FOLDER
"""
import base64
import os
import re
import struct
import sys

LETTERS = [*range(0x21, 0x7F), *range(0xA1, 0x180), 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x20AC, 0x2122, 0x20, *range(0x391, 0x3A2), *range(0x3A3, 0x3CA), *range(0x410, 0x450)]
RANGES = [(0x20, 0x7F), (0xA1, 0x180), (0x391, 0x3CA), (0x410, 0x450), (0x2013, 0x2027), (0x20AC, 0x20AD), (0x2122, 0x2123)]
WIDTHS = ['compressed', 'condensed', 'expanded']


def text(data):
    t = base64.b64encode(data).decode()
    return '"""\n' + '\n'.join('        ' + t[i:i + 180] + '\\' for i in range(0, len(t), 180)) + '\n\n        """'


def main():
    wide = {}
    for line in open(os.path.join(sys.argv[1], 'widths.txt')):
        p = line.split(': ')
        k = tuple(p[0].split(' ')[:3])
        if k[0] in WIDTHS:
            wide[k] = dict(zip(LETTERS, map(int, p[1].split())))
    tables = [[round(wide[w, weight, size].get(c, 0) * 8) for a, b in RANGES for c in range(a, b)] for w in WIDTHS for size in ('17', '28') for weight in ('ultraLight', 'regular', 'black')]
    pairs = [[], [], []]
    for line in open(os.path.join(sys.argv[1], 'pairs.txt')):
        w, rest = line.rstrip('\n').split(' ', 1)
        if w in WIDTHS:
            for m in re.finditer(r'(\S)(-?\d+)(?: |$)', rest[2:]):
                k = max(-127, min(127, round(int(m.group(2)) / 2)))
                if k:
                    pairs[WIDTHS.index(w)].append((ord(rest[0]), ord(m.group(1)), k))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Widths.swift')
    with open(out, 'w') as f:
        f.write('''import Foundation

// Written by tools/widths.py: how wide the system's letters are where a font is wider or narrower than usual, as an iPhone's simulator says.

enum Widths {
    /// What the letters of a table are: from where to where, one after the other.
    static let ranges: [UInt32] = [%s]
    /// Compressed, condensed and expanded, each as in Letters.swift: ultra light, regular and black for small letters, then for large ones.
    static let all = [
%s    ]
    /// Pairs that stand nearer together or farther apart, for each width: both letters, and by how many 1024ths of the size.
    static let pairs: [[UInt16: Int8]] = [
%s    ].map { t in
        let d = [UInt8](Data(base64Encoded: t)!)
        return Dictionary(uniqueKeysWithValues: stride(from: 0, to: d.count, by: 3).map { (UInt16(d[$0]) << 8 | UInt16(d[$0 + 1]), Int8(bitPattern: d[$0 + 2])) })
    }
}
''' % (', '.join(f'0x{a:X}, 0x{b:X}' for a, b in RANGES),
       ''.join('        Letters.numbers(' + text(b''.join(struct.pack(f'<{len(v)}H', *v) for v in tables[i * 6:i * 6 + 6])) + '),\n' for i in range(3)),
       ''.join('        ' + text(b''.join(struct.pack('<BBb', *p) for p in q)) + ',\n' for q in pairs)))


main()
