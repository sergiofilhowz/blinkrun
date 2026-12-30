import { EventEmitter } from './events.ts';
import { codeError } from './errors.ts';
import { nextTick } from './timers.ts';

const N = globalThis.__blinkrun, native = N.process;
export const nodeVersion = 'v24.13.0';

/** stdout and stderr: always writable, nothing buffered. The worker sends what is written to the main process by `setOutput`. */
let output = (fd: number, data: any) => native.write(fd, data);
export const setOutput = (next: (fd: number, data: any) => void) => { output = next; };
class Output extends (EventEmitter as any) {
  fd: number;
  writable = true;
  writableLength = 0;
  destroyed = false;
  constructor(fd: number) { super(); this.fd = fd; }
  write(data: any, encoding?: any, callback?: any) {
    if (typeof encoding === 'function') callback = encoding;
    else if (typeof data === 'string' && encoding && !/^utf-?8$/i.test(encoding)) data = N.text.encode(data, encoding);
    output(this.fd, data);
    if (callback) nextTick(callback);
    return true;
  }
  end(data?: any, encoding?: any, callback?: any) { if (data !== undefined && typeof data !== 'function') this.write(data, encoding); const done = [data, encoding, callback].find(f => typeof f === 'function'); if (done) nextTick(done); return this; }
  cork() {}
  uncork() {}
  destroy() { return this; }
  get isTTY() { return native.isTTY(this.fd); }
  get columns() { return native.columns(this.fd) || undefined; }
  get rows() { return this.isTTY ? native.rows?.(this.fd) || 24 : undefined; }
  getWindowSize() { return [this.columns, this.rows]; }
  getColorDepth() { return this.isTTY ? 24 : 1; }
  hasColors(count = 16) { return this.isTTY && count <= 2 ** 24; }
  cursorTo(x: number, y?: any) { return this.write(typeof y === 'number' ? `\u001b[${y + 1};${x + 1}H` : `\u001b[${x + 1}G`); }
  moveCursor(dx: number, dy: number) { return this.write((dx ? `\u001b[${Math.abs(dx)}${dx > 0 ? 'C' : 'D'}` : '') + (dy ? `\u001b[${Math.abs(dy)}${dy > 0 ? 'B' : 'A'}` : '')); }
  clearLine(direction: number) { return this.write(direction < 0 ? '\u001b[1K' : direction > 0 ? '\u001b[0K' : '\u001b[2K'); }
}
/** Specs have no input: it is at its end. */
class Input extends (EventEmitter as any) {
  fd = 0;
  readable = false;
  get isTTY() { return native.isTTY(0); }
  on(name: string, listener: any) { super.on(name, listener); if (name === 'end') nextTick(() => this.emit('end')); return this; }
  read() { return null; }
  setEncoding() { return this; }
  setRawMode() { return this; }
  resume() { return this; }
  pause() { return this; }
  ref() { return this; }
  unref() { return this; }
}

const process: any = new (EventEmitter as any)();
const env = new Proxy({ ...native.env }, {
  set(target, key, value) { if (typeof key === 'symbol') throw new TypeError('Cannot convert a Symbol value to a string'); target[key] = `${value}`; return true; },
  defineProperty(target, key, descriptor) { return Reflect.defineProperty(target, key, 'value' in descriptor ? { ...descriptor, value: `${descriptor.value}` } : descriptor); },
});
let exiting = false;
const warnings = new Set<string>();
const started = { stdout: null as any, stderr: null as any, stdin: null as any };
const hrtime: any = (before?: [number, number]) => {
  const now = N.now(), seconds = Math.floor(now / 1000), nanos = Math.round((now % 1000) * 1e6);
  if (!before) return [seconds, nanos];
  const s = seconds - before[0], n = nanos - before[1];
  return n < 0 ? [s - 1, n + 1e9] : [s, n];
};
hrtime.bigint = () => BigInt(Math.round(N.now() * 1e6));

