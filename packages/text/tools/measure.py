"""Adds to measured.txt what a simulator of iOS answered where the tables have something else.

    python3 tools/measure.py <folder of ICU's data> <CLDR's likelySubtags.xml> <an answer: `# place`, then lines of `name|value|value`>…

Each line of an answer is what one function of Foundation gave in that place, so what differs is a fact about it, and the only thing that is written down."""
import collections, datetime, itertools, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import locale_table as table

WORLD, MEASURED = table.world(), table.MEASURED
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
    yield 'core', 'aa', s[18] + '|' + s[19]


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


def pattern(plus, minus): return plus if minus == plus else plus + ';' + minus


def numbers(n, said):
    """Patterns, signs and digits, out of what was written with them."""
    if 'pattern 1' not in said or n.endswith('POSIX'): return
    have = table.whole(n, 'core'); p = {k: said['pattern ' + k] for k in '1 2 3 4 10'.split()}
    zero = next(chr(ord(c) - int(c)) for c in p['1'][7] if c.isdigit())
    own = 'latn' if zero == '0' else next(x.split('~')[0] for x in WORLD['digits'].split('|') if x.split('~')[1][0] == zero)
    usual, native = have['nu'].split('|')
    yield 'core', 'nu', own + '|' + (native if native != 'latn' else own)
    tail = '' if own == 'latn' else ':' + own
    now = have.get('n' + tail, have['n']).split('|')
    marks = [x for x in re.split(r'\d+', p['1'][7]) if x]; now[0], now[1] = marks[-1], marks[0]
    def body(f): return re.sub(r'\.0+', '.00', f) if '.' in f else re.sub(r'(?<=0)(?!.*0)', '.00', f, count=1)
    def both(x): return pattern(body(x[0]), body(x[1]))
    now[4] = p['1'][4]
    around = p['3'][2] + p['3'][3]
    now[2] = around.strip('\xa0\u202f ') or now[2]
    now[9], now[10], now[11], now[12] = pattern(*p['1'][:2]), pattern(*p['3'][:2]), both(p['2']), both(p['10'])
    if 'E' in p['4'][0]: now[5] = re.search(r'\d[.,\u066b]\d{9}(.+?)\d\D*$', p['4'][7])[1]
    money = [x for x in re.findall(r'(?<=\d)[^\d]+(?=\d)', p['2'][7])]
    if '.' in p['2'][0] and money and (money[-1], money[0]) != (now[0], now[1]): now = now[:13] + [money[-1], money[0]]
    elif len(now) > 13 and '.' in p['2'][0]: now = now[:13]
    if 'coin EUR' in said: now[8] = '1' if len(re.split(r'\d+', said['coin EUR'][2].strip(said['coin EUR'][0] + '\xa0 '))) > 3 or now[1] in said['coin EUR'][2].replace(said['coin EUR'][0], '').strip('\xa0') else now[8]
    yield 'core', 'n' + tail, '|'.join(now)
    nx = have.get('nx' + tail, have['nx']).split('|'); nx[2] = '#' if p['4'][0] == '0' else p['4'][0]; yield 'core', 'nx' + tail, '|'.join(nx)
    # A thousand, a million: what is written for 1 and for 2 of each, and for so many dollars
    k = said['compact']; symbol = table.whole(n, 'money' if 'USD' not in table.COINS else 'coins')['cUSD'].split('|')[0]
    if 'coin USD' in said: symbol = said['coin USD'][0]
    for key, pick in ('ks', (0, 1)), ('kc', (2,)):
        line = have.get(key + tail, have.get(key, '')).split('|')
        while len(line) < 12: line.append(line[-1])
        for i in range(12):
            forms = dict(x.split('~', 1) if CASE.match(x) else ('other', x) for x in re.split(f';(?={CASE.pattern})', line[i]) if x and not CASE.fullmatch(x + '~')); seen = {}
            for j in pick:
                t = k[i * 3 + j]
                if j == 2:
                    symbol = next(x for x in ('US$', '$US', 'USD', symbol, '$') if x in t); t = t.replace(symbol, '¤', 1)
                # Written as any number is, so there is no short way.
                if sum(c.isdigit() for c in t) == i + 4: m = [str(j % 3 + 1)]; f = '0'
                else: m = re.search(r"\d+(?:[.,' \xa0\u202f]\d{3})*", t); f = re.sub(r'[.,;%-]+', lambda x: f"'{x[0]}'", t[:m.start()] + '\0' + t[m.end():]).replace('\0', '0' * sum(c.isdigit() for c in m[0]))
                c = case(n, int(re.sub(r'\D', '', m[0]))); was = forms.get(c, forms.get('other', ''))
                # The space between letters and figures is put there by who writes them.
                if j == 2 and was.replace('\xa0', '') == f.replace('\xa0', '') and symbol[-1:].isalpha(): f = was
                if f != was: seen[c] = f
            if seen:
                if len(pick) == 1 and len(forms) == 1: seen = {'other': next(iter(seen.values()))}
                forms.update(seen); line[i] = table.plural(forms, ';')
        while len(line) > 1 and line[-1] == line[-2] and len(line) > 12: line.pop()
        yield 'core', key + tail, '|'.join(line)


