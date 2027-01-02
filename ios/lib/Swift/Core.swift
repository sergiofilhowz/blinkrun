// What everything rests on: precedence, the protocols of values, and what the compiler does itself (`@_native`).

precedencegroup AssignmentPrecedence { assignment: true associativity: right }
precedencegroup FunctionArrowPrecedence { associativity: right higherThan: AssignmentPrecedence }
precedencegroup TernaryPrecedence { associativity: right higherThan: FunctionArrowPrecedence }
precedencegroup DefaultPrecedence { higherThan: TernaryPrecedence }
precedencegroup LogicalDisjunctionPrecedence { associativity: left higherThan: TernaryPrecedence }
precedencegroup LogicalConjunctionPrecedence { associativity: left higherThan: LogicalDisjunctionPrecedence }
precedencegroup ComparisonPrecedence { higherThan: LogicalConjunctionPrecedence }
precedencegroup NilCoalescingPrecedence { associativity: right higherThan: ComparisonPrecedence }
precedencegroup CastingPrecedence { higherThan: NilCoalescingPrecedence }
precedencegroup RangeFormationPrecedence { higherThan: CastingPrecedence }
precedencegroup AdditionPrecedence { associativity: left higherThan: RangeFormationPrecedence }
precedencegroup MultiplicationPrecedence { associativity: left higherThan: AdditionPrecedence }
precedencegroup BitwiseShiftPrecedence { higherThan: MultiplicationPrecedence }

postfix operator ...
prefix operator .!
prefix operator ...
prefix operator ..<
prefix operator !
prefix operator ~
prefix operator +
prefix operator -
infix operator << : BitwiseShiftPrecedence
infix operator >> : BitwiseShiftPrecedence
infix operator &<< : BitwiseShiftPrecedence
infix operator &>> : BitwiseShiftPrecedence
infix operator * : MultiplicationPrecedence
infix operator / : MultiplicationPrecedence
infix operator % : MultiplicationPrecedence
infix operator &* : MultiplicationPrecedence
infix operator & : MultiplicationPrecedence
infix operator + : AdditionPrecedence
infix operator - : AdditionPrecedence
infix operator &+ : AdditionPrecedence
infix operator &- : AdditionPrecedence
infix operator | : AdditionPrecedence
infix operator ^ : AdditionPrecedence
infix operator ... : RangeFormationPrecedence
infix operator ..< : RangeFormationPrecedence
infix operator ?? : NilCoalescingPrecedence
infix operator < : ComparisonPrecedence
infix operator <= : ComparisonPrecedence
infix operator > : ComparisonPrecedence
infix operator >= : ComparisonPrecedence
infix operator == : ComparisonPrecedence
infix operator != : ComparisonPrecedence
infix operator === : ComparisonPrecedence
infix operator !== : ComparisonPrecedence
infix operator ~= : ComparisonPrecedence
infix operator .< : ComparisonPrecedence
infix operator .<= : ComparisonPrecedence
infix operator .> : ComparisonPrecedence
infix operator .>= : ComparisonPrecedence
infix operator .== : ComparisonPrecedence
infix operator .!= : ComparisonPrecedence
infix operator .& : LogicalConjunctionPrecedence
infix operator .^ : LogicalDisjunctionPrecedence
infix operator .| : LogicalDisjunctionPrecedence
infix operator && : LogicalConjunctionPrecedence
infix operator || : LogicalDisjunctionPrecedence
infix operator *= : AssignmentPrecedence
infix operator &*= : AssignmentPrecedence
infix operator /= : AssignmentPrecedence
infix operator %= : AssignmentPrecedence
infix operator += : AssignmentPrecedence
infix operator &+= : AssignmentPrecedence
infix operator -= : AssignmentPrecedence
infix operator &-= : AssignmentPrecedence
infix operator <<= : AssignmentPrecedence
infix operator &<<= : AssignmentPrecedence
infix operator >>= : AssignmentPrecedence
infix operator &>>= : AssignmentPrecedence
infix operator &= : AssignmentPrecedence
infix operator ^= : AssignmentPrecedence
infix operator |= : AssignmentPrecedence
infix operator .&= : AssignmentPrecedence
infix operator .^= : AssignmentPrecedence
infix operator .|= : AssignmentPrecedence

