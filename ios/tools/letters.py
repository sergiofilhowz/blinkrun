#!/usr/bin/env python3
"""Writes modules/CoreText/Letters.swift: how wide the letters of the system's font are.

An iPhone's own font isn't free to use. Inter is (SIL Open Font License 1.1, https://github.com/rsms/inter) and is close to
it: these are its widths, at two optical sizes and four weights. The heights in CoreText/Font.swift are the iPhone's, so a
line is as high here as there; a line of text comes out up to a few points longer or shorter.

    python3 -m venv v && v/bin/pip install fonttools
    v/bin/python -I tools/letters.py 'Inter[opsz,wght].ttf'       # from github.com/google/fonts, ofl/inter
"""
import base64
import os
import struct
import sys

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

RANGES = [(0x20, 0x180), (0x370, 0x400), (0x400, 0x460), (0x2010, 0x2050), (0x20A0, 0x20C0), (0x2190, 0x2200)]
SIZES, WEIGHTS = (14, 32), (400, 500, 600, 700)


def widths(path, size, weight):
    font = instantiateVariableFont(TTFont(path), {'opsz': size, 'wght': weight})
    names, table, em = font.getBestCmap(), font['hmtx'], font['head'].unitsPerEm
    return [round(table[names[c]][0] * 2048 / em) if c in names else 0 for a, b in RANGES for c in range(a, b)]


def main():
    all_ = [w for size in SIZES for weight in WEIGHTS for w in widths(sys.argv[1], size, weight)]
    text = base64.b64encode(struct.pack(f'<{len(all_)}H', *all_)).decode()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Letters.swift')
    with open(out, 'w') as f:
        f.write('import Foundation\n\n// Written by tools/letters.py: the widths of the letters of Inter, Copyright 2020 The Inter Project Authors, under the SIL\n// Open Font License 1.1. In 2048ths of the size, by optical size, weight and letter; 0 where it has none.\n\nenum Letters {\n')
        f.write(f"    static let ranges: [Range<UInt32>] = [{', '.join(f'0x{a:X}..<0x{b:X}' for a, b in RANGES)}]\n")
        f.write(f'    static let sizes: [CGFloat] = [{", ".join(map(str, SIZES))}], weights: [CGFloat] = [{", ".join(map(str, WEIGHTS))}], count = {len(all_) // len(SIZES) // len(WEIGHTS)}\n')
        f.write('    static let widths: [UInt16] = { let d = [UInt8](Data(base64Encoded: text)!); return stride(from: 0, to: d.count, by: 2).map { UInt16(d[$0]) | UInt16(d[$0 + 1]) << 8 } }()\n')
        f.write('    private static let text = """\n' + '\n'.join('        ' + text[i:i + 180] + '\\' for i in range(0, len(text), 180)) + '\n\n        """\n}\n')


main()
