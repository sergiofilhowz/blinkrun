// Prints what Node's modules answer; `node.test.sh` compares the shims' output with Node's own.
import assert from 'node:assert';
import { AsyncLocalStorage } from 'node:async_hooks';
import { EventEmitter, once } from 'node:events';
import * as path from 'node:path';
import * as util from 'node:util';
import * as url from 'node:url';
import qs from 'node:querystring';
import { StringDecoder } from 'node:string_decoder';
import { setTimeout as sleep } from 'node:timers/promises';

const show = (name, run) => { let r; try { r = run(); } catch (e) { r = `${e.name} ${e.code} ${e.message}`; } console.log(name, util.inspect(r, { depth: 6 })); };

console.log('--- Buffer');
const b = Buffer.from('héllo wörld €😀');
show('hex', () => b.toString('hex'));
show('base64', () => b.toString('base64'));
show('base64url', () => b.toString('base64url'));
show('latin1', () => b.toString('latin1'));
show('slice', () => b.slice(2, 5));
show('concat', () => Buffer.concat([b, Buffer.from([1, 2, 3])], 10));
show('indexOf', () => [b.indexOf('w'), b.indexOf(0x20), b.lastIndexOf('l'), b.includes('zz'), b.indexOf(Buffer.from('ld'))]);
show('numbers', () => { const n = Buffer.alloc(32); n.writeUInt32BE(0xdeadbeef, 0); n.writeInt16LE(-2, 4); n.writeDoubleBE(1.5, 8); n.writeBigInt64LE(-5n, 16); n.writeUIntBE(0x123456, 24, 3); return [n, n.readUInt32BE(0), n.readInt16LE(4), n.readDoubleBE(8), n.readBigInt64LE(16), n.readUIntBE(24, 3), n.readUIntLE(24, 3), n.readInt32BE(0)]; });
show('range', () => Buffer.alloc(2).readUInt32BE(0));
show('range2', () => Buffer.alloc(8).readUInt32BE(6));
show('value', () => Buffer.alloc(8).writeUInt8(256));
show('value4', () => Buffer.alloc(8).writeInt32BE(2 ** 31));
show('bad', () => Buffer.from(5));
show('bad2', () => Buffer.from(null));
show('alloc', () => [Buffer.alloc(5, 'ab'), Buffer.alloc(3, 1), Buffer.from([256, -1, 3.7]), Buffer.from('zz', 'hex'), Buffer.from('6162zz', 'hex')]);
show('json', () => JSON.stringify(Buffer.from('ab')));
show('equal', () => [Buffer.from('a').equals(Buffer.from('a')), Buffer.compare(Buffer.from('a'), Buffer.from('b')), Buffer.byteLength('€'), Buffer.isBuffer(new Uint8Array(1)), Buffer.isEncoding('UTF-8')]);
show('write', () => { const n = Buffer.alloc(5); return [n.write('€€'), n, n.write('abc', 3), n]; });
show('swap', () => Buffer.from([1, 2, 3, 4]).swap16());
show('proto', () => [b instanceof Uint8Array, b.constructor === Buffer, b.subarray(1) instanceof Buffer, new Uint8Array(b).constructor.name, Buffer.name, typeof b.parent]);
show('map', () => Buffer.from('abc').map(x => x + 1));
show('atob', () => [atob('aGk='), btoa('hi'), atob(' aG k ')]);
show('atob bad', () => atob('a'));
const d = new StringDecoder('utf8');
show('decoder', () => [d.write(b.subarray(0, 2)), d.write(b.subarray(2, 16)), d.write(b.subarray(16, 19)), d.end(b.subarray(19)), new StringDecoder('utf8').end(Buffer.from([0xe2, 0x82]))]);

