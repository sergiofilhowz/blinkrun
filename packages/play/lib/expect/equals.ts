/** When two values are the same to Jest: `toEqual`, `toStrictEqual`, `toMatchObject` and `toHaveProperty`. (MIT, © Meta Platforms, Inc.; see NOTICE.) */

export type Tester = (this: any, a: any, b: any, testers: Tester[]) => boolean | undefined;
const own = (value: any, key: PropertyKey): boolean => Object.prototype.hasOwnProperty.call(value, key);
const tagOf = (value: any): string => Object.prototype.toString.call(value);
export const isA = (type: string, value: any): boolean => tagOf(value) === `[object ${type}]`;
const isObject = (value: any): boolean => value !== null && typeof value === 'object';
const isAsymmetric = (value: any): boolean => !!value && typeof value.asymmetricMatch === 'function';
export const isError = (value: any): boolean => value instanceof Error || /^\[object (Error|Exception|DOMException)\]$/.test(tagOf(value));

export const equals = (a: any, b: any, testers: Tester[] = [], strict = false): boolean => same(a, b, [], [], testers, strict);
/** What testers get as `this`. */
const testerContext = { equals };

function enumerableSymbols(value: any): symbol[] { return Object.getOwnPropertySymbols(value).filter(symbol => Object.getOwnPropertyDescriptor(value, symbol)!.enumerable); }
export const objectKeys = (value: any): PropertyKey[] => [...Object.keys(value), ...enumerableSymbols(value)];

function same(a: any, b: any, seenA: any[], seenB: any[], testers: Tester[], strict: boolean): boolean {
  if (isAsymmetric(a) !== isAsymmetric(b)) return isAsymmetric(a) ? a.asymmetricMatch(b) : b.asymmetricMatch(a);
  for (const tester of testers) {
    const answer = tester.call(testerContext, a, b, testers);
    if (answer !== undefined) return answer;
  }
  if (a instanceof Error && b instanceof Error) return a.message === b.message;
  if (Object.is(a, b)) return true;
  if (a === null || b === null) return false;
  const tag = tagOf(a);
  if (tag !== tagOf(b)) return false;
  switch (tag) {
    case '[object Boolean]': case '[object String]': case '[object Number]':
      return typeof a === typeof b && typeof a === 'object' && Object.is(a.valueOf(), b.valueOf());
    case '[object Date]': return +a === +b;
    case '[object RegExp]': return a.source === b.source && a.flags === b.flags;
    case '[object URL]': return a.href === b.href;
  }
  if (typeof a !== 'object' || typeof b !== 'object') return false;
  for (let i = seenA.length; i--;) {
    if (seenA[i] === a) return seenB[i] === b;
    if (seenB[i] === b) return false;
  }
  if (strict && tag === '[object Array]' && a.length !== b.length) return false;
  seenA.push(a);
  seenB.push(b);
  const keysA = objectKeys(a), keysB = objectKeys(b);
  if (!strict) {
    // A property that is undefined, or that a matcher may do without, is as good as none.
    for (const key of keysB) if ((isAsymmetric(b[key]) || b[key] === undefined) && !own(a, key)) keysA.push(key);
    for (const key of keysA) if ((isAsymmetric(a[key]) || a[key] === undefined) && !own(b, key)) keysB.push(key);
  }
  if (keysA.length !== keysB.length) return false;
  for (let i = keysA.length; i--;) {
    const key = keysA[i];
    if (!(own(b, key) || (!strict && (isAsymmetric(a[key]) || a[key] === undefined)))) return false;
    if (!same(a[key], b[key], seenA, seenB, testers, strict)) return false;
  }
  seenA.pop();
  seenB.pop();
  return true;
}

const iterable = (value: any): boolean => value != null && !!value[Symbol.iterator];
const ownEntries = (value: any): any[] => (isObject(value) ? [...Object.getOwnPropertySymbols(value).filter(symbol => symbol !== Symbol.iterator).map(symbol => [symbol, value[symbol]]), ...Object.entries(value)] : []);

