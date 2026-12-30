# `keys`

Cryptography for `web` (`crypto.subtle`) and `play` (`node:crypto`): plain bytes in, plain bytes out, no `std::Io`. Random bytes come from a `number::Random` that the caller seeds.

It drives tests, it doesn't guard secrets: nothing here runs in constant time, and keys aren't wiped.

| Module | Holds |
|---|---|
| `keys::hash` | MD5, SHA-1, SHA-2, SHA-3, RIPEMD-160, incremental or whole; HMAC, PBKDF2, HKDF, scrypt |
| `keys::cipher` | AES of every key size in CBC, ECB, CTR and GCM (any vector and tag length), RFC 3394 key wrapping |
| `keys::number` | Large natural numbers, Montgomery arithmetic, primes, `Random`: bytes stretched from a seed |
| `keys::curve` | P-256, P-384, P-521, secp256k1 (ECDSA, ECDH), Ed25519, X25519 |
| `keys::rsa` | New keys, PKCS#1 v1.5 and PSS signatures, PKCS#1 v1.5 and OAEP encryption |
| `keys::der` | `AnyKey`: PKCS#1, PKCS#8 (also encrypted with PBES2), SEC 1, SPKI, the key of a certificate, DER and PEM |

Vectors in `src/*/testdata` come from Node's OpenSSL (`tools/*_vectors.mjs`).
