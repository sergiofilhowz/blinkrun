"""Writes data/locales.bin: what is said and how in every language that Unicode's CLDR has, from ICU's data (Unicode License v3).

    python3 tools/locale_table.py <folder of icu4c-*-data.zip, unpacked> <CLDR's likelySubtags.xml> data/locales.bin

What a language says is lines of `key=value|value`, in parts that are read each on its own. A place that says something another way has only those lines."""
import collections, copy, datetime, functools, os, re, subprocess, sys, tempfile
import compression.zstd as zstd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import icu

# `times` has the units of time and `coins` the usual money, which many ask for as they start: a small part is soon unpacked.
PARTS = 'core relative units languages regions money zones calendars intervals words people times coins system'.split()
TIMES = 'year quarter month week day hour minute second millisecond microsecond nanosecond'.split()
COINS = 'AED AUD BRL CAD CHF CNY CZK DKK EUR GBP HKD HUF IDR ILS INR JPY KRW MXN NOK NZD PLN RUB SAR SEK SGD THB TRY TWD USD ZAR'.split()
KINDS = dict(times='unit', coins='curr', core='locales', relative='locales', units='unit', languages='lang', regions='region', money='curr', zones='zone', calendars='locales', intervals='locales', words='rbnf', people='locales', system='locales')
CASES = 'zero one two few many other'.split()
WIDTHS = dict(w='wide', a='abbreviated', n='narrow', s='short')
CALENDARS = 'generic buddhist chinese coptic dangi ethiopic ethiopic-amete-alem hebrew indian islamic japanese persian roc'.split()
# The units that Foundation has a name for, and those that it writes them with
UNITS = set('''g-force meter-per-square-second degree arc-minute arc-second radian revolution square-kilometer square-meter square-centimeter square-inch square-foot square-yard
square-mile acre hectare milligram-ofglucose-per-deciliter millimole-per-liter part-per-1e6 permillion year quarter month week day hour minute second millisecond microsecond nanosecond
ampere milliampere ohm volt calorie foodcalorie joule kilocalorie kilojoule kilowatt-hour gigahertz hertz kilohertz megahertz liter-per-100-kilometer liter-per-kilometer mile-per-gallon
mile-per-gallon-imperial bit byte gigabit gigabyte kilobit kilobyte megabit megabyte petabyte terabit terabyte astronomical-unit centimeter decimeter fathom foot furlong inch kilometer
light-year meter micrometer mile mile-scandinavian millimeter nanometer nautical-mile parsec picometer yard lux carat gram kilogram metric-ton tonne microgram milligram ounce ounce-troy pound
stone ton gigawatt horsepower kilowatt megawatt milliwatt watt bar hectopascal inch-ofhg kilopascal megapascal millibar millimeter-ofhg pascal pound-force-per-square-inch kilometer-per-hour knot
meter-per-second mile-per-hour celsius fahrenheit kelvin generic acre-foot bushel centiliter cubic-centimeter cubic-foot cubic-inch cubic-kilometer cubic-meter cubic-mile cubic-yard cup
cup-metric deciliter fluid-ounce fluid-ounce-imperial gallon gallon-imperial liter megaliter milliliter pint quart quart-imperial tablespoon teaspoon'''.split())

data = icu.Data(sys.argv[1]); target = os.path.abspath(sys.argv[3])
# Places that Apple has and CLDR hasn't, by whom they take from; what is otherwise there was measured.
ADDED = {n: up for up, all in (x.split(': ') for x in '''en_001: en_AL en_AR en_BD en_BG en_BN en_BR en_CV en_GR en_MM en_RU en_TH
en: en_CL en_CN en_CO en_KR en_MX en_SA en_TR en_TW
es_419: es_AG es_BB es_BM es_BQ es_BS es_CW es_DM es_GD es_GY es_HT es_KN es_KY es_LC es_TC es_TT es_VC es_VG es_VI
es: es_003 es_CA'''.split('\n')) for n in all.split()}
# Of these the dates are as in most of English, and all else as in the United States.
NO_COMMA = {*('en_' + r for r in 'AR BD BR CL CZ ID JP KR MV MX TH TR'.split()), 'ar_IL', 'ar_KM', 'ar_MA'}
DATED = {'en_CL', 'en_CO', 'en_MX', 'en_SA'}
def chain(n, path=()): return [n, *chain('en_001' if n in DATED and path[:1] == ('calendar',) else ADDED[n])] if n in ADDED else data.chain(n)


def found(name, path, kind): return data.found(name, path, kind)


def fill(t, up):
    for k, v in (up if isinstance(up, dict) else {}).items():
        if k not in t: t[k] = copy.deepcopy(v)
        elif isinstance(t[k], dict): fill(t[k], v)


@functools.cache
def whole_of(name, path, kind):
    """What is at a path, and in it what only a parent has. Where one says `as is said there`, it is what is said there by the language that was asked for, not by the one that says so."""
    def plain(v):
        if isinstance(v, icu.Alias): return whole_of(name, tuple(data.target(v)), kind)
        if isinstance(v, dict): return {k: p for k, x in v.items() for p in [plain(x)] if p is not None}
        return [plain(x) for x in v] if isinstance(v, list) else v
    out = None
    for one in chain(name, path):
        here, rest = data.own(one, kind), list(path)
        while rest and here is not None and not isinstance(here, icu.Alias):
            k = rest.pop(0)
            here = here.get(k) if isinstance(here, dict) else here[int(k)] if isinstance(here, list) and k.isdigit() and int(k) < len(here) else None
        if isinstance(here, icu.Alias): here = whole_of(name, (*data.target(here), *rest), kind)
        here = plain(here)
        if here is None: continue
        if out is None: out = copy.deepcopy(here)
        elif isinstance(out, dict): fill(out, here)
        if not isinstance(out, dict): break
    return out


def get(name, path, kind='locales'):
    t = copy.deepcopy(whole_of(name, tuple(path), kind))
    return None if t == '∅∅∅' else t


def clean(t): return {k: v for k, v in (t or {}).items() if v != '∅∅∅'} if isinstance(t, dict) else {}


def plural(t, between='|'):
    """Each form with its case, or the text alone when all are the same."""
    if isinstance(t, str): return t
    t = {k: t[k] for k in CASES if k in (t or {})}
    if len(set(t.values())) == 1: return list(t.values())[0]
    return between.join(k + '~' + v for k, v in t.items())


KEYED = 'aliases parents likely weeks cycles hours zones metas formers sole places money narrow digits ciphers calendars measures'.split()


class Lines(dict):
    def put(self, k, v):
        """Names with what they stand for are found by halves, so they have to be by the order of their bytes."""
        if k in KEYED or k[0] in 'rB' or k[:2] in ('Nl', 'Nr', 'Ns', 'Nt', 'Nk', 'Nv', 'zc'): v = sorted(v, key=lambda x: x.split('~')[0].encode())
        # A bar that is said stands as U+001E.
        v = ['' if x is None or x == '∅∅∅' else x.replace('|', '\x1e') for x in v or []]
        assert not any('\n' in x for x in v), (k, v)
        if any(v): self[k] = '|'.join(v)


def get_own(n, path):
    t = data.own(n)
    for k in path: t = t.get(k) if isinstance(t, dict) else None
    return t


