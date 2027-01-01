#!/usr/bin/env python3
"""Compares the functions of `real` with exact ones, for numbers of all sizes, and tells how many aren't the nearest number
and by how many numbers they are off at most.

    python3 tools/against/real.py [how many of each, by default 2000]"""
import math, os, random, struct, subprocess, sys, tempfile
from multiprocessing import Pool
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(here))
import exact as E

many = int(sys.argv[1]) if len(sys.argv) > 1 else 2000
r = random.Random(7)
def sized(span, signed=True): return lambda: math.ldexp(1 + r.random(), r.randint(-span, span)) * (r.choice((-1, 1)) if signed else 1)
def within(a, b): return lambda: r.uniform(a, b)
ROWS = {'sin cos tan': [within(-7, 7), sized(30), sized(1000), lambda: float(r.randint(1, 99999) * math.pi / 2)], 'asin acos atanh': [within(-1, 1), lambda: r.choice((-1, 1)) * (1 - math.ldexp(r.random(), -r.randint(1, 40)))],
    'atan asinh cbrt': [sized(8), sized(60)], 'tanh erf erfc': [sized(8), within(-6, 6)], 'exp exp2 expm1 sinh cosh exp10': [within(-40, 40), within(-760, 715), sized(30)],
    'log log2 log10 lgamma': [within(0, 4), sized(1000, False), lambda: 1 + math.ldexp(r.random() - 0.5, -r.randint(1, 50))], 'log1p': [within(-1, 4), sized(60, False), lambda: math.ldexp(r.random() - 0.5, -r.randint(1, 50))],
    'tgamma': [within(-20, 171)], 'sinpi cospi tanpi': [within(-4, 4), sized(20)], 'j0 j1': [within(-60, 60)], 'y0': [within(0, 60)]}
TWOS = {'pow': [(within(0, 10), within(-20, 20)), (sized(30, False), sized(5)), (lambda: 1 + math.ldexp(r.random() - 0.5, -r.randint(1, 40)), sized(40))], 'atan2': [(sized(10), sized(10)), (sized(90), sized(90))],
    'hypot': [(sized(10), sized(10)), (sized(90), sized(90))], 'fmod': [(sized(300), sized(300))], 'remainder': [(sized(300), sized(300)), (lambda: float(r.randint(-99, 99)), lambda: float(r.randint(1, 9)))]}
ONES = {'acosh': [lambda: 1 + abs(sized(30)())]}
def true(job):
    f, x = job
    if f == 'fmod': return math.fmod(*x)
    if f == 'remainder': return math.remainder(*x)
    try: return E.value(E.two[f](*x) if isinstance(x, tuple) else E.one[f](x), False)
    except OverflowError: return math.inf
def bits(x): return struct.unpack('<Q', struct.pack('<d', x))[0]
def line(x): b = bits(x); return b if b < 1 << 63 else (1 << 63) - b
if __name__ == '__main__':
    jobs = [(f, x) for fs, ways in {**ROWS, **ONES}.items() for f in fs.split() if f in E.one for w in ways for x in [w() for _ in range(many // len(ways))]]
    jobs += [(f, (a(), b())) for f, ways in TWOS.items() for a, b in ways for _ in range(many // len(ways))]
    with Pool(4) as p: want = p.map(true, jobs, 200)
    with tempfile.NamedTemporaryFile('w', suffix='.txt') as t:
        rows = {}
        for (f, x), v in zip(jobs, want): rows.setdefault(f, []).append((x, v))
        for f, all in rows.items(): t.write(f + ''.join(' %d' % bits(y) for x, _ in all for y in (x if isinstance(x, tuple) else (x,))) + '\n')
        t.flush(); said = subprocess.run(['kova', 'run', 'cmd/real', '--', t.name], cwd=os.path.dirname(os.path.dirname(here)), capture_output=True, text=True)
    if said.returncode: sys.exit(said.stderr[-3000:])
    for l in said.stdout.splitlines():
        f, *got = l.split(); off = []
        for (x, v), g in zip(rows[f], got):
            g = struct.unpack('<d', struct.pack('<Q', int(g)))[0]
            off.append((0 if g != g and v != v else 1 << 62 if g != g or v != v else abs(line(g) - line(v)), x, v, g))
        worst = max(off, key=lambda o: o[0]); n = sum(o[0] > 0 for o in off)
        print('%-10s %5d of %d, at most %d%s' % (f, n, len(off), worst[0], '' if worst[0] < 2 else '   at %r: %r, not %r' % (worst[1], worst[3], worst[2])))
