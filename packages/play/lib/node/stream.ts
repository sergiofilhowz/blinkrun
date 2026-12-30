// Node's streams: the states and events that packages rely on, without the readable-stream corner cases of old versions.
// Constructors are functions: packages do `Readable.call(this, options)`.

import { Buffer } from './buffer.ts';
import { argumentError, codeError, library } from './errors.ts';
import { EventEmitter } from './events.ts';
import { StringDecoder } from './string_decoder.ts';
import { nextTick } from './timers.ts';

export function Stream(this: any, options?: any) { (EventEmitter as any).call(this, options); }
const inherit = (type: any, parent: any, methods: any) => {
  Object.setPrototypeOf(type.prototype, parent.prototype);
  Object.setPrototypeOf(type, parent);
  Object.defineProperties(type.prototype, Object.getOwnPropertyDescriptors(methods));
};
inherit(Stream, EventEmitter, {
  /** The old way, for streams that only emit `data` and `end`. */
  pipe(this: any, to: any, options?: any) {
    this.on('data', (chunk: any) => { if (to.writable && to.write(chunk) === false) this.pause?.(); });
    to.on('drain', () => { if (this.readable) this.resume?.(); });
    if (options?.end !== false) { this.on('end', () => to.end()); this.on('close', () => to.destroy?.()); }
    to.emit('pipe', this);
    return to;
  },
});

// ---- both sides
const shared = {
  destroy(this: any, error?: any, callback?: any) {
    if (this.destroyed) { callback?.(); return this; }
    this.destroyed = true;
    if (error) this.errored = error;
    if (this._atEnd && (this._atEnd.length || this._waiting.length)) nextTick(giveUp, this);
    const done = (failure: any) => {
      failure ??= error;
      if (failure) this.errored ??= failure;
      callback?.(failure ?? null);
      nextTick(() => {
        if (failure && !this._errorTold) { this._errorTold = true; this.emit('error', failure); }
        this.closed = true;
        if (this._emitClose !== false) this.emit('close');
      });
    };
    try { this._destroy(error ?? null, done); } catch (failure) { done(failure); }
    return this;
  },
  _destroy(this: any, error: any, callback: any) { callback(error); },
};
function start(stream: any, options: any) {
  stream.destroyed = false;
  stream.closed = false;
  stream.errored = null;
  stream._emitClose = options?.emitClose !== false;
  stream._autoDestroy = options?.autoDestroy !== false;
  for (const name of ['read', 'write', 'writev', 'final', 'destroy', 'transform', 'flush']) if (typeof options?.[name] === 'function') stream['_' + name] = options[name];
  options?.signal?.addEventListener('abort', () => stream.destroy(abortError(options.signal)), { once: true });
  const construct = options?.construct ?? stream._construct;
  if (construct) {
    stream._constructing = true;
    nextTick(() => construct.call(stream, (error: any) => { stream._constructing = false; if (error) return stream.destroy(error); stream._writing === undefined || flushWrites(stream); if (stream._flowing !== undefined) more(stream); }));
  }
}
const abortError = (signal?: any) => Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR', cause: signal?.reason });

