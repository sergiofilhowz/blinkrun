/** Values as text, letter for letter as Jest's pretty-format writes them. (MIT, © Meta Platforms, Inc.; see NOTICE.) */

export interface Format { min: boolean; maxDepth: number; maxWidth: number; callToJSON: boolean; indent: string; inner: string; outer: string }
export function formatOptions(options: { min?: boolean; maxDepth?: number; maxWidth?: number; callToJSON?: boolean; indent?: number } = {}): Format {
  const min = options.min ?? false;
  return { min, maxDepth: options.maxDepth ?? Infinity, maxWidth: options.maxWidth ?? Infinity, callToJSON: options.callToJSON ?? true, indent: min ? '' : ' '.repeat(options.indent ?? 2), inner: min ? ' ' : '\n', outer: min ? '' : '\n' };
}
export const asymmetricSymbol = Symbol.for('jest.asymmetricMatcher');
const tagOf = (value: any): string => Object.prototype.toString.call(value);

export function getType(value: any): string {
  if (value === null) return 'null';
  if (typeof value !== 'object') return typeof value;
  if (Array.isArray(value)) return 'array';
  const type = value.constructor;
  return type === RegExp ? 'regexp' : type === Map ? 'map' : type === Set ? 'set' : type === Date ? 'date' : 'object';
}
export const isPrimitive = (value: any): boolean => Object(value) !== value;

function basic(value: any): string | null {
  switch (typeof value) {
    case 'boolean': case 'undefined': return String(value);
    case 'number': return Object.is(value, -0) ? '-0' : String(value);
    case 'bigint': return `${value}n`;
    case 'string': return `"${value.replaceAll(/"|\\/g, '\\$&')}"`;
    case 'function': return `[Function ${value.name || 'anonymous'}]`;
    case 'symbol': return String(value);
  }
  if (value === null) return 'null';
  switch (tagOf(value)) {
    case '[object Promise]': return 'Promise {}';
    case '[object WeakMap]': return 'WeakMap {}';
    case '[object WeakSet]': return 'WeakSet {}';
    case '[object Function]': case '[object GeneratorFunction]': return `[Function ${value.name || 'anonymous'}]`;
    case '[object Symbol]': return String(value.valueOf());
    case '[object Date]': return Number.isNaN(+value) ? 'Date { NaN }' : Date.prototype.toISOString.call(value);
    case '[object Error]': return `[${Error.prototype.toString.call(value)}]`;
    case '[object RegExp]': return RegExp.prototype.toString.call(value);
  }
  return value instanceof Error ? `[${Error.prototype.toString.call(value)}]` : null;
}
const nameOf = (value: any): string => (typeof value.constructor === 'function' && value.constructor.name) || 'Object';

/** The one frame of every collection: `count` parts, the wide ones cut, a comma behind each but in one line. */
function parts(o: Format, indentation: string, iterator: Iterator<string>): string {
  let step = iterator.next();
  if (step.done) return '';
  const deeper = indentation + o.indent;
  let result = o.outer, width = 0;
  while (!step.done) {
    result += deeper;
    if (width++ === o.maxWidth) { result += '…'; break; }
    result += step.value;
    step = iterator.next();
    if (!step.done) result += ',' + o.inner; else if (!o.min) result += ',';
  }
  return result + o.outer + indentation;
}
function* items(list: any, o: Format, indentation: string, depth: number, seen: any[]): Generator<string> {
  if (list instanceof ArrayBuffer) list = new Int8Array(list); else if (list instanceof DataView) list = new Int8Array(list.buffer, list.byteOffset, list.byteLength);
  for (let i = 0; i < list.length; i++) yield i in list ? print(list[i], o, indentation + o.indent, depth, seen) : '';
}
function* entries(map: Iterable<[any, any]>, o: Format, indentation: string, depth: number, seen: any[]): Generator<string> {
  for (const [key, value] of map) yield print(key, o, indentation + o.indent, depth, seen) + ' => ' + print(value, o, indentation + o.indent, depth, seen);
}
function* values(set: Iterable<any>, o: Format, indentation: string, depth: number, seen: any[]): Generator<string> {
  for (const value of set) yield print(value, o, indentation + o.indent, depth, seen);
}
function properties(value: any, o: Format, indentation: string, depth: number, seen: any[]): string {
  const keys: any[] = Object.keys(value).sort();
  for (const symbol of Object.getOwnPropertySymbols(value)) if (Object.getOwnPropertyDescriptor(value, symbol)!.enumerable) keys.push(symbol);
  if (!keys.length) return '';
  const deeper = indentation + o.indent;
  // Objects are never cut in width.
  const lines = keys.map(key => `${deeper + print(key, o, deeper, depth, seen)}: ${print(value[key], o, deeper, depth, seen)}`);
  return o.outer + lines.join(',' + o.inner) + (o.min ? '' : ',') + o.outer + indentation;
}
const arrayTag = /^\[object (Array|ArrayBuffer|DataView|(Float32|Float64|Int8|Int16|Int32|Uint8|Uint8Clamped|Uint16|Uint32)Array)\]$/;

