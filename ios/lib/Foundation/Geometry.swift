// Core Graphics' numbers and shapes, which Foundation brings along.

public struct CGFloat: BinaryFloatingPoint, Hashable, Codable, CustomStringConvertible, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral, Sendable {
    public typealias NativeType = Double
    public typealias Exponent = Int
    public typealias RawSignificand = UInt
    public typealias Magnitude = CGFloat
    public typealias Stride = CGFloat
    public var native: Double

    public init() { native = 0 }
    public init(_ v: CGFloat) { native = v.native }
    public init(_ v: Double) { native = v }
    public init(_ v: Float) { native = Double(v) }
    public init(_ v: Int) { native = Double(v) }
    public init(_ v: Int64) { native = Double(v) }
    public init(_ v: Int32) { native = Double(v) }
    public init(_ v: Int16) { native = Double(v) }
    public init(_ v: Int8) { native = Double(v) }
    public init(_ v: UInt) { native = Double(v) }
    public init(_ v: UInt64) { native = Double(v) }
    public init(_ v: UInt32) { native = Double(v) }
    public init(_ v: UInt16) { native = Double(v) }
    public init(_ v: UInt8) { native = Double(v) }
    public init<T: BinaryInteger>(_ v: T) { native = Double(v) }
    public init<T: BinaryFloatingPoint>(_ v: T) { native = Double(v) }
    public init?<T: BinaryInteger>(exactly v: T) { guard let d = Double(exactly: v) else { return nil }; native = d }
    public init(integerLiteral v: Int) { native = Double(v) }
    public init(floatLiteral v: Double) { native = v }
    public init(bitPattern: UInt) { native = Double(bitPattern: UInt64(bitPattern)) }
    public init(sign: FloatingPointSign, exponent: Int, significand: CGFloat) { native = Double(sign: sign, exponent: exponent, significand: significand.native) }
    public init(sign: FloatingPointSign, exponentBitPattern: UInt, significandBitPattern: UInt) {
        native = Double(sign: sign, exponentBitPattern: exponentBitPattern, significandBitPattern: UInt64(significandBitPattern))
    }
    public init(signOf a: CGFloat, magnitudeOf b: CGFloat) { native = Double(signOf: a.native, magnitudeOf: b.native) }
    public init(nan payload: UInt, signaling: Bool) { native = Double(nan: UInt64(payload), signaling: signaling) }
    public init(from decoder: any Decoder) throws { native = try decoder.singleValueContainer().decode(Double.self) }
    public func encode(to encoder: any Encoder) throws { var one = encoder.singleValueContainer(); try one.encode(native) }

    public static var radix: Int { 2 }
    public static var exponentBitCount: Int { 11 }
    public static var significandBitCount: Int { 52 }
    public static var greatestFiniteMagnitude: CGFloat { CGFloat(Double.greatestFiniteMagnitude) }
    public static var leastNonzeroMagnitude: CGFloat { CGFloat(Double.leastNonzeroMagnitude) }
    public static var leastNormalMagnitude: CGFloat { CGFloat(Double.leastNormalMagnitude) }
    public static var infinity: CGFloat { CGFloat(Double.infinity) }
    public static var nan: CGFloat { CGFloat(Double.nan) }
    public static var signalingNaN: CGFloat { CGFloat(Double.signalingNaN) }
    public static var pi: CGFloat { CGFloat(Double.pi) }

    public var bitPattern: UInt { UInt(native.bitPattern) }
    public var sign: FloatingPointSign { native.sign }
    public var exponentBitPattern: UInt { native.exponentBitPattern }
    public var significandBitPattern: UInt { UInt(native.significandBitPattern) }
    public var binade: CGFloat { CGFloat(native.binade) }
    public var significandWidth: Int { native.significandWidth }
    public var exponent: Int { native.exponent }
    public var significand: CGFloat { CGFloat(native.significand) }
    public var magnitude: CGFloat { CGFloat(native.magnitude) }
    public var ulp: CGFloat { CGFloat(native.ulp) }
    public var nextUp: CGFloat { CGFloat(native.nextUp) }
    public var isNormal: Bool { native.isNormal }
    public var isFinite: Bool { native.isFinite }
    public var isZero: Bool { native.isZero }
    public var isSubnormal: Bool { native.isSubnormal }
    public var isInfinite: Bool { native.isInfinite }
    public var isNaN: Bool { native.isNaN }
    public var isSignalingNaN: Bool { native.isSignalingNaN }
    public var isCanonical: Bool { true }
    public var floatingPointClass: FloatingPointClassification { native.floatingPointClass }
    public var description: String { native.description }

