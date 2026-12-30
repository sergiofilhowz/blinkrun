/** `request`: HTTP outside of pages. Adapted in part from playwright-core's client/fetch.js and server/fetch.js (Apache-2.0, see NOTICE). */
import { Buffer, wrap } from '../node/buffer.ts';
import { api, assert, currentCall, instrumentation, isString, Timeouts } from './api.ts';
import { ArgumentError, TargetClosedError, toError } from './errors.ts';
import { headersObject } from './network.ts';
import { absoluteURL, headersToArray, mimeOf, shortURL } from './strings.ts';
import type { Header, HttpResponse } from '../native.d.ts';
import { types, valid } from './valid.ts';

const N = globalThis.__blinkrun;
const inspect = Symbol.for('nodejs.util.inspect.custom');

const has = (headers: Header[], name: string) => headers.find(h => h.name.toLowerCase() === name);
function setHeader(headers: Header[], name: string, value: string, keep = false) {
  const existing = has(headers, name.toLowerCase());
  if (!existing) headers.push({ name, value });
  else if (!keep) existing.value = value;
}
const pairs = (map: any): [string, string][] => Object.entries(map).filter(([, value]) => value !== undefined).map(([name, value]) => [name, String(value)]);

async function multipart(form: any): Promise<{ type: string; body: any }> {
  const boundary = '----WebKitFormBoundary' + Buffer.from(N.crypto.randomBytes(12)).toString('hex').slice(0, 16), chunks: any[] = [];
  const text = (value: string) => chunks.push(Buffer.from(value));
  const add = (name: string, value: any, file?: { name: string; mimeType?: string }) => {
    text(`--${boundary}\r\ncontent-disposition: form-data; name="${name}"`);
    if (file) text(`; filename="${file.name}"\r\ncontent-type: ${file.mimeType || mimeOf(file.name) || 'application/octet-stream'}`);
    text('\r\n\r\n');
    chunks.push(typeof value === 'string' ? Buffer.from(value) : wrap(value));
    text('\r\n');
  };
  const isForm = typeof form.entries === 'function' && typeof form.append === 'function';
  for (const [name, value] of (isForm ? [...form.entries()] : Object.entries(form)) as [string, any][]) {
    if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') { if (String(value)) add(name, String(value)); }
    else if (value.name && value.mimeType && value.buffer) {
      if (!Buffer.isBuffer(value.buffer)) throw new Error(`Unexpected buffer type of 'data.${name}'`);
      add(name, value.buffer, value);
    } else if (typeof value.arrayBuffer === 'function') add(name, new Uint8Array(await value.arrayBuffer()), { name: value.name, mimeType: value.type });
    else {
      const parts: any[] = [];
      for await (const part of value) parts.push(Buffer.from(part));
      add(name, Buffer.concat(parts), { name: String(value.path).split('/').pop()! });
    }
  }
  text(`--${boundary}--\r\n`);
  return { type: `multipart/form-data; boundary=${boundary}`, body: Buffer.concat(chunks) };
}
function encode(options: any, headers: Header[]): any {
  const { data, form } = options;
  if (data !== undefined) {
    const type = has(headers, 'content-type')?.value;
    if (Buffer.isBuffer(data)) { setHeader(headers, 'content-type', 'application/octet-stream', true); return data; }
    if (isString(data) && type !== 'application/json') { setHeader(headers, 'content-type', 'application/octet-stream', true); return Buffer.from(String(data), 'utf8'); }
    let json: string;
    if (isString(data)) { json = String(data); try { JSON.parse(json); } catch { json = JSON.stringify(json); } }
    else if (typeof data === 'object' || typeof data === 'number' || typeof data === 'boolean') json = JSON.stringify(data);
    else throw new Error("Unexpected 'data' type");
    setHeader(headers, 'content-type', 'application/json', true);
    return Buffer.from(json, 'utf8');
  }
  if (form) {
    const search = new URLSearchParams(), isForm = typeof form.entries === 'function';
    for (const [name, value] of isForm ? form.entries() : pairs(form)) {
      if (typeof value !== 'string') throw new Error(`Expected string for options.form["${name}"], found File. Please use options.multipart instead.`);
      search.append(name, value);
    }
    setHeader(headers, 'content-type', 'application/x-www-form-urlencoded', true);
    return Buffer.from(String(search), 'utf8');
  }
  return undefined;
}

