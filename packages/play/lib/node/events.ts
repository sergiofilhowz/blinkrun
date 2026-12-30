import { argumentError, codeError } from './errors.ts';

const kCapture = Symbol('kCapture');
export const errorMonitor = Symbol('events.errorMonitor');
export const captureRejectionSymbol = Symbol.for('nodejs.rejection');

/** A function, not a class: old packages do `EventEmitter.call(this)`. */
export function EventEmitter(this: any, options?: any) {
  if (this._events === undefined || this._events === Object.getPrototypeOf(this)._events) {
    this._events = Object.create(null);
    this._eventsCount = 0;
  }
  this._maxListeners ??= undefined;
  if (options?.captureRejections) this[kCapture] = true;
}

function check(listener: any) {
  if (typeof listener !== 'function') throw argumentError('listener', 'of type function', listener);
}

function add(target: any, type: any, listener: any, prepend: boolean) {
  check(listener);
  const events = (target._events ??= ((target._eventsCount = 0), Object.create(null)));
  if (events.newListener !== undefined) target.emit('newListener', type, listener.listener ?? listener);
  const existing = events[type];
  if (existing === undefined) {
    events[type] = [listener];
    target._eventsCount++;
  } else {
    // Emitting walks over the list it began with, so a change makes a new list.
    events[type] = prepend ? [listener, ...existing] : [...existing, listener];
    const max = target.getMaxListeners();
    if (max > 0 && events[type].length > max && !events[type].warned) {
      Object.defineProperty(events[type], 'warned', { value: true });
      const warning: any = new Error(`Possible EventEmitter memory leak detected. ${events[type].length} ${String(type)} listeners added to ${target.constructor?.name ?? 'object'}. MaxListeners is ${max}. Use emitter.setMaxListeners() to increase limit`);
      warning.name = 'MaxListenersExceededWarning';
      (globalThis as any).process?.emitWarning?.(warning);
    }
  }
  return target;
}

function onceWrapper(target: any, type: any, listener: any) {
  check(listener);
  const wrapped: any = function (this: any, ...args: any[]) {
    if (wrapped.fired) return;
    wrapped.fired = true;
    target.removeListener(type, wrapped);
    return listener.apply(target, args);
  };
  wrapped.listener = listener;
  return wrapped;
}

const methods = {
  setMaxListeners(this: any, n: number) { this._maxListeners = n; return this; },
  getMaxListeners(this: any) { return this._maxListeners ?? (EventEmitter as any).defaultMaxListeners; },
  emit(this: any, type: any, ...args: any[]) {
    const events = this._events;
    if (type === 'error') {
      if (events?.[errorMonitor] !== undefined) this.emit(errorMonitor, ...args);
      if (events?.error === undefined) {
        const error = args[0];
        if (error instanceof Error) throw error;
        const unhandled = codeError(Error, 'ERR_UNHANDLED_ERROR', `Unhandled error. (${typeof error === 'string' ? `'${error}'` : String(error)})`);
        unhandled.context = error;
        throw unhandled;
      }
    }
    const list = events?.[type];
    if (list === undefined) return false;
    for (let i = 0; i < list.length; i++) {
      const result = list[i].apply(this, args);
      if (this[kCapture] && typeof result?.then === 'function')
        result.then(undefined, (error: any) => typeof this[captureRejectionSymbol] === 'function' ? this[captureRejectionSymbol](error, type, ...args) : this.emit('error', error));
    }
    return true;
  },
  addListener(this: any, type: any, listener: any) { return add(this, type, listener, false); },
  on(this: any, type: any, listener: any) { return add(this, type, listener, false); },
  prependListener(this: any, type: any, listener: any) { return add(this, type, listener, true); },
  once(this: any, type: any, listener: any) { return this.on(type, onceWrapper(this, type, listener)); },
  prependOnceListener(this: any, type: any, listener: any) { return this.prependListener(type, onceWrapper(this, type, listener)); },
  removeListener(this: any, type: any, listener: any) {
    check(listener);
    const list = this._events?.[type];
    if (list === undefined) return this;
    for (let i = list.length - 1; i >= 0; i--) {
      if (list[i] !== listener && list[i].listener !== listener) continue;
      if (list.length === 1) {
        delete this._events[type];
        this._eventsCount--;
      } else {
        this._events[type] = list.filter((_: any, j: number) => j !== i);
      }
      if (this._events.removeListener !== undefined) this.emit('removeListener', type, listener);
      break;
    }
    return this;
  },
  off(this: any, type: any, listener: any) { return this.removeListener(type, listener); },
  removeAllListeners(this: any, type?: any) {
    const events = this._events;
    if (events === undefined) return this;
    if (events.removeListener !== undefined) {
      if (type === undefined) {
        for (const key of Reflect.ownKeys(events)) if (key !== 'removeListener') this.removeAllListeners(key);
      } else {
        for (const listener of [...(events[type] ?? [])].reverse()) this.removeListener(type, listener);
        return this;
      }
    }
    if (type === undefined) {
      this._events = Object.create(null);
      this._eventsCount = 0;
    } else if (events[type] !== undefined) {
      delete events[type];
      this._eventsCount--;
    }
    return this;
  },
  listeners(this: any, type: any) { return (this._events?.[type] ?? []).map((l: any) => l.listener ?? l); },
  rawListeners(this: any, type: any) { return [...(this._events?.[type] ?? [])]; },
  listenerCount(this: any, type: any, listener?: any) {
    const list = this._events?.[type] ?? [];
    return listener ? list.filter((l: any) => l === listener || l.listener === listener).length : list.length;
  },
  eventNames(this: any) { return this._events ? Reflect.ownKeys(this._events) : []; },
};
for (const [name, value] of Object.entries(methods)) Object.defineProperty(EventEmitter.prototype, name, { value, writable: true, configurable: true, enumerable: true });
Object.assign(EventEmitter.prototype, { _events: undefined, _eventsCount: 0, _maxListeners: undefined });

