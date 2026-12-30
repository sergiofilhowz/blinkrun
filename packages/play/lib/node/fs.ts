import { Buffer, wrap } from './buffer.ts';
import { argumentError, codeError, library, systemError } from './errors.ts';
import { fileURLToPath } from './url.ts';
import { nextTick } from './timers.ts';

const N = globalThis.__blinkrun, native = N.fs;

export const constants: any = {
  F_OK: 0, R_OK: 4, W_OK: 2, X_OK: 1, COPYFILE_EXCL: 1, COPYFILE_FICLONE: 2, COPYFILE_FICLONE_FORCE: 4,
  O_RDONLY: 0, O_WRONLY: 1, O_RDWR: 2, O_CREAT: 64, O_EXCL: 128, O_NOCTTY: 256, O_TRUNC: 512, O_APPEND: 1024, O_DIRECTORY: 65536, O_NOFOLLOW: 131072, O_SYNC: 1052672, O_NONBLOCK: 2048,
  S_IFMT: 61440, S_IFREG: 32768, S_IFDIR: 16384, S_IFCHR: 8192, S_IFBLK: 24576, S_IFIFO: 4096, S_IFLNK: 40960, S_IFSOCK: 49152,
  S_IRWXU: 448, S_IRUSR: 256, S_IWUSR: 128, S_IXUSR: 64, S_IRWXG: 56, S_IRGRP: 32, S_IWGRP: 16, S_IXGRP: 8, S_IRWXO: 7, S_IROTH: 4, S_IWOTH: 2, S_IXOTH: 1,
};

function pathText(path: any, name = 'path'): string {
  if (typeof path === 'string') return path;
  if (path instanceof Uint8Array) return N.text.decode(path, 'utf8');
  if (path?.href && path.protocol) return fileURLToPath(path);
  throw argumentError(name, 'of type string or an instance of Buffer or URL', path);
}
function attempt<T>(syscall: string, path: string | undefined, run: () => T, dest?: string): T {
  try { return run(); } catch (failure: any) { throw systemError(failure, syscall, path, dest); }
}
const encodingOf = (options: any): any => (typeof options === 'string' ? options : options?.encoding ?? null);
const parseMode = (mode: any, normal: number): number => (mode === undefined || mode === null ? normal : typeof mode === 'string' ? parseInt(mode, 8) : mode);
function flagText(flags: any, normal: string): string {
  if (flags === undefined || flags === null) return normal;
  if (typeof flags === 'string') return flags.replace('s', '').replace('b', '');
  const access = flags & 3;
  if (flags & 1024) return (flags & 128 ? 'ax' : 'a') + (access === 2 ? '+' : '');
  if (flags & 512 || flags & 64) return (flags & 128 ? 'wx' : 'w') + (access === 2 ? '+' : '');
  return access === 0 ? 'r' : 'r+';
}
export function toBytes(data: any, encoding?: any): any {
  if (typeof data === 'string') return N.text.encode(data, encoding && encoding !== 'utf-8' ? (Buffer.isEncoding(encoding) ? encoding : 'utf8') : 'utf8');
  if (data instanceof Uint8Array) return data;
  if (ArrayBuffer.isView(data)) return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
  if (data instanceof ArrayBuffer) return new Uint8Array(data);
  throw argumentError('data', 'of type string or an instance of Buffer, TypedArray, or DataView', data);
}

