#!/usr/bin/env python3
"""Writes modules/CoreText/Forms.swift: how wide slanted letters are, those of Hebrew, and those of Arabic in each of their forms.

tools/forms.swift asks Apple's simulator how far the pen goes on after each; no outline leaves it.

    python3 tools/forms.py forms.txt
"""
import base64
import os
import struct
import sys

ORDER = [(w, s) for s in ('17', '28') for w in ('ultraLight', 'regular', 'black')]
FORMS = ('alone', 'first', 'middle', 'last')


def main():
    read = {}
    for line in open(sys.argv[1]):
        kind, *rest = line.split()
        if kind in ('slanted', 'hebrew'):
            read[kind, rest[0], rest[1]] = [int(v) for v in rest[2:]]
        elif kind in ('arabic', 'lam'):
            read[kind, rest[0], rest[1], rest[2]] = [int(v) for v in rest[3:]]

    def table(values, kind):
        t = base64.b64encode(struct.pack(f'<{len(values)}{kind}', *values)).decode()
        return 'Letters.numbers("""\n' + '\n'.join('        ' + t[i:i + 180] + '\\' for i in range(0, len(t), 180)) + '\n\n        """)'

    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Forms.swift')
    with open(out, 'w') as f:
        w = f.write
        w('import Foundation\n\n// Written by tools/forms.py: how wide slanted letters are, those of Hebrew and those of Arabic, as an iPhone\'s simulator says.\n// In 16384ths of the size, as in Letters.swift: ultra light, regular and black for small letters, then for large ones.\n\nenum Forms {\n')
        w('    /// How much wider each letter from a space on is when it leans, as numbers that may be below zero.\n')
        w('    static let slanted = ' + table([v for o in ORDER for v in read['slanted', *o]], 'h') + '\n')
        w('    /// From 0x5D0 on.\n')
        w('    static let hebrew = ' + table([v for o in ORDER for v in read['hebrew', *o]], 'H') + '\n')
        w('    /// From 0x60C on: all that stand alone, then as the first of a word, in the middle of one and as its last. After them come a lam and its\n    /// alef that are one letter, alone and as the last of a word.\n')
        w('    static let arabic = ' + table([v for o in ORDER for v in [x for form in FORMS for x in read['arabic', form, *o]] + [read['lam', form, *o][3] for form in ('alone', 'last')]], 'H') + '\n')
        w('}\n')


main()
