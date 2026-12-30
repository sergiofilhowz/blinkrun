#!/usr/bin/env python3
"""Writes `lib/webgl_tables.js`: the constants, methods, limits and extensions of WebGL 1 and 2, as the Chromium of
`tools/oracle` has them, with the arguments that the interfaces in `.suites/wpt/interfaces` give the methods."""
import json, os, re, subprocess, sys, textwrap

WEB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(WEB))
sys.path.insert(0, f'{ROOT}/tools/idl')
import webidl

ASK = r'''(() => {
const show = (v) => v === null || typeof v !== 'object' ? v : ArrayBuffer.isView(v) ? { [v.constructor.name]: [...v] } : v
return ['webgl', 'webgl2'].map((kind) => {
  const open = (attributes) => document.createElement('canvas').getContext(kind, attributes)
  const gl = open(), Class = gl.constructor, out = { constants: {}, params: {}, extensions: {}, attributes: {}, precision: {} }
  for (const k in Class) if (typeof Class[k] === 'number') out.constants[k] = Class[k]
  out.methods = Object.getOwnPropertyNames(Class.prototype).filter((k) => typeof Object.getOwnPropertyDescriptor(Class.prototype, k).value === 'function' && k !== 'constructor')
  const params = (gl, constants) => { const found = {}; for (const k in constants) { const v = gl.getParameter(constants[k]); if (gl.getError() === 0) found[constants[k]] = show(v) } return found }
  out.params = params(gl, out.constants)
  for (const [name, attributes] of Object.entries({ alpha: { alpha: false }, depth: { depth: false }, stencil: { stencil: true }, antialias: { antialias: false } })) {
    const other = params(open(attributes), out.constants)
    out.attributes[name] = Object.fromEntries(Object.entries(other).filter(([k, v]) => JSON.stringify(v) !== JSON.stringify(out.params[k])))
  }
  for (const shader of ['VERTEX_SHADER', 'FRAGMENT_SHADER']) for (const kind of ['LOW_FLOAT', 'MEDIUM_FLOAT', 'HIGH_FLOAT', 'LOW_INT', 'MEDIUM_INT', 'HIGH_INT']) {
    const f = gl.getShaderPrecisionFormat(gl[shader], gl[kind]); out.precision[gl[kind]] = [f.rangeMin, f.rangeMax, f.precision]
  }
  for (const name of gl.getSupportedExtensions()) {
    const fresh = open(), e = fresh.getExtension(name), like = Object.getPrototypeOf(e), constants = {}, methods = []
    for (const k of Object.getOwnPropertyNames(like)) typeof like[k] === 'number' ? (constants[k] = like[k]) : typeof like[k] === 'function' && methods.push(k)
    const formats = params(fresh, { formats: 34467 })
    out.extensions[name] = { tag: e[Symbol.toStringTag], constants, methods, params: params(fresh, constants), formats: Object.values(formats[34467])[0] }
  }
  return out
})
})()'''

job = {'html': '<!doctype html><p>x', 'eval': ASK}
done = subprocess.run([f'{ROOT}/tools/oracle/oracle.sh'], input=json.dumps(job) + '\n', capture_output=True, text=True,
                      env={**os.environ, 'ORACLE_DIR': WEB})
answer = json.loads(done.stdout.splitlines()[0])
if answer.get('eval') is None:
    sys.exit(f'{answer["errors"]}')
old, new = answer['eval']

ifs, *_ = webidl.load([f'{ROOT}/.suites/wpt/interfaces/webgl1.idl', f'{ROOT}/.suites/wpt/interfaces/webgl2.idl'])
CODES = {'GLenum': 'u', 'GLuint': 'u', 'GLbitfield': 'u', 'GLint': 'i', 'GLsizei': 'i', 'GLfloat': 'f', 'GLclampf': 'f', 'GLboolean': 'b',
         'GLintptr': 'l', 'GLsizeiptr': 'l', 'GLint64': 'l', 'GLuint64': 'l', 'DOMString': 's', 'unsigned long': 'u'}


