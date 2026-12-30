// Clients over `N.request`: the whole answer comes before `response` is told. Servers over `net`, HTTP/1.1.
import { Buffer } from './buffer.ts';
import { codeError, library, networkError } from './errors.ts';
import { EventEmitter } from './events.ts';
import { Server as NetServer } from './net.ts';
import { Readable, Writable } from './stream.ts';
import { nextTick } from './timers.ts';

const N = globalThis.__blinkrun;
export const METHODS = ['CONNECT', 'DELETE', 'GET', 'HEAD', 'OPTIONS', 'PATCH', 'POST', 'PUT', 'TRACE'];
export const STATUS_CODES: Record<number, string> = {
  100: 'Continue', 101: 'Switching Protocols', 200: 'OK', 201: 'Created', 202: 'Accepted', 203: 'Non-Authoritative Information', 204: 'No Content', 205: 'Reset Content', 206: 'Partial Content', 300: 'Multiple Choices', 301: 'Moved Permanently', 302: 'Found', 303: 'See Other', 304: 'Not Modified', 307: 'Temporary Redirect', 308: 'Permanent Redirect',
  400: 'Bad Request', 401: 'Unauthorized', 402: 'Payment Required', 403: 'Forbidden', 404: 'Not Found', 405: 'Method Not Allowed', 406: 'Not Acceptable', 408: 'Request Timeout', 409: 'Conflict', 410: 'Gone', 411: 'Length Required', 412: 'Precondition Failed', 413: 'Payload Too Large', 415: 'Unsupported Media Type', 416: 'Range Not Satisfiable', 418: "I'm a Teapot", 422: 'Unprocessable Entity', 425: 'Too Early', 426: 'Upgrade Required', 429: 'Too Many Requests',
  500: 'Internal Server Error', 501: 'Not Implemented', 502: 'Bad Gateway', 503: 'Service Unavailable', 504: 'Gateway Timeout', 505: 'HTTP Version Not Supported',
};
export class Agent extends (EventEmitter as any) { options: any; constructor(options?: any) { super(); this.options = options ?? {}; } destroy() {} }
export const globalAgent = new Agent();

