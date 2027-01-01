// What C has for numbers, by the names that it has there, for `Double` and `Float`. Foundation has the
// same for `CGFloat`.

@_native("rt.math") func _math(_ what: Int, _ x: Double, _ y: Double) -> Double

// MARK: of any real number, as Swift's own say it

public func sqrt<T: FloatingPoint>(_ x: T) -> T { x.squareRoot() }
public func fabs<T: FloatingPoint>(_ x: T) -> T { x.magnitude }
public func floor<T: FloatingPoint>(_ x: T) -> T { x.rounded(.down) }
public func ceil<T: FloatingPoint>(_ x: T) -> T { x.rounded(.up) }
public func trunc<T: FloatingPoint>(_ x: T) -> T { x.rounded(.towardZero) }
public func round<T: FloatingPoint>(_ x: T) -> T { x.rounded(.toNearestOrAwayFromZero) }
public func fmod<T: FloatingPoint>(_ x: T, _ y: T) -> T { x.truncatingRemainder(dividingBy: y) }
public func remainder<T: FloatingPoint>(_ x: T, _ y: T) -> T { x.remainder(dividingBy: y) }
public func fma<T: FloatingPoint>(_ x: T, _ y: T, _ z: T) -> T { z.addingProduct(x, y) }
public func modf<T: FloatingPoint>(_ x: T) -> (T, T) { let whole = x.rounded(.towardZero); return (whole, x.isFinite ? x - whole : 0) }
public func frexp<T: BinaryFloatingPoint>(_ x: T) -> (T, Int) { if x == 0 || !x.isFinite { return (x, 0) }; return (x.significand / 2, Int(x.exponent) + 1) }
public func scalbn<T: FloatingPoint>(_ x: T, _ n: Int) -> T { T(sign: .plus, exponent: T.Exponent(n), significand: x) }
public func ilogb<T: FloatingPoint>(_ x: T) -> Int { x == 0 || x.isNaN ? -2147483648 : (x.isInfinite ? 2147483647 : Int(x.exponent)) }

// MARK: Double

