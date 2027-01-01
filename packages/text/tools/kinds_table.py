"""Writes data/kinds.bin: every property that Unicode gives its characters and that has a few values, from the Unicode Character Database in ICU's data
(Unicode License v3).

    python3 -I tools/kinds_table.py <ICU's source/data/unidata> data/kinds.bin

Each property is a part, a frame of Zstandard without its first four bytes: how many parts there are and where each starts, and after the last one where it ends,
are two and three bytes, the lowest first. Part 0 has a line for each of the others, in their order, with the names of the property, in small letters and
without `_`. A part has a line for each value: its names, and the characters that have it, as the numbers (base 36) between where a stretch starts and where it is over.
What is yes or no is all in the last part, by its own name."""
import re, sys
import compression.zstd as zstd

folder, out = sys.argv[1:]
LAST = 0x110000
WANTED = 'sc scx blk age ccc wb gcb sb lb ea bc dt hst nt nv jt incb inpc insc vo nfcqc nfdqc nfkcqc nfkdqc'.split()
loose = lambda s: re.sub('[_ -]', '', s.lower())
names, values, kinds, defaults, blocks, rows = {}, {}, {}, {}, [], []

def read(all, was):
    """The properties of a line: `gc=Lu`, `Alpha`, `-Alpha`."""
    now = dict(was)
    for x in all:
        k, eq, v = x.partition('=')
        now[loose(k.lstrip('-'))] = v if eq else 'N' if x[0] == '-' else 'Y'
    return now

for l in open(folder + '/ppucd.txt', encoding='utf-8'):
    f = l.rstrip('\n').split(';')
    span = lambda: (lambda a: (int(a[0], 16), int(a[-1], 16) + 1))(f[1].split('..'))
    if f[0] == 'property': names[loose(f[2])] = list(dict.fromkeys(loose(x) for x in f[2:] if x)); kinds[loose(f[2])] = f[1]
    elif f[0] == 'value': values.setdefault(loose(f[1]), {})[f[2]] = list(dict.fromkeys(loose(x) for x in f[2:] if x and x != 'n/a'))
    elif f[0] == 'defaults': defaults = read(f[2:], {'ccc': '0'}) # which that line leaves out
    elif f[0] == 'block': blocks.append((*span(), read(f[2:], defaults)))
    elif f[0] in ('cp', 'unassigned'):
        a, b = span(); base = next((p for x, y, p in blocks if x <= a < y), defaults)
        if f[0] == 'unassigned': base = defaults | {k: v for k, v in base.items() if k == 'blk'}
        rows.append((a, b, read(f[2:], base)))
rows.sort(key=lambda r: r[0])
# Characters that no line has are as their block says.
every, at = [], 0
for a, b, p in rows + [(LAST, LAST, None)]:
    while at < a:
        x, y, q = next(((x, y, q) for x, y, q in blocks if x <= at < y), (at, min([x for x, _, _ in blocks if x > at] + [LAST]), defaults))
        every.append((at, min(y, a), q)); at = min(y, a)
    if p is not None: every.append((a, b, p)); at = b
assert all(x[1] == y[0] for x, y in zip(every, every[1:])) and every[0][0] == 0 and every[-1][1] == LAST

def digits(n): return '0' if n == 0 else (digits(n // 36) if n >= 36 else '') + '0123456789abcdefghijklmnopqrstuvwxyz'[n % 36]
def lines(of):
    """{names: [stretches]} as lines"""
    return '\n'.join(' '.join(n) + '\t' + ' '.join(digits(b - a) for a, b in zip([0] + s, s)) for n, s in sorted(of.items()))
def stretches(has):
    s = []
    for a, b, p in every:
        if has(p):
            if s and s[-1] == a: s[-1] = b
            else: s += [a, b]
    return s
# What a syllable of Hangul is, its break says too.
for _, _, p in every: p['hst'] = p['gcb'] if p['gcb'] in ('L', 'V', 'T', 'LV', 'LVT') else 'NA'
parts, head = [], []
for k in WANTED:
    v, of = values.get(k, {}), {}
    if k == 'scx':
        for x, n in values['sc'].items(): of[tuple(n)] = stretches(lambda p: x in p['scx'].split(' ') if p.get('scx', '<') [0] != '<' else p['sc'] == x)
    else:
        for x in sorted({p.get(k) for _, _, p in every} - {None}): of[tuple(v.get(x, [loose(x)]))] = stretches(lambda p: p.get(k) == x)
    parts.append(lines({n: s for n, s in of.items() if s})); head.append(' '.join(names[k]))
yes = [k for k, t in kinds.items() if t == 'Binary']
parts.append(lines({tuple(names[k]): s for k in yes if (s := stretches(lambda p: p.get(k) == 'Y'))}))
parts.insert(0, '\n'.join(head))
pack = lambda s: zstd.compress(s.encode(), options={zstd.CompressionParameter.compression_level: 22, zstd.CompressionParameter.content_size_flag: 1, zstd.CompressionParameter.checksum_flag: 0})[4:]
packed = [pack(p) for p in parts]
at, body = 2 + 3 * (len(packed) + 1), b''.join(packed)
where = [at + sum(map(len, packed[:i])) for i in range(len(packed) + 1)]
open(out, 'wb').write(len(packed).to_bytes(2, 'little') + b''.join(w.to_bytes(3, 'little') for w in where) + body)
print(len(packed), 'parts,', sum(map(len, parts)), 'bytes as lines,', where[-1], 'packed')
for h, p, z in zip(['names'] + head + ['yes'], parts, packed): print(f'  {h}: {p.count(chr(10)) + 1} lines, {len(p)}, {len(z)}')
