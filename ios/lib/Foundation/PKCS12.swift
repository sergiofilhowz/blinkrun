// What a file of certificates and secret keys holds (PKCS #12 in RFC 7292), locked with a word in the ways that keychains and OpenSSL lock
// them (PKCS #5 in RFC 8018, and the older way of RFC 7292's appendix B).

import Native

private enum Shut: Error { case word }

/// The key that a word makes, as the older ways have it: what for is 1 for a key, 2 for the block before the first, 3 for a proof.
private func derived(_ h: Hashed, _ word: [UInt8], _ salt: [UInt8], _ rounds: Int, _ what: UInt8, _ count: Int) -> [UInt8] {
    let v = h.rawValue < 4 ? 64 : 128
    func filled(_ b: [UInt8]) -> [UInt8] { b.isEmpty ? [] : (0..<((b.count + v - 1) / v * v)).map { b[$0 % b.count] } }
    var i = filled(salt) + filled(word), out: [UInt8] = []
    while true {
        var a = h.of([UInt8](repeating: what, count: v) + i)
        for _ in 1..<rounds { a = h.of(a) }
        out += a
        if out.count >= count { return Array(out.prefix(count)) }
        let b = (0..<v).map { a[$0 % a.count] }
        for start in stride(from: 0, to: i.count, by: v) {
            var carry = 1
            for k in (0..<v).reversed() { carry += Int(i[start + k]) + Int(b[k]); i[start + k] = UInt8(carry & 255); carry >>= 8 }
        }
    }
}
extension Hashed {
    fileprivate init?(object: String) {
        switch object {
        case "1.2.840.113549.2.5": self = .md5
        case "1.3.14.3.2.26", "1.2.840.113549.2.7": self = .sha1
        case "2.16.840.1.101.3.4.2.4", "1.2.840.113549.2.8": self = .sha224
        case "2.16.840.1.101.3.4.2.1", "1.2.840.113549.2.9": self = .sha256
        case "2.16.840.1.101.3.4.2.2", "1.2.840.113549.2.10": self = .sha384
        case "2.16.840.1.101.3.4.2.3", "1.2.840.113549.2.11": self = .sha512
        default: return nil
        }
    }
    /// HMAC (RFC 2104)
    fileprivate func proof(_ key: [UInt8], _ b: [UInt8]) -> [UInt8] {
        let n = rawValue < 4 ? 64 : 128, k = key.count > n ? of(key) : key, wide = k + [UInt8](repeating: 0, count: n - k.count)
        return of(wide.map { $0 ^ 0x5C } + of(wide.map { $0 ^ 0x36 } + b))
    }
}

/// One that is being read, with the word in the two ways in which it is used
private struct Bags {
    let word: [UInt8], wide: [UInt8]
    var keys: [(SecKey, id: [UInt8]?, name: String?)] = [], certificates: [(SecCertificate, id: [UInt8]?, name: String?)] = []