public func sqrt(_ x: Double) -> Double { x.squareRoot() }
public func fabs(_ x: Double) -> Double { x.magnitude }
public func floor(_ x: Double) -> Double { x.rounded(.down) }
public func ceil(_ x: Double) -> Double { x.rounded(.up) }
public func trunc(_ x: Double) -> Double { x.rounded(.towardZero) }
public func round(_ x: Double) -> Double { x.rounded(.toNearestOrAwayFromZero) }
public func rint(_ x: Double) -> Double { x.rounded(.toNearestOrEven) }
public func nearbyint(_ x: Double) -> Double { x.rounded(.toNearestOrEven) }
public func fmod(_ x: Double, _ y: Double) -> Double { x.truncatingRemainder(dividingBy: y) }
public func remainder(_ x: Double, _ y: Double) -> Double { x.remainder(dividingBy: y) }
public func fmin(_ x: Double, _ y: Double) -> Double { Double.minimum(x, y) }
public func fmax(_ x: Double, _ y: Double) -> Double { Double.maximum(x, y) }
public func copysign(_ x: Double, _ y: Double) -> Double { Double(signOf: y, magnitudeOf: x) }
public func fdim(_ x: Double, _ y: Double) -> Double { x.isNaN || y.isNaN ? x + y : (x > y ? x - y : 0) }
public func nextafter(_ x: Double, _ y: Double) -> Double { _next(x, y) }
public func exp(_ x: Double) -> Double { _math(1, x, 0) }
public func log(_ x: Double) -> Double { _math(2, x, 0) }
public func sin(_ x: Double) -> Double { _math(3, x, 0) }
public func cos(_ x: Double) -> Double { _math(4, x, 0) }
public func tan(_ x: Double) -> Double { _math(6, x, 0) }
public func asin(_ x: Double) -> Double { _math(7, x, 0) }
public func acos(_ x: Double) -> Double { _math(8, x, 0) }
public func atan(_ x: Double) -> Double { _math(9, x, 0) }
public func sinh(_ x: Double) -> Double { _math(10, x, 0) }
public func cosh(_ x: Double) -> Double { _math(11, x, 0) }
public func tanh(_ x: Double) -> Double { _math(12, x, 0) }
public func asinh(_ x: Double) -> Double { _math(13, x, 0) }
public func acosh(_ x: Double) -> Double { _math(14, x, 0) }
public func atanh(_ x: Double) -> Double { _math(15, x, 0) }
public func exp2(_ x: Double) -> Double { _math(16, x, 0) }
public func expm1(_ x: Double) -> Double { _math(17, x, 0) }
public func log2(_ x: Double) -> Double { _math(18, x, 0) }
public func log10(_ x: Double) -> Double { _math(19, x, 0) }
public func log1p(_ x: Double) -> Double { _math(20, x, 0) }
public func cbrt(_ x: Double) -> Double { _math(21, x, 0) }
public func pow(_ x: Double, _ y: Double) -> Double { _math(0, x, y) }
public func atan2(_ y: Double, _ x: Double) -> Double { _math(5, y, x) }
public func hypot(_ x: Double, _ y: Double) -> Double { _math(22, x, y) }
/// A row of numbers near the middle, and far out a fraction of fractions.
public func erf(_ x: Double) -> Double {
    if x.isNaN { return x }
    if abs(x) > 2.5 { return x < 0 ? erfc(-x) - 1 : 1 - erfc(x) }
    var sum = x, term = x, n = 0.0
    repeat { n += 1; term *= -x * x / n; sum += term / (2 * n + 1) } while abs(term) > 1e-17 * abs(sum)
    return sum * 1.1283791670955126
}
public func erfc(_ x: Double) -> Double {
    if x < 2.5 || x.isNaN { return 1 - erf(x) }
    if x > 27 { return 0 }
    var f = x
    for k in stride(from: 60.0, to: 0, by: -1) { f = x + k / 2 / f }
    return exp(-x * x) / f * 0.5641895835477563
}
public func fma(_ x: Double, _ y: Double, _ z: Double) -> Double { z.addingProduct(x, y) }
public var FLT_RADIX: Int { 2 }
public var FLT_MANT_DIG: Int { 24 }
public var FLT_MIN_EXP: Int { -125 }
public var FLT_MAX_EXP: Int { 128 }
public var DBL_MANT_DIG: Int { 53 }
public var DBL_MIN_EXP: Int { -1021 }
public var DBL_MAX_EXP: Int { 1024 }
public func modf(_ x: Double) -> (Double, Double) { let whole = x.rounded(.towardZero); return (whole, x.isFinite ? x - whole : 0) }
public func frexp(_ x: Double) -> (Double, Int) { if x == 0 || !x.isFinite { return (x, 0) }; return (x.significand / 2, Int(x.exponent) + 1) }
public func modf(_ x: Double, _ whole: UnsafeMutablePointer<Double>!) -> Double { let (w, rest): (Double, Double) = modf(x); whole.pointee = w; return rest }
public func frexp(_ x: Double, _ n: UnsafeMutablePointer<Int32>!) -> Double { let (y, e): (Double, Int) = frexp(x); n.pointee = Int32(e); return y }
public func scalbn(_ x: Double, _ n: Int32) -> Double { scalbn(x, Int(n)) }
public func ldexp(_ x: Double, _ n: Int) -> Double { Double(sign: .plus, exponent: n, significand: x) }
public func scalbn(_ x: Double, _ n: Int) -> Double { Double(sign: .plus, exponent: n, significand: x) }
public func ilogb(_ x: Double) -> Int { x == 0 ? -2147483648 : (x.isNaN ? -2147483648 : (x.isInfinite ? 2147483647 : Int(x.exponent))) }
public func logb(_ x: Double) -> Double { x == 0 ? -Double.infinity : (x.isNaN ? x : (x.isInfinite ? .infinity : Double(x.exponent))) }
public func remquo(_ x: Double, _ y: Double) -> (Double, Int) { let rest = x.remainder(dividingBy: y); let n = ((x - rest) / y).rounded(.toNearestOrEven); let low = Int(n.magnitude.truncatingRemainder(dividingBy: 128)); return (rest, n.sign == .minus ? 0 - low : low) }
func _next(_ x: Double, _ y: Double) -> Double { x.isNaN || y.isNaN ? x + y : (x == y ? y : (y > x ? x.nextUp : x.nextDown)) }
public func lround(_ x: Double) -> Int { _whole(x.rounded(.toNearestOrAwayFromZero)) }
public func llround(_ x: Double) -> Int64 { _whole(x.rounded(.toNearestOrAwayFromZero)) }
public func lrint(_ x: Double) -> Int { _whole(x.rounded(.toNearestOrEven)) }
public func llrint(_ x: Double) -> Int64 { _whole(x.rounded(.toNearestOrEven)) }

// MARK: Float

