// Random patterns, most of them right, over short subjects made of what the patterns speak of.
const CHARS = ['a', 'b', 'c', 'A', 'B', 'k', 's', 'S', '1', '0', '_', '-', ' ', '\n', 'é', 'É', 'ß', 'ſ', 'K', 'σ', 'ς', 'Σ', '\u2028',
  'İ', 'ı', 'i', 'I', '\u{1F600}', '\u{10400}', '\u{10428}', '\uD83D', '\uDE00', 'ﬀ', 'ᾳ', 'ᾼ', '中']
const PLAIN = ['a', 'b', 'c', 'a', 'b', 'a', 'A', 'B', '1', '_', ' ', '-']
const ch = () => chance(80) ? pick(PLAIN) : pick(CHARS)
const NAMES = ['x', 'y', 'n']
const PROPS = ['L', 'Lu', 'Ll', 'Nd', 'Letter', 'Script=Greek', 'sc=Latin', 'scx=Grek', 'Alphabetic', 'ASCII', 'Any', 'Emoji', 'White_Space', 'gc=Lu',
  'Uppercase', 'ID_Start', 'Foo', 'Script=Foo', 'ASCII_Hex_Digit']
let groups = 0, fold = false
const quote = (c) => /[\^$\\.*+?()[\]{}|\/]/.test(c) ? '\\' + c : c
const klass = (mode) => {
  let out = chance(30) ? '^' : ''
  const n = random(4)
  for (let i = 0; i <= n; i++) {
    const k = random(20)
    if (k < 8) out += ch()
    else if (k < 12) { const a = [ch(), ch()]; if (chance(90)) a.sort((x, y) => x.codePointAt(0) - y.codePointAt(0)); out += a[0] + '-' + a[1] }
    else if (k < 15) out += pick(['\\d', '\\w', '\\s', '\\D', '\\W', '\\S'])
    else if (k < 16) out += pick(['\\b', '\\-', '\\n', '\\x41', '\\u0061', '\\u{61}', '\\cA', '\\c1', '\\c', '\\0', '\\12', '\\B', '\\q', '-', ']', '\\]', '\\k'])
    else if (k < 18 && mode) out += (chance(70) ? '\\p{' : '\\P{') + pick(PROPS) + '}'
    else out += pick(['a-z', 'A-Z', '0-9', 'a-f'])
  }
  return '[' + out + ']'
}
const setOperand = (depth) => {
  const k = random(20)
  if (k < 6) return ch()
  if (k < 9) return pick(['a-z', 'A-Z', '0-9', 'a-c', 'b-s'])
  if (k < 11) return pick(['\\d', '\\w', '\\s', '\\W', '\\S'])
  if (k < 13) return (chance(75) ? '\\p{' : '\\P{') + pick([...PROPS, 'RGI_Emoji', 'Emoji_Keycap_Sequence', 'RGI_Emoji_Flag_Sequence']) + '}'
  // V8 forgets `i` for the single characters of `\q`.
  if (k < 16) return '\\q{' + Array.from({ length: 1 + random(3) }, () => Array.from({ length: pick(fold ? [0, 2, 3] : [0, 1, 2, 3]) }, ch).join('')).join('|') + '}'
  if (depth > 0) return setClass(depth - 1)
  return 'x'
}
const setClass = (depth) => {
  const op = pick(['', '', '', '&&', '--'])
  const n = 1 + random(3)
  let out = chance(20) ? '^' : ''
  out += Array.from({ length: n }, () => setOperand(depth)).join(op)
  if (chance(3)) out += pick(['&&', '--', '-', '(', '&&&', '!!', '|', '\\'])
  return '[' + out + ']'
}
const quant = () => pick(['*', '+', '?', '*', '+', '?', '{2}', '{1,}', '{0,2}', '{2,3}', '{0}', '{1}', '{,2}', '{3,2}', '{', '{2', '{0,}']) + (chance(30) ? '?' : '')
const JUNK = ['(', ')', '[', ']', '{', '}', '*', '+', '?', '\\', '|', '(?', '(?<', '(?<a', '(?<1>', '(?<\\u0061b>', '(?i', '(?-:', '(?-i:', '(?ii:', '(?i-i:', '(?i-m-s:', '\\k', '\\k<', '\\k<zz>', '\\u{110000}',
  '\\u{61', '\\uD83D\\uDE00', '\\u12', '\\x1', '\\c', '\\c1', '\\8', '\\9', '\\377', '\\400', '\\01', '\\00', '\\-', '\\_', '\\p', '\\p{', '\\p{}', '\\p{L', '\\P{Any}', '{1', '{1}', '{1,2}', '(?<=a)*', '(?=a)*', '(?=a)+', '(?!a){2}', '(?<é>', '(?<$>', '\\/', '/', '(?<x>', '\\b*', '^*', '$?']
