#!/usr/bin/env python3
"""Writes the table of modules/CoreText/Designs.swift: how wide signs are in the rounded form of the system's font, in the one with serifs, in that one leaning and in the usual one leaning.

Answers of Apple's simulator say it, a text for each (rounded, serif, slanted): `signs …` in hexadecimal and then `<weight> <size> own …`, how wide each is in 2048ths of the size; what comes after
`leaning` in the one with serifs leans. They are put down as what they are at three weights and two sizes, and what is between is taken from those as everywhere else (Font.swift, Letters.swift).

    python3 tools/designs.py FOLDER-OF-THE-ANSWER
"""
import os
import re
import sys
import textwrap

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'modules', 'CoreText')
# Where the weights are between ultra light, regular and black, as Font.swift has it
USUAL = {'ultraLight': 0, 'light': 0.659, 'regular': 1, 'medium': 1.183, 'semibold': 1.317, 'bold': 1.5, 'black': 2}
SERIF = {'ultraLight': 1, 'light': 1, 'regular': 1, 'medium': 1.1806, 'semibold': 1.3144, 'bold': 1.5131, 'black': 2}
LEANING = SERIF | {'medium': 1}
SPACES = {'2007', '2009', '200a', '202f', '2190', '2192'}


def sizes(name):
    text = re.search(r'static let %sSizes: .*? = \[(.*)\]' % name, open(os.path.join(HERE, 'Letters.swift')).read()).group(1)
    return [tuple(map(float, one.split(', '))) for one in re.findall(r'\((.*?)\)', text)]


def placed(size, all):
    i = next((i for i, one in enumerate(all) if one[0] >= size), None)
    if not i:
        one = all[-1] if i is None else all[0]
        return one[1], one[2] + int(one[3])
    a, b = all[i - 1], all[i]
    part = (size - a[0]) / (b[0] - a[0])
    return a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part + int(a[3] + (b[3] - a[3]) * part)


def solve(rows, values):
    n = len(rows[0])
    m = [[sum(r[i] * r[j] for r in rows) + (1e-9 if i == j else 0) for j in range(n)] + [sum(r[i] * v for r, v in zip(rows, values))] for i in range(n)]
    for i in range(n):
        k = max(range(i, n), key=lambda k: abs(m[k][i]))
        m[i], m[k] = m[k], m[i]
        for j in range(n):
            if j != i:
                f = m[j][i] / m[i][i]
                m[j] = [a - f * b for a, b in zip(m[j], m[i])]
    return [m[i][n] / m[i][i] for i in range(n)]


def read(path):
    out, signs, leans = {}, [], False
    for line in open(path):
        t = line.split()
        if t[:1] == ['signs']:
            signs = t[1:]
        elif t[:1] == ['leaning']:
            leans = True
        elif len(t) > 3 and t[2] == 'own':
            for c, w in zip(signs, t[3:]):
                out[leans, c, t[0], float(t[1])] = float(w)
    return out


def table(all, leans, weights, steps, without=()):
    lines, worst = [], 0
    for c in dict.fromkeys(k[1] for k in all):
        if c == '30' or c in without:
            continue
        rows, values = [], []
        for (l, d, weight, size), w in all.items():
            if (l, d) == (leans, c):
                (large, more), at = placed(size, steps), weights[weight]
                by = [max(0, 1 - at), 1 - abs(1 - at), max(0, at - 1)]
                rows.append([b * (1 - large) for b in by] + [b * large for b in by])
                values.append(w - more)
        found = [round(v, 1) for v in solve(rows, values)]
        worst = max(worst, max(abs(sum(a * b for a, b in zip(r, found)) - v) for r, v in zip(rows, values)))
        lines.append(c + ':' + ','.join('%g' % v for v in found))
    print(len(lines), 'signs, off by', round(worst, 1), 'at most')
    return ' '.join(lines)


def main():
    at = sys.argv[1]
    rounded, serif, slanted = (read(os.path.join(at, n + '.txt')) for n in ('rounded', 'serif', 'slanted'))
    found = {
        'rounded': table(rounded, False, USUAL, sizes('rounded')), 'serif': table(serif, False, SERIF, sizes('serif'), SPACES),
        'leaning': table(serif, True, LEANING, sizes('serif'), SPACES), 'slanted': table(slanted, False, USUAL, sizes('system')),
    }
    path = os.path.join(HERE, 'Designs.swift')
    s = open(path).read()
    for name, text in found.items():
        s, n = re.subn(r'(static let %s = read\("""\n).*?( {8}""")' % name, lambda m: m.group(1) + ''.join(' ' * 8 + one + ' \\\n' for one in textwrap.wrap(text, 240)) + '\n' + m.group(2), s, flags=re.S)
        assert n == 1
    open(path, 'w').write(s)


if __name__ == '__main__':
    main()
