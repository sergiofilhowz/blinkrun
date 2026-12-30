import { argumentError, codeError, errnoTable } from './errors.ts';
import { colorCodes, custom, format, formatWithOptions, inspect } from './inspect.ts';

const N = globalThis.__blinkrun;
const tagOf = (value: any): string => Object.prototype.toString.call(value).slice(8, -1);
const object = (value: any) => typeof value === 'object' && value !== null;
const tagged = (...tags: string[]) => (value: any): boolean => object(value) && tags.includes(tagOf(value));

export const types: any = {
  isDate: tagged('Date'), isRegExp: tagged('RegExp'), isMap: tagged('Map'), isSet: tagged('Set'), isWeakMap: tagged('WeakMap'), isWeakSet: tagged('WeakSet'),
  isPromise: tagged('Promise'), isArrayBuffer: tagged('ArrayBuffer'), isSharedArrayBuffer: tagged('SharedArrayBuffer'), isAnyArrayBuffer: tagged('ArrayBuffer', 'SharedArrayBuffer'),
  isArrayBufferView: (value: any) => ArrayBuffer.isView(value), isTypedArray: (value: any) => ArrayBuffer.isView(value) && tagOf(value) !== 'DataView', isDataView: tagged('DataView'),
  isNativeError: (value: any) => value instanceof Error || tagOf(value) === 'Error', isGeneratorObject: tagged('Generator'), isArgumentsObject: tagged('Arguments'),
  isGeneratorFunction: (value: any) => typeof value === 'function' && /GeneratorFunction$/.test(tagOf(value)), isAsyncFunction: (value: any) => typeof value === 'function' && /^Async/.test(tagOf(value)),
  isSymbolObject: tagged('Symbol'), isNumberObject: tagged('Number'), isStringObject: tagged('String'), isBooleanObject: tagged('Boolean'), isBigIntObject: tagged('BigInt'),
  isBoxedPrimitive: tagged('Number', 'String', 'Boolean', 'BigInt', 'Symbol'), isMapIterator: tagged('Map Iterator'), isSetIterator: tagged('Set Iterator'), isModuleNamespaceObject: tagged('Module'),
  isProxy: (value: any) => (object(value) || typeof value === 'function') && N.proxyDetails(value) !== null, isExternal: () => false, isKeyObject: (value: any) => value?.constructor?.name?.endsWith('KeyObject') ?? false, isCryptoKey: tagged('CryptoKey'),
};
for (const name of ['Uint8Array', 'Uint8ClampedArray', 'Uint16Array', 'Uint32Array', 'Int8Array', 'Int16Array', 'Int32Array', 'Float32Array', 'Float64Array', 'BigInt64Array', 'BigUint64Array'])
  types['is' + name] = (value: any) => ArrayBuffer.isView(value) && tagOf(value) === name;

