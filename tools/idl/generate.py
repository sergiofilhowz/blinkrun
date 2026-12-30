#!/usr/bin/env python3
"""Generates packages/web's bindings from WebIDL.

Reads the IDL files named in packages/web/idl/files.txt (from .suites/wpt/interfaces) and packages/web/idl/*.idl, keeps what
Chromium 145 exposes (packages/web/idl/chromium.json), looks up the behaviour in packages/web/src, and writes:
  src/idl_tables.kova      names and flags of every interface and member, walked once when a realm's template boots
  src/idl_calls_*.kova     the glue: receiver check, argument conversion, the call, result conversion
  src/idl_types.kova       dictionaries used by the behaviour, with their readers
  idl/MISSING.md           members Chromium has and nobody wrote yet

The behaviour of `Interface.member` is a method of `Page` in any other file of packages/web/src, found by its name:
  operation or getter      interface_member      Element.setAttribute  ->  element_set_attribute
  setter                   set_interface_member
  constructor              new_interface         returns the handle of the new object
  indexed / named access   interface_item(this, index), interface_named(this, name) -> Value or ?Value; interface_indexed when
                           `object[index]` isn't what `item(index)` gives
A member of a mixin may be written once for all interfaces that include it, named after the mixin: `parent_node_append`.
Its parameters are, by name, `vm` (when it needs the Vm), `this`, then the IDL arguments in order. Their declared types say how
to convert: String, ?String, `dom::Atom` (a name: no copy of the text), bool, i32, u32, f64, i64, u64, NodeId (0 for null),
u32 for other objects' handles, a dictionary's name, jsvm::Value (as it came; an IDL callback is checked), List<jsvm::Value>
(the rest of the arguments), Target (an EventTarget, NO_TARGET for null). An optional argument without a default needs `?T`, `jsvm::Value`, or takes the zero of its type.
`args: jsvm::Args` alone means: do it all yourself. `where: u32` gets the number that `Page.place` turns into "Failed to execute …".
Results: nothing, bool, numbers, String (also a view), ?String, dom::Atom, NodeId, jsvm::Value, each with `!jsvm::Thrown` when it can
throw. A `u32` where the IDL has an interface is a handle: the object comes from `wrap_interface(vm, handle)` of the class or the
nearest one above, 0 is null. An operation whose IDL result is a promise turns what it throws into a rejection.

Beside the behaviour in Kova:
  idl/fields*.txt          one line for a member that is only a field:
                             MouseEvent.clientX: f64 = p.events.at(this).mouse.client_x
                             HTMLTitleElement.text: String <- p->set_child_text(this, value)
  idl/js.txt               `file.js: Interface Interface …`: classes written in JavaScript in lib/file.js
                           `file.js members of: SVG*`: also the members of these that nobody wrote in Kova, by its `memberOf`
  wrap_interface(vm, h)    the JavaScript object of a handle of the interface or one that inherits it
  free_interface(h)        its object was collected: forget the state
"""
import json, os, re, subprocess, sys, glob
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import webidl
WEB = f'{ROOT}/packages/web'; SRC = f'{WEB}/src'
IDL = os.environ.get('WEBIDL_DIR', f'{ROOT}/.suites/wpt/interfaces')
if not os.path.isdir(IDL):  # a worktree has no .suites: the main checkout's
    IDL = os.path.join(os.path.dirname(subprocess.check_output(['git', '-C', ROOT, 'rev-parse', '--path-format=absolute', '--git-common-dir'], text=True).strip()), '.suites/wpt/interfaces')
files = [l.strip() for l in open(f'{WEB}/idl/files.txt') if l.strip() and not l.startswith('#')]
ifs, dicts, enums, typedefs, callbacks = webidl.load([f'{IDL}/{f}.idl' for f in files] + sorted(glob.glob(f'{WEB}/idl/*.idl')))
chrome = json.load(open(f'{WEB}/idl/chromium.json'))
# What the globals of workers have, by kind: packages/web/tools/worker_globals.mjs asked Chromium.
workers = json.load(open(f'{WEB}/idl/chromium_worker.json'))
insecure = json.load(open(f'{WEB}/idl/chromium_insecure.json'))
# Members that a page has only with an option of its context, by the option: what more Chromium's prototypes had with it.
optional = {name: 1 << i for i, l in enumerate(json.load(open(f'{WEB}/idl/chromium_optional.json')).values()) for name in l}
chrome['classes'].update({n: c for n, c in workers['classes'].items() if n not in chrome['classes']})
SCOPES = ('WorkerGlobalScope', 'DedicatedWorkerGlobalScope', 'SharedWorkerGlobalScope', 'ServiceWorkerGlobalScope')
# Whose behaviour serves for the members of a mixin that nobody wrote for the class itself or the mixin.
ALIKE = {**{n: 'Window' for n in SCOPES}, 'WorkerNavigator': 'Navigator'}
keep_extra = {l.strip() for l in open(f'{WEB}/idl/keep.txt') if l.strip() and not l.startswith('#')} if os.path.exists(f'{WEB}/idl/keep.txt') else set()

# Enumerations that Chromium calls otherwise in its messages.
ENUM_NAMES = {'DOMParserSupportedType': 'SupportedType'}

def snake(n):
    n = re.sub(r'^(HTML|SVG|CSS|DOM|XML|URL|MathML|WebGL2?|IDB|OES|EXT|UI)(?=[A-Z])', lambda m: m.group(1).capitalize() + '_', n)
    n = n.replace('SVGOrMathML', 'SVG').replace('UUID', 'Uuid').replace('IFrame', 'Iframe').replace('URLs', 'Urls').replace('URL', 'Url').replace('URI', 'Uri').replace('HTML', 'Html').replace('XML', 'Xml').replace('CSS', 'Css').replace('DOM', 'Dom').replace('NS', 'Ns').replace('ID', 'Id')
    s = re.sub(r'(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])', '_', n).lower()
    return re.sub('_+', '_', s)

# ---- the behaviour that exists: name -> (params [(name, mode, type)], result, throws, mutates)
impl = {}
RESULTS = ('', 'List<dom::NodeId>', 'List<String>', 'jsvm::Value', 'Target', 'dom::Atom', 'bool', 'String', 'NodeId', 'dom::NodeId', 'i32', 'u32', 'i64', 'u64', 'f64')
SIG = re.compile(r'(?:pub fn \(_|fn \(p): (mut )?Page\)(?:->|\.)(\w+)\(((?:[^()]|\([^()]*\))*)\)([^{\n]*)\{')
for f in sorted(glob.glob(f'{SRC}/*.kova')):
    if os.path.basename(f).startswith('idl_') or f.endswith('.test.kova'): continue
    for m in SIG.finditer(open(f).read()):
        ps = []
        depth = 0; cur = ''
        for ch in m.group(3) + ',':
            if ch in '<([': depth += 1
            if ch in '>)]': depth -= 1
            if ch == ',' and depth == 0:
                if cur.strip():
                    n, t = cur.strip().split(':', 1); t = t.strip(); mode = ''
                    for w in ('own ', 'mut '):
                        if t.startswith(w): mode = w.strip(); t = t[len(w):]
                    ps.append((n.strip(), mode, t))
                cur = ''
            else: cur += ch
        res = re.sub(r' in \w+\s*$', '', m.group(4).strip()); throws = '!' in res
        kind = res.split('!')[0].strip()
        # Helpers of the module may be named like a member; what they give tells them apart.
        if kind.lstrip('?') in RESULTS: impl[m.group(2)] = (ps, kind, throws, bool(m.group(1)))

# ---- members that are a field of a state, and interfaces written in JavaScript
fields, field_sets = {}, {}
for f in sorted(glob.glob(f'{WEB}/idl/fields*.txt')):
    for l in open(f):
        l = l.strip()
        if not l or l.startswith('#'): continue
        m = re.match(r'(\w+)\.(\w+): ([\w:?]+) (=|<-) (.*)$', l)
        if not m: raise SystemExit(f'{f}: cannot read {l!r}')
        (fields if m.group(4) == '=' else field_sets)[(m.group(1), m.group(2))] = (m.group(3), m.group(5))