/** Those of `request.newContext`. */
export const requestContexts = new Set<APIRequestContext>();
export class APIRequestContext {
  _id: number;
  _timeouts = new Timeouts();
  _closeReason?: string;
  _disposed = false;
  /** A context's options may change (setExtraHTTPHeaders); they are read at each request. */
  _options: any;
  _owned: boolean;
  _tracing?: any;
  constructor(id: number, options: any, owned: boolean) { this._id = id; this._options = options; this._owned = owned; }
  get(url: any, options?: any) { return this._method('get', url, options); }
  head(url: any, options?: any) { return this._method('head', url, options); }
  post(url: any, options?: any) { return this._method('post', url, options); }
  put(url: any, options?: any) { return this._method('put', url, options); }
  patch(url: any, options?: any) { return this._method('patch', url, options); }
  delete(url: any, options?: any) { return this._method('delete', url, options); }
  _method(name: string, url: any, options?: any) { return this._call(name, url, { ...options, method: name.toUpperCase() }); }
  fetch(url: any, options: any = {}) { return this._call('fetch', url, options); }
  _call(name: string, url: any, options: any) {
    const request = isString(url) ? undefined : url, method = options.method || request?.method?.() || 'GET';
    return api('apiRequestContext.' + name, `${String(method).toUpperCase()} "${shortURL(isString(url) ? String(url) : request?.url?.() ?? '')}"`, () => this._fetch({ url: request ? undefined : url, request, ...options }));
  }
  async _fetch(options: any): Promise<APIResponse> {
    const { request, params } = options, own = this._options;
    if (this._closeReason) throw new TargetClosedError(this._closeReason);
    if (this._disposed) throw new TargetClosedError();
    assert(request || typeof options.url === 'string', 'First argument must be either URL string or Request');
    assert([options.data, options.form, options.multipart].filter(value => value !== undefined).length <= 1, "Only one of 'data', 'form' or 'multipart' can be specified");
    assert(options.maxRedirects === undefined || options.maxRedirects >= 0, "'maxRedirects' must be greater than or equal to '0'");
    assert(options.maxRetries === undefined || options.maxRetries >= 0, "'maxRetries' must be greater than or equal to '0'");
    const headers: Header[] = [{ name: 'user-agent', value: own.userAgent || (this._owned ? `Playwright/1.58.2 (${N.process.arch}; ${N.process.platform}) blinkrun/${N.version}` : N.userAgent) }, { name: 'accept', value: '*/*' }, { name: 'accept-encoding', value: 'gzip,deflate,br' }];
    for (const given of [own.extraHTTPHeaders, options.headers || request?.headers()]) if (given) for (const { name, value } of headersToArray(given)) setHeader(headers, name, value);
    let url: URL;
    const wanted = absoluteURL(own.baseURL, options.url ?? request.url());
    try { url = new URL(wanted); } catch { throw Object.assign(new Error('Invalid URL'), { name: 'TypeError' }); }
    if (typeof params === 'string') url.search = params;
    else if (params instanceof URLSearchParams) url.search = String(params);
    else if (params) for (const [name, value] of pairs(params)) url.searchParams.append(name, value);
    const credentials = own.httpCredentials;
    if (credentials?.send === 'always' && (!credentials.origin || credentials.origin.toLowerCase() === url.origin.toLowerCase())) setHeader(headers, 'authorization', 'Basic ' + Buffer.from(`${credentials.username || ''}:${credentials.password || ''}`).toString('base64'));
    let body: any;
    if (options.multipart) { const made = await multipart(options.multipart); setHeader(headers, 'content-type', made.type, true); body = made.body; }
    else body = encode(options, headers);
    if (body === undefined && options.data === undefined && !options.form) {
      body = request?.postDataBuffer() || undefined;
      if (body) setHeader(headers, 'content-type', 'application/octet-stream', true);
    }
    if (body) setHeader(headers, 'content-length', String(body.length));
    const redirects = options.maxRedirects ?? own.maxRedirects ?? 20;
    const response = await N.request(this._id, {
      url: url.href, method: (options.method || request?.method() || 'GET').toUpperCase(), headers, body, timeout: this._timeouts.timeout(options), maxRedirects: redirects === 0 ? -1 : redirects, maxRetries: options.maxRetries,
      ignoreHTTPSErrors: options.ignoreHTTPSErrors ?? own.ignoreHTTPSErrors, httpCredentials: credentials,
    });
    if ((options.failOnStatusCode ?? own.failOnStatusCode) && (response.status < 200 || response.status >= 400)) {
      let text = response.body.length ? wrap(response.body).toString('utf8') : '';
      if (text.length > 1000) text = text.slice(0, 997) + '...';
      throw toError({ name: 'Error', message: `${response.status} ${response.statusText}${text ? '\nResponse text:\n' + text : ''}`, log: response.log });
    }
    return new APIResponse(this, response);
  }
  storageState(options: any = {}) {
    return api('apiRequestContext.storageState', 'Get storage state', async () => saveState(await N.storageState(this._id, { indexedDB: options.indexedDB }), options.path));
  }
  async dispose(options: any = {}) {
    this._closeReason = options.reason;
    if (this._disposed) return;
    this._disposed = true;
    if (!this._owned) return;
    await instrumentation.beforeCloseRequestContext?.(this);
    requestContexts.delete(this);
    this._tracing?._closed();
    N.closeRequestContext(this._id);
  }
  [Symbol.asyncDispose]() { return this.dispose(); }
}
export function saveState(state: any, path?: string) {
  if (path) {
    const fs = N.requireModule('blinkrun:node/fs.ts');
    fs.mkdirSync(N.requireModule('blinkrun:node/path.ts').dirname(path), { recursive: true });
    fs.writeFileSync(path, JSON.stringify(state, undefined, 2));
  }
  return state;
}
export class APIResponse {
  _request: APIRequestContext;
  _data: HttpResponse;
  _disposed = false;
  constructor(request: APIRequestContext, data: HttpResponse) { this._request = request; this._data = data; }
  ok() { return this._data.status >= 200 && this._data.status <= 299; }
  url() { return this._data.url; }
  status() { return this._data.status; }
  statusText() { return this._data.statusText; }
  headers() { return headersObject(this._data.headers); }
  headersArray() { return this._data.headers; }
  _body(name: string) {
    // Playwright forgets the bodies of a context that was disposed.
    if (this._disposed || this._request._disposed) return api('apiResponse.' + name, 'Get response body', async () => { throw new Error('Response has been disposed'); }, undefined, 'internal');
    return Promise.resolve(wrap(this._data.body));
  }
  async body(): Promise<any> { return this._body('body'); }
  async text() { return (await this._body('text')).toString('utf8'); }
  async json() { return JSON.parse((await this._body('json')).toString('utf8')); }
  async dispose() { this._disposed = true; this._data = { ...this._data, body: new Uint8Array(0) }; }
  [Symbol.asyncDispose]() { return this.dispose(); }
  [inspect]() { return `APIResponse: ${this.status()} ${this.statusText()}\n${this.headersArray().map(({ name, value }) => `  ${name}: ${value}`).join('\n')}`; }
}

export const newContext = (options: any = {}) => api('apiRequest.newContext', 'Create request context', async () => {
  options = { ...options };
  await instrumentation.beforeNewRequestContext?.(options);
  currentCall()!.params = options;
  if (options.extraHTTPHeaders) valid(types.headers, { extraHTTPHeaders: Object.entries(options.extraHTTPHeaders).map(([name, value]) => ({ name, value })) });
  const context = new APIRequestContext(N.newRequestContext({ storageState: readState(options.storageState, true), proxy: options.proxy }), options, true);
  context._timeouts.normal = options.timeout ?? instrumentation.actionTimeout;
  requestContexts.add(context);
  await instrumentation.afterNewRequestContext?.(context);
  return context;
});
export function readState(state: any, isPlain = false): any {
  if (typeof state !== 'string') return state;
  try { return JSON.parse(N.requireModule('blinkrun:node/fs.ts').readFileSync(state, 'utf8')); } catch (error: any) {
    if (isPlain) throw Object.assign(new ArgumentError(error.message), { code: error.code, errno: error.errno, syscall: error.syscall, path: error.path });
    error.message = `Error reading storage state from ${state}:\n${error.message}`;
    throw error;
  }
}
