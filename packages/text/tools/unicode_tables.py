#!/usr/bin/env python3
"""Writes src/unicode/*_table.kova from the Unicode Character Database.

Usage: python3 -I tools/unicode_tables.py <ucd directory> <src/unicode directory>
The directory holds the files of https://www.unicode.org/Public/16.0.0/ucd/ (auxiliary, extracted and emoji files flat),
the version of ICU 77 in Chromium 145. Run `kova check` afterwards: it formats the tables.
"""
import re
import sys

UCD, OUT = sys.argv[1], sys.argv[2]
MAX = 0x110000


def lines(name):
    for line in open(f"{UCD}/{name}.txt", encoding="utf-8"):
        body = line.split("#")[0].strip()
        if body:
            yield [f.strip() for f in body.split(";")]


def span(text):
    a, _, b = text.partition("..")
    return int(a, 16), int(b or a, 16) + 1


def prop_values(name, default, long_names=None):
    """One value for each code point, `@missing` lines applied first."""
    values = [default] * MAX
    for line in open(f"{UCD}/{name}.txt", encoding="utf-8"):
        m = re.match(r"# @missing: ([0-9A-F.]+); *(\w+)", line)
        if m:
            a, b = span(m[1])
            v = (long_names or {}).get(m[2], m[2])
            values[a:b] = [v] * (b - a)
    for f in lines(name):
        a, b = span(f[0])
        values[a:b] = [f[1]] * (b - a)
    return values


def binary(name, wanted=None):
    sets = {}
    for f in lines(name):
        if len(f) == 2 and (wanted is None or f[1] in wanted):
            a, b = span(f[0])
            sets.setdefault(f[1], bytearray(MAX))[a:b] = b"\1" * (b - a)
    return sets


# ---- the characters ------------------------------------------------------------------------------------------------

gc = ["Cn"] * MAX
ccc = [0] * MAX
mirrored = bytearray(MAX)
upper, lower, title = {}, {}, {}
canonical, compat = {}, {}
first = None
for f in lines("UnicodeData"):
    cp = int(f[0], 16)
    if f[1].endswith("First>"):
        first = cp
        continue
    start = first if f[1].endswith("Last>") else cp
    first = None
    for c in range(start, cp + 1):
        gc[c], ccc[c], mirrored[c] = f[2], int(f[3]), f[9] == "Y"
    if f[5]:
        parts = f[5].split()
        if parts[0].startswith("<"):
            compat[cp] = [int(x, 16) for x in parts[1:]]
        else:
            canonical[cp] = [int(x, 16) for x in parts]
    if f[12]:
        upper[cp] = int(f[12], 16)
    if f[13]:
        lower[cp] = int(f[13], 16)
    if f[14]:
        title[cp] = int(f[14], 16)

BIDI_LONG = {
    "Left_To_Right": "L", "Right_To_Left": "R", "Arabic_Letter": "AL", "European_Terminator": "ET",
    "Boundary_Neutral": "BN",
}
bidi = prop_values("DerivedBidiClass", "L", BIDI_LONG)
line_break = prop_values("LineBreak", "XX")
width = prop_values("EastAsianWidth", "N")
script = prop_values("Scripts", "Unknown")
script = ["Zzzz_" if s == "Unknown" else s for s in script]
gcb = prop_values("GraphemeBreakProperty", "Other")
wb = prop_values("WordBreakProperty", "Other")
sb = prop_values("SentenceBreakProperty", "Other")
core = binary("DerivedCoreProperties")
plist = binary("PropList")
emoji = binary("emoji-data")
norm = binary("DerivedNormalizationProps", {"Changes_When_NFKC_Casefolded"})
incb = ["None"] * MAX
for f in lines("DerivedCoreProperties"):
    if len(f) == 3 and f[1] == "InCB":
        a, b = span(f[0])
        incb[a:b] = [f[2]] * (b - a)

# ---- writing Kova --------------------------------------------------------------------------------------------------

HEADER = "// Written by tools/unicode_tables.py from the Unicode Character Database 16.0.0. Don't edit.\n\n"


