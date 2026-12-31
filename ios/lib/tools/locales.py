#!/usr/bin/env python3
"""Writes Foundation/LocaleTables.swift: what is said and how in each language, from Unicode's CLDR.

    locales.py <lib_FoundationICU.so> <out.swift>

The library is only read here, for the data that is in it (swift:6.4.2 has it in /usr/lib/swift/linux). Nothing of it is used at run time."""
import ctypes as C, sys

LOCALES = 'en en_001 en_GB en_AU en_CA en_IN pt pt_PT es es_419 es_MX es_US fr fr_CA de de_CH it nl sv da nb fi pl cs tr uk ru el hu ro ca id vi ja ko zh zh_Hant zh_HK'.split()
# Where the names of all the countries are kept too, which is half of a table.
COUNTRIES = 'en pt pt_PT es fr de it ja zh zh_Hant'.split()
CURRENCIES = 'USD EUR GBP JPY BRL CNY INR CAD AUD MXN KRW CHF SEK NOK DKK PLN CZK HUF TRY RUB UAH ILS ZAR ARS CLP COP PEN NZD HKD SGD TWD THB IDR MYR PHP VND SAR AED EGP NGN BTC'.split()
LANGS = 'aa af am ar as az be bg bn bo bs ca cs cy da de el en eo es et eu fa fi fil fr ga gl gu he hi hr hu hy id is it ja jv ka kk km kn ko ku ky la lb lo lt lv mg mi mk ml mn mr ms mt my nb ne nl nn no or pa pl ps pt pt_BR pt_PT qu ro ru rw sa sd si sk sl so sq sr su sv sw ta te tg th tk tl tr tt ug uk ur uz vi wo xh yi yo yue zh zh_Hans zh_Hant zu en_US en_GB en_AU en_CA es_419 es_ES es_MX fr_CA fr_CH'.split()
METAS = 'America_Eastern America_Central America_Mountain America_Pacific Alaska Hawaii_Aleutian Atlantic Brasilia Argentina Chile Colombia GMT Europe_Western Europe_Central Europe_Eastern Moscow Turkey Israel Gulf India Pakistan Indochina China Hong_Kong Singapore Japan Korea Australia_Western Australia_Central Australia_Eastern Lord_Howe New_Zealand Africa_Southern Africa_Western Africa_Eastern'.split()
DURATIONS = 'year month week day hour minute second millisecond microsecond nanosecond'.split()
SIZES = 'byte kilobyte megabyte gigabyte terabyte petabyte'.split()

lib = C.CDLL(sys.argv[1])
P, I, S = C.c_void_p, C.c_int, C.c_char_p
def fn(name, out, *a):
    f = getattr(lib, 'swift_ures_' + name); f.restype = out; f.argtypes = a; return f
opened, direct, step = fn('open', P, S, S, P), fn('openDirect', P, S, S, P), fn('getByKeyWithFallback', P, P, S, P, P)
kind, size, key, at = fn('getType', I, P), fn('getSize', I, P), fn('getKey', S, P), fn('getByIndex', P, P, I, P, P)
string, integer, vector = fn('getString', P, P, P, P), fn('getInt', I, P, P), fn('getIntVector', P, P, P, P)

def tree(r):
    e, t = I(0), kind(r)
    if t == 0:
        n = I(0); s = string(r, C.byref(n), C.byref(e)); return C.string_at(s, n.value * 2).decode('utf-16-le')
    if t in (2, 8):
        kids = [(key(k).decode() if t == 2 else None, tree(k)) for i in range(size(r)) for k in [at(r, i, None, C.byref(I(0)))] if k]
        return dict(kids) if t == 2 else [v for _, v in kids]
    if t == 7: return integer(r, C.byref(e))
    if t == 14:
        n = I(0); p = vector(r, C.byref(n), C.byref(e)); return list((I * n.value).from_address(p)) if n.value else []

def own(name, pkg=''):
    e = I(0); r = direct(pkg and ('icudt76l' + pkg).encode() or None, name.encode(), C.byref(e))
    return tree(r) if e.value <= 0 else None

def chain(name):
    out = [name]
    while name != 'root':
        name = (own(name) or {}).get('%%Parent') or (name.rsplit('_', 1)[0] if '_' in name else 'root'); out.append(name)
    return out

cache = {}
def get(name, path, pkg=''):
    e = I(0)
    if (name, pkg) not in cache: cache[name, pkg] = opened(pkg and ('icudt76l' + pkg).encode() or None, name.encode(), C.byref(e))
    r = cache[name, pkg]
    for k in path:
        e = I(0); r = step(r, k.encode(), None, C.byref(e))
        if e.value > 0 or not r: return None
    return tree(r)