library, helpers = {}, []
for l in open(f'{WEB}/idl/js.txt') if os.path.exists(f'{WEB}/idl/js.txt') else []:
    if ':' in l and not l.startswith('#'):
        file, ns = l.split(':', 1)
        if file.endswith(' members of'): helpers += [(re.compile(n.replace('*', r'\w*') + '$'), file.split()[0]) for n in ns.split()]; continue
        for n in ns.split(): library[n] = file.strip()

# ---- which interfaces, in preorder: a class and its descendants are a range of numbers
names = [n for n, it in ifs.items() if it.kind == 'interface' and (n in chrome['classes'] or n in keep_extra) and n not in library]
spaces = [n for n, it in ifs.items() if it.kind == 'namespace' and (n in chrome['classes'] and n not in ('console', 'WebAssembly') or n in keep_extra)]
kids = {}
for n in names:
    par = ifs[n].parent
    while par and par not in names: par = ifs[par].parent if par in ifs else ''
    ifs[n].parent = par; kids.setdefault(par, []).append(n)
order = []
def walk(n):
    order.append(n); [walk(k) for k in sorted(kids.get(n, []))]
for n in sorted(kids.get('', [])): walk(n)
order += spaces
num = {n: i + 1 for i, n in enumerate(order)}
def last(n): return max([num[n]] + [last(k) for k in kids.get(n, [])])
def is_a(n, base):
    while n:
        if n == base: return True
        n = ifs[n].parent if n in ifs else ''
    return False

def resolve(t):
    seen = 0
    while t.name in typedefs and seen < 9:
        u = typedefs[t.name]; t = webidl.Type(u.name, u.args, t.nullable or u.nullable, {**u.ext, **t.ext}); seen += 1
    return t
# attribute names with a fixed atom in packages/dom
_names = open(f'{ROOT}/packages/dom/src/names/names.kova').read()
_order = {int(v): k for k, v in re.findall(r'pub const (\w+): u32 = (\d+)', _names)}
_texts = re.findall(r'"((?:[^"\\]|\\.)*)"', _names[_names.index('NAMES:'):])
ATOMS = {t: f'names::{_order[i]}' for i, t in enumerate(_texts) if i in _order and t}
def atom(text, intern=False): return ATOMS.get(text) or (f'p.dom.atoms->intern({lit(text)})' if intern else f'p.dom.atoms.find({lit(text)})')
HANDLERS = {'EventHandler', 'OnErrorEventHandler', 'OnBeforeUnloadEventHandler'}

OPTIONAL_CLASSES = ('Window', 'Document', 'HTMLElement', 'SVGElement', 'MathMLElement', 'HTMLBodyElement', 'HTMLFrameSetElement')
def chrome_has(cls, m):
    c = chrome['classes'].get(cls)
    if m.name in optional and cls in OPTIONAL_CLASSES: return True
    if cls in SCOPES: return m.name in workers['own'][cls]
    if c is None or f'{cls}.{m.name}' in keep_extra: return True
    if m.static or m.kind == 'const' or c.get('namespace'): return m.name in c['statics']
    if m.name in c['proto']: return True
    if 'LegacyUnforgeable' in m.ext or cls == 'Window': return cls != 'Window' or m.name in window_names
    return False
window_names = {n for n, _ in chrome['window']} | set(chrome['windowProto'])

# member record: (name, kind, flags, length, id index)
KIND = dict(method=0, getter=1, accessor=2, const=3)
members, missing, calls, used_dicts = [], {}, {}, set()
def type_name(d): return re.sub(r'([A-Z])([A-Z]+)(?=[A-Z][a-z]|$|[0-9])', lambda m: m[1] + m[2].lower(), d)
dict_of = {type_name(d): d for d in dicts}

