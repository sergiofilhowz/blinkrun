// A stand-in for the browser of the native half: real Chromium through playwright-core 1.58.2, with Playwright's own waiting,
// strictness and logs. What is only sync in the native half (cookies) gives a promise here; the library awaits everything.
import { AsyncLocalStorage } from 'node:async_hooks';
import * as fs from 'node:fs';
import * as module from 'node:module';
import type { Realm } from './realm.ts';

const require = module.createRequire(process.env.PLAYWRIGHT_CORE ? process.env.PLAYWRIGHT_CORE + '/package.json' : import.meta.url);
const root = process.env.PLAYWRIGHT_CORE ?? 'playwright-core';

function loadPlaywright(): any {
  // The library writes the call log itself: it needs the lines as they were.
  const file = require.resolve(root + '/lib/server/callLog.js'), log = require(file);
  require.cache[file]!.exports = { ...log, compressCallLog: (lines: string[]) => lines };
  const playwright = require(root + '/lib/inprocess.js'), connection = playwright._connection;
  const dispatch = connection.dispatch.bind(connection);
  connection.dispatch = (message: any) => {
    const callback = message.id && message.error && !message.result && connection._callbacks.get(message.id);
    if (callback) {
      const { reject } = callback, { error, log } = message;
      callback.reject = (e: any) => { e.raw = error.error ? { name: error.error.name, message: error.error.message, stack: error.error.stack, log: log ?? [] } : { name: '', message: '', value: parse(error.value) }; reject(e); };
    }
    dispatch(message);
  };
  return playwright;
}
const { serializeValue, parseSerializedValue } = require(root + '/lib/protocol/serializers.js');
const parse = (value: any, handles?: any[]) => parseSerializedValue(value, handles);

