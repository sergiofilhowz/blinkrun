import { Buffer, wrap } from './buffer.ts';
import { bindContext } from './async_hooks.ts';
import { networkError, systemError } from './errors.ts';
import { EventEmitter } from './events.ts';
import { toBytes } from './fs.ts';
import { Readable, Writable } from './stream.ts';

const native = globalThis.__blinkrun.process;
function prepare(file: string, args: any, options: any): any {
  if (!Array.isArray(args)) { options = args; args = []; }
  options ??= {};
  args = args.map(String);
  if (options.shell) { args = ['-c', [file, ...args].join(' ')]; file = typeof options.shell === 'string' ? options.shell : '/bin/sh'; }
  const env: any = {};
  for (const [key, value] of Object.entries(options.env ?? (globalThis as any).process.env)) if (value !== undefined) env[key] = `${value}`;
  let stdio = options.stdio ?? 'pipe';
  stdio = (typeof stdio === 'string' ? [stdio, stdio, stdio] : [...stdio]).map((s: any, fd: number) => (s === undefined || s === null || s === 'overlapped' ? 'pipe' : s === fd || s?.fd === fd || s === (globalThis as any).process.stdout ? 'inherit' : ['pipe', 'inherit', 'ignore'].includes(s) ? s : 'ignore'));
  const cwd = options.cwd?.href ? globalThis.__blinkrun.requireModule('blinkrun:node/url.ts').fileURLToPath(options.cwd) : options.cwd;
  return [{ file: String(file), args, cwd, env, stdio, detached: options.detached }, options];
}

