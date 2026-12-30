import { wrap } from './buffer.ts';
import { bindContext } from './async_hooks.ts';
import { argumentError, codeError, describeValue, library, networkError } from './errors.ts';
import { EventEmitter } from './events.ts';
import { Duplex } from './stream.ts';
import { nextTick } from './timers.ts';

const native = globalThis.__blinkrun.net;

export const isIPv4 = (text: any) => typeof text === 'string' && /^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)(\.(?!$)|$)){4}$/.test(text);
export const isIPv6 = (text: any) => typeof text === 'string' && text.includes(':') && globalThis.__blinkrun.url.parse(`http://[${text.replace(/%.*$/, '')}]/`) !== null;
export const isIP = (text: any) => (isIPv4(text) ? 4 : isIPv6(text) ? 6 : 0);

/** A number within a string is a port too; any other text is the path of a socket. */
const isPath = (value: any) => typeof value === 'string' && !(+value >= 0);
function portOf(value: any, name: string): number {
  if ((typeof value === 'string' && !value.trim()) || +value !== +value >>> 0 || +value > 65535) throw codeError(RangeError, 'ERR_SOCKET_BAD_PORT', `${name} should be >= 0 and < 65536.${describeValue(value)}.`);
  return +value;
}

export class Socket extends (Duplex as any) {
  _id = 0; connecting = false; pending = true; bytesRead = 0; bytesWritten = 0; timeout = 0; _timer: any; _drained: any = null; _tls: any = null; _target: any = null;
  remoteAddress?: string; remotePort?: number; remoteFamily?: string; localAddress?: string; localPort?: number;
  constructor(options: any = {}) {
    super({ allowHalfOpen: false, ...options, signal: undefined, read: undefined, write: undefined, emitClose: true });
    // Everything waits until there is a connection.
    this._constructing = true;
    options.signal?.addEventListener('abort', () => this.destroy(), { once: true });
  }
  get readyState() { return this.connecting ? 'opening' : this.destroyed ? 'closed' : this.readable && this.writable ? 'open' : this.readable ? 'readOnly' : 'writeOnly'; }
  connect(...args: any[]) {
    const callback = typeof args.at(-1) === 'function' ? args.pop() : undefined;
    let options = args[0];
    if (Array.isArray(options)) options = options[0];
    if (!options || typeof options !== 'object') options = isPath(options) ? { path: options } : { port: options, host: args[1] };
    let port: number | undefined;
    if (!options.path) {
      if (options.port === undefined) throw codeError(TypeError, 'ERR_MISSING_ARGS', 'The "options" or "port" or "path" argument must be specified');
      if (typeof options.port !== 'number' && typeof options.port !== 'string') throw argumentError('options.port', 'one of type number or string', options.port);
      port = portOf(options.port, 'Port');
    }
    if (callback) this.once(this._tls ? 'secureConnect' : 'connect', callback);
    this.connecting = true;
    this._target = options;
    const event = bindContext((name: string, data: any) => this._onEvent(name, data));
    this._id = native.connect({ host: options.path ? undefined : options.host ?? 'localhost', port, path: options.path, tls: this._tls ?? undefined }, event);
    return this;
  }
  _onEvent(name: string, data: any) {
    this._touch();
    switch (name) {
      case 'connect':
        this.connecting = this.pending = false;
        this.remoteAddress = data.address;
        this.remotePort = data.port;
        this.remoteFamily = isIPv6(data.address) ? 'IPv6' : 'IPv4';
        this.localAddress = data.localAddress;
        this.localPort = data.localPort;
        if (!this._tls) this._open();
        this.emit('connect');
        this.emit('ready');
        break;
      case 'secure': this._onSecure?.(data); break;
      case 'data':
        this.bytesRead += data.length;
        if (!this.push(wrap(data)) && !this._paused) { this._paused = true; native.pause(this._id, true); }
        break;
      case 'end': this.push(null); if (!this.allowHalfOpen) this.end(); break;
      case 'drain': { const done = this._drained; this._drained = null; done?.(); break; }
      case 'error': {
        const { host, port, path } = this._target ?? {};
        const syscall = this.connecting ? (data.code === 'ENOTFOUND' || data.code === 'EAI_AGAIN' ? 'getaddrinfo' : 'connect') : 'read';
        this.connecting = false;
        this.destroy(data.code && !this._tls?.failed ? networkError(data, syscall, syscall === 'read' ? undefined : syscall === 'getaddrinfo' ? host : data.address ?? path ?? host, syscall === 'connect' && !path ? +port : undefined) : networkError(data, 'connect'));
        break;
      }
      case 'close': this._id = 0; if (!this.destroyed) this.destroy(); break;
    }
  }
  _open() { this._constructing = false; this.cork(); this.uncork(); }
  _read() { this._reading = false; if (this._paused) { this._paused = false; if (this._id) native.pause(this._id, false); } }
  _write(chunk: any, encoding: any, callback: any) { this._writev([{ chunk, encoding }], callback); }
  _writev(chunks: any[], callback: any) {
    this._touch();
    let room = true;
    for (const { chunk, encoding } of chunks) {
      const data = typeof chunk === 'string' ? globalThis.__blinkrun.text.encode(chunk, encoding) : chunk;
      this.bytesWritten += data.length;
      if (!this._id) return callback(networkError({ code: 'EPIPE' }, 'write'));
      room = native.write(this._id, data);
    }
    if (room) callback(); else this._drained = callback;
  }
  _final(callback: any) { if (this._id) native.end(this._id); callback(); }
  _destroy(error: any, callback: any) { clearTimeout(this._timer); if (this._id) native.destroy(this._id); this._id = 0; const done = this._drained; this._drained = null; done?.(error ?? networkError({ code: 'ECANCELED' }, 'write')); callback(error); }
  destroySoon() { this.writable ? this.end(() => this.destroy()) : this.destroy(); }
  resetAndDestroy() { return this.destroy(); }
  _touch() { if (this.timeout) { clearTimeout(this._timer); this._timer = setTimeout(() => this.emit('timeout'), this.timeout); } }
  setTimeout(ms: number, callback?: any) { this.timeout = ms; clearTimeout(this._timer); if (callback) this.once('timeout', callback); this._touch(); return this; }
  setNoDelay(on = true) { if (this._id) native.option(this._id, 'noDelay', on); return this; }
  setKeepAlive(on = false, delay = 0) { if (this._id) native.option(this._id, 'keepAlive', on ? delay || true : false); return this; }
  address() { return { address: this.localAddress, port: this.localPort, family: isIPv6(this.localAddress) ? 'IPv6' : 'IPv4' }; }
  ref() { return this; }
  unref() { return this; }
}
export function connect(...args: any[]): any {
  const options = (typeof args[0] === 'object' && args[0]) || {};
  const socket = new Socket(options);
  if (options.timeout) socket.setTimeout(options.timeout);
  return socket.connect(...args);
}
export const createConnection = connect;

