/** What matchers write their messages with: Jest's `this.utils`. (MIT, © Meta Platforms, Inc.; see NOTICE.) */
import { bold, dim, green, inverse, red } from '../client/colors.ts';
import { library } from '../node/errors.ts';
import type { Diff, DiffOptions } from './diff.ts';
import { iterableEquality, subsetEquality } from './equals.ts';
import { format, formatOptions, getType, isPrimitive } from './format.ts';

export const EXPECTED_COLOR = green, RECEIVED_COLOR = red, INVERTED_COLOR = inverse, BOLD_WEIGHT = bold, DIM_COLOR = dim;
const toContainEqual = 'Looks like you wanted to test for object/array equality with the stricter `toContain` matcher. You probably need to use `toContainEqual` instead.';
export const suggestToContainEqual = (): string => dim(toContainEqual);

export function stringify(value: any, maxDepth = 10, maxWidth = 10): string {
  let text: string;
  try { text = format(value, formatOptions({ maxDepth, maxWidth, min: true })); } catch { text = format(value, formatOptions({ callToJSON: false, maxDepth, maxWidth, min: true })); }
  if (text.length >= 10000 && maxDepth > 1) return stringify(value, Math.floor(maxDepth / 2), maxWidth);
  return text.length >= 10000 && maxWidth > 1 ? stringify(value, maxDepth, Math.floor(maxWidth / 2)) : text;
}
const spacesShown = (text: string): string => text.replaceAll(/\s+$/gm, spaces => '·'.repeat(spaces.length));
export const highlightTrailingWhitespace = (text: string): string => text.replaceAll(/\s+$/gm, inverse);
export const printReceived = (value: any): string => red(spacesShown(stringify(value)));
export const printExpected = (value: any): string => green(spacesShown(stringify(value)));
export function printWithType(name: string, value: any, print: (value: any) => string): string {
  const type = getType(value);
  return (type !== 'null' && type !== 'undefined' ? `${name} has type:  ${type}\n` : '') + `${name} has value: ${print(value)}`;
}

export interface HintOptions { comment?: string; expectedColor?: (text: string) => string; isDirectExpectCall?: boolean; isNot?: boolean; promise?: string; receivedColor?: (text: string) => string; secondArgument?: string; secondArgumentColor?: (text: string) => string }
/** `expect(received).not.toBe(expected) // Object.is equality` */
export function matcherHint(name: string, received = 'received', expected = 'expected', o: HintOptions = {}): string {
  let hint = '', pending = 'expect';
  if (!o.isDirectExpectCall && received !== '') { hint += dim(`${pending}(`) + (o.receivedColor ?? red)(received); pending = ')'; }
  if (o.promise) { hint += dim(`${pending}.`) + o.promise; pending = ''; }
  if (o.isNot) { hint += `${dim(`${pending}.`)}not`; pending = ''; }
  if (name.includes('.')) pending += name; else { hint += dim(`${pending}.`) + name; pending = ''; }
  if (expected === '') pending += '()';
  else {
    hint += dim(`${pending}(`) + (o.expectedColor ?? green)(expected);
    if (o.secondArgument) hint += dim(', ') + (o.secondArgumentColor ?? green)(o.secondArgument);
    pending = ')';
  }
  if (o.comment) pending += ` // ${o.comment}`;
  return pending ? hint + dim(pending) : hint;
}
export const matcherErrorMessage = (hint: string, generic: string, specific?: string): string => `${hint}\n\n${bold('Matcher error')}: ${generic}${typeof specific === 'string' ? `\n\n${specific}` : ''}`;

const argumentError = (value: any, name: string, options: any, expected: string | undefined, message: string, side: 'Expected' | 'Received'): Error =>
  new Error(matcherErrorMessage(matcherHint((options ? '' : '[.not]') + name, undefined, expected, options), message, printWithType(side, value, side === 'Expected' ? printExpected : printReceived)));