console.log('--- inspect');
class Foo { constructor() { this.a = 1; } get b() { return 2; } }
class Bar extends Map { x = 1; }
const circular = { name: 'c', list: [1] }; circular.self = circular; circular.list.push(circular);
const values = [
  0, -0, 1.5, 10n, 'text', "it's", `a'b"c`, 'line\nbreak', null, undefined, true, Symbol('s'), Symbol.iterator,
  [], {}, [1, 2, 3], [1, , 3], [undefined, null], { a: 1, 'b-c': 2, [Symbol('k')]: 3 }, { a: { b: { c: { d: 1 } } } }, new Foo(), new Bar([[1, 2]]), circular,
  () => {}, function named() {}, class {}, class A extends Foo {}, async () => {}, function* gen() {}, new Date(1e12), new Date(NaN), /a\/b/gi, new Map([['a', { b: 1 }]]), new Set([1, [2]]), new WeakMap(),
  new Uint8Array([1, 2, 3]), new Float64Array(2), new ArrayBuffer(4), Object.create(null), Object.create({ x: 1 }), new (class X { [util.inspect.custom]() { return 'custom!'; } })(), [['nested', ['deep', ['deeper', ['deepest']]]]],
  { get a() { return 1; }, set b(v) {}, get c() { return 1; }, set c(v) {} }, new Number(3), new String('abc'), Object(Symbol('q')), Array.from({ length: 120 }, (_, i) => i), Array.from({ length: 30 }, (_, i) => 'item' + i),
  'x'.repeat(200), ['x'.repeat(100), 'y'.repeat(100)], { longPropertyNameNumberOne: 'some value here', longPropertyNameNumberTwo: 'another value here', three: [1, 2, 3] }, new URL('http://u:p@h.com:81/p?q=1#h'), new URLSearchParams('a=1&b=2'),
  Object.assign(() => {}, { prop: 1 }), Promise.resolve(4), new Promise(() => {}), [1.25, -3, 1000000], { u: undefined, n: null }, [{ a: 1, b: 2 }, { a: 3, b: 4 }], new Proxy({ p: 1 }, {}), { f() {}, async g() {} }, [[], [[]]], [{}], { a: [] }, new Error('msg').message,
];
values.forEach((v, i) => console.log(i, util.inspect(v)));
console.log(util.inspect({ a: { b: { c: {} } } }, { depth: 0 }), util.inspect('x', { colors: true }), util.inspect({ a: 1, b: 'x', c: null, d: undefined, e: [true] }, { colors: true }), util.inspect({ b: 1, a: 2 }, { sorted: true, compact: false }), util.inspect(new Map([[{ a: 1 }, 'b']]), { showHidden: false }), util.inspect(Array(200).fill(1), { maxArrayLength: 3 }), util.inspect({ a: 1, b: { c: 2 } }, { breakLength: 5 }));
const err = new TypeError('bad thing'); err.stack = 'TypeError: bad thing\n    at x'; err.code = 'E_X'; err.cause = 'why';
console.log(util.inspect(err), util.inspect({ err }));
console.log(util.format('%s %d %i %f %j %o %O %% %c x', 'a', 1.5, 2.7, '3.1', { a: 1 }, [1], { b: 2 }, 'css', 'extra', { more: 1 }), util.format('%s', { a: 1 }), util.format('%s', new Foo()), util.format('%s %s', 1n, Symbol('z')), util.format(1, 2, 'x'), util.format('%d', '0x10'), util.format('100%'), util.format('%s', null, undefined));

console.log('--- util');
show('types', () => [util.types.isDate(new Date()), util.types.isPromise(Promise.resolve()), util.types.isUint8Array(Buffer.alloc(1)), util.types.isProxy(new Proxy({}, {})), util.types.isAsyncFunction(async () => {}), util.types.isRegExp(/a/), util.types.isNativeError(new Error())]);
show('deep', () => [util.isDeepStrictEqual({ a: [1, { b: 2 }] }, { a: [1, { b: 2 }] }), util.isDeepStrictEqual(new Set([{ a: 1 }]), new Set([{ a: 1 }])), util.isDeepStrictEqual([1], ['1']), util.isDeepStrictEqual(new Map([[1, 2]]), new Map([[1, 3]]))]);
show('strip', () => util.stripVTControlCharacters('\u001b[31mred\u001b[39m'));
show('style', () => util.styleText(['red', 'bold'], 'x', { validateStream: false }));
show('parseArgs', () => util.parseArgs({ args: ['-f', '--bar', 'b', 'pos'], options: { foo: { type: 'boolean', short: 'f' }, bar: { type: 'string' } }, allowPositionals: true }));
show('parseArgs bad', () => util.parseArgs({ args: ['--zip'], options: {} }));
await util.promisify((a, cb) => cb(null, a + 1))(1).then(v => console.log('promisify', v));
function Old() { EventEmitter.call(this); } util.inherits(Old, EventEmitter);
show('inherits', () => { const o = new Old(); let got; o.on('x', v => (got = v)); o.emit('x', 4); return [got, o instanceof EventEmitter, Old.super_ === EventEmitter]; });
show('encoder', () => [new TextEncoder().encode('é'), new TextDecoder().decode(new Uint8Array([0xef, 0xbb, 0xbf, 65])), new TextDecoder('latin1').encoding, new TextEncoder().encodeInto('€a', new Uint8Array(3))]);
show('fatal', () => new TextDecoder('utf-8', { fatal: true }).decode(new Uint8Array([255])));

