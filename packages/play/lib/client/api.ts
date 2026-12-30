/** What every call of the public API goes through: one step for the outermost call, and errors that name it and its place. */
import { AsyncLocalStorage } from '../node/async_hooks.ts';
import { ArgumentError, toError, unnamed } from './errors.ts';
import { callSite, framesOf, stackLines } from './stack.ts';
import type { Site } from './stack.ts';

/** Buffer comes with the first body, screenshot or frame. */
export const buffers = (): typeof import('../node/buffer.ts') => globalThis.__blinkrun.requireModule('blinkrun:node/buffer.ts');
export const wrap = (bytes: Uint8Array): any => buffers().wrap(bytes);

export interface Call {
  apiName: string;
  /** Finished text, without the selector's. */
  title: string;
  selector?: string;
  /** getter, configuration, route; `internal` calls are no steps. */
  group?: string;
  params?: any;
  site: Site;
  error?: any;
  step?: any;
  /** For a trace: the first thing it asked of the native half. */
  traced?: any;
}
/** The test runner puts itself here. */
export const instrumentation = {
  onCallBegin: undefined as undefined | ((call: Call) => void),
  onCallEnd: undefined as undefined | ((call: Call) => void),
  beforeNewContext: undefined as undefined | ((options: any) => Promise<void> | void),
  afterNewContext: undefined as undefined | ((context: any) => Promise<void> | void),
  beforeCloseContext: undefined as undefined | ((context: any) => Promise<void> | void),
  beforeNewRequestContext: undefined as undefined | ((options: any) => Promise<void> | void),
  afterNewRequestContext: undefined as undefined | ((context: any) => Promise<void> | void),
  beforeCloseRequestContext: undefined as undefined | ((context: any) => Promise<void> | void),
  willPause: undefined as undefined | (() => void),
  /** For a trace (trace/recording.ts): events as they come, and waits that only the library knows; what `onWait` gives is called at their end. */
  onEvent: undefined as undefined | ((name: string, target: number, data: any) => void),
  onWait: undefined as undefined | ((owner: any, method: string, params: any, log?: { time: number; message: string }[]) => undefined | ((error?: any) => void)),
  /** Of the run: `use.actionTimeout` and `use.navigationTimeout`. */
  actionTimeout: undefined as number | undefined,
  navigationTimeout: undefined as number | undefined,
};

const inCall = new AsyncLocalStorage();
/** `slowMo` of the browsers that are open: how long to rest after each thing done to a page. */
export const pace = { slowMo: 0 };
const DOES = /\.(blur|check|clear|click|dblclick|dispatchEvent|down|dragAndDrop|dragTo|fill|focus|goBack|goForward|goto|hover|insertText|move|press|pressSequentially|reload|scrollIntoViewIfNeeded|selectOption|selectText|setChecked|setFiles|setInputFiles|tap|type|uncheck|up|wheel)$/;
const rest = (apiName: string) => (DOES.test(apiName) ? new Promise(resolve => { setTimeout(resolve, pace.slowMo); }) : undefined);

export async function api<T>(apiName: string, title: string, run: () => Promise<T>, selector?: string, group?: string, params?: any): Promise<T> {
  // A call within a call is a part of it: no step of its own, and its errors go up as they are.
  if (inCall.getStore()) {
    try { return await run(); } catch (failure) { throw toError(failure); }
  }
  const call: Call = { apiName, title, selector, group, params, site: callSite(api) };
  const told = group !== 'internal';
  if (told) instrumentation.onCallBegin?.(call);
  try {
    const result = await inCall.run(call, run);
    if (pace.slowMo) await rest(apiName);
    if (told) instrumentation.onCallEnd?.(call);
    return result;
  } catch (failure) {
    if (pace.slowMo) await rest(apiName);
    const error = toError(failure);
    if (error instanceof Error) {
      if (unnamed(error)) { if (error instanceof ArgumentError) Object.setPrototypeOf(error, Error.prototype); } else error.message = `${apiName}: ${error.message}`;
      const lines = stackLines(framesOf(call.site));
      error.stack = lines.length ? `${error.message}\n${lines.join('\n')}` : '';
    }
    call.error = error;
    if (told) instrumentation.onCallEnd?.(call);
    throw error;
  }
}
/** Calls that never are steps, and that keep an outer call's name out of what they start (route handlers and the like). */
export const outsideCall = <T>(run: () => T): T => inCall.run(undefined, run);
export const currentCall = (): Call | undefined => inCall.getStore() as any;

export class Timeouts {
  parent?: Timeouts;
  normal?: number;
  navigation?: number;
  constructor(parent?: Timeouts) { this.parent = parent; }
  timeout(options?: any): number {
    if (typeof options?.timeout === 'number') return options.timeout;
    return this.normal ?? this.parent?.timeout() ?? 30000;
  }
  navigationTimeout(options?: any): number {
    if (typeof options?.timeout === 'number') return options.timeout;
    return this.navigation ?? this.normal ?? this.parent?.navigationTimeout() ?? 30000;
  }
}
export const rootTimeouts = new Timeouts();

export function assert(value: any, message: string): asserts value { if (!value) throw new Error(message); }
export function check(value: any, message: string): asserts value { if (!value) throw new ArgumentError(message); }
export const isString = (value: any): value is string => typeof value === 'string' || value instanceof String;
export const isRegExp = (value: any): value is RegExp => value instanceof RegExp || Object.prototype.toString.call(value) === '[object RegExp]';
