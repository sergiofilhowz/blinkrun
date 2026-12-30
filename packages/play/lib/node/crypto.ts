import { Buffer, wrap } from './buffer.ts';
import { argumentError, codeError, library, plainError, rangeError } from './errors.ts';
import { toBytes } from './fs.ts';
import { Transform } from './stream.ts';
import { nextTick } from './timers.ts';

const native = globalThis.__blinkrun.crypto;
const guard = <T>(run: () => T): T => { try { return run(); } catch (failure) { throw plainError(failure); } };
const output = (bytes: any, encoding?: any) => (encoding && encoding !== 'buffer' ? wrap(bytes).toString(encoding) : wrap(bytes));
const later = (callback: any, run: () => any) => { let error: any = null, value: any; try { value = run(); } catch (e) { error = e; } nextTick(() => (error ? callback(error) : callback(null, value))); };

const hashes = ['md5', 'ripemd160', 'sha1', 'sha224', 'sha256', 'sha3-256', 'sha3-384', 'sha3-512', 'sha384', 'sha512', 'sha512-256'];
export const getHashes = () => [...hashes, ...hashes.map(h => 'RSA-' + h.toUpperCase())];
function hashName(name: any, what = 'algorithm'): string {
  if (typeof name !== 'string') throw argumentError(what, 'of type string', name);
  const plain = name.toLowerCase().replace(/^rsa-/, '').replace(/^sha-/, 'sha').replace('sha512/', 'sha512-').replace('withrsaencryption', '').replace('rmd160', 'ripemd160');
  if (!hashes.includes(plain)) throw new Error('Digest method not supported');
  return plain;
}

/** Gathers what it is given: the natives take it whole. */
class Gathering extends (Transform as any) {
  _parts: any[] = [];
  _done = false;
  update(data: any, encoding?: any) {
    if (this._done) throw codeError(Error, 'ERR_CRYPTO_HASH_FINALIZED', 'Digest already called');
    if (typeof data !== 'string' && !ArrayBuffer.isView(data)) throw argumentError('data', 'of type string or an instance of Buffer, TypedArray, or DataView', data);
    // A copy: the caller may use its buffer again before the end.
    this._parts.push(typeof data === 'string' ? toBytes(data, encoding) : new Uint8Array(toBytes(data)));
    return this;
  }
  _all() { if (this._done) throw codeError(Error, 'ERR_CRYPTO_HASH_FINALIZED', 'Digest already called'); this._done = true; return this._parts.length === 1 ? this._parts[0] : Buffer.concat(this._parts); }
  _transform(chunk: any, encoding: any, callback: any) { this.update(chunk, encoding); callback(); }
}
export class Hash extends Gathering {
  _name: string;
  constructor(name: any) { super(); this._name = hashName(name); }
  digest(encoding?: any) { const data = this._all(); return output(guard(() => native.hash(this._name, data)), encoding); }
  copy() { const copy = new Hash(this._name); copy._parts = [...this._parts]; return copy; }
  _flush(callback: any) { callback(null, this.digest()); }
}
export class Hmac extends Gathering {
  _name: string; _key: any;
  constructor(name: any, key: any) { super(); this._name = hashName(name, 'hmac'); this._key = secretBytes(key); }
  digest(encoding?: any) { if (this._done) return output(new Uint8Array(0), encoding); const data = this._all(); return output(guard(() => native.hmac(this._name, this._key, data)), encoding); }
  _flush(callback: any) { callback(null, this.digest()); }
}
export const createHash = (name: any) => new Hash(name);
export const createHmac = (name: any, key: any) => new Hmac(name, key);
export const hash = (name: string, data: any, encoding: any = 'hex') => new Hash(name).update(data).digest(encoding);

