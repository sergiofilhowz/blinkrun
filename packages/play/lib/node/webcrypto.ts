import * as node from './crypto.ts';
import { Buffer } from './buffer.ts';
import { toBytes } from './fs.ts';

const DOMError = (message: string, name: string) => new (globalThis as any).DOMException(message, name);
const algorithm = (value: any) => { const a = typeof value === 'string' ? { name: value } : { ...value }; const known = ['HMAC', 'AES-GCM', 'AES-CBC', 'AES-CTR', 'PBKDF2', 'HKDF', 'RSASSA-PKCS1-v1_5', 'RSA-PSS', 'RSA-OAEP', 'ECDSA', 'ECDH', 'Ed25519', 'X25519', 'SHA-1', 'SHA-256', 'SHA-384', 'SHA-512'].find(n => n.toLowerCase() === String(a.name).toLowerCase()); if (!known) throw DOMError('Unrecognized algorithm name', 'NotSupportedError'); a.name = known; if (a.hash) a.hash = typeof a.hash === 'string' ? { name: a.hash } : a.hash; return a; };
const hashOf = (a: any, key?: any) => (a.hash ?? key?.algorithm.hash).name.toLowerCase().replace('-', '');
const buffer = (data: any) => new Uint8Array(data).buffer;

export class CryptoKey {
  type: string; extractable: boolean; algorithm: any; usages: string[]; _key: any;
  constructor(key: any, algorithm: any, extractable: boolean, usages: string[]) { this.type = key.type; this.extractable = extractable; this.algorithm = algorithm; this.usages = usages; Object.defineProperty(this, '_key', { value: key }); }
}
Object.defineProperty(CryptoKey.prototype, Symbol.toStringTag, { value: 'CryptoKey', configurable: true });
const need = (key: any, usage: string) => { if (!key.usages.includes(usage)) throw DOMError('The requested operation is not valid for the provided key', 'InvalidAccessError'); };
const rsaOptions = (a: any, key: any) => (a.name === 'RSA-PSS' ? { key: key._key, padding: node.constants.RSA_PKCS1_PSS_PADDING, saltLength: a.saltLength } : a.name === 'ECDSA' ? { key: key._key, dsaEncoding: 'ieee-p1363' } : key._key);

/** `key.algorithm`: what was asked, with the length of a secret, in the order of the standard's dictionaries. */
const described = ({ name, ...rest }: any, key: any) => (/^(HMAC|AES)/.test(name) ? { name, length: key.symmetricKeySize * 8, ...(rest.hash ? { hash: rest.hash } : {}) }
  : name.startsWith('RS') && key.asymmetricKeyDetails ? { name, modulusLength: key.asymmetricKeyDetails.modulusLength, publicExponent: rest.publicExponent ?? new Uint8Array([1, 0, 1]), hash: rest.hash } : { name, ...rest });

