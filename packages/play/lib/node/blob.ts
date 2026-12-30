import { Buffer } from './buffer.ts';
import { toBytes } from './fs.ts';
import { library } from './errors.ts';

export class Blob {
  _data: any;
  type: string;
  constructor(parts: any = [], options?: any) {
    if (typeof parts !== 'object' || typeof parts[Symbol.iterator] !== 'function') throw new TypeError('The "sources" argument must be a sequence');
    this._data = Buffer.concat([...parts].map(part => (part instanceof Blob ? part._data : typeof part === 'object' && (ArrayBuffer.isView(part) || part instanceof ArrayBuffer) ? toBytes(part) : Buffer.from(String(part).toWellFormed()))));
    this.type = /^[ -~]*$/.test(options?.type ?? '') ? String(options?.type ?? '').toLowerCase() : '';
    Object.defineProperty(this, '_data', { enumerable: false });
  }
  get size() { return this._data.length; }
  slice(start?: number, end?: number, type?: string) { return new Blob([this._data.subarray(start, end)], { type }); }
  async text() { return this._data.toString(); }
  async arrayBuffer() { return new Uint8Array(this._data).buffer; }
  async bytes() { return new Uint8Array(this._data); }
  stream() { return library('node/stream_web.ts').streamOf(this._data); }
}
export class File extends Blob {
  name: string;
  lastModified: number;
  webkitRelativePath = '';
  constructor(parts: any, name: any, options?: any) { super(parts, options); this.name = String(name); this.lastModified = options?.lastModified ?? Date.now(); }
}
for (const type of [Blob, File]) Object.defineProperty(type.prototype, Symbol.toStringTag, { value: type.name, configurable: true });

const urls = new Map<string, Blob>();
export function createObjectURL(blob: Blob) { const url = 'blob:nodedata:' + library('node/crypto.ts').randomUUID(); urls.set(url, blob); return url; }
export const revokeObjectURL = (url: string) => { urls.delete(url); };
export const resolveObjectURL = (url: string) => urls.get(url);
