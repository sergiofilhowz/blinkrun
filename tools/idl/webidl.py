"""A WebIDL parser, enough for the definitions of the web platform (webref's extracts, as WPT ships them)."""
import re
import dataclasses
from dataclasses import dataclass, field

TOKEN = re.compile(r'\s+|//[^\n]*|/\*.*?\*/|(?P<str>"[^"]*")|(?P<num>-?(?:0[xX][0-9A-Fa-f]+|\d+\.\d*(?:[eE][+-]?\d+)?|\d+))|(?P<id>[_-]?[A-Za-z][0-9A-Z_a-z-]*)|(?P<dots>\.\.\.)|(?P<p>.)', re.S)

@dataclass
class Type:
    name: str                       # 'DOMString', 'Node', 'sequence', 'union', 'Promise', 'record', 'FrozenArray', 'ObservableArray'
    args: list = field(default_factory=list)
    nullable: bool = False
    ext: dict = field(default_factory=dict)

@dataclass
class Argument:
    name: str
    type: Type
    optional: bool = False
    variadic: bool = False
    default: object = None          # the literal's text, '{}', '[]', 'null'; None when there is none
    ext: dict = field(default_factory=dict)

@dataclass
class Member:
    kind: str                       # 'attribute', 'operation', 'constructor', 'const', 'iterable', 'maplike', 'setlike', 'stringifier'
    name: str
    type: Type = None
    args: list = field(default_factory=list)
    ext: dict = field(default_factory=dict)
    readonly: bool = False
    static: bool = False
    special: str = ''               # 'getter', 'setter', 'deleter', 'stringifier'
    value: str = ''
    types: list = field(default_factory=list)
    mixin: str = ''                 # the mixin it came from

@dataclass
class Interface:
    name: str
    parent: str = ''
    members: list = field(default_factory=list)
    ext: dict = field(default_factory=dict)
    kind: str = 'interface'         # 'interface', 'mixin', 'namespace', 'callback interface'
    partial: bool = False

@dataclass
class Dictionary:
    name: str
    parent: str = ''
    members: list = field(default_factory=list)      # Argument, `optional` false for required ones