Object.defineProperties(process, Object.getOwnPropertyDescriptors({
  title: 'blinkrun',
  version: nodeVersion,
  versions: { node: nodeVersion.slice(1), v8: '14.5.0', blinkrun: N.version, modules: '137' },
  release: { name: 'node' },
  arch: native.arch,
  platform: native.platform,
  pid: native.pid,
  ppid: native.ppid,
  execPath: native.execPath,
  execArgv: [],
  argv: [native.execPath, ...native.argv.slice(1)],
  argv0: 'blinkrun',
  env,
  config: { variables: {}, target_defaults: {} },
  features: { inspector: false, typescript: 'strip', require_module: true },
  exitCode: undefined as any,
  allowedNodeEnvironmentFlags: new Set(),
  report: undefined,
  get stdout() { return (started.stdout ??= new Output(1)); },
  get stderr() { return (started.stderr ??= new Output(2)); },
  get stdin() { return (started.stdin ??= new Input()); },
  cwd: () => native.cwd(),
  chdir: (path: string) => native.chdir(path),
  umask: () => 0o22,
  uptime: () => N.now() / 1000,
  hrtime,
  nextTick,
  getuid: () => native.user.uid,
  geteuid: () => native.user.uid,
  getgid: () => native.user.gid,
  getegid: () => native.user.gid,
  memoryUsage: Object.assign(() => { const { rss, heapUsed } = native.usage(); return { rss, heapTotal: heapUsed, heapUsed, external: 0, arrayBuffers: 0 }; }, { rss: () => native.usage().rss }),
  cpuUsage: (before?: any) => { const { userCpu, systemCpu } = native.usage(); return { user: userCpu - (before?.user ?? 0), system: systemCpu - (before?.system ?? 0) }; },
  resourceUsage: () => { const { userCpu, systemCpu, rss } = native.usage(); return { userCPUTime: userCpu, systemCPUTime: systemCpu, maxRSS: rss / 1024 }; },
  availableMemory: () => native.memory.free,
  constrainedMemory: () => native.memory.total,
  getActiveResourcesInfo: () => [],
  setUncaughtExceptionCaptureCallback: () => {},
  hasUncaughtExceptionCaptureCallback: () => false,
  binding: () => { throw new Error('No such module'); },
  getBuiltinModule: (name: string) => N.requireModule('blinkrun:node/loader.ts').builtin(name),
  exit(code?: any) {
    if (code !== undefined) process.exitCode = code;
    if (!exiting) { exiting = true; process.emit('exit', process.exitCode ?? 0); }
    native.exit(Number(process.exitCode ?? 0));
    throw new Error('process.exit');
  },
  reallyExit: (code: number) => native.exit(code),
  abort: () => native.exit(134),
  kill(pid: number, signal: any = 'SIGTERM') {
    try { native.kill(pid, signal); } catch (failure: any) { throw Object.assign(codeError(Error, failure.code ?? 'ESRCH', `kill ${failure.code ?? 'ESRCH'}`), { syscall: 'kill' }); }
    return true;
  },
  emitWarning(warning: any, type?: any, code?: any) {
    if (typeof type === 'object' && type) ({ type, code } = type);
    if (typeof warning === 'string') { const text = warning; warning = new Error(text); warning.name = type ?? 'Warning'; }
    if (code) warning.code = code;
    if (process.emit('warning', warning)) return;
    const key = `${warning.code ? `[${warning.code}] ` : ''}${warning.name}: ${warning.message}`;
    if (warnings.has(key) || process.noDeprecation) return;
    warnings.add(key);
    process.stderr.write(`(node:${native.pid}) ${key}\n`);
  },
}));
Object.defineProperty(process, Symbol.toStringTag, { value: 'process', configurable: true });

const signalNames = /^SIG[A-Z0-9]+$/;
native.onSignal = (signal: string) => process.emit(signal, signal);
void signalNames;

/** For N.onError: what Node does with an error no one caught. */
export function reportError(error: any, kind: string, promise?: any): void {
  if (kind === 'unhandledRejection' ? process.emit('unhandledRejection', error, promise) : process.emit('uncaughtException', error, 'uncaughtException')) return;
  if (kind === 'unhandledRejection' && process.emit('uncaughtException', error, 'unhandledRejection')) return;
  native.write(2, `Uncaught ${N.requireModule('blinkrun:node/inspect.ts').inspect(error)}\n\n`);
  native.exit(1);
}
export default process;
