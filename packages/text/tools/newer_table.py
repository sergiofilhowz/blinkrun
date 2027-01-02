"""Writes src/unicode/newer_table.kova: how Unicode 17, which an iPhone has, differs from 16, which Chromium has and the other tables here are made of. From the
Unicode Character Database in ICU's data (Unicode License v3).

    python3 -I tools/newer_table.py <ICU's source/data/unidata> src/unicode/newer_table.kova

A character of 17 is described by an older one that is like it in all that is asked of a character here but its name, its number and its other case."""
import collections, sys

folder, out = sys.argv[1:]
M = 0x110000
FLAGS = 'Alpha Upper Lower Emoji EPres EBase DI Cased CI Bidi_M CWCF CWCM CWKCF CWL CWT CWU Dash Ext Gr_Base Gr_Ext IDS IDC XIDS XIDC UIdeo Term STerm SD QMark LOE Pat_Syn Dia'.split()
KINDS = 'gc ccc bc GCB WB SB lb ea'.split()
# Older ones that changed: no small letter any more, marks that came to be diacritics, letters that got a capital, one that doesn't go before others any more.
CHANGED = [0x295, 0x5A2, 0x5C5, 0x5C7, *range(0x1D9B, 0x1DBF), 0xA7D3, 0xA7D5, 0x11A3A]
# What a line is cut by has changed for others too; they aren't taken as models.
MOVED = [0x34F, 0x58A, 0x5BE, 0x1400, 0x2010, 0x2012, 0x2013, 0x2800, 0x2E17, 0x2E40, 0x2E5D, 0x10D6E, 0x10EAD, 0xB8]

def read(all, was):
    now = dict(was)
    for x in all:
        k, eq, v = x.partition('=')
        now[k.lstrip('-')] = v if eq else 'N' if x[0] == '-' else 'Y'
    return now

data, rows, defaults = [None] * M, [], {}
for l in open(folder + '/ppucd.txt', encoding='utf-8'):
    f = l.rstrip('\n').split(';')
    if f[0] == 'defaults': defaults = read(f[2:], {'ccc': '0', 'gc': 'Cn'})
    if f[0] not in ('block', 'cp', 'unassigned'): continue
    a, _, b = f[1].partition('..'); a, b = int(a, 16), int(b or a, 16)
    if f[0] == 'block':
        p = read(f[2:], defaults)
        for c in range(a, b + 1): data[c] = p
    else: rows.append((a, b, f[2:], f[0] == 'cp'))
for a, b, all, known in rows:
    p = read(all, data[a] if known and data[a] else defaults)
    for c in range(a, b + 1): data[c] = p
data = [d or defaults for d in data]

key = lambda c, n: tuple(data[c].get(k, '') for k in KINDS) + tuple(data[c].get(k, 'N') for k in FLAGS[:n])
new = {c for c in range(M) if data[c].get('age') == '17.0'} | set(CHANGED)
like = {}
for n in (len(FLAGS), len(FLAGS) - 1, 9):
    for c in range(M):
        if c not in new and c not in MOVED and not 0xD800 <= c < 0xE000: like.setdefault((n, key(c, n)), c)
ranges = []
for c in sorted(new):
    m = next(like[n, key(c, n)] for n in (len(FLAGS), len(FLAGS) - 1, 9) if (n, key(c, n)) in like)
    if ranges and ranges[-1][1] == c - 1 and ranges[-1][2] == m: ranges[-1][1] = c
    else: ranges.append([c, c, m])

def stretches(test, free):
    """Where `test` holds, over characters for which it doesn't matter."""
    got, end = [], -1
    for c in range(M):
        if test(c):
            if got and end == c - 1: got[-1][1] = c
            else: got.append([c, c])
            end = c
        elif free(c) and end == c - 1: end = c
    return got
conjunct = lambda c: data[c].get('InCB', 'None')
consonants = stretches(lambda c: conjunct(c) == 'Consonant', lambda c: data[c]['gc'] == 'Cn')
linkers = stretches(lambda c: conjunct(c) == 'Linker', lambda c: False)
pictures = stretches(lambda c: data[c].get('ExtPict', 'N') == 'Y', lambda c: False)

# Numbers: what kind (1 decimal, 2 a digit, 3 another), and what the first of a stretch is, by how much each next one is more, all divided by the last.
numbers, far = [], {}
for c in range(M):
    kind = {'De': 1, 'Di': 2, 'Nu': 3}.get(data[c].get('nt'))
    if not kind: continue
    n, _, d = data[c]['nv'].partition('/'); n, d = int(float(n)), int(d or 1)
    r = numbers[-1] if numbers else None
    if r and r[1] == c - 1 and r[2] == kind and r[5] == d and (r[0] == r[1] or n == r[3] + r[4] * (c - r[0])) and not (kind == 1 and n == 0) and max(n, r[3]) < 10**8: r[4] = n - (r[3] + r[4] * (r[1] - r[0])); r[1] = c
    else: numbers.append([c, c, kind, n, 0, d])
for r in numbers:
    # A hundred million and more: with what ten is raised to.
    if r[3] % 10**4 == 0 and r[3] >= 10**8 and r[0] == r[1]:
        while r[3] % 10 == 0: r[3] //= 10; r[2] += 10
ideographs = stretches(lambda c: data[c].get('Ideo', 'N') == 'Y', lambda c: False)
hexed = lambda n: f'0x{n:X}'
with open(out, 'w') as f:
    f.write('// Made by tools/newer_table.py from the Unicode Character Database 17.0.0: see there.\n\n')
    for name, why, rows in [('NEWER', 'Characters of Unicode 17, as first and last ones, and an older one that each is like', ranges), ('NEWER_CONSONANTS', 'Consonants that a sign may tie to the next, as first and last ones', consonants),
                            ('NEWER_LINKERS', 'The signs that do', linkers), ('NEWER_PICTURES', 'Characters that a joiner makes one picture of', pictures), ('IDEOGRAPHS', 'Ideographs', ideographs)]:
        flat = [hexed(x) for r in rows for x in r]
        f.write(f'// {why}\nconst {name}: [{len(flat)}]u32 = [{", ".join(flat)}]\n\n')
    flat = [str(x) for r in numbers for x in r]
    f.write(f'// Numbers, six for a stretch: the first one and the last, the kind (1 decimal, 2 a digit, 3 another, and ten for each nought to be added), the first one\'s number, by how much each next one is more, and what\n// all are divided by\npub const NUMBERS: [{len(flat)}]i32 = [{", ".join(flat)}]\n')
print({n: len(r) for n, r in [('newer', ranges), ('consonants', consonants), ('linkers', linkers), ('pictures', pictures), ('numbers', numbers), ('ideographs', ideographs)]})