def keys(name, path, pkg=''):
    out = []
    for n in chain(name):
        t = own(n, pkg)
        for k in path: t = (t or {}).get(k)
        for k in t or {}:
            if k not in out: out.append(k)
    return sorted(out)

def plural(t):
    """Each form with its case, or the text alone when all are the same."""
    if isinstance(t, str): return t
    t = {k: v for k, v in (t or {}).items() if k in 'zero one two few many other'.split()}
    if len(set(t.values())) == 1: return list(t.values())[0]
    return '\x1f'.join(k + '~' + v for k, v in t.items())

def table(n):
    out = {}
    def put(k, v):
        v = ["" if x is None else x for x in v or []]
        if any(v): out[k] = '|'.join(v)
    s = lambda k: get(n, ['NumberElements', 'latn', 'symbols', k])
    p = lambda k: get(n, ['NumberElements', 'latn', 'patterns', k])
    put('n', [s('decimal'), s('group'), s('percentSign'), s('plusSign'), s('minusSign'), s('exponential'), s('infinity'), s('nan'), str(get(n, ['NumberElements', 'minimumGroupingDigits']) or '1'), p('decimalFormat'), p('percentFormat'), p('currencyFormat'), p('accountingFormat')])
    for k, b in ('ks', 'patternsShort'), ('kl', 'patternsLong'):
        put(k, [plural(get(n, ['NumberElements', 'latn', b, 'decimalFormat', '1' + '0' * i])).replace('\x1f', ';') for i in range(3, 15)])
    g = ['calendar', 'gregorian']
    widths = dict(w='wide', a='abbreviated', n='narrow', s='short')
    for short, name, alone in ('M', 'monthNames', 'L'), ('E', 'dayNames', 'c'), ('Q', 'quarters', 'q'):
        for w in widths:
            if w == 's' and short != 'E': continue
            f, a = get(n, g + [name, 'format', widths[w]]), get(n, g + [name, 'stand-alone', widths[w]])
            put(short + w, f or [])
            if a != f: put(alone + w, a or [])
    for w in 'wan': put('G' + w, get(n, g + ['eras', widths[w]]))
    put('aa', get(n, g + ['AmPmMarkersAbbr'])); put('aw', get(n, g + ['AmPmMarkers'])); put('an', get(n, g + ['AmPmMarkersNarrow']))
    put('D', [x if isinstance(x, str) else x[0] for x in get(n, g + ['DateTimePatterns'])]); put('Dt', get(n, g + ['DateTimePatterns%atTime']) or [])
    put('S', [k + '~' + (f if isinstance(f, str) else f['other']) for k in keys('en' if n == 'root' else n, g + ['availableFormats']) for f in [get(n, g + ['availableFormats', k])] if f])
    put('A', [get(n, g + ['appendItems', k]) for k in ('Era', 'Year', 'Quarter', 'Month', 'Week', 'Day-Of-Week', 'Day', 'Hour', 'Minute', 'Second', 'Timezone')] + [get(n, ['fields', k, 'dn']) for k in ('era', 'year', 'quarter', 'month', 'week', 'weekday', 'day', 'hour', 'minute', 'second', 'zone')])
    for u in DURATIONS[:7] + ['quarter']:
        for w, e in ('w', ''), ('s', '-short'), ('n', '-narrow'):
            f = get(n, ['fields', u + e]) or {}
            rel, time = f.get('relative', {}), f.get('relativeTime', {})
            put('r' + w + u, [k + '~' + v for k, v in sorted(rel.items())] + ['+' + k + '~' + v for k, v in time.get('future', {}).items()] + ['-' + k + '~' + v for k, v in time.get('past', {}).items()])
    for group, all in ('duration', DURATIONS), ('digital', SIZES):
        for u in all:
            for w, e in ('w', ''), ('s', 'Short'), ('n', 'Narrow'): put('u' + w + u, plural(get(n, ['units' + e, group, u], '-unit')).split('\x1f'))
    for t, name in ('a', 'standard'), ('o', 'or'), ('u', 'unit'):
        for w, e in ('w', ''), ('s', '-short'), ('n', '-narrow'): put('l' + t + w, [get(n, ['listPattern', name + e, k]) for k in ('2', 'start', 'middle', 'end')])
    for c in CURRENCIES:
        one = get(n, ['Currencies', c], '-curr')
        if one: put('c' + c, [one[0], get(n, ['Currencies%narrow', c], '-curr'), one[1], plural(get(n, ['CurrencyPlurals', c], '-curr')).replace('\x1f', ';')])
    put('cp', plural(get(n, ['CurrencyUnitPatterns'], '-curr')).split('\x1f'))
    z = lambda k: get(n, ['zoneStrings', k], '-zone')
    put('z', [z('gmtFormat'), z('gmtZeroFormat') or 'GMT', z('hourFormat'), z('regionFormat'), z('regionFormatStandard'), z('regionFormatDaylight')])
    for m in METAS:
        names = get(n, ['zoneStrings', 'meta:' + m], '-zone') or {}
        put('z' + m, [names.get(k) for k in ('lg', 'ls', 'ld', 'sg', 'ss', 'sd')])
    put('Nl', [l + '~' + v for l in LANGS for v in [get(n, ['Languages', l], '-lang')] if v])
    if n in COUNTRIES or chain(n)[1] in ('en', 'en_001', 'pt', 'es', 'es_419', 'fr', 'de', 'zh_Hant'): put('Nr', [r + '~' + v for r in keys('en', ['Countries'], '-region') if len(r) == 2 or r in ('001', '150', '419') for v in [get(n, ['Countries', r], '-region')] if v])
    put('Ns', [r + '~' + v for r in ('Latn', 'Cyrl', 'Arab', 'Hans', 'Hant', 'Jpan', 'Kore', 'Grek', 'Hebr', 'Deva', 'Thai') for v in [get(n, ['Scripts', r], '-lang')] if v])
    put('Np', [get(n, ['localeDisplayPattern', k], '-lang') for k in ('pattern', 'separator', 'keyTypePattern')])
    put('q', [get(n, ['delimiters', k]) for k in ('quotationStart', 'quotationEnd', 'alternateQuotationStart', 'alternateQuotationEnd')])
    return out