def core(n, out):
    own = get(n, ['NumberElements', 'default']) or 'latn'
    out.put('X', [get(n, ['ExemplarCharacters']) or ''])
    more = [x for x in (get(n, ['NumberElements', k]) for k in ('traditional', 'finance')) if x]
    out.put('nu', [own, get(n, ['NumberElements', 'native']) or own, *more])
    for s in dict.fromkeys(('latn', own)):
        # Another way to write digits has what it lacks from ours.
        e = lambda *k: get(n, ['NumberElements', s, *k]) or get(n, ['NumberElements', 'latn', *k])
        sym, pat = e('symbols'), e('patterns')
        if s != 'latn': fill(sym, get(n, ['NumberElements', 'latn', 'symbols'])); fill(pat, get(n, ['NumberElements', 'latn', 'patterns']))
        v = [sym.get(k) for k in ('decimal', 'group', 'percentSign', 'plusSign', 'minusSign', 'exponential', 'infinity', 'nan')]
        v += [str(get(n, ['NumberElements', 'minimumGroupingDigits']) or '1')] + [pat.get(k) for k in ('decimalFormat', 'percentFormat', 'currencyFormat', 'accountingFormat')]
        if sym.get('currencyDecimal') or sym.get('currencyGroup'): v += [sym.get('currencyDecimal') or sym['decimal'], sym.get('currencyGroup') or sym['group']]
        tail = '' if s == 'latn' else ':' + s
        out.put('n' + tail, v)
        out.put('nx' + tail, [sym.get('perMille'), sym.get('superscriptingExponent'), pat.get('scientificFormat'), pat.get('currencyFormat%alphaNextToNumber')])
        for k, b, f in ('ks', 'patternsShort', 'decimalFormat'), ('kc', 'patternsShort', 'currencyFormat'):
            t = e(b, f) or {}
            # The minus sign of Swahili stands where it does everywhere.
            forms = [plural({c: f.split(';')[0] for c, f in x.items()} if isinstance(x := t.get('1' + '0' * i), dict) else x, ';') for i in range(3, 20)]
            while forms and not forms[-1]: forms.pop()
            out.put(k + tail, forms)
    names(n, 'gregorian', '', out)
    g = ['calendar', 'gregorian']
    for w in 'wan':
        every = {k: v for k, v in clean(get(n, g + ['dayPeriod', 'format', WIDTHS[w]])).items() if k not in ('am', 'pm', 'midnight')}
        out.put('B' + w, [k + '~' + v for k, v in every.items()])
    # Which names have a capital in a list (1) and alone (2). A place that has any such rule has none of its language's.
    rules = next((t for t in (clean((data.own(x) or {}).get('contextTransforms')) for x in chain(n)) if t), {})
    out.put('ct', [c + str(v[0] + 2 * v[1]) for c, k in (('E', 'day-format-except-narrow'), ('c', 'day-standalone-except-narrow'), ('M', 'month-format-except-narrow'), ('L', 'month-standalone-except-narrow'), ('G', 'era-abbr'), ('N', 'era-name')) if (v := rules.get(k))])
    if (get(n, ['contextTransforms', 'relative']) or [0])[0] == 1: out.put('cap', ['1'])
    for w, mark in ('w', ''), ('a', 'Abbr'), ('n', 'Narrow'): out.put('a' + w, get(n, g + ['AmPmMarkers' + mark]))
    out.put('A', append(n, 'gregorian'))
    for t, name in ('a', 'standard'), ('o', 'or'), ('u', 'unit'):
        for w, e in ('w', ''), ('s', '-short'), ('n', '-narrow'): out.put('l' + t + w, [get(n, ['listPattern', name + e, k]) for k in ('2', 'start', 'middle', 'end')])
    out.put('q', [get(n, ['delimiters', k]) for k in ('quotationStart', 'quotationEnd', 'alternateQuotationStart', 'alternateQuotationEnd')])


def append(n, calendar):
    return [get(n, ['calendar', calendar, 'appendItems', k]) for k in ('Era', 'Year', 'Quarter', 'Month', 'Week', 'Day-Of-Week', 'Day', 'Hour', 'Minute', 'Second', 'Timezone')] \
        + [get(n, ['fields', k, 'dn']) for k in ('era', 'year', 'quarter', 'month', 'week', 'weekday', 'day', 'hour', 'minute', 'second', 'zone', 'weekOfMonth', 'dayOfYear', 'weekdayOfMonth')]


def names(n, calendar, tail, out):
    """What a calendar calls its months, days and eras, and how it writes dates."""
    g = ['calendar', calendar]
    for short, name, alone in ('M', 'monthNames', 'L'), ('E', 'dayNames', 'c'), ('Q', 'quarters', 'q'):
        for w in WIDTHS:
            if w == 's' and short != 'E': continue
            f, a = get(n, g + [name, 'format', WIDTHS[w]]), get(n, g + [name, 'stand-alone', WIDTHS[w]])
            # A month that is there twice, in a leap year, and what such a year's seventh is called.
            f, a = ([x for x in v] if isinstance(v, list) else [] for v in (f, a))
            out.put(tail + short + w, f)
            if a != f: out.put(tail + alone + w, a)
    for w in 'wan':
        eras = get(n, g + ['eras', WIDTHS[w]])
        if isinstance(eras, dict): eras = [eras.get(str(i)) for i in range(1 + max([int(k) for k in eras if k.isdigit()] or [-1]))]
        # Of Japan's 237, those before Meiji are there in Japanese, and in the letters that most have.
        out.put(tail + 'G' + w, eras[-5:] if calendar == 'japanese' and n not in ('root', 'ja') and eras and len(eras) > 200 else eras)
    out.put(tail + 'D', [x if isinstance(x, str) else x[0] for x in get(n, g + ['DateTimePatterns']) or []]); out.put(tail + 'Dt', get(n, g + ['DateTimePatterns%atTime']) or (['{1} {0}'] * 4 if n == 'root' else None))
    all = clean(get(n, g + ['availableFormats']))
    out.put(tail + 'S', [k + '~' + (f if isinstance(f, str) else f.get('other', '')) for k, f in sorted(all.items()) if f and k not in ('MMMMW', 'yw')]) # Apple's knows of no weeks here.


def relative(n, out):
    for u in 'year quarter month week day hour minute second'.split():
        for w, e in ('w', ''), ('s', '-short'), ('n', '-narrow'):
            # A width that lacks something takes it from the wider one before it comes to be in no language.
            f = {}
            for ways in chain(n)[:-1], ['root']:
                for x in {'-narrow': ('-narrow', '-short', ''), '-short': ('-short', ''), '': ('',)}[e]:
                    for up in ways: fill(f, found(up, ['fields', u + x], 'locales'))
            rel, time = clean(f.get('relative')), f.get('relativeTime', {})
            out.put('r' + w + u, [k + '~' + v for k, v in sorted(rel.items())] + ['+' + k + '~' + v for k, v in clean(time.get('future')).items()] + ['-' + k + '~' + v for k, v in clean(time.get('past')).items()])


@functools.cache
def all_units():
    t = found('root', ['unitsShort'], 'unit')
    return [(g, u) for g in t if g not in ('compound', 'coordinate') for u in t[g] if u in UNITS]


