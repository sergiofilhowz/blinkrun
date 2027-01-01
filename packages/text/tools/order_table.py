"""Writes data/orders.bin: how each language puts texts in order where it isn't Unicode's own order, from CLDR's rules in ICU's data (Unicode License v3).

    python3 tools/order_table.py <folder of icu4c-*-data.zip, unpacked> data/orders.bin

The rules are followed here, and what comes of them is what is written down: for each letter of a language, one or more characters that are taken apart, the
elements that it counts for, in the numbers of `src/collation/collation_table.kova` with room between them. In the file, all numbers of 4 bytes, first the lowest:
how many orders there are; for each where its name begins and ends, where it is packed, how long it is then and after, and which order it is; then the names and, by zstd, the orders.
An order is 32-bit words:

    flags (1 capitals first, 2 signs count less than letters, 4 accents count from the end), the number of moves, of ideographs, and of first characters;
    the moves, by which scripts change places: the first primary weight, the one after the last, and the first one that it becomes;
    the ideographs one after another, each a letter behind the one before, or 0 where a letter is that isn't one of them; those after 80000000 (hexadecimal) and a
    syllable of Hangul differ from that one as if by accents;
    the first characters, by character, with where behind them all their letters are; and the letters, the longest first, ended by a 0:
    how many characters are before it (<< 16), in it (<< 8) and how many elements it has; the characters before it from the last to the first, those in it from
    the second on, and the elements, the low half first."""
import os, re, struct, sys, unicodedata
import compression.zstd as zstd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import icu

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = sys.argv[1]
BEFORE_HAN = 0xFA00  # the primary weight that the ideographs of a language's own order follow
# `zhuyin` of Chinese would be 43 KB, and the rest are of old character sets.
LEFT_OUT = 'search searchjl private-kana private-pinyin emoji eor compat big5han gb2312han unihan zhuyin'.split()


# ---- Unicode's own order -------------------------------------------------------

source = open(HERE + '/../src/collation/collation_table.kova').read()
def numbers(name): return [int(x, 0) for x in re.search(rf'const {name}: [^=]*= \[(.*?)\]', source, re.S)[1].replace('_', '').split(',') if x.strip()]
INDEX, BLOCKS, ELEMENTS, JOINED = map(numbers, ('COLLATION_INDEX', 'COLLATION_BLOCKS', 'COLLATION_ELEMENTS', 'COLLATION_CONTRACTIONS'))


def parts(e): return (e >> 14 & 0xffff, e >> 5 & 0x1ff, e & 31)
def mapped(m): return [parts(m)] if m >> 30 == 1 else [parts(e) for e in ELEMENTS[(m & 0x3fffffff) >> 6:][:m & 63]]
def mapping(c): return BLOCKS[(INDEX[c >> 5] << 5) + (c & 31)] if c >> 5 < len(INDEX) else 0


def joined(c):
    """Letters of several characters that Unicode's own order has: what follows the first, and the elements."""
    m = mapping(c)
    if m >> 30 != 3: return []
    place = m & 0x3fffffff
    return [([x for x in JOINED[place + 2 + 3 * i:place + 4 + 3 * i] if x], mapped(JOINED[place + 4 + 3 * i])) for i in range(JOINED[place + 1])]


def unicode_says(text):
    """The elements of a text that is taken apart, in Unicode's own order."""
    out, i, text = [], 0, [ord(c) for c in text]
    while i < len(text):
        c, m = text[i], mapping(text[i])
        for rest, its in joined(c):
            if text[i + 1:i + 1 + len(rest)] == rest: out += its; i += 1 + len(rest); break
        else:
            i += 1
            if m >> 30 == 3: m = JOINED[m & 0x3fffffff]
            if m: out += mapped(m)
            elif 0xAC00 <= c < 0xAC00 + 11172: raise ValueError('a syllable')
            else: out += [(0xFB40 + (c >> 15) if 0x4E00 <= c < 0xA000 or c >> 8 == 0xFA else 0xFB80 + (c >> 15), 32, 2), (c & 0x7fff | 0x8000, 0, 0)]
    return out


# ---- following rules -----------------------------------------------------------

