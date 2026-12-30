import { api, instrumentation, isRegExp, isString, outsideCall, rootTimeouts, Timeouts, wrap } from './api.ts';
import { Emitter, objects } from './emitter.ts';
import { ArgumentError, pageError, TargetClosedError, toError } from './errors.ts';
import { ElementHandle, makeHandle } from './handles.ts';
import { forgetRequests, knownRequest, requestOf, Route, Routing, waitForEvent, WebSocket, WebSocketRoute } from './network.ts';
import { Frame, initScript, mediaOptions, NOWHERE, Page, Worker } from './page.ts';
import { checkHeaders, headersToArray, testId } from './strings.ts';
import type { APIRequestContext } from './fetch.ts';
import type { ContextOptions, Pattern } from '../native.d.ts';
import { types, valid, validPlace } from './valid.ts';

const N = globalThis.__blinkrun;
const http = (): typeof import('./fetch.ts') => N.requireModule('blinkrun:client/fetch.ts');
const inspect = Symbol.for('nodejs.util.inspect.custom');
const path = () => N.requireModule('blinkrun:node/path.ts');

export class Dialog {
  _id: number;
  _page: Page;
  _data: any;
  constructor(page: Page, data: any) { this._id = data.dialog; this._page = page; this._data = data; }
  page() { return this._page; }
  type() { return this._data.type; }
  message() { return this._data.message; }
  defaultValue() { return this._data.defaultValue; }
  accept(text?: string) { return api('dialog.accept', 'Accept dialog', () => N.dialog(this._id, true, text)); }
  dismiss() { return api('dialog.dismiss', 'Dismiss dialog', () => N.dialog(this._id, false)); }
}
export class Download {
  _page: Page;
  _data: any;
  constructor(page: Page, data: any) { this._page = page; this._data = data; }
  _run(name: string, command: any, to?: string) { return api('download.' + name, '', () => N.download(this._data.download, command, to), undefined, 'internal'); }
  page() { return this._page; }
  url() { return this._data.url; }
  suggestedFilename() { return this._data.suggestedFilename; }
  path() { return this._run('path', 'path'); }
  async saveAs(to: string) { await this._run('saveAs', 'saveAs', path().resolve(to)); }
  async failure() { return (await this._run('failure', 'failure')) || null; }
  async cancel() { await this._run('cancel', 'cancel'); }
  async delete() { await this._run('delete', 'delete'); }
  async createReadStream() { return N.requireModule('blinkrun:node/fs.ts').createReadStream(await this._run('createReadStream', 'path')); }
}
class FileChooser {
  _page: Page;
  _element: any;
  _multiple: boolean;
  constructor(page: Page, element: any, multiple: boolean) { this._page = page; this._element = element; this._multiple = multiple; }
  page() { return this._page; }
  element() { return this._element; }
  isMultiple() { return this._multiple; }
  setFiles(files: any, options?: any) { return api('fileChooser.setFiles', 'Set input files', () => this._element.setInputFiles(files, options)); }
}
export class ConsoleMessage {
  _data: any;
  _page: Page | null;
  _worker: Worker | null;
  _args?: any[];
  constructor(data: any, page: Page | null, worker: Worker | null) { this._data = data; this._page = page; this._worker = worker; }
  type() { return this._data.type; }
  text() { return this._data.text; }
  args() { return (this._args ??= this._data.args.map((info: any) => makeHandle(info, this._worker ?? this._page?.mainFrame()))); }
  location() { return this._data.location; }
  page() { return this._page; }
  worker() { return this._worker; }
  [inspect]() { return this.text(); }
}
class WebError {
  _page: Page;
  _error: any;
  constructor(page: Page, error: any) { this._page = page; this._error = error; }
  page() { return this._page; }
  error() { return this._error; }
}
export class CDPSession extends Emitter {
  constructor(id: number) { super(id); objects.set(id, this); }
  send(method: string, params: any = {}) { return api('cdpSession.send', 'Send CDP command', () => N.cdp(this._id, method, params), undefined, 'configuration'); }
  detach() { return api('cdpSession.detach', 'Detach CDP session', async () => { N.detachCDPSession(this._id); objects.delete(this._id); }, undefined, 'configuration'); }
}

