import { argumentError, codeError, library } from './errors.ts';

const native = globalThis.__blinkrun.url;
const customInspect = Symbol.for('nodejs.util.inspect.custom');

const hexDigits = '0123456789ABCDEF';
/** application/x-www-form-urlencoded: letters, digits and *-._ stay, a space is +. */
function encodeForm(value: string): string {
  if (/^[A-Za-z0-9*\-._]*$/.test(value)) return value;
  let out = '';
  for (const byte of globalThis.__blinkrun.text.encode(value.toWellFormed(), 'utf8')) {
    if ((byte >= 48 && byte <= 57) || (byte >= 65 && byte <= 90) || (byte >= 97 && byte <= 122) || byte === 42 || byte === 45 || byte === 46 || byte === 95) out += String.fromCharCode(byte);
    else out += byte === 32 ? '+' : '%' + hexDigits[byte >> 4] + hexDigits[byte & 15];
  }
  return out;
}
function decodeForm(value: string): string {
  if (!/[%+]/.test(value)) return value;
  value = value.replace(/\+/g, ' ');
  try { return decodeURIComponent(value); } catch {}
  const bytes: number[] = [];
  const raw = globalThis.__blinkrun.text.encode(value, 'utf8');
  for (let i = 0; i < raw.length; i++) {
    const hex = raw[i] === 37 ? String.fromCharCode(raw[i + 1], raw[i + 2]) : '';
    if (/^[0-9a-fA-F]{2}$/.test(hex)) { bytes.push(parseInt(hex, 16)); i += 2; } else bytes.push(raw[i]);
  }
  return globalThis.__blinkrun.text.decode(new Uint8Array(bytes), 'utf8');
}

export class URLSearchParams {
  _list: [string, string][] = [];
  _url: any = null;

  constructor(init?: any) {
    if (init === undefined || init === null) return;
    if (typeof init === 'object' || typeof init === 'function') {
      if (typeof init[Symbol.iterator] === 'function') {
        for (const pair of init) {
          const [key, value, ...rest] = [...pair];
          if (value === undefined && rest.length === 0 && [...pair].length !== 2) throw codeError(TypeError, 'ERR_INVALID_TUPLE', 'Each query pair must be an iterable [name, value] tuple');
          this._list.push([String(key).toWellFormed(), String(value).toWellFormed()]);
        }
      } else {
        for (const key of Reflect.ownKeys(init)) if (typeof key === 'string' && Object.getOwnPropertyDescriptor(init, key)!.enumerable) this._list.push([key.toWellFormed(), String(init[key]).toWellFormed()]);
      }
    } else {
      this._parse(String(init));
    }
  }
  _parse(text: string) {
    if (text[0] === '?') text = text.slice(1);
    this._list = [];
    if (!text) return;
    for (const part of text.split('&')) {
      if (!part) continue;
      const at = part.indexOf('=');
      this._list.push(at < 0 ? [decodeForm(part), ''] : [decodeForm(part.slice(0, at)), decodeForm(part.slice(at + 1))]);
    }
  }
  _changed() { this._url?._set('search', this.toString(), true); }
  get size() { return this._list.length; }
  append(name: any, value: any) { this._list.push([String(name).toWellFormed(), String(value).toWellFormed()]); this._changed(); }
  delete(name: any, value?: any) {
    name = String(name);
    this._list = this._list.filter(([k, v]) => k !== name || (value !== undefined && v !== String(value)));
    this._changed();
  }
  get(name: any) { name = String(name); return this._list.find(([k]) => k === name)?.[1] ?? null; }
  getAll(name: any) { name = String(name); return this._list.filter(([k]) => k === name).map(([, v]) => v); }
  has(name: any, value?: any) { name = String(name); return this._list.some(([k, v]) => k === name && (value === undefined || v === String(value))); }
  set(name: any, value: any) {
    name = String(name).toWellFormed();
    value = String(value).toWellFormed();
    const at = this._list.findIndex(([k]) => k === name);
    if (at < 0) this._list.push([name, value]);
    else {
      this._list = this._list.filter(([k], i) => i <= at || k !== name);
      this._list[at] = [name, value];
    }
    this._changed();
  }
  sort() { this._list.sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0)); this._changed(); }
  forEach(callback: any, self?: any) { for (const [k, v] of this._list) callback.call(self, v, k, this); }
  *entries(): any { for (const [k, v] of this._list) yield [k, v]; }
  *keys(): any { for (const [k] of this._list) yield k; }
  *values(): any { for (const [, v] of this._list) yield v; }
  toString() { return this._list.map(([k, v]) => encodeForm(k) + '=' + encodeForm(v)).join('&'); }
  [customInspect](_depth: any, options: any, inspect: any) {
    const pairs = this._list.map(([k, v]) => `${inspect(k, options)} => ${inspect(v, options)}`);
    return `URLSearchParams {${pairs.length ? ' ' + pairs.join(', ') + ' ' : ''}}`;
  }
}
Object.defineProperty(URLSearchParams.prototype, Symbol.iterator, { value: URLSearchParams.prototype.entries, writable: true, configurable: true });
Object.defineProperty(URLSearchParams.prototype, Symbol.toStringTag, { value: 'URLSearchParams', configurable: true });

