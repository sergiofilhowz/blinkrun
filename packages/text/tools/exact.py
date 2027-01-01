"""Functions of numbers as exact as they come, in whole numbers that stand for 2^-P of themselves: for the tables of `real`
and for what it is compared with."""
import math, struct
from functools import lru_cache
P = 420; ONE = 1 << P
def fx(x):
    n, d = x.as_integer_ratio(); return (n << P) // d
def mul(a, b): return a * b >> P
def div(a, b): return (a << P) // b
def isqrt(a): return math.isqrt(a << P)
def atan_inv(n):
    s = t = ONE * 1 // n; k = 1; sg = -1
    while t: t //= n * n; k += 2; s += sg * (t // k); sg = -sg
    return s
def _pi():
    global P, ONE
    return 4 * (4 * atan_inv(5) - atan_inv(239))
# pi with enough of it for 2^1000
def bigpi(bits):
    one = 1 << bits
    def ai(n):
        s = t = one // n; k = 1; sg = -1
        while t: t //= n * n; k += 2; s += sg * (t // k); sg = -sg
        return s
    return 4 * (4 * ai(5) - ai(239))
WIDE = 2400; PIW = bigpi(WIDE + 40) >> 40; PI = PIW >> (WIDE - P)
def _ln2():
    s = 0; k = 1; t = ONE // 3
    while t: s += t // k; t //= 9; k += 2
    return 2 * s
LN2 = _ln2()
def exp_(a):  # a fixed -> (fixed mantissa, k)
    k = (2 * a + LN2) // (2 * LN2); r = (a - k * LN2) >> 12
    s = t = ONE; n = 1
    while t: t = t * r >> P; t = t // n if t >= 0 else -((-t) // n); s += t; n += 1
    for _ in range(12): s = s * s >> P
    return s, k
def expm1_(a):  # when it is small
    s = t = a; n = 2
    while t: t = t * a >> P; t = t // n if t >= 0 else -((-t) // n); s += t; n += 1
    return s
def ln_(num, den=1):
    # of a whole fraction
    k = num.bit_length() - den.bit_length()
    m = (num << P) // (den << k) if k >= 0 else ((num << -k) << P) // den
    if m == ONE: return k * LN2
    f = m / ONE
    y = fx(math.log(f)) if f != 1 else (m - ONE)
    for _ in range(2):
        e, j = exp_(y); e = e << j if j >= 0 else e >> -j
        y += 2 * div(m - e, m + e)
    return k * LN2 + y
def sincos_(r):
    r >>= 10; r2 = r * r >> P
    # sin and 1 - cos, doubled ten times
    s = t = r; n = 1
    while t: t = -(t * r2 >> P) ; t = t // ((n + 1) * (n + 2)) if t >= 0 else -(-t // ((n + 1) * (n + 2))); s += t; n += 2
    c = t = r2 >> 1; n = 2
    while t: t = -(t * r2 >> P); t = t // ((n + 1) * (n + 2)) if t >= 0 else -(-t // ((n + 1) * (n + 2))); c += t; n += 2
    for _ in range(10): s, c = 2 * (s * (ONE - c) >> P), 2 * (s * s >> P)
    return s, ONE - c
def quadrant(num, den):
    # x = num/den (den a power of two) less a whole number of quarter turns
    a = (num << WIDE) // den; h = PIW >> 1
    q = (2 * a + h) // (2 * h); return q & 3, (a - q * h) >> (WIDE - P)
