import { EventEmitter } from '../node/events.ts';
import { AsyncLocalStorage, runInContext } from '../node/async_hooks.ts';
import { TimeoutError } from './errors.ts';
import { instrumentation, outsideCall } from './api.ts';

const N = globalThis.__blinkrun;
/** Ids of the native half → objects of the library: contexts, pages, frames, workers, sockets, DevTools sessions. */
export const objects = new Map<number, any>();

/** An emitter that tells the native half which events someone listens to. */
export class Emitter extends (EventEmitter as any) {
  /** Library name → native name, for what is sent only on demand. */
  _demand?: Record<string, string>;
  _id: number;
  _on?: Set<string>;
  constructor(id: number) { super(); this._id = id; this.setMaxListeners(0); }
  _sync(type: string) {
    const native = this._demand?.[type];
    if (!native) return;
    const wanted = this.listenerCount(type) > 0, told = (this._on ??= new Set());
    if (wanted === told.has(type)) return;
    wanted ? told.add(type) : told.delete(type);
    if (objects.has(this._id)) N.listen(this._id, native as any, wanted);
  }
  on(type: any, listener: any) { super.on(type, listener); this._sync(type); return this; }
  addListener(type: any, listener: any) { return this.on(type, listener); }
  prependListener(type: any, listener: any) { super.prependListener(type, listener); this._sync(type); return this; }
  removeListener(type: any, listener: any) { super.removeListener(type, listener); this._sync(type); return this; }
  off(type: any, listener: any) { return this.removeListener(type, listener); }
  removeAllListeners(type?: any, options?: any): any {
    super.removeAllListeners(type);
    for (const name of type === undefined ? [...(this._on ?? [])] : [type]) this._sync(name);
    return options ? Promise.resolve() : this;
  }
}

function logText(lines: string[]): string {
  if (!lines.length) return '';
  return `\n${'='.repeat(27)} logs ${'='.repeat(27)}\n${lines.join('\n')}\n${'='.repeat(60)}`;
}

/** Waits for events of the library's own objects, with Playwright's log. */
export class Waiter {
  _failures: Promise<any>[] = [];
  _dispose: (() => void)[] = [];
  _logs: string[] = [];
  _immediate: any;
  _zone = N.getAsyncContext();
  _told?: { time: number; message: string }[];
  _error?: any;
  /** `event`: '' for a navigation. */
  constructor(owner: any, event: string) {
    if (!instrumentation.onWait) return;
    const ended = instrumentation.onWait(owner, 'waitForEventInfo', { info: { phase: 'before', event } }, (this._told = []));
    if (ended) this._dispose.push(() => ended(this._error));
  }
  log(line: string) { this._logs.push(line); this._told?.push({ time: N.now(), message: line }); }
  rejectImmediately(error: any) { this._immediate = error; }
  _listen(emitter: any, event: string, predicate?: any): { promise: Promise<any>; dispose: () => void } {
    let listener: any;
    const promise = new Promise((resolve, reject) => {
      listener = (value: any) => runInContext(this._zone, () => outsideCall(async () => {
        try {
          if (predicate && !(await predicate(value))) return;
          dispose();
          resolve(value);
        } catch (error) { dispose(); reject(error); }
      }));
      emitter.on(event, listener);
    });
    const dispose = () => emitter.removeListener(event, listener);
    return { promise, dispose };
  }
  rejectOnEvent(emitter: any, event: string, error: any, predicate?: any) {
    const { promise, dispose } = this._listen(emitter, event, predicate);
    this._dispose.push(dispose);
    this._failOn(promise.then(() => { throw typeof error === 'function' ? error() : error; }));
  }
  rejectOnTimeout(ms: number, message: string) {
    if (!ms) return;
    let timer: any;
    this._failOn(new Promise((_, reject) => { timer = setTimeout(() => reject(new TimeoutError(message)), ms); }));
    this._dispose.push(() => clearTimeout(timer));
  }
  _failOn(promise: Promise<any>) { promise.catch(() => {}); this._failures.push(promise); }
  waitForEvent(emitter: any, event: string, predicate?: any): Promise<any> {
    const { promise, dispose } = this._listen(emitter, event, predicate);
    return this.waitFor(promise, dispose);
  }
  async waitFor(promise: Promise<any>, dispose?: () => void): Promise<any> {
    try {
      if (this._immediate) throw this._immediate;
      return await Promise.race([promise, ...this._failures]);
    } catch (error: any) {
      this._error = error;
      this.dispose();
      error.message += logText(this._logs);
      throw error;
    } finally {
      dispose?.();
    }
  }
  dispose() { for (const run of this._dispose.splice(0)) run(); }
}
export { AsyncLocalStorage };