/** `once(emitter, 'x')`: the arguments of the next event; an error event rejects. */
export function once(emitter: any, type: any, options?: any): Promise<any[]> {
  return new Promise((resolve, reject) => {
    const signal = options?.signal;
    const abortError = () => Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR', cause: signal.reason });
    if (signal?.aborted) return reject(abortError());
    if (typeof emitter.addEventListener === 'function' && typeof emitter.on !== 'function') {
      emitter.addEventListener(type, (event: any) => resolve([event]), { once: true });
      return;
    }
    const done = () => {
      emitter.removeListener(type, onEvent);
      emitter.removeListener('error', onError);
      signal?.removeEventListener('abort', onAbort);
    };
    const onEvent = (...args: any[]) => { done(); resolve(args); };
    const onError = (error: any) => { done(); reject(error); };
    const onAbort = () => { done(); reject(abortError()); };
    emitter.once(type, onEvent);
    if (type !== 'error') emitter.once('error', onError);
    signal?.addEventListener('abort', onAbort, { once: true });
  });
}

/** `for await (const [x] of on(emitter, 'x'))` */
export function on(emitter: any, type: any, options?: any): AsyncIterableIterator<any[]> {
  const queue: any[] = [], waiting: any[] = [];
  let failure: any, finished = false;
  const push = (...args: any[]) => { const next = waiting.shift(); next ? next.resolve({ value: args, done: false }) : queue.push(args); };
  const fail = (error: any) => { const next = waiting.shift(); next ? next.reject(error) : (failure = error); };
  const close = () => {
    finished = true;
    emitter.removeListener(type, push);
    emitter.removeListener('error', fail);
    for (const next of waiting.splice(0)) next.resolve({ value: undefined, done: true });
    return Promise.resolve({ value: undefined, done: true });
  };
  emitter.on(type, push);
  if (type !== 'error') emitter.on('error', fail);
  for (const name of options?.close ?? []) emitter.once(name, close);
  options?.signal?.addEventListener('abort', () => { fail(Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR' })); }, { once: true });
  return {
    next() {
      if (queue.length) return Promise.resolve({ value: queue.shift(), done: false });
      if (failure) { const error = failure; failure = undefined; return Promise.reject(error); }
      if (finished) return Promise.resolve({ value: undefined, done: true });
      return new Promise((resolve, reject) => waiting.push({ resolve, reject }));
    },
    return: close as any,
    throw(error: any) { fail(error); return close() as any; },
    [Symbol.asyncIterator]() { return this; },
  };
}

export const defaultMaxListeners = 10;
export const setMaxListeners = (n: number, ...targets: any[]) => { if (!targets.length) (EventEmitter as any).defaultMaxListeners = n; for (const t of targets) t.setMaxListeners?.(n); };
export const getMaxListeners = (target: any) => target.getMaxListeners?.() ?? 0;
export const listenerCount = (target: any, type: any) => target.listenerCount(type);
export const getEventListeners = (target: any, type: any) => target.listeners?.(type) ?? [];
export const addAbortListener = (signal: any, listener: any) => {
  if (signal.aborted) queueMicrotask(() => listener());
  else signal.addEventListener('abort', listener, { once: true });
  return { [(Symbol as any).dispose ?? Symbol.for('nodejs.dispose')]() { signal.removeEventListener('abort', listener); } };
};
export const init = EventEmitter;
Object.assign(EventEmitter, { EventEmitter, defaultMaxListeners, once, on, errorMonitor, captureRejectionSymbol, captureRejections: false, setMaxListeners, getMaxListeners, listenerCount, getEventListeners, addAbortListener, init });
export class EventEmitterAsyncResource extends (EventEmitter as any) {}
export default EventEmitter as any;