def units(n, out, times=False):
    for group, u in all_units():
        if (u in TIMES) != times: continue
        for w, e in ('w', ('', 'Short')), ('s', ('Short',)), ('n', ('Narrow', 'Short')):
            f, more = {}, {}
            for ways in chain(n)[:-1], ['root']:
                for x in e:
                    for up in ways:
                        t = found(up, ['units' + x, group, u], 'unit') or {}
                        if 'other' not in f: fill(f, {k: v for k, v in t.items() if k in CASES})
                        fill(more, {k: v for k, v in t.items() if k == 'dnam'})
            out.put('u' + w + u, plural(f).split('|') + [k + '~' + more[k] for k in more])


def times(n, out):
    units(n, out, True)
    t = get(n, ['durationUnits'], 'unit') or {}
    out.put('ud', [t.get(k) for k in ('hm', 'hms', 'ms')])


def languages(n, out):
    for key, name in ('Nl', 'Languages'), ('Ns', 'Scripts'), ('Nsa', 'Scripts%stand-alone'), ('Nv', 'Variants'), ('Nk', 'Keys'):
        t = clean(get(n, [name], 'lang'))
        if key == 'Nk': t = {k: v for k, v in t.items() if k in ('calendar', 'collation', 'currency')}
        # No function calls English as it is in Australia `Australian English`.
        if key == 'Nl': t = {k: v for k, v in t.items() if not re.search('_([A-Z]{2}|[0-9]{3})$', k)}
        out.put(key, [k + '~' + v for k, v in sorted(t.items()) if isinstance(v, str)])
    for k, v in clean(get(n, ['Types'], 'lang')).items():
        if k in ('calendar', 'collation'): out.put('Nt' + k, [a + '~' + b for a, b in sorted(clean(v).items())])
    out.put('Np', [get(n, ['localeDisplayPattern', k], 'lang') for k in ('pattern', 'separator', 'keyTypePattern')])


def regions(n, out):
    # Hong Kong goes without China as Apple has it.
    short = clean(get(n, ['Countries%short'], 'region'))
    out.put('Nr', [k + '~' + (short.get(k, v) if k in ('HK', 'MO') else v) for k, v in sorted(clean(get(n, ['Countries'], 'region')).items())])


def narrow_money(c, symbol, narrow):
    """Nothing, where it's as nearly everywhere."""
    usual = NARROW.get(c, symbol)
    return '' if (narrow or symbol) == usual else narrow or symbol


# The money of a place whose own language isn't meant, as the phone shows it there.
SIGNS = {n: (c, sign) for n, c, sign in (x.split() for x in '''en_AR ARS $
en_BD BDT ৳
en_BN BND $
en_CL CLP $
en_CN CNY ¥
en_CO COP $
en_CV CVE \u200b
en_GY GYD $
en_MX MXN $
en_MY MYR RM
en_TR TRY ₺
en_TW TWD $
es_CA CAD $'''.split('\n'))}


def money(n, out, usual=False):
    narrow, many = clean(get(n, ['Currencies%narrow'], 'curr')), get(n, ['CurrencyPlurals'], 'curr') or {}
    for c, one in sorted((get(n, ['Currencies'], 'curr') or {}).items()):
        # The riyal has had a sign of its own since 2025.
        if one[0] == 'SAR': one = ['\u20c1', *one[1:]]
        if (c in COINS) == usual: out.put('c' + c, [one[0], narrow_money(c, one[0], narrow.get(c)), one[1], plural(many.get(c), ';')])
    c, sign = SIGNS.get(n, (None, None))
    if c and (c in COINS) == usual:
        up = n.rsplit('_', 1)[0]; narrow, many = clean(get(up, ['Currencies%narrow'], 'curr')), get(up, ['CurrencyPlurals'], 'curr') or {}
        out.put('c' + c, [sign, narrow_money(c, sign, narrow.get(c)), get(up, ['Currencies'], 'curr')[c][1], plural(many.get(c), ';')])


def coins(n, out):
    money(n, out, True)
    out.put('cp', plural(get(n, ['CurrencyUnitPatterns'], 'curr')).split('|'))


def zones(n, out):
    t = get(n, ['zoneStrings'], 'zone')
    out.put('z', [t.get('gmtFormat'), t.get('gmtZeroFormat') or 'GMT', t.get('hourFormat'), t.get('regionFormat'), t.get('regionFormatStandard'), t.get('regionFormatDaylight'), t.get('fallbackFormat')])
    cities, own = [], []
    for k, v in sorted(t.items()):
        if not isinstance(v, dict): continue
        said = [v.get(x) for x in ('lg', 'ls', 'ld', 'sg', 'ss', 'sd')]
        if k.startswith('meta:'): out.put('z' + k[5:], said)
        elif any(said): out.put('z/' + k.replace(':', '/'), said)
        if not k.startswith('meta:') and v.get('ec'): cities.append(k.replace(':', '/') + '~' + v['ec'])
    out.put('zc', cities)


def calendars(n, out):
    for c in CALENDARS:
        mine = Lines(); names(n, c, '', mine)
        t = lambda *k: get(n, ['calendar', c, *k])
        if c == 'generic': mine.put('A', append(n, 'generic'))
        if c in ('chinese', 'dangi'):
            mine.put('leap', [(t('monthPatterns', a, b) or {}).get('leap') for a, b in (('format', 'wide'), ('format', 'abbreviated'), ('format', 'narrow'), ('numeric', 'all'))])
            for k in 'years',: mine.put('cycle' + k, t('cyclicNameSets', k, 'format', 'abbreviated'))
        # What all calendars have alike is said once, and what is as in the usual one isn't said.
        for k, v in mine.items():
            usual = out.get('ygeneric:' + k) if c != 'generic' else None
            if v == usual or k[0] in 'EcQqML' and v == said(n).get(k): continue
            out['y' + c + ':' + k] = v


@functools.cache
def said(n):
    out = Lines(); names(n, 'gregorian', '', out); return out


def intervals(n, out):
    for c in 'gregorian', 'generic':
        t, tail = clean(get(n, ['calendar', c, 'intervalFormats'])), 'i' if c == 'gregorian' else 'ig'
        for k, v in sorted(t.items()):
            if k == 'fallback': out.put(tail + '*', [v])
            elif isinstance(v, dict): out.put(tail + ':' + k, [a + '~' + b for a, b in sorted(clean(v).items())])
    # What one calendar has otherwise than all that aren't ours.
    for c in CALENDARS:
        if c in ('generic', 'dangi') or c == 'japanese' and n == 'en_001': continue
        mine = Lines()
        for k, v in sorted(clean(get(n, ['calendar', c, 'intervalFormats'])).items()):
            if isinstance(v, dict): mine.put(k, [a + '~' + b for a, b in sorted(clean(v).items())])
        for k, v in mine.items():
            if v != out.get('ig:' + k): out['i' + c + ':' + k] = v


def apart(n): return n != 'root' and '_' in n and 'root' in chain(n)[1:2] and not data.own(n, 'rbnf')


def words(n, out):
    """How numbers are spelled: a rule each, as ICU writes them. Who has none spells them as in English, but a language in another script than its own writes figures."""
    if n == 'root': return
    for k, name in ('ws', 'SpelloutRules'), ('wo', 'OrdinalRules'):
        t = get(n, ['RBNFRules', name], 'rbnf')
        if t: assert not any('\n' in x or '\x1f' in x for x in t); out[k] = '\x1f'.join(t)


