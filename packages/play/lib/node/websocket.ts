// The WebSocket client of the global scope, over `net` and `tls`.
import { Buffer } from './buffer.ts';
import { randomBytes, createHash } from './crypto.ts';
import { Event, EventTarget, MessageEvent } from './event_target.ts';
import { toBytes } from './fs.ts';
import { library } from './errors.ts';

export class WebSocket extends EventTarget {
  static CONNECTING = 0; static OPEN = 1; static CLOSING = 2; static CLOSED = 3;
  readyState = 0; url: string; protocol = ''; extensions = ''; binaryType = 'blob'; bufferedAmount = 0;
  onopen: any = null; onmessage: any = null; onclose: any = null; onerror: any = null;
  _socket: any; _held: any = Buffer.alloc(0); _parts: any[] = []; _kind = 0;
  constructor(address: any, protocols: any = []) {
    super();
    let url: URL;
    try { url = new URL(address); } catch { throw new (globalThis as any).DOMException(`Invalid URL: ${address}`, 'SyntaxError'); }
    if (!/^(ws|http)s?:$/.test(url.protocol)) throw new (globalThis as any).DOMException(`Expected a ws: or wss: protocol, got ${url.protocol}`, 'SyntaxError');
    this.url = url.href;
    const secure = url.protocol === 'wss:' || url.protocol === 'https:', port = +(url.port || (secure ? 443 : 80)), host = url.hostname.replace(/^\[|\]$/g, ''), key = randomBytes(16).toString('base64');
    protocols = protocols?.headers || protocols?.protocols ? protocols : { protocols: [protocols].flat() };
    const socket = (this._socket = library(secure ? 'node/tls.ts' : 'node/net.ts').connect({ host, port }));
    socket.on(secure ? 'secureConnect' : 'connect', () => {
      const lines = [`GET ${url.pathname}${url.search} HTTP/1.1`, `Host: ${url.host}`, 'Upgrade: websocket', 'Connection: Upgrade', `Sec-WebSocket-Key: ${key}`, 'Sec-WebSocket-Version: 13'];
      if (protocols.protocols?.length) lines.push(`Sec-WebSocket-Protocol: ${[protocols.protocols].flat().join(', ')}`);
      for (const [name, value] of Object.entries(protocols.headers ?? {})) lines.push(`${name}: ${value}`);
      socket.write(lines.join('\r\n') + '\r\n\r\n');
    });
    socket.on('data', (data: any) => {
      this._held = this._held.length ? Buffer.concat([this._held, data]) : data;
      if (this.readyState === 0) {
        const end = this._held.indexOf('\r\n\r\n');
        if (end < 0) return;
        const head = this._held.toString('latin1', 0, end), accept = /sec-websocket-accept:\s*(\S+)/i.exec(head)?.[1];
        if (!/^HTTP\/1\.1 101/.test(head) || accept !== createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64')) return this._end(1006, '', false, true);
        this.protocol = /sec-websocket-protocol:\s*(\S+)/i.exec(head)?.[1] ?? '';
        this._held = this._held.subarray(end + 4);
        this.readyState = 1;
        this._tell('open', new Event('open'));
      }
      this._frames();
    });
    socket.on('error', () => this._end(1006, '', false, true));
    socket.on('close', () => this._end(1006, '', false, false));
  }
  _tell(name: string, event: any) { (this as any)['on' + name]?.call(this, event); this.dispatchEvent(event); }
  _frames() {
    for (;;) {
      const data = this._held;
      if (data.length < 2) return;
      let length = data[1] & 127, at = 2;
      if (length === 126) { if (data.length < 4) return; length = data.readUInt16BE(2); at = 4; } else if (length === 127) { if (data.length < 10) return; length = Number(data.readBigUInt64BE(2)); at = 10; }
      if (data.length < at + length) return;
      const code = data[0] & 15, body = Buffer.from(data.subarray(at, at + length));
      this._held = data.subarray(at + length);
      if (code === 8) { const status = body.length >= 2 ? body.readUInt16BE(0) : 1005; if (this.readyState === 1) this._frame(8, body); this._socket.end(); this._end(status, body.toString('utf8', 2), true, false); return; }
      if (code === 9) { this._frame(10, body); continue; }
      if (code === 10) continue;
      if (code) this._kind = code;
      this._parts.push(body);
      if (!(data[0] & 128)) continue;
      const all = Buffer.concat(this._parts);
      this._parts = [];
      this._tell('message', new MessageEvent('message', { origin: this.url, data: this._kind === 1 ? all.toString() : this.binaryType === 'blob' ? new (globalThis as any).Blob([all]) : new Uint8Array(all).buffer }));
    }
  }
  _frame(code: number, data: any) {
    const mask = randomBytes(4), long = data.length > 65535 ? 8 : data.length > 125 ? 2 : 0, out = Buffer.alloc(6 + long + data.length);
    out[0] = 128 | code;
    out[1] = 128 | (long === 8 ? 127 : long === 2 ? 126 : data.length);
    if (long === 2) out.writeUInt16BE(data.length, 2); else if (long === 8) out.writeBigUInt64BE(BigInt(data.length), 2);
    mask.copy(out, 2 + long);
    for (let i = 0; i < data.length; i++) out[6 + long + i] = data[i] ^ mask[i & 3];
    this._socket.write(out);
  }
  _end(code: number, reason: string, wasClean: boolean, failed: boolean) {
    if (this.readyState === 3) return;
    this.readyState = 3;
    this._socket.destroy();
    if (failed) this._tell('error', new Event('error'));
    this._tell('close', Object.assign(new Event('close'), { code, reason, wasClean }));
  }
  send(data: any) {
    if (this.readyState === 0) throw new (globalThis as any).DOMException('Sent before connected.', 'InvalidStateError');
    if (this.readyState !== 1) return;
    if (typeof data === 'string') this._frame(1, toBytes(data)); else this._frame(2, data?._data ?? toBytes(data));
  }
  close(code?: number, reason = '') { if (this.readyState >= 2) return; if (this.readyState === 0) return this._end(1006, '', false, true); this.readyState = 2; const body = code === undefined ? Buffer.alloc(0) : Buffer.concat([Buffer.from([code >> 8, code & 255]), Buffer.from(reason)]); this._frame(8, body); }
}
Object.assign(WebSocket.prototype, { CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3 });