class Parser:
    def __init__(self, text):
        self.toks = []
        for m in TOKEN.finditer(text):
            if m.lastgroup: self.toks.append((m.lastgroup, m.group()))
        self.i = 0
        self.interfaces, self.dictionaries, self.enums, self.typedefs, self.callbacks, self.includes = [], [], {}, {}, {}, []

    def peek(self, k=0): return self.toks[self.i + k][1] if self.i + k < len(self.toks) else ''
    def next(self): self.i += 1; return self.toks[self.i - 1][1]
    def take(self, t):
        if self.peek() == t: self.i += 1; return True
        return False
    def want(self, t):
        got = self.next()
        if got != t: raise SyntaxError(f'wanted {t!r}, got {got!r} near {" ".join(x[1] for x in self.toks[max(0, self.i-12):self.i+6])}')
    def ident(self):
        n = self.next(); return n[1:] if n.startswith('_') else n

    def ext_attrs(self):
        out = {}
        while self.take('['):
            depth = 0; name = None; val = []
            while True:
                t = self.next()
                if t == ']' and depth == 0: break
                if t in '([': depth += 1
                if t in ')]': depth -= 1
                if t == ',' and depth == 0:
                    out[name] = ''.join(val); name = None; val = []; continue
                if name is None: name = t
                elif t == '=' and not val: pass
                else: val.append(t)
            if name: out[name] = ''.join(val).strip('"')
        return out

    def type(self):
        ext = self.ext_attrs()
        if self.take('('):
            parts = [self.type()]
            while self.take('or'): parts.append(self.type())
            self.want(')'); t = Type('union', parts)
        else:
            n = self.next()
            if n in ('unsigned', 'unrestricted'):
                n += ' ' + self.next()
                if n == 'unsigned long' and self.take('long'): n = 'unsigned long long'
            elif n == 'long' and self.take('long'): n = 'long long'
            elif n.startswith('_'): n = n[1:]
            t = Type(n)
            if self.take('<'):
                t.args = [self.type()]
                while self.take(','): t.args.append(self.type())
                self.want('>')
        t.nullable = self.take('?'); t.ext = ext
        return t

    def default(self):
        t = self.next()
        if t == '{': self.want('}'); return '{}'
        if t == '[': self.want(']'); return '[]'
        return t

    def arguments(self):
        out = []; self.want('(')
        while not self.take(')'):
            ext = self.ext_attrs(); opt = self.take('optional'); t = self.type(); var = self.take('...')
            # Those before the type are the type's too: `[EnforceRange] long x`.
            t.ext = {**ext, **t.ext}
            a = Argument(self.ident(), t, opt, var, None, {**ext, **t.ext})
            if self.take('='): a.default = self.default()
            out.append(a); self.take(',')
        return out

    def member(self):
        ext = self.ext_attrs(); t = self.peek()
        if t == 'constructor': self.next(); m = Member('constructor', 'constructor', args=self.arguments(), ext=ext); self.want(';'); return m
        if t == 'const':
            self.next(); ty = self.type(); n = self.ident(); self.want('='); v = self.next(); self.want(';')
            return Member('const', n, ty, value=v, ext=ext)
        m = Member('operation', '', ext=ext)
        if self.take('static'): m.static = True
        if self.take('async'): self.next() if self.peek() == '_' else None; m.special = 'async'
        if self.peek() == 'async_iterable': self.next(); self.i -= 1; self.toks[self.i] = ('id', 'iterable'); m.special = 'async'
        if self.peek() in ('iterable', 'maplike', 'setlike') or (self.peek() == 'readonly' and self.peek(1) in ('maplike', 'setlike')):
            m.readonly = self.take('readonly'); m.kind = self.next(); m.name = m.kind; self.want('<')
            m.types = [self.type()]
            while self.take(','): m.types.append(self.type())
            self.want('>')
            if self.peek() == '(': m.args = self.arguments()
            self.want(';'); return m
        if self.peek() in ('getter', 'setter', 'deleter', 'stringifier'):
            m.special = self.next()
            if m.special == 'stringifier' and self.take(';'): m.kind = 'stringifier'; m.name = 'toString'; return m
        if self.take('inherit'): pass
        if self.take('readonly'): m.readonly = True
        if self.take('attribute'):
            m.kind = 'attribute'; m.type = self.type(); m.name = self.ident(); m.type.ext = m.ext = {**ext, **m.type.ext}; self.want(';'); return m
        m.type = self.type()
        if self.peek() != '(': m.name = self.ident()
        m.args = self.arguments(); self.want(';'); return m

    def parse(self):
        while self.i < len(self.toks):
            ext = self.ext_attrs(); t = self.next(); partial = False
            if t == 'partial': partial = True; t = self.next()
            if t == 'callback':
                if self.take('interface'): t = 'callback interface'
                else:
                    self.callbacks[self.ident()] = None; self.want('=')
                    self.type(); self.arguments(); self.want(';'); continue
            if t in ('interface', 'namespace', 'callback interface'):
                kind = 'mixin' if self.take('mixin') else t
                it = Interface(self.ident(), ext=ext, kind=kind, partial=partial)
                if self.take(':'): it.parent = self.ident()
                self.want('{')
                while not self.take('}'): it.members.append(self.member())
                self.want(';'); self.interfaces.append(it)
            elif t == 'dictionary':
                d = Dictionary(self.ident())
                if self.take(':'): d.parent = self.ident()
                self.want('{')
                while not self.take('}'):
                    e = self.ext_attrs(); req = self.take('required'); ty = self.type(); ty.ext = {**e, **ty.ext}
                    a = Argument(self.ident(), ty, not req, ext=e)
                    if self.take('='): a.default = self.default()
                    self.want(';'); d.members.append(a)
                self.want(';'); self.dictionaries.append(d)
            elif t == 'enum':
                n = self.ident(); self.want('{'); vs = []
                while not self.take('}'): vs.append(self.next().strip('"')); self.take(',')
                self.want(';'); self.enums[n] = vs
            elif t == 'typedef':
                ty = self.type(); self.typedefs[self.ident()] = ty; self.want(';')
            else:
                self.want('includes'); self.includes.append((t, self.ident())); self.want(';')
        return self

def load(paths):
    """Parses the files and merges partials and mixins. Returns (interfaces by name, dictionaries, enums, typedefs, callbacks)."""
    ifs, mix, dic, enums, tds, cbs, inc, partials, ours = {}, {}, {}, {}, {}, {}, [], [], []
    for p in paths:
        r = Parser(open(p).read()).parse()
        for it in r.interfaces:
            if it.partial: (ours if '/packages/web/idl/' in p else partials).append(it)
            elif it.kind == 'mixin': mix[it.name] = it
            else: ifs[it.name] = it
        for d in r.dictionaries:
            if d.name in dic: dic[d.name].members += d.members
            else: dic[d.name] = d
        enums.update(r.enums); tds.update(r.typedefs); cbs.update(r.callbacks); inc += r.includes
    # Ours for a mixin, before anybody includes it.
    for it in partials + [it for it in ours if it.kind == 'mixin']:
        to = ifs.get(it.name) or mix.get(it.name)
        if to: to.members += it.members
    for a, b in inc:
        if a in ifs and b in mix: ifs[a].members += [dataclasses.replace(m, mixin=b) for m in mix[b].members]
    # What packages/web/idl says of a member replaces what the specifications say: Chromium is the reference.
    for it in ours:
        if it.kind == 'mixin': continue
        to = ifs.get(it.name) or mix.get(it.name)
        if to:
            names = {m.name for m in it.members if m.name}
            to.members = [m for m in to.members if m.name not in names] + it.members
    return ifs, dic, enums, tds, cbs
