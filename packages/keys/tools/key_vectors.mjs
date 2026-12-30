// Prints what Node's OpenSSL answers with fresh keys:
// `node tools/key_vectors.mjs curve > src/curve/testdata/vectors.txt`, `node tools/key_vectors.mjs rsa > src/rsa/testdata/vectors.txt`
import { generateKeyPairSync, sign, createHash, diffieHellman, constants, publicEncrypt, createECDH } from 'node:crypto'
const hex = b => Buffer.from(b).toString('hex') || '-'
const b64 = s => Buffer.from(s, 'base64url')
const message = Buffer.from('what is signed')
if (process.argv[2] === 'curve') {
  for (const [name, hash] of [['prime256v1', 'sha256'], ['prime256v1', 'sha512'], ['secp384r1', 'sha384'], ['secp521r1', 'sha512'], ['secp521r1', 'sha256'], ['secp256k1', 'sha256']]) {
    for (let i = 0; i < 3; i++) {
      const a = generateKeyPairSync('ec', { namedCurve: name }), b = generateKeyPairSync('ec', { namedCurve: name })
      const k = a.privateKey.export({ format: 'jwk' }), o = b.publicKey.export({ format: 'jwk' })
      const other = Buffer.concat([Buffer.from([4]), b64(o.x), b64(o.y)])
      const short = createECDH(name); short.setPrivateKey(b64(b.privateKey.export({ format: 'jwk' }).d))
      console.log('ec', name, hash, hex(b64(k.d)), hex(b64(k.x)), hex(b64(k.y)), hex(sign(hash, message, { key: a.privateKey, dsaEncoding: 'ieee-p1363' })),
        hex(createHash(hash).update(message).digest()), hex(other), hex(short.getPublicKey(null, 'compressed')), hex(diffieHellman({ privateKey: a.privateKey, publicKey: b.publicKey })))
    }
  }
  for (let i = 0; i < 4; i++) {
    const a = generateKeyPairSync('ed25519'), k = a.privateKey.export({ format: 'jwk' }), m = message.subarray(0, i * 4)
    console.log('ed', hex(b64(k.d)), hex(b64(k.x)), hex(m), hex(sign(null, m, a.privateKey)))
    const x = generateKeyPairSync('x25519'), y = generateKeyPairSync('x25519'), xj = x.privateKey.export({ format: 'jwk' })
    console.log('x', hex(b64(xj.d)), hex(b64(xj.x)), hex(b64(y.publicKey.export({ format: 'jwk' }).x)), hex(diffieHellman({ privateKey: x.privateKey, publicKey: y.publicKey })))
  }
} else {
  for (const bits of [1024, 1025, 2048, 3072]) {
    const { privateKey: k, publicKey } = generateKeyPairSync('rsa', { modulusLength: bits })
    const j = k.export({ format: 'jwk' })
    console.log('key', ...['n', 'e', 'd', 'p', 'q', 'dp', 'dq', 'qi'].map(x => hex(b64(j[x]))))
    for (const hash of ['md5', 'sha1', 'sha224', 'sha256', 'sha384', 'sha512', 'ripemd160', 'sha512-256', 'sha3-256']) {
      const digest = createHash(hash).update(message).digest()
      console.log('sign', hash, hex(digest), hex(sign(hash === 'sha512-256' ? 'RSA-SHA512/256' : hash === 'sha3-256' ? 'RSA-SHA3-256' : hash, message, k)))
    }
    for (const [hash, salt] of [['sha256', 32], ['sha1', 0], ['sha512', 20], ['sha384', 48]]) console.log('pss', hash, salt, hex(createHash(hash).update(message).digest()), hex(sign(hash, message, { key: k, padding: constants.RSA_PKCS1_PSS_PADDING, saltLength: salt })))
    for (const hash of ['sha1', 'sha256']) for (const label of ['', 'a label']) console.log('oaep', hash, hex(Buffer.from(label)), hex(message), hex(publicEncrypt({ key: publicKey, oaepHash: hash, oaepLabel: Buffer.from(label) }, message)))
    console.log('encrypt', hex(message), hex(publicEncrypt({ key: publicKey, padding: constants.RSA_PKCS1_PADDING }, message)))
  }
}