    private func small(_ n: [UInt8]) throws -> Int { guard n.count < 5 else { throw _DER.Wrong.badNumber }; return n.reduce(0) { $0 << 8 | Int($1) } }
    /// Opens what was locked as the sequence `how` says.
    private func opened(_ how: _DER, _ b: [UInt8]) throws -> [UInt8] {
        var how = how
        let way = try how.object(), key: [UInt8], iv: [UInt8], cipher: Int
        if way == "1.2.840.113549.1.5.13" {
            var both = try how.sequence(), make = try both.sequence(), lock = try both.sequence()
            let maker = try make.object()
            guard maker == "1.2.840.113549.1.5.12" else { unready("SecPKCS12Import of a file whose keys are made by \(maker)") }
            var p = try make.sequence()
            let salt = Array(try p.take(4).content), rounds = try small(p.number())
            if p.next == 2 { _ = try p.take() }
            var h = Hashed.sha1
            if !p.isEmpty { var s = try p.sequence(); let n = try s.object(); guard let found = Hashed(object: n) else { throw _DER.Wrong.badObject }; h = found }
            let name = try lock.object(), size: Int
            switch name {
            case "2.16.840.1.101.3.4.1.2": (cipher, size) = (0, 16)
            case "2.16.840.1.101.3.4.1.22": (cipher, size) = (0, 24)
            case "2.16.840.1.101.3.4.1.42": (cipher, size) = (0, 32)
            case "1.2.840.113549.3.7": (cipher, size) = (2, 24)
            default: unready("SecPKCS12Import of a file that is locked with \(name)")
            }
            iv = Array(try lock.take(4).content)
            guard iv.count == (cipher == 0 ? 16 : 8), rounds > 0 else { throw _DER.Wrong.badLength }
            var made = [UInt8](repeating: 0, count: size)
            _deriveAt(h.rawValue, word, word.count, salt, salt.count, rounds: rounds, &made, size)
            key = made
        } else {
            guard way.hasPrefix("1.2.840.113549.1.12.1."), let n = Int(way.dropFirst(22)), (3...6).contains(n) else { unready("SecPKCS12Import of a file that is locked with \(way)") }
            var p = try how.sequence()
            let salt = Array(try p.take(4).content), rounds = try small(p.number()), size = [24, 16, 16, 5][n - 3]
            guard rounds > 0 else { throw _DER.Wrong.badNumber }
            let one = derived(.sha1, wide, salt, rounds, 1, size)
            (key, iv, cipher) = (n == 4 ? one + one.prefix(8) : one, derived(.sha1, wide, salt, rounds, 2, 8), n < 5 ? 2 : 5)
        }
        var out = [UInt8](repeating: 0, count: b.count + 16), n = 0
        let s = withUnsafeTemporaryAllocation(byteCount: _cryptorBytes, alignment: 16) { room in
            let c = room.baseAddress!
            defer { memset_s(c, _cryptorBytes, 0, _cryptorBytes) }
            // Back, a block after the other, and the end of it filled up
            let begun = key.withUnsafeBytes { k in iv.withUnsafeBytes { v in _cryptorAt(0, c, 1 | 2 | 2 << 8 | cipher << 16, Int(bitPattern: k.baseAddress!), k.count, Int(bitPattern: v.baseAddress!)) } }
            return begun != 0 ? begun : b.withUnsafeBytes { from in out.withUnsafeMutableBytes { to in withUnsafeMutablePointer(to: &n) { _cryptorAt(5, c, Int(bitPattern: from.baseAddress!), b.count, Int(bitPattern: to.baseAddress!), to.count, Int(bitPattern: $0)) } } }
        }
        guard s == 0, n < b.count else { throw Shut.word }
        return Array(out.prefix(n))
    }

    /// The contents of a file: pieces, each open or locked
    mutating func read(_ contents: ArraySlice<UInt8>) throws {
        var all = _DER(contents), list = try all.sequence()
        while !list.isEmpty {
            var one = try list.sequence()
            let kind = try one.object()
            var inner = try one.take(0xA0).inside
            switch kind {
            case "1.2.840.113549.1.7.1": try bags(try inner.take(4).content)
            case "1.2.840.113549.1.7.6":
                var s = try inner.sequence()
                _ = try s.number()
                var locked = try s.sequence()
                _ = try locked.object()
                let how = try locked.sequence(), text = Array(try locked.take(0x80).content)
                try bags(try opened(how, text)[...])
            default: unready("SecPKCS12Import of a file with a part of the kind \(kind)")
            }
        }
    }
    private mutating func bags(_ b: ArraySlice<UInt8>) throws {
        var all = _DER(b), list = try all.sequence()
        while !list.isEmpty {
            var bag = try list.sequence()
            let kind = try bag.object()
            var inside = try bag.take(0xA0).inside, id: [UInt8]?, name: String?
            if let said = try bag.takeIf(0x31) {
                var facts = said.inside
                while !facts.isEmpty {
                    var one = try facts.sequence()
                    let what = try one.object()
                    var values = try one.take(0x31).inside
                    if what == "1.2.840.113549.1.9.21" { id = Array(try values.take(4).content) }
                    if what == "1.2.840.113549.1.9.20" { name = String(bytes: try values.take(0x1E).content, encoding: .utf16BigEndian) }
                }
            }
            switch kind {
            case "1.2.840.113549.1.12.10.1.1": if let k = SecKey(pkcs8: try inside.take(0x30).all) { keys.append((k, id, name)) }
            case "1.2.840.113549.1.12.10.1.2":
                var s = try inside.sequence()
                let how = try s.sequence(), text = Array(try s.take(4).content)
                if let k = SecKey(pkcs8: try opened(how, text)[...]) { keys.append((k, id, name)) }
            case "1.2.840.113549.1.12.10.1.3":
                var s = try inside.sequence()
                guard try s.object() == "1.2.840.113549.1.9.22.1" else { break }
                var c = try s.take(0xA0).inside
                certificates.append((try SecCertificate(Array(try c.take(4).content)), id, name))
            case "1.2.840.113549.1.12.10.1.6": try bags(try inside.take(0x30).all)
            // Lists of certificates that were called back, and what else somebody put there
            default: break
            }
        }
    }
    /// Whether who has the word wrote it: what is there proves it
    func check(_ proof: _DER, _ contents: ArraySlice<UInt8>) throws {
        var p = proof, d = try p.sequence(), how = try d.sequence()
        let name = try how.object(), said = Array(try d.take(4).content), salt = Array(try p.take(4).content), rounds = p.isEmpty ? 1 : try small(p.number())
        guard let h = Hashed(object: name) else { unready("SecPKCS12Import of a file that is proven with \(name)") }
        guard rounds > 0 else { throw _DER.Wrong.badNumber }
        if h.proof(derived(h, wide, salt, rounds, 3, h.size), Array(contents)) != said { throw Shut.word }
    }
}

