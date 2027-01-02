// Core Graphics' numbers and shapes, which Foundation brings along.


public func sqrt(_ x: CGFloat) -> CGFloat { CGFloat(sqrt(x.native)) }
public func fabs(_ x: CGFloat) -> CGFloat { CGFloat(fabs(x.native)) }
public func floor(_ x: CGFloat) -> CGFloat { CGFloat(floor(x.native)) }
public func ceil(_ x: CGFloat) -> CGFloat { CGFloat(ceil(x.native)) }
public func trunc(_ x: CGFloat) -> CGFloat { CGFloat(trunc(x.native)) }
public func round(_ x: CGFloat) -> CGFloat { CGFloat(round(x.native)) }
public func rint(_ x: CGFloat) -> CGFloat { CGFloat(rint(x.native)) }
public func nearbyint(_ x: CGFloat) -> CGFloat { CGFloat(nearbyint(x.native)) }
public func exp(_ x: CGFloat) -> CGFloat { CGFloat(exp(x.native)) }
public func log(_ x: CGFloat) -> CGFloat { CGFloat(log(x.native)) }
public func sin(_ x: CGFloat) -> CGFloat { CGFloat(sin(x.native)) }
public func cos(_ x: CGFloat) -> CGFloat { CGFloat(cos(x.native)) }
public func tan(_ x: CGFloat) -> CGFloat { CGFloat(tan(x.native)) }
public func asin(_ x: CGFloat) -> CGFloat { CGFloat(asin(x.native)) }
public func acos(_ x: CGFloat) -> CGFloat { CGFloat(acos(x.native)) }
public func atan(_ x: CGFloat) -> CGFloat { CGFloat(atan(x.native)) }
public func sinh(_ x: CGFloat) -> CGFloat { CGFloat(sinh(x.native)) }
public func cosh(_ x: CGFloat) -> CGFloat { CGFloat(cosh(x.native)) }
public func tanh(_ x: CGFloat) -> CGFloat { CGFloat(tanh(x.native)) }
public func asinh(_ x: CGFloat) -> CGFloat { CGFloat(asinh(x.native)) }
public func acosh(_ x: CGFloat) -> CGFloat { CGFloat(acosh(x.native)) }
public func atanh(_ x: CGFloat) -> CGFloat { CGFloat(atanh(x.native)) }
public func exp2(_ x: CGFloat) -> CGFloat { CGFloat(exp2(x.native)) }
public func expm1(_ x: CGFloat) -> CGFloat { CGFloat(expm1(x.native)) }
public func log2(_ x: CGFloat) -> CGFloat { CGFloat(log2(x.native)) }
public func log10(_ x: CGFloat) -> CGFloat { CGFloat(log10(x.native)) }
public func log1p(_ x: CGFloat) -> CGFloat { CGFloat(log1p(x.native)) }
public func cbrt(_ x: CGFloat) -> CGFloat { CGFloat(cbrt(x.native)) }
public func fmod(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(fmod(x.native, y.native)) }
public func remainder(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(remainder(x.native, y.native)) }
public func fmin(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(fmin(x.native, y.native)) }
public func fmax(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(fmax(x.native, y.native)) }
public func copysign(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(copysign(x.native, y.native)) }
public func fdim(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(fdim(x.native, y.native)) }
public func nextafter(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(nextafter(x.native, y.native)) }
public func pow(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(pow(x.native, y.native)) }
public func hypot(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat(hypot(x.native, y.native)) }
public func atan2(_ y: CGFloat, _ x: CGFloat) -> CGFloat { CGFloat(atan2(y.native, x.native)) }
public func fma(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CGFloat { CGFloat(fma(x.native, y.native, z.native)) }
public func modf(_ x: CGFloat) -> (CGFloat, CGFloat) { let (whole, rest) = modf(x.native); return (CGFloat(whole), CGFloat(rest)) }
public func frexp(_ x: CGFloat) -> (CGFloat, Int) { let (part, n) = frexp(x.native); return (CGFloat(part), n) }
public func ldexp(_ x: CGFloat, _ n: Int) -> CGFloat { CGFloat(ldexp(x.native, n)) }
public func scalbn(_ x: CGFloat, _ n: Int) -> CGFloat { CGFloat(scalbn(x.native, n)) }
public func ilogb(_ x: CGFloat) -> Int { ilogb(x.native) }
public func logb(_ x: CGFloat) -> CGFloat { CGFloat(logb(x.native)) }

// MARK: Shapes

@_foreign public struct CGPoint: Hashable, Codable, CustomDebugStringConvertible, Sendable {
    public var x: CGFloat, y: CGFloat
    public init() { (x, y) = (0, 0) }
    public init(x: CGFloat, y: CGFloat) { (self.x, self.y) = (x, y) }
    public func equalTo(_ b: CGPoint) -> Bool { self == b }
    public init(x: Double, y: Double) { (self.x, self.y) = (CGFloat(x), CGFloat(y)) }
    public init(x: Int, y: Int) { (self.x, self.y) = (CGFloat(x), CGFloat(y)) }
    public static var zero: CGPoint { CGPoint() }
    /// Coded as a list, `[x,y]`.
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (x, y) = (try all.decode(CGFloat.self), try all.decode(CGFloat.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(x); try all.encode(y) }
    public var debugDescription: String { "(\(x), \(y))" }
}
@_foreign public struct CGSize: Hashable, Codable, CustomDebugStringConvertible, Sendable {
    public var width: CGFloat, height: CGFloat
    public init() { (width, height) = (0, 0) }
    public init(width: CGFloat, height: CGFloat) { (self.width, self.height) = (width, height) }
    public func equalTo(_ b: CGSize) -> Bool { self == b }
    public init(width: Double, height: Double) { (self.width, self.height) = (CGFloat(width), CGFloat(height)) }
    public init(width: Int, height: Int) { (self.width, self.height) = (CGFloat(width), CGFloat(height)) }
    public static var zero: CGSize { CGSize() }
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (width, height) = (try all.decode(CGFloat.self), try all.decode(CGFloat.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(width); try all.encode(height) }
    public var debugDescription: String { "(\(width), \(height))" }
}
// As C makes them
public func CGPointMake(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
public func CGSizeMake(_ width: CGFloat, _ height: CGFloat) -> CGSize { CGSize(width: width, height: height) }
public func CGRectMake(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect { CGRect(x: x, y: y, width: width, height: height) }
public func CGVectorMake(_ dx: CGFloat, _ dy: CGFloat) -> CGVector { CGVector(dx: dx, dy: dy) }
public func CGRectGetMinX(_ r: CGRect) -> CGFloat { r.minX }
public func CGRectGetMidX(_ r: CGRect) -> CGFloat { r.midX }
public func CGRectGetMaxX(_ r: CGRect) -> CGFloat { r.maxX }
public func CGRectGetMinY(_ r: CGRect) -> CGFloat { r.minY }
public func CGRectGetMidY(_ r: CGRect) -> CGFloat { r.midY }
public func CGRectGetMaxY(_ r: CGRect) -> CGFloat { r.maxY }
public func CGRectGetWidth(_ r: CGRect) -> CGFloat { r.width }
public func CGRectGetHeight(_ r: CGRect) -> CGFloat { r.height }
public func CGRectStandardize(_ r: CGRect) -> CGRect { r.standardized }
public func CGRectIntegral(_ r: CGRect) -> CGRect { r.integral }
public func CGRectIsEmpty(_ r: CGRect) -> Bool { r.isEmpty }
public func CGRectIsNull(_ r: CGRect) -> Bool { r.isNull }
public func CGRectIsInfinite(_ r: CGRect) -> Bool { r.isInfinite }
public func CGRectUnion(_ a: CGRect, _ b: CGRect) -> CGRect { a.union(b) }
public func CGRectIntersection(_ a: CGRect, _ b: CGRect) -> CGRect { a.intersection(b) }
public func CGRectIntersectsRect(_ a: CGRect, _ b: CGRect) -> Bool { a.intersects(b) }
public func CGRectContainsRect(_ a: CGRect, _ b: CGRect) -> Bool { a.contains(b) }
public func CGRectContainsPoint(_ r: CGRect, _ p: CGPoint) -> Bool { r.contains(p) }
public func CGRectInset(_ r: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect { r.insetBy(dx: dx, dy: dy) }
public func CGRectOffset(_ r: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect { r.offsetBy(dx: dx, dy: dy) }
public func CGRectEqualToRect(_ a: CGRect, _ b: CGRect) -> Bool { a == b }
public func CGPointEqualToPoint(_ a: CGPoint, _ b: CGPoint) -> Bool { a == b }
public func CGSizeEqualToSize(_ a: CGSize, _ b: CGSize) -> Bool { a == b }
@_foreign public struct CGVector: Hashable, Codable, CustomDebugStringConvertible, Sendable {
    public var dx: CGFloat, dy: CGFloat
    public init() { (dx, dy) = (0, 0) }
    public init(dx: CGFloat, dy: CGFloat) { (self.dx, self.dy) = (dx, dy) }
    public init(dx: Double, dy: Double) { (self.dx, self.dy) = (CGFloat(dx), CGFloat(dy)) }
    public init(dx: Int, dy: Int) { (self.dx, self.dy) = (CGFloat(dx), CGFloat(dy)) }
    public static var zero: CGVector { CGVector() }
    public var debugDescription: String { "(\(dx), \(dy))" }
    public init(from decoder: any Decoder) throws { var all = try decoder.unkeyedContainer(); (dx, dy) = (try all.decode(CGFloat.self), try all.decode(CGFloat.self)) }
    public func encode(to encoder: any Encoder) throws { var all = encoder.unkeyedContainer(); try all.encode(dx); try all.encode(dy) }
}

@_foreign public enum CGRectEdge: UInt32, Sendable { case minXEdge, minYEdge, maxXEdge, maxYEdge }

@_foreign public struct CGRect: Hashable, Codable, CustomDebugStringConvertible, Sendable {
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
    public func equalTo(_ b: CGRect) -> Bool { self == b }
    public func intersects(_ b: CGRect) -> Bool {
        guard !isNull, !b.isNull else { return false }
        return min(maxX, b.maxX) > max(minX, b.minX) && min(maxY, b.maxY) > max(minY, b.minY)
    }
    public func contains(_ p: CGPoint) -> Bool { !isEmpty && p.x >= minX && p.x < maxX && p.y >= minY && p.y < maxY }
    /// By the edges, as a union's width may be off by the last digit.
    public func contains(_ b: CGRect) -> Bool { b.isNull || !isNull && b.minX >= minX && b.maxX <= maxX && b.minY >= minY && b.maxY <= maxY }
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
@_foreign public struct CGAffineTransform: Hashable, Codable, Sendable {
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
