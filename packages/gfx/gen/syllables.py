#!/usr/bin/env python3
"""Writes src/shape/syllable_tables.kova: what each letter of the scripts of India, of Khmer and of Burmese is in a syllable, from perl's
Unicode database with the exceptions that HarfBuzz makes (gen-indic-table.py), and the automata that cut a text into syllables by
HarfBuzz's grammars (hb-ot-shaper-*-machine.rl). Run from packages/gfx: python3 gen/syllables.py"""
import re, subprocess

PERL = r'''
use Unicode::UCD qw(prop_invmap);
for my $p (@ARGV) { my ($l, $m) = prop_invmap($p); print "$p $l->[$_] $m->[$_]\n" for 0 .. $#$l; }'''
runs = {}
for r in subprocess.run(['perl', '-CS', '-e', PERL, 'Indic_Syllabic_Category', 'Indic_Positional_Category'], capture_output=True, text=True, check=True).stdout.splitlines():
    p, start, v = r.split(' ')
    runs.setdefault(p, []).append((int(start), v))

def value(p, c):
    return next(v for s, v in reversed(runs[p]) if s <= c)

# The numbers of HarfBuzz's categories and positions.
CAT = dict(X=0, C=1, V=2, N=3, H=4, ZWNJ=5, ZWJ=6, M=7, SM=8, A=9, PLACEHOLDER=10, DOTTEDCIRCLE=11, RS=12, MPst=13, Repha=14, Ra=15, CM=16, Symbol=17, CS=18,
           VAbv=20, VBlw=21, VPre=22, VPst=23, Robatic=25, Xgroup=26, Ygroup=27, As=32, MH=35, MR=36, MW=37, MY=38, PT=39, VS=40, ML=41, SMPst=57)
POS = dict(START=0, RA_TO_BECOME_REPH=1, PRE_M=2, PRE_C=3, BASE_C=4, AFTER_MAIN=5, ABOVE_C=6, BEFORE_SUB=7, BELOW_C=8, AFTER_SUB=9, BEFORE_POST=10, POST_C=11, AFTER_POST=12, SMVD=13, END=14)

OF_CATEGORY = dict(Other='X', Avagraha='Symbol', Bindu='SM', Brahmi_Joining_Number='PLACEHOLDER', Cantillation_Mark='A', Consonant='C', Consonant_Dead='C', Consonant_Final='CM',
    Consonant_Head_Letter='C', Consonant_Initial_Postfixed='C', Consonant_Killer='M', Consonant_Medial='CM', Consonant_Placeholder='PLACEHOLDER', Consonant_Preceding_Repha='Repha',
    Consonant_Prefixed='X', Consonant_Subjoined='CM', Consonant_Succeeding_Repha='CM', Consonant_With_Stacker='CS', Gemination_Mark='SM', Invisible_Stacker='H', Joiner='ZWJ',
    Modifying_Letter='X', Non_Joiner='ZWNJ', Nukta='N', Number='PLACEHOLDER', Number_Joiner='PLACEHOLDER', Pure_Killer='M', Register_Shifter='RS', Syllable_Modifier='SM',
    Tone_Letter='X', Tone_Mark='N', Virama='H', Visarga='SM', Vowel='V', Vowel_Dependent='M', Vowel_Independent='V')
OF_POSITION = dict(NA='END', Not_Applicable='END', Left='PRE_C', Top='ABOVE_C', Bottom='BELOW_C', Right='POST_C', Bottom_And_Right='POST_C', Left_And_Right='POST_C', Top_And_Bottom='BELOW_C',
    Top_And_Bottom_And_Left='BELOW_C', Top_And_Bottom_And_Right='POST_C', Top_And_Left='ABOVE_C', Top_And_Left_And_Right='POST_C', Top_And_Right='POST_C', Overstruck='AFTER_MAIN',
    Visual_Order_Left='PRE_M')

exceptions = {c: 'VS' for c in range(0xFE00, 0xFE10)}
def given(name, *codes):
    for c in codes:
        for one in c if isinstance(c, range) else [c]: exceptions[one] = name