function asymmetric(matcher: any, o: Format, indentation: string, depth: number, seen: any[]): string {
  const name = matcher.toString();
  switch (name) {
    case 'ArrayContaining': case 'ArrayNotContaining': return ++depth > o.maxDepth ? `[${name}]` : `${name} [${parts(o, indentation, items(matcher.sample, o, indentation, depth, seen))}]`;
    case 'ObjectContaining': case 'ObjectNotContaining': return ++depth > o.maxDepth ? `[${name}]` : `${name} {${properties(matcher.sample, o, indentation, depth, seen)}}`;
    case 'StringMatching': case 'StringNotMatching': case 'StringContaining': case 'StringNotContaining': return `${name} ${print(matcher.sample, o, indentation, depth, seen)}`;
    case 'ArrayOf': case 'NotArrayOf': return ++depth > o.maxDepth ? `[${name}]` : `${name} ${print(matcher.sample, o, indentation, depth, seen)}`;
  }
  if (typeof matcher.toAsymmetricMatcher !== 'function') throw new TypeError(`Asymmetric matcher ${matcher.constructor.name} does not implement toAsymmetricMatcher()`);
  return matcher.toAsymmetricMatcher();
}

function print(value: any, o: Format, indentation: string, depth: number, seen: any[], calledToJSON = false): string {
  if (value && value.$$typeof === asymmetricSymbol) return asymmetric(value, o, indentation, depth, seen);
  const known = basic(value);
  if (known !== null) return known;
  if (seen.includes(value)) return '[Circular]';
  seen = [...seen, value];
  const cut = ++depth > o.maxDepth;
  if (o.callToJSON && !cut && typeof value.toJSON === 'function' && !calledToJSON) return print(value.toJSON(), o, indentation, depth, seen, true);
  const tag = tagOf(value);
  if (tag === '[object Arguments]') return cut ? '[Arguments]' : `${o.min ? '' : 'Arguments '}[${parts(o, indentation, items(value, o, indentation, depth, seen))}]`;
  if (arrayTag.test(tag)) return cut ? `[${value.constructor.name}]` : `${o.min ? '' : `${value.constructor.name} `}[${parts(o, indentation, items(value, o, indentation, depth, seen))}]`;
  if (tag === '[object Map]') return cut ? '[Map]' : `Map {${parts(o, indentation, entries(value, o, indentation, depth, seen))}}`;
  if (tag === '[object Set]') return cut ? '[Set]' : `Set {${parts(o, indentation, values(value, o, indentation, depth, seen))}}`;
  return cut ? `[${nameOf(value)}]` : `${o.min ? '' : `${nameOf(value)} `}{${properties(value, o, indentation, depth, seen)}}`;
}
export const format = (value: any, options: Format): string => print(value, options, '', 0, []);