export class Server extends (EventEmitter as any) {
  listening = false; _id = 0; _address: any = null; _sockets = new Set<any>(); _options: any;
  constructor(options?: any, listener?: any) { super(); if (typeof options === 'function') { listener = options; options = {}; } this._options = options ?? {}; if (listener) this.on('connection', listener); }
  listen(...args: any[]) {
    const callback = typeof args.at(-1) === 'function' ? args.pop() : undefined;
    const options = typeof args[0] === 'object' && args[0] ? args[0] : isPath(args[0]) ? { path: args[0] } : { port: args[0], host: typeof args[1] === 'string' ? args[1] : undefined };
    let port: number | undefined;
    if (!options.path) {
      if (options.port != null && typeof options.port !== 'number' && typeof options.port !== 'string') throw codeError(TypeError, 'ERR_INVALID_ARG_VALUE', `The argument 'options' is invalid. Received ${library('node/inspect.ts').inspect(options)}`);
      port = portOf(options.port ?? 0, 'options.port');
    }
    if (callback) this.once('listening', callback);
    this._id = native.listen({ host: options.host, port, path: options.path }, bindContext((name: string, data: any) => {
      if (name === 'listening') { this.listening = true; this._address = options.path ?? { address: data.address, port: data.port, family: isIPv6(data.address) ? 'IPv6' : 'IPv4' }; this.emit('listening'); }
      else if (name === 'error') this.emit('error', networkError(data, 'listen', options.host ?? '::', port));
      else if (name === 'close') this.emit('close');
      else {
        const socket = new Socket({ allowHalfOpen: this._options.allowHalfOpen });
        socket._id = data.socket;
        socket.pending = false;
        socket.remoteAddress = data.address;
        socket.remotePort = data.port;
        socket._open();
        native.accept(data.socket, bindContext((event: string, value: any) => socket._onEvent(event, value)));
        this._sockets.add(socket);
        socket.once('close', () => this._sockets.delete(socket));
        this.emit('connection', socket);
      }
    }));
    return this;
  }
  address() { return this._address; }
  close(callback?: any) {
    if (callback) { if (this.listening) this.once('close', () => callback()); else nextTick(callback, Object.assign(new Error('Server is not running.'), { code: 'ERR_SERVER_NOT_RUNNING' })); }
    if (this.listening) { this.listening = false; this._address = null; native.closeServer(this._id); }
    return this;
  }
  getConnections(callback: any) { nextTick(callback, null, this._sockets.size); }
  ref() { return this; }
  unref() { return this; }
}
export const createServer = (options?: any, listener?: any) => new Server(options, listener);
export const Stream = Socket;
export const setDefaultAutoSelectFamily = () => {}, getDefaultAutoSelectFamily = () => true;
export default { Socket, Stream, Server, connect, createConnection, createServer, isIP, isIPv4, isIPv6, setDefaultAutoSelectFamily, getDefaultAutoSelectFamily };