given('PLACEHOLDER', 0x2015, 0x2022, range(0x25FB, 0x25FF), 0x9FC, 0xC80, 0xD04, 0x17D9, 0x104A)
given('Ra', 0x930, 0x9B0, 0x9F0, 0xA30, 0xAB0, 0xB30, 0xBB0, 0xC30, 0xCB0, 0xD30, 0x179A, 0x1004, 0x101B, 0x105A)
given('SM', 0x953, 0x954, 0x1038, range(0x1087, 0x108E), 0x108F, range(0x109A, 0x109D))
given('MPst', 0xA40)
given('C', 0xA72, 0xA73, 0x1CF5, 0x1CF6, 0x104E)
given('A', range(0x1CE2, 0x1CE9), 0x1CED, 0x1032, 0x1036)
given('Symbol', range(0xA8F2, 0xA8F8), range(0x1CE9, 0x1CED), range(0x1CEE, 0x1CF2))
given('M', 0xA51)
given('N', 0xAFB, 0xB55)
given('DOTTEDCIRCLE', 0x25CC)
given('Robatic', 0x17CC, 0x17C9, 0x17CA)
given('Xgroup', 0x17C6, 0x17CB, range(0x17CD, 0x17D2))
given('Ygroup', 0x17C7, 0x17C8, 0x17DD, 0x17D3)
given('As', 0x103A)
given('MH', 0x103E)
given('ML', 0x1060)
given('MR', 0x103C)
given('MW', 0x103D, 0x1082)
given('MY', 0x103B, 0x105E, 0x105F)
given('PT', 0x1063, 0x1064, range(0x1069, 0x106E), 0xAA7B)

BLOCKS = [('Latin', 0x28, 0x3F), ('Latin', 0xA0, 0xD7), ('Devanagari', 0x900, 0x97F), ('Bengali', 0x980, 0x9FF), ('Gurmukhi', 0xA00, 0xA7F), ('Gujarati', 0xA80, 0xAFF), ('Oriya', 0xB00, 0xB7F),
          ('Tamil', 0xB80, 0xBFF), ('Telugu', 0xC00, 0xC7F), ('Kannada', 0xC80, 0xCFF), ('Malayalam', 0xD00, 0xD7F), ('Myanmar', 0x1000, 0x109F), ('Khmer', 0x1780, 0x17FF),
          ('Vedic', 0x1CD0, 0x1CFF), ('Signs', 0x2008, 0x2027), ('Signs', 0x2070, 0x208F), ('Signs', 0x25C8, 0x25FF), ('Vedic', 0xA8E0, 0xA8FF), ('Myanmar', 0xA9E0, 0xA9FF),
          ('Myanmar', 0xAA60, 0xAA7F), ('Signs', 0xFE00, 0xFE0F)]

def vowel_place(c, pos, block):
    if pos == 'PRE_C': return 'PRE_M'
    if pos == 'POST_C':
        if block == 'Telugu': return 'BEFORE_SUB' if c <= 0xC42 else 'AFTER_SUB'
        if block == 'Kannada': return 'BEFORE_SUB' if c < 0xCC3 or c > 0xCD6 else 'AFTER_SUB'
        return 'AFTER_POST' if block in ('Bengali', 'Gurmukhi', 'Gujarati', 'Oriya', 'Tamil', 'Malayalam') else 'AFTER_SUB'
    if pos == 'ABOVE_C': return {'Gurmukhi': 'AFTER_POST', 'Oriya': 'AFTER_MAIN', 'Telugu': 'BEFORE_SUB', 'Kannada': 'BEFORE_SUB'}.get(block, 'AFTER_SUB')
    if pos == 'BELOW_C':
        return 'BEFORE_SUB' if block in ('Telugu', 'Kannada') else 'AFTER_POST' if block in ('Gurmukhi', 'Gujarati', 'Tamil', 'Malayalam') else 'AFTER_SUB'
    return 'AFTER_SUB'

def of(c, block):
    cat = exceptions.get(c) or OF_CATEGORY[value('Indic_Syllabic_Category', c)]
    pos = OF_POSITION[value('Indic_Positional_Category', c)] if cat in ('CM', 'SM', 'RS', 'H', 'M', 'MPst') else 'END'
    if cat in ('C', 'CS', 'Ra', 'CM', 'V', 'PLACEHOLDER', 'DOTTEDCIRCLE'): pos = 'BASE_C'
    elif cat in ('M', 'MPst'):
        if block in ('Khmer', 'Myanmar'): cat = {'PRE_C': 'VPre', 'ABOVE_C': 'VAbv', 'BELOW_C': 'VBlw', 'POST_C': 'VPst'}[pos]
        else: pos = vowel_place(c, pos, block)
    elif cat in ('SM', 'A', 'Symbol'): pos = 'SMVD'
    pos = {0xA51: 'BELOW_C', 0xB01: 'BEFORE_SUB'}.get(c, pos)
    return CAT[cat] | POS[pos] << 8