// ---- Readable
export function Readable(this: any, options?: any) {
  if (!(this instanceof (Readable as any))) return new (Readable as any)(options);
  (Stream as any).call(this, options);
  startReadable(this, options);
  start(this, options);
}
function startReadable(stream: any, options: any) {
  stream.readable = true;
  stream._queue = [];
  stream._length = 0;
  stream._ended = false;
  stream._endTold = false;
  stream._reading = false;
  stream._flowing = null;
  stream._pipes = [];
  stream.readableObjectMode = !!(options?.objectMode || options?.readableObjectMode);
  stream.readableHighWaterMark = options?.readableHighWaterMark ?? options?.highWaterMark ?? (stream.readableObjectMode ? 16 : 65536);
  stream._decoder = null;
  stream.readableEncoding = null;
  if (options?.encoding) stream.setEncoding(options.encoding);
}
function more(stream: any, always = false) {
  if (stream._reading || stream._ended || stream.destroyed || stream._constructing || (!always && stream._length >= stream.readableHighWaterMark)) return;
  stream._reading = true;
  try { stream._read(stream.readableHighWaterMark); } catch (error) { stream.destroy(error); }
}
function schedule(stream: any) {
  if (stream._scheduled) return;
  stream._scheduled = true;
  nextTick(() => { stream._scheduled = false; flow(stream); });
}
function flow(stream: any) {
  if (stream.destroyed && !stream._queue.length) return;
  while (stream._flowing && stream._queue.length && !stream.destroyed) {
    const chunk = stream._queue.shift();
    stream._length -= stream.readableObjectMode ? 1 : chunk.length;
    stream.emit('data', chunk);
  }
  if (stream._ended && !stream._queue.length) return finishReading(stream);
  if (!stream._flowing && stream._wantsReadable && (stream._queue.length || stream._ended)) stream.emit('readable');
  more(stream);
}
function finishReading(stream: any) {
  if (stream._endTold || stream.destroyed) return;
  if (stream._flowing === null && !stream._wantsReadable && !stream._readCalled) return;
  if (stream._wantsReadable && !stream._readCalled) { stream._readCalled = true; stream.emit('readable'); }
  stream._endTold = true;
  stream.readable = false;
  nextTick(() => {
    stream.readableEnded = true;
    stream.emit('end');
    if (stream._autoDestroy && (stream._writing === undefined || stream._finished)) stream.destroy();
    else if (stream.allowHalfOpen === false && stream._writing !== undefined) stream.end();
  });
}
const readableMethods = {
  _read(this: any) { throw codeError(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The _read() method is not implemented'); },
  push(this: any, chunk: any, encoding?: any) {
    this._reading = false;
    if (chunk === null) {
      if (this._decoder) { const rest = this._decoder.end(); if (rest) { this._queue.push(rest); this._length += rest.length; } }
      this._ended = true;
      schedule(this);
      return false;
    }
    if (this._ended) { this.destroy(codeError(Error, 'ERR_STREAM_PUSH_AFTER_EOF', 'stream.push() after EOF')); return false; }
    if (!this.readableObjectMode) {
      if (typeof chunk === 'string') { if (!this._decoder || encoding) chunk = Buffer.from(chunk, encoding); }
      else if (!(chunk instanceof Uint8Array)) { this.destroy(argumentError('chunk', 'of type string or an instance of Buffer, TypedArray, or DataView', chunk)); return false; }
      else if (!Buffer.isBuffer(chunk)) chunk = Buffer.from(chunk.buffer, chunk.byteOffset, chunk.byteLength);
      if (this._decoder && typeof chunk !== 'string') chunk = this._decoder.write(chunk);
      if (chunk.length === 0) { schedule(this); return this._length < this.readableHighWaterMark; }
    }
    this._queue.push(chunk);
    this._length += this.readableObjectMode ? 1 : chunk.length;
    schedule(this);
    return this._length < this.readableHighWaterMark;
  },
  unshift(this: any, chunk: any, encoding?: any) {
    if (chunk === null) return this.push(null);
    if (typeof chunk === 'string' && !this.readableObjectMode && !this._decoder) chunk = Buffer.from(chunk, encoding);
    this._queue.unshift(chunk);
    this._length += this.readableObjectMode ? 1 : chunk.length;
    schedule(this);
    return this._length < this.readableHighWaterMark;
  },
  read(this: any, n?: number) {
    this._readCalled = true;
    if (n === 0) { more(this); return null; }
    if (!this._queue.length) { if (this._ended) finishReading(this); else more(this); return null; }
    let chunk: any;
    if (this.readableObjectMode) { chunk = this._queue.shift(); this._length--; }
    else {
      if (n !== undefined && n > this._length && !this._ended) { more(this, true); return null; }
      const all = this._decoder ? this._queue.join('') : this._queue.length === 1 ? this._queue[0] : Buffer.concat(this._queue);
      chunk = n === undefined || n >= all.length ? all : all.slice(0, n);
      const rest = all.slice(chunk.length);
      this._queue = rest.length ? [rest] : [];
      this._length = rest.length;
    }
    this.emit('data', chunk);
    if (this._ended && !this._queue.length) finishReading(this); else more(this);
    return chunk;
  },
  on(this: any, type: string, listener: any) {
    EventEmitter.prototype.on.call(this, type, listener);
    if (type === 'data' && this._flowing !== false) this.resume();
    if (type === 'readable') { this._wantsReadable = true; this._flowing = false; schedule(this); }
    return this;
  },
  addListener(this: any, type: string, listener: any) { return this.on(type, listener); },
  resume(this: any) { if (!this._flowing) { this._flowing = true; nextTick(() => this.emit('resume')); schedule(this); } return this; },
  pause(this: any) { if (this._flowing !== false) { this._flowing = false; this.emit('pause'); } return this; },
  isPaused(this: any) { return this._flowing === false; },
  setEncoding(this: any, encoding: string) {
    this._decoder = new (StringDecoder as any)(encoding);
    this.readableEncoding = this._decoder.encoding;
    const text = this._queue.map((chunk: any) => this._decoder.write(chunk)).join('');
    this._queue = text ? [text] : [];
    this._length = text.length;
    return this;
  },
  pipe(this: any, to: any, options?: any) {
    const pipe: any = {
      to,
      data: (chunk: any) => { if (to.write(chunk) === false) { this.pause(); pipe.waiting = true; } },
      drain: () => { if (pipe.waiting) { pipe.waiting = false; if (this._pipes.every((p: any) => !p.waiting)) { this._flowing = true; flow(this); } } },
      end: () => { if (options?.end !== false && to !== library('node/process.ts').default.stdout && to !== library('node/process.ts').default.stderr) to.end(); },
      close: () => this.unpipe(to),
    };
    this._pipes.push(pipe);
    this.on('data', pipe.data);
    if (this._endTold) nextTick(pipe.end); else this.once('end', pipe.end);
    to.on('drain', pipe.drain);
    to.once('close', pipe.close);
    to.once('finish', pipe.close);
    to.emit('pipe', this);
    if (this._flowing !== true) this.resume();
    return to;
  },
  unpipe(this: any, to?: any) {
    for (const pipe of this._pipes.filter((p: any) => !to || p.to === to)) {
      this._pipes = this._pipes.filter((p: any) => p !== pipe);
      this.removeListener('data', pipe.data);
      this.removeListener('end', pipe.end);
      pipe.to.removeListener('drain', pipe.drain);
      pipe.to.removeListener('close', pipe.close);
      pipe.to.removeListener('finish', pipe.close);
      pipe.to.emit('unpipe', this, {});
    }
    if (!this._pipes.length && !this.listenerCount('data')) this.pause();
    return this;
  },
  wrap(this: any, old: any) { old.on('data', (chunk: any) => { if (!this.push(chunk)) old.pause?.(); }); old.on('end', () => this.push(null)); old.on('error', (e: any) => this.destroy(e)); this._read = () => old.resume?.(); return this; },
  get readableLength(): number { return (this as any)._length; },
  get readableFlowing(): any { return (this as any)._flowing; },
  get readableAborted(): boolean { return (this as any).destroyed && !(this as any)._endTold; },
  get readableDidRead(): boolean { return (this as any)._readCalled === true || (this as any)._flowing === true; },
  async *[Symbol.asyncIterator](this: any): any { yield* this.iterator(); },
  async *iterator(this: any, options?: any): any {
    let wake: any = null, failure: any;
    const ring = () => { wake?.(); wake = null; };
    const cleanup = finished(this, { writable: false }, (error: any) => { failure = error ?? null; ring(); });
    this.on('readable', ring);
    try {
      for (;;) {
        const chunk = this.destroyed ? null : this.read();
        if (chunk !== null) yield chunk;
        else if (failure) throw failure;
        else if (failure === null) return;
        else await new Promise<void>(resolve => (wake = resolve));
      }
    } finally {
      cleanup();
      if (options?.destroyOnReturn !== false) this.destroy();
    }
  },
  async toArray(this: any) { const out = []; for await (const chunk of this) out.push(chunk); return out; },
  map(this: any, callback: any) { const source = this; return (Readable as any).from((async function* () { for await (const chunk of source) yield await callback(chunk); })()); },
  filter(this: any, callback: any) { const source = this; return (Readable as any).from((async function* () { for await (const chunk of source) if (await callback(chunk)) yield chunk; })()); },
  async forEach(this: any, callback: any) { for await (const chunk of this) await callback(chunk); },
};
inherit(Readable, Stream, { ...shared });
Object.defineProperties(Readable.prototype, Object.getOwnPropertyDescriptors(readableMethods));
Object.assign(Readable, {
  from(source: any, options?: any) {
    if (typeof source === 'string' || source instanceof Uint8Array) return new (Readable as any)({ objectMode: true, ...options, read(this: any) { this.push(source); this.push(null); } });
    const iterator = source[Symbol.asyncIterator]?.() ?? source[Symbol.iterator]();
    let busy = false;
    return new (Readable as any)({
      objectMode: true, highWaterMark: 1, ...options,
      async read(this: any) {
        if (busy) return;
        busy = true;
        try {
          for (;;) {
            const { value, done } = await iterator.next();
            if (done) { this.push(null); break; }
            const item = await value;
            if (item === null) throw codeError(TypeError, 'ERR_STREAM_NULL_VALUES', 'May not write null values to stream');
            if (!this.push(item)) break;
          }
        } catch (error) { this.destroy(error); } finally { busy = false; }
      },
      destroy(error: any, callback: any) { Promise.resolve(iterator.return?.()).then(() => callback(error), callback); },
    });
  },
  fromWeb(web: any, options?: any) { return (Readable as any).from((async function* () { const reader = web.getReader(); for (;;) { const { value, done } = await reader.read(); if (done) return; yield value; } })(), { objectMode: false, ...options }); },
  toWeb: (stream: any) => library('node/stream_web.ts').fromNode(stream),
  isDisturbed: (stream: any) => !!(stream.readableDidRead || stream.destroyed),
});

// ---- Writable
export function Writable(this: any, options?: any) {
  if (!(this instanceof (Writable as any)) && !(this instanceof (Duplex as any))) return new (Writable as any)(options);
  (Stream as any).call(this, options);
  startWritable(this, options);
  start(this, options);
}
function startWritable(stream: any, options: any) {
  stream.writable = true;
  stream.writableEnded = stream.writableFinished = false;
  stream._waiting = [];
  stream._atEnd = [];
  stream._waitingLength = 0;
  stream._writing = false;
  stream._ending = false;
  stream._finished = false;
  stream._needDrain = false;
  stream._corked = 0;
  stream.writableObjectMode = !!(options?.objectMode || options?.writableObjectMode);
  stream.writableHighWaterMark = options?.writableHighWaterMark ?? options?.highWaterMark ?? (stream.writableObjectMode ? 16 : 65536);
  stream._decodeStrings = options?.decodeStrings !== false;
  stream._encoding = options?.defaultEncoding ?? 'utf8';
}
/** Tells those who wait for a write or for the end of a destroyed stream that it won't come, once the write under way is over. */
function giveUp(stream: any) {
  if (stream._writing) return;
  const error = (what: string) => stream.errored ?? codeError(Error, 'ERR_STREAM_DESTROYED', `Cannot call ${what} after a stream was destroyed`);
  for (const item of stream._waiting.splice(0)) { stream._waitingLength -= sizeOf(stream, item.chunk); item.callback?.(error('write')); }
  for (const callback of stream._atEnd.splice(0)) callback(error('end'));
}
const sizeOf = (stream: any, chunk: any) => (stream.writableObjectMode ? 1 : chunk.length);
function flushWrites(stream: any) {
  while (!stream._writing && !stream._corked && !stream._constructing && !stream.destroyed && !stream.errored && stream._waiting.length) {
    const batch = stream._writev && stream._waiting.length > 1 ? stream._waiting.splice(0) : [stream._waiting.shift()];
    let sync = true;
    stream._writing = true;
    const done = (error?: any) => {
      stream._writing = false;
      for (const item of batch) stream._waitingLength -= sizeOf(stream, item.chunk);
      if (error) {
        stream.errored ??= error;
        const failed = () => {
          for (const item of batch) item.callback?.(error);
          giveUp(stream);
          if (!stream.destroyed) stream._autoDestroy ? stream.destroy(error) : stream.emit('error', error);
        };
        return sync ? nextTick(failed) : failed();
      }
      const after = () => {
        for (const item of batch) item.callback?.(null);
        if (stream._needDrain && !stream._waiting.length && !stream._ending && !stream.destroyed) { stream._needDrain = false; stream.emit('drain'); }
        if (stream.destroyed) giveUp(stream); else finishWriting(stream);
      };
      sync ? nextTick(after) : after();
      if (!sync) flushWrites(stream);
    };
    try {
      if (batch.length > 1) stream._writev(batch, done);
      else stream._write(batch[0].chunk, batch[0].encoding, done);
    } catch (error) { done(error); }
    sync = false;
  }
  finishWriting(stream);
}
function finishWriting(stream: any) {
  if (!stream._ending || stream.errored || stream._finished || stream._finishing || stream._writing || stream._waiting.length || stream.destroyed || stream._constructing || stream._waitingLength > 0) return;
  stream._finishing = true;
  const done = (error?: any) => {
    if (error) return stream.destroy(error);
    nextTick(() => {
      if (stream.destroyed && stream.errored) return;
      stream._finished = true;
      stream.writableFinished = true;
      for (const callback of stream._atEnd.splice(0)) callback(null);
      stream.emit('finish');
      if (stream._autoDestroy && (stream._endTold === undefined || stream._endTold)) stream.destroy();
    });
  };
  if (stream._final) { try { stream._final(done); } catch (error) { done(error); } } else done();
}
const writableMethods = {
  _write(this: any, chunk: any, encoding: any, callback: any) {
    if (this._writev) return this._writev([{ chunk, encoding }], callback);
    throw codeError(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The _write() method is not implemented');
  },
  write(this: any, chunk: any, encoding?: any, callback?: any) {
    if (typeof encoding === 'function') { callback = encoding; encoding = undefined; }
    if (chunk === null) throw codeError(TypeError, 'ERR_STREAM_NULL_VALUES', 'May not write null values to stream');
    encoding ??= this._encoding;
    if (!this.writableObjectMode) {
      if (typeof chunk === 'string') { if (this._decodeStrings) { chunk = Buffer.from(chunk, encoding); encoding = 'buffer'; } }
      else if (ArrayBuffer.isView(chunk)) { if (!Buffer.isBuffer(chunk)) chunk = Buffer.from(chunk.buffer, chunk.byteOffset, chunk.byteLength); encoding = 'buffer'; }
      else throw argumentError('chunk', 'of type string or an instance of Buffer, TypedArray, or DataView', chunk);
    }
    if (this._ending || this.destroyed) {
      const error = this.destroyed && !this._ending ? codeError(Error, 'ERR_STREAM_DESTROYED', 'Cannot call write after a stream was destroyed') : codeError(Error, 'ERR_STREAM_WRITE_AFTER_END', 'write after end');
      this._refused = error;
      if (callback) nextTick(callback, error);
      if (!this.destroyed) this.destroy(error);
      return false;
    }
    this._waiting.push({ chunk, encoding, callback });
    this._waitingLength += sizeOf(this, chunk);
    const room = this._waitingLength < this.writableHighWaterMark;
    if (!room) this._needDrain = true;
    flushWrites(this);
    return room && !this.errored && !this.destroyed;
  },
  end(this: any, chunk?: any, encoding?: any, callback?: any) {
    if (typeof chunk === 'function') { callback = chunk; chunk = undefined; } else if (typeof encoding === 'function') { callback = encoding; encoding = undefined; }
    this._refused = undefined;
    if (chunk !== undefined && chunk !== null) this.write(chunk, encoding);
    let error = this._refused;
    if (this._corked) { this._corked = 0; flushWrites(this); }
    if (!error && !this.errored && !this._ending) {
      this._ending = true;
      this.writable = false;
      this.writableEnded = true;
      finishWriting(this);
    } else if (!error && this._finished) error = codeError(Error, 'ERR_STREAM_ALREADY_FINISHED', 'Cannot call end after a stream was finished');
    else if (!error && this.destroyed) error = codeError(Error, 'ERR_STREAM_DESTROYED', 'Cannot call end after a stream was destroyed');
    if (callback) { if (error ??= this.errored) nextTick(callback, error); else this._atEnd.push(callback); }
    return this;
  },
  cork(this: any) { this._corked++; },
  uncork(this: any) { if (this._corked && !--this._corked) flushWrites(this); },
  setDefaultEncoding(this: any, encoding: any) { this._encoding = encoding; return this; },
  get writableLength(): number { return (this as any)._waitingLength; },
  get writableNeedDrain(): boolean { return (this as any)._needDrain; },
  get writableCorked(): number { return (this as any)._corked; },
};
inherit(Writable, Stream, { ...shared });
Object.defineProperties(Writable.prototype, Object.getOwnPropertyDescriptors(writableMethods));
(Writable.prototype as any).pipe = function () { this.destroy(codeError(Error, 'ERR_STREAM_CANNOT_PIPE', 'Cannot pipe, not readable')); };
Object.assign(Writable, {
  fromWeb(web: any, options?: any) { const writer = web.getWriter(); return new (Writable as any)({ ...options, write(chunk: any, _: any, done: any) { writer.write(chunk).then(() => done(), done); }, final(done: any) { writer.close().then(() => done(), done); } }); },
  toWeb: (stream: any) => new (library('node/stream_web.ts').WritableStream)({ write: (chunk: any) => new Promise<void>((resolve, reject) => stream.write(chunk, (e: any) => (e ? reject(e) : resolve()))), close: () => new Promise<void>(resolve => stream.end(resolve)), abort: (e: any) => stream.destroy(e) }),
});

// ---- Duplex, Transform
export function Duplex(this: any, options?: any) {
  if (!(this instanceof (Duplex as any))) return new (Duplex as any)(options);
  (Stream as any).call(this, options);
  startReadable(this, options);
  startWritable(this, options);
  this.allowHalfOpen = options?.allowHalfOpen !== false;
  if (options?.readable === false) { this.readable = false; this._ended = this._endTold = true; }
  if (options?.writable === false) { this.writable = false; this._ending = this._finished = true; }
  start(this, options);
}
inherit(Duplex, Readable, {});
Object.defineProperties(Duplex.prototype, Object.getOwnPropertyDescriptors(writableMethods));
Object.defineProperty(Writable, Symbol.hasInstance, { value(this: any, object: any) { return Function.prototype[Symbol.hasInstance].call(this, object) || (this === Writable && object?._waiting !== undefined && object instanceof (Duplex as any)); } });

export function Transform(this: any, options?: any) {
  if (!(this instanceof (Transform as any))) return new (Transform as any)(options);
  (Duplex as any).call(this, options);
  this._held = null;
}
inherit(Transform, Duplex, {
  _transform() { throw codeError(Error, 'ERR_METHOD_NOT_IMPLEMENTED', 'The _transform() method is not implemented'); },
  _write(this: any, chunk: any, encoding: any, callback: any) {
    this._transform(chunk, encoding, (error: any, data: any) => {
      if (error) return callback(error);
      if (data !== undefined && data !== null) this.push(data);
      if (this._length < this.readableHighWaterMark) callback(); else this._held = callback;
    });
  },
  _read(this: any) { this._reading = false; if (this._held) { const callback = this._held; this._held = null; callback(); } },
  _final(this: any, callback: any) {
    if (!this._flush) { this.push(null); return callback(); }
    this._flush((error: any, data: any) => { if (error) return callback(error); if (data !== undefined && data !== null) this.push(data); this.push(null); callback(); });
  },
});
export function PassThrough(this: any, options?: any) {
  if (!(this instanceof (PassThrough as any))) return new (PassThrough as any)(options);
  (Transform as any).call(this, options);
}
inherit(PassThrough, Transform, { _transform(chunk: any, _: any, callback: any) { callback(null, chunk); } });

// ---- helpers
export function finished(stream: any, options: any, callback?: any): any {
  if (typeof options === 'function') { callback = options; options = {}; }
  const reads = options.readable !== false && stream._endTold !== undefined, writes = options.writable !== false && stream._finished !== undefined;
  let done = false, readDone = !reads || stream._endTold, writeDone = !writes || stream._finished;
  const settle = (error?: any) => { if (done) return; done = true; cleanup(); callback.call(stream, error); };
  const check = () => { if (readDone && writeDone) settle(); };
  const onEnd = () => { readDone = true; check(); }, onFinish = () => { writeDone = true; check(); }, onError = (error: any) => settle(error);
  const onClose = () => { if (readDone && writeDone) settle(); else settle(stream.errored ?? codeError(Error, 'ERR_STREAM_PREMATURE_CLOSE', 'Premature close')); };
  const cleanup = () => { stream.removeListener('end', onEnd); stream.removeListener('finish', onFinish); stream.removeListener('error', onError); stream.removeListener('close', onClose); };
  stream.on('end', onEnd).on('finish', onFinish);
  if (options.error !== false) stream.on('error', onError);
  stream.on('close', onClose);
  if (stream.closed) nextTick(onClose); else if (readDone && writeDone && (reads || writes)) nextTick(check);
  options.signal?.addEventListener('abort', () => settle(abortError(options.signal)), { once: true });
  return cleanup;
}
function readableOf(source: any): any { return typeof source?.pipe === 'function' ? source : (Readable as any).from(source); }
export function pipeline(...streams: any[]): any {
  const callback = typeof streams.at(-1) === 'function' && (streams.length > 2 || !streams.at(-1).constructor.name.includes('Async')) ? streams.pop() : () => {};
  if (Array.isArray(streams[0]) && streams.length === 1) streams = streams[0];
  let failed: any, value: any, left = 0;
  const parts: any[] = [];
  const done = (error?: any) => {
    if (error && !failed) { failed = error; for (const part of parts) part.destroy?.(error); }
    if (--left === 0) callback(failed, value);
  };
  let current = typeof streams[0] === 'function' ? readableOf(streams[0]({})) : readableOf(streams[0]);
  parts.push(current);
  for (let i = 1; i < streams.length; i++) {
    const next = streams[i];
    if (typeof next === 'function') {
      const result = next(current, {});
      if (typeof result?.[Symbol.asyncIterator] === 'function') { current = readableOf(result); parts.push(current); }
      else { left++; Promise.resolve(result).then(v => { value = v; done(); }, done); current = null; }
    } else { current.pipe(next); parts.push(next); current = next; }
  }
  const last = parts.at(-1);
  left += parts.length;
  // A failure of one ends them all; `finished` leaves a listener for errors that come after.
  for (const part of parts) { part.on('error', () => {}); finished(part, { readable: part !== last || false, writable: part !== parts[0] }, done); }
  return last;
}
export const addAbortSignal = (signal: any, stream: any) => { signal.aborted ? stream.destroy(abortError(signal)) : signal.addEventListener('abort', () => stream.destroy(abortError(signal)), { once: true }); return stream; };
export const getDefaultHighWaterMark = (object: boolean) => (object ? 16 : 65536);
export const setDefaultHighWaterMark = () => {};
export const promises = {
  pipeline: (...streams: any[]) => new Promise((resolve, reject) => { let options: any; if (streams.length > 1 && streams.at(-1) && typeof streams.at(-1) === 'object' && typeof streams.at(-1).write !== 'function') options = streams.pop(); const last = pipeline(...streams, (error: any, value: any) => (error ? reject(error) : resolve(value))); options?.signal?.addEventListener('abort', () => last.destroy(abortError(options.signal))); }),
  finished: (stream: any, options: any = {}) => new Promise<void>((resolve, reject) => finished(stream, options, (error: any) => (error ? reject(error) : resolve()))),
};
Object.assign(Stream, { Stream, Readable, Writable, Duplex, Transform, PassThrough, finished, pipeline, addAbortSignal, getDefaultHighWaterMark, setDefaultHighWaterMark, promises });
export default Stream as any;