const kindMask = 61440;
class Kind {
  _mode: number;
  constructor(mode: number) { Object.defineProperty(this, '_mode', { value: mode }); this._mode = mode; }
  isFile() { return (this._mode & kindMask) === 32768; }
  isDirectory() { return (this._mode & kindMask) === 16384; }
  isSymbolicLink() { return (this._mode & kindMask) === 40960; }
  isSocket() { return (this._mode & kindMask) === 49152; }
  isFIFO() { return (this._mode & kindMask) === 4096; }
  isCharacterDevice() { return (this._mode & kindMask) === 8192; }
  isBlockDevice() { return (this._mode & kindMask) === 24576; }
}
export class Stats extends Kind {
  [key: string]: any;
  constructor(stat: any, bigint: boolean) {
    super(stat.mode);
    for (const key of ['dev', 'mode', 'nlink', 'uid', 'gid', 'rdev', 'blksize', 'ino', 'size', 'blocks']) this[key] = bigint ? BigInt(stat[key]) : stat[key];
    for (const key of ['atime', 'mtime', 'ctime', 'birthtime']) {
      const ms = stat[key + 'Ms'];
      this[key + 'Ms'] = bigint ? BigInt(Math.trunc(ms)) : ms;
      if (bigint) this[key + 'Ns'] = BigInt(Math.round(ms * 1e6));
      this[key] = new Date(ms);
    }
  }
}
export class Dirent extends Kind {
  name: string;
  parentPath: string;
  path: string;
  constructor(name: string, parent: string, mode: number) { super(mode); this.name = name; this.parentPath = this.path = parent; }
}

function writeAll(path: any, data: any, options: any, normal: string) {
  const bytes = toBytes(data, encodingOf(options)), flags = flagText(options?.flag, normal);
  if (typeof path === 'number') { let at = 0; while (at < bytes.length) at += native.write(path, at ? bytes.subarray(at) : bytes, -1); return; }
  const text = pathText(path);
  attempt('open', text, () => native.writeFile(text, bytes, flags, parseMode(options?.mode, 0o666)));
}
const join = (a: string, b: string) => (a.endsWith('/') ? a + b : a + '/' + b);

