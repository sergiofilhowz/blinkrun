import { bindContext } from './async_hooks.ts';
import { argumentError, library } from './errors.ts';

const N = globalThis.__blinkrun;
const byId = new Map<number, any>();

function call(callback: any, args: any[]) {
  try {
    callback(...args);
  } catch (error) {
    N.onError(error, 'uncaughtException');
  }
}
function check(callback: any) {
  if (typeof callback !== 'function') throw argumentError('callback', 'of type function', callback);
}

export class Timeout {
  _id = 0;
  _callback: any;
  _args: any[];
  _ms: number;
  _repeat: boolean;
  constructor(callback: any, ms: any, args: any[], repeat: boolean) {
    this._callback = bindContext(callback);
    this._args = args;
    this._ms = (ms *= 1) >= 1 && ms <= 2147483647 ? Math.trunc(ms) : 1;
    this._repeat = repeat;
    this._start();
  }
  _start() {
    this._id = N.setTimer(() => {
      if (!this._repeat) byId.delete(this._id);
      call(this._callback, this._args);
    }, this._ms, this._repeat);
  }
  _stop() {
    if (this._id) N.clearTimer(this._id);
    byId.delete(this._id);
    this._id = 0;
  }
  refresh() { if (this._id) { this._stop(); this._start(); } return this; }
  // The process ends when the run ends, not when no timer is left: there is nothing to do here.
  ref() { return this; }
  unref() { return this; }
  hasRef() { return true; }
  close() { this._stop(); return this; }
  [Symbol.toPrimitive]() { byId.set(this._id, this); return this._id; }
  [(Symbol as any).dispose ?? Symbol.for('nodejs.dispose')]() { this._stop(); }
}

export function setTimeout(callback: any, ms?: any, ...args: any[]): any { check(callback); return new Timeout(callback, ms, args, false); }
export function setInterval(callback: any, ms?: any, ...args: any[]): any { check(callback); return new Timeout(callback, ms, args, true); }
export function clearTimeout(timer?: any): void {
  if (timer instanceof Timeout) timer._stop();
  else if (typeof timer === 'number' || typeof timer === 'string') byId.get(+timer)?._stop();
}
export const clearInterval = clearTimeout;

class Immediate {
  _id: number;
  constructor(callback: any, args: any[]) { callback = bindContext(callback); this._id = N.setTimer(() => { this._id = 0; call(callback, args); }, 0, false); }
  ref() { return this; }
  unref() { return this; }
  hasRef() { return true; }
}
export function setImmediate(callback: any, ...args: any[]): any { check(callback); return new Immediate(callback, args); }
export function clearImmediate(immediate?: any): void { if (immediate?._id) { N.clearTimer(immediate._id); immediate._id = 0; } }

export function queueMicrotask(callback: any): void {
  check(callback);
  Promise.resolve().then(() => call(callback, []));
}
const ticks: any[] = [];
/** Runs in order, before promise reactions that are queued later. */
export function nextTick(callback: any, ...args: any[]): void {
  check(callback);
  ticks.push(bindContext(callback), args);
  if (ticks.length > 2) return;
  Promise.resolve().then(() => {
    for (let i = 0; i < ticks.length; i += 2) call(ticks[i], ticks[i + 1]);
    ticks.length = 0;
  });
}
export const promises = new Proxy({} as any, { get: (_, name) => library('node/timers_promises.ts')[name] });
export default { setTimeout, clearTimeout, setInterval, clearInterval, setImmediate, clearImmediate, promises };
