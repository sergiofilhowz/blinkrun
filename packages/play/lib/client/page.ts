import { api, assert, check, instrumentation, isRegExp, isString, outsideCall, rootTimeouts, Timeouts } from './api.ts';
import { Emitter, objects, Waiter } from './emitter.ts';
import { ArgumentError, TargetClosedError, toError } from './errors.ts';
import { actOptions, defineActions, ElementHandle, evaluate, JSHandle, makeHandle, saveBytes, screenshotOptions } from './handles.ts';
import { defineGetBy, FrameLocator, Locator } from './locator.ts';
import { requestOf, Routing, waitForEvent } from './network.ts';
import { checkHeaders, headersToArray, shorten, shortURL, urlMatches } from './strings.ts';
import { types, valid } from './valid.ts';

const N = globalThis.__blinkrun;
const fs = () => N.requireModule('blinkrun:node/fs.ts');

export function loadState(name: string, state: any = 'load'): any {
  if (state === 'networkidle0') state = 'networkidle';
  if (state !== 'load' && state !== 'domcontentloaded' && state !== 'networkidle' && state !== 'commit') throw new ArgumentError(`${name}: expected one of (load|domcontentloaded|networkidle|commit)`);
  return state;
}
export function initScript(script: any, arg?: any): string {
  if (typeof script === 'function') return `(${String(script)})(${arg === undefined ? 'undefined' : JSON.stringify(arg)})`;
  if (arg !== undefined) throw new ArgumentError('Cannot evaluate a string with arguments');
  if (isString(script)) return String(script);
  if (script.content !== undefined) return script.content;
  if (script.path !== undefined) return `${fs().readFileSync(script.path, 'utf8')}\n//# sourceURL=${script.path.replace(/\n/g, '')}`;
  throw new ArgumentError('Either path or content property must be present');
}
async function addTag(frame: Frame, kind: 'script' | 'style', { url, type, path, content }: any = {}, read: (path: string) => string) {
  if (path) content = read(path);
  if (!url && !content) throw new Error('Provide an object with a `url`, `path` or `content` property');
  return makeHandle(await N.addTag(frame._id, kind, { url, type, content }), frame);
}
const documentOf = async (id: number | null) => (id ? requestOf(id)._waitForResponse() : null);