export function ensureNoExpected(value: any, name: string, options?: HintOptions) { if (value !== undefined) throw argumentError(value, name, options, '', 'this matcher must not have an expected argument', 'Expected'); }
const isNumber = (value: any) => typeof value === 'number' || typeof value === 'bigint';
export function ensureActualIsNumber(value: any, name: string, options?: HintOptions) { if (!isNumber(value)) throw argumentError(value, name, options, undefined, `${red('received')} value must be a number or bigint`, 'Received'); }
export function ensureExpectedIsNumber(value: any, name: string, options?: HintOptions) { if (!isNumber(value)) throw argumentError(value, name, options, undefined, `${green('expected')} value must be a number or bigint`, 'Expected'); }
export function ensureNumbers(actual: any, expected: any, name: string, options?: HintOptions) { ensureActualIsNumber(actual, name, options); ensureExpectedIsNumber(expected, name, options); }
export function ensureExpectedIsNonNegativeInteger(value: any, name: string, options?: HintOptions) { if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0) throw argumentError(value, name, options, undefined, `${green('expected')} value must be a non-negative integer`, 'Expected'); }

export function getLabelPrinter(...labels: string[]): (label: string) => string {
  const width = Math.max(...labels.map(label => label.length));
  return label => `${label}: ${' '.repeat(width - label.length)}`;
}
const numbers = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen'];
export const pluralize = (word: string, count: number): string => `${numbers[count] || count} ${word}${count === 1 ? '' : 's'}`;

function worthADiff(a: any, b: any): boolean {
  const type = getType(a);
  if (type !== getType(b)) return false;
  if (isPrimitive(a)) return typeof a === 'string' && !!a && !!b && (a.includes('\n') || b.includes('\n'));
  return !(type === 'date' || type === 'function' || type === 'regexp' || (a instanceof Error && b instanceof Error) || (type === 'object' && typeof b.asymmetricMatch === 'function'));
}
/** Only failures compare texts: the module loads then. */
const differ = (): typeof import('./diff.ts') => library('expect/diff.ts');
const sideOf = (diffs: Diff[], kind: number, marked: boolean): string => diffs.reduce((text, [k, part]) => text + (k === 0 ? part : k === kind ? (marked ? inverse(part) : part) : ''), '');
export function printDiffOrStringify(expected: any, received: any, expectedLabel: string, receivedLabel: string, expand: boolean): string {
  const label = getLabelPrinter(expectedLabel, receivedLabel);
  const options: DiffOptions = { aAnnotation: expectedLabel, bAnnotation: receivedLabel, expand, includeChangeCounts: true };
  if (typeof expected === 'string' && typeof received === 'string' && expected && received && expected.length <= 20000 && received.length <= 20000 && expected !== received) {
    if (expected.includes('\n') || received.includes('\n')) return differ().stringsUnified(expected, received, { ...options, strings: true });
    const { stringsRaw, EQUAL, DELETE, INSERT } = differ(), diffs = stringsRaw(expected, received), common = diffs.some(([kind]) => kind === EQUAL);
    return `${label(expectedLabel)}${printExpected(sideOf(diffs, DELETE, common))}\n${label(receivedLabel)}${printReceived(sideOf(diffs, INSERT, common))}`;
  }
  if (worthADiff(expected, received)) {
    const [a, b] = replaceMatched(copy(expected), copy(received), [], []);
    const text = differ().diffValues(a, b, options);
    if (typeof text === 'string' && text.includes(`- ${expectedLabel}`) && text.includes(`+ ${receivedLabel}`)) return text;
  }
  return `${label(expectedLabel)}${printExpected(expected)}\n${label(receivedLabel)}${stringify(expected) === stringify(received) ? 'serializes to the same string' : printReceived(received)}`;
}
export function diff(a: any, b: any, options?: DiffOptions): string | null {
  return ['number', 'bigint', 'boolean'].includes(typeof a) && typeof a === typeof b ? null : differ().diffValues(a, b, options);
}

