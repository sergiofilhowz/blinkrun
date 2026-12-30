import { argumentError, codeError, describeValue, rangeError } from './errors.ts';

const N = globalThis.__blinkrun;
const text = N.text;
const customInspect = Symbol.for('nodejs.util.inspect.custom');

/** Node's: `Buffer.prototype` is this class's, and slices of a Buffer are Buffers. */
class FastBuffer extends Uint8Array<any> {}

export function Buffer(this: any, value: any, encoding?: any, length?: any): any {
  if (typeof value === 'number') return Buffer.alloc(value);
  return Buffer.from(value, encoding, length);
}
Object.defineProperty(FastBuffer.prototype, 'constructor', { value: Buffer, writable: true, configurable: true });
Object.setPrototypeOf(Buffer, Uint8Array);
Buffer.prototype = FastBuffer.prototype as any;
Object.defineProperty(Buffer, Symbol.species, { configurable: true, get: () => FastBuffer });

const names: Record<string, any> = {
  utf8: 'utf8', 'utf-8': 'utf8', ucs2: 'utf16le', 'ucs-2': 'utf16le', utf16le: 'utf16le', 'utf-16le': 'utf16le',
  latin1: 'latin1', binary: 'latin1', ascii: 'ascii', base64: 'base64', base64url: 'base64url', hex: 'hex',
};
function encodingName(encoding: any): any {
  if (encoding === undefined || encoding === null || encoding === 'utf8') return 'utf8';
  const name = names[encoding] ?? names[String(encoding).toLowerCase()];
  if (!name) throw codeError(TypeError, 'ERR_UNKNOWN_ENCODING', `Unknown encoding: ${encoding}`);
  return name;
}

/** The same bytes as a Buffer, without a copy. */
export const wrap = (data: Uint8Array): any => new FastBuffer(data.buffer, data.byteOffset, data.byteLength);

function size(n: any) {
  if (typeof n !== 'number') throw argumentError('size', 'of type number', n);
  if (!(n >= 0 && n <= 0x1fffffffffffff)) throw rangeError('size', '>= 0 && <= 9007199254740991', n);
}