/** What both a page (its main frame) and a frame do: [title, group, run(frame, args)]. */
const frameMethods: Record<string, [string | ((args: any[]) => string), string | undefined, (frame: Frame, args: any[]) => Promise<any>]> = {
  goto: [args => `Navigate to "${shortURL(String(args[0]))}"`, undefined, async (frame, [url, options = {}]) => {
    valid(types.goto, { url, timeout: frame._timeouts.navigationTimeout(options), referer: options.referer });
    frame._redirected = undefined;
    try { return await documentOf(await N.goto(frame._id, url, frame._navigation(options))); } catch (error) { if (!frame._redirected) throw error; return frame._redirected; }
  }],
  setContent: ['Set content', undefined, async (frame, [html, options = {}]) => N.setContent(frame._id, valid('string', html, 'html'), frame._navigation(options))],
  content: ['Get content', undefined, frame => N.content(frame._id)],
  title: ['Get page title', 'getter', frame => N.title(frame._id)],
  evaluate: ['Evaluate', undefined, (frame, [fn, arg]) => evaluate(frame._id, fn, arg)],
  evaluateHandle: ['Evaluate', undefined, async (frame, [fn, arg]) => makeHandle(await evaluate(frame._id, fn, arg, { returnHandle: true }), frame)],
  $: ['Query selector', undefined, async (frame, [selector, options]) => makeHandle(await N.query(frame._id, selector, 'handle', { strict: options?.strict }), frame)],
  $$: ['Query selector all', undefined, async (frame, [selector]) => (await N.query(frame._id, selector, 'handles', {})).map((info: any) => makeHandle(info, frame))],
  $eval: ['Evaluate', undefined, (frame, [selector, fn, arg]) => evaluate(frame._id, fn, arg, { selector, strict: false })],
  $$eval: ['Evaluate', undefined, (frame, [selector, fn, arg]) => evaluate(frame._id, fn, arg, { selector, all: true })],
  waitForSelector: ['Wait for selector', undefined, async (frame, [selector, options = {}]) => {
    if (options.visibility) throw new Error('options.visibility is not supported, did you mean options.state?');
    if (options.waitFor && options.waitFor !== 'visible') throw new Error('options.waitFor is not supported, did you mean options.state?');
    return makeHandle(await N.act(frame._id, selector, 'waitForSelector', { state: options.state ?? 'visible', handle: true }, actOptions(frame._timeouts, options)), frame);
  }],
  waitForFunction: ['Wait for function', undefined, async (frame, [fn, arg, options = {}]) => {
    if (typeof options.polling === 'string') assert(options.polling === 'raf', 'Unknown polling option: ' + options.polling);
    return makeHandle(await N.waitForFunction(frame._id, String(fn), typeof fn === 'function', arg, { timeout: frame._timeouts.timeout(options), polling: options.polling === 'raf' ? undefined : options.polling }), frame);
  }],
  waitForTimeout: ['Wait for timeout', undefined, async (frame, [ms]) => { const ended = instrumentation.onWait?.(frame, 'waitForTimeout', { waitTimeout: ms }); await new Promise(resolve => setTimeout(resolve, ms)); ended?.(); }],
  addScriptTag: ['Add script tag', undefined, (frame, [options]) => addTag(frame, 'script', options, path => initScript({ path }))],
  addStyleTag: ['Add style tag', undefined, (frame, [options]) => addTag(frame, 'style', options, path => `${fs().readFileSync(path, 'utf8')}/*# sourceURL=${path.replace(/\n/g, '')}*/`)],
  dragAndDrop: ['Drag and drop', undefined, (frame, [source, target, options = {}]) => N.act(frame._id, source, 'dragTo', { target, sourcePosition: options.sourcePosition, targetPosition: options.targetPosition, steps: options.steps }, actOptions(frame._timeouts, options))],
  isVisible: ['Is visible', 'getter', (frame, [selector, options]) => N.query(frame._id, selector, 'isVisible', { strict: options?.strict })],
  isHidden: ['Is hidden', 'getter', (frame, [selector, options]) => N.query(frame._id, selector, 'isHidden', { strict: options?.strict })],
  setChecked: [args => (args[1] ? 'Check' : 'Uncheck'), undefined, (frame, [selector, checked, options]) => (checked ? (frame as any).check(selector, options) : (frame as any).uncheck(selector, options))],
  waitForLoadState: [args => `Wait for load state "${args[0] ?? 'load'}"`, undefined, async (frame, [state, options = {}]) => {
    state = loadState('state', state);
    const waiter = frame._navigationWaiter(options);
    if (frame._states.has(state)) waiter.log(`  not waiting, "${state}" event already fired`);
    else await waiter.waitForEvent(frame._events, 'loadstate', (fired: string) => { waiter.log(`  "${fired}" event fired`); return fired === state; });
    waiter.dispose();
  }],
  waitForNavigation: ['Wait for navigation', undefined, (frame, [options = {}]) => frame._waitForNavigation(options)],
};
function defineFrameMethods(type: any, name: string, frameOf: (self: any) => Frame) {
  for (const method of Object.keys(frameMethods)) {
    const [title, group, run] = frameMethods[method], apiName = `${name}.${method}`, bySelector = /^\$|Selector$|^is|^setChecked/.test(method);
    Object.defineProperty(type.prototype, method, { writable: true, configurable: true, value(...args: any[]) {
      return api(apiName, typeof title === 'string' ? title : title(args), () => run(frameOf(this), args), bySelector ? args[0] : undefined, group);
    } });
  }
  // Two steps of Playwright's own: a load state when the page is there already, else a navigation.
  Object.defineProperty(type.prototype, 'waitForURL', { writable: true, configurable: true, value(url: any, options: any = {}) {
    const frame = frameOf(this), there = urlMatches(frame._page._context._options.baseURL, frame._url, url);
    return api(`${name}.waitForURL`, there ? `Wait for load state "${options.waitUntil ?? 'load'}"` : 'Wait for navigation', async () => { await (there ? frameMethods.waitForLoadState[2](frame, [options.waitUntil, options]) : frame._waitForNavigation({ url, ...options })); });
  } });
  defineActions(type, name, (self, [selector, ...args]) => { const frame = frameOf(self); return [frame._id, selector, args, frame._timeouts]; });
}

