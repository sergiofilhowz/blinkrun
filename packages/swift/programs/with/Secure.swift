import CryptoKit

/// Certificates that were made for these tests: a root of our own, and one that it gave to localhost.
let rootDER = Data(base64Encoded: "MIIBsDCCAVagAwIBAgIUH/qewwHO8uc6HmEUKNbLNmlwV0owCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjAxMDEwMDAwMDBaFw00NjAxMDEwMDAwMDBaMDYxFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRswGQYDVQQDDBJCbGlua3J1biBUZXN0IFJvb3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQyhMb8pP0VOcg5T2qxxgXDcXtTWTxUw5Tsaa6tWefZMvcNmOOmLYC2ulrQm/L2zRPgJ7CULh9ae6ZhMmNkwSopo0IwQDAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIBBjAdBgNVHQ4EFgQUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIgW4+LLhq3pbkSgouzCCChImMp0fVINCV/BZIFKY2xBKYCIQD7R1S8BUV/X9zm36gnKw9rgncSzxExHodgZDMpRbJmkw==")!
let leafDER = Data(base64Encoded: "MIIB9zCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/ViswCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yODEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASS5b48Mzdnxp3yQdO/g8Vdn1kAEAjQv0lhiFCbpFF5pudaO9zNKirT70i5bz+DznvtlUBde9BIolq7NPmWYPBko4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUUO8lJMIgu9j0H2T2SOltfPrrBLQwHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDRwAwRAIgJ8rXpFs5rpEau/WwXbXkk0wapDsXLfo0KTH1xBEH7ZkCIEmkhe1obSQIqhXDekkVxmTUg2X/8BoNHmGlb84xJmdc")!
private let leafKey = try! P256.Signing.PrivateKey(derRepresentation: Data(base64Encoded: "MHcCAQEEINFHOYU/3Gv+L6XcDYiwf0rf0xnzCOejX2sihbBStRAXoAoGCCqGSM49AwEHoUQDQgAEkuW+PDM3Z8ad8kHTv4PFXZ9ZABAI0L9JYYhQm6RReabnWjvczSoq0+9IuW8/g8577ZVAXXvQSKJauzT5lmDwZA==")!)

private func two(_ n: Int) -> [UInt8] { [UInt8(n >> 8 & 255), UInt8(n & 255)] }
private func sized(_ b: [UInt8], _ n: Int = 2) -> [UInt8] { (n == 3 ? [UInt8(b.count >> 16)] : []) + (n == 1 ? [UInt8(b.count)] : two(b.count)) + b }
private func said(_ kind: UInt8, _ b: [UInt8]) -> [UInt8] { [kind] + sized(b, 3) }
private func mac(_ key: [UInt8], _ b: [UInt8]) -> [UInt8] { Array(HMAC<SHA256>.authenticationCode(for: b, using: SymmetricKey(data: key))) }
private func hash(_ b: [UInt8]) -> [UInt8] { Array(SHA256.hash(data: b)) }
/// TLS 1.3's HKDF-Expand-Label, and TLS 1.2's PRF
private func expand(_ key: [UInt8], _ label: String, _ context: [UInt8], _ n: Int) -> [UInt8] { HKDF<SHA256>.expand(pseudoRandomKey: key, info: two(n) + sized(Array(("tls13 " + label).utf8), 1) + sized(context, 1), outputByteCount: n).withUnsafeBytes { Array($0) } }
private func old(_ key: [UInt8], _ label: String, _ seed: [UInt8], _ n: Int) -> [UInt8] {
    let s = Array(label.utf8) + seed
    var a = s, out: [UInt8] = []
    while out.count < n { a = mac(key, a); out += mac(key, a + s) }
    return Array(out[..<n])
}

