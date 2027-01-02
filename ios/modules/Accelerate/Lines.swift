import Foundation

// The same as Swift says it: whole arrays go in and come out.

public protocol AccelerateBuffer<Element> { associatedtype Element; var count: Int { get }; func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R }
public protocol AccelerateMutableBuffer<Element>: AccelerateBuffer { mutating func withUnsafeMutableBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R }
extension Array: AccelerateMutableBuffer {}
extension ContiguousArray: AccelerateMutableBuffer {}
extension ArraySlice: AccelerateMutableBuffer {}
extension UnsafeBufferPointer: AccelerateBuffer { public func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R { try body(self) } }
extension UnsafeMutableBufferPointer: AccelerateMutableBuffer {
    public func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R { try body(UnsafeBufferPointer(self)) }
    public mutating func withUnsafeMutableBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R { try body(&self) }
}
/// `Float` and `Double`
public protocol vDSPNumber: BinaryFloatingPoint { static func _raise(_ v: Self, _ e: Self) -> Self; static func _log(_ v: Self) -> Self; static func _wave(_ v: Self) -> Self; static func _apply(_ v: Self, _ f: (Double) -> Double) -> Self }
extension Float: vDSPNumber { public static func _raise(_ v: Float, _ e: Float) -> Float { pow(v, e) }; public static func _log(_ v: Float) -> Float { log10(v) }; public static func _wave(_ v: Float) -> Float { cos(v) }; public static func _apply(_ v: Float, _ f: (Double) -> Double) -> Float { Float(f(Double(v))) } }
extension Double: vDSPNumber { public static func _raise(_ v: Double, _ e: Double) -> Double { pow(v, e) }; public static func _log(_ v: Double) -> Double { log10(v) }; public static func _wave(_ v: Double) -> Double { cos(v) }; public static func _apply(_ v: Double, _ f: (Double) -> Double) -> Double { f(v) } }

private func each<T: vDSPNumber, O>(_ a: some AccelerateBuffer<T>, _ f: (T) -> O) -> [O] { a.withUnsafeBufferPointer { a in a.map(f) } }
private func both<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>, _ f: (T, T) -> T) -> [T] {
    precondition(a.count == b.count)
    return a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in (0..<a.count).map { f(a[$0], b[$0]) } } }
}
private func put<T>(_ o: [T], _ r: inout some AccelerateMutableBuffer<T>) { precondition(r.count == o.count); r.withUnsafeMutableBufferPointer { r in for i in 0..<o.count { r[i] = o[i] } } }
private func fold<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ from: T, _ f: (T, T) -> T) -> T { a.withUnsafeBufferPointer { $0.reduce(from, f) } }

