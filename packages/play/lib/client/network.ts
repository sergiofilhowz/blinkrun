import { runInContext } from '../node/async_hooks.ts';
import { api, assert, buffers, isString, outsideCall, wrap } from './api.ts';
import { Emitter, objects, Waiter } from './emitter.ts';
import { ArgumentError, TargetClosedError, isTargetClosed, toError } from './errors.ts';
import { headersToArray, mimeOf, urlMatches, urlPattern } from './strings.ts';
import type { Header, RequestInfo, ResponseInfo } from '../native.d.ts';

const N = globalThis.__blinkrun;
const requests = new Map<number, Request>();
export function requestOf(id: number): Request {
  let request = requests.get(id);
  if (!request) requests.set(id, (request = new Request(id)));
  return request;
}
export const knownRequest = (id: number) => requests.get(id);
/** Requests are remembered as long as their context lives. */
export function forgetRequests(context: any) { for (const [id, request] of requests) if (request._context === context) requests.delete(id); }

const headerValues = (list: Header[], name: string) => list.filter(h => h.name.toLowerCase() === name.toLowerCase()).map(h => h.value);
const headerValue = (list: Header[], name: string): string | null => { const values = headerValues(list, name); return values.length ? values.join(name.toLowerCase() === 'set-cookie' ? '\n' : ', ') : null; };
export function headersObject(list: Header[]): Record<string, string> {
  const result: Record<string, string> = {};
  for (const { name, value } of list) {
    const key = name.toLowerCase();
    result[key] = key in result ? result[key] + (key === 'set-cookie' ? '\n' : ', ') + value : value;
  }
  return result;
}
const noTiming = { startTime: 0, domainLookupStart: -1, domainLookupEnd: -1, connectStart: -1, secureConnectionStart: -1, connectEnd: -1, requestStart: -1, responseStart: -1, responseEnd: -1 };

export class Request {
  _id: number;
  _data?: RequestInfo;
  _context: any = null;
  _redirectedTo: Request | null = null;
  _failure: string | null = null;
  _overrides: { url?: string; method?: string; headers?: Record<string, string>; body?: any } = {};
  _response: Response | null = null;
  constructor(id: number) { this._id = id; }
  get _info(): RequestInfo {
    if (!this._data) {
      this._data = N.requestInfo(this._id);
      if (this._data.redirectedFrom) requestOf(this._data.redirectedFrom)._redirectedTo = this;
    }
    return this._data;
  }
  url() { return this._overrides.url || this._info.url; }
  resourceType() { return this._info.resourceType; }
  method() { return this._overrides.method || this._info.method; }
  postDataBuffer() { return this._overrides.body || (this._info.body?.length ? wrap(this._info.body) : null); }
  postData() { return this.postDataBuffer()?.toString('utf-8') || null; }
  postDataJSON() {
    const text = this.postData();
    if (!text) return null;
    if (this.headers()['content-type']?.includes('application/x-www-form-urlencoded')) return Object.fromEntries(new URLSearchParams(text).entries());
    try { return JSON.parse(text); } catch { throw new Error('POST data is not a valid JSON object: ' + text); }
  }
  _headers(): Header[] { return this._overrides.headers ? headersToArray(this._overrides.headers) : this._info.headers; }
  headers() { return headersObject(this._headers()); }
  _sent(): Header[] { return this._overrides.headers ? this._headers() : this._info.rawHeaders ?? this._info.headers; }
  async allHeaders() { return headersObject(this._sent()); }
  async headersArray() { return this._sent(); }
  async headerValue(name: string) { return headerValue(this._sent(), name); }
  _gotResponse(info: ResponseInfo | null) { return info && (this._response ??= new Response(this, info)); }
  async _waitForResponse() { return this._gotResponse(N.responseInfo(this._id) ?? await N.waitForResponse(this._id)); }
  response() { return api('request.response', '', () => this._waitForResponse(), undefined, 'internal'); }
  _safePage() { const page = this._info.frame ? objects.get(this._info.frame)?._page : null; return page?._told ? page : null; }
  frame() {
    if (!this._info.frame) throw new Error('Service Worker requests do not have an associated frame.');
    const frame = objects.get(this._info.frame);
    if (!frame?._page?._told) throw new Error('Frame for this navigation request is not available, because the request\nwas issued before the frame is created. You can check whether the request\nis a navigation request by calling isNavigationRequest() method.');
    return frame;
  }
  serviceWorker() { return objects.get(this._info.serviceWorker!) ?? null; }
  isNavigationRequest() { return this._info.isNavigationRequest; }
  redirectedFrom() { return this._info.redirectedFrom ? requestOf(this._info.redirectedFrom) : null; }
  redirectedTo() { return this._redirectedTo; }
  failure() { return this._failure === null ? null : { errorText: this._failure }; }
  timing() { return { ...noTiming, ...N.responseInfo(this._id)?.timing }; }
  async sizes() {
    if (!await this._waitForResponse()) throw new Error('Unable to fetch sizes for failed request');
    return N.responseInfo(this._id)!.sizes;
  }
  _override({ url, method, headers, postData }: any) {
    if (url) this._overrides.url = url;
    if (method) this._overrides.method = method;
    if (headers) this._overrides.headers = headers;
    if (postData) this._overrides.body = buffers().Buffer.isBuffer(postData) ? postData : buffers().Buffer.from(isString(postData) ? String(postData) : JSON.stringify(postData), 'utf-8');
  }
}

