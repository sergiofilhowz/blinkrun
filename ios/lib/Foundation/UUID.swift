public typealias uuid_t = (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)

public struct UUID: Hashable, Comparable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    /// Its sixteen bytes, the first ones highest.
    let high: UInt64, low: UInt64
    init(high: UInt64, low: UInt64) { (self.high, self.low) = (high, low) }
    /// By chance, as version 4 has it.
    public init() {
        var g = SystemRandomNumberGenerator()
        (high, low) = (g.next() & 0xFFFFFFFFFFFF0FFF | 0x4000, g.next() & 0x3FFFFFFFFFFFFFFF | 0x8000000000000000)
    }
    public init(uuid u: uuid_t) {
        func word(_ a: UInt8, _ b: UInt8, _ c: UInt8, _ d: UInt8, _ e: UInt8, _ f: UInt8, _ g: UInt8, _ h: UInt8) -> UInt64 {
            let x = UInt64(a) << 56 | UInt64(b) << 48 | UInt64(c) << 40 | UInt64(d) << 32
            return x | UInt64(e) << 24 | UInt64(f) << 16 | UInt64(g) << 8 | UInt64(h)
        }
        high = word(u.0, u.1, u.2, u.3, u.4, u.5, u.6, u.7)
        low = word(u.8, u.9, u.10, u.11, u.12, u.13, u.14, u.15)
    }
    public init?(uuidString s: String) {
        var words: (UInt64, UInt64) = (0, 0), n = 0, at = 0
        guard s.utf8.count == 36 else { return nil }
        for c in s.utf8 {
            defer { at += 1 }
            if at == 8 || at == 13 || at == 18 || at == 23 { if c != 45 { return nil }; continue }
            guard let d = hexDigit(c) else { return nil }
            if n < 16 { words.0 = words.0 << 4 | UInt64(d) } else { words.1 = words.1 << 4 | UInt64(d) }
            n += 1
        }
        (high, low) = words
    }
    public var uuid: uuid_t {
        func b(_ w: UInt64, _ i: UInt64) -> UInt8 { UInt8(truncatingIfNeeded: w >> (56 - 8 * i)) }
        return (b(high, 0), b(high, 1), b(high, 2), b(high, 3), b(high, 4), b(high, 5), b(high, 6), b(high, 7), b(low, 0), b(low, 1), b(low, 2), b(low, 3), b(low, 4), b(low, 5), b(low, 6), b(low, 7))
    }
    public var uuidString: String {
        String(unsafeUninitializedCapacity: 36) { out in
            var at = 0
            for i in 0..<32 {
                if i == 8 || i == 12 || i == 16 || i == 20 { out[at] = 45; at += 1 }
                let w = i < 16 ? high : low
                out[at] = upperHex(UInt8(truncatingIfNeeded: w >> UInt64(60 - 4 * (i & 15))) & 15); at += 1
            }
            return 36
        }
    }
    public var description: String { uuidString }
    public var debugDescription: String { uuidString }
    public static func < (a: UUID, b: UUID) -> Bool { a.high != b.high ? a.high < b.high : a.low < b.low }
    public init(from decoder: any Decoder) throws {
        let one = try decoder.singleValueContainer()
        guard let id = UUID(uuidString: try one.decode(String.self)) else { throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Attempted to decode UUID from invalid UUID string.")) }
        self = id
    }
    public func encode(to encoder: any Encoder) throws { var one = encoder.singleValueContainer(); try one.encode(uuidString) }
}
open class NSUUID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let held: UUID
    public override init() { held = UUID() }
    init(_ id: UUID) { held = id }
    /// Sixteen bytes; of none, all are zero.
    public init(uuidBytes bytes: UnsafePointer<UInt8>?) { held = bytes.map { UUID(uuid: UnsafeRawPointer($0).loadUnaligned(as: uuid_t.self)) } ?? UUID(high: 0, low: 0) }
    public init?(uuidString: String) { guard let id = UUID(uuidString: uuidString) else { return nil }; held = id }
    public required init?(coder: NSCoder) {
        guard let b = coder.decodeBytes("NS.uuidbytes"), b.count == 16 else { return nil }
        func word(_ from: Int) -> UInt64 { (from..<from + 8).reduce(0) { $0 << 8 | UInt64(b[$1]) } }
        held = UUID(high: word(0), low: word(8))
    }
    public func encode(with coder: NSCoder) { coder.encodeBytes(Data((0..<16).map { (i: Int) -> UInt8 in let half = i < 8 ? held.high : held.low; return UInt8(truncatingIfNeeded: half >> UInt64(56 - 8 * (i & 7))) }), "NS.uuidbytes") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open var uuidString: String { held.uuidString }
    open func getBytes(_ to: UnsafeMutablePointer<UInt8>) { UnsafeMutableRawPointer(to).storeBytes(of: held.uuid, as: uuid_t.self) }
    open func compare(_ other: UUID) -> ComparisonResult { held == other ? .orderedSame : held < other ? .orderedAscending : .orderedDescending }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSUUID)?.held == held || o as? UUID == held }
    open override var hash: Int { held.hashValue }
    open override var description: String { uuidString }
}