class Out:
    def __init__(self, name):
        self.file = open(f"{OUT}/{name}_table.kova", "w", encoding="utf-8")
        self.file.write(HEADER)
        self.size = 0

    def array(self, name, kind, values, visible=""):
        self.size += len(values) * int(kind[1:]) // 8
        self.file.write(f"{visible}const {name}: [{len(values)}]{kind} = [\n" + "".join(f"    {v},\n" for v in values) + "]\n\n")

    def strings(self, name, values):
        self.file.write(f"const {name}: [{len(values)}]String = [\n" + "".join(f'    "{v}",\n' for v in values) + "]\n\n")

    def line(self, text):
        self.file.write(text + "\n")

    def close(self):
        self.file.close()
        print(self.file.name.split("/")[-1], self.size, "bytes")


def kind_of(values):
    top = max(values)
    return "u8" if top < 256 else "u16" if top < 65536 else "u32"


def two_stage(values):
    """The split with the smallest tables: (shift, first stage, second stage)."""
    best = None
    for shift in range(4, 9):
        seen, stage1, stage2 = {}, [], []
        for i in range(0, MAX, 1 << shift):
            block = tuple(values[i : i + (1 << shift)])
            if block not in seen:
                seen[block] = len(seen)
                stage2.extend(block)
            stage1.append(seen[block])
        size = len(stage1) * int(kind_of(stage1)[1:]) + len(stage2) * int(kind_of(stage2)[1:])
        if best is None or size < best[0]:
            best = (size, shift, stage1, stage2)
    return best[1:]


def write_two_stage(out, name, values):
    shift, stage1, stage2 = two_stage(values)
    out.line(f"const {name}_SHIFT: u32 = {shift}")
    out.line(f"const {name}_MASK: u32 = {(1 << shift) - 1}\n")
    out.array(f"{name}_INDEX", kind_of(stage1), stage1)
    out.array(f"{name}_BLOCKS", kind_of(stage2), stage2)


# ---- one 64-bit record for each character --------------------------------------------------------------------------

GC = "Lu Ll Lt Lm Lo Mn Mc Me Nd Nl No Pc Pd Ps Pe Pi Pf Po Sm Sc Sk So Zs Zl Zp Cc Cf Cs Co Cn".split()
BIDI = "L R AL EN ES ET AN CS NSM BN B S WS ON LRE LRO RLE RLO PDF LRI RLI FSI PDI".split()
LB = ("XX AI AK AL AP AS B2 BA BB BK CB CJ CL CM CP CR EB EM EX GL H2 H3 HL HY ID IN IS JL JT JV LF NL NS NU OP PO PR"
      " QU RI SA SG SP SY VF VI WJ ZW ZWJ").split()
GCB = "Other CR LF Control Extend ZWJ Regional_Indicator Prepend SpacingMark L V T LV LVT".split()
INCB = "None Linker Consonant Extend".split()
WB = ("Other CR LF Newline Extend ZWJ Format Regional_Indicator Katakana Hebrew_Letter ALetter Single_Quote Double_Quote"
      " MidNumLet MidLetter MidNum Numeric ExtendNumLet WSegSpace").split()
SB = "Other CR LF Extend Sep Format Sp Lower Upper OLetter Numeric ATerm SContinue STerm Close".split()
EAW = "N A H F Na W".split()

aliases = {}
for f in lines("PropertyValueAliases"):
    aliases.setdefault(f[0], []).append(f[1:])
script_long = sorted({a[1] for a in aliases["sc"]} - {"Unknown", "Katakana_Or_Hiragana"})
# Common and Inherited first: they are what shaping asks about.
SCRIPTS = ["Common", "Inherited", "Unknown"] + [s for s in script_long if s not in ("Common", "Inherited")]
script = ["Unknown" if s == "Zzzz_" else s for s in script]
ccc_values = sorted(set(ccc))