export class Response {
  _request: Request;
  _info: ResponseInfo;
  constructor(request: Request, info: ResponseInfo) { this._request = request; this._info = info; }
  url() { return this._info.url; }
  ok() { return this._info.status === 0 || (this._info.status >= 200 && this._info.status <= 299); }
  status() { return this._info.status; }
  statusText() { return this._info.statusText; }
  fromServiceWorker() { return this._info.fromServiceWorker; }
  headers() { return headersObject(this._info.headers); }
  _received(): Header[] { return this._info.rawHeaders ?? this._info.headers; }
  async allHeaders() { return headersObject(this._received()); }
  async headersArray() { return this._received().slice(); }
  async headerValue(name: string) { return headerValue(this._received(), name); }
  async headerValues(name: string) { return headerValues(this._received(), name); }
  async finished() { try { await N.responseBody(this._request._id); } catch (error) { if ((error as any).name === 'TargetClosedError') throw toError(error); } return null; }
  body() { return api('response.body', 'Get response body', async () => wrap(await N.responseBody(this._request._id)), undefined, 'getter'); }
  text() { return api('response.text', 'Get response body', async () => wrap(await N.responseBody(this._request._id)).toString('utf8'), undefined, 'getter'); }
  async json() { return JSON.parse(await this.text()); }
  request() { return this._request; }
  frame() { return this._request.frame(); }
  async serverAddr() { return this._info.serverAddr ?? null; }
  /** Nothing is known of certificates here, as of http in Chromium. */
  async securityDetails() { return {}; }
}

export class Route {
  _id: number;
  _request: Request;
  _context: any;
  _answer: ((handled: boolean) => void) | null = null;
  _didThrow = false;
  constructor(id: number, request: Request, context: any) { this._id = id; this._request = request; this._context = context; }
  request() { return this._request; }
  _start(): Promise<boolean> { return new Promise(resolve => { this._answer = resolve; }); }
  _checkNotHandled() { if (!this._answer) throw new ArgumentError('Route is already handled!'); }
  _done(handled: boolean) { const answer = this._answer!; this._answer = null; answer(handled); }
  /** What a page that went away meanwhile makes of it doesn't matter. */
  async _unlessClosed(run: () => Promise<any>) {
    try { await run(); } catch (error: any) { if (error?.name !== 'TargetClosedError' || !(this._request._safePage()?.isClosed() ?? this._context._closing !== 'none')) throw error; }
  }
  _handle(name: string, title: string, run: () => Promise<any>) {
    return api('route.' + name, title, async () => {
      this._checkNotHandled();
      try { await run(); this._done(true); } catch (error) { this._didThrow = true; throw error; }
    }, undefined, 'route');
  }
  async fallback(options: any = {}) { this._checkNotHandled(); this._request._override(options); this._done(false); }
  abort(errorCode = 'failed') { return this._handle('abort', 'Abort request', () => this._unlessClosed(() => N.routeAbort(this._id, errorCode))); }
  fetch(options: any = {}) { return api('route.fetch', `Fetch "${this._request.url()}"`, () => this._context.request._fetch({ request: this._request, data: options.postData, ...options })); }
  _continue() {
    const { url, method, headers, body } = this._request._overrides;
    return this._unlessClosed(() => N.routeContinue(this._id, { url, method, headers: headers && headersToArray(headers), body }));
  }
  /** An archive knows where this navigation ends. */
  _redirect(url: string) { return this._unlessClosed(async () => { this._checkNotHandled(); this._request.frame()._redirectTo(url, this._request.headers().referer); this._done(true); }); }
  continue(options: any = {}) { return this._handle('continue', 'Continue request', () => { this._request._override(options); return this._continue(); }); }
  fulfill(options: any = {}) {
    return this._handle('fulfill', 'Fulfill request', async () => {
      let { status, headers: given, body, path, response, json, contentType } = options;
      if (json !== undefined) { assert(body === undefined, 'Can specify either body or json parameters'); body = JSON.stringify(json); }
      if (response) {
        status ??= response.status();
        given ??= response.headers();
        if (body === undefined && path === undefined) body = await response.body();
      }
      if (path) body = N.requireModule('blinkrun:node/fs.ts').readFileSync(path);
      else if (isString(body)) body = buffers().Buffer.from(String(body), 'utf8');
      const headers: Record<string, string> = {};
      for (const name of Object.keys(given || {})) headers[name.toLowerCase()] = String(given[name]);
      if (contentType) headers['content-type'] = String(contentType);
      else if (json) headers['content-type'] = 'application/json';
      else if (path) headers['content-type'] = mimeOf(path) || 'application/octet-stream';
      if (body?.length && !('content-length' in headers)) headers['content-length'] = String(body.length);
      await this._unlessClosed(() => N.routeFulfill(this._id, { status: status || 200, headers: headersToArray(headers), body }));
    });
  }
}