typealias Void = ()
typealias AnyClass = AnyObject.Type
typealias IntegerLiteralType = Int
typealias FloatLiteralType = Double
typealias BooleanLiteralType = Bool
typealias StringLiteralType = String
typealias CChar = Int8
typealias CSignedChar = Int8
typealias CUnsignedChar = UInt8
typealias CShort = Int16
typealias CUnsignedShort = UInt16
typealias CInt = Int32
typealias CUnsignedInt = UInt32
typealias CLong = Int
typealias CUnsignedLong = UInt
typealias CLongLong = Int64
typealias CUnsignedLongLong = UInt64
typealias CFloat = Float
typealias Float32 = Float
typealias Float64 = Double
/// Of eight bytes, as on every machine of Apple that is an arm64.
typealias CLongDouble = Double
typealias CDouble = Double
typealias CBool = Bool
typealias CodeUnit = UInt8

// ---- protocols that say something of a type and ask for nothing ----

protocol AnyObject {}
protocol Sendable {}
protocol SendableMetatype {}
protocol Copyable {}
protocol Escapable {}
protocol BitwiseCopyable {}
typealias ConcurrentValue = Sendable

// ---- what the compiler does itself ----

@_native("size") func _size<T>(_ type: T.Type) -> Int
@_native("stride") func _stride<T>(_ type: T.Type) -> Int
@_native("align") func _align<T>(_ type: T.Type) -> Int
// Whether a copy of it is its bytes, and its end asks for nothing
@_native("plain") func _isPlain<T>(_ type: T.Type) -> Bool
// Whether two are equal where their bytes are: integers, `Bool`
@_native("bitwise") func _isBits<T>(_ type: T.Type) -> Bool
// Whether one is a type and the other a pointer
@_native("reads_types") func _readsTypes<T, U>(_ from: T.Type, _ to: U.Type) -> Bool
@_native("sole") func _isSole<T>(_ type: T.Type) -> Bool
@_native("address") func _place<T>(_ value: T) -> Int
// A copy of what is at an address
@_native("load") func _load<T>(_ at: Int) -> T
// What is there, which isn't there after
@_native("take") func _take<T>(_ at: Int) -> T
// Puts a value where there is none
@_native("store") func _store<T>(_ at: Int, _ value: T)
// Puts a value in place of another
@_native("assign") func _assign<T>(_ at: Int, _ value: T)
@_native("destroy") func _destroy<T>(_ at: Int, _ type: T.Type)
@_native("copy") func _copyBytes(_ to: Int, _ from: Int, _ count: Int)
@_native("fill") func _fillBytes(_ to: Int, _ byte: UInt8, _ count: Int)
@_native("compare") func _compareBytes(_ a: Int, _ b: Int, _ count: Int) -> Int
@_native("alloc") func _alloc(_ bytes: Int) -> Int
@_native("free") func _free(_ at: Int)
// An object with room after its fields; the fields are for the caller to set
@_native("object") func _object<C: AnyObject>(_ type: C.Type, _ bytes: Int) -> C
// The same of a class that is only known while the program runs
@_native("object_of") func _objectOf(_ type: AnyClass, _ bytes: Int) -> AnyObject
@_native("room_of") func _roomOf(_ object: AnyObject) -> Int
@_native("tail") func _tail<C: AnyObject>(_ object: C) -> Int
@_native("room") func _room<C: AnyObject>(_ object: C) -> Int
// The one empty buffer that all empty arrays share
@_native("empty") func _emptyObject<C: AnyObject>(_ type: C.Type) -> C
@_native("unique") func _isUnique<C: AnyObject>(_ object: inout C) -> Bool
@_native("retain") func _retain<C: AnyObject>(_ object: C)
@_native("release") func _release<C: AnyObject>(_ object: C)
@_native("bits") func _bits<T, U>(_ value: T, _ type: U.Type) -> U
@_native("tag") func _tag<T>(_ value: T) -> Int
/// 1, or which case it is: those that hold something come first.
@_native("error_code") func _errorCode<T>(_ value: T) -> Int
// A number for each type
@_native("identity") func _identity(_ type: Any.Type) -> Int
@_native("name") func _typeName(_ type: Any.Type, _ qualified: Bool) -> String
@_native("address") func _address<T>(_ place: inout T) -> Int
@_native("type_of") func _typeOf(_ value: Any) -> Any.Type
@_native("trap") func _trap(_ message: String) -> Never
// The conformance of what is in it, looked for when it runs
@_native("as_hashable") func _asHashable(_ value: Any) -> AnyHashable?