FIELDS = [
    ("CATEGORY", 5, lambda c, t=({v: i for i, v in enumerate(GC)}): t[gc[c]]),
    ("COMBINING", 6, lambda c, t=({v: i for i, v in enumerate(ccc_values)}): t[ccc[c]]),
    ("BIDI", 5, lambda c, t=({v: i for i, v in enumerate(BIDI)}): t[bidi[c]]),
    ("LINE", 6, lambda c, t=({v: i for i, v in enumerate(LB)}): t[line_break[c]]),
    ("GRAPHEME", 4, lambda c, t=({v: i for i, v in enumerate(GCB)}): t[gcb[c]]),
    ("CONJUNCT", 2, lambda c, t=({v: i for i, v in enumerate(INCB)}): t[incb[c]]),
    ("WORD", 5, lambda c, t=({v: i for i, v in enumerate(WB)}): t[wb[c]]),
    ("SENTENCE", 4, lambda c, t=({v: i for i, v in enumerate(SB)}): t[sb[c]]),
    ("WIDTH", 3, lambda c, t=({v: i for i, v in enumerate(EAW)}): t[width[c]]),
    ("SCRIPT", 8, lambda c, t=({v: i for i, v in enumerate(SCRIPTS)}): t[script[c]]),
]
FLAGS = [
    ("EMOJI", emoji["Emoji"]), ("EMOJI_PRESENTATION", emoji["Emoji_Presentation"]),
    ("EMOJI_MODIFIER", emoji["Emoji_Modifier"]), ("EMOJI_MODIFIER_BASE", emoji["Emoji_Modifier_Base"]),
    ("EMOJI_COMPONENT", emoji["Emoji_Component"]), ("PICTOGRAPHIC", emoji["Extended_Pictographic"]),
    ("ID_START", core["ID_Start"]), ("ID_CONTINUE", core["ID_Continue"]), ("WHITE_SPACE", plist["White_Space"]),
    ("CASED", core["Cased"]), ("CASE_IGNORABLE", core["Case_Ignorable"]), ("ALPHABETIC", core["Alphabetic"]),
    ("LOWERCASE", core["Lowercase"]), ("UPPERCASE", core["Uppercase"]),
]
out = Out("props")
at = 0
for name, bits, _ in FIELDS:
    out.line(f"const {name}_AT: u64 = {at}")
    out.line(f"const {name}_BITS: u64 = {(1 << bits) - 1}\n")
    at += bits
for name, _ in FLAGS:
    out.line(f"const {name}_FLAG: u64 = {hex(1 << at)}")
    at += 1
assert at <= 64, at
out.line("")


def constants(prefix, names):
    for i, name in enumerate(names):
        out.line(f"pub const {prefix}_{name.upper()}: u8 = {i}")
    out.line("")


constants("GC", GC)
constants("BIDI", BIDI)
constants("LB", LB)
constants("GCB", GCB)
constants("INCB", INCB)
constants("WB", WB)
constants("SB", SB)
constants("EA", EAW)
constants("SCRIPT", SCRIPTS)
records, ids = [], {}
record_of = []
for c in range(MAX):
    value, at = 0, 0
    for _, bits, get in FIELDS:
        v = get(c)
        assert v < 1 << bits
        value |= v << at
        at += bits
    for _, flags in FLAGS:
        value |= flags[c] << at
        at += 1
    if value not in ids:
        ids[value] = len(records)
        records.append(value)
    record_of.append(ids[value])
write_two_stage(out, "PROPS", record_of)
out.array("PROPS_RECORDS", "u64", records)
out.array("COMBINING_CLASSES", "u8", ccc_values)

pairs = {}
for f in lines("BidiMirroring"):
    pairs[int(f[0], 16)] = int(f[1], 16)
out.array("MIRROR_FROM", "u32", sorted(pairs))
out.array("MIRROR_TO", "u32", [pairs[k] for k in sorted(pairs)])
brackets = sorted((int(f[0], 16), int(f[1], 16), f[2]) for f in lines("BidiBrackets"))
out.line("// Each bracket shifted left by one, plus one when it closes, and the bracket it pairs with.")
out.array("BRACKET_FROM", "u32", [(c << 1) | (k == "c") for c, _, k in brackets])
out.array("BRACKET_TO", "u32", [p for _, p, _ in brackets])
out.close()

# `match` takes constants of its own module only, so the modules that cut text have copies.
out = Out("../segment/classes")
constants("LB", LB)
constants("GCB", GCB)
constants("INCB", INCB)
constants("WB", WB)
constants("SB", SB)
constants("GC", GC)
constants("SCRIPT", ["Common", "Inherited", "Unknown"])
for name in ("Han", "Hiragana", "Katakana"):
    out.line(f"pub const SCRIPT_{name.upper()}: u8 = {SCRIPTS.index(name)}")