export function randomBytes(size: any, callback?: any): any {
  if (typeof size !== 'number') throw argumentError('size', 'of type number', size);
  if (callback) return later(callback, () => wrap(native.randomBytes(size)));
  return wrap(native.randomBytes(size));
}
export function randomFillSync(buffer: any, offset = 0, size?: number) { const view = new Uint8Array(buffer.buffer ?? buffer, buffer.byteOffset ?? 0, buffer.byteLength); view.set(native.randomBytes(size ?? view.length - offset), offset); return buffer; }
export function randomFill(buffer: any, ...rest: any[]) { const callback = rest.pop(); later(callback, () => randomFillSync(buffer, ...rest)); }
export function randomInt(min: any, max?: any, callback?: any): any {
  if (max === undefined || typeof max === 'function') { callback = max; max = min; min = 0; }
  if (!(max > min)) throw rangeError('max', `greater than the value of "min" (${min})`, max);
  const range = max - min, limit = 2 ** 48 - (2 ** 48 % range);
  const draw = (): number => { for (;;) { const n = wrap(native.randomBytes(6)).readUIntBE(0, 6); if (n < limit) return min + (n % range); } };
  if (callback) return later(callback, draw);
  return draw();
}
export function randomUUID(): string {
  const bytes = native.randomBytes(16);
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  const hex = wrap(bytes).toString('hex');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}
export function timingSafeEqual(a: any, b: any): boolean {
  a = toBytes(a);
  b = toBytes(b);
  if (a.length !== b.length) throw codeError(RangeError, 'ERR_CRYPTO_TIMING_SAFE_EQUAL_LENGTH', 'Input buffers must have the same byte length');
  let different = 0;
  for (let i = 0; i < a.length; i++) different |= a[i] ^ b[i];
  return different === 0;
}

export function pbkdf2Sync(password: any, salt: any, iterations: number, length: number, digest: string) { return wrap(guard(() => native.pbkdf2(toBytes(password), toBytes(salt), iterations, length, hashName(digest, 'digest')))); }
export const pbkdf2 = (password: any, salt: any, iterations: number, length: number, digest: string, callback: any) => later(callback, () => pbkdf2Sync(password, salt, iterations, length, digest));
export function scryptSync(password: any, salt: any, length: number, o: any = {}) { return wrap(guard(() => native.scrypt(toBytes(password), toBytes(salt), length, o.N ?? o.cost ?? 16384, o.r ?? o.blockSize ?? 8, o.p ?? o.parallelization ?? 1))); }
export function scrypt(password: any, salt: any, length: number, options: any, callback?: any) { if (typeof options === 'function') { callback = options; options = {}; } later(callback, () => scryptSync(password, salt, length, options)); }
export function hkdfSync(digest: string, key: any, salt: any, info: any, length: number): ArrayBuffer {
  const name = hashName(digest, 'digest'), secret = native.hmac(name, toBytes(salt).length ? toBytes(salt) : new Uint8Array(1), secretBytes(key));
  let block: any = new Uint8Array(0), out: any = Buffer.alloc(0);
  for (let i = 1; out.length < length; i++) { block = native.hmac(name, secret, Buffer.concat([block, toBytes(info), new Uint8Array([i])])); out = Buffer.concat([out, block]); }
  return new Uint8Array(out.subarray(0, length)).buffer;
}
export const hkdf = (digest: string, key: any, salt: any, info: any, length: number, callback: any) => later(callback, () => hkdfSync(digest, key, salt, info, length));

