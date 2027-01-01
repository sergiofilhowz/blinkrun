import Foundation
import Native

// What locks a file of PDF: the key that comes of a password, and the ciphers that every word and stream of it went through.

final class PDFKey {
    private enum Way { case none, rc4, aes, aes256 }
    private let revision: Int, length: Int, owner: [UInt8], user: [UInt8], allowed: Int32, id: [UInt8], openOwner: [UInt8], openUser: [UInt8], metadata: Bool, words: Way, streams: Way
    private var key: [UInt8]?
    private(set) var isOwner = false
    private static let fill: [UInt8] = [0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A]

    init(_ e: PDFDict, _ trailer: PDFDict) {
        func bytes(_ d: PDFDict, _ k: String) -> [UInt8] { if case .text(let b)? = d[k] { b } else { [] } }
        if let f = e.name("Filter"), f != "Standard" { unready("a PDF locked by \(f)") }
        let v = e.whole("V") ?? 0
        revision = e.whole("R") ?? 2
        func way(_ k: String) -> Way {
            guard v >= 4 else { return .rc4 }
            guard let n = e.name(k), n != "Identity", let f = e.dict("CF")?.dict(n) else { return .none }
            switch f.name("CFM") { case "V2"?: return .rc4; case "AESV2"?: return .aes; case "AESV3"?: return .aes256; default: return .none }
        }
        (words, streams) = (way("StrF"), way("StmF"))
        length = v == 1 ? 5 : v >= 5 ? 32 : v == 4 ? 16 : max(5, min(16, (e.whole("Length") ?? 40) / 8))
        (owner, user, openOwner, openUser) = (bytes(e, "O"), bytes(e, "U"), bytes(e, "OE"), bytes(e, "UE"))
        allowed = Int32(truncatingIfNeeded: e.whole("P") ?? -1)
        metadata = e.bool("EncryptMetadata") ?? true
        id = trailer.list("ID")?.first.flatMap { if case .text(let b) = $0 { b } else { nil } } ?? []
    }
    /// For a file that is being written: who has neither password sees nothing, and who has the first may do what is allowed.
    init(user w: [UInt8], owner o: [UInt8], allowed p: Int32, id: [UInt8]) {
        (revision, length, allowed, self.id, openOwner, openUser, metadata, words, streams) = (3, 16, p, id, [], [], true, .rc4, .rc4)
        var k = Self.md5(Self.padded(o.isEmpty ? w : o))
        for _ in 0..<50 { k = Self.md5(k) }
        var e = Self.padded(w)
        for i in 0..<20 { e = Self.rc4(e, k.map { $0 ^ UInt8(i) }) }
        owner = e
        k = Self.md5(Self.padded(w) + e + (0..<4).map { UInt8(truncatingIfNeeded: UInt32(bitPattern: p) >> UInt32(8 * $0)) } + id)
        for _ in 0..<50 { k = Self.md5(k) }
        var u = Self.md5(Self.fill + id)
        for i in 0..<20 { u = Self.rc4(u, k.map { $0 ^ UInt8(i) }) }
        (user, key, isOwner) = (u + [UInt8](repeating: 0, count: 16), k, true)
    }
    /// What the file says of it.
    var said: PDFThing { .dict(PDFDict(["Filter": .name("Standard"), "V": .whole(2), "R": .whole(3), "Length": .whole(128), "P": .whole(Int(allowed)), "O": .text(owner), "U": .text(user)])) }
    /// Whether a password opens it: one that owns it or one that reads it.
    func unlock(_ word: [UInt8]) -> Bool {
        if revision >= 5 {
            let w = Array(word.prefix(127))
            guard owner.count >= 48, user.count >= 48 else { return false }
            for (o, all, open) in [(true, owner, openOwner), (false, user, openUser)] {
                let u = o ? Array(user[0..<48]) : []
                guard hash(w, Array(all[32..<40]), u) == Array(all[0..<32]), open.count >= 32 else { continue }
                (key, isOwner) = (Self.aes(Array(open[0..<32]), hash(w, Array(all[40..<48]), u), [UInt8](repeating: 0, count: 16), padded: false), o)
                return true
            }
            return false
        }
        if let k = opens(word) { key = k; return true }
        // The owner's password locks the other one.
        var k = Self.md5(Self.padded(word))
        if revision >= 3 { for _ in 0..<50 { k = Self.md5(k) } }
        var u = Array(owner.prefix(32))
        if revision == 2 { u = Self.rc4(u, Array(k[0..<length])) } else { for i in stride(from: 19, through: 0, by: -1) { u = Self.rc4(u, k[0..<length].map { $0 ^ UInt8(i) }) } }
        guard let k = opens(u) else { return false }
        (key, isOwner) = (k, true)
        return true
    }
    private static func padded(_ w: [UInt8]) -> [UInt8] { Array((w + fill).prefix(32)) }
    private func opens(_ word: [UInt8]) -> [UInt8]? {
        let p = UInt32(bitPattern: allowed)
        var k = Self.md5(Self.padded(word) + owner.prefix(32) + (0..<4).map { UInt8(truncatingIfNeeded: p >> UInt32(8 * $0)) } + id + (revision >= 4 && !metadata ? [255, 255, 255, 255] : []))
        if revision >= 3 { for _ in 0..<50 { k = Self.md5(Array(k[0..<length])) } }
        k = Array(k[0..<length])
        if revision == 2 { return Self.rc4(Self.fill, k) == Array(user.prefix(32)) ? k : nil }
        var u = Self.md5(Self.fill + id)
        for i in 0..<20 { u = Self.rc4(u, k.map { $0 ^ UInt8(i) }) }
        return u == Array(user.prefix(16)) ? k : nil
    }
    /// The hash of the newest files, which takes its time.
    private func hash(_ w: [UInt8], _ salt: [UInt8], _ u: [UInt8]) -> [UInt8] {
        var k = Self.digest(3, 32, w + salt + u)
        guard revision >= 6 else { return k }
        var i = 0, last = 0
        while i < 64 || last > i - 32 {
            let one = w + k + u
            var all: [UInt8] = []
            all.reserveCapacity(one.count * 64)
            for _ in 0..<64 { all += one }
            let e = Self.aes(all, Array(k[0..<16]), Array(k[16..<32]), padded: false, locks: true) ?? []
            switch e[0..<16].reduce(0, { $0 + Int($1) }) % 3 { case 0: k = Self.digest(3, 32, e); case 1: k = Self.digest(4, 48, e); default: k = Self.digest(5, 64, e) }
            last = Int(e.last!)
            i += 1
        }
        return Array(k[0..<32])
    }
    func leavesAlone(_ d: PDFDict) -> Bool { !metadata && d.all["Type"]?.name == "Metadata" || d.all["Filter"]?.name == "Crypt" }
    /// What a word or a stream of a thing is without the lock.
    func open(_ b: [UInt8], _ id: Int, _ gen: Int, words: Bool) -> [UInt8]? {
        guard let key else { return nil }
        let way = words ? self.words : streams
        if case .none = way { return b }
        if case .aes256 = way { return b.count < 16 ? [] : Self.aes(Array(b[16...]), key, Array(b[0..<16])) }
        var k = key + [UInt8(id & 255), UInt8(id >> 8 & 255), UInt8(id >> 16 & 255), UInt8(gen & 255), UInt8(gen >> 8 & 255)]
        if case .aes = way { k += [0x73, 0x41, 0x6C, 0x54] }
        let own = Array(Self.md5(k).prefix(min(16, length + 5)))
        if case .rc4 = way { return Self.rc4(b, own) }
        return b.count < 16 ? [] : Self.aes(Array(b[16...]), own, Array(b[0..<16]))
    }