MONEY = re.compile(r'\d+(?:[.,\u066b$]\d+)?')
def coins(n, said):
    """What money is called and how it is written short."""
    english, join = {p: table.whole('en', p) for p in ('coins', 'money')}, collections.Counter()
    for k, v in said.items():
        # The riyal's new sign comes before its name in English, and nobody knows what for.
        if not k.startswith('coin ') or k == 'coin SAR' and n[:2] == 'en': continue
        c = k[5:]; part = 'coins' if c in table.COINS else 'money'
        now = (table.whole(n, part).get('c' + c) or f'{c}||{c}|').split('|'); old = list(now)
        # Where a language has no name the English one is given, but not beside a number.
        called = now[2] if now[2] != c else english[part].get('c' + c, '||' + c).split('|')[2]
        # `21 de lei`
        words = {(x.split('~', 1) if CASE.match(x) else ('other', x))[0]: x.split('{0}')[1].split('{1}')[0].strip(' \xa0') + ' ' for x in table.whole(n, 'coins')['cp'].split('|') if re.search(r'\{0\} \w', x)}
        now[0] = v[0]
        if v[1] not in ('nil', called): now[2] = v[1]
        def bare(t, case_='other'):
            t = t.replace('\u200e', '').replace('\u200f', '')
            if t.startswith(v[0]) and t[len(v[0]):].lstrip('\xa0')[:1].isdigit(): t = t[len(v[0]):]
            t = MONEY.sub('', t, count=1).strip('\xa0\u202f ')
            return t.removeprefix(words.get(case_, words.get('other', '')))
        short = v[0] if v[0] in v[3] else MONEY.sub('', v[3], count=1).strip('\u200e\u200f\xa0\u202f ')
        now[1] = table.narrow_money(c, now[0], short)
        forms = dict(x.split('~', 1) if CASE.match(x) else ('other', x) for x in (now[3] or now[2]).split(';')); seen = {}
        digits = len((re.search(r'\d[.,\u066b](\d+)', v[7]) or ' ' * 2)[1].strip())
        for many, t in zip((1, 2, 5, 21), v[4:]):
            # Turkey's are written wrong.
            if t[-1:].isdigit() or v[0] == '\u200b': continue
            which = case(n, many, digits); f = bare(t, which)
            if forms.get(which, forms['other']) != f: seen[which] = f
            elif f: join[t.replace('\u200e', '').replace('\u200f', '').replace(v[0], '¤', f != v[0] or t.count(v[0]) > 1).replace(MONEY.search(t)[0], '{0}', 1).replace(f, '{1}')] += 1
        if seen: forms.update(seen); now[3] = table.plural(forms, ';')
        if now[3] == now[2]: now[3] = ''
        if now != old: yield part, 'c' + c, '|'.join(now)
    # Nowhere but in Malay do letters touch a number.
    if re.match(r'AED\d', said.get('coin AED', '  ' * 3)[2]): yield 'core', 'tight', '1'
    if 'compact' in said and 'coin USD' not in said:
        now = table.whole(n, 'coins')['cUSD'].split('|'); t = said['compact'][2]
        sign = next(x for x in ('US$', '$US', 'USD', now[0], '$') if x in t)
        if sign != now[0]: yield 'coins', 'cUSD', '|'.join([sign, *now[1:]])
    if join:
        cp = table.whole(n, 'coins')['cp']; (f, many), = join.most_common(1)
        if many > 400 and '{1}' in f and not CASE.match(cp) and f != cp: yield 'coins', 'cp', f


# What the question about dates asked for, in the order of its answer.
TEMPLATES = """Bh Bhm Bhms C Cm D E EBh EBhm EBhms EEEEd EEEEjm EEEMMMdjm EHm EHms Ed Eh Ehm Ehms Ejm G GGGG Gy GyM GyMEd GyMMM GyMMMEEEEd GyMMMEd GyMMMM GyMMMMEd GyMMMMd GyMMMd GyMd H HHmm HHmmZ HHmmss Hm Hms Hmsv Hmsvvvv Hmv Hmvvvv Hv Hvvvv Jm LLL LLLL M
MEEEEd MEd MMM MMMEEEEd MMMEd MMMM MMMMEEEEd MMMMEEEEdjm MMMMEd MMMMW MMMMd MMMMdd MMMd MMMdd MMMdjm MMd MMdd Md Mdd W c cccc d dMMMM e h hm hms hmsv hmsvvvv hmv hmvvvv hv hvvvv j jm jms jmv jmz jmzzzz mmss ms w ww y yM yMEEEEd yMEd yMM yMMM yMMMEEEEd yMMMEd yMMMM
yMMMMEEEEd yMMMMEd yMMMMccccd yMMMMd yMMMMdjm yMMMd yMMMdjm yMMdd yMd yMdjm yQ yQQQ yQQQQ yw yyMMdd yyMd""".split()
FROM, TO = (2031, 2, 4, 5, 6), dict(y=(2042, 9, 27, 18, 38), M=(2031, 9, 27, 18, 38), d=(2031, 2, 27, 18, 38), a=(2031, 2, 4, 18, 38), h=(2031, 2, 4, 9, 38), H=(2031, 2, 4, 9, 38), m=(2031, 2, 4, 5, 38))


