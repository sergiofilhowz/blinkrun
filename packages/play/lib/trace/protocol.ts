/** What a function of the boundary is called in Playwright's protocol, with its parameters and its result: the viewer knows calls by those names. (See NOTICE.) */

import type { Call } from '../client/api.ts';

const N = globalThis.__blinkrun;

/** Playwright's serialized values: `{ s: 'text' }`, `{ o: [{ k, v }], id }`, … */
export function serialize(value: any, handles: any[] = [], seen = new Map<any, number>()): any {
  if (value === undefined || typeof value === 'function' || typeof value === 'symbol') return { v: 'undefined' };
  if (value === null) return { v: 'null' };
  if (typeof value === 'string') return { s: value };
  if (typeof value === 'boolean') return { b: value };
  if (typeof value === 'bigint') return { bi: String(value) };
  if (typeof value === 'number') return Number.isFinite(value) && !Object.is(value, -0) ? { n: value } : { v: Object.is(value, -0) ? '-0' : String(value) };
  if (value instanceof Error) return { e: { n: value.name, m: value.message, s: value.stack || '' } };
  if (value instanceof Date) return { d: Number.isNaN(value.getTime()) ? 'Invalid Date' : value.toJSON() };
  if (value instanceof URL) return { u: value.toJSON() };
  if (value instanceof RegExp) return { r: { p: value.source, f: value.flags } };
  if (Object.hasOwn(value, '__handle')) return { h: handles.push(value.asElement?.() ? '<ElementHandle>' : '<JSHandle>') - 1 };
  if (ArrayBuffer.isView(value) || value instanceof ArrayBuffer) return { s: '<Buffer>' };
  const known = seen.get(value);
  if (known) return { ref: known };
  const id = seen.size + 1;
  seen.set(value, id);
  if (Array.isArray(value)) return { a: value.map(item => serialize(item, handles, seen)), id };
  if (typeof value.toJSON === 'function') return serialize(value.toJSON(), handles, seen);
  return { o: Object.keys(value).map(k => ({ k, v: serialize(value[k], handles, seen) })), id };
}
export const argument = (value: any) => { const handles: any[] = []; return { value: serialize(value, handles), handles }; };

type Described = [type: string, method: string, params?: any, title?: boolean];
const element = '<ElementHandle>', buffer = '<Buffer>';
/** On an element that a locator finds: Playwright waits for the element and then asks its handle, in one call that is known by the first of the two. */
const byHandle = new Set(['boundingBox', 'scrollIntoView', 'selectText', 'screenshot']);
const renamed: Record<string, string> = { scrollIntoView: 'scrollIntoViewIfNeeded', dragTo: 'dragAndDrop' };
const withoutSnapshots = new Set(['highlight', 'contentFrame', 'ownerFrame', 'title', 'frameElement']);
const contextOptions: Record<string, [string, string]> = { offline: ['setOffline', 'offline'], geolocation: ['setGeolocation', 'geolocation'], extraHTTPHeaders: ['setExtraHTTPHeaders', 'headers'], httpCredentials: ['setHTTPCredentials', 'httpCredentials'] };
const capital = (text: string) => text[0].toUpperCase() + text.slice(1);
const either = (key: string, value: any) => (value === undefined ? {} : { [`${key}${typeof value === 'number' ? 'Number' : 'String'}`]: value });
const isTextual = (type: string) => /^text\/|json|javascript|xml|svg|x-www-form-urlencoded/.test(type);
const own = (kind: string) => (kind === 'context' ? 'BrowserContext' : 'Page');
const ofHeaders = (list: any[] = []) => list.map(({ name, value }) => ({ name, value }));

