import Foundation

// Arrays of many dimensions: one whose numbers have a kind that is known when it runs, and one whose kind is in its type.

@_foreign public enum MLMultiArrayDataType: Int, Sendable {
    case float16 = 65552, float32 = 65568, double = 65600, int8 = 131080, int32 = 131104
    public static var float: Self { .float32 }
    public static var float64: Self { .double }
}
extension MLMultiArrayDataType {
    var size: Int { switch self { case .double: 8; case .float32, .int32: 4; case .float16: 2; case .int8: 1; @unknown default: 4 } }
    var word: String { switch self { case .double: "Double"; case .float32: "Float32"; case .int32: "Int32"; case .float16: "Float16"; case .int8: "Int8"; @unknown default: "Unknown" } }
    func get(_ p: UnsafeRawPointer, _ i: Int) -> Double {
        switch self {
        case .double: p.load(fromByteOffset: i * 8, as: Double.self)
        case .float32: Double(p.load(fromByteOffset: i * 4, as: Float.self))
        case .float16: Double(Float(p.load(fromByteOffset: i * 2, as: Float16.self)))
        case .int32: Double(p.load(fromByteOffset: i * 4, as: Int32.self))
        case .int8: Double(p.load(fromByteOffset: i, as: Int8.self))
        @unknown default: 0
        }
    }
    func set(_ p: UnsafeMutableRawPointer, _ i: Int, _ v: Double) {
        switch self {
        case .double: p.storeBytes(of: v, toByteOffset: i * 8, as: Double.self)
        case .float32: p.storeBytes(of: Float(v), toByteOffset: i * 4, as: Float.self)
        case .float16: p.storeBytes(of: Float16(Float(v)), toByteOffset: i * 2, as: Float16.self)
        case .int32: p.storeBytes(of: Int32(max(-2_147_483_648, min(2_147_483_647, v))), toByteOffset: i * 4, as: Int32.self)
        case .int8: p.storeBytes(of: Int8(max(-128, min(127, v))), toByteOffset: i, as: Int8.self)
        @unknown default: break
        }
    }
}
/// How far apart neighbours of each dimension are where the last one goes fastest.
func steps(_ shape: [Int]) -> [Int] { var out = [Int](repeating: 1, count: shape.count), n = 1; for i in shape.indices.reversed() { out[i] = n; n *= shape[i] }; return out }

open class MLMultiArray: NSObject, NSSecureCoding, @unchecked Sendable {
    public let dataType: MLMultiArrayDataType, shape: [NSNumber], strides: [NSNumber], count: Int
    let base: UnsafeMutableRawPointer, sizes: [Int], far: [Int]
    private let frees: ((UnsafeMutableRawPointer) -> Void)?
    open private(set) var pixelBuffer: CVPixelBuffer?
    open var dataPointer: UnsafeMutableRawPointer { base }

