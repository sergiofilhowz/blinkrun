// TLS, HTTPS, websockets and Web Crypto. The servers run in a process of plain Node (servers.cjs), so that only the client side is compared.
import { spawn, execFileSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as https from 'node:https';
import * as os from 'node:os';
import * as path from 'node:path';
import * as tls from 'node:tls';

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'secure-'));
execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', dir + '/key.pem', '-out', dir + '/cert.pem', '-days', '2', '-subj', '/CN=localhost', '-addext', 'subjectAltName=DNS:localhost,IP:127.0.0.1'], { stdio: 'ignore' });
const server = spawn('node', [path.join(path.dirname(new URL(import.meta.url).pathname), 'servers.cjs'), dir], { stdio: ['pipe', 'pipe', 'inherit'] });
const port = await new Promise(resolve => server.stdout.once('data', data => resolve(+data)));
const ca = fs.readFileSync(dir + '/cert.pem'), get = (options, body) => new Promise(resolve => {
  const request = https.request({ host: '127.0.0.1', port, ...options }, response => { const all = [], { authorized } = response.socket; response.on('data', d => all.push(d)).on('end', () => resolve([response.statusCode, response.headers['x-path'], Buffer.concat(all).toString(), authorized])); });
  request.on('error', error => resolve(['error', error.code]));
  request.end(body);
});
console.log(await get({ path: '/untrusted' }), await get({ path: '/given', ca }), await get({ path: '/any', rejectUnauthorized: false, method: 'POST' }, 'x'.repeat(100000)));
console.log(await get({ path: '/wrong', ca, servername: 'other.example' }));
await new Promise(resolve => { const socket = tls.connect({ host: '127.0.0.1', port, ca, servername: 'localhost' }, () => { console.log(socket.authorized, socket.encrypted, socket.getProtocol()); socket.write('GET /raw HTTP/1.0\r\n\r\n'); }); let all = ''; socket.on('data', d => (all += d)).on('close', () => { console.log(all.split('\r\n')[0], all.endsWith('GET /raw 0')); resolve(); }); });

const plain = port + 1;
for (const [url, protocols] of [[`ws://127.0.0.1:${plain}/chat?x=1`, ['one', 'two']], [`ws://127.0.0.1:${plain}/refuse`], [`ws://127.0.0.1:1/`]]) {
  const socket = new WebSocket(url, protocols), log = [];
  socket.binaryType = 'arraybuffer';
  console.log(socket.readyState, socket.url.replace(/\d{4,}/, 'port'));
  await new Promise(resolve => {
    socket.addEventListener('open', () => { log.push('open', socket.protocol, socket.readyState); socket.send('hello é'); socket.send(new Uint8Array([1, 2, 3])); socket.send('long:' + 'y'.repeat(70000)); socket.send('ping me'); });
    socket.onmessage = ({ data }) => { log.push(typeof data === 'string' ? (data.length > 100 ? data.length : data) : [...new Uint8Array(data)].join()); if (data === 'in two parts') socket.send('close me'); };
    socket.onerror = event => log.push(event.type);
    socket.onclose = event => { log.push('close', event.code, event.reason, event.wasClean, socket.readyState); resolve(); };
  });
  console.log(log);
}
try { new WebSocket('nope'); } catch (error) { console.log(error.name, error instanceof SyntaxError || error.constructor.name); }

const { subtle } = globalThis.crypto, bytes = text => new TextEncoder().encode(text), hex = data => Buffer.from(data).toString('hex');
for (const name of ['SHA-1', 'SHA-256', 'SHA-384', 'SHA-512']) console.log(name, hex(await subtle.digest(name, bytes('abc'))));
const secret = await subtle.importKey('raw', bytes('0123456789abcdef'), 'AES-GCM', true, ['encrypt', 'decrypt']);
const sealed = await subtle.encrypt({ name: 'AES-GCM', iv: bytes('twelve bytes'), additionalData: bytes('more') }, secret, bytes('secret text'));
console.log(hex(sealed), new TextDecoder().decode(await subtle.decrypt({ name: 'AES-GCM', iv: bytes('twelve bytes'), additionalData: bytes('more') }, secret, sealed)));
await subtle.decrypt({ name: 'AES-GCM', iv: bytes('twelve bytes') }, secret, sealed).catch(error => console.log(error.name, error.constructor.name));
console.log(await subtle.exportKey('jwk', secret), secret.type, secret.extractable, secret.algorithm, secret.usages);
const cbc = await subtle.importKey('raw', bytes('0123456789abcdef'), 'AES-CBC', false, ['encrypt']);
console.log(hex(await subtle.encrypt({ name: 'AES-CBC', iv: bytes('0123456789abcdef') }, cbc, bytes('secret text'))));
await subtle.exportKey('raw', cbc).catch(error => console.log(error.name));
const pair = await subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify']), signature = await subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, pair.privateKey, bytes('a'));
console.log(signature.byteLength, await subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, pair.publicKey, signature, bytes('a')), await subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, pair.publicKey, signature, bytes('b')), (await subtle.exportKey('raw', pair.publicKey)).byteLength, Object.keys(await subtle.exportKey('jwk', pair.publicKey)).sort());
const other = await subtle.generateKey({ name: 'ECDH', namedCurve: 'P-256' }, true, ['deriveBits']), mine = await subtle.generateKey({ name: 'ECDH', namedCurve: 'P-256' }, true, ['deriveBits']);
console.log(hex(await subtle.deriveBits({ name: 'ECDH', public: other.publicKey }, mine.privateKey, 256)) === hex(await subtle.deriveBits({ name: 'ECDH', public: mine.publicKey }, other.privateKey, 256)));
const material = await subtle.importKey('raw', bytes('password'), 'HKDF', false, ['deriveBits']);
console.log(hex(await subtle.deriveBits({ name: 'HKDF', hash: 'SHA-256', salt: bytes('salt'), info: bytes('info') }, material, 256)));
const rsa = await subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify']);
console.log(await subtle.verify('RSASSA-PKCS1-v1_5', rsa.publicKey, await subtle.sign('RSASSA-PKCS1-v1_5', rsa.privateKey, bytes('a')), bytes('a')), rsa.privateKey.type, rsa.publicKey.usages);
for (const [algorithm, usages] of [[{ name: 'HMAC', hash: 'SHA-1' }, ['sign']], [{ name: 'HMAC', hash: 'SHA-512' }, ['sign', 'verify']], [{ name: 'AES-CBC', length: 256 }, ['encrypt']], [{ name: 'AES-CTR', length: 128 }, ['encrypt']], [{ name: 'RSA-PSS', hash: 'SHA-384', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) }, ['sign']], [{ name: 'RSA-OAEP', hash: 'SHA-1', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) }, ['encrypt', 'decrypt']]]) {
  const made = await subtle.generateKey(algorithm, true, usages), key = made.privateKey ?? made, { alg, kty, key_ops, k } = await subtle.exportKey('jwk', key);
  console.log(key.algorithm, alg, kty, key_ops, k?.length);
}
console.log((await subtle.importKey('raw', bytes('p'), 'PBKDF2', false, ['deriveBits'])).algorithm, (await subtle.importKey('raw', bytes('p'), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'])).algorithm);
console.log((await subtle.importKey('jwk', await subtle.exportKey('jwk', rsa.publicKey), { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, true, ['verify'])).algorithm);
console.log(crypto.randomUUID().length, crypto.getRandomValues(new Uint8Array(4)).length);
server.stdin.end();
fs.rmSync(dir, { recursive: true });
