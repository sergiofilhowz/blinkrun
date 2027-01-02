/// A set of characters. The first 128 are two words of bits, which is all that most questions need. The rest is stretches, or the kinds that
/// Unicode has, or what comes of joining them: a set of letters takes no table.
public struct CharacterSet: SetAlgebra, Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias Element = Unicode.Scalar
    public typealias ArrayLiteralElement = Unicode.Scalar
    public typealias ReferenceType = NSCharacterSet

    var low: UInt64 = 0, high: UInt64 = 0
    var rest = Rest.runs([])
    /// What the set has and percent encoding writes out all the same, when it is Apple's own for a path or a host and nobody changed it:
    /// a path that starts with `a:` would be taken for a scheme.
    private(set) var kept = ""

    indirect enum Rest: Hashable, Sendable {
        /// Where the set starts and stops, in turns: `[a, b, c, d]` is a..<b and c..<d.
        case runs([UInt32])
        /// One bit for each of Unicode's general categories.
        case kinds(UInt32)
        case not(Rest), or(Rest, Rest), and(Rest, Rest)

        func contains(_ c: Unicode.Scalar) -> Bool {
            switch self {
            case .runs(let at):
                guard let last = at.last, c.value < last else { return false }
                var low = 0, high = at.count
                while low < high { let m = (low + high) / 2; if at[m] <= c.value { low = m + 1 } else { high = m } }
                return low % 2 == 1
            case .kinds(let bits): return bits >> kind(c) & 1 != 0
            case .not(let a): return !a.contains(c)
            case .or(let a, let b): return a.contains(c) || b.contains(c)
            case .and(let a, let b): return a.contains(c) && b.contains(c)
            }
        }
        var inverted: Rest {
            switch self {
            case .runs(let at):
                if at.first == 0x80 { return .runs(at.last == 0x110000 ? Array(at.dropFirst().dropLast()) : at.dropFirst() + [0x110000]) }
                return .runs(at.last == 0x110000 ? [0x80] + at.dropLast() : [0x80] + at + [0x110000])
            case .kinds(let bits): return .kinds(~bits & 0x3FFFFFFF)
            case .not(let a): return a
            case .or(let a, let b): return .and(a.inverted, b.inverted)
            case .and(let a, let b): return .or(a.inverted, b.inverted)
            }
        }
        /// Both or either, of two that are stretches.
        static func merge(_ a: [UInt32], _ b: [UInt32], both: Bool) -> [UInt32] {
            var out: [UInt32] = [], i = 0, j = 0, inside = false
            while i < a.count || j < b.count {
                let at = min(i < a.count ? a[i] : .max, j < b.count ? b[j] : .max)
                if i < a.count, a[i] == at { i += 1 }
                if j < b.count, b[j] == at { j += 1 }
                let now = both ? i % 2 == 1 && j % 2 == 1 : i % 2 == 1 || j % 2 == 1
                if now != inside { out.append(at); inside = now }
            }
            return out
        }
        func or(_ b: Rest) -> Rest {
            switch (self, b) {
            case (.runs(let x), .runs(let y)): return .runs(Rest.merge(x, y, both: false))
            case (.kinds(let x), .kinds(let y)): return .kinds(x | y)
            case (.runs(let x), _) where x.isEmpty: return b
            case (_, .runs(let y)) where y.isEmpty: return self
            // What is joined one by one stays one list.
            case (.or(let x, .runs(let y)), .runs(let z)): return .or(x, .runs(Rest.merge(y, z, both: false)))
            default: return self == b ? self : .or(self, b)
            }
        }
        func and(_ b: Rest) -> Rest {
            switch (self, b) {
            case (.runs(let x), .runs(let y)): return .runs(Rest.merge(x, y, both: true))
            case (.kinds(let x), .kinds(let y)): return .kinds(x & y)
            case (.runs(let x), _) where x.isEmpty: return self
            case (_, .runs(let y)) where y.isEmpty: return b
            default: return self == b ? self : .and(self, b)
            }
        }
        /// As stretches, which asks about each character there is.
        var flat: [UInt32] {
            if case .runs(let at) = self { return at }
            var out: [UInt32] = [], inside = false
            for v in UInt32(0x80)...0x10FFFF { let now = Unicode.Scalar(v).map(contains) ?? false; if now != inside { out.append(v); inside = now } }
            return inside ? out + [0x110000] : out
        }
    }

    static func kind(_ c: Unicode.Scalar) -> UInt32 {
        switch c.properties.generalCategory {
        case .uppercaseLetter: return 0
        case .lowercaseLetter: return 1
        case .titlecaseLetter: return 2
        case .modifierLetter: return 3
        case .otherLetter: return 4
        case .nonspacingMark: return 5
        case .spacingMark: return 6
        case .enclosingMark: return 7
        case .decimalNumber: return 8
        case .letterNumber: return 9
        case .otherNumber: return 10
        case .connectorPunctuation: return 11
        case .dashPunctuation: return 12
        case .openPunctuation: return 13
        case .closePunctuation: return 14
        case .initialPunctuation: return 15
        case .finalPunctuation: return 16
        case .otherPunctuation: return 17
        case .mathSymbol: return 18
        case .currencySymbol: return 19
        case .modifierSymbol: return 20
        case .otherSymbol: return 21
        case .spaceSeparator: return 22
        case .lineSeparator: return 23
        case .paragraphSeparator: return 24
        case .control: return 25
        case .format: return 26
        case .surrogate: return 27
        case .privateUse: return 28
        case .unassigned: return 29
        @unknown default: return 29
        }
    }

    public init() {}
    init(_ low: UInt64, _ high: UInt64, _ rest: Rest) { (self.low, self.high, self.rest) = (low, high, rest) }
    init(kinds: UInt32) {
        rest = .kinds(kinds)
        for v in UInt8(0)..<128 where kinds >> CharacterSet.kind(Unicode.Scalar(v)) & 1 != 0 { set(v) }
    }
    private init(ascii: String, but kept: String = "") { for c in ascii.utf8 { set(c) }; self.kept = kept }
    private mutating func set(_ c: UInt8) { if c < 64 { low |= 1 << UInt64(c) } else { high |= 1 << UInt64(c - 64) } }

    public init(charactersIn text: String) { self.init(text.unicodeScalars) }
    public init<S: Sequence>(_ all: S) where S.Element == Unicode.Scalar {
        var more: [UInt32] = []
        for c in all { if c.isASCII { set(UInt8(c.value)) } else { more.append(c.value) } }
        guard !more.isEmpty else { return }
        more.sort()
        var at: [UInt32] = []
        for v in more { if let last = at.last, v < last { continue } else if at.last == v { at[at.count - 1] = v + 1 } else { at += [v, v + 1] } }
        rest = .runs(at)
    }
    public init(charactersIn r: ClosedRange<Unicode.Scalar>) { self.init(from: r.lowerBound.value, to: r.upperBound.value + 1) }
    public init(charactersIn r: Range<Unicode.Scalar>) { self.init(from: r.lowerBound.value, to: r.upperBound.value) }
    private init(from: UInt32, to: UInt32) {
        var v = from
        while v < to, v < 128 { set(UInt8(v)); v += 1 }
        if v < to { rest = .runs([v, to]) }
    }
    public init(bitmapRepresentation data: Data) {
        var all: [UInt32] = [], plane = UInt32(0), at = 0
        let bytes = data.array
        while at < bytes.count {
            for i in 0..<min(8192, bytes.count - at) where bytes[at + i] != 0 { for b in 0..<8 where bytes[at + i] >> UInt8(b) & 1 != 0 { all.append(plane << 16 | UInt32(i * 8 + b)) } }
            at += 8192
            if at < bytes.count { plane = UInt32(bytes[at]); at += 1 }
        }
        self.init(all.compactMap(Unicode.Scalar.init))
    }
    public var bitmapRepresentation: Data {
        var out = [UInt8]()
        for plane in UInt32(0)..<17 {
            var bits = [UInt8](repeating: 0, count: 8192), any = plane == 0
            for v in UInt32(0)..<0x10000 { if let c = Unicode.Scalar(plane << 16 | v), contains(c) { bits[Int(v >> 3)] |= 1 << UInt8(v & 7); any = true } }
            if any { if plane > 0 { out.append(UInt8(plane)) }; out += bits }
        }
        return Data(whole: out)
    }

    public func contains(_ c: Unicode.Scalar) -> Bool {
        let v = c.value
        return v < 64 ? low >> UInt64(v) & 1 != 0 : v < 128 ? high >> UInt64(v - 64) & 1 != 0 : rest.contains(c)
    }
    func has(ascii c: UInt8) -> Bool { c < 64 ? low >> UInt64(c) & 1 != 0 : high >> UInt64(c & 63) & 1 != 0 }
    var isEmptyBeyondASCII: Bool { rest == .runs([]) }
    public func hasMember(inPlane plane: UInt8) -> Bool {
        if plane == 0, low | high != 0 { return true }
        return ((UInt32(plane) << 16)..<((UInt32(plane) + 1) << 16)).contains { Unicode.Scalar($0).map(contains) ?? false }
    }
    public var isEmpty: Bool { low | high == 0 && rest.flat.isEmpty }
    public var inverted: CharacterSet { CharacterSet(~low, ~high, rest.inverted) }
    public mutating func invert() { self = inverted }

    @discardableResult public mutating func insert(_ c: Unicode.Scalar) -> (inserted: Bool, memberAfterInsert: Unicode.Scalar) {
        let there = contains(c)
        kept = ""
        if !there { formUnion(CharacterSet(charactersIn: c...c)) }
        return (!there, c)
    }
    @discardableResult public mutating func update(with c: Unicode.Scalar) -> Unicode.Scalar? { insert(c).inserted ? nil : c }
    @discardableResult public mutating func remove(_ c: Unicode.Scalar) -> Unicode.Scalar? {
        guard contains(c) else { return nil }
        subtract(CharacterSet(charactersIn: c...c))
        return c
    }
    public mutating func insert(charactersIn text: String) { formUnion(CharacterSet(charactersIn: text)) }
    public mutating func insert(charactersIn r: ClosedRange<Unicode.Scalar>) { formUnion(CharacterSet(charactersIn: r)) }
    public mutating func insert(charactersIn r: Range<Unicode.Scalar>) { formUnion(CharacterSet(charactersIn: r)) }
    public mutating func remove(charactersIn text: String) { subtract(CharacterSet(charactersIn: text)) }
    public mutating func remove(charactersIn r: ClosedRange<Unicode.Scalar>) { subtract(CharacterSet(charactersIn: r)) }
    public mutating func remove(charactersIn r: Range<Unicode.Scalar>) { subtract(CharacterSet(charactersIn: r)) }

    public func union(_ b: CharacterSet) -> CharacterSet { CharacterSet(low | b.low, high | b.high, rest.or(b.rest)) }
    public func intersection(_ b: CharacterSet) -> CharacterSet { CharacterSet(low & b.low, high & b.high, rest.and(b.rest)) }
    public func symmetricDifference(_ b: CharacterSet) -> CharacterSet { union(b).subtracting(intersection(b)) }
    public func subtracting(_ b: CharacterSet) -> CharacterSet { intersection(b.inverted) }
    public mutating func formUnion(_ b: CharacterSet) { self = union(b) }
    public mutating func formIntersection(_ b: CharacterSet) { self = intersection(b) }
    public mutating func formSymmetricDifference(_ b: CharacterSet) { self = symmetricDifference(b) }
    public mutating func subtract(_ b: CharacterSet) { self = subtracting(b) }
    public func isSuperset(of b: CharacterSet) -> Bool { b.subtracting(self).isEmpty }
    public static func == (a: CharacterSet, b: CharacterSet) -> Bool { a.low == b.low && a.high == b.high && (a.rest == b.rest || a.rest.flat == b.rest.flat) }
    public func hash(into h: inout Hasher) { h.combine(low); h.combine(high) }
    public var description: String { "<CharacterSet>" }
    public var debugDescription: String { description }

    private enum Keys: String, CodingKey { case bitmap }
    public init(from decoder: any Decoder) throws { self.init(bitmapRepresentation: try decoder.container(keyedBy: Keys.self).decode(Data.self, forKey: .bitmap)) }
    public func encode(to encoder: any Encoder) throws { var one = encoder.container(keyedBy: Keys.self); try one.encode(bitmapRepresentation, forKey: .bitmap) }

    // MARK: Apple's own

    public static let whitespaces = CharacterSet(1 << 9 | 1 << 32, 0, .runs([0xA0, 0xA1, 0x1680, 0x1681, 0x2000, 0x200C, 0x202F, 0x2030, 0x205F, 0x2060, 0x3000, 0x3001]))
    public static let newlines = CharacterSet(0b1111 << 10, 0, .runs([0x85, 0x86, 0x2028, 0x202A]))
    public static let whitespacesAndNewlines = whitespaces.union(newlines)
    public static let controlCharacters = CharacterSet(kinds: 0b11 << 25)
    public static let decimalDigits = CharacterSet(kinds: 1 << 8)
    public static let letters = CharacterSet(kinds: 0b11111111)
    public static let lowercaseLetters = CharacterSet(kinds: 1 << 1)
    public static let uppercaseLetters = CharacterSet(kinds: 0b101)
    public static let capitalizedLetters = CharacterSet(kinds: 1 << 2)
    public static let nonBaseCharacters = CharacterSet(kinds: 0b111 << 5)
    public static let alphanumerics = CharacterSet(kinds: 0b11111111111)
    public static let punctuationCharacters = CharacterSet(kinds: 0b1111111 << 11)
    public static let symbols = CharacterSet(kinds: 0b1111 << 18)
    public static let illegalCharacters = CharacterSet(kinds: 1 << 29)
    public static var decomposables: CharacterSet { unready("CharacterSet.decomposables") }

    private static let unreserved = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    public static let urlUserAllowed = CharacterSet(ascii: unreserved + "!$&'()*+,;=")
    public static let urlPasswordAllowed = CharacterSet(ascii: unreserved + "!$&'()*+,;=")
    public static let urlHostAllowed = CharacterSet(ascii: unreserved + "!$&'()*+,;=:[]", but: ":[]")
    public static let urlPathAllowed = CharacterSet(ascii: unreserved + "!$&'()*+,;=:@/", but: ":")
    public static let urlQueryAllowed = CharacterSet(ascii: unreserved + "!$&'()*+,;=:@/?")
    public static let urlFragmentAllowed = CharacterSet(ascii: unreserved + "!$&'()*+,;=:@/?")
}