// The same value under the other name of its type, which a generic function can't know to be the same
func _identityCast<T, U>(_ value: T, to type: U.Type) -> U {
    precondition(T.self == type, "_identityCast to wrong type")
    return _bits(value, U.self)
}
@inline(__always) func unsafeBitCast<T, U>(_ value: T, to type: U.Type) -> U {
    if _readsTypes(T.self, U.self) { return _typeCast(value, U.self) }
    if MemoryLayout<T>.size == MemoryLayout<U>.size { return _bits(value, U.self) }
    return _blockCast(value, U.self)
}
/// For Apple a block is an object of one word, and here every function is two: this is the object that a block becomes, and is again a block of.
final class _BlockObject {
    let function: Any
    init(_ function: Any) { self.function = function }
}
/// A block as the pointer that goes to C and comes back, `unsafeBitCast(box, to: UnsafeMutableRawPointer.self)`: to a place that has both
/// words. Who made it keeps the block, as for Apple; the places stay, one for each function and what it holds.
private enum _BlockPlaces {
    struct Words: Hashable { let code: Int, holds: Int }
    nonisolated(unsafe) static var all: [Words: UnsafeMutablePointer<Words>] = [:]
    static func at(_ w: Words) -> UnsafeMutablePointer<Words> {
        if let known = all[w] { return known }
        let made = UnsafeMutablePointer<Words>.allocate(capacity: 1)
        made.initialize(to: w)
        all[w] = made
        return made
    }
}
func _blockCast<T, U>(_ value: T, _ type: U.Type) -> U {
    func isObject(_ t: Any.Type) -> Bool { t == AnyObject.self || t == AnyObject?.self }
    if MemoryLayout<T>.size == 16, MemoryLayout<U>.size == 8 {
        return isObject(U.self) ? _bits(_BlockObject(value), U.self) : _bits(_BlockPlaces.at(_bits(value, _BlockPlaces.Words.self)), U.self)
    }
    if MemoryLayout<T>.size == 8, MemoryLayout<U>.size == 16 {
        if !isObject(T.self) { return _bits(_bits(value, UnsafeMutablePointer<_BlockPlaces.Words>.self).pointee, U.self) }
        if let block = _bits(value, AnyObject.self) as? _BlockObject, let function = block.function as? U { return function }
    }
    _trap("Fatal error: Can't unsafeBitCast between types of different sizes")
}
@inline(__always) func unsafeDowncast<T: AnyObject>(_ value: AnyObject, to type: T.Type) -> T { return _bits(value, T.self) }
@inline(__always) func _unsafeUncheckedDowncast<T: AnyObject>(_ value: AnyObject, to type: T.Type) -> T { return _bits(value, T.self) }

func fatalError(_ message: @autoclosure () -> String = String(), file: StaticString = #file, line: UInt = #line) -> Never {
    _trap("Fatal error: " + message())
}
func preconditionFailure(_ message: @autoclosure () -> String = String(), file: StaticString = #file, line: UInt = #line) -> Never {
    _trap("Fatal error: " + message())
}
func precondition(_ condition: @autoclosure () -> Bool, _ message: @autoclosure () -> String = String(), file: StaticString = #file, line: UInt = #line) {
    if !condition() { _trap("Precondition failed: " + message()) }
}
func assert(_ condition: @autoclosure () -> Bool, _ message: @autoclosure () -> String = String(), file: StaticString = #file, line: UInt = #line) {
    if !condition() { _trap("Assertion failed: " + message()) }
}
func assertionFailure(_ message: @autoclosure () -> String = String(), file: StaticString = #file, line: UInt = #line) {
    _trap("Fatal error: " + message())
}

