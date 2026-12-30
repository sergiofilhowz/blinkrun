/** The trace of one context: what the library calls, with what the native half keeps of it. Until it is written it is only references. (See NOTICE.) */
import { currentCall, instrumentation } from '../client/api.ts';
import type { Call } from '../client/api.ts';
import { objects } from '../client/emitter.ts';
import { framesOf } from '../client/stack.ts';
import { testId } from '../client/strings.ts';
import { stepZone } from '../test/globals.ts';
import { directEntry, pageEntry } from './network.ts';
import { protocol, preview } from './protocol.ts';
import type { Traced } from './protocol.ts';
import type { Zip } from './zip.ts';
import type { Point, TraceEvent, TraceSnapshot } from '../native.d.ts';

const N = globalThis.__blinkrun;

export interface Kept {
  id: number;
  name: string; args: any[]; kind: string;
  /** Not a function of the boundary: a wait, a group, a pause. */
  own?: { type: string; method: string; params: any; title?: string; point?: Point };
  call?: Call; stepId?: string; group?: number; page: any;
  start: number; end?: number;
  value?: any; error?: any;
  log?: { time: number; message: string }[];
}
type Made = { at: number; order: number; line: string };

let lastCall = 0;
/** What is recorded now: contexts of pages, and those of `request`. */
const recordings = new Map<any, Recording>();
/** Things without an object in `objects`: handles, routes, dialogs, DevTools sessions, request contexts. */
const owners = new Map<number, { owner: any; kind: string }>();
/** The step of an expect, which is no call of its own. */
const expecting = () => { const step: any = stepZone.getStore(); return step?.category === 'expect' ? step.id : undefined; };

const pageOf = (owner: any) => (owner?._mainFrame ? owner : owner?._page ?? null);
const contextOf = (owner: any) => pageOf(owner)?._context ?? owner?._context ?? owner;
const kindOf = (object: any) => (object._mainFrame ? 'page' : object._states ? 'frame' : object._pages ? 'context' : object._url === undefined || object._context ? 'worker' : 'socket');
const typeOf: Record<string, string> = { page: 'Page', frame: 'Frame', context: 'BrowserContext', worker: 'Worker', socket: 'WebSocket' };
function learn(value: any, owner: any) {
  if (Array.isArray(value)) for (const item of value) learn(Array.isArray(item) ? item[1] : item, owner);
  else if (value?.handle && value.preview !== undefined) owners.set(value.handle, { owner, kind: value.element ? 'handle' : 'jshandle' });
}
const isInternal = (call: Call, name: string) => call.group === 'internal' && !name.startsWith('expect');

function wrapped(name: string, original: (...args: any[]) => any, traced: Traced) {
  return (...args: any[]) => {
    const call = currentCall();
    if (!recordings.size || !call || isInternal(call, name)) return original(...args);
    const target = (name === 'evaluate' && args[4].handle) || args[0], object = objects.get(target), known = object ? { owner: object, kind: kindOf(object) } : name === 'responseBody' ? { owner: objects.get(N.requestInfo(target).page!), kind: 'response' } : owners.get(target);
    const recording = known?.owner && recordings.get(contextOf(known.owner));
    if (!recording) return original(...args);
    const { owner, kind } = known, kept = recording._begin({ name, args: traced.keep ? traced.keep(args, owner) : args, kind, page: pageOf(owner), call });
    const done = (value: any) => { kept.end = N.now(); kept.value = traced.keepResult ? traced.keepResult(value) : value; if (typeof value === 'object') learn(value, owner); };
    const failed = (error: any) => { kept.end = N.now(); kept.error = error; };
    if (traced.sync) {
      try { const value = original(...args); if (name === 'newCDPSession') owners.set(value, { owner, kind: 'session' }); done(value); return value; } catch (error) { failed(error); throw error; }
    }
    N.traceCall(kept.id, typeof traced.snapshots === 'function' ? traced.snapshots(args, kind, call) : !!traced.snapshots);
    const promise = original(...args);
    promise.then(done, failed);
    return promise;
  };
}
/** From the first trace on the functions of the boundary are replaced. A run without traces never gets here. */
let installed = false;
function install() {
  if (installed) return;
  installed = true;
  for (const name of Object.keys(protocol)) if ((N as any)[name]) (N as any)[name] = wrapped(name, (N as any)[name].bind(N), protocol[name]);
  instrumentation.onEvent = (name, target, data) => {
    if (!recordings.size) return;
    const owner = objects.get(target) ?? objects.get(data?.context);
    if (name === 'route') owners.set(data.route, { owner, kind: 'route' });
    else if (name === 'dialog') owners.set(data.dialog, { owner, kind: 'dialog' });
    else if (name === 'console') learn(data.args, owner);
    else if (name === 'filechooser') learn(data.element, owner);
    else if (name === 'binding') learn(data.handle, owner);
  };
  instrumentation.onWait = (owner, method, params, log) => {
    const call = currentCall(), recording = call && recordings.get(contextOf(owner));
    if (!recording || isInternal(call, '')) return;
    const page = pageOf(owner), kept = recording._begin({ name: '', args: [], kind: '', page, call, own: { type: typeOf[kindOf(owner)], method, params, title: params.info?.event === '' ? call.title : undefined } });
    kept.log = log;
    if (page) N.traceSnapshot(page._id, kept.id, 'before');
    return (error?: any) => { kept.end = N.now(); kept.error = error; if (page) N.traceSnapshot(page._id, kept.id, 'after'); };
  };
}