export interface Traced {
  /** Arguments, and what `kind` says about the first: context, page, frame, worker, handle. */
  describe(args: any[], kind: string, call: Call): Described;
  /** Gives no promise. */
  sync?: boolean;
  /** Whether the page is shown before and after. */
  snapshots?: boolean | ((args: any[], kind: string, call: Call) => boolean);
  /** Becomes `after.result`; without it a call has none. */
  result?(value: any, args: any[], kind: string): any;
  /** For what may be another thing by the time the trace is written: the arguments to keep, and the result. */
  keep?(args: any[], owner: any): any[];
  keepResult?(value: any): any;
}
/** The user's own objects, which a test may change. Everything else that is kept was made for the one call. */
const keepArgument = (args: any[]) => args.with(3, argument(args[3])), keepValue = (value: any) => (value?.preview !== undefined && value.handle ? value : serialize(value));
const patterns = (routes: { url: any }[]) => {
  const list = routes.map(({ url }) => (typeof url === 'string' ? { glob: url } : url instanceof RegExp ? { regexSource: url.source, regexFlags: url.flags } : undefined));
  return list.includes(undefined) ? [{ glob: '**/*' }] : list;
};
const values = (value: any) => ({ value }), byId = (value: any) => ({ response: value ? '<Response>' : undefined });

