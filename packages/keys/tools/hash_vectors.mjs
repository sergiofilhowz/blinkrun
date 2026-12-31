// Prints what Node's OpenSSL answers, one case on a line: `node tools/hash_vectors.mjs > src/hash/testdata/vectors.txt`
import { createHash, createHmac, pbkdf2Sync, hkdfSync, scryptSync } from 'node:crypto'
const names = ['md5', 'sha1', 'sha224', 'sha256', 'sha384', 'sha512', 'sha512-256', 'sha3-256', 'sha3-384', 'sha3-512', 'ripemd160']
const bytes = (n, seed) => Buffer.from(Array.from({ length: n }, (_, i) => (i * 167 + seed * 31 + (i >> 3)) & 255))
const hex = b => Buffer.from(b).toString('hex') || '-'
for (const name of names) {
  for (const n of [0, 1, 55, 56, 63, 64, 65, 71, 72, 73, 103, 104, 111, 112, 127, 128, 129, 135, 136, 137, 300]) {
    const data = bytes(n, 1)
    console.log('hash', name, n, createHash(name).update(data).digest('hex'))
  }
  for (const n of [0, 20, 64, 131, 200]) console.log('hmac', name, hex(bytes(n, 2)), createHmac(name, bytes(n, 2)).update(bytes(77, 3)).digest('hex'))
  console.log('pbkdf2', name, 3, 50, pbkdf2Sync('password', 'salt', 3, 50, name).toString('hex'))
  console.log('hkdf', name, 90, hex(hkdfSync(name, bytes(33, 4), bytes(12, 5), bytes(9, 6), 90)))
  console.log('hkdf0', name, 20, hex(hkdfSync(name, bytes(33, 4), '', '', 20)))
}
// What the length of a password, its text, the salt and the number of turns may change.
for (const name of names) {
  for (const n of [0, 1, 63, 64, 65, 127, 128, 129, 200]) console.log('kdf', name, hex(bytes(n, 6)), hex(bytes(16, 7)), 2, 40, pbkdf2Sync(bytes(n, 6), bytes(16, 7), 2, 40, name).toString('hex'))
  for (const n of [0, 1, 200]) console.log('kdf', name, hex(bytes(9, 6)), hex(bytes(n, 7)), 1, 70, pbkdf2Sync(bytes(9, 6), bytes(n, 7), 1, 70, name).toString('hex'))
}
for (const name of ['sha1', 'sha256', 'sha512']) console.log('kdf', name, hex('pässwörd ключ 鍵 🔑'), hex(bytes(16, 7)), 4096, 32, pbkdf2Sync('pässwörd ключ 鍵 🔑', bytes(16, 7), 4096, 32, name).toString('hex'))
for (const [N, r, p, n] of [[16, 1, 1, 64], [1024, 8, 2, 64], [2, 8, 1, 10]]) console.log('scrypt', N, r, p, n, scryptSync('password', 'NaCl', n, { N, r, p }).toString('hex'))
