/** Jest's matchers for values, with its messages. (MIT, © Meta Platforms, Inc.; see NOTICE.) */
import { codeFrame } from '../client/codeframe.ts';
import { dim, green, inverse, red } from '../client/colors.ts';
import { framesOf } from '../client/stack.ts';
import { customTesters } from './asymmetric.ts';
import { arrayBufferEquality, equals, getPath, isError, iterableEquality, objectSubset, pathAsArray, sparseArrayEquality, subsetEquality, typeEquality } from './equals.ts';
import type { Tester } from './equals.ts';
import { getType, isPrimitive } from './format.ts';
import { ensureExpectedIsNonNegativeInteger, ensureNoExpected, ensureNumbers, getLabelPrinter, matcherErrorMessage, matcherHint, printDiffOrStringify, printExpected, printReceived, printWithType, stringify, suggestToContainEqual } from './utils.ts';
import type { HintOptions } from './utils.ts';

const N = globalThis.__blinkrun;

export interface State { isNot: boolean; promise: string; utils: any; timeout?: number; [name: string]: any }
export interface MatcherResult { pass: boolean; message?: () => string; name?: string; actual?: any; expected?: any; log?: string[]; timeout?: number; suggestedRebaseline?: string }

const deep = (): Tester[] => [...customTesters, iterableEquality];
const strict = (): Tester[] => [...customTesters, iterableEquality, typeEquality, sparseArrayEquality, arrayBufferEquality];
const hintOf = (state: State, comment?: string): HintOptions => ({ comment, isNot: state.isNot, promise: state.promise });
const wrongArgument = (Type: any, name: string, o: HintOptions, expected: string | undefined, side: 'expected' | 'received', what: string, value: any): Error =>
  new Type(matcherErrorMessage(matcherHint(name, undefined, expected, o), `${side === 'expected' ? green('expected') : red('received')} ${what}`, side === 'expected' ? printWithType('Expected', value, printExpected) : printWithType('Received', value, printReceived)));