// One parse per text: routing and matching ask for the same few URLs again and again.
let lastInput: string | undefined, lastBase: string | undefined, lastParts: any;

export class URL {
  _parts: any;
  _query: URLSearchParams | null = null;
  constructor(input: any, base?: any) {
    if (arguments.length === 0) throw codeError(TypeError, 'ERR_MISSING_ARGS', 'The "url" argument must be specified');
    input = `${input}`;
    if (base !== undefined) base = `${base}`;
    if (input !== lastInput || base !== lastBase) {
      const parts = native.parse(input, base);
      if (!parts) {
        const error = codeError(TypeError, 'ERR_INVALID_URL', 'Invalid URL');
        error.input = input;
        if (base !== undefined) error.base = base;
        throw error;
      }
      lastInput = input;
      lastBase = base;
      lastParts = parts;
    }
    this._parts = lastParts;
  }
  static canParse(input: any, base?: any) { return native.parse(`${input}`, base === undefined ? undefined : `${base}`) !== null; }
  static parse(input: any, base?: any) { try { return new URL(input, base); } catch { return null; } }
  static createObjectURL(blob: any) { return globalThis.__blinkrun.requireModule('blinkrun:node/blob.ts').createObjectURL(blob); }
  static revokeObjectURL(url: string) { globalThis.__blinkrun.requireModule('blinkrun:node/blob.ts').revokeObjectURL(url); }
  _set(part: any, value: any, fromQuery = false) {
    this._parts = native.set(this._parts.href, part, `${value}`);
    if (this._query && !fromQuery && (part === 'search' || part === 'href')) this._query._parse(this._parts.search);
  }
  get searchParams() {
    if (!this._query) {
      this._query = new URLSearchParams(this._parts.search);
      this._query._url = this;
    }
    return this._query;
  }
  get origin() { return this._parts.origin; }
  toString() { return this._parts.href; }
  toJSON() { return this._parts.href; }
  [customInspect](_depth: any, options: any, inspect: any) {
    const { href, origin, protocol, username, password, host, hostname, port, pathname, search, hash } = this._parts;
    return 'URL ' + inspect({ href, origin, protocol, username, password, host, hostname, port, pathname, search, searchParams: this.searchParams, hash }, options);
  }
}
for (const part of ['href', 'protocol', 'username', 'password', 'host', 'hostname', 'port', 'pathname', 'search', 'hash']) {
  Object.defineProperty(URL.prototype, part, {
    configurable: true, enumerable: true,
    get(this: any) { return this._parts[part]; },
    set(this: any, value: any) {
      if (part === 'href' && !native.parse(`${value}`)) throw codeError(TypeError, 'ERR_INVALID_URL', 'Invalid URL');
      this._set(part, value);
    },
  });
}
Object.defineProperty(URL.prototype, Symbol.toStringTag, { value: 'URL', configurable: true });
export interface URL { href: string; protocol: string; username: string; password: string; host: string; hostname: string; port: string; pathname: string; search: string; hash: string }