/** Every function that has a sync, a callback and a promise form, once. */
const sync: Record<string, any> = {
  readFile(path: any, options?: any) {
    const encoding = encodingOf(options);
    let data: any;
    if (typeof path === 'number') {
      const parts: any[] = [];
      for (let part; (part = attempt('read', undefined, () => native.read(path, 65536, -1))).length; ) parts.push(part);
      data = Buffer.concat(parts);
    } else {
      const text = pathText(path);
      try { data = native.readFile(text); } catch (failure: any) { throw failure.code === 'EISDIR' ? systemError(failure, 'read') : systemError(failure, 'open', text); }
    }
    return encoding && encoding !== 'buffer' ? (/^utf-?8$/i.test(encoding) ? N.text.decode(data, 'utf8') : wrap(data).toString(encoding)) : wrap(data);
  },
  writeFile(path: any, data: any, options?: any) { writeAll(path, data, options, 'w'); },
  appendFile(path: any, data: any, options?: any) { writeAll(path, data, options, 'a'); },
  stat(path: any, options?: any) { return statOf(pathText(path), true, 'stat', options); },
  lstat(path: any, options?: any) { return statOf(pathText(path), false, 'lstat', options); },
  fstat(fd: number, options?: any) { return new Stats(attempt('fstat', undefined, () => native.fstat(fd)), !!options?.bigint); },
  readdir(path: any, options?: any) {
    const root = pathText(path), types = !!options?.withFileTypes, out: any[] = [];
    const walk = (directory: string, prefix: string) => {
      for (const [name, mode] of attempt('scandir', directory, () => native.readdir(directory))) {
        out.push(types ? new Dirent(name, directory, mode) : prefix + name);
        if (options?.recursive && (mode & kindMask) === 16384) walk(join(directory, name), prefix + name + '/');
      }
    };
    walk(root, '');
    return encodingOf(options) === 'buffer' ? out.map(name => Buffer.from(name)) : out;
  },
  mkdir(path: any, options?: any) {
    const text = pathText(path), mode = parseMode(typeof options === 'object' ? options?.mode : options, 0o777);
    if (!options?.recursive) return attempt('mkdir', text, () => native.mkdir(text, mode));
    let first: string | undefined;
    const make = (at: string) => {
      const stat = native.stat(at, true);
      if (stat) { if ((stat.mode & kindMask) !== 16384) throw systemError({ code: at === text ? 'EEXIST' : 'ENOTDIR' }, 'mkdir', text); return; }
      const slash = at.replace(/\/+$/, '').lastIndexOf('/');
      if (slash > 0) make(at.slice(0, slash));
      try { native.mkdir(at, mode); first ??= library('node/path.ts').resolve(at); } catch (failure: any) { if (failure.code !== 'EEXIST') throw systemError(failure, 'mkdir', text); }
    };
    make(text);
    return first;
  },
  rmdir(path: any, options?: any) { const text = pathText(path); attempt('rmdir', text, () => (options?.recursive ? native.remove(text) : native.rmdir(text))); },
  unlink(path: any) { const text = pathText(path); attempt('unlink', text, () => native.unlink(text)); },
  rm(path: any, options?: any) {
    const text = pathText(path), stat = native.stat(text, false);
    if (!stat) { if (options?.force) return; throw systemError({ code: 'ENOENT' }, 'lstat', text); }
    if ((stat.mode & kindMask) === 16384 && !options?.recursive) throw Object.assign(codeError(Error, 'ERR_FS_EISDIR', `Path is a directory: rm returned EISDIR (is a directory) ${text}`), { errno: 21, syscall: 'rm', path: text });
    attempt('rm', text, () => native.remove(text));
  },
  rename(from: any, to: any) { const a = pathText(from, 'oldPath'), b = pathText(to, 'newPath'); attempt('rename', a, () => native.rename(a, b), b); },
  copyFile(from: any, to: any, mode = 0) {
    const a = pathText(from, 'src'), b = pathText(to, 'dest');
    if (mode & 1 && native.stat(b, true)) throw systemError({ code: 'EEXIST' }, 'copyfile', a, b);
    attempt('copyfile', a, () => native.copyFile(a, b), b);
  },
  cp(from: any, to: any, options?: any) {
    const a = pathText(from, 'src'), b = pathText(to, 'dest');
    if (options?.filter && !options.filter(a, b)) return;
    const stat = sync.lstat(a);
    if (stat.isDirectory()) {
      if (!options?.recursive) throw codeError(Error, 'ERR_FS_EISDIR', `Recursive option not enabled, cannot copy a directory: cp returned EISDIR (${a} is a directory (not copied)) ${a}`);
      sync.mkdir(b, { recursive: true });
      for (const [name] of native.readdir(a)) sync.cp(join(a, name), join(b, name), options);
    } else if (options?.force !== false || !native.stat(b, true)) {
      const parent = library('node/path.ts').dirname(b);
      sync.mkdir(parent, { recursive: true });
      if (stat.isSymbolicLink() && !options?.dereference) { native.remove(b); native.symlink(native.readlink(a), b); } else sync.copyFile(a, b);
    }
  },
  link(target: any, path: any) { const a = pathText(target), b = pathText(path); attempt('link', a, () => native.link(a, b), b); },
  symlink(target: any, path: any) { const a = pathText(target, 'target'), b = pathText(path); attempt('symlink', a, () => native.symlink(a, b), b); },
  readlink(path: any) { const text = pathText(path); return attempt('readlink', text, () => native.readlink(text)); },
  realpath(path: any) { const text = pathText(path); return attempt('lstat', text, () => native.realpath(text)); },
  chmod(path: any, mode: any) { const text = pathText(path); attempt('chmod', text, () => native.chmod(text, parseMode(mode, 0))); },
  fchmod() {},
  chown() {},
  lchown() {},
  utimes(path: any, atime: any, mtime: any) { const text = pathText(path); attempt('utime', text, () => native.utimes(text, millis(atime), millis(mtime))); },
  access(path: any, mode = 0) { const text = pathText(path); attempt('access', text, () => native.access(text, mode)); },
  open(path: any, flags?: any, mode?: any) { const text = pathText(path); return attempt('open', text, () => native.open(text, flagText(flags, 'r'), parseMode(mode, 0o666))); },
  close(fd: number) { attempt('close', undefined, () => native.close(fd)); },
  ftruncate(fd: number, length = 0) { attempt('ftruncate', undefined, () => native.truncate(fd, length)); },
  truncate(path: any, length = 0) { const fd = sync.open(path, 'r+'); try { native.truncate(fd, length); } finally { native.close(fd); } },
  fsync(fd: number) { attempt('fsync', undefined, () => native.fsync(fd)); },
  fdatasync(fd: number) { attempt('fdatasync', undefined, () => native.fsync(fd)); },
  mkdtemp(prefix: any) {
    for (;;) {
      const path = pathText(prefix, 'prefix') + Array.from(N.crypto.randomBytes(6), b => 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'[b % 62]).join('');
      try { native.mkdir(path, 0o700); return path; } catch (failure: any) { if (failure.code !== 'EEXIST') throw systemError(failure, 'mkdtemp', prefix + 'XXXXXX'); }
    }
  },
  statfs() { return { type: 0, bsize: 4096, blocks: 0, bfree: 0, bavail: 0, files: 0, ffree: 0 }; },
  opendir(path: any) {
    const entries = sync.readdir(path, { withFileTypes: true });
    return { path, readSync: () => entries.shift() ?? null, read: async () => entries.shift() ?? null, closeSync() {}, async close() {}, async *[Symbol.asyncIterator]() { yield* entries; } };
  },
};
const millis = (time: any) => (typeof time === 'object' ? time.getTime() : Number(time) * 1000);
function statOf(path: string, follow: boolean, syscall: string, options: any) {
  const stat = attempt(syscall, path, () => native.stat(path, follow));
  if (stat) return new Stats(stat, !!options?.bigint);
  if (options?.throwIfNoEntry === false) return undefined;
  throw systemError({ code: 'ENOENT' }, syscall, path);
}

export function readSync(fd: number, buffer: any, offset?: any, length?: any, position?: any): number {
  if (typeof offset === 'object' && offset) ({ offset, length, position } = offset);
  offset ??= 0;
  const data = attempt('read', undefined, () => native.read(fd, Math.min(length ?? Infinity, buffer.byteLength - offset), typeof position === 'number' ? position : typeof position === 'bigint' ? Number(position) : -1));
  new Uint8Array(buffer.buffer, buffer.byteOffset, buffer.byteLength).set(data, offset);
  return data.length;
}
export function writeSync(fd: number, data: any, offset?: any, length?: any, position?: any): number {
  if (typeof data === 'string') return attempt('write', undefined, () => native.write(fd, toBytes(data, length), typeof offset === 'number' ? offset : -1));
  const bytes = toBytes(data);
  offset ??= 0;
  return attempt('write', undefined, () => native.write(fd, bytes.subarray(offset, offset + (length ?? bytes.length - offset)), typeof position === 'number' ? position : -1));
}
export function read(fd: number, buffer: any, ...rest: any[]) {
  const callback = rest.pop();
  later(callback, () => readSync(fd, buffer, rest[0], rest[1], rest[2]), (n: number) => [n, buffer]);
}
export function write(fd: number, data: any, ...rest: any[]) {
  const callback = rest.pop();
  later(callback, () => writeSync(fd, data, rest[0], rest[1], rest[2]), (n: number) => [n, data]);
}
function later(callback: any, run: () => any, values: (result: any) => any[] = result => (result === undefined ? [] : [result])) {
  if (typeof callback !== 'function') throw argumentError('cb', 'of type function', callback);
  let error: any = null, result: any;
  try { result = run(); } catch (e) { error = e; }
  nextTick(() => (error ? callback(error) : callback(null, ...values(result))));
}

export function existsSync(path: any): boolean {
  try { return native.stat(pathText(path), true) !== null; } catch { return false; }
}
export const exists = (path: any, callback: any) => nextTick(callback, existsSync(path));

/** What `fs.promises.open` gives. */
class FileHandle {
  fd: number;
  constructor(fd: number) { this.fd = fd; }
  async read(buffer: any, offset?: any, length?: any, position?: any) {
    if (!ArrayBuffer.isView(buffer)) ({ buffer = Buffer.alloc(16384), offset, length, position } = buffer ?? {});
    return { bytesRead: readSync(this.fd, buffer, offset, length, position), buffer };
  }
  async write(data: any, ...rest: any[]) { return { bytesWritten: writeSync(this.fd, data, rest[0], rest[1], rest[2]), buffer: data }; }
  async readFile(options?: any) { return sync.readFile(this.fd, options); }
  async writeFile(data: any, options?: any) { writeAll(this.fd, data, options, 'w'); }
  async appendFile(data: any, options?: any) { writeAll(this.fd, data, options, 'a'); }
  async stat(options?: any) { return sync.fstat(this.fd, options); }
  async truncate(length?: number) { sync.ftruncate(this.fd, length); }
  async sync() { sync.fsync(this.fd); }
  async datasync() { sync.fsync(this.fd); }
  async chmod() {}
  async close() { if (this.fd >= 0) { native.close(this.fd); this.fd = -1; } }
  createReadStream(options?: any) { return library('node/fs_streams.ts').createReadStream('', { ...options, fd: this.fd }); }
  createWriteStream(options?: any) { return library('node/fs_streams.ts').createWriteStream('', { ...options, fd: this.fd }); }
  async *readLines() { yield* String(sync.readFile(this.fd, 'utf8')).split(/\r?\n/); }
  [(Symbol as any).asyncDispose ?? Symbol.for('nodejs.asyncDispose')]() { return this.close(); }
}

const fs: any = { constants, Stats, Dirent, existsSync, exists, readSync, writeSync, read, write };
export const promises: any = { constants };
for (const name of Object.keys(sync)) {
  const run = sync[name];
  fs[name + 'Sync'] = run;
  fs[name] = (...args: any[]) => { const callback = args.pop(); later(callback, () => run(...args)); };
  promises[name] = async (...args: any[]) => run(...args);
}
promises.open = async (path: any, flags?: any, mode?: any) => new FileHandle(sync.open(path, flags, mode));
promises.writeFile = async (path: any, data: any, options?: any) => {
  if (data?.[Symbol.asyncIterator]) { const parts: any[] = []; for await (const part of data) parts.push(typeof part === 'string' ? Buffer.from(part) : part); data = Buffer.concat(parts); }
  writeAll(path instanceof FileHandle ? path.fd : path, data, options, 'w');
};
promises.readFile = async (path: any, options?: any) => sync.readFile(path instanceof FileHandle ? path.fd : path, options);
promises.watch = () => { throw new Error('fs.watch is not there'); };
fs.realpath.native = fs.realpath;
fs.realpathSync.native = fs.realpathSync;
fs.writevSync = (fd: number, buffers: any[], position?: number) => writeSync(fd, Buffer.concat(buffers), 0, undefined, position);
fs.writev = (fd: number, buffers: any[], ...rest: any[]) => { const callback = rest.pop(); later(callback, () => fs.writevSync(fd, buffers, rest[0]), (n: number) => [n, buffers]); };
fs.createReadStream = (path: any, options?: any) => library('node/fs_streams.ts').createReadStream(path, options);
fs.createWriteStream = (path: any, options?: any) => library('node/fs_streams.ts').createWriteStream(path, options);
Object.defineProperties(fs, { ReadStream: { enumerable: true, get: () => library('node/fs_streams.ts').ReadStream }, WriteStream: { enumerable: true, get: () => library('node/fs_streams.ts').WriteStream } });
fs.watch = fs.watchFile = fs.unwatchFile = () => library('node/events.ts').default.prototype;
fs.promises = promises;
export default fs;
export const {
  readFile, readFileSync, writeFile, writeFileSync, appendFile, appendFileSync, stat, statSync, lstat, lstatSync, fstat, fstatSync, readdir, readdirSync, mkdir, mkdirSync, rmdir, rmdirSync,
  unlink, unlinkSync, rm, rmSync, rename, renameSync, copyFile, copyFileSync, cp, cpSync, link, linkSync, symlink, symlinkSync, readlink, readlinkSync, realpath, realpathSync, chmod, chmodSync,
  utimes, utimesSync, access, accessSync, open, openSync, close, closeSync, ftruncate, ftruncateSync, truncate, truncateSync, fsync, fsyncSync, mkdtemp, mkdtempSync, opendir, opendirSync,
  createReadStream, createWriteStream, watch, watchFile, unwatchFile, writev, writevSync, chown, chownSync,
} = fs;