def people(n, out):
    t = get(n, ['personNames']) or {}
    order = t.get('nameOrderLocales', {})
    out.put('pn', [t.get('foreignSpaceReplacement'), t.get('nativeSpaceReplacement'), t.get('initialPattern', {}).get('initial'), t.get('initialPattern', {}).get('initialSequence')])
    for k, v in order.items(): out.put('po' + k, v if isinstance(v, list) else [v])
    for k, v in sorted(t.get('namePattern', {}).items()): out.put('pp' + k, v if isinstance(v, list) else [v])


def system(n, out):
    """What the system says in an app, all in the order of English, which alone has the words that they stand for."""
    if n in SYSTEM: out['w'] = '|'.join(SYSTEM['en'] if n == 'en' else [SYSTEM[n].get(k, '').replace('|', '') for k in SYSTEM['en']])


def system_words():
    """The lines of system_words.txt, by language."""
    out = {}
    for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'system_words.txt'), encoding='utf-8'):
        l = l.rstrip('\n')
        if l[:1] == '#' or not l: continue
        if l[0] == '<': here = out[l[1:]] = {}; continue
        k, _, v = l.partition('='); here[k] = v
    for n, own in out.items():
        if n not in data.installed: raise SystemExit(f'system_words.txt: no language is called {n}')
        for k, v in own.items():
            if k not in out['en'] or n != 'en' and not v or any((x in k) != (x in v) for x in ('{0}', '{1}') if n != 'en'): raise SystemExit(f'system_words.txt: {n}: {k}={v}')
    return out


SYSTEM = system_words()


def says(n, part):
    """Whether a file has anything there but where it takes from."""
    own = data.own(n, KINDS[part]) or {}
    if part == 'system': return n in SYSTEM
    return (part, n) in MEASURED or n in SIGNS and part in ('money', 'coins') or n in DATED and part == 'calendars' or part == 'words' and apart(n) or any(not k.startswith('%%') and k != 'Version' for k in own)


@functools.cache
def lines(n, part):
    """All that is so in a place, and nothing that its parent says too."""
    up = chain(n)[1] if n != 'root' else None
    if up and not says(n, part): return {}
    # What the parent has and the place hasn't is there as nothing.
    own, its = whole(n, part), whole(up, part) if up else {}
    return {k: v for k, v in own.items() if its.get(k) != v} | {k: '' for k in its if k not in own}


@functools.cache
def whole(n, part):
    if n != 'root' and not says(n, part): return whole(chain(n)[1], part)
    out = Lines(); globals()[part](n, out)
    patch(n, part, out)
    return out


names_all = sorted([n for n in data.installed if '%%ALIAS' not in data.own(n)] + [*ADDED])


