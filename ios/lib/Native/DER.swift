// What keys and certificates are written in: ASN.1's distinguished rules (X.690), and PEM around them (RFC 7468).

/// A run of values, read one after the other.
public struct _DER {
    public enum Wrong: Error { case cutShort, badLength, otherKind, badNumber, badObject, badPEM, missing, more }
    /// A value: what kind it is, all its bytes, and where its content starts
    public struct Value {
        public let kind: UInt8, all: ArraySlice<UInt8>, content: ArraySlice<UInt8>
        public var inside: _DER { return _DER(content) }
    }
    public private(set) var left: ArraySlice<UInt8>
    public init(_ b: ArraySlice<UInt8>) { left = b }
    public init(_ b: [UInt8]) { left = b[...] }
    public var isEmpty: Bool { return left.isEmpty }
    public var next: UInt8? { return left.first }
    public mutating func take() throws -> Value {
        let start = left.startIndex
        guard left.count >= 2 else { throw Wrong.cutShort }
        if left[start] & 31 == 31 { throw Wrong.otherKind }
        var at = start + 2, n = Int(left[start + 1])
        if n >= 128 {
            let count = n - 128
            guard (1...4).contains(count) else { throw Wrong.badLength }
            guard left.count >= 2 + count else { throw Wrong.cutShort }
            n = left[at..<(at + count)].reduce(0) { $0 << 8 | Int($1) }
            // As short as it may be written
            guard n >= 128, n >> (8 * (count - 1)) != 0 else { throw Wrong.badLength }
            at += count
        }
        guard left.endIndex - at >= n else { throw Wrong.cutShort }
        let v = Value(kind: left[start], all: left[start..<(at + n)], content: left[at..<(at + n)])
        left = left[(at + n)...]
        return v
    }
    public mutating func take(_ kind: UInt8) throws -> Value {
        guard let first = next else { throw Wrong.missing }
        if first != kind { throw Wrong.otherKind }
        return try take()
    }
    /// The value if it is of this kind, which needn't be there
    public mutating func takeIf(_ kind: UInt8) throws -> Value? { return next == kind ? try take() : nil }
    public mutating func sequence() throws -> _DER { return try take(0x30).inside }
    public mutating func object() throws -> String { return try _DER.object(take(6).content) }
    /// A number that isn't less than 0, without what only says so
    public mutating func number() throws -> [UInt8] {
        let c = try take(2).content
        guard let first = c.first, first < 128 else { throw Wrong.badNumber }
        if c.count > 1, first == 0 { guard c[c.startIndex + 1] >= 128 else { throw Wrong.badNumber }; return Array(c.dropFirst()) }
        return Array(c)
    }
    /// Bits that fill their bytes
    public mutating func bits() throws -> [UInt8] {
        let c = try take(3).content
        guard c.first == 0 else { throw Wrong.otherKind }
        return Array(c.dropFirst())
    }
    public func end() throws { if !left.isEmpty { throw Wrong.more } }
    /// Whether all values have what their lengths say, also those inside of others
    public func check(_ depth: Int = 0) throws {
        var rest = self
        while !rest.isEmpty { let v = try rest.take(); if v.kind & 32 != 0 { if depth > 50 { throw Wrong.more }; try v.inside.check(depth + 1) } }
    }
    public static func object(_ c: ArraySlice<UInt8>) throws -> String {
        var all: [Int] = [], n = 0
        guard let last = c.last, last < 128 else { throw Wrong.badObject }
        for b in c { n = n << 7 | Int(b & 127); if b < 128 { if all.isEmpty { all = n < 80 ? [n / 40, n % 40] : [2, n - 80] } else { all.append(n) }; n = 0 } }
        return all.map { String($0) }.joined(separator: ".")
    }

    // MARK: Writing

