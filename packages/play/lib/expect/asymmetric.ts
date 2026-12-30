/** `expect.any(…)`, `expect.objectContaining(…)` and the like. (MIT, © Meta Platforms, Inc.; see NOTICE.) */
import { equals, isA, objectKeys } from './equals.ts';
import type { Tester } from './equals.ts';
import { asymmetricSymbol } from './format.ts';
import { utils } from './utils.ts';

/** `expect.addEqualityTesters` */
export const customTesters: Tester[] = [];
const functionName = (type: any): string => type.name || (/^(?:async)?\s*function\s*\*?\s*([\w$]+)\s*\(/.exec(Function.prototype.toString.call(type))?.[1] ?? '<anonymous>');
const inherits = (value: any, key: PropertyKey): boolean => !!value && (Object.prototype.hasOwnProperty.call(value, key) || inherits(Object.getPrototypeOf(value), key));

export class AsymmetricMatcher {
  $$typeof = asymmetricSymbol;
  sample: any;
  inverse: boolean;
  constructor(sample: any, inverse = false) { this.sample = sample; this.inverse = inverse; }
  getMatcherContext(): any { return { customTesters, dontThrow() {}, equals, isNot: this.inverse, utils }; }
}
const types: [any, string, string][] = [[String, 'string', 'string'], [Number, 'number', 'number'], [Function, 'function', 'function'], [Boolean, 'boolean', 'boolean'], [BigInt, 'bigint', 'BigInt'], [Symbol, 'symbol', 'Symbol']];
class Any extends AsymmetricMatcher {
  constructor(sample: any) {
    if (sample === undefined) throw new TypeError('any() expects to be passed a constructor function. Please pass one or use anything() to match any object.');
    super(sample);
  }
  asymmetricMatch(value: any) {
    for (const [type, name] of types) if (this.sample === type) return typeof value === name || value instanceof type;
    return this.sample === Object ? typeof value === 'object' : this.sample === Array ? Array.isArray(value) : value instanceof this.sample;
  }
  toString() { return 'Any'; }
  getExpectedType() {
    for (const [type, , name] of types) if (this.sample === type) return name;
    return this.sample === Object ? 'object' : this.sample === Array ? 'array' : functionName(this.sample);
  }
  toAsymmetricMatcher() { return `Any<${functionName(this.sample)}>`; }
}
class Anything extends AsymmetricMatcher {
  asymmetricMatch(value: any) { return value != null; }
  toString() { return 'Anything'; }
  toAsymmetricMatcher() { return 'Anything'; }
}
class ArrayContaining extends AsymmetricMatcher {
  asymmetricMatch(value: any) {
    if (!Array.isArray(this.sample)) throw new TypeError(`You must provide an array to ${this.toString()}, not '${typeof this.sample}'.`);
    return this.inverse !== (this.sample.length === 0 || (Array.isArray(value) && this.sample.every(item => value.some(other => equals(item, other, customTesters)))));
  }
  toString() { return `Array${this.inverse ? 'Not' : ''}Containing`; }
  getExpectedType() { return 'array'; }
}
class ArrayOf extends AsymmetricMatcher {
  asymmetricMatch(value: any) { return this.inverse !== (Array.isArray(value) && value.every(item => equals(this.sample, item, customTesters))); }
  toString() { return `${this.inverse ? 'Not' : ''}ArrayOf`; }
  getExpectedType() { return 'array'; }
}
class ObjectContaining extends AsymmetricMatcher {
  asymmetricMatch(value: any) {
    if (typeof this.sample !== 'object') throw new TypeError(`You must provide an object to ${this.toString()}, not '${typeof this.sample}'.`);
    if (typeof value !== 'object' || Array.isArray(value)) return false;
    return this.inverse !== objectKeys(this.sample).every(key => inherits(value, key) && equals(this.sample[key], value[key], customTesters));
  }
  toString() { return `Object${this.inverse ? 'Not' : ''}Containing`; }
  getExpectedType() { return 'object'; }
}
class StringContaining extends AsymmetricMatcher {
  constructor(sample: any, inverse?: boolean) {
    if (!isA('String', sample)) throw new Error('Expected is not a string');
    super(sample, inverse);
  }
  asymmetricMatch(value: any) { return this.inverse !== (isA('String', value) && value.includes(this.sample)); }
  toString() { return `String${this.inverse ? 'Not' : ''}Containing`; }
  getExpectedType() { return 'string'; }
}
class StringMatching extends AsymmetricMatcher {
  constructor(sample: any, inverse?: boolean) {
    if (!isA('String', sample) && !isA('RegExp', sample)) throw new Error('Expected is not a String or a RegExp');
    super(new RegExp(sample), inverse);
  }
  asymmetricMatch(value: any) { return this.inverse !== (isA('String', value) && this.sample.test(value)); }
  toString() { return `String${this.inverse ? 'Not' : ''}Matching`; }
  getExpectedType() { return 'string'; }
}
class CloseTo extends AsymmetricMatcher {
  precision: number;
  constructor(sample: any, precision: any = 2, inverse?: boolean) {
    if (!isA('Number', sample)) throw new Error('Expected is not a Number');
    if (!isA('Number', precision)) throw new Error('Precision is not a Number');
    super(sample, inverse);
    this.precision = precision;
  }
  asymmetricMatch(value: any) {
    if (!isA('Number', value)) return false;
    return this.inverse !== ((Math.abs(value) === Infinity && value === this.sample) || Math.abs(this.sample - value) < 10 ** -this.precision / 2);
  }
  toString() { return `Number${this.inverse ? 'Not' : ''}CloseTo`; }
  getExpectedType() { return 'number'; }
  toAsymmetricMatcher() { return `${this.toString()} ${this.sample} (${this.precision} digit${this.precision === 1 ? '' : 's'})`; }
}
export const asymmetric = {
  any: (type: any) => new Any(type),
  anything: () => new Anything(undefined),
  arrayContaining: (sample: any) => new ArrayContaining(sample),
  arrayOf: (sample: any) => new ArrayOf(sample),
  closeTo: (sample: any, precision?: any) => new CloseTo(sample, precision),
  objectContaining: (sample: any) => new ObjectContaining(sample),
  stringContaining: (sample: any) => new StringContaining(sample),
  stringMatching: (sample: any) => new StringMatching(sample),
};
export const notAsymmetric = {
  arrayContaining: (sample: any) => new ArrayContaining(sample, true),
  arrayOf: (sample: any) => new ArrayOf(sample, true),
  closeTo: (sample: any, precision?: any) => new CloseTo(sample, precision, true),
  objectContaining: (sample: any) => new ObjectContaining(sample, true),
  stringContaining: (sample: any) => new StringContaining(sample, true),
  stringMatching: (sample: any) => new StringMatching(sample, true),
};
/** A matcher of the user's as `expect.name(…)`. */
export class CustomAsymmetric extends AsymmetricMatcher {
  matcherName: string;
  matcher: any;
  constructor(matcherName: string, matcher: any, inverse: boolean, sample: any[]) { super(sample, inverse); this.matcherName = matcherName; this.matcher = matcher; }
  asymmetricMatch(value: any) { return this.inverse !== !!this.matcher.call(this.getMatcherContext(), value, ...this.sample).pass; }
  toString() { return `${this.inverse ? 'not.' : ''}${this.matcherName}`; }
  getExpectedType() { return 'any'; }
  toAsymmetricMatcher() { return `${this.toString()}<${this.sample.map(String).join(', ')}>`; }
}