@frozen enum Never {}
extension Never: Error, Equatable, Comparable, Hashable, Identifiable, Codable {
    typealias ID = Never
    var id: Never { return self }
    static func == (a: Never, b: Never) -> Bool { return true }
    static func < (a: Never, b: Never) -> Bool { return false }
    func hash(into hasher: inout Hasher) {}
    init(from decoder: any Decoder) throws { throw DecodingError.typeMismatch(Never.self, DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Unable to decode an instance of Never.")) }
    func encode(to encoder: any Encoder) throws {}
}

// ---- comparing ----

protocol Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool
}
extension Equatable {
    static func != (lhs: Self, rhs: Self) -> Bool { return !(lhs == rhs) }
}

protocol Comparable: Equatable {
    static func < (lhs: Self, rhs: Self) -> Bool
    static func <= (lhs: Self, rhs: Self) -> Bool
    static func >= (lhs: Self, rhs: Self) -> Bool
    static func > (lhs: Self, rhs: Self) -> Bool
}
extension Comparable {
    static func > (lhs: Self, rhs: Self) -> Bool { return rhs < lhs }
    static func <= (lhs: Self, rhs: Self) -> Bool { return !(rhs < lhs) }
    static func >= (lhs: Self, rhs: Self) -> Bool { return !(lhs < rhs) }
}

protocol Hashable: Equatable {
    var hashValue: Int { get }
    func hash(into hasher: inout Hasher)
    func _rawHashValue(seed: Int) -> Int
}
extension Hashable {
    var hashValue: Int { return _rawHashValue(seed: 0) }
    func _rawHashValue(seed: Int) -> Int {
        var hasher = Hasher()
        hasher.combine(self)
        return hasher.finalize()
    }
}

protocol Identifiable<ID> {
    associatedtype ID: Hashable
    var id: ID { get }
}
extension Identifiable where Self: AnyObject {
    var id: ObjectIdentifier { return ObjectIdentifier(self) }
}

struct Hasher {
    var _a: UInt64 = 0x9E3779B97F4A7C15
    init() {}
    @inline(__always) mutating func _feed(_ x: UInt64) {
        var h = (_a ^ x) &* 0xFF51AFD7ED558CCD
        h ^= h &>> 32
        _a = h &+ 0x2545F4914F6CDD1D
    }
    @inline(__always) mutating func combine<H: Hashable>(_ value: H) { value.hash(into: &self) }
    mutating func combine(bytes: UnsafeRawBufferPointer) {
        _feed(_hashBytes(bytes._from, bytes.count))
    }
    func finalize() -> Int {
        var h = _a
        h ^= h &>> 29
        h = h &* 0xBF58476D1CE4E5B9
        h ^= h &>> 32
        return Int(truncatingIfNeeded: h)
    }
}
@_native("rt.hash_bytes") func _hashBytes(_ at: Int, _ count: Int) -> UInt64

func == (lhs: Any.Type?, rhs: Any.Type?) -> Bool {
    guard let a = lhs else { return rhs == nil }
    guard let b = rhs else { return false }
    return _identity(a) == _identity(b)
}
func != (lhs: Any.Type?, rhs: Any.Type?) -> Bool { return !(lhs == rhs) }

func === (lhs: AnyObject?, rhs: AnyObject?) -> Bool {
    return _bits(lhs, Int.self) == _bits(rhs, Int.self)
}
func !== (lhs: AnyObject?, rhs: AnyObject?) -> Bool { return !(lhs === rhs) }

func ~= <T: Equatable>(a: T, b: T) -> Bool { return a == b }
func ~= (a: Substring, b: String) -> Bool { return a == b }
func ~= (a: String, b: Substring) -> Bool { return a == b }

func min<T: Comparable>(_ x: T, _ y: T) -> T { return y < x ? y : x }
func max<T: Comparable>(_ x: T, _ y: T) -> T { return y >= x ? y : x }
func min<T: Comparable>(_ x: T, _ y: T, _ z: T, _ rest: T...) -> T {
    var least = min(min(x, y), z)
    for one in rest where one < least { least = one }
    return least
}
func max<T: Comparable>(_ x: T, _ y: T, _ z: T, _ rest: T...) -> T {
    var most = max(max(x, y), z)
    for one in rest where one >= most { most = one }
    return most
}

func swap<T>(_ a: inout T, _ b: inout T) {
    let kept = a
    a = b
    b = kept
}
func exchange<T>(_ item: inout T, with new: consuming T) -> T {
    let old = item
    item = new
    return old
}

// ---- tuples ----

func == (lhs: (), rhs: ()) -> Bool { return true }
func != (lhs: (), rhs: ()) -> Bool { return false }
func == <A: Equatable, B: Equatable>(lhs: (A, B), rhs: (A, B)) -> Bool { return lhs.0 == rhs.0 && lhs.1 == rhs.1 }
func != <A: Equatable, B: Equatable>(lhs: (A, B), rhs: (A, B)) -> Bool { return !(lhs == rhs) }
func < <A: Comparable, B: Comparable>(lhs: (A, B), rhs: (A, B)) -> Bool { return lhs.0 != rhs.0 ? lhs.0 < rhs.0 : lhs.1 < rhs.1 }
func > <A: Comparable, B: Comparable>(lhs: (A, B), rhs: (A, B)) -> Bool { return rhs < lhs }
func <= <A: Comparable, B: Comparable>(lhs: (A, B), rhs: (A, B)) -> Bool { return !(rhs < lhs) }
func >= <A: Comparable, B: Comparable>(lhs: (A, B), rhs: (A, B)) -> Bool { return !(lhs < rhs) }
func == <A: Equatable, B: Equatable, C: Equatable>(lhs: (A, B, C), rhs: (A, B, C)) -> Bool {
    return lhs.0 == rhs.0 && lhs.1 == rhs.1 && lhs.2 == rhs.2
}
func != <A: Equatable, B: Equatable, C: Equatable>(lhs: (A, B, C), rhs: (A, B, C)) -> Bool { return !(lhs == rhs) }
func < <A: Comparable, B: Comparable, C: Comparable>(lhs: (A, B, C), rhs: (A, B, C)) -> Bool {
    if lhs.0 != rhs.0 { return lhs.0 < rhs.0 }
    if lhs.1 != rhs.1 { return lhs.1 < rhs.1 }
    return lhs.2 < rhs.2
}
func > <A: Comparable, B: Comparable, C: Comparable>(lhs: (A, B, C), rhs: (A, B, C)) -> Bool { return rhs < lhs }
func <= <A: Comparable, B: Comparable, C: Comparable>(lhs: (A, B, C), rhs: (A, B, C)) -> Bool { return !(rhs < lhs) }
func >= <A: Comparable, B: Comparable, C: Comparable>(lhs: (A, B, C), rhs: (A, B, C)) -> Bool { return !(lhs < rhs) }
func == <A: Equatable, B: Equatable, C: Equatable, D: Equatable>(lhs: (A, B, C, D), rhs: (A, B, C, D)) -> Bool {
    return lhs.0 == rhs.0 && lhs.1 == rhs.1 && lhs.2 == rhs.2 && lhs.3 == rhs.3
}
func != <A: Equatable, B: Equatable, C: Equatable, D: Equatable>(lhs: (A, B, C, D), rhs: (A, B, C, D)) -> Bool { return !(lhs == rhs) }
func < <A: Comparable, B: Comparable, C: Comparable, D: Comparable>(lhs: (A, B, C, D), rhs: (A, B, C, D)) -> Bool {
    if lhs.0 != rhs.0 { return lhs.0 < rhs.0 }
    if lhs.1 != rhs.1 { return lhs.1 < rhs.1 }
    if lhs.2 != rhs.2 { return lhs.2 < rhs.2 }
    return lhs.3 < rhs.3
}
func == <A: Equatable, B: Equatable, C: Equatable, D: Equatable, E: Equatable>(lhs: (A, B, C, D, E), rhs: (A, B, C, D, E)) -> Bool {
    return lhs.0 == rhs.0 && lhs.1 == rhs.1 && lhs.2 == rhs.2 && lhs.3 == rhs.3 && lhs.4 == rhs.4
}
func != <A: Equatable, B: Equatable, C: Equatable, D: Equatable, E: Equatable>(lhs: (A, B, C, D, E), rhs: (A, B, C, D, E)) -> Bool { return !(lhs == rhs) }
func == <A: Equatable, B: Equatable, C: Equatable, D: Equatable, E: Equatable, F: Equatable>(lhs: (A, B, C, D, E, F), rhs: (A, B, C, D, E, F)) -> Bool {
    return lhs.0 == rhs.0 && lhs.1 == rhs.1 && lhs.2 == rhs.2 && lhs.3 == rhs.3 && lhs.4 == rhs.4 && lhs.5 == rhs.5
}
func != <A: Equatable, B: Equatable, C: Equatable, D: Equatable, E: Equatable, F: Equatable>(lhs: (A, B, C, D, E, F), rhs: (A, B, C, D, E, F)) -> Bool { return !(lhs == rhs) }

// ---- literals ----

protocol _ExpressibleByBuiltinIntegerLiteral {}
protocol ExpressibleByIntegerLiteral {
    associatedtype IntegerLiteralType: _ExpressibleByBuiltinIntegerLiteral = Int
    init(integerLiteral value: IntegerLiteralType)
}
protocol ExpressibleByFloatLiteral {
    associatedtype FloatLiteralType = Double
    init(floatLiteral value: FloatLiteralType)
}
protocol ExpressibleByBooleanLiteral {
    associatedtype BooleanLiteralType = Bool
    init(booleanLiteral value: BooleanLiteralType)
}
protocol ExpressibleByNilLiteral {
    init(nilLiteral: ())
}
protocol ExpressibleByUnicodeScalarLiteral {
    associatedtype UnicodeScalarLiteralType = String
    init(unicodeScalarLiteral value: UnicodeScalarLiteralType)
}
protocol ExpressibleByExtendedGraphemeClusterLiteral: ExpressibleByUnicodeScalarLiteral {
    associatedtype ExtendedGraphemeClusterLiteralType = String
    init(extendedGraphemeClusterLiteral value: ExtendedGraphemeClusterLiteralType)
}
protocol ExpressibleByStringLiteral: ExpressibleByExtendedGraphemeClusterLiteral {
    associatedtype StringLiteralType = String
    init(stringLiteral value: StringLiteralType)
}
extension ExpressibleByExtendedGraphemeClusterLiteral where ExtendedGraphemeClusterLiteralType == UnicodeScalarLiteralType {
    init(unicodeScalarLiteral value: ExtendedGraphemeClusterLiteralType) { self.init(extendedGraphemeClusterLiteral: value) }
}
extension ExpressibleByStringLiteral where StringLiteralType == ExtendedGraphemeClusterLiteralType {
    init(extendedGraphemeClusterLiteral value: StringLiteralType) { self.init(stringLiteral: value) }
}
protocol ExpressibleByArrayLiteral {
    associatedtype ArrayLiteralElement
    init(arrayLiteral elements: ArrayLiteralElement...)
}
protocol ExpressibleByDictionaryLiteral {
    associatedtype Key
    associatedtype Value
    init(dictionaryLiteral elements: (Key, Value)...)
}
protocol ExpressibleByStringInterpolation: ExpressibleByStringLiteral {
    associatedtype StringInterpolation: StringInterpolationProtocol = DefaultStringInterpolation where StringInterpolation.StringLiteralType == StringLiteralType
    init(stringInterpolation: StringInterpolation)
}
extension ExpressibleByStringInterpolation where StringInterpolation == DefaultStringInterpolation, StringLiteralType == String {
    init(stringInterpolation: DefaultStringInterpolation) { self.init(stringLiteral: stringInterpolation._text) }
}
protocol StringInterpolationProtocol {
    associatedtype StringLiteralType = String
    init(literalCapacity: Int, interpolationCount: Int)
    mutating func appendLiteral(_ literal: StringLiteralType)
}

// ---- values of a few cases ----

protocol RawRepresentable<RawValue> {
    associatedtype RawValue
    init?(rawValue: RawValue)
    var rawValue: RawValue { get }
}
func == <T: RawRepresentable>(lhs: T, rhs: T) -> Bool where T.RawValue: Equatable { return lhs.rawValue == rhs.rawValue }
func != <T: RawRepresentable>(lhs: T, rhs: T) -> Bool where T.RawValue: Equatable { return !(lhs.rawValue == rhs.rawValue) }
extension RawRepresentable where RawValue: Hashable, Self: Hashable {
    var hashValue: Int { return rawValue.hashValue }
    func hash(into hasher: inout Hasher) { hasher.combine(rawValue) }
}

protocol CaseIterable {
    associatedtype AllCases: Collection = [Self] where AllCases.Element == Self
    static var allCases: AllCases { get }
}

protocol Error: Sendable {
    var _domain: String { get }
    var _code: Int { get }
}
extension Error {
    var _domain: String { return _typeName(_typeOf(self), true) }
    var _code: Int { return _errorCode(self) }
}
extension Error where Self: RawRepresentable, Self.RawValue: FixedWidthInteger {
    var _code: Int { return Int(truncatingIfNeeded: rawValue) }
}

@frozen enum Result<Success, Failure: Error> {
    case success(Success)
    case failure(Failure)
    init(catching body: () throws(Failure) -> Success) {
        do { self = .success(try body()) } catch { self = .failure(error) }
    }
    func map<NewSuccess>(_ transform: (Success) -> NewSuccess) -> Result<NewSuccess, Failure> {
        switch self {
        case .success(let value): return .success(transform(value))
        case .failure(let error): return .failure(error)
        }
    }
    func mapError<NewFailure>(_ transform: (Failure) -> NewFailure) -> Result<Success, NewFailure> {
        switch self {
        case .success(let value): return .success(value)
        case .failure(let error): return .failure(transform(error))
        }
    }
    func flatMap<NewSuccess>(_ transform: (Success) -> Result<NewSuccess, Failure>) -> Result<NewSuccess, Failure> {
        switch self {
        case .success(let value): return transform(value)
        case .failure(let error): return .failure(error)
        }
    }
    func flatMapError<NewFailure>(_ transform: (Failure) -> Result<Success, NewFailure>) -> Result<Success, NewFailure> {
        switch self {
        case .success(let value): return .success(value)
        case .failure(let error): return transform(error)
        }
    }
    func get() throws(Failure) -> Success {
        switch self {
        case .success(let value): return value
        case .failure(let error): throw error
        }
    }
}
extension Result: Equatable where Success: Equatable, Failure: Equatable {}
extension Result: Hashable where Success: Hashable, Failure: Hashable {}

// ---- types as values ----

@frozen struct ObjectIdentifier: Hashable, Comparable {
    let _value: Int
    init(_ object: AnyObject) { _value = _bits(object, Int.self) }
    init(_ type: Any.Type) { _value = _identity(type) }
    static func < (a: ObjectIdentifier, b: ObjectIdentifier) -> Bool { return a._value < b._value }
}
extension ObjectIdentifier: CustomDebugStringConvertible {
    var debugDescription: String { return "ObjectIdentifier(0x" + _paddedHex(UInt64(UInt(bitPattern: _value)), 16) + ")" }
}
extension Int {
    init(bitPattern id: ObjectIdentifier) { self = id._value }
}
extension UInt {
    init(bitPattern id: ObjectIdentifier) { self = UInt(bitPattern: id._value) }
}

func _isPOD<T>(_ type: T.Type) -> Bool { return _isPlain(type) }
enum MemoryLayout<T> {
    static var size: Int { return _size(T.self) }
    static var stride: Int { return _stride(T.self) }
    static var alignment: Int { return _align(T.self) }
    static func size(ofValue value: T) -> Int { return _size(T.self) }
    static func stride(ofValue value: T) -> Int { return _stride(T.self) }
    static func alignment(ofValue value: T) -> Int { return _align(T.self) }
    static func offset(of key: PartialKeyPath<T>) -> Int? { return key._place }
}

// The value as what it is of, where the two are one type: asked by code that is written once for any
func _specialize<T, U>(_ x: T, for: U.Type) -> U? { return T.self == U.self ? unsafeBitCast(x, to: U.self) : nil }
// What is in an `any`, which the compiler opens for this one whatever `body` asks of it
func _openExistential<ContainedType, ResultType>(_ existential: ContainedType, do body: (_ escapingClosure: ContainedType) throws -> ResultType) rethrows -> ResultType { return try body(existential) }
func withExtendedLifetime<T, R, E: Error>(_ x: T, _ body: () throws(E) -> R) throws(E) -> R {
    defer { _keep(x) }
    return try body()
}
func withExtendedLifetime<T, R, E: Error>(_ x: T, _ body: (T) throws(E) -> R) throws(E) -> R {
    defer { _keep(x) }
    return try body(x)
}
@inline(never) func _keep<T>(_ x: T) {}

func withoutActuallyEscaping<C, R>(_ closure: C, do body: (C) throws -> R) rethrows -> R { return try body(closure) }

// Objects that somebody was given without having to keep them: they are let go of when a loop goes round, or at the end
// of a pool.
public enum _Lent {
    nonisolated(unsafe) static var all: [AnyObject] = []
    public static var count: Int { return all.count }
    public static func add(_ one: AnyObject) { all.append(one) }
    public static func has(_ one: AnyObject, at n: Int) -> Bool { return n < all.count && all[n] === one }
    public static func keepFirst(_ n: Int) { if all.count > n { let gone = Array(all[n...]); all.removeLast(all.count - n); _keep(gone) } }
}
public func autoreleasepool<R>(invoking body: () throws -> R) rethrows -> R {
    let n = _Lent.count
    defer { _Lent.keepFirst(n) }
    return try body()
}

func isKnownUniquelyReferenced<T: AnyObject>(_ object: inout T) -> Bool { return _isUnique(&object) }
func isKnownUniquelyReferenced<T: AnyObject>(_ object: inout T?) -> Bool {
    guard var one = object else { return false }
    object = nil
    let yes = _isUnique(&one)
    object = one
    return yes
}

struct Unmanaged<Instance: AnyObject> {
    unowned(unsafe) var _value: Instance
    static func passRetained(_ value: Instance) -> Unmanaged<Instance> { _retain(value); return Unmanaged(_value: value) }
    static func passUnretained(_ value: Instance) -> Unmanaged<Instance> { return Unmanaged(_value: value) }
    static func fromOpaque(_ value: UnsafeRawPointer) -> Unmanaged<Instance> { return Unmanaged(_value: _bits(value._address, Instance.self)) }
    func toOpaque() -> UnsafeMutableRawPointer { return UnsafeMutableRawPointer(_address: _bits(_value, Int.self)) }
    func takeRetainedValue() -> Instance { let one = _value; _release(one); return one }
    func takeUnretainedValue() -> Instance { return _value }
    func retain() -> Unmanaged<Instance> { _retain(_value); return self }
    func release() { _release(_value) }
    func autorelease() -> Unmanaged<Instance> { _Lent.add(_value); _release(_value); return self }
    func _withUnsafeGuaranteedRef<R: ~Copyable, E: Error>(_ body: (Instance) throws(E) -> R) throws(E) -> R { return try body(_value) }
}

// ---- objects that stand for values ----

// What a type says to be seen as an object, and to be found in one: `as` asks for it by these names.
protocol _ObjectiveCBridgeable {
    associatedtype _ObjectiveCType: AnyObject
    func _bridgeToObjectiveC() -> _ObjectiveCType
    static func _forceBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?)
    @discardableResult static func _conditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?) -> Bool
    static func _unconditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType?) -> Self
}

