// Written by simd.py

protocol SIMDStorage {
    associatedtype Scalar: Codable, Hashable
    var scalarCount: Int { get }
    init()
    subscript(index: Int) -> Scalar { get set }
}
extension SIMDStorage {
    static var scalarCount: Int { return Self().scalarCount }
}
// In Swift the storage of its vectors says that it is `Codable` and `Hashable`.
protocol SIMDScalar: BitwiseCopyable, Codable, Hashable {
    associatedtype SIMDMaskScalar: SIMDScalar, FixedWidthInteger, SignedInteger where SIMDMaskScalar.SIMDMaskScalar == SIMDMaskScalar
    static var _zero: Self { get }
}
protocol SIMD<Scalar>: SIMDStorage, Codable, Hashable, CustomStringConvertible, CustomDebugStringConvertible, ExpressibleByArrayLiteral {
    associatedtype MaskStorage: SIMD where MaskStorage.Scalar: FixedWidthInteger, MaskStorage.Scalar: SignedInteger
}

extension Int8: SIMDScalar { typealias SIMDMaskScalar = Int8; static var _zero: Int8 { return 0 } }
extension UInt8: SIMDScalar { typealias SIMDMaskScalar = Int8; static var _zero: UInt8 { return 0 } }
extension Int16: SIMDScalar { typealias SIMDMaskScalar = Int16; static var _zero: Int16 { return 0 } }
extension UInt16: SIMDScalar { typealias SIMDMaskScalar = Int16; static var _zero: UInt16 { return 0 } }
extension Int32: SIMDScalar { typealias SIMDMaskScalar = Int32; static var _zero: Int32 { return 0 } }
extension UInt32: SIMDScalar { typealias SIMDMaskScalar = Int32; static var _zero: UInt32 { return 0 } }
extension Int64: SIMDScalar { typealias SIMDMaskScalar = Int64; static var _zero: Int64 { return 0 } }
extension UInt64: SIMDScalar { typealias SIMDMaskScalar = Int64; static var _zero: UInt64 { return 0 } }
extension Int: SIMDScalar { typealias SIMDMaskScalar = Int; static var _zero: Int { return 0 } }
extension UInt: SIMDScalar { typealias SIMDMaskScalar = Int; static var _zero: UInt { return 0 } }
extension Float16: SIMDScalar { typealias SIMDMaskScalar = Int16; static var _zero: Float16 { return 0 } }
extension Float: SIMDScalar { typealias SIMDMaskScalar = Int32; static var _zero: Float { return 0 } }
extension Double: SIMDScalar { typealias SIMDMaskScalar = Int64; static var _zero: Double { return 0 } }

