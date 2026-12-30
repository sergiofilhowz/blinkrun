import { clearImmediate, clearTimeout, setImmediate as immediate, setInterval as interval, setTimeout as timeout } from './timers.ts';

const abortError = (signal: any) => Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR', cause: signal.reason });
function wait(start: (done: any) => any, stop: (timer: any) => void, value: any, signal: any): Promise<any> {
  return new Promise((resolve, reject) => {
    if (signal?.aborted) return reject(abortError(signal));
    const abort = () => { stop(timer); reject(abortError(signal)); };
    const timer = start(() => { signal?.removeEventListener('abort', abort); resolve(value); });
    signal?.addEventListener('abort', abort, { once: true });
  });
}
export const setTimeout = (ms?: number, value?: any, options?: any) => wait(done => timeout(done, ms), clearTimeout, value, options?.signal);
export const setImmediate = (value?: any, options?: any) => wait(done => immediate(done), clearImmediate, value, options?.signal);
export async function* setInterval(ms?: number, value?: any, options?: any) {
  let due = 0, wake: any;
  const timer = interval(() => { due++; wake?.(); }, ms);
  const abort = () => wake?.();
  options?.signal?.addEventListener('abort', abort, { once: true });
  try {
    while (true) {
      if (!due) await new Promise<void>(resolve => (wake = resolve));
      if (options?.signal?.aborted) throw abortError(options.signal);
      for (; due > 0; due--) yield value;
    }
  } finally {
    clearTimeout(timer);
  }
}
export const scheduler = { wait: (ms: number, options?: any) => setTimeout(ms, undefined, options), yield: () => setImmediate() };
export default { setTimeout, setImmediate, setInterval, scheduler };
