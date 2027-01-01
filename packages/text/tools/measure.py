"""Adds to measured.txt what a simulator of iOS answered where the tables have something else.

    python3 tools/measure.py <folder of ICU's data> <CLDR's likelySubtags.xml> <an answer: `# place`, then lines of `name|value|value`>…

Each line of an answer is what one function of Foundation gave in that place, so what differs is a fact about it, and the only thing that is written down."""
import collections, itertools, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import locale_table as table

WORLD = table.world()
FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'measured.txt')
NAMES = 'Mw Ma Mn Lw La Ln Ew Ea En cw ca cn Qw Qa qw qa Ga Gw'.split()
STANDS = dict(L='M', c='E', q='Q')


def answers(paths):
    out = collections.defaultdict(dict); n = None
    for p in paths:
        for l in open(p, encoding='utf-8'):
            l = l.rstrip('\n')
            if l.startswith('# '): n = l[2:]
            elif l: k, _, v = l.partition('|'); out[n][k] = v.split('|')
    return out


def symbols(n, said):
    """The names of months, days and halves of a day, of places that count by our calendar."""
    if 'symbols' not in said: return
    s = said['symbols']
    ours = len(s[16].split(';')) == 2
    for i, k in enumerate(NAMES):
        if ours or k[0] in 'Ec': yield 'core', k, s[i].replace(';', '|')
    yield 'core', 'aw', s[18] + '|' + s[19]


def holds(rule, v, digits):
    """Whether a number with so many digits after the point is one of a plural rule as CLDR writes it."""
    t = f'{abs(v):.{digits}f}'; whole, _, f = t.partition('.'); short = f.rstrip('0')
    of = dict(n=abs(v), i=int(whole), v=len(f), w=len(short), f=int(f or 0), t=int(short or 0), e=0, c=0)
    def one(r):
        x, rest = re.fullmatch(r'(\w)((?: % \d+)? !?= .*)', r).groups(); x = of[x]
        m = re.fullmatch(r'(?: % (\d+))? (!?)= (.*)', rest)
        if m[1]: x %= int(m[1])
        return any(float(a) <= x <= float(b or a) and x == int(x) for a, _, b in (y.partition('..') for y in m[3].split(','))) != bool(m[2])
    return any(all(one(r.strip()) for r in way.split(' and ')) for way in rule.split(' or '))


def case(n, v, digits=0):
    for c in WORLD.get('p:' + n, WORLD.get('p:' + n.split('_')[0], '')).split('|'):
        c, _, rule = c.partition('~')
        if rule and holds(rule, v, digits): return c
    return 'other'


CASE = re.compile('(zero|one|two|few|many|other|dnam)~')
NUMBER = re.compile(r'[+\u200e\u200f\u061c-]*\d[\d.,\u066b\u066c]*(?<![.,])')
def figures(t):
    try: return float(''.join(str(int(c)) if c.isdigit() else '.' for c in t.strip('+-\u200e\u200f\u061c')))
    except ValueError: return None


TIMES = dict(year='year', month='month', week='week', day='day', hour='hour', minute='minute', second='second', millisecond='millisecond')
ODD = collections.Counter()


def forms(n, samples):
    """What stands around a number, by the plural that it asks for."""
    out = {}
    for v, digits, text in samples:
        if text == 'nil': continue
        at = next((m for m in NUMBER.finditer(text) if figures(m[0]) == v), None) or (v != 1 and v != 2 and NUMBER.search(text))
        f, c = text[:at.start()] + '{0}' + text[at.end():] if at else text, case(n, v, digits)
        if out.setdefault(c, f) != f: ODD[n, c, out[c], f] += 1
    return out


def unit(n, part, key, seen, name=None):
    """The line of a unit, with what of it was seen in the place of what the tables have."""
    have = table.whole(n, part).get(key, ''); items = [x for x in have.split('|') if x]
    now = dict(x.split('~', 1) if CASE.match(x) else ('other', x) for x in items); new = {}
    for c in table.CASES:
        if c in seen: new[c] = seen[c]
        # What wasn't seen is as it was, but where it is as the usual one is.
        elif c in now and (c == 'other' or now[c] != now.get('other')): new[c] = now[c]
    if name or 'dnam' in now: new['dnam'] = name or now['dnam']
    said = {c: f for c, f in new.items() if c != 'dnam' and (c == 'other' or f != new.get('other'))}
    return '|'.join([table.plural(said)] + ['dnam~' + new['dnam']] * ('dnam' in new))


def between(whole, parts):
    """What stands between the things that were joined."""
    out, at = [], 0
    for i, p in enumerate(parts):
        j = whole.find(p, at)
        if j < 0: return None
        if i: out.append(whole[at:j])
        elif j: return None
        at = j + len(p)
    return out if at == len(whole) else None