const callId = (id: number) => `call@${id}`;
const text = (value: any) => JSON.stringify(value, function (this: any, key, item) { return ArrayBuffer.isView(this[key]) ? '<Buffer>' : typeof item === 'bigint' ? String(item) : item; });

export class Recording {
  _owner: any;
  title: string | undefined;
  _native = 0;
  _calls: Kept[] = [];
  _groups: Kept[] = [];
  _wallTime = Date.now();
  _start = N.now();
  /** Those before it of the same context: its pages may be made of what they loaded. */
  _earlier: number[];
  constructor(owner: any, options: { snapshots?: boolean; screenshots?: boolean }, title: string | undefined, earlier: number[]) {
    install();
    this._owner = owner;
    this.title = title;
    this._earlier = earlier;
    if (owner._pages) this._native = N.startTrace(owner._id, { snapshots: !!options.snapshots, screenshots: !!options.screenshots });
    else owners.set(owner._id, { owner, kind: 'request' });
    recordings.set(owner, this);
  }
  _begin(given: Omit<Kept, 'id' | 'start'>): Kept {
    const { call } = given, kept: Kept = { ...given, id: ++lastCall, start: N.now(), group: this._groups.at(-1)?.id, stepId: call && (call.step?.id ?? expecting()) };
    if (call && call.traced === undefined) call.traced = kept;
    this._calls.push(kept);
    return kept;
  }
  group(title: string, location: any, call: Call | undefined) {
    const kept = this._begin({ name: '', args: [], kind: '', page: null, call: location ? { ...call!, site: { stack: '', frames: [{ line: 0, column: 0, ...location }] } } : call, own: { type: 'Tracing', method: 'tracingGroup', params: {}, title } });
    this._groups.push(kept);
  }
  groupEnd() { const kept = this._groups.pop(); if (kept) kept.end = N.now(); }
  /** Nothing is added any more. */
  stop() {
    while (this._groups.length) this.groupEnd();
    if (recordings.get(this._owner) === this) recordings.delete(this._owner);
    if (!recordings.size) owners.clear();
    if (this._native) N.stopTrace(this._native);
  }
  /** Of a context that goes on only the requests stay, for the next recording. */
  free(goesOn = false) {
    if (this._native) N.freeTrace(this._native, goesOn);
    if (!goesOn) this._native = 0;
    this._calls = [];
  }

