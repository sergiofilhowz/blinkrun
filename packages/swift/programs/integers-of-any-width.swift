// How a type of its own counts, and how it compares and is written when it is wider than any other
struct Big: SignedInteger {
    typealias Words = [UInt]
    var words: [UInt]
    init(w: [UInt]) { words = w }
    init(integerLiteral v: Int) { words = [UInt(bitPattern: v)] }
    init<T: BinaryInteger>(_ s: T) { words = Array(s.words) }
    init?<T: BinaryInteger>(exactly s: T) { self.init(s) }
    init<T: BinaryInteger>(truncatingIfNeeded s: T) { self.init(s) }
    init<T: BinaryInteger>(clamping s: T) { self.init(s) }
    init<T: BinaryFloatingPoint>(_ s: T) { self.init(Int(s)) }
    init?<T: BinaryFloatingPoint>(exactly s: T) { self.init(Int(s)) }
    var bitWidth: Int { words.count * 64 }
    var trailingZeroBitCount: Int { 0 }
    var magnitude: Big { self < 0 ? 0 - self : self }
    var low: Bool { Int(bitPattern: words.last!) < 0 }
    static func at(_ x: Big, _ i: Int) -> UInt { i < x.words.count ? x.words[i] : (x.low ? .max : 0) }
    static func sum(_ a: Big, _ b: Big, _ not: Bool) -> Big {
        var out: [UInt] = [], carry: UInt = not ? 1 : 0
        for i in 0 ..< Swift.max(a.words.count, b.words.count) + 1 {
            let q = not ? ~at(b, i) : at(b, i)
            let (s, o) = at(a, i).addingReportingOverflow(q)
            let (t, p) = s.addingReportingOverflow(carry)
            out.append(t); carry = o || p ? 1 : 0
        }
        while out.count > 1, (out.last! == 0 && Int(bitPattern: out[out.count - 2]) >= 0) || (out.last! == .max && Int(bitPattern: out[out.count - 2]) < 0) { out.removeLast() }
        return Big(w: out)
    }
    static func + (a: Big, b: Big) -> Big { sum(a, b, false) }
    static func - (a: Big, b: Big) -> Big { print("-"); return sum(a, b, true) }
    static func == (a: Big, b: Big) -> Bool { a.words == b.words }
    static func < (a: Big, b: Big) -> Bool { let d = sum(a, b, true); return d.low }
    func hash(into h: inout Hasher) { h.combine(words) }
    static func * (a: Big, b: Big) -> Big { fatalError() }
    static func / (a: Big, b: Big) -> Big { fatalError() }
    static func % (a: Big, b: Big) -> Big { fatalError() }
    static func & (a: Big, b: Big) -> Big { fatalError() }
    static func | (a: Big, b: Big) -> Big { fatalError() }
    static func ^ (a: Big, b: Big) -> Big { fatalError() }
    static prefix func ~ (a: Big) -> Big { fatalError() }
    static func *= (a: inout Big, b: Big) { a = a * b }
    static func /= (a: inout Big, b: Big) { a = a / b }
    static func %= (a: inout Big, b: Big) { a = a % b }
    static func &= (a: inout Big, b: Big) { a = a & b }
    static func |= (a: inout Big, b: Big) { a = a | b }
    static func ^= (a: inout Big, b: Big) { a = a ^ b }
    static func <<= <R: BinaryInteger>(a: inout Big, b: R) { fatalError() }
    static func >>= <R: BinaryInteger>(a: inout Big, b: R) { fatalError() }
    typealias IntegerLiteralType = Int
}
let a = Big(w: [1, 2, 3, 4]), b = Big(w: [5, 2, 3, 4]), c = Big(w: [9, 9, 2, 4])
print(a < b, a <= b, b <= a, a > c, a >= c, c >= a, a <= a)
print(a < 5, (5 as Int) < a, a <= UInt64.max, a == 7, Big(w: [7, 0, 0, 0]) == 7 as Int8)
print((-a).words, (-(5 as Big)).words, (-5 as Int) == -(5 as Big), (-6 as Int8) < -(5 as Big))
var d = b; d.negate(); print(d < a, d <= c, d.words, abs(d).words)
print(a, -a, 0 as Big, String(c, radix: 16), d)
print(Big(w: [0, 0, 0, 1]), Big(w: [10_000_000_000_000_000_000, 0, 0, 0]))