class Order:
    """Weights are one of Unicode's, or come after one: a pair of it and a name, in the order that `after` has them for it. A weight belongs to those above it."""
    def __init__(self, kind):
        self.kind, self.letters, self.after, self.flags, self.scripts, self.plain, self.names, self.like = kind, {}, {}, 0, [], set(), 0, {}

    def elements(self, text):
        out, i = [], 0
        while i < len(text):
            best = next((n for n in range(len(text) - i, 0, -1) if ('', text[i:i + n]) in self.letters), 0)
            if best: out += self.letters['', text[i:i + best]]; i += best; continue
            # As much as Unicode has as one letter
            n = next((n for n in (3, 2) if i + n <= len(text) and any(r == [ord(c) for c in text[i + 1:i + n]] for r, _ in joined(ord(text[i])))), 1)
            if text[i] in self.plain: n = 1
            out += unicode_says(text[i:i + n]); i += n
        return [(p if isinstance(p, tuple) else (p, 0), s if isinstance(s, tuple) else (s, 0), t if isinstance(t, tuple) else (t, 0)) for p, s, t in out]

    def new(self, all, level, before=False):
        """The elements of what differs from a text by one weight of a level, and is right after it, or before."""
        all = list(all)
        while len(all) > 1 and not any(w != (0, 0) for w in all[-1][:level]): all.pop()
        one = list(all[-1]); w = one[level - 1]
        rows = self.after.setdefault((level, *one[:level - 1], w[0]), [])
        if before:
            if w[1]: at = rows.index(w[1])
            else:
                # After all that follows the one before. Nothing else is between two numbers.
                w = (w[0] - 1, 0); rows = self.after.setdefault((level, *one[:level - 1], w[0]), []); at = len(rows)
        else: at = rows.index(w[1]) + 1 if w[1] else 0
        self.names += 1; rows.insert(at, self.names)
        one[level - 1] = (w[0], self.names)
        # What is below is as usual.
        if level < 2: one[1] = (32, 0)
        if level < 3: one[2] = (2, 0)
        return all[:-1] + [tuple(one)]


# White space is what Unicode's patterns take for it.
TOKEN = re.compile(r"[\t-\r \x85\u200e\u200f\u2028\u2029]*(?:(\[(?:[^\[\]]|\[[^\]]*\])*\])|(&|<<<<\*?|<<<\*?|<<\*?|<\*?|=\*?|[|/])|((?:'(?:[^']|'')*'|\\.|[^\t-\r \x85\u200e\u200f\u2028\u2029&<=|/\[\]'\\])+))", re.S)
def unquoted(s): return re.sub(r"'((?:[^']|'')*)'|\\(.)", lambda m: m[2] if m[2] else m[1].replace("''", "'") or "'", s, flags=re.S)
def apart(s): return unicodedata.normalize('NFD', s)


def starred(s):
    """`a-cx` is a, b, c and x."""
    out, i = [], 0
    while i < len(s):
        if s[i] == '-' and out and i + 1 < len(s): out += [chr(c) for c in range(ord(out[-1]) + 1, ord(s[i + 1]) + 1)]; i += 2
        else: out.append(s[i]); i += 1
    return out


SPOTS = {'last tertiary ignorable': [(0, 0, 0)], 'first tertiary ignorable': [(0, 0, 0)], 'last secondary ignorable': [(0, 0, 1)], 'last primary ignorable': [(0, 500, 2)], 'last regular': [(BEFORE_HAN, 32, 2)]}


def follow(o, rules, load):
    tokens, at = [], 0
    while at < len(rules.rstrip()):
        m = TOKEN.match(rules, at); assert m, rules[at:at + 40]
        tokens.append(m.groups()); at = m.end()
    i, here, syllable = 0, None, None
    def text():
        nonlocal i
        out = ''
        while i < len(tokens) and tokens[i][2] is not None: out += tokens[i][2]; i += 1
        return out
    while i < len(tokens):
        option, sign, _ = tokens[i]; i += 1
        if option:
            words = option[1:-1].split()
            if words[0] == 'import': follow(o, load(words[1]), load)
            elif words[0] == 'reorder': o.scripts = words[1:]
            elif option == '[caseFirst upper]': o.flags |= 1
            elif option == '[alternate shifted]': o.flags |= 2
            elif option == '[backwards 2]': o.flags |= 4
            elif words[0] == 'suppressContractions': o.plain |= set(starred(words[1][1:-1]))
            else: assert words[0] in ('normalization', 'strength', 'optimize', 'caseFirst'), option
        elif sign == '&':
            before = 0
            if tokens[i][0] and tokens[i][0].startswith('[before'): before = int(tokens[i][0][8]); i += 1
            if tokens[i][0]: here = [tuple((w, 0) for w in e) for e in SPOTS[tokens[i][0][1:-1]]]; i += 1
            else:
                t = unquoted(text()); here = o.elements(apart(t))
                syllable = t if len(t) == 1 and 0xAC00 <= ord(t) < 0xD7A4 and not before else None
        else:
            level, all, context, more = {'<': 1, '<<': 2, '<<<': 3}.get(sign.rstrip('*'), 4), unquoted(text()), '', ''
            if i < len(tokens) and tokens[i][1] == '|': i += 1; context, all = all, unquoted(text())
            if i < len(tokens) and tokens[i][1] == '/': i += 1; more = unquoted(text())
            for s in starred(all) if sign.endswith('*') else [all]:
                # Places where an index begins are in no text.
                if '\ufdd0' in s: continue
                if level < 4: here = o.new(here, level, before == level); before = 0
                s = apart(s)
                if level != 2: syllable = None
                if syllable and not context and not more and len(s) == 1: o.like[s] = syllable
                o.letters[apart(context), s] = here + (o.elements(apart(more)) if more else [])