console.log('--- events');
const e = new EventEmitter();
show('order', () => { const out = []; e.on('a', () => out.push(1)); e.prependListener('a', () => out.push(0)); e.once('a', () => out.push(2)); e.emit('a'); e.emit('a'); return [out, e.listenerCount('a'), e.eventNames()]; });
show('error', () => e.emit('error', new Error('unheard')));
show('error2', () => e.emit('error', 'text'));
show('not function', () => e.on('x', 5));
setTimeout(() => e.emit('later', 1, 2), 1);
console.log('once', await once(e, 'later'));
setTimeout(() => e.emit('error', new Error('no')), 1);
await once(e, 'later').catch(x => console.log('once error', x.message));

console.log('--- path');
for (const p of ['/a/b/../c/./d//e/', 'a/../..', '', '/', './x', '../a/b.c.d', '.bashrc', 'a.', '/a', 'dir/file.txt', '..', 'a//b', '//a/b'])
  console.log(p, [path.normalize(p), path.dirname(p), path.basename(p), path.extname(p), path.isAbsolute(p), path.resolve('/root', p), path.parse(p), path.format(path.parse(p))]);
show('join', () => [path.join('a', '', '..', '..', 'b'), path.join('/a', '../../b'), path.join(''), path.relative('/a/b/c', '/a/d'), path.relative('/a', '/a/b'), path.relative('/a/b', '/a/b'), path.basename('a.html', '.html'), path.relative('/', '/x')]);
show('bad', () => path.join('a', 5));

console.log('--- url');
show('url', () => { const u = new URL('../x y?q=ü#f', 'http://Ex.com:80/a/b/c'); u.searchParams.append('k', 'a b&c'); u.port = '8080'; u.hash = ''; return [u.href, u.origin, u.host, u.search, [...u.searchParams]]; });
show('invalid', () => new URL('nope'));
show('params', () => { const p = new URLSearchParams({ a: '1', b: 'x y' }); p.append('a', '2'); p.sort(); p.set('b', 'ç'); p.delete('zz'); return [p.toString(), p.getAll('a'), p.has('b'), p.get('nope'), p.size, String(new URLSearchParams([['a+b', '~!*()\'']])), new URLSearchParams('?a=%zz&b=%C3%A9+1').get('b')]; });
show('file', () => [url.fileURLToPath('file:///a%20b/c'), url.pathToFileURL('/a b/ç#?.txt').href]);
show('file bad', () => url.fileURLToPath('http://x/'));
for (const u of ['http://user:pa%20ss@host.com:8080/p/a/t/h?query=string#hash', '/a?b=c', 'mailto:x@y.z', '//host/path', 'postgres://u:p@localhost:5432/db?ssl=true', 'http://h'])
  console.log(u, { ...url.parse(u) }, url.format(url.parse(u)));
show('resolve', () => [url.resolve('/one/two/three', 'four'), url.resolve('http://example.com/one', '/two')]);
show('qs', () => [qs.parse('a=1&b=2&a=3&c=%20x+y&d'), qs.stringify({ a: [1, 2], b: 'x y', c: true, d: null })]);

console.log('--- assert');
for (const run of [() => assert.strictEqual(1, 2), () => assert.deepStrictEqual({ a: 1 }, { a: 1 }), () => assert.throws(() => { throw new TypeError('x'); }, TypeError), () => assert.equal(1, '1'), () => assert.ok(false, 'said'), () => assert.throws(() => {}), () => assert.notStrictEqual(1, 1), () => assert.match('abc', /x/)])
  { try { run(); console.log('pass'); } catch (x) { console.log(x.name, x.code, x.operator, x.message.split('\n')[0]); } }

console.log('--- async');
const als = new AsyncLocalStorage();
await als.run({ id: 1 }, async () => { await sleep(2); console.log('store', als.getStore()); await new Promise(r => setTimeout(() => { console.log('in timer', als.getStore()); r(); }, 1)); setImmediate(() => console.log('in immediate', als.getStore())); await Promise.all([als.run(2, async () => { await null; console.log('inner', als.getStore()); }), sleep(1)]); console.log('outer', als.getStore()); });
console.log('outside', als.getStore());
const ac = new AbortController(); ac.signal.addEventListener('abort', ev => console.log(ev.type, ac.signal.reason.name)); ac.abort();
await sleep(50, null, { signal: AbortSignal.abort() }).catch(x => console.log(x.name, x.code));
const t = setInterval(() => {}, 1000); clearInterval(t); const n = +setTimeout(() => console.log('never'), 5); clearTimeout(n); await sleep(10);
show('clone', () => structuredClone({ a: new Date(0), b: [1, { c: new Map([[1, 2]]) }], d: new Uint8Array(2) }));
show('clone bad', () => structuredClone(() => {}));
console.table([{ a: 1, b: 'x' }, { a: 2, c: true }]); console.group('g'); console.log('in\nside'); console.groupEnd(); console.count(); console.count(); console.assert(1 === 1, 'no'); console.dir({ a: { b: { c: { d: 1 } } } }, { depth: 0 });