    init(_ s: [Int], _ t: MLMultiArrayDataType, zeros: Bool = true) {
        (sizes, far, dataType, count) = (s, steps(s), t, s.reduce(1, *))
        (shape, strides) = (sizes.map { $0 as NSNumber }, far.map { $0 as NSNumber })
        base = .allocate(byteCount: max(1, count * t.size), alignment: 64)
        if zeros { base.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, count * t.size)) }
        frees = { $0.deallocate() }
    }
    public convenience init(shape s: [NSNumber], dataType t: MLMultiArrayDataType) throws {
        guard s.allSatisfy({ $0.intValue >= 0 }) else { throw wrong(.generic, "Failed to initialize MLMultiArray with shape, dataType, and storage order. (Underlying exception: integer overflow in multiplication.)") }
        self.init(s.map(\.intValue), t)
    }
    public init(dataPointer p: UnsafeMutableRawPointer, shape s: [NSNumber], dataType t: MLMultiArrayDataType, strides f: [NSNumber], deallocator d: ((UnsafeMutableRawPointer) -> Void)? = nil) throws {
        guard s.count == f.count, !s.isEmpty else { throw wrong(.generic, "The shape and the strides must have the same number of dimensions.") }
        (base, shape, dataType, strides, frees) = (p, s, t, f, d)
        (sizes, far) = (s.map(\.intValue), f.map(\.intValue))
        count = sizes.reduce(1, *)
    }
    /// Halves of floats in a picture, a row after the other.
    public init(pixelBuffer b: CVPixelBuffer, shape s: [NSNumber]) {
        (sizes, dataType, shape) = (s.map(\.intValue), .float16, s)
        var f = steps(s.map(\.intValue))
        let row = CVPixelBufferGetBytesPerRow(b) / 2, wide = CVPixelBufferGetWidth(b)
        for i in f.indices.dropLast() { f[i] = f[i] / max(1, wide) * row }
        (far, strides, count, base, frees) = (f, f.map { $0 as NSNumber }, s.reduce(1) { $0 * $1.intValue }, CVPixelBufferGetBaseAddress(b)!, nil)
        pixelBuffer = b
    }
    public convenience init<C: Collection>(_ data: C) throws where C.Element: FixedWidthInteger { self.init([data.count], .int32); for (i, v) in data.enumerated() { dataType.set(base, i, Double(v)) } }
    public convenience init<C: Collection>(_ data: C) throws where C.Element: BinaryFloatingPoint {
        self.init([data.count], C.Element.self == Float.self ? .float32 : C.Element.self == Float16.self ? .float16 : .double)
        for (i, v) in data.enumerated() { dataType.set(base, i, Double(v)) }
    }
    public convenience init<S: MLShapedArrayProtocol>(_ s: S) {
        self.init(s.shape, S.Scalar.multiArrayDataType)
        let p = base.assumingMemoryBound(to: S.Scalar.self)
        for (i, v) in s.scalars.enumerated() { p[i] = v }
    }
    deinit { frees?(base) }

    public convenience init(concatenating all: [MLMultiArray], axis: Int, dataType t: MLMultiArrayDataType) {
        var s = all[0].sizes, at = 0
        s[axis] = all.reduce(0) { $0 + $1.sizes[axis] }
        self.init(s, t)
        for one in all {
            one.each { i, offset in var k = i; k[axis] += at; set(self.offset(k), one.get(offset)) }
            at += one.sizes[axis]
        }
    }
    func get(_ offset: Int) -> Double { dataType.get(base, offset) }
    func set(_ offset: Int, _ v: Double) { dataType.set(base, offset, v) }
    func offset(_ i: [Int]) -> Int { var n = 0; for k in i.indices { n += i[k] * far[k] }; return n }
    /// Where the number of this place is, if they are counted in the order of the last dimension first.
    func place(_ n: Int) -> Int { var n = n, at = 0; for k in sizes.indices.reversed() { let s = max(1, sizes[k]); at += n % s * far[k]; n /= s }; return at }
    var isPacked: Bool { far == steps(sizes) }
    func each(_ f: ([Int], Int) -> Void) {
        guard count > 0 else { return }
        var i = [Int](repeating: 0, count: sizes.count)
        for _ in 0..<count {
            f(i, offset(i))
            for k in sizes.indices.reversed() { i[k] += 1; if i[k] < sizes[k] { break }; i[k] = 0 }
        }
    }
    var doubles: [Double] { let packed = isPacked; return (0..<count).map { get(packed ? $0 : place($0)) } }
    private func number(_ offset: Int) -> NSNumber {
        switch dataType {
        case .double: get(offset) as NSNumber
        case .int32: Int32(get(offset)) as NSNumber
        case .int8: Int8(get(offset)) as NSNumber
        default: Float(get(offset)) as NSNumber
        }
    }
    open subscript(i: Int) -> NSNumber {
        get { precondition(i >= 0 && i < count, "Index \(i) is out of bounds of the array with \(count) elements"); return number(place(i)) }
        set { precondition(i >= 0 && i < count, "Index \(i) is out of bounds of the array with \(count) elements"); set(place(i), newValue.doubleValue) }
    }
    open subscript(key: [NSNumber]) -> NSNumber {
        get { number(offset(key.map(\.intValue))) }
        set { set(offset(key.map(\.intValue)), newValue.doubleValue) }
    }
    private var bytes: Int { count == 0 ? 0 : (zip(sizes, far).reduce(0) { $0 + ($1.0 - 1) * $1.1 } + 1) * dataType.size }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try body(UnsafeRawBufferPointer(start: base, count: bytes)) }
    public func withUnsafeMutableBytes<R>(_ body: (UnsafeMutableRawBufferPointer, [Int]) throws -> R) rethrows -> R { try body(UnsafeMutableRawBufferPointer(start: base, count: bytes), far) }
    public func withUnsafeBufferPointer<S: MLShapedArrayScalar, R>(ofType t: S.Type, _ body: (UnsafeBufferPointer<S>) throws -> R) rethrows -> R { try body(UnsafeBufferPointer(start: base.assumingMemoryBound(to: S.self), count: bytes / dataType.size)) }
    public func withUnsafeMutableBufferPointer<S: MLShapedArrayScalar, R>(ofType t: S.Type, _ body: (UnsafeMutableBufferPointer<S>, [Int]) throws -> R) rethrows -> R { try body(UnsafeMutableBufferPointer(start: base.assumingMemoryBound(to: S.self), count: bytes / dataType.size), far) }
    open func transfer(to o: MLMultiArray) { each { i, at in o.set(o.offset(i), get(at)) } }

    open override func isEqual(_ o: Any?) -> Bool { (o as? MLMultiArray).map { $0.sizes == sizes && $0.dataType == dataType && $0.doubles == doubles } ?? false }
    open override var hash: Int { count }
    /// As Apple's: what it is, then its rows.
    open override var description: String {
        func row(_ d: Int, _ at: Int) -> String { (0..<sizes[d]).map { "\(number(at + $0 * far[d]))" }.joined(separator: ",") }
        let by = sizes.map(String.init).joined(separator: " × ")
        return switch sizes.count {
        case 1: "\(dataType.word) \(by) vector\n[" + row(0, 0) + "]"
        case 2: "\(dataType.word) \(by) matrix\n[" + (0..<sizes[0]).map { row(1, $0 * far[0]) }.joined(separator: ";\n ") + "]"
        default: "\(dataType.word) \(by) array"
        }
    }
    public static var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(shape as NSArray, forKey: "shape"); c.encode(dataType.rawValue, forKey: "type"); c.encode(Data(doubles.flatMap { withUnsafeBytes(of: $0, Array.init) }), forKey: "numbers") }
    public required convenience init?(coder c: NSCoder) {
        guard let s = c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "shape") as? [NSNumber], let t = MLMultiArrayDataType(rawValue: c.decodeInteger(forKey: "type")), let d = c.decodeObject(of: NSData.self, forKey: "numbers") as Data? else { return nil }
        self.init(s.map(\.intValue), t)
        guard d.count == count * 8 else { return nil }
        for i in 0..<count { set(i, d.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: i * 8, as: Double.self) }) }
    }
}

