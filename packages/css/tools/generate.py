#!/usr/bin/env python3
"""Writes src/keywords.kova, src/properties.kova and src/fields.kova from properties.txt, shorthands.txt and colors.json.

Run it after a change of those files, or when code uses a new `KW_…`: keywords are collected from the table and from
the sources, `KW_WEBKIT_BOX` being `-webkit-box`."""
import glob, json, os, re

here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, "../src")
GENERATED = {"keywords.kova", "properties.kova", "fields.kova"}


def read_lines(name):
    for line in open(os.path.join(here, name)):
        line = line.rstrip("\n")
        if line and not line.startswith("#"):
            yield [x.strip() for x in line.split(" | ")] if " | " in line else [x.strip() for x in line.split("|")]


def constant(text):
    return re.sub(r"[^A-Za-z0-9]", "_", text.lstrip("-")).upper()


class Longhand:
    def __init__(self, cells):
        self.name, self.flags, self.initial, self.syntax = cells[:4]
        self.field = (cells[4] if len(cells) > 4 else "").rstrip("|").strip()


rows = []
for line in open(os.path.join(here, "properties.txt")):
    line = line.rstrip("\n")
    if not line.strip() or (line.startswith("#")):
        continue
    cells = [x.strip() for x in line.split("|")]
    rows.append(Longhand(cells))
shorthands, aliases = [], {}
for line in open(os.path.join(here, "shorthands.txt")):
    if line.startswith("#") or not line.strip():
        continue
    name, rest = [x.strip() for x in line.split(" | ")]
    if rest.startswith("= "):
        aliases[name] = rest[2:]
    else:
        shorthands.append((name, rest.split()))

ids = {}
for i, p in enumerate(rows):
    ids[p.name] = i + 1
for i, (name, _) in enumerate(shorthands):
    ids[name] = len(rows) + 1 + i
CUSTOM = len(rows) + len(shorthands) + 1

# ---- keywords
colors = json.load(open(os.path.join(here, "colors.json")))
colors["named"].update({"grey": [128, 128, 128], "rebeccapurple": [102, 51, 153]})
words = {"initial", "inherit", "unset", "revert", "revert-layer", "currentcolor", "transparent"}
TYPES = {"len": 1, "pct": 2, "num": 4, "int": 8, "angle": 16, "time": 32, "color": 64, "url": 128, "image": 256, "ident": 512,
         "dashed": 1024, "string": 2048}
NON_NEGATIVE, POSITIVE, WEIGHT, LISTED = 4096, 8192, 16384, 32768
readers = {}
for p in rows:
    p.types, p.words, p.reader = 0, [], None
    for w in p.syntax.split():
        if w == "#":
            p.types |= LISTED
        elif w.startswith("@"):
            p.reader = w[1:]
            if p.reader in ("size", "size-or", "max-size"):
                p.types |= NON_NEGATIVE
            readers.setdefault(p.reader, len(readers) + 1)
        elif w.startswith("<"):
            t = w[1:-1]
            if t.endswith("+"):
                t = t[:-1]
                p.types |= NON_NEGATIVE
            if t == "int1":
                t = "int"
                p.types |= POSITIVE
            if t == "weight":
                p.types |= WEIGHT
            else:
                p.types |= TYPES[t]
        else:
            p.words.append(w)
            words.add(w)
words |= set(colors["named"]) | set(colors["system"])
used = set()
for f in glob.glob(src + "/*.kova"):
    if os.path.basename(f) in GENERATED:
        continue
    used |= set(re.findall(r"\bKW_[A-Z0-9_]+\b", open(f).read()))
by_constant = {}
def add(word):
    c = "KW_" + constant(word)
    if by_constant.setdefault(c, word) != word:
        raise SystemExit(f"{c}: {by_constant[c]} and {word}")
for w in sorted(words):
    add(w)
by_constant["KW_NEGATIVE_INFINITY"] = "-infinity"
for c in sorted(used):
    if c not in by_constant:
        t = c[3:].lower().replace("_", "-")
        for prefix in ("webkit-", "internal-"):
            if t.startswith(prefix):
                t = "-" + t
        by_constant[c] = t