extension SIMD {
    var indices: Range<Int> { return 0..<scalarCount }
    init(repeating value: Scalar) {
        self.init()
        for i in 0..<scalarCount { self[i] = value }
    }
    init(arrayLiteral scalars: Scalar...) { self.init(scalars) }
    init<S: Sequence>(_ scalars: S) where S.Element == Scalar {
        self.init()
        var index = 0
        for scalar in scalars {
            if index == scalarCount { fatalError("Too many elements in sequence.") }
            self[index] = scalar
            index += 1
        }
        if index < scalarCount { fatalError("Not enough elements in sequence.") }
    }
    static func == (a: Self, b: Self) -> Bool {
        for i in 0..<a.scalarCount { if a[i] != b[i] { return false } }
        return true
    }
    func hash(into hasher: inout Hasher) { for i in 0..<scalarCount { hasher.combine(self[i]) } }
    func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        for i in 0..<scalarCount { try container.encode(self[i]) }
    }
    init(from decoder: any Decoder) throws {
        self.init()
        var container = try decoder.unkeyedContainer()
        guard container.count == scalarCount else {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Expected vector with exactly \(scalarCount) elements."))
        }
        for i in 0..<scalarCount { self[i] = try container.decode(Scalar.self) }
    }
    var description: String {
        var text = "\(Self.self)("
        for i in 0..<scalarCount { text += (i == 0 ? "" : ", ") + "\(self[i])" }
        return text + ")"
    }
    var debugDescription: String { return description }
    static func .== (a: Self, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] == b[i] }
        return made
    }
    static func .== (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] == b }
        return made
    }
    static func .== (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a == b[i] }
        return made
    }
    static func .!= (a: Self, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] != b[i] }
        return made
    }
    static func .!= (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] != b }
        return made
    }
    static func .!= (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a != b[i] }
        return made
    }
    mutating func replace(with other: Self, where mask: SIMDMask<MaskStorage>) { for i in 0..<scalarCount { if mask[i] { self[i] = other[i] } } }
    mutating func replace(with other: Scalar, where mask: SIMDMask<MaskStorage>) { for i in 0..<scalarCount { if mask[i] { self[i] = other } } }
    func replacing(with other: Self, where mask: SIMDMask<MaskStorage>) -> Self { var made = self; made.replace(with: other, where: mask); return made }
    func replacing(with other: Scalar, where mask: SIMDMask<MaskStorage>) -> Self { var made = self; made.replace(with: other, where: mask); return made }
}
extension SIMD where Scalar: Comparable {
    static func .< (a: Self, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] < b[i] }
        return made
    }
    static func .< (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] < b }
        return made
    }
    static func .< (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a < b[i] }
        return made
    }
    static func .<= (a: Self, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] <= b[i] }
        return made
    }
    static func .<= (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] <= b }
        return made
    }
    static func .<= (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a <= b[i] }
        return made
    }
    static func .> (a: Self, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] > b[i] }
        return made
    }
    static func .> (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] > b }
        return made
    }
    static func .> (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a > b[i] }
        return made
    }
    static func .>= (a: Self, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] >= b[i] }
        return made
    }
    static func .>= (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a[i] >= b }
        return made
    }
    static func .>= (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount { made[i] = a >= b[i] }
        return made
    }
    mutating func clamp(lowerBound: Self, upperBound: Self) { self = clamped(lowerBound: lowerBound, upperBound: upperBound) }
    func clamped(lowerBound: Self, upperBound: Self) -> Self {
        var made = self
        for i in 0..<scalarCount { made[i] = Swift.min(Swift.max(self[i], lowerBound[i]), upperBound[i]) }
        return made
    }
    func min() -> Scalar {
        var least = self[0]
        for i in 1..<scalarCount { if self[i] < least { least = self[i] } }
        return least
    }
    func max() -> Scalar {
        var most = self[0]
        for i in 1..<scalarCount { if self[i] > most { most = self[i] } }
        return most
    }
}
func pointwiseMin<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable {
    var made = a
    for i in 0..<a.scalarCount { made[i] = Swift.min(a[i], b[i]) }
    return made
}
func pointwiseMax<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable {
    var made = a
    for i in 0..<a.scalarCount { made[i] = Swift.max(a[i], b[i]) }
    return made
}
extension SIMD where Scalar: FixedWidthInteger {
    static var zero: Self { return Self() }
    static var one: Self { return Self(repeating: 1) }
    static func random<T: RandomNumberGenerator>(in range: Range<Scalar>, using generator: inout T) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar.random(in: range, using: &generator) }
        return made
    }
    static func random(in range: Range<Scalar>) -> Self { var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }
    static func random<T: RandomNumberGenerator>(in range: ClosedRange<Scalar>, using generator: inout T) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar.random(in: range, using: &generator) }
        return made
    }
    static func random(in range: ClosedRange<Scalar>) -> Self { var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }
    var leadingZeroBitCount: Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar(self[i].leadingZeroBitCount) }
        return made
    }
    var trailingZeroBitCount: Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar(self[i].trailingZeroBitCount) }
        return made
    }
    var nonzeroBitCount: Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar(self[i].nonzeroBitCount) }
        return made
    }
    static prefix func ~ (a: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = ~a[i] }
        return made
    }
    func wrappedSum() -> Scalar {
        var sum: Scalar = 0
        for i in 0..<scalarCount { sum = sum &+ self[i] }
        return sum
    }
    static func & (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] & b[i] }
        return made
    }
    static func & (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] & b }
        return made
    }
    static func & (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a & b[i] }
        return made
    }
    static func &= (a: inout Self, b: Self) { a = a & b }
    static func &= (a: inout Self, b: Scalar) { a = a & b }
    static func ^ (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] ^ b[i] }
        return made
    }
    static func ^ (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] ^ b }
        return made
    }
    static func ^ (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a ^ b[i] }
        return made
    }
    static func ^= (a: inout Self, b: Self) { a = a ^ b }
    static func ^= (a: inout Self, b: Scalar) { a = a ^ b }
    static func | (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] | b[i] }
        return made
    }
    static func | (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] | b }
        return made
    }
    static func | (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a | b[i] }
        return made
    }
    static func |= (a: inout Self, b: Self) { a = a | b }
    static func |= (a: inout Self, b: Scalar) { a = a | b }
    static func &<< (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &<< b[i] }
        return made
    }
    static func &<< (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &<< b }
        return made
    }
    static func &<< (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a &<< b[i] }
        return made
    }
    static func &<<= (a: inout Self, b: Self) { a = a &<< b }
    static func &<<= (a: inout Self, b: Scalar) { a = a &<< b }
    static func &>> (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &>> b[i] }
        return made
    }
    static func &>> (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &>> b }
        return made
    }
    static func &>> (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a &>> b[i] }
        return made
    }
    static func &>>= (a: inout Self, b: Self) { a = a &>> b }
    static func &>>= (a: inout Self, b: Scalar) { a = a &>> b }
    static func &+ (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &+ b[i] }
        return made
    }
    static func &+ (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &+ b }
        return made
    }
    static func &+ (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a &+ b[i] }
        return made
    }
    static func &+= (a: inout Self, b: Self) { a = a &+ b }
    static func &+= (a: inout Self, b: Scalar) { a = a &+ b }
    static func &- (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &- b[i] }
        return made
    }
    static func &- (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &- b }
        return made
    }
    static func &- (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a &- b[i] }
        return made
    }
    static func &-= (a: inout Self, b: Self) { a = a &- b }
    static func &-= (a: inout Self, b: Scalar) { a = a &- b }
    static func &* (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &* b[i] }
        return made
    }
    static func &* (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] &* b }
        return made
    }
    static func &* (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a &* b[i] }
        return made
    }
    static func &*= (a: inout Self, b: Self) { a = a &* b }
    static func &*= (a: inout Self, b: Scalar) { a = a &* b }
    static func / (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] / b[i] }
        return made
    }
    static func / (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] / b }
        return made
    }
    static func / (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a / b[i] }
        return made
    }
    static func /= (a: inout Self, b: Self) { a = a / b }
    static func /= (a: inout Self, b: Scalar) { a = a / b }
    static func % (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] % b[i] }
        return made
    }
    static func % (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] % b }
        return made
    }
    static func % (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a % b[i] }
        return made
    }
    static func %= (a: inout Self, b: Self) { a = a % b }
    static func %= (a: inout Self, b: Scalar) { a = a % b }
}
extension SIMD where Scalar: FloatingPoint {
    static var zero: Self { return Self() }
    static var one: Self { return Self(repeating: 1) }
    static prefix func - (a: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = -a[i] }
        return made
    }
    func addingProduct(_ a: Self, _ b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = self[i].addingProduct(a[i], b[i]) }
        return made
    }
    func addingProduct(_ a: Scalar, _ b: Self) -> Self { return addingProduct(Self(repeating: a), b) }
    func addingProduct(_ a: Self, _ b: Scalar) -> Self { return addingProduct(a, Self(repeating: b)) }
    mutating func addProduct(_ a: Self, _ b: Self) { self = addingProduct(a, b) }
    mutating func addProduct(_ a: Scalar, _ b: Self) { self = addingProduct(a, b) }
    mutating func addProduct(_ a: Self, _ b: Scalar) { self = addingProduct(a, b) }
    func squareRoot() -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = self[i].squareRoot() }
        return made
    }
    mutating func formSquareRoot() { self = squareRoot() }
    func rounded(_ rule: FloatingPointRoundingRule) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = self[i].rounded(rule) }
        return made
    }
    mutating func round(_ rule: FloatingPointRoundingRule) { self = rounded(rule) }
    func sum() -> Scalar {
        var sum = self[0]
        for i in 1..<scalarCount { sum += self[i] }
        return sum
    }
    static func + (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] + b[i] }
        return made
    }
    static func + (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] + b }
        return made
    }
    static func + (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a + b[i] }
        return made
    }
    static func += (a: inout Self, b: Self) { a = a + b }
    static func += (a: inout Self, b: Scalar) { a = a + b }
    static func - (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] - b[i] }
        return made
    }
    static func - (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] - b }
        return made
    }
    static func - (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a - b[i] }
        return made
    }
    static func -= (a: inout Self, b: Self) { a = a - b }
    static func -= (a: inout Self, b: Scalar) { a = a - b }
    static func * (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] * b[i] }
        return made
    }
    static func * (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] * b }
        return made
    }
    static func * (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a * b[i] }
        return made
    }
    static func *= (a: inout Self, b: Self) { a = a * b }
    static func *= (a: inout Self, b: Scalar) { a = a * b }
    static func / (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] / b[i] }
        return made
    }
    static func / (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] / b }
        return made
    }
    static func / (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a / b[i] }
        return made
    }
    static func /= (a: inout Self, b: Self) { a = a / b }
    static func /= (a: inout Self, b: Scalar) { a = a / b }
}
extension SIMD where Scalar: BinaryFloatingPoint, Scalar.RawSignificand: FixedWidthInteger {
    static func random<T: RandomNumberGenerator>(in range: Range<Scalar>, using generator: inout T) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar.random(in: range, using: &generator) }
        return made
    }
    static func random(in range: Range<Scalar>) -> Self { var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }
    static func random<T: RandomNumberGenerator>(in range: ClosedRange<Scalar>, using generator: inout T) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Scalar.random(in: range, using: &generator) }
        return made
    }
    static func random(in range: ClosedRange<Scalar>) -> Self { var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }
}