const customPromisify = Symbol.for('nodejs.util.promisify.custom');
export function promisify(original: any): any {
  if (typeof original !== 'function') throw argumentError('original', 'of type function', original);
  if (original[customPromisify]) return Object.defineProperty(original[customPromisify], customPromisify, { value: original[customPromisify], enumerable: false, writable: false, configurable: true });
  function promised(this: any, ...args: any[]) {
    return new Promise((resolve, reject) => original.call(this, ...args, (error: any, value: any) => (error ? reject(error) : resolve(value))));
  }
  Object.setPrototypeOf(promised, Object.getPrototypeOf(original));
  Object.defineProperty(promised, customPromisify, { value: promised, enumerable: false, writable: false, configurable: true });
  return Object.defineProperties(promised, { ...Object.getOwnPropertyDescriptors(original), prototype: { value: undefined, writable: true } } as any);
}
promisify.custom = customPromisify;
export function callbackify(original: any): any {
  return function (this: any, ...args: any[]) {
    const callback = args.pop();
    original.apply(this, args).then((value: any) => (globalThis as any).process.nextTick(callback, null, value), (error: any) => (globalThis as any).process.nextTick(callback, error || codeError(Error, 'ERR_FALSY_VALUE_REJECTION', 'Promise was rejected with falsy value')));
  };
}
export function inherits(constructor: any, parent: any) {
  if (typeof parent?.prototype !== 'object') throw argumentError('superCtor.prototype', 'of type object', parent?.prototype);
  Object.defineProperty(constructor, 'super_', { value: parent, writable: true, configurable: true });
  Object.setPrototypeOf(constructor.prototype, parent.prototype);
}
const warned = new Set<string>();
export function deprecate(original: any, message: string, code?: string): any {
  let told = false;
  return Object.setPrototypeOf(function (this: any, ...args: any[]) {
    if (!told) {
      told = true;
      if (!code || !warned.has(code)) { if (code) warned.add(code); (globalThis as any).process.emitWarning(message, 'DeprecationWarning', code); }
    }
    return new.target ? Reflect.construct(original, args, new.target) : original.apply(this, args);
  }, original);
}
export function debuglog(set: string): any {
  const on = new RegExp(`(^|,)(${set}|\\*)(,|$)`, 'i').test((globalThis as any).process.env.NODE_DEBUG ?? '');
  const log = (...args: any[]) => { if (on) (globalThis as any).process.stderr.write(`${set.toUpperCase()} ${N.process.pid}: ${format(...args)}\n`); };
  log.enabled = on;
  return log;
}
export const debug = debuglog;
export function styleText(style: any, text: string, options?: any): string {
  if (options?.validateStream !== false && options?.stream && !options.stream.isTTY) return text;
  const names = Array.isArray(style) ? [...style].reverse() : [style];
  for (const name of names) {
    const code = colorCodes[name];
    if (!code) throw codeError(TypeError, 'ERR_INVALID_ARG_VALUE', `The argument 'format' must be one of: ${Object.keys(colorCodes).map(c => `'${c}'`).join(', ')}. Received '${name}'`);
    text = `\u001b[${code[0]}m${text}\u001b[${code[1]}m`;
  }
  return text;
}
export const stripVTControlCharacters = (text: string): string => text.replace(/[\u001B\u009B][[\]()#;?]*(?:(?:(?:[a-zA-Z\d]*(?:;[-a-zA-Z\d/#&.:=?%@~_]*)*)?\u0007)|(?:(?:\d{1,4}(?:;\d{0,4})*)?[\dA-PR-TZcf-ntqry=><~]))/g, '');
export const toUSVString = (text: any): string => `${text}`.toWellFormed();
export const isDeepStrictEqual = (a: any, b: any): boolean => N.requireModule('blinkrun:node/equal.ts').deepEqual(a, b, true);
export const getSystemErrorName = (n: number) => Object.entries(errnoTable).find(([, [code]]) => code === -n)?.[0];
export const getSystemErrorMap = () => new Map(Object.entries(errnoTable).map(([name, [code, text]]) => [-code, [name, text]]));
export function aborted(signal: any): Promise<void> { return new Promise(resolve => (signal.aborted ? resolve() : signal.addEventListener('abort', () => resolve(), { once: true }))); }
export function parseEnv(content: string): any {
  const result: any = {};
  for (const match of content.matchAll(/^\s*(?:export\s+)?([\w.-]+)\s*=[ \t]*("(?:\\"|[^"])*"|'[^']*'|`[^`]*`|[^\r\n#]*)?.*$/gm)) {
    let value = (match[2] ?? '').trim();
    const mark = value[0];
    if (value.length > 1 && (mark === '"' || mark === "'" || mark === '`') && value.endsWith(mark)) value = mark === '"' ? value.slice(1, -1).replace(/\\n/g, '\n') : value.slice(1, -1);
    result[match[1]] = value;
  }
  return result;
}
export function parseArgs(config: any = {}): any {
  const options = config.options ?? {}, args = config.args ?? (globalThis as any).process.argv.slice(2);
  const values: any = Object.create(null), positionals: string[] = [];
  const store = (name: string, value: any) => { if (options[name]?.multiple) (values[name] ??= []).push(value); else values[name] = value; };
  const unknown = (text: string) => { if (config.strict !== false) throw codeError(TypeError, 'ERR_PARSE_ARGS_UNKNOWN_OPTION', `Unknown option '${text}'`); };
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === '--') { positionals.push(...args.slice(i + 1)); break; }
    if (arg.startsWith('--')) {
      const at = arg.indexOf('=');
      let name = at < 0 ? arg.slice(2) : arg.slice(2, at);
      const negative = config.allowNegative && name.startsWith('no-') && options[name.slice(3)];
      if (negative) name = name.slice(3);
      if (!options[name]) unknown(arg);
      store(name, negative ? false : options[name]?.type === 'string' ? (at < 0 ? args[++i] : arg.slice(at + 1)) : at < 0 ? true : arg.slice(at + 1));
    } else if (arg.startsWith('-') && arg.length > 1) {
      for (let j = 1; j < arg.length; j++) {
        const name = Object.keys(options).find(key => options[key].short === arg[j]);
        if (!name) { unknown('-' + arg[j]); continue; }
        if (options[name].type === 'string') { store(name, j + 1 < arg.length ? arg.slice(j + 1) : args[++i]); break; }
        store(name, true);
      }
    } else {
      if (config.strict !== false && !config.allowPositionals) throw codeError(TypeError, 'ERR_PARSE_ARGS_UNEXPECTED_POSITIONAL', `Unexpected argument '${arg}'. This command does not take positional arguments`);
      positionals.push(arg);
    }
  }
  for (const name of Object.keys(options)) if (options[name].default !== undefined && values[name] === undefined) values[name] = options[name].default;
  return { values, positionals };
}

export class TextEncoder {
  get encoding() { return 'utf-8'; }
  encode(text: any = '') { return N.text.encode(`${text}`.toWellFormed(), 'utf8'); }
  encodeInto(text: string, target: Uint8Array) {
    let read = 0, written = 0;
    for (const char of text.toWellFormed()) {
      const code = char.codePointAt(0)!, n = code < 0x80 ? 1 : code < 0x800 ? 2 : code < 0x10000 ? 3 : 4;
      if (written + n > target.length) break;
      target.set(N.text.encode(char, 'utf8'), written);
      written += n;
      read += char.length;
    }
    return { read, written };
  }
}
const labels: Record<string, string> = { 'utf-8': 'utf8', utf8: 'utf8', 'unicode-1-1-utf-8': 'utf8', 'utf-16le': 'utf16le', 'utf-16': 'utf16le', latin1: 'latin1', 'iso-8859-1': 'latin1', 'windows-1252': 'latin1', ascii: 'latin1', 'us-ascii': 'latin1' };
export class TextDecoder {
  encoding: string;
  fatal: boolean;
  ignoreBOM: boolean;
  _decoder: any = null;
  _started = false;
  constructor(label: any = 'utf-8', options?: any) {
    const name = labels[`${label}`.trim().toLowerCase()];
    if (!name) throw codeError(RangeError, 'ERR_ENCODING_NOT_SUPPORTED', `The "${label}" encoding is not supported`);
    this.encoding = name === 'utf8' ? 'utf-8' : name === 'utf16le' ? 'utf-16le' : 'windows-1252';
    this.fatal = !!options?.fatal;
    this.ignoreBOM = !!options?.ignoreBOM;
  }
  decode(input?: any, options?: any): string {
    const name = labels[this.encoding] as any;
    const data = input === undefined ? new Uint8Array(0) : ArrayBuffer.isView(input) ? new Uint8Array(input.buffer, input.byteOffset, input.byteLength) : new Uint8Array(input);
    if (this.fatal && name === 'utf8' && !options?.stream && !this._decoder && !N.text.isUtf8(data)) throw codeError(TypeError, 'ERR_ENCODING_INVALID_ENCODED_DATA', 'The encoded data was not valid for encoding utf-8');
    let text: string;
    if (options?.stream || this._decoder) {
      this._decoder ??= new (N.requireModule('blinkrun:node/string_decoder.ts').StringDecoder)(name);
      text = this._decoder.write(data);
      if (!options?.stream) { text += this._decoder.end(); this._decoder = null; }
    } else text = N.text.decode(data, name);
    if (!this._started && !this.ignoreBOM && text.charCodeAt(0) === 0xfeff) text = text.slice(1);
    this._started = !!options?.stream && (this._started || text.length > 0);
    return text;
  }
}
Object.defineProperty(TextEncoder.prototype, Symbol.toStringTag, { value: 'TextEncoder', configurable: true });
Object.defineProperty(TextDecoder.prototype, Symbol.toStringTag, { value: 'TextDecoder', configurable: true });

export const isArray = Array.isArray;
export const getCallSites = () => [];
export { format, formatWithOptions, inspect };
void custom;
export default {
  types, promisify, callbackify, inherits, deprecate, debuglog, debug, styleText, stripVTControlCharacters, toUSVString, isDeepStrictEqual, getSystemErrorName, getSystemErrorMap, aborted, parseEnv, parseArgs,
  TextEncoder, TextDecoder, isArray, getCallSites, format, formatWithOptions, inspect,
  get MIMEType() { return undefined; },
};