// `_ place: @autoclosure () -> String = #function`, where nothing is said
func _always<T>(_ x: T) -> () -> T { return { x } }

// A value that nothing else stands for, as an object
final class __SwiftValue: CustomStringConvertible {
    let _held: Any
    init(_ held: Any) { _held = held }
    var description: String { return String(reflecting: _held) }
}
func _toObject<T: _ObjectiveCBridgeable>(_ x: T) -> AnyObject { return x._bridgeToObjectiveC() }
func _boxObject<T>(_ x: T) -> AnyObject {
    if let type = x as? Any.Type { return _typeObject(type) }
    return __SwiftValue(x)
}
// A type is one object however often it is seen as one: `===` and who keeps things by object find it again.
var _typeObjects: [Int: AnyObject] = [:]
func _typeObject(_ type: Any.Type) -> AnyObject {
    let id = _identity(type)
    if let known = _typeObjects[id] { return known }
    let made = __SwiftValue(type)
    _typeObjects[id] = made
    return made
}
func _fromObject<T: _ObjectiveCBridgeable>(_ x: AnyObject) -> T? {
    var made: T? = nil
    return T._conditionallyBridgeFromObjectiveC(unsafeDowncast(x, to: T._ObjectiveCType.self), result: &made) ? made : nil
}
func _heldIn(_ x: __SwiftValue) -> Any { return x._held }