@frozen struct SIMDMask<Storage: SIMD>: SIMD where Storage.Scalar: FixedWidthInteger, Storage.Scalar: SignedInteger {
    typealias MaskStorage = Storage
    typealias Scalar = Bool
    typealias ArrayLiteralElement = Bool
    var _storage: Storage
    init() { _storage = Storage() }
    init(_ other: Storage) { _storage = other }
    var scalarCount: Int { return _storage.scalarCount }
    subscript(index: Int) -> Bool {
        get { return _storage[index] < 0 }
        set { _storage[index] = newValue ? -1 : 0 }
    }
    static func random<T: RandomNumberGenerator>(using generator: inout T) -> SIMDMask {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = Bool.random(using: &generator) }
        return made
    }
    static func random() -> SIMDMask { var g = SystemRandomNumberGenerator(); return random(using: &g) }
    static prefix func .! (a: SIMDMask) -> SIMDMask {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = !a[i] }
        return made
    }
    static func .& (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] && b[i] }
        return made
    }
    static func .& (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] && b }
        return made
    }
    static func .& (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a && b[i] }
        return made
    }
    static func .&= (a: inout Self, b: Self) { a = a .& b }
    static func .&= (a: inout Self, b: Scalar) { a = a .& b }
    static func .^ (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] != b[i] }
        return made
    }
    static func .^ (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] != b }
        return made
    }
    static func .^ (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a != b[i] }
        return made
    }
    static func .^= (a: inout Self, b: Self) { a = a .^ b }
    static func .^= (a: inout Self, b: Scalar) { a = a .^ b }
    static func .| (a: Self, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] || b[i] }
        return made
    }
    static func .| (a: Self, b: Scalar) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a[i] || b }
        return made
    }
    static func .| (a: Scalar, b: Self) -> Self {
        var made = Self()
        for i in 0..<made.scalarCount { made[i] = a || b[i] }
        return made
    }
    static func .|= (a: inout Self, b: Self) { a = a .| b }
    static func .|= (a: inout Self, b: Scalar) { a = a .| b }
}
extension SIMDMask: Sendable where Storage: Sendable {}
func any<Storage>(_ mask: SIMDMask<Storage>) -> Bool {
    for i in 0..<mask.scalarCount { if mask[i] { return true } }
    return false
}
func all<Storage>(_ mask: SIMDMask<Storage>) -> Bool {
    for i in 0..<mask.scalarCount { if !mask[i] { return false } }
    return true
}