def worded(n, skeleton, text, to):
    """The pattern of an interval, out of what was written by it, or None."""
    t = table.whole(n, 'core'); wide = {c: len(list(g)) for c, g in itertools.groupby(skeleton)}
    def names(k): return (t.get(k) or '').split('|')
    words = []
    for when in FROM, to:
        y, m, d, h, _ = when; w = (datetime.date(y, m, d).weekday() + 1) % 7
        def add(key, i, letter): all = names(key); words.append((all[i], letter)) if i < len(all) and all[i] and not all[i].isdigit() else None
        if 'M' in wide:
            for size, count in ('w', 4), ('a', 3):
                for k in 'ML': add(k + size, m - 1, k * count) if count == (wide['M'] if wide['M'] > 2 else count) else None
        if 'E' in wide:
            for size, count in ('w', 4), ('a', 1), ('s', 6), ('n', 5): add('E' + size, w, 'E' * count) if (count == 4) == (wide['E'] == 4) or size in 'sn' else None
        if 'h' in wide:
            for size, count in ('a', 1), ('w', 4), ('n', 5): add('a' + size, h >= 12, 'a' * count) if size != 'a' or names('aa') != [''] else add('aw', h >= 12, 'a')
    if 'G' in wide:
        for size, count in ('a', 1), ('w', 4), ('n', 5): words += [(names('G' + size)[-1], 'G' * count)] if names('G' + size)[-1] else []
    if 'v' in wide: words.append((table.whole(n, 'zones')['z'].split('|')[1], 'v' * wide['v']))
    if 'B' in wide: words += [(x.split('~', 1)[1], 'B') for x in names('Ba') if x]
    # The same words of two kinds are of the first that was said.
    words = sorted(dict(reversed(words)).items(), key=lambda x: -len(x[0]))
    hours = 'h' if 'h' in wide else 'H' if 'H' in wide else ''; out, at, quoted, after = '', 0, '', False
    def put(x):
        nonlocal out, quoted
        if quoted: out += "'" + quoted.replace("'", "''") + "'" if any(c.isalpha() for c in quoted) else quoted
        quoted = ''; out += x
    seen = {}
    while at < len(text):
        m = re.compile(r'\d+').match(text, at)
        if m:
            v, size = int(m[0]), len(m[0]); at = m.end()
            if v in (2031, 2042) and 'y' in wide: f = 'y'
            elif v in (31, 42) and 'y' in wide: f = 'yy'
            elif v in (6, 38) and hours and after: f = 'mm' if size == 2 else 'm'; after = False
            elif hours and v in {h % 12 if hours == 'h' else h for h in (5, to[3])}: f = hours * size if v < 10 else hours; after = 'm' in wide
            elif v in (4, 27) and 'd' in wide: f = 'd' * size if v < 10 else '#'
            elif v in (2, 9) and 'M' in wide: f = 'M' * size
            else: return None
            seen[f[0]] = f if f != '#' else seen.get('d', 'd')
            put(seen['d'] if f == '#' else f); continue
        w = next((w for w in words if text.startswith(w[0], at)), None)
        if w and (not quoted or not quoted[-1].isalpha()): put(w[1]); at += len(w[0]); continue
        quoted += text[at]; at += 1
    put('')
    return out


def facts(n, part, key, new):
    """What is known already of a line with `+`, from a place's own and from those it is a part of."""
    out = {}
    for up in reversed(table.chain(n)):
        for all in table.MEASURED, new:
            if v := all.get((part, up), {}).get(key): out.update(x.split('~', 1) for x in v.split('|'))
    return out


