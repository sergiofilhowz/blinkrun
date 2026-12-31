#!/usr/bin/env python3
"""Writes Foundation/LocaleTables.swift: what is said and how in each language, from Unicode's CLDR.

    locales.py <lib_FoundationICU.so> <out.swift>

The library is only read here, for the data that is in it (swift:6.4.2 has it in /usr/lib/swift/linux). Nothing of it is used at run time."""
import copy, ctypes as C, datetime, functools, sys

LOCALES = 'root en en_001 en_GB en_AU en_CA en_IN pt pt_PT es es_419 es_MX es_US fr fr_CA de de_CH it nl sv da nb fi pl cs tr uk ru el hu ro ca id vi ja ko zh zh_Hant zh_HK'.split()
# Where the names of all the countries are kept too, which is half of a table.
COUNTRIES = 'en pt pt_PT es fr de it ja zh zh_Hant'.split()
CURRENCIES = 'USD EUR GBP JPY BRL CNY INR CAD AUD MXN KRW CHF SEK NOK DKK PLN CZK HUF TRY RUB UAH ILS ZAR ARS CLP COP PEN NZD HKD SGD TWD THB IDR MYR PHP VND SAR AED EGP NGN BTC'.split()
LANGS = 'aa af am ar as az be bg bn bo bs ca cs cy da de el en eo es et eu fa fi fil fr ga gl gu he hi hr hu hy id is it ja jv ka kk km kn ko ku ky la lb lo lt lv mg mi mk ml mn mr ms mt my nb ne nl nn no or pa pl ps pt qu ro ru rw sa sd si sk sl so sq sr su sv sw ta te tg th tk tl tr tt ug uk ur uz vi wo xh yi yo yue zh zh_Hans zh_Hant zu'.split()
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

@functools.cache
def own(name, pkg=''):
    e = I(0); r = direct(pkg and ('icudt76l' + pkg).encode() or None, name.encode(), C.byref(e))
    return tree(r) if e.value <= 0 else None

@functools.cache
def chain(name):
    out = [name]
    while name != 'root':
        name = {'zh_HK': 'zh_Hant'}.get(name) or (own(name) or {}).get('%%Parent') or (name.rsplit('_', 1)[0] if '_' in name else 'root'); out.append(name)
    return out

cache = {}
def get(name, path, pkg=''):
    """What is at a path, and in it what only a parent has."""
    t = found(name, path, pkg)
    if isinstance(t, dict):
        for n in chain(name)[1:]: fill(t, found(n, path, pkg))
    return None if t == '∅∅∅' else t

def fill(t, up):
    for k, v in (up if isinstance(up, dict) else {}).items():
        if k not in t: t[k] = v
        elif isinstance(t[k], dict): fill(t[k], v)

def found(name, path, pkg):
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

CASES = 'zero one two few many other'.split()
def plural(t):
    """Each form with its case, or the text alone when all are the same."""
    if isinstance(t, str): return t
    t = {k: v for k, v in (t or {}).items() if k in CASES}
    if len(set(t.values())) == 1: return list(t.values())[0]
    return '\x1f'.join(k + '~' + v for k, v in t.items())

