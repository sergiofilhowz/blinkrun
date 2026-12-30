// Prints what Node's OpenSSL answers: `node tools/cipher_vectors.mjs > src/cipher/testdata/vectors.txt`
import { createCipheriv } from 'node:crypto'
const bytes = (n, seed) => Buffer.from(Array.from({ length: n }, (_, i) => (i * 167 + seed * 31 + (i >> 3)) & 255))
const hex = b => b.toString('hex') || '-'
for (const bits of [128, 192, 256]) {
  const key = bytes(bits / 8, 1)
  const run = (mode, iv, data, { aad, tag, padding = true } = {}) => {
    const c = createCipheriv(`aes-${bits}-${mode}`, key, iv, tag ? { authTagLength: tag } : undefined)
    if (mode !== 'gcm' && mode !== 'ctr' && mode !== 'wrap') c.setAutoPadding(padding)
    if (aad) c.setAAD(aad)
    const out = Buffer.concat([c.update(data), c.final(), tag ? c.getAuthTag() : Buffer.alloc(0)])
    console.log(mode, hex(key), iv ? hex(iv) : 'none', hex(aad ?? Buffer.alloc(0)), tag ?? Number(padding), hex(data), hex(out))
  }
  for (const n of [0, 1, 15, 16, 17, 100]) {
    run('cbc', bytes(16, 2), bytes(n, 3)); run('ecb', null, bytes(n, 3)); run('ctr', bytes(16, 2), bytes(n, 3))
    for (const [ivn, tag, a] of [[12, 16, 0], [12, 16, 20], [12, 12, 16], [8, 16, 5], [16, 4, 33], [60, 13, 1]]) run('gcm', bytes(ivn, 4), bytes(n, 5), { aad: bytes(a, 6), tag })
  }
  run('cbc', bytes(16, 2), bytes(48, 3), { padding: false })
  run('ctr', Buffer.alloc(16, 255), bytes(80, 3))
}
for (const bits of [128, 192, 256]) for (const n of [16, 24, 32, 64]) {
  const key = bytes(bits / 8, 7), c = createCipheriv(`id-aes${bits}-wrap`, key, Buffer.alloc(8, 0xa6))
  console.log('wrap', hex(key), 'none', '-', 0, hex(bytes(n, 8)), hex(Buffer.concat([c.update(bytes(n, 8)), c.final()])))
}