// MARK: One whose kind is in its type

public protocol MLShapedArrayScalar { static var multiArrayDataType: MLMultiArrayDataType { get }; static var _zero: Self { get }; static func _of(_ d: Double) -> Self }
extension Double: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .double }; public static var _zero: Double { 0 }; public static func _of(_ d: Double) -> Double { d } }
extension Float: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .float32 }; public static var _zero: Float { 0 }; public static func _of(_ d: Double) -> Float { Float(d) } }
extension Float16: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .float16 }; public static var _zero: Float16 { 0 }; public static func _of(_ d: Double) -> Float16 { Float16(Float(d)) } }
extension Int32: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .int32 }; public static var _zero: Int32 { 0 }; public static func _of(_ d: Double) -> Int32 { Int32(d) } }
extension Int8: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .int8 }; public static var _zero: Int8 { 0 }; public static func _of(_ d: Double) -> Int8 { Int8(d) } }

public protocol MLShapedArrayRangeExpression { func _range(_ n: Int) -> Range<Int> }
/// One place, whose side is gone from what is taken out
private struct Spot: MLShapedArrayRangeExpression { let at: Int; func _range(_ n: Int) -> Range<Int> { at..<at + 1 } }
extension Range: MLShapedArrayRangeExpression where Bound == Int { public func _range(_ n: Int) -> Range<Int> { self } }
extension ClosedRange: MLShapedArrayRangeExpression where Bound == Int { public func _range(_ n: Int) -> Range<Int> { lowerBound..<upperBound + 1 } }
extension PartialRangeFrom: MLShapedArrayRangeExpression where Bound == Int { public func _range(_ n: Int) -> Range<Int> { lowerBound..<n } }
extension PartialRangeUpTo: MLShapedArrayRangeExpression where Bound == Int { public func _range(_ n: Int) -> Range<Int> { 0..<upperBound } }
extension PartialRangeThrough: MLShapedArrayRangeExpression where Bound == Int { public func _range(_ n: Int) -> Range<Int> { 0..<upperBound + 1 } }