# Colours first, so that a colour's number is its place in COLOR_VALUES.
named = sorted(colors["named"]); system = sorted(colors["system"])
order = named + system
rest = sorted(set(by_constant.values()) - set(order))
order += rest
kw = {w: i + 1 for i, w in enumerate(order)}
out = ["// Written by tools/generate.py.", "", "// Keywords of values as numbers, so that a parsed value is plain data. 0 is no keyword."]
back = {v: k for k, v in by_constant.items()}
for w in order:
    out.append(f"pub const {back[w]}: u16 = {kw[w]}")
out += ["", f"pub const NAMED_COLORS: u16 = {len(named)}", f"pub const SYSTEM_COLORS: u16 = {len(system)}", ""]
def texts(name, items):
    out.append(f"const {name}: [{len(items)}]String = [")
    out.extend(f'    "{x}",' for x in items)
    out.append("]")
    out.append("")
texts("KEYWORD_TEXTS", [""] + order)
def numbers(name, type_, items, out=out):
    out.append(f"const {name}: [{len(items)}]{type_} = [")
    for i in range(0, len(items), 20):
        out.append("    " + ", ".join(str(x) for x in items[i:i + 20]) + ",")
    out.append("]")
    out.append("")
def rgba(v):
    return (round(v[0]) << 24) | (round(v[1]) << 16) | (round(v[2]) << 8) | round((v[3] if len(v) > 3 else 1) * 255)
out.append("// `0xRRGGBBAA` by keyword: the named colours, then the system's in the light and in the dark scheme.")
numbers("LIGHT_COLORS", "u32", [0] + [rgba(colors["named"][n]) for n in named] + [rgba(colors["system"][n][0]) for n in system])
numbers("DARK_COLORS", "u32", [0] + [rgba(colors["named"][n]) for n in named] + [rgba(colors["system"][n][1]) for n in system])

def hashed(text):
    h = 0x811C9DC5
    for b in text.encode():
        h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
    return h ^ (h >> 15)
def table(name, entries, bits, out):
    size = 1 << bits
    slots = [0] * size
    longest = 0
    for text, value in entries:
        i = hashed(text) & (size - 1)
        n = 1
        while slots[i]:
            i = (i + 1) & (size - 1)
            n += 1
        longest = max(longest, n)
        slots[i] = value
    numbers(name, "u16", slots, out)
    return longest
table("KEYWORD_SLOTS", sorted(kw.items(), key=lambda x: x[1]), 12, out)
out += ['''fn hash_name(text: String) u32 {
    var h: u32 = 0x811C9DC5
    for b in text.bytes() {
        h = (h ^ u32(lower_byte(b))) *% 0x01000193
    }
    return h ^ (h >> 15)
}

// The number of a keyword in any case, 0 when it isn't one.
pub fn find_keyword(text: String) u16 {
    var i: u32 = hash_name(text) & 4095
    for {
        let id: u16 = KEYWORD_SLOTS[usize(i)]
        if id == 0 || same_ignoring_case(text, KEYWORD_TEXTS[usize(id)]) {
            return id
        }
        i = (i + 1) & 4095
    }
}

pub fn keyword_text(id: u16) String {
    return KEYWORD_TEXTS[usize(id)].clone()
}
''']
open(os.path.join(src, "keywords.kova"), "w").write("\n".join(out))

# ---- properties
out = ["// Written by tools/generate.py from properties.txt and shorthands.txt.", "",
       "// Properties as numbers: longhands, then shorthands, then `P_CUSTOM` for all custom properties. 0 is none."]
for n, i in ids.items():
    out.append(f"pub const P_{constant(n)}: u16 = {i}")
out += [f"pub const P_CUSTOM: u16 = {CUSTOM}", "", f"pub const LONGHANDS: u16 = {len(rows)}", ""]
texts("PROPERTY_NAMES", [""] + list(ids) + ["--*"])
FLAGS = {"i": 1, "x": 2, "q": 4, "s": 8, "h": 16, "m": 32, "p": 64}
for f, n in (("INHERITED", 1), ("NOT_ANIMATED", 2), ("QUIRKY_LENGTH", 4), ("SVG_LENGTH", 8), ("COMES_FIRST", 16), ("MOVES", 32),
             ("NOT_BELOW_ZERO", 64)):
    out.append(f"pub const {f}: u8 = {n}")