COUNTS = 0, 1, 2, 3, 5, 11, 21, 100
WIDTHS = dict(uw=('3', 'wide', '3'), us=('2', 'abbreviated', '2'), un=('1', 'narrow', '1'))
# What each unit of Foundation's is called by CLDR. Those that it writes as another unit say nothing of their own.
SWIFT = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../ios/lib/Foundation/Units.swift'), encoding='utf-8').read()
CALLED = {k: u for k, u in re.findall(r'static let (\w+): \w+ = \w+\("[^"]*", [^"\n]*?"([^"]+)"', SWIFT) if not (k.startswith('imperial') and k != 'imperialGallons') and k != 'milligramsPerDeciliter'}


def same(a, b):
    """Whether two lines say the same of every number."""
    def parts(x): return dict(y.split('~', 1) if CASE.match(y) else ('other', y) for y in x.split('|'))
    a, b = parts(a), parts(b)
    return a.get('dnam') == b.get('dnam') and all(a.get(c, a.get('other')) == b.get(c, b.get('other')) for c in table.CASES)


def units(n, said):
    """Units by how many, and how those of a length of time are joined."""
    l = n.split('_')[0]
    if '3 meters' not in said and 'parts 1 year' not in said: return
    called = {u: k for k, u in CALLED.items()}
    for w, (old, new, measure) in WIDTHS.items():
        now = {}
        for u in dict.fromkeys([*TIMES, *CALLED.values()]):
            samples, name = [], None
            for k in f'parts {old} {u}', f'length {new} {u}':
                if k in said: samples += [(v, 0, t) for v, t in zip(COUNTS, said[k])]
            if (k := f'{measure} {called.get(u)}') in said:
                name, *more = said[k]
                samples += [(v, d, t) for (v, d), t in zip([(1, 0), (2, 0), (5, 0), (21, 0), (1.5, 1)], more)]
            if not samples: continue
            part = 'times' if u in table.TIMES else 'units'
            line = unit(n, part, w + u, forms(n, samples), name); now[u] = dict(x.split('~', 1) if CASE.match(x) else ('other', x) for x in line.split('|'))
            yield part, w + u, line
        if 'lengths wide' not in said: continue
        digits = said['length wide second']
        def put(u, v): return (lambda all: all.get(case(n, v)) or all['other'])(now[u]).replace('{0}', in_digits(digits, v))
        two = between(said[f'lengths {new}'][0], [put('hour', 1), put('minute', 1)])
        four = between(said[f'lengths {new}'][1], [put('day', 1), put('hour', 2), put('minute', 3), put('second', 4)])
        three = between(said[f'joined {old}'][1], [put('hour', 1), put('minute', 1), put('second', 1)]); pair = between(said[f'joined {old}'][0], [put('hour', 1), put('minute', 1)])
        if not two or not four: ODD[n, 'lengths ' + new, str(said[f'lengths {new}'][1]), ''] += 1; continue
        if three != [four[0], four[2]] or pair != two: ODD[n, 'joined ' + old, str((pair, three)), str((two, four))] += 1
        yield 'core', 'l' + w, '|'.join('{0}' + x + '{1}' for x in (two[0], *four))


def in_digits(seen, v):
    """A small number in the digits of a place, as they were seen."""
    zero = next((c for t in seen for c in t if c.isdigit()), '0'); zero = chr(ord(zero) - int(zero))
    return ''.join(chr(ord(zero) + int(c)) for c in str(v))


def main():
    said, new = answers(sys.argv[3:]), collections.defaultdict(dict)
    for n in sorted(said, key=lambda n: (len(table.chain(n)) if n in table.names_all else 9, n)):
        if n not in table.names_all: continue
        for part, k, v in itertools.chain(symbols(n, said[n]), units(n, said[n])):
            # As it is with what was written down for the places that it is a part of
            def now(k): return next((new[part, up][k] for up in table.chain(n) if k in new.get((part, up), {})), None) or table.whole(n, part).get(k)
            # Names that stand alone are the others when there are none.
            if (now(k) or k[0] in STANDS and now(STANDS[k[0]] + k[1]) or '') != v and not (k[0] == 'u' and now(k) and same(now(k), v)): new[part, n][k] = v
    old = open(FILE, encoding='utf-8').read().split('\n')[:-1]
    lines = [l for l in old if not any(l.startswith(f'{part} {n} {k}=') for (part, n), all in new.items() for k in all)]
    lines += [f'{part} {n} {k}={v}' for (part, n), all in new.items() for k, v in all.items()]
    keep = [l for l in lines if l[0] == '#' or l.startswith('world ')]
    open(FILE, 'w', encoding='utf-8').write('\n'.join(keep + sorted(l for l in lines if l not in keep)) + '\n')
    print(sum(map(len, new.values())), 'facts;', len(ODD), 'that say two things')
    for k in list(ODD)[:40]: print('   ', *k)


main()
