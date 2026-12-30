import { plainError } from './errors.ts';
import { toBytes } from './fs.ts';
import { Socket, isIP } from './net.ts';

const native = globalThis.__blinkrun.net;
const bytesList = (value: any) => (value === undefined ? undefined : [value].flat().map((item: any) => toBytes(item)));

const strict = (options: any) => options.rejectUnauthorized ?? process.env.NODE_TLS_REJECT_UNAUTHORIZED !== '0';
export const tlsOptions = (options: any, host?: string) => ({
  servername: host && !isIP(host) ? host : '', rejectUnauthorized: strict(options), ca: bytesList(options.ca), cert: options.cert && toBytes(options.cert), key: options.key && toBytes(options.key),
  passphrase: options.passphrase, ALPNProtocols: options.ALPNProtocols,
});

/** Its own connection, or the TLS over a socket that is there already (`options.socket`, as pg asks). */
export class TLSSocket extends Socket {
  encrypted = true; authorized = false; authorizationError: any = null; alpnProtocol: any = false; _secure: any = null; _under: any = null;
  constructor(under?: any, options: any = {}) {
    super(options);
    this._tls = tlsOptions(options, options.servername ?? options.host ?? under?._target?.host);
    if (under) {
      this._under = under;
      this._id = under._id;
      this._target = under._target;
      this.remoteAddress = under.remoteAddress;
      this.remotePort = under.remotePort;
      // From now on the events of the connection are this one's.
      under._onEvent = (name: string, data: any) => this._onEvent(name, data);
      native.startTls(this._id, this._tls);
    }
  }
  _onSecure(info: any) {
    this._secure = info;
    this.authorized = info.authorized;
    this.authorizationError = info.error;
    this.alpnProtocol = info.alpn ?? false;
    this._open();
    this.emit('secureConnect');
    this.emit('secure');
  }
  getPeerCertificate() { return this._secure?.peerCertificate ? { raw: this._secure.peerCertificate, subject: {}, issuer: {} } : {}; }
  getProtocol() { return this._secure?.protocol ?? null; }
  getCipher() { return { name: this._secure?.cipher, standardName: this._secure?.cipher, version: this._secure?.protocol }; }
  getSession() { return undefined; }
  isSessionReused() { return false; }
  setServername() {}
  _destroy(error: any, callback: any) { this._under?.destroy?.(); super._destroy(error, callback); }
}
export function connect(...args: any[]): any {
  const callback = typeof args.at(-1) === 'function' ? args.pop() : undefined;
  const options = typeof args[0] === 'object' ? args[0] : { port: args[0], ...(typeof args[1] === 'string' ? { host: args[1] } : {}), ...(args.find(a => typeof a === 'object') ?? {}) };
  const socket = new TLSSocket(options.socket, options);
  if (callback) socket.once('secureConnect', callback);
  if (!options.socket) socket.connect(options);
  return socket;
}
export const createSecureContext = (options: any) => ({ context: options });
export const checkServerIdentity = () => undefined;
export const createServer = () => { throw plainError({ message: 'tls.createServer is not there in Blinkrun' }); };
export const rootCertificates: string[] = [];
export const DEFAULT_MIN_VERSION = 'TLSv1.2', DEFAULT_MAX_VERSION = 'TLSv1.3';
export default { TLSSocket, connect, createSecureContext, checkServerIdentity, createServer, rootCertificates, DEFAULT_MIN_VERSION, DEFAULT_MAX_VERSION };