@frozen @_vector struct SIMD2<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD2<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 2 }
    static var scalarCount: Int { return 2 }
    var x: Scalar
    var y: Scalar
    init() { x = Scalar._zero; y = Scalar._zero }
    init(_ x: Scalar, _ y: Scalar) { self.x = x; self.y = y }
    init(x: Scalar, y: Scalar) { self.x = x; self.y = y }
    subscript(index: Int) -> Scalar {
        get {
            switch index {
            case 0: return x
            case 1: return y
            default: fatalError("Index out of range")
            }
        }
        set {
            switch index {
            case 0: x = newValue
            case 1: y = newValue
            default: fatalError("Index out of range")
            }
        }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 1] }
        return made
    }
}
extension SIMD2: Sendable where Scalar: Sendable {}
extension SIMD2 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD2<Other>) {
        self.init()
        for i in 0..<2 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD2<Other>) {
        self.init()
        for i in 0..<2 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD2 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD2<Other>) {
        self.init()
        for i in 0..<2 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD2<Other>) {
        self.init()
        for i in 0..<2 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD2<Other>) {
        self.init()
        for i in 0..<2 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD2<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<2 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
@frozen @_vector struct SIMD3<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD3<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 3 }
    static var scalarCount: Int { return 3 }
    var x: Scalar
    var y: Scalar
    var z: Scalar
    init() { x = Scalar._zero; y = Scalar._zero; z = Scalar._zero }
    init(_ x: Scalar, _ y: Scalar, _ z: Scalar) { self.x = x; self.y = y; self.z = z }
    init(x: Scalar, y: Scalar, z: Scalar) { self.x = x; self.y = y; self.z = z }
    init(_ xy: SIMD2<Scalar>, _ z: Scalar) { x = xy.x; y = xy.y; self.z = z }
    subscript(index: Int) -> Scalar {
        get {
            switch index {
            case 0: return x
            case 1: return y
            case 2: return z
            default: fatalError("Index out of range")
            }
        }
        set {
            switch index {
            case 0: x = newValue
            case 1: y = newValue
            case 2: z = newValue
            default: fatalError("Index out of range")
            }
        }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
}
extension SIMD3: Sendable where Scalar: Sendable {}
extension SIMD3 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD3<Other>) {
        self.init()
        for i in 0..<3 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD3<Other>) {
        self.init()
        for i in 0..<3 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD3 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD3<Other>) {
        self.init()
        for i in 0..<3 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD3<Other>) {
        self.init()
        for i in 0..<3 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD3<Other>) {
        self.init()
        for i in 0..<3 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD3<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<3 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
@frozen @_vector struct SIMD4<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD4<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 4 }
    static var scalarCount: Int { return 4 }
    var x: Scalar
    var y: Scalar
    var z: Scalar
    var w: Scalar
    init() { x = Scalar._zero; y = Scalar._zero; z = Scalar._zero; w = Scalar._zero }
    init(_ x: Scalar, _ y: Scalar, _ z: Scalar, _ w: Scalar) { self.x = x; self.y = y; self.z = z; self.w = w }
    init(x: Scalar, y: Scalar, z: Scalar, w: Scalar) { self.x = x; self.y = y; self.z = z; self.w = w }
    init(_ xyz: SIMD3<Scalar>, _ w: Scalar) { x = xyz.x; y = xyz.y; z = xyz.z; self.w = w }
    subscript(index: Int) -> Scalar {
        get {
            switch index {
            case 0: return x
            case 1: return y
            case 2: return z
            case 3: return w
            default: fatalError("Index out of range")
            }
        }
        set {
            switch index {
            case 0: x = newValue
            case 1: y = newValue
            case 2: z = newValue
            case 3: w = newValue
            default: fatalError("Index out of range")
            }
        }
    }
    init(lowHalf: SIMD2<Scalar>, highHalf: SIMD2<Scalar>) {
        self.init()
        for i in 0..<2 { self[i] = lowHalf[i]; self[i + 2] = highHalf[i] }
    }
    var lowHalf: SIMD2<Scalar> {
        get {
            var made = SIMD2<Scalar>()
            for i in 0..<2 { made[i] = self[i] }
            return made
        }
        set { for i in 0..<2 { self[i] = newValue[i] } }
    }
    var highHalf: SIMD2<Scalar> {
        get {
            var made = SIMD2<Scalar>()
            for i in 0..<2 { made[i] = self[i + 2] }
            return made
        }
        set { for i in 0..<2 { self[i + 2] = newValue[i] } }
    }
    var evenHalf: SIMD2<Scalar> {
        get {
            var made = SIMD2<Scalar>()
            for i in 0..<2 { made[i] = self[2 * i] }
            return made
        }
        set { for i in 0..<2 { self[2 * i] = newValue[i] } }
    }
    var oddHalf: SIMD2<Scalar> {
        get {
            var made = SIMD2<Scalar>()
            for i in 0..<2 { made[i] = self[2 * i + 1] }
            return made
        }
        set { for i in 0..<2 { self[2 * i + 1] = newValue[i] } }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 3] }
        return made
    }
}
extension SIMD4: Sendable where Scalar: Sendable {}
extension SIMD4 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD4<Other>) {
        self.init()
        for i in 0..<4 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD4<Other>) {
        self.init()
        for i in 0..<4 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD4 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD4<Other>) {
        self.init()
        for i in 0..<4 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD4<Other>) {
        self.init()
        for i in 0..<4 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD4<Other>) {
        self.init()
        for i in 0..<4 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD4<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<4 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
@frozen @_vector struct SIMD8<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD8<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 8 }
    static var scalarCount: Int { return 8 }
    var lowHalf: SIMD4<Scalar>
    var highHalf: SIMD4<Scalar>
    init() { lowHalf = SIMD4(); highHalf = SIMD4() }
    init(_ v0: Scalar, _ v1: Scalar, _ v2: Scalar, _ v3: Scalar, _ v4: Scalar, _ v5: Scalar, _ v6: Scalar, _ v7: Scalar) { lowHalf = SIMD4(v0, v1, v2, v3); highHalf = SIMD4(v4, v5, v6, v7) }
    subscript(index: Int) -> Scalar {
        get { return index < 4 ? lowHalf[index] : highHalf[index - 4] }
        set { if index < 4 { lowHalf[index] = newValue } else { highHalf[index - 4] = newValue } }
    }
    init(lowHalf: SIMD4<Scalar>, highHalf: SIMD4<Scalar>) {
        self.init()
        for i in 0..<4 { self[i] = lowHalf[i]; self[i + 4] = highHalf[i] }
    }
    var evenHalf: SIMD4<Scalar> {
        get {
            var made = SIMD4<Scalar>()
            for i in 0..<4 { made[i] = self[2 * i] }
            return made
        }
        set { for i in 0..<4 { self[2 * i] = newValue[i] } }
    }
    var oddHalf: SIMD4<Scalar> {
        get {
            var made = SIMD4<Scalar>()
            for i in 0..<4 { made[i] = self[2 * i + 1] }
            return made
        }
        set { for i in 0..<4 { self[2 * i + 1] = newValue[i] } }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 7] }
        return made
    }
}
extension SIMD8: Sendable where Scalar: Sendable {}
extension SIMD8 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD8<Other>) {
        self.init()
        for i in 0..<8 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD8<Other>) {
        self.init()
        for i in 0..<8 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD8 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD8<Other>) {
        self.init()
        for i in 0..<8 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD8<Other>) {
        self.init()
        for i in 0..<8 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD8<Other>) {
        self.init()
        for i in 0..<8 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD8<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<8 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
@frozen @_vector struct SIMD16<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD16<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 16 }
    static var scalarCount: Int { return 16 }
    var lowHalf: SIMD8<Scalar>
    var highHalf: SIMD8<Scalar>
    init() { lowHalf = SIMD8(); highHalf = SIMD8() }
    init(_ v0: Scalar, _ v1: Scalar, _ v2: Scalar, _ v3: Scalar, _ v4: Scalar, _ v5: Scalar, _ v6: Scalar, _ v7: Scalar, _ v8: Scalar, _ v9: Scalar, _ v10: Scalar, _ v11: Scalar, _ v12: Scalar, _ v13: Scalar, _ v14: Scalar, _ v15: Scalar) { lowHalf = SIMD8(v0, v1, v2, v3, v4, v5, v6, v7); highHalf = SIMD8(v8, v9, v10, v11, v12, v13, v14, v15) }
    subscript(index: Int) -> Scalar {
        get { return index < 8 ? lowHalf[index] : highHalf[index - 8] }
        set { if index < 8 { lowHalf[index] = newValue } else { highHalf[index - 8] = newValue } }
    }
    init(lowHalf: SIMD8<Scalar>, highHalf: SIMD8<Scalar>) {
        self.init()
        for i in 0..<8 { self[i] = lowHalf[i]; self[i + 8] = highHalf[i] }
    }
    var evenHalf: SIMD8<Scalar> {
        get {
            var made = SIMD8<Scalar>()
            for i in 0..<8 { made[i] = self[2 * i] }
            return made
        }
        set { for i in 0..<8 { self[2 * i] = newValue[i] } }
    }
    var oddHalf: SIMD8<Scalar> {
        get {
            var made = SIMD8<Scalar>()
            for i in 0..<8 { made[i] = self[2 * i + 1] }
            return made
        }
        set { for i in 0..<8 { self[2 * i + 1] = newValue[i] } }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 15] }
        return made
    }
}
extension SIMD16: Sendable where Scalar: Sendable {}
extension SIMD16 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD16<Other>) {
        self.init()
        for i in 0..<16 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD16<Other>) {
        self.init()
        for i in 0..<16 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD16 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD16<Other>) {
        self.init()
        for i in 0..<16 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD16<Other>) {
        self.init()
        for i in 0..<16 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD16<Other>) {
        self.init()
        for i in 0..<16 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD16<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<16 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
@frozen @_vector struct SIMD32<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD32<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 32 }
    static var scalarCount: Int { return 32 }
    var lowHalf: SIMD16<Scalar>
    var highHalf: SIMD16<Scalar>
    init() { lowHalf = SIMD16(); highHalf = SIMD16() }
    subscript(index: Int) -> Scalar {
        get { return index < 16 ? lowHalf[index] : highHalf[index - 16] }
        set { if index < 16 { lowHalf[index] = newValue } else { highHalf[index - 16] = newValue } }
    }
    init(lowHalf: SIMD16<Scalar>, highHalf: SIMD16<Scalar>) {
        self.init()
        for i in 0..<16 { self[i] = lowHalf[i]; self[i + 16] = highHalf[i] }
    }
    var evenHalf: SIMD16<Scalar> {
        get {
            var made = SIMD16<Scalar>()
            for i in 0..<16 { made[i] = self[2 * i] }
            return made
        }
        set { for i in 0..<16 { self[2 * i] = newValue[i] } }
    }
    var oddHalf: SIMD16<Scalar> {
        get {
            var made = SIMD16<Scalar>()
            for i in 0..<16 { made[i] = self[2 * i + 1] }
            return made
        }
        set { for i in 0..<16 { self[2 * i + 1] = newValue[i] } }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 31] }
        return made
    }
}
extension SIMD32: Sendable where Scalar: Sendable {}
extension SIMD32 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD32<Other>) {
        self.init()
        for i in 0..<32 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD32<Other>) {
        self.init()
        for i in 0..<32 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD32 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD32<Other>) {
        self.init()
        for i in 0..<32 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD32<Other>) {
        self.init()
        for i in 0..<32 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD32<Other>) {
        self.init()
        for i in 0..<32 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD32<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<32 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
@frozen @_vector struct SIMD64<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {
    typealias MaskStorage = SIMD64<Scalar.SIMDMaskScalar>
    typealias ArrayLiteralElement = Scalar
    var scalarCount: Int { return 64 }
    static var scalarCount: Int { return 64 }
    var lowHalf: SIMD32<Scalar>
    var highHalf: SIMD32<Scalar>
    init() { lowHalf = SIMD32(); highHalf = SIMD32() }
    subscript(index: Int) -> Scalar {
        get { return index < 32 ? lowHalf[index] : highHalf[index - 32] }
        set { if index < 32 { lowHalf[index] = newValue } else { highHalf[index - 32] = newValue } }
    }
    init(lowHalf: SIMD32<Scalar>, highHalf: SIMD32<Scalar>) {
        self.init()
        for i in 0..<32 { self[i] = lowHalf[i]; self[i + 32] = highHalf[i] }
    }
    var evenHalf: SIMD32<Scalar> {
        get {
            var made = SIMD32<Scalar>()
            for i in 0..<32 { made[i] = self[2 * i] }
            return made
        }
        set { for i in 0..<32 { self[2 * i] = newValue[i] } }
    }
    var oddHalf: SIMD32<Scalar> {
        get {
            var made = SIMD32<Scalar>()
            for i in 0..<32 { made[i] = self[2 * i + 1] }
            return made
        }
        set { for i in 0..<32 { self[2 * i + 1] = newValue[i] } }
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD2<Index>) -> SIMD2<Scalar> {
        var made = SIMD2<Scalar>()
        for i in 0..<2 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD3<Index>) -> SIMD3<Scalar> {
        var made = SIMD3<Scalar>()
        for i in 0..<3 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD4<Index>) -> SIMD4<Scalar> {
        var made = SIMD4<Scalar>()
        for i in 0..<4 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD8<Index>) -> SIMD8<Scalar> {
        var made = SIMD8<Scalar>()
        for i in 0..<8 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD16<Index>) -> SIMD16<Scalar> {
        var made = SIMD16<Scalar>()
        for i in 0..<16 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD32<Index>) -> SIMD32<Scalar> {
        var made = SIMD32<Scalar>()
        for i in 0..<32 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD64<Index>) -> SIMD64<Scalar> {
        var made = SIMD64<Scalar>()
        for i in 0..<64 { made[i] = self[Int(index[i]) & 63] }
        return made
    }
}
extension SIMD64: Sendable where Scalar: Sendable {}
extension SIMD64 where Scalar: BinaryFloatingPoint {
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD64<Other>) {
        self.init()
        for i in 0..<64 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD64<Other>) {
        self.init()
        for i in 0..<64 { self[i] = Scalar(other[i]) }
    }
}
extension SIMD64 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD64<Other>) {
        self.init()
        for i in 0..<64 { self[i] = Scalar(truncatingIfNeeded: other[i]) }
    }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD64<Other>) {
        self.init()
        for i in 0..<64 { self[i] = Scalar(clamping: other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD64<Other>) {
        self.init()
        for i in 0..<64 { self[i] = Scalar(other[i]) }
    }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD64<Other>, rounding rule: FloatingPointRoundingRule) {
        self.init()
        for i in 0..<64 { self[i] = Scalar(other[i].rounded(rule)) }
    }
}