export const protocol: Record<string, Traced> = {
  newPage: { describe: () => ['BrowserContext', 'newPage', {}], result: () => ({ page: '<Page>' }) },
  closePage: { describe: ([, { runBeforeUnload, reason }]) => ['Page', 'close', { runBeforeUnload, reason }] },
  goto: { snapshots: true, describe: ([, url, options]) => ['Frame', 'goto', { url, ...options }], result: byId },
  reload: { snapshots: true, describe: ([, options]) => ['Page', 'reload', options], result: byId },
  go: { snapshots: true, describe: ([, delta, options]) => ['Page', delta < 0 ? 'goBack' : 'goForward', options], result: byId },
  setContent: { snapshots: true, describe: ([, html, options]) => ['Frame', 'setContent', { html, ...options }] },
  content: { snapshots: true, describe: () => ['Frame', 'content', {}], result: values },
  title: { describe: () => ['Frame', 'title', {}], result: values },
  setViewport: { snapshots: true, describe: ([, viewportSize]) => ['Page', 'setViewportSize', { viewportSize }] },
  emulateMedia: { snapshots: true, describe: ([, options]) => ['Page', 'emulateMedia', options] },
  setPageHeaders: { sync: true, describe: ([, headers]) => ['Page', 'setExtraHTTPHeaders', { headers }] },
  bringToFront: { describe: () => ['Page', 'bringToFront', {}] },
  addInitScript: { sync: true, describe: ([, source], kind) => [own(kind), 'addInitScript', { source }] },
  expose: { sync: true, describe: ([, name, needsHandle], kind) => [own(kind), 'exposeBinding', { name, needsHandle }] },
  addTag: { snapshots: true, describe: ([, kind, options]) => ['Frame', `add${capital(kind)}Tag`, options], result: () => ({ element }) },
  locatorHandler: { sync: true, describe: ([, , selector, noWaitAfter]) => ['Page', 'registerLocatorHandler', { selector, noWaitAfter }], result: () => ({}) },
  frameElement: { describe: () => ['Frame', 'frameElement', {}], result: () => ({ element }) },
  screenshot: { snapshots: true, describe: ([, options]) => ['Page', 'screenshot', options], result: () => ({ binary: buffer }) },
  pdf: { describe: ([, options]) => ['Page', 'pdf', options], result: () => ({ pdf: buffer }) },
  expectScreenshot: {
    snapshots: true,
    describe: ([, { expected, locator, ...options }]: any) => ['Page', 'expectScreenshot', { ...options, expected: expected && buffer, locator }, true],
    result: value => ({ ...value, diff: value?.diff && buffer, actual: value?.actual && buffer, previous: value?.previous && buffer }),
  },
  clock: { describe: ([, command, { time, ticks }]) => ['BrowserContext', `clock${capital(command)}`, { ...either('time', time), ...either('ticks', ticks) }] },
  cookies: { sync: true, describe: ([, urls]) => ['BrowserContext', 'cookies', { urls }], result: cookies => ({ cookies }) },
  addCookies: { sync: true, describe: ([, cookies]) => ['BrowserContext', 'addCookies', { cookies }] },
  clearCookies: { sync: true, describe: ([, filter]) => ['BrowserContext', 'clearCookies', filter] },
  grantPermissions: { sync: true, describe: ([, permissions, origin]) => ['BrowserContext', permissions ? 'grantPermissions' : 'clearPermissions', permissions ? { permissions, origin } : {}] },
  contextOption: { sync: true, describe: ([, name, value]) => [ 'BrowserContext', contextOptions[name]?.[0] ?? name, { [contextOptions[name]?.[1] ?? 'value']: value ?? undefined }] },
  storageState: { describe: ([, options], kind) => [kind === 'request' ? 'APIRequestContext' : 'BrowserContext', 'storageState', options], result: value => value },
  newCDPSession: { sync: true, describe: () => ['BrowserContext', 'newCDPSession', {}], result: () => ({ session: '<CDPSession>' }) },
  cdp: { describe: ([, method, params]) => ['CDPSession', 'send', { method, params }], result: result => ({ result }) },
  detachCDPSession: { sync: true, describe: () => ['CDPSession', 'detach', {}] },

  evaluate: {
    keep: keepArgument, keepResult: keepValue,
    snapshots: (_, kind, { apiName }) => kind !== 'worker' && !/\.(jsonValue|getProperty)$/.test(apiName),
    describe([, source, isFunction, arg, { handle, selector, strict, all, timeout, returnHandle }], kind, { apiName }) {
      const type = handle ? (kind === 'handle' ? 'ElementHandle' : 'JSHandle') : kind === 'worker' ? 'Worker' : 'Frame';
      if (apiName.endsWith('.jsonValue')) return [type, 'jsonValue', {}];
      if (apiName.endsWith('.getProperty')) return [type, 'getProperty', { name: arg.value.s }];
      if (selector !== undefined && timeout !== undefined) return ['Frame', 'waitForSelector', { selector, strict, timeout, state: 'attached' }, true];
      const asked = { expression: source, isFunction, arg };
      if (selector !== undefined) return [kind === 'handle' ? 'ElementHandle' : 'Frame', all ? 'evalOnSelectorAll' : 'evalOnSelector', { selector, strict: all ? undefined : strict, ...asked }];
      return [type, returnHandle ? 'evaluateExpressionHandle' : 'evaluateExpression', asked];
    },
    result: (value, [, , , , { selector, timeout, returnHandle }]) => (selector !== undefined && timeout !== undefined ? { element } : returnHandle ? { handle: value?.element ? element : '<JSHandle>' } : { value }),
  },
  waitForFunction: { keep: keepArgument, snapshots: true, describe: ([, expression, isFunction, arg, { timeout, polling }]) => ['Frame', 'waitForFunction', { expression, isFunction, arg, timeout, pollingInterval: polling }], result: () => ({ handle: '<JSHandle>' }) },
  handleProperties: { describe: () => ['JSHandle', 'getPropertyList', {}] },
  query: {
    snapshots: true,
    describe([, selector, what, { strict }], kind) {
      const type = kind === 'handle' ? 'ElementHandle' : 'Frame';
      if (what.startsWith('all')) return [type, 'evalOnSelectorAll', { selector, expression: what === 'allInnerTexts' ? 'ee => ee.map((e) => e.innerText)' : 'ee => ee.map((e) => e.textContent || "")', isFunction: true, arg: argument(undefined) }];
      return [type, what === 'count' ? 'queryCount' : what === 'handle' ? 'querySelector' : what === 'handles' ? 'querySelectorAll' : what, { selector, strict }];
    },
    result: (value, [, , what]) => (what === 'handle' ? { element: value ? element : undefined } : what === 'handles' ? { elements: value.map(() => element) } : what.startsWith('all') ? { value: serialize(value) } : { value }),
  },
  act: {
    snapshots: ([, , action]) => !withoutSnapshots.has(action),
    describe([, selector, action, params, { timeout, strict, force, trial, noWaitAfter }], kind) {
      const onHandle = kind === 'handle', where = selector === '' ? {} : { selector, strict };
      if (!onHandle && byHandle.has(action)) return ['Frame', 'waitForSelector', { ...where, timeout, state: 'attached' }, true];
      const { handle, ...given } = params, all: any = { ...where, ...given, timeout, force, trial, noWaitAfter };
      if (action === 'waitForSelector' && !handle && !onHandle) all.omitReturnValue = true;
      if (action === 'dragTo') { delete all.selector; all.source = selector; }
      if (action === 'dispatchEvent') all.eventInit = argument(given.eventInit);
      if (given.elements) all.elements = given.elements.map(() => element);
      if (given.mask) all.mask = given.mask.map((mask: any) => ({ selector: mask.selector }));
      return [onHandle ? 'ElementHandle' : 'Frame', renamed[action] ?? action, all];
    },
    result(value, [, , action], kind) {
      if (byHandle.has(action) && kind !== 'handle') return { element };
      if (action === 'waitForSelector') return value ? { element } : {};
      if (action === 'selectOption') return { values: value };
      if (action === 'ariaSnapshot') return { snapshot: value };
      if (action === 'screenshot') return { binary: buffer };
      return value === undefined ? undefined : { value };
    },
  },
  expect: {
    snapshots: true,
    describe: ([, selector, expression, { expectedValue, ...options }]) => ['Frame', 'expect', { selector: selector || undefined, expression, ...options, expectedValue: argument(expectedValue) }, true],
    result: ({ matches, received, log, timedOut, errorMessage }, [, , , { isNot }]) => ({ matches, received: received === undefined ? undefined : serialize(received), log: matches === isNot ? log : undefined, timedOut, errorMessage }),
  },

  keyboard: { snapshots: true, describe: ([, action, text, { delay }]) => ['Page', `keyboard${capital(action)}`, { [action === 'type' || action === 'insertText' ? 'text' : 'key']: text, delay }] },
  mouse: { snapshots: true, describe: ([, action, params]) => ['Page', `mouse${capital(action)}`, params] },
  touch: { snapshots: true, describe: ([, , { x, y }]) => ['Page', 'touchscreenTap', { x, y }] },

  responseBody: { describe: () => ['Response', 'body', {}], result: () => ({ binary: buffer }) },
  routing: { sync: true, keep: (_, owner) => patterns(owner._routes), describe: (list, kind) => [own(kind), 'setNetworkInterceptionPatterns', { patterns: list }, true] },
  webSocketRouting: { sync: true, keep: (_, owner) => patterns(owner._socketRoutes), describe: (list, kind) => [own(kind), 'setWebSocketInterceptionPatterns', { patterns: list }, true] },
  routeFulfill: {
    describe([, { status, headers, body, path }]) {
      const type = headers.find((h: any) => h.name === 'content-type')?.value ?? '', isText = !body || isTextual(type);
      return ['Route', 'fulfill', { status, headers: ofHeaders(headers), path, ...(body ? { body: N.text.decode(body, isText ? 'utf8' : 'base64'), isBase64: !isText } : {}) }];
    },
  },
  routeContinue: { describe: ([, { url, method, headers, body }]) => ['Route', 'continue', { url, method, headers, postData: body && buffer, isFallback: false }] },
  routeAbort: { describe: ([, errorCode]) => ['Route', 'abort', { errorCode: errorCode === 'failed' ? undefined : errorCode }] },
  dialog: { describe: ([, accept, promptText]) => ['Dialog', accept ? 'accept' : 'dismiss', { promptText }] },
  request: {
    describe: ([, { url, method, headers, body, timeout, maxRedirects, maxRetries, ignoreHTTPSErrors }]) => ['APIRequestContext', 'fetch', { url, method, headers: ofHeaders(headers), postData: body && buffer, timeout, maxRedirects, maxRetries, ignoreHTTPSErrors }],
    result: ({ url, status, statusText, headers }) => ({ response: { url, status, statusText, headers: ofHeaders(headers) } }),
  },
};

/** One line for a value in the list of a step's parameters. */
export function preview(value: any, seen = new Set<any>()): string {
  if (typeof value === 'string') return value;
  if (typeof value !== 'object' || value === null) return String(value);
  if (seen.has(value)) return '';
  seen.add(value);
  return Array.isArray(value) ? `[${value.map(item => preview(item, seen)).join(', ')}]` : 'Object';
}
