const N = globalThis.__blinkrun;
export class PerformanceEntry {
  name: string; entryType: string; startTime: number; duration: number; detail: any;
  constructor(name: string, entryType: string, startTime: number, duration: number, detail: any = null) { this.name = name; this.entryType = entryType; this.startTime = startTime; this.duration = duration; this.detail = detail; }
  toJSON() { return { ...this }; }
}
const entries: PerformanceEntry[] = [], observers = new Set<any>();
function record(entry: PerformanceEntry) {
  entries.push(entry);
  for (const observer of observers) if (observer._types.includes(entry.entryType)) queueMicrotask(() => observer._callback({ getEntries: () => [entry], getEntriesByName: () => [entry], getEntriesByType: () => [entry] }, observer));
  return entry;
}
const timeOf = (mark: any, normal: number): number => {
  if (typeof mark === 'number') return mark;
  if (mark === undefined) return normal;
  const found = entries.findLast(e => e.name === mark && e.entryType === 'mark');
  if (!found) throw new SyntaxError(`The "${mark}" performance mark has not been set`);
  return found.startTime;
};
export const performance: any = {
  timeOrigin: N.timeOrigin,
  now: () => N.now(),
  mark: (name: string, options?: any) => record(new PerformanceEntry(name, 'mark', options?.startTime ?? N.now(), 0, options?.detail)),
  measure(name: string, start?: any, end?: any) {
    const options = typeof start === 'object' && start ? start : { start, end };
    const to = timeOf(options.end, N.now()), from = timeOf(options.start, 0);
    return record(new PerformanceEntry(name, 'measure', from, options.duration ?? to - from, options.detail));
  },
  clearMarks: (name?: string) => clear('mark', name),
  clearMeasures: (name?: string) => clear('measure', name),
  getEntries: () => [...entries],
  getEntriesByName: (name: string, type?: string) => entries.filter(e => e.name === name && (!type || e.entryType === type)),
  getEntriesByType: (type: string) => entries.filter(e => e.entryType === type),
  timerify: (callback: any) => callback,
  eventLoopUtilization: () => ({ idle: 0, active: 0, utilization: 0 }),
  nodeTiming: { nodeStart: 0, bootstrapComplete: 0 },
  toJSON: () => ({ timeOrigin: N.timeOrigin }),
};
function clear(type: string, name?: string) { for (let i = entries.length - 1; i >= 0; i--) if (entries[i].entryType === type && (name === undefined || entries[i].name === name)) entries.splice(i, 1); }
export class PerformanceObserver {
  _callback: any; _types: string[] = [];
  constructor(callback: any) { this._callback = callback; }
  observe(options: any) { this._types.push(...(options.entryTypes ?? [options.type])); observers.add(this); }
  disconnect() { observers.delete(this); }
  takeRecords() { return []; }
}
export const monitorEventLoopDelay = () => ({ enable() {}, disable() {}, min: 0, max: 0, mean: 0, stddev: 0, percentile: () => 0 });
export const constants = {};
export default { performance, PerformanceObserver, PerformanceEntry, monitorEventLoopDelay, constants };