export class ChildProcess extends (EventEmitter as any) {
  pid?: number; exitCode: number | null = null; signalCode: string | null = null; killed = false; connected = false; spawnfile = ''; spawnargs: string[] = []; stdin: any = null; stdout: any = null; stderr: any = null; stdio: any[] = [];
  _id = 0;
  _start(spec: any, options: any) {
    this.spawnfile = spec.file;
    this.spawnargs = [spec.file, ...spec.args];
    let open = 0, exited = false;
    const finish = () => { if (exited && open === 0) this.emit('close', this.exitCode, this.signalCode); };
    this.stdio = spec.stdio.map((kind: string, fd: number) => {
      if (kind !== 'pipe') return null;
      if (fd === 0) return new (Writable as any)({ write: (chunk: any, _: any, done: any) => { if (this._id) native.writeStdin(this._id, chunk); done(); }, final: (done: any) => { if (this._id) native.closeStdin(this._id); done(); } });
      open++;
      const stream = new (Readable as any)({ read() {} });
      stream.once('close', () => { open--; finish(); });
      return stream;
    });
    [this.stdin, this.stdout, this.stderr] = this.stdio;
    const started = native.spawn(spec, bindContext((event: string, data: any) => {
      if (event === 'data') this.stdio[data.fd]?.push(wrap(data.data));
      else if (event === 'end') { const stream = this.stdio[data.fd]; stream?.push(null); if (stream && stream.readableFlowing === null) stream.resume(); }
      else if (event === 'error') { const error = networkError(data, `spawn ${spec.file}`); error.path = spec.file; error.spawnargs = spec.args; error.message = `spawn ${spec.file} ${data.code}`; this.exitCode = -2; for (const s of this.stdio) if (s) s.destroy(); this.emit('error', error); }
      else { this.exitCode = data.code; this.signalCode = data.signal; exited = true; this.stdin?.destroy(); this.emit('exit', data.code, data.signal); finish(); }
    }));
    this._id = started.process;
    this.pid = started.pid || undefined;
    if (this.pid) queueMicrotask(() => this.emit('spawn'));
    if (options.timeout) { const timer = setTimeout(() => this.kill(options.killSignal), options.timeout); this.once('exit', () => clearTimeout(timer)); }
    options.signal?.addEventListener('abort', () => { this.kill(options.killSignal); this.emit('error', Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR' })); }, { once: true });
    return this;
  }
  kill(signal: any = 'SIGTERM') { if (!this.pid || this.exitCode !== null || this.signalCode) return false; try { native.kill(this.pid, signal); if (signal !== 0) this.killed = true; return true; } catch { return false; } }
  ref() { return this; }
  unref() { return this; }
  disconnect() {}
  send() { return false; }
}
export function spawn(file: string, args?: any, options?: any): any { const [spec, opts] = prepare(file, args, options); return new ChildProcess()._start(spec, opts); }
export function execFile(file: string, ...rest: any[]): any {
  const callback = typeof rest.at(-1) === 'function' ? rest.pop() : undefined;
  const [spec, options] = prepare(file, rest[0], rest[1]);
  const child = new ChildProcess()._start(spec, options), out: any[] = [], err: any[] = [];
  child.stdout?.on('data', (d: any) => out.push(d));
  child.stderr?.on('data', (d: any) => err.push(d));
  let failed: any;
  const text = (parts: any[]) => { const all = Buffer.concat(parts); return options.encoding === 'buffer' || options.encoding === null ? all : all.toString(options.encoding ?? 'utf8'); };
  const done = (code: any, signal: any) => {
    const command = [file, ...(Array.isArray(rest[0]) ? rest[0] : [])].join(' ');
    let error: any = failed ?? null;
    if (!error && (code || signal)) error = Object.assign(new Error(`Command failed: ${command}\n${Buffer.concat(err)}`), { code, killed: child.killed, signal, cmd: command });
    callback?.(error, text(out), text(err));
  };
  child.once('error', (error: any) => { failed = error; done(null, null); });
  child.once('close', (code: any, signal: any) => { if (!failed) done(code, signal); });
  return child;
}
export const exec = (command: string, ...rest: any[]) => { const callback = typeof rest.at(-1) === 'function' ? rest.pop() : undefined; return execFile(command, [], { ...rest[0], shell: rest[0]?.shell ?? true }, callback); };
const promised = (run: any) => (...args: any[]) => { let child: any; const promise: any = new Promise((resolve, reject) => { child = run(...args, (error: any, stdout: any, stderr: any) => (error ? reject(Object.assign(error, { stdout, stderr })) : resolve({ stdout, stderr }))); }); promise.child = child; return promise; };
Object.defineProperty(execFile, Symbol.for('nodejs.util.promisify.custom'), { value: promised(execFile) });
Object.defineProperty(exec, Symbol.for('nodejs.util.promisify.custom'), { value: promised(exec) });

export function spawnSync(file: string, args?: any, options?: any): any {
  const [spec, opts] = prepare(file, args, options);
  const result = native.spawnSync({ ...spec, input: opts.input === undefined ? undefined : toBytes(opts.input), timeout: opts.timeout, killSignal: opts.killSignal });
  const decode = (data: any) => (data === null ? null : opts.encoding && opts.encoding !== 'buffer' ? wrap(data).toString(opts.encoding) : wrap(data));
  const output = result.output.map(decode);
  const answer: any = { pid: result.pid, output, stdout: output[1] ?? null, stderr: output[2] ?? null, status: result.status, signal: result.signal };
  if (result.error) { answer.error = systemError(result.error, `spawnSync ${file}`); answer.error.message = `spawnSync ${file} ${result.error.code}`; }
  return answer;
}
function checked(result: any, command: string, options: any) {
  if (options?.stdio === undefined && result.stderr?.length) (globalThis as any).process.stderr.write(result.stderr);
  if (result.error) throw Object.assign(result.error, result);
  if (result.status !== 0) throw Object.assign(new Error(`Command failed: ${command}\n${result.stderr ?? ''}`), result);
  return result.stdout;
}
export const execFileSync = (file: string, args?: any, options?: any) => { if (!Array.isArray(args)) { options = args; args = []; } return checked(spawnSync(file, args, options), [file, ...args].join(' '), options); };
export const execSync = (command: string, options?: any) => checked(spawnSync(command, [], { ...options, shell: options?.shell ?? true }), command, options);
export const fork = () => { throw new Error('child_process.fork is not there in Blinkrun'); };
export default { ChildProcess, spawn, execFile, exec, spawnSync, execFileSync, execSync, fork };
