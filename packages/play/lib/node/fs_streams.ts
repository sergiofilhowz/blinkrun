import fs from './fs.ts';
import { Readable, Writable } from './stream.ts';
import { Buffer } from './buffer.ts';

export class ReadStream extends (Readable as any) {
  path: any; fd: number; bytesRead = 0;
  constructor(path: any, options: any = {}) {
    if (typeof options === 'string') options = { encoding: options };
    super({ highWaterMark: 65536, ...options, construct: undefined });
    this.path = path;
    this.fd = options.fd?.fd ?? options.fd ?? -1;
    this._at = options.start;
    this._end = options.end ?? Infinity;
    this._keep = options.autoClose === false;
    this._constructing = true;
    queueMicrotask(() => {
      try { if (this.fd < 0) this.fd = fs.openSync(path, options.flags ?? 'r'); } catch (error) { this._constructing = false; return this.destroy(error); }
      this._constructing = false;
      this.emit('open', this.fd);
      this.emit('ready');
      this.read(0);
    });
  }
  _read(n: number) {
    try {
      const want = Math.min(n, this._end - (this._at ?? this.bytesRead) + 1);
      if (want <= 0) return void this.push(null);
      const buffer = Buffer.alloc(want), got = fs.readSync(this.fd, buffer, 0, want, this._at);
      if (this._at !== undefined) this._at += got;
      this.bytesRead += got;
      this.push(got ? buffer.subarray(0, got) : null);
    } catch (error) { this.destroy(error); }
  }
  _destroy(error: any, callback: any) { if (this.fd >= 0 && !this._keep) { try { fs.closeSync(this.fd); } catch {} this.fd = -1; } callback(error); }
  close(callback?: any) { if (callback) this.once('close', callback); this.destroy(); }
}
export class WriteStream extends (Writable as any) {
  path: any; fd: number; bytesWritten = 0;
  constructor(path: any, options: any = {}) {
    if (typeof options === 'string') options = { encoding: options };
    super({ ...options, construct: undefined });
    this.path = path;
    this.fd = options.fd?.fd ?? options.fd ?? -1;
    this._at = options.start;
    this._constructing = true;
    queueMicrotask(() => {
      this._constructing = false;
      try { if (this.fd < 0) this.fd = fs.openSync(path, options.flags ?? 'w', options.mode); } catch (error) { return this.destroy(error); }
      this.emit('open', this.fd);
      this.emit('ready');
      this.cork();
      this.uncork();
    });
  }
  get pending() { return this.fd < 0; }
  _write(chunk: any, _: any, callback: any) {
    try {
      for (let at = 0; at < chunk.length; ) { const n = fs.writeSync(this.fd, chunk, at, chunk.length - at, this._at); at += n; if (this._at !== undefined) this._at += n; this.bytesWritten += n; }
      callback();
    } catch (error) { callback(error); }
  }
  _destroy(error: any, callback: any) { if (this.fd >= 0) { try { fs.closeSync(this.fd); } catch {} this.fd = -1; } callback(error); }
  close(callback?: any) { if (callback) this.once('close', callback); this.end(); }
}
export const createReadStream = (path: any, options?: any) => new ReadStream(path, options);
export const createWriteStream = (path: any, options?: any) => new WriteStream(path, options);