export async function addChromium(realm: Realm) {
  const { N, native, toRealm } = realm;
  const playwright = loadPlaywright();
  let browser: Promise<any> | undefined;
  const launch = () => (browser ??= playwright.chromium.launch({ timeout: 60000 }));
  const { getComparator } = require(root + '/lib/server/utils/comparators.js');

  // ---- ids
  const guids = new Map<string, number>(), ids = new Map<any, number>(), things = new Map<number, any>(), pending = new Map<number, Promise<any>>();
  let next = 1;
  const idOf = (thing: any): number => {
    if (!thing) return 0;
    let id = ids.get(thing);
    if (!id) { ids.set(thing, (id = next++)); things.set(id, thing); if (thing._guid) guids.set(thing._guid, id); }
    return id;
  };
  const get = (id: number): any => things.get(id);
  const context = async (id: number) => things.get(id) ?? await pending.get(id);
  const emit = (name: string, target: number, data?: any) => { (N.setAsyncContext as any)(undefined); N.onEvent(name, target, toRealm(data)); };
  const raw = (error: any) => error?.raw ?? (error instanceof Error ? { name: error.name === 'TimeoutError' || error.constructor.name === 'TargetClosedError' ? error.constructor.name : error.name, message: error.message } : error);
  /** A function of the boundary: failures as they left the server. */
  const failing = (run: (...args: any[]) => any) => (...args: any[]) => {
    const call = tracedCall;
    tracedCall = undefined;
    try { const result = busy && call !== undefined ? busy.then(() => zone.run(call, () => run(...args))) : zone.run(call, () => run(...args)); return result instanceof Promise ? result.catch(error => { throw raw(error); }) : result; } catch (error) { throw raw(error); }
  };

  // ---- traces: Playwright records them, and `stopTrace` turns its events back into those of the boundary
  let tracedCall: number | undefined, busy: Promise<any> | undefined;
  const zone = new AsyncLocalStorage<number | undefined>(), { monotonicTime } = require(root + '/lib/utils/isomorphic/time.js');
  const wait = (run: () => Promise<any>) => { const mine: Promise<any> = (busy ?? Promise.resolve()).then(run).finally(() => { if (busy === mine) busy = undefined; }); return (busy = mine); };
  interface Trace { id: number; context: Promise<any>; events: any[]; requests: any[]; bodies: Promise<any>[]; onRequest?: any; onResponse?: any; onFinished?: any; ended?: Promise<any> }
  const traces = new Map<number, Trace>(), pictures = new Map<number, Buffer>(), bodies = new Map<any, any>(), outcomes = new Map<any, string>(), first = new Set<string>();
  playwright._instrumentation.addListener({ onApiCallBegin(data: any) { const call = zone.getStore(); if (call !== undefined) data.stepId = String(call); } });
  function collect(trace: Trace, entries: any[]) {
    const file = (name: string) => fs.readFileSync(entries.find(e => e.name === name).value), offset = N.now() - monotonicTime(), callOf = new Map<string, number>(), { events } = trace;
    const idIn = (text: string | undefined) => (text ? guids.get(text) ?? 0 : 0);
    const ours = (html: string) => html.replace(/(\/snapshot\/)(frame@\w+)/g, (_, before, guid) => `${before}frame@${idIn(guid)}`).replace(/"(call@\d+)"/g, (all, id) => (callOf.has(id) ? `"call@${callOf.get(id)}"` : all));
    for (const line of file('trace.trace').toString().split('\n')) {
      if (!line) continue;
      const e = JSON.parse(line), call = callOf.get(e.callId)!, at = (time: number, event: any) => events.push({ time: time + offset, ...event });
      if (e.type === 'before') { if (e.stepId && !first.has(e.stepId)) { first.add(e.stepId); callOf.set(e.callId, +e.stepId); } }
      else if (e.type === 'log' && call !== undefined && !e.message.startsWith('Expect "')) at(e.time, { type: 'log', call, message: e.message });
      else if (e.type === 'input' && call !== undefined) at(events.at(-1).time - offset, { type: 'input', call, point: e.point });
      else if (e.type === 'console') at(e.time, { type: 'console', page: idIn(e.pageId), messageType: e.messageType, text: e.text, args: e.args, location: e.location });
      else if (e.type === 'screencast-frame') { const picture = next++; pictures.set(picture, file(`resources/${e.sha1}`)); at(e.timestamp, { type: 'picture', page: idIn(e.pageId), picture, width: e.width, height: e.height, wallTime: e.frameSwapWallTime }); }
      else if (e.type === 'event') {
        const p = e.params, page = idIn(p.pageId ?? e.pageId);
        if (e.method === 'page') at(e.time, { type: 'page', page, opener: idIn(p.openerPageId) });
        if (e.method === 'pageClosed') at(e.time, { type: 'pageclose', page });
        if (e.method === 'dialog') at(e.time, { type: 'dialog', page, dialogType: p.type, message: p.message, defaultValue: p.defaultValue });
        if (e.method === 'download') at(e.time, { type: 'download', page, url: p.url, suggestedFilename: p.suggestedFilename });
        if (e.method === 'pageError') at(e.time, { type: 'pageerror', page, error: p.error.error ?? { name: '', message: '', value: parse(p.error.value) } });
      } else if (e.type === 'frame-snapshot') {
        const s = e.snapshot, id = s.callId.startsWith('own@') ? +s.callId.slice(4) : callOf.get(s.callId) ?? 0;
        at(s.timestamp, { type: 'snapshot', call: id, name: s.snapshotName.split('@')[0], page: idIn(s.pageId), frame: idIn(s.frameId), isMainFrame: s.isMainFrame, url: s.frameUrl, doctype: s.doctype, viewport: s.viewport, wallTime: s.wallTime, collectionTime: s.collectionTime, html: ours(JSON.stringify(s.html)),
          overrides: JSON.stringify(s.resourceOverrides.map((o: any) => ({ url: o.url, content: o.sha1 ? file(`resources/${o.sha1}`).toString() : o.ref }))) });
      }
    }
    for (const { time, request } of trace.requests) events.push({ time, type: 'request', request: idOf(request) });
    events.sort((a, b) => a.time - b.time);
  }

  // ---- values
  const serialize = (value: any) => {
    const handles: any[] = [];
    return { value: serializeValue(value, (v: any) => (v !== null && typeof v === 'object' && Object.hasOwn(v, '__handle') ? { h: handles.push(get(v.__handle)._channel) - 1 } : { fallThrough: v })), handles };
  };
  const info = (handle: any) => { handle = handle?._object ?? handle; return handle ? { handle: idOf(handle), preview: handle._preview ?? 'JSHandle@node', element: handle.constructor.name === 'ElementHandle' } : null; };
  const headers = (list: any) => [...(list ?? [])].map((h: any) => ({ name: h.name, value: h.value }));
  const bytes = (data: any) => (data === undefined ? undefined : Buffer.from(data.buffer, data.byteOffset, data.byteLength));

  // ---- events
  const listening = new Map<string, number>();
  const pageOf = (request: any) => { try { return request._safePage(); } catch { return null; } };
  function wireContext(id: number, c: any) {
    const demand: Record<string, (value: any) => void> = {
      console: m => emit('console', idOf(m.page() ?? m.worker()), { type: m.type(), text: m.text(), args: m.args().map(info), location: m.location(), worker: idOf(m.worker()) }),
      dialog: d => { emit('dialog', idOf(d.page()), { dialog: idOf(d), type: d.type(), message: d.message(), defaultValue: d.defaultValue() }); },
      request: r => emit('request', idOf(pageOf(r)), { request: idOf(r), context: id }),
      response: r => { responses.set(r.request(), r); emit('response', idOf(pageOf(r.request())), { request: idOf(r.request()), context: id }); },
      requestfinished: r => emit('requestfinished', idOf(pageOf(r)), { request: idOf(r), context: id }),
      requestfailed: r => emit('requestfailed', idOf(pageOf(r)), { request: idOf(r), context: id, errorText: r.failure()?.errorText ?? '' }),
    };
    c.demand = (event: string, on: boolean) => {
      const key = `${id} ${event}`, count = (listening.get(key) ?? 0) + (on ? 1 : -1);
      listening.set(key, count);
      if (on && count === 1) c.on(event, demand[event]);
      if (!on && count === 0) c.removeListener(event, demand[event]);
    };
    c._onRoute = (route: any) => emit('route', idOf(pageOf(route.request())), { route: idOf(route), request: idOf(route.request()), context: id });
    c._onWebSocketRoute = (route: any) => wireSocketRoute(id, 0, route);
    c._onBinding = (call: any) => binding(call);
    c.on('page', (page: any) => wirePage(id, page));
    c.on('weberror', (e: any) => { const error = e.error(); emit('pageerror', idOf(e.page()), error instanceof Error ? { name: error.name, message: error.message, stack: error.stack } : { name: '', message: '', value: error }); });
    c.on('serviceworker', (w: any) => wireWorker(id, null, w));
    c.once('close', () => emit('close', id));
  }
  const responses = new Map<any, any>();
  const binding = (call: any) => { const { name, frame, handle, args } = call._initializer; emit('binding', idOf(frame._object._page), { call: idOf(call), name, frame: idOf(frame._object), handle: handle && info(handle), args: args?.map((a: any) => parse(a)) }); };
  function wireSocketRoute(contextId: number, pageId: number, route: any) {
    const id = idOf(route), channel = route._channel;
    const decode = (d: any) => (d.isBase64 ? Buffer.from(d.message, 'base64') : d.message);
    for (const type of ['messageFromPage', 'messageFromServer', 'closePage', 'closeServer']) { channel.removeAllListeners(type); channel.on(type, (d: any) => emit('websocketrouteevent', id, { type, code: d.code, reason: d.reason, wasClean: d.wasClean, message: d.message === undefined ? undefined : decode(d) })); }
    emit('websocketroute', pageId, { socket: id, url: route.url(), context: contextId });
  }
  function wireWorker(contextId: number, page: any, worker: any) {
    emit('worker', contextId, { worker: idOf(worker), page: idOf(page), url: worker.url() });
    worker.once('close', () => emit('workerclose', idOf(worker)));
  }
  function wireFrame(frame: any) {
    const id = idOf(frame);
    frame._channel.on('loadstate', (e: any) => { if (e.add) emit('loadstate', id, { state: e.add }); });
    frame._channel.on('navigated', (e: any) => {
      const request = e.newDocument?.request?._object?._finalRequest();
      emit('framenavigated', id, { url: e.url, name: e.name, request: idOf(request), sameDocument: !e.newDocument, error: e.error });
    });
  }
  function wirePage(contextId: number, page: any) {
    const id = idOf(page), main = page.mainFrame();
    wireFrame(main);
    page._onFrameAttached = (frame: any) => {
      frame._page = page;
      page._frames.add(frame);
      wireFrame(frame);
      emit('frameattached', id, { frame: idOf(frame), parent: idOf(frame._parentFrame), name: frame._name, url: frame._url });
      for (const state of frame._loadStates) emit('loadstate', idOf(frame), { state });
    };
    page._onFrameDetached = (frame: any) => { page._frames.delete(frame); frame._detached = true; emit('framedetached', id, { frame: idOf(frame) }); };
    page._onRoute = (route: any) => emit('route', id, { route: idOf(route), request: idOf(route.request()), context: contextId });
    page._onWebSocketRoute = (route: any) => wireSocketRoute(contextId, id, route);
    page._onBinding = (call: any) => binding(call);
    page._onLocatorHandlerTriggered = (uid: number) => emit('locatorhandler', id, { uid: handlers.get(uid) });
    page.on('crash', () => emit('crash', id));
    page.on('download', (d: any) => emit('download', id, { download: idOf(d), url: d.url(), suggestedFilename: d.suggestedFilename() }));
    page.on('worker', (w: any) => wireWorker(contextId, page, w));
    page.on('websocket', (s: any) => {
      const socket = idOf(s);
      emit('websocket', id, { socket, url: s.url() });
      s.on('framesent', (f: any) => emit('websocketframe', socket, { sent: true, payload: f.payload }));
      s.on('framereceived', (f: any) => emit('websocketframe', socket, { sent: false, payload: f.payload }));
      s.on('socketerror', (error: string) => emit('websocketerror', socket, { error }));
      s.on('close', () => emit('websocketclose', socket));
    });
    page.once('close', () => emit('close', id));
    emit('page', contextId, { page: id, frame: idOf(main), opener: idOf(page._opener), url: main.url(), viewport: page.viewportSize() });
    for (const state of main._loadStates) emit('loadstate', idOf(main), { state });
    for (const frame of page._frames) if (frame !== main) { emit('frameattached', id, { frame: idOf(frame), parent: idOf(frame._parentFrame), name: frame._name, url: frame._url }); wireFrame(frame); }
  }
  const chooser = (page: any) => (page.chooser ??= (c: any) => emit('filechooser', idOf(page), { element: info(c.element()), isMultiple: c.isMultiple() }));
  const handlers = new Map<number, number>(), handlerIds = new Map<number, Promise<number>>();
  const pattern = (p: any) => (p?.regexSource !== undefined ? new RegExp(p.regexSource, p.regexFlags) : p?.string);
  const object = (list: any) => Object.fromEntries([...list].map((h: any) => [h.name, h.value]));
  const navigated = (result: any) => (result.response ? idOf(result.response._object.request()) : 0);
  const plainOptions = (o: any) => JSON.parse(JSON.stringify(o ?? {}));
  const screenshot = (o: any) => ({ ...plainOptions({ ...o, mask: undefined, expected: undefined, locator: undefined }), timeout: o.timeout ?? 0, mask: o.mask && [...o.mask].map((m: any) => ({ frame: get(m.frame)._channel, selector: m.selector })) });
  const requestContexts = new Map<number, Promise<any>>();

  /** Waits for the element, as the client's `_withElement`. */
  async function withElement(frame: any, selector: string, o: any, run: (handle: any) => Promise<any>) {
    const { element } = await frame._channel.waitForSelector({ selector, strict: o.strict, state: 'attached', timeout: o.timeout ?? 0 });
    if (!element) throw new Error(`Could not resolve ${selector} to DOM Element`);
    // Known by its first half, as in the client: a trace has nothing of the second.
    try { return await element._object._wrapApiCall(() => run(element._object), { internal: true }); } finally { element._object._channel.dispose().catch(() => {}); }
  }
  const values = new Set(['textContent', 'innerText', 'innerHTML', 'inputValue', 'getAttribute', 'isEnabled', 'isDisabled', 'isEditable', 'isChecked', 'isVisible', 'isHidden']);
  const byHandle: Record<string, string> = { scrollIntoView: 'scrollIntoViewIfNeeded', selectText: 'selectText', screenshot: 'screenshot', boundingBox: 'boundingBox' };
  async function act(target: any, selector: string, action: string, params: any, o: any): Promise<any> {
    const isFrame = target.constructor.name === 'Frame', channel = target._channel;
    const common: any = { ...(isFrame ? { selector, strict: o.strict } : {}), timeout: o.timeout, force: o.force, trial: o.trial, noWaitAfter: o.noWaitAfter };
    if (action === 'screenshot') params = screenshot(params);
    else if (action === 'setInputFiles') params = { payloads: params.payloads && [...params.payloads].map((p: any) => ({ name: p.name, mimeType: p.mimeType, buffer: bytes(p.buffer) })), localPaths: params.paths && [...params.paths], localDirectory: params.directory };
    else if (action === 'selectOption') params = { options: params.options && plainOptions(params.options), elements: params.elements && [...params.elements].map((id: number) => get(id)._channel) };
    else if (action === 'dispatchEvent') params = { type: params.type, eventInit: serialize(params.eventInit) };
    else params = plainOptions(params);
    if (action === 'waitForSelector') { const r = await channel.waitForSelector({ ...common, selector, state: params.state, omitReturnValue: !params.handle }); return info(r.element); }
    if (!isFrame && selector) { const { element } = await channel.waitForSelector({ selector, state: 'attached', timeout: o.timeout }); return act(element._object, '', action, params, o); }
    if (isFrame && byHandle[action]) return withElement(target, selector, o, handle => act(handle, '', action, params, o));
    if (action === 'ownerFrame' || action === 'contentFrame') { const { frame } = await channel[action](); return idOf(frame?._object); }
    if (action === 'dragTo') { await channel.dragAndDrop({ ...common, selector: undefined, source: selector, ...params }); return; }
    if (action === 'ariaSnapshot' && params.mode === 'ai') return (await target.page()._channel.snapshotForAI({ timeout: o.timeout ?? 5000 })).full;
    const result = await channel[byHandle[action] ?? action]({ ...common, ...params });
    if (action === 'selectOption') return [...result.values];
    if (action === 'boundingBox') return result.value ?? null;
    if (action === 'screenshot') return result.binary;
    if (action === 'ariaSnapshot') return result.snapshot;
    if (values.has(action)) return result.value ?? null;
  }

  const table: Record<string, (...args: any[]) => any> = {
    // ---- traces
    startTrace(contextId, { snapshots, screenshots }) {
      const trace: Trace = { id: next++, context: context(contextId), events: [], requests: [], bodies: [] };
      traces.set(trace.id, trace);
      void wait(async () => {
        const c = await trace.context, { _channel } = c.tracing;
        c.on('request', (trace.onRequest = (request: any) => { trace.requests.push({ time: N.now(), request }); }));
        c.on('response', (trace.onResponse = (response: any) => { responses.set(response.request(), response); }));
        const finished = async (request: any) => {
          const response = responses.get(request), kept: any = { headers: headers(await request.headersArray().catch(() => [])) };
          bodies.set(request, kept);
          if (!response || request.failure()) return;
          [kept.responseHeaders, kept.sizes, kept.body] = await Promise.all([response.headersArray().catch(() => undefined), request.sizes().catch(() => ({})), response.body().catch(() => undefined)]);
        };
        trace.onFinished = (request: any) => { trace.bodies.push(finished(request)); };
        for (const event of ['requestfinished', 'requestfailed']) c.on(event, trace.onFinished);
        await _channel.tracingStart({ snapshots, screenshots });
        await _channel.tracingStartChunk({});
      });
      return trace.id;
    },
    stopTrace(id) {
      const trace = traces.get(id)!;
      trace.ended = wait(async () => {
        const c = await trace.context, { _channel } = c.tracing;
        await Promise.race([Promise.all(trace.bodies), new Promise(resolve => setTimeout(resolve, 1000))]);
        for (const [event, listener] of [['request', trace.onRequest], ['response', trace.onResponse], ['requestfinished', trace.onFinished], ['requestfailed', trace.onFinished]]) c.off(event, listener);
        const { entries } = await _channel.tracingStopChunk({ mode: 'entries' });
        collect(trace, entries);
        await _channel.tracingStop();
      });
      trace.ended!.catch(() => {});
    },
    readTrace: async id => { const trace = traces.get(id)!; await trace.ended; return trace.events; },
    tracePicture: id => pictures.get(id),
    freeTrace(id, keepRequests) { const trace = traces.get(id)!; if (keepRequests) void trace.ended!.then(() => { trace.events = trace.events.filter(e => e.type === 'request'); }); else traces.delete(id); },
    traceSnapshot(id, call, name) {
      const page = playwright._connection.toImpl(get(id));
      void page?.browserContext.tracing._snapshotter?.captureSnapshot(page, `own@${call}`, name).catch(() => {});
    },

    // ---- contexts
    newContext(o: any) {
      const id = next++, options: any = plainOptions({ ...o, storageState: undefined });
      for (const key of ['colorScheme', 'reducedMotion', 'forcedColors', 'contrast']) if (options[key] === 'no-override') options[key] = null;
      if (o.viewport === null) options.viewport = null;
      if (o.extraHTTPHeaders) options.extraHTTPHeaders = object(o.extraHTTPHeaders);
      if (o.storageState) options.storageState = plainOptions(o.storageState);
      if (options.testIdAttribute) playwright.selectors.setTestIdAttribute(options.testIdAttribute);
      delete options.testIdAttribute;
      const made = launch().then(b => b.newContext(options)).then((c: any) => { c.setDefaultTimeout(0); ids.set(c, id); things.set(id, c); wireContext(id, c); return c; });
      made.catch(() => {});
      pending.set(id, made);
      return id;
    },
    closeContext: async (id, o) => { await busy; await (await context(id)).close({ reason: o?.reason }); },
    async contextOption(id, name, value) {
      const c = await context(id);
      if (name === 'offline') await c.setOffline(value);
      if (name === 'extraHTTPHeaders') await c.setExtraHTTPHeaders(object(value));
      if (name === 'geolocation') await c.setGeolocation(value && plainOptions(value));
      if (name === 'httpCredentials') await c.setHTTPCredentials(value && plainOptions(value));
    },
    grantPermissions: async (id, permissions, origin) => { const c = await context(id); await (permissions ? c.grantPermissions([...permissions], origin ? { origin } : undefined) : c.clearPermissions()); },
    cookies: async (id, urls) => (await context(id)).cookies([...urls]),
    addCookies: async (id, cookies) => (await context(id)).addCookies(plainOptions(cookies)),
    clearCookies: async (id, f) => (await context(id)).clearCookies({ name: pattern(f.name), domain: pattern(f.domain), path: pattern(f.path) }),
    storageState: async (id, o) => { const r = requestContexts.get(id); return r ? (await r).storageState() : (await context(id)).storageState({ indexedDB: o.indexedDB }); },
    newRequestContext(o) { const id = next++; requestContexts.set(id, playwright.request.newContext({ storageState: o.storageState && plainOptions(o.storageState), timeout: 0 })); return id; },
    closeRequestContext(id) { requestContexts.get(id)?.then((c: any) => c.dispose()); },
    async request(id, r) {
      const c = id ? await requestContexts.get(id) ?? (await context(id)).request : await playwright.request.newContext();
      const { response } = await c._channel.fetch({ url: r.url, method: r.method, headers: headers(r.headers), postData: bytes(r.body), timeout: r.timeout, maxRedirects: r.maxRedirects === -1 ? 0 : r.maxRedirects, maxRetries: r.maxRetries, ignoreHTTPSErrors: r.ignoreHTTPSErrors });
      const { binary } = await c._channel.fetchResponseBody({ fetchUid: response.fetchUid }), { log } = await c._channel.fetchLog({ fetchUid: response.fetchUid });
      return { url: response.url, status: response.status, statusText: response.statusText, headers: headers(response.headers), log, body: binary ?? Buffer.alloc(0), redirected: response.url !== r.url };
    },

    // ---- pages
    newPage: async id => { await busy; return idOf(await (await context(id)).newPage()); },
    closePage: async (id, o) => { await get(id)?.close({ runBeforeUnload: o.runBeforeUnload, reason: o.reason }); },
    goto: async (id, url, o) => navigated(await get(id)._channel.goto({ url, waitUntil: o.waitUntil, referer: o.referer, timeout: o.timeout })),
    reload: async (id, o) => navigated(await get(id)._channel.reload({ waitUntil: o.waitUntil, timeout: o.timeout })),
    go: async (id, delta, o) => navigated(await get(id)._channel[delta < 0 ? 'goBack' : 'goForward']({ waitUntil: o.waitUntil, timeout: o.timeout })),
    setContent: async (id, html, o) => { await get(id)._channel.setContent({ html, waitUntil: o.waitUntil, timeout: o.timeout }); },
    content: async id => (await get(id)._channel.content()).value,
    title: async id => (await get(id)._channel.title()).value,
    setViewport: async (id, size) => { await get(id)._channel.setViewportSize({ viewportSize: plainOptions(size) }); },
    emulateMedia: async (id, o) => { await get(id)._channel.emulateMedia(plainOptions(o)); },
    setPageHeaders: async (id, list) => { await get(id)._channel.setExtraHTTPHeaders({ headers: headers(list) }); },
    bringToFront: async id => { await get(id)._channel.bringToFront(); },
    async listen(id, event, on) {
      const thing = await context(id);
      if (event === 'filechooser') return void (on ? thing.on('filechooser', chooser(thing)) : thing.removeListener('filechooser', chooser(thing)));
      (thing._browserContext ?? thing._page?._browserContext ?? thing._context ?? thing).demand(event, on);
    },
    addInitScript: async (id, source) => { await (await context(id))._channel.addInitScript({ source }); },
    expose: async (id, name, needsHandle) => { await (await context(id))._channel.exposeBinding({ name, needsHandle }); },
    bindingResult(id, error, value) {
      const channel = get(id)._channel;
      (error ? channel.reject({ error: error.value === undefined || error.message ? { error: { name: error.name, message: error.message, stack: error.stack } } : { value: serialize(error.value).value } }) : channel.resolve({ result: serialize(value) })).catch(() => {});
    },
    addTag: async (id, kind, o) => info((await get(id)._channel[kind === 'script' ? 'addScriptTag' : 'addStyleTag'](plainOptions(o))).element),
    locatorHandler(page, uid, selector, noWaitAfter) { handlerIds.set(uid, get(page)._channel.registerLocatorHandler({ selector, noWaitAfter }).then((r: any) => { handlers.set(r.uid, uid); return r.uid; })); },
    locatorHandlerDone(page, uid, remove) { handlerIds.get(uid)!.then(own => get(page)._channel.resolveLocatorHandlerNoReply({ uid: own, remove })).catch(() => {}); },
    frameElement: async id => info((await get(id)._channel.frameElement()).element),
    screenshot: async (id, o) => (await get(id)._channel.screenshot(screenshot(o))).binary,
    pdf: async (id, o) => (await get(id)._channel.pdf(plainOptions(o))).pdf,
    expectScreenshot: async (id, o) => {
      const r = await get(id)._channel.expectScreenshot({ ...screenshot(o), expected: bytes(o.expected), isNot: o.isNot, locator: o.locator && { frame: get(o.locator.frame)._channel, selector: o.locator.selector } });
      return { ...r, log: r.log?.slice(1) };
    },
    compareImages: (actual, expected, o) => getComparator('image/png')(bytes(actual), bytes(expected), plainOptions(o)),
    async video(id, command, to) { const v = get(id).video(); return command === 'path' ? v.path() : command === 'saveAs' ? (await v.saveAs(to), to) : (await v.delete(), ''); },
    async clock(id, command, p) {
      const channel = (await context(id))._channel, isText = typeof (p.time ?? p.ticks) === 'string';
      await channel['clock' + command[0].toUpperCase() + command.slice(1)](p.ticks !== undefined ? { [isText ? 'ticksString' : 'ticksNumber']: p.ticks } : p.time !== undefined ? { [isText ? 'timeString' : 'timeNumber']: p.time } : {});
    },

    // ---- evaluation
    async evaluate(id, expression, isFunction, argument, o) {
      const call = async (target: any, extra: any = {}) => { const arg = serialize(argument); if (!o.returnHandle) return parse((await target._channel.evaluateExpression({ expression, isFunction, arg, ...extra })).value); return info((await target._channel.evaluateExpressionHandle({ expression, isFunction, arg, ...extra })).handle); };
      if (o.handle) return call(get(o.handle));
      const target = get(id);
      if (!o.selector) return call(target);
      if (o.all) return parse((await target._channel.evalOnSelectorAll({ selector: o.selector, expression, isFunction, arg: serialize(argument) })).value);
      if (o.timeout === undefined) return parse((await target._channel.evalOnSelector({ selector: o.selector, strict: o.strict, expression, isFunction, arg: serialize(argument) })).value);
      return withElement(target, o.selector, o, handle => call(handle));
    },
    waitForFunction: async (id, expression, isFunction, argument, o) => info((await get(id)._channel.waitForFunction({ expression, isFunction, arg: serialize(argument), timeout: o.timeout, pollingInterval: o.polling })).handle),
    handleProperties: async id => (await get(id)._channel.getPropertyList()).properties.map((p: any) => [p.name, info(p.value)]),
    disposeHandle(id) { get(id)?._channel.dispose().catch(() => {}); ids.delete(get(id)); things.delete(id); },

    // ---- elements
    async query(id, selector, kind, o) {
      const target = get(id), channel = target._channel;
      if (kind === 'count') return (await channel.queryCount({ selector })).value;
      if (kind === 'isVisible' || kind === 'isHidden') return (await channel[kind]({ selector, strict: o.strict })).value;
      if (kind === 'handle') return info((await channel.querySelector({ selector, strict: o.strict })).element);
      if (kind === 'handles') return (await channel.querySelectorAll({ selector })).elements.map(info);
      const expression = kind === 'allInnerTexts' ? '(ee) => ee.map((e) => e.innerText)' : '(ee) => ee.map((e) => e.textContent || "")';
      return parse((await channel.evalOnSelectorAll({ selector, expression, isFunction: true, arg: serialize(undefined) })).value);
    },
    act: (id, selector, action, params, o) => act(get(id), selector, action, params, o),
    async expect(id, selector, expression, o) {
      const { expectedValue, expressionArg, expectedText, ...rest } = o;
      const r = await get(id)._channel.expect({ ...plainOptions(rest), selector: selector || undefined, expression, isNot: o.isNot, timeout: o.timeout, expressionArg, expectedText: expectedText && plainOptions(expectedText), expectedValue: serialize(expectedValue) });
      return { matches: r.matches, received: r.received === undefined ? undefined : parse(r.received), timedOut: r.timedOut, errorMessage: r.errorMessage, log: r.log?.slice(1) };
    },

    // ---- input
    async keyboard(id, action, text, o) {
      const channel = get(id)._channel;
      if (action === 'type' || action === 'insertText') await channel[action === 'type' ? 'keyboardType' : 'keyboardInsertText']({ text, delay: o.delay });
      else await channel['keyboard' + action[0].toUpperCase() + action.slice(1)]({ key: text, delay: o.delay });
    },
    mouse: async (id, action, p) => { await get(id)._channel['mouse' + action[0].toUpperCase() + action.slice(1)](plainOptions(p)); },
    touch: async (id, _action, p) => { await get(id)._channel.touchscreenTap({ x: p.x, y: p.y }); },

    // ---- network
    requestInfo(id) {
      const r = get(id), i = r._initializer, { startTime } = r.timing();
      return { page: idOf(pageOf(r)), time: startTime > 0 ? startTime - N.timeOrigin : undefined, outcome: outcomes.get(r), errorText: r.failure()?.errorText, request: id, url: i.url, method: i.method, headers: bodies.get(r)?.headers ?? headers(i.headers), body: i.postData, resourceType: i.resourceType, isNavigationRequest: i.isNavigationRequest, frame: idOf(i.frame?._object), serviceWorker: idOf(i.serviceWorker?._object), redirectedFrom: idOf(r._redirectedFrom) };
    },
    responseInfo(id) { const r = responses.get(get(id)); return r ? describe(r) : null; },
    async waitForResponse(id) { const { response } = await get(id)._channel.response(); if (!response) return null; responses.set(get(id), response._object); return describe(response._object); },
    responseBody: async id => { const kept = bodies.get(get(id)); if (kept?.body) return kept.body; const r = responses.get(get(id)); await r.finished(); return (await r._channel.body()).binary; },
    routing: async (id, on) => { await (await context(id))._channel.setNetworkInterceptionPatterns({ patterns: on ? [{ glob: '**/*' }] : [] }); },
    webSocketRouting: async (id, on) => { await (await context(id))._channel.setWebSocketInterceptionPatterns({ patterns: on ? [{ glob: '**/*' }] : [] }); },
    routeFulfill: async (id, r) => { outcomes.set(get(id).request(), 'fulfilled'); await get(id)._channel.fulfill({ status: r.status, headers: headers(r.headers), body: r.body && bytes(r.body)!.toString('base64'), isBase64: true }); },
    routeContinue: async (id, o) => { outcomes.set(get(id).request(), 'continued'); await get(id)._channel.continue({ url: o.url, method: o.method, headers: o.headers && headers(o.headers), postData: bytes(o.body), isFallback: false }); },
    routeAbort: async (id, errorCode) => { outcomes.set(get(id).request(), 'aborted'); await get(id)._channel.abort({ errorCode }); },
    webSocketRoute(id, command, p) {
      const message = p.message === undefined ? {} : typeof p.message === 'string' ? { message: p.message, isBase64: false } : { message: bytes(p.message)!.toString('base64'), isBase64: true };
      get(id)._channel[command](command.startsWith('send') ? message : command.startsWith('close') ? { code: p.code, reason: p.reason, wasClean: !!p.wasClean } : {}).catch(() => {});
    },

    // ---- dialogs, files, DevTools
    dialog: async (id, accept, text) => { await (accept ? get(id).accept(text) : get(id).dismiss()); },
    async download(id, command, to) { const d = get(id); if (command === 'saveAs') return void await d.saveAs(to); return (await d[command]()) ?? null; },
    newCDPSession(id) {
      const target = get(id), own = next++, isFrame = target.constructor.name === 'Frame';
      pending.set(own, (isFrame ? target._page : target).context().newCDPSession(target).then((s: any) => { s._channel.on('event', ({ method, params }: any) => emit('cdp', own, { method, params })); things.set(own, s); return s; }));
      pending.get(own)!.catch(() => {});
      return own;
    },
    cdp: async (id, method, params) => (await context(id)).send(method, plainOptions(params)),
    detachCDPSession: async id => { await (await context(id)).detach(); },
  };
  const describe = (r: any) => ({ url: r.url(), status: r.status(), statusText: r.statusText(), headers: headers(bodies.get(r.request())?.responseHeaders ?? r._initializer.headers), fromServiceWorker: r.fromServiceWorker(), timing: r.request().timing(), sizes: bodies.get(r.request())?.sizes ?? {}, serverAddr: undefined });
  for (const [name, run] of Object.entries(table)) N[name] = native(failing(run));
  N.traceCall = native((call: number) => { tracedCall = call; });
  const version: string = require(root + '/browsers.json').browsers.find((b: any) => b.name === 'chromium').browserVersion;
  N.browserVersion = version;
  N.userAgent = `Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/${version} Safari/537.36`;
  N.fontFolders = '/usr/share/fonts';
  return { close: async () => { if (browser) await (await browser).close(); } };
}
