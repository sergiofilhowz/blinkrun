// The stand-in for Blinkrun's native half, on Node: a bare realm (a vm context with nothing but ECMAScript) with `__blinkrun` in it.
// Needs `node --experimental-vm-modules --expose-internals`.

import * as crypto from 'node:crypto';
import { AsyncLocalStorage } from 'node:async_hooks';
import * as childProcess from 'node:child_process';
import * as dns from 'node:dns';
import * as fs from 'node:fs';
import * as http from 'node:http';
import * as module from 'node:module';
import * as net from 'node:net';
import * as os from 'node:os';
import * as path from 'node:path';
import * as tls from 'node:tls';
import * as url from 'node:url';
import * as util from 'node:util';
import * as vm from 'node:vm';
import * as zlib from 'node:zlib';

import { Jar, cancelRequest, certificates, sendRequest } from './http.ts';

export const libraryRoot = path.resolve(import.meta.dirname, '..');

/** The cookies of request contexts, by id. */
export const jars = new Map<number, Jar>();

export interface Realm {
  N: any;
  context: vm.Context;
  toRealm(value: any): any;
  /** Wraps a function of the host: arguments pass, results and errors are made anew in the realm. */
  native(callback: (...args: any[]) => any): (...args: any[]) => any;
  /** Calls a callback of the realm from outside. */
  requireModule(url: string): any;
  importModule(url: string): Promise<any>;
  loaded: string[];
}