def atan_(a):
    if abs(a) >> P > 1 << 60: return (PI // 2 if a > 0 else -PI // 2) - atan_(div(ONE, a))
    y = fx(math.atan(a / ONE)); s, c = sincos_(y); d = div(mul(a, c) - s, c + mul(a, s)); d3 = mul(mul(d, d), d)
    return y + d - d3 // 3
def rnd(v, e=0, single=False):
    """v * 2^(e-P) as a double or a float, rounded once"""
    return ratio(v, 1 << P, e, single)
def ratio(n, d, e=0, single=False):
    if n == 0: return 0.0
    s = n < 0; n = abs(n)
    if e > 0: n <<= e
    else: d <<= -e
    p, lo, top = (24, -149, 128) if single else (53, -1074, 1024)
    k = n.bit_length() - d.bit_length()
    if (n << max(0, -k)) < (d << max(0, k)): k -= 1
    u = max(k - p + 1, lo)
    if u >= 0: d <<= u
    else: n <<= -u
    q, r = divmod(n, d)
    if 2 * r > d or 2 * r == d and q & 1: q += 1
    if q.bit_length() + u > top: v = math.inf
    else: v = math.ldexp(q, u)
    return -v if s else v
def hexd(x): return 'nan' if x != x else format(struct.unpack('<Q', struct.pack('<d', x))[0], 'x')
def hexf(x):
    if x != x: return 'nan'
    return format(struct.unpack('<I', struct.pack('<f', x))[0], 'x')
def f32(x):
    try: return struct.unpack('<f', struct.pack('<f', x))[0]
    except OverflowError: return math.copysign(math.inf, x)
def frac(x): return x.as_integer_ratio()

def e_exp(x):
    if x > 800: return ('inf',)
    if x < -1500: return (1, -2000)
    return exp_(fx(x))
def of_ln(f):
    def g(x):
        if x == 0: return ('-inf',)
        if x < 0: return ('nan',)
        return f(x)
    return g
LN10 = ln_(10)
def sinh_(x):
    a = fx(x)
    if abs(x) < 1e-3:
        m = expm1_(a); return div(m * (m + 2 * ONE) >> P, 2 * (m + ONE)), 0
    if abs(x) > 800: return ('inf' if x > 0 else '-inf',)
    s, k = exp_(abs(a)); s2, k2 = exp_(-abs(a)); v = (s << 1200) + 0
    v -= s2 << (1200 + k2 - k) if 1200 + k2 - k >= 0 else s2 >> -(1200 + k2 - k)
    v >>= 1; return (v if x > 0 else -v), k - 1200
def cosh_(x):
    if abs(x) > 800: return ('inf',)
    a = abs(fx(x)); s, k = exp_(a); s2, k2 = exp_(-a); v = s << 1200
    v += s2 << (1200 + k2 - k) if 1200 + k2 - k >= 0 else s2 >> -(1200 + k2 - k)
    return v >> 1, k - 1200
def tanh_(x):
    a = fx(x)
    if abs(x) < 1e-2:
        m = expm1_(2 * a); return div(m, m + 2 * ONE), 0
    if abs(x) > 140: return (ONE if x > 0 else -ONE) * 1, 0
    s, k = exp_(2 * a); e = s << k if k >= 0 else s >> -k
    return div(e - ONE, e + ONE), 0
def tiny(x):
    m, e = math.frexp(x); return fx(m), e
def trig(which):
    def g(x):
        if abs(x) < 2.0 ** -200: return (ONE, 0) if which == 'cos' else tiny(x)
        n, d = frac(x); q, r = quadrant(n, d); s, c = sincos_(r)
        if which == 'tan': return (div(s, c) if q % 2 == 0 else -div(c, s)), 0
        if which == 'cos': q = (q + 1) & 3
        return [s, c, -s, -c][q], 0
    return g
def trigpi(which):
    def g(x):
        n, d = frac(x); n %= 2 * d; h = (4 * n + d) // (2 * d); rn = 2 * n - h * d  # half turns
        s, c = sincos_(rn * (PI // 2) // d); q = h & 3
        if which == 'tan': return (div(s, c) if q % 2 == 0 else -div(c, s)), 0
        if which == 'cos': q = (q + 1) & 3
        return [s, c, -s, -c][q], 0
    return g
def asin_(x):
    a = fx(x); return atan_(div(a, isqrt(ONE - mul(a, a)))) if abs(x) < 1 else (PI // 2 if x > 0 else -PI // 2)
def atanh_(x):
    n, d = frac(x)
    if abs(x) < 1e-6:
        a = fx(x); s = t = a; k = 1; a2 = mul(a, a)
        while t: t = mul(t, a2) if t > 0 else -mul(-t, a2); k += 2; s += t // k if t > 0 else -(-t // k)
        return s, 0
    return ln_(d + n, d - n) // 2, 0
def asinh_(x):
    a = abs(fx(x))
    v = a + isqrt(mul(a, a) + ONE); r = ln_(v, ONE)
    return (r if x > 0 else -r), 0
def erf_(x, c=False):
    global P
    if x != x: return ('nan',)
    if abs(x) > 28: return (ONE, 0) if not c and x > 0 else (-ONE, 0) if not c else ((0, 0) if x > 0 else (2 * ONE, 0))
    q = P + int(x * x * 3) + 10; n, d = frac(x); a = (n << q) // d; a2 = a * a >> q; s = t = a; k = 0
    while t: k += 1; t = -(t * a2 >> q) if t >= 0 else (-t * a2 >> q); t = t // k if t >= 0 else -(-t // k); s += t // (2 * k + 1) if t >= 0 else -(-t // (2 * k + 1))
    sp = math.isqrt((bigpi(q + 20) >> 20) << q); v = (2 * s << q) // sp
    if c: v = (1 << q) - v
    return v, P - q
from fractions import Fraction
@lru_cache(None)
def bern(n):
    a = [0] * (n + 1)
    for m in range(n + 1):
        a[m] = Fraction(1, m + 1)
        for j in range(m, 0, -1): a[j - 1] = j * (a[j - 1] - a[j])
    return a[0]
HALFLN2PI = (ln_(2 * PI, ONE)) // 2
def lngam_pos(n, d):
    # of n/d > 0
    num = 1; den = 1
    while n < 60 * d: num *= n; den *= d; n += d
    z = (n << P) // d; r = mul(z - ONE // 2, ln_(n, d)) - z + HALFLN2PI
    z2 = mul(z, z); p = z
    for k in range(1, 50): b = bern(2 * k); r += (b.numerator << (2 * P)) // (b.denominator * 2 * k * (2 * k - 1) * p); p = mul(p, z2)
    return r - ln_(num, den)
def lgamma_(x):
    n, d = frac(x)
    if x > 1e17: z = n; r = (2 * z - 1) * ln_(n, d) // 2 - (z << P) + HALFLN2PI; return r, 0
    if x in (1, 2): return 0, 0
    if x <= 0 and x == math.floor(x): return ('inf',)
    if x < 0:
        s, _ = trigpi('sin')(x); w = ln_(PI, ONE) - ln_(abs(mul(s, fx(-x))), ONE) ; return w - lngam_pos(-n, d), 0
    return lngam_pos(n, d), 0
def tgamma_(x):
    n, d = frac(x)
    if x < 0:
        s, _ = trigpi('sin')(x); w = ln_(PI, ONE) - ln_(abs(mul(s, fx(-x))), ONE) - lngam_pos(-n, d); m, k = exp_(w)
        return (m if math.floor(x) % 2 == 0 else -m), k
    return exp_(lngam_pos(n, d))
def euler():
    n = 128; a = -ln_(n); b = ONE; s = a; u = ONE; k = 0
    A = a; B = ONE; U = a; V = ONE; k = 0
    while True:
        k += 1; B = B * n * n // (k * k); A = (A * n * n // k + B) // k; U += A; V += B
        if abs(A) < 2 and B < 2: break
    return div(U, V)
GAMMA = euler()
def j_(n, x):
    a = fx(x); h = a >> 1; q = mul(h, h); t = ONE
    for i in range(1, n + 1): t = mul(t, h) // i
    s = t; k = 0
    while t: k += 1; t = -(t * q >> P) if t >= 0 else (-t * q >> P); t = t // (k * (k + n)) if t >= 0 else -(-t // (k * (k + n))); s += t
    return s, 0
def y0_(x):
    j, _ = j_(0, x); a = fx(x); q = mul(a >> 1, a >> 1); t = ONE; h = 0; s = 0; k = 0
    while True:
        k += 1; t = t * q // (P and ONE) // (k * k); h += ONE // k
        if t == 0: break
        s += mul(t, h) * (1 if k & 1 else -1)
    return div(2 * (mul(ln_(a >> 1, ONE) + GAMMA, j) + s), PI), 0
def pow_(x, y):
    if x == 0: return (0, 0)
    n, d = frac(y); l = ln_(*frac(x)) * n // d
    if l > 800 * ONE: return ('inf',)
    if l < -1500 * ONE: return (1, -2000)
    return exp_(l)
def atan2_(y, x):
    a = atan_(div(fx(abs(y)), fx(abs(x))))
    if x < 0: a = PI - a
    return (a if y >= 0 else -a), 0
def log1p_(x):
    if abs(x) < 2.0 ** -200: return tiny(x)
    if x == -1: return ('-inf',)
    if x < -1: return ('nan',)
    n, d = frac(x)
    if abs(x) < 1e-6:
        a = fx(x); s = t = a; k = 1
        while t: t = -(t * a >> P) if t * a >= 0 else (-(t * a) >> P); k += 1; s += t // k if t >= 0 else -(-t // k)
        return s, 0
    return ln_(d + n, d), 0
one = {'sin': trig('sin'), 'cos': trig('cos'), 'tan': trig('tan'), 'asin': lambda x: (asin_(x), 0), 'acos': lambda x: (PI // 2 - asin_(x), 0), 'atanh': atanh_, 'atan': lambda x: (atan_(fx(x)), 0), 'asinh': asinh_,
  'cbrt': lambda x: (icbrt(x), 0), 'erf': erf_, 'erfc': lambda x: erf_(x, True), 'tanh': tanh_, 'exp': e_exp, 'exp2': lambda x: ('inf',) if x > 1100 else (1, -2000) if x < -1100 else exp_(mul(fx(x), LN2)),
  'expm1': lambda x: (expm1_(fx(x)), 0) if abs(x) < 1 else ('inf',) if x > 800 else (lambda m, k: ((m << 1200) - (ONE << 1200 - k if 1200 - k >= 0 else 0), k - 1200))(*exp_(fx(max(x, -700)))), 'sinh': sinh_, 'cosh': cosh_,
  'exp10': lambda x: ('inf',) if x > 400 else (1, -2000) if x < -400 else exp_(mul(fx(x), LN10)), 'log': of_ln(lambda x: (ln_(*frac(x)), 0)), 'log2': of_ln(lambda x: (div(ln_(*frac(x)), LN2), 0)), 'log10': of_ln(lambda x: (div(ln_(*frac(x)), LN10), 0)),
  'log1p': log1p_, 'lgamma': lgamma_, 'tgamma': tgamma_, 'sinpi': trigpi('sin'), 'cospi': trigpi('cos'), 'tanpi': trigpi('tan'), 'j0': lambda x: j_(0, x), 'j1': lambda x: j_(1, x), 'y0': y0_}
def icbrt(x):
    a = abs(fx(x)) << (2 * P); r = 1 << ((a.bit_length() + 2) // 3)
    while True:
        n = (2 * r + a // (r * r)) // 3
        if n >= r: break
        r = n
    return r if x > 0 else -r
def ihyp(x, y): return isqrt(mul(fx(x), fx(x)) + mul(fx(y), fx(y)))
two = {'pow': pow_, 'atan2': atan2_, 'hypot': lambda x, y: (ihyp(x, y), 0)}
SPECIAL = {'inf': math.inf, '-inf': -math.inf, 'nan': math.nan}
def value(r, single):
    return SPECIAL[r[0]] if len(r) == 1 else rnd(r[0], r[1], single)