    public static func value(_ kind: UInt8, _ content: [UInt8]) -> [UInt8] {
        let n = content.count
        return [kind] + (n < 128 ? [UInt8(n)] : n < 256 ? [0x81, UInt8(n)] : n < 65536 ? [0x82, UInt8(n >> 8), UInt8(n & 255)] : [0x83, UInt8(n >> 16), UInt8(n >> 8 & 255), UInt8(n & 255)]) + content
    }
    public static func sequence(_ parts: [UInt8]...) -> [UInt8] { return value(0x30, parts.flatMap { $0 }) }
    public static func number(_ n: [UInt8]) -> [UInt8] {
        var c = Array(n.drop { $0 == 0 })
        if c.isEmpty || c[0] >= 128 { c.insert(0, at: 0) }
        return value(2, c)
    }
    public static func bits(_ b: [UInt8]) -> [UInt8] { return value(3, [0] + b) }
    public static func object(_ text: String) -> [UInt8] {
        let n = text.split(separator: ".").map { Int($0)! }
        var out: [UInt8] = []
        for x in [n[0] * 40 + n[1]] + n[2...] {
            var part = [UInt8(x & 127)], left = x >> 7
            while left > 0 { part.insert(UInt8(left & 127) | 128, at: 0); left >>= 7 }
            out += part
        }
        return value(6, out)
    }

    // MARK: PEM

    private static let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".utf8)
    public static func pem(_ name: String, _ bytes: [UInt8]) -> String {
        var out: [UInt8] = [], i = 0
        while i < bytes.count {
            let a = bytes[i], b = i + 1 < bytes.count ? bytes[i + 1] : 0, c = i + 2 < bytes.count ? bytes[i + 2] : 0
            if i % 48 == 0, i > 0 { out.append(10) }
            out += [letters[Int(a >> 2)], letters[Int((a & 3) << 4 | b >> 4)], i + 1 < bytes.count ? letters[Int((b & 15) << 2 | c >> 6)] : 61, i + 2 < bytes.count ? letters[Int(c & 63)] : 61]
            i += 3
        }
        return "-----BEGIN \(name)-----\n" + String(decoding: out, as: UTF8.self) + "\n-----END \(name)-----"
    }
    /// What each block of a text holds, and its name; `each` says whether to go on.
    public static func blocks(_ text: [UInt8], _ each: (String, [UInt8]) -> Bool) throws {
        var name: [UInt8]?, sum: UInt32 = 0, have = 0, out: [UInt8] = []
        let begin = Array("-----BEGIN ".utf8), end = Array("-----END ".utf8)
        for line in text.split(separator: 10, omittingEmptySubsequences: true) {
            if line[line.startIndex] == 45 {
                let line = line.last == 13 ? line.dropLast() : line
                guard line.count > 16, line.suffix(5).allSatisfy({ $0 == 45 }) else { throw Wrong.badPEM }
                if line.starts(with: begin) { name = Array(line.dropFirst(11).dropLast(5)); (sum, have, out) = (0, 0, []) }
                else if line.starts(with: end) {
                    guard let n = name, Array(line.dropFirst(9).dropLast(5)) == n else { throw Wrong.badPEM }
                    if !each(String(decoding: n, as: UTF8.self), out) { return }
                    name = nil
                } else { throw Wrong.badPEM }
                continue
            }
            guard name != nil else { continue }
            for c in line {
                let d: UInt32
                switch c {
                case 65...90: d = UInt32(c) - 65
                case 97...122: d = UInt32(c) - 71
                case 48...57: d = UInt32(c) + 4
                case 43: d = 62
                case 47: d = 63
                case 61, 13, 32, 9: continue
                default: throw Wrong.badPEM
                }
                sum = sum << 6 | d
                have += 6
                if have >= 8 { have -= 8; out.append(UInt8(sum >> UInt32(have) & 255)) }
            }
        }
        if name != nil { throw Wrong.badPEM }
    }
    public static func fromPEM(_ text: String) throws -> (name: String, bytes: [UInt8]) {
        var found: (String, [UInt8])?
        try blocks(Array(text.utf8)) { found = ($0, $1); return false }
        guard let found else { throw Wrong.badPEM }
        return found
    }
}