export function fileURLToPath(url: any): string {
  if (typeof url === 'string') url = new URL(url);
  else if (!url?.href) throw argumentError('path', 'of type string or an instance of URL', url);
  if (url.protocol !== 'file:') throw codeError(TypeError, 'ERR_INVALID_URL_SCHEME', 'The URL must be of scheme file');
  if (url.hostname !== '') throw codeError(TypeError, 'ERR_INVALID_FILE_URL_HOST', `File URL host must be "localhost" or empty on ${globalThis.__blinkrun.process.platform}`);
  if (/%2f/i.test(url.pathname)) throw codeError(TypeError, 'ERR_INVALID_FILE_URL_PATH', 'File URL path must not include encoded / characters');
  return url.pathname.includes('%') ? decodeURIComponent(url.pathname) : url.pathname;
}
/** The text of `pathToFileURL(path).href`, for the loader. */
export function fileUrl(path: string): string {
  return 'file://' + (/[^A-Za-z0-9/._@+\-]/.test(path) ? encodeURI(path).replace(/[?#\\]/g, c => '%' + c.charCodeAt(0).toString(16).toUpperCase()) : path);
}
export function pathToFileURL(path: string): URL {
  const absolute = globalThis.__blinkrun.requireModule('blinkrun:node/path.ts').resolve(path);
  return new URL(fileUrl(path.endsWith('/') && absolute !== '/' ? absolute + '/' : absolute));
}
export const domainToASCII = (domain: string) => native.domainToASCII(domain);
export const domainToUnicode = (domain: string) => native.domainToUnicode(domain);
export function urlToHttpOptions(url: any) {
  const options: any = { protocol: url.protocol, hostname: url.hostname.replace(/^\[(.*)\]$/, '$1'), hash: url.hash, search: url.search, pathname: url.pathname, path: url.pathname + url.search, href: url.href };
  if (url.port !== '') options.port = Number(url.port);
  if (url.username || url.password) options.auth = `${decodeURIComponent(url.username)}:${decodeURIComponent(url.password)}`;
  return options;
}

// ---- url.parse and its family, the old interface
export function Url(this: any) {
  for (const name of ['protocol', 'slashes', 'auth', 'host', 'port', 'hostname', 'hash', 'search', 'query', 'pathname', 'path', 'href']) this[name] = null;
}
export function parse(input: any, query = false, slashesDenoteHost = false): any {
  if (typeof input !== 'string') { if (input instanceof (Url as any)) return input; throw argumentError('url', 'of type string', input); }
  const result: any = new (Url as any)();
  let rest = input.trim().replace(/\\(?=[^?#]*(?:[?#]|$))/g, '/');
  const hash = rest.indexOf('#');
  if (hash >= 0) { result.hash = rest.slice(hash); rest = rest.slice(0, hash); }
  const question = rest.indexOf('?');
  if (question >= 0) { result.search = rest.slice(question); result.query = query ? library('node/querystring.ts').parse(rest.slice(question + 1)) : rest.slice(question + 1); rest = rest.slice(0, question); }
  else if (query) { result.search = ''; result.query = Object.create(null); }
  const protocol = /^[a-z][a-z0-9.+-]*:/i.exec(rest);
  if (protocol) { result.protocol = protocol[0].toLowerCase(); rest = rest.slice(protocol[0].length); }
  const special = /^(https?|ftp|gopher|file|wss?):$/.test(result.protocol ?? '');
  const slashes = rest.startsWith('//') && !!(protocol || slashesDenoteHost);
  if (slashes || (protocol && !special && result.protocol !== 'javascript:')) {
    if (slashes) { result.slashes = true; rest = rest.slice(2); }
    const end = rest.search(/[/]/);
    let host = end < 0 ? rest : rest.slice(0, end);
    rest = end < 0 ? '' : rest.slice(end);
    const at = host.lastIndexOf('@');
    if (at >= 0) { result.auth = decodeURIComponent(host.slice(0, at)); host = host.slice(at + 1); }
    const port = /:(\d*)$/.exec(host);
    if (port) { if (port[1]) result.port = port[1]; host = host.slice(0, port.index); }
    result.hostname = host.toLowerCase().replace(/^\[(.*)\]$/, '$1');
    result.host = host.toLowerCase() + (result.port ? ':' + result.port : '');
  }
  if (rest) result.pathname = rest.replace(/[ "<>`{}|^]/g, encodeURIComponent);
  else if (special && result.hostname) result.pathname = '/';
  if (result.pathname || result.search) result.path = (result.pathname ?? '') + (result.search ?? '');
  result.href = format(result);
  return result;
}
export function format(value: any, options?: any): string {
  if (typeof value === 'string') return parse(value).href;
  if (value instanceof URL) {
    const { protocol, username, password, host, pathname, search, hash } = value as any;
    const auth = options?.auth !== false && (username || password) ? username + (password ? ':' + password : '') + '@' : '';
    return protocol + (host || protocol === 'file:' ? '//' : '') + auth + host + pathname + (options?.search === false ? '' : search) + (options?.fragment === false ? '' : hash);
  }
  let protocol = value.protocol ?? '';
  if (protocol && !protocol.endsWith(':')) protocol += ':';
  let host = '';
  if (value.host) host = value.host;
  else if (value.hostname) host = (value.hostname.includes(':') ? `[${value.hostname}]` : value.hostname) + (value.port ? ':' + value.port : '');
  if (host && value.auth) host = encodeURIComponent(value.auth).replace(/%3A/i, ':') + '@' + host;
  let pathname = value.pathname ?? '';
  let search = value.search || (value.query !== null && typeof value.query === 'object' && Object.keys(value.query).length ? '?' + library('node/querystring.ts').stringify(value.query) : '');
  if (search && search[0] !== '?') search = '?' + search;
  let hash = value.hash ?? '';
  if (hash && hash[0] !== '#') hash = '#' + hash;
  const slashes = value.slashes || ((!protocol || /^(https?|ftp|gopher|file|wss?):$/.test(protocol)) && host !== '');
  if (slashes && pathname && pathname[0] !== '/') pathname = '/' + pathname;
  return protocol + (slashes ? '//' : '') + host + pathname.replace(/[?#]/g, encodeURIComponent) + search.replace('#', '%23') + hash;
}
export function resolve(from: string, to: string): string {
  const base = new URL(from, 'resolve://');
  const resolved = new URL(to, base as any);
  return resolved.protocol === 'resolve:' ? resolved.pathname + resolved.search + resolved.hash : resolved.href;
}
export const resolveObject = (from: any, to: any) => parse(resolve(format(from), format(to)));
export default { URL, URLSearchParams, Url, parse, format, resolve, resolveObject, fileURLToPath, pathToFileURL, domainToASCII, domainToUnicode, urlToHttpOptions };
