// Prints keys as OpenSSL writes them, blocks split by lines `== …`: `node tools/pem_vectors.mjs > src/der/testdata/keys.txt`
// The certificate comes from the program `openssl`.
import { generateKeyPairSync } from 'node:crypto'
import { execFileSync } from 'node:child_process'
const show = (name, text) => process.stdout.write(`== ${name}\n${text}`)
const pem = (key, type, more = {}) => key.export({ format: 'pem', type, ...more })
for (const [name, options] of [['rsa', { modulusLength: 1024 }], ['rsa-pss', { modulusLength: 1024 }], ...['prime256v1', 'secp384r1', 'secp521r1', 'secp256k1'].map(c => ['ec', { namedCurve: c }]), ['ed25519', {}], ['x25519', {}]]) {
  const { privateKey, publicKey } = generateKeyPairSync(name, options)
  show('pkcs8', pem(privateKey, 'pkcs8')); show('spki', pem(publicKey, 'spki'))
  if (name === 'rsa') { show('pkcs1', pem(privateKey, 'pkcs1')); show('pkcs1', pem(publicKey, 'pkcs1')) }
  if (name === 'ec') show('sec1', pem(privateKey, 'sec1'))
  for (const cipher of ['aes-128-cbc', 'aes-256-cbc']) show('encrypted', pem(privateKey, 'pkcs8', { cipher, passphrase: 'open' }))
}
show('certificate', execFileSync('openssl', ['req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1', '-nodes', '-keyout', '/dev/null', '-subj', '/CN=localhost', '-days', '10'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }))