def code(t):
    name = str(t.name)
    if name in CODES:
        return CODES[name]
    return f'{name[5:]}{"?" if t.nullable else ""}' if name.startswith('WebGL') else '*'


def signatures(interface):
    """The arguments of each method: what all its variants agree on, `*` where they differ, `~` before what may be left out."""
    ways = {}
    for m in ifs[interface].members:
        if m.kind == 'operation' and m.name:
            ways.setdefault(m.name, []).append(m.args)
    out = {}
    for name, variants in ways.items():
        least = min(sum(1 for a in args if not a.optional) for args in variants)
        most = max(len(args) for args in variants)
        words = []
        for i in range(most):
            codes = {code(args[i].type) for args in variants if i < len(args)}
            words.append(('' if i < least else '~') + (codes.pop() if len(codes) == 1 else '*'))
        out[name] = words
    return out


first, second = signatures('WebGLRenderingContext'), signatures('WebGL2RenderingContext')


def lines(words, between=' '):
    return '\n'.join(textwrap.wrap(between.join(words), 126, break_long_words=False, break_on_hyphens=False))


def methods(names, known):
    return lines([','.join([n, *known.get(n, [])]) for n in names])


same = lambda a, b: {k: v for k, v in b.items() if a.get(k, 0) != v or k not in a}
flat = lambda v: json.dumps(v, separators=(',', ':'))
extensions = []
for name in sorted({**old['extensions'], **new['extensions']}):
    e = old['extensions'].get(name) or new['extensions'][name]
    where = (name in old['extensions']) + 2 * (name in new['extensions'])
    extensions.append(f'{name} {where} {e["tag"]} ' + ' '.join([*(f'{k}={v}' for k, v in e['constants'].items()), *(f'{m}()' for m in e['methods'])]))
params = {}
for table in (old, new):
    for e in table['extensions'].values():
        params.update(e['params'])

js = f'''// Made by tools/webgl.py from Chromium {answer.get("version", "145")}: change that instead.

// NAME=value: those of both versions, and those that WebGL 2 has beside them.
const constants = `
{lines(f'{k}={v}' for k, v in old['constants'].items())}
`;
const constants2 = `
{lines(f'{k}={v}' for k, v in same(old['constants'], new['constants']).items())}
`;

// name,argument,argument: u and i are whole numbers, f any number, b a boolean, l a length, s a text, a word an object of the
// class WebGL…, * what the method looks at itself; ~ before those that may be missing.
const methods = `
{methods(old['methods'], first)}
`;
const methods2 = `
{methods(new['methods'], second)}
`;

// What `getParameter` answers in a new context.
const parameters = {flat(old['params'])};
const parameters2 = {flat(same(old['params'], new['params']))};

// What changes with an attribute of the context, for `alpha: false`, `depth: false`, `stencil: true` and `antialias: false`.
const attributes = {flat(old['attributes'])};
const attributes2 = {flat(new['attributes'])};

// By the kind of precision: the range and the bits.
const precision = {flat(old['precision'])};

// Name, in which versions (1, 2, or 3 for both), tag, constants, methods.
const extensions = `
{chr(10).join(extensions)}
`;
const extensionParameters = {flat(params)};
const names = (text) => new Map(text.trim().split(/\\s+/).map((pair) => {{ const at = pair.indexOf("="); return [pair.slice(0, at), +pair.slice(at + 1)]; }}));

return {{ constants, constants2, methods, methods2, parameters, parameters2, attributes, attributes2, precision, extensions, extensionParameters, names }};
'''
open(f'{WEB}/lib/webgl_tables.js', 'w').write(js)
print(len(js), 'bytes;', [n for n in new['methods'] if n not in second], [n for n in old['methods'] if n not in first])