out.append("")
numbers("PROPERTY_FLAGS", "u8", [0] + [sum(FLAGS[c] for c in p.flags) for p in rows], out)
# Which pseudo-elements with a list of properties of their own have a property.
PLACES = {"letter": 1, "line": 2, "marker": 4}
places, place = {}, 0
for word in " ".join(l for l in open(os.path.join(here, "places.txt")) if not l.startswith("#")).split():
    if word.endswith(":"): place = PLACES[word[:-1]]
    elif word not in ids: raise SystemExit("no property " + word)
    else: places[word] = places.get(word, 0) | place
out += [f"const PLACE_{n.upper()}: u8 = {i}" for n, i in PLACES.items()] + [""]
numbers("PROPERTY_PLACES", "u8", [0] + [places.get(p.name, 0) for p in rows], out)
for t, n in TYPES.items():
    out.append(f"const TAKES_{ {'len':'LENGTH','pct':'PERCENT','num':'NUMBER','int':'INTEGER','dashed':'DASHED','string':'TEXT'}.get(t,t.upper()) }: u32 = {n}")
out += [f"const TAKES_NO_NEGATIVE: u32 = {NON_NEGATIVE}", f"const TAKES_FROM_ONE: u32 = {POSITIVE}", f"const TAKES_WEIGHT: u32 = {WEIGHT}",
        f"const TAKES_LIST: u32 = {LISTED}", ""]
for r, i in readers.items():
    out.append(f"const READ_{constant(r)}: u8 = {i}")
out.append("")
numbers("PROPERTY_READERS", "u8", [0] + [readers.get(p.reader, 0) for p in rows], out)
numbers("PROPERTY_TYPES", "u32", [0] + [p.types for p in rows], out)
allowed, starts = [], [0, 0]
sets = {}
for p in rows:
    key = tuple(sorted(kw[w] for w in p.words))
    if key not in sets:
        sets[key] = (len(allowed), len(key))
        allowed += key
    p.set = sets[key]
out.append("// The keywords each property takes: a run of ALLOWED_KEYWORDS, sorted.")
numbers("ALLOWED_START", "u16", [0] + [p.set[0] for p in rows], out)
numbers("ALLOWED_COUNT", "u8", [0] + [p.set[1] for p in rows], out)
numbers("ALLOWED_KEYWORDS", "u16", allowed, out)
out.append("// Initial values as text.")
def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"')
texts("INITIAL_TEXTS", [""] + [esc(p.initial) for p in rows])
lst, st, ct = [], [], []
for n, e in shorthands:
    st.append(len(lst)); ct.append(len(e)); lst += [ids[x] for x in e]
out.append("// The longhands of each shorthand, in the order Chromium keeps them.")
numbers("SHORTHAND_START", "u16", st, out); numbers("SHORTHAND_COUNT", "u8", ct, out); numbers("SHORTHAND_LONGHANDS", "u16", lst, out)
# The shorthands a longhand is part of: the ones that say most first, then by name, as Chromium tries them for `cssText`.
def is_old_break(name): return name.startswith(("page-break-", "-webkit-column-break-"))
def number_of(name): return ids[name]
of = {p.name: sorted((n for n, e in shorthands if p.name in e and n != "all" and not is_old_break(n)), key=lambda n: (-len(dict(shorthands)[n]), n)) for p in rows}
flat, st = [], [0]
for p in rows:
    st.append(len(flat)); flat += [ids[n] for n in of[p.name]]
st.append(len(flat))
numbers("WITHIN_START", "u16", st, out); numbers("WITHIN_SHORTHANDS", "u16", flat, out)
enum_order = json.load(open(os.path.join(here, "computed_order.json")))
out.append("// What `getComputedStyle` lists, in its order.")
out.append("pub " + "")
out.pop()
numbers("COMPUTED_ORDER", "u16", [ids[n] for n in enum_order], out)
# Logical properties: the group, by axis and side, of the physical ones they stand for.
SIDES = ["top", "right", "bottom", "left"]
def group(names): return [ids[n] for n in names]
groups = []
logical = {}
def sides(fmt_physical, fmt_logical):
    g = len(groups); groups.append(group([fmt_physical % s for s in SIDES]))
    for k, s in enumerate(["block-start", "block-end", "inline-start", "inline-end"]):
        logical[fmt_logical % s] = (g, k)
