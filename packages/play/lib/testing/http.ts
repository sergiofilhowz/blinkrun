// HTTP for the stand-in: redirects, cookies, credentials and compression as Playwright's APIRequestContext does them.
import * as http from 'node:http';
import * as https from 'node:https';
import * as zlib from 'node:zlib';

export interface JarCookie { name: string; value: string; domain: string; path: string; expires: number; httpOnly: boolean; secure: boolean; sameSite: 'Strict' | 'Lax' | 'None' }
export class Jar {
  cookies: JarCookie[];
  constructor(cookies: JarCookie[] = []) { this.cookies = cookies.map(c => ({ ...c })); }
  for(url: URL): JarCookie[] {
    const now = Date.now() / 1000;
    return this.cookies.filter(c => (c.domain.startsWith('.') ? ('.' + url.hostname).endsWith(c.domain) : url.hostname === c.domain) && (url.pathname === c.path || url.pathname.startsWith(c.path.endsWith('/') ? c.path : c.path + '/')) && (!c.secure || url.protocol === 'https:' || url.hostname === 'localhost') && (c.expires === -1 || c.expires > now));
  }
  add(cookie: JarCookie) {
    this.cookies = this.cookies.filter(c => c.name !== cookie.name || c.domain !== cookie.domain || c.path !== cookie.path);
    if (cookie.expires === -1 || cookie.expires > Date.now() / 1000) this.cookies.push(cookie);
  }
  store(url: URL, header: string) {
    const [first, ...rest] = header.split(';').map(p => p.trim()), at = first.indexOf('=');
    const cookie: JarCookie = { name: first.slice(0, at), value: first.slice(at + 1), domain: url.hostname, path: url.pathname.slice(0, url.pathname.lastIndexOf('/')) || '/', expires: -1, httpOnly: false, secure: false, sameSite: 'Lax' };
    for (const part of rest) {
      const [name, value = ''] = part.split(/=(.*)/s);
      switch (name.toLowerCase()) {
        case 'expires': if (cookie.expires === -1) cookie.expires = Date.parse(value) / 1000; break;
        case 'max-age': cookie.expires = Date.now() / 1000 + +value; break;
        case 'domain': cookie.domain = '.' + value.replace(/^\./, '').toLowerCase(); break;
        case 'path': if (value.startsWith('/')) cookie.path = value; break;
        case 'secure': cookie.secure = true; break;
        case 'httponly': cookie.httpOnly = true; break;
        case 'samesite': cookie.sameSite = (value[0]?.toUpperCase() + value.slice(1).toLowerCase()) as any; break;
      }
    }
    this.add(cookie);
  }
}

const bufferOf = (view: any) => Buffer.from(view.buffer, view.byteOffset, view.byteLength);
export const certificates = (o: any) => ({ servername: o.servername, rejectUnauthorized: o.rejectUnauthorized, ca: o.ca && [...o.ca].map(bufferOf), cert: o.cert && bufferOf(o.cert), key: o.key && bufferOf(o.key), passphrase: o.passphrase, ALPNProtocols: o.ALPNProtocols && [...o.ALPNProtocols] });

const running = new Map<number, http.ClientRequest>();
export const cancelRequest = (token: number) => { running.get(token)?.destroy(Object.assign(new Error('Request context disposed.'), { cancelled: true })); };

