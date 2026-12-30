const customInspect = Symbol.for('nodejs.util.inspect.custom');

export class DOMException extends Error {
  static codes: Record<string, number> = { IndexSizeError: 1, HierarchyRequestError: 3, InvalidCharacterError: 5, NotFoundError: 8, NotSupportedError: 9, InvalidStateError: 11, SyntaxError: 12, InvalidAccessError: 15, NetworkError: 19, AbortError: 20, URLMismatchError: 21, QuotaExceededError: 22, TimeoutError: 23, DataCloneError: 25 };
  code: number;
  constructor(message = '', options: any = 'Error') {
    super(message);
    Object.defineProperty(this, 'name', { value: typeof options === 'string' ? options : options?.name ?? 'Error', configurable: true, writable: true });
    if (typeof options === 'object' && options && 'cause' in options) Object.defineProperty(this, 'cause', { value: options.cause, configurable: true, writable: true });
    this.code = DOMException.codes[this.name] ?? 0;
    Object.defineProperty(this, 'code', { enumerable: false });
  }
}

export class Event {
  type: string;
  bubbles: boolean;
  cancelable: boolean;
  composed: boolean;
  defaultPrevented = false;
  target: any = null;
  currentTarget: any = null;
  timeStamp = globalThis.__blinkrun.now();
  isTrusted = false;
  _stopped = false;
  constructor(type: any, options?: any) {
    this.type = String(type);
    this.bubbles = !!options?.bubbles;
    this.cancelable = !!options?.cancelable;
    this.composed = !!options?.composed;
  }
  preventDefault() { if (this.cancelable) this.defaultPrevented = true; }
  stopPropagation() {}
  stopImmediatePropagation() { this._stopped = true; }
  composedPath() { return this.currentTarget ? [this.currentTarget] : []; }
  get srcElement() { return this.target; }
  get returnValue() { return !this.defaultPrevented; }
  get eventPhase() { return this.currentTarget ? 2 : 0; }
}
export class CustomEvent extends Event {
  detail: any;
  constructor(type: any, options?: any) { super(type, options); this.detail = options?.detail ?? null; }
}
export class MessageEvent extends Event {
  data: any; origin: string; lastEventId: string; source: any; ports: any[];
  constructor(type: any, options: any = {}) { super(type, options); this.data = options.data ?? null; this.origin = options.origin ?? ''; this.lastEventId = options.lastEventId ?? ''; this.source = options.source ?? null; this.ports = options.ports ?? []; }
}

export class EventTarget {
  _listeners?: Map<string, { callback: any; once: boolean; capture: boolean }[]>;
  addEventListener(type: string, callback: any, options?: any) {
    if (!callback) return;
    const all = (this._listeners ?? (Object.defineProperty(this, '_listeners', { value: new Map() }), this._listeners))!, list = all.get(type) ?? [], capture = typeof options === 'boolean' ? options : !!options?.capture;
    if (options?.signal?.aborted || list.some(l => l.callback === callback && l.capture === capture)) return;
    all.set(type, [...list, { callback, once: !!options?.once, capture }]);
    options?.signal?.addEventListener('abort', () => this.removeEventListener(type, callback, capture), { once: true });
  }
  removeEventListener(type: string, callback: any, options?: any) {
    const list = this._listeners?.get(type), capture = typeof options === 'boolean' ? options : !!options?.capture;
    if (list) this._listeners!.set(type, list.filter(l => l.callback !== callback || l.capture !== capture));
  }
  dispatchEvent(event: any): boolean {
    event.target ??= this;
    event.currentTarget = this;
    for (const listener of this._listeners?.get(event.type) ?? []) {
      if (listener.once) this.removeEventListener(event.type, listener.callback, listener.capture);
      try {
        typeof listener.callback === 'function' ? listener.callback.call(this, event) : listener.callback.handleEvent(event);
      } catch (error) {
        globalThis.__blinkrun.onError(error, 'uncaughtException');
      }
      if (event._stopped) break;
    }
    event.currentTarget = null;
    return !event.defaultPrevented;
  }
}

export class AbortSignal extends EventTarget {
  aborted = false;
  reason: any = undefined;
  onabort: any = null;
  throwIfAborted() { if (this.aborted) throw this.reason; }
  _abort(reason: any) {
    if (this.aborted) return;
    this.aborted = true;
    this.reason = reason === undefined ? new DOMException('This operation was aborted', 'AbortError') : reason;
    const event = new Event('abort');
    this.onabort?.call(this, event);
    this.dispatchEvent(event);
  }
  static abort(reason?: any) { const signal = new AbortSignal(); signal._abort(reason); return signal; }
  static timeout(ms: number) { const signal = new AbortSignal(); (globalThis as any).setTimeout(() => signal._abort(new DOMException('The operation was aborted due to timeout', 'TimeoutError')), ms); return signal; }
  static any(signals: Iterable<AbortSignal>) {
    const result = new AbortSignal();
    for (const signal of signals) {
      if (signal.aborted) { result._abort(signal.reason); break; }
      signal.addEventListener('abort', () => result._abort(signal.reason), { once: true });
    }
    return result;
  }
  [customInspect]() { return `AbortSignal { aborted: ${this.aborted} }`; }
}
export class AbortController {
  signal = new AbortSignal();
  abort(reason?: any) { this.signal._abort(reason); }
}
for (const type of [DOMException, Event, CustomEvent, MessageEvent, EventTarget, AbortSignal, AbortController]) Object.defineProperty(type.prototype, Symbol.toStringTag, { value: type.name, configurable: true });