export function createRealm(options: { role: 'main' | 'worker'; workerData?: any; argv: string[]; env?: Record<string, string> }): Realm {
  const context = vm.createContext(Object.create(null) as any, { name: 'blinkrun' });
  const inside = vm.runInContext(`(() => {
    const proxies = new WeakMap(), Original = Proxy;
    const Recording = function Proxy(target, handler) { const p = new Original(target, handler); proxies.set(p, [target, handler]); return p; };
    Recording.revocable = Original.revocable;
    globalThis.Proxy = Recording;
    delete globalThis.console; delete globalThis.WebAssembly;
    // Frames of this stand-in belong to nobody's program.
    Object.defineProperty(Error, 'prepareStackTrace', { configurable: true, writable: true, enumerable: false, value: (error, sites) => {
      let head;
      try { head = Error.prototype.toString.call(error); } catch { head = 'Error'; }
      const lines = sites.map(site => '\\n    at ' + site).filter(line => !/\\/play\\/lib\\/testing\\/[\\w-]+\\.ts|evalmachine|node:(internal|vm|async_hooks|events)/.test(line));
      return head + lines.join('');
    } });
    return {
      object: () => ({}), array: () => [], bytes: n => new Uint8Array(n), buffer: n => new ArrayBuffer(n), map: () => new Map(), set: () => new Set(), date: n => new Date(n), regexp: (s, f) => new RegExp(s, f),
      typed: (name, buffer, offset, length) => new globalThis[name](buffer, offset, length),
      error: (name, message, stack) => { const e = new (globalThis[name] ?? Error)(message); Object.defineProperty(e, 'stack', { value: stack, writable: true, configurable: true }); return e; },
      promise: executor => new Promise(executor),
      proxy: value => proxies.get(value) ?? null,
      prototype: Object.prototype, global: globalThis,
    };
  })()`, context);

  function toRealm(value: any, seen?: Map<any, any>, strict = false): any {
    if (typeof value === 'function' || typeof value === 'symbol') { if (strict) throw { name: 'DataCloneError', message: `${String(value)} could not be cloned.` }; return value; }
    if (typeof value !== 'object' || value === null) return value;
    if (ArrayBuffer.isView(value) && !seen) { const copy = inside.bytes(value.byteLength); if (Object.prototype.toString.call(value) === '[object Uint8Array]') { copy.set(value as any); return copy; } }
    seen ??= new Map();
    if (seen.has(value)) return seen.get(value);
    const tag = Object.prototype.toString.call(value).slice(8, -1);
    const keep = (made: any) => { seen!.set(value, made); return made; };
    if (Array.isArray(value)) { const out = keep(inside.array()); out.length = value.length; for (const key of Object.keys(value)) out[key] = toRealm((value as any)[key], seen, strict); return out; }
    if (util.types.isAnyArrayBuffer(value)) { const out = keep(inside.buffer(value.byteLength)); inside.typed('Uint8Array', out).set(new Uint8Array(value)); return out; }
    if (ArrayBuffer.isView(value)) return keep(inside.typed(tag, toRealm(value.buffer, seen, strict), value.byteOffset, (value as any).length));
    if (tag === 'Map') { const out = keep(inside.map()); for (const [k, v] of value as any) out.set(toRealm(k, seen, strict), toRealm(v, seen, strict)); return out; }
    if (tag === 'Set') { const out = keep(inside.set()); for (const v of value as any) out.add(toRealm(v, seen, strict)); return out; }
    if (tag === 'Date') return keep(inside.date(+(value as any)));
    if (tag === 'RegExp') return keep(inside.regexp((value as any).source, (value as any).flags));
    if (tag === 'Error') { const out = keep(inside.error((value as any).name, (value as any).message, (value as any).stack)); if ('cause' in (value as any)) out.cause = toRealm((value as any).cause, seen, strict); return out; }
    if (tag === 'URL') return keep(new inside.global.URL((value as any).href));
    if (tag === 'Promise') return toPromise(value as any);
    const out = keep(inside.object());
    for (const key of Object.keys(value)) out[key] = toRealm((value as any)[key], seen, strict);
    return out;
  }
  const failure = (error: any): any => {
    if (error === null || typeof error !== 'object') return error;
    const out = inside.object();
    for (const key of error instanceof Error ? ['name', 'message', 'code'] : ['name', 'message', 'code', 'log', 'stack', 'value']) if (error[key] !== undefined) out[key] = toRealm(error[key]);
    return out;
  };
  const toPromise = (promise: Promise<any>) => inside.promise((resolve: any, reject: any) => { promise.then(value => resolve(toRealm(value)), error => reject(failure(error))); });
  const native = (callback: (...args: any[]) => any) => (...args: any[]) => {
    let result: any;
    try { result = callback(...args); } catch (error) { throw failure(error); }
    return result instanceof Promise ? toPromise(result) : toRealm(result);
  };
  const natives = (table: Record<string, any>) => { const out = inside.object(); for (const [key, value] of Object.entries(table)) out[key] = typeof value === 'function' ? native(value) : toRealm(value); return out; };

  // ---- modules
  const modules = new Map<string, any>(), loaded: string[] = [];
  const strip = (source: string, name: string): string => {
    try { return module.stripTypeScriptTypes(source); } catch (error: any) {
      if (error.code !== 'ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX') throw syntaxError(error, name);
      return module.stripTypeScriptTypes(source, { mode: 'transform' });
    }
  };
  const withoutComments = (source: string): string => {
    let out = '', i = 0;
    const depths: number[] = [];
    const quoted = (mark: string) => { const from = i++; while (i < source.length && source[i] !== mark) { if (source[i] === '\\') i++; else if (mark === '`' && source[i] === '$' && source[i + 1] === '{') { i += 2; depths.push(0); out += source.slice(from, i); return; } i++; } i++; out += source.slice(from, i); };
    while (i < source.length) {
      const c = source[i], n = source[i + 1];
      if (c === '/' && (n === '/' || n === '*')) { let end = n === '/' ? source.indexOf('\n', i) : source.indexOf('*/', i) + 2; if (end < 2) end = source.length; out += source.slice(i, end).replace(/[^\n]/g, ' '); i = end; continue; }
      if (c === '/' && /(?:^|[(,=:[!&|?{};+\n]|\b(?:return|typeof|case))\s*$/.test(out.slice(-20))) { const from = i++; for (let inClass = false; i < source.length && (inClass || source[i] !== '/') && source[i] !== '\n'; i++) { if (source[i] === '\\') i++; else if (source[i] === '[') inClass = true; else if (source[i] === ']') inClass = false; } i++; out += source.slice(from, i); continue; }
      if (c === '"' || c === "'" || c === '`') { quoted(c); continue; }
      if (depths.length && c === '{') depths[depths.length - 1]++;
      if (depths.length && c === '}' && !depths[depths.length - 1]--) { depths.pop(); quoted('`'); continue; }
      out += c;
      i++;
    }
    return out;
  };
  /** Imports that are never used as values go away: what the engine's TypeScript front does. */
  const elide = (source: string): string => {
    const plain = withoutComments(source);
    const statements = [...plain.matchAll(/^[ \t]*import\s+(?!type\b)(?:([A-Za-z_$][\w$]*)\s*,?\s*)?(?:\{([^}]*)\}|(\*\s*as\s+[\w$]+))?\s*from\s*(['"][^'"]+['"])[^\n;]*;?/gm)];
    if (!statements.length) return source;
    let rest = plain;
    for (const s of statements) rest = rest.replace(s[0], ' '.repeat(s[0].length));
    const used = (name: string) => new RegExp(`(?<![\\w$]|(?<!\\.\\.)\\.)${name.replace(/\$/g, '\\$')}(?![\\w$])`).test(rest);
    let out = source;
    for (const s of statements) {
      const names = (s[2] ?? '').split(',').map(n => n.trim()).filter(Boolean);
      if (!s[1] && !names.length && !s[3]) continue;
      const kept = names.filter(n => used(n.split(/\s+as\s+/).pop()!));
      const first = s[1] && used(s[1]) ? s[1] : '', star = s[3] && used(s[3].split(/\s+as\s+/)[1]) ? s[3] : '';
      if (kept.length === names.length && !!first === !!s[1] && !!star === !!s[3]) continue;
      const parts = [first, star, kept.length ? `{ ${kept.join(', ')} }` : ''].filter(Boolean);
      const lines = s[0].split('\n').length - 1;
      out = out.slice(0, s.index) + ((parts.length ? `import ${parts.join(', ')} from ${s[4]};` : '') + '\n'.repeat(lines)).padEnd(s[0].length, ' ').slice(0, Math.max(s[0].length, 0)) + out.slice(s.index! + s[0].length);
    }
    return out;
  };
  const libraryCache = new Map<string, string>();
  function moduleFor(address: string): any {
    let found = modules.get(address);
    if (found) return found;
    let source: string;
    if (address.startsWith('blinkrun:')) {
      const file = path.join(libraryRoot, address.slice(9));
      source = libraryCache.get(file) ?? strip(fs.readFileSync(file, 'utf8'), file);
      loaded.push(address.slice(9));
    } else {
      const given = N.loadModule(address);
      source = given.typescript ? elide(strip(given.source, address)) : given.source;
    }
    try {
      found = new vm.SourceTextModule(source, {
        identifier: address, context,
        initializeImportMeta: (meta: any, m: any) => N.importMeta(meta, m.identifier),
        importModuleDynamically: dynamic as any,
      });
    } catch (error: any) {
      throw syntaxError(error, address);
    }
    modules.set(address, found);
    const requests = found.moduleRequests.map((request: any) => moduleFor(N.resolveModule(request.specifier, address)));
    found.linkRequests(requests);
    return found;
  }
  /** As the native half gives it: the place, the line and a mark in front of the stack; line and column on the error. */
  function syntaxError(error: any, address: string) {
    const at = typeof error?.stack === 'string' && /^(?:.*):(\d+)\n+(.*)\n( *)\^/.exec(error.stack);
    if (!at || !/SyntaxError/.test(error.stack)) return error;
    const line = +at[1], column = at[3].length + 1, message = error.message;
    return Object.assign(inside.error('SyntaxError', message, `${address.replace('file://', '')}:${line}\n${at[2]}\n${at[3]}^\n\nSyntaxError: ${message}`), { line, column });
  }
  const link = (m: any) => { if (m.status === 'unlinked' || m.status === 'linking') { try { m.instantiate(); } catch (error) { throw syntaxError(error, m.identifier); } } };
  async function dynamic(specifier: string, referrer: any) {
    const from = typeof referrer === 'function' || !referrer?.identifier ? referrers.get(referrer) ?? '' : referrer.identifier;
    const m = moduleFor(N.resolveModule(specifier, from));
    link(m);
    await m.evaluate();
    return m;
  }
  const referrers = new WeakMap<any, string>();
  const requireModule = (address: string) => {
    const m = moduleFor(address);
    link(m);
    if (m.hasTopLevelAwait?.() && m.status === 'linked') throw Object.assign(new Error(`require() cannot be used on an ESM graph with top-level await. Use import() instead. (${address})`), { code: 'ERR_REQUIRE_ASYNC_MODULE' });
    if (m.status !== 'evaluated' && m.status !== 'evaluating' && m.status !== 'errored') m.evaluate().catch(() => {});
    if (m.status === 'errored') throw m.error;
    return m.namespace;
  };
  const importModule = (address: string) => inside.promise((resolve: any, reject: any) => { try { const m = moduleFor(address); link(m); m.evaluate().then(() => resolve(m.namespace), reject); } catch (error) { reject(error); } });

  // ---- the boundary
  const N: any = inside.object();
  const zone = new AsyncLocalStorage<any>();
  const env = { ...(options.env ?? process.env) } as Record<string, string>;
  let promiseDetails: any;
  const timers = new Map<number, any>();
  let nextTimer = 1;
  Object.assign(N, {
    role: options.role,
    workerData: toRealm(options.workerData),
    version: 'testing',
    requireModule, importModule,
    compileFunction(source: string, filename: string, params: string[], typescript: boolean) {
      const key = {};
      referrers.set(key, filename);
      try {
        const made = vm.compileFunction(typescript ? strip(source, filename) : source, [...params], { filename, parsingContext: context, importModuleDynamically: ((specifier: string) => dynamic(specifier, { identifier: filename })) as any });
        return made;
      } catch (error) { throw syntaxError(error, filename); }
    },
    runScript: (source: string, filename: string) => vm.runInContext(source, context, { filename, importModuleDynamically: ((specifier: string) => dynamic(specifier, { identifier: filename })) as any }),
    structuredClone: (value: any) => { try { return toRealm(value, new Map(), true); } catch (error) { throw toRealm(error); } },
    getAsyncContext: () => zone.getStore(),
    setAsyncContext: (value: any) => { zone.enterWith(value); },
    collectGarbage: () => { (globalThis as any).gc?.(); },
    promiseState(promise: any) {
      // Needs --expose-internals.
      promiseDetails ??= module.createRequire(import.meta.url)('internal/test/binding').internalBinding('util').getPromiseDetails;
      const [state, result] = promiseDetails(promise);
      const out = inside.array();
      out.push(['pending', 'fulfilled', 'rejected'][state]);
      if (state) out.push(result);
      return out;
    },
    proxyDetails: inside.proxy,
    now: () => performance.now(),
    timeOrigin: performance.timeOrigin,
    limitScripts() {},
    keepJournal() {},
    setTimer(callback: any, ms: number, repeat: boolean) {
      const id = nextTimer++;
      const run = () => { if (!repeat) timers.delete(id); zone.run(undefined, callback); };
      timers.set(id, repeat ? setInterval(run, ms) : ms <= 0 ? setImmediate(run) : setTimeout(run, ms));
      return id;
    },
    clearTimer(id: number) { const timer = timers.get(id); timers.delete(id); clearTimeout(timer); clearImmediate(timer); },
  });

  // ---- Node
  const errno = <T>(run: () => T): T => { try { return run(); } catch (error: any) { throw { message: error.message, code: error.code }; } };
  const file = (table: Record<string, any>) => natives(Object.fromEntries(Object.entries(table).map(([key, run]) => [key, (...args: any[]) => errno(() => run(...args))])));
  N.fs = file({
    readFile: (p: string) => fs.readFileSync(p),
    writeFile: (p: string, data: any, flag: string, mode: number) => fs.writeFileSync(p, data, { flag, mode }),
    stat(p: string, follow: boolean) {
      const s = follow ? fs.statSync(p, { throwIfNoEntry: false }) : fs.lstatSync(p, { throwIfNoEntry: false });
      return s ? { ...s, atimeMs: s.atimeMs, mtimeMs: s.mtimeMs, ctimeMs: s.ctimeMs, birthtimeMs: s.birthtimeMs } : null;
    },
    readdir: (p: string) => fs.readdirSync(p, { withFileTypes: true }).map(e => [e.name, e.isDirectory() ? 16384 : e.isSymbolicLink() ? 40960 : e.isFile() ? 32768 : 49152]).sort((a: any, b: any) => (a[0] < b[0] ? -1 : 1)),
    mkdir: (p: string, mode: number) => { fs.mkdirSync(p, { mode }); },
    rmdir: (p: string) => fs.rmdirSync(p), unlink: (p: string) => fs.unlinkSync(p), remove: (p: string) => fs.rmSync(p, { recursive: true, force: true }),
    rename: (a: string, b: string) => fs.renameSync(a, b), copyFile: (a: string, b: string) => fs.copyFileSync(a, b), link: (a: string, b: string) => fs.linkSync(a, b), symlink: (a: string, b: string) => fs.symlinkSync(a, b),
    readlink: (p: string) => fs.readlinkSync(p), realpath: (p: string) => fs.realpathSync(p), chmod: (p: string, mode: number) => fs.chmodSync(p, mode), utimes: (p: string, a: number, m: number) => fs.utimesSync(p, a / 1000, m / 1000),
    access: (p: string, mode: number) => fs.accessSync(p, mode), open: (p: string, flags: string, mode: number) => fs.openSync(p, flags, mode), close: (fd: number) => fs.closeSync(fd), fstat: (fd: number) => ({ ...fs.fstatSync(fd) }),
    read(fd: number, length: number, position: number) { const buffer = Buffer.alloc(length); return buffer.subarray(0, fs.readSync(fd, buffer, 0, length, position < 0 ? null : position)); },
    write: (fd: number, data: any, position: number) => fs.writeSync(fd, data, 0, data.length, position < 0 ? null : position),
    truncate: (fd: number, length: number) => fs.ftruncateSync(fd, length), fsync: (fd: number) => fs.fsyncSync(fd),
  });
  const bufferOf = (data: any) => Buffer.from(data.buffer, data.byteOffset, data.byteLength);
  N.text = natives({
    encode: (text: string, encoding: any) => Buffer.from(text, encoding),
    decode: (data: any, encoding: any) => bufferOf(data).toString(encoding),
    byteLength: (text: string, encoding: any) => Buffer.byteLength(text, encoding),
    isUtf8: (data: any) => { try { new TextDecoder('utf-8', { fatal: true }).decode(data); return true; } catch { return false; } },
  });
  const keyInfo = (key: crypto.KeyObject): any => {
    const jwk: any = (() => { try { return key.export({ format: 'jwk' }); } catch { return {}; } })();
    return {
      type: key.type, asymmetricKeyType: key.asymmetricKeyType, details: { ...key.asymmetricKeyDetails },
      der: key.export({ format: 'der', type: key.type === 'private' ? 'pkcs8' : 'spki' } as any),
      jwk: Object.fromEntries(Object.entries(jwk).filter(([k]) => k !== 'kty').map(([k, v]: any) => [k, k === 'crv' ? v : Buffer.from(v, 'base64url')])),
    };
  };
  const privateKey = (der: any) => crypto.createPrivateKey({ key: bufferOf(der), format: 'der', type: 'pkcs8' }), publicKey = (der: any) => crypto.createPublicKey({ key: bufferOf(der), format: 'der', type: 'spki' });
  const signing = (o: any) => ({ padding: o?.padding === 'pss' ? crypto.constants.RSA_PKCS1_PSS_PADDING : undefined, saltLength: o?.saltLength, dsaEncoding: o?.dsaEncoding });
  N.crypto = natives({
    randomBytes: (n: number) => crypto.randomBytes(n),
    hash: (name: string, data: any) => crypto.createHash(name).update(data).digest(),
    hmac: (name: string, key: any, data: any) => crypto.createHmac(name, key).update(data).digest(),
    pbkdf2: (password: any, salt: any, iterations: number, length: number, name: string) => crypto.pbkdf2Sync(password, salt, iterations, length, name),
    scrypt: (password: any, salt: any, length: number, cost: number, r: number, p: number) => crypto.scryptSync(password, salt, length, { N: cost, r, p, maxmem: 2 ** 30 }),
    cipher(name: string, encrypt: boolean, key: any, data: any, o: any) {
      const c: any = encrypt ? crypto.createCipheriv(name, key, o.iv, { authTagLength: o.tagLength } as any) : crypto.createDecipheriv(name, key, o.iv, { authTagLength: o.tagLength } as any);
      if (o.aad) c.setAAD(o.aad);
      if (o.tag) c.setAuthTag(o.tag);
      if (o.padding === false) c.setAutoPadding(false);
      const parts = [c.update(data), c.final()];
      if (encrypt && name.endsWith('gcm')) parts.push(c.getAuthTag());
      return Buffer.concat(parts);
    },
    key(data: any, wanted: string, passphrase?: any) {
      let input: any;
      if (ArrayBuffer.isView(data)) {
        const bytes = bufferOf(data);
        if (bytes.includes('-----BEGIN')) input = { key: bytes, passphrase };
        else for (const type of wanted === 'private' ? ['pkcs8', 'pkcs1', 'sec1'] : ['spki', 'pkcs1', 'pkcs8']) { try { return keyInfo((type === 'pkcs8' || type === 'sec1' ? (wanted === 'private' ? crypto.createPrivateKey : crypto.createPublicKey) : wanted === 'private' ? crypto.createPrivateKey : crypto.createPublicKey)({ key: bytes, format: 'der', type } as any)); } catch {} }
        if (!input) throw { code: 'ERR_OSSL_UNSUPPORTED', message: 'error:1E08010C:DECODER routines::unsupported' };
      } else input = { key: { ...data }, format: 'jwk' };
      return keyInfo(wanted === 'private' ? crypto.createPrivateKey(input) : crypto.createPublicKey(input));
    },
    generateKey: (type: any, o: any) => keyInfo((crypto.generateKeyPairSync as any)(type, { ...o }).privateKey),
    sign: (name: string, der: any, data: any, o: any) => crypto.sign(name || null, data, { key: privateKey(der), ...signing(o) } as any),
    verify: (name: string, der: any, data: any, signature: any, o: any) => crypto.verify(name || null, data, { key: publicKey(der), ...signing(o) } as any, signature),
    rsa(encrypt: boolean, der: any, data: any, padding: string, oaepHash?: string, oaepLabel?: any) {
      const o: any = { padding: padding === 'oaep' ? crypto.constants.RSA_PKCS1_OAEP_PADDING : crypto.constants.RSA_PKCS1_PADDING, oaepHash, oaepLabel };
      return encrypt ? crypto.publicEncrypt({ key: publicKey(der), ...o }, data) : crypto.privateDecrypt({ key: privateKey(der), ...o }, data);
    },
    ecdh: (a: any, b: any) => crypto.diffieHellman({ privateKey: privateKey(a), publicKey: publicKey(b) }),
  });
  const codecs: any = { gzip: zlib.gzipSync, gunzip: zlib.gunzipSync, deflate: zlib.deflateSync, inflate: zlib.inflateSync, deflateRaw: zlib.deflateRawSync, inflateRaw: zlib.inflateRawSync, unzip: zlib.unzipSync, brotliCompress: zlib.brotliCompressSync, brotliDecompress: zlib.brotliDecompressSync, zstdCompress: (zlib as any).zstdCompressSync, zstdDecompress: (zlib as any).zstdDecompressSync };
  N.zlib = natives({
    run: (mode: string, data: any, o: any) => codecs[mode](data, mode.startsWith('brotli') || mode.startsWith('zstd') ? {} : { level: o.level, windowBits: o.windowBits, finishFlush: o.finish === false ? zlib.constants.Z_SYNC_FLUSH : undefined }),
    crc32: (data: any, value: number) => (zlib as any).crc32(data, value),
  });
  const sockets = new Map<number, any>();
  let nextSocket = 1;
  const tell = (callback: any, event: string, data?: any) => zone.run(undefined, () => callback(event, data instanceof Error ? failure(data) : toRealm(data)));
  const wire = (id: number, socket: any, callback: any) => {
    sockets.set(id, socket);
    socket.on('data', (data: any) => tell(callback, 'data', data));
    socket.on('end', () => tell(callback, 'end'));
    socket.on('drain', () => tell(callback, 'drain'));
    socket.on('error', (error: any) => tell(callback, 'error', error));
    socket.on('close', () => { sockets.delete(id); tell(callback, 'close'); });
  };
  const secured = (socket: any, callback: any) => socket.on('secureConnect', () => tell(callback, 'secure', { authorized: socket.authorized, error: socket.authorizationError ? String(socket.authorizationError) : null, protocol: socket.getProtocol(), alpn: socket.alpnProtocol || null, cipher: socket.getCipher()?.name, peerCertificate: socket.getPeerCertificate()?.raw ?? null }));
  N.net = natives({
    connect(o: any, callback: any) {
      const id = nextSocket++;
      const base: any = o.path ? { path: o.path } : { host: o.host, port: o.port };
      const socket = o.tls ? tls.connect({ ...base, ...certificates(o.tls) }) : net.connect({ ...base, allowHalfOpen: true });
      socket.on('connect', () => tell(callback, 'connect', { address: socket.remoteAddress, port: socket.remotePort, localAddress: socket.localAddress, localPort: socket.localPort }));
      if (o.tls) secured(socket, callback);
      (socket as any).callback = callback;
      wire(id, socket, callback);
      return id;
    },
    startTls(id: number, o: any) {
      const plain = sockets.get(id), callback = plain.callback;
      for (const name of ['data', 'end', 'drain', 'error', 'close']) plain.removeAllListeners(name);
      const socket: any = tls.connect({ socket: plain, ...certificates(o) });
      secured(socket, callback);
      wire(id, socket, callback);
    },
    write: (id: number, data: any) => sockets.get(id)?.write(Buffer.from(bufferOf(data))) ?? true,
    end: (id: number) => { sockets.get(id)?.end(); },
    destroy: (id: number) => { sockets.get(id)?.destroy(); },
    pause: (id: number, on: boolean) => { on ? sockets.get(id)?.pause() : sockets.get(id)?.resume(); },
    option: (id: number, name: string, value: any) => { name === 'noDelay' ? sockets.get(id)?.setNoDelay(value) : sockets.get(id)?.setKeepAlive(!!value); },
    listen(o: any, callback: any) {
      const id = nextSocket++;
      const server = net.createServer({ allowHalfOpen: true, pauseOnConnect: true }, socket => {
        const sid = nextSocket++;
        sockets.set(sid, socket);
        tell(callback, 'connection', { socket: sid, address: socket.remoteAddress, port: socket.remotePort });
      });
      server.on('error', error => tell(callback, 'error', error)).on('close', () => tell(callback, 'close')).on('listening', () => { const a: any = server.address(); tell(callback, 'listening', typeof a === 'string' ? { address: a, port: 0 } : { address: a.address, port: a.port }); });
      server.listen(o.path ? { path: o.path } : { host: o.host, port: o.port ?? 0 });
      sockets.set(id, server);
      return id;
    },
    accept(id: number, callback: any) { const socket = sockets.get(id); socket.callback = callback; wire(id, socket, callback); setImmediate(() => socket.resume()); },
    closeServer: (id: number) => { sockets.get(id)?.close(); sockets.delete(id); },
    lookup: async (host: string, family: any) => (await dns.promises.lookup(host, { all: true, family })).map(a => ({ address: a.address, family: a.family })),
  });
  const children = new Map<number, childProcess.ChildProcess>();
  /** Hundredths of a second, of all that have ended. */
  const childrenCpu = () => { try { const [user, system] = fs.readFileSync('/proc/self/stat', 'utf8').split(') ')[1].split(' ').slice(13, 15); return (+user + +system) * 10000; } catch { return 0; } };
  const user = os.userInfo();
  const spawnOptions = (o: any): any => ({ cwd: o.cwd, env: { ...o.env }, stdio: [...o.stdio], detached: o.detached });
  N.process = natives({
    argv: options.argv, env, pid: process.pid, ppid: process.ppid, platform: process.platform, arch: process.arch, execPath: process.execPath,
    cwd: () => process.cwd(), chdir: (p: string) => errno(() => process.chdir(p)),
    exit: (code: number) => process.exit(code),
    write(fd: number, data: any) { const bytes = typeof data === 'string' ? Buffer.from(data) : bufferOf(data); let at = 0; while (at < bytes.length) { try { at += fs.writeSync(fd, bytes, at); } catch (error: any) { if (error.code !== 'EAGAIN') return; } } },
    columns: (fd: number) => (fd === 1 ? process.stdout.columns : process.stderr.columns) ?? 0,
    isTTY: (fd: number) => !!(fd === 0 ? process.stdin.isTTY : fd === 1 ? process.stdout.isTTY : process.stderr.isTTY),
    usage: () => { const m = process.memoryUsage(), c = process.cpuUsage(); return { rss: m.rss, heapUsed: m.heapUsed, userCpu: c.user, systemCpu: c.system, childrenCpu: childrenCpu() }; },
    cpus: { model: os.cpus()[0]?.model ?? '', count: os.cpus().length, available: os.availableParallelism() },
    memory: { total: os.totalmem(), free: os.freemem(), available: process.availableMemory() },
    hostname: os.hostname(), release: os.release(), user: { username: user.username, uid: user.uid, gid: user.gid, homedir: os.homedir(), shell: user.shell ?? '' },
    spawn(o: any, callback: any) {
      const id = nextSocket++;
      const child = childProcess.spawn(o.file, [...o.args], spawnOptions(o));
      children.set(id, child);
      for (let fd = 1; fd < (o.stdio.length ?? 3); fd++) { const stream: any = child.stdio[fd]; stream?.on('data', (data: any) => tell(callback, 'data', { fd, data })); stream?.on('end', () => tell(callback, 'end', { fd })); }
      child.on('error', error => tell(callback, 'error', error));
      child.on('exit', (code, signal) => tell(callback, 'exit', { code, signal }));
      child.stdin?.on('error', () => {});
      return { process: id, pid: child.pid ?? 0 };
    },
    writeStdin: (id: number, data: any) => children.get(id)?.stdin?.write(Buffer.from(bufferOf(data))) ?? true,
    closeStdin: (id: number) => { children.get(id)?.stdin?.end(); },
    kill: (pid: number, signal: any) => errno(() => process.kill(pid, signal)),
    spawnSync(o: any) {
      const r = childProcess.spawnSync(o.file, [...o.args], { ...spawnOptions(o), input: o.input && bufferOf(o.input), timeout: o.timeout, killSignal: o.killSignal, maxBuffer: 2 ** 30 });
      return { pid: r.pid, status: r.status, signal: r.signal, output: [...(r.output ?? [])], error: r.error && { message: r.error.message, code: (r.error as any).code } };
    },
  });
  for (const signal of ['SIGINT', 'SIGTERM', 'SIGHUP'] as const) process.on(signal, () => { if (!N.process.onSignal?.(signal)) process.exit(signal === 'SIGINT' ? 130 : 143); });
  const parts = (u: URL) => ({ href: u.href, origin: u.origin, protocol: u.protocol, username: u.username, password: u.password, host: u.host, hostname: u.hostname, port: u.port, pathname: u.pathname, search: u.search, hash: u.hash });
  N.url = natives({
    parse: (input: string, base?: string) => { try { return parts(new URL(input, base)); } catch { return null; } },
    set: (href: string, part: string, value: string) => { const u: any = new URL(href); try { u[part] = value; } catch {} return parts(u); },
    domainToASCII: url.domainToASCII, domainToUnicode: url.domainToUnicode,
  });

  // ---- a built app, as `vite preview` serves it
  const servers = new Map<number, http.Server>();
  const mime: Record<string, string> = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.woff2': 'font/woff2', '.wasm': 'application/wasm', '.txt': 'text/plain', '.webmanifest': 'application/manifest+json' };
  N.serve = native(async (o: any) => {
    const proxyFor = (target: string) => [...(o.proxies ?? [])].find((p: any) => target.startsWith(p.prefix));
    const server = http.createServer((request, response) => {
      const proxy = proxyFor(request.url!);
      if (proxy) {
        const to = new URL((proxy.stripPrefix ? request.url!.slice(proxy.prefix.length) : request.url!) || '/', proxy.target);
        const up = http.request(to, { method: request.method, headers: { ...request.headers, host: to.host } }, r => { response.writeHead(r.statusCode!, r.headers); r.pipe(response); });
        up.on('error', () => { response.writeHead(500).end(); });
        request.pipe(up);
        return;
      }
      const name = decodeURIComponent(new URL(request.url!, 'http://x').pathname);
      let target = path.join(o.directory, path.normalize('/' + name));
      if (fs.statSync(target, { throwIfNoEntry: false })?.isDirectory()) target = path.join(target, 'index.html');
      if (!fs.existsSync(target)) { if (!o.fallback) { response.writeHead(404).end(); return; } target = path.join(o.directory, o.fallback); }
      response.writeHead(200, { 'content-type': mime[path.extname(target)] ?? 'application/octet-stream' }).end(fs.readFileSync(target));
    });
    server.on('upgrade', (request, socket, head) => {
      const proxy = proxyFor(request.url!);
      if (!proxy) { socket.destroy(); return; }
      const to = new URL(proxy.target), up = net.connect(+to.port || 80, to.hostname, () => {
        up.write(`GET ${(proxy.stripPrefix ? request.url!.slice(proxy.prefix.length) : request.url!) || '/'} HTTP/1.1\r\n` + request.rawHeaders.map((h, i) => (i % 2 ? h + '\r\n' : h + ': ')).join('') + '\r\n');
        up.write(head);
        up.pipe(socket).pipe(up);
      });
      up.on('error', () => socket.destroy());
      socket.on('error', () => up.destroy());
    });
    await new Promise<void>((resolve, reject) => server.on('error', reject).listen(o.port, o.host ?? 'localhost', () => resolve()));
    const id = nextSocket++;
    servers.set(id, server);
    return { server: id, port: (server.address() as any).port };
  });
  N.closeServer = native((id: number) => { servers.get(id)?.closeAllConnections(); servers.get(id)?.close(); });

  N.request = native((context: number, request: any) => sendRequest(jars.get(context) ?? null, request));
  N.cancelRequest = native((token: number) => cancelRequest(token));
  N.newRequestContext = native((o: any) => { const id = 2e9 + nextSocket++; jars.set(id, new Jar(o?.storageState?.cookies)); return id; });
  N.closeRequestContext = native((id: number) => { jars.delete(id); });

  // ---- errors no one caught
  process.on('uncaughtException', error => { if (N.onError) N.onError(error, 'uncaughtException'); else { console.error(error); process.exit(1); } });
  process.on('unhandledRejection', (error: any, promise) => { if (N.onError) N.onError(error, 'unhandledRejection', promise); else { console.error(error); process.exit(1); } });

  Object.defineProperty(inside.global, '__blinkrun', { value: N, enumerable: false });
  // Before the library's loader is there, only the library's own modules are asked for.
  N.resolveModule = (specifier: string, referrer: string) => (specifier.startsWith('blinkrun:') ? specifier : 'blinkrun:' + path.posix.join(path.posix.dirname(referrer.slice(9)), specifier));
  N.importMeta = () => {};
  return { N, context, toRealm, native, requireModule, importModule, loaded };
}