/// UNMEASURED: which names are in each part besides the identity, its chain and its trust, and the numbers of what goes wrong.
public func SecPKCS12Import(_ file: CFData, _ options: CFDictionary, _ items: UnsafeMutablePointer<CFArray?>) -> OSStatus {
    items.pointee = nil
    guard let word = options[kSecImportExportPassphrase] as? String else { return errSecAuthFailed }
    do {
        var all = _DER(Array(file as Data)), whole = try all.sequence()
        guard try whole.number() == [3] else { return errSecDecode }
        var safe = try whole.sequence()
        let kind = try safe.object()
        guard kind == "1.2.840.113549.1.7.1" else { unready("SecPKCS12Import of a file that is signed, \(kind)") }
        var inner = try safe.take(0xA0).inside
        let contents = try inner.take(4).content
        func read(_ wide: [UInt8]) throws -> Bags {
            var b = Bags(word: Array(word.utf8), wide: wide)
            if !whole.isEmpty { var w = whole; try b.check(try w.sequence(), contents) }
            try b.read(contents)
            return b
        }
        let wide = word.utf16.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] } + [0, 0]
        let b: Bags
        // No word is written as an end, and by some as nothing at all.
        do { b = try read(wide) } catch Shut.word where word.isEmpty { b = try read([]) }
        var out: [[String: Any]] = []
        for (key, id, name) in b.keys {
            guard let own = b.certificates.first(where: { c in id.map { $0 == c.id } ?? false }) ?? b.certificates.first(where: { c in SecCertificateCopyKey(c.0)?.bytes == key.open.bytes }) else { continue }
            var t: SecTrust?
            guard SecTrustCreateWithCertificates(([own.0] + b.certificates.map(\.0).filter { $0 !== own.0 }) as CFArray, SecPolicyCreateBasicX509(), &t) == errSecSuccess, let t else { continue }
            _ = SecTrustEvaluateWithError(t, nil)
            var one: [String: Any] = [kSecImportItemIdentity as String: SecIdentity(own.0, key), kSecImportItemTrust as String: t, kSecImportItemCertChain as String: SecTrustCopyCertificateChain(t) ?? [own.0] as CFArray]
            if let n = name ?? own.name { one[kSecImportItemLabel as String] = n }
            if let i = id ?? own.id { one[kSecImportItemKeyID as String] = Data(i) }
            out.append(one)
        }
        items.pointee = out as CFArray
        return errSecSuccess
    } catch is Shut { return errSecAuthFailed } catch { return errSecDecode }
}
public let kSecImportExportPassphrase = "passphrase" as CFString, kSecImportItemLabel = "label" as CFString, kSecImportItemKeyID = "keyid" as CFString, kSecImportItemTrust = "trust" as CFString
public let kSecImportItemCertChain = "chain" as CFString, kSecImportItemIdentity = "identity" as CFString