def dates(n, said, ours, new):
    """Patterns of dates and times, and between two; only where ours aren't the same."""
    if 'styles' not in said or not ours: return
    t = table.whole(n, 'core'); key = 'Da' if 'Da' in t else 'D'; D, at = t[key].split('|'), (t.get('Dt') or '|||').split('|')
    a, o = said['styles'], ours['styles']
    for i in range(1, 5):
        if a[i] != o[i]: D[4 - i] = a[i]
        if a[i * 5] != o[i * 5]: D[8 - i] = a[i * 5]
        if a[i * 5] in a[i * 5 + 1] and a[1] in a[i * 5 + 1]: at[4 - i] = a[i * 5 + 1].replace(a[i * 5], '{1}', 1).replace(a[1], '{0}', 1)
    yield 'core', key, '|'.join(D); yield 'core', 'Dt', '|'.join(at)
    known, items = facts(n, 'core', 'S+', new), {}
    for k, x, y in zip(TEMPLATES, said['templates'], ours['templates']):
        if re.search('[jJC]|^HHmmZ$|^dMMMM$|^[a-zA-Z]$|^(.)\\1+$', k) or k in ('MMMMW', 'yw'): continue
        if known.get(k, x) != x or k not in known and x != y: items[k] = x
    if items: yield 'core', 'S+', '|'.join(k + '~' + v for k, v in sorted(items.items()))
    for k, v in said.items():
        if not k.startswith('between '): continue
        k = k[8:]; known, items = facts(n, 'intervals', 'i:' + k + '+', new), {}
        for x, y in zip(v, ours['between ' + k]):
            c, text = x.split('~', 1)
            if c in known or x != y:
                f = worded(n, k, text, TO[c])
                if f is None: ODD[n, 'between', k, x] += 1
                elif known.get(c) != f: items[c] = f
        if items: yield 'intervals', 'i:' + k + '+', '|'.join(a + '~' + b for a, b in sorted(items.items()))


def parts(n, said):
    """What the hours of a day are called."""
    if 'part B' not in said: return
    rules = [x.split(',') for x in WORLD.get('parts:' + n, WORLD.get('parts:' + n.split('_')[0], '')).split('|') if x]
    for k, size in ('a', 'a'), ('aaaa', 'w'), ('aaaaa', 'n'): yield 'core', 'a' + size, said['part ' + k][0] + '|' + said['part ' + k][23]
    for k, size in ('B', 'a'), ('BBBB', 'w'), ('BBBBB', 'n'):
        v = said['part ' + k]; now = {}
        for h in range(24):
            for name, a, *b in rules:
                a = int(a)
                if (h == a if not b else a <= h < int(b[0]) if a < int(b[0]) else h >= a or h < int(b[0])): now[name] = v[h]; break
        if now: yield 'core', 'B' + size, '|'.join(k + '~' + x for k, x in sorted(now.items(), key=lambda x: x[0].encode()))


def in_digits(seen, v):
    """A small number in the digits of a place, as they were seen."""
    zero = next((c for t in seen for c in t if c.isdigit()), '0'); zero = chr(ord(zero) - int(zero))
    return ''.join(chr(ord(zero) + int(c)) for c in str(v))


def main():
    said, new = answers(sys.argv[3:]), collections.defaultdict(dict)
    ours = answers([p for p in (p.replace('/answer/', '/ours/') for p in sys.argv[3:]) if 'dates' in p and os.path.exists(p)])
    for n in sorted(said, key=lambda n: (len(table.chain(n)) if n in table.names_all else 9, n)):
        if n not in table.names_all: continue
        for part, k, v in itertools.chain(symbols(n, said[n]), units(n, said[n]), numbers(n, said[n]), coins(n, said[n]), parts(n, said[n]), dates(n, said[n], ours.get(n), new)):
            # As it is with what was written down for the places that it is a part of
            def now(k): return next((new[part, up][k] for up in table.chain(n) if k in new.get((part, up), {})), None) or table.whole(n, part).get(k)
            # Names that stand alone are the others when there are none.
            if k[-1] == '+': new[part, n][k] = '|'.join(a + '~' + b for a, b in sorted((dict(x.split('~', 1) for x in MEASURED.get((part, n), {}).get(k, '').split('|') if x) | dict(x.split('~', 1) for x in v.split('|'))).items())); continue
            if (now(k) or k[0] in STANDS and now(STANDS[k[0]] + k[1]) or '') != v and not (k[0] == 'u' and now(k) and same(now(k), v)): new[part, n][k] = v
    old = open(FILE, encoding='utf-8').read().split('\n')[:-1]
    lines = [l for l in old if not any(l.startswith(f'{part} {n} {k}=') for (part, n), all in new.items() for k in all)]
    lines += [f'{part} {n} {k}={v}' for (part, n), all in new.items() for k, v in all.items()]
    keep = [l for l in lines if l[0] == '#' or l.startswith('world ')]
    open(FILE, 'w', encoding='utf-8').write('\n'.join(keep + sorted(l for l in lines if l not in keep)) + '\n')
    print(sum(map(len, new.values())), 'facts;', len(ODD), 'that say two things')
    for k in list(ODD)[:40]: print('   ', *k)


main()
