#!/usr/bin/env python3
"""Writes the locale data of `text::date` and `text::intl` from CLDR 47, the version of Chromium 145 (ICU 77).

Usage: python3 -I tools/cldr_tables.py <directory with the JSON files> src
The files are those of cldr-json 47.0.0: supplemental/*.json, bcp47/*.json and <locale>/*.json.
"""
import calendar
import json
import re
import sys
from pathlib import Path

DATA, OUT = Path(sys.argv[1]), Path(sys.argv[2])


def load(name):
    return json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))


def quoted(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("${", "\\${").replace("\n", "\\n").replace("\t", "\\t") + '"'


class Table:
    def __init__(self, path, about):
        self.path = OUT / path
        self.parts = [f"// {about}\n// Written by tools/cldr_tables.py from CLDR 47: change the script, not this file.\n"]

    def numbers(self, name, kind, items):
        self.parts.append(f"\npub const {name}: [{len(items)}]{kind} = [\n" + "".join(f"    {i},\n" for i in items) + "]\n")

    def texts(self, name, items):
        self.numbers(name, "String", [quoted(i) for i in items])

    def text(self, name, value):
        self.parts.append(f"\npub const {name}: String = {quoted(value)}\n")

    def write(self):
        self.path.write_text("".join(self.parts), encoding="utf-8")


# ---- time zones -----------------------------------------------------------------

# The countries of the zones whose code doesn't have them, from the tz database's zone.tab.
ZONE_COUNTRIES = {
    "America/Coyhaique": "CL", "America/Curacao": "CW", "America/Danmarkshavn": "GL", "America/Indiana/Vevay": "US",
    "America/Marigot": "MF", "America/North_Dakota/Center": "US", "America/North_Dakota/New_Salem": "US",
    "America/St_Barthelemy": "BL", "Asia/Chita": "RU", "Asia/Gaza": "PS", "Asia/Hebron": "PS", "Asia/Jerusalem": "IL",
    "Asia/Khandyga": "RU", "Asia/Srednekolymsk": "RU", "Asia/Ust-Nera": "RU", "Europe/Busingen": "DE",
    "Europe/Mariehamn": "AX",
}

# The zone that stands for a country with more than one, from CLDR's primaryZones.xml, which cldr-json leaves out.
PRIMARY_ZONES = """America/Santiago Asia/Shanghai Europe/Berlin America/Guayaquil Europe/Madrid Pacific/Majuro
    Asia/Kuala_Lumpur Pacific/Auckland Europe/Lisbon Europe/Kiev Asia/Tashkent""".split()

# Names of three letters that ICU still takes from the first Java.
OLD_ZONES = {
    "ACT": "Australia/Darwin", "AET": "Australia/Sydney", "AGT": "America/Buenos_Aires", "ART": "Africa/Cairo",
    "AST": "America/Anchorage", "BET": "America/Sao_Paulo", "BST": "Asia/Dhaka", "CAT": "Africa/Maputo",
    "CNT": "America/St_Johns", "CST": "America/Chicago", "CTT": "Asia/Shanghai", "EAT": "Africa/Nairobi",
    "ECT": "Europe/Paris", "IET": "America/Indianapolis", "IST": "Asia/Calcutta", "JST": "Asia/Tokyo",
    "MIT": "Pacific/Apia", "NET": "Asia/Yerevan", "NST": "Pacific/Auckland", "PLT": "Asia/Karachi",
    "PNT": "America/Phoenix", "PRT": "America/Puerto_Rico", "PST": "America/Los_Angeles", "SST": "Pacific/Guadalcanal",
    "VST": "Asia/Saigon",
}


def flat(prefix, tree, out):
    for key, value in tree.items():
        name = f"{prefix}/{key}" if prefix else key
        if isinstance(value, list) or "_type" in value:
            out[name] = value
        else:
            flat(name, value, out)
    return out


def zones():
    """All names with their canonical ones, and the metazones of these."""
    canonical = dict(OLD_ZONES)
    iana = {}
    for entry in load("bcp47/timezone")["keyword"]["u"]["tz"].values():
        names = entry.get("_alias", "").split() if isinstance(entry, dict) else []
        for name in names:
            canonical[name] = names[0]
        if "_iana" in entry:
            iana[names[0]] = entry["_iana"]
    for name in [n for n, c in canonical.items() if c in ("Etc/GMT", "Etc/UTC")]:
        canonical[name] = "UTC"
    del canonical["Etc/Unknown"]
    canonical["Factory"] = "Factory"
    canonical["Antarctica/South_Pole"] = "Antarctica/McMurdo"
    canonical["America/Coyhaique"] = "America/Coyhaique"
    spans = flat("", load("supplemental/metaZones")["supplemental"]["metaZones"]["metazoneInfo"]["timezone"], {})
    # Chromium's tz database is newer than CLDR 47.
    spans["America/Coyhaique"] = [{"usesMetazone": {"_mzone": "Chile", "_to": "2025-03-20 03:00"}}]
    return canonical, iana, spans


def seconds(text):
    year, month, day, hour, minute = map(int, re.split("[- :]", text))
    return calendar.timegm((year, month, day, hour, minute, 0))


METAZONES = sorted(load("en/timeZoneNames")["main"]["en"]["dates"]["timeZoneNames"]["metazone"])
NOT_SHOWN = "∅∅∅"


def long_names(locale):
    names = load(f"{locale}/timeZoneNames")["main"][locale]["dates"]["timeZoneNames"]["metazone"]
    out = []
    for zone in METAZONES:
        long = names.get(zone, {}).get("long", {})
        out += [long.get(kind, "").replace(NOT_SHOWN, "") for kind in ("generic", "standard", "daylight")]
    return out


def write_zones():
    table = Table("date/zones_table.kova", "The names of the time zones, their metazones and the English names of these.")
    canonical, iana, spans = zones()
    names = sorted(canonical)
    main = sorted(set(canonical.values()))
    table.texts("ZONE_NAMES", names)
    table.numbers("ZONE_MAIN", "u16", [main.index(canonical[n]) for n in names])
    table.texts("MAIN_ZONES", main)
    # The name of its file, where the tz database has moved on.
    table.texts("ZONE_FILES", [iana.get(n, "") for n in main])
    first, until, kinds = [], [], []
    for name in main:
        first.append(len(until))
        for span in spans.get("Etc/GMT" if name == "Etc/GMT" else name, []):
            use = span["usesMetazone"]
            start = seconds(use["_from"]) if "_from" in use else None
            if start is not None and (len(until) == first[-1] or until[-1] != start):
                until.append(start)  # a time without a metazone before it
                kinds.append(255)
            until.append(seconds(use["_to"]) if "_to" in use else 1 << 60)
            kinds.append(METAZONES.index(use["_mzone"]) if use["_mzone"] in METAZONES else 255)
    first.append(len(until))
    table.numbers("SPANS_FROM", "u16", first)
    table.numbers("SPAN_UNTIL", "i64", until)
    table.numbers("SPAN_METAZONE", "u8", kinds)
    # Generic, standard and daylight name of each metazone.
    table.texts("ENGLISH_NAMES", long_names("en"))
    table.write()


# ---- locales --------------------------------------------------------------------

LANGUAGES = ("de", "en", "es", "pt")

# The units that ECMA-402 allows; two of them make a unit with "-per-".
UNITS = """acre bit byte celsius centimeter day degree fahrenheit fluid-ounce foot gallon gigabit gigabyte gram hectare hour
    inch kilobit kilobyte kilogram kilometer liter megabit megabyte meter microsecond mile mile-scandinavian milliliter
    millimeter millisecond minute month nanosecond ounce percent petabyte pound second stone terabit terabyte week yard
    year""".split()

# The currencies whose names and symbols Chromium keeps: those in use.
CURRENCIES = """AED AFN ALL AMD ANG AOA ARS AUD AWG AZN BAM BBD BDT BGN BHD BIF BMD BND BOB BRL BSD BTN BWP BYN BZD CAD CDF CHF
    CLP CNY COP CRC CUC CUP CVE CZK DJF DKK DOP DZD EGP ERN ETB EUR FJD FKP GBP GEL GHS GIP GMD GNF GTQ GYD HKD HNL
    HRK HTG HUF IDR ILS INR IQD IRR ISK JMD JOD JPY KES KGS KHR KMF KPW KRW KWD KYD KZT LAK LBP LKR LRD LSL LYD MAD
    MDL MGA MKD MMK MNT MOP MRU MUR MVR MWK MXN MYR MZN NAD NGN NIO NOK NPR NZD OMR PAB PEN PGK PHP PKR PLN PYG QAR
    RON RSD RUB RWF SAR SBD SCR SDG SEK SGD SHP SLL SOS SRD SSP STN SVC SYP SZL THB TJS TMT TND TOP TRY TTD TWD TZS
    UAH UGX USD UYU UZS VES VND VUV WST XAF XCD XDR XOF XPF XSU YER ZAR ZMW ZWL""".split()

EURO_REGIONS = "AT BE CY DE EE ES FI FR GR HR IE IT LT LU LV MT NL PT SI SK".split()

# The languages and regions whose names Chromium keeps.
NAMED_LANGUAGES = """af ak am an ar ar-001 as ast ay az az-Arab be bg bho bm bn br bs ca ceb chr ckb co cs cy da de de-AT de-CH doi
    dv ee el en en-AU en-CA en-GB en-US eo es es-419 es-ES es-MX et eu fa fa-AF fat fi fil fo fr fr-CA fr-CH fy ga gd gl
    gn gu ha haw he hi hmn hr ht hu hy ia id ig ilo is it ja jv ka kk km kn ko kok kri ku ky la lb lg ln lo lt lus lv mai
    mg mi mk ml mn mni mr ms mt my nb ne nl nl-BE nn no nso ny oc om or pa pl ps pt pt-BR pt-PT qu rm ro ro-MD ru rw sa
    sd sh si sk sl sm sn so sq sr sr-ME st su sv sw sw-CD ta te tg th ti tk tl tn to tr ts tt tw ug uk ur uz vi wa wo xh
    yi yo yue zh zh-Hans zh-Hant zu""".split()
UNNAMED_REGIONS = """001 002 003 005 009 011 013 014 015 017 018 019 021 029 030 034 035 039 053 054 057 061 142 143 145 150 151 154
    155 202""".split()
# These regions go by a shorter or a longer name there.
REGION_NAMES = {"HK": "short", "MO": "short", "PS": "short", "FK": "variant"}

WIDTHS = {"wide": 4, "abbreviated": 3, "narrow": 5}
ZONE_KINDS = {"generic": "g", "standard": "s", "daylight": "d"}


def locale_data(name):
    """Everything that formatting needs of a locale, as one flat map."""
    main = lambda file: load(f"{name}/{file}")["main"][name]
    out = {}

    numbers = main("numbers")["numbers"]
    symbols = numbers["symbols-numberSystem-latn"]
    for key, cldr in {"decimal": "decimal", "group": "group", "minus": "minusSign", "plus": "plusSign", "nan": "nan",
                      "percent": "percentSign", "exponent": "exponential", "approx": "approximatelySign",
                      "infinity": "infinity"}.items():
        out[f"n/{key}"] = symbols[cldr]
    # Currencies of some regions have their own separators.
    for key in ("currencyDecimal", "currencyGroup"):
        if key in symbols:
            out[f"n/{key}"] = symbols[key]
    out["n/grouping"] = numbers["minimumGroupingDigits"]
    out["n/range"] = numbers["miscPatterns-numberSystem-latn"]["range"]
    decimal = numbers["decimalFormats-numberSystem-latn"]
    currency = numbers["currencyFormats-numberSystem-latn"]
    out["n/f/decimal"] = decimal["standard"]
    out["n/f/percent"] = numbers["percentFormats-numberSystem-latn"]["standard"]
    for kind in ("standard", "accounting"):
        out[f"n/f/{kind}"] = currency[kind]
        out[f"n/f/{kind}.a"] = currency.get(f"{kind}-alphaNextToNumber", currency[kind])
    compact = {"short": decimal["short"]["decimalFormat"], "long": decimal["long"]["decimalFormat"],
               "currency": currency.get("short", {}).get("standard", {})}
    for kind, patterns in compact.items():
        for key, pattern in patterns.items():
            power, _, count = key.partition("-count-")
            count = count.replace("-alt-alphaNextToNumber", ".a")
            out[f"n/k/{kind}/{len(power) - 1}/{count}"] = pattern
    for key, pattern in currency.items():
        if key.startswith("unitPattern-count-"):
            out[f"n/name/{key[18:]}"] = pattern

    for code, texts in main("currencies")["numbers"]["currencies"].items():
        if code not in CURRENCIES:
            continue
        for key, value in texts.items():
            short = {"symbol": "s", "symbol-alt-narrow": "n", "displayName": "d", "pattern": "pattern",
                     "decimal": "decimal", "group": "group"}.get(key)
            if short is None and key.startswith("displayName-count-"):
                short = key[18:]
            if short and not (short == "s" and value == code):
                out[f"c/{code}/{short}"] = value
            if short == "pattern":
                # Its separators are those of the locale where CLDR has the pattern, en-150 or en-AT.
                own = name == "en-AT"
                out[f"c/{code}/decimal"] = symbols["decimal"] if own else "."
                out[f"c/{code}/group"] = symbols["group"] if own else ","
    # What the currency of the country has of its own ICU takes for every currency that has nothing.
    home = {"pt-CV": "CVE"}.get(name, "EUR" if name.rpartition("-")[2] in EURO_REGIONS else "")
    if home == "CVE":
        out["c/CVE/pattern"], out["c/CVE/group"] = out["n/f/standard"], symbols["group"]
    if f"c/{home}/pattern" in out:
        for key in ("pattern", "decimal", "group"):
            out[f"c/*/{key}"] = out[f"c/{home}/{key}"]

    units = main("units")["units"]
    for width in ("long", "short", "narrow"):
        out[f"u/{width}/per"] = units[width]["per"]["compoundUnitPattern"]
        for key, texts in units[width].items():
            unit = key.partition("-")[2]
            left, per, right = unit.partition("-per-")
            if left not in UNITS or (per and right not in UNITS):
                continue
            for form, pattern in texts.items():
                if form.startswith("unitPattern-count-"):
                    out[f"u/{width}/{unit}/{form[18:]}"] = pattern
                elif form == "perUnitPattern":
                    out[f"u/{width}/{unit}/per"] = pattern

    for key, patterns in main("listPatterns")["listPatterns"].items():
        for part, pattern in patterns.items():
            out[f"l/{key[17:]}/{part}"] = pattern

    for field, texts in main("dateFields")["dates"]["fields"].items():
        for key, value in texts.items():
            if key == "displayName":
                out[f"r/{field}/name"] = value
            elif field[:3] in ("sun", "mon", "tue", "wed", "thu", "fri", "sat") and field[:5] != "month":
                continue
            elif key.startswith("relative-type-"):
                out[f"r/{field}/{key[14:]}"] = value
            elif key.startswith("relativeTime-type-"):
                for form, pattern in value.items():
                    out[f"r/{field}/{key[18:]}/{form[26:]}"] = pattern

    dates(main("ca-gregorian")["dates"]["calendars"]["gregorian"], out)
    zone_names(main("timeZoneNames")["dates"]["timeZoneNames"], out)

    for kind, file in (("l", "languages"), ("r", "territories"), ("s", "scripts")):
        for key, value in main(file)["localeDisplayNames"][file].items():
            code, _, alt = key.partition("-alt-")
            if (kind == "l" and code not in NAMED_LANGUAGES) or (kind == "r" and code in UNNAMED_REGIONS):
                continue
            if (name, code) == ("en-CA", "MO"):
                value = "Macao"
            if kind == "r" and REGION_NAMES.get(code) == alt:
                out[f"x/r/{code}"] = value
            elif alt in ("", "short") and f"x/{kind}/{code}" + (f".{alt}" if alt else "") not in out:
                out[f"x/{kind}/{code}" + (f".{alt}" if alt else "")] = value
    shown = main("localeDisplayNames")["localeDisplayNames"]
    for key, value in shown["localeDisplayPattern"].items():
        out[f"x/{key}"] = value
    for key, value in shown["types"].get("calendar", {}).items():
        out[f"x/c/{key}"] = value
    return out


def dates(gregorian, out):
    for kind, letters in (("months", "ML"), ("days", "Ec")):
        for context, letter in zip(("format", "stand-alone"), letters):
            for width, length in WIDTHS.items():
                for i, value in enumerate(gregorian[kind][context][width].values()):
                    out[f"d/{letter}{length}/{i}"] = value
    for width, length in WIDTHS.items():
        for key, value in gregorian["dayPeriods"]["format"][width].items():
            if "-alt-" not in key:
                out[f"d/B{length}/{key}"] = value
    for width, length in {"eraNames": 4, "eraAbbr": 3, "eraNarrow": 5}.items():
        for i in "01":
            out[f"d/G{length}/{i}"] = gregorian["eras"][width][i]
    joined = gregorian["dateTimeFormats"]
    for style in ("full", "long", "medium", "short"):
        out[f"d/date/{style}"] = gregorian["dateFormats"][style]
        out[f"d/time/{style}"] = gregorian["timeFormats"][style]
        out[f"d/join/{style}"] = joined[style]
        out[f"d/at/{style}"] = gregorian["dateTimeFormats-atTime"]["standard"][style]
    for key, pattern in joined["availableFormats"].items():
        if "-" not in key and "w" not in key and "W" not in key:
            out[f"d/s/{key}"] = pattern
    for key, pattern in joined["appendItems"].items():
        out[f"d/append/{key}"] = pattern
    for key, patterns in joined["intervalFormats"].items():
        if key == "intervalFormatFallback":
            out["d/i"] = patterns
            continue
        for field, pattern in patterns.items():
            if "-alt-" not in field:
                out[f"d/i/{key}/{field}"] = pattern


def zone_names(names, out):
    for key in ("hourFormat", "gmtFormat", "gmtZeroFormat", "regionFormat", "fallbackFormat"):
        out[f"z/{key}"] = names[key]
    # The empty name says that the zone has none, whatever the parent has.
    def kinds(prefix, texts):
        for width in ("long", "short"):
            for kind, value in texts.get(width, {}).items():
                out[f"{prefix}/{width[0]}{ZONE_KINDS[kind]}"] = value.replace(NOT_SHOWN, "")
    for zone, texts in names["metazone"].items():
        kinds(f"z/m/{METAZONES.index(zone)}", texts)
    def walk(prefix, tree):
        for key, value in tree.items():
            name = f"{prefix}/{key}" if prefix else key
            if value.get("_type") == "zone":
                kinds(f"z/z/{name}", value)  # Chromium leaves out what the cities are called
            else:
                walk(name, value)
    walk("", names["zone"])


def lines(texts):
    return "".join(f"{k}\t{v}\n" for k, v in sorted(texts.items(), key=lambda pair: pair[0].encode()))


# Values of Unicode extensions that have another name now, which bcp47/*.json of these four files does not say.
KEYWORD_ALIASES = {
    "ca/ethiopic-amete-alem": "ethioaa", "ca/islamicc": "islamic-civil", "ks/primary": "level1", "ks/secondary": "level2",
    "ks/tertiary": "level3", "ks/quaternary": "level4", "ks/quarternary": "level4", "ks/identical": "identic",
    "ms/imperial": "uksystem", "ka/non-ignorable": "noignore", "co/dictionary": "dict", "co/gb2312han": "gb2312",
    "co/phonebook": "phonebk", "co/traditional": "trad", "m0/names": "prprname",
}


def write_supplement():
    out = {}
    for key, value in load("supplemental/likelySubtags")["supplemental"]["likelySubtags"].items():
        out[f"likely/{key}"] = value
    out["likely/und-Latn-RS"] = "sr-Latn-RS"  # the one that Chromium has beyond CLDR's rules
    alias = load("supplemental/aliases")["supplemental"]["metadata"]["alias"]
    for kind, short in (("languageAlias", "lang"), ("scriptAlias", "script"), ("territoryAlias", "region"),
                        ("subdivisionAlias", "sub"), ("variantAlias", "variant")):
        for key, value in alias[kind].items():
            # A name of the old kind can't be parsed, so nobody asks for it.
            if value["_replacement"] and not key.startswith("i-"):
                out[f"{short}/{key.lower()}"] = value["_replacement"]
    out["lang/jaw"] = "jv"  # ICU knows this old code, CLDR only `jw`
    for key, value in KEYWORD_ALIASES.items():
        out[f"u/{key}"] = value
    for code, entry in load("bcp47/timezone")["keyword"]["u"]["tz"].items():
        if not isinstance(entry, dict):
            continue
        for name in entry["_alias"].lower().split() if "_alias" in entry else []:
            if re.fullmatch("[a-z0-9]{3,8}", name) and name != code:
                out[f"u/tz/{name}"] = code
        if "_preferred" in entry:
            out[f"u/tz/{code}"] = entry["_preferred"]
        # The country of a zone is in its code, but for those named after nothing on Earth.
        elif len(code) == 5 and not code.startswith("utc"):
            out[f"country/{entry['_alias'].split()[0]}"] = code[:2].upper()
    for name, country in ZONE_COUNTRIES.items():
        out[f"country/{name}"] = country
    countries = [v for k, v in out.items() if k.startswith("country/")]
    for key, value in list(out.items()):
        if key.startswith("country/") and (countries.count(value) == 1 or key[8:] in PRIMARY_ZONES):
            out[f"primary/{key[8:]}"] = "1"
    for key, value in load("supplemental/numberingSystems")["supplemental"]["numberingSystems"].items():
        if value["_type"] == "numeric":
            out[f"digits/{key}"] = value["_digits"]
    out["values/currency"] = " ".join(sorted(CURRENCIES))
    out["values/numberingSystem"] = " ".join(sorted(k[7:] for k in out if k.startswith("digits/")))
    currency = load("supplemental/currencyData")["supplemental"]["currencyData"]["fractions"]
    for code, entry in currency.items():
        if entry["_digits"] != "2":
            out[f"fraction/{code}"] = entry["_digits"]
    week = load("supplemental/weekData")["supplemental"]["weekData"]
    days = ("", "mon", "tue", "wed", "thu", "fri", "sat", "sun")
    for name, key in (("first", "firstDay"), ("start", "weekendStart"), ("end", "weekendEnd")):
        for region, day in week[key].items():
            if "-" not in region:
                out[f"week/{region}/{name}"] = str(days.index(day))
    preferred = load("supplemental/calendarPreferenceData")["supplemental"]["calendarPreferenceData"]
    for region, calendars in preferred.items():
        if calendars != ["gregorian"] and calendars != "gregorian":
            names = calendars if isinstance(calendars, list) else calendars.split()
            out[f"calendars/{region}"] = " ".join({"gregorian": "gregory", "ethiopic-amete-alem": "ethioaa"}.get(n, n) for n in names)
    for region, entry in load("supplemental/timeData")["supplemental"]["timeData"].items():
        out[f"hours/{region.replace('_', '-')}"] = f"{entry['_preferred']} {entry['_allowed']}"
    for locale, rules in load("supplemental/dayPeriods")["supplemental"]["dayPeriodRuleSet"].items():
        if locale.partition("-")[0] in LANGUAGES:
            # Each period as `name from until`, in hours, with `name at` for the single moments.
            spans = [f"{n} {int(r['_from'][:2])} {int(r['_before'][:2])}" if "_from" in r else f"{n} {int(r['_at'][:2])}"
                     for n, r in rules.items()]
            out[f"day/{locale}"] = ",".join(spans)
    for entry in load("supplemental/metaZones")["supplemental"]["metaZones"]["metazones"]:
        zone = entry["mapZone"]
        if zone["_other"] in METAZONES:
            out[f"map/{METAZONES.index(zone['_other'])}/{zone['_territory']}"] = zone["_type"]
    table = Table("intl/supplement_table.kova", "What does not depend on the locale: a line for each key, a tab and its text, sorted.")
    table.text("SUPPLEMENT", lines(out))
    table.write()


def write_locales():
    parents = load("supplemental/parentLocales")["supplemental"]["parentLocales"]["parentLocale"]
    names = [p.name for p in DATA.iterdir() if p.is_dir() and p.name.split("-")[0] in LANGUAGES]
    # The regions that a language stands for: the same data, but a locale of its own.
    plain = {"en-US": "en", "pt-BR": "pt", "es-ES": "es", "de-DE": "de"}
    parent = lambda name: plain.get(name) or parents.get(name) or name.rpartition("-")[0]
    names = sorted(names + list(plain), key=lambda name: name.encode())
    data = {name: {} if name in plain else locale_data(name) for name in names}
    whole = {name: data[plain.get(name, name)] for name in names}
    table = Table("intl/locales_table.kova", "What the locales write: a line for each text, a key, a tab and the text, sorted.")
    texts = []
    for name in names:
        own = data[name]
        up = whole[parent(name)] if parent(name) else {}
        # A text that only the parent has can't be taken back, so it says that it is empty.
        changed = {k: v for k, v in own.items() if up.get(k) != v}
        if own:
            changed |= {k: "" for k in up if k not in own}
        texts.append(lines(changed))
    table.texts("LOCALES", names)
    table.numbers("LOCALE_PARENT", "u16", [names.index(parent(n)) if parent(n) else 0xFFFF for n in names])
    table.texts("LOCALE_TEXTS", texts)
    table.write()
    for name, text in zip(names, texts):
        print(name, len(text.encode()), end="; ", file=sys.stderr)


# ---- collation ------------------------------------------------------------------


def write_collation():
    """The root collation of allkeys_CLDR.txt, from CLDR's own repository (common/uca)."""
    element = re.compile(r"\[[.*]([0-9A-F]+)\.([0-9A-F]+)\.([0-9A-F]+)\]")
    single, longer, variable = {}, {}, 0
    for line in (DATA / "uca/allkeys_CLDR.txt").read_text(encoding="utf-8").splitlines():
        if not re.match("[0-9A-F]", line):
            continue
        key, value = line.partition("#")[0].split(";")
        key = [int(c, 16) for c in key.split()]
        value = [[int(w, 16) for w in e] for e in element.findall(value)]
        variable = max([variable] + [int(p, 16) for p in re.findall(r"\[\*([0-9A-F]+)", line)])
        packed = tuple(p << 14 | s << 5 | t for p, s, t in value)
        if len(key) == 1:
            single[key[0]] = packed
        else:
            longer.setdefault(key[0], []).append((key[1:], packed))
    elements, places = [], {}

    def mapping(value):
        if len(value) == 1:
            return 1 << 30 | value[0]
        if value not in places:
            places[value] = len(elements)
            elements.extend(value)
        return 2 << 30 | places[value] << 6 | len(value)

    # Of what is past the ideographs only tags are in the file, and count for nothing.
    assert all(cp >> 12 == 0xE0 and value == (0,) for cp, value in single.items() if cp >= 0x30000)
    whole = {cp: mapping(value) for cp, value in single.items() if cp < 0x30000}
    contractions = []
    for first, rest in longer.items():
        place = len(contractions)
        contractions += [whole.get(first, 0), len(rest)]
        # The longest first; the third character is 0 when there is none.
        for key, value in sorted(rest, key=lambda r: -len(r[0])):
            contractions += [key[0], key[1] if len(key) > 1 else 0, mapping(value)]
        whole[first] = 3 << 30 | place
    size = 32
    blocks, index, known = [], [], {}
    for start in range(0, max(whole) + 1, size):
        block = tuple(whole.get(cp, 0) for cp in range(start, start + size))
        if block not in known:
            known[block] = len(blocks) // size
            blocks.extend(block)
        index.append(known[block])
    table = Table("collation/collation_table.kova", "The root collation: what each character counts for when texts are put in order.")
    table.parts.append(f"\n// The largest primary weight of white space and punctuation.\npub const LAST_VARIABLE: u32 = {variable}\n")
    table.numbers("COLLATION_INDEX", "u16", index)
    table.numbers("COLLATION_BLOCKS", "u32", blocks)
    table.numbers("COLLATION_ELEMENTS", "u32", elements)
    table.numbers("COLLATION_CONTRACTIONS", "u32", contractions)
    table.write()


write_zones()
write_collation()
write_locales()
write_supplement()