public enum vDSP {
    public static func add<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { $0 + $1 } }
    public static func add<T: vDSPNumber>(_ s: T, _ b: some AccelerateBuffer<T>) -> [T] { each(b) { $0 + s } }
    public static func add<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(add(a, b), &result) }
    public static func add<T: vDSPNumber>(_ s: T, _ b: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(add(s, b), &result) }
    public static func add<T: vDSPNumber>(multiplication m: (a: some AccelerateBuffer<T>, b: T), _ c: T) -> [T] { let (k, a) = (m.b, m.a); return each(a) { $0 * k + c } }
    public static func add<T: vDSPNumber>(multiplication m: (a: some AccelerateBuffer<T>, b: T), _ c: some AccelerateBuffer<T>) -> [T] { let (k, a) = (m.b, m.a); return both(a, c) { $0 * k + $1 } }
    public static func subtract<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { $0 - $1 } }
    public static func subtract<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(subtract(a, b), &result) }
    public static func multiply<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { $0 * $1 } }
    public static func multiply<T: vDSPNumber>(_ s: T, _ b: some AccelerateBuffer<T>) -> [T] { each(b) { $0 * s } }
    public static func multiply<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(multiply(a, b), &result) }
    public static func multiply<T: vDSPNumber>(_ s: T, _ b: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(multiply(s, b), &result) }
    public static func divide<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { $0 / $1 } }
    public static func divide<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ s: T) -> [T] { each(a) { $0 / s } }
    public static func divide<T: vDSPNumber>(_ s: T, _ b: some AccelerateBuffer<T>) -> [T] { each(b) { s / $0 } }
    public static func divide<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ s: T, result: inout some AccelerateMutableBuffer<T>) { put(divide(a, s), &result) }
    public static func absolute<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { abs($0) } }
    public static func absolute<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(absolute(a), &result) }
    public static func negative<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { -$0 } }
    public static func square<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { $0 * $0 } }
    public static func square<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(square(a), &result) }
    public static func hypot<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { ($0 * $0 + $1 * $1).squareRoot() } }
    public static func maximum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { max($0, $1) } }
    public static func minimum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> [T] { both(a, b) { min($0, $1) } }
    public static func clip<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, to r: ClosedRange<T>) -> [T] { each(a) { min(r.upperBound, max(r.lowerBound, $0)) } }
    public static func clip<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, to r: ClosedRange<T>, result: inout some AccelerateMutableBuffer<T>) { put(clip(a, to: r), &result) }

    public static func sum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { fold(a, 0) { $0 + $1 } }
    public static func sumOfSquares<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { fold(a, 0) { $0 + $1 * $1 } }
    public static func sumOfMagnitudes<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { fold(a, 0) { $0 + abs($1) } }
    public static func mean<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { sum(a) / T(a.count) }
    public static func meanMagnitude<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { sumOfMagnitudes(a) / T(a.count) }
    public static func meanSquare<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { sumOfSquares(a) / T(a.count) }
    public static func rootMeanSquare<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { meanSquare(a).squareRoot() }
    public static func standardDeviation<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { let m = mean(a); return (fold(a, 0) { $0 + ($1 - m) * ($1 - m) } / T(a.count)).squareRoot() }
    public static func maximum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { fold(a, -.infinity) { max($0, $1) } }
    public static func minimum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { fold(a, .infinity) { min($0, $1) } }
    public static func maximumMagnitude<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> T { fold(a, 0) { max($0, abs($1)) } }
    public static func indexOfMaximum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> (UInt, T) { let m = maximum(a); return (a.withUnsafeBufferPointer { UInt($0.firstIndex(of: m) ?? 0) }, m) }
    public static func indexOfMinimum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> (UInt, T) { let m = minimum(a); return (a.withUnsafeBufferPointer { UInt($0.firstIndex(of: m) ?? 0) }, m) }
    public static func dot<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> T { both(a, b) { $0 * $1 }.reduce(0, +) }
    public static func distanceSquared<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>) -> T { both(a, b) { ($0 - $1) * ($0 - $1) }.reduce(0, +) }
    public static func normalize<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { let m = mean(a), s = standardDeviation(a); return each(a) { ($0 - m) / s } }

    public static func ramp<T: vDSPNumber>(in r: ClosedRange<T>, count n: Int) -> [T] { (0..<n).map { r.lowerBound + (r.upperBound - r.lowerBound) * T($0) / T(max(1, n - 1)) } }
    public static func ramp<T: vDSPNumber>(withInitialValue a: T, increment d: T, count n: Int) -> [T] { (0..<n).map { a + d * T($0) } }
    public static func fill<T: vDSPNumber>(_ r: inout some AccelerateMutableBuffer<T>, with v: T) { put([T](repeating: v, count: r.count), &r) }
    public static func clear<T: vDSPNumber>(_ r: inout some AccelerateMutableBuffer<T>) { fill(&r, with: 0) }
    public static func reverse<T: vDSPNumber>(_ r: inout some AccelerateMutableBuffer<T>) { put(r.withUnsafeBufferPointer { $0.reversed() }, &r) }
    public static func linearInterpolate<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ b: some AccelerateBuffer<T>, using k: T) -> [T] { both(a, b) { $0 + ($1 - $0) * k } }
    public static func linearInterpolate<T: vDSPNumber>(elementsOf a: some AccelerateBuffer<T>, using at: some AccelerateBuffer<T>) -> [T] { a.withUnsafeBufferPointer { a in each(at) { t in let j = Int(t), f = t - T(j); return f == 0 ? a[j] : a[j] + f * (a[j + 1] - a[j]) } } }
    public static func downsample<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, decimationFactor step: Int, filter: some AccelerateBuffer<T>) -> [T] {
        let p = filter.count, n = (a.count - p) / step + 1
        return a.withUnsafeBufferPointer { a in filter.withUnsafeBufferPointer { f in (0..<n).map { k in (0..<p).reduce(T(0)) { $0 + a[k * step + $1] * f[$1] } } } }
    }
    public static func convolve<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, withKernel f: some AccelerateBuffer<T>) -> [T] { downsample(a, decimationFactor: 1, filter: f) }
    public static func convert<T: vDSPNumber>(amplitude a: some AccelerateBuffer<T>, toDecibels r: inout some AccelerateMutableBuffer<T>, zeroReference z: T) { put(amplitudeToDecibels(a, zeroReference: z), &r) }
    public static func convert<T: vDSPNumber>(power a: some AccelerateBuffer<T>, toDecibels r: inout some AccelerateMutableBuffer<T>, zeroReference z: T) { put(powerToDecibels(a, zeroReference: z), &r) }
    public static func amplitudeToDecibels<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, zeroReference z: T) -> [T] { each(a) { 20 * T._log($0 / z) } }
    public static func powerToDecibels<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, zeroReference z: T) -> [T] { each(a) { 10 * T._log($0 / z) } }
    public static func doubleToFloat(_ a: some AccelerateBuffer<Double>) -> [Float] { each(a) { Float($0) } }
    public static func floatToDouble(_ a: some AccelerateBuffer<Float>) -> [Double] { each(a) { Double($0) } }
    public static func integerToFloatingPoint<I: BinaryInteger, T: vDSPNumber>(_ a: some AccelerateBuffer<I>, floatingPointType: T.Type) -> [T] { a.withUnsafeBufferPointer { $0.map { T($0) } } }
    public enum RoundingMode: Sendable { case towardZero, towardNearestInteger }
    public static func floatingPointToInteger<T: vDSPNumber, I: BinaryInteger>(_ a: some AccelerateBuffer<T>, integerType: I.Type, rounding: RoundingMode) -> [I] { each(a) { I(rounding == .towardZero ? $0 : $0.rounded(.toNearestOrEven)) } }

    public enum ThresholdRule<T: vDSPNumber> { case clampToThreshold, signedConstant(T), zeroFill }
    public static func threshold<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, to least: T, with rule: ThresholdRule<T>) -> [T] {
        each(a) { v in switch rule { case .clampToThreshold: max(v, least); case .signedConstant(let c): v >= least ? c : -c; case .zeroFill: v >= least ? v : 0 } }
    }
    public static func threshold<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, to least: T, with rule: ThresholdRule<T>, result: inout some AccelerateMutableBuffer<T>) { put(threshold(a, to: least, with: rule), &result) }
    public static func countZeroCrossings<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> UInt { a.withUnsafeBufferPointer { a in UInt(a.indices.dropFirst().filter { a[$0].sign != a[$0 - 1].sign }.count) } }
    public struct IntegrationRule: Sendable { let n: Int; public static let runningSum = Self(n: 0), simpson = Self(n: 1), trapezoidal = Self(n: 2) }
    /// The first says nothing yet.
    public static func integrate<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, using rule: IntegrationRule, stepSize s: T = 1) -> [T] {
        a.withUnsafeBufferPointer { a in
            var o = [T](repeating: 0, count: a.count)
            for i in a.indices.dropFirst() {
                switch rule.n {
                case 0: o[i] = o[i - 1] + s * a[i]
                case 1 where i > 1: o[i] = o[i - 2] + s * (a[i - 2] + 4 * a[i - 1] + a[i]) / 3
                default: o[i] = o[i - 1] + s * (a[i - 1] + a[i]) / 2
                }
            }
            return o
        }
    }
    public static func slidingWindowSum<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, usingWindowLength n: Int) -> [T] { a.withUnsafeBufferPointer { a in a.count < n ? [] : (0...a.count - n).map { i in (i..<i + n).reduce(0) { $0 + a[$1] } } } }
    public enum WindowSequence: Sendable { case hanningNormalized, hanningDenormalized, hamming, blackman }
    public static func window<T: vDSPNumber>(ofType: T.Type, usingSequence s: WindowSequence, count n: Int, isHalfWindow half: Bool) -> [T] {
        (0..<n).map { k in
            // The second half is the first one again, or nothing.
            if half, k >= (n + 1) / 2 { return 0 }
            let x = 2 * Double.pi * Double(min(k, n - k)) / Double(n), c = T(cos(x))
            return switch s { case .hanningNormalized: T(0.6666666666666666.squareRoot()) * (1 - c); case .hanningDenormalized: (1 - c) / 2; case .hamming: T(54) / 100 - T(46) / 100 * c; case .blackman: T(42) / 100 + T(8) / 100 * T(cos(2 * x)) - c / 2 }
        }
    }
    public static func formWindow<T: vDSPNumber>(usingSequence s: WindowSequence, result: inout some AccelerateMutableBuffer<T>, isHalfWindow: Bool) { put(window(ofType: T.self, usingSequence: s, count: result.count, isHalfWindow: isHalfWindow), &result) }
}