export class Frame {
  _id: number;
  _page: Page;
  _url: string;
  _name: string;
  _parent: Frame | null;
  _children = new Set<Frame>();
  _detached = false;
  _redirected?: Promise<any>;
  /** The end of the navigation that is given up for `_redirected` is nobody's business. */
  _leaves = false;
  _states = new Set<string>();
  /** `navigated` and `loadstate`, for the waiters. */
  _events = new Emitter(0);
  constructor(id: number, page: Page, parent: Frame | null, name: string, url: string) {
    this._id = id; this._page = page; this._parent = parent; this._name = name; this._url = url;
    parent?._children.add(this);
    objects.set(id, this);
  }
  get _timeouts() { return this._page._timeouts; }
  page() { return this._page; }
  name() { return this._name || ''; }
  url() { return this._url; }
  parentFrame() { return this._parent; }
  childFrames() { return [...this._children]; }
  isDetached() { return this._detached; }
  locator(selector: string, options?: any) { return new Locator(this, selector, options); }
  frameLocator(selector: string) { return new FrameLocator(this, selector); }
  frameElement() { return api('frame.frameElement', 'Get frame element', async () => makeHandle(await N.frameElement(this._id), this._parent ?? this), undefined, 'getter'); }
  _navigation(options: any) { return { timeout: this._timeouts.navigationTimeout(options), waitUntil: loadState('waitUntil', options.waitUntil), referer: options.referer }; }
  /** Goes elsewhere in the middle of a navigation: whoever waits for it gets what comes of this one. */
  _redirectTo(url: string, referer?: string) {
    this._leaves = true;
    this._redirected = N.goto(this._id, url, this._navigation({ referer })).then(documentOf);
    this._redirected.catch(() => {});
  }
  _navigated(data: { url: string; name: string; request: number; sameDocument: boolean; error?: string }) {
    const left = this._leaves;
    this._leaves = false;
    if (left && data.error) return;
    // After a failure it shows what it showed.
    if (!data.error) { this._url = data.url; this._name = data.name; }
    if (!data.sameDocument && !data.error) { this._states.clear(); this._states.add('commit'); }
    this._events.emit('navigated', data);
    // An answer without a document (204) shows nothing, and after a failure the page that says so comes by itself.
    if (data.error) return;
    if (this._page._told) this._page.emit('framenavigated', this); else this._page._tell();
  }
  _reached(state: string) {
    this._states.add(state);
    this._events.emit('loadstate', state);
    if (!this._parent && (state === 'load' || state === 'domcontentloaded')) this._page.emit(state, this._page);
  }
  _navigationWaiter(options: any): Waiter {
    const page = this._page, waiter = new Waiter(page, '');
    if (page.isClosed()) waiter.rejectImmediately(page._closeError());
    waiter.rejectOnEvent(page, 'close', () => page._closeError());
    waiter.rejectOnEvent(page, 'crash', new Error('Navigation failed because page crashed!'));
    waiter.rejectOnEvent(page, 'framedetached', new Error('Navigating frame was detached!'), (frame: any) => frame === this);
    const timeout = this._timeouts.navigationTimeout(options);
    waiter.rejectOnTimeout(timeout, `Timeout ${timeout}ms exceeded.`);
    return waiter;
  }
  async _waitForNavigation(options: any) {
    const until = loadState('waitUntil', options.waitUntil), waiter = this._navigationWaiter(options);
    waiter.log(`waiting for navigation${typeof options.url === 'string' ? ` to "${options.url}"` : ''} until "${until}"`);
    const event = await waiter.waitForEvent(this._events, 'navigated', (data: any) => {
      if (data.error) return true;
      waiter.log(`  navigated to "${data.url}"`);
      return urlMatches(this._page._context._options.baseURL, data.url, options.url);
    });
    if (event.error) await waiter.waitFor(Promise.reject(new Error(event.error)));
    if (!this._states.has(until)) await waiter.waitForEvent(this._events, 'loadstate', (fired: string) => { waiter.log(`  "${fired}" event fired`); return fired === until; });
    const response = event.request ? await waiter.waitFor(requestOf(event.request)._waitForResponse()) : null;
    waiter.dispose();
    return response;
  }
}
defineGetBy(Frame);
defineFrameMethods(Frame, 'frame', self => self);