public func sqrt(_ x: Float) -> Float { x.squareRoot() }
public func fabs(_ x: Float) -> Float { x.magnitude }
public func floor(_ x: Float) -> Float { x.rounded(.down) }
public func ceil(_ x: Float) -> Float { x.rounded(.up) }
public func trunc(_ x: Float) -> Float { x.rounded(.towardZero) }
public func round(_ x: Float) -> Float { x.rounded(.toNearestOrAwayFromZero) }
public func rint(_ x: Float) -> Float { x.rounded(.toNearestOrEven) }
public func nearbyint(_ x: Float) -> Float { x.rounded(.toNearestOrEven) }
public func fmod(_ x: Float, _ y: Float) -> Float { x.truncatingRemainder(dividingBy: y) }
public func remainder(_ x: Float, _ y: Float) -> Float { x.remainder(dividingBy: y) }
public func fmin(_ x: Float, _ y: Float) -> Float { Float.minimum(x, y) }
public func fmax(_ x: Float, _ y: Float) -> Float { Float.maximum(x, y) }
public func copysign(_ x: Float, _ y: Float) -> Float { Float(signOf: y, magnitudeOf: x) }
public func fdim(_ x: Float, _ y: Float) -> Float { x.isNaN || y.isNaN ? x + y : (x > y ? x - y : 0) }
public func nextafter(_ x: Float, _ y: Float) -> Float { _next(x, y) }
public func exp(_ x: Float) -> Float { Float(_math(1, Double(x), 0)) }
public func log(_ x: Float) -> Float { Float(_math(2, Double(x), 0)) }
public func sin(_ x: Float) -> Float { Float(_math(3, Double(x), 0)) }
public func cos(_ x: Float) -> Float { Float(_math(4, Double(x), 0)) }
public func tan(_ x: Float) -> Float { Float(_math(6, Double(x), 0)) }
public func asin(_ x: Float) -> Float { Float(_math(7, Double(x), 0)) }
public func acos(_ x: Float) -> Float { Float(_math(8, Double(x), 0)) }
public func atan(_ x: Float) -> Float { Float(_math(9, Double(x), 0)) }
public func sinh(_ x: Float) -> Float { Float(_math(10, Double(x), 0)) }
public func cosh(_ x: Float) -> Float { Float(_math(11, Double(x), 0)) }
public func tanh(_ x: Float) -> Float { Float(_math(12, Double(x), 0)) }
public func asinh(_ x: Float) -> Float { Float(_math(13, Double(x), 0)) }
public func acosh(_ x: Float) -> Float { Float(_math(14, Double(x), 0)) }
public func atanh(_ x: Float) -> Float { Float(_math(15, Double(x), 0)) }
public func exp2(_ x: Float) -> Float { Float(_math(16, Double(x), 0)) }
public func expm1(_ x: Float) -> Float { Float(_math(17, Double(x), 0)) }
public func log2(_ x: Float) -> Float { Float(_math(18, Double(x), 0)) }
public func log10(_ x: Float) -> Float { Float(_math(19, Double(x), 0)) }
public func log1p(_ x: Float) -> Float { Float(_math(20, Double(x), 0)) }
public func cbrt(_ x: Float) -> Float { Float(_math(21, Double(x), 0)) }
public func pow(_ x: Float, _ y: Float) -> Float { Float(_math(0, Double(x), Double(y))) }
public func atan2(_ y: Float, _ x: Float) -> Float { Float(_math(5, Double(y), Double(x))) }
public func hypot(_ x: Float, _ y: Float) -> Float { Float(_math(22, Double(x), Double(y))) }
public func erf(_ x: Float) -> Float { Float(erf(Double(x))) }
public func erfc(_ x: Float) -> Float { Float(erfc(Double(x))) }
public func fma(_ x: Float, _ y: Float, _ z: Float) -> Float { z.addingProduct(x, y) }
public func modf(_ x: Float) -> (Float, Float) { let whole = x.rounded(.towardZero); return (whole, x.isFinite ? x - whole : 0) }
public func frexp(_ x: Float) -> (Float, Int) { if x == 0 || !x.isFinite { return (x, 0) }; return (x.significand / 2, Int(x.exponent) + 1) }
public func ldexp(_ x: Float, _ n: Int) -> Float { Float(sign: .plus, exponent: n, significand: x) }
public func scalbn(_ x: Float, _ n: Int) -> Float { Float(sign: .plus, exponent: n, significand: x) }
public func ilogb(_ x: Float) -> Int { x == 0 ? -2147483648 : (x.isNaN ? -2147483648 : (x.isInfinite ? 2147483647 : Int(x.exponent))) }
public func logb(_ x: Float) -> Float { x == 0 ? -Float.infinity : (x.isNaN ? x : (x.isInfinite ? .infinity : Float(x.exponent))) }
public func remquo(_ x: Float, _ y: Float) -> (Float, Int) { let rest = x.remainder(dividingBy: y); let n = ((x - rest) / y).rounded(.toNearestOrEven); let low = Int(n.magnitude.truncatingRemainder(dividingBy: 128)); return (rest, n.sign == .minus ? 0 - low : low) }
func _next(_ x: Float, _ y: Float) -> Float { x.isNaN || y.isNaN ? x + y : (x == y ? y : (y > x ? x.nextUp : x.nextDown)) }
public func lroundf(_ x: Float) -> Int { _whole(Double(x.rounded(.toNearestOrAwayFromZero))) }
public func llroundf(_ x: Float) -> Int64 { _whole(Double(x.rounded(.toNearestOrAwayFromZero))) }
public func lrintf(_ x: Float) -> Int { _whole(Double(x.rounded(.toNearestOrEven))) }
public func llrintf(_ x: Float) -> Int64 { _whole(Double(x.rounded(.toNearestOrEven))) }