public enum vForce {
    private static func all<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, _ f: (Double) -> Double) -> [T] { each(a) { T._apply($0, f) } }
    public static func sqrt<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { $0.squareRoot() } }
    public static func sqrt<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(sqrt(a), &result) }
    public static func rsqrt<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { 1 / $0.squareRoot() } }
    public static func rsqrt<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(rsqrt(a), &result) }
    public static func reciprocal<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { 1 / $0 } }
    public static func reciprocal<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(reciprocal(a), &result) }
    public static func floor<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { $0.rounded(.down) } }
    public static func floor<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(floor(a), &result) }
    public static func ceil<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { $0.rounded(.up) } }
    public static func ceil<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(ceil(a), &result) }
    public static func trunc<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { $0.rounded(.towardZero) } }
    public static func trunc<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(trunc(a), &result) }
    public static func nearestInteger<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { each(a) { $0.rounded(.toNearestOrEven) } }
    public static func nearestInteger<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(nearestInteger(a), &result) }
    public static func exp<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.exp($0) } }
    public static func exp<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(exp(a), &result) }
    public static func expm1<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.expm1($0) } }
    public static func expm1<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(expm1(a), &result) }
    public static func exp2<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.exp2($0) } }
    public static func exp2<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(exp2(a), &result) }
    public static func log<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.log($0) } }
    public static func log<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(log(a), &result) }
    public static func log1p<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.log1p($0) } }
    public static func log1p<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(log1p(a), &result) }
    public static func log2<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.log2($0) } }
    public static func log2<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(log2(a), &result) }
    public static func log10<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.log10($0) } }
    public static func log10<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(log10(a), &result) }
    public static func logb<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.logb($0) } }
    public static func logb<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(logb(a), &result) }
    public static func sin<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.sin($0) } }
    public static func sin<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(sin(a), &result) }
    public static func cos<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.cos($0) } }
    public static func cos<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(cos(a), &result) }
    public static func tan<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.tan($0) } }
    public static func tan<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(tan(a), &result) }
    public static func asin<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.asin($0) } }
    public static func asin<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(asin(a), &result) }
    public static func acos<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.acos($0) } }
    public static func acos<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(acos(a), &result) }
    public static func atan<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.atan($0) } }
    public static func atan<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(atan(a), &result) }
    public static func sinh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.sinh($0) } }
    public static func sinh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(sinh(a), &result) }
    public static func cosh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.cosh($0) } }
    public static func cosh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(cosh(a), &result) }
    public static func tanh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.tanh($0) } }
    public static func tanh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(tanh(a), &result) }
    public static func asinh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.asinh($0) } }
    public static func asinh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(asinh(a), &result) }
    public static func acosh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.acosh($0) } }
    public static func acosh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(acosh(a), &result) }
    public static func atanh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.atanh($0) } }
    public static func atanh<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(atanh(a), &result) }
    public static func sinPi<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.sin($0 * .pi) } }
    public static func sinPi<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(sinPi(a), &result) }
    public static func cosPi<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.cos($0 * .pi) } }
    public static func cosPi<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(cosPi(a), &result) }
    public static func tanPi<T: vDSPNumber>(_ a: some AccelerateBuffer<T>) -> [T] { all(a) { Foundation.tan($0 * .pi) } }
    public static func tanPi<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(tanPi(a), &result) }
    public static func pow<T: vDSPNumber>(bases: some AccelerateBuffer<T>, exponents: some AccelerateBuffer<T>) -> [T] { both(bases, exponents) { T._raise($0, $1) } }
    public static func pow<T: vDSPNumber>(bases: some AccelerateBuffer<T>, exponents: some AccelerateBuffer<T>, result: inout some AccelerateMutableBuffer<T>) { put(pow(bases: bases, exponents: exponents), &result) }
    public static func atan2<T: vDSPNumber>(x: some AccelerateBuffer<T>, y: some AccelerateBuffer<T>) -> [T] { both(y, x) { y, x in T._apply(y) { Foundation.atan2($0, Double(x)) } } }
    public static func copysign<T: vDSPNumber>(magnitudes: some AccelerateBuffer<T>, signs: some AccelerateBuffer<T>) -> [T] { both(magnitudes, signs) { T(signOf: $1, magnitudeOf: $0) } }
    public static func truncatingRemainder<T: vDSPNumber>(dividends: some AccelerateBuffer<T>, divisors: some AccelerateBuffer<T>) -> [T] { both(dividends, divisors) { $0.truncatingRemainder(dividingBy: $1) } }
    public static func remainder<T: vDSPNumber>(dividends: some AccelerateBuffer<T>, divisors: some AccelerateBuffer<T>) -> [T] { both(dividends, divisors) { $0.remainder(dividingBy: $1) } }
    public static func sincos<T: vDSPNumber>(_ a: some AccelerateBuffer<T>, sinResult: inout some AccelerateMutableBuffer<T>, cosResult: inout some AccelerateMutableBuffer<T>) { put(sin(a), &sinResult); put(cos(a), &cosResult) }
}