public protocol MLShapedArrayProtocol: RandomAccessCollection, MutableCollection where Index == Int, Element == MLShapedArraySlice<Scalar>, SubSequence == MLShapedArraySlice<Scalar> {
    associatedtype Scalar: MLShapedArrayScalar
    init(scalars: some Collection<Scalar>, shape: [Int])
    init(repeating: Scalar, shape: [Int])
    var shape: [Int] { get }
    var strides: [Int] { get }
    var scalars: [Scalar] { get set }
    subscript(scalarAt indices: [Int]) -> Scalar { get set }
}
extension MLShapedArrayProtocol {
    public var isScalar: Bool { shape.isEmpty }
    public var scalarCount: Int { shape.reduce(1, *) }
    public var scalar: Scalar? { get { isScalar ? scalars.first : nil } set { if let newValue, isScalar { scalars = [newValue] } } }
    public var startIndex: Int { 0 }
    public var endIndex: Int { shape.first ?? 0 }
    public var strides: [Int] { steps(shape) }
    public subscript(scalarAt i: Int...) -> Scalar { get { self[scalarAt: i] } set { self[scalarAt: i] = newValue } }
    public init(converting a: MLMultiArray) { self.init(scalars: a.doubles.map(Scalar._of), shape: a.sizes) }
    public init(_ a: MLMultiArray) { self.init(converting: a) }
    public func withUnsafeShapedBufferPointer<R>(_ body: (UnsafeBufferPointer<Scalar>, [Int], [Int]) throws -> R) rethrows -> R { let all = scalars; return try all.withUnsafeBufferPointer { try body($0, shape, strides) } }
    public mutating func withUnsafeMutableShapedBufferPointer<R>(_ body: (UnsafeMutableBufferPointer<Scalar>, [Int], [Int]) throws -> R) rethrows -> R { var all = scalars; defer { scalars = all }; let (s, f) = (shape, strides); return try all.withUnsafeMutableBufferPointer { try body($0, s, f) } }
    public func reshaped(to s: [Int]) -> MLShapedArray<Scalar> { MLShapedArray(scalars: scalars, shape: s) }
    public func squeezingShape() -> MLShapedArray<Scalar> { reshaped(to: shape.filter { $0 != 1 }) }
    public func expandingShape(at i: Int) -> MLShapedArray<Scalar> { var s = shape; s.insert(1, at: i); return reshaped(to: s) }
    public func transposed() -> MLShapedArray<Scalar> { transposed(permutation: Array(shape.indices.reversed())) }
    public func transposed(permutation p: [Int]) -> MLShapedArray<Scalar> {
        let (old, far, all) = (shape, strides, scalars), new = p.map { old[$0] }
        var out = MLShapedArray(repeating: Scalar._zero, shape: new), to = out.scalars, i = [Int](repeating: 0, count: new.count)
        for n in to.indices { to[n] = all[p.indices.reduce(0) { $0 + i[$1] * far[p[$1]] }]; for k in new.indices.reversed() { i[k] += 1; if i[k] < new[k] { break }; i[k] = 0 } }
        out.scalars = to
        return out
    }
    fileprivate func cut(_ r: [any MLShapedArrayRangeExpression]) -> (at: [Range<Int>], keep: [Int]) {
        let at = shape.indices.map { $0 < r.count ? r[$0]._range(shape[$0]) : 0..<shape[$0] }
        return (at, shape.indices.filter { !($0 < r.count && r[$0] is Spot) })
    }
    fileprivate func part(_ r: [any MLShapedArrayRangeExpression]) -> MLShapedArraySlice<Scalar> {
        let (at, keep) = cut(r), all = scalars, far = strides
        var out: [Scalar] = []
        func walk(_ d: Int, _ o: Int) { if d == at.count { out.append(all[o]) } else { for i in at[d] { walk(d + 1, o + i * far[d]) } } }
        walk(0, 0)
        var made = MLShapedArraySlice(scalars: out, shape: keep.map { at[$0].count })
        made.from = (all, at.indices.filter { !keep.contains($0) }.map { at[$0].lowerBound }, keep.map { at[$0] }, at.map(\.lowerBound))
        return made
    }
    fileprivate mutating func put(_ r: [any MLShapedArrayRangeExpression], _ new: MLShapedArraySlice<Scalar>) {
        let (at, _) = cut(r), far = strides, from = new.scalars
        var all = scalars, n = 0
        func walk(_ d: Int, _ o: Int) { if d == at.count { all[o] = from[n]; n += 1 } else { for i in at[d] { walk(d + 1, o + i * far[d]) } } }
        walk(0, 0)
        scalars = all
    }
    public subscript(r: any MLShapedArrayRangeExpression...) -> MLShapedArraySlice<Scalar> { get { part(r) } set { put(r, newValue) } }
    public subscript(i: Int) -> MLShapedArraySlice<Scalar> { get { part([Spot(at: i)]) } set { put([Spot(at: i)], newValue) } }
    public subscript(i: Int...) -> MLShapedArraySlice<Scalar> { get { part(i.map(Spot.init)) } set { put(i.map(Spot.init), newValue) } }
    public subscript<C: Collection>(i: C) -> MLShapedArraySlice<Scalar> where C.Element == Int { get { part(i.map(Spot.init)) } set { put(i.map(Spot.init), newValue) } }
    public subscript(r: Range<Int>) -> MLShapedArraySlice<Scalar> { get { part([r]) } set { put([r], newValue) } }
}
public struct MLShapedArray<Scalar: MLShapedArrayScalar>: MLShapedArrayProtocol {
    public let shape: [Int]
    public var scalars: [Scalar] { didSet { precondition(scalars.count == oldValue.count, "The count of scalars must not change") } }
    public typealias Index = Int
    public typealias Element = MLShapedArraySlice<Scalar>
    public typealias SubSequence = MLShapedArraySlice<Scalar>
    public typealias Indices = Range<Int>
    public init(scalars s: some Collection<Scalar>, shape: [Int]) { precondition(s.count == shape.reduce(1, *), "The shape \(shape) doesn't have \(s.count) scalars"); (scalars, self.shape) = (Array(s), shape) }
    public init(repeating v: Scalar, shape: [Int]) { (scalars, self.shape) = (Array(repeating: v, count: shape.reduce(1, *)), shape) }
    public init(unsafeUninitializedShape s: [Int], initializingWith f: (inout UnsafeMutableBufferPointer<Scalar>, [Int]) throws -> Void) rethrows {
        shape = s
        let n = s.reduce(1, *)
        scalars = try Array(unsafeUninitializedCapacity: n) { b, count in try f(&b, steps(s)); count = n }
    }
    public init(data: Data, shape: [Int]) { self.init(scalars: data.withUnsafeBytes { b in (0..<shape.reduce(1, *)).map { b.loadUnaligned(fromByteOffset: $0 * MemoryLayout<Scalar>.stride, as: Scalar.self) } }, shape: shape) }
    public init(concatenating all: some Collection<some MLShapedArrayProtocol>, alongAxis axis: Int) where Scalar: MLShapedArrayScalar {
        self.init(converting: MLMultiArray(concatenating: all.map { MLMultiArray($0) }, axis: axis, dataType: Scalar.multiArrayDataType))
    }
    public subscript(scalarAt i: [Int]) -> Scalar { get { scalars[zip(i, strides).reduce(0) { $0 + $1.0 * $1.1 }] } set { scalars[zip(i, strides).reduce(0) { $0 + $1.0 * $1.1 }] = newValue } }
}
public struct MLShapedArraySlice<Scalar: MLShapedArrayScalar>: MLShapedArrayProtocol {
    public let shape: [Int]
    public var scalars: [Scalar]
    /// What it was cut out of, and where, which its description tells
    fileprivate var from: (base: [Scalar], at: [Int], ranges: [Range<Int>], origin: [Int])?
    public typealias Index = Int
    public typealias Element = MLShapedArraySlice<Scalar>
    public typealias SubSequence = MLShapedArraySlice<Scalar>
    public typealias Indices = Range<Int>
    public init(scalars s: some Collection<Scalar>, shape: [Int]) { precondition(s.count == shape.reduce(1, *), "The shape \(shape) doesn't have \(s.count) scalars"); (scalars, self.shape) = (Array(s), shape) }
    public init(repeating v: Scalar, shape: [Int]) { (scalars, self.shape) = (Array(repeating: v, count: shape.reduce(1, *)), shape) }
    public subscript(scalarAt i: [Int]) -> Scalar { get { scalars[zip(i, strides).reduce(0) { $0 + $1.0 * $1.1 }] } set { scalars[zip(i, strides).reduce(0) { $0 + $1.0 * $1.1 }] = newValue } }
}
extension MLShapedArray: Equatable where Scalar: Equatable {}
extension MLShapedArraySlice: Equatable where Scalar: Equatable { public static func == (a: Self, b: Self) -> Bool { a.shape == b.shape && a.scalars == b.scalars } }
extension MLShapedArray: Hashable where Scalar: Hashable {}
extension MLShapedArraySlice: Hashable where Scalar: Hashable { public func hash(into h: inout Hasher) { h.combine(shape); h.combine(scalars) } }
extension MLShapedArray: Sendable where Scalar: Sendable {}
extension MLShapedArraySlice: Sendable where Scalar: Sendable {}
private func row<S>(_ all: [S]) -> String { all.map { "\($0) " }.joined() }
extension MLShapedArray: CustomStringConvertible { public var description: String { row(scalars) } }
extension MLShapedArraySlice: CustomStringConvertible {
    public var description: String {
        let f = from ?? (scalars, [], shape.map { 0..<$0 }, shape.map { _ in 0 })
        return "MLShapedArraySlice<\(Scalar.self)>(shape: \(shape), baseShapedArray: \(row(f.base)), baseIndices: \(f.at), sliceRanges: \(f.ranges), originIndices: \(f.origin))"
    }
}
extension MLShapedArray: ExpressibleByIntegerLiteral where Scalar: BinaryFloatingPoint { public init(integerLiteral v: Int) { self.init(scalars: [Scalar(v)], shape: []) } }
extension MLShapedArray: ExpressibleByFloatLiteral where Scalar: BinaryFloatingPoint { public init(floatLiteral v: Double) { self.init(scalars: [Scalar(v)], shape: []) } }

