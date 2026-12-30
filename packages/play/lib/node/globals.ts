// What Node has besides ECMAScript, on the realm's global object: each thing loads when something asks for it.
import { library, plainError } from './errors.ts';

const N = globalThis.__blinkrun, G: any = globalThis;

function define(name: string, value: any) { Object.defineProperty(G, name, { value, writable: true, configurable: true, enumerable: false }); }
function lazy(file: string, ...names: string[]) {
  for (const name of names) {
    Object.defineProperty(G, name, {
      configurable: true, enumerable: false,
      get() { const value = library('node/' + file)[name === 'process' || name === 'console' ? 'default' : name]; define(name, value); return value; },
      set(value) { define(name, value); },
    });
  }
}

define('global', G);
lazy('timers.ts', 'setTimeout', 'clearTimeout', 'setInterval', 'clearInterval', 'setImmediate', 'clearImmediate', 'queueMicrotask');
lazy('process.ts', 'process');
lazy('console.ts', 'console');
lazy('buffer.ts', 'Buffer', 'atob', 'btoa');
lazy('url.ts', 'URL', 'URLSearchParams');
lazy('util.ts', 'TextEncoder', 'TextDecoder');
lazy('event_target.ts', 'DOMException', 'Event', 'CustomEvent', 'MessageEvent', 'EventTarget', 'AbortSignal', 'AbortController');
lazy('blob.ts', 'Blob', 'File');
lazy('fetch.ts', 'fetch', 'Headers', 'Request', 'Response', 'FormData');
lazy('stream_web.ts', 'ReadableStream', 'WritableStream', 'TransformStream', 'ByteLengthQueuingStrategy', 'CountQueuingStrategy', 'TextEncoderStream', 'TextDecoderStream', 'CompressionStream', 'DecompressionStream');
lazy('perf_hooks.ts', 'performance', 'PerformanceObserver', 'PerformanceEntry');
lazy('webcrypto.ts', 'crypto', 'Crypto', 'CryptoKey', 'SubtleCrypto');
lazy('worker_threads.ts', 'MessageChannel', 'MessagePort', 'BroadcastChannel');
lazy('websocket.ts', 'WebSocket');
define('structuredClone', function structuredClone(value: any, options?: any) {
  if (arguments.length === 0) throw new TypeError("The \"value\" argument must be specified");
  void options;
  try { return N.structuredClone(value); } catch (failure: any) { throw failure?.name === 'DataCloneError' ? new G.DOMException(failure.message, 'DataCloneError') : plainError(failure); }
});
Object.defineProperty(G, 'navigator', { configurable: true, get: () => ({ hardwareConcurrency: N.process.cpus.available, language: 'en-US', languages: ['en-US'], platform: N.process.platform, userAgent: 'Node.js/24' }) });