def world():
    """What is so whatever is spoken: where weeks begin, which money is whose, when a number is one or many."""
    out, sup, misc = Lines(), data.own('supplementalData', 'misc'), lambda n: data.own(n, 'misc')
    out.put('version', [sup['cldrVersion']])
    out.put('names', names_all)
    out.put('aliases', [n + '~' + data.own(n)['%%ALIAS'] for n in data.installed if '%%ALIAS' in data.own(n)])
    # Of those whose parent isn't what is before their last `_`.
    out.put('parents', [n + '~' + chain(n)[1] for n in names_all if n != 'root' and chain(n)[1] != (n.rsplit('_', 1)[0] if '_' in n else 'root')])
    # The first day, how many days the first week has, when the weekend starts and ends. The world's goes first.
    week = sup['weekData']; base = week['001']; of = lambda v: f'{v[0]},{v[1]},{v[2]},{v[4]}'
    # As Apple's has it.
    week = week | {r: [*v, *week.get(r, base)[2:]] for r, v in dict(CN=[1, 5], DZ=[2, 1], JO=[1, 1], SI=[2, 4]).items()}
    week |= dict(BD=[*week.get('BD', base)[:2], *week['EG'][2:]], DZ=[*week['DZ'][:2], *base[2:]])
    out.put('weeks', ['001~' + of(base)] + [r + '~' + of(v) for r, v in week.items() if r != '001' and of(v) != of(base)])
    within = sup['territoryContainment']
    out.put('within', [k + '~' + ','.join(v) for k, v in sorted(within.items()) if isinstance(v, list)])
    out.put('groups', [k + '~' + ','.join(v) for k, v in sorted(within['grouping'].items())])
    # Where a day has twice twelve hours, and the languages that do otherwise there.
    hours = {r: v for r, v in sup['timeData'].items() if isinstance(v, dict) and 'preferred' in v}
    out.put('twelve', sorted(r for r, v in hours.items() if v['preferred'] in ('h', 'hb', 'hB') and '_' not in r))
    out.put('cycles', sorted(r + '~' + ('12' if 'h' in v['preferred'] else '24') for r, v in hours.items() if '_' in r))
    out.put('hours', sorted(r + '~' + v['preferred'] + ',' + (v['allowed'] if isinstance(v['allowed'], str) else ' '.join(v['allowed'])) for r, v in hours.items()))
    # Where a few are spoken that CLDR leaves out; Kashmiri and Urdu are written in Nastaliq.
    more = {x.split('_')[0]: x for x in '''acf_Latn_MQ ain_Kana_JP apw_Latn_US ber_Tfng_MA com_Latn_US crj_Cans_CA crm_Cans_CA cst_Latn_US cwd_Cans_CA fla_Latn_US gcf_Latn_GP hch_Latn_MX hmn_Hmng_CN isc_Latn_PE kio_Latn_US
ks_Aran_IN lut_Latn_US mid_Mand_IQ nez_Latn_US shp_Latn_PE sjd_Cyrl_RU sje_Latn_SE sju_Latn_SE srs_Latn_CA ur_Aran_PK'''.split()}
    out.put('likely', sorted('~'.join(x) for x in (dict(re.findall(r'<likelySubtag from="(\w+)" to="(\w+)"/>', open(sys.argv[2], encoding='utf-8').read())) | more).items()))
    meta = misc('metaZones'); by, then = {}, {}
    # As an iPhone has it: the part of Chile that stays in summer is still Chile's, and Morocco goes back to Western Europe's time.
    meta['metazoneInfo'] |= {'America:Punta_Arenas': [['Chile']], 'America:Coyhaique': [['Chile']]}
    for z in 'Casablanca', 'El_Aaiun': meta['metazoneInfo']['Africa:' + z] += [['', '2018-10-28 02:00', '2026-09-20 02:00'], ['Europe_Western', '2026-09-20 02:00', '9999-12-31 23:59']]
    for z, all in meta['metazoneInfo'].items():
        z, all = z.replace(':', '/'), [x if len(x) == 3 else x + ['', '9999-12-31 23:59'] for x in all]
        if all[-1][2][0] == '9': by.setdefault(all[-1][0], []).append(z)
        # What each went by before that, since 1970, and until which minute.
        old = [m + '<' + str(int(datetime.datetime.strptime(end, '%Y-%m-%d %H:%M').replace(tzinfo=datetime.timezone.utc).timestamp()) // 60) for m, _, end in all if end[0] != '9']
        if old: then[z] = ','.join(old)
    # What CLDR calls a zone that has other names too: often the one it had first. Those of the old rules of the United States are themselves.
    out.put('zones', [k.replace(':', '/') + '~' + v.replace(':', '/') for k, v in misc('timezoneTypes')['typeAlias']['timezone'].items() if not re.match('[A-Z]{3}[0-9]', k)])
    out.put('metas', [m + '~' + ','.join(sorted(z)) for m, z in sorted(by.items())])
    out.put('formers', [z + '~' + v for z, v in sorted(then.items())])
    # Whose clock tells the time of them in each country, and in the world: one that differs says where it is.
    out.put('meant', sorted(m + '~' + r + '~' + z.replace(':', '/') for m, all in meta['mapTimezones'].items() for r, z in all.items()))
    info, only, other = misc('zoneinfo64'), {}, {k.replace(':', '/') for k in misc('timezoneTypes')['typeAlias']['timezone']}
    for n, r in zip(info['Names'], info['Regions']):
        if r != '001' and n not in other and '/' in n: only.setdefault(r, []).append(n)
    # The countries that go by one zone, which has their name.
    out.put('sole', [f'{z}~{r}' for r, z in sorted(({r: v[0] for r, v in only.items() if len(v) == 1} | {r: z.replace(':', '/') for r, z in meta['primaryZones'].items()}).items())])
    # The parts of the day: `noon,12` is that hour alone and `night1,21,6` from one to the other.
    days, sets = misc('dayPeriods'), {}
    hour = lambda x: int((x[0] if isinstance(x, list) else x).split(':')[0])
    for l, k in days['locales'].items(): sets.setdefault(k, []).append(l)
    for k, ls in sets.items():
        v = sorted((p + ',' + str(hour(r['at'])) if 'at' in r else p + ',' + str(hour(r['from'])) + ',' + str(hour(r['before'])) for p, r in days['rules'][k].items() if p != 'midnight'), key=lambda s: s.count(','))
        for l in ls: out.put('parts:' + l, v)
    # Which money is where, and how many digits it has after the point, and what it is rounded to, when that isn't two and none; then the same for cash.
    coins = data.own('supplementalData', 'curr'); regions = {}
    for r, all in coins['CurrencyMap'].items():
        now = [c for c in all if isinstance(c, dict) and 'to' not in c and c.get('tender', 'true') != 'false']
        if now: regions.setdefault(now[0]['id'], []).append(r)
    regions['VED'] = regions.pop('VES')
    out.put('money', [c + '~' + ','.join(sorted(r)) for c, r in sorted(regions.items())])
    out.put('places', [c + '~' + ','.join(map(str, v)) for c, v in sorted((coins['CurrencyMeta'] | {'RSD': [0, 0, 0, 0]}).items()) if c != 'DEFAULT']) # Serbia's as Apple has them
    counts = misc('plurals')
    for key, which in ('p', 'locales'), ('o', 'locales_ordinals'):
        for l, k in sorted(counts[which].items()):
            rules = [c + '~' + rule.split('@')[0].strip() for c, rule in counts['rules'][k].items() if c != 'other'] if k else []
            out.put(key + ':' + l, rules or ['other~'])
    ranges = misc('pluralRanges')
    for l, k in sorted(ranges['locales'].items()): out.put('pr:' + l, [','.join(r) for r in ranges['rules'][k]])
    out.put('digits', [k + '~' + v['desc'] for k, v in misc('numberingSystems')['numberingSystems'].items() if not v['algorithmic'] and v['radix'] == 10])
    out.put('ciphers', [k + '~' + v['desc'] for k, v in misc('numberingSystems')['numberingSystems'].items() if v['algorithmic']])
    out.put('calendars', [r + '~' + ','.join(v if isinstance(v, list) else [v]) for r, v in sup['calendarPreferenceData'].items()])
    # 0 metric, 1 of the United States, 2 British; then that of heat.
    out.put('measures', [r + '~' + str(v.get('MeasurementSystem', 0)) + ',' + str(v.get('MeasurementSystemCategory', {}).get('temperature', v.get('MeasurementSystem', 0) % 2)) for r, v in sup['measurementData'].items() if 'MeasurementSystem' in v or 'MeasurementSystemCategory' in v])
    for q, uses in misc('units')['unitPreferenceData'].items():
        for u, places in uses.items():
            # What is eaten is counted in `calories` or in kilojoules in more places than CLDR has; those asked were the main ones of 63 languages.
            if (q, u) == ('energy', 'food'): places = dict(places, **{r: [dict(unit='foodcalorie')] for r in 'AE BR CA IL SA TW US'.split()}, **{r: [dict(unit='kilojoule')] for r in ('AU', 'NZ')})
            out.put(f'use:{q}:{u}', [r + '~' + ';'.join(x['unit'] + ('>' + str(x['geq']) if 'geq' in x else '') + ('^' + x['skeleton'] if 'skeleton' in x else '') for x in v) for r, v in places.items()])
    out.put('surnames', sup['personNamesDefaults']['nameOrderLocalesDefault']['surnameFirst'])
    out.put('countries', [','.join(x) for x in sup['codeMappings']])
    alias = misc('metadata')['alias']['language']
    out.put('threes', [v['replacement'] + '~' + k for k, v in alias.items() if v['reason'] == 'overlong' and len(k) == 3 and len(v['replacement']) == 2])
    out.put('eras', [k + '~' + ','.join(map(str, v['start'])) for k, v in sorted(sup['calendarData']['japanese']['eras'].items(), key=lambda x: int(x[0])) if 'start' in v])
    # How numbers are written with letters, whatever the language
    out['wn'] = '\x1f'.join(found('root', ['RBNFRules', 'NumberingSystemRules'], 'rbnf'))
    out.update(MEASURED['world', '*'])
    return out


def measured():
    """The lines of measured.txt, by part and place."""
    out = collections.defaultdict(dict)
    for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'measured.txt'), encoding='utf-8'):
        if l[0] == '#': continue
        part, place, one = l.rstrip('\n').split(' ', 2); k, v = one.split('=', 1)
        out[part, place][k] = v
    return out


MEASURED = measured()
NARROW = dict(x.split('~') for x in MEASURED['world', '*']['narrow'].split('|'))


PLAIN = lambda k: whole('root', 'intervals')['ig:' + k].replace('\u2009', ' ')