out.close()
out = Out("../bidi/classes")
constants("BIDI", BIDI)
out.close()

# ---- case ----------------------------------------------------------------------------------------------------------

fold, full_fold, turkic = {}, {}, {}
for f in lines("CaseFolding"):
    cp, to = int(f[0], 16), [int(x, 16) for x in f[2].split()]
    if f[1] in "CS":
        fold[cp] = to[0]
    if f[1] == "F":
        full_fold[cp] = to
special = {}
for f in lines("SpecialCasing"):
    if len(f) == 5 and f[4] == "":
        special[int(f[0], 16)] = [[int(x, 16) for x in f[i].split()] for i in (1, 2, 3)]
out = Out("case")
kinds, ids, case_of = [], {}, []
for c in range(MAX):
    record = (upper.get(c, c) - c, lower.get(c, c) - c, title.get(c, upper.get(c, c)) - c, fold.get(c, c) - c)
    if record not in ids:
        ids[record] = len(kinds)
        kinds.append(record)
    case_of.append(ids[record])
write_two_stage(out, "CASE", case_of)
for i, name in enumerate(("UPPER", "LOWER", "TITLE", "FOLD")):
    out.array(f"{name}_DELTA", "i32", [k[i] for k in kinds])


def padded(units):
    assert len(units) <= 3 and max(units, default=0) < 0x10000
    return "[" + ", ".join(map(str, (units + [0, 0, 0])[:3])) + "]"


out.line("struct Expansion {\n    code: u32,\n    upper: [3]u16,\n    title: [3]u16,\n}\n")
rows = [(c, m) for c, m in sorted(special.items()) if len(m[1]) > 1 or len(m[2]) > 1]
out.line("// Characters whose full upper or title case is more than one character; zeros fill the rest.")
out.line(f"const EXPANSIONS: [{len(rows)}]Expansion = [")
for c, (_, t, u) in rows:
    out.line(f"    Expansion{{ code: {c}, upper: {padded(u)}, title: {padded(t)} }},")
out.line("]\n")
out.line("struct Folding {\n    code: u32,\n    to: [3]u16,\n}\n")
out.line(f"const FOLDINGS: [{len(full_fold)}]Folding = [")
for c, to in sorted(full_fold.items()):
    out.line(f"    Folding{{ code: {c}, to: {padded(to)} }},")
out.line("]\n")
cased = sorted(set(upper) | set(lower) | set(title) | set(fold) | set(upper.values()) | set(lower.values()) | set(fold.values()))
runs = []
for c in cased:
    if runs and runs[-1][1] == c:
        runs[-1][1] = c + 1
    else:
        runs.append([c, c + 1])
out.line("// Every character that takes part in a simple case mapping: start, end (exclusive), start, …")
out.array("CASE_RUNS", "u32", [x for r in runs for x in r], "pub ")
out.close()

# ---- normalisation -------------------------------------------------------------------------------------------------


def decompose(c, tables):
    for table in tables:
        if c in table:
            return [d for x in table[c] for d in decompose(x, tables)]
    return [c]


def units(points):
    data = []
    for c in points:
        data += [c] if c < 0x10000 else [0xD7C0 + (c >> 10), 0xDC00 | (c & 0x3FF)]
    return data


excluded = binary("DerivedNormalizationProps", {"Full_Composition_Exclusion"})["Full_Composition_Exclusion"]
quick = {"NFC_QC": {}, "NFKC_QC": {}, "NFD_QC": {}, "NFKD_QC": {}}
for f in lines("DerivedNormalizationProps"):
    if f[1] in quick:
        for c in range(*span(f[0])):
            quick[f[1]][c] = f[2]
FORMS = ("NFC_QC", "NFD_QC", "NFKC_QC", "NFKD_QC")
pool, pool_at = [], {}


def pooled(points):
    data = units(points)
    key = tuple(data)
    if key not in pool_at:
        pool_at[key] = len(pool)
        pool.append(len(data))
        pool.extend(data)
    return pool_at[key]


