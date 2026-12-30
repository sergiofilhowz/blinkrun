// Random programs for the engine: node programs.js <seed> <count> [module] prints a script, or a
// module, that runs `count` of them. What it prints with another engine must be what it prints with ours, and none may be
// refused by the verifier of bytecode (src/syntax/verify.kova). See tools/fuzz.py.
//
// They are made of what is hard to compile rather than of what is common: jumps out of `finally`,
// iterators that are closed, generators that stop anywhere, patterns with defaults, `switch` with
// declarations, classes, `using`, sloppy code with `with` and `eval`. All loops end, functions only
// call those that come later, and names are never declared twice.
'use strict'

const module = process.argv[4] === 'module'
let state = 1
function random() {
  state = (state + 0x6d2b79f5) | 0
  let t = Math.imul(state ^ (state >>> 15), 1 | state)
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296
}
const below = (n) => Math.floor(random() * n)
const chance = (p) => random() < p
const pick = (list) => list[below(list.length)]

let names = 0
const fresh = (p) => p + ++names

// What the code at a place may do: `vars` that can be read, `labels` to break from and continue,
// the kind of the function, and how deep it is.
class Place {
  constructor(from, more) {
    Object.assign(this, from, more)
    this.vars = [...this.vars]
  }
  in(more = {}) {
    return new Place(this, { depth: this.depth + 1, ...more })
  }
}

// Which expression, by weight. Those that are deep are simple.
function expression(p, d = 0) {
  if (d > 3 || chance(0.25)) return simple(p)
  const e = (k = d + 1) => expression(p, k)
  switch (below(30)) {
    case 0: case 1: return `(${e()} ${pick(['+', '-', '*', '%', '&', '|', '^', '<<', '>>', '>>>'])} ${e()})`
    case 2: case 3: return `(${e()} ${pick(['<', '<=', '>', '>=', '==', '!=', '===', '!=='])} ${e()})`
    case 4: return `(${e()} ${pick(['&&', '||', '??'])} (${e()}))`
    case 5: return `(${e()} ? ${e()} : ${e()})`
    case 6: return `[${elements(p, d)}]`
    case 7: return `{${properties(p, d)}}`.replace(/^/, '(') + ')'
    case 8: return `L(${e()})`
    case 9: return assignment(p, d)
    case 10: return `(${pick(['typeof', '!', '-', '~', '+', 'void'])} ${e()})`
    case 11: return p.yields ? `(yield ${e()})` : simple(p)
    case 12: return p.yields ? `(yield* ${iterable(p, d)})` : simple(p)
    case 13: return p.awaits ? `(await ${e()})` : simple(p)
    case 14: return call(p, d)
    case 15: return `(${e()})?.${pick(['a', 'b', 'length'])}`
    case 16: return `(${functionText(p, chance(0.6) ? 'arrow' : 'plain')})(${elements(p, d)})`
    case 17: return `\`${pick(['x', ''])}\${${e()}}y\``
    case 18: return `T\`a\${${e()}}b\${${e()}}\``
    case 19: return `(${e()}, ${e()})`
    case 20: return `Math.max(${elements(p, d)})`
    case 21: return `new C(${elements(p, d)}).v`
    case 22: return `(${pick(["'a'", '0', "'length'"])} in ${pick(['[1]', '({a: 1})'])})`
    case 23: return p.returns && p.depth < 5 ? `(${classText(p)}).name` : simple(p)
    case 24: return `[...${iterable(p, d)}]`
    case 25: return `eval(${JSON.stringify(simple(p))})`
    case 26: return `(${functionText(p, 'plain')}).call(${elements(p, d)})`
    default: return simple(p)
  }
}

function simple(p) {
  if (p.vars.length && chance(0.65)) return pick(p.vars)
  return pick(['0', '1', '2', '-1', '3.5', "'s'", "''", 'null', 'undefined', 'true', 'false', '[1, 2, 3]', '({a: 1, b: [2]})', 'NaN', '1e9'])
}

function elements(p, d) {
  const out = []
  for (let n = below(4); n > 0; n--) out.push(chance(0.2) ? `...${iterable(p, d)}` : expression(p, d + 1))
  return out.join(', ')
}