def patch(n, part, out):
    """What Apple's says otherwise, as it was measured on a simulator of iOS 27. What holds for a language holds for its places, but where they have their own."""
    l = n.split('_')[0]
    def swap(keys, *pairs):
        for k in keys.split():
            for a, b in pairs:
                if k in out: out[k] = out[k].replace(a, b)
    def item(k, i, v):
        if k in out: x = out[k].split('|'); x[i] = v(x[i]) if callable(v) else v; out[k] = '|'.join(x)
    def named(k, **names):
        if k in out: out[k] = '|'.join(x.split('~')[0] + '~' + names.get(x.split('~')[0], x.split('~', 1)[1]) for x in out[k].split('|'))
    if part == 'core':
        # A date of middling length and a time are joined as long ones are.
        if l in ('en', 'fr'): item('Dt', 2, out['Dt'].split('|')[1])
        if l == 'en': swap('Ma La', ('Sept', 'Sep')); item('A', 5, '{0}, {1}')
        if l == 'pl': out['Dt'] = "|".join(["{1} 'o' {0}"] * 3 + ['{1}, {0}'])
        if n == 'en_CA': out['aw'] = out['aa'] = 'AM|PM'
        if l == 'sv': out['S'] += '|MMM~MMM|MMMM~MMMM'; out['Dt'] = '{1} {0}|{1} {0}|{1} {0}|{1} {0}'; item('D', 0, "'kl'. HH:mm:ss zzzz"); swap('S', ('~LLLL', '~MMMM'))
        if l == 'de': out['S'] = re.sub(r'(?<!E)E, ', 'E ', out['S']) + '|MMMMEEEEd~EEEE, d. MMMM'; out['cap'] = '1'
        if l in ('ja', 'zh'): swap('D S', ('日E', '日 E')); swap('S', ('~H:mm (E)', '~E H:mm'), ('~EHH:mm', '~E HH:mm'))
        if l == 'zh' and '_Hant' not in n:
            swap('S', ('|hm~ah:mm|', '|hm~Bh:mm|'), ('|h~ah时', '|h~Bh时')); out['las'] = out['lan'] = out['law']
            out['Da'] = out['D'].replace('zzzz HH', 'zzzzHH').replace('z HH', 'zHH') # by a DateFormatter's styles alone
        if l == 'ko': item('D', 7, 'y. M. d.')
        if l == 'nl': swap('S', (' a|', '\u202fa|'))
        if l == 'ru': item('Ma', 2, 'марта'); [out.__setitem__(k, '|'.join(x.capitalize() for x in out['E' + k[1]].split('|'))) for k in ('Ea', 'ca', 'Es', 'cs')]
        # These two come of the day's in digits, as they do in another country.
        if l == 'hi': out['S'] = re.sub(r'(?<=\|)yMM(dd)?~[^|]*\|', '', out['S'])
        if l == 'vi': out['S'] += '|yMMdd~dd/MM/y'
        if 'S' in out: out['S'] = '|'.join(k + '~' + v for k, v in sorted(dict(x.split('~', 1) for x in out['S'].split('|')).items()))
    if part == 'relative':
        if l == 'sv': swap('rwday rsday rnday', ('i dag', 'idag'), ('i går', 'igår'), ('i morgon', 'imorgon'))
        if l in ('nb', 'no'): swap('rwday rsday rnday', ('one~om {0} døgn', 'one~om {0} dag'), ('one~for {0} døgn', 'one~for {0} dag'), ('døgn', 'dager'))
        if n.startswith('zh_Hant'): out.update({k: re.sub(r' ?\{0\} ?', '{0}', v) for k, v in out.items() if k[0] == 'r' and '{0}' in v})
        if l == 'ru': swap('rnday', ('дн.', 'дн'))
    def more(k, **forms):
        """Puts those of a calendar's forms that are otherwise in place of its own, or of what all that aren't ours have."""
        had = out.get(k) or out.get('ygeneric:S', '')
        out[k] = '|'.join(a + '~' + b for a, b in sorted((dict(x.split('~', 1) for x in had.split('|') if x) | forms).items()))
    if part == 'calendars':
        # Names, and how dates are written, in calendars that aren't ours.
        if l == 'en':
            out['yislamic:La'] = whole('root', part)['yislamic:Ma']; out['yislamic:Ma'] = 'Mhrm.|Safr.|Rab.\u202fI|Rab.\u202fII|Jmd.\u202fI|Jmd.\u202fII|Rajb.|Shbn.|Rmdn.|Shwl.|Dhuʻl-Q.|Dhuʻl-H.'
        if n == 'en': swap('yjapanese:D yjapanese:S', ('y GGGGG', 'GGGGGy'), ('y G', 'G y'))
        if l == 'ms': out['yislamic:Ma'] = 'Mhrm.|Safr.|Rab. Awal|Rab. Akhir|Jum. Awal|Jum. Akhir|Rej.|Sya.|Rmdn.|Syaw.|Zulka.|Zulhi.'; out.pop('yislamic:La', None)
        if l == 'ur': out['yislamic:Mw'] = 'محرم|صفر|ربیع الاول|ربیع الثانی|جمادی الاول|جمادی الثانی|رجب|شعبان|رمضان|شوال|ذو القعدہ|ذو الحجہ'; out['yislamic:Ma'] = 'محرم|صفر|ربیع ۱|ربیع ۲|جما ۱|جما ۲|رجب|شعبان|رمضان|شوال|ذو ق|ذو ح'; out.pop('yislamic:La', None)
        if l == 'ckb': out['ypersian:Ma'] = out['ypersian:Lw'] = 'خاکەلێوە|بانەمەڕ|جۆزەردان|پووشپەڕ|گەلاوێژ|خەرمانان|ڕەزبەر|خەزەڵوەر|سەرماوەز|بەفرانبار|ڕێبەندان|رەشەمێ'; out.pop('ypersian:La', None)
        if l == 'he': [item('yhebrew:' + k, i, v) for k in ('Mw', 'Ma') for i, v in ((1, 'חשון'), (9, 'סיון'))]; out['yhebrew:Ga'] = out['yhebrew:Gn'] = 'לבה״ע'
        if l == 'ko': out['ychinese:Mw'] = out['ychinese:Ma'] = '|'.join(f'{i}월' for i in range(1, 13))
        if l == 'zh':
            for k, x in ('Mw', '冬月'), ('Ma', '冬月'), ('Mn', '冬'): item('ychinese:' + k, 10, x)
            # Its days have names of their own where the year is there too.
            for k in ('ychinese:D', 'ychinese:S'):
                if k in out: out[k] = '|'.join(re.sub('(M+)d日?(?!.*~)', r'\1ddd', x) if 'r' in x.split('~')[-1] else x for x in out[k].split('|'))
            if '_Hant' in n: swap('yroc:D yroc:S', ('Gy', 'G y'), ('~G y', '~G y'), ('日E', '日 E')); swap('yroc:S', *[('|' + a, '|' + a.replace(' ', '')) for a in ('G y~', 'G yM', 'G yQ')])
            else: item('ychinese:D', 7, 'r-M-d')
        if l in ('ja', 'zh'): [swap(k, ('日E', '日 E')) for k in list(out) if k.endswith(':D') or l == 'ja' and k.endswith(':S')]
        if l == 'ja': item('yjapanese:D', 6, 'GGGGGy/MM/dd'); item('yjapanese:D', 7, 'GGGGGy/MM/dd'); item('ychinese:D', 7, 'U/M/d'); more('yjapanese:S', GyMd='GGGGGy/MM/dd', yyyyMd='GGGGGy/MM/dd')
        if l == 'fr':
            out['yhebrew:D'] = out['ygeneric:D'].replace(' GGGGG', '').replace(' G', '')
            more('yhebrew:S', GyMd='d/M/y', GyMMMd='d MMM y', GyMMMEd='E d MMM y', GyMMMMd='d MMMM y', GyMMMMEd='E d MMMM y')
        if l == 'fr': more('yislamic:S', yyyyMd='dd/MM/y GGGGG')
        if l == 'hi': more('yindian:S', yyyyMMMMEEEEd='EEEE, d MMMM y G')
        if l == 'ar':
            for k in [k for k in out if k.endswith(':S')]: out[k] = out[k].replace('MMM y G', 'MMM، y G')
            more('yislamic:S', GyMd='d MMM، y G', yyyyMd='d MMM، y G'); item('ygeneric:D', 12, '{1}، {0}'); item('ygeneric:Dt', 3, '{1}، {0}')
        if n == 'ar_SA': more('yislamic:S', M='LLL', yyyyMMdd='dd MMM، y G')
        if n in ('ps', 'ckb_IR'): more('ypersian:S', yyyyMMdd='G y-MM-dd')
    if part == 'intervals':
        if l == 'ar' and 'ig:GyMMMd' in out: out['ig:GyMMMd'] = out['ig:GyMMMd'].replace('MMM y', 'MMM، y'); out['iislamic:GyMMMd'] = PLAIN('GyMMMd'); out['ig:GyMd'] = '|'.join(k + '~d\u200f/M\u200f/y – d\u200f/M\u200f/y G' for k in 'Mdy'); out['ig:hm'] = PLAIN('hm').replace(' a', '\xa0a')
        # What an iPhone has for all comes there with other spaces.
        if l == 'zh': out['ig:GyMMMd'], out['ig:GyMd'] = PLAIN('GyMMMd'), PLAIN('GyMd'); out['ijapanese:GyMd'] = PLAIN('GyMd').replace('G', 'GGGGG'); out.update({'ig:hm': PLAIN('hm')} if '_Hant' in n else {}); out['ig*'], out['ichinese*'] = ('{0}至{1}', '{0}至{1}') if '_Hant' in n else (whole('root', part)['ig*'], '{0}–{1}')
        if l == 'ko': out['ig*'] = whole('root', part)['ig*']
        # Half of the day is told of both ends, and of each with its own word.
        if l in ('hi', 'ur'): out['ig:hm'] = '-'
        if l == 'hi': out['iindian:GyMMMd'] = 'M~d MMM – d MMM y G|d~d–d MMM y G|y~d MMM y – d MMM y G'; out['iindian:GyMd'] = '|'.join(k + '~d/M/y – d/M/y G' for k in 'Mdy').replace('d/M/y', 'dd/MM/y')
        if l == 'ru':
            out['ig*'] = '{0}—{1}'; out['ig:GyMMMd'] = 'M~d MMM\u2009—\u2009d MMM y\u202f\'г\'. G|d~d—d MMM y\u202f\'г\'. G|y~d MMM y\u2009—\u2009d MMM y\u202f\'гг\'. G'; out['ig:GyMd'] = '|'.join(k + '~dd.MM.y—dd.MM.y G' for k in 'Mdy')
    if part == 'calendars' and l in ('en', 'fr') and 'ygeneric:Dt' in out: item('ygeneric:Dt', 2, out['ygeneric:Dt'].split('|')[1]); out['yjapanese:Dt'] = '|'.join([out['ygeneric:Dt'].split('|')[1]] * 2 + [out['ygeneric:Dt'].split('|')[3]] * 2)
    if part == 'calendars' and l == 'ar':
        # The year stands apart from the month, and a Muslim's month is never a number.
        for k in [k for k in out if k.endswith(':D')]: item(k, 4, lambda x: re.sub('MMMM y', 'MMMM، y', x)); item(k, 5, lambda x: re.sub('MMMM y', 'MMMM، y', x))
        item('yislamic:D', 6, 'd MMM، y G'); item('yislamic:D', 7, 'd MMM، y G')
        out['yislamic:Dt'] = '|'.join(['{1}، {0}'] * 4); item('yislamic:D', 12, '{1}، {0}')
        for k in [k for k in out if k.endswith((':D', ':S'))]: out[k] = out[k].replace('h:mm a', 'h:mm\xa0a').replace('h:mm:ss a', 'h:mm:ss\xa0a')
    if part == 'calendars' and l == 'fa':
        # What joins a day and a time, as with the other calendar but for the signs between.
        ways = ['{1} ساعت {0}', '{1} ساعت {0}', '{1}، {0}', '{1}, {0}']; out['ypersian:Dt'] = '|'.join(ways)
        for i, v in enumerate([ways[2], *ways], 8): item('ypersian:D', i, v)
    if part == 'units' and l == 'en': swap('uwgeneric', (' temperature', ''))
    if part == 'units' and l == 'ar': swap('uwgeneric usgeneric ungeneric', ('°', '°\u200f'))
    if part == 'coins' and l == 'ja': item('cJPY', 0, '¥'); item('cJPY', 1, '￥')
    if part == 'languages':
        if l == 'en': named('Nl', zh_Hans='Chinese, Simplified', zh_Hant='Chinese, Traditional'); named('Ntcalendar', dangi='Korean Calendar')
        if l == 'ja': swap('Np', ('{0} ({1})', '{0}（{1}）')); swap('Nsa', ('(', '（'), (')', '）'))
    if part == 'words':
        # A thousand by itself, and what goes with two or five of them.
        if l == 'ro': swap('ws', ('una sută', 'o sută'), ('una mie', 'o mie'), ('12: >>sprezece', '12: >>sprezece;\x1f16: șaisprezece;\x1f17: >>sprezece'), ('1000000: <%spellout-cardinal-neuter< milion[', '1000000: un milion['), ('< mii[ >>];', '< mii[ >>];\x1f20000: <%spellout-cardinal-feminine< de mii[ >>];'))
        if l == 'hr': swap('ws', ('1000: tisuću[', '1000: tisuća['), ('< tisuće[', '< $(cardinal,one{tisuća}few{tisuće}other{tisuća})$['), ('5000: <%spellout-cardinal-feminine< tisuća[ >>];\x1f', ''), ('1000000: <%spellout-cardinal-masculine< milijun[', '1000000: milijun['))
        if l == 'sr': swap('ws', ('[ и >>]', '[ >>]'), ('[ i >>]', '[ >>]'), ('<%spellout-cardinal-feminine< хиљаду[', 'хиљада['), ('<%spellout-cardinal-feminine< hiljadu[', 'hiljada['), ('< хиљада[', '< $(cardinal,one{хиљада}few{хиљаде}other{хиљада})$['), ('< hiljada[', '< $(cardinal,one{hiljada}few{hiljade}other{hiljada})$['))
        if l == 'cs': swap('ws', ('1000: <%spellout-cardinal-feminine< tisíc[ >>];\x1f2000: <%spellout-cardinal-feminine<', '1000: tisíc[ >>];\x1f2000: <%spellout-cardinal-masculine<'), ('5000: <%spellout-cardinal-feminine<', '5000: <%spellout-cardinal-masculine<'), ('%spellout-numbering:\x1f0: =%spellout-cardinal-masculine=;', '%spellout-numbering:\x1f0: =%spellout-cardinal-masculine=;\x1f1: jedna;\x1f2: =%spellout-cardinal-masculine=;'))
        if l == 'sk': swap('ws', ('100: <%spellout', '100: sto[ >>];\x1f200: <%spellout'), ('1000: <%spellout-cardinal-feminine< tisíc[', '1000: tisíc[ >>];\x1f2000: <%spellout-cardinal-feminine< $(cardinal,few{tisíce}other{tisíc})$['), ('miliardov', 'miliárd'))
        if l == 'el': swap('ws', ('εννενήντα', 'ενενήντα'), ('χίλιάδες', 'χιλιάδες'))
        if l == 'gu': swap('ws', ('નવ્વાણું', 'નવાણું'))
    if part == 'regions':
        if l == 'en': named('Nr', CN='China mainland', GS='So. Georgia & So. Sandwich Isl.', IO='Chagos Archipelago')
        if l == 'pt': named('Nr', CI='Côte d’Ivoire')
    if part == 'zones':
        if l == 'ru': item('zIndia', 1, 'Индия, стандартное время')
        if n in ('en', 'en_US'): out['z/Pacific/Honolulu'] = '||||HST|'
    for up in reversed(chain(n, ('calendar',) if part in ('core', 'calendars', 'intervals') else ())):
        for k, v in MEASURED.get((part, up), {}).items():
            # `S+` is what of a line is otherwise, and the rest stays.
            # Another calendar's are all of them, so that what it has like the rest comes along.
            if k[-1] == '+': v = '|'.join(a + '~' + b for a, b in sorted((dict(x.split('~', 1) for x in (out.get(k[:-1]) or k[0] == 'y' and out.get('ygeneric:' + k[:-1].split(':')[1]) or '').split('|') if x) | dict(x.split('~', 1) for x in v.split('|'))).items(), key=lambda x: x[0].encode()) if b)
            # The sign that a place has for a money is nearer than its language's.
            if part in ('money', 'coins') and up != n and k in out and any(k[1:] in (data.own(x, 'curr') or {}).get('Currencies', {}) or k[1:] in SIGNS.get(x, ()) for x in chain(n)[:chain(n).index(up)]):
                v = '|'.join([out[k].split('|')[0], *v.split('|')[1:]])
            out[k.rstrip('+')] = v
    # A day and from when to when of it, in places of which the phone has less than CLDR.
    if part == 'core' and n in NO_COMMA: item('D', 8, '{1} {0}')
    # Urdu counts in India as in Pakistan.
    if part == 'core' and n == 'ur_IN': out['nu'] = 'latn|arabext'