hangul = range(0xAC00, 0xD7A4)
entries, entry_ids, entry_of = [(0xFFFF, 0xFFFF, 0)], {(0xFFFF, 0xFFFF, 0): 0}, [0] * MAX
for c in range(MAX):
    if c in hangul or 0xD800 <= c < 0xE000:
        continue
    d, k = decompose(c, [canonical]), decompose(c, [canonical, compat])
    q = sum({"N": 1, "M": 2}.get(quick[form].get(c), 0) << (2 * i) for i, form in enumerate(FORMS))
    entry = (pooled(d) if d != [c] else 0xFFFF, pooled(k) if k != [c] else 0xFFFF, q)
    if entry not in entry_ids:
        entry_ids[entry] = len(entries)
        entries.append(entry)
    entry_of[c] = entry_ids[entry]
out = Out("normal")
write_two_stage(out, "NORMAL", entry_of)
out.line("// Where a character's full decomposition starts in the pool; 0xFFFF: it is its own.")
out.array("CANONICAL_AT", "u16", [e[0] for e in entries])
out.array("COMPAT_AT", "u16", [e[1] for e in entries])
out.line("// Two bits for each of NFC, NFD, NFKC, NFKD: 0 yes, 1 no, 2 maybe.")
out.array("QUICK_CHECK", "u8", [e[2] for e in entries])
out.line("// A length in units, then the units of the decomposition.")
out.array("DECOMPOSITIONS", "u16", pool)
assert len(pool) < 0xFFFF
composed = sorted(((v[0] << 32) | v[1], c) for c, v in canonical.items() if len(v) == 2 and not excluded[c])
out.line("// The first character shifted left by 32, and the second.")
out.array("PAIRS", "u64", [p for p, _ in composed])
out.array("COMPOSED", "u32", [c for _, c in composed])
out.close()

# ---- ranges and names, for \p{…} -----------------------------------------------------------------------------------

out = Out("ranges")


def runs_of(values):
    found, last = [], None
    for c, v in enumerate(values):
        if v != last:
            found.append((c, v))
            last = v
    return found


def names_of(rows):
    table = {}
    for i, names in rows:
        for n in names:
            assert table.get(n, i) == i
            table[n] = i
    return sorted(table), [table[n] for n in sorted(table)]


out.line("// Where a run of characters with one value starts, shifted left by 8, and the value.")
out.array("CATEGORY_RUNS", "u32", [(c << 8) | GC.index(v) for c, v in runs_of(gc)])
script_id = {s: i for i, s in enumerate(SCRIPTS)}
out.array("SCRIPT_RUNS", "u32", [(c << 8) | script_id[v] for c, v in runs_of(script)])

short = {a[0]: a[1] for a in aliases["sc"]}
sets, set_ids = [], {}
extension_rows = []
for f in lines("ScriptExtensions"):
    a, b = span(f[0])
    key = tuple(sorted(script_id[short[s]] for s in f[1].split()))
    if key not in set_ids:
        set_ids[key] = len(sets)
        sets.append(key)
    extension_rows.append((a, b, set_ids[key]))
extension_rows.sort()
merged = []
for a, b, s in extension_rows:
    if merged and merged[-1][1] == a and merged[-1][2] == s:
        merged[-1][1] = b
    else:
        merged.append([a, b, s])
out.line("// Characters with Script_Extensions of their own: start, end (exclusive), and which set.")
out.array("EXTENSION_FROM", "u32", [r[0] for r in merged])
out.array("EXTENSION_TO", "u32", [r[1] for r in merged])
out.array("EXTENSION_SET", "u8", [r[2] for r in merged])
offsets, flat = [], []
for s in sets:
    offsets.append(len(flat))
    flat += s
offsets.append(len(flat))
out.array("EXTENSION_AT", "u16", offsets)
out.array("EXTENSION_SCRIPTS", "u8", flat)