function properties(p, d) {
  const out = []
  // V8 puts the accessors behind a spread last, which the standard doesn't.
  const other = chance(0.5) ? () => `...${expression(p, d + 1)}` : () => `get g() { return ${below(3)} }`
  for (let n = below(4); n > 0; n--) {
    const v = expression(p, d + 1)
    out.push(pick([`a: ${v}`, `b: ${v}`, `[${expression(p, d + 2)}]: ${v}`, other(), `m() { return super.toString === undefined }`, `c: ${v}`]))
  }
  return out.join(', ')
}

function iterable(p, d) {
  return pick(['[1, 2, 3]', '[]', "'xyz'", `I(${below(4)})`, `I(3, ${below(3)})`, 'new Set([1, 2])', '[[1, 2], [3]]', '[{a: 1}, {b: 2}]', `G(${below(3)})`, d < 2 ? `[${expression(p, 3)}, ${expression(p, 3)}]` : '[0]'])
}

// V8 lets those of `using` be assigned to, which the standard doesn't.
const places = (p) => p.vars.filter((v) => v[0] !== 'u')

function assignment(p, d) {
  if (!places(p).length) return simple(p)
  const v = pick(places(p))
  const e = expression(p, d + 1)
  return pick([`(${v} = ${e})`, `(${v} ${pick(['+=', '-=', '&&=', '||=', '??='])} ${e})`, `(${v}${pick(['++', '--'])})`, `(${pattern(p, 0, false)} = ${chance(0.7) ? iterable(p, d) : e})`.replace(/^\(\{(.*)$/s, '({$1')])
}

function call(p, d) {
  const later = p.functions.filter((f) => f.index > p.index)
  if (!later.length || chance(0.4)) return `(${expression(p, d + 1)})`
  const f = pick(later)
  const text = `${f.name}(${elements(p, d)})`
  if (f.kind === 'generator') return chance(0.5) ? `[...K(${text})]` : `${text}.next()`
  if (f.kind === 'async' || f.kind === 'async generator') return p.awaits && f.kind === 'async' ? `(await ${text})` : `W(${text})`
  return text
}

// A pattern of new names (`declares`) or of places that are there. New ones can be read behind it.
function pattern(p, d, declares, made = []) {
  const target = () => {
    if (d < 2 && chance(0.2)) return pattern(p, d + 1, declares, made)
    if (declares) {
      const v = fresh('v')
      made.push(v)
      return v
    }
    return places(p).length && chance(0.8) ? pick(places(p)) : pick(['O.a', 'O[1]'])
  }
  const value = () => (chance(0.35) ? ` = ${expression(p, 2)}` : '')
  const out = []
  const n = below(4)
  if (chance(0.55)) {
    for (let i = 0; i < n; i++) out.push(chance(0.15) ? '' : target() + value())
    if (chance(0.3)) out.push(`...${target()}`)
    return `[${out.join(', ')}]`
  }
  for (let i = 0; i < n; i++) out.push(`${pick(['a', 'b', 'length', '0', `[${expression(p, 3)}]`])}: ${target()}${value()}`)
  if (chance(0.3)) out.push(`...${declares ? (made.push(fresh('v')), made[made.length - 1]) : 'O.rest'}`)
  return `{${out.join(', ')}}`
}

function statements(p, n) {
  const out = []
  for (; n > 0; n--) {
    const known = p.vars.length
    const text = statement(p)
    // Most of what goes wrong goes wrong here, or little would run.
    if (p.vars.length === known && chance(0.45)) out.push(`try {\n${text}\n} catch (${fresh('e')}) { L(e${names}); }`)
    else out.push(text)
  }
  return out.join('\n')
}

function block(p, more) {
  return `{\n${statements(p.in(more), 1 + below(4))}\n}`
}

function declare(p) {
  const kind = pick(['let', 'const', 'var', 'let'])
  if (chance(0.4)) {
    const made = []
    const text = pattern(p, 0, true, made)
    p.vars.push(...made)
    return `${kind} ${text} = ${chance(0.8) ? iterable(p, 1) : expression(p, 1)};`
  }
  const v = fresh('v')
  const value = expression(p, 0)
  p.vars.push(v)
  return `${kind} ${v} = ${value};`
}

// A loop, with its label when something in it may need one.
function loop(p) {
  const label = chance(0.5) ? fresh('l') : ''
  const inner = { loops: p.loops + 1, breaks: p.breaks + 1, labels: label ? [...p.labels, { name: label, loops: true }] : p.labels }
  const head = label ? `${label}: ` : ''
  const i = fresh('i')
  const q = p.in()
  switch (below(p.asyncIterates ? 9 : 8)) {
    case 0: case 1:
      q.vars.push(i)
      return `${head}for (let ${i} = 0; ${i} < ${1 + below(4)}; ${i}++) ${block(q, inner)}`
    case 2: return `var ${i} = 0; ${head}while (${i}++ < ${1 + below(3)}) ${block(q, inner)}`
    case 3: return `var ${i} = 0; ${head}do ${block(q, inner)} while (${i}++ < ${below(3)}${chance(0.3) ? ` && ${expression(p, 2)}` : ''});`
    case 4: case 5: {
      const kind = pick(['let', 'const', 'var', ''])
      const made = []
      const target = kind && chance(0.5) ? pattern(q, 0, true, made) : kind ? (made.push(i), i) : chance(0.5) || !p.vars.length ? 'O.of' : pattern(p, 0, false)
      const source = iterable(p, 1)
      q.vars.push(...made)
      return `${head}for (${kind} ${target} of ${source}) ${block(q, inner)}`
    }
    case 6: {
      q.vars.push(i)
      return `${head}for (${pick(['let', 'const', 'var'])} ${i} in ${pick(['{a: 1, b: 2}', '[4, 5]', "'ab'", 'null', expression(p, 2)])}) ${block(q, inner)}`
    }
    case 7: {
      const j = fresh('i')
      q.vars.push(i, j)
      return `${head}for (let ${i} = 0, ${j} = () => ${i}; ${i} < 3; ${i}++) ${block(q, inner)}`
    }
    default: {
      q.vars.push(i)
      return `${head}for await (const ${i} of ${pick(['[1, W(2), 3]', 'A(2)', 'I(2)'])}) ${block(q, inner)}`
    }
  }
}

// A way out of what is around.
function jump(p) {
  const ways = []
  if (p.breaks) ways.push('break;')
  if (p.loops) ways.push('continue;')
  for (const l of p.labels) {
    ways.push(`break ${l.name};`)
    if (l.loops) ways.push(`continue ${l.name};`)
  }
  if (p.returns) ways.push(`return ${expression(p, 2)};`)
  ways.push(`throw ${expression(p, 2)};`)
  const way = pick(ways)
  return chance(0.7) ? `if (${expression(p, 2)}) ${way}` : `if (R()) ${way}`
}

function statement(p) {
  if (p.depth > 5) return `L(${simple(p)});`
  switch (below(24)) {
    case 0: case 1: case 2: return declare(p)
    case 3: case 4: case 5: return loop(p)
    case 6: case 7: case 8: return jump(p)
    case 9: return `if (${expression(p)}) ${block(p)}${chance(0.5) ? ` else ${block(p)}` : ''}`
    case 10: case 11: case 12: {
      const e = fresh('e')
      const q = p.in()
      const made = [e]
      const target = chance(0.7) ? `(${e})` : chance(0.5) ? '' : `(${(made.pop(), pattern(p, 1, true, made))})`
      if (target) q.vars.push(...made)
      const caught = chance(0.6) ? ` catch ${target} ${block(q)}` : ''
      return `try ${block(p)}${caught}${!caught || chance(0.5) ? ` finally ${block(p)}` : ''}`
    }
    case 13: case 14: {
      const q = p.in({ breaks: p.breaks + 1 })
      const out = []
      const n = 1 + below(5)
      const other = chance(0.6) ? below(n) : -1
      const texts = chance(0.4)
      for (let i = 0; i < n; i++) {
        const value = chance(0.8) ? (texts ? JSON.stringify('abcdefg'[i]) : i) : expression(p, 3)
        out.push(`${i === other ? 'default' : `case ${value}`}:\n${statements(q, below(3))}${chance(0.5) ? '\nbreak;' : ''}`)
      }
      return `switch (${texts ? `'abcdefg'[${below(7)}]` : expression(p, 1)}) {\n${out.join('\n')}\n}`
    }
    case 15: {
      const l = fresh('l')
      return `${l}: ${block(p, { labels: [...p.labels, { name: l, loops: false }] })}`
    }
    case 16: {
      const f = fresh('f')
      const text = functionText(p, pick(['plain', 'plain', 'generator']), f)
      p.vars.push(f)
      return text
    }
    case 17: {
      const c = fresh('c')
      const text = classText(p, c)
      p.vars.push(c)
      return `${text}\nL(new ${c}(${elements(p, 1)}));`
    }
    case 18: {
      if (!p.returns) return `L(${expression(p)});`
      const v = fresh('u')
      const q = p.in()
      const text = `{ ${p.awaits && chance(0.5) ? 'await ' : ''}using ${v} = D(${below(9)});\n`
      q.vars.push(v)
      return `${text}${statements(q, 1 + below(3))} }`
    }
    case 19:
      if (p.sloppy && chance(0.5)) return `with (${pick(['{a: 1}', 'O', '[7]'])}) ${block(p)}`
      return p.sloppy ? `eval(${JSON.stringify(`var ${fresh('w')} = ${expression(p.in({ yields: false, awaits: false }), 2)}`)});` : `L(${expression(p)});`
    default: return `L(${expression(p)});`
  }
}

function functionText(p, kind, name = '') {
  const generator = kind.includes('generator')
  const async = kind.includes('async')
  const q = new Place(p, { depth: p.depth + 1, yields: generator, awaits: async, asyncIterates: async, loops: 0, breaks: 0, labels: [], returns: true })
  const made = []
  const list = []
  for (let n = below(4); n > 0; n--) {
    const outer = new Place(q, { yields: false, awaits: false })
    if (chance(0.25)) list.push(pattern(outer, 1, true, made) + ' = [1]')
    else {
      const v = fresh('p')
      list.push(v + (chance(0.3) ? ` = ${expression(outer, 2)}` : ''))
      made.push(v)
    }
    q.vars.push(...made)
  }
  if (chance(0.2)) {
    const v = fresh('p')
    list.push(`...${v}`)
    q.vars.push(v)
  }
  if (kind !== 'arrow' && chance(0.3)) q.vars.push('arguments[0]', 'arguments.length')
  const head = kind === 'arrow' ? `(${list.join(', ')}) =>` : `${async ? 'async ' : ''}function${generator ? '*' : ''} ${name}(${list.join(', ')})`
  return `${head} {\nF();\n${statements(q, 1 + below(5))}\n}`
}

function classText(p, name = '') {
  const parent = chance(0.5) ? ` extends ${pick(['C', 'C', 'Object', 'Array'])}` : ''
  const q = new Place(p, { depth: p.depth + 1, yields: false, awaits: false, asyncIterates: false, loops: 0, breaks: 0, labels: [], returns: true, sloppy: false })
  const field = new Place(q, { returns: false, vars: q.vars.filter((v) => !v.startsWith('arguments')) })
  const out = []
  if (chance(0.5)) out.push(`#x = ${expression(field, 1)};\nget x() { return this.#x }\nhas(o) { return #x in o }\nput(v) { return this.#x ??= v }`)
  if (chance(0.5)) out.push(`y = ${expression(field, 1)};`)
  if (chance(0.3)) out.push(`static z = ${expression(field, 1)};`)
  if (chance(0.3)) out.push(`static { ${statements(field.in(), 1 + below(2))} }`)
  if (chance(0.3)) out.push(`['m' + ${below(3)}](${fresh('p')}) { ${statements(q.in(), 1 + below(2))} }`)
  if (chance(0.5)) {
    const body = statements(q.in(), below(3))
    const early = parent && chance(0.3) ? 'const s = () => super(1);\n' : ''
    out.push(`constructor(...q) {\n${early}${parent ? (early ? 's();' : chance(0.9) ? 'super(...q);' : '') : ''}\n${body}\nthis.w = 1;\n}`)
  }
  return `class ${name}${parent} {\n${out.join('\n')}\n}`
}

const HEAD = `
var trace = [], fuel = 0, flip = 0;
function S(v, d = 0) {
  if (typeof v === 'string') return JSON.stringify(v);
  if (typeof v === 'function') return 'fn';
  if (typeof v !== 'object' || v === null) return Object.is(v, -0) ? '-0' : String(v);
  if (d > 2) return '..';
  if (v instanceof Error) return v.name;
  if (Array.isArray(v)) return '[' + Array.prototype.slice.call(v, 0, 9).map((x) => S(x, d + 1)).join() + (v.length > 9 ? '+' + v.length : '') + ']';
  if (typeof v.then === 'function') return 'promise';
  return '{' + Object.keys(v).slice(0, 9).map((k) => k + ':' + S(v[k], d + 1)).join() + '}';
}
function F() { if (++fuel > 4000) throw new RangeError('fuel'); }
function L(v) { F(); if (trace.length < 400) trace.push(S(v)); return v; }
function R() { return ++flip % 3 === 0; }
function T(s, ...v) { return s.raw.join('|') + v.length; }
function* G(n) { try { while (n-- > 0) yield n; return 'g'; } finally { L('G'); } }
function K(g) { let n = 0; return { [Symbol.iterator]() { return this; }, next(v) { return ++n > 20 ? { done: true } : g.next(v); }, return() { return g.return ? g.return() : {}; } }; }
function I(n, bad) {
  let i = 0;
  // V8 closes one whose \`next\` threw when \`yield*\` waits for it, which the standard doesn't.
  let broken = false;
  return { [Symbol.iterator]() { return { next() { if (bad === 0) { broken = true; throw 'next'; } return { done: i++ >= n, value: i }; }, return(v) { if (broken) return {}; L('return'); if (bad === 1) throw 'close'; return bad === 2 ? 1 : {}; }, throw(e) { L('throw'); return { done: true, value: 9 }; } }; } };
}
async function* A(n) { try { while (n-- > 0) yield n; } finally { L('A'); } }
function W(v) { if (v && typeof v.next === 'function' && typeof v.return === 'function') { v.next().then((x) => L(x), (e) => L(e)); return 0; } return Promise.resolve(v).then((x) => (L(x), 1), (e) => (L(e), 2)); }
function D(n) { return { [Symbol.dispose]() { L('dispose' + n); if (n > 7) throw 'dispose'; } }; }
class C { constructor(v) { this.v = v; } }
var O = { a: 1 };
`

function program(index) {
  names = 0
  const kinds = ['plain', 'plain', 'generator', 'async', 'async generator', 'arrow']
  const functions = []
  for (let i = 0, n = 2 + below(4); i < n; i++) functions.push({ index: i, name: 'f' + i, kind: i ? pick(kinds) : pick(['plain', 'async', 'plain', 'arrow']) })
  const sloppy = chance(0.4) && !module
  const at = (i) => new Place({ vars: [], labels: [], loops: 0, breaks: 0, depth: 0, yields: false, awaits: false, asyncIterates: false, returns: false, sloppy, functions, index: i })
  names = 100
  const text = functions.map((f) => `var ${f.name} = ${functionText(at(f.index), f.kind)};`).join('\n')
  return `later(function () {
  trace = []; fuel = 0; flip = 0; O = { a: 1 };
  try { (function () { ${sloppy ? '' : '"use strict";'}
${text}
L(${functions[0].kind === 'async' ? 'W(f0(1, [2], {a: 3}))' : 'f0(1, [2], {a: 3})'});
  })(); } catch (e) { fuel = 0; L(e); }
});
later(function () { print(${index} + ' ' + trace.join(' ')); });`
}

const seed = Number(process.argv[2] ?? 1)
const count = Number(process.argv[3] ?? 100)
const out = [HEAD]
// `eval` in a module needs the names of its variables.
if (module) out.push('export { trace as T0, C as default }; export let V0 = 1; export const V1 = await V0;')
for (let i = 0; i < count; i++) {
  state = Math.imul(seed * 100003 + i, 2654435761) | 0
  const text = program(seed * 100000 + i)
  // Early errors are for test262: `'x' = 1` in a pattern and the like.
  try {
    new Function('later', text)
    out.push(text)
  } catch (e) {
    if (process.argv[5]) console.error(e.message)
  }
}
console.log(out.join('\n'))