sides("margin-%s", "margin-%s"); sides("padding-%s", "padding-%s"); sides("%s", "inset-%s")
for w in ("color", "style", "width"):
    sides("border-%s-" + w, "border-%s-" + w)
sides("scroll-margin-%s", "scroll-margin-%s"); sides("scroll-padding-%s", "scroll-padding-%s")
def sizes(block, inline, height, width):
    g = len(groups); groups.append(group([height, width, height, width])); logical[block] = (g, 4); logical[inline] = (g, 5)
sizes("block-size", "inline-size", "height", "width"); sizes("min-block-size", "min-inline-size", "min-height", "min-width")
sizes("max-block-size", "max-inline-size", "max-height", "max-width")
sizes("contain-intrinsic-block-size", "contain-intrinsic-inline-size", "contain-intrinsic-height", "contain-intrinsic-width")
sizes("overflow-block", "overflow-inline", "overflow-y", "overflow-x")
sizes("overscroll-behavior-block", "overscroll-behavior-inline", "overscroll-behavior-y", "overscroll-behavior-x")
def corners(p, l):
    g = len(groups); groups.append(group([p % s for s in ("top-left", "top-right", "bottom-right", "bottom-left")]))
    for k, s in enumerate(["start-start", "start-end", "end-end", "end-start"]):
        logical[l % s] = (g, 6 + k)
corners("border-%s-radius", "border-%s-radius"); corners("corner-%s-shape", "corner-%s-shape")
out.append("// Logical properties: 1 + the group of physical ones they map to, and which part of it: 0 to 3 block-start,")
out.append("// block-end, inline-start, inline-end; 4 and 5 block and inline size; 6 to 9 the corners start-start on, clockwise.")
numbers("LOGICAL_GROUP", "u8", [0] + [logical[p.name][0] + 1 if p.name in logical else 0 for p in rows], out)
numbers("LOGICAL_PART", "u8", [0] + [logical[p.name][1] if p.name in logical else 0 for p in rows], out)
numbers("LOGICAL_PHYSICAL", "u16", [x for g in groups for x in g], out)
names = [(n, i) for n, i in ids.items()]
for a, t in aliases.items():
    names.append((a, ids[t]))
all_names = sorted(names)
out.append("// Every name with its property, aliases included.")
texts("NAME_TEXTS", [""] + [n for n, _ in all_names])
numbers("NAME_PROPERTIES", "u16", [0] + [i for _, i in all_names], out)
table("PROPERTY_SLOTS", [(n, i + 1) for i, (n, _) in enumerate(all_names)], 12, out)
out += ['''// The number of a property by its name or an alias, 0 when there is none. Custom properties aren't looked for.
pub fn find_property(name: String) u16 {
    var i: u32 = hash_name(name) & 4095
    for {
        let id: u16 = PROPERTY_SLOTS[usize(i)]
        if id == 0 {
            return 0
        }
        if same_ignoring_case(name, NAME_TEXTS[usize(id)]) {
            return NAME_PROPERTIES[usize(id)]
        }
        i = (i + 1) & 4095
    }
}

pub fn property_name(property: u16) String {
    return PROPERTY_NAMES[usize(property)].clone()
}

pub fn is_inherited(property: u16) bool {
    return property <= LONGHANDS && (PROPERTY_FLAGS[usize(property)] & INHERITED) != 0
}

pub fn is_shorthand(property: u16) bool {
    return property > LONGHANDS && property < P_CUSTOM
}

// The longhands a shorthand sets.
pub fn longhands_of(shorthand: u16) List<u16> {
    let i = usize(shorthand - LONGHANDS - 1)
    let start = usize(SHORTHAND_START[i])
    return List<u16>.from(SHORTHAND_LONGHANDS[start..<(start + usize(SHORTHAND_COUNT[i]))])
}

// The shorthands that a longhand is part of.
fn shorthands_with(longhand: u16) List<u16> {
    let p = usize(longhand)
    return List<u16>.from(WITHIN_SHORTHANDS[usize(WITHIN_START[p])..<usize(WITHIN_START[p + 1])])
}
''']
open(os.path.join(src, "properties.kova"), "w").write("\n".join(out))