everything = {**plist, **core, **emoji, **norm}
everything["Bidi_Mirrored"] = mirrored
everything["ASCII"] = bytearray(b"\1" * 128 + bytes(MAX - 128))
everything["Any"] = bytearray(b"\1" * MAX)
everything["Assigned"] = bytearray(0 if g == "Cn" else 1 for g in gc)
ES_BINARY = """ASCII ASCII_Hex_Digit Alphabetic Any Assigned Bidi_Control Bidi_Mirrored Case_Ignorable Cased
Changes_When_Casefolded Changes_When_Casemapped Changes_When_Lowercased Changes_When_NFKC_Casefolded
Changes_When_Titlecased Changes_When_Uppercased Dash Default_Ignorable_Code_Point Deprecated Diacritic Emoji
Emoji_Component Emoji_Modifier Emoji_Modifier_Base Emoji_Presentation Extended_Pictographic Extender Grapheme_Base
Grapheme_Extend Hex_Digit IDS_Binary_Operator IDS_Trinary_Operator ID_Continue ID_Start Ideographic Join_Control
Logical_Order_Exception Lowercase Math Noncharacter_Code_Point Pattern_Syntax Pattern_White_Space Quotation_Mark
Radical Regional_Indicator Sentence_Terminal Soft_Dotted Terminal_Punctuation Unified_Ideograph Uppercase
Variation_Selector White_Space XID_Continue XID_Start""".split()
deltas, starts = [], []
for name in ES_BINARY:
    starts.append(len(deltas))
    last, previous = 0, 0
    for c, v in runs_of(everything[name] + b"\0"):
        if v == previous:
            continue
        gap = c - last
        while gap >= 0xFFFF:
            deltas.append(0xFFFF)
            gap -= 0xFFFF
        deltas.append(gap)
        last, previous = c, v
starts.append(len(deltas))
out.line("// Binary properties: gaps between the places where the property turns on and off; 0xFFFF goes on in the next.")
out.array("BINARY_AT", "u16" if starts[-1] < 65536 else "u32", starts)
out.array("BINARY_GAPS", "u16", deltas)

prop_alias = {}
for f in lines("PropertyAliases"):
    prop_alias[f[1]] = [f[0], f[1]] + f[2:]
rows = [(i, set(prop_alias.get(n, [n])) | {n}) for i, n in enumerate(ES_BINARY)]
# ES names only these: `space` is an alias of White_Space there too.
names, values = names_of(rows)
out.strings("BINARY_NAMES", names)
out.array("BINARY_IDS", "u8", values)
names, values = names_of((script_id[a[1]], a) for a in aliases["sc"] if a[1] in script_id)
out.strings("SCRIPT_NAMES", names)
out.array("SCRIPT_IDS", "u8", values)
GROUPS = {
    "C": "Cc Cf Cs Co Cn", "LC": "Lu Ll Lt", "L": "Lu Ll Lt Lm Lo", "M": "Mn Mc Me", "N": "Nd Nl No",
    "P": "Pc Pd Ps Pe Pi Pf Po", "S": "Sm Sc Sk So", "Z": "Zs Zl Zp",
}
rows = []
for a in aliases["gc"]:
    mask = sum(1 << GC.index(g) for g in GROUPS.get(a[0], a[0]).split())
    rows.append((mask, a))
names, values = names_of(rows)
out.line("// The values of General_Category, each a set of `Category` bits.")
out.strings("CATEGORY_NAMES", names)
out.array("CATEGORY_MASKS", "u32", values)
out.strings("SCRIPT_LONG", SCRIPTS)
codes = {a[1]: a[0] for a in aliases["sc"]}
out.strings("SCRIPT_CODES", [codes[s] for s in SCRIPTS])
out.close()

# ---- emoji sequences, for the properties of strings ----------------------------------------------------------------

out = Out("emoji")
kinds = {}
for name in ("emoji-sequences", "emoji-zwj-sequences"):
    for f in lines(name):
        if ".." in f[0]:
            a, b = span(f[0])
            found = [[c] for c in range(a, b)]
        else:
            found = [[int(x, 16) for x in f[0].split()]]
        kinds.setdefault(f[1], []).extend(found)
for kind, sequences in kinds.items():
    name = kind.upper().replace("RGI_EMOJI_", "")
    text = " ".join("".join(map(chr, s)) for s in sorted(sequences) if len(s) > 1)
    if text:
        out.line(f"// {kind}, with a space between two sequences.")
        escaped = "".join(ch if ch in " #*0123456789" else f"\\u{{{ord(ch):X}}}" for ch in text)
        out.line(f'const {name}: String = "{escaped}"\n')
        out.size += len(text.encode())
    if kind == "Basic_Emoji":
        singles = {s[0] for s in sequences if len(s) == 1}
        regional = plist["Regional_Indicator"]
        assert singles == {c for c in range(MAX) if emoji["Emoji_Presentation"][c] and not regional[c]}
out.close()