class Keyboard {
  _page: Page;
  constructor(page: Page) { this._page = page; }
  down(key: string) { return api('keyboard.down', `Key down "${key}"`, () => N.keyboard(this._page._id, 'down', valid('string', key, 'key'), {})); }
  up(key: string) { return api('keyboard.up', `Key up "${key}"`, () => N.keyboard(this._page._id, 'up', valid('string', key, 'key'), {})); }
  insertText(text: string) { return api('keyboard.insertText', `Insert "${text}"`, () => N.keyboard(this._page._id, 'insertText', valid('string', text, 'text'), {})); }
  type(text: string, options: any = {}) { return api('keyboard.type', `Type "${text}"`, () => N.keyboard(this._page._id, 'type', valid('string', text, 'text'), { delay: options.delay })); }
  press(key: string, options: any = {}) { return api('keyboard.press', `Press "${key}"`, () => N.keyboard(this._page._id, 'press', valid('string', key, 'key'), { delay: options.delay })); }
}
class Mouse {
  _page: Page;
  constructor(page: Page) { this._page = page; }
  move(x: number, y: number, options: any = {}) { return api('mouse.move', 'Mouse move', () => N.mouse(this._page._id, 'move', valid(types.move, { x, y, steps: options.steps }))); }
  down(options: any = {}) { return api('mouse.down', 'Mouse down', () => N.mouse(this._page._id, 'down', valid(types.press, { button: options.button, clickCount: options.clickCount }))); }
  up(options: any = {}) { return api('mouse.up', 'Mouse up', () => N.mouse(this._page._id, 'up', valid(types.press, { button: options.button, clickCount: options.clickCount }))); }
  click(x: number, y: number, options: any = {}) { return api('mouse.click', 'Click', () => N.mouse(this._page._id, 'click', valid(types.click, { x, y, button: options.button, clickCount: options.clickCount, delay: options.delay }))); }
  dblclick(x: number, y: number, options: any = {}) { return api('mouse.dblclick', 'Double click', () => N.mouse(this._page._id, 'click', valid(types.click, { x, y, button: options.button, clickCount: 2, delay: options.delay }))); }
  wheel(deltaX: number, deltaY: number) { return api('mouse.wheel', 'Mouse wheel', () => N.mouse(this._page._id, 'wheel', valid(types.wheel, { deltaX, deltaY }))); }
}
class Touchscreen {
  _page: Page;
  constructor(page: Page) { this._page = page; }
  tap(x: number, y: number) { return api('touchscreen.tap', 'Tap', () => N.touch(this._page._id, 'tap', valid(types.point, { x, y }))); }
}
class Coverage {
  startJSCoverage() { return this._none(); }
  startCSSCoverage() { return this._none(); }
  async stopJSCoverage() { return []; }
  async stopCSSCoverage() { return []; }
  async _none() {}
}
class Video {
  _page: Page;
  constructor(page: Page) { this._page = page; }
  path() { return N.video(this._page._id, 'path').catch(error => { throw toError(error); }); }
  async saveAs(path: string) { await N.video(this._page._id, 'saveAs', N.requireModule('blinkrun:node/path.ts').resolve(path)); }
  async delete() { await N.video(this._page._id, 'delete'); }
}