export async function sendRequest(jar: Jar | null, request: any): Promise<any> {
  const log: string[] = [], until = request.timeout ? Date.now() + request.timeout : 0;
  let url = new URL(request.url), method = request.method, body = request.body ? Buffer.from(request.body) : undefined, left = request.maxRedirects;
  let headers: { name: string; value: string }[] = [...request.headers].map(h => ({ ...h }));
  for (let hop = 0; ; hop++) {
    const table: Record<string, string | string[]> = {};
    for (const { name, value } of headers) table[name] = name in table ? [table[name], value].flat() : value;
    const has = (name: string) => Object.keys(table).some(k => k.toLowerCase() === name);
    const cookies = jar?.for(url) ?? [];
    if (cookies.length && !has('cookie')) table.cookie = cookies.map(c => `${c.name}=${c.value}`).join('; ');
    const credentials = request.httpCredentials;
    if (credentials && credentials.send === 'always' && !has('authorization')) table.authorization = 'Basic ' + Buffer.from(`${credentials.username}:${credentials.password}`).toString('base64');
    if (body && !has('content-length')) table['content-length'] = String(body.length);
    log.push(`→ ${method} ${url.href}`, ...Object.entries(table).map(([k, v]) => `  ${k}: ${v}`));
    const answer = await new Promise<any>((resolve, reject) => {
      const sent = (url.protocol === 'https:' ? https : http).request(url, { method, headers: table, agent: false, rejectUnauthorized: !request.ignoreHTTPSErrors, ...request.tls && certificates(request.tls) }, message => {
        const parts: Buffer[] = [];
        let stream: any = message;
        const encoding = message.headers['content-encoding'];
        if (method !== 'HEAD' && message.statusCode !== 204 && message.statusCode !== 304) {
          if (encoding === 'gzip' || encoding === 'x-gzip') stream = message.pipe(zlib.createGunzip()); else if (encoding === 'br') stream = message.pipe(zlib.createBrotliDecompress()); else if (encoding === 'deflate') stream = message.pipe(zlib.createInflate());
        }
        stream.on('data', (d: Buffer) => parts.push(d)).on('end', () => resolve({ message, body: Buffer.concat(parts) })).on('error', (e: any) => reject(Object.assign(new Error(`failed to decompress '${encoding}' encoding: ${e.message}`))));
      });
      if (request.token) running.set(request.token, sent);
      const timer = until ? setTimeout(() => sent.destroy(Object.assign(new Error(`Timeout ${request.timeout}ms exceeded.`), { name: 'TimeoutError' })), Math.max(until - Date.now(), 1)) : undefined;
      sent.on('error', reject).on('close', () => { clearTimeout(timer); if (request.token) running.delete(request.token); });
      sent.end(body);
    }).catch(error => { throw { name: error.name === 'TimeoutError' ? 'TimeoutError' : 'Error', message: error.message, code: error.cancelled ? undefined : error.code, log }; });
    const { message } = answer;
    log.push(`← ${message.statusCode} ${message.statusMessage}`);
    for (const cookie of message.headers['set-cookie'] ?? []) jar?.store(url, cookie);
    const raw: { name: string; value: string }[] = [];
    for (let i = 0; i < message.rawHeaders.length; i += 2) raw.push({ name: message.rawHeaders[i], value: message.rawHeaders[i + 1] });
    if ([301, 302, 303, 307, 308].includes(message.statusCode) && message.headers.location && left !== -1) {
      if (left === 0) throw { name: 'Error', message: 'Max redirect count exceeded', log };
      left--;
      const next = new URL(Buffer.from(message.headers.location, 'latin1').toString('utf8'), url);
      if (message.statusCode === 303 ? method !== 'HEAD' : message.statusCode < 303 && method === 'POST') { method = 'GET'; body = undefined; headers = headers.filter(h => !/^content-|^transfer-encoding$/i.test(h.name)); }
      if (next.origin !== url.origin) headers = headers.filter(h => !/^(authorization|cookie)$/i.test(h.name));
      headers = headers.filter(h => !/^host$/i.test(h.name));
      url = next;
      continue;
    }
    if (message.statusCode === 401 && request.httpCredentials && !has('authorization')) { headers.push({ name: 'authorization', value: 'Basic ' + Buffer.from(`${request.httpCredentials.username}:${request.httpCredentials.password}`).toString('base64') }); continue; }
    return { url: url.href, status: message.statusCode, statusText: message.statusMessage, headers: raw, body: answer.body, redirected: hop > 0 };
  }
}