// A matcher that matched stands on both sides of a diff, so that it is no difference.
const kept: any[] = [Array, Date, Float32Array, Float64Array, Int16Array, Int32Array, Int8Array, Map, Set, RegExp, Uint16Array, Uint32Array, Uint8Array, Uint8ClampedArray];
function copy(value: any, seen = new WeakMap()): any {
  if (typeof value !== 'object' || value === null) return value;
  if (seen.has(value)) return seen.get(value);
  if (Array.isArray(value)) {
    const list = new (Object.getPrototypeOf(value).constructor)(value.length);
    seen.set(value, list);
    for (let i = 0; i < value.length; i++) list[i] = copy(value[i], seen);
    return list;
  }
  if (value.constructor === Map) {
    const map = new Map();
    seen.set(value, map);
    for (const [key, entry] of value) map.set(key, copy(entry, seen));
    return map;
  }
  if (kept.includes(value.constructor) || value.constructor?.name === 'Buffer') return value;
  const result = Object.create(Object.getPrototypeOf(value)), found: Record<PropertyKey, boolean> = Object.create(null);
  seen.set(value, result);
  // Getters of the prototypes too: they are how some objects show what they hold.
  for (let at = value; at && at !== Object.prototype; at = Object.getPrototypeOf(at)) {
    const descriptors: any = Object.getOwnPropertyDescriptors(at);
    for (const key of Reflect.ownKeys(descriptors)) if (!(key in found)) found[key] = descriptors[key].enumerable;
  }
  for (const key of Reflect.ownKeys(found)) Object.defineProperty(result, key, { configurable: true, enumerable: found[key as any], value: copy(value[key], seen), writable: true });
  return result;
}
const replaceable = (a: any, b: any): boolean => { const type = getType(a); return type === getType(b) && (type === 'map' || type === 'array' || type === 'object'); };
const isMatcher = (value: any): boolean => getType(value) === 'object' && typeof value.asymmetricMatch === 'function';
function replaceMatched(a: any, b: any, seenA: any[], seenB: any[]): [any, any] {
  if (!replaceable(a, b) || seenA.includes(a) || seenB.includes(b)) return [a, b];
  seenA.push(a);
  seenB.push(b);
  const isMap = getType(a) === 'map';
  const read = (from: any, key: any) => (isMap ? from.get(key) : from[key]), write = (to: any, key: any, value: any) => { if (isMap) to.set(key, value); else to[key] = value; };
  const keys = isMap ? [...a.keys()] : Reflect.ownKeys(a).filter(key => Object.getOwnPropertyDescriptor(a, key)!.enumerable);
  for (const key of keys) {
    const x = read(a, key), y = read(b, key);
    if (isMatcher(x)) { if (x.asymmetricMatch(y)) write(b, key, x); }
    else if (isMatcher(y)) { if (y.asymmetricMatch(x)) write(a, key, y); }
    else if (replaceable(x, y)) {
      const [p, q] = replaceMatched(x, y, seenA, seenB);
      write(a, key, p);
      write(b, key, q);
    }
  }
  return [a, b];
}
export function replaceMatchedToAsymmetricMatcher(expected: any, received: any, seenExpected: any[] = [], seenReceived: any[] = []) {
  const [replacedExpected, replacedReceived] = replaceMatched(copy(expected), copy(received), seenExpected, seenReceived);
  return { replacedExpected, replacedReceived };
}

/** The object matchers find in `this.utils`. */
export const utils = {
  EXPECTED_COLOR, RECEIVED_COLOR, INVERTED_COLOR, BOLD_WEIGHT, DIM_COLOR, get SUGGEST_TO_CONTAIN_EQUAL() { return suggestToContainEqual(); },
  stringify, highlightTrailingWhitespace, printReceived, printExpected, printWithType, matcherHint, matcherErrorMessage, ensureNoExpected, ensureActualIsNumber, ensureExpectedIsNumber, ensureNumbers,
  ensureExpectedIsNonNegativeInteger, getLabelPrinter, pluralize, printDiffOrStringify, diff, replaceMatchedToAsymmetricMatcher, iterableEquality, subsetEquality,
};
