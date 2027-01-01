// What C has for numbers. On Apple's systems it is there for whoever imports Foundation.

#if canImport(Glibc)
// Where there is a C library, its own, so that they come once to who imports both.
@_exported import Glibc
#else
public func sqrt(_ x: Double) -> Double { x.squareRoot() }
public func floor(_ x: Double) -> Double { x.rounded(.down) }
public func ceil(_ x: Double) -> Double { x.rounded(.up) }
public func trunc(_ x: Double) -> Double { x.rounded(.towardZero) }
public func round(_ x: Double) -> Double { x.rounded(.toNearestOrAwayFromZero) }
public func rint(_ x: Double) -> Double { x.rounded(.toNearestOrEven) }
public func lround(_ x: Double) -> Int { Int(x.rounded(.toNearestOrAwayFromZero)) }
public func fabs(_ x: Double) -> Double { x.magnitude }
public func fmin(_ x: Double, _ y: Double) -> Double { Double.minimum(x, y) }
public func fmax(_ x: Double, _ y: Double) -> Double { Double.maximum(x, y) }
public func fmod(_ x: Double, _ y: Double) -> Double { x.truncatingRemainder(dividingBy: y) }
public func modf(_ x: Double) -> (Double, Double) { let whole = x.rounded(.towardZero); return (whole, x.isInfinite ? 0 : x - whole) }
public func hypot(_ x: Double, _ y: Double) -> Double { hypot(CGFloat(x), CGFloat(y)).native }
public func pow(_ x: Double, _ y: Double) -> Double { _native_pow(x, y) }
public func exp(_ x: Double) -> Double { _native_exp(x) }
public func exp2(_ x: Double) -> Double { _native_pow(2, x) }
public func log(_ x: Double) -> Double { _native_log(x) }
public func log2(_ x: Double) -> Double { log2(CGFloat(x)).native }
public func log10(_ x: Double) -> Double { log10(CGFloat(x)).native }
public func sin(_ x: Double) -> Double { _native_sin(x) }
public func cos(_ x: Double) -> Double { _native_cos(x) }
public func tan(_ x: Double) -> Double { _native_sin(x) / _native_cos(x) }
public func atan2(_ y: Double, _ x: Double) -> Double { _native_atan2(y, x) }
public func atan(_ x: Double) -> Double { _native_atan2(x, 1) }
public func asin(_ x: Double) -> Double { asin(CGFloat(x)).native }
public func acos(_ x: Double) -> Double { acos(CGFloat(x)).native }

public func sqrt(_ x: Float) -> Float { x.squareRoot() }
public func floor(_ x: Float) -> Float { x.rounded(.down) }
public func ceil(_ x: Float) -> Float { x.rounded(.up) }
public func round(_ x: Float) -> Float { x.rounded(.toNearestOrAwayFromZero) }
public func pow(_ x: Float, _ y: Float) -> Float { Float(_native_pow(Double(x), Double(y))) }
public func exp(_ x: Float) -> Float { Float(_native_exp(Double(x))) }
public func log(_ x: Float) -> Float { Float(_native_log(Double(x))) }
public func log10(_ x: Float) -> Float { Float(log10(Double(x))) }
public func sin(_ x: Float) -> Float { Float(_native_sin(Double(x))) }
public func cos(_ x: Float) -> Float { Float(_native_cos(Double(x))) }
public func atan2(_ y: Float, _ x: Float) -> Float { Float(_native_atan2(Double(y), Double(x))) }
#endif