@_native("rt.given") func _given(_ out: inout String, _ kind: Int, _ at: Int) -> Bool
enum CommandLine {
    static var arguments: [String] = {
        var out = [String](), one = ""
        while _given(&one, 0, out.count) { out.append(one) }
        return out
    }()
    static var argc: Int32 { return Int32(arguments.count) }
    static let unsafeArgv: UnsafeMutablePointer<UnsafeMutablePointer<Int8>?> = {
        let all = UnsafeMutablePointer<UnsafeMutablePointer<Int8>?>.allocate(capacity: arguments.count + 1)
        for (i, one) in arguments.enumerated() {
            let text = UnsafeMutablePointer<Int8>.allocate(capacity: one.utf8.count + 1)
            for (k, b) in one.utf8.enumerated() { (text + k).initialize(to: Int8(bitPattern: b)) }
            (text + one.utf8.count).initialize(to: 0)
            (all + i).initialize(to: text)
        }
        (all + arguments.count).initialize(to: nil)
        return all
    }()
}

// ---- hints, which say nothing here ----

@inline(__always) func _slowPath(_ x: Bool) -> Bool { return x }
@inline(__always) func _fastPath(_ x: Bool) -> Bool { return x }
@inline(__always) func _assumeNonNegative(_ x: Int) -> Int { return x }
@inline(__always) func _onFastPath() {}
func _isDebugAssertConfiguration() -> Bool { return true }
func _isReleaseAssertConfiguration() -> Bool { return false }
func _isFastAssertConfiguration() -> Bool { return false }
func _fixLifetime<T>(_ x: T) {}
func _blackHole<T>(_ x: T) {}
func extendLifetime<T: ~Copyable & ~Escapable>(_ x: borrowing T) {}
