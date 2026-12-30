import { deepEqual as equal } from './equal.ts';
import { inspect } from './inspect.ts';

export class AssertionError extends Error {
  code = 'ERR_ASSERTION'; actual: any; expected: any; operator: any; generatedMessage: boolean;
  constructor(options: any) {
    super(options.message ?? `${inspect(options.actual)} ${options.operator} ${inspect(options.expected)}`);
    this.name = 'AssertionError';
    this.generatedMessage = options.message === undefined;
    this.actual = options.actual;
    this.expected = options.expected;
    this.operator = options.operator;
  }
}
function check(pass: any, actual: any, expected: any, operator: string, message: any, normal: string) {
  if (pass) return;
  if (message instanceof Error) throw message;
  const error = new AssertionError({ actual, expected, operator, message: message ?? normal });
  error.generatedMessage = message === undefined;
  throw error;
}
const both = (title: string, a: any, b: any) => `${title}\n\n${inspect(a)} !== ${inspect(b)}\n`;
const diff = (title: string, a: any, b: any) => `${title}\n+ actual - expected\n\n+ ${inspect(a).replaceAll('\n', '\n+ ')}\n- ${inspect(b).replaceAll('\n', '\n- ')}\n`;

const assert: any = (value: any, message?: any) => check(value, value, true, '==', message, 'The expression evaluated to a falsy value');
export const ok = (value: any, message?: any) => check(value, value, true, '==', message, 'The expression evaluated to a falsy value');
function matches(error: any, expected: any): boolean {
  if (typeof expected === 'function') return expected.prototype !== undefined && error instanceof expected ? true : Error.isPrototypeOf(expected) ? false : expected.call({}, error) === true;
  if (expected instanceof RegExp) return expected.test(String(error));
  return Object.keys(expected).concat(expected instanceof Error ? ['name', 'message'] : []).every(key => (expected[key] instanceof RegExp && typeof error[key] === 'string' ? expected[key].test(error[key]) : equal(error[key], expected[key], true)));
}
function caught(threw: boolean, error: any, expected: any, message: any, what: string) {
  if (typeof expected === 'string') { message = expected; expected = undefined; }
  if (!threw) check(false, undefined, expected, what, message, `Missing expected ${what === 'rejects' ? 'rejection' : 'exception'}${expected?.name ? ` (${expected.name})` : ''}.`);
  if (expected !== undefined && !matches(error, expected)) { if (typeof expected === 'function' || message === undefined && expected instanceof RegExp === false && typeof expected !== 'object') throw error; check(false, error, expected, what, message, `The error did not match the expected one. Received:\n\n${inspect(error)}`); }
}
Object.assign(assert, {
  ok, AssertionError,
  fail(message: any = 'Failed') { check(false, undefined, undefined, 'fail', message, 'Failed'); },
  equal: (a: any, b: any, m?: any) => check(a == b || (a !== a && b !== b), a, b, '==', m, `${inspect(a)} == ${inspect(b)}`),
  notEqual: (a: any, b: any, m?: any) => check(a != b, a, b, '!=', m, `${inspect(a)} != ${inspect(b)}`),
  strictEqual: (a: any, b: any, m?: any) => check(Object.is(a, b), a, b, 'strictEqual', m, both('Expected values to be strictly equal:', a, b)),
  notStrictEqual: (a: any, b: any, m?: any) => check(!Object.is(a, b), a, b, 'notStrictEqual', m, `Expected "actual" to be strictly unequal to: ${inspect(b)}`),
  deepEqual: (a: any, b: any, m?: any) => check(equal(a, b, false), a, b, 'deepEqual', m, diff('Expected values to be loosely deep-equal:', a, b)),
  notDeepEqual: (a: any, b: any, m?: any) => check(!equal(a, b, false), a, b, 'notDeepEqual', m, `Expected "actual" not to be loosely deep-equal to: ${inspect(b)}`),
  deepStrictEqual: (a: any, b: any, m?: any) => check(equal(a, b, true), a, b, 'deepStrictEqual', m, diff('Expected values to be strictly deep-equal:', a, b)),
  notDeepStrictEqual: (a: any, b: any, m?: any) => check(!equal(a, b, true), a, b, 'notDeepStrictEqual', m, `Expected "actual" not to be strictly deep-equal to: ${inspect(b)}`),
  match: (text: any, pattern: any, m?: any) => check(typeof text === 'string' && pattern.test(text), text, pattern, 'match', m, `The input did not match the regular expression ${pattern}. Input:\n\n${inspect(text)}\n`),
  doesNotMatch: (text: any, pattern: any, m?: any) => check(!pattern.test(text), text, pattern, 'doesNotMatch', m, `The input was expected to not match the regular expression ${pattern}. Input:\n\n${inspect(text)}\n`),
  throws(run: any, expected?: any, message?: any) { let threw = false, error: any; try { run(); } catch (e) { threw = true; error = e; } caught(threw, error, expected, message, 'throws'); },
  doesNotThrow(run: any, message?: any) { try { run(); } catch (error: any) { check(false, error, undefined, 'doesNotThrow', undefined, `Got unwanted exception.\nActual message: "${error?.message}"${typeof message === 'string' ? ` ${message}` : ''}`); } },
  async rejects(run: any, expected?: any, message?: any) { let threw = false, error: any; try { await (typeof run === 'function' ? run() : run); } catch (e) { threw = true; error = e; } caught(threw, error, expected, message, 'rejects'); },
  async doesNotReject(run: any) { try { await (typeof run === 'function' ? run() : run); } catch (error: any) { check(false, error, undefined, 'doesNotReject', undefined, `Got unwanted rejection.\nActual message: "${error?.message}"`); } },
  ifError(value: any) { if (value !== null && value !== undefined) throw value instanceof Error ? value : new AssertionError({ actual: value, expected: null, operator: 'ifError', message: `ifError got unwanted exception: ${inspect(value)}` }); },
});
export const strict: any = Object.assign((value: any, message?: any) => assert(value, message), assert, { equal: assert.strictEqual, notEqual: assert.notStrictEqual, deepEqual: assert.deepStrictEqual, notDeepEqual: assert.notDeepStrictEqual });
strict.strict = strict;
assert.strict = strict;
export const { fail, equal: equalLoose, notEqual, strictEqual, notStrictEqual, deepEqual, notDeepEqual, deepStrictEqual, notDeepStrictEqual, match, doesNotMatch, throws, doesNotThrow, rejects, doesNotReject, ifError } = assert;
export { equalLoose as equal };
export default assert;