export class SubtleCrypto {
  async digest(a: any, data: any) { return buffer(node.createHash(algorithm(a).name.replace('-', '')).update(toBytes(data)).digest()); }
  async importKey(format: string, data: any, a: any, extractable: boolean, usages: string[]) {
    a = algorithm(a);
    let key: any;
    if (format === 'raw' && /^(EC|Ed|X)/.test(a.name)) {
      const bytes: any = Buffer.from(toBytes(data));
      key = node.createPublicKey({ format: 'jwk', key: a.namedCurve ? { kty: 'EC', crv: a.namedCurve, x: bytes.subarray(1, (bytes.length + 1) / 2).toString('base64url'), y: bytes.subarray((bytes.length + 1) / 2).toString('base64url') } : { kty: 'OKP', crv: a.name, x: bytes.toString('base64url') } });
    } else if (format === 'raw') key = node.createSecretKey(data);
    else if (format === 'jwk') key = data.kty === 'oct' ? node.createSecretKey(data.k, 'base64url') : data.d ? node.createPrivateKey({ key: data, format: 'jwk' }) : node.createPublicKey({ key: data, format: 'jwk' });
    else key = format === 'pkcs8' ? node.createPrivateKey({ key: toBytes(data), format: 'der', type: 'pkcs8' }) : node.createPublicKey({ key: toBytes(data), format: 'der', type: 'spki' });
    return new CryptoKey(key, described(a, key), extractable, [...usages]);
  }
  async exportKey(format: string, key: any) {
    if (!key.extractable) throw DOMError('key is not extractable', 'InvalidAccessError');
    if (format === 'jwk') {
      const { name, length, hash } = key.algorithm, bits = hash?.name.slice(4).replace(/^1$/, '');
      const alg = key.type === 'secret' ? (name === 'HMAC' ? `HS${bits || 1}` : `A${length}${name.slice(4)}`) : name === 'RSASSA-PKCS1-v1_5' ? `RS${bits || 1}` : name === 'RSA-PSS' ? `PS${bits || 1}` : name === 'RSA-OAEP' ? `RSA-OAEP${bits ? '-' + bits : ''}` : undefined;
      return { key_ops: key.usages, ext: key.extractable, ...(alg ? { alg } : {}), ...key._key.export({ format: 'jwk' }) };
    }
    if (format === 'raw' && key.type === 'public') { const { x, y } = key._key.export({ format: 'jwk' }); return buffer(y ? Buffer.concat([Buffer.from([4]), Buffer.from(x, 'base64url'), Buffer.from(y, 'base64url')]) : Buffer.from(x, 'base64url')); }
    return buffer(format === 'raw' ? key._key.export() : key._key.export({ format: 'der', type: format }));
  }
  async generateKey(a: any, extractable: boolean, usages: string[]): Promise<any> {
    a = algorithm(a);
    if (/^(HMAC|AES)/.test(a.name)) { const secret = node.createSecretKey(node.randomBytes((a.length ?? (hashOf(a) === 'sha256' || hashOf(a) === 'sha1' ? 512 : 1024)) / 8)); return new CryptoKey(secret, described(a, secret), extractable, [...usages]); }
    const pair = node.generateKeyPairSync(a.name.startsWith('RS') ? 'rsa' : a.name.startsWith('EC') ? 'ec' : a.name.toLowerCase(), { modulusLength: a.modulusLength, publicExponent: a.publicExponent && [...a.publicExponent].reduce((n: number, b: any) => n * 256 + b, 0), namedCurve: a.namedCurve });
    a = described(a, pair.privateKey);
    const mine = (list: string[]) => usages.filter(u => list.includes(u));
    return { publicKey: new CryptoKey(pair.publicKey, a, true, mine(['verify', 'encrypt', 'wrapKey'])), privateKey: new CryptoKey(pair.privateKey, a, extractable, mine(['sign', 'decrypt', 'unwrapKey', 'deriveKey', 'deriveBits'])) };
  }
  async sign(a: any, key: any, data: any) {
    a = algorithm(a);
    need(key, 'sign');
    if (a.name === 'HMAC') return buffer(node.createHmac(hashOf(key.algorithm), key._key).update(toBytes(data)).digest());
    return buffer(node.sign(a.name === 'Ed25519' ? null : hashOf(a, key), toBytes(data), rsaOptions(a, key)));
  }
  async verify(a: any, key: any, signature: any, data: any) {
    a = algorithm(a);
    need(key, 'verify');
    if (a.name === 'HMAC') { const mine = node.createHmac(hashOf(key.algorithm), key._key).update(toBytes(data)).digest(); return mine.length === toBytes(signature).length && node.timingSafeEqual(mine, signature); }
    return node.verify(a.name === 'Ed25519' ? null : hashOf(a, key), toBytes(data), rsaOptions(a, key), toBytes(signature));
  }
  async _cipher(encrypt: boolean, a: any, key: any, data: any) {
    a = algorithm(a);
    if (a.name === 'RSA-OAEP') return buffer((encrypt ? node.publicEncrypt : node.privateDecrypt)({ key: key._key, oaepHash: hashOf(key.algorithm), oaepLabel: a.label }, toBytes(data)));
    const mode = a.name.slice(4).toLowerCase(), name = `aes-${key._key.symmetricKeySize * 8}-${mode}`, length = (a.tagLength ?? 128) / 8;
    let bytes = toBytes(data);
    const cipher: any = (encrypt ? node.createCipheriv : node.createDecipheriv)(name, key._key, a.iv ?? a.counter, { authTagLength: length });
    if (mode === 'gcm') { if (a.additionalData) cipher.setAAD(a.additionalData); if (!encrypt) { cipher.setAuthTag(bytes.subarray(bytes.length - length)); bytes = bytes.subarray(0, bytes.length - length); } }
    cipher.update(bytes);
    let out: any;
    try { out = cipher.final(); } catch { throw DOMError('The operation failed for an operation-specific reason', 'OperationError'); }
    return buffer(mode === 'gcm' && encrypt ? Buffer.concat([out, cipher.getAuthTag()]) : out);
  }
  async encrypt(a: any, key: any, data: any) { need(key, 'encrypt'); return this._cipher(true, a, key, data); }
  async decrypt(a: any, key: any, data: any) { need(key, 'decrypt'); return this._cipher(false, a, key, data); }
  async deriveBits(a: any, key: any, length: number) {
    a = algorithm(a);
    if (a.name === 'PBKDF2') return buffer(node.pbkdf2Sync(key._key.export(), a.salt, a.iterations, length / 8, hashOf(a)));
    if (a.name === 'HKDF') return node.hkdfSync(hashOf(a), key._key, a.salt, a.info, length / 8);
    return buffer(node.diffieHellman({ privateKey: key._key, publicKey: a.public._key }).subarray(0, length === null || length === undefined ? undefined : length / 8));
  }
  async deriveKey(a: any, key: any, derived: any, extractable: boolean, usages: string[]) { const d = algorithm(derived); return this.importKey('raw', await this.deriveBits(a, key, d.length ?? 512), derived, extractable, usages); }
  async wrapKey(format: string, key: any, wrapping: any, a: any) { const data: any = await this.exportKey(format, key); return this._cipher(true, a, wrapping, format === 'jwk' ? Buffer.from(JSON.stringify(data)) : data); }
  async unwrapKey(format: string, data: any, key: any, a: any, wrapped: any, extractable: boolean, usages: string[]) { const raw = await this._cipher(false, a, key, data); return this.importKey(format, format === 'jwk' ? JSON.parse(Buffer.from(raw).toString()) : raw, wrapped, extractable, usages); }
}
export class Crypto { subtle = new SubtleCrypto(); getRandomValues(array: any) { return node.randomFillSync(array); } randomUUID() { return node.randomUUID(); } }
export const crypto = new Crypto();