def table(n):
    out = {}
    def put(k, v):
        v = ["" if x is None else x for x in v or []]
        if any(v): out[k] = '|'.join(v)
    s = lambda k: get(n, ['NumberElements', 'latn', 'symbols', k])
    p = lambda k: get(n, ['NumberElements', 'latn', 'patterns', k])
    put('n', [s('decimal'), s('group'), s('percentSign'), s('plusSign'), s('minusSign'), s('exponential'), s('infinity'), s('nan'), str(get(n, ['NumberElements', 'minimumGroupingDigits']) or '1'), p('decimalFormat'), p('percentFormat'), p('currencyFormat'), p('accountingFormat')] + ([s('currencyDecimal') or s('decimal'), s('currencyGroup') or s('group')] if s('currencyDecimal') or s('currencyGroup') else []))
    for k, b in ('ks', 'patternsShort'), ('kl', 'patternsLong'):
        forms = [plural(get(n, ['NumberElements', 'latn', b, 'decimalFormat', '1' + '0' * i])).replace('\x1f', ';') for i in range(3, 20)]
        while forms and not forms[-1]: forms.pop()
        put(k, forms)
    g = ['calendar', 'gregorian']
    widths = dict(w='wide', a='abbreviated', n='narrow', s='short')
    for short, name, alone in ('M', 'monthNames', 'L'), ('E', 'dayNames', 'c'), ('Q', 'quarters', 'q'):
        for w in widths:
            if w == 's' and short != 'E': continue
            f, a = get(n, g + [name, 'format', widths[w]]), get(n, g + [name, 'stand-alone', widths[w]])
            put(short + w, f or [])
            if a != f: put(alone + w, a or [])
    for w in 'wan': put('G' + w, get(n, g + ['eras', widths[w]]))
    # The three widths and what stands for the parts of a day.
    for w in 'wan':
        every = {k: v for f in [get(n, g + ['dayPeriod', 'format', widths[w]]) or {}] for k, v in f.items() if k not in ('am', 'pm', 'midnight')}
        put('B' + w, [k + '~' + v for k, v in every.items()])
    if (get(n, ['contextTransforms', 'relative']) or [0])[0] == 1: put('cap', ['1'])
    put('aw', get(n, g + ['AmPmMarkers'])); put('an', get(n, g + ['AmPmMarkersNarrow']))
    put('D', [x if isinstance(x, str) else x[0] for x in get(n, g + ['DateTimePatterns'])]); put('Dt', get(n, g + ['DateTimePatterns%atTime']) or [])
    put('S', [k + '~' + f for k in keys('en' if n == 'root' else n, g + ['availableFormats']) for f in [get(n, g + ['availableFormats', k])] if f and isinstance(f, str)])
    put('A', [get(n, g + ['appendItems', k]) for k in ('Era', 'Year', 'Quarter', 'Month', 'Week', 'Day-Of-Week', 'Day', 'Hour', 'Minute', 'Second', 'Timezone')] + [get(n, ['fields', k, 'dn']) for k in ('era', 'year', 'quarter', 'month', 'week', 'weekday', 'day', 'hour', 'minute', 'second', 'zone')])
    for u in DURATIONS[:7] + ['quarter']:
        for w, e in ('w', ''), ('s', '-short'), ('n', '-narrow'):
            # A width that lacks something takes it from the wider one before it comes to be in no language.
            f = {}
            for ways in chain(n)[:-1], ['root']:
                for x in {'-narrow': ('-narrow', '-short', ''), '-short': ('-short', ''), '': ('',)}[e]:
                    for up in ways: fill(f, copy.deepcopy(found(up, ['fields', u + x], '')))
            rel, time = f.get('relative', {}), f.get('relativeTime', {})
            put('r' + w + u, [k + '~' + v for k, v in sorted(rel.items())] + ['+' + k + '~' + v for k, v in time.get('future', {}).items()] + ['-' + k + '~' + v for k, v in time.get('past', {}).items()])
    for group, all in ('duration', DURATIONS), ('digital', SIZES):
        for u in all:
            for w, e in ('w', ('', 'Short')), ('s', ('Short',)), ('n', ('Narrow', 'Short')):
                # As above, and the long one that lacks something has it from the short one.
                f = {}
                for ways in chain(n)[:-1], ['root']:
                    for x in e:
                        for up in ways: fill(f, {k: v for k, v in (found(up, ['units' + x, group, u], '-unit') or {}).items() if k in CASES} if 'other' not in f else {})
                put('u' + w + u, plural(f).split('\x1f'))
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
        put('z' + m, [names.get(k, '').replace('∅∅∅', '') for k in ('lg', 'ls', 'ld', 'sg', 'ss', 'sd')])
    put('zOwn', [(z(k) or {}).get(w) for k, w in (('Etc:UTC', 'ls'), ('Europe:London', 'ld'), ('Europe:Dublin', 'ld'), ('Europe:London', 'sd'))])
    # All the names are in English alone. Elsewhere those that aren't here aren't ready.
    put('Nl', [l + '~' + v for l in (sorted(own('en', '-lang')['Languages']) if n == 'en' else LANGS) if len(l) < 4 or l in LANGS for v in [get(n, ['Languages', l], '-lang')] if v])
    if n in COUNTRIES or chain(n)[1:2] and chain(n)[1] in ('en', 'en_001', 'pt', 'es', 'es_419', 'fr', 'de', 'zh_Hant'): put('Nr', [r + '~' + v for r in keys('en', ['Countries'], '-region') if len(r) == 2 or r in ('001', '150', '419') for v in [get(n, ['Countries', r], '-region')] if v])
    if n == 'en': put('Nc', [c + '~' + v[1] for c, v in sorted(own('en', '-curr')['Currencies'].items())])
    put('cXXX', ['¤', '¤', get(n, ['Currencies', 'XXX', ], '-curr')[1]] if get(n, ['Currencies', 'XXX'], '-curr') else [])
    put('Nv', [get(n, ['Variants', 'POSIX'], '-lang')])
    put('Ns', [r + '~' + v for r in ('Latn', 'Cyrl', 'Arab', 'Hans', 'Hant', 'Jpan', 'Kore', 'Grek', 'Hebr', 'Deva', 'Thai') for v in [get(n, ['Scripts%stand-alone', r], '-lang') or get(n, ['Scripts', r], '-lang')] if v])
    put('Np', [get(n, ['localeDisplayPattern', k], '-lang') for k in ('pattern', 'separator', 'keyTypePattern')])
    put('q', [get(n, ['delimiters', k]) for k in ('quotationStart', 'quotationEnd', 'alternateQuotationStart', 'alternateQuotationEnd')])
    return out