// ---- keys
const infoOf = new WeakMap<any, any>();
export class KeyObject {
  type: 'secret' | 'public' | 'private';
  constructor(type: any, info: any) { this.type = type; infoOf.set(this, info); }
  static from(key: any) { return key._key; }
  get asymmetricKeyType() { return this.type === 'secret' ? undefined : infoOf.get(this).asymmetricKeyType; }
  get asymmetricKeyDetails() { return this.type === 'secret' ? undefined : { ...infoOf.get(this).details }; }
  get symmetricKeySize() { return this.type === 'secret' ? infoOf.get(this).length : undefined; }
  export(options: any = {}): any {
    const info = infoOf.get(this);
    if (this.type === 'secret') return options.format === 'jwk' ? { kty: 'oct', k: wrap(info).toString('base64url') } : Buffer.from(info);
    if (options.format === 'jwk') {
      const jwk: any = { kty: info.asymmetricKeyType === 'rsa' ? 'RSA' : info.asymmetricKeyType === 'ec' ? 'EC' : 'OKP' };
      for (const key of Object.keys(info.jwk)) jwk[key] = typeof info.jwk[key] === 'string' ? info.jwk[key] : wrap(info.jwk[key]).toString('base64url');
      return jwk;
    }
    if (options.format === 'der') return Buffer.from(info.der);
    const label = this.type === 'public' ? 'PUBLIC KEY' : 'PRIVATE KEY';
    return `-----BEGIN ${label}-----\n${wrap(info.der).toString('base64').replace(/(.{64})/g, '$1\n').trimEnd()}\n-----END ${label}-----\n`;
  }
  equals(other: KeyObject) { return this.type === other.type && wrap(this.type === 'secret' ? infoOf.get(this) : infoOf.get(this).der).equals(infoOf.get(other).der ?? infoOf.get(other)); }
}
Object.defineProperty(KeyObject.prototype, Symbol.toStringTag, { value: 'KeyObject', configurable: true });
export const createSecretKey = (key: any, encoding?: any) => new KeyObject('secret', new Uint8Array(toBytes(key, encoding)));
/** The bytes of a secret given as text, bytes, a KeyObject or a CryptoKey. */
function secretBytes(key: any): any {
  if (key?._key instanceof KeyObject) key = key._key;
  if (key instanceof KeyObject) { if (key.type !== 'secret') throw codeError(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', `Invalid key object type ${key.type}, expected secret.`); return infoOf.get(key); }
  if (key === undefined || key === null) throw argumentError('key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey', key);
  return toBytes(key);
}
function parseKey(input: any, wanted: 'public' | 'private'): any {
  let key = input, passphrase: any;
  if (input?._key instanceof KeyObject) key = input._key;
  if (key instanceof KeyObject) return asWanted(key, wanted);
  if (typeof input === 'object' && !ArrayBuffer.isView(input) && !(input instanceof ArrayBuffer)) {
    key = input.key;
    if (key instanceof KeyObject) return asWanted(key, wanted);
    passphrase = input.passphrase === undefined ? undefined : toBytes(input.passphrase);
    if (input.format === 'jwk') { if (typeof key !== 'object' || !key) throw argumentError('key.key', 'of type object', key); return guard(() => native.key(key, wanted)); }
  }
  if (typeof key !== 'string' && !ArrayBuffer.isView(key) && !(key instanceof ArrayBuffer)) throw argumentError('key', 'of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey', key);
  return guard(() => native.key(toBytes(key), wanted, passphrase));
}
function asWanted(key: KeyObject, wanted: string) {
  if (key.type === 'secret') throw codeError(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', `Invalid key object type secret, expected ${wanted}.`);
  if (wanted === 'public' && key.type === 'private') { const { d, p, q, dp, dq, qi, ...jwk } = infoOf.get(key).jwk; return guard(() => native.key(new KeyObject('public', { ...infoOf.get(key), jwk }).export({ format: 'jwk' }), 'public')); }
  if (wanted === 'private' && key.type === 'public') throw codeError(TypeError, 'ERR_CRYPTO_INVALID_KEY_OBJECT_TYPE', 'Invalid key object type public, expected private.');
  return infoOf.get(key);
}
export const createPrivateKey = (key: any) => new KeyObject('private', parseKey(key, 'private'));
export const createPublicKey = (key: any) => new KeyObject('public', parseKey(key, 'public'));
export function generateKeyPairSync(type: any, options: any = {}): any {
  const info = guard(() => native.generateKey(type, { modulusLength: options.modulusLength, publicExponent: options.publicExponent, namedCurve: { 'P-256': 'prime256v1', 'P-384': 'secp384r1', 'P-521': 'secp521r1' }[options.namedCurve as string] ?? options.namedCurve }));
  const privateKey = new KeyObject('private', info), publicKey = createPublicKey(privateKey);
  return { publicKey: options.publicKeyEncoding ? publicKey.export(options.publicKeyEncoding) : publicKey, privateKey: options.privateKeyEncoding ? privateKey.export(options.privateKeyEncoding) : privateKey };
}
export const generateKeyPair = (type: any, options: any, callback: any) => { let pair: any, error: any = null; try { pair = generateKeyPairSync(type, options); } catch (e) { error = e; } nextTick(() => (error ? callback(error) : callback(null, pair.publicKey, pair.privateKey))); };
export const generateKeySync = (_type: string, options: any) => createSecretKey(randomBytes(options.length / 8));

// ---- signatures
const signOptions = (key: any, type: string) => {
  const pss = key?.padding === constants.RSA_PKCS1_PSS_PADDING;
  return { padding: type.startsWith('rsa') ? ((pss || type === 'rsa-pss' ? 'pss' : 'pkcs1') as any) : undefined, saltLength: key?.saltLength, dsaEncoding: key?.dsaEncoding };
};
export function sign(algorithm: any, data: any, key: any, callback?: any): any {
  const run = () => { const info = parseKey(key, 'private'); return wrap(guard(() => native.sign(algorithm ? hashName(algorithm) : '', info.der, toBytes(data), signOptions(key, info.asymmetricKeyType)))); };
  return callback ? later(callback, run) : run();
}
export function verify(algorithm: any, data: any, key: any, signature: any, callback?: any): any {
  const run = () => { const info = parseKey(key, 'public'); return guard(() => native.verify(algorithm ? hashName(algorithm) : '', info.der, toBytes(data), toBytes(signature), signOptions(key, info.asymmetricKeyType))); };
  return callback ? later(callback, run) : run();
}
class Sign extends Gathering {
  _name: string;
  constructor(name: any) { super(); try { this._name = hashName(name); } catch { throw codeError(Error, 'ERR_CRYPTO_INVALID_DIGEST', `Invalid digest: ${name}`); } }
  sign(key: any, encoding?: any) { return output(sign(this._name, this._all(), key), encoding); }
}
class Verify extends Gathering {
  _name: string;
  constructor(name: any) { super(); this._name = hashName(name); }
  verify(key: any, signature: any, encoding?: any) { return verify(this._name, this._all(), key, toBytes(signature, encoding)); }
}
export { Sign, Verify };
export const createSign = (name: any) => new Sign(name);
export const createVerify = (name: any) => new Verify(name);

const oaep = (key: any) => (key?.padding === constants.RSA_PKCS1_PADDING ? 'pkcs1' : 'oaep') as any;
export const publicEncrypt = (key: any, data: any) => wrap(guard(() => native.rsa(true, parseKey(key, 'public').der, toBytes(data), oaep(key), key?.oaepHash ?? 'sha1', key?.oaepLabel && toBytes(key.oaepLabel))));
export const privateDecrypt = (key: any, data: any) => wrap(guard(() => native.rsa(false, parseKey(key, 'private').der, toBytes(data), oaep(key), key?.oaepHash ?? 'sha1', key?.oaepLabel && toBytes(key.oaepLabel))));
export const diffieHellman = ({ privateKey, publicKey }: any) => wrap(guard(() => native.ecdh(parseKey(privateKey, 'private').der, parseKey(publicKey, 'public').der)));

// ---- ciphers
class Cipher extends Gathering {
  _name: string; _key: any; _iv: any; _encrypt: boolean; _options: any; _aad: any; _tag: any; _padding = true;
  constructor(name: string, key: any, iv: any, options: any, encrypt: boolean) {
    super();
    this._name = String(name).toLowerCase().replace(/^id-aes(\d+)-gcm$/, 'aes-$1-gcm');
    this._key = secretBytes(key);
    this._iv = iv === null ? null : toBytes(iv);
    this._options = options;
    this._encrypt = encrypt;
    const bits = /^aes-(128|192|256)-(cbc|ctr|gcm|ecb)$/.exec(this._name);
    if (!bits) throw codeError(Error, 'ERR_CRYPTO_UNKNOWN_CIPHER', 'Unknown cipher');
    if (this._key.length !== +bits[1] / 8) throw codeError(RangeError, 'ERR_CRYPTO_INVALID_KEYLEN', 'Invalid key length');
    if (bits[2] !== 'gcm' && bits[2] !== 'ecb' && this._iv?.length !== 16) throw codeError(TypeError, 'ERR_CRYPTO_INVALID_IV', 'Invalid initialization vector');
  }
  setAAD(data: any) { this._aad = toBytes(data); return this; }
  setAutoPadding(on = true) { this._padding = on; return this; }
  setAuthTag(tag: any, encoding?: any) { this._tag = toBytes(tag, encoding); return this; }
  getAuthTag() { return wrap(this._tag); }
  /** Everything comes out of `final`: what the pieces add up to is the same. */
  update(data: any, encoding?: any, out?: any) { super.update(data, encoding); return out ? '' : Buffer.alloc(0); }
  final(encoding?: any) {
    const data = this._all(), gcm = this._name.endsWith('gcm');
    let result = guard(() => native.cipher(this._name, this._encrypt, this._key, data, { iv: this._iv, aad: this._aad, tag: this._encrypt ? undefined : this._tag, tagLength: this._options?.authTagLength ?? 16, padding: this._padding }));
    if (gcm && this._encrypt) { const at = result.length - (this._options?.authTagLength ?? 16); this._tag = result.subarray(at); result = result.subarray(0, at); }
    return output(result, encoding);
  }
  _flush(callback: any) { try { callback(null, this.final()); } catch (error) { callback(error); } }
}
export const createCipheriv = (name: string, key: any, iv: any, options?: any) => new Cipher(name, key, iv, options, true);
export const createDecipheriv = (name: string, key: any, iv: any, options?: any) => new Cipher(name, key, iv, options, false);
export { Cipher as Cipheriv, Cipher as Decipheriv };
export const getCiphers = () => ['128', '192', '256'].flatMap(bits => ['cbc', 'ctr', 'ecb', 'gcm'].map(mode => `aes-${bits}-${mode}`));
export const getCurves = () => ['prime256v1', 'secp256k1', 'secp384r1', 'secp521r1'];
export const getFips = () => 0;
export const constants = { RSA_PKCS1_PADDING: 1, RSA_NO_PADDING: 3, RSA_PKCS1_OAEP_PADDING: 4, RSA_PKCS1_PSS_PADDING: 6, RSA_PSS_SALTLEN_DIGEST: -1, RSA_PSS_SALTLEN_AUTO: -2, RSA_PSS_SALTLEN_MAX_SIGN: -2 };
export const getRandomValues = (array: any) => randomFillSync(array);
const web = () => library('node/webcrypto.ts');
export class X509Certificate { constructor() { throw new Error('X509Certificate is not there in Blinkrun'); } }
export default {
  Hash, Hmac, KeyObject, Sign, Verify, Cipheriv: Cipher, Decipheriv: Cipher, X509Certificate, createHash, createHmac, hash, getHashes, randomBytes, pseudoRandomBytes: randomBytes, randomFillSync, randomFill, randomInt, randomUUID, timingSafeEqual,
  pbkdf2, pbkdf2Sync, scrypt, scryptSync, hkdf, hkdfSync, createSecretKey, createPrivateKey, createPublicKey, generateKeyPair, generateKeyPairSync, generateKeySync, sign, verify, createSign, createVerify, publicEncrypt, privateDecrypt, diffieHellman,
  createCipheriv, createDecipheriv, getCiphers, getCurves, getFips, constants, getRandomValues, get webcrypto() { return web().crypto; }, get subtle() { return web().crypto.subtle; },
};
/** ES modules import it by name: `import { webcrypto } from 'crypto'`. */
export const webcrypto: any = { get subtle() { return web().crypto.subtle; }, getRandomValues, randomUUID };
export const subtle: any = new Proxy({}, { get: (_, name) => web().crypto.subtle[name] });
