// Times of typical expressions with V8 (`node bench_regexp.js`) or QuickJS; `node bench_regexp.js cases` writes the cases
// for `cmd/bench`.
const now = typeof performance !== 'undefined' ? () => performance.now() : () => Date.now()
const prose = 'The quick brown fox jumps over the lazy dog, while 42 sheep   watch from the hill at 10:30.  '.repeat(40)
const code = 'const total = items.reduce((sum, item) => sum + item.price * 1.5e3, 0); // the "sum"\n  if (total >= 0x1F) { return `x` }\n'.repeat(30)
const classes = '\t btn  btn-primary\n active   disabled focus-visible:ring-2 '.repeat(20)
const links = 'see https://example.com/a/b?c=d&e=f#top or mail me@example.org, not http:/broken nor ftp://files.example.net:21/x '.repeat(30)
const dates = '2026-12-28T10:20:30.123Z, 1999-01-02, 12/25/1995; '.repeat(40)
const accents = 'A coruja negra voou sobre o céu às três da manhã, à procura de pão e maçãs — não achou. '.repeat(40)
const CASES = [
  ['words', /\w+/g, prose],
  ['spaces', /\s+/g, prose],
  ['trim', /^\s+|\s+$/g, '   ' + prose + '   '],
  ['classes', /[\t\r\n\f]/g, classes],
  ['class tokens', /[^\x20\t\r\n\f]+/g, classes],
  ['literal', /return/g, code],
  ['missing', /zebra/g, prose],
  ['alternatives', /fox|dog|hill/g, prose],
  ['keywords', /\b(?:const|let|if|return|for)\b/g, code],
  ['tokens', /\s*(?:([A-Za-z_$][\w$]*)|(0x[\da-fA-F]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|("(?:[^"\\]|\\.)*"|`[^`]*`)|(\/\/[^\n]*)|(=>|>=|<=|[-+*\/=<>(){};,.]))/g, code],
  ['url', /(https?|ftp):\/\/([^\s\/:?#]+)(?::(\d+))?(\/[^\s?#]*)?(?:\?([^\s#]*))?(?:#(\S*))?/g, links],
  ['mail', /[\w.+-]+@[\w-]+\.[\w.-]+/g, links],
  ['date', /(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2}))?/g, dates],
  ['camel', /-([a-z])/g, classes],
  ['any case', /THE/gi, prose],
  ['lazy', /<(.*?)>/g, '<b>bold</b> and <i>italic</i> text '.repeat(60)],
  ['backtracks', /(?:a|b|ab)*c/g, 'abababababababababx'.repeat(20)],
  ['lookahead', /\d(?=(\d{3})+$)/g, '123456789012345678901234567890'],
  ['unicode', /\p{L}+/gu, accents],
  ['wide spaces', /\s+/g, accents],
  ['selector', /^(?:\s*(<[\w\W]+>)[^>]*|#([\w-]+))$/g, '#main-content-area'],
  ['back reference', /(\w)\1/g, prose],
]
const escaped = (s) => s.replace(/[^\x20-\x5B\x5D-\x7E]/g, (c) => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'))
if (typeof process !== 'undefined' && process.argv[2] === 'cases') {
  for (const [name, r, s] of CASES) console.log([name, r.flags.replace('g', ''), escaped(r.source), escaped(s)].join('\t'))
} else for (const [name, r, s] of CASES) {
  let matches = 0
  const run = () => { matches = 0; r.lastIndex = 0; let m; while ((m = r.exec(s))) { matches++; if (m[0] === '') r.lastIndex++ } }
  let rounds = 1, time = 0
  for (;;) { const t = now(); for (let i = 0; i < rounds; i++) run(); time = now() - t; if (time > 40) break; rounds *= 2 }
  console.log(name.padEnd(16) + String(matches).padStart(6) + (time / rounds * 1000).toFixed(2).padStart(12) + ' us')
}