extension MLFeatureValue {
    public convenience init<S: MLShapedArrayScalar>(shapedArray a: MLShapedArray<S>) { self.init(multiArray: MLMultiArray(a)) }
    public func shapedArrayValue<S: MLShapedArrayScalar>(of t: S.Type) -> MLShapedArray<S>? { multiArrayValue.flatMap { $0.dataType == S.multiArrayDataType ? MLShapedArray<S>(converting: $0) : nil } }
}
extension MLSendableFeatureValue { public func shapedArrayValue<S: MLShapedArrayScalar>(of t: S.Type) -> MLShapedArray<S>? { own.shapedArrayValue(of: t) } }
/// A value that goes from one actor to another.
public struct MLSendableFeatureValue: Hashable, @unchecked Sendable {
    let own: MLFeatureValue
    public init(_ v: MLFeatureValue) { own = v }
    public init(_ v: Int) { own = MLFeatureValue(int64: Int64(v)) }
    public init(_ v: Double) { own = MLFeatureValue(double: v) }
    public init(_ v: String) { own = MLFeatureValue(string: v) }
    public init(undefined t: MLFeatureType) { own = MLFeatureValue(undefined: t) }
    public var type: MLFeatureType { own.type }
    public var isUndefined: Bool { own.isUndefined }
    public var integerValue: Int? { own.type == .int64 && !isUndefined ? Int(own.int64Value) : nil }
    public var doubleValue: Double? { own.type == .double && !isUndefined ? own.doubleValue : nil }
    public var stringValue: String? { own.type == .string && !isUndefined ? own.stringValue : nil }
    public var stringDictionaryValue: [String: Double]? { own.type == .dictionary ? own.dictionaryValue.reduce(into: [:]) { if let k = $1.key.base as? String { $0?[k] = $1.value.doubleValue } } : nil }
}
extension MLFeatureValue { public convenience init(_ v: MLSendableFeatureValue) { self.init(v.own.own, v.own.type) } }