def lit(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('${', '\\${') + '"'
NUM = {'byte': 'i32', 'octet': 'u32', 'short': 'i32', 'unsigned short': 'u32', 'long': 'i32', 'unsigned long': 'u32', 'long long': 'i64', 'unsigned long long': 'u64', 'float': 'f64', 'double': 'f64', 'unrestricted float': 'f64', 'unrestricted double': 'f64'}
TEXT = {'DOMString', 'USVString', 'CSSOMString', 'ByteString'}

def is_callback(t): return t is not None and (t.name in callbacks or t.name in ifs and ifs[t.name].kind == 'callback interface')
def convert(ktype, idl, src, where, pad):
    """Lines that compute `src` (a jsvm::Value expression) as `ktype`; returns the expression of the value."""
    t = resolve(idl) if idl else None; nul = ktype.startswith('?'); base = ktype.lstrip('?')
    if base == 'jsvm::Value':
        if is_callback(t) and t.name not in HANDLERS and idl.name not in HANDLERS:
            kind = 'value_callback' if t.name in callbacks else 'value_listener'
            return f'try p->{kind}(mut vm, {src}, {"true" if t.nullable else "false"}, {where})'
        if t is not None and t.name == 'Window' and where != '0': return f'try p->value_window(mut vm, {src}, {where})'
        return src
    if base == 'List<u32>' and t and t.name == 'sequence':
        n = resolve(t.args[0]).name
        return f'try p->value_objects(mut vm, {src}, {num[n]}, {last(n)}, {where})'
    if base == 'Target': return f'try p->value_target(mut vm, {src}, {"true" if t and t.nullable else "false"}, {where})'
    if base == 'dom::Atom' and (t is None or t.name in TEXT or t.name in enums or t.name == 'union'): return f'try p->value_name(mut vm, {src}, {where})'
    if base == 'String':
        if t and ('LegacyNullToEmptyString' in t.ext or t.name == 'union' and any('LegacyNullToEmptyString' in a.ext for a in t.args)): return f'try p->value_text_or_empty(mut vm, {src}, {where})'
        if t and t.name in enums: return f'try p->value_enum(mut vm, {src}, {lit(ENUM_NAMES.get(t.name, t.name))}, {lit("|" + "|".join(enums[t.name]) + "|")}, {where})'
        kind = {'USVString': 'scalar_text', 'ByteString': 'byte_text'}.get(t.name if t else '', 'text')
        if kind == 'text' and nul and t and t.nullable: return f'try p->value_text_or_null(mut vm, {src}, {where})'
        if kind == 'scalar_text' and nul and t and t.nullable: return f'try p->value_scalar_text_or_null(mut vm, {src}, {where})'
        return f'try p->value_{kind}(mut vm, {src}, {where})'
    if base == 'bool': return f'vm.truthy({src})'
    if base in ('i32', 'u32', 'i64', 'u64', 'f64') and (t is None or t.name in NUM or t.name in ('any', 'union')):
        if base == 'f64' and t and t.name.startswith('unrestricted') or base == 'f64' and t and t.name == 'union': return f'try vm->to_number(mut p, {src})'
        if base == 'f64': return f'try p->value_finite(mut vm, {src}, {where})'
        clamp = 'clamped_' if t and 'Clamp' in t.ext else 'enforced_' if t and 'EnforceRange' in t.ext else ''
        whole = f'try p->value_{clamp}{base}(mut vm, {src}' + (f', {where})' if clamp == 'enforced_' else ')')
        narrow = {'octet': '0xFF', 'unsigned short': '0xFFFF'}.get(t.name if t and not clamp else '')
        return f'({whole}) & {narrow}' if narrow else whole
    if base in ('NodeId', 'dom::NodeId', 'u32'):
        n = t.name if t else 'Node'
        if n not in num: raise ValueError(f'no class for {n} as {ktype}')
        f = 'value_object_or_null' if (t.nullable or nul) else 'value_object'
        return f'try p->{f}(mut vm, {src}, {num[n]}, {last(n)}, {where})'
    if base in dict_of:
        base = dict_of[base]; used_dicts.add(base); return f'try p->read_{snake(base)}(mut vm, {src}, {where})'
    raise ValueError(f'cannot convert {t.name if t else "?"} to {ktype}')

ZERO = {'dom::Atom': '0', 'String': '""', 'bool': 'false', 'i32': '0', 'u32': '0', 'i64': '0', 'u64': '0', 'f64': '0.0', 'NodeId': '0', 'dom::NodeId': '0', 'jsvm::Value': 'jsvm::UNDEFINED', 'Target': 'NO_TARGET', 'List<u32>': 'List<u32>.new()'}
def default_value(ktype, d):
    if ktype.startswith('?') and d in (None, 'null', 'undefined'): return 'null'
    if d in (None, '[]', 'null', 'undefined') : return ('jsvm::NULL' if d == 'null' and ktype == 'jsvm::Value' else ZERO.get(ktype))
    if d == '{}': return None
    b = ktype.lstrip('?')
    if b == 'jsvm::Value': return 'jsvm::UNDEFINED'
    if b == 'f64': return 'f64.INF' if d == 'Infinity' else d if '.' in d or 'e' in d else d + '.0'
    if b == 'String': return lit(d.strip('"'))
    return d

def result(ret, idl):
    b = ret; t = resolve(idl) if idl else None; node = t is not None and t.name in num and is_a(t.name, 'Node') or b in ('NodeId', 'dom::NodeId')
    if b == '': return None
    if b == 'jsvm::Value': return 'r'
    if b == '?jsvm::Value': return 'optional:r'
    if b == 'Target': return 'p->target_value(mut vm, r)'
    if b == 'dom::Atom': return ('optional:' if ret.startswith('?') else '') + 'p->name_value(mut vm, r)'
    if b in ('u32', '?u32') and t is not None and t.name in num and not node:
        n = t.name
        while n and f'wrap_{snake(n)}' not in impl: n = ifs[n].parent
        if not n: raise ValueError(f'no wrap function for {t.name}')
        return ('optional:' if ret.startswith('?') else 'object:') + f'p->wrap_{snake(n)}(mut vm, r)'
    if b == 'bool': return 'jsvm::Value.boolean(r)'
    if b == 'String': return 'vm->string(r)'
    if b == '?String': return 'optional:vm->string(r)'
    if node: return 'p->wrap_node(mut vm, r)'
    if b == 'List<dom::NodeId>': return 'p->node_array(mut vm, r)'
    if b in ('i32',): return 'jsvm::Value.int(r)'
    if b in ('u32', 'i64', 'u64'): return 'jsvm::Value.number(f64(r))'
    if b == 'f64': return 'jsvm::Value.number(r)'
    if b in ('?u32', '?i32', '?f64'): return 'optional:jsvm::Value.number(f64(r))'
    raise ValueError(f'result {ret}')

def call(fn, this, idl_args, where, first=0):
    """The arm's body for a call of behaviour `fn` with the IDL arguments taken from args[first..]."""
    ps, ret, throws, mutates = impl[fn]; out = []; actual = []; k = first
    for n, mode, t in ps:
        if n == '_' and t in ('NodeId', 'dom::NodeId', 'u32') and k == first and this != '0' and not any(q[0] == 'this' for q in ps): n = 'this'
        if t == 'jsvm::Vm': actual.append('mut vm' if mode == 'mut' else 'vm'); continue
        if n == 'this' and t == 'Target': out.append('let target: Target = try p.receiver_target(mut vm, args.this)'); actual.append('target'); continue
        if n == 'this': actual.append(this if t != 'jsvm::Value' else 'args.this'); continue
        if t == 'jsvm::Args': actual.append('args'); continue
        if n == 'where' and t == 'u32': actual.append(where); continue
        if t == 'List<jsvm::Value>': out.append(f'let a{k}: List<jsvm::Value> = vm.args_from(args, {k})'); actual.append(f'own a{k}' if mode == 'own' else f'a{k}'); k += 1; continue
        a = idl_args[k - first] if k - first < len(idl_args) else None
        at = str(int(where) + ((k - first + 1) << 15))
        src = f'vm.arg(args, {k})'
        if a is None and t != 'jsvm::Value': raise ValueError(f'{fn} takes {n}: {t}, which the IDL does not give')
        if a is None or not a.optional or t == 'jsvm::Value':
            e = convert(t, a.type if a else None, src, at, '')
        else:
            d = default_value(t, a.default); e = convert(t, a.type, src, at, '')
            if d is not None:
                out += [f'let a{k}: {t}', f'if {src}.{"is_nullish" if t.startswith("?") and resolve(a.type).nullable else "is_undefined"}() {{', f'    a{k} = {d}', '} else {', f'    a{k} = {e}', '}']; e = None
        if e is not None: out.append(f'let a{k}: {t} = {e}')
        plain = t.lstrip('?') in ('Target', 'dom::Atom', 'bool', 'i32', 'u32', 'i64', 'u64', 'f64', 'NodeId', 'dom::NodeId', 'jsvm::Value')
        actual.append((f'own a{k}' if mode == 'own' and not plain else f'mut a{k}' if mode == 'mut' else f'a{k}')); k += 1
    c = f'p{"->" if mutates else "."}{fn}({", ".join(actual)})'
    return out, ('try ' if throws else '') + c, ret

def number_default(m):
    # What a reflected number is without a value it can read, and what a setter writes for one that is out of range.
    d = m.ext.get('ReflectDefault') or ('-1' if 'ReflectNonNegative' in m.ext else '1' if 'ReflectPositive' in m.ext or 'ReflectPositiveWithFallback' in m.ext else '0')
    return str(d).removesuffix('.0')

# What `[Default] toJSON()` writes: the attributes, those of the parents first.
def attributes_of(cls):
    if cls not in ifs: return []
    return attributes_of(ifs[cls].parent) + [m.name for m in ifs[cls].members if m.kind == 'attribute' and not m.static and m.type.name not in HANDLERS and chrome_has(cls, m)]

GROUPS = {}
def emit(cls, m, setter, lines): calls.setdefault(cls, []).append((m, setter, lines))
def miss(cls, what): missing.setdefault(cls, []).append(what)
def from_library(cls, idx, setter, m):
    file = next((f for n, f in helpers if n.match(cls)), None)
    if file: emit(cls, idx, setter, ([], f'try p->library_member(mut vm, args, {lit(file)}, {lit(("set " if setter else "") + f"{cls}.{m.name} {m.type.name if m.type else str()}".strip())})', '' if setter else 'jsvm::Value', None))
    return file is not None

def in_order(cls, found):
    """Members as Chromium lists them, and behind them those that it has not."""
    c = chrome['classes'].get(cls)
    if not c: return found
    at = {name: i for i, name in enumerate(list(c.get('statics', {})) + list(c.get('proto', {})))}
    return sorted(found, key=lambda m: at.get(m.name, len(at)))

for cls in order:
    it = ifs[cls]; start = len(members); sc = snake(cls); seen = {}
    ops = {}
    for m in it.members:
        if m.kind == 'operation' and m.name: ops.setdefault((m.name, m.static), []).append(m)
    done = set()
    # `stringifier attribute` is two members: the attribute, and a `toString` that gives the same.
    texts = [webidl.Member('stringifier', 'toString', ext=m.ext) for m in it.members if m.kind == 'attribute' and m.special == 'stringifier']
    for m in in_order(cls, it.members + texts):
        if m.kind in ('constructor', 'iterable', 'maplike', 'setlike') or (m.kind == 'operation' and not m.name): continue
        key = (m.name, m.static)
        if key in done or not chrome_has(cls, m): continue
        done.add(key)
        idx = len(members); static = m.static or it.kind == 'namespace'
        flags = (4 if static else 0) | (8 if 'LegacyUnforgeable' in m.ext else 0) | (16 if 'Unscopable' in m.ext else 0)
        fn = f'{sc}_{snake(m.name)}'; mx = f'{snake(m.mixin)}_{snake(m.name)}' if m.mixin else ''
        where = f'{idx * 2}'
        if cls in ALIKE and m.mixin and mx not in impl and 'set_' + mx not in impl: mx = f'{snake(ALIKE[cls])}_{snake(m.name)}'
        # `Response.json` beside the method of the same name.
        if static and f'{sc}_static_{snake(m.name)}' in impl: fn = f'{sc}_static_{snake(m.name)}'
        if m.kind == 'const':
            members.append((m.name, 3 | flags, 0, int(m.value, 0), cls, 0)); continue
        if m.kind == 'stringifier' or m.name == 'toString':
            pass
        if m.kind in ('operation', 'stringifier'):
            if fn not in impl and mx in impl: fn = mx
            over = ops.get(key, [m]); req = min(sum(1 for a in o.args if not a.optional and not a.variadic) for o in over)
            members.append((m.name, 0 | flags | (64 if m.type and m.type.name == 'Promise' else 0), req, req, cls, 0))
            if fn in impl:
                best = max(over, key=lambda o: len(o.args)) if len(over) > 1 else m
                try:
                    pre, c, ret = call(fn, 'this', best.args, where); emit(cls, idx, 0, (pre, c, ret, best.type))
                except ValueError as e: print(f'{cls}.{m.name}: {e}', file=sys.stderr); sys.exit(1)
            elif 'Default' in m.ext and m.name == 'toJSON': emit(cls, idx, 0, ([], f'try p->default_json(mut vm, args.this, [{", ".join(map(lit, attributes_of(cls)))}])', 'jsvm::Value', None))
            elif m in texts:
                of = next(x for x in it.members if x.kind == 'attribute' and x.special == 'stringifier'); gn = f'{sc}_{snake(of.name)}'
                if gn not in impl and of.mixin: gn = f'{snake(of.mixin)}_{snake(of.name)}'
                if gn in impl: pre, c, ret = call(gn, 'this', [], where); emit(cls, idx, 0, (pre, c, ret, of.type))
                elif (cls, of.name) in fields: emit(cls, idx, 0, ([], fields[(cls, of.name)][1], fields[(cls, of.name)][0], of.type))
                else: miss(cls, 'toString()')
            elif not from_library(cls, idx, 0, m): miss(cls, m.name + '()')
            continue
        # attributes
        t = resolve(m.type); ro = m.readonly and 'PutForwards' not in m.ext and 'Replaceable' not in m.ext and 'LegacyLenientSetter' not in m.ext
        members.append((m.name, (1 if ro else 2) | flags | (64 if m.type.name == 'Promise' else 0), 0, 0, cls, 1 if 'Replaceable' in m.ext else 0))
        attr = m.ext.get('Reflect') or m.name.lower(); refl = next((k for k in m.ext if k.startswith('Reflect')), None)
        if m.name.startswith('aria') and m.type.name == 'DOMString' and refl: attr = 'aria-' + m.name[4:].lower()
        # the getter
        gn = fn if fn in impl or mx not in impl else mx; fk = next((k for k in ((cls, m.name), (m.mixin, m.name)) if k in fields), (ALIKE.get(cls) if m.mixin else '', m.name))
        if gn in impl:
            try: pre, c, ret = call(gn, 'this', [], where); emit(cls, idx, 0, (pre, c, ret, m.type))
            except ValueError as e: print(f'{cls}.{m.name}: {e}', file=sys.stderr); sys.exit(1)
        elif fk in fields:
            ft, expr = fields[fk]; emit(cls, idx, 0, ([], expr, ft, m.type))
        elif refl and cls == 'ElementInternals':
            # It has the members of ARIA without the attributes: its element's state keeps them.
            name = atom(attr)
            if t.name in TEXT: emit(cls, idx, 0, ([], f'p.internals_text(this, {name})', '?String', None))
            elif t.name == 'Element': emit(cls, idx, 0, ([], f'p.inner_element(this, {name})', 'dom::NodeId', None))
            else: emit(cls, idx, 0, ([], f'p->inner_array(mut vm, this, {name})', 'jsvm::Value', None))
        elif refl and t.name == 'Element': emit(cls, idx, 0, ([], f'p.named_element(this, {atom(attr)})', 'dom::NodeId', None))
        elif refl and t.name == 'FrozenArray': emit(cls, idx, 0, ([], f'p->linked_array(mut vm, this, {atom(attr)})', 'jsvm::Value', None))
        elif refl and t.name == 'DOMTokenList': emit(cls, idx, 0, ([], f'p->token_list(this, {atom(attr, True)})', 'u32', m.type))
        elif m.type.name in HANDLERS: emit(cls, idx, 0, ([], f'p->event_handler(mut vm, args.this, {lit(m.name[2:])})', 'jsvm::Value', None))
        elif refl and refl != 'ReflectSetter' and t.name in TEXT:
            f = 'reflect_url' if refl == 'ReflectURL' else 'reflect_text_or_null' if t.nullable else 'reflect_text'
            emit(cls, idx, 0, ([], f'p.{f}(this, {atom(attr)})', '?String' if t.nullable else 'String', None))
        elif refl and refl != 'ReflectSetter' and t.name == 'boolean': emit(cls, idx, 0, ([], f'p.reflect_bool(this, {atom(attr)})', 'bool', None))
        elif refl and refl != 'ReflectSetter' and t.name in NUM:
            d = number_default(m)
            if 'ReflectRange' in m.ext:
                lo, hi = re.findall(r'\d+', str(m.ext['ReflectRange'])); emit(cls, idx, 0, ([], f'p.reflect_clamped(this, {atom(attr)}, {d}.0, {lo}.0, {hi}.0)', 'f64', None))
            else: emit(cls, idx, 0, ([], f'p.reflect_number(this, {atom(attr)}, {d if "." in d else d + ".0"}, {"true" if t.name.startswith("unsigned") or "ReflectNonNegative" in m.ext else "false"})', 'f64', None))
        elif not from_library(cls, idx, 0, m): miss(cls, m.name)
        # the setter
        if ro: continue
        where = f'{idx * 2 + 1}'; sf = 'set_' + (fn if 'set_' + fn in impl or 'set_' + mx not in impl else mx); one = [webidl.Argument('value', m.type)]
        if sf in impl:
            try:
                pre, c, ret = call(sf, 'this', one, where)
                if t.name in enums and not t.nullable and any('value_enum' in x for x in pre):
                    pre = [re.sub(r'value_enum\((mut vm, [^"]*), "\w+", ("[^"]*"), \d+\)', rf'value_text(\1, {where})', x) for x in pre]
                    opts = lit('|' + '|'.join(enums[t.name]) + '|'); pre.append(f'if !{opts}.contains("|${{a0}}|") {{'); pre += ['    return jsvm::UNDEFINED', '}']
                emit(cls, idx, 1, (pre, c, '', None))
            except ValueError as e: print(f'set {cls}.{m.name}: {e}', file=sys.stderr); sys.exit(1)
        elif (cls, m.name) in field_sets or (m.mixin, m.name) in field_sets:
            ft, stmt = field_sets[(cls, m.name) if (cls, m.name) in field_sets else (m.mixin, m.name)]
            emit(cls, idx, 1, ([f'let value: {ft} = {convert(ft, None if t.name in enums else m.type, "vm.arg(args, 0)", where, "")}'], stmt, '', None))
        elif 'Replaceable' in m.ext: emit(cls, idx, 1, ([], f'p.replace_property(mut vm, args, {lit(m.name)})', '', None))
        elif 'LegacyLenientSetter' in m.ext: emit(cls, idx, 1, ([], '// Lenient: setting it does nothing.', '', None))
        elif 'PutForwards' in m.ext: emit(cls, idx, 1, ([], f'try p->put_forwards(mut vm, args, {lit(m.name)}, {lit(m.ext["PutForwards"])})', '', None))
        elif m.type.name in HANDLERS: emit(cls, idx, 1, ([], f'p->set_event_handler(vm, args.this, {lit(m.name[2:])}, vm.arg(args, 0))', '', None))
        elif refl and t.name in ('Element', 'FrozenArray'):
            inner = cls == 'ElementInternals'; name = f'let a_name: u32 = {atom(attr, True)}'
            if t.name == 'Element': emit(cls, idx, 1, ([name, f'let a0: dom::NodeId = {convert("dom::NodeId", m.type, "vm.arg(args, 0)", where, "")}'], f'p->{"set_inner_element" if inner else "give_target"}(this, a_name, a0)', '', None))
            else: emit(cls, idx, 1, ([name, f'let a0: ?List<u32> = try p->value_elements_or_null(mut vm, vm.arg(args, 0), {last("Element")}, {where})'], f'p->{"set_inner_elements" if inner else "give_links"}(this, a_name, a0)', '', None))
        elif refl and cls == 'ElementInternals': emit(cls, idx, 1, ([f'let a_name: u32 = {atom(attr, True)}', f'let a0: ?String = try p->value_text_or_null(mut vm, vm.arg(args, 0), {where})'], f'p->set_internals_text(this, a_name, a0)', '', None))
        elif refl and t.name in TEXT:
            if t.nullable: emit(cls, idx, 1, ([f'let a_name: u32 = {atom(attr, True)}', f'let a0: ?String = try p->value_text_or_null(mut vm, vm.arg(args, 0), {where})'], f'p->set_reflect_text_or_null(this, a_name, a0)', '', None))
            else: emit(cls, idx, 1, ([f'let a_name: u32 = {atom(attr, True)}', f'let a0: String = {convert("String", m.type if t.name not in enums else None, "vm.arg(args, 0)", where, "")}'], f'p->set_reflect_text(this, a_name, a0)', '', None))
        elif refl and t.name == 'boolean': emit(cls, idx, 1, ([f'let a_name: u32 = {atom(attr, True)}'], f'p->set_reflect_bool(this, a_name, vm.truthy(vm.arg(args, 0)))', '', None))
        elif refl and t.name == 'double': emit(cls, idx, 1, ([f'let a_name: u32 = {atom(attr, True)}', f'let a0: f64 = {convert("f64", m.type, "vm.arg(args, 0)", where, "")}'], f'p->set_reflect_double(this, a_name, a0, {"true" if "ReflectPositive" in m.ext else "false"})', '', None))
        elif refl and t.name in NUM: emit(cls, idx, 1, ([f'let a_name: u32 = {atom(attr, True)}', f'let a0: f64 = try vm->to_number(mut p, vm.arg(args, 0))'], f'p->set_reflect_number(this, a_name, a0, {number_default(m)}.0, {"true" if t.name.startswith("unsigned") else "false"})', '', None))
        elif not from_library(cls, idx, 1, m): miss(cls, m.name + ' =')

# constructors and the indexed and named accesses, which have no member of their own
ctors, exotic, at_index = {}, {}, {}
for cls in order:
    it = ifs[cls]; sc = snake(cls); cs = [m for m in it.members if m.kind == 'constructor']
    if cs and 'HTMLConstructor' not in cs[0].ext:
        best = max(cs, key=lambda o: len(o.args)); req = min(sum(1 for a in o.args if not a.optional and not a.variadic) for o in cs); fn = 'new_' + sc
        if fn in impl: ctors[cls] = (req, call(fn, '0', best.args, f'{0x7000 + num[cls]}'))
        else: ctors[cls] = (req, None); miss(cls, 'constructor()')
    at_index[cls] = f'{sc}_indexed' if f'{sc}_indexed' in impl else f'{sc}_item'
    ix = at_index[cls] in impl and any(m.special == 'getter' and m.args and m.args[0].type.name.startswith('unsigned') for m in it.members)
    nm = f'{sc}_named' in impl
    if ix or nm: exotic[cls] = (ix, nm, f'set_{sc}_item' in impl, f'set_{sc}_named' in impl, f'delete_{sc}_named' in impl, f'{sc}_names' in impl, f'{sc}_length' in impl)

# ---- writing
HEAD = '// Generated by tools/idl/generate.py from WebIDL. Do not edit.\n\n'
def array(name, ty, items, per=None):
    return f'pub const {name}: [{len(items)}]{ty} = [\n' + ''.join(f'    {x},\n' for x in items) + ']\n\n'
def packed(name, ty, items):
    out = f'pub const {name}: [{len(items)}]{ty} = [\n'; line = '   '
    for x in items:
        s = f' {x},'
        if len(line) + len(s) > 100: out += line + '\n'; line = '   '
        line += s
    return out + line + '\n]\n\n'

first = {}; count = {}
for i, m in enumerate(members): first.setdefault(m[4], i); count[m[4]] = count.get(m[4], 0) + 1
T = HEAD + '// Interfaces are numbered from 1 so that an interface and all that inherit it are a run of numbers.\n\n'
for n in order: T += f'pub const CLASS_{snake(n).upper()}: u32 = {num[n]}\n'
T += f'\npub const CLASS_COUNT: u32 = {len(order)}\n'
T += f'pub const MEMBER_COUNT: u32 = {len(members)}\n'
T += '\n' + array('CLASS_NAMES', 'String', ['""'] + [lit(n) for n in order])
T += packed('CLASS_PARENTS', 'u16', [0] + [num.get(ifs[n].parent, 0) for n in order])
T += packed('CLASS_LASTS', 'u16', [0] + [last(n) for n in order])
T += packed('CLASS_FIRST_MEMBERS', 'u32', [0] + [first.get(n, 0) for n in order])
T += packed('CLASS_MEMBER_COUNTS', 'u16', [0] + [count.get(n, 0) for n in order])
T += '// Arguments a constructor needs; 254: an HTML element constructor, 255: illegal, 253: a namespace object.\n\n'
def ctor_code(n):
    if ifs[n].kind == 'namespace': return 253
    if n in ctors: return ctors[n][0]
    return 254 if any('HTMLConstructor' in m.ext for m in ifs[n].members) else 255
T += packed('CLASS_CONSTRUCTORS', 'u8', [255] + [ctor_code(n) for n in order])
T += '// 1 iterable of values, 2 iterable of pairs, 4 indexed or named properties, 8 a set (its iterator is its `values`),\n// 16 one that Chromium has and doesn\'t name, 32 a map (its iterator is its `entries`).\n\n'
def shape(n):
    s = 4 if any(is_a(n, e) for e in exotic) else 0
    for m in ifs[n].members:
        if m.kind == 'iterable' and m.special != 'async': s |= 1 if len(m.types) == 1 else 2
        if m.kind == 'setlike': s |= 8
        if m.kind == 'maplike': s |= 32
    return s | (16 if n in keep_extra else 0)
T += packed('CLASS_SHAPES', 'u8', [0] + [shape(n) for n in order])
T += '// Where Chromium has them: 1 windows, 2 dedicated workers, 4 shared ones, 8 service workers.\n\n'
def where_named(n): return (1 if n in window_names or n in keep_extra else 0) | (14 if n in keep_extra else workers['scopes'].get(n, 0))
T += packed('CLASS_SCOPES', 'u8', [0] + [where_named(n) for n in order])
lacks = [(n, m, b) for n, l in workers['lacks'].items() if n in num for m, b in l.items()]
T += '// Members that windows have and these workers have not.\n\n'
T += packed('LACKING_CLASSES', 'u16', [num[n] for n, _, _ in lacks]) + array('LACKING_NAMES', 'String', [lit(m) for _, m, _ in lacks]) + packed('LACKING_SCOPES', 'u8', [b for _, _, b in lacks])
def is_optional(m): return m[0] in optional and m[4] in OPTIONAL_CLASSES
def is_known(n, m): return m in num or m in library or any(x[0] == m and x[4] == n for x in members)
secure = [(n, m) for n, l in insecure.items() if n in num for m in l if is_known(n, m)]
secure += [('WorkerNavigator', m) for m in insecure['Navigator'] if is_known('WorkerNavigator', m)]
T += '// What Chromium has on secure pages only; of a window its classes too.\n\n'
T += packed('SECURE_CLASSES', 'u16', [num[n] for n, _ in secure]) + array('SECURE_NAMES', 'String', [lit(m) for _, m in secure])
T += '// Bits: 0-1 method, getter, accessor, constant; 4 static; 8 unforgeable; 16 unscopable; 32 replaceable; 64 a promise; 128 only with an option.\n\n'
T += array('MEMBER_NAMES', 'String', [lit(m[0]) for m in members])
T += packed('MEMBER_FLAGS', 'u8', [m[1] | (32 if m[5] else 0) | (128 if is_optional(m) else 0) for m in members])
T += '// The members with bit 128, and the options they need: 1 `hasTouch`, 2 `isMobile`.\n\n'
found = [i for i, m in enumerate(members) if is_optional(m)]
T += packed('OPTIONAL_MEMBERS', 'u16', found) + packed('OPTIONAL_NEEDS', 'u8', [optional[members[i][0]] for i in found])
T += '// `[LegacyLenientThis]`.\n\n'
lenient = {(c, m.name) for c in ifs for m in ifs[c].members if 'LegacyLenientThis' in m.ext}
T += packed('LENIENT_MEMBERS', 'u16', [i for i, m in enumerate(members) if (m[4], m[0]) in lenient])
T += '// The arguments a method needs, or a constant\'s value.\n\n'
T += packed('MEMBER_VALUES', 'i64', [m[3] for m in members])
T += packed('MEMBER_CLASSES', 'u16', [num[m[4]] for m in members])
T += '// Whether somebody wrote the getter or method (1), the setter (2).\n\n'
wrote = {}
for cls, l in calls.items():
    for m, s, _ in l: wrote[m] = wrote.get(m, 0) | (1 << s)
T += packed('MEMBER_WRITTEN', 'u8', [wrote.get(i, 0) | (3 if members[i][1] & 3 == 3 else 0) for i in range(len(members))])
open(f'{SRC}/idl_tables.kova', 'w').write(T)

def arm(m, setter, body):
    pre, c, ret, idl = body; res = result(ret, idl)
    L = list(pre)
    if res is None: L += [c, 'return jsvm::UNDEFINED']
    elif res == 'r': L += [f'return {c}']
    elif res.startswith('object:'): L += [f'let r: {ret} = {c}', 'if r == 0 {', '    return jsvm::NULL', '}', f'return {res[7:]}']
    elif res.startswith('optional:'): L += [f'let r: {ret} = {c}', 'if r == null {', '    return jsvm::NULL', '}', f'return {res[9:]}']
    else: L += [f'let r: {ret} = {c}', f'return {res}']
    return f'        {m * 2 + setter} => {{\n' + ''.join('            ' + x + '\n' for x in L) + '        }\n'

def write(path, text):
    # The imports that the text turned out to need, before that of js, and `_` for the parameters it never reads.
    need = ('import dom\n' if re.search(r'\bdom::(?!names)', text) else '') + ('import dom::names\n' if re.search(r'(?<!:)\bnames::', text) else '')
    text = text.replace('import jsvm\n', need + 'import jsvm\n', 1)
    def unused(m):
        body = m[3]
        head = re.sub(r'\b(\w+): ', lambda a: a[0] if re.search(rf'\b{a[1]}\b', body) else '_: ', m[2])
        return m[1] + head + body
    text = re.sub(r'(^(?:pub )?fn )([^\n]*)( \{\n.*?^\}\n)', unused, text, flags=re.S | re.M)
    open(path, 'w').write(text.rstrip('\n') + '\n')
for f in glob.glob(f'{SRC}/idl_calls*.kova'): os.remove(f)
D = HEAD + 'import jsvm\n\n'
D += '// Runs the native `id`, counted from the first of the host\'s: two for each member, the getter or method, then the setter.\n'
D += 'pub fn (p: mut Page)->call_member(vm: mut jsvm::Vm, id: u32, args: jsvm::Args) jsvm::Value!jsvm::Thrown {\n'
D += '    match MEMBER_CLASSES[usize(id / 2)] {\n'
with_calls = [n for n in order if n in calls]
for n in with_calls: D += f'        {num[n]} => return try p->call_{snake(n)}(mut vm, id, args)\n'
D += '        _ => return try p->missing_member(mut vm, id)\n    }\n}\n\n'
D += '// Makes the object of `new Interface(…)` and returns its handle.\npub fn (p: mut Page)->call_constructor(vm: mut jsvm::Vm, class: u32, args: jsvm::Args) u32!jsvm::Thrown {\n    match class {\n'
some = False
for n in order:
    if n in ctors and ctors[n][1]:
        pre, c, ret = ctors[n][1]; some = True
        D += f'        {num[n]} => {{\n' + ''.join('            ' + x + '\n' for x in pre) + f'            return {c}\n        }}\n'
D += '        _ => return p->missing_constructor(mut vm, class)\n    }\n}\n'
write(f'{SRC}/idl_calls.kova', D)
# one file for each root interface keeps them readable
roots = {}
for n in with_calls:
    r = n
    while ifs[r].parent and not (ifs[r].parent in ('EventTarget',)): r = ifs[r].parent
    roots.setdefault(r, []).append(n)
for r, ns in roots.items():
    F = ''
    for n in ns:
        uses_this = any('this' in re.findall(r'(?<!\.)\bthis\b', ' '.join(b[0]) + ' ' + b[1]) for _, _, b in calls[n])
        F += f'fn (p: mut Page)->call_{snake(n)}(vm: mut jsvm::Vm, id: u32, args: jsvm::Args) jsvm::Value!jsvm::Thrown {{\n'
        if n in ('Window',) + SCOPES: F += '    try p.check_scope(mut vm, id, args.this)\n'
        if uses_this: F += f'    let this: u32 = try p.receiver(mut vm, id, args.this, {num[n]}, {last(n)})\n'
        elif n not in ('Window',) + SCOPES and ifs[n].kind != 'namespace': F += f'    try p.check_receiver(mut vm, id, args.this, {num[n]}, {last(n)})\n'
        F += '    match id {\n' + ''.join(arm(m, s, b) for m, s, b in calls[n]) + '        _ => return try p->missing_member(mut vm, id)\n    }\n}\n\n'
    write(f'{SRC}/idl_calls_{snake(r)}.kova', HEAD + 'import jsvm\n\n' + F)

# indexed and named properties
X = HEAD + 'import jsvm\n\n'
X += '// `object[index]` and `object[name]` of the classes that answer for them; null leaves it to the object itself.\n'
X += 'pub fn (p: mut Page)->exotic_item(vm: mut jsvm::Vm, class: u32, this: u32, index: u32) ?jsvm::Value!jsvm::Thrown {\n    match class {\n'
def takers(cls, slot):
    """The classes of one that ask it for `slot`, without those that a class between answers for."""
    out = []
    for d in order:
        if not is_a(d, cls): continue
        at = d
        while at != cls and not (at in exotic and exotic[at][slot]): at = ifs[at].parent
        if at == cls: out.append(str(num[d]))
    return ', '.join(out)
def ccall(fn, given):
    ps, ret, thr, mu = impl[fn]; a = []
    for n, mode, t in ps: a.append(('mut vm' if mode == 'mut' else 'vm') if t == 'jsvm::Vm' else given.get(n) or given['*'])
    return f'{"try " if thr else ""}p{"->" if mu else "."}{fn}({", ".join(a)})', ret
def xarm(cls, fn, given, slot):
    c, ret = ccall(fn, given); idl = None
    for m in ifs[cls].members:
        if m.special == 'getter' and m.args: idl = m.type; break
    L = []
    if ret in ('?jsvm::Value', 'jsvm::Value'): L = [f'return {c}']
    elif ret in ('NodeId', 'dom::NodeId'): L = [f'let r: {ret} = {c}', 'if r == 0 {', '    return null', '}', 'return p->wrap_node(mut vm, r)']
    elif ret == '?String': L = [f'let r: ?String = {c}', 'if r == null {', '    return null', '}', 'return vm->string(r)']
    elif ret == 'String': L = [f'let r: String = {c}', 'return vm->string(r)']
    elif ret == '?f64': L = [f'let r: ?f64 = {c}', 'if r == null {', '    return null', '}', 'return jsvm::Value.number(r)']
    else: raise SystemExit(f'{fn}: result {ret} of an indexed or named access')
    return ''.join(f'        {k} => {{\n' + ''.join('            ' + x + '\n' for x in L) + '        }\n' for k in [takers(cls, slot)])
for n, e in exotic.items():
    if e[0]: X += xarm(n, at_index[n], {'this': 'this', '*': 'index'}, 0)
X += '        _ => return null\n    }\n}\n\n// What a class answers for, as bits (`HAS_ITEMS` …).\nfn exotic_traits(class: u32) u8 {\n    match class {\n'
traits = {}
for n in order:
    bits = 0
    for slot, bit in ((0, 1), (2, 2), (1, 4), (3, 8), (4, 16)):
        if any(slot < len(e) and e[slot] and is_a(n, d) for d, e in exotic.items()): bits |= bit
    at = n
    # Chromium shows the names of the lists of controls and options, and says those of a form to nobody.
    while at and n not in ('HTMLFormControlsCollection', 'HTMLOptionsCollection'):
        if 'LegacyUnenumerableNamedProperties' in ifs[at].ext: bits |= 32
        at = ifs[at].parent
    if n == 'HTMLFormElement': bits |= 64
    if bits & 31: traits.setdefault(bits, []).append(num[n])
for bits, those in sorted(traits.items()): X += f'        {", ".join(map(str, those))} => return {bits}\n'
X += '        _ => return 0\n    }\n}\n\npub fn (p: mut Page)->exotic_named(vm: mut jsvm::Vm, class: u32, this: u32, name: String) ?jsvm::Value!jsvm::Thrown {\n    match class {\n'
for n, e in exotic.items():
    if e[1]: X += xarm(n, f'{snake(n)}_named', {'this': 'this', '*': 'name'}, 1)
X += '        _ => return null\n    }\n}\n\n'
X += '// Whether the class took the assignment.\npub fn (p: mut Page)->set_exotic_property(vm: mut jsvm::Vm, class: u32, this: u32, index: ?u32, name: String, value: jsvm::Value) bool!jsvm::Thrown {\n    match class {\n'
for n, e in exotic.items():
    if e[2] or e[3]:
        X += f'        {", ".join(str(num[d]) for d in order if is_a(d, n))} => {{\n'
        if e[2]: X += '            if index != null {\n                ' + ccall(f'set_{snake(n)}_item', {'this': 'this', 'index': 'index', '*': 'value'})[0] + '\n                return true\n            }\n'
        if e[3]:
            c, ret = ccall(f'set_{snake(n)}_named', {'this': 'this', 'name': 'name', '*': 'value'})
            X += f'            return {c}\n' if ret == 'bool' else f'            {c}\n            return true\n'
        else: X += '            return false\n'
        X += '        }\n'
X += '        _ => return false\n    }\n}\n\npub fn (p: mut Page)->delete_exotic_property(vm: mut jsvm::Vm, class: u32, this: u32, name: String) ?bool!jsvm::Thrown {\n    match class {\n'
for n, e in exotic.items():
    if e[4]: X += f'        {takers(n, 4)} => return {ccall(f"delete_{snake(n)}_named", {"this": "this", "*": "name"})[0]}\n'
X += '        _ => return null\n    }\n}\n\n// How many indexed properties there are, and the names after them.\npub fn (p: mut Page)->exotic_length(vm: mut jsvm::Vm, class: u32, this: u32) u32!jsvm::Thrown {\n    match class {\n'
for n, e in exotic.items():
    if e[0] and e[6]: X += f'        {takers(n, 0)} => return {ccall(f"{snake(n)}_length", {"this": "this", "*": "0"})[0]}\n'
X += '        _ => return 0\n    }\n}\n\npub fn (p: mut Page)->exotic_names(class: u32, this: u32) List<String> {\n    match class {\n'
for n, e in exotic.items():
    if e[5]: X += f'        {takers(n, 5)} => return {ccall(f"{snake(n)}_names", {"this": "this", "*": "0"})[0]}\n'
X += '        _ => return List<String>.new()\n    }\n}\n'

# the object of a handle, and what to forget when an object died
snakes = {snake(n): n for n in order}
def by_class(prefix):
    owners = {}
    for n in order:
        a = n
        while a and f'{prefix}_{snake(a)}' not in impl: a = ifs[a].parent
        if a: owners.setdefault(a, []).append(num[n])
    return owners
def runs(ns):
    out = []; ns = sorted(ns)
    for n in ns:
        if out and out[-1][1] == n - 1: out[-1][1] = n
        else: out.append([n, n])
    return ', '.join(f'{a}..={b}' if b > a else f'{a}' for a, b in out)
X += '\n// The JavaScript object of a handle of `class`, whatever kind it is.\npub fn (p: mut Page)->object_value(vm: mut jsvm::Vm, class: u32, handle: u32) jsvm::Value {\n    match class {\n'
for n, ns in by_class('wrap').items(): X += f'        {runs(ns)} => return p->wrap_{snake(n)}(mut vm, handle)\n'
X += '        _ => return jsvm::NULL\n    }\n}\n\n// The object of a handle was collected: its state goes.\npub fn (p: mut Page)->free_object(class: u32, handle: u32) {\n    match class {\n'
for n, ns in by_class('free').items(): X += f'        {runs(ns)} => p->free_{snake(n)}(handle)\n'
X += '        _ => {}\n    }\n}\n'
write(f'{SRC}/idl_exotic.kova', X)

# the class of an element by its name, as Chromium answers (idl/elements.json)
elements = json.load(open(f'{WEB}/idl/elements.json'))
K = HEAD + 'import dom::names\n\n// Names of elements for `match`, which takes constants of its own module only.\n\n'
tags = {}
def tag(t):
    n = 'TAG_' + (re.sub(r'(?<=[a-z])(?=[A-Z])', '_', t).upper().replace('-', '_') if t != 'image' else 'SVG_IMAGE'); tags[n] = ATOMS[t]; return n
for t in list(elements['html']) + list(elements['svg']):
    if t in ATOMS: tag(t)
K += ''.join(f'pub const {n}: u32 = {a}\n\n' for n, a in sorted(tags.items()))
for space, other in (('html', 0), ('svg', num['SVGElement'])):
    by = {}
    for t, c in elements[space].items():
        if t in ATOMS and c in num: by.setdefault(num[c], []).append(tag(t))
    K += f'// The class of an {space.upper()} element with this local name' + (', 0 for one HTML doesn\'t know' if not other else '') + f'.\npub fn {space}_element_class(name: u32) u32 {{\n    match name {{\n'
    for c, ns in sorted(by.items()): K += '        ' + ',\n        '.join(ns) + f' => return {c}\n'
    K += f'        _ => return {other}\n    }}\n}}\n\n'
open(f'{SRC}/idl_elements.kova', 'w').write(K.rstrip('\n') + '\n')

# what is written in JavaScript: the text of the files, and the globals that load them
lib_files = sorted(os.path.basename(f) for f in glob.glob(f'{WEB}/lib/*.js'))
lib_missing = {}
L = HEAD + '// The files of lib/ and the globals whose first use runs them.\n\n'
L += array('LIBRARY_NAMES', 'String', [lit(f) for f in lib_files])
globs = [(n, lib_files.index(f)) for n, f in sorted(library.items()) if f in lib_files]
L += array('LIBRARY_GLOBALS', 'String', [lit(n) for n, _ in globs]) + packed('LIBRARY_GLOBAL_FILES', 'u8', [i for _, i in globs]) + packed('LIBRARY_GLOBAL_SCOPES', 'u8', [where_named(n) for n, _ in globs])
for i, f in enumerate(lib_files):
    t = open(f'{WEB}/lib/{f}').read().rstrip('\n'); h = '#'
    while '\"\"\"' + h in t: h += '#'
    L += f'pub const LIBRARY_{snake(f[:-3]).upper()}: String = r{h}\"\"\"\n{t}\n\"\"\"{h}\n\n'
L += 'pub fn library_text(file: usize) String {\n    match file {\n' + ''.join(f'        {i} => return LIBRARY_{snake(f[:-3]).upper()}\n' for i, f in enumerate(lib_files)) + '        _ => return ""\n    }\n}\n'
open(f'{SRC}/idl_library.kova', 'w').write(L)
for n, f in sorted(library.items()):
    t = open(f'{WEB}/lib/{f}').read() if f in lib_files else ''
    c = chrome['classes'].get(n) or {'proto': {}, 'statics': {}}
    gone = [m for m in list(c['proto']) + list(c['statics']) if re.match(r'^[A-Za-z]\w*$', m) and m not in ('constructor', 'length', 'name', 'prototype') and not re.search(rf'\b{m}\b', t)]
    if not re.search(rf'\b{n}\b', t): gone = ['all of it']
    if gone: lib_missing[n] = gone


# dictionaries: those the behaviour names or reads itself (`try p->read_scroll_to_options(mut vm, v, where)`), and what they hold
called = {m for f in sorted(glob.glob(f'{SRC}/*.kova')) if not os.path.basename(f).startswith('idl_') for m in re.findall(r'p->read_(\w+)\(', open(f).read())}
used_dicts |= {d for d in dicts if snake(d) in called}
def all_members(d):
    out = []
    while d:
        if d not in dicts: break
        for m in dicts[d].members: m.owner = d
        out = sorted(dicts[d].members, key=lambda m: m.name) + out; d = dicts[d].parent
    seen = {}; [seen.__setitem__(m.name, m) for m in out]; return list(seen.values())
def field_type(a):
    t = resolve(a.type); req = not a.optional or a.default is not None
    if t.name in NUM: b = NUM[t.name]
    elif t.name in TEXT or t.name in enums: b = 'String'
    elif t.name == 'boolean': b = 'bool'
    elif t.name in num and is_a(t.name, 'Node'): return 'dom::NodeId'
    elif t.name == 'EventTarget': return 'Target'
    elif t.name == 'sequence' and resolve(t.args[0]).name in num and not is_a(resolve(t.args[0]).name, 'Node'): return 'List<u32>'
    elif t.name in num and t.name not in ('Window', 'FormData'): return 'u32'
    else: return 'jsvm::Value'
    return b if req and not (t.nullable or a.default == 'null') else '?' + b
Y = HEAD + 'import jsvm\n\n'
field_names = []
def field_place(m):
    n = (m.owner, m.name)
    if n not in field_names: field_names.append(n)
    return f'(where & 0xFFFFF) | {(field_names.index(n) + 1) << 20}'
for f in impl.values():
    for _, _, t in f[0]:
        if t.lstrip('?') in dict_of: used_dicts.add(dict_of[t.lstrip('?')])
# Those that code reads by hand: `in_field(where, "ImageDataSettings", "colorSpace")`.
for f in sorted(glob.glob(f'{SRC}/*.kova')):
    if os.path.basename(f).startswith('idl_') or f.endswith('.test.kova'): continue
    for n in re.findall(r'\bin_field\(\s*\w+,\s*"(\w+)",\s*"(\w+)"', open(f).read()):
        if n not in field_names: field_names.append(n)
for d in sorted(used_dicts):
    ms = all_members(d); Y += f'pub struct {type_name(d)} {{\n' + ''.join(f'    pub {snake(m.name) + ("_" if snake(m.name) in ("type_", "error", "in", "as", "match", "test", "lock", "own", "for", "if", "import", "return", "hold", "let", "var", "yield") else "")}: {field_type(m)},\n' for m in ms) + '}\n\n'
    Y += f'pub fn (p: mut Page)->read_{snake(d)}(vm: mut jsvm::Vm, from: jsvm::Value, where: u32) {type_name(d)}!jsvm::Thrown {{\n'
    whole = 'whole_' if any(not m.optional for m in ms) else ''
    Y += f'    try p->check_{whole}dictionary(mut vm, from, {lit(d)}, where)\n'
    names_ = []
    for i, m in enumerate(ms):
        ft = field_type(m); Y += f'    let v{i}: jsvm::Value = try p->dictionary_member(mut vm, from, {lit(m.name)})\n'
        fn_ = snake(m.name) + ('_' if snake(m.name) in ('error', 'in', 'as', 'match', 'test', 'lock', 'own', 'for', 'if', 'import', 'return', 'hold', 'let', 'var', 'yield') else ''); 
        # Values that came as they are have a place too: `in_field(where, owner, name)`.
        field_place(m)
        if ft == 'jsvm::Value':
            if not m.optional: Y += f'    if v{i}.is_undefined() {{\n        return p->missing_in_dictionary(mut vm, {field_place(m)})\n    }}\n'
            made = convert(ft, m.type, f'v{i}', field_place(m), '') if resolve(m.type).name == 'Window' else f'v{i}'
            if made != f'v{i}': Y += f'    let m{i}: jsvm::Value = {made}\n'
            names_.append((fn_, f'v{i}' if made == f'v{i}' else f'm{i}')); continue
        dv = default_value(ft, m.default); dv = dv if dv is not None else ZERO.get(ft, '0')
        if not m.optional: Y += f'    if v{i}.is_undefined() {{\n        return p->missing_in_dictionary(mut vm, {field_place(m)})\n    }}\n    let m{i}: {ft} = {convert(ft, m.type, f"v{i}", field_place(m), "")}\n'
        else: Y += f'    let m{i}: {ft}\n' + f'    if v{i}.is_undefined(){" || v" + str(i) + ".is_null()" if resolve(m.type).nullable and (ft.startswith("?") or ft in ("dom::NodeId", "u32", "Target")) else ""} {{\n        m{i} = {dv}\n    }} else {{\n        m{i} = {convert(ft, m.type, f"v{i}", field_place(m), "")}\n    }}\n'
        plain = ft.lstrip('?') in ('bool', 'i32', 'u32', 'i64', 'u64', 'f64', 'dom::NodeId', 'Target')
        names_.append((fn_, f'm{i}' if plain else f'own m{i}'))
    Y += f'    return {type_name(d)}{{\n' + ''.join(f'        {a}: {b},\n' for a, b in names_) + '    }\n}\n\n'
Y += '// Where a value was read from, for errors: a dictionary and its member.\n\n' + array('FIELD_OWNERS', 'String', ['""'] + [lit(a) for a, _ in field_names]) + array('FIELD_NAMES', 'String', ['""'] + [lit(b) for _, b in field_names])
write(f'{SRC}/idl_types.kova', Y)

# getters the behaviour finds itself
written = sum(1 for i, m in enumerate(members) if m[1] & 3 != 3 and wrote.get(i, 0) & 1); total = sum(1 for m in members if m[1] & 3 != 3)
M = f'# What Chromium 145 has and `web` has not\n\nGenerated by `tools/idl/generate.py`. {written} of {total} members of {len(order)} interfaces are there.\n\n'
for n in order:
    if n in missing: M += f'- **{n}**: ' + ', '.join(missing[n]) + '\n'
if lib_missing: M += '\nWritten in JavaScript, without:\n\n' + ''.join(f'- **{n}**: ' + ', '.join(g) + '\n' for n, g in lib_missing.items())
open(f'{WEB}/idl/MISSING.md', 'w').write(M)
print(f'{len(order)} interfaces, {written}/{total} members written, {len(ctors)} constructors ({sum(1 for c in ctors.values() if c[1])} written), {len(exotic)} indexed or named')