# ---- writing -------------------------------------------------------------------

def scripts():
    """The script of each character, as ICU's own file has them."""
    out, blocks = {}, []
    for l in open(FOLDER + '/unidata/ppucd.txt', encoding='utf-8'):
        f = l.rstrip('\n').split(';')
        if f[0] not in ('block', 'cp', 'unassigned'): continue
        r = [int(x, 16) for x in f[1].split('..')]; r = range(r[0], r[-1] + 1)
        sc = next((x[3:] for x in f[2:] if x.startswith('sc=')), None)
        if f[0] == 'block': blocks.append((r, sc)); continue
        sc = sc or next((s for b, s in reversed(blocks[-3:]) if r[0] in b), None)
        if f[0] == 'cp' and sc and len(r) < 50000: out.update((c, sc) for c in r)
    return out


def groups():
    """Where the letters of each script are, in Unicode's order: the first weight, and the script."""
    first = {}
    for c, s in SCRIPT.items():
        if s in ('Zyyy', 'Zinh', 'Zzzz') or not mapping(c) or mapping(c) >> 30 == 3: continue
        e = mapped(mapping(c))
        if len(e) == 1 and e[0][0] > parts(mapping(ord('9')))[0] and unicodedata.category(chr(c))[0] == 'L': first.setdefault(e[0][0], s)
    out = []
    for p in sorted(first):
        s = {'Hira': 'Kana'}.get(first[p], first[p])
        if not out or out[-1][1] != s: out.append((p, s))
    # A letter of another script in between, as `ʕ`, is no place where one begins.
    seen, kept = {}, []
    for p, s in out: seen.setdefault(s, []).append(p)
    size = {s: 0 for s in seen}
    for p, s in first.items(): size[{'Hira': 'Kana'}.get(s, s)] += 1
    for p, s in out:
        if s == max((x for x in size if min(seen[x]) <= p <= max(seen[x])), key=lambda x: size[x]) and (not kept or kept[-1][1] != s): kept.append((p, s))
    return kept + [(BEFORE_HAN, 'Hani'), (0xFB00, 'Tang'), (0xFB40, 'Hani'), (0xFBC0, '')]


def moves(asked):
    if not asked: return []
    asked = [{'Hira': 'Kana', 'Hrkt': 'Kana', 'Hans': 'Hani', 'Hant': 'Hani'}.get(s, s) for s in asked]
    all = [(p, q, s) for (p, s), (q, _) in zip(GROUPS, GROUPS[1:])]
    order = [g for s in asked for g in all if g[2] == s] + [g for g in all if g[2] not in asked]
    assert all_in(asked, all), asked
    out, to = [], all[0][0]
    for p, q, s in order:
        if out and out[-1][1] == p and out[-1][2] + p - out[-1][0] == to: out[-1][1] = q
        elif p != to: out.append([p, q, to])
        to += q - p
    return sorted(out)


def all_in(asked, all): return all and set(asked) <= {s for _, _, s in all}


def cases_of(text, count):
    """For each of so many elements with a primary weight: 1 a small letter, 2 a pair as `Ch`, 3 capitals. It is the case of Unicode's own elements one by one,
    and the last is of all that are left."""
    its = [3 if t >= 8 and t <= 12 or t == 14 or 17 <= t <= 19 or t == 29 else 1 for c in text if not 0xAC00 <= ord(c) < 0xD7A4 for p, _, t in unicode_says(c) if p]
    last = its[count - 1:]
    return its[:count - 1] + ([last[0] if len(set(last)) == 1 else 2] if last else []) + [1] * (count - len(its))

