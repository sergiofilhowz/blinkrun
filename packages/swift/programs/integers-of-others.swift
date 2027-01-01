// An integer that says only what has to be said, so that all else is the library's.
struct Wrapped<Base: FixedWidthInteger>: FixedWidthInteger where Base.Magnitude: UnsignedInteger {
    var base: Base
    init(_ base: Base) { self.base = base }
    init(integerLiteral value: Base.IntegerLiteralType) { base = Base(integerLiteral: value) }
    init(_truncatingBits bits: UInt) { base = Base(truncatingIfNeeded: bits) }
    init?<T: BinaryInteger>(exactly source: T) {
        guard let base = Base(exactly: source) else { return nil }
        self.base = base
    }
    init<T: BinaryInteger>(_ source: T) { base = Base(source) }
    typealias IntegerLiteralType = Base.IntegerLiteralType
    typealias Magnitude = Base.Magnitude
    typealias Words = Base.Words
    static var isSigned: Bool { Base.isSigned }
    static var bitWidth: Int { Base.bitWidth }
    static var min: Self { Self(Base.min) }
    static var max: Self { Self(Base.max) }
    var words: Base.Words { base.words }
    var magnitude: Magnitude { base.magnitude }
    var trailingZeroBitCount: Int { base.trailingZeroBitCount }
    var leadingZeroBitCount: Int { base.leadingZeroBitCount }
    var nonzeroBitCount: Int { base.nonzeroBitCount }
    var byteSwapped: Self { Self(base.byteSwapped) }
    var description: String { "<\(base)>" }
    static func + (a: Self, b: Self) -> Self { Self(a.base + b.base) }
    static func - (a: Self, b: Self) -> Self { Self(a.base - b.base) }
    static func * (a: Self, b: Self) -> Self { Self(a.base * b.base) }
    static func / (a: Self, b: Self) -> Self { Self(a.base / b.base) }
    static func % (a: Self, b: Self) -> Self { Self(a.base % b.base) }
    static func *= (a: inout Self, b: Self) { a.base *= b.base }
    static func /= (a: inout Self, b: Self) { a.base /= b.base }
    static func %= (a: inout Self, b: Self) { a.base %= b.base }
    static func &= (a: inout Self, b: Self) { a.base &= b.base }
    static func |= (a: inout Self, b: Self) { a.base |= b.base }
    static func ^= (a: inout Self, b: Self) { a.base ^= b.base }
    static func &<<= (a: inout Self, b: Self) { a.base &<<= b.base }
    static func &>>= (a: inout Self, b: Self) { a.base &>>= b.base }
    static func < (a: Self, b: Self) -> Bool { a.base < b.base }
    func addingReportingOverflow(_ b: Self) -> (partialValue: Self, overflow: Bool) { let r = base.addingReportingOverflow(b.base); return (Self(r.0), r.1) }
    func subtractingReportingOverflow(_ b: Self) -> (partialValue: Self, overflow: Bool) { let r = base.subtractingReportingOverflow(b.base); return (Self(r.0), r.1) }
    func multipliedReportingOverflow(by b: Self) -> (partialValue: Self, overflow: Bool) { let r = base.multipliedReportingOverflow(by: b.base); return (Self(r.0), r.1) }
    func dividedReportingOverflow(by b: Self) -> (partialValue: Self, overflow: Bool) { let r = base.dividedReportingOverflow(by: b.base); return (Self(r.0), r.1) }
    func remainderReportingOverflow(dividingBy b: Self) -> (partialValue: Self, overflow: Bool) { let r = base.remainderReportingOverflow(dividingBy: b.base); return (Self(r.0), r.1) }
    func multipliedFullWidth(by b: Self) -> (high: Self, low: Magnitude) { let r = base.multipliedFullWidth(by: b.base); return (Self(r.high), r.low) }
    func dividingFullWidth(_ x: (high: Self, low: Magnitude)) -> (quotient: Self, remainder: Self) { let r = base.dividingFullWidth((x.high.base, x.low)); return (Self(r.0), Self(r.1)) }
}
typealias Small = Wrapped<Int8>
typealias Large = Wrapped<Int64>

let a: Small = 100, b: Small = -7
print(a & b, a | b, a ^ b, ~a, a >> 2, b << 3, b &>> 1, a << 200, b >> 200)
print(a.distance(to: b), b.advanced(by: 20), b.signum(), a.isMultiple(of: 5), a.quotientAndRemainder(dividingBy: b))
print(Small(clamping: 1000), Small(clamping: -1000), Small(truncatingIfNeeded: 300), Large(truncatingIfNeeded: -3 as Int8))
print(Small(12.9), Small(-128.5), Small(exactly: 12.5) as Any, Small(exactly: -128.0) as Any, Small(exactly: 128.0) as Any, Large(exactly: 9007199254740994.0)!)
print(Small("-128") as Any, Small("128") as Any, Large("7f", radix: 16)!, Small("") as Any)
print(Large(1).bigEndian, Large(littleEndian: 5), Large(bigEndian: 72057594037927936), a &+ 100, b &- 127, a.hashValue == a.hashValue)
print(a == 100, a > 99 as Int, Large(5) < UInt8(6), (Small(-3)...3).map { $0 }, stride(from: Large(1), to: 9, by: 3).map { $0 })
print(String(Large(-255), radix: 16), Small.zero, Small.min.magnitude, [a, b, 3].sorted(), [a, b].max()!)

func wide<T: FixedWidthInteger>(_ a: T, _ b: T) -> String {
    let whole = a.multipliedFullWidth(by: b)
    return "\(whole.high) \(whole.low) \(b.dividingFullWidth(whole))"
}
print(wide(-128 as Int8, 127), wide(200 as UInt8, 201), wide(Int32.min, Int32.max), wide(UInt64.max, UInt64.max - 4), wide(Int.min, Int.max), wide(-3, 5), wide(Large(-3), 5))
print((10 as UInt8).dividingFullWidth((9, 255)), (-10 as Int8).dividingFullWidth((-2, 7)), (-10).dividingFullWidth((-1, 7)), UInt.max.dividingFullWidth((5, 6)))