export class RouteHandler {
  _baseURL: string | undefined;
  url: any;
  handler: any;
  _times: number;
  _count = 0;
  _ignoreErrors = false;
  _running = new Set<{ route: Route; done: Promise<void> }>();
  _zone = N.getAsyncContext();
  constructor(baseURL: string | undefined, url: any, handler: any, times = Number.MAX_SAFE_INTEGER) { this._baseURL = baseURL; this.url = url; this.handler = handler; this._times = times; }
  matches(url: string) { return urlMatches(this._baseURL, url, this.url); }
  willExpire() { return this._count + 1 >= this._times; }
  handle(route: Route): Promise<boolean> { return runInContext(this._zone, () => outsideCall(() => this._run(route))); }
  async _run(route: Route): Promise<boolean> {
    let finish!: () => void;
    const running = { route, done: new Promise<void>(resolve => { finish = resolve; }) };
    this._running.add(running);
    try {
      this._count++;
      const { handler } = this;
      return (await Promise.all([route._start(), handler(route, route.request())]))[0];
    } catch (error: any) {
      if (this._ignoreErrors) return false;
      if (isTargetClosed(error)) {
        const message = error.message;
        error.message = `"${message}" while running route callback.\nConsider awaiting \`await page.unrouteAll({ behavior: 'ignoreErrors' })\`\nbefore the end of the test to ignore remaining routes in flight.`;
        error.stack = error.stack?.replace(message, () => error.message);
      }
      throw error;
    } finally {
      finish();
      this._running.delete(running);
    }
  }
  async stop(behavior: string) {
    if (behavior === 'ignoreErrors') this._ignoreErrors = true;
    else await Promise.all([...this._running].filter(r => !r.route._didThrow).map(r => r.done));
  }
}

/** `route`, `unroute` and `routeWebSocket` of a page or a context. */
export abstract class Routing extends Emitter {
  _routes: RouteHandler[] = [];
  _socketRoutes: { url: any; handler: any; matches: (url: string) => boolean }[] = [];
  abstract get _baseURL(): string | undefined;
  abstract get _apiName(): string;
  async _update() {
    if (!objects.has(this._id)) return;
    const patterns = this._routes.map(r => urlPattern(r._baseURL, r.url));
    await N.routing(this._id, patterns.length > 0, patterns.includes(null) ? null : patterns.map(p => `${p!.flags}/${p!.source}`).join('\0'));
  }
  route(url: any, handler: any, options: any = {}) {
    return api(`${this._apiName}.route`, 'Route requests', async () => { this._routes.unshift(new RouteHandler(this._baseURL, url, handler, options.times)); await this._update(); }, undefined, 'route');
  }
  routeWebSocket(url: any, handler: any) {
    return api(`${this._apiName}.routeWebSocket`, 'Route WebSockets', async () => { this._socketRoutes.unshift({ url, handler, matches: given => urlMatches(this._baseURL, given, url, true) }); await N.webSocketRouting(this._id, true); }, undefined, 'route');
  }
  routeFromHAR(file: string, options: any = {}) {
    return api(`${this._apiName}.routeFromHAR`, 'Route requests', async () => {
      const { Archive, record } = N.requireModule('blinkrun:client/har.ts'), context = (this as any)._context;
      if (options.update) return void record(context ?? this, context ? this : null, file, options);
      const archive = new Archive(file);
      await this.route(options.url || '**/*', (route: Route) => archive.answer(route, options.notFound || 'abort'));
    }, undefined, 'route');
  }
  unroute(url: any, handler?: any) {
    const goes = (r: RouteHandler) => (r.url === url || (r.url instanceof RegExp && url instanceof RegExp && String(r.url) === String(url))) && (!handler || r.handler === handler);
    return this._unroute('unroute', this._routes.filter(goes), this._routes.filter(r => !goes(r)));
  }
  unrouteAll(options?: any) { return this._unroute('unrouteAll', this._routes, [], options?.behavior); }
  _unroute(name: string, removed: RouteHandler[], remaining: RouteHandler[], behavior = 'default') {
    return api(`${this._apiName}.${name}`, 'Unroute requests', async () => {
      this._routes = remaining;
      if (behavior !== 'default') await Promise.all(removed.map(r => r.stop(behavior)));
      await this._update();
    }, undefined, 'route');
  }
  /** True when a handler took it; undefined when it is too late to answer. */
  async _runRoutes(route: Route, gone: () => boolean): Promise<boolean | undefined> {
    for (const handler of this._routes.slice()) {
      if (gone()) return undefined;
      if (!handler.matches(route.request().url())) continue;
      const index = this._routes.indexOf(handler);
      if (index < 0) continue;
      if (handler.willExpire()) this._routes.splice(index, 1);
      const handled = await handler.handle(route);
      if (!this._routes.length) this._update().catch(() => {});
      if (handled) return true;
    }
    return false;
  }
}