def words(o):
    def place(level, above, w):
        if not w[1]: return w[0], 0
        rows = o.after[(level, *above, w[0])]
        return w[0], rows.index(w[1]) + 1
    m = moves(o.scripts)
    def packed(text, es):
        out, cases = [], cases_of(text, sum(1 for p, _, _ in es if p != (0, 0))) if text else []
        for p, s, t in es:
            (pb, pg), (sb, sg), (tb, tg) = place(1, (), p), place(2, (p,), s), place(3, (p, s), t)
            assert pg < 1 << 15 and sg < 1 << 11 and tg < 1 << 6 and sb < 1 << 9, (o.kind, text, pg, sg, tg)
            case = cases.pop(0) if cases and p != (0, 0) else 0
            # What was put before the first letter of a script goes along with it.
            for start, _, to in m:
                if pg and pb + 1 == start: pb = to - 1
            out.append(pb << 48 | pg << 33 | sb << 24 | sg << 13 | tb << 8 | tg << 2 | case)
        return out
    rows, firsts, chains = {}, {}, {}
    for (context, s), es in o.letters.items():
        if not context and len(s) == 1 and len(es) == 1 and es[0][0][0] == BEFORE_HAN and es[0][1:] == ((32, 0), (2, 0)): rows[place(1, (), es[0][0])[1]] = ord(s); continue
        if s in o.like: chains.setdefault(o.like[s], {})[place(2, es[-1][:1], es[-1][1])[1]] = ord(s); continue
        firsts.setdefault(ord(s[0]), []).append((len(context), [ord(c) for c in reversed(context)], [ord(c) for c in s[1:]], packed(s, es)))
    for c in o.plain: firsts.setdefault(ord(c), [])
    for c, all in firsts.items():
        # Unicode's own letters that begin so, but for those that are to be none.
        if chr(c) not in o.plain:
            for rest, es in joined(c):
                if not any(r == rest and not x for x, _, r, _ in all): all.append((0, [], rest, packed('', [((p, 0), (s, 0), (t, 0)) for p, s, t in es])))
        if not any(not r and not x for x, _, r, _ in all): all.append((0, [], [], packed('', o.elements(chr(c)))))
        all.sort(key=lambda a: (-len(a[2]), -a[0]))
    rows = [rows.get(i, 0) for i in range(1, max(rows, default=0) + 1)]
    for c, all in chains.items(): rows += [1 << 31 | ord(c)] + [all.get(i, 0) for i in range(1, max(all) + 1)]
    body, where = [], []
    for c in sorted(firsts):
        where += [c, len(body)]
        for n, context, rest, es in firsts[c]:
            body += [n << 16 | len(rest) + 1 << 8 | len(es)] + context + rest + [x for e in es for x in (e & 0xffffffff, e >> 32)]
        body.append(0)
    return [o.flags, len(m), len(rows), len(firsts)] + [x for g in m for x in g] + rows + where + body


def main():
    files, alias = {}, {}
    for f in os.listdir(FOLDER + '/coll'):
        if not f.endswith('.txt'): continue
        t = icu.parse(f'{FOLDER}/coll/{f}')
        n = f[:-4]
        if isinstance(t, str): alias[n] = t.split('/')[-1]
        elif '%%ALIAS' in t: alias[n] = t['%%ALIAS']
        else:
            if t.get('%%Parent', 'root') != 'root': alias[n] = t['%%Parent']
            files[n] = t.get('collations') or {}
    def load(name):
        n, _, kind = name.partition('-u-co-'); n = n.replace('-', '_'); n = {'und': 'root'}.get(n, n); all = files[alias.get(n, n)]
        kind = {'phonebk': 'phonebook', 'trad': 'traditional', 'dict': 'dictionary'}.get(kind, kind) or 'standard'
        return all[kind]['Sequence']
    out, names = {}, {}
    for n, all in sorted(files.items()):
        default = all.get('default', 'standard')
        for kind, t in all.items():
            if kind in LEFT_OUT or not isinstance(t, dict) or 'Sequence' not in t: continue
            o = Order(f'{n} {kind}'); follow(o, t['Sequence'], load)
            w = words(o)
            out[o.kind] = struct.pack(f'<{len(w)}I', *w)
            names[n + '+' + kind] = o.kind
            if kind == default: names[n] = o.kind
            print(f'{o.kind:20} {len(o.letters):6} letters {len(out[o.kind]):7} bytes', file=sys.stderr)
    for n, a in alias.items():
        for k in [k for k in names if k == a or k.startswith(a + '+')]: names[n + k[len(a):]] = names[k]
    return out, names


if __name__ == '__main__':
    SCRIPT = scripts(); GROUPS = groups()
    out, names = main()
    options = {zstd.CompressionParameter.compression_level: 22, zstd.CompressionParameter.content_size_flag: 1, zstd.CompressionParameter.checksum_flag: 0}
    bodies, frames = {}, b''
    for k, b in out.items():
        # Numbers that are alike are beside each other.
        b = b''.join(b[i::4] for i in range(4)); z = zstd.compress(b, options=options)[4:]
        bodies[k] = (len(frames), len(z), len(b)); frames += z
        if len(z) > 999: print(f'{k}: {len(z)} bytes')
    heads, text = b'', b''
    base = 4 + 24 * len(names); size = sum(len(n) for n in names)
    for n in sorted(names, key=lambda n: n.encode()):
        at, packed, long = bodies[names[n]]
        heads += struct.pack('<6I', base + len(text), base + len(text) + len(n), base + size + at, packed, long, list(bodies).index(names[n])); text += n.encode()
    all = struct.pack('<I', len(names)) + heads + text + frames
    open(sys.argv[2], 'wb').write(all)
    print(len(out), 'orders,', len(names), 'names,', len(all), 'bytes')
