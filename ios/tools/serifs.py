#!/usr/bin/env python3
"""Writes modules/CoreText/Serifs.swift: how wide the Greek and Cyrillic letters of the system's font with serifs are, and how much wider its slanted ones.

An answer of Apple's simulator says it (small.txt, body.txt, title.txt and large.txt: 11, 17, 28 and 48 points): a line has a look, a letter, where its ink
is and how wide it is, in thousandths of the size. A width is one at 17 points, and what comes to it by the size and by the weight, each by a straight line.

    python3 tools/serifs.py ANSWER-FOLDER
"""
import base64
import os
import struct
import sys

# How much of the large letters there is at a size, and what comes to all of them there, in 2048ths.
SIZES = {'small': (-0.5179, 20.71), 'body': (0, 0), 'title': (1, 0), 'large': (2.6096, 20.75)}


def fitted(points):
    n = len(points)
    mx, my = sum(x for x, _ in points) / n, sum(y for _, y in points) / n
    by = sum((x - mx) * (y - my) for x, y in points) / sum((x - mx) ** 2 for x, _ in points)
    return my - by * mx, by


def main(folder):
    said = {}
    for name, (large, more) in SIZES.items():
        for line in open(os.path.join(folder, name + '.txt'), encoding='utf-8').read().split('\n'):
            f = line.split(' ')
            if len(f) == 7:
                said.setdefault(f[1], {}).setdefault(f[0], []).append((large, float(f[6]) * 2.048 - more))
    leaning, upright, worst = [], [], 0
    for letter, looks in sorted(said.items()):
        of = {k: fitted(v) for k, v in looks.items()}
        worst = max([worst] + [abs(of[k][0] + of[k][1] * x - y) for k, v in looks.items() for x, y in v])

        def both(plain, bold):
            return [round(v * 8) for v in plain + [b - p for p, b in zip(plain, bold)]]
        # Two Ukrainian ones aren't in the slanted font.
        if len(looks) == 4:
            leaning.append((ord(letter), both(*([s - u for s, u in zip(of[a], of[b])] for a, b in (('slanted', 'regular'), ('boldslanted', 'bold'))))))
        # The Latin ones have a table already.
        if ord(letter) >= 0x180 and not 0x2010 <= ord(letter) < 0x2050:
            upright.append((ord(letter), both(list(of['regular']), list(of['bold']))))
    here = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'modules', 'CoreText', 'Serifs.swift')
    with open(here, 'w', encoding='utf-8') as out:
        out.write("""import Foundation

// Written by tools/serifs.py: how wide the Greek, Cyrillic and slanted letters with serifs of an iPhone are, as its simulator says.

struct Serifs {
    /// From where to where the letters are, one run after the other.
    let runs: [UInt32]
    /// Of each in eighths of 2048ths of the size: at 17 points, how much more at 28, and both again for what comes to them in bold.
    let table: [Int16]
    init(_ runs: [UInt32], _ table: String) { (self.runs, self.table) = (runs, Letters.numbers(table).map { Int16(bitPattern: $0) }) }
    func has(_ c: UInt32) -> Int? {
        var before = 0
        for i in stride(from: 0, to: runs.count, by: 2) {
            if c < runs[i] { return nil }
            if c < runs[i + 1] { return before + Int(c - runs[i]) }
            before += Int(runs[i + 1] - runs[i])
        }
        return nil
    }
    /// In 2048ths
    func width(_ c: UInt32, large: CGFloat, bold: CGFloat) -> CGFloat? {
        guard let i = has(c) else { return nil }
        func at(_ k: Int) -> CGFloat { CGFloat(table[i * 4 + k]) / 8 }
        return at(0) + at(1) * large + (at(2) + at(3) * large) * bold
    }
""")
        for name, what, rows in (('upright', 'How wide they are upright', upright), ('leaning', 'How much wider slanted ones are', leaning)):
            runs = []
            for code, _ in rows:
                if runs and runs[-1][1] == code:
                    runs[-1][1] += 1
                else:
                    runs.append([code, code + 1])
            data = base64.b64encode(b''.join(struct.pack('<4h', *v) for _, v in rows)).decode()
            out.write(f'    /// {what}\n    static let {name} = Serifs([' + ', '.join('0x%X' % v for run in runs for v in run) + '], """\n')
            out.write('\\\n'.join('        ' + data[i:i + 180] for i in range(0, len(data), 180)) + '\n        """)\n')
        out.write('}\n')
    print(len(leaning), 'slanted and', len(upright), 'upright ones, off by', round(worst, 3), 'at most,', os.path.getsize(here), 'bytes')


main(sys.argv[1])