export class Clock {
  _context: BrowserContext;
  constructor(context: BrowserContext) { this._context = context; }
  _run(command: string, title: string, params: any) { return api('clock.' + command, title, () => N.clock(this._context._id, command, params)); }
  _at(command: string, title: string, time: any) {
    if (time instanceof Date || (typeof time === 'object' && typeof time?.getTime === 'function')) {
      if (!isFinite(time.getTime())) return Promise.reject(new Error(`Invalid date: ${time}`));
      time = time.getTime();
    }
    return this._run(command, `${title} "${typeof time === 'number' ? new Date(time) : time}"`, { time });
  }
  install(options: any = {}) { return options.time === undefined ? this._run('install', 'Install clock "{timeNumber|timeString}"', {}) : this._at('install', 'Install clock', options.time); }
  pauseAt(time: any) { return this._at('pauseAt', 'Pause clock', time); }
  setFixedTime(time: any) { return this._at('setFixedTime', 'Set fixed time', time); }
  setSystemTime(time: any) { return this._at('setSystemTime', 'Set system time', time); }
  fastForward(ticks: any) { return this._run('fastForward', `Fast forward clock "${ticks}"`, { ticks }); }
  runFor(ticks: any) { return this._run('runFor', `Run clock "${ticks}"`, { ticks }); }
  resume() { return this._run('resume', 'Resume clock', {}); }
}
const pattern = (value: any): Pattern | undefined => (value === undefined ? undefined : isRegExp(value) ? { regexSource: value.source, regexFlags: value.flags } : { string: value });

/** Chromium's word for a cookie with a key, which Playwright passes on. */
export const partitioned = (cookie: any) => (cookie.partitionKey ? { ...cookie, _crHasCrossSiteAncestor: true } : cookie);
const isZone = (name: string) => { try { new Intl.DateTimeFormat('en', { timeZone: name }); return true; } catch { return false; } };
export function contextOptions(options: any): ContextOptions {
  if (options.extraHTTPHeaders) checkHeaders(options.extraHTTPHeaders);
  let { recordVideo } = options;
  if (options.videoSize && !options.videosPath) throw new Error('"videoSize" option requires "videosPath" to be specified');
  if (!recordVideo && options.videosPath) recordVideo = { dir: options.videosPath, size: options.videoSize };
  if (recordVideo?.dir) recordVideo = { ...recordVideo, dir: path().resolve(recordVideo.dir) };
  if (options.viewport === null) {
    if (options.deviceScaleFactor !== undefined) throw new Error('"deviceScaleFactor" option is not supported with null "viewport"');
    if (options.isMobile !== undefined) throw new Error('"isMobile" option is not supported with null "viewport"');
  }
  const given = valid(types.context, {
    viewport: options.viewport === undefined ? { width: 1280, height: 720 } : options.viewport, screen: options.screen, deviceScaleFactor: options.deviceScaleFactor, isMobile: options.isMobile, hasTouch: options.hasTouch, userAgent: options.userAgent,
    locale: options.locale, timezoneId: options.timezoneId, ...mediaOptions(options), baseURL: options.baseURL, extraHTTPHeaders: options.extraHTTPHeaders && headersToArray(options.extraHTTPHeaders), httpCredentials: options.httpCredentials,
    ignoreHTTPSErrors: options.ignoreHTTPSErrors, javaScriptEnabled: options.javaScriptEnabled, bypassCSP: options.bypassCSP, offline: options.offline, permissions: options.permissions, geolocation: options.geolocation, storageState: http().readState(options.storageState),
    serviceWorkers: options.serviceWorkers, acceptDownloads: options.acceptDownloads, proxy: options.proxy, recordVideo, strictSelectors: options.strictSelectors, testIdAttribute: testId.attribute,
  });
  validPlace(given.geolocation);
  return given;
}