    private static func digest(_ kind: Int, _ n: Int, _ b: [UInt8]) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: n)
        withUnsafeTemporaryAllocation(byteCount: 208, alignment: 16) { m in
            let c = m.baseAddress!
            _digestAt(kind, 0, c)
            b.withUnsafeBytes { if $0.count > 0 { _digestAt(kind, 1, c, from: $0.baseAddress!, $0.count) } }
            out.withUnsafeMutableBufferPointer { _digestAt(kind, 2, c, to: $0.baseAddress!) }
        }
        return out
    }
    static func md5(_ b: [UInt8]) -> [UInt8] { digest(0, 16, b) }
    static func aes(_ b: [UInt8], _ key: [UInt8], _ iv: [UInt8], padded: Bool = true, locks: Bool = false) -> [UInt8]? {
        let b = b.count % 16 == 0 ? b : Array(b[0..<(b.count / 16 * 16)])
        guard !b.isEmpty else { return [] }
        var out = [UInt8](repeating: 0, count: b.count + 16), made = 0
        withUnsafeTemporaryAllocation(byteCount: _cryptorBytes, alignment: 16) { m in
            let c = m.baseAddress!
            key.withUnsafeBytes { k in iv.withUnsafeBytes { iv in _ = _cryptorAt(0, c, (locks ? 0 : 1) | 2 << 8, Int(bitPattern: k.baseAddress!), key.count, Int(bitPattern: iv.baseAddress!)) } }
            b.withUnsafeBytes { from in out.withUnsafeMutableBytes { to in withUnsafeMutableBytes(of: &made) { n in _ = _cryptorAt(5, c, Int(bitPattern: from.baseAddress!), b.count, Int(bitPattern: to.baseAddress!), to.count, Int(bitPattern: n.baseAddress!)) } } }
        }
        // The last byte says how many are only there to fill.
        let n = padded ? Int(out[b.count - 1]) : 0
        return Array(out[0..<(b.count - (n <= 16 ? n : 0))])
    }
    static func rc4(_ b: [UInt8], _ key: [UInt8]) -> [UInt8] {
        var s = (0..<256).map { UInt8($0) }, j = 0, i = 0, out = b
        for i in 0..<256 { j = (j + Int(s[i]) + Int(key[i % key.count])) & 255; s.swapAt(i, j) }
        j = 0
        for k in 0..<out.count { i = (i + 1) & 255; j = (j + Int(s[i])) & 255; s.swapAt(i, j); out[k] ^= s[(Int(s[i]) + Int(s[j])) & 255] }
        return out
    }
}
