import { library } from './errors.ts';
import process from './process.ts';

const inspect: typeof import('./inspect.ts').inspect = (...args) => library('node/inspect.ts').inspect(...args);
const formatWithOptions: typeof import('./inspect.ts').formatWithOptions = (...args) => library('node/inspect.ts').formatWithOptions(...args);

const N = globalThis.__blinkrun;

export class Console {
  _out: any;
  _err: any;
  _indent = '';
  _counts = new Map<string, number>();
  _timers = new Map<string, number>();
  constructor(out?: any, err?: any) {
    if (out && !out.write) ({ stdout: out, stderr: err } = out);
    this._out = out;
    this._err = err ?? out;
    // Taken apart and passed on as plain functions all the time.
    for (const name of Object.getOwnPropertyNames(Console.prototype)) if (name !== 'constructor' && name[0] !== '_') Object.defineProperty(this, name, { value: (this as any)[name].bind(this), writable: true, configurable: true, enumerable: true });
  }
  _print(error: boolean, args: any[]) {
    const stream = error ? this._err ?? process.stderr : this._out ?? process.stdout;
    let text = args.every(arg => typeof arg === 'string') && !args[0]?.includes('%') ? args.join(' ') : formatWithOptions({ colors: process.env.FORCE_COLOR !== undefined ? !['0', 'false'].includes(process.env.FORCE_COLOR) : !!stream.isTTY && !process.env.NO_COLOR }, ...args);
    if (this._indent) text = this._indent + text.replaceAll('\n', '\n' + this._indent);
    stream.write(text + '\n');
  }
  log(...args: any[]) { this._print(false, args); }
  info(...args: any[]) { this._print(false, args); }
  debug(...args: any[]) { this._print(false, args); }
  error(...args: any[]) { this._print(true, args); }
  warn(...args: any[]) { this._print(true, args); }
  trace(...args: any[]) { const stack = (new Error().stack ?? '').split('\n').slice(2).join('\n'); this._print(true, [`Trace${args.length ? ': ' + formatWithOptions({}, ...args) : ''}\n${stack}`]); }
  dir(value: any, options?: any) { this._print(false, [inspect(value, { customInspect: false, ...options })]); }
  dirxml(...args: any[]) { this._print(false, args); }
  assert(value: any, ...args: any[]) { if (!value) this._print(true, typeof args[0] === 'string' ? [`Assertion failed: ${args[0]}`, ...args.slice(1)] : ['Assertion failed', ...args]); }
  count(label: any = 'default') { const n = (this._counts.get(`${label}`) ?? 0) + 1; this._counts.set(`${label}`, n); this._print(false, [`${label}: ${n}`]); }
  countReset(label: any = 'default') { this._counts.delete(`${label}`); }
  time(label: any = 'default') { this._timers.set(`${label}`, N.now()); }
  _elapsed(label: string) { const ms = N.now() - (this._timers.get(label) ?? N.now()); return ms >= 1000 ? `${(ms / 1000).toFixed(3)}s` : `${+ms.toFixed(3)}ms`; }
  timeEnd(label: any = 'default') { this.timeLog(label); this._timers.delete(`${label}`); }
  timeLog(label: any = 'default', ...args: any[]) { this._print(false, [`${label}: ${this._elapsed(`${label}`)}`, ...args]); }
  timeStamp() {}
  profile() {}
  profileEnd() {}
  group(...args: any[]) { if (args.length) this._print(false, args); this._indent += '  '; }
  groupCollapsed(...args: any[]) { this.group(...args); }
  groupEnd() { this._indent = this._indent.slice(2); }
  clear() {}
  table(data: any, columns?: string[]) {
    if (data === null || typeof data !== 'object') return this.log(data);
    const rows: [string, any][] = data instanceof Map ? [...data].map(([k, v]: any, i) => [String(i), { Key: k, Values: v }]) : Array.isArray(data) ? data.map((v, i) => [String(i), v]) : Object.entries(data);
    const names: string[] = columns ?? [];
    let values = false;
    for (const [, row] of rows) if (row !== null && typeof row === 'object') { if (!columns) for (const key of Object.keys(row)) if (!names.includes(key)) names.push(key); } else values = true;
    const head = ['(index)', ...names, ...(values ? ['Values'] : [])];
    const show = (value: any) => inspect(value, { depth: 0, breakLength: Infinity });
    const body = rows.map(([index, row]) => [index, ...names.map(name => (row !== null && typeof row === 'object' && Object.hasOwn(row, name) ? show(row[name]) : '')), ...(values ? [row !== null && typeof row === 'object' ? '' : show(row)] : [])]);
    const widths = head.map((title, i) => Math.max(title.length, ...body.map(row => row[i].length)) + 2);
    const line = (cells: string[]) => '│' + cells.map((cell, i) => ' ' + cell.padEnd(widths[i] - 1)).join('│') + '│';
    const rule = (a: string, b: string, c: string) => a + widths.map(width => '─'.repeat(width)).join(b) + c;
    this.log([rule('┌', '┬', '┐'), line(head), rule('├', '┼', '┤'), ...body.map(line), rule('└', '┴', '┘')].join('\n'));
  }
}
const console: any = new Console();
console.Console = Console;
export default console;