# The places where a language that is here is written another way, by what is other there alone.
LANGUAGES = {n for n in LOCALES if '_' not in n and n != 'zh'}
PLACES = [n for n in own('res_index')['InstalledLocales'] if n not in LOCALES and n.count('_') == 1 and n.split('_')[0] in LANGUAGES and n != 'en_150']
LOCALES += ['en_150'] + PLACES
tables = {n: table(n) for n in LOCALES}
# CLDR has changed these since, and Apple's is the newer.
tables['en']['Nl'] = tables['en']['Nl'].replace('Simplified Chinese', 'Chinese, Simplified').replace('Traditional Chinese', 'Chinese, Traditional')
tables['de_AT']['n'] = tables['de_AT']['n'].replace('|.|', '|\u00a0|', 1) + '|,|.'
for n in 'ja', 'ja_JP':
    for k in tables.get(n, []):
        if k.startswith('zAmerica'):
            for a, b in ('アメリカ山地', '米国山岳'), ('アメリカ', '米国'): tables[n][k] = tables[n][k].replace(a, b)
before = {n: dict(t) for n, t in tables.items()}
def patch(names, key, *pairs):
    for n in names.split():
        for a, b in pairs:
            assert a in tables[n][key], (n, key, a, tables[n][key])
            tables[n][key] = tables[n][key].replace(a, b)
spanish = ' '.join(n for n in LOCALES if n.split('_')[0] == 'es')
for n in spanish.split(): tables[n]['Dt'] = "|{1} 'a' 'las' {0}||"
for n in spanish.split() + ['ca']:
    if tables[n]['aw'] == 'a.\u00a0m.|p.\u00a0m.' and n not in ('es', 'es_419'): tables[n]['aa'] = 'a.\u202fm.|p.\u202fm.'
for k in 'aw', 'an': tables['es_MX'][k] = 'am|pm'
patch('es_US', 'D', ("EEEE, d 'de' MMMM 'de' y", 'EEEE, MMMM d, y'), ("|d 'de' MMMM 'de' y", '|MMMM d, y'))
patch('es_US', 'Qw', ('3.º', '3er'))
tables['pt_PT']['Ea'] = 'domingo|segunda|terça|quarta|quinta|sexta|sábado'
patch('fi', 'Ew', ('sunnuntai|', 'sunnuntaina|'))
patch('vi', 'Ea', ('Th ', 'Thứ '))
patch('it uk ru', 'S', ('H~HH|', 'H~H|'))
def swap(names, *pairs):
    for n in names.split():
        for k in pairs[0].split(): tables[n][k] = functools.reduce(lambda s, p: s.replace(*p), pairs[1:], tables[n][k])