const statics = {
  from(value: any, encodingOrOffset?: any, length?: any): any {
    if (typeof value === 'string') return wrap(text.encode(value, encodingName(encodingOrOffset)));
    if (typeof value === 'object' && value !== null) {
      if (value instanceof ArrayBuffer || (typeof SharedArrayBuffer !== 'undefined' && value instanceof SharedArrayBuffer) || Object.prototype.toString.call(value) === '[object ArrayBuffer]') {
        const offset = +encodingOrOffset || 0;
        if (offset > value.byteLength) throw codeError(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', '"offset" is outside of buffer bounds');
        return new FastBuffer(value, offset, length === undefined ? value.byteLength - offset : Math.max(0, Math.min(length, value.byteLength - offset)));
      }
      if (ArrayBuffer.isView(value)) {
        const copy = new FastBuffer((value as any).length);
        copy.set(value as any);
        return copy;
      }
      const primitive = value.valueOf?.();
      if (primitive != null && primitive !== value && (typeof primitive === 'string' || typeof primitive === 'object')) return Buffer.from(primitive, encodingOrOffset, length);
      if (value.length !== undefined || value.buffer instanceof ArrayBuffer) return typeof value.length === 'number' ? FastBuffer.from(value as any) : new FastBuffer(0);
      if (value.type === 'Buffer' && Array.isArray(value.data)) return FastBuffer.from(value.data as any);
      if (typeof value[Symbol.toPrimitive] === 'function') return Buffer.from(value[Symbol.toPrimitive]('string'), encodingOrOffset);
    }
    throw codeError(TypeError, 'ERR_INVALID_ARG_TYPE', 'The first argument must be of type string or an instance of Buffer, ArrayBuffer, or Array or an Array-like Object.' + describeValue(value));
  },
  alloc(length: number, fill?: any, encoding?: any): any {
    size(length);
    const buffer = new FastBuffer(length);
    return fill !== undefined && fill !== 0 && length > 0 ? (buffer as any).fill(fill, encoding) : buffer;
  },
  allocUnsafe(length: number): any { size(length); return new FastBuffer(length); },
  allocUnsafeSlow(length: number): any { size(length); return new FastBuffer(length); },
  copyBytesFrom(view: any, offset = 0, length?: number): any { return Buffer.from(view.subarray(offset, length === undefined ? undefined : offset + length)); },
  isBuffer: (value: any): boolean => value instanceof FastBuffer,
  isEncoding: (name: any): boolean => typeof name === 'string' && name.toLowerCase() in names,
  byteLength(value: any, encoding?: any): number {
    if (typeof value === 'string') return text.byteLength(value, names[String(encoding ?? 'utf8').toLowerCase()] ?? 'utf8');
    if (value?.byteLength === undefined) throw argumentError('string', 'of type string or an instance of Buffer or ArrayBuffer', value);
    return value.byteLength;
  },
  concat(list: any, length?: number): any {
    if (!Array.isArray(list)) throw argumentError('list', 'an instance of Array', list);
    if (length === undefined) { length = 0; for (const part of list) length += part.length; }
    const result = new FastBuffer(length);
    let at = 0;
    for (let i = 0; i < list.length; i++) {
      const part = list[i];
      if (!(part instanceof Uint8Array)) throw argumentError(`list[${i}]`, 'an instance of Buffer or Uint8Array', part);
      if (at + part.length > length) { result.set(part.subarray(0, length - at), at); break; }
      result.set(part, at);
      at += part.length;
    }
    return result;
  },
  compare(a: any, b: any): number {
    const n = Math.min(a.length, b.length);
    for (let i = 0; i < n; i++) if (a[i] !== b[i]) return a[i] < b[i] ? -1 : 1;
    return a.length === b.length ? 0 : a.length < b.length ? -1 : 1;
  },
  poolSize: 8192,
};
for (const [name, value] of Object.entries(statics)) Object.defineProperty(Buffer, name, { value, writable: true, configurable: true, enumerable: true });
export declare namespace Buffer {
  const from: typeof statics.from, alloc: typeof statics.alloc, allocUnsafe: typeof statics.allocUnsafe, isBuffer: typeof statics.isBuffer,
    concat: typeof statics.concat, byteLength: typeof statics.byteLength, compare: typeof statics.compare, isEncoding: typeof statics.isEncoding;
}

function bounds(buffer: any, offset: any, bytes: number) {
  if (typeof offset !== 'number') throw argumentError('offset', 'of type number', offset);
  if (!Number.isInteger(offset)) throw rangeError('offset', 'an integer', offset);
  if (offset < 0 || offset + bytes > buffer.length) {
    if (buffer.length < bytes) throw codeError(RangeError, 'ERR_BUFFER_OUT_OF_BOUNDS', 'Attempt to access memory outside buffer bounds');
    throw rangeError('offset', `>= 0 and <= ${buffer.length - bytes}`, offset);
  }
}
const scratch = new DataView(new ArrayBuffer(8));

const methods: Record<string, any> = {
  toString(this: any, encoding?: any, start?: any, end?: any): string {
    if (arguments.length === 0) return text.decode(this, 'utf8');
    const from = start === undefined || start < 0 ? 0 : start | 0, to = end === undefined || end > this.length ? this.length : end | 0;
    if (from >= to) return '';
    const name = encodingName(encoding);
    return text.decode(from === 0 && to === this.length ? this : Uint8Array.prototype.subarray.call(this, from, to), name);
  },
  toLocaleString(this: any, encoding?: any) { return this.toString(encoding); },
  toJSON(this: any) { return { type: 'Buffer', data: Array.from(this) }; },
  slice(this: any, start?: number, end?: number) { return this.subarray(start, end); },
  equals(this: any, other: any) {
    if (!(other instanceof Uint8Array)) throw argumentError('otherBuffer', 'an instance of Buffer or Uint8Array', other);
    return this === other || (this.length === other.length && Buffer.compare(this, other) === 0);
  },
  compare(this: any, target: any, ts = 0, te = target.length, ss = 0, se = this.length) { return Buffer.compare(this.subarray(ss, se), target.subarray(ts, te)); },
  copy(this: any, target: any, targetStart = 0, start = 0, end = this.length) {
    const part = Uint8Array.prototype.subarray.call(this, start, Math.min(end, start + target.length - targetStart, this.length));
    if (part.length <= 0) return 0;
    target.set(part, targetStart);
    return part.length;
  },
  write(this: any, string: string, offset?: any, length?: any, encoding?: any) {
    if (typeof string !== 'string') throw argumentError('argument', 'of type string', string);
    if (typeof offset === 'string') { encoding = offset; offset = 0; length = undefined; }
    else if (typeof length === 'string') { encoding = length; length = undefined; }
    offset ??= 0;
    if (offset < 0 || offset > this.length) throw rangeError('offset', `>= 0 && <= ${this.length}`, offset);
    const room = Math.min(length ?? Infinity, this.length - offset);
    const name = encodingName(encoding);
    let data = text.encode(string, name);
    if (data.length > room) {
      let end = room;
      // Half a character isn't written.
      if (name === 'utf8') while (end > 0 && (data[end] & 0xc0) === 0x80) end--;
      else if (name === 'utf16le') end &= ~1;
      data = data.subarray(0, end);
    }
    this.set(data, offset);
    return data.length;
  },
  fill(this: any, value: any, start?: any, end?: any, encoding?: any) {
    if (typeof start === 'string') { encoding = start; start = 0; end = this.length; }
    else if (typeof end === 'string') { encoding = end; end = this.length; }
    start ??= 0;
    end ??= this.length;
    if (typeof value === 'number' || typeof value === 'boolean') return Uint8Array.prototype.fill.call(this, +value & 255, start, end);
    const data = typeof value === 'string' ? text.encode(value, encodingName(encoding)) : value;
    if (data.length === 0) {
      if (typeof value === 'string' && value !== '') throw codeError(TypeError, 'ERR_INVALID_ARG_VALUE', `The argument 'value' is invalid. Received '${value}'`);
      return Uint8Array.prototype.fill.call(this, 0, start, end);
    }
    for (let i = start, j = 0; i < end; i++) { this[i] = data[j]; if (++j === data.length) j = 0; }
    return this;
  },
  indexOf(this: any, value: any, offset?: any, encoding?: any) { return search(this, value, offset, encoding, true); },
  lastIndexOf(this: any, value: any, offset?: any, encoding?: any) { return search(this, value, offset, encoding, false); },
  includes(this: any, value: any, offset?: any, encoding?: any) { return search(this, value, offset, encoding, true) !== -1; },
  swap16(this: any) { return swap(this, 2); },
  swap32(this: any) { return swap(this, 4); },
  swap64(this: any) { return swap(this, 8); },
  [customInspect](this: any, _depth: any, context: any) {
    const max = 50, shown = Uint8Array.prototype.subarray.call(this, 0, max);
    let hex = text.decode(shown, 'hex').replace(/(.{2})/g, '$1 ').trim();
    if (this.length > max) hex += ` ... ${this.length - max} more byte${this.length - max > 1 ? 's' : ''}`;
    void context;
    return `<${this.constructor.name} ${hex}>`;
  },
};

function swap(buffer: any, bytes: number) {
  if (buffer.length % bytes) throw codeError(RangeError, 'ERR_INVALID_BUFFER_SIZE', `Buffer size must be a multiple of ${bytes * 8}-bits`);
  for (let i = 0; i < buffer.length; i += bytes) Uint8Array.prototype.subarray.call(buffer, i, i + bytes).reverse();
  return buffer;
}

function search(buffer: any, value: any, offset: any, encoding: any, forward: boolean): number {
  if (typeof offset === 'string') { encoding = offset; offset = undefined; }
  let from = offset === undefined ? (forward ? 0 : buffer.length) : Math.trunc(+offset);
  if (Number.isNaN(from)) from = forward ? 0 : buffer.length;
  if (from < 0) from += buffer.length;
  if (typeof value === 'number') {
    return forward ? Uint8Array.prototype.indexOf.call(buffer, value & 255, Math.max(from, 0)) : from < 0 ? -1 : Uint8Array.prototype.lastIndexOf.call(buffer, value & 255, from);
  }
  const data = typeof value === 'string' ? text.encode(value, encodingName(encoding)) : value;
  if (!(data instanceof Uint8Array)) throw argumentError('value', 'one of type number or string or an instance of Buffer or Uint8Array', value);
  const last = buffer.length - data.length;
  if (data.length === 0) return forward ? Math.min(Math.max(from, 0), buffer.length) : Math.min(from, buffer.length);
  if (forward) {
    for (let i = Math.max(from, 0); i <= last; i++) {
      i = Uint8Array.prototype.indexOf.call(buffer, data[0], i);
      if (i === -1 || i > last) return -1;
      if (matches(buffer, data, i)) return i;
    }
  } else {
    for (let i = Math.min(from, last); i >= 0; i--) if (matches(buffer, data, i)) return i;
  }
  return -1;
}
function matches(buffer: any, data: any, at: number) {
  for (let j = 0; j < data.length; j++) if (buffer[at + j] !== data[j]) return false;
  return true;
}

// The numbers: [name, bytes, DataView's name, least value, greatest value]
const integer = (value: any, min: any, max: any, bytes: number) => {
  if (value > max || value < min) {
    const n = typeof min === 'bigint' ? 'n' : '';
    const range = bytes > 4 || n ? (min == 0 ? `>= 0${n} and < 2${n} ** ${bytes * 8}${n}` : `>= -(2${n} ** ${bytes * 8 - 1}${n}) and < 2${n} ** ${bytes * 8 - 1}${n}`) : `>= ${min} and <= ${max}`;
    throw rangeError('value', range, value);
  }
};
const kinds: [string, number, string, any, any][] = [
  ['UInt8', 1, 'Uint8', 0, 255], ['Int8', 1, 'Int8', -128, 127], ['UInt16', 2, 'Uint16', 0, 65535], ['Int16', 2, 'Int16', -32768, 32767],
  ['UInt32', 4, 'Uint32', 0, 4294967295], ['Int32', 4, 'Int32', -2147483648, 2147483647],
  ['BigUInt64', 8, 'BigUint64', 0n, 0xffffffffffffffffn], ['BigInt64', 8, 'BigInt64', -0x8000000000000000n, 0x7fffffffffffffffn],
  ['Float', 4, 'Float32', undefined, undefined], ['Double', 8, 'Float64', undefined, undefined],
];
for (const [name, bytes, view, min, max] of kinds) {
  const get = (DataView.prototype as any)['get' + view], set = (DataView.prototype as any)['set' + view];
  for (const [suffix, little] of bytes === 1 ? [['', true]] as const : [['LE', true], ['BE', false]] as const) {
    const read = function (this: any, offset = 0) {
      if (this[offset] === undefined || this[offset + bytes - 1] === undefined) bounds(this, offset, bytes);
      for (let i = 0; i < bytes; i++) scratch.setUint8(i, this[offset + i]);
      return get.call(scratch, 0, little);
    };
    const write = function (this: any, value: any, offset = 0) {
      if (min !== undefined) {
        if (typeof min !== 'bigint') value = +value;
        integer(value, min, max, bytes);
      }
      if (this[offset] === undefined || this[offset + bytes - 1] === undefined) bounds(this, offset, bytes);
      set.call(scratch, 0, value, little);
      for (let i = 0; i < bytes; i++) this[offset + i] = scratch.getUint8(i);
      return offset + bytes;
    };
    methods['read' + name + suffix] = read;
    methods['write' + name + suffix] = write;
    if (name.includes('UInt')) {
      methods['read' + name.replace('UInt', 'Uint') + suffix] = read;
      methods['write' + name.replace('UInt', 'Uint') + suffix] = write;
    }
  }
}
// The hottest of them (protocol parsers), written out.
methods.readUInt8 = methods.readUint8 = function (this: any, offset = 0) { const v = this[offset]; if (v === undefined) bounds(this, offset, 1); return v; };
methods.readUInt32BE = methods.readUint32BE = function (this: any, offset = 0) {
  const last = this[offset + 3];
  if (this[offset] === undefined || last === undefined) bounds(this, offset, 4);
  return this[offset] * 0x1000000 + (this[offset + 1] << 16) + (this[offset + 2] << 8) + last;
};
methods.readInt32BE = function (this: any, offset = 0) { return methods.readUInt32BE.call(this, offset) | 0; };
methods.readUInt16BE = methods.readUint16BE = function (this: any, offset = 0) {
  if (this[offset] === undefined || this[offset + 1] === undefined) bounds(this, offset, 2);
  return (this[offset] << 8) + this[offset + 1];
};
for (const [suffix, little] of [['LE', true], ['BE', false]] as const) {
  const readUnsigned = function (this: any, offset: number, bytes: number) {
    bounds(this, offset, bytes);
    let value = 0;
    for (let i = 0; i < bytes; i++) value = value * 256 + this[little ? offset + bytes - 1 - i : offset + i];
    return value;
  };
  const writeInteger = (signed: boolean) => function (this: any, value: number, offset: number, bytes: number) {
    value = +value;
    const max = signed ? 2 ** (bytes * 8 - 1) - 1 : 2 ** (bytes * 8) - 1;
    integer(value, signed ? -max - 1 : 0, max, bytes);
    bounds(this, offset, bytes);
    if (value < 0) value += 2 ** (bytes * 8);
    for (let i = 0; i < bytes; i++) { this[little ? offset + i : offset + bytes - 1 - i] = value % 256; value = Math.floor(value / 256); }
    return offset + bytes;
  };
  methods['readUInt' + suffix] = methods['readUint' + suffix] = readUnsigned;
  methods['readInt' + suffix] = function (this: any, offset: number, bytes: number) {
    const value = readUnsigned.call(this, offset, bytes);
    return value >= 2 ** (bytes * 8 - 1) ? value - 2 ** (bytes * 8) : value;
  };
  methods['writeUInt' + suffix] = methods['writeUint' + suffix] = writeInteger(false);
  methods['writeInt' + suffix] = writeInteger(true);
}
for (const [short, name] of [['utf8', 'utf8'], ['latin1', 'latin1'], ['ascii', 'ascii'], ['hex', 'hex'], ['base64', 'base64'], ['base64url', 'base64url'], ['ucs2', 'utf16le']]) {
  methods[short + 'Slice'] = function (this: any, start?: number, end?: number) { return this.toString(name, start, end); };
  methods[short + 'Write'] = function (this: any, string: string, offset?: number, length?: number) { return this.write(string, offset, length, name); };
}
for (const key of Reflect.ownKeys(methods)) Object.defineProperty(FastBuffer.prototype, key, { value: methods[key as string], writable: true, configurable: true, enumerable: true });
Object.defineProperty(FastBuffer.prototype, 'parent', { configurable: true, enumerable: true, get(this: any) { return this.buffer; } });
Object.defineProperty(FastBuffer.prototype, 'offset', { configurable: true, enumerable: true, get(this: any) { return this.byteOffset; } });

export function btoa(input: any): string {
  const string = String(input);
  for (let i = 0; i < string.length; i++) if (string.charCodeAt(i) > 255) throw domError('Invalid character', 'InvalidCharacterError', 5);
  return text.decode(text.encode(string, 'latin1'), 'base64');
}
export function atob(input: any): string {
  const string = String(input).replace(/[\t\n\f\r ]/g, '').replace(/={1,2}$/, '');
  if (string.length % 4 === 1 || /[^A-Za-z0-9+/]/.test(string)) throw domError('The string to be decoded is not correctly encoded.', 'InvalidCharacterError', 5);
  return text.decode(text.encode(string, 'base64'), 'latin1');
}
function domError(message: string, name: string, code: number) {
  const DOMException = (globalThis as any).DOMException;
  return DOMException ? new DOMException(message, name) : Object.assign(new Error(message), { name, code });
}

export const isUtf8 = (data: any): boolean => text.isUtf8(data);
export const isAscii = (data: any): boolean => data.every((b: number) => b < 128);
export const transcode = (data: any, from: string, to: string) => Buffer.from(Buffer.from(data).toString(from), to);
export const kMaxLength = 9007199254740991;
export const kStringMaxLength = 536870888;
export const constants = { MAX_LENGTH: kMaxLength, MAX_STRING_LENGTH: kStringMaxLength };
export const INSPECT_MAX_BYTES = 50;
export const SlowBuffer = Buffer;
const blob = (): any => N.requireModule('blinkrun:node/blob.ts');
export const resolveObjectURL = (url: string) => blob().resolveObjectURL(url);
export default {
  Buffer, SlowBuffer, btoa, atob, isUtf8, isAscii, transcode, kMaxLength, kStringMaxLength, constants, INSPECT_MAX_BYTES, resolveObjectURL,
  get Blob() { return blob().Blob; }, get File() { return blob().File; },
};