/// A server's side of TLS 1.3 or 1.2, as small as it may be, in front of a server that knows nothing of it.
final class Secured: @unchecked Sendable {
    /// How it speaks; some of them are no good: an alert at once, no answer, an answer that isn't TLS, TLS 1.1, a signature or a last word
    /// that isn't right.
    enum Way { case new, old, refuses, closes, garbage, older, falseKey, falseWord }
    var server: Server!, seen: [String] = [], tickets = true, protocols: [String] = ["http/1.1"], way: Way, says: Bool, chain: [Data] = [leafDER]
    var port: UInt16 { server.port }
    init(_ behind: UInt16, _ way: Way = .new, says: Bool = true) {
        (self.way, self.says) = (way, says)
        server = Server { [unowned self] peer, k in
            let line = Line(peer, self)
            guard line.shake() else { return }
            let back = socket(AF_INET, SOCK_STREAM, 0)
            var a = sockaddr_in()
            a.sin_family = sa_family_t(AF_INET)
            a.sin_port = behind.bigEndian
            a.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian
            _ = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(back, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
            let inner = Peer(back), done = DispatchSemaphore(value: 0)
            Thread.detachNewThread {
                while inner.more() { line.put(23, inner.had); inner.had = [] }
                // It says that it ends, and then ends.
                if self.says { line.put(21, [1, 0]) }
                shutdown(peer.file, SHUT_WR)
                done.signal()
            }
            while let b = line.data() { inner.send(b) }
            shutdown(back, SHUT_WR)
            done.wait()
            close(back)
        }
    }
    func url(_ path: String, host: String = "localhost", scheme: String = "https") -> URL { URL(string: "\(scheme)://\(host):\(port)\(path)")! }

    final class Line: @unchecked Sendable {
        let peer: Peer, own: Secured
        private var all: [UInt8] = [], kept: [UInt8] = [], new = true
        private var mine: (key: SymmetricKey, iv: [UInt8], n: UInt64)?, theirs: (key: SymmetricKey, iv: [UInt8], n: UInt64)?
        init(_ p: Peer, _ o: Secured) { (peer, own) = (p, o) }
        private func need(_ n: Int) -> Bool { while peer.had.count < n { if !peer.more() { return false } }; return true }
        private func nonce(_ iv: [UInt8], _ n: UInt64) -> [UInt8] { var v = iv; for i in 0..<8 { v[4 + i] ^= UInt8(truncatingIfNeeded: n >> UInt64(56 - 8 * i)) }; return v }
        private func count(_ n: UInt64) -> [UInt8] { (0..<8).map { UInt8(truncatingIfNeeded: n >> UInt64(56 - 8 * $0)) } }
        /// The next record: what it is, and what is in it
        private func record() -> (UInt8, [UInt8])? {
            guard need(5) else { return nil }
            let kind = peer.had[0], n = Int(peer.had[3]) << 8 | Int(peer.had[4])
            guard need(5 + n) else { return nil }
            let head = Array(peer.had[..<5]), body = Array(peer.had[5..<(5 + n)])
            peer.had.removeFirst(5 + n)
            guard let t = theirs, kind != 20 else { return (kind, body) }
            theirs!.n += 1
            if new {
                guard let b = try? AES.GCM.SealedBox(nonce: .init(data: nonce(t.iv, t.n)), ciphertext: body.dropLast(16), tag: body.suffix(16)), let p = try? AES.GCM.open(b, using: t.key, authenticating: head) else { return nil }
                let end = p.lastIndex { $0 != 0 }!
                return (p[end], Array(p[..<end]))
            }
            guard let b = try? AES.GCM.SealedBox(nonce: .init(data: t.iv + body[..<8]), ciphertext: body[8...].dropLast(16), tag: body.suffix(16)), let p = try? AES.GCM.open(b, using: t.key, authenticating: count(t.n) + [kind, 3, 3] + two(n - 24)) else { return nil }
            return (kind, Array(p))
        }
        func put(_ kind: UInt8, _ b: [UInt8]) {
            var at = 0, out: [UInt8] = []
            repeat {
                let piece = Array(b[at..<min(b.count, at + 16384)])
                at += piece.count
                guard let m = mine else { out += [kind, 3, 3] + sized(piece); continue }
                mine!.n += 1
                if new {
                    let head = [23, 3, 3] + two(piece.count + 17), s = try! AES.GCM.seal(piece + [kind], using: m.key, nonce: .init(data: nonce(m.iv, m.n)), authenticating: head)
                    out += head + s.ciphertext + s.tag
                } else {
                    let e = count(m.n), s = try! AES.GCM.seal(piece, using: m.key, nonce: .init(data: m.iv + e), authenticating: e + [kind, 3, 3] + two(piece.count))
                    out += [kind, 3, 3] + two(piece.count + 24) + e + s.ciphertext + s.tag
                }
            } while at < b.count
            peer.send(out)
        }
        /// What the client sends for the server behind; nil when it ends
        func data() -> [UInt8]? {
            while let (kind, b) = record() { if kind == 23 { if !b.isEmpty { return b } } else if kind == 21 { return nil } }
            return nil
        }
        private func message() -> [UInt8]? {
            while kept.count < 4 || kept.count < 4 + Int(kept[1]) << 16 + Int(kept[2]) << 8 + Int(kept[3]) {
                guard let (kind, b) = record() else { return nil }
                if kind == 22 { kept += b } else if kind == 21 { own.seen.append("alert \(b)"); return nil }
            }
            let n = 4 + Int(kept[1]) << 16 + Int(kept[2]) << 8 + Int(kept[3]), m = Array(kept[..<n])
            kept.removeFirst(n)
            return m
        }
        func shake() -> Bool {
            guard let hello = message() else { return false }
            switch own.way {
            case .closes: return false
            case .garbage: peer.send("HTTP/1.1 400 Bad Request\r\n\r\n"); return false
            case .refuses: peer.send([21, 3, 3, 0, 2, 2, 40]); return false
            case .older: peer.send([22, 3, 2, 0, 42, 2, 0, 0, 38, 3, 2] + [UInt8](repeating: 7, count: 32) + [0, 0xC0, 9, 0]); _ = message(); return false
            default: break
            }
            // What the client asks for
            var at = 4 + 2 + 32
            let random = Array(hello[6..<38]), id = Array(hello[(at + 1)..<(at + 1 + Int(hello[at]))])
            at += 1 + id.count
            at += 2 + Int(hello[at]) << 8 + Int(hello[at + 1])
            at += 1 + Int(hello[at]) + 2
            var more: [Int: [UInt8]] = [:]
            while at + 4 <= hello.count { let n = Int(hello[at + 2]) << 8 | Int(hello[at + 3]); more[Int(hello[at]) << 8 | Int(hello[at + 1])] = Array(hello[(at + 4)..<(at + 4 + n)]); at += 4 + n }
            let name = more[0].map { String(decoding: $0[5...], as: UTF8.self) }
            var offers: [String] = []
            if let a = more[16] { var i = 2; while i < a.count { offers.append(String(decoding: a[(i + 1)..<(i + 1 + Int(a[i]))], as: UTF8.self)); i += 1 + Int(a[i]) } }
            let speaks = stride(from: 1, to: more[43]?.count ?? 1, by: 2).map { Int(more[43]![$0]) << 8 | Int(more[43]![$0 + 1]) }
            own.seen.append("hello to \(name ?? "nobody") offers \(offers) speaks \(speaks.filter { $0 & 0x0F0F != 0x0A0A }.sorted())")
            let chosen = own.protocols.first { offers.contains($0) }, answer: [UInt8] = chosen.map { [0, 16] + sized(sized(sized(Array($0.utf8), 1))) } ?? []
            let ours = (0..<32).map { _ in UInt8.random(in: 0...255) }, secret = Curve25519.KeyAgreement.PrivateKey()
            func share(_ other: [UInt8]) -> [UInt8] { try! secret.sharedSecretFromKeyAgreement(with: .init(rawRepresentation: other)).withUnsafeBytes { Array($0) } }
            func sign(_ b: [UInt8]) -> [UInt8] { [4, 3] + sized(Array(try! leafKey.signature(for: b).derRepresentation)) }
            all = hello
            func tell(_ m: [UInt8]) -> [UInt8] { all += m; return m }
            new = own.way != .old && speaks.contains(0x0304)
            if new {
                var shares = more[51]!, i = 2, other: [UInt8] = []
                while i < shares.count { let n = Int(shares[i + 2]) << 8 | Int(shares[i + 3]); if shares[i] == 0, shares[i + 1] == 29 { other = Array(shares[(i + 4)..<(i + 4 + n)]) }; i += 4 + n }
                shares = []
                put(22, tell(said(2, [3, 3] + ours + sized(id, 1) + [0x13, 1, 0] + sized([0, 43, 0, 2, 3, 4, 0, 51, 0, 36, 0, 29, 0, 32] + Array(secret.publicKey.rawRepresentation)))))
                put(20, [1])
                let none = hash([]), zeros = [UInt8](repeating: 0, count: 32), early = mac(zeros, zeros), hand = mac(expand(early, "derived", none, 32), share(other)), h = hash(all)
                let c = expand(hand, "c hs traffic", h, 32), s = expand(hand, "s hs traffic", h, 32), main = mac(expand(hand, "derived", none, 32), zeros)
                func keys(_ t: [UInt8]) -> (SymmetricKey, [UInt8], UInt64) { (SymmetricKey(data: expand(t, "key", [], 16)), expand(t, "iv", [], 12), 0) }
                (mine, theirs) = (keys(s), keys(c))
                put(22, tell(said(8, sized(answer))))
                put(22, tell(said(11, [0] + sized(own.chain.flatMap { sized(Array($0), 3) + [0, 0] }, 3))))
                put(22, tell(said(15, sign([UInt8](repeating: 32, count: 64) + Array("TLS 1.3, \(own.way == .falseKey ? "client" : "server") CertificateVerify".utf8) + [0] + hash(all)))))
                put(22, tell(said(20, mac(expand(s, own.way == .falseWord ? "begun" : "finished", [], 32), hash(all)))))
                let whole = hash(all)
                guard let f = message(), f == said(20, mac(expand(c, "finished", [], 32), whole)) else { return false }
                (mine, theirs) = (keys(expand(main, "s ap traffic", whole, 32)), keys(expand(main, "c ap traffic", whole, 32)))
                if own.tickets { put(22, said(4, [0, 0, 28, 32, 1, 2, 3, 4, 1, 0] + sized([UInt8](repeating: 9, count: 32)) + [0, 0])) }
            } else {
                put(22, tell(said(2, [3, 3] + ours + [0, 0xC0, 0x2B, 0] + sized([0xFF, 1, 0, 1, 0, 0, 23, 0, 0] + answer))) + tell(said(11, sized(own.chain.flatMap { sized(Array($0), 3) }, 3))))
                let p = [3, 0, 29] as [UInt8] + sized(Array(secret.publicKey.rawRepresentation), 1)
                put(22, tell(said(12, p + sign(random + ours + p))) + tell(said(14, [])))
                guard let k = message() else { return false }
                all += k
                let main = old(share(Array(k[5...])), "extended master secret", hash(all), 48), keys = old(main, "key expansion", ours + random, 40), now = hash(all)
                theirs = (SymmetricKey(data: keys[..<16]), Array(keys[32..<36]), 0)
                guard let f = message(), f == said(20, old(main, "client finished", now, 12)) else { return false }
                all += f
                put(20, [1])
                mine = (SymmetricKey(data: keys[16..<32]), Array(keys[36..<40]), 0)
                put(22, said(20, old(main, "server finished", hash(all), 12)))
            }
            own.seen.append("open \(new ? "1.3" : "1.2")")
            return true
        }
    }
}