tables = {n: table(n) for n in LOCALES}
out = ['// Made by tools/locales.py from CLDR (Unicode License v3). Not to be edited.', '',
       '/// One text for each language, `key=value|value`, read only when it is asked for. `<en` is what the rest of it is the same as.', 'enum LocaleTables {', '    static func text(_ name: String) -> String? {', '        switch name {']
out += [f'        case "{n}": return {n}' for n in LOCALES] + ['        default: return nil', '        }', '    }']
total = 0
for n in LOCALES:
    up = next((p for p in chain(n)[1:] if p in tables), None)
    lines = [f'<{up}'] if up else []
    lines += [k + '=' + v for k, v in tables[n].items() if not up or tables[up].get(k) != v]
    assert not any('\n' in l or '"#' in l for l in lines)
    total += sum(len(l.encode()) + 1 for l in lines)
    out += [f'    private static let {n} = #"""'] + ['        ' + l for l in lines] + ['        """#']

sup, tags = own('supplementalData'), own('likelySubtags')
week = {r: v for r, v in sup['weekData'].items()}
base = week['001']
out += ['', '    /// By region: the first day of the week, how many days its first one has, and when the weekend starts and ends. The world\'s goes first.',
        '    static let weeks = "' + '|'.join([f'001~{base[0]},{base[1]},{base[2]},{base[4]}'] + [f'{r}~{v[0]},{v[1]},{v[2]},{v[4]}' for r, v in sorted(week.items()) if r != '001' and (v[:3] + v[4:5]) != (base[:3] + base[4:5])]) + '"',
        '    /// The regions where a day has twice twelve hours.',
        '    static let twelve = "' + '|'.join(sorted(r for r, v in sup['timeData'].items() if isinstance(v, dict) and v.get('preferred') in ('h', 'hb', 'hB'))) + '"',
        '    /// What a language is most often written in, and where.',
        '    static let likely = "' + '|'.join(f'{l}~{v}' for l, v in sorted((tags or {}).items()) if isinstance(v, str) and l.split('_')[0] in {x.split('_')[0] for x in LANGS} and len(l) < 8 and '_' in v) + '"']
zones = own('metaZones')['metazoneInfo']
found = {}
for z, all in zones.items():
    last = all[-1]
    if len(last) == 1 or last[-1].startswith('9999'):
        if last[0] in METAS: found.setdefault(last[0], []).append(z.replace(':', '/'))
out += ['    /// The zones that go by each name.', '    static let metas = """'] + ['        ' + m + '=' + '|'.join(sorted(z)) for m, z in found.items()] + ['        """']
money = own('supplementalData', '-curr')
regions = {}
for r, all in money['CurrencyMap'].items():
    now = [c for c in all if isinstance(c, dict) and 'to' not in c and c.get('tender', 'true') != 'false']
    if now: regions.setdefault(now[0]['id'], []).append(r)
out += ['    /// Where each money is used.', '    static let money = "' + '|'.join(c + '~' + ','.join(sorted(r)) for c, r in sorted(regions.items())) + '"',
        '    /// The digits after the point of those that don\'t have two.',
        '    static let places = "' + '|'.join(f'{c}~{v[0]}' for c, v in sorted(money['CurrencyMeta'].items()) if c != 'DEFAULT' and v[0] != 2) + '"', '}', '']
open(sys.argv[2], 'w').write('\n'.join(out))
print(len(LOCALES), 'locales', total, 'bytes')