const none = (value: any) => (value === null ? 'no-override' : value);
const trimmed = (match: any) => (isRegExp(match) ? `/${shorten(match.source, 50)}/${match.flags}` : isString(match) ? `"${shorten(String(match), 50)}"` : undefined);
export const mediaOptions = (options: any) => ({ colorScheme: none(options.colorScheme), reducedMotion: none(options.reducedMotion), forcedColors: none(options.forcedColors), contrast: none(options.contrast) });

/** The address of a page that never showed anything, as Playwright has it. */
export const NOWHERE = ':';
export class Page extends Routing {
  _demand = { console: 'console', dialog: 'dialog', filechooser: 'filechooser', request: 'request', response: 'response', requestfinished: 'requestfinished', requestfailed: 'requestfailed' };
  _context: any;
  _mainFrame: Frame;
  _frames = new Set<Frame>();
  _workers = new Set<Worker>();
  _timeouts: Timeouts;
  _viewport: any;
  _opener: Page | null;
  _closed = false;
  _closing = false;
  /** Whether the test knows of it. A page that was opened for an address is told of when it shows that, or won't any more. */
  _told = false;
  _closeReason?: string;
  _ownedContext?: any;
  _bindings = new Map<string, any>();
  _errors: any[] = [];
  _handlers = new Map<number, { locator: Locator; handler: any; times?: number }>();
  _videoObject?: Video;
  keyboard = new Keyboard(this);
  mouse = new Mouse(this);
  touchscreen = new Touchscreen(this);
  coverage = new Coverage();
  constructor(id: number, context: any, data: { frame: number; opener: number; url: string; viewport: any }) {
    super(id);
    objects.set(id, this);
    this._context = context;
    this._timeouts = new Timeouts(context._timeouts);
    this._mainFrame = new Frame(data.frame, this, null, '', data.url);
    this._frames.add(this._mainFrame);
    this._viewport = data.viewport;
    this._opener = objects.get(data.opener) ?? null;
  }
  _tell(url?: string) {
    if (this._told) return;
    this._told = true;
    if (url !== undefined) this._mainFrame._url = url;
    this._context._pages.add(this);
    this._context.emit('page', this);
    if (this._opener && !this._opener.isClosed()) this._opener.emit('popup', this);
  }
  get _apiName() { return 'page'; }
  get _baseURL() { return this._context._options.baseURL; }
  get request() { return this._context.request; }
  get clock() { return this._context.clock; }
  _closeError() { return new TargetClosedError(this._closeReason || this._context._reason()); }
  context() { return this._context; }
  async opener() { return this._opener?.isClosed() ? null : this._opener; }
  mainFrame() { return this._mainFrame; }
  frames() { return [...this._frames]; }
  frame(which: any) {
    const name = isString(which) ? which : which.name, url = isString(which) ? undefined : which.url;
    assert(name || url, 'Either name or url matcher should be specified');
    return this.frames().find(f => (name ? f.name() === name : urlMatches(this._baseURL, f.url(), url))) || null;
  }
  workers() { return [...this._workers]; }
  url() { return this._mainFrame._url; }
  isClosed() { return this._closed; }
  viewportSize() { return this._viewport || null; }
  setDefaultTimeout(timeout: number) { this._timeouts.normal = timeout; }
  setDefaultNavigationTimeout(timeout: number) { this._timeouts.navigation = timeout; }
  locator(selector: string, options?: any) { return new Locator(this._mainFrame, selector, options); }
  frameLocator(selector: string) { return new FrameLocator(this._mainFrame, selector); }
  video() { return this._context._options.recordVideo ? (this._videoObject ??= new Video(this)) : null; }

