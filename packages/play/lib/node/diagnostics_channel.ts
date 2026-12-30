const channels = new Map<any, Channel>();
export class Channel {
  name: any; _all: any[] = [];
  constructor(name: any) { this.name = name; }
  get hasSubscribers() { return this._all.length > 0; }
  subscribe(callback: any) { this._all.push(callback); }
  unsubscribe(callback: any) { const at = this._all.indexOf(callback); if (at >= 0) this._all.splice(at, 1); return at >= 0; }
  publish(message: any) { for (const callback of [...this._all]) callback(message, this.name); }
  bindStore() {}
  unbindStore() {}
  runStores(_: any, callback: any, self?: any, ...args: any[]) { return callback.apply(self, args); }
}
export const channel = (name: any) => { let c = channels.get(name); if (!c) channels.set(name, (c = new Channel(name))); return c; };
export const hasSubscribers = (name: any) => channels.get(name)?.hasSubscribers ?? false, subscribe = (name: any, callback: any) => channel(name).subscribe(callback), unsubscribe = (name: any, callback: any) => channel(name).unsubscribe(callback);
export const tracingChannel = (name: any) => { const all: any = { traceSync: (run: any, _: any, self: any, ...args: any[]) => run.apply(self, args), tracePromise: (run: any, _: any, self: any, ...args: any[]) => run.apply(self, args), traceCallback: (run: any, _p: any, _c: any, self: any, ...args: any[]) => run.apply(self, args), subscribe() {}, unsubscribe() {}, hasSubscribers: false }; for (const kind of ['start', 'end', 'asyncStart', 'asyncEnd', 'error']) all[kind] = channel(`tracing:${name}:${kind}`); return all; };
export default { Channel, channel, hasSubscribers, subscribe, unsubscribe, tracingChannel };
