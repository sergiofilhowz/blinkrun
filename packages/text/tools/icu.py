"""Reads the text that ICU's data is made of (`icu4c-*-data.zip` of https://github.com/unicode-org/icu/releases, Unicode License v3): what CLDR says, as
tables, lists, texts and numbers, with what a language takes from another as ICU finds it."""
import functools, os, re

WORD = re.compile(r'\s*(?:(//[^\n]*|/\*.*?\*/)|("(?:[^"\\]|\\.)*")|([{},:])|([^\s{},:"]+))', re.S)
ESCAPE = re.compile(r'\\(u[0-9A-Fa-f]{4}|U[0-9A-Fa-f]{8}|x[0-9A-Fa-f]{1,2}|.)', re.S)


class Alias(str):
    """Where else to look: `/LOCALE/units/length`, or `/ICUDATA/de/…`"""


def text(s):
    def one(m):
        c = m[1]
        return chr(int(c[1:], 16)) if c[0] in 'uUx' and len(c) > 1 else {'n': '\n', 't': '\t', 'r': '\r'}.get(c, c)
    s = ESCAPE.sub(one, s[1:-1])
    return s.encode('utf-16', 'surrogatepass').decode('utf-16')


def parse(path):
    source = open(path, encoding='utf-8-sig').read()
    words, at = [], 0
    while m := WORD.match(source, at):
        at = m.end()
        if m[2]: words.append(('"', text(m[2])))
        elif m[3]: words.append((m[3], None))
        elif m[4]: words.append(('a', m[4]))
    assert not source[at:].strip(), (path, source[at:at + 80])
    i = 0

    def block(kind):
        """What is between braces, from behind the first to behind the last."""
        nonlocal i
        if kind in ('int', 'integer'): v = int(words[i][1], 0); i += 2; return v
        if kind in ('intvector', 'bin', 'import', 'include', 'process(uca_rules)'):
            out = []
            while words[i][0] != '}':
                if words[i][0] != ',': out.append(words[i][1])
                i += 1
            i += 1
            return [int(x, 0) for x in out] if kind == 'intvector' else ''.join(out)
        if kind == 'alias':
            v = ''
            while words[i][0] == '"': v += words[i][1]; i += 1
            i += 1; return Alias(v)
        table, items, commas = {}, [], 0
        while words[i][0] != '}':
            k, v = words[i]
            if k == ',': commas += 1; i += 1
            elif k == '{': i += 1; items.append(block(None))
            elif k == '"' and words[i + 1][0] not in '{:':
                v = ''
                while words[i][0] == '"': v += words[i][1]; i += 1
                items.append(v)
            elif k == ':':
                i += 1; inner = words[i][1]; i += 2; items.append(block(inner))
            else:
                i += 1; inner = None
                if words[i][0] == ':': inner = words[i + 1][1]; i += 2
                assert words[i][0] == '{', (path, k, v, words[i]); i += 1
                table[v] = block(inner)
        i += 1
        if kind == 'table' or table: return table
        if kind == 'array' or commas or len(items) != 1 or not isinstance(items[0], str): return items if items or kind else {}
        return items[0]

    i = 1
    if words[i][0] == ':': i += 2
    i += 1
    out = block('table')
    assert i == len(words), (path, words[i])
    return out


class Data:
    def __init__(self, folder):
        self.folder = folder
        self.installed = sorted(f[:-4] for f in os.listdir(f'{folder}/locales') if f.endswith('.txt'))

    @functools.cache
    def own(self, name, kind='locales'):
        """All that a file says, or None without one."""
        path = f'{self.folder}/{kind}/{name}.txt'
        return parse(path) if os.path.exists(path) else None

    @functools.cache
    def chain(self, name):
        """A language, and whom it takes from what it doesn't say."""
        name = (self.own(name) or {}).get('%%ALIAS', name)
        out = [name]
        while name != 'root':
            own = self.own(name) or {}
            name = own.get('%%Parent') or (name.rsplit('_', 1)[0] if '_' in name else 'root')
            out.append(name)
        return out

    def found(self, name, path, kind='locales'):
        """What the nearest language that has anything there says, and nothing of what others add to it."""
        asked = list(path)
        for one in self.chain(name):
            here = self.own(one, kind)
            for i, k in enumerate(asked):
                if isinstance(here, Alias): return self.found(name, self.target(here) + asked[i:], kind)
                here = here.get(k) if isinstance(here, dict) else here[int(k)] if isinstance(here, list) and k.isdigit() and int(k) < len(here) else None
                if here is None: break
            if here is None: continue
            if isinstance(here, Alias): return self.found(name, self.target(here), kind)
            return self.plain(name, here, kind)
        return None

    def target(self, alias):
        parts = alias.strip('/').split('/')
        assert parts[0] == 'LOCALE', alias
        return parts[1:]

    def plain(self, name, v, kind):
        if isinstance(v, Alias): return self.found(name, self.target(v), kind)
        if isinstance(v, dict): return {k: p for k, x in v.items() for p in [self.plain(name, x, kind)] if p is not None}
        if isinstance(v, list): return [self.plain(name, x, kind) for x in v]
        return v