const escaped = (text: string): string => text.replaceAll(/"|\\/g, '\\$&');
export const receivedWithMark = (text: string, start: number, length: number): string => red(`"${escaped(text.slice(0, start))}${inverse(escaped(text.slice(start, start + length)))}${escaped(text.slice(start + length))}"`);
export const receivedWithMatch = (text: string, match: RegExpExecArray | null): string => (match === null ? printReceived(text) : receivedWithMark(text, match.index, match[0].length));
const arrayWithMark = (list: any[], at: number): string => red(`[${list.map((item, i) => (i === at ? inverse(stringify(item)) : stringify(item))).join(', ')}]`);

const constructorLine = (label: string, type: any, isNot: boolean, isExpected: boolean): string =>
  typeof type.name !== 'string' ? `${label} name is not a string` : !type.name ? `${label} name is an empty string` : `${label}: ${isNot ? (isExpected ? 'not ' : '    ') : ''}${(isExpected ? green : red)(type.name)}`;
const receivedConstructorNot = (label: string, received: any, expected: any): string =>
  typeof expected.name === 'string' && expected.name && typeof received.name === 'string' && received.name
    ? `${constructorLine(label, received, true, false)} ${Object.getPrototypeOf(received) === expected ? 'extends' : 'extends … extends'} ${green(expected.name)}\n`
    : `${constructorLine(label, received, false, false)}\n`;

/** Matchers of the received value alone. */
function unary(name: string, test: (received: any) => boolean) {
  return function (this: State, received: any, expected: any): MatcherResult {
    const o = hintOf(this);
    ensureNoExpected(expected, name, o);
    return { message: () => `${matcherHint(name, undefined, '', o)}\n\nReceived: ${printReceived(received)}`, pass: test(received) };
  };
}
function compare(name: string, sign: string, test: (received: any, expected: any) => boolean) {
  return function (this: State, received: any, expected: any): MatcherResult {
    const o = hintOf(this);
    ensureNumbers(received, expected, name, o);
    return { message: () => `${matcherHint(name, undefined, undefined, o)}\n\nExpected:${o.isNot ? ' not' : ''} ${sign} ${printExpected(expected)}\nReceived:${o.isNot ? '    ' : ''} ${' '.repeat(sign.length)} ${printReceived(received)}`, pass: test(received, expected) };
  };
}
function deepEqual(name: string, testers: () => Tester[], isStrict: boolean) {
  return function (this: State, received: any, expected: any): MatcherResult {
    const o = hintOf(this, 'deep equality'), pass = equals(received, expected, testers(), isStrict);
    return {
      actual: received, expected, name, pass,
      message: () => `${matcherHint(name, undefined, undefined, o)}\n\n` + (pass
        ? `Expected: not ${printExpected(expected)}\n${stringify(expected) === stringify(received) ? '' : `Received:     ${printReceived(received)}`}`
        : printDiffOrStringify(expected, received, 'Expected', 'Received', false)),
    };
  };
}

export const jestMatchers: Record<string, (this: State, received: any, ...args: any[]) => MatcherResult> = {
  toBe(received, expected) {
    const o = hintOf(this, 'Object.is equality'), pass = Object.is(received, expected);
    return {
      actual: received, expected, name: 'toBe', pass,
      message: () => {
        const hint = matcherHint('toBe', undefined, undefined, o);
        if (pass) return `${hint}\n\nExpected: not ${printExpected(expected)}`;
        const type = getType(expected);
        const better = type === 'map' || type === 'set' ? null : equals(received, expected, strict(), true) ? 'toStrictEqual' : equals(received, expected, deep()) ? 'toEqual' : null;
        return `${hint}\n\n${better ? `${dim(`If it should pass with deep equality, replace "toBe" with "${better}"`)}\n\n` : ''}${printDiffOrStringify(expected, received, 'Expected', 'Received', false)}`;
      },
    };
  },
  toBeCloseTo(received, expected, precision = 2) {
    const isNot = this.isNot, o: HintOptions = { ...hintOf(this), secondArgument: arguments.length === 3 ? 'precision' : undefined, secondArgumentColor: text => text };
    if (typeof expected !== 'number') throw wrongArgument(TypeError, 'toBeCloseTo', o, undefined, 'expected', 'value must be a number', expected);
    if (typeof received !== 'number') throw wrongArgument(TypeError, 'toBeCloseTo', o, undefined, 'received', 'value must be a number', received);
    let pass = false, limit = 0, difference = 0;
    if (Math.abs(received) === Infinity && received === expected) pass = true;
    else { limit = 10 ** -precision / 2; difference = Math.abs(expected - received); pass = difference < limit; }
    const closeness = () => {
      const shown = stringify(difference), most = shown.includes('e') ? limit.toExponential(0) : precision >= 0 && precision < 20 ? limit.toFixed(precision + 1) : stringify(limit);
      return `Expected precision:  ${isNot ? '    ' : ''}  ${stringify(precision)}\nExpected difference: ${isNot ? 'not ' : ''}< ${green(most)}\nReceived difference: ${isNot ? '    ' : ''}  ${red(shown)}`;
    };
    return {
      pass,
      message: () => `${matcherHint('toBeCloseTo', undefined, undefined, o)}\n\n` + (pass
        ? `Expected: not ${printExpected(expected)}\n${difference === 0 ? '' : `Received:     ${printReceived(received)}\n\n${closeness()}`}`
        : `Expected: ${printExpected(expected)}\nReceived: ${printReceived(received)}\n\n${closeness()}`),
    };
  },
  toBeDefined: unary('toBeDefined', value => value !== undefined),
  toBeFalsy: unary('toBeFalsy', value => !value),
  toBeNaN: unary('toBeNaN', value => Number.isNaN(value)),
  toBeNull: unary('toBeNull', value => value === null),
  toBeTruthy: unary('toBeTruthy', value => !!value),
  toBeUndefined: unary('toBeUndefined', value => value === undefined),
  toBeGreaterThan: compare('toBeGreaterThan', '>', (a, b) => a > b),
  toBeGreaterThanOrEqual: compare('toBeGreaterThanOrEqual', '>=', (a, b) => a >= b),
  toBeLessThan: compare('toBeLessThan', '<', (a, b) => a < b),
  toBeLessThanOrEqual: compare('toBeLessThanOrEqual', '<=', (a, b) => a <= b),
  toBeInstanceOf(received, expected) {
    const o = hintOf(this);
    if (typeof expected !== 'function') throw wrongArgument(TypeError, 'toBeInstanceOf', o, undefined, 'expected', 'value must be a function', expected);
    const pass = received instanceof expected, type = received?.constructor;
    return {
      pass,
      message: () => `${matcherHint('toBeInstanceOf', undefined, undefined, o)}\n\n${constructorLine('Expected constructor', expected, pass, true)}\n` + (pass
        ? (typeof type === 'function' && type !== expected ? receivedConstructorNot('Received constructor', type, expected) : '')
        : isPrimitive(received) || Object.getPrototypeOf(received) === null ? `\nReceived value has no prototype\nReceived value: ${printReceived(received)}`
          : typeof type === 'function' ? `${constructorLine('Received constructor', type, false, false)}\n` : `\nReceived value: ${printReceived(received)}`),
    };
  },
  toContain(received, expected) {
    const isNot = this.isNot, o = hintOf(this, 'indexOf');
    if (received == null) throw wrongArgument(Error, 'toContain', o, undefined, 'received', 'value must not be null nor undefined', received);
    if (typeof received === 'string') {
      if (typeof expected !== 'string') throw new TypeError(matcherErrorMessage(matcherHint('toContain', received, String(expected), o), `${green('expected')} value must be a string if ${red('received')} value is a string`, printWithType('Expected', expected, printExpected) + '\n' + printWithType('Received', received, printReceived)));
      const at = received.indexOf(expected), label = getLabelPrinter('Expected substring', 'Received string');
      return { pass: at !== -1, message: () => `${matcherHint('toContain', undefined, undefined, o)}\n\n${label('Expected substring')}${isNot ? 'not ' : ''}${printExpected(expected)}\n${label('Received string')}${isNot ? '    ' : ''}${isNot ? receivedWithMark(received, at, expected.length) : printReceived(received)}` };
    }
    const list = [...received], at = list.indexOf(expected);
    return { pass: at !== -1, message: () => contained('toContain', o, received, expected, at) + (!isNot && list.some(item => equals(item, expected, deep())) ? `\n\n${suggestToContainEqual()}` : '') };
  },
  toContainEqual(received, expected) {
    const o = hintOf(this, 'deep equality');
    if (received == null) throw wrongArgument(Error, 'toContainEqual', o, undefined, 'received', 'value must not be null nor undefined', received);
    const at = [...received].findIndex(item => equals(item, expected, deep()));
    return { pass: at !== -1, message: () => contained('toContainEqual', o, received, expected, at) };
  },
  toEqual: deepEqual('toEqual', deep, false),
  toStrictEqual: deepEqual('toStrictEqual', strict, true),
  toHaveLength(received, expected) {
    const isNot = this.isNot, o = hintOf(this);
    if (typeof received?.length !== 'number') throw wrongArgument(TypeError, 'toHaveLength', o, undefined, 'received', 'value must have a length property whose value must be a number', received);
    ensureExpectedIsNonNegativeInteger(expected, 'toHaveLength', o);
    return {
      pass: received.length === expected,
      message: () => {
        const value = `Received ${getType(received)}`, label = getLabelPrinter('Expected length', 'Received length', value);
        return `${matcherHint('toHaveLength', undefined, undefined, o)}\n\n${label('Expected length')}${isNot ? 'not ' : ''}${printExpected(expected)}\n${isNot ? '' : `${label('Received length')}${printReceived(received.length)}\n`}${label(value)}${isNot ? '    ' : ''}${printReceived(received)}`;
      },
    };
  },
  toHaveProperty(received, path, expected) {
    const given = arguments.length === 3, o: HintOptions = { ...hintOf(this), secondArgument: given ? 'value' : '' };
    if (received == null) throw wrongArgument(Error, 'toHaveProperty', o, 'path', 'received', 'value must not be null nor undefined', received);
    const type = getType(path);
    if (type !== 'string' && type !== 'array') throw wrongArgument(Error, 'toHaveProperty', o, 'path', 'expected', 'path must be a string or array', path);
    const length = typeof path === 'string' ? pathAsArray(path).length : path.length;
    if (type === 'array' && length === 0) throw wrongArgument(Error, 'toHaveProperty', o, 'path', 'expected', 'path must not be an empty array', path);
    const { lastTraversedObject, endPropIsDefined, hasEndProp, value, traversedPath } = getPath(received, path);
    const whole = traversedPath.length === length, shown = whole ? value : lastTraversedObject;
    const pass = given && endPropIsDefined ? equals(value, expected, deep()) : !!hasEndProp;
    return {
      pass,
      message: () => {
        const hint = matcherHint('toHaveProperty', undefined, 'path', o);
        if (pass) return `${hint}\n\n` + (given
          ? `Expected path: ${printExpected(path)}\n\nExpected value: not ${printExpected(expected)}${stringify(expected) === stringify(shown) ? '' : `\nReceived value:     ${printReceived(shown)}`}`
          : `Expected path: not ${printExpected(path)}\n\nReceived value: ${printReceived(shown)}`);
        return `${hint}\n\nExpected path: ${printExpected(path)}\n` + (whole
          ? `\n${printDiffOrStringify(expected, shown, 'Expected value', 'Received value', false)}`
          : `Received path: ${printReceived(type === 'array' || !traversedPath.length ? traversedPath : traversedPath.join('.'))}\n\n${given ? `Expected value: ${printExpected(expected)}\n` : ''}Received value: ${printReceived(shown)}`);
      },
    };
  },
  toMatch(received, expected) {
    const o = hintOf(this), text = typeof expected === 'string';
    if (typeof received !== 'string') throw wrongArgument(TypeError, 'toMatch', o, undefined, 'received', 'value must be a string', received);
    if (!text && !(expected && typeof expected.test === 'function')) throw wrongArgument(Error, 'toMatch', o, undefined, 'expected', 'value must be a string or regular expression', expected);
    const pass = text ? received.includes(expected) : new RegExp(expected).test(received);
    return {
      pass,
      message: () => {
        const hint = matcherHint('toMatch', undefined, undefined, o);
        if (pass) return text
          ? `${hint}\n\nExpected substring: not ${printExpected(expected)}\nReceived string:        ${receivedWithMark(received, received.indexOf(expected), expected.length)}`
          : `${hint}\n\nExpected pattern: not ${printExpected(expected)}\nReceived string:      ${receivedWithMatch(received, typeof expected.exec === 'function' ? expected.exec(received) : null)}`;
        const name = `Expected ${text ? 'substring' : 'pattern'}`, label = getLabelPrinter(name, 'Received string');
        return `${hint}\n\n${label(name)}${printExpected(expected)}\n${label('Received string')}${printReceived(received)}`;
      },
    };
  },
  toMatchObject(received, expected) {
    const o = hintOf(this);
    if (typeof received !== 'object' || received === null) throw wrongArgument(Error, 'toMatchObject', o, undefined, 'received', 'value must be a non-null object', received);
    if (typeof expected !== 'object' || expected === null) throw wrongArgument(Error, 'toMatchObject', o, undefined, 'expected', 'value must be a non-null object', expected);
    const pass = equals(received, expected, [...deep(), subsetEquality]);
    return {
      pass,
      message: () => `${matcherHint('toMatchObject', undefined, undefined, o)}\n\n` + (pass
        ? `Expected: not ${printExpected(expected)}${stringify(expected) === stringify(received) ? '' : `\nReceived:     ${printReceived(received)}`}`
        : printDiffOrStringify(expected, objectSubset(received, expected, customTesters), 'Expected', 'Received', false)),
    };
  },
  toThrow(received, expected) { return toThrow(this, received, expected); },
};
function contained(name: string, o: HintOptions, received: any, expected: any, at: number): string {
  const value = `Received ${getType(received)}`, label = getLabelPrinter('Expected value', value);
  return `${matcherHint(name, undefined, undefined, o)}\n\n${label('Expected value')}${o.isNot ? 'not ' : ''}${printExpected(expected)}\n${label(value)}${o.isNot ? '    ' : ''}${o.isNot && Array.isArray(received) ? arrayWithMark(received, at) : printReceived(received)}`;
}

// ----------------------------------------------------------------------------------------------------------- toThrow

interface Thrown { hasMessage: boolean; isError: boolean; message: string; value: any }
function thrownOf(value: any): Thrown {
  const hasMessage = value != null && typeof value.message === 'string';
  return { hasMessage, isError: hasMessage && typeof value.name === 'string' && typeof value.stack === 'string', message: hasMessage ? value.message : String(value), value };
}
function toThrow(state: State, received: any, expected: any): MatcherResult {
  const o = hintOf(state);
  let thrown: Thrown | null = null;
  if (state.promise && isError(received)) thrown = thrownOf(received);
  else if (typeof received === 'function') { try { received(); } catch (error) { thrown = thrownOf(error); } }
  else if (!state.promise) throw wrongArgument(Error, 'toThrow', o, expected === undefined ? '' : 'expected', 'received', 'value must be a function', received);

  const hint = (argument?: string) => `${matcherHint('toThrow', undefined, argument, o)}\n\n`, nothing = 'Received function did not throw';
  const line = (label: string, text: string) => `${label}${text}\n`;
  const message = (label: string, mark?: any) => {
    const text = thrown!.message, at = typeof mark === 'string' ? text.indexOf(mark) : -1;
    return line(label, at >= 0 ? receivedWithMark(text, at, mark.length) : mark instanceof RegExp ? receivedWithMatch(text, mark.exec(text)) : printReceived(text));
  };
  const name = (label: string) => (thrown!.isError ? line(label, printReceived(thrown!.value.name)) : '');
  const value = (label: string) => (thrown!.isError ? '' : line(label, printReceived(thrown!.value)));
  const stack = () => (thrown?.isError ? stackText(thrown.value) : '');

  if (expected === undefined) {
    return { pass: thrown !== null, message: () => hint('') + (!thrown ? nothing : thrown.hasMessage ? name('Error name:    ') + message('Error message: ') + stack() : value('Thrown value: ')) };
  }
  if (typeof expected === 'function') {
    const pass = thrown !== null && thrown.value instanceof expected, type = thrown?.value?.constructor;
    return {
      pass,
      message: () => {
        const received = () => (thrown!.hasMessage ? message('Received message: ') + stack() : value('Received value: '));
        if (pass) return `${hint()}${constructorLine('Expected constructor', expected, true, true)}\n${typeof type === 'function' && type !== expected ? receivedConstructorNot('Received constructor', type, expected) : ''}\n${received()}`;
        return `${hint()}${constructorLine('Expected constructor', expected, false, true)}\n${!thrown ? `\n${nothing}` : `${typeof type === 'function' ? `${constructorLine('Received constructor', type, false, false)}\n` : ''}\n${received()}`}`;
      },
    };
  }
  if (typeof expected === 'string' || (expected !== null && typeof expected.test === 'function')) {
    const text = typeof expected === 'string', pass = thrown !== null && (text ? thrown.message.includes(expected) : expected.test(thrown.message));
    const label = text ? 'Expected substring: ' : 'Expected pattern: ', width = label.length;
    return {
      pass,
      message: () => pass
        ? `${hint()}${line(`${label}not `, printExpected(expected))}${thrown!.hasMessage ? message('Received message: '.padEnd(width + 4), expected) + stack() : value('Received value: '.padEnd(width + 4))}`
        : `${hint()}${line(label, printExpected(expected))}${!thrown ? `\n${nothing}` : thrown.hasMessage ? message('Received message: '.padEnd(width)) + stack() : value('Received value: '.padEnd(width))}`,
    };
  }
  if (expected !== null && typeof expected.asymmetricMatch === 'function') {
    const pass = thrown !== null && expected.asymmetricMatch(thrown.value);
    return { pass, message: () => `${hint()}${line(`Expected asymmetric matcher: ${pass ? 'not ' : ''}`, printExpected(expected))}\n${!thrown ? nothing : thrown.hasMessage ? name('Received name:    ') + message('Received message: ') + stack() : value('Thrown value: ')}` };
  }
  if (expected !== null && typeof expected === 'object') {
    const wanted = messageAndCause(expected), got = thrown === null ? null : messageAndCause(thrown.value);
    const pass = thrown !== null && thrown.message === expected.message && got === wanted && (!(thrown.isError && expected instanceof Error) || expected.constructor.name === Error.name || thrown.value instanceof expected.constructor);
    const what = (error: any) => (error.cause === undefined ? 'message' : 'message and cause'), label = `Expected ${what(expected)}: `;
    return {
      pass,
      message: () => pass
        ? `${hint()}${line(`${label}not `, printExpected(wanted))}${thrown!.hasMessage ? stack() : value('Received value:       ')}`
        : hint() + (!thrown ? `${line(label, printExpected(wanted))}\n${nothing}` : thrown.hasMessage ? `${printDiffOrStringify(wanted, got, `Expected ${what(expected)}`, `Received ${what(thrown.value)}`, true)}\n${stack()}` : line(label, printExpected(wanted)) + value('Received value:   ')),
    };
  }
  throw wrongArgument(Error, 'toThrow', o, undefined, 'expected', 'value must be a string or regular expression or class or error', expected);
}
function messageAndCause(error: any): string {
  if (!error.cause) return error.message;
  const plain = (value: any): any => {
    if (value === null || typeof value !== 'object') return value;
    const result: any = {};
    for (const key of Object.getOwnPropertyNames(value).sort()) if (key !== 'stack' && key !== 'fileName' && key !== 'lineNumber') result[key] = key === 'cause' ? plain(value.cause) : value[key];
    return result;
  };
  const seen = new WeakSet();
  return JSON.stringify(plain(error), (_, value) => {
    if (value !== null && typeof value === 'object') { if (seen.has(value)) return; seen.add(value); }
    return typeof value === 'bigint' || value === undefined ? String(value) : value;
  });
}
/** The error's place in the source and its stack, paths from the working directory. */
function stackText(error: any): string {
  const path = N.requireModule('blinkrun:node/path.ts'), fs = N.requireModule('blinkrun:node/fs.ts'), cwd = N.requireModule('blinkrun:node/process.ts').default.cwd();
  const frames = framesOf({ stack: error.stack });
  if (!frames.length) return '';
  let frame = '';
  const top = frames.find(f => !f.file.includes('/node_modules/'));
  if (top) { try { frame = `\n${codeFrame(fs.readFileSync(top.file, 'utf8'), top.line, top.column).replaceAll(/^(?!$)/gm, '    ')}\n`; } catch { /* the file is gone: no frame */ } }
  return `${frame}\n${frames.map(f => `      ${dim(`at ${f.function ? `${f.function} (` : ''}`)}${path.relative(cwd, f.file)}${dim(`:${f.line}:${f.column}${f.function ? ')' : ''}`)}`).join('\n')}`;
}