swap('en_GB', 'ks', ('0K', '0k'), ('0M', '0m'), ('0B', '0bn'), ('0T', '0tn'))
tables['it']['ks'] = tables['it']['ks'].replace('0|0|0|', '0K|00K|000K|', 1)
swap('fi', 'rshour rnhour ushour unhour', (' t', ' h'))
swap('nb', 'usminute unminute', ('m', 'min'), ('minmin', 'min'), ('minin', 'min'))
swap('it', 'unyear unweek', ('{0}', '{0} '))
swap('sv', 'rwyear rsyear rnyear', ('i fjol', 'förra året'))
swap('fr fr_CA', 'rsyear rnyear', ('l’année prochaine', 'l’an prochain'), ('l’année dernière', 'l’an dernier'))
for n in 'de_CH', 'de_LI', 'it_CH': tables[n]['n'] = tables[n]['n'].replace('’', "'")
tables['fr_CH']['n'] = ".|'|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤\u00a0#,##0.00;¤\u00a0-#,##0.00|¤\u00a0#,##0.00;¤\u00a0-#,##0.00"
swap('fr_CA', 'cp ' + ' '.join('u' + w + u for w in 'ws' for u in DURATIONS + SIZES), ('{0} ', '{0}\u00a0'))
for w in 'ws': tables['fr_CA']['u' + w + 'second'] = plural(get('fr', ['units' + ('' if w == 'w' else 'Short'), 'duration', 'second'], '-unit')).replace('\x1f', '|')
patch('ko', 'an', ('AM|PM', '오전|오후'))
tables['zh']['Da'] = tables['zh']['D'].replace('zzzz HH', 'zzzzHH').replace('z HH', 'zHH') # by a DateFormatter's styles alone
patch('zh', 'S', ('h~ah时', 'h~Bh时'), ('hm~ah:mm|', 'hm~Bh:mm|'))
# Who has it from another has it as it is there now.
for n in PLACES:
    up = next(p for p in chain(n)[1:] if p in tables)
    for k, v in tables[up].items():
        if before[up].get(k) != v and before[up].get(k) == before[n].get(k): tables[n][k] = v
out = ['// Made by tools/locales.py from CLDR (Unicode License v3). Not to be edited.', '',
       '/// One text for each language, `key=value|value`, read only when it is asked for. `<en` is what the rest of it is the same as.', 'enum LocaleTables {', '    static func text(_ name: String) -> String? {', '        switch name {']
total = 0
shown, body = [], []
for n in LOCALES:
    # What has no language at all is as English where CLDR has nothing.
    up = 'en' if n == 'root' else next((p for p in chain(n)[1:] if p in tables and p != 'root'), None)
    lines = [f'<{up}'] if up else []
    lines += [k + '=' + v for k, v in tables[n].items() if (not up or tables[up].get(k) != v) and (n not in PLACES or k not in ('Nl', 'Nr', 'Ns'))]
    if n in PLACES and len(lines) == 1 and up != 'en_150': continue
    shown.append(n)
    assert not any('\n' in l or '"#' in l for l in lines)
    total += sum(len(l.encode()) + 1 for l in lines)
    body += [f'    private static let {n} = #"""'] + ['        ' + l for l in lines] + ['        """#']
out += [f'        case "{n}": return {n}' for n in shown] + ['        default: return nil', '        }', '    }'] + body