export function iterableEquality(a: any, b: any, testers: Tester[] = [], seenA: any[] = [], seenB: any[] = []): boolean | undefined {
  if (!isObject(a) || !isObject(b) || Array.isArray(a) || Array.isArray(b) || ArrayBuffer.isView(a) || ArrayBuffer.isView(b) || !iterable(a) || !iterable(b)) return;
  if (a.constructor !== b.constructor) return false;
  for (let i = seenA.length; i--;) if (seenA[i] === a) return seenB[i] === b;
  seenA.push(a);
  seenB.push(b);
  const within: Tester[] = [...testers.filter(tester => tester !== iterableEquality), (x, y) => iterableEquality(x, y, within, [...seenA], [...seenB])];
  const done = (answer: boolean) => { seenA.pop(); seenB.pop(); return answer; };
  if (a.size !== undefined) {
    if (a.size !== b.size) return false;
    if (isA('Set', a)) return done([...a].every(value => b.has(value) || [...b].some(other => equals(value, other, within))));
    if (isA('Map', a)) return done([...a].every(([key, value]) => (b.has(key) && equals(value, b.get(key), within)) || [...b].some(other => equals(key, other[0], within) && equals(value, other[1], within))));
  }
  const others = b[Symbol.iterator]();
  for (const value of a) {
    const other = others.next();
    if (other.done || !equals(value, other.value, within)) return false;
  }
  if (!others.next().done || !equals(ownEntries(a), ownEntries(b))) return false;
  return done(true);
}
export function typeEquality(a: any, b: any): boolean | undefined {
  return a == null || b == null || a.constructor === b.constructor || (Array.isArray(a) && Array.isArray(b)) ? undefined : false;
}
export function arrayBufferEquality(a: any, b: any): boolean | undefined {
  const bytes = (value: any) => (isA('ArrayBuffer', value) ? new Uint8Array(value) : ArrayBuffer.isView(value) ? new Uint8Array(value.buffer, value.byteOffset, value.byteLength) : undefined);
  const x = bytes(a), y = x && bytes(b);
  if (!x || !y || isA('ArrayBuffer', a) !== isA('ArrayBuffer', b)) return;
  if (x.length !== y.length) return false;
  for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return false;
  return true;
}
export function sparseArrayEquality(a: any, b: any, testers: Tester[] = []): boolean | undefined {
  if (!Array.isArray(a) || !Array.isArray(b)) return;
  return equals(a, b, testers.filter(tester => tester !== sparseArrayEquality), true) && equals(Object.keys(a), Object.keys(b));
}

const inherits = (value: any, key: PropertyKey): boolean => {
  for (let at = value; at && typeof at === 'object' && at !== Object.prototype; at = Object.getPrototypeOf(at)) if (own(at, key)) return true;
  return false;
};
const comparedByKeys = (value: any): boolean => isObject(value) && !(value instanceof Error) && !Array.isArray(value) && !(value instanceof Date) && !(value instanceof Set) && !(value instanceof Map);
export function subsetEquality(object: any, subset: any, testers: Tester[] = []): boolean | undefined {
  const others = testers.filter(tester => tester !== subsetEquality);
  const within = (seen: WeakMap<any, boolean>): Tester => (a, b) => {
    if (!comparedByKeys(b) || seen.has(b)) return;
    seen.set(b, true);
    const answer = objectKeys(b).every(key => {
      if (comparedByKeys(b[key]) && seen.has(b[key])) return equals(a[key], b[key], others);
      const equal = a != null && inherits(a, key) && equals(a[key], b[key], [...others, within(seen)]);
      seen.delete(b[key]);
      return equal;
    });
    seen.delete(b);
    return answer;
  };
  return within(new WeakMap()).call(testerContext, object, subset, []);
}
/** The part of an object that `toMatchObject` looked at: what its diff shows. */
export function objectSubset(object: any, subset: any, testers: Tester[] = [], seen = new WeakMap()): any {
  if (Array.isArray(object)) {
    if (Array.isArray(subset) && subset.length === object.length) return subset.map((value, i) => objectSubset(object[i], value, testers));
  } else {
    if (object instanceof Date) return object;
    if (isObject(object) && isObject(subset)) {
      if (equals(object, subset, [...testers, iterableEquality, subsetEquality])) return subset;
      const trimmed: any = {};
      seen.set(object, trimmed);
      for (const key of objectKeys(object).filter(key => inherits(subset, key))) trimmed[key] = seen.has(object[key]) ? seen.get(object[key]) : objectSubset(object[key], subset[key], testers, seen);
      if (objectKeys(trimmed).length) return trimmed;
    }
  }
  return object;
}

export function pathAsArray(path: string): string[] {
  if (path === '') return [''];
  const parts: string[] = path[0] === '.' ? [''] : [];
  for (const match of path.matchAll(/[^.[\]]+|(?=(?:\.)(?:\.|$))/g)) parts.push(match[0]);
  return parts;
}
export function getPath(object: any, path: string | any[]): { hasEndProp?: boolean; endPropIsDefined?: boolean; lastTraversedObject: any; traversedPath: any[]; value?: any } {
  const steps = Array.isArray(path) ? path : pathAsArray(path);
  if (!steps.length) return { lastTraversedObject: null, traversedPath: [], value: object };
  const last = steps.length === 1, key = steps[0], next = object[key];
  if (!last && next == null) return { hasEndProp: false, lastTraversedObject: object, traversedPath: [] };
  const result = getPath(next, steps.slice(1));
  if (result.lastTraversedObject === null) result.lastTraversedObject = object;
  result.traversedPath.unshift(key);
  if (last) {
    result.endPropIsDefined = Object(object) === object && key in object;
    result.hasEndProp = next !== undefined || result.endPropIsDefined;
    if (!result.hasEndProp) result.traversedPath.shift();
  }
  return result;
}