  _navigate(name: string, title: string, options: any, run: (navigation: any) => Promise<any>) { return api('page.' + name, title, async () => documentOf(await run(this._mainFrame._navigation(options)))); }
  reload(options: any = {}) { return this._navigate('reload', 'Reload', options, navigation => N.reload(this._id, navigation)); }
  goBack(options: any = {}) { return this._navigate('goBack', 'Go back', options, navigation => N.go(this._id, -1, navigation)); }
  goForward(options: any = {}) { return this._navigate('goForward', 'Go forward', options, navigation => N.go(this._id, 1, navigation)); }

  _waitFor(method: string, event: string, options: any, log?: string) {
    return waitForEvent(this, 'page', event, options, this._timeouts, waiter => {
      if (event !== 'crash') waiter.rejectOnEvent(this, 'crash', new Error('Page crashed'));
      if (event !== 'close') waiter.rejectOnEvent(this, 'close', () => this._closeError());
    }, log, method);
  }
  waitForEvent(event: string, options: any = {}) { return this._waitFor('waitForEvent', event, options, `waiting for event "${event}"`); }
  _waitForNetwork(method: string, event: string, match: any, options: any) {
    const text = trimmed(match);
    const predicate = isString(match) || isRegExp(match) ? (what: any) => urlMatches(this._baseURL, what.url(), match) : match;
    return this._waitFor(method, event, { predicate, timeout: options.timeout }, text && `waiting for ${event} ${text}`);
  }
  waitForRequest(match: any, options: any = {}) { return this._waitForNetwork('waitForRequest', 'request', match, options); }
  waitForResponse(match: any, options: any = {}) { return this._waitForNetwork('waitForResponse', 'response', match, options); }

  setViewportSize(size: any) { return api('page.setViewportSize', 'Set viewport size', async () => { valid(types.viewport, { viewportSize: size }); this._viewport = size; await N.setViewport(this._id, size); }); }
  emulateMedia(options: any = {}) { return api('page.emulateMedia', 'Emulate media', () => N.emulateMedia(this._id, valid(types.media, { media: none(options.media), ...mediaOptions(options) }))); }
  setExtraHTTPHeaders(headers: any) { return api('page.setExtraHTTPHeaders', 'Set extra HTTP headers', async () => { checkHeaders(headers); N.setPageHeaders(this._id, headersToArray(headers)); }, undefined, 'configuration'); }
  bringToFront() { return api('page.bringToFront', 'Bring to front', () => N.bringToFront(this._id)); }
  addInitScript(script: any, arg?: any) { return api('page.addInitScript', 'Add init script', async () => N.addInitScript(this._id, initScript(script, arg)), undefined, 'configuration'); }
  exposeFunction(name: string, callback: any) { return this._expose('exposeFunction', name, (_: any, ...args: any[]) => callback(...args)); }
  exposeBinding(name: string, callback: any, options: any = {}) { return this._expose('exposeBinding', name, callback, options.handle); }
  _expose(method: string, name: string, callback: any, handle = false) {
    return api('page.' + method, 'Expose binding', async () => {
      if (this._bindings.has(name)) throw new Error(`Function "${name}" has been already registered`);
      if (this._context._bindings.has(name)) throw new Error(`Function "${name}" has been already registered in the browser context`);
      await N.expose(this._id, name, !!handle);
      this._bindings.set(name, callback);
    }, undefined, 'configuration');
  }
  addLocatorHandler(locator: Locator, handler: any, options: any = {}) {
    return api('page.addLocatorHandler', 'Register locator handler', async () => {
      check(locator._frame === this._mainFrame, 'Locator must belong to the main frame of this page');
      if (options.times === 0) return;
      const uid = this._handlers.size + ++handlerIds;
      this._handlers.set(uid, { locator, handler, times: options.times });
      N.locatorHandler(this._id, uid, locator._selector, !!options.noWaitAfter);
    });
  }
  async _locatorHandler(uid: number) {
    const entry = this._handlers.get(uid);
    let remove = false;
    try {
      if (entry && entry.times !== 0) {
        if (entry.times !== undefined) entry.times--;
        await outsideCall(() => entry.handler(entry.locator));
      }
      remove = entry?.times === 0;
    } finally {
      if (remove) this._handlers.delete(uid);
      if (!this._closed) N.locatorHandlerDone(this._id, uid, remove);
    }
  }
  async removeLocatorHandler(locator: Locator) {
    for (const [uid, entry] of this._handlers) if (entry.locator._equals(locator)) { this._handlers.delete(uid); N.locatorHandlerDone(this._id, uid, true); }
  }