/** Of all browsers. */
export const openContexts = new Set<BrowserContext>();
export class BrowserContext extends Routing {
  _demand = { console: 'console', dialog: 'dialog', request: 'request', response: 'response', requestfinished: 'requestfinished', requestfailed: 'requestfailed' };
  _browser: any;
  _options: any;
  _pages = new Set<Page>();
  _serviceWorkers = new Set<Worker>();
  _bindings = new Map<string, any>();
  _timeouts = new Timeouts(rootTimeouts);
  _closing: 'none' | 'closing' | 'closed' = 'none';
  _closeReason?: string;
  _ownerPage?: Page;
  _requests?: APIRequestContext;
  clock = new Clock(this);
  _tracing?: any;
  /** Of archives (har.ts). */
  _recorders?: any[];
  constructor(browser: any, options: any) {
    super(N.newContext(contextOptions(options)));
    objects.set(this._id, this);
    openContexts.add(this);
    this._browser = browser;
    this._options = { ...options };
    this._timeouts.normal = instrumentation.actionTimeout;
    this._timeouts.navigation = instrumentation.navigationTimeout;
    if (options.recordHar) N.requireModule('blinkrun:client/har.ts').recordFromOptions(this, options.recordHar);
  }
  get _apiName() { return 'browserContext'; }
  get tracing() { return N.requireModule('blinkrun:trace/tracing.ts').tracingOf(this); }
  get _baseURL() { return this._options.baseURL; }
  _reason() { return this._closeReason || this._browser?._closeReason; }
  _set(name: string, title: string, run: () => any, group: string | undefined = 'configuration') { return api('browserContext.' + name, title, async () => run(), undefined, group); }
  browser() { return this._browser; }
  pages() { return [...this._pages]; }
  serviceWorkers() { return [...this._serviceWorkers]; }
  backgroundPages() { return []; }
  setDefaultTimeout(timeout: number) { this._timeouts.normal = timeout; }
  setDefaultNavigationTimeout(timeout: number) { this._timeouts.navigation = timeout; }
  newPage() {
    return api('browserContext.newPage', 'Create page', async () => {
      if (this._ownerPage) throw new ArgumentError('Please use browser.newContext()');
      const { timezoneId } = this._options;
      if (timezoneId && !isZone(timezoneId)) throw new Error('Invalid timezone ID: ' + timezoneId);
      return objects.get(await N.newPage(this._id));
    });
  }
  cookies(urls: any = []) { return this._set('cookies', 'Get cookies', async () => (await N.cookies(this._id, isString(urls) ? [urls] : urls)).map(partitioned), 'getter'); }
  addCookies(cookies: any[]) { return this._set('addCookies', 'Add cookies', () => N.addCookies(this._id, valid(types.cookies, { cookies }).cookies)); }
  clearCookies(options: any = {}) { return this._set('clearCookies', 'Clear cookies', () => N.clearCookies(this._id, { name: pattern(options.name), domain: pattern(options.domain), path: pattern(options.path) })); }
  grantPermissions(permissions: string[], options?: any) { return this._set('grantPermissions', 'Grant permissions', () => N.grantPermissions(this._id, permissions, options?.origin)); }
  clearPermissions() { return this._set('clearPermissions', 'Clear permissions', () => N.grantPermissions(this._id, null)); }
  setGeolocation(geolocation: any) { return this._set('setGeolocation', 'Set geolocation', () => N.contextOption(this._id, 'geolocation', validPlace(valid(types.geolocation, { geolocation: geolocation || undefined }).geolocation) ?? null)); }
  setExtraHTTPHeaders(headers: any) { return this._set('setExtraHTTPHeaders', 'Set extra HTTP headers', () => { checkHeaders(headers); this._options.extraHTTPHeaders = headers; N.contextOption(this._id, 'extraHTTPHeaders', headersToArray(headers)); }); }
  setOffline(offline: boolean) { return this._set('setOffline', 'Set offline mode', () => N.contextOption(this._id, 'offline', valid(types.offline, { offline }).offline), undefined); }
  setHTTPCredentials(credentials: any) { return this._set('setHTTPCredentials', 'Set HTTP credentials', () => { this._options.httpCredentials = credentials || undefined; N.contextOption(this._id, 'httpCredentials', credentials || null); }); }
  addInitScript(script: any, arg?: any) { return this._set('addInitScript', 'Add init script', () => N.addInitScript(this._id, initScript(script, arg))); }
  exposeFunction(name: string, callback: any) { return this._expose('exposeFunction', name, (_: any, ...args: any[]) => callback(...args)); }
  exposeBinding(name: string, callback: any, options: any = {}) { return this._expose('exposeBinding', name, callback, options.handle); }
  _expose(method: string, name: string, callback: any, handle = false) {
    return this._set(method, 'Expose binding', async () => {
      if (this._bindings.has(name)) throw new Error(`Function "${name}" has been already registered`);
      for (const page of this._pages) if (page._bindings.has(name)) throw new Error(`Function "${name}" has been already registered in one of the pages`);
      await N.expose(this._id, name, !!handle);
      this._bindings.set(name, callback);
    });
  }
  waitForEvent(event: string, options: any = {}) {
    return waitForEvent(this, 'browserContext', event, options, this._timeouts, waiter => { if (event !== 'close') waiter.rejectOnEvent(this, 'close', () => new TargetClosedError(this._reason())); });
  }
  storageState(options: any = {}) { return api('browserContext.storageState', 'Get storage state', async () => { const state: any = await N.storageState(this._id, { indexedDB: options.indexedDB }); return http().saveState({ ...state, cookies: state.cookies.map(partitioned) }, options.path); }); }
  newCDPSession(target: any) {
    return api('browserContext.newCDPSession', 'Create CDP session', async () => {
      if (!(target instanceof Page) && !(target instanceof Frame)) throw new ArgumentError('page: expected Page or Frame');
      return new CDPSession(N.newCDPSession(target._id));
    }, undefined, 'configuration');
  }
  get request(): APIRequestContext {
    if (!this._requests) {
      this._requests = new (http().APIRequestContext)(this._id, this._options, false);
      this._requests._timeouts = this._timeouts;
      if (this._closing !== 'none') void this._requests.dispose({ reason: this._closeReason });
    }
    return this._requests;
  }
  async close(options: any = {}) {
    if (this._closing !== 'none') return;
    this._closeReason = options.reason;
    this._closing = 'closing';
    await instrumentation.beforeCloseContext?.(this);
    await this._requests?.dispose(options);
    if (this._recorders) await N.requireModule('blinkrun:client/har.ts').writeAll(this);
    await api('browserContext.close', 'Close context', () => N.closeContext(this._id, { reason: this._reason() }), undefined, undefined, { reason: options.reason });
  }
  [Symbol.asyncDispose]() { return this.close(); }
  _onClose() {
    this._closing = 'closed';
    this._browser?._contexts.delete(this);
    openContexts.delete(this);
    this._tracing?._closed();
    this.emit('close', this);
    objects.delete(this._id);
    forgetRequests(this);
  }
  async _onRoute(route: Route, page: Page | null) {
    const gone = () => !!page?._closing || this._closing !== 'none';
    const taken = (page ? await page._runRoutes(route, gone) : false);
    if (taken !== false) return;
    if (await this._runRoutes(route, gone) === false) await route._continue().catch(() => {});
  }
  async _onSocketRoute(route: WebSocketRoute, page: Page | null) {
    const match = (r: any) => r.matches(route.url());
    const found = page?._socketRoutes.find(match) ?? this._socketRoutes.find(match);
    if (!found) return void route.connectToServer();
    await outsideCall(() => found.handler(route));
    await route._afterHandle();
  }
}