sup, tags = own('supplementalData'), own('likelySubtags')
week = {r: v for r, v in sup['weekData'].items()}
base = week['001']
out += ['', '    /// By region: the first day of the week, how many days its first one has, and when the weekend starts and ends. The world\'s goes first.',
        '    static let weeks = "' + '|'.join([f'001~{base[0]},{base[1]},{base[2]},{base[4]}'] + [f'{r}~{v[0]},{v[1]},{v[2]},{v[4]}' for r, v in sorted(week.items()) if r != '001' and (v[:3] + v[4:5]) != (base[:3] + base[4:5])]) + '"',
        '    /// The regions where a day has twice twelve hours.',
        '    static let twelve = "|' + '|'.join(sorted(r for r, v in sup['timeData'].items() if isinstance(v, dict) and v.get('preferred') in ('h', 'hb', 'hB'))) + '|"',
        '    /// The languages that do otherwise there.',
        '    static let cycles = "|' + '|'.join(sorted(r + '~' + ('12' if 'h' in v['preferred'] else '24') for r, v in sup['timeData'].items() if '_' in r and isinstance(v, dict))) + '|"',
        '    /// Those that there are. One that has no table is not ready, and one that isn\'t here has no words of its own.',
        '    static let languages = "|' + '|'.join(sorted({x.split('_')[0] for x in own('res_index')['InstalledLocales'] if x != 'root'})) + '|"',
        '    /// What a language is most often written in, and where.',
        '    static let likely = "' + '|'.join(f'{l}~{v}' for l, v in sorted((tags or {}).items()) if isinstance(v, str) and l.split('_')[0] in {x.split('_')[0] for x in LANGS} and len(l) < 8 and '_' in v) + '"']
zones = own('metaZones')['metazoneInfo']
by = {}
for z, all in zones.items():
    last = all[-1]
    if len(last) == 1 or last[-1].startswith('9999'):
        if last[0] in METAS: by.setdefault(last[0], []).append(z.replace(':', '/'))
out += ['    /// The zones that go by each name.', '    static let metas = """'] + ['        ' + m + '=' + '|'.join(sorted(z)) for m, z in by.items()] + ['        """']
# What each went by before that, since 1970, and until which minute.
then = {}
for z, all in zones.items():
    if len(all) > 1: then[z.replace(':', '/')] = ','.join((m if m in METAS else '') + '<' + str(int(datetime.datetime.strptime(end, '%Y-%m-%d %H:%M').replace(tzinfo=datetime.timezone.utc).timestamp()) // 60) for m, _, end in (x if len(x) == 3 else x + ['', '9999-12-31 23:59'] for x in all) if end[0] != '9')
out += ['    static let formers = "|' + '|'.join(z + '~' + v for z, v in sorted(then.items()) if v) + '|"']
# The parts of the day: `noon,12` is that hour alone and `night1,21,6` from one to the other.
said, sets = own('dayPeriods'), {}
hour = lambda x: int((x[0] if isinstance(x, list) else x).split(':')[0])
for l, k in said['locales'].items():
    if l in {x.split('_')[0] for x in LANGS}: sets.setdefault(k, []).append(l)
out += ['    static let parts = """'] + ['        ' + ' '.join(ls) + ':' + ' '.join(sorted((p + ',' + str(hour(r['at'])) if 'at' in r else p + ',' + str(hour(r['from'])) + ',' + str(hour(r['before'])) for p, r in said['rules'][k].items() if p != 'midnight'), key=lambda s: s.count(','))) for k, ls in sets.items()] + ['        """']
info, only = own('zoneinfo64'), {}
for n, r, z in zip(info['Names'], info['Regions'], info['Zones']):
    if r != '001' and isinstance(z, dict): only.setdefault(r, []).append(n)
only = {r: v[0] for r, v in only.items() if len(v) == 1} | own('metaZones')['primaryZones']
out += ['    /// The countries that go by one zone, which has their name.', '    static let sole = "|' + '|'.join(f'{z}~{r}' for r, z in sorted(only.items())) + '|"']
money = own('supplementalData', '-curr')
regions = {}
for r, all in money['CurrencyMap'].items():
    now = [c for c in all if isinstance(c, dict) and 'to' not in c and c.get('tender', 'true') != 'false']
    if now: regions.setdefault(now[0]['id'], []).append(r)
out += ['    /// Where each money is used.', '    static let money = "' + '|'.join(c + '~' + ','.join(sorted(r)) for c, r in sorted(regions.items())) + '"',
        '    /// The digits after the point of those that don\'t have two.',
        '    static let places = "' + '|'.join(f'{c}~{v[0]}' for c, v in sorted(money['CurrencyMeta'].items()) if c != 'DEFAULT' and v[0] != 2) + '"', '}', '']
open(sys.argv[2], 'w').write('\n'.join(out))
print(len(shown), 'locales', total, 'bytes')
