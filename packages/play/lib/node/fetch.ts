import { wrap } from './buffer.ts';
import { Blob, File } from './blob.ts';
import { library } from './errors.ts';
import { toBytes } from './fs.ts';

const N = globalThis.__blinkrun;
const inspectName = Symbol.for('nodejs.util.inspect.custom');

export class Headers {
  _map = new Map<string, [string, string][]>();
  constructor(init?: any) {
    if (!init) return;
    if (init instanceof Headers) for (const list of init._map.values()) for (const [k, v] of list) this.append(k, v);
    else if (typeof init[Symbol.iterator] === 'function') for (const [k, v] of init) this.append(k, v);
    else for (const key of Object.keys(init)) this.append(key, init[key]);
  }
  _name(name: any) { name = `${name}`; if (!/^[!#$%&'*+\-.^_`|~A-Za-z0-9]+$/.test(name)) throw new TypeError(`Headers.append: ${name} is an invalid header name.`); return name.toLowerCase(); }
  append(name: any, value: any) { const key = this._name(name); value = `${value}`.trim(); if (/[\0\r\n]/.test(value)) throw new TypeError(`Headers.append: ${value} is an invalid header value.`); const list = this._map.get(key); list ? list.push([name, value]) : this._map.set(key, [[`${name}`, value]]); }
  set(name: any, value: any) { this._map.delete(this._name(name)); this.append(name, value); }
  get(name: any) { return this._map.get(this._name(name))?.map(([, v]) => v).join(', ') ?? null; }
  has(name: any) { return this._map.has(this._name(name)); }
  delete(name: any) { this._map.delete(this._name(name)); }
  getSetCookie() { return this._map.get('set-cookie')?.map(([, v]) => v) ?? []; }
  forEach(callback: any, self?: any) { for (const [k, v] of this) callback.call(self, v, k, this); }
  *entries(): any { for (const key of [...this._map.keys()].sort()) if (key === 'set-cookie') for (const v of this.getSetCookie()) yield [key, v]; else yield [key, this.get(key)]; }
  *keys(): any { for (const [k] of this) yield k; }
  *values(): any { for (const [, v] of this) yield v; }
  [Symbol.iterator]() { return this.entries(); }
  _list() { return [...this._map.values()].flat().map(([name, value]) => ({ name, value })); }
  [inspectName](_: any, options: any, inspect: any) { return 'Headers ' + inspect(Object.fromEntries([...this._map.values()].map(list => [list[0][0], list.map(([, v]) => v).join(', ')])), options); }
}

export class FormData {
  _items: [string, any][] = [];
  _wrap(value: any, name?: string) { return value instanceof Blob ? (value instanceof File && name === undefined ? value : new File([value], name ?? 'blob', { type: value.type })) : `${value}`; }
  append(key: any, value: any, name?: string) { this._items.push([`${key}`, this._wrap(value, name)]); }
  set(key: any, value: any, name?: string) { const at = this._items.findIndex(([k]) => k === `${key}`); this.delete(key); this._items.splice(at < 0 ? this._items.length : at, 0, [`${key}`, this._wrap(value, name)]); }
  get(key: any) { return this._items.find(([k]) => k === `${key}`)?.[1] ?? null; }
  getAll(key: any) { return this._items.filter(([k]) => k === `${key}`).map(([, v]) => v); }
  has(key: any) { return this._items.some(([k]) => k === `${key}`); }
  delete(key: any) { this._items = this._items.filter(([k]) => k !== `${key}`); }
  forEach(callback: any, self?: any) { for (const [k, v] of this._items) callback.call(self, v, k, this); }
  *entries(): any { yield* this._items; }
  *keys(): any { for (const [k] of this._items) yield k; }
  *values(): any { for (const [, v] of this._items) yield v; }
  [Symbol.iterator]() { return this.entries(); }
}
export function encodeForm(form: FormData): { body: any; type: string } {
  const boundary = '----formdata-blinkrun-' + String(Math.random()).slice(2), Buffer = (globalThis as any).Buffer, parts: any[] = [];
  const escape = (text: string) => text.replace(/\n/g, '%0A').replace(/\r/g, '%0D').replace(/"/g, '%22');
  for (const [key, value] of form._items) {
    parts.push(Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="${escape(key)}"`));
    if (typeof value === 'string') parts.push(Buffer.from(`\r\n\r\n${value.replace(/\r?\n|\r/g, '\r\n')}\r\n`));
    else parts.push(Buffer.from(`; filename="${escape(value.name)}"\r\nContent-Type: ${value.type || 'application/octet-stream'}\r\n\r\n`), value._data, Buffer.from('\r\n'));
  }
  parts.push(Buffer.from(`--${boundary}--\r\n`));
  return { body: Buffer.concat(parts), type: `multipart/form-data; boundary=${boundary}` };
}

/** What Request and Response share: a body that is read once. */
class Body {
  _bytes: any = null; _stream: any = null; bodyUsed = false; headers!: Headers;
  _setBody(body: any) {
    if (body === undefined || body === null) return;
    let type: string | undefined;
    if (typeof body === 'string') { this._bytes = toBytes(body); type = 'text/plain;charset=UTF-8'; }
    else if (body instanceof Blob) { this._bytes = body._data; type = body.type || undefined; }
    else if (body instanceof FormData) ({ body: this._bytes, type } = encodeForm(body));
    else if (body instanceof (globalThis as any).URLSearchParams) { this._bytes = toBytes(body.toString()); type = 'application/x-www-form-urlencoded;charset=UTF-8'; }
    else if (ArrayBuffer.isView(body) || body instanceof ArrayBuffer) this._bytes = toBytes(body);
    else if (typeof body[Symbol.asyncIterator] === 'function' || body.getReader) this._stream = body.getReader ? body : library('node/stream_web.ts').ReadableStream.from(body);
    else { this._bytes = toBytes(String(body)); type = 'text/plain;charset=UTF-8'; }
    if (type && !this.headers.has('content-type')) this.headers.set('content-type', type);
  }
  get body(): any { return this._stream ?? (this._bytes ? (this._stream = library('node/stream_web.ts').streamOf(this._bytes)) : null); }
  async _all(): Promise<any> {
    if (this.bodyUsed || this._stream?.locked) throw new TypeError('Body is unusable: Body has already been read');
    if (!this._bytes && !this._stream) return wrap(new Uint8Array(0));
    this.bodyUsed = true;
    if (this._bytes) return wrap(this._bytes);
    const parts: any[] = [];
    for await (const chunk of this._stream) parts.push(typeof chunk === 'string' ? toBytes(chunk) : chunk);
    return (globalThis as any).Buffer.concat(parts);
  }
  async text() { const text = (await this._all()).toString(); return text.charCodeAt(0) === 0xfeff ? text.slice(1) : text; }
  async json() { return JSON.parse(await this.text()); }
  async arrayBuffer() { return new Uint8Array(await this._all()).buffer; }
  async bytes() { return new Uint8Array(await this._all()); }
  async blob() { return new Blob([await this._all()], { type: this.headers.get('content-type') ?? '' }); }
  async formData() {
    const type = this.headers.get('content-type') ?? '', data = await this._all(), form = new FormData();
    if (type.startsWith('application/x-www-form-urlencoded')) { for (const [k, v] of new (globalThis as any).URLSearchParams(data.toString())) form.append(k, v); return form; }
    const boundary = /boundary="?([^";]+)/.exec(type)?.[1];
    if (!boundary) throw new TypeError('Content-Type was not one of "multipart/form-data" or "application/x-www-form-urlencoded".');
    for (const part of data.toString('latin1').split('--' + boundary).slice(1, -1)) {
      const at = part.indexOf('\r\n\r\n'), head = part.slice(0, at), raw = (globalThis as any).Buffer.from(part.slice(at + 4, -2), 'latin1');
      const name = (globalThis as any).Buffer.from(/ name="([^"]*)"/.exec(head)?.[1] ?? '', 'latin1').toString(), file = /filename="([^"]*)"/.exec(head)?.[1];
      form.append(name, file === undefined ? raw.toString() : new File([raw], (globalThis as any).Buffer.from(file, 'latin1').toString(), { type: /content-type:\s*(.*)/i.exec(head)?.[1]?.trim() }));
    }
    return form;
  }
}
export class Request extends Body {
  url: string; method: string; signal: any; redirect: string; credentials: string; mode = 'cors'; cache = 'default'; referrer = 'about:client'; duplex = 'half';
  constructor(input: any, init: any = {}) {
    super();
    const from = input instanceof Request ? input : null;
    this.url = from ? from.url : new (globalThis as any).URL(input).href;
    const method = `${init.method ?? from?.method ?? 'GET'}`;
    this.method = /^(get|head|post|put|delete|options)$/i.test(method) ? method.toUpperCase() : method;
    this.headers = new Headers(init.headers ?? from?.headers);
    this.signal = init.signal ?? from?.signal ?? new (globalThis as any).AbortController().signal;
    this.redirect = init.redirect ?? from?.redirect ?? 'follow';
    this.credentials = init.credentials ?? from?.credentials ?? 'same-origin';
    if (init.body != null && (this.method === 'GET' || this.method === 'HEAD')) throw new TypeError('Request with GET/HEAD method cannot have body.');
    if (init.body !== undefined) this._setBody(init.body); else if (from) { this._bytes = from._bytes; this._stream = from._stream; }
  }
  clone() { return new Request(this); }
}
export class Response extends Body {
  status: number; statusText: string; url = ''; redirected = false; type = 'default';
  constructor(body?: any, init: any = {}) { super(); this.status = init.status ?? 200; this.statusText = `${init.statusText ?? ''}`; this.headers = new Headers(init.headers); this._setBody(body); }
  get ok() { return this.status >= 200 && this.status < 300; }
  clone() { const copy = new Response(this._bytes, { status: this.status, statusText: this.statusText, headers: this.headers }); copy.url = this.url; copy.redirected = this.redirected; copy.type = this.type; return copy; }
  static json(data: any, init: any = {}) { const headers = new Headers(init.headers); if (!headers.has('content-type')) headers.set('content-type', 'application/json'); return new Response(JSON.stringify(data), { ...init, headers }); }
  static error() { const r = new Response(null, { status: 200 }); r.status = 0; r.type = 'error'; return r; }
  static redirect(url: any, status = 302) { return new Response(null, { status, headers: { location: new (globalThis as any).URL(url).href } }); }
}
for (const type of [Headers, FormData, Request, Response]) Object.defineProperty(type.prototype, Symbol.toStringTag, { value: type.name, configurable: true });

let lastToken = 1 << 30;
export async function fetch(input: any, init?: any): Promise<Response> {
  const request = new Request(input, init), signal = request.signal;
  signal.throwIfAborted();
  if (request.url.startsWith('data:')) { const [, type, encoding, data] = /^data:([^,]*?)(;base64)?,(.*)$/s.exec(request.url)!; const r = new Response(encoding ? (globalThis as any).Buffer.from(decodeURIComponent(data), 'base64') : decodeURIComponent(data), { headers: { 'content-type': type || 'text/plain;charset=US-ASCII' } }); r.url = request.url; return r; }
  const headers = request.headers._list(), token = lastToken++;
  const add = (name: string, value: string) => { if (!request.headers.has(name)) headers.push({ name, value }); };
  add('accept', '*/*');
  add('accept-language', '*');
  add('user-agent', 'node');
  add('accept-encoding', 'gzip, deflate, br');
  const body = request._bytes || request._stream ? await request._all() : undefined;
  if (request._bytes || request._stream) request.bodyUsed = true;
  return new Promise((resolve, reject) => {
    const abort = () => { N.cancelRequest(token); reject(signal.reason); };
    signal.addEventListener('abort', abort, { once: true });
    N.request(0, { token, url: request.url, method: request.method, headers, body, timeout: 0, maxRedirects: request.redirect === 'follow' ? 20 : -1, maxRetries: 0, ignoreHTTPSErrors: (globalThis as any).process.env.NODE_TLS_REJECT_UNAUTHORIZED === '0' }).then(answer => {
      signal.removeEventListener('abort', abort);
      if (request.redirect === 'error' && [301, 302, 303, 307, 308].includes(answer.status)) return reject(failed('unexpected redirect'));
      const response = new Response(null, { status: answer.status, statusText: answer.statusText, headers: answer.headers.map(h => [h.name, h.value]) });
      if (answer.body.length || ![101, 204, 205, 304].includes(answer.status)) response._bytes = answer.body;
      response.url = answer.url;
      response.redirected = answer.redirected;
      response.type = 'basic';
      resolve(response);
    }, failure => { signal.removeEventListener('abort', abort); reject(failed(failure.message, failure.code)); });
  });
}
function failed(message: string, code?: string) { const error: any = new TypeError('fetch failed'); error.cause = Object.assign(new Error(message), code ? { code } : {}); return error; }