const tell = (page: Page | null, context: any, event: string, value: any) => { context?.emit(event, value); page?.emit(event, value); };
/** An answer to an exposed function that was called in a page. */
async function answer(page: Page, data: any) {
  const callback = page._bindings.get(data.name) ?? page._context._bindings.get(data.name), frame = objects.get(data.frame);
  try {
    const result = await outsideCall(() => callback({ context: page._context, page, frame }, ...(data.handle ? [makeHandle(data.handle, frame)] : data.args)));
    N.bindingResult(data.call, null, result);
  } catch (error: any) {
    N.bindingResult(data.call, error instanceof Error ? { name: error.name, message: error.message, stack: error.stack } : { name: '', message: '', value: error });
  }
}
const events: Record<string, (target: any, data: any, id: number) => void> = {
  page(context, data) {
    const page = new Page(data.page, context, data);
    if (!data.isNavigating) page._tell();
  },
  close: target => target._onClose(),
  crash: page => page.emit('crash', page),
  frameattached: (page, data) => page._onFrameAttached(data),
  framedetached: (page, data) => { const frame = objects.get(data.frame); if (frame) page._onFrameDetached(frame); },
  framenavigated: (frame, data) => frame._navigated(data),
  loadstate: (frame, data) => frame._reached(data.state),
  console(target, data) {
    const worker = data.worker ? objects.get(data.worker) : target instanceof Worker ? target : null, page = target instanceof Page ? target : worker?._page ?? null;
    const message = new ConsoleMessage(data, page, worker);
    worker?.emit('console', message);
    tell(null, page, 'console', message);
    (page?._context ?? worker?._context)?.emit('console', message);
  },
  pageerror(page, failure) {
    const error = pageError(failure);
    page._errors.push(error);
    if (page._errors.length > 200) page._errors.splice(0, 100);
    page._context.emit('weberror', new WebError(page, error));
    page.emit('pageerror', error);
  },
  dialog(page, data) {
    const dialog = new Dialog(page, data);
    const heard = page._context.emit('dialog', dialog), heardHere = page.emit('dialog', dialog);
    if (!heard && !heardHere) N.dialog(data.dialog, data.type === 'beforeunload').catch(() => {});
  },
  download(page, data) {
    // One that a new window was opened for belongs to the page that opened it.
    const origin = page._told ? page : page._opener;
    if (origin && !origin.isClosed()) origin.emit('download', new Download(origin, data));
    page._tell(NOWHERE);
  },
  filechooser: (page, data) => page.emit('filechooser', new FileChooser(page, new ElementHandle(data.element, page.mainFrame()), data.isMultiple)),
  request(page, data) { const made = requestOf(data.request); made._context = objects.get(data.context); tell(page, made._context, 'request', made); },
  response(page, data) {
    const made = requestOf(data.request), context = (made._context ??= objects.get(data.context)), response = made._gotResponse(N.responseInfo(data.request));
    if (response) tell(page, context, 'response', response);
  },
  requestfinished(page, data) { const made = requestOf(data.request); tell(page, (made._context ??= objects.get(data.context)), 'requestfinished', made); },
  requestfailed(page, data) { const made = requestOf(data.request); made._failure = data.errorText; tell(page, (made._context ??= objects.get(data.context)), 'requestfailed', made); },
  route(page, data) {
    const context = objects.get(data.context), made = requestOf(data.request);
    if (!context) return;
    made._context = context;
    context._onRoute(new Route(data.route, made, context), page ?? null);
  },
  websocketroute(page, data) { objects.get(data.context)?._onSocketRoute(new WebSocketRoute(data.socket, data.url), page ?? null); },
  websocketrouteevent: (route, data) => route._event(data),
  websocket: (page, data) => page.emit('websocket', new WebSocket(data.socket, page, data.url)),
  websocketframe: (socket, data) => socket.emit(data.sent ? 'framesent' : 'framereceived', { payload: typeof data.payload === 'string' ? data.payload : wrap(data.payload) }),
  websocketerror: (socket, data) => socket.emit('socketerror', data.error),
  websocketclose(socket) { socket._closed = true; socket.emit('close', socket); objects.delete(socket._id); },
  worker(context, data) {
    const page = objects.get(data.page) ?? null, worker = new Worker(data.worker, data.url, page, context);
    if (page) { page._workers.add(worker); page.emit('worker', worker); } else { context._serviceWorkers.add(worker); context.emit('serviceworker', worker); }
  },
  workerclose(worker) { worker._page?._workers.delete(worker); worker._context?._serviceWorkers.delete(worker); worker.emit('close', worker); objects.delete(worker._id); },
  binding: (page, data) => void answer(page, data),
  locatorhandler: (page, data) => void page._locatorHandler(data.uid),
  cdp: (session, data) => session.emit(data.method, data.params),
};
/** The runner adds its own. */
export const otherEvents: Record<string, (target: number, data: any) => void> = {};
N.onEvent = (name, target, data) => {
  instrumentation.onEvent?.(name, target, data);
  const run = events[name], object = objects.get(target);
  if (!run) return otherEvents[name]?.(target, data);
  // A request of a service worker has no page; everything else of a target that is gone is late.
  if (object || !target) run(object ?? null, data, target);
};
export { knownRequest, toError };