// MARK: The names of C for `Float`

public func sqrtf(_ x: Float) -> Float { sqrt(x) }
public func fabsf(_ x: Float) -> Float { fabs(x) }
public func floorf(_ x: Float) -> Float { floor(x) }
public func ceilf(_ x: Float) -> Float { ceil(x) }
public func truncf(_ x: Float) -> Float { trunc(x) }
public func roundf(_ x: Float) -> Float { round(x) }
public func rintf(_ x: Float) -> Float { rint(x) }
public func nearbyintf(_ x: Float) -> Float { nearbyint(x) }
public func expf(_ x: Float) -> Float { exp(x) }
public func logf(_ x: Float) -> Float { log(x) }
public func sinf(_ x: Float) -> Float { sin(x) }
public func cosf(_ x: Float) -> Float { cos(x) }
public func tanf(_ x: Float) -> Float { tan(x) }
public func asinf(_ x: Float) -> Float { asin(x) }
public func acosf(_ x: Float) -> Float { acos(x) }
public func atanf(_ x: Float) -> Float { atan(x) }
public func sinhf(_ x: Float) -> Float { sinh(x) }
public func coshf(_ x: Float) -> Float { cosh(x) }
public func tanhf(_ x: Float) -> Float { tanh(x) }
public func asinhf(_ x: Float) -> Float { asinh(x) }
public func acoshf(_ x: Float) -> Float { acosh(x) }
public func atanhf(_ x: Float) -> Float { atanh(x) }
public func exp2f(_ x: Float) -> Float { exp2(x) }
public func expm1f(_ x: Float) -> Float { expm1(x) }
public func log2f(_ x: Float) -> Float { log2(x) }
public func log10f(_ x: Float) -> Float { log10(x) }
public func log1pf(_ x: Float) -> Float { log1p(x) }
public func cbrtf(_ x: Float) -> Float { cbrt(x) }
public func fmodf(_ x: Float, _ y: Float) -> Float { fmod(x, y) }
public func remainderf(_ x: Float, _ y: Float) -> Float { remainder(x, y) }
public func fminf(_ x: Float, _ y: Float) -> Float { fmin(x, y) }
public func fmaxf(_ x: Float, _ y: Float) -> Float { fmax(x, y) }
public func copysignf(_ x: Float, _ y: Float) -> Float { copysign(x, y) }
public func fdimf(_ x: Float, _ y: Float) -> Float { fdim(x, y) }
public func nextafterf(_ x: Float, _ y: Float) -> Float { nextafter(x, y) }
public func powf(_ x: Float, _ y: Float) -> Float { pow(x, y) }
public func atan2f(_ x: Float, _ y: Float) -> Float { atan2(x, y) }
public func hypotf(_ x: Float, _ y: Float) -> Float { hypot(x, y) }
public func fmaf(_ x: Float, _ y: Float, _ z: Float) -> Float { fma(x, y, z) }
public func ldexpf(_ x: Float, _ n: Int32) -> Float { ldexp(x, Int(n)) }

// What doesn't fit is the smallest number, as on the machine.
func _whole(_ x: Double) -> Int { Int(exactly: x) ?? Int.min }
func _whole(_ x: Double) -> Int64 { Int64(exactly: x) ?? Int64.min }

public let M_E = 2.71828182845904523536
public let M_LOG2E = 1.44269504088896340736
public let M_LOG10E = 0.434294481903251827651
public let M_LN2 = 0.693147180559945309417
public let M_LN10 = 2.30258509299404568402
public let M_PI = 3.14159265358979323846
public let M_PI_2 = 1.57079632679489661923
public let M_PI_4 = 0.785398163397448309616
public let M_1_PI = 0.318309886183790671538
public let M_2_PI = 0.636619772367581343076
public let M_2_SQRTPI = 1.12837916709551257390
public let M_SQRT2 = 1.41421356237309504880
public let M_SQRT1_2 = 0.707106781186547524401
public let HUGE_VAL = Double.infinity
public let MAXFLOAT = Float.greatestFiniteMagnitude