# Vowels that are not written with a sign, because together they look like another: what HarfBuzz puts a dotted circle between.
REFUSED = {0x905: [0x93A, 0x93B, 0x93E, 0x945, 0x946, 0x949, 0x94A, 0x94B, 0x94C, 0x94F, 0x956, 0x957], 0x906: [0x93A, 0x945, 0x946, 0x947, 0x948], 0x909: [0x941], 0x90F: [0x945, 0x946, 0x947],
           0x985: [0x9BE], 0x98B: [0x9C3], 0x98C: [0x9E2], 0xA05: [0xA3E, 0xA48, 0xA4C], 0xA72: [0xA3F, 0xA40, 0xA47], 0xA73: [0xA41, 0xA42, 0xA4B],
           0xA85: [0xABE, 0xAC5, 0xAC7, 0xAC8, 0xAC9, 0xACB, 0xACC], 0xAC5: [0xABE], 0xB05: [0xB3E], 0xB0F: [0xB57], 0xB13: [0xB57], 0xB85: [0xBC2],
           0xC12: [0xC4C, 0xC55], 0xC3F: [0xC55], 0xC46: [0xC55], 0xC4A: [0xC55], 0xC89: [0xCBE], 0xC8B: [0xCBE], 0xC92: [0xCCC], 0xD07: [0xD57], 0xD09: [0xD57], 0xD0E: [0xD46], 0xD12: [0xD3E, 0xD57]}

# A grammar: names for parts, then the kinds of syllables, the first of equally long ones counting. `.` between parts isn't needed.
INDIC = ('''
c = (C | Ra)
n = ((ZWNJ? RS)? (N N?)?)
z = (ZWJ | ZWNJ)
reph = (Ra H | Repha)
sm = (SM | SMPst)
cn = (c ZWJ? n?)
matra_group = (z* (M | sm? MPst) N? H?)
syllable_tail = ((z? sm sm? ZWNJ?)? A*)
halant_group = (z? H (ZWJ N?)?)
final_halant_group = (halant_group | H ZWNJ)
halant_or_matra_group = (final_halant_group | matra_group*)
tail = ((halant_group cn)* CM? halant_or_matra_group syllable_tail)
''', ['(Repha | CS)? cn tail', 'reph? V n? (ZWJ | tail)', '((Repha | CS)? PLACEHOLDER | reph? DOTTEDCIRCLE) n? tail', 'Symbol N? syllable_tail', 'SMPst', 'reph? n? tail'],
         # consonant 0, vowel 1, standalone 2, symbol 3, broken 4, anything else 5
         [0, 1, 2, 3, 5, 4])
KHMER = ('''
c = (C | Ra | V)
j = (ZWJ | ZWNJ)
cn = (c (j? Robatic)?)
x = (j* Xgroup)*
matra_group = (VPre? x VBlw? x (j? VAbv)? x VPst?)
syllable_tail = (x matra_group x (H c)? Ygroup*)
broken = (Robatic? (H cn)* (H | syllable_tail))
''', ['(cn | PLACEHOLDER | DOTTEDCIRCLE) broken', 'broken'], [0, 4])
MYANMAR = ('''
j = (ZWJ | ZWNJ)
sm = (SM | SMPst)
k = (Ra As H)
c = (C | Ra)
medial_group = (MY? As? MR? ((MW MH? ML? | MH ML? | ML) As?)?)
main_vowel_group = ((VPre VS?)* VAbv* VBlw* A* (N As?)?)
post_vowel_group = (VPst MH? ML? As* VAbv* A* (N As?)?)
tone_group = (sm | PT A* N? As?)
complex = (As* medial_group main_vowel_group post_vowel_group* tone_group* j?)
tail = ((H (c | V) VS?)* (H | complex))
''', ['(k | CS)? (c | V | PLACEHOLDER | DOTTEDCIRCLE) VS? tail', 'j', 'SMPst', 'k? VS? tail'], [0, 5, 5, 4])

