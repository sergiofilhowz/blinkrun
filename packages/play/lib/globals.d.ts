// What node/globals.ts puts on a realm's global object, for the library's own files.
import type * as url from './node/url.ts';
import type * as timers from './node/timers.ts';
import type { Console } from './node/console.ts';

declare global {
  const URL: typeof url.URL;
  const URLSearchParams: typeof url.URLSearchParams;
  type URL = url.URL;
  interface URLSearchParams extends url.URLSearchParams { [Symbol.iterator](): IterableIterator<[string, string]> }
  const setTimeout: typeof timers.setTimeout;
  const clearTimeout: typeof timers.clearTimeout;
  const setInterval: typeof timers.setInterval;
  const clearInterval: typeof timers.clearInterval;
  const setImmediate: typeof timers.setImmediate;
  const queueMicrotask: (run: () => void) => void;
  const console: Console;
  const performance: { now(): number; timeOrigin: number };
  var process: any;
  var Buffer: any;
  interface ErrorConstructor { stackTraceLimit: number }
}
