// Jest's matchers: the same checks on Playwright's `expect` and on the library's; every line must be the same, colours too.
export async function run(expect, log) {
  const say = (name, error) => log(`${name}: ${error === undefined ? 'passed' : `${error?.constructor?.name === 'TypeError' ? 'TypeError ' : ''}${error?.message ?? String(error)}${error?.matcherResult ? '\n  result ' + JSON.stringify({ ...error.matcherResult, message: undefined, actual: undefined, expected: undefined }) : ''}`}`);
  const check = async (name, run) => { try { await run(); say(name); } catch (error) { say(name, error); } };
  /** The check, and its opposite. */
  const both = async (matcher, received, ...args) => {
    const shown = `${matcher}(${describe(received)}${args.map(a => ', ' + describe(a)).join('')})`;
    await check(shown, () => expect(received)[matcher](...args));
    await check('not ' + shown, () => expect(received).not[matcher](...args));
  };
  // Left out, as ours is better: DataView and ArrayBuffer (Jest fails to print them), and the difference of two URLs (Jest loses toJSON).
  let n = 0;
  const describe = value => (typeof value === 'string' ? JSON.stringify(value.slice(0, 30)) : typeof value === 'object' && value !== null ? `#${++n}` : typeof value === 'function' ? `f${++n}` : String(value));

  class Point { constructor(x, y) { this.x = x; this.y = y; } get sum() { return this.x + this.y; } }
  class Point3 extends Point { constructor(x, y, z) { super(x, y); this.z = z; } }
  const circular = { a: 1 }; circular.self = circular;
  const circular2 = { a: 1 }; circular2.self = circular2;
  const long = Array.from({ length: 40 }, (_, i) => `line ${i}`);
  const long2 = long.slice(); long2[3] = 'changed 3'; long2.splice(20, 1); long2.push('one more');
  const symbol = Symbol('s');
  const sparse = [1, , 3];
  const pairs = [
    [1, 1], [1, 2], [0, -0], [NaN, NaN], [1, '1'], [1n, 1n], [1n, 2n], ['a', 'a'], ['hello world', 'hello there world'], ['abc', 'xyz'], ['', 'a'], ['a', ''], [' trailing ', ' trailing  '],
    ['one\ntwo\nthree', 'one\n2\nthree'], ['a\nb', 'c\nd'], ['one\ntwo\n', 'one\ntwo'], ['a\n\nb \n', 'a\n\nb\n'], ['The quick brown fox\njumps over the lazy dog\nagain', 'The quick red fox\njumped over the lazy dog\nagain'],
    [long.join('\n'), long2.join('\n')], ['x'.repeat(50) + '\n', 'x'.repeat(49) + 'y\n'], ['quote " and \\ back', 'quote \' and \\ back'], ['tab\there\u0007\n', 'tab here\n'],
    [true, false], [null, undefined], [null, 0], [undefined, {}], [{}, []], [[], []], [[1, 2, 3], [1, 2, 3]], [[1, 2, 3], [1, 3]], [[1, 2], ['1', 2]], [sparse, [1, undefined, 3]], [long, long2], [Array(100).fill(0), Array(100).fill(0).concat(1)],
    [{ a: 1 }, { a: 1 }], [{ a: 1, b: undefined }, { a: 1 }], [{ a: 1, b: 2 }, { b: 2, a: 1 }], [{ a: { b: { c: [1, 2, { d: 'x' }] } } }, { a: { b: { c: [1, 2, { d: 'y' }] } } }], [{ a: 1, extra: 'e' }, { a: 1 }], [{ a: [] }, { a: {} }], [{ [symbol]: 1 }, { [symbol]: 2 }],
    [new Point(1, 2), new Point(1, 2)], [new Point(1, 2), { x: 1, y: 2 }], [new Point3(1, 2, 3), new Point(1, 2)], [new Date(0), new Date(0)], [new Date(0), new Date(1e12)], [new Date(NaN), new Date(NaN)], [/a/g, /a/g], [/a/g, /a/i], [new Error('x'), new Error('x')], [new Error('x'), new TypeError('y')], [new Error('x'), { message: 'x' }],
    [new Map([['a', 1], ['b', { c: 2 }]]), new Map([['b', { c: 2 }], ['a', 1]])], [new Map([['a', 1]]), new Map([['a', 2]])], [new Map([[{ k: 1 }, 1]]), new Map([[{ k: 1 }, 1]])], [new Set([1, 2, 3]), new Set([3, 2, 1])], [new Set([1, { a: 1 }]), new Set([1, { a: 2 }])], [new Set(['b', 'a']), new Set(['a', 'c'])], [new Set(), new Map()],
    [circular, circular2], [circular, { a: 1, self: {} }], [new Uint8Array([1, 2]), new Uint8Array([1, 2])], [new Uint8Array([1, 2]), new Uint8Array([1, 3])], [Buffer.from('ab'), Buffer.from('ac')],
    [function named() {}, function named() {}], [() => 1, () => 1], [symbol, symbol], [Symbol('a'), Symbol('a')], [Object.create(null), {}], [Object(1), Object(1)], [Object('a'), 'a'], [Promise.resolve(1), Promise.resolve(1)], [new WeakMap(), new WeakMap()], [{ toJSON: () => 'json', a: 1 }, { toJSON: () => 'json', a: 2 }], [new URL('http://a/b'), new URL('http://a/b')],
    [{ a: 1, b: { c: 'x', d: [1, 2] } }, { a: expect.any(Number), b: expect.objectContaining({ c: 'x' }) }], [{ a: 1, b: 2 }, { a: expect.any(Number), b: 3 }], [{ a: 'x', when: new Date(5), list: [1, 'a', null] }, { a: expect.any(Number), when: expect.any(Date), list: [expect.anything(), 'a', expect.anything()] }],
    [[1, 2, 3], expect.arrayContaining([3, 1])], [[1, 2], expect.arrayContaining([3])], [[1, 2], expect.not.arrayContaining([3])], ['abc', expect.stringContaining('b')], ['abc', expect.stringContaining('d')], ['abc', expect.stringMatching(/c$/)], ['abc', expect.stringMatching('^x')], ['abc', expect.not.stringContaining('b')], [{ a: 'abc' }, { a: expect.stringMatching(/z/) }],
    [0.1 + 0.2, expect.closeTo(0.3)], [{ v: 0.5 }, { v: expect.closeTo(0.3, 5) }], [1, expect.anything()], [undefined, expect.anything()], [[1, 2], expect.arrayOf(expect.any(Number))], [['a'], expect.arrayOf(expect.any(Number))], [{ a: 1 }, expect.not.objectContaining({ a: 1 })], [{ a: 1 }, expect.objectContaining({ b: 1 })], [5, expect.any(String)], [Symbol('q'), expect.any(Symbol)], [2n, expect.any(BigInt)], [[], expect.any(Array)], [() => 1, expect.any(Function)], [true, expect.any(Boolean)], [new Point(1, 1), expect.any(Point)],
    [{ message: 'long text '.repeat(200) }, { message: 'long text '.repeat(199) }], [Array.from({ length: 300 }, (_, i) => ({ i, name: 'n' + i })), Array.from({ length: 300 }, (_, i) => ({ i, name: i === 150 ? 'other' : 'n' + i }))],
    [{ deep: { a: { b: { c: { d: { e: { f: { g: { h: { i: { j: { k: 1 } } } } } } } } } } } }, { deep: { a: { b: { c: { d: { e: { f: { g: { h: { i: { j: { k: 2 } } } } } } } } } } } }], [{ 'a-b': 1, 2: 'two', 'quo"te': null }, { 'a-b': 1, 2: 'two', 'quo"te': undefined }],
  ];
  for (const [a, b] of pairs) for (const matcher of ['toBe', 'toEqual', 'toStrictEqual']) await both(matcher, a, b);

  for (const value of [undefined, null, 0, '', NaN, 'text', { a: 1 }, [], false]) for (const matcher of ['toBeDefined', 'toBeFalsy', 'toBeNaN', 'toBeNull', 'toBeTruthy', 'toBeUndefined']) await both(matcher, value);
  await both('toBeTruthy', 1, 'argument');
  for (const [a, b] of [[1, 2], [2, 2], [3, 2], [1n, 2], [NaN, 1], ['a', 1], [1, 'a'], [-Infinity, 5], [null, 1]]) for (const matcher of ['toBeGreaterThan', 'toBeGreaterThanOrEqual', 'toBeLessThan', 'toBeLessThanOrEqual']) await both(matcher, a, b);
  for (const args of [[0.1 + 0.2, 0.3], [1, 1.01], [1, 1.001], [1, 1.004], [100, 101, -1], [1, 1.0001, 5], [1, 1.00000001, 5], [Infinity, Infinity], [Infinity, 1], ['a', 1], [1, 'b'], [1, 2, 25], [1e-9, 0, 9]]) await both('toBeCloseTo', ...args);
  for (const [a, b] of [[new Point(1, 2), Point], [new Point3(1, 2, 3), Point], [[], Array], [{}, Point], [1, Number], [null, Point], [Object.create(null), Object], [{}, 'no'], [new Error(''), TypeError], [{}, class {}], [new (class {})(), Object]]) await both('toBeInstanceOf', a, b);
  for (const [a, b] of [['hello', 'ell'], ['hello', 'no'], ['say "ell"', '"ell"'], ['hello', 5], [[1, 2, 3], 2], [[1, 2, 3], 9], [[{ a: 1 }], { a: 1 }], [new Set([1, 'b']), 'b'], [new Set([1]), 2], [null, 1], [undefined, 'a'], ['', '']]) { await both('toContain', a, b); if (typeof a !== 'string') await both('toContainEqual', a, b); }
  await both('toContainEqual', [{ a: 1 }, { b: 2 }], { b: 2 });
  for (const [a, b] of [[[1, 2], 2], [[1, 2], 3], ['abc', 3], ['abc', 1], [{ length: 2 }, 2], [{}, 1], [null, 1], [[1], -1], [[1], '1'], [[1], 1.5], [() => 1, 1]]) await both('toHaveLength', a, b);
  const nested = { a: { b: [{ c: 1 }, { c: undefined }] }, 'x.y': 2, n: null };
  for (const args of [['a.b[0].c'], ['a.b[0].c', 1], ['a.b[0].c', 2], ['a.b[1].c'], ['a.b[1].c', undefined], ['a.b[5].c'], ['a.b[5].c', 1], ['a.z', 3], ['q'], [['x.y']], [['x.y'], 2], [['a', 'b', 0], { c: 1 }], [['a', 'b', 0], { c: 5 }], [[]], [5], [''], ['a.'], ['n.x', 1], ['a.b.length', 2], ['a.b', [{ c: 1 }]]]) await both('toHaveProperty', nested, ...args);
  await both('toHaveProperty', null, 'a'); await both('toHaveProperty', 'text', 'length', 4); await both('toHaveProperty', new Point(1, 2), 'sum', 3); await both('toHaveProperty', new Point(1, 2), 'sum', 4);
  for (const [a, b] of [['hello', 'ell'], ['hello', /l+/], ['hello', /z/], ['hello', 'z'], [5, 'a'], ['a', 5], ['a "b" c', /"b"/], ['a', null], ['line\nline2', /line2$/g]]) await both('toMatch', a, b);
  for (const [a, b] of [[{ a: 1, b: 2 }, { a: 1 }], [{ a: 1, b: { c: 1, d: 2 } }, { b: { c: 2 } }], [{ a: 1 }, { z: 1 }], [[{ a: 1, b: 1 }], [{ a: 1 }]], [[{ a: 1, b: 1 }], [{ a: 2 }]], [[1, 2], [1]], [{ a: [{ x: 1, y: 2 }] }, { a: [{ x: 1 }] }], [{ a: undefined }, { a: undefined }], [{}, { a: undefined }], [new Point(1, 2), { sum: 3 }], [new Point(1, 2), { sum: 4 }], [null, {}], [{}, null], ['a', {}], [{ a: new Date(0), b: 1 }, { a: new Date(0) }], [{ a: new Date(0), b: 1 }, { a: new Date(1) }], [{ a: 'x', b: 1 }, { a: expect.any(Number) }], [circular, { a: 2 }], [{ m: new Map([[1, 2]]), z: 1 }, { m: new Map([[1, 3]]) }]]) await both('toMatchObject', a, b);

  // Of thrown errors, the stacks can't be compared: only errors without one.
  const thrower = value => () => { throw value; };
  const bare = (message, Type = Error) => { const e = new Type(message); e.stack = ''; return e; };
  for (const args of [[], ['part'], ['nothing'], [/pa.t/], [/zz/], [Error], [TypeError], [Point], [new Error('a part of it')], [new Error('other')], [new TypeError('a part of it')], [expect.objectContaining({ message: 'a part of it' })], [expect.objectContaining({ message: 'q' })], [5], [null], [{ message: 'a part of it' }]]) {
    for (const f of [thrower(bare('a part of it')), thrower(bare('a part of it', TypeError)), () => 1, thrower('text part'), thrower({ message: 'part without a name' }), thrower(undefined), thrower(null), thrower(5)]) { await both('toThrow', f, ...args); }
  }
  await both('toThrow', 5); await both('toThrow', 5, 'a'); await both('toThrowError', thrower(bare('x')), 'y');
  const withCause = (m, cause) => { const e = new Error(m, { cause }); e.stack = ''; return e; };
  await both('toThrow', thrower(withCause('m', bare('c1'))), withCause('m', bare('c2')));
  await both('toThrow', thrower(withCause('m', 5)), withCause('m', 5));

  // Promises.
  const promised = async (name, received, use) => check(name, () => use(expect(received)));
  await promised('resolves', Promise.resolve(5), e => e.resolves.toBe(5));
  await promised('resolves wrong', Promise.resolve(5), e => e.resolves.toBe(6));
  await promised('resolves not', Promise.resolve(5), e => e.resolves.not.toBe(5));
  await promised('resolves of rejected', Promise.reject(new Error('no')), e => e.resolves.toBe(5));
  await promised('rejects', Promise.reject(bare('no')), e => e.rejects.toThrow('no'));
  await promised('rejects wrong', Promise.reject(bare('no')), e => e.rejects.toThrow('yes'));
  await promised('rejects not', Promise.reject(bare('no')), e => e.rejects.not.toThrow('no'));
  await promised('rejects of resolved', Promise.resolve({ a: 1 }), e => e.rejects.toThrow('no'));
  await promised('rejects equal', Promise.reject({ code: 1 }), e => e.rejects.toEqual({ code: 2 }));
  await promised('resolves function', () => Promise.resolve(1), e => e.resolves.toEqual(2));
  await promised('resolves no promise', 5, e => e.resolves.toBe(5));
  await promised('rejects no promise', 'x', e => e.rejects.toThrow());

  // Playwright's additions.
  await check('unknown', () => expect(1).toBeFoo());
  await check('not not', () => expect(1).not.not.toBe(1));
  await check('soft', () => expect.soft(1).toBe(2));
  await check('message', () => expect(1, 'my message').toBe(2));
  await check('poll', async () => { let i = 0; await expect.poll(() => ++i, { intervals: [1] }).toBe(3); return i; });
  await check('poll wrong', () => expect.poll(() => 1, { timeout: 60, intervals: [20] }).toBe(3));
  await check('poll not', () => expect.poll(async () => 1, { timeout: 60, intervals: [20], message: 'words' }).not.toBe(1));
  await check('poll slow', () => expect.poll(() => new Promise(() => {}), { timeout: 50 }).toBe(1));
  await check('poll throws', () => expect.poll(() => { throw new Error('in it'); }, { timeout: 50 }).toBe(1));
  await check('poll value', () => expect.poll(5).toBe(5));
  await check('poll web', () => expect.poll(() => 5).toBeVisible());
  await check('poll resolves', () => expect.poll(() => 5).resolves.toBe(5));
  await check('toPass', async () => { let i = 0; await expect(() => { if (++i < 3) throw new Error('later'); }).toPass({ intervals: [1] }); });
  await check('toPass wrong', () => expect(() => { expect(1).toBe(2); }).toPass({ timeout: 50, intervals: [10] }));
  await check('toPass not', () => expect(() => {}).not.toPass({ timeout: 50, intervals: [10] }));
  await check('toPass slow', () => expect(() => new Promise(() => {})).toPass({ timeout: 50 }));
  await check('web on value', () => expect(5).toBeVisible());
  await check('page on value', () => expect({}).toHaveURL('/'));
  await check('screenshot without a test', () => expect({}).toHaveScreenshot());
  await check('snapshot without a test', () => expect('a').toMatchSnapshot());
  await check('aria without a test', () => expect({}).toMatchAriaSnapshot(''));
  const extended = expect.extend({
    toBeEven(received) { return { pass: received % 2 === 0, message: () => `${this.utils.matcherHint('toBeEven', undefined, undefined, { isNot: this.isNot })} ${this.utils.printReceived(received)} ${this.isNot} ${this.promise} ${this.timeout}` }; },
    async toBeLater(received, expected) { await 1; return { pass: received === expected, message: () => 'late' }; },
    toBeBad() { return 5; },
    toUseEquals(a, b) { return { pass: this.equals(a, b), message: () => '' }; },
    toBeSilent() { return { pass: false }; },
  });
  for (const e of [extended, expect]) {
    await check('even', () => e(2).toBeEven()); await check('odd', () => e(3).toBeEven()); await check('not even', () => e(2).not.toBeEven());
    await check('later', () => e(2).toBeLater(3)); await check('bad', () => e(2).toBeBad()); await check('equals', () => e(2).toUseEquals(2)); await check('silent', () => e(2).toBeSilent());
    await check('resolves custom', () => e(Promise.resolve(3)).resolves.toBeEven());
  }
  await check('asymmetric custom', () => expect({ a: 3 }).toEqual({ a: extended.toBeEven() }));
  await check('asymmetric custom not', () => expect({ a: 2 }).toEqual({ a: extended.not.toBeEven(1, 'b') }));
  await check('configured', () => extended.configure({ timeout: 77, message: 'm' })(3).toBeEven());
  await check('extend twice', () => extended.extend({ toBeEven: () => ({ pass: false, message: () => 'second' }) })(2).toBeEven());
  await check('first again', () => extended(2).toBeEven());
  await check('any()', () => expect.any());
  await check('arrayContaining(5)', () => expect([1]).toEqual(expect.arrayContaining(5)));
  await check('objectContaining(5)', () => expect({}).toEqual(expect.objectContaining(5)));
  await check('stringContaining(5)', () => expect.stringContaining(5));
  await check('stringMatching(5)', () => expect.stringMatching(5));
  await check('closeTo(a)', () => expect.closeTo('a'));
}