open class NSCharacterSet: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    var held: CharacterSet
    public init(bitmapRepresentation d: Data) { held = CharacterSet(bitmapRepresentation: d) }
    public init?(contentsOfFile f: String) { guard let d = FileManager.default.contents(atPath: f) else { return nil }; held = CharacterSet(bitmapRepresentation: d) }
    public static var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { guard let d = coder.decodeObject(forKey: "NSBitmap") as? Data else { return nil }; held = CharacterSet(bitmapRepresentation: d) }
    public func encode(with c: NSCoder) { c.encode(held.bitmapRepresentation as NSData, forKey: "NSBitmap") }
    public init(set: CharacterSet) { held = set }
    public init(charactersIn text: String) { held = CharacterSet(charactersIn: text) }
    public init(range r: NSRange) { held = CharacterSet((r.location..<r.upperBound).compactMap { Unicode.Scalar(UInt32($0)) }) }
    public func copy(with zone: NSZone? = nil) -> Any { NSCharacterSet(set: held) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableCharacterSet(set: held) }
    open func characterIsMember(_ c: unichar) -> Bool { Unicode.Scalar(c).map(held.contains) ?? false }
    open func longCharacterIsMember(_ c: UInt32) -> Bool { Unicode.Scalar(c).map(held.contains) ?? false }
    open var bitmapRepresentation: Data { held.bitmapRepresentation }
    open var inverted: CharacterSet { held.inverted }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSCharacterSet)?.held == held || o as? CharacterSet == held }
    open override var hash: Int { held.hashValue }
}
extension NSCharacterSet {
    open class var controlCharacters: CharacterSet { .controlCharacters }
    open class var whitespaces: CharacterSet { .whitespaces }
    open class var whitespacesAndNewlines: CharacterSet { .whitespacesAndNewlines }
    open class var decimalDigits: CharacterSet { .decimalDigits }
    open class var letters: CharacterSet { .letters }
    open class var lowercaseLetters: CharacterSet { .lowercaseLetters }
    open class var uppercaseLetters: CharacterSet { .uppercaseLetters }
    open class var nonBaseCharacters: CharacterSet { .nonBaseCharacters }
    open class var alphanumerics: CharacterSet { .alphanumerics }
    open class var decomposables: CharacterSet { .decomposables }
    open class var illegalCharacters: CharacterSet { .illegalCharacters }
    open class var punctuationCharacters: CharacterSet { .punctuationCharacters }
    open class var capitalizedLetters: CharacterSet { .capitalizedLetters }
    open class var symbols: CharacterSet { .symbols }
    open class var newlines: CharacterSet { .newlines }
    open class var urlUserAllowed: CharacterSet { .urlUserAllowed }
    open class var urlPasswordAllowed: CharacterSet { .urlPasswordAllowed }
    open class var urlHostAllowed: CharacterSet { .urlHostAllowed }
    open class var urlPathAllowed: CharacterSet { .urlPathAllowed }
    open class var urlQueryAllowed: CharacterSet { .urlQueryAllowed }
    open class var urlFragmentAllowed: CharacterSet { .urlFragmentAllowed }
}
open class NSMutableCharacterSet: NSCharacterSet, @unchecked Sendable {
    public convenience init() { self.init(set: CharacterSet()) }
    open func addCharacters(in text: String) { held.insert(charactersIn: text) }
    open func removeCharacters(in text: String) { held.remove(charactersIn: text) }
    open func formUnion(with set: CharacterSet) { held.formUnion(set) }
    open func formIntersection(with set: CharacterSet) { held.formIntersection(set) }
    open func invert() { held.invert() }
}