# Which language says things most like another: a trial of all with these twenty said so.
NEAR = {l: near for near, all in (x.split(': ') for x in '''de: af fy gsw ksh lb nds nl sv wae
id: ak asa cy dav dje ebu ga gd guz ha jmc jv kam kde khq ki ksb lkt luo luy mas mer ms mt mua naq nd nmg om rn rof rwk saq ses sn so su sw teo twq tzm vun wo
sr: am bs chr ckb el ks mk sd ti ug yi
hi: as bgc bho bn bo brx ccp doi dz gu ka km kn kok kxv lo mai ml mni mr my ne or pa raj sa shn si ta te th xnr zgh
es: ast bem cgg dyo gl kab ln nso nyn qu sg
kk: az ba hy ky mn nqo sah tg tt uz
ru: be ce cv os tyv uk
hr: bm da dsb ee eo et fi fo gaa hsb hu is kkj kl kw lg lt lv mgo no se sl smn tk xog
fr: br dua lu mfe mg
bg: bua
it: eu fur ia ie ku lij lmo nn pms rm ro sbp sc scn sq st vec
pt: ewo kea kgp oc seh vmw yrl
ca: gv xh
fa: he lrc mgh mzn ps ur
zh: ii ja ko yue
tr: prg
cs: sk
ar: syr
pl: szl tn'''.split('\n')) for l in all.split()}


