/** `use.trace` of the runner: the steps of a test with the recordings of its contexts, in one trace.zip if the result asks for it. (See NOTICE.) */
import { openContexts } from '../client/context.ts';
import { describeSelector } from '../client/locators.ts';
import { framesOf } from '../client/stack.ts';
import * as path from '../node/path.ts';
import type { StepData, TestInfo } from '../test/info.ts';
import { preview, protocol } from './protocol.ts';
import { Recording } from './recording.ts';
import { save, tracingOf } from './tracing.ts';

const N = globalThis.__blinkrun;

const defaults = { screenshots: true, snapshots: true, sources: true, attachments: true, mode: 'off' };
const captures: Record<string, (retry: number) => boolean> = { on: () => true, 'retain-on-failure': () => true, 'on-first-retry': retry => retry === 1, 'on-all-retries': retry => retry > 0, 'retain-on-first-failure': retry => retry === 0 };

type Event = { time: number; begin?: any; data?: StepData; end?: any; attachment?: any; error?: any; chunk?: any; fd?: number };

export function traceOf(info: TestInfo, value: any): TestTrace | undefined {
  if (typeof value === 'function') throw new Error('"trace" option cannot be a function');
  const options = { ...defaults, ...(typeof value === 'string' ? { mode: value } : value) };
  if (options.mode === 'retry-with-trace') options.mode = 'on-first-retry';
  return captures[options.mode]?.(info.retry) ? new TestTrace(info, options) : undefined;
}

class TestTrace {
  _info: TestInfo;
  _options: typeof defaults;
  _events: Event[] = [];
  _recordings: Recording[] = [];
  /** The contexts that are recorded now. One that the test traces itself isn't. */
  _mine = new Map<any, Recording>();
  _wallTime = Date.now();
  _start = N.now();
  constructor(info: TestInfo, options: typeof defaults) { this._info = info; this._options = options; }

  // ---- while the test runs: references only
  begin(step: any, data: StepData) { if (step.group !== 'internal') this._events.push({ time: N.now(), begin: step, data }); }
  end(step: any) { if (step.group !== 'internal') this._events.push({ time: N.now(), end: step }); }
  attached(attachment: any, step: any) { if (step) (step.attachments ??= []).push(attachment); else this._events.push({ time: N.now(), attachment }); }
  failed(error: any) { this._events.push({ time: N.now(), error }); }
  output(fd: number, chunk: any) { this._events.push({ time: N.now(), fd, chunk }); }

  _abandoned() { return this._options.mode.startsWith('retain-on-') && this._info.status === this._info.expectedStatus; }
  follow(context: any) { const recording = tracingOf(context)._follow(this._options, this._title()); if (recording) this._mine.set(context, recording); }
  followAll() { for (const context of everyContext()) this.follow(context); }
  leave(context: any) {
    const recording = this._mine.get(context);
    if (!recording) return;
    this._mine.delete(context);
    tracingOf(context)._leave(recording);
    // What fails from here on has no say in what these pages did.
    this._recordings.push(recording);
  }
  leaveAll() { for (const context of [...this._mine.keys()]) this.leave(context); }
  _title() { const { file, line, titlePath, project } = this._info; return [`${path.relative(project.testDir, file)}:${line}`, ...titlePath.slice(1)].join(' › '); }

  // ---- when it has ended
  async finish() {
    this.leaveAll();
    try {
      if (this._abandoned()) return;
      const file = this._info.outputPath('trace.zip');
      await save(file, this._recordings, this._options.sources, (zip, sources) => zip.add('test.trace', this._lines(zip, sources)));
      this._info.attachments.push({ name: 'trace', path: file, contentType: 'application/zip' });
    } finally { for (const recording of this._recordings) isOpen(recording._owner) ? recording.free(true) : tracingOf(recording._owner)._forget(); }
  }
  _lines(zip: any, sources: Set<string> | undefined): string {
    const lines = [JSON.stringify({ version: 8, type: 'context-options', origin: 'testRunner', browserName: '', playwrightVersion: '1.58.2', options: {}, platform: N.process.platform, wallTime: this._wallTime, monotonicTime: this._start, sdkLanguage: 'javascript' })];
    let attached = 0;
    const add = (event: any) => lines.push(JSON.stringify(event));
    const place = ({ file, line, column, function: name }: any) => { sources?.add(file); return { file, line, column, function: name || undefined }; };
    const before = (time: number, callId: string, method: string, title: string, more: any) => add({ type: 'before', callId, stepId: callId, startTime: time, class: 'Test', method, title, params: {}, stack: [], ...more });
    const after = (time: number, callId: string, step: any, attachments: any[]) => {
      const list = this._options.attachments ? attachments.filter(a => a.name !== 'trace').map(a => this._attachment(zip, a)) : [], { error } = step ?? {};
      add({ type: 'after', callId, endTime: time, attachments: list.length ? list : undefined, annotations: step?.info.annotations, error: error && { name: '', message: error.message ?? String(error.value), stack: error.stack } });
    };
    for (const { time, begin, data, end, attachment, error, chunk, fd } of this._events) {
      if (begin) {
        const call = data!.call, first = call?.traced, params = call?.apiName === 'tracing.group' ? { name: first?.own.title } : first?.own?.params ?? (first ? protocol[first.name].describe(first.args, first.kind, call!)[2] : call?.params ?? data!.params);
        const title = begin.shortTitle || begin.title || (call ? call.title + (call.selector ? ' ' + describeSelector(call.selector) : '') : ''), site = (begin.boxedStack && begin.location) ?? data!.location ?? (data!.site && framesOf(data!.site)[0]);
        before(time, begin.id, begin.category, title, { parentId: begin.parent?.id, params: Object.fromEntries(Object.entries(params ?? {}).filter(([, value]) => value !== undefined).map(([key, value]) => [key, preview(value)])), stack: site ? [place(site)] : [], group: begin.group });
      } else if (end) after(time, end.id, end, end.attachments ?? []);
      else if (attachment) { const id = `attach@${++attached}`; before(time, id, 'test.attach', `Attach "${attachment.name}"`, {}); after(time, id, undefined, [attachment]); }
      else if (error) add({ type: 'error', message: messageOf(error), stack: framesOf({ stack: error.stack }).map(place) });
      else add({ type: fd === 1 ? 'stdout' : 'stderr', timestamp: time, ...(typeof chunk === 'string' ? { text: chunk } : { base64: N.text.decode(chunk, 'base64') }) });
    }
    return lines.join('\n');
  }
  _attachment(zip: any, { name, contentType, path: file, body }: any) {
    let content: Uint8Array | undefined = body;
    if (file) try { content = N.fs.readFile(file); } catch { return { name, contentType, path: file }; }
    if (!content) return { name, contentType };
    if (typeof content === 'string') content = N.text.encode(content, 'utf8');
    const sha1 = N.text.decode(N.crypto.hash('sha1', content), 'hex');
    zip.add(`resources/${sha1}`, content, /^(image\/(png|jpeg|webp)|video|application\/zip)/.test(contentType));
    return { name, contentType, sha1 };
  }
}
const messageOf = (error: any): string => [error.message || String(error.value), ...(error.cause ? [`[cause]: ${messageOf(error.cause)}`] : [])].join('\n');
const requestContexts = (): Set<any> => N.requireModule('blinkrun:client/fetch.ts').requestContexts;
const everyContext = (): any[] => [...openContexts, ...requestContexts()];
const isOpen = (context: any) => openContexts.has(context) || requestContexts().has(context);
export type { TestTrace };
