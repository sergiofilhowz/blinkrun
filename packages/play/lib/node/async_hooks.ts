// The realm keeps one value that follows chains of promises (`N.getAsyncContext`): here a Map from storage to its store.
const N = globalThis.__blinkrun;

type Frame = Map<any, any> | undefined;

/** Runs with a context captured before; timers and events use it. */
export function runInContext<T>(context: any, callback: (...args: any[]) => T, self?: any, args: any[] = []): T {
  const before = N.getAsyncContext();
  if (before === context) return callback.apply(self, args);
  N.setAsyncContext(context);
  try { return callback.apply(self, args); } finally { N.setAsyncContext(before); }
}
/** The callback with the context of now, or the callback itself when there is none. */
export function bindContext(callback: any): any {
  const context = N.getAsyncContext();
  return context === undefined ? callback : function (this: any, ...args: any[]) { return runInContext(context, callback, this, args); };
}

export class AsyncLocalStorage {
  _default: any;
  name: string;
  constructor(options?: any) { this._default = options?.defaultValue; this.name = options?.name ?? ''; }
  static bind(callback: any) { return AsyncResource.bind(callback); }
  static snapshot() { const context = N.getAsyncContext(); return (callback: any, ...args: any[]) => runInContext(context, callback, undefined, args); }
  getStore(): any { const frame = N.getAsyncContext() as Frame; return frame?.has(this) ? frame.get(this) : this._default; }
  run(store: any, callback: any, ...args: any[]): any { return runInContext(new Map(N.getAsyncContext() as Frame).set(this, store), callback, undefined, args); }
  exit(callback: any, ...args: any[]): any { return this.run(undefined, callback, ...args); }
  enterWith(store: any) { N.setAsyncContext(new Map(N.getAsyncContext() as Frame).set(this, store)); }
  disable() { const frame = new Map(N.getAsyncContext() as Frame); frame.delete(this); N.setAsyncContext(frame); }
}

let lastId = 1;
export class AsyncResource {
  _context = N.getAsyncContext();
  _id = ++lastId;
  type: string;
  constructor(type: string) { this.type = type; }
  static bind(callback: any, _type?: string, self?: any) { const resource = new AsyncResource('bound'); return resource.bind(callback, self); }
  runInAsyncScope(callback: any, self?: any, ...args: any[]) { return runInContext(this._context, callback, self, args); }
  bind(callback: any, self?: any) { const resource = this; return function (this: any, ...args: any[]) { return resource.runInAsyncScope(callback, self ?? this, ...args); }; }
  emitDestroy() { return this; }
  asyncId() { return this._id; }
  triggerAsyncId() { return 1; }
}
export const executionAsyncId = () => 1;
export const triggerAsyncId = () => 0;
export const executionAsyncResource = () => ({});
export const createHook = () => { const hook = { enable: () => hook, disable: () => hook }; return hook; };
export const asyncWrapProviders = {};
export default { AsyncLocalStorage, AsyncResource, executionAsyncId, triggerAsyncId, executionAsyncResource, createHook, asyncWrapProviders };