  /** Adds itself to a zip; `prefix` keeps the contexts of one test apart. */
  async write(zip: Zip, prefix: string, sources: Set<string> | undefined) {
    const native: TraceEvent[] = this._native ? await N.readTrace(this._native) : [], made: Made[] = [];
    const add = (at: number, event: any, order = 0) => made.push({ at, order, line: text(event) });
    const keep = (content: Uint8Array, extension: string) => { const name = `${N.text.decode(N.crypto.hash('sha1', content), 'hex')}.${extension}`; zip.add(`resources/${name}`, content); return name; };

    const shown = new Map<string, number>(), points = new Map<number, Point | undefined>(), mouse = new Map<any, Point>(), logged = new Set<number>();
    for (const event of native) {
      if (event.type === 'snapshot') { const name = `${event.name}@${event.call}`; if (!shown.has(name)) shown.set(name, event.time); } else if (event.type === 'input' && event.point) points.set(event.call, event.point);
      else if (event.type === 'log') logged.add(event.call);
    }
    const snapshotName = (name: string, id: number) => (shown.has(`${name}@${id}`) ? `${name}@${callId(id)}` : undefined);
    const files = new Map<string, number>(), stacks: any[] = [];
    for (const kept of this._calls) {
      const { id, call, own, start, end, page, error } = kept, traced = protocol[kept.name], [type, method, params, titled] = own ? [own.type, own.method, own.params] : traced.describe(kept.args, kept.kind, call!);
      const isGroup = type === 'Tracing', frames = call ? framesOf(call.site) : [];
      add(start, {
        type: 'before', callId: callId(id), startTime: start, title: own?.title ?? (titled ? call?.title : undefined), class: type, method, params: params ?? {}, stepId: kept.stepId, pageId: page ? `page@${page._id}` : undefined,
        parentId: kept.group && callId(kept.group), beforeSnapshot: snapshotName('before', id), stack: isGroup ? frames.slice(0, 1).map(({ file, line, column }) => ({ file, line, column })) : undefined,
      });
      if (frames.length) {
        if (!isGroup) stacks.push([id, frames.map(f => { let at = files.get(f.file); if (at === undefined) files.set(f.file, (at = files.size)); return [at, f.line, f.column, f.function ?? '']; })]);
        for (const { file } of frames) sources?.add(file);
      }
      if (kept.name === 'expect' && kept.args[3].timeout) add(start, { type: 'log', callId: callId(id), time: start, message: `${call?.title} with timeout ${kept.args[3].timeout}ms` });
      if (kept.name === 'request' && kept.value && !logged.has(id)) for (const message of kept.value.log ?? []) add(end!, { type: 'log', callId: callId(id), time: end, message });
      for (const { time, message } of kept.log ?? []) add(time, { type: 'log', callId: callId(id), time, message });
      if (end === undefined) continue;
      let result = error || own ? undefined : traced.result?.(kept.value, kept.args, kept.kind);
      let failure = error && { message: error.message, stack: error.stack ? `${error.name}: ${error.message}\n${error.stack}` : `${error.name}: ${error.message}`, name: error.name };
      if (kept.name === 'expect' && !error && result.matches === kept.args[3].isNot) failure = { name: 'Expect', message: 'Expect failed' };
      const { x, y } = kept.args[2] ?? {}, isMouse = kept.name === 'mouse' && kept.args[1] !== 'wheel';
      const point = points.get(id) ?? ((isMouse && x !== undefined) || kept.name === 'touch' ? { x, y } : isMouse ? mouse.get(page) ?? { x: 0, y: 0 } : undefined), last = shown.get(`after@${id}`);
      if (point && kept.name !== 'touch') mouse.set(page, point);
      const endTime = last === undefined ? end : Math.min(end, last);
      add(endTime, { type: 'after', callId: callId(id), endTime, error: failure, result, point, afterSnapshot: snapshotName('after', id) }, -1);
    }

    const requests = new Set<number>();
    for (const event of native) {
      const { time } = event, page = 'page' in event ? `page@${event.page}` : undefined;
      const tell = (method: string, params: any) => add(time, { type: 'event', time, class: 'BrowserContext', method, params });
      switch (event.type) {
        case 'request': requests.add(event.request); break;
        case 'log': add(time, { type: 'log', callId: callId(event.call), time, message: event.message }); break;
        case 'input': add(time, { type: 'input', callId: callId(event.call), point: event.point, inputSnapshot: snapshotName('input', event.call) }); break;
        case 'snapshot': made.push({ at: time, order: 0, line: this._snapshot(event, time, keep) }); break;
        case 'console': add(time, { type: 'console', messageType: event.messageType, text: event.text, args: event.args, location: event.location, time, pageId: page }); break;
        case 'pageerror': {
          const { name, message, stack, value } = event.error, isError = !('value' in event.error);
          add(time, { type: 'event', time, class: 'BrowserContext', method: 'pageError', params: { error: isError ? { error: { message, stack, name } } : { value: { s: preview(value) } } }, pageId: page });
          break;
        }
        case 'dialog': tell('dialog', { pageId: page, type: event.dialogType, message: event.message, defaultValue: event.defaultValue }); break;
        case 'download': tell('download', { pageId: page, url: event.url, suggestedFilename: event.suggestedFilename }); break;
        case 'page': tell('page', { pageId: page, openerPageId: event.opener ? `page@${event.opener}` : undefined }); break;
        case 'pageclose': tell('pageClosed', { pageId: page }); break;
        case 'picture': {
          const sha1 = `${page}-${Math.round(event.wallTime)}.jpeg`;
          zip.add(`resources/${sha1}`, await N.tracePicture(event.picture), true);
          add(time, { type: 'screencast-frame', pageId: page, sha1, width: event.width, height: event.height, timestamp: time, frameSwapWallTime: event.wallTime });
        }
      }
    }
    made.sort((a, b) => a.at - b.at || a.order - b.order);
    zip.add(`${prefix}trace.trace`, [text(this._head()), ...made.map(({ line }) => line), ''].join('\n'));

    for (const earlier of this._earlier) for (const event of await N.readTrace(earlier)) if (event.type === 'request') requests.add(event.request);
    zip.add(`${prefix}trace.network`, await this._network(requests, keep));
    zip.add(`${prefix}trace.stacks`, text({ files: [...files.keys()], stacks }));
  }
  _head() {
    const { _options = {}, _browser, _pages, _id } = this._owner, { storageState, recordVideo, videosPath, ...options } = _options;
    return {
      version: 8, type: 'context-options', origin: 'library', browserName: _browser?._type.name() ?? '', playwrightVersion: '1.58.2', options: _pages ? { noDefaultViewport: options.viewport === null, ...options, acceptDownloads: options.acceptDownloads === false ? 'deny' : 'accept' } : {},
      platform: N.process.platform, wallTime: this._wallTime, monotonicTime: this._start, sdkLanguage: 'javascript', testIdAttributeName: _pages && testId.attribute, contextId: `${_pages ? 'browser-context' : 'request-context'}@${_id}`, title: this.title,
    };
  }
  _snapshot({ call, name, page, frame, isMainFrame, url, doctype, viewport, wallTime, collectionTime, html, overrides }: TraceSnapshot, time: number, keep: (content: Uint8Array, extension: string) => string): string {
    const resourceOverrides = JSON.parse(overrides).map(({ url, content }: any) => ({ url, ...(typeof content === 'number' ? { ref: content } : { sha1: keep(N.text.encode(content, 'utf8'), 'css') }) }));
    const rest = text({ callId: callId(call), snapshotName: `${name}@${callId(call)}`, pageId: `page@${page}`, frameId: `frame@${frame}`, frameUrl: url, doctype, viewport, timestamp: time, wallTime, collectionTime, resourceOverrides, isMainFrame });
    // The tree is JSON already.
    return `{"type":"frame-snapshot","snapshot":{"html":${html},${rest.slice(1)}}`;
  }
  async _network(requests: Set<number>, keep: (content: Uint8Array, extension: string) => string): Promise<string> {
    const infos = [...requests].map(id => N.requestInfo(id)), next = new Map(infos.map(info => [info.redirectedFrom, info.url])), entries: any[] = [];
    for (const info of infos) if (!info.url.startsWith('data:')) entries.push(await pageEntry(info, N.responseInfo(info.request), next.get(info.request), keep));
    for (const { name, args, value, start } of this._calls) if (name === 'request' && value) entries.push(directEntry(args[1], value, start, keep));
    return entries.sort((a, b) => a._monotonicTime - b._monotonicTime).map(snapshot => text({ type: 'resource-snapshot', snapshot }) + '\n').join('');
  }
}

export function addSources(zip: Zip, sources: Set<string>) {
  for (const file of sources) {
    try { zip.add(`resources/src@${N.text.decode(N.crypto.hash('sha1', N.text.encode(file, 'utf8')), 'hex')}.txt`, N.fs.readFile(file)); } catch {}
  }
}