    public mutating func negate() { native = -native }
    public mutating func round(_ rule: FloatingPointRoundingRule) { native.round(rule) }
    public mutating func formSquareRoot() { native.formSquareRoot() }
    public mutating func formRemainder(dividingBy b: CGFloat) { native.formRemainder(dividingBy: b.native) }
    public mutating func formTruncatingRemainder(dividingBy b: CGFloat) { native.formTruncatingRemainder(dividingBy: b.native) }
    public mutating func addProduct(_ a: CGFloat, _ b: CGFloat) { native.addProduct(a.native, b.native) }
    public func isEqual(to b: CGFloat) -> Bool { native == b.native }
    public func isLess(than b: CGFloat) -> Bool { native < b.native }
    public func isLessThanOrEqualTo(_ b: CGFloat) -> Bool { native <= b.native }
    public func distance(to b: CGFloat) -> CGFloat { CGFloat(b.native - native) }
    public func advanced(by n: CGFloat) -> CGFloat { CGFloat(native + n.native) }
    public func hash(into h: inout Hasher) { h.combine(native) }

    public static func == (a: CGFloat, b: CGFloat) -> Bool { a.native == b.native }
    public static func < (a: CGFloat, b: CGFloat) -> Bool { a.native < b.native }
    public static func <= (a: CGFloat, b: CGFloat) -> Bool { a.native <= b.native }
    public static func > (a: CGFloat, b: CGFloat) -> Bool { a.native > b.native }
    public static func >= (a: CGFloat, b: CGFloat) -> Bool { a.native >= b.native }
    public static func + (a: CGFloat, b: CGFloat) -> CGFloat { CGFloat(a.native + b.native) }
    public static func - (a: CGFloat, b: CGFloat) -> CGFloat { CGFloat(a.native - b.native) }
    public static func * (a: CGFloat, b: CGFloat) -> CGFloat { CGFloat(a.native * b.native) }
    public static func / (a: CGFloat, b: CGFloat) -> CGFloat { CGFloat(a.native / b.native) }
    public static prefix func - (a: CGFloat) -> CGFloat { CGFloat(-a.native) }
    public static func += (a: inout CGFloat, b: CGFloat) { a.native += b.native }
    public static func -= (a: inout CGFloat, b: CGFloat) { a.native -= b.native }
    public static func *= (a: inout CGFloat, b: CGFloat) { a.native *= b.native }
    public static func /= (a: inout CGFloat, b: CGFloat) { a.native /= b.native }
}

extension Double { public init(_ v: CGFloat) { self = v.native } }
extension Float { public init(_ v: CGFloat) { self = Float(v.native) } }
extension BinaryInteger { public init(_ v: CGFloat) { self.init(v.native) } }

public func sqrt(_ x: CGFloat) -> CGFloat { x.squareRoot() }
public func floor(_ x: CGFloat) -> CGFloat { x.rounded(.down) }
public func ceil(_ x: CGFloat) -> CGFloat { x.rounded(.up) }
public func trunc(_ x: CGFloat) -> CGFloat { x.rounded(.towardZero) }
public func round(_ x: CGFloat) -> CGFloat { x.rounded(.toNearestOrAwayFromZero) }
public func rint(_ x: CGFloat) -> CGFloat { x.rounded(.toNearestOrEven) }
public func fabs(_ x: CGFloat) -> CGFloat { x.magnitude }
public func fmin(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat.minimum(x, y) }
public func fmax(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat.maximum(x, y) }
public func fmod(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x.truncatingRemainder(dividingBy: y) }
public func modf(_ x: CGFloat) -> (CGFloat, CGFloat) { let whole = trunc(x); return (whole, x - whole) }
public func hypot(_ x: CGFloat, _ y: CGFloat) -> CGFloat {
    let a = max(abs(x), abs(y)), b = min(abs(x), abs(y))
    return a == 0 || a.isInfinite ? a : a * (1 + (b / a) * (b / a)).squareRoot()
}
public func pow(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(_native_pow(x.native, y.native)) }
public func exp(_ x: CGFloat) -> CGFloat { CGFloat(_native_exp(x.native)) }
public func exp2(_ x: CGFloat) -> CGFloat { CGFloat(_native_pow(2, x.native)) }
public func log(_ x: CGFloat) -> CGFloat { CGFloat(_native_log(x.native)) }
public func log2(_ x: CGFloat) -> CGFloat { let e = x.exponent; return x.significand == 1 ? CGFloat(e) : CGFloat(_native_log(x.native) * 1.4426950408889634) }
public func log10(_ x: CGFloat) -> CGFloat { CGFloat(_native_log(x.native) * 0.43429448190325176) }
public func sin(_ x: CGFloat) -> CGFloat { CGFloat(_native_sin(x.native)) }
public func cos(_ x: CGFloat) -> CGFloat { CGFloat(_native_cos(x.native)) }
public func tan(_ x: CGFloat) -> CGFloat { CGFloat(_native_sin(x.native) / _native_cos(x.native)) }
public func atan2(_ y: CGFloat, _ x: CGFloat) -> CGFloat { CGFloat(_native_atan2(y.native, x.native)) }
public func atan(_ x: CGFloat) -> CGFloat { CGFloat(_native_atan2(x.native, 1)) }
public func asin(_ x: CGFloat) -> CGFloat { CGFloat(_native_atan2(x.native, (1 - x.native * x.native).squareRoot())) }
public func acos(_ x: CGFloat) -> CGFloat { CGFloat(_native_atan2((1 - x.native * x.native).squareRoot(), x.native)) }