const bytesOf = (message: any) => (isString(message) ? String(message) : message);
export class WebSocketRoute {
  _id: number;
  _url: string;
  _connected = false;
  _handlers: Record<string, any> = {};
  /** Told of each event before anything is done with it. It changes nothing, as a handler would. */
  _watch?: (type: string, message?: any) => void;
  _server: any;
  constructor(id: number, url: string) {
    this._id = id;
    this._url = url;
    objects.set(id, this);
    const handlers = this._handlers;
    this._server = {
      onMessage(handler: any) { handlers.messageFromServer = handler; },
      onClose(handler: any) { handlers.closeServer = handler; },
      connectToServer() { throw new Error('connectToServer must be called on the page-side WebSocketRoute'); },
      url: () => url,
      close: async (options: any = {}) => N.webSocketRoute(id, 'closeServer', { ...options, wasClean: true }),
      send: (message: any) => N.webSocketRoute(id, 'sendToServer', { message: bytesOf(message) }),
      [Symbol.asyncDispose]() { return this.close(); },
    };
  }
  _event(data: any) {
    const handler = this._handlers[data.type];
    const message = !data.type.startsWith('message') || typeof data.message === 'string' ? data.message : wrap(data.message);
    this._watch?.(data.type, message);
    if (data.type.startsWith('message')) {
      if (handler) handler(message);
      else if (data.type === 'messageFromServer') N.webSocketRoute(this._id, 'sendToPage', { message: data.message });
      else if (this._connected) N.webSocketRoute(this._id, 'sendToServer', { message: data.message });
    } else if (handler) handler(data.code, data.reason);
    else N.webSocketRoute(this._id, data.type === 'closePage' ? 'closeServer' : 'closePage', { code: data.code, reason: data.reason, wasClean: data.wasClean });
  }
  url() { return this._url; }
  async close(options: any = {}) { N.webSocketRoute(this._id, 'closePage', { ...options, wasClean: true }); }
  connectToServer() {
    if (this._connected) throw new Error('Already connected to the server');
    this._connected = true;
    N.webSocketRoute(this._id, 'connect', {});
    return this._server;
  }
  send(message: any) { N.webSocketRoute(this._id, 'sendToPage', { message: bytesOf(message) }); }
  onMessage(handler: any) { this._handlers.messageFromPage = handler; }
  onClose(handler: any) { this._handlers.closePage = handler; }
  async _afterHandle() { if (!this._connected) N.webSocketRoute(this._id, 'ensureOpened', {}); }
  [Symbol.asyncDispose]() { return this.close(); }
}

export class WebSocket extends Emitter {
  _page: any;
  _url: string;
  _closed = false;
  constructor(id: number, page: any, url: string) { super(id); this._page = page; this._url = url; objects.set(id, this); }
  url() { return this._url; }
  isClosed() { return this._closed; }
  waitForEvent(event: string, options: any = {}) {
    return waitForEvent(this, 'webSocket', event, options, this._page._timeouts, waiter => {
      if (event !== 'socketerror') waiter.rejectOnEvent(this, 'socketerror', new Error('Socket error'));
      if (event !== 'close') waiter.rejectOnEvent(this, 'close', new Error('Socket closed'));
      waiter.rejectOnEvent(this._page, 'close', () => this._page._closeError());
    });
  }
}

export function waitForEvent(emitter: any, name: string, event: string, options: any, timeouts: any, failures: (waiter: Waiter) => void, log?: string, method = 'waitForEvent'): Promise<any> {
  return api(`${name}.${method}`, `Wait for event "${event}"`, async () => {
    const predicate = typeof options === 'function' ? options : options.predicate;
    const timeout = timeouts.timeout(typeof options === 'function' ? {} : options);
    const waiter = new Waiter(emitter, event);
    if (log) waiter.log(log);
    waiter.rejectOnTimeout(timeout, `Timeout ${timeout}ms exceeded while waiting for event "${event}"`);
    failures(waiter);
    const result = await waiter.waitForEvent(emitter, event, predicate);
    waiter.dispose();
    return result;
  });
}
export { TargetClosedError };