def main():
    groups = collections.defaultdict(list)
    for n in names_all: groups[n.split('_')[0]].append(n)
    blocks = {('*', PARTS[0]): ('<*\n' + ''.join(f'{k}={v}\n' for k, v in sorted(world().items()))).encode()}
    for l, all in groups.items():
        for part in PARTS:
            text = ''
            for n in sorted(all):
                own = lines(n, part)
                if own: text += f'<{n}\n' + ''.join(f'{k}={v}\n' for k, v in sorted(own.items()))
            if text: blocks[l if l != 'root' else '', part] = text.encode()
    return blocks


def every(blocks):
    """All keys that there are of a part and the names of their items, with how many of ten languages have each."""
    out = {}
    for part in PARTS:
        keys, named, have = collections.Counter(), collections.defaultdict(collections.Counter), 0
        for l in ['', *sorted({l for l, _ in blocks} - {'', '*'})]:
            lines = blocks.get((l, part), b'').decode().split('\n')[:-1]; have += bool(lines)
            for x in lines:
                if x[0] == '<': own = x[1:] == l or not l; continue
                k, _, v = x.partition('='); keys[k] += own
                if k[0] in 'kw' or part == 'zones' and k != 'zc': continue
                for item in re.split('[|;]' if part in ('money', 'coins') and k != 'cp' else '[|]', v):
                    name, sign, _ = item.partition('~')
                    if sign and re.fullmatch('[A-Za-z0-9_/*+:.,-]{1,39}', name): named[k][name] += own
        level, order = lambda n: str(min(9, n * 10 // (have + 1))), CASES + ['dnam']
        out['~', part] = ('<~\n' + ''.join(f'{k}={level(keys[k])}' + ''.join(f'|{n}~{level(named[k][n])}' for n in sorted(named[k], key=lambda n: (order.index(n) if n in order else -1, n.encode()))) + '\n' for k in sorted(keys))).encode()
    return out


def frame(text):
    """A frame of Zstandard without the first four bytes, which are always the same."""
    p = zstd.CompressionParameter
    return zstd.compress(text, options={p.compression_level: 22, p.content_size_flag: 1, p.checksum_flag: 0, p.dict_id_flag: 0})[4:]


if __name__ == '__main__':
    BLOCKS = main(); BLOCKS |= every(BLOCKS)
    FRAMES = '', '*', '~', 'en'
    folder = sys.argv[4] if len(sys.argv) > 4 else tempfile.mkdtemp()
    os.makedirs(folder, exist_ok=True)
    file = lambda l, part: f'{folder}/{l or "root"}.{PARTS.index(part)}'
    for key, text in BLOCKS.items(): open(file(*key), 'wb').write(text)
    for l in 'en', '':
        for part in PARTS:
            if (l, part) not in BLOCKS: open(file(l, part), 'wb')
    rest = [k for k in BLOCKS if k[0] not in FRAMES]
    near = lambda l, part: NEAR[l] if l in NEAR and (NEAR[l], part) in BLOCKS else '-'
    open(folder + '/list', 'w').write(''.join(f'{l} {near(l, part)} {PARTS.index(part)}\n' for l, part in rest))
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
    subprocess.run(['kova', 'run', '--release', 'cmd/languages', '--', folder], check=True)
    packed = {k: frame(BLOCKS[k]) if k[0] in FRAMES else open(file(*k) + '.packed', 'rb').read() for k in BLOCKS}
    # How many languages, their names in three bytes each with the one that is near, and for each where its parts lie: 24 bits, and 8 that say whether it is packed by `src/languages`. A
    # part ends where the next begins.
    languages_all = sorted({l for l, _ in BLOCKS}); head, body = b'', b''
    base = 4 + 4 * len(languages_all) + 4 * (len(languages_all) * len(PARTS) + 1)
    for l in languages_all:
        for part in PARTS:
            head += (base + len(body) | (l not in FRAMES) << 24).to_bytes(4, 'little'); body += packed.get((l, part), b'')
    head += (base + len(body)).to_bytes(4, 'little')
    names = b''.join(l.encode().ljust(3, b'\0') + bytes([languages_all.index(NEAR[l]) if l in NEAR else 0]) for l in languages_all)
    all = len(languages_all).to_bytes(2, 'little') + len(PARTS).to_bytes(2, 'little') + names + head + body
    open(target, 'wb').write(all)
    for part in PARTS: print(f'{part:10} {sum(len(t) for (l, p), t in BLOCKS.items() if p == part):9} {sum(len(t) for (l, p), t in packed.items() if p == part):8}')
    for l in FRAMES: print(f'{l or "root":10} {sum(len(t) for (m, _), t in BLOCKS.items() if m == l):9} {sum(len(t) for (m, _), t in packed.items() if m == l):8}')
    print(len(names_all), 'names,', len(languages_all), 'languages,', len(all), 'bytes, the longest part', max(map(len, BLOCKS.values())))