// MARK: Shapes

public struct CGPoint: Hashable, Codable, CustomDebugStringConvertible, Sendable {
    public var x: CGFloat, y: CGFloat
    public init() { (x, y) = (0, 0) }
    public init(x: CGFloat, y: CGFloat) { (self.x, self.y) = (x, y) }
    public init(x: Double, y: Double) { (self.x, self.y) = (CGFloat(x), CGFloat(y)) }
    public init(x: Int, y: Int) { (self.x, self.y) = (CGFloat(x), CGFloat(y)) }
    public static var zero: CGPoint { CGPoint() }
    /// Coded as a list, `[x,y]`.
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (x, y) = (try all.decode(CGFloat.self), try all.decode(CGFloat.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(x); try all.encode(y) }
    public var debugDescription: String { "(\(x), \(y))" }
}
public struct CGSize: Hashable, Codable, CustomDebugStringConvertible, Sendable {
    public var width: CGFloat, height: CGFloat
    public init() { (width, height) = (0, 0) }
    public init(width: CGFloat, height: CGFloat) { (self.width, self.height) = (width, height) }
    public init(width: Double, height: Double) { (self.width, self.height) = (CGFloat(width), CGFloat(height)) }
    public init(width: Int, height: Int) { (self.width, self.height) = (CGFloat(width), CGFloat(height)) }
    public static var zero: CGSize { CGSize() }
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (width, height) = (try all.decode(CGFloat.self), try all.decode(CGFloat.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(width); try all.encode(height) }
    public var debugDescription: String { "(\(width), \(height))" }
}
public struct CGVector: Hashable, Codable, Sendable {
    public var dx: CGFloat, dy: CGFloat
    public init() { (dx, dy) = (0, 0) }
    public init(dx: CGFloat, dy: CGFloat) { (self.dx, self.dy) = (dx, dy) }
    public init(dx: Double, dy: Double) { (self.dx, self.dy) = (CGFloat(dx), CGFloat(dy)) }
    public init(dx: Int, dy: Int) { (self.dx, self.dy) = (CGFloat(dx), CGFloat(dy)) }
    public static var zero: CGVector { CGVector() }
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (dx, dy) = (try all.decode(CGFloat.self), try all.decode(CGFloat.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(dx); try all.encode(dy) }
}

public enum CGRectEdge: UInt32, Sendable { case minXEdge, minYEdge, maxXEdge, maxYEdge }

public struct CGRect: Hashable, Codable, CustomDebugStringConvertible, Sendable {
    public var origin: CGPoint, size: CGSize
    public init() { (origin, size) = (CGPoint(), CGSize()) }
    public init(origin: CGPoint, size: CGSize) { (self.origin, self.size) = (origin, size) }
    public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { (origin, size) = (CGPoint(x: x, y: y), CGSize(width: width, height: height)) }
    public init(x: Double, y: Double, width: Double, height: Double) { (origin, size) = (CGPoint(x: x, y: y), CGSize(width: width, height: height)) }
    public init(x: Int, y: Int, width: Int, height: Int) { (origin, size) = (CGPoint(x: x, y: y), CGSize(width: width, height: height)) }
    public static var zero: CGRect { CGRect() }
    public static let null = CGRect(x: CGFloat.infinity, y: CGFloat.infinity, width: CGFloat(0), height: CGFloat(0))
    public static let infinite = CGRect(x: -CGFloat.greatestFiniteMagnitude / 2, y: -CGFloat.greatestFiniteMagnitude / 2, width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (origin, size) = (try all.decode(CGPoint.self), try all.decode(CGSize.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(origin); try all.encode(size) }
    public var debugDescription: String { "(\(origin.x), \(origin.y), \(size.width), \(size.height))" }

    public var minX: CGFloat { size.width < 0 ? origin.x + size.width : origin.x }
    public var minY: CGFloat { size.height < 0 ? origin.y + size.height : origin.y }
    public var maxX: CGFloat { size.width < 0 ? origin.x : origin.x + size.width }
    public var maxY: CGFloat { size.height < 0 ? origin.y : origin.y + size.height }
    public var midX: CGFloat { origin.x + size.width / 2 }
    public var midY: CGFloat { origin.y + size.height / 2 }
    public var width: CGFloat { abs(size.width) }
    public var height: CGFloat { abs(size.height) }

    public var isNull: Bool { origin.x == .infinity || origin.y == .infinity }
    public var isInfinite: Bool { self == .infinite }
    public var isEmpty: Bool { isNull || size.width == 0 || size.height == 0 }
    public var standardized: CGRect { isNull ? .null : size.width >= 0 && size.height >= 0 ? self : CGRect(x: minX, y: minY, width: width, height: height) }
    public var integral: CGRect {
        guard !isNull else { return self }
        let x = floor(minX), y = floor(minY)
        return CGRect(x: x, y: y, width: ceil(maxX) - x, height: ceil(maxY) - y)
    }
    public func insetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
        guard !isNull else { return self }
        let r = standardized, w = r.size.width - 2 * dx, h = r.size.height - 2 * dy
        return w < 0 || h < 0 ? .null : CGRect(x: r.origin.x + dx, y: r.origin.y + dy, width: w, height: h)
    }
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
        guard !isNull else { return self }
        let r = standardized
        return CGRect(x: r.origin.x + dx, y: r.origin.y + dy, width: r.size.width, height: r.size.height)
    }
    public func union(_ b: CGRect) -> CGRect {
        guard !isNull else { return b }
        guard !b.isNull else { return self }
        let x = min(minX, b.minX), y = min(minY, b.minY)
        return CGRect(x: x, y: y, width: max(maxX, b.maxX) - x, height: max(maxY, b.maxY) - y)
    }
    public func intersection(_ b: CGRect) -> CGRect {
        guard !isNull, !b.isNull else { return .null }
        let x = max(minX, b.minX), y = max(minY, b.minY), w = min(maxX, b.maxX) - x, h = min(maxY, b.maxY) - y
        return w < 0 || h < 0 ? .null : CGRect(x: x, y: y, width: w, height: h)
    }
    public func intersects(_ b: CGRect) -> Bool {
        guard !isNull, !b.isNull else { return false }
        return min(maxX, b.maxX) > max(minX, b.minX) && min(maxY, b.maxY) > max(minY, b.minY)
    }
    public func contains(_ p: CGPoint) -> Bool { !isEmpty && p.x >= minX && p.x < maxX && p.y >= minY && p.y < maxY }
    public func contains(_ b: CGRect) -> Bool { union(b) == standardized }
    public func divided(atDistance d: CGFloat, from edge: CGRectEdge) -> (slice: CGRect, remainder: CGRect) {
        guard !isNull else { return (.null, .null) }
        var a = standardized, b = a
        switch edge {
        case .minXEdge, .maxXEdge:
            let d = min(max(d, 0), a.size.width)
            (a.size.width, b.size.width) = (d, b.size.width - d)
            if edge == .minXEdge { b.origin.x += d } else { a.origin.x += b.size.width }
        case .minYEdge, .maxYEdge:
            let d = min(max(d, 0), a.size.height)
            (a.size.height, b.size.height) = (d, b.size.height - d)
            if edge == .minYEdge { b.origin.y += d } else { a.origin.y += b.size.height }
        }
        return (a, b)
    }
    public static func == (a: CGRect, b: CGRect) -> Bool {
        if a.isNull || b.isNull { return a.isNull && b.isNull }
        return a.minX == b.minX && a.minY == b.minY && a.width == b.width && a.height == b.height
    }
    public func hash(into h: inout Hasher) {
        guard !isNull else { return h.combine(0) }
        h.combine(minX); h.combine(minY); h.combine(width); h.combine(height)
    }
}

/// x' = a·x + c·y + tx, y' = b·x + d·y + ty
public struct CGAffineTransform: Hashable, Codable, Sendable {
    public var a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat
    public init() { self = .identity }
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) { (self.a, self.b, self.c, self.d, self.tx, self.ty) = (a, b, c, d, tx, ty) }
    public init(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ tx: CGFloat, _ ty: CGFloat) { self.init(a: a, b: b, c: c, d: d, tx: tx, ty: ty) }
    public init(translationX x: CGFloat, y: CGFloat) { self.init(a: 1, b: 0, c: 0, d: 1, tx: x, ty: y) }
    public init(scaleX x: CGFloat, y: CGFloat) { self.init(a: x, b: 0, c: 0, d: y, tx: 0, ty: 0) }
    public init(rotationAngle r: CGFloat) { let (s, c) = (sin(r), cos(r)); self.init(a: c, b: s, c: -s, d: c, tx: 0, ty: 0) }
    public static let identity = CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)
    public var isIdentity: Bool { self == .identity }
    public init(from decoder: any Decoder) throws {
        var all = try decoder.unkeyedContainer(), v: [CGFloat] = []
        for _ in 0..<6 { v.append(try all.decode(CGFloat.self)) }
        self.init(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5])
    }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); for v in [a, b, c, d, tx, ty] { try all.encode(v) } }

    /// This one first, then the other.
    public func concatenating(_ t: CGAffineTransform) -> CGAffineTransform {
        CGAffineTransform(a: a * t.a + b * t.c, b: a * t.b + b * t.d, c: c * t.a + d * t.c, d: c * t.b + d * t.d, tx: tx * t.a + ty * t.c + t.tx, ty: tx * t.b + ty * t.d + t.ty)
    }
    public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { CGAffineTransform(translationX: x, y: y).concatenating(self) }
    public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { CGAffineTransform(scaleX: x, y: y).concatenating(self) }
    public func rotated(by r: CGFloat) -> CGAffineTransform { CGAffineTransform(rotationAngle: r).concatenating(self) }
    public func inverted() -> CGAffineTransform {
        let k = a * d - b * c
        guard k != 0 else { return self }
        return CGAffineTransform(a: d / k, b: -b / k, c: -c / k, d: a / k, tx: (c * ty - d * tx) / k, ty: (b * tx - a * ty) / k)
    }
}
extension CGPoint {
    public func applying(_ t: CGAffineTransform) -> CGPoint { CGPoint(x: t.a * x + t.c * y + t.tx, y: t.b * x + t.d * y + t.ty) }
}
extension CGSize {
    public func applying(_ t: CGAffineTransform) -> CGSize { CGSize(width: t.a * width + t.c * height, height: t.b * width + t.d * height) }
}
extension CGRect {
    public func applying(_ t: CGAffineTransform) -> CGRect {
        guard !isNull, !isInfinite else { return self }
        let a = CGPoint(x: minX, y: minY).applying(t), b = CGPoint(x: maxX, y: minY).applying(t), c = CGPoint(x: minX, y: maxY).applying(t), d = CGPoint(x: maxX, y: maxY).applying(t)
        let x = min(a.x, b.x, c.x, d.x), y = min(a.y, b.y, c.y, d.y)
        return CGRect(x: x, y: y, width: max(a.x, b.x, c.x, d.x) - x, height: max(a.y, b.y, c.y, d.y) - y)
    }
}
extension NSValue {
    public convenience init(cgPoint: CGPoint) { self.init(holding: cgPoint) }
    public convenience init(cgSize: CGSize) { self.init(holding: cgSize) }
    public convenience init(cgRect: CGRect) { self.init(holding: cgRect) }
    public convenience init(cgVector: CGVector) { self.init(holding: cgVector) }
    public convenience init(cgAffineTransform: CGAffineTransform) { self.init(holding: cgAffineTransform) }
    public var cgPointValue: CGPoint { pointValue }
    public var cgSizeValue: CGSize { sizeValue }
    public var cgRectValue: CGRect { rectValue }
    public var cgVectorValue: CGVector { held as? CGVector ?? .zero }
    public var cgAffineTransformValue: CGAffineTransform { held as? CGAffineTransform ?? .identity }
}
