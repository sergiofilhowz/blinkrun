// WHATWG streams, enough for fetch bodies and the adapters of Node's streams.
import { Buffer } from './buffer.ts';
import { library } from './errors.ts';

class Reader {
  _stream: any;
  closed: Promise<void>;
  constructor(stream: any) { if (stream._reader) throw new TypeError('Invalid state: ReadableStream is locked'); this._stream = stream; stream._reader = this; this.closed = stream._closed; }
  read() { return this._stream._pull(); }
  releaseLock() { if (this._stream) this._stream._reader = null; this._stream = null; }
  cancel(reason?: any) { return this._stream.cancel(reason, true); }
}
export class ReadableStream {
  _queue: any[] = []; _state = 'readable'; _error: any; _reader: any = null; _waiting: any[] = []; _source: any; _pulling = false; _controller: any; _closed: Promise<void>; _settle: any; _started = false; _room: number; _sizeOf: any;
  constructor(source: any = {}, strategy: any = {}) {
    this._source = source;
    this._room = strategy.highWaterMark ?? 1;
    this._sizeOf = strategy.size ?? (() => 1);
    this._closed = new Promise((resolve, reject) => (this._settle = { resolve, reject }));
    this._closed.catch(() => {});
    const stream = this;
    this._controller = {
      enqueue(chunk: any) { if (stream._state !== 'readable' || stream._closing) throw new TypeError('Invalid state: Controller is already closed'); const next = stream._waiting.shift(); if (next) next.resolve({ value: chunk, done: false }); else stream._queue.push(chunk); },
      close() { stream._closing = true; if (!stream._queue.length) stream._finish(); },
      error(error: any) { stream._state = 'errored'; stream._error = error; stream._queue = []; for (const w of stream._waiting.splice(0)) w.reject(error); stream._settle.reject(error); },
      get desiredSize() { return stream._state === 'errored' ? null : stream._state === 'closed' ? 0 : stream._room - stream._queue.reduce((n, c) => n + stream._sizeOf(c), 0); },
      get byobRequest() { return null; },
    };
    Promise.resolve(source.start?.(this._controller)).then(() => { this._started = true; this._fill(); }, error => this._controller.error(error));
  }
  _closing = false;
  _finish() { this._state = 'closed'; for (const w of this._waiting.splice(0)) w.resolve({ value: undefined, done: true }); this._settle.resolve(); }
  _fill() {
    if (!this._started || this._pulling || this._state !== 'readable' || this._closing || !this._source.pull || (!this._waiting.length && this._controller.desiredSize <= 0)) return;
    this._pulling = true;
    Promise.resolve().then(() => this._source.pull(this._controller)).then(() => { this._pulling = false; if (this._waiting.length || this._controller.desiredSize > 0) this._fill(); }, error => { this._pulling = false; this._controller.error(error); });
  }
  _pull(): Promise<any> {
    if (this._queue.length) { const value = this._queue.shift(); if (this._closing && !this._queue.length) this._finish(); else this._fill(); return Promise.resolve({ value, done: false }); }
    if (this._state === 'errored') return Promise.reject(this._error);
    if (this._state === 'closed') return Promise.resolve({ value: undefined, done: true });
    return new Promise((resolve, reject) => { this._waiting.push({ resolve, reject }); this._fill(); });
  }
  get locked() { return !!this._reader; }
  getReader(_options?: any): any { return new Reader(this); }
  async cancel(reason?: any, own = false) { if (this.locked && !own) throw new TypeError('Invalid state: ReadableStream is locked'); if (this._state === 'readable') { this._queue = []; this._finish(); await this._source.cancel?.(reason); } }
  tee(): [ReadableStream, ReadableStream] {
    const reader = this.getReader(), branches: any[] = [];
    const pull = async () => { const { value, done } = await reader.read(); for (const c of branches) done ? c.close() : c.enqueue(value); };
    const make = () => new ReadableStream({ start: (c: any) => void branches.push(c), pull }, { highWaterMark: 0 });
    return [make(), make()];
  }
  async pipeTo(to: any, options: any = {}) { const reader = this.getReader(), writer = to.getWriter(); try { for (;;) { const { value, done } = await reader.read(); if (done) break; await writer.write(value); } if (!options.preventClose) await writer.close(); } catch (error) { if (!options.preventAbort) await writer.abort(error); throw error; } }
  pipeThrough(pair: any, options?: any) { this.pipeTo(pair.writable, options).catch(() => {}); return pair.readable; }
  async *values(options?: any): any { const reader = this.getReader(); try { for (;;) { const { value, done } = await reader.read(); if (done) return; yield value; } } finally { if (!options?.preventCancel) await reader.cancel(); reader.releaseLock(); } }
  [Symbol.asyncIterator]() { return this.values(); }
  static from(source: any) { const iterator = source[Symbol.asyncIterator]?.() ?? source[Symbol.iterator](); return new ReadableStream({ async pull(c: any) { const { value, done } = await iterator.next(); done ? c.close() : c.enqueue(value); }, cancel: () => iterator.return?.() }, { highWaterMark: 0 }); }
}
export class WritableStream {
  _sink: any; _last: Promise<any>; _locked = false; _error: any; _controller: any; _closed: Promise<void>; _settle: any;
  constructor(sink: any = {}, _strategy?: any) { this._sink = sink; this._closed = new Promise((resolve, reject) => (this._settle = { resolve, reject })); this._closed.catch(() => {}); this._controller = { error: (e: any) => { this._error = e; }, signal: new (globalThis as any).AbortController().signal }; this._last = Promise.resolve(sink.start?.(this._controller)); }
  get locked() { return this._locked; }
  _do(run: any) { const next = this._last.then(() => { if (this._error) throw this._error; return run(); }); this._last = next.catch(error => { this._error ??= error; this._settle.reject(error); }); return next; }
  getWriter(): any { if (this._locked) throw new TypeError('Invalid state: WritableStream is locked'); this._locked = true; return { write: (chunk: any) => this._do(() => this._sink.write?.(chunk, this._controller)), close: () => this.close(), abort: (r: any) => this.abort(r), releaseLock: () => { this._locked = false; }, get ready() { return Promise.resolve(); }, closed: this._closed, desiredSize: 1 }; }
  close() { return this._do(async () => { await this._sink.close?.(); this._settle.resolve(); }); }
  async abort(reason?: any) { this._error ??= reason ?? new Error('aborted'); await this._sink.abort?.(reason); }
}
export class TransformStream {
  readable: ReadableStream; writable: WritableStream;
  constructor(transformer: any = {}) {
    let controller: any;
    this.readable = new ReadableStream({ start(c: any) { controller = c; } });
    const own = { enqueue: (chunk: any) => controller.enqueue(chunk), error: (e: any) => controller.error(e), terminate: () => controller.close(), get desiredSize() { return controller.desiredSize; } };
    this.writable = new WritableStream({ start: () => transformer.start?.(own), write: (chunk: any) => (transformer.transform ? transformer.transform(chunk, own) : own.enqueue(chunk)), async close() { await transformer.flush?.(own); controller.close(); }, abort: (e: any) => controller.error(e) });
  }
}
const whole = (codec: string) => class extends TransformStream { constructor(format?: string) { const parts: any[] = []; super({ transform(chunk: any) { parts.push(Buffer.from(chunk)); }, flush(c: any) { c.enqueue(new Uint8Array(library('node/zlib.ts').default[codecName(codec, format) + 'Sync'](Buffer.concat(parts)))); } }); } };
const codecName = (kind: string, format: any) => (({ gzip: ['gzip', 'gunzip'], deflate: ['deflate', 'inflate'], 'deflate-raw': ['deflateRaw', 'inflateRaw'] }) as any)[format][kind === 'in' ? 0 : 1];
export const CompressionStream = whole('in'), DecompressionStream = whole('out');
export class TextEncoderStream extends TransformStream { constructor() { super({ transform: (text: any, c: any) => c.enqueue(globalThis.__blinkrun.text.encode(text, 'utf8')) }); } }
export class TextDecoderStream extends TransformStream { constructor(label = 'utf-8', options?: any) { const decoder = new (globalThis as any).TextDecoder(label, options); super({ transform(chunk: any, c: any) { const text = decoder.decode(chunk, { stream: true }); if (text) c.enqueue(text); }, flush(c: any) { const text = decoder.decode(); if (text) c.enqueue(text); } }); } }
export class CountQueuingStrategy { highWaterMark: number; constructor(o: any) { this.highWaterMark = o.highWaterMark; } size() { return 1; } }
export class ByteLengthQueuingStrategy { highWaterMark: number; constructor(o: any) { this.highWaterMark = o.highWaterMark; } size(chunk: any) { return chunk.byteLength; } }

export const streamOf = (data: any) => new ReadableStream({ start(c: any) { if (data.length) c.enqueue(new Uint8Array(data)); c.close(); } });
export function fromNode(stream: any) { const iterator = stream[Symbol.asyncIterator](); return new ReadableStream({ async pull(c: any) { const { value, done } = await iterator.next(); done ? c.close() : c.enqueue(typeof value === 'string' ? value : new Uint8Array(value)); }, cancel: () => iterator.return() }, { highWaterMark: 0 }); }
export default { ReadableStream, WritableStream, TransformStream, CompressionStream, DecompressionStream, TextEncoderStream, TextDecoderStream, CountQueuingStrategy, ByteLengthQueuingStrategy };
