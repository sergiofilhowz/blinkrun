#!/usr/bin/env python3
"""Writes modules/CoreText/Written.swift: how wide signs that are emoji are where U+FE0E says that they are to be letters.

An iPhone takes them out of fonts that we don't have. A simulator was asked, for each, how far the pen goes on after it alone, with
U+FE0E and with U+FE0F, at 17 points in the system's fonts and Helvetica; no outline leaves it. A line of what it said:

    203c text 17 23.000 9.452 23.000 | 17 bold ... | Helvetica 17 9.446 9.446 22.000 | serif 17 ...

    python3 tools/written.py signs.txt
"""
import os
import re
import sys


def main():
    rows = []
    for line in open(sys.argv[1]):
        m = re.match(r'([0-9a-f]+) (?:text|picture) (.*)', line)
        if not m:
            continue
        all = {}
        for part in m[2].split(' | '):
            *name, bare, written, _ = part.split()
            all[' '.join(name)] = (float(bare), float(written))
        all = [all[k] for k in ('17', 'serif 17', 'mono 17', 'Helvetica 17')]
        # Where nothing makes a letter of it, and where it is never a picture, there is nothing to say.
        if all[0][1] == 23 or not any(bare in (22, 23) for bare, _ in all):
            continue
        pictures = sum(1 << i for i, (bare, _) in enumerate(all) if bare in (22, 23))
        rows.append(' '.join([m[1], str(pictures)] + [str(round(w / 17 * 2048)) for _, w in all]))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText', 'Written.swift')
    with open(out, 'w') as f:
        f.write('''import CoreGraphics

// Written by tools/written.py: how wide signs that are emoji are where U+FE0E says that they are to be letters.

enum Written {
    /// Where its letters stand.
    enum Place: Int { case usual, serif, mono, other }
    /// In 2048ths of the size, by place, and a bit for each in which it is a picture if nothing is said.
    static let all: [UInt32: (pictures: Int, widths: [CGFloat])] = {
        var out: [UInt32: (pictures: Int, widths: [CGFloat])] = [:]
        for one in text.split(separator: ",") {
            let n = one.split(separator: " "), w = n.dropFirst().map { Int($0)! }
            out[UInt32(n[0], radix: 16)!] = (w[0], w.dropFirst().map { CGFloat($0) })
        }
        return out
    }()
    private static let text = """
''')
        line = '        '
        for r in rows:
            if len(line) + len(r) > 170:
                f.write(line + '\\\n')
                line = '        '
            line += r + ','
        f.write(line.rstrip(',') + '\n        """\n}\n')


main()
