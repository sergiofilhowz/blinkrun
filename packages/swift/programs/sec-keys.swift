// Security's keys: what is read, what is said of them, what is signed and sealed, and what an iPhone has signed and sealed with the same
import Foundation
import Security
func x(_ b: some Sequence<UInt8>) -> String { b.map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined() }
func show(_ e: Unmanaged<CFError>?) -> String {
    guard let n = e?.takeRetainedValue() as Error? as NSError? else { return "no error" }
    return "\(n.domain) \(n.code) \(n.localizedDescription)".replacingOccurrences(of: "addr: 0x[0-9a-f]+", with: "addr", options: .regularExpression)
}
let priv = Data(base64Encoded: "MIICXQIBAAKBgQDEKvabdb/3MD856u+1A+8JeuQ0cg+b4GF0Pz5cZnWTYHpJjwU/o1nSSoF5NN4tFUmG0p5kHEoSzD7+k+heZQUvfT04JBUfa11SSEY66m+wHsIA/hm6Ms/3MAv7OOB/zkN1yH+r+dmY+Mfab9Yik3hcKbsk3EQ9beOKHUubtF/xXwIDAQABAoGAPBhhVfy7o1FPfUHAz3Z2CzRvprVunLUfhco+I3Zr/Isoy1IaLIWxZZ/XjDcq/SqxTLFHPqn/80RI5BqRrCFMddb8gRBiydz24yAGFLamjS9aWFMOzYC3IT02nBUsTUz6DU73iNj1RwG+PqhyZZJ9s5lh730+KuiXZ8C5kB/hBbkCQQD2lYsdqC8M7KMznAzbIriFl2DrKBlHTUewAlygfIIjFbFG+P9npqPCiYDuywnpP3Tn1RZczGX07MOkgTn8eV0rAkEAy6iUnwsFg1gwMpNlu9ErsyIjJfDrjqM2tNdM93th/UB7d/B7x6LzFQy7ELHDY2Z2EQfFjDXuKNIMW6AM9RpqnQJBALiAqqgVKKdmBLNgJypsb17eJtGtnkSAqYwkKESZBRLVb2EofIqE4HF2S3fhilfxeDrjcSkcc4lxAu57FvU3piMCQAD6l3RIPkeKVfj4QmXrtHUQ9fBJvygZWrr1yfXqjucDt1Q1QLMN8nMoc4G6CQFiTbD5Q5bP74wcrliGZWmMLfUCQQCDrtdiygnH6L/zfgAttV18hYYHfR1SgOkbJX1LzEgvxMn7h7/BrqEjHJCZdcX54kZgdxVrNteSnPkAty6I5V2Z")!, pub = Data(base64Encoded: "MIGJAoGBAMQq9pt1v/cwPznq77UD7wl65DRyD5vgYXQ/PlxmdZNgekmPBT+jWdJKgXk03i0VSYbSnmQcShLMPv6T6F5lBS99PTgkFR9rXVJIRjrqb7AewgD+Gboyz/cwC/s44H/OQ3XIf6v52Zj4x9pv1iKTeFwpuyTcRD1t44odS5u0X/FfAgMBAAE=")!, spki = Data(base64Encoded: "MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDEKvabdb/3MD856u+1A+8JeuQ0cg+b4GF0Pz5cZnWTYHpJjwU/o1nSSoF5NN4tFUmG0p5kHEoSzD7+k+heZQUvfT04JBUfa11SSEY66m+wHsIA/hm6Ms/3MAv7OOB/zkN1yH+r+dmY+Mfab9Yik3hcKbsk3EQ9beOKHUubtF/xXwIDAQAB")!, p8 = Data(base64Encoded: "MIICdwIBADANBgkqhkiG9w0BAQEFAASCAmEwggJdAgEAAoGBAMQq9pt1v/cwPznq77UD7wl65DRyD5vgYXQ/PlxmdZNgekmPBT+jWdJKgXk03i0VSYbSnmQcShLMPv6T6F5lBS99PTgkFR9rXVJIRjrqb7AewgD+Gboyz/cwC/s44H/OQ3XIf6v52Zj4x9pv1iKTeFwpuyTcRD1t44odS5u0X/FfAgMBAAECgYA8GGFV/LujUU99QcDPdnYLNG+mtW6ctR+Fyj4jdmv8iyjLUhoshbFln9eMNyr9KrFMsUc+qf/zREjkGpGsIUx11vyBEGLJ3PbjIAYUtqaNL1pYUw7NgLchPTacFSxNTPoNTveI2PVHAb4+qHJlkn2zmWHvfT4q6JdnwLmQH+EFuQJBAPaVix2oLwzsozOcDNsiuIWXYOsoGUdNR7ACXKB8giMVsUb4/2emo8KJgO7LCek/dOfVFlzMZfTsw6SBOfx5XSsCQQDLqJSfCwWDWDAyk2W70SuzIiMl8OuOoza010z3e2H9QHt38HvHovMVDLsQscNjZnYRB8WMNe4o0gxboAz1GmqdAkEAuICqqBUop2YEs2AnKmxvXt4m0a2eRICpjCQoRJkFEtVvYSh8ioTgcXZLd+GKV/F4OuNxKRxziXEC7nsW9TemIwJAAPqXdEg+R4pV+PhCZeu0dRD18Em/KBlauvXJ9eqO5wO3VDVAsw3ycyhzgboJAWJNsPlDls/vjByuWIZlaYwt9QJBAIOu12LKCcfov/N+AC21XXyFhgd9HVKA6RslfUvMSC/EyfuHv8GuoSMckJl1xfniRmB3FWs215Kc+QC3LojlXZk=")!
@discardableResult func make(_ n: String, _ d: Data, _ kind: CFString?, _ cls: CFString?, _ bits: Int? = nil) -> SecKey? {
    var e: Unmanaged<CFError>?, a: [CFString: Any] = [:]
    if let kind { a[kSecAttrKeyType] = kind }
    if let cls { a[kSecAttrKeyClass] = cls }
    if let bits { a[kSecAttrKeySizeInBits] = bits }
    let k = SecKeyCreateWithData(d as CFData, a as CFDictionary, &e)
    print(n, k != nil, k == nil ? show(e) : "\(SecKeyGetBlockSize(k!)) \((SecKeyCopyExternalRepresentation(k!, nil) as Data?)?.count ?? -1) \(SecKeyCopyPublicKey(k!) != nil)")
    return k
}
let rsa = kSecAttrKeyTypeRSA, ec = kSecAttrKeyTypeECSECPrimeRandom, open = kSecAttrKeyClassPublic, secret = kSecAttrKeyClassPrivate
let rk = make("rsa private", priv, rsa, secret)!, rp = make("rsa public", pub, rsa, open)!
make("rsa bits", priv, rsa, secret, 1024); make("rsa other bits", priv, rsa, secret, 2048)
make("rsa spki", spki, rsa, open); make("rsa p8", p8, rsa, secret); make("rsa pub as priv", pub, rsa, secret); make("rsa priv as pub", priv, rsa, open)
make("rsa cut", priv.dropLast(), rsa, secret); make("rsa more", priv + Data([0]), rsa, secret); make("rsa pub cut", pub.dropLast(), rsa, open); make("rsa pub more", pub + Data([1]), rsa, open); make("empty", Data(), rsa, open)
make("no kind", pub, nil, open); make("no class", priv, rsa, nil); make("no class pub", pub, rsa, nil); make("nothing", priv, nil, nil); make("other kind", priv, "99" as CFString, secret)
let e256 = SecKeyCreateRandomKey([kSecAttrKeyType: ec, kSecAttrKeySizeInBits: 256] as CFDictionary, nil)!, raw = SecKeyCopyExternalRepresentation(e256, nil)! as Data, epub = raw.prefix(65)
make("ec private", raw, ec, secret); make("ec public", Data(epub), ec, open); make("ec pub as priv", Data(epub), ec, secret); make("ec priv as pub", raw, ec, open)
make("ec cut", raw.dropLast(), ec, secret); make("ec secret only", Data(raw.suffix(32)), ec, secret); make("ec off", Data([4]) + Data(repeating: 3, count: 64), ec, open); make("ec short", Data([4, 1]), ec, open); make("ec bits", raw, ec, secret, 384)
var bad = raw; bad[96] ^= 1; make("ec other", bad, ec, secret); make("compressed", Data([2]) + epub.dropFirst().prefix(32), ec, open)
print(CFEqual(rk, SecKeyCreateWithData(priv as CFData, [kSecAttrKeyType: rsa, kSecAttrKeyClass: secret] as CFDictionary, nil)!), CFEqual(rk, rp), CFEqual(SecKeyCopyPublicKey(rk)!, rp))
for k in [rk, rp, e256] { let a = SecKeyCopyAttributes(k)! as! [String: Any]; print(a.keys.sorted(), (a["klbl"] as? Data)?.count ?? -1, (a["v_Data"] as? Data)?.count ?? -1) }
let a = SecKeyCopyAttributes(rk)! as! [String: Any]; print(x(a["klbl"] as! Data), (SecKeyCopyAttributes(rp)! as! [String: Any])["klbl"] as! Data == a["klbl"] as! Data)
// What is written the same each time
let t = Data("hello".utf8)
var e: Unmanaged<CFError>?
print(x(SecKeyCreateSignature(rk, .rsaSignatureMessagePKCS1v15SHA256, t as CFData, &e)! as Data))
print(x(SecKeyCreateSignature(rk, .rsaSignatureMessagePKCS1v15SHA1, t as CFData, &e)! as Data))
print(x(SecKeyCreateSignature(rk, .rsaSignatureDigestPKCS1v15SHA512, t as CFData, &e)! as Data))
print(x(SecKeyCreateSignature(rk, .rsaSignatureDigestPKCS1v15Raw, t as CFData, &e)! as Data))
print(x(SecKeyCreateSignature(rk, .rsaSignatureRaw, t as CFData, &e)! as Data))
print(x(SecKeyCreateEncryptedData(rp, .rsaEncryptionRaw, t as CFData, &e)! as Data))
print((SecKeyCreateSignature(rk, .rsaSignatureRaw, Data(repeating: 255, count: 128) as CFData, &e) as Data?)?.count ?? -1, show(e)); e = nil
print((SecKeyCreateEncryptedData(rp, .rsaEncryptionRaw, Data(repeating: 255, count: 128) as CFData, &e) as Data?)?.count ?? -1, show(e)); e = nil
print((SecKeyCreateEncryptedData(rp, .rsaEncryptionPKCS1, Data(repeating: 255, count: 118) as CFData, &e) as Data?)?.count ?? -1, show(e)); e = nil
print((SecKeyCreateDecryptedData(rk, .rsaEncryptionOAEPSHA256, Data(repeating: 5, count: 300) as CFData, &e) as Data?)?.count ?? -1, show(e)); e = nil
// Agreements
let one = make("one", Data([4]) + Data(), ec, secret)
let o = SecKeyCreateRandomKey([kSecAttrKeyType: ec, kSecAttrKeySizeInBits: 256] as CFDictionary, nil)!, op = SecKeyCopyPublicKey(o)!
for alg: SecKeyAlgorithm in [.ecdhKeyExchangeStandard, .ecdhKeyExchangeCofactor, .ecdhKeyExchangeStandardX963SHA256, .ecdhKeyExchangeCofactorX963SHA512] {
    let p: [CFString: Any] = [SecKeyKeyExchangeParameter.requestedSize.rawValue: 40, SecKeyKeyExchangeParameter.sharedInfo.rawValue: Data([1, 2])]
    let m = SecKeyCopyKeyExchangeResult(e256, alg, op, p as CFDictionary, &e) as Data?, n = SecKeyCopyKeyExchangeResult(o, alg, SecKeyCopyPublicKey(e256)!, p as CFDictionary, &e) as Data?
    print(alg.rawValue, m?.count ?? -1, m == n, m == nil ? show(e) : ""); e = nil
    print((SecKeyCopyKeyExchangeResult(e256, alg, op, [:] as CFDictionary, &e) as Data?)?.count ?? -1, show(e)); e = nil
}
print((SecKeyCopyKeyExchangeResult(e256, .ecdhKeyExchangeStandard, rp, [:] as CFDictionary, &e) as Data?)?.count ?? -1, show(e)); e = nil
print((SecKeyCopyKeyExchangeResult(rk, .ecdhKeyExchangeStandard, rp, [:] as CFDictionary, &e) as Data?)?.count ?? -1, show(e)); e = nil
for k in [rk, rp] { print(String(describing: k).replacingOccurrences(of: "addr: 0x[0-9a-f]+", with: "addr", options: .regularExpression)) }
// Sealed and signed by an iPhone simulator, then by this one
let sealed: [(String, String)] = [
    ("algid:encrypt:RSA:PKCS1", "voH3Zj3+P8B8Zrps/B33dxWdhyHSOVxnsm8LwS96VMcqJ5oqIBpU99L3VUetv06VStud5CBb02cqKykN9+wtk1V0BGgHoIskAC0TUtXVMgYiI0QOhgRU3AijRjutVKWHMbLQH8vs8T+qF4LLtg14xIGwl5r+9fxSXzjB5QAzS80="),
    ("algid:encrypt:RSA:OAEP:SHA1", "D5AHhjkmcInWSYQaKqp6JI4W/jmjR39/WSU4TKH6HCA0jZ0NzXLSWFiZmn6ff0n7h7FGyrL7LGz5mBwmgx0GNuf2BZqwALtmjruJf0EivSLjhjfEQsrUHZ1jFX7ovELqsFnvMRRNGFJ2oodOeFYUyOH+mySi8ykXK+GX3pbTIsk="),
    ("algid:encrypt:RSA:OAEP:SHA256", "YoQaUITcZiD0PIr2zzbvcqu63y9tGwDaEb99huekjdajZgDqUh5TR/hbIHdpiTXkjgo4E88T1FWic2xKjqaxkvRPWA58Zmw5RGxpYDiRphSo9tETG8tQHUFFwawVC2gTvA5887IgJHt/8g5Tkl25TZj+7OwWG05dPwaigaB8xpE="),
    ("algid:encrypt:RSA:OAEP:SHA256:AESGCM", "Owu0YRMlWysI2AvLd7/HFNzW9e0N4Ou3iCJD7W+au6312pTvBnJc/Zzihu7Jg1k4v79ihc1iAIfoe1FnXckaSl0oFcDSpVw29h51lC4krB49T5Cu+oUpX7hfqF+y/QTrJFYTbr7f7Z+SX2KBAntNpopTMraDKQBiVvS5bpLkT52AAHyZGTZBhYFYyZmUMD93WdhuKlM1bly7StZ+86fB4Lk="),
    ("algid:encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM", "BBQRCpqxjS6gRIm8OGEZE5K9PPyElbESoxtfyR+nF5if4tiAFEkuuP+zZ3UX0LLn9udG+eJIvTkvBzje7zrSMY+VXY8AvvgBNHRV8M+W8o8huDExCCCRMkvHv7S/CtCXsyE="),
    ("algid:encrypt:ECIES:ECDHC:KDFX963:SHA1:AESGCM", "BMRelsqEhne6Nnn5uoOryM2P+k5WGrpI2ohohbYtIQ0bd2SXqozQeVZoCiVap+e2l5HkCoZ3Oth4FwRDjGNOL5BjgH+BBEwcwSg/5JGUGOmF4xxc3IZO5nyqudbBSf7jh0A="),
    ("algid:encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM-KDFIV", "BF+WFVWBYrfaGHcWlxRjWMC/6WY3WnMe5W7WCoR4YOC9RJ48e4ZFIzh836sd5QYJJPhhKesX2QZcK8bLMMS65akAzkdTwNxEaIDV9AsgkC6iR7LK16x/lprOHGyCF2uLiW4="),
    ("algid:encrypt:ECIES:ECDHC:KDFX963:SHA512:AESGCM-KDFIV", "BMaWTna+mb4No0KHSf4ML1ru0PvSD5GAgwemdpJkhrij8TnfXMRXrRFWiqsMMLPYqxVWTSlqWoap+oTQmlr+XA+bf/lFcsUJsvn8zeNiag5wYqrYiuu8M4gEep9VY44acRQ="),
    ("algid:encrypt:RSA:PKCS1", "jmQApb+O6Do0xzL1lsrRyz91/tJTuDpcKC58KiRufY8kIXHMrl6vW/pBDiAhv5J1wHIxvD7biFP88FKE+eiU5tLp2NNns/KSEskzMt5EItHJfW1VusUjOfWDR9gTF4wAwgepRIrf5Fy5WOuAm3deIRZjQzHIyUkA2f+s1gRGnTA="),
    ("algid:encrypt:RSA:OAEP:SHA1", "S+cjK/UNQFiSCLWxPXo6NnVv/23kenkhXr/tdMo9wA9Bjb9xvYpbu3xgLQC9zwA6m8AL4BelPfo5pnvIK0E/k/VRF+gw+zOfvrNc3SV35RPMMVte5cijHGAK6f+1OzHq4soUBptK2SbN7cCDHl4m8ayJz50Etk3pb0Eqps+A5J8="),
    ("algid:encrypt:RSA:OAEP:SHA256", "iYgZQx5CmA9A7CeSojACG9y1hGzrYJf192zxURAarGoQGLb9UTi/uXpftN/xooJsxW1rpngq6vqi7v/iuggqdGH8OhOD4rcDG5fX7tfI4JFGDIWKfOkxwpy6PXHRL5HDW1eH3C8g6n0eKEquZW9ubr/E4BKYzLJR6ioouN31TYs="),
    ("algid:encrypt:RSA:OAEP:SHA256:AESGCM", "U5tYZF5BwDsxobnIQrWjeh+F8XKKD2zmeo4WFGwzq8e+aVM/Zuq6t11z4Q1sP4uxJe+hEC10bf72qa/5pcEOaVTDgTFN6VPAYuqtZlm/9pAWu9cBScWCvtxMX2/cbenBzHEOHBxQIUHNgOQDK5dGLImSxUnFHR7P4hdhIZNNMN9XJ06mQeD+3IBoN9zzL+gL7ZpPKDl3U7DCahxKuM9sWK4="),
    ("algid:encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM", "BI8uekv/t0afbxwj6lUKodN+hl3jXl4w61qf56fmnrKzo1TT/A97N64W5/J9OuVcWBPQHQQMkjUa2AaDw962ppp+Yt4TOOPOCH71DURaUwLU2M4y9jitaQ9cJ2+lGfV7EBE="),
    ("algid:encrypt:ECIES:ECDHC:KDFX963:SHA1:AESGCM", "BMOyEmg0RwSAzQH98bqe85pKGit7NSyNuqQ1H/n48MikC6HL30dxHyyMiVFwUf8xiaSW/fy8f8Oz7gkY4rU+xafFkAqLiKNiW13akUjrU8KJGX/deUkXbCeLpfhru1fXtgo="),
    ("algid:encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM-KDFIV", "BMdp1IsZ0tivA5BJTdQ3XRDCiSbTjierLqYopef4TED5LUDDA3mIrEiB7l0oiyAu7TVPnBIz7I8gq6gC3jc1IMxfri9Q92q8sdCPEKv3S9YeSKcDas+04uX4BFIGk6QntU4="),
    ("algid:encrypt:ECIES:ECDHC:KDFX963:SHA512:AESGCM-KDFIV", "BN79BVox/DC5QS0UQZuvBeRDPdLfgYUb5iwtoKUAUwEEu9LbuK4+MpASHROjz5y714KenzML7ejVpX+T+nl81VL2hjEkkf09faEinTHtxaOAXNC5IjOOFUjTLGOrnMmZia8="),
]
let signed: [(String, String)] = [
    ("algid:sign:RSA:message-PSS:SHA256:SHA256:32", "wv7xzoTCKM3MZOPEP/GLdasaa5seWtLexqIMiYwujZqq0KGN3qb1hRPfAE5ztDYJgligDbHswqB+phVJKwnBVDTdUcGXomhfIfhGcz1JGCYysg6FpODxhbf9qNd1h4KPjfbQ7HacFfDKgDBdH/GynwzYLeD4nPYFgkr6G1vhcnk="),
    ("algid:sign:RSA:message-PSS:SHA1:SHA1:20", "j7On8JmzqFmpflr/PSM5RzSPLmUaTZwXvNV3GmMPUJ2DxSkKXg+qOM/JEmAznQ2089zeWCJldox2aEbWckg0r1G5UXsf4zK6cSYKga/gX34ku4hNS4m+CWVpWQ+rJsIMLjQYDVq2c3pQtjbr97wD2O7HhVWtZdGp3RG6IsNJaVQ="),
    ("algid:sign:ECDSA:message-X962:SHA256", "MEQCICqaTNr7H+RZVjejb8QYGS0GwVHhf+IJcj0xxBIhbbvAAiBInSpHAhR7iDPts27otyMKvOQSU+Ulz6I2ltisjwsVLg=="),
    ("algid:sign:ECDSA:message-X962:SHA512", "MEYCIQDB6l0a4qM9QUhsZdMMQR4EXWlfIL0cZyqiFZ8N/ULQ/wIhAJHHDLNBJCccYpleVNggNkEZJorYoEnCuiHH3zRD/x1n"),
    ("algid:sign:ECDSA:RFC4754", "YiAZFLcatXsgRcblL1eVKmUMYujk/+h6b6ojkx5QRYQz4w4wyo/43BMOtPYiIM9eT6OASxKtTUuK/SDG/kW4Lg=="),
    ("algid:sign:RSA:message-PSS:SHA256:SHA256:32", "We9b7BLAQKT3ZHdoZtiXKUJUmpcZixgop2Bou02xaReIqIf86lB+jn5rJHXHYltgUGBlh33QbVNQNypuwfzIVifrK19j2BKUJMDhaAjV20QKG2R8zU0+RZJFZSqT4h+TL1e4vtVRPMkPtIH6C/ajeN83Q7l/GBist4jbd0iZw5E="),
    ("algid:sign:RSA:message-PSS:SHA1:SHA1:20", "u73XDEazocXDSuW0aYWsvR2348sjKCLg3XL9NcseUHXoYXAVtM8W5HVRDz3RQ+JJsbLGVB+gy1vWQqoqXD1aRTI9mZBgYWo3TVJnRa6QyH/jR6wTdO6YlrN6e62gT6fjNB0tOrEhHcyG90jouSfvnFd84CaRhiKisD/PJVpg/bE="),
    ("algid:sign:ECDSA:message-X962:SHA256", "MEQCIAt4hBNRU2TI0Y22Den1AawP3iULOtx6hHb6bp0JYvGCAiBSu+EccZ9nNy3YgiSiU3GZs5BRdA/X7DQoqrP/iifo3A=="),
    ("algid:sign:ECDSA:message-X962:SHA512", "MEYCIQClNx06ZBG8uQ+FoJlOxhLuw0t2J+axdjzs4K3pfjVkVQIhAOWVnMg4VaggzI1n/eZQWlJ3XmgdDQnW1F2lvk5EUwrD"),
    ("algid:sign:ECDSA:RFC4754", "or9a5SQpb2hPSpwwGJsZjmvyQDAlta6CCYYveoHv9jkDIQTJWsXArVYQOtKmrbNO7BTaK8u8YziINXvjLAeSnA=="),
]
let c = SecKeyCreateWithData(Data(base64Encoded: "BFkat3HrvP1tnLkJTRBlKK3Rpp1EwsH2J/CJ7Fi5xhrfn05qvw0EXAxpOjxorXyXynK+ZN70om/s0mPdmKkngPADAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAw==")! as CFData, [kSecAttrKeyType: kSecAttrKeyTypeEC, kSecAttrKeyClass: kSecAttrKeyClassPrivate] as CFDictionary, nil)!
let text = Data("a message of ours".utf8)
for (a, s) in sealed {
    var e: Unmanaged<CFError>?
    let d = SecKeyCreateDecryptedData(a.contains("RSA") ? rk : c, SecKeyAlgorithm(rawValue: a as CFString), Data(base64Encoded: s)! as CFData, &e) as Data?
    print(a, d.map { String(decoding: $0, as: UTF8.self) } ?? show(e))
}
for (a, s) in signed {
    var e: Unmanaged<CFError>?
    let p = SecKeyCopyPublicKey(a.contains("RSA") ? rk : c)!, d = Data(base64Encoded: s)!
    print(a, SecKeyVerifySignature(p, SecKeyAlgorithm(rawValue: a as CFString), text as CFData, d as CFData, &e), SecKeyVerifySignature(p, SecKeyAlgorithm(rawValue: a as CFString), text.dropLast() as CFData, d as CFData, &e), show(e))
}