# ---- fields
style = open(os.path.join(src, "style.kova")).read()
enums = {m[1]: re.findall(r"^    (\w+)(?:,| \{)", m[2], re.M) for m in re.finditer(r"pub enum (\w+)[^{]*\{\n(.*?)\n\}", style, re.S)}
fields = dict(re.findall(r"^    pub (\w+): (\w+),", style[style.index("pub struct Style "):], re.M))
out = ["// Written by tools/generate.py from properties.txt.", "",
       "// Puts a computed value into the field of `Style` that holds it. False when the property's field needs more than",
       "// that: `set_field` in compute.kova.",
       "fn (s: mut Style)->set_plain_field(t: mut StyleTables, property: u16, v: Value) bool {", "    match property {"]
special, none = [], []
def camel(w): return "".join(x.capitalize() for x in w.strip("-").split("-"))
for p in rows:
    f = p.field
    c = "P_" + constant(p.name)
    if f == "-":
        none.append(p.name); continue
    if f == "@":
        special.append(p.name); continue
    values = None
    if "=" in f:
        f, values = f.split("=")
    if not f:
        f = p.name.lstrip("-").replace("-", "_")
    t = fields.get(f)
    if not t:
        raise SystemExit(f"{p.name}: no field {f}")
    body = []
    if values is not None:
        groups_ = [v.split("/") for v in values.split(",")]
        if t == "bool":
            cond = " || ".join(f"v.is_keyword(KW_{constant(w)})" for w in groups_[0])
            body.append(f"s.{f} = {cond}")
        else:
            body.append("match v.keyword() {")
            for i, g in enumerate(groups_):
                if i: body.append("    " + ", ".join("KW_" + constant(w) for w in g) + f" => s.{f} = {i}")
            body.append(f"    _ => s.{f} = 0")
            body.append("}")
    elif t == "Length":
        body.append(f"s.{f} = t->length_of(v)")
    elif t == "Color":
        body.append(f"s.{f} = t->color_of(v, s.color)")
    elif t == "f32":
        lengths = (p.types & TYPES["len"]) or p.name in ("-webkit-text-stroke-width",)
        body.append(f"s.{f} = t.pixels_of(v)" if lengths else f"s.{f} = narrow(v.amount())")
    elif t == "i32":
        body.append(f"s.{f} = to_integer(v.amount())")
    elif t == "Alignment":
        body.append(f"s.{f} = t.alignment_of(v)")
        body.append(f"s->note_unsafe(UNSAFE_{f.upper()}, t.is_unsafe(v))")
    elif t in enums:
        vs = enums[t]
        body.append("match v.keyword() {")
        known = [w for w in p.words]
        if p.reader == "border-style": known = "none hidden dotted dashed solid double groove ridge inset outset".split()
        first = None
        for w in known:
            v = camel(w)
            v = {"Nowrap": "NoWrap", "Nonzero": "NonZero", "Evenodd": "EvenOdd"}.get(v, v)
            if v not in vs: raise SystemExit(f"{p.name}: {t}.{v}")
            if first is None: first = v
            else: body.append(f"    KW_{constant(w)} => s.{f} = {t}.{v}")
        body.append(f"    _ => s.{f} = {t}.{first}")
        body.append("}")
    else:
        raise SystemExit(f"{p.name}: {t}")
    if len(body) == 1:
        out.append(f"        {c} => {body[0]}")
    else:
        out.append(f"        {c} => {{")
        out += ["            " + b for b in body]
        out.append("        }")
out += ["        _ => return false", "    }", "    return true", "}", ""]