  screenshot(options: any = {}) { return api('page.screenshot', 'Screenshot', async () => saveBytes(await N.screenshot(this._id, screenshotOptions(options, this._timeouts)), options.path)); }
  pdf(options: any = {}) { return api('page.pdf', 'PDF', async () => saveBytes(await N.pdf(this._id, { ...options, path: undefined }), options.path)); }
  pageErrors() { return api('page.pageErrors', 'Get page errors', async () => this._errors.slice(), undefined, 'getter'); }
  consoleMessages() { return api('page.consoleMessages', 'Get console messages', async () => {
    const { ConsoleMessage } = N.requireModule('blinkrun:client/context.ts');
    return N.pastEvents(this._id, 'console').map(data => new ConsoleMessage(data, this, data.worker ? objects.get(data.worker) ?? null : null));
  }, undefined, 'getter'); }
  requests() { return api('page.requests', 'Get network requests', async () => N.pastEvents(this._id, 'request').map(({ request }) => { const made = requestOf(request); made._context = this._context; return made; }), undefined, 'getter'); }
  async requestGC() {}
  async pause() { instrumentation.willPause?.(); }

  async close(options: any = {}) {
    this._closeReason = options.reason;
    if (!options.runBeforeUnload) this._closing = true;
    if (this._ownedContext) return this._ownedContext.close();
    if (this._closed) return;
    await api('page.close', 'Close page', () => N.closePage(this._id, { runBeforeUnload: options.runBeforeUnload, reason: options.reason }).catch(error => { if (error?.name !== 'TargetClosedError' || options.runBeforeUnload) throw error; }));
  }
  [Symbol.asyncDispose]() { return this.close(); }
  _onClose() {
    this._closed = true;
    if (this._context._closing === 'none') this._tell(NOWHERE);
    this._context._pages.delete(this);
    this.emit('close', this);
    for (const frame of this._frames) objects.delete(frame._id);
    objects.delete(this._id);
  }
  _onFrameAttached(data: { frame: number; parent: number; name: string; url: string }) {
    const frame = new Frame(data.frame, this, objects.get(data.parent) ?? null, data.name, data.url);
    this._frames.add(frame);
    this.emit('frameattached', frame);
  }
  _onFrameDetached(frame: Frame) {
    this._frames.delete(frame);
    frame._detached = true;
    frame._parent?._children.delete(frame);
    this.emit('framedetached', frame);
    objects.delete(frame._id);
  }
}
let handlerIds = 0;
defineGetBy(Page);
defineFrameMethods(Page, 'page', self => self._mainFrame);

export class Worker extends Emitter {
  _demand = { console: 'console' };
  _url: string;
  _page: Page | null;
  _context: any;
  constructor(id: number, url: string, page: Page | null, context: any) { super(id); this._url = url; this._page = page; this._context = context; objects.set(id, this); }
  url() { return this._url; }
  evaluate(fn: any, arg?: any) { return api('worker.evaluate', 'Evaluate', () => evaluate(this._id, fn, arg)); }
  evaluateHandle(fn: any, arg?: any) { return api('worker.evaluateHandle', 'Evaluate', async () => makeHandle(await evaluate(this._id, fn, arg, { returnHandle: true }), this)); }
  waitForEvent(event: string, options: any = {}) {
    return waitForEvent(this, 'worker', event, options, this._page?._timeouts ?? this._context?._timeouts ?? rootTimeouts, waiter => { if (event !== 'close') waiter.rejectOnEvent(this, 'close', () => new TargetClosedError()); });
  }
}
export { ElementHandle, JSHandle };
