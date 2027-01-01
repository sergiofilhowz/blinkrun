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
    // What each of the vectors here writes out, number by number: twenty times as fast as going through them by their places.
    static func _map(_ a: Self, _ f: (Scalar) -> Scalar) -> Self
    static func _zip(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Scalar) -> Self
    static func _zip(_ a: Self, _ b: Self, _ c: Self, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> Self
    static func _tell(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage>
    static func _choose(_ a: Self, _ b: Self, _ mask: SIMDMask<MaskStorage>) -> Self
    static func _all(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> Bool
    static func _one(_ a: Scalar) -> Self
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar
}
extension SIMD {
    static func _map(_ a: Self, _ f: (Scalar) -> Scalar) -> Self { var made = a; for i in 0..<a.scalarCount { made[i] = f(a[i]) }; return made }
    static func _zip(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Scalar) -> Self { var made = a; for i in 0..<a.scalarCount { made[i] = f(a[i], b[i]) }; return made }
    static func _zip(_ a: Self, _ b: Self, _ c: Self, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> Self { var made = a; for i in 0..<a.scalarCount { made[i] = f(a[i], b[i], c[i]) }; return made }
    static func _tell(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { var made = SIMDMask<MaskStorage>(); for i in 0..<a.scalarCount { made[i] = f(a[i], b[i]) }; return made }
    static func _choose(_ a: Self, _ b: Self, _ mask: SIMDMask<MaskStorage>) -> Self { var made = a; for i in 0..<a.scalarCount { if mask[i] { made[i] = b[i] } }; return made }
    static func _all(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> Bool { for i in 0..<a.scalarCount { if !f(a[i], b[i]) { return false } }; return true }
    static func _one(_ a: Scalar) -> Self { var made = Self(); for i in 0..<made.scalarCount { made[i] = a }; return made }
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar { var made = self[0]; for i in 1..<scalarCount { made = f(made, self[i]) }; return made }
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
    init(repeating value: Scalar) { self = Self._one(value) }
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
    static func == (a: Self, b: Self) -> Bool { return _all(a, b) { $0 == $1 } }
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
    static func .== (a: Self, b: Self) -> SIMDMask<MaskStorage> { return _tell(a, b) { $0 == $1 } }
    static func .== (a: Self, b: Scalar) -> SIMDMask<MaskStorage> { return _tell(a, a) { x, _ in x == b } }
    static func .== (a: Scalar, b: Self) -> SIMDMask<MaskStorage> { return _tell(b, b) { x, _ in a == x } }
    static func .!= (a: Self, b: Self) -> SIMDMask<MaskStorage> { return _tell(a, b) { $0 != $1 } }
    static func .!= (a: Self, b: Scalar) -> SIMDMask<MaskStorage> { return _tell(a, a) { x, _ in x != b } }
    static func .!= (a: Scalar, b: Self) -> SIMDMask<MaskStorage> { return _tell(b, b) { x, _ in a != x } }
    mutating func replace(with other: Self, where mask: SIMDMask<MaskStorage>) { self = Self._choose(self, other, mask) }
    mutating func replace(with other: Scalar, where mask: SIMDMask<MaskStorage>) { self = Self._choose(self, Self._one(other), mask) }
    func replacing(with other: Self, where mask: SIMDMask<MaskStorage>) -> Self { var made = self; made.replace(with: other, where: mask); return made }
    func replacing(with other: Scalar, where mask: SIMDMask<MaskStorage>) -> Self { var made = self; made.replace(with: other, where: mask); return made }
}
extension SIMD where Scalar: Comparable {
    static func .< (a: Self, b: Self) -> SIMDMask<MaskStorage> { return _tell(a, b) { $0 < $1 } }
    static func .< (a: Self, b: Scalar) -> SIMDMask<MaskStorage> { return _tell(a, a) { x, _ in x < b } }
    static func .< (a: Scalar, b: Self) -> SIMDMask<MaskStorage> { return _tell(b, b) { x, _ in a < x } }
    static func .<= (a: Self, b: Self) -> SIMDMask<MaskStorage> { return _tell(a, b) { $0 <= $1 } }
    static func .<= (a: Self, b: Scalar) -> SIMDMask<MaskStorage> { return _tell(a, a) { x, _ in x <= b } }
    static func .<= (a: Scalar, b: Self) -> SIMDMask<MaskStorage> { return _tell(b, b) { x, _ in a <= x } }
    static func .> (a: Self, b: Self) -> SIMDMask<MaskStorage> { return _tell(a, b) { $0 > $1 } }
    static func .> (a: Self, b: Scalar) -> SIMDMask<MaskStorage> { return _tell(a, a) { x, _ in x > b } }
    static func .> (a: Scalar, b: Self) -> SIMDMask<MaskStorage> { return _tell(b, b) { x, _ in a > x } }
    static func .>= (a: Self, b: Self) -> SIMDMask<MaskStorage> { return _tell(a, b) { $0 >= $1 } }
    static func .>= (a: Self, b: Scalar) -> SIMDMask<MaskStorage> { return _tell(a, a) { x, _ in x >= b } }
    static func .>= (a: Scalar, b: Self) -> SIMDMask<MaskStorage> { return _tell(b, b) { x, _ in a >= x } }
    mutating func clamp(lowerBound: Self, upperBound: Self) { self = clamped(lowerBound: lowerBound, upperBound: upperBound) }
    func clamped(lowerBound: Self, upperBound: Self) -> Self { return Self._zip(self, lowerBound, upperBound) { Swift.min(Swift.max($0, $1), $2) } }
    func min() -> Scalar { return _fold { $1 < $0 ? $1 : $0 } }
    func max() -> Scalar { return _fold { $1 > $0 ? $1 : $0 } }
}
func pointwiseMin<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable { return T._zip(a, b) { Swift.min($0, $1) } }
func pointwiseMax<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable { return T._zip(a, b) { Swift.max($0, $1) } }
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
    var leadingZeroBitCount: Self { return Self._map(self) { Scalar($0.leadingZeroBitCount) } }
    var trailingZeroBitCount: Self { return Self._map(self) { Scalar($0.trailingZeroBitCount) } }
    var nonzeroBitCount: Self { return Self._map(self) { Scalar($0.nonzeroBitCount) } }
    static prefix func ~ (a: Self) -> Self { return _map(a) { ~$0 } }
    func wrappedSum() -> Scalar { return _fold { $0 &+ $1 } }
    static func & (a: Self, b: Self) -> Self { return _zip(a, b) { $0 & $1 } }
    static func & (a: Self, b: Scalar) -> Self { return _map(a) { $0 & b } }
    static func & (a: Scalar, b: Self) -> Self { return _map(b) { a & $0 } }
    static func &= (a: inout Self, b: Self) { a = a & b }
    static func &= (a: inout Self, b: Scalar) { a = a & b }
    static func ^ (a: Self, b: Self) -> Self { return _zip(a, b) { $0 ^ $1 } }
    static func ^ (a: Self, b: Scalar) -> Self { return _map(a) { $0 ^ b } }
    static func ^ (a: Scalar, b: Self) -> Self { return _map(b) { a ^ $0 } }
    static func ^= (a: inout Self, b: Self) { a = a ^ b }
    static func ^= (a: inout Self, b: Scalar) { a = a ^ b }
    static func | (a: Self, b: Self) -> Self { return _zip(a, b) { $0 | $1 } }
    static func | (a: Self, b: Scalar) -> Self { return _map(a) { $0 | b } }
    static func | (a: Scalar, b: Self) -> Self { return _map(b) { a | $0 } }
    static func |= (a: inout Self, b: Self) { a = a | b }
    static func |= (a: inout Self, b: Scalar) { a = a | b }
    static func &<< (a: Self, b: Self) -> Self { return _zip(a, b) { $0 &<< $1 } }
    static func &<< (a: Self, b: Scalar) -> Self { return _map(a) { $0 &<< b } }
    static func &<< (a: Scalar, b: Self) -> Self { return _map(b) { a &<< $0 } }
    static func &<<= (a: inout Self, b: Self) { a = a &<< b }
    static func &<<= (a: inout Self, b: Scalar) { a = a &<< b }
    static func &>> (a: Self, b: Self) -> Self { return _zip(a, b) { $0 &>> $1 } }
    static func &>> (a: Self, b: Scalar) -> Self { return _map(a) { $0 &>> b } }
    static func &>> (a: Scalar, b: Self) -> Self { return _map(b) { a &>> $0 } }
    static func &>>= (a: inout Self, b: Self) { a = a &>> b }
    static func &>>= (a: inout Self, b: Scalar) { a = a &>> b }
    static func &+ (a: Self, b: Self) -> Self { return _zip(a, b) { $0 &+ $1 } }
    static func &+ (a: Self, b: Scalar) -> Self { return _map(a) { $0 &+ b } }
    static func &+ (a: Scalar, b: Self) -> Self { return _map(b) { a &+ $0 } }
    static func &+= (a: inout Self, b: Self) { a = a &+ b }
    static func &+= (a: inout Self, b: Scalar) { a = a &+ b }
    static func &- (a: Self, b: Self) -> Self { return _zip(a, b) { $0 &- $1 } }
    static func &- (a: Self, b: Scalar) -> Self { return _map(a) { $0 &- b } }
    static func &- (a: Scalar, b: Self) -> Self { return _map(b) { a &- $0 } }
    static func &-= (a: inout Self, b: Self) { a = a &- b }
    static func &-= (a: inout Self, b: Scalar) { a = a &- b }
    static func &* (a: Self, b: Self) -> Self { return _zip(a, b) { $0 &* $1 } }
    static func &* (a: Self, b: Scalar) -> Self { return _map(a) { $0 &* b } }
    static func &* (a: Scalar, b: Self) -> Self { return _map(b) { a &* $0 } }
    static func &*= (a: inout Self, b: Self) { a = a &* b }
    static func &*= (a: inout Self, b: Scalar) { a = a &* b }
    static func / (a: Self, b: Self) -> Self { return _zip(a, b) { $0 / $1 } }
    static func / (a: Self, b: Scalar) -> Self { return _map(a) { $0 / b } }
    static func / (a: Scalar, b: Self) -> Self { return _map(b) { a / $0 } }
    static func /= (a: inout Self, b: Self) { a = a / b }
    static func /= (a: inout Self, b: Scalar) { a = a / b }
    static func % (a: Self, b: Self) -> Self { return _zip(a, b) { $0 % $1 } }
    static func % (a: Self, b: Scalar) -> Self { return _map(a) { $0 % b } }
    static func % (a: Scalar, b: Self) -> Self { return _map(b) { a % $0 } }
    static func %= (a: inout Self, b: Self) { a = a % b }
    static func %= (a: inout Self, b: Scalar) { a = a % b }
}
extension SIMD where Scalar: FloatingPoint {
    static var zero: Self { return Self() }
    static var one: Self { return Self(repeating: 1) }
    static prefix func - (a: Self) -> Self { return _map(a) { -$0 } }
    func addingProduct(_ a: Self, _ b: Self) -> Self { return Self._zip(self, a, b) { $0.addingProduct($1, $2) } }
    func addingProduct(_ a: Scalar, _ b: Self) -> Self { return Self._zip(self, b) { $0.addingProduct(a, $1) } }
    func addingProduct(_ a: Self, _ b: Scalar) -> Self { return Self._zip(self, a) { $0.addingProduct($1, b) } }
    mutating func addProduct(_ a: Self, _ b: Self) { self = addingProduct(a, b) }
    mutating func addProduct(_ a: Scalar, _ b: Self) { self = addingProduct(a, b) }
    mutating func addProduct(_ a: Self, _ b: Scalar) { self = addingProduct(a, b) }
    func squareRoot() -> Self { return Self._map(self) { $0.squareRoot() } }
    mutating func formSquareRoot() { self = squareRoot() }
    func rounded(_ rule: FloatingPointRoundingRule) -> Self { return Self._map(self) { $0.rounded(rule) } }
    mutating func round(_ rule: FloatingPointRoundingRule) { self = rounded(rule) }
    func sum() -> Scalar { return _fold { $0 + $1 } }
    static func + (a: Self, b: Self) -> Self { return _zip(a, b) { $0 + $1 } }
    static func + (a: Self, b: Scalar) -> Self { return _map(a) { $0 + b } }
    static func + (a: Scalar, b: Self) -> Self { return _map(b) { a + $0 } }
    static func += (a: inout Self, b: Self) { a = a + b }
    static func += (a: inout Self, b: Scalar) { a = a + b }
    static func - (a: Self, b: Self) -> Self { return _zip(a, b) { $0 - $1 } }
    static func - (a: Self, b: Scalar) -> Self { return _map(a) { $0 - b } }
    static func - (a: Scalar, b: Self) -> Self { return _map(b) { a - $0 } }
    static func -= (a: inout Self, b: Self) { a = a - b }
    static func -= (a: inout Self, b: Scalar) { a = a - b }
    static func * (a: Self, b: Self) -> Self { return _zip(a, b) { $0 * $1 } }
    static func * (a: Self, b: Scalar) -> Self { return _map(a) { $0 * b } }
    static func * (a: Scalar, b: Self) -> Self { return _map(b) { a * $0 } }
    static func *= (a: inout Self, b: Self) { a = a * b }
    static func *= (a: inout Self, b: Scalar) { a = a * b }
    static func / (a: Self, b: Self) -> Self { return _zip(a, b) { $0 / $1 } }
    static func / (a: Self, b: Scalar) -> Self { return _map(a) { $0 / b } }
    static func / (a: Scalar, b: Self) -> Self { return _map(b) { a / $0 } }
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
    static prefix func .! (a: SIMDMask) -> SIMDMask { return SIMDMask(Storage._map(a._storage) { ~$0 }) }
    // A bool as all the numbers of a mask have it
    static func _whole(_ a: Bool) -> SIMDMask { return SIMDMask(Storage._one(a ? -1 : 0)) }
    static func _one(_ a: Bool) -> SIMDMask { return _whole(a) }
    static func .& (a: SIMDMask, b: SIMDMask) -> SIMDMask { return SIMDMask(Storage._zip(a._storage, b._storage) { $0 & $1 }) }
    static func .& (a: SIMDMask, b: Bool) -> SIMDMask { return a .& _whole(b) }
    static func .& (a: Bool, b: SIMDMask) -> SIMDMask { return _whole(a) .& b }
    static func .&= (a: inout SIMDMask, b: SIMDMask) { a = a .& b }
    static func .&= (a: inout SIMDMask, b: Bool) { a = a .& b }
    static func .^ (a: SIMDMask, b: SIMDMask) -> SIMDMask { return SIMDMask(Storage._zip(a._storage, b._storage) { $0 ^ $1 }) }
    static func .^ (a: SIMDMask, b: Bool) -> SIMDMask { return a .^ _whole(b) }
    static func .^ (a: Bool, b: SIMDMask) -> SIMDMask { return _whole(a) .^ b }
    static func .^= (a: inout SIMDMask, b: SIMDMask) { a = a .^ b }
    static func .^= (a: inout SIMDMask, b: Bool) { a = a .^ b }
    static func .| (a: SIMDMask, b: SIMDMask) -> SIMDMask { return SIMDMask(Storage._zip(a._storage, b._storage) { $0 | $1 }) }
    static func .| (a: SIMDMask, b: Bool) -> SIMDMask { return a .| _whole(b) }
    static func .| (a: Bool, b: SIMDMask) -> SIMDMask { return _whole(a) .| b }
    static func .|= (a: inout SIMDMask, b: SIMDMask) { a = a .| b }
    static func .|= (a: inout SIMDMask, b: Bool) { a = a .| b }
}
extension SIMDMask: Sendable where Storage: Sendable {}
func any<Storage: SIMD>(_ mask: SIMDMask<Storage>) -> Bool where Storage.Scalar: FixedWidthInteger, Storage.Scalar: SignedInteger { return !Storage._all(mask._storage, mask._storage) { a, _ in a >= 0 } }
func all<Storage: SIMD>(_ mask: SIMDMask<Storage>) -> Bool where Storage.Scalar: FixedWidthInteger, Storage.Scalar: SignedInteger { return Storage._all(mask._storage, mask._storage) { a, _ in a < 0 } }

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
    static func _map(_ a: SIMD2, _ f: (Scalar) -> Scalar) -> SIMD2 { return SIMD2(f(a.x), f(a.y)) }
    static func _zip(_ a: SIMD2, _ b: SIMD2, _ f: (Scalar, Scalar) -> Scalar) -> SIMD2 { return SIMD2(f(a.x, b.x), f(a.y, b.y)) }
    static func _zip(_ a: SIMD2, _ b: SIMD2, _ c: SIMD2, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD2 { return SIMD2(f(a.x, b.x, c.x), f(a.y, b.y, c.y)) }
    static func _tell(_ a: SIMD2, _ b: SIMD2, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(f(a.x, b.x) ? -1 : 0, f(a.y, b.y) ? -1 : 0)) }
    static func _choose(_ a: SIMD2, _ b: SIMD2, _ mask: SIMDMask<MaskStorage>) -> SIMD2 { return SIMD2(mask._storage.x < 0 ? b.x : a.x, mask._storage.y < 0 ? b.y : a.y) }
    static func _all(_ a: SIMD2, _ b: SIMD2, _ f: (Scalar, Scalar) -> Bool) -> Bool { return f(a.x, b.x) && f(a.y, b.y) }
    static func _one(_ a: Scalar) -> SIMD2 { return SIMD2(a, a) }
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar { return f(x, y) }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD2<Other>) { x = Scalar(other.x); y = Scalar(other.y) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD2<Other>) { x = Scalar(other.x); y = Scalar(other.y) }
}
extension SIMD2 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD2<Other>) { x = Scalar(truncatingIfNeeded: other.x); y = Scalar(truncatingIfNeeded: other.y) }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD2<Other>) { x = Scalar(clamping: other.x); y = Scalar(clamping: other.y) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD2<Other>) { x = Scalar(other.x); y = Scalar(other.y) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD2<Other>, rounding rule: FloatingPointRoundingRule) { x = Scalar(other.x.rounded(rule)); y = Scalar(other.y.rounded(rule)) }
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
    static func _map(_ a: SIMD3, _ f: (Scalar) -> Scalar) -> SIMD3 { return SIMD3(f(a.x), f(a.y), f(a.z)) }
    static func _zip(_ a: SIMD3, _ b: SIMD3, _ f: (Scalar, Scalar) -> Scalar) -> SIMD3 { return SIMD3(f(a.x, b.x), f(a.y, b.y), f(a.z, b.z)) }
    static func _zip(_ a: SIMD3, _ b: SIMD3, _ c: SIMD3, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD3 { return SIMD3(f(a.x, b.x, c.x), f(a.y, b.y, c.y), f(a.z, b.z, c.z)) }
    static func _tell(_ a: SIMD3, _ b: SIMD3, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(f(a.x, b.x) ? -1 : 0, f(a.y, b.y) ? -1 : 0, f(a.z, b.z) ? -1 : 0)) }
    static func _choose(_ a: SIMD3, _ b: SIMD3, _ mask: SIMDMask<MaskStorage>) -> SIMD3 { return SIMD3(mask._storage.x < 0 ? b.x : a.x, mask._storage.y < 0 ? b.y : a.y, mask._storage.z < 0 ? b.z : a.z) }
    static func _all(_ a: SIMD3, _ b: SIMD3, _ f: (Scalar, Scalar) -> Bool) -> Bool { return f(a.x, b.x) && f(a.y, b.y) && f(a.z, b.z) }
    static func _one(_ a: Scalar) -> SIMD3 { return SIMD3(a, a, a) }
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar { return f(f(x, y), z) }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD3<Other>) { x = Scalar(other.x); y = Scalar(other.y); z = Scalar(other.z) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD3<Other>) { x = Scalar(other.x); y = Scalar(other.y); z = Scalar(other.z) }
}
extension SIMD3 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD3<Other>) { x = Scalar(truncatingIfNeeded: other.x); y = Scalar(truncatingIfNeeded: other.y); z = Scalar(truncatingIfNeeded: other.z) }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD3<Other>) { x = Scalar(clamping: other.x); y = Scalar(clamping: other.y); z = Scalar(clamping: other.z) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD3<Other>) { x = Scalar(other.x); y = Scalar(other.y); z = Scalar(other.z) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD3<Other>, rounding rule: FloatingPointRoundingRule) { x = Scalar(other.x.rounded(rule)); y = Scalar(other.y.rounded(rule)); z = Scalar(other.z.rounded(rule)) }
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
    static func _map(_ a: SIMD4, _ f: (Scalar) -> Scalar) -> SIMD4 { return SIMD4(f(a.x), f(a.y), f(a.z), f(a.w)) }
    static func _zip(_ a: SIMD4, _ b: SIMD4, _ f: (Scalar, Scalar) -> Scalar) -> SIMD4 { return SIMD4(f(a.x, b.x), f(a.y, b.y), f(a.z, b.z), f(a.w, b.w)) }
    static func _zip(_ a: SIMD4, _ b: SIMD4, _ c: SIMD4, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD4 { return SIMD4(f(a.x, b.x, c.x), f(a.y, b.y, c.y), f(a.z, b.z, c.z), f(a.w, b.w, c.w)) }
    static func _tell(_ a: SIMD4, _ b: SIMD4, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(f(a.x, b.x) ? -1 : 0, f(a.y, b.y) ? -1 : 0, f(a.z, b.z) ? -1 : 0, f(a.w, b.w) ? -1 : 0)) }
    static func _choose(_ a: SIMD4, _ b: SIMD4, _ mask: SIMDMask<MaskStorage>) -> SIMD4 { return SIMD4(mask._storage.x < 0 ? b.x : a.x, mask._storage.y < 0 ? b.y : a.y, mask._storage.z < 0 ? b.z : a.z, mask._storage.w < 0 ? b.w : a.w) }
    static func _all(_ a: SIMD4, _ b: SIMD4, _ f: (Scalar, Scalar) -> Bool) -> Bool { return f(a.x, b.x) && f(a.y, b.y) && f(a.z, b.z) && f(a.w, b.w) }
    static func _one(_ a: Scalar) -> SIMD4 { return SIMD4(a, a, a, a) }
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar { return f(f(f(x, y), z), w) }
    init(lowHalf: SIMD2<Scalar>, highHalf: SIMD2<Scalar>) { x = lowHalf.x; y = lowHalf.y; z = highHalf.x; w = highHalf.y }
    var lowHalf: SIMD2<Scalar> { get { return SIMD2(x, y) } set { x = newValue.x; y = newValue.y } }
    var highHalf: SIMD2<Scalar> { get { return SIMD2(z, w) } set { z = newValue.x; w = newValue.y } }
    var evenHalf: SIMD2<Scalar> { get { return SIMD2(x, z) } set { x = newValue.x; z = newValue.y } }
    var oddHalf: SIMD2<Scalar> { get { return SIMD2(y, w) } set { y = newValue.x; w = newValue.y } }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD4<Other>) { x = Scalar(other.x); y = Scalar(other.y); z = Scalar(other.z); w = Scalar(other.w) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD4<Other>) { x = Scalar(other.x); y = Scalar(other.y); z = Scalar(other.z); w = Scalar(other.w) }
}
extension SIMD4 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD4<Other>) { x = Scalar(truncatingIfNeeded: other.x); y = Scalar(truncatingIfNeeded: other.y); z = Scalar(truncatingIfNeeded: other.z); w = Scalar(truncatingIfNeeded: other.w) }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD4<Other>) { x = Scalar(clamping: other.x); y = Scalar(clamping: other.y); z = Scalar(clamping: other.z); w = Scalar(clamping: other.w) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD4<Other>) { x = Scalar(other.x); y = Scalar(other.y); z = Scalar(other.z); w = Scalar(other.w) }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD4<Other>, rounding rule: FloatingPointRoundingRule) { x = Scalar(other.x.rounded(rule)); y = Scalar(other.y.rounded(rule)); z = Scalar(other.z.rounded(rule)); w = Scalar(other.w.rounded(rule)) }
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
    static func _map(_ a: SIMD8, _ f: (Scalar) -> Scalar) -> SIMD8 { return SIMD8(lowHalf: SIMD4<Scalar>._map(a.lowHalf, f), highHalf: SIMD4<Scalar>._map(a.highHalf, f)) }
    static func _zip(_ a: SIMD8, _ b: SIMD8, _ f: (Scalar, Scalar) -> Scalar) -> SIMD8 { return SIMD8(lowHalf: SIMD4<Scalar>._zip(a.lowHalf, b.lowHalf, f), highHalf: SIMD4<Scalar>._zip(a.highHalf, b.highHalf, f)) }
    static func _zip(_ a: SIMD8, _ b: SIMD8, _ c: SIMD8, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD8 { return SIMD8(lowHalf: SIMD4<Scalar>._zip(a.lowHalf, b.lowHalf, c.lowHalf, f), highHalf: SIMD4<Scalar>._zip(a.highHalf, b.highHalf, c.highHalf, f)) }
    static func _tell(_ a: SIMD8, _ b: SIMD8, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(lowHalf: SIMD4<Scalar>._tell(a.lowHalf, b.lowHalf, f)._storage, highHalf: SIMD4<Scalar>._tell(a.highHalf, b.highHalf, f)._storage)) }
    static func _choose(_ a: SIMD8, _ b: SIMD8, _ mask: SIMDMask<MaskStorage>) -> SIMD8 { return SIMD8(lowHalf: SIMD4<Scalar>._choose(a.lowHalf, b.lowHalf, SIMDMask(mask._storage.lowHalf)), highHalf: SIMD4<Scalar>._choose(a.highHalf, b.highHalf, SIMDMask(mask._storage.highHalf))) }
    static func _all(_ a: SIMD8, _ b: SIMD8, _ f: (Scalar, Scalar) -> Bool) -> Bool { return SIMD4<Scalar>._all(a.lowHalf, b.lowHalf, f) && SIMD4<Scalar>._all(a.highHalf, b.highHalf, f) }
    static func _one(_ a: Scalar) -> SIMD8 { let half = SIMD4<Scalar>._one(a); return SIMD8(lowHalf: half, highHalf: half) }
    init(lowHalf: SIMD4<Scalar>, highHalf: SIMD4<Scalar>) { self.lowHalf = lowHalf; self.highHalf = highHalf }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD8<Other>) { self.init(); for i in 0..<8 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD8<Other>) { self.init(); for i in 0..<8 { self[i] = Scalar(other[i]) } }
}
extension SIMD8 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD8<Other>) { self.init(); for i in 0..<8 { self[i] = Scalar(truncatingIfNeeded: other[i]) } }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD8<Other>) { self.init(); for i in 0..<8 { self[i] = Scalar(clamping: other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD8<Other>) { self.init(); for i in 0..<8 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD8<Other>, rounding rule: FloatingPointRoundingRule) { self.init(); for i in 0..<8 { self[i] = Scalar(other[i].rounded(rule)) } }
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
    static func _map(_ a: SIMD16, _ f: (Scalar) -> Scalar) -> SIMD16 { return SIMD16(lowHalf: SIMD8<Scalar>._map(a.lowHalf, f), highHalf: SIMD8<Scalar>._map(a.highHalf, f)) }
    static func _zip(_ a: SIMD16, _ b: SIMD16, _ f: (Scalar, Scalar) -> Scalar) -> SIMD16 { return SIMD16(lowHalf: SIMD8<Scalar>._zip(a.lowHalf, b.lowHalf, f), highHalf: SIMD8<Scalar>._zip(a.highHalf, b.highHalf, f)) }
    static func _zip(_ a: SIMD16, _ b: SIMD16, _ c: SIMD16, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD16 { return SIMD16(lowHalf: SIMD8<Scalar>._zip(a.lowHalf, b.lowHalf, c.lowHalf, f), highHalf: SIMD8<Scalar>._zip(a.highHalf, b.highHalf, c.highHalf, f)) }
    static func _tell(_ a: SIMD16, _ b: SIMD16, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(lowHalf: SIMD8<Scalar>._tell(a.lowHalf, b.lowHalf, f)._storage, highHalf: SIMD8<Scalar>._tell(a.highHalf, b.highHalf, f)._storage)) }
    static func _choose(_ a: SIMD16, _ b: SIMD16, _ mask: SIMDMask<MaskStorage>) -> SIMD16 { return SIMD16(lowHalf: SIMD8<Scalar>._choose(a.lowHalf, b.lowHalf, SIMDMask(mask._storage.lowHalf)), highHalf: SIMD8<Scalar>._choose(a.highHalf, b.highHalf, SIMDMask(mask._storage.highHalf))) }
    static func _all(_ a: SIMD16, _ b: SIMD16, _ f: (Scalar, Scalar) -> Bool) -> Bool { return SIMD8<Scalar>._all(a.lowHalf, b.lowHalf, f) && SIMD8<Scalar>._all(a.highHalf, b.highHalf, f) }
    static func _one(_ a: Scalar) -> SIMD16 { let half = SIMD8<Scalar>._one(a); return SIMD16(lowHalf: half, highHalf: half) }
    init(lowHalf: SIMD8<Scalar>, highHalf: SIMD8<Scalar>) { self.lowHalf = lowHalf; self.highHalf = highHalf }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD16<Other>) { self.init(); for i in 0..<16 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD16<Other>) { self.init(); for i in 0..<16 { self[i] = Scalar(other[i]) } }
}
extension SIMD16 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD16<Other>) { self.init(); for i in 0..<16 { self[i] = Scalar(truncatingIfNeeded: other[i]) } }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD16<Other>) { self.init(); for i in 0..<16 { self[i] = Scalar(clamping: other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD16<Other>) { self.init(); for i in 0..<16 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD16<Other>, rounding rule: FloatingPointRoundingRule) { self.init(); for i in 0..<16 { self[i] = Scalar(other[i].rounded(rule)) } }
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
    static func _map(_ a: SIMD32, _ f: (Scalar) -> Scalar) -> SIMD32 { return SIMD32(lowHalf: SIMD16<Scalar>._map(a.lowHalf, f), highHalf: SIMD16<Scalar>._map(a.highHalf, f)) }
    static func _zip(_ a: SIMD32, _ b: SIMD32, _ f: (Scalar, Scalar) -> Scalar) -> SIMD32 { return SIMD32(lowHalf: SIMD16<Scalar>._zip(a.lowHalf, b.lowHalf, f), highHalf: SIMD16<Scalar>._zip(a.highHalf, b.highHalf, f)) }
    static func _zip(_ a: SIMD32, _ b: SIMD32, _ c: SIMD32, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD32 { return SIMD32(lowHalf: SIMD16<Scalar>._zip(a.lowHalf, b.lowHalf, c.lowHalf, f), highHalf: SIMD16<Scalar>._zip(a.highHalf, b.highHalf, c.highHalf, f)) }
    static func _tell(_ a: SIMD32, _ b: SIMD32, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(lowHalf: SIMD16<Scalar>._tell(a.lowHalf, b.lowHalf, f)._storage, highHalf: SIMD16<Scalar>._tell(a.highHalf, b.highHalf, f)._storage)) }
    static func _choose(_ a: SIMD32, _ b: SIMD32, _ mask: SIMDMask<MaskStorage>) -> SIMD32 { return SIMD32(lowHalf: SIMD16<Scalar>._choose(a.lowHalf, b.lowHalf, SIMDMask(mask._storage.lowHalf)), highHalf: SIMD16<Scalar>._choose(a.highHalf, b.highHalf, SIMDMask(mask._storage.highHalf))) }
    static func _all(_ a: SIMD32, _ b: SIMD32, _ f: (Scalar, Scalar) -> Bool) -> Bool { return SIMD16<Scalar>._all(a.lowHalf, b.lowHalf, f) && SIMD16<Scalar>._all(a.highHalf, b.highHalf, f) }
    static func _one(_ a: Scalar) -> SIMD32 { let half = SIMD16<Scalar>._one(a); return SIMD32(lowHalf: half, highHalf: half) }
    init(lowHalf: SIMD16<Scalar>, highHalf: SIMD16<Scalar>) { self.lowHalf = lowHalf; self.highHalf = highHalf }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD32<Other>) { self.init(); for i in 0..<32 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD32<Other>) { self.init(); for i in 0..<32 { self[i] = Scalar(other[i]) } }
}
extension SIMD32 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD32<Other>) { self.init(); for i in 0..<32 { self[i] = Scalar(truncatingIfNeeded: other[i]) } }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD32<Other>) { self.init(); for i in 0..<32 { self[i] = Scalar(clamping: other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD32<Other>) { self.init(); for i in 0..<32 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD32<Other>, rounding rule: FloatingPointRoundingRule) { self.init(); for i in 0..<32 { self[i] = Scalar(other[i].rounded(rule)) } }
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
    static func _map(_ a: SIMD64, _ f: (Scalar) -> Scalar) -> SIMD64 { return SIMD64(lowHalf: SIMD32<Scalar>._map(a.lowHalf, f), highHalf: SIMD32<Scalar>._map(a.highHalf, f)) }
    static func _zip(_ a: SIMD64, _ b: SIMD64, _ f: (Scalar, Scalar) -> Scalar) -> SIMD64 { return SIMD64(lowHalf: SIMD32<Scalar>._zip(a.lowHalf, b.lowHalf, f), highHalf: SIMD32<Scalar>._zip(a.highHalf, b.highHalf, f)) }
    static func _zip(_ a: SIMD64, _ b: SIMD64, _ c: SIMD64, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> SIMD64 { return SIMD64(lowHalf: SIMD32<Scalar>._zip(a.lowHalf, b.lowHalf, c.lowHalf, f), highHalf: SIMD32<Scalar>._zip(a.highHalf, b.highHalf, c.highHalf, f)) }
    static func _tell(_ a: SIMD64, _ b: SIMD64, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { return SIMDMask(MaskStorage(lowHalf: SIMD32<Scalar>._tell(a.lowHalf, b.lowHalf, f)._storage, highHalf: SIMD32<Scalar>._tell(a.highHalf, b.highHalf, f)._storage)) }
    static func _choose(_ a: SIMD64, _ b: SIMD64, _ mask: SIMDMask<MaskStorage>) -> SIMD64 { return SIMD64(lowHalf: SIMD32<Scalar>._choose(a.lowHalf, b.lowHalf, SIMDMask(mask._storage.lowHalf)), highHalf: SIMD32<Scalar>._choose(a.highHalf, b.highHalf, SIMDMask(mask._storage.highHalf))) }
    static func _all(_ a: SIMD64, _ b: SIMD64, _ f: (Scalar, Scalar) -> Bool) -> Bool { return SIMD32<Scalar>._all(a.lowHalf, b.lowHalf, f) && SIMD32<Scalar>._all(a.highHalf, b.highHalf, f) }
    static func _one(_ a: Scalar) -> SIMD64 { let half = SIMD32<Scalar>._one(a); return SIMD64(lowHalf: half, highHalf: half) }
    init(lowHalf: SIMD32<Scalar>, highHalf: SIMD32<Scalar>) { self.lowHalf = lowHalf; self.highHalf = highHalf }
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
    init<Other: BinaryInteger & SIMDScalar>(_ other: SIMD64<Other>) { self.init(); for i in 0..<64 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD64<Other>) { self.init(); for i in 0..<64 { self[i] = Scalar(other[i]) } }
}
extension SIMD64 where Scalar: FixedWidthInteger {
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: SIMD64<Other>) { self.init(); for i in 0..<64 { self[i] = Scalar(truncatingIfNeeded: other[i]) } }
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: SIMD64<Other>) { self.init(); for i in 0..<64 { self[i] = Scalar(clamping: other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD64<Other>) { self.init(); for i in 0..<64 { self[i] = Scalar(other[i]) } }
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: SIMD64<Other>, rounding rule: FloatingPointRoundingRule) { self.init(); for i in 0..<64 { self[i] = Scalar(other[i].rounded(rule)) } }
}