const atom = (depth, mode, sets) => {
  const k = random(100)
  if (k < 42) return quote(ch())
  if (k < 47) return '.'
  if (k < 55) return sets ? setClass(2) : klass(mode)
  if (k < 62) return pick(['\\d', '\\w', '\\s', '\\D', '\\W', '\\S'])
  if (k < 64) return mode ? (chance(70) ? '\\p{' : '\\P{') + pick(PROPS) + '}' : '\\p{L}'
  if (k < 68) return '\\' + (1 + random(Math.max(1, groups + (chance(20) ? 2 : 0))))
  if (k < 69) return '\\k<' + pick(NAMES) + '>'
  if (k < 70) return pick(JUNK)
  if (depth <= 0) return ch()
  if (k < 82) { groups++; return '(' + disjunction(depth - 1, mode, sets) + ')' }
  if (k < 84) { groups++; return '(?<' + pick(NAMES) + '>' + disjunction(depth - 1, mode, sets) + ')' }
  if (k < 92) return '(?:' + disjunction(depth - 1, mode, sets) + ')'
  // V8's classes of `v` mode take on the `i` of a group before them.
  if (k < 94) return '(?' + pick(sets ? ['s', 'm', '-s', 's-m'] : ['i', '-i', 's', 'm', 'i-m', '-s', 'ims']) + ':' + disjunction(depth - 1, mode, sets) + ')'
  return pick(['(?=', '(?!', '(?<=', '(?<!']) + disjunction(depth - 1, mode, sets) + ')'
}
const alternative = (depth, mode, sets) => {
  let out = ''
  const n = random(4)
  for (let i = 0; i <= n; i++) {
    if (chance(6)) out += pick(['^', '$', '\\b', '\\B'])
    out += atom(depth, mode, sets)
    if (chance(35)) out += quant()
  }
  return out
}
const disjunction = (depth, mode, sets) => {
  let out = chance(4) ? '' : alternative(depth, mode, sets)
  while (chance(25)) out += '|' + (chance(8) ? '' : alternative(depth, mode, sets))
  return out
}
const FIXED = ['(?:)', '', '(?<a>.)|(?<a>b)', '(?<a>(?<a>b))', '(?:(?<a>x)|(?<a>y))\\k<a>', '[', '[]', '[^]', '(a*)*', '(a*)+', '(z)((a+)?(b+)?(c))*', '(?=(a+))a*b\\1', '(?=(a+))',
  '(.*?)a(?!(a+)b\\2c)\\2(.*)', '((a)|(ab))((c)|(bc))', 'a[a-z]{2,4}?', '(aa|aabaac|ba|b|c)*', '(?<=(\\d+)(\\d+))$', '(?<=\\1(.))', '(?:a*?)*?b', '(?:){3}', '()*', '(?:a|ab)(?:c|bcd)(?:d*)', '\\b\\w+\\b', '^\\s+|\\s+$',
  '(\\2a)(\\1)', '(\\1a)', '\\1(a)', '(?:(a)|b)*', '(?!(a))\\1b', '(?<!(a))b\\1', '[\\d-a]', '[a-\\d]', '[\\b]', '[^\\S]', '.{2}', '.{2,}?a', '(?:ab){2,3}', '(?:ab?){2,}', '(a?){3}', '(a?)*?b', '(a|b?){2,5}c', '((?:a|b)*?)c',
  '\\u{1F600}', '^.$', '\\uD83D', '\\uDE00', '[\\uD83D\\uDE00]', '[^a]', '\\udf06', '\\ud83d(?!\\ude00)', 'a{2147483648}', 'a{0,4294967296}', 'a{99999999999999}', '(?:a{2}){2}', '\\bab', 'x*', '[^]*c', 'a.c', '(?s:a.c)', '(?i:a)b', '(?-i:a)b', 'a|ab|abc', '(?:a|ab|abc)$']
for (let n = 0; n < 12000; n++) {
  groups = 0
  let flags = pick(['', '', '', 'u', 'u', 'v', 'v', 'v']) + (chance(35) ? 'i' : '') + (chance(15) ? 's' : '') + (chance(15) ? 'm' : '') + (chance(10) ? 'y' : '')
  if (chance(1)) flags += pick(['u', 'v', 'x', 'i', 'gg'])
  const mode = /[uv]/.test(flags), sets = flags.includes('v')
  fold = flags.includes('i')
  let pattern = n < FIXED.length * 8 ? FIXED[n >> 3] : disjunction(2 + random(2), mode, sets)
  if (chance(2)) { const at = random(pattern.length + 1); pattern = pattern.slice(0, at) + pick(JUNK) + pattern.slice(at) }
  for (let k = 0; k < 3; k++) {
    const latin = chance(60)
    let subject = ''
    const length = random(11)
    for (let i = 0; i < length; i++) subject += latin ? pick(PLAIN) : chance(50) ? pick(CHARS) : (pattern[random(pattern.length || 1)] ?? 'a')
    const start = chance(75) ? 0 : random(subject.length + 1)
    let answer
    try {
      const sticky = flags.includes('y')
      const r = new RegExp(pattern, flags + 'd' + (sticky ? '' : 'g'))
      const found = []
      r.lastIndex = start
      for (let i = 0; i < 6; i++) {
        const m = r.exec(subject)
        if (!m) break
        found.push(m.indices.map((x) => x ? x[0] + ':' + x[1] : '-').join(','))
        r.lastIndex = m.indices[0][0] === m.indices[0][1] ? m.indices[0][1] + 1 : m.indices[0][1]
        if (r.lastIndex > subject.length) break
      }
      answer = found.join(' ') || 'none'
    } catch (e) { answer = /^Invalid flags/.test(e.message) ? e.message.replace(/dg?'$/, "'") : e.message.replace(/^(Invalid regular expression: \/[^]*\/)([a-z]*)(: .*)$/, (all, a, f, c) => a + f.replace('d', '').replace('g', '') + c) }
    emit('regexp', pattern, flags, subject, start, answer)
    if (/^Invalid/.test(answer)) break
  }
}
