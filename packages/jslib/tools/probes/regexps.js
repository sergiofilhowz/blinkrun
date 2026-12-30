/a/.toString() + RegExp('/').source + RegExp('').source + RegExp('\n').source + RegExp('[/]').source + RegExp('\\/').source + RegExp('\r\u2028\u2029').source
RegExp('\\\n').source
RegExp.prototype.source + RegExp.prototype.flags + RegExp.prototype.global + RegExp.prototype.toString()
/a/dgimsuy.flags + /a/v.flags
Object.getOwnPropertyDescriptor(/a/, 'lastIndex')
RegExp(/a/g) === (globalThis.x = /a/g)
var x = /a/g; RegExp(x) === x
var x = /a/g; [new RegExp(x).flags, new RegExp(x, 'i').flags, new RegExp(x, undefined).flags]
var x = /a/g; x.constructor = Object; RegExp(x) === x
RegExp({[Symbol.match]: true, source: 'a+', flags: 'y'}).toString()
RegExp(undefined, undefined).toString() + RegExp(null).toString()
RegExp('a', null)
/(?<y>\d{4})-(?<m>\d\d)/.exec('on 2026-12')
/(?<y>\d{4})-(?<m>\d\d)/d.exec('on 2026-12').indices
/(?<y>\d{4})-(?<m>\d\d)/d.exec('on 2026-12').indices.groups
Object.keys(/(?<y>\d{4})-(?<m>\d\d)/d.exec('on 2026-12'))
Object.getPrototypeOf(/(?<y>a)/.exec('a').groups)
/(a)|(b)/.exec('b')
var r = /a/g; r.lastIndex = 5; [r.exec('aaa'), r.lastIndex]
var r = /a/y; r.lastIndex = 1; [r.test('ba'), r.lastIndex, r.test('ba'), r.lastIndex]
var r = /a/; r.lastIndex = 7; [r.test('ba'), r.lastIndex]
var r = /a/g; Object.freeze(r); r.test('a')
var r = /a/g; Object.freeze(r); r.test('b')
'aBc'.replace(/b/i, x => x + x)
'2026-12-28'.replace(/(\d+)-(\d+)-(\d+)/, '$3/$2/$1 $0 $4 $10 $01')
'2026-12'.replace(/(?<y>\d+)-(?<m>\d+)/, '$<m>/$<y>$<z>$<')
'2026-12'.replace(/(\d+)-(\d+)/, '$<m>')
'2026-12'.replace(/(?<y>\d+)-(?<m>\d+)/, (...a) => JSON.stringify(a))
'abc'.replace(/(?:)/g, '-')
'\ud83d\ude00b'.replace(/(?:)/gu, '-').length
'\ud83d\ude00b'.replace(/(?:)/g, '-').length
'abcabc'.replace(/b/g, () => undefined)
'a1b2c3'.split(/\d/)
'a1b2c3'.split(/(\d)/)
'a1b2c3'.split(/\d/, 2)
'abc'.split(/(?:)/)
''.split(/a/)
''.split(/(?:)/)
'\ud83d\ude00'.split(/(?:)/u)
'ab'.split(/(?:)/y)
'test'.search(/s/g)
[...'a1b22'.matchAll(/\d+/g)].map(m => m.index)
Object.prototype.toString.call('a'.matchAll(/a/g))
RegExp.escape('a.b*c-1 \n/\u2028\ud800') + RegExp.escape('_x') + RegExp.escape('1a') + RegExp.escape('Z')
RegExp.escape(',-=<>#&!%:;@~\'`"^$\\.*+?()[]{}|/')
RegExp.escape('\t\n\v\f\r \u00a0\ufeff\u00e9')
/(a)(b)?/.exec('xay'); [RegExp.$1, RegExp.$2, RegExp.lastMatch, RegExp['$&'], RegExp.leftContext, RegExp['$`'], RegExp.rightContext, RegExp["$'"], RegExp.lastParen, RegExp['$+'], RegExp.input, RegExp.$_, RegExp.$9]
RegExp.input = 'zz'; RegExp.input
RegExp.lastMatch = 5; RegExp.lastMatch
Object.getOwnPropertyDescriptor(RegExp, '$1').get.call({})
class R extends RegExp {}; [new R('a').flags, 'a'.replace(new R('a'), 'b'), new R('a') instanceof R, 'aba'.split(new R('b')).length]
var r = /a/g; r.exec = () => null; 'a'.replace(r, 'b') + r.test('a')
var r = /a/g; r.exec = () => 5; r.test('a')
var r = /a/; r.exec = 5; r.test('a')
/a/.compile('b', 'g').toString()
var r = /a/g; r.lastIndex = 3; r.compile(/x/y); r.toString() + r.lastIndex
/a/.compile(/b/, 'g')
/\p{Lu}/u.test('É') + ',' + /[\p{L}--[a-z]]/v.test('a') + ',' + /\u{1f600}/u.test('\ud83d\ude00')
/(?<=\$)\d+/.exec('cost $42')[0] + /(?<!\$)\b\d+/.exec('cost $42 43')[0]
/(?:a|ab)(?:c|bcd)(d*)/.exec('abcd')
/(z)((a+)?(b+)?(c))*/.exec('zaacbbbcac')
/^(?:(\d+)x)?\s+(\d+)$/.exec('  42')
/(?i:a)b/.test('Ab') + ',' + /(?i:a)b/.test('AB')
/a{2,3}?/.exec('aaaa')[0] + /[^]/.exec('\n')[0].length + /./s.test('\n') + /^b/m.test('a\nb')
/\1(a)/.exec('aa') + /(?:)/.exec('x').length
/\bfoo\b/.test('a foo b') + ',' + /\Bo/.exec('foo').index
RegExp.prototype[Symbol.matchAll].call(/a/g, 'aa').next()
RegExp.prototype.flags
Object.getOwnPropertyDescriptor(RegExp.prototype, 'flags').get.call({global: 1, unicode: true, hasIndices: 'x'})
RegExp.prototype.toString.call({source: 'a', flags: 'b'})
RegExp.prototype.test.call(undefined)
RegExp.prototype.exec.call(undefined)
RegExp.prototype[Symbol.replace].call(undefined)
/a/[Symbol.replace]()
Object.getOwnPropertyDescriptor(RegExp.prototype, 'global').get.call(undefined)
new RegExp('(?<n>a)|(?<n>b)').exec('b').groups
/(?:a*)*b/.test('aaaaaaaaaaaaaaaaaaaaaaaac')
/[a-z]+/gi[Symbol.match]('Hello World')
/(?:)/g[Symbol.match]('ab')
RegExp.length + RegExp.name + RegExp.escape.length
/a/ instanceof RegExp && Object.prototype.toString.call(/a/)