export class IncomingMessage extends (Readable as any) {
  statusCode: any; statusMessage: any; headers: any = {}; rawHeaders: string[] = []; httpVersion = '1.1'; httpVersionMajor = 1; httpVersionMinor = 1; url = ''; method: any = null; socket: any; complete = false; aborted = false; trailers = {};
  constructor(socket?: any) { super({ read() {} }); this.socket = this.connection = socket; }
  _headers(list: { name: string; value: string }[]) {
    for (const { name, value } of list) {
      this.rawHeaders.push(name, value);
      const key = name.toLowerCase();
      if (key === 'set-cookie') (this.headers[key] ??= []).push(value);
      else this.headers[key] = key in this.headers && !['content-type', 'content-length', 'host', 'authorization', 'user-agent', 'location', 'etag'].includes(key) ? `${this.headers[key]}, ${value}` : this.headers[key] ?? value;
    }
  }
  setTimeout() { return this; }
  /** An error is told only to those who listen. */
  destroy(error?: any, callback?: any) { return super.destroy(this.listenerCount('error') ? error : undefined, callback); }
  _destroy(error: any, callback: any) {
    if (!this.readableEnded || !this.complete) { this.aborted = true; this.emit('aborted'); this.socket?.destroy?.(); }
    callback(error);
  }
}
function checkHeader(name: any, value: any) {
  if (typeof name !== 'string' || !/^[\w!#$%&'*+.^`|~-]+$/.test(name)) throw codeError(TypeError, 'ERR_INVALID_HTTP_TOKEN', `Header name must be a valid HTTP token ["${name}"]`);
  if (value === undefined) throw codeError(TypeError, 'ERR_HTTP_INVALID_HEADER_VALUE', `Invalid value "undefined" for header "${name}"`);
  for (const one of [value].flat()) if (/[^\t\x20-\x7e\x80-\xff]/.test(`${one}`)) throw codeError(TypeError, 'ERR_INVALID_CHAR', `Invalid character in header content ["${name}"]`);
}
/** The header table both ways of writing have. */
class Outgoing extends (Writable as any as new (options?: any) => any) {
  _table = new Map<string, [string, any]>(); headersSent = false; _parts: any[] = [];
  _unsent(what: string) { if (this.headersSent) throw codeError(Error, 'ERR_HTTP_HEADERS_SENT', `Cannot ${what} headers after they are sent to the client`); }
  setHeader(name: string, value: any) { this._unsent('set'); checkHeader(name, value); this._table.set(name.toLowerCase(), [name, value]); return this; }
  appendHeader(name: string, value: any) { const before = this.getHeader(name); return this.setHeader(name, before === undefined ? value : [before, value].flat()); }
  getHeader(name: string) { return this._table.get(name.toLowerCase())?.[1]; }
  hasHeader(name: string) { return this._table.has(name.toLowerCase()); }
  removeHeader(name: string) { this._unsent('remove'); this._table.delete(name.toLowerCase()); }
  getHeaders() { return Object.fromEntries([...this._table].map(([k, [, v]]) => [k, v])); }
  getHeaderNames() { return [...this._table.keys()]; }
  flushHeaders() {}
  get finished() { return this.writableEnded; }
  _list() { return [...this._table.values()].flatMap(([name, value]) => [value].flat().map(v => ({ name, value: String(v) }))); }
}
let lastToken = 1 << 29;
export class ClientRequest extends Outgoing {
  method: string; host: string; path: string; protocol: string; aborted = false; reusedSocket = false; socket: any = new (EventEmitter as any)(); _token = lastToken++; _options: any; _timer: any;
  constructor(options: any, callback?: any) {
    super({ autoDestroy: false });
    this._options = options;
    this.method = (options.method ?? 'GET').toUpperCase();
    this.protocol = options.protocol ?? 'http:';
    this.host = options.hostname ?? options.host ?? 'localhost';
    this.path = options.path ?? '/';
    for (const [name, value] of Array.isArray(options.headers) ? options.headers : Object.entries(options.headers ?? {})) if (value !== undefined) this.setHeader(name, value);
    if (options.auth && !this.hasHeader('authorization')) this.setHeader('Authorization', 'Basic ' + Buffer.from(options.auth).toString('base64'));
    if (callback) this.once('response', callback);
    if (options.timeout) this.setTimeout(options.timeout);
    options.signal?.addEventListener('abort', () => this.destroy(Object.assign(new Error('The operation was aborted'), { name: 'AbortError', code: 'ABORT_ERR' })), { once: true });
    queueMicrotask(() => this.emit('socket', this.socket));
  }
  _write(chunk: any, _: any, callback: any) { this._parts.push(chunk); callback(); }
  _final(callback: any) {
    callback();
    this.headersSent = true;
    const port = this._options.port ? ':' + this._options.port : '', host = this.host.includes(':') ? `[${this.host}]` : this.host;
    const body = Buffer.concat(this._parts), o = this._options, secure = this.protocol === 'https:';
    const strict = o.rejectUnauthorized ?? globalThis.process.env.NODE_TLS_REJECT_UNAUTHORIZED !== '0', tls = secure && (o.ca || o.cert || o.key || o.servername) ? library('node/tls.ts').tlsOptions(o, o.servername ?? this.host) : undefined;
    if (secure) Object.assign(this.socket, { encrypted: true, authorized: strict });
    N.request(0, { token: this._token, url: `${this.protocol}//${host}${port}${this.path}`, method: this.method, headers: this._list(), body: body.length ? body : undefined, timeout: 0, maxRedirects: -1, maxRetries: 0, ignoreHTTPSErrors: !strict, tls }).then(answer => {
      clearTimeout(this._timer);
      if (this.aborted) return;
      const message = new IncomingMessage(this.socket);
      message.statusCode = answer.status;
      message.statusMessage = answer.statusText;
      // The body comes decompressed.
      message._headers(answer.headers.filter(h => !/^(content-encoding|transfer-encoding)$/i.test(h.name)));
      message.complete = true;
      message.once('end', () => this.emit('close'));
      if (!this.emit('response', message)) message.resume();
      if (answer.body.length) message.push(answer.body);
      message.push(null);
    }, failure => { clearTimeout(this._timer); if (!this.aborted) this.destroy(failure.code ? networkError(failure, failure.code === 'ECONNRESET' ? 'read' : 'connect', this.host, +this._options.port || undefined) : new Error(failure.message)); });
  }
  _destroy(error: any, callback: any) { if (!this.aborted) { this.aborted = true; N.cancelRequest(this._token); } callback(error); }
  abort() { this.destroy(); }
  setTimeout(ms: number, callback?: any) { if (callback) this.once('timeout', callback); clearTimeout(this._timer); if (ms) this._timer = setTimeout(() => this.emit('timeout'), ms); return this; }
  setNoDelay() {}
  setSocketKeepAlive() {}
}
function optionsOf(protocol: string, args: any[]) {
  const callback = typeof args.at(-1) === 'function' ? args.pop() : undefined;
  let options: any = {};
  for (const arg of args) {
    if (typeof arg === 'string' || arg?.searchParams) Object.assign(options, N.requireModule('blinkrun:node/url.ts').urlToHttpOptions(typeof arg === 'string' ? new (globalThis as any).URL(arg) : arg));
    else if (arg) options = { ...options, ...arg };
  }
  return new ClientRequest({ ...options, protocol: options.protocol ?? protocol }, callback);
}
export const request = (...args: any[]) => optionsOf('http:', args);
export const get = (...args: any[]) => { const r = optionsOf('http:', args); r.end(); return r; };
export const secure = { request: (...args: any[]) => optionsOf('https:', args), get(...args: any[]) { const r = optionsOf('https:', args); r.end(); return r; } };

export class ServerResponse extends Outgoing {
  statusCode = 200; statusMessage: any; socket: any; req: any; sendDate = true; shouldKeepAlive: boolean; _hasBody: boolean; _chunked = false; _last = false;
  /** The length of a body that is given whole; the head while it waits for the first bytes; what the connection does afterwards. */
  _length: number | undefined; _head = ''; _over: any; _patience = 5000;
  constructor(request: any) {
    super({});
    this.req = request;
    this.socket = this.connection = request.socket;
    const asked = request.headers?.connection ?? '';
    this.shouldKeepAlive = request.httpVersionMinor === 0 ? /keep-alive/i.test(asked) : !/close/i.test(asked);
    // What has no body stays without one whatever is written: it would be read as the beginning of the next answer.
    this._hasBody = request.method !== 'HEAD';
  }
  writeHead(status: number, message?: any, headers?: any) {
    this._unsent('write');
    const code = status | 0;
    if (code < 100 || code > 999) throw codeError(RangeError, 'ERR_HTTP_INVALID_STATUS_CODE', `Invalid status code: ${status}`);
    if (typeof message === 'string') this.statusMessage = message; else { this.statusMessage ||= STATUS_CODES[code] ?? 'unknown'; headers ??= message; }
    this.statusCode = code;
    if (Array.isArray(headers)) {
      const pairs: any[] = Array.isArray(headers[0]) ? headers : headers.flatMap((name, i) => (i % 2 ? [] : [[name, headers[i + 1]]]));
      for (const [name] of pairs) this.removeHeader(name);
      for (const [name, value] of pairs) this.appendHeader(name, value);
    } else for (const [name, value] of Object.entries(headers ?? {})) this.setHeader(name, value);
    if (code === 204 || code === 304 || code < 200) this._hasBody = false;
    const lines = this._list().map(h => `${h.name}: ${h.value}`), old = this.req.httpVersionMinor === 0, coding = this.getHeader('transfer-encoding');
    if (this.sendDate && !this.hasHeader('date')) lines.push(`Date: ${new Date().toUTCString()}`);
    if (this.hasHeader('connection')) this._last = /close/i.test(this.getHeader('connection'));
    else if (this.shouldKeepAlive && (!old || this.hasHeader('content-length'))) { lines.push('Connection: keep-alive'); if (this._patience) lines.push(`Keep-Alive: timeout=${Math.floor(this._patience / 1000)}`); }
    else { this._last = true; lines.push('Connection: close'); }
    if (coding !== undefined) this._chunked = this._hasBody && /chunked/i.test(coding);
    else if (this._hasBody && !this.hasHeader('content-length')) {
      if (old) this._last = true;
      else if (this._length !== undefined) lines.push(`Content-Length: ${this._length}`);
      else { this._chunked = true; lines.push('Transfer-Encoding: chunked'); }
    }
    this._head = `HTTP/1.1 ${code} ${this.statusMessage}\r\n${lines.join('\r\n')}\r\n\r\n`;
    this.headersSent = true;
    return this;
  }
  flushHeaders() { if (!this.headersSent) this.writeHead(this.statusCode); if (this._head) { this.socket.write(this._head, 'latin1'); this._head = ''; } }
  _write(chunk: any, _: any, callback: any) {
    this.flushHeaders();
    // An empty chunk would be the end.
    if (this._hasBody && chunk.length) { if (this._chunked) this.socket.write(chunk.length.toString(16) + '\r\n'); this.socket.write(chunk); if (this._chunked) this.socket.write('\r\n'); }
    callback();
  }
  end(chunk?: any, encoding?: any, callback?: any) {
    if (!this.headersSent && !this.destroyed && !this.writableEnded) this._length = typeof chunk === 'string' ? Buffer.byteLength(chunk, typeof encoding === 'string' ? encoding : undefined) : ArrayBuffer.isView(chunk) ? chunk.byteLength : 0;
    super.end(chunk, encoding, callback);
    this.writableEnded = true;
    return this;
  }
  _final(callback: any) { this.flushHeaders(); if (this._chunked) this.socket.write('0\r\n\r\n'); callback(); }
  /** Called at the end too, once all is written; before, it ends the connection. */
  destroy(error?: any) {
    if (this.destroyed) return this;
    this.destroyed = true;
    if (this.writableFinished) { this._over?.(this._last); nextTick(() => this._close()); }
    else { this.errored = error ?? null; this.socket.destroy(error); }
    return this;
  }
  _close() { if (this.closed) return; this.closed = this.destroyed = true; this.emit('close'); }
  writeContinue() { this.socket.write('HTTP/1.1 100 Continue\r\n\r\n'); }
  setTimeout() { return this; }
}
export class Server extends NetServer {
  timeout = 0; keepAliveTimeout = 5000; keepAliveTimeoutBuffer = 1000; headersTimeout = 60000; requestTimeout = 300000;
  constructor(options?: any, listener?: any) {
    super({ allowHalfOpen: true });
    if (typeof options === 'function') listener = options;
    else if (options?.keepAliveTimeout !== undefined) this.keepAliveTimeout = options.keepAliveTimeout;
    if (listener) this.on('request', listener);
    this.on('connection', (socket: any) => this._serve(socket));
  }
  close(callback?: any) { super.close(callback); this.closeIdleConnections(); return this; }
  closeAllConnections() { for (const socket of this._sockets) socket.destroy(); }
  closeIdleConnections() { for (const socket of this._sockets) if (socket._atRest?.()) socket.destroy(); }
  _serve(socket: any) {
    // `message` is what still comes in, `request` and `response` what is being answered; the next request waits for the end of both.
    let held: any = Buffer.alloc(0), message: any = null, request: any = null, response: any = null, left = 0, chunked = false, asked = false, timer: any;
    const finish = () => { message.complete = true; message.push(null); message = null; };
    const over = (last: boolean) => {
      if (request._flowing === null) request.resume();
      request = response = null;
      if (last) return socket.destroySoon();
      if (this.keepAliveTimeout) timer = setTimeout(() => socket.destroy(), this.keepAliveTimeout + this.keepAliveTimeoutBuffer);
      parse();
    };
    const parse = () => {
      for (;;) {
        if (!message) {
          const end = held.indexOf('\r\n\r\n');
          if (end < 0 || response || socket.destroyed) return;
          const [first, ...lines] = held.toString('latin1', 0, end).replace(/^(\r\n)+/, '').split('\r\n'), [, method, url, minor] = /^([A-Z-]+) (\S+) HTTP\/1\.([01])$/.exec(first) ?? [];
          held = held.subarray(end + 4);
          clearTimeout(timer);
          if (!method) { socket.end('HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n', () => socket.destroy()); return; }
          asked = true;
          message = request = new IncomingMessage(socket);
          Object.assign(message, { method, url, httpVersion: '1.' + minor, httpVersionMinor: +minor });
          message._headers(lines.map((line: string) => { const at = line.indexOf(':'); return { name: line.slice(0, at), value: line.slice(at + 1).trim() }; }));
          if (message.headers.upgrade && this.listenerCount('upgrade')) { const asking = message; message = request = null; asked = false; socket.off('data', onData); this.emit('upgrade', asking, socket, held); return; }
          chunked = /chunked/i.test(message.headers['transfer-encoding'] ?? '');
          left = chunked ? -1 : +(message.headers['content-length'] ?? 0);
          response = new ServerResponse(message);
          response._over = over;
          response._patience = this.keepAliveTimeout;
          if (/100-continue/i.test(message.headers.expect ?? '')) response.writeContinue();
          this.emit('request', message, response);
          if (!chunked && left === 0) { finish(); continue; }
        }
        if (chunked && left <= 0) {
          const line = held.indexOf('\r\n', left === 0 ? 2 : 0);
          if (line < 0) return;
          left = parseInt(held.toString('latin1', left === 0 ? 2 : 0, line), 16);
          held = held.subarray(line + 2);
          if (left === 0) { if (held.length >= 2) held = held.subarray(2); finish(); continue; }
        }
        if (!held.length) return;
        const part = held.subarray(0, left);
        held = held.subarray(part.length);
        left -= part.length;
        message.push(Buffer.from(part));
        if (left === 0 && !chunked) finish();
        else if (left > 0) return;
      }
    };
    const onData = (data: any) => { held = held.length ? Buffer.concat([held, data]) : data; parse(); };
    const abort = () => { for (const one of [request, message]) one?.destroy(Object.assign(new Error('aborted'), { code: 'ECONNRESET' })); };
    socket._atRest = () => asked && !message && !response;
    socket.on('error', () => {}).on('data', onData).on('end', () => { abort(); socket.end(); }).on('close', () => { clearTimeout(timer); abort(); response?._close(); });
  }
}
export const createServer = (options?: any, listener?: any) => new Server(options, listener);
export const maxHeaderSize = 16384, validateHeaderName = () => {}, validateHeaderValue = () => {};
export default { METHODS, STATUS_CODES, Agent, globalAgent, IncomingMessage, ClientRequest, ServerResponse, OutgoingMessage: Outgoing, Server, request, get, createServer, maxHeaderSize, validateHeaderName, validateHeaderValue };