# The fields of inherited properties that are set by hand, and those that go down the tree without a property.
BY_HAND = """orphans=orphans widows=widows accent-color=accent_color,accent_color_auto caret-color=caret_color,caret_color_auto color=color
color-scheme=color_scheme cursor=cursor dominant-baseline=dominant_baseline fill=fill fill-opacity=fill_opacity
font-family=font_family font-feature-settings=font_feature_settings font-kerning=font_variant
font-optical-sizing=font_synthesis_off font-size=font_size font-stretch=font_stretch font-style=font_style
font-synthesis-small-caps= font-synthesis-style= font-synthesis-weight= font-variant-caps= font-variant-ligatures=
font-variant-numeric= font-variation-settings=font_variation_settings font-weight=font_weight
letter-spacing=letter_spacing line-height=line_height list-style-image=list_style_image
list-style-type=list_style_type paint-order=paint_order_stroke pointer-events=pointer_events quotes=quotes
scrollbar-color=scrollbar_color_auto,scrollbar_thumb,scrollbar_track stroke=stroke
stroke-dasharray=stroke_dasharray stroke-opacity=stroke_opacity tab-size=tab_size,tab_size_px text-align=text_align
text-align-last=text_align_last,text_align_last_auto text-emphasis-position=text_emphasis_under,text_emphasis_left
text-emphasis-style=text_emphasis marker-start=marker_start marker-mid=marker_mid marker-end=marker_end text-shadow=text_shadow text-transform=text_transform
text-underline-position=text_underline_under text-wrap-style=text_wrap word-break=word_break
word-spacing=word_spacing -webkit-locale=language"""
BY_HAND = dict(x.split("=") for x in BY_HAND.split())
inherited_fields = ["zoom", "variables", "decorations", "inert", "inherited", "language", "font_keyword", "font_absolute"]
for p in rows:
    if "i" not in p.flags or p.field == "-": continue
    if p.field == "@":
        inherited_fields += [f for f in BY_HAND[p.name].split(",") if f]
    else:
        inherited_fields.append(p.field.split("=")[0] or p.name.lstrip("-").replace("-", "_"))
for f in inherited_fields:
    if f not in fields: raise SystemExit("no field " + f)
out += ["// What an element has from its parent before any rule.", "fn (s: mut Style)->take_inherited(parent: Style) {"]
out += [f"    s.{f} = parent.{f}" for f in inherited_fields] + ["}", ""]
structs = {"Color": "Color{ r: 0.0, g: 0.0, b: 0.0, a: 0.0, space: ColorSpace.Legacy, exact: 0 }",
           "Alignment": "Alignment{ align: Align.Normal, safe: false }",
           "BoxArea": "BoxArea.ViewBox"}
def empty(t):
    if t in structs: return structs[t]
    if t == "bool": return "false"
    if t == "f32": return "0.0"
    if t in enums: return f"{t}.{enums[t][0]}"
    return "0"
out += ["// A style before any value is put into it.", "fn Style.empty() Style {", "    return Style{"]
# Where nothing said isn't 0, and no property says it.
UNSAID = {"webkit_scrollbar_width": "-1.0", "webkit_scrollbar_height": "-1.0"}
out += [f"        {f}: {UNSAID.get(f) or empty(t)}," for f, t in fields.items()] + ["    }", "}", ""]
open(os.path.join(src, "fields.kova"), "w").write("\n".join(out))
# The built-in style sheets, as texts.
def sheet_text(name):
    text = " ".join(re.sub(r"/\*.*?\*/", "", open(os.path.join(here, name)).read(), flags=re.S).split())
    return text.replace("\\", "\\\\").replace('"', '\\"')
out = ["// SPDX-License-Identifier: LGPL-2.1-or-later", "//", "// Written by tools/generate.py from tools/html.css, whose head says whose it is, and",
       "// tools/quirks.css.", "",
       f'const BROWSER_SHEET: String = "{sheet_text("html.css")}"', "", f'const QUIRKS_SHEET: String = "{sheet_text("quirks.css")}"', ""]
open(os.path.join(src, "browser_sheet.kova"), "w").write("\n".join(out))

# The names of `dom::names` that this module uses: `match` takes only constants of its own module.
known = set(re.findall(r"pub const ([A-Z0-9_]+): u32", open(os.path.join(here, "../../dom/src/names/names.kova")).read()))
code = ""
for path in sorted(glob.glob(os.path.join(src, "*.kova"))):
    if not path.endswith("/names.kova"):
        code += open(path).read()
own = set(re.findall(r"const ([A-Z0-9_]+):", code))
code = re.sub(r'''"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])'|//.*''', "", code)
used = sorted((set(re.findall(r"\b[A-Z][A-Z0-9_]+\b", code)) & known) - own)
out = ["import dom::names", "", "// The names of `dom::names` that this module tells apart, written by tools/generate.py: `match` takes only", "// constants of its own module.", ""]
out += [f"const {n}: u32 = names::{n}" for n in used] + [""]
open(os.path.join(src, "names.kova"), "w").write("\n".join(out))

print(len(rows), "longhands,", len(shorthands), "shorthands,", len(aliases), "aliases,", len(order), "keywords,", len(readers), "readers")
print("by hand:", " ".join(special))
print("readers:", " ".join(readers))