def automaton(names, rules, kinds):
    """The smallest automaton that reads the longest of the rules: for each state the next one by kind of letter, and what it ends."""
    parts = {}
    for line in names.strip().splitlines():
        name, rule = line.split(' = ')
        parts[name] = rule
    edges, free = [], []  # by state: [(letter, to)], [to]
    def state():
        edges.append([]); free.append([])
        return len(edges) - 1
    def build(text, a):
        """Reads `text` from state `a` on; gives the state it ends in."""
        words = re.findall(r'\w+|[()|*?+]', text)
        at = 0
        def either(a):
            nonlocal at
            ends = [row(a)]
            while at < len(words) and words[at] == '|':
                at += 1
                ends.append(row(a))
            z = state()
            for e in ends: free[e].append(z)
            return z
        def row(a):
            nonlocal at
            s = state(); free[a].append(s)
            while at < len(words) and words[at] not in ')|':
                s = one(s)
            return s
        def one(a):
            nonlocal at
            w = words[at]; at += 1
            first = state(); free[a].append(first)
            if w == '(':
                z = either(first); assert words[at] == ')'; at += 1
            elif w in parts: z = build(parts[w], first)
            else:
                z = state(); edges[first].append((CAT[w], z))
            out = state(); free[z].append(out)
            if at < len(words) and words[at] in '*?+':
                m = words[at]; at += 1
                if m in '*+': free[z].append(first)
                if m in '*?': free[first].append(out)
            return out
        return either(a)
    start, ends = state(), {}
    for n, r in enumerate(rules): ends[build(r, start)] = n
    def closed(s):
        s, todo = set(s), list(s)
        while todo:
            for t in free[todo.pop()]:
                if t not in s: s.add(t); todo.append(t)
        return frozenset(s)
    letters = sorted({c for e in edges for c, _ in e})
    first = closed([start]); number = {first: 0}; order = [first]; go = []
    for s in order:
        to = []
        for c in letters:
            t = closed([z for q in s for k, z in edges[q] if k == c])
            if not t: to.append(None); continue
            if t not in number: number[t] = len(order); order.append(t)
            to.append(number[t])
        go.append(to)
    done = [min((ends[q] for q in s if q in ends), default=None) for s in order]
    done = [None if d is None else kinds[d] for d in done]
    # States that go on in the same way are one.
    group = {i: -1 if d is None else d for i, d in enumerate(done)}
    while True:
        keys = {i: (group[i], tuple(None if t is None else group[t] for t in go[i])) for i in group}
        names_ = {}
        for i in sorted(keys): names_.setdefault(keys[i], len(names_))
        new = {i: names_[keys[i]] for i in keys}
        if len(set(new.values())) == len(set(group.values())): break
        group = new
    group = new
    few = {}
    for i in sorted(group): few.setdefault(group[i], i)
    # Letters that lead to the same states are one column; 0 is for those that lead nowhere. State 0 is the end, 1 the start.
    states = [few[g] for g in sorted(few)]
    assert states[0] == 0
    place = {group[i]: n + 1 for n, i in enumerate(states)}
    columns, column = {}, [0] * 64
    for k, c in enumerate(letters):
        way = tuple(0 if go[i][k] is None else place[group[go[i][k]]] for i in states)
        column[c] = columns.setdefault(way, len(columns) + 1)
    ways = sorted(columns, key=columns.get)
    rows = [[0] * (len(ways) + 1)] + [[0] + [w[n] for w in ways] for n in range(len(states))]
    assert len(rows) < 256
    return column, rows, [7] + [7 if done[i] is None else done[i] for i in states]

out = ['// Made by gen/syllables.py out of the Unicode database and after HarfBuzz\'s tables and grammars. Do not change by hand.', '']
def table(name, kind, values, note=None):
    if note: out.append('// ' + note)
    out.append(f'const {name}: [{len(values)}]{kind} = [')
    line = '   '
    for v in values:
        if len(line) + len(str(v)) + 2 > 100: out.append(line); line = '   '
        line += f' {v},'
    out.append(line); out.append(']'); out.append('')
letters, blocks = [], []
for name, a, z in BLOCKS:
    blocks += [a, z + 1, len(letters)]
    letters += [of(c, name) for c in range(a, z + 1)]
table('LETTER_BLOCKS', 'u32', blocks, 'Where each stretch of letters starts and ends, and where it is in `LETTER_KINDS`.')
table('LETTER_KINDS', 'u16', letters, 'What a letter is, and in the high byte where it belongs around its consonant.')
table('REFUSED', 'u32', [a << 16 | b for a in REFUSED for b in REFUSED[a]], 'A letter in the high half and the sign that it is not written with, in order.')
for name, g in (('INDIC', INDIC), ('KHMER', KHMER), ('MYANMAR', MYANMAR)):
    column, rows, done = automaton(*g)
    table(name + '_COLUMNS', 'u8', column, 'By kind of letter.')
    table(name + '_STEPS', 'u8', [v for r in rows for v in r], f'{len(rows)} states, {len(rows[0])} columns.')
    table(name + '_ENDS', 'u8', done, 'The kind of syllable that ends in a state, 7 if none does.')
    print(name, len(rows), 'states', len(rows[0]), 'columns')
open('src/shape/syllable_tables.kova', 'w').write('\n'.join(out))
print(len(letters), 'letters')
