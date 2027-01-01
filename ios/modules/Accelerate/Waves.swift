import Foundation

// What waves a line of numbers is made of, and back.

public typealias FFTSetup = OpaquePointer
public typealias FFTSetupD = OpaquePointer
public typealias FFTDirection = Int32
public typealias FFTRadix = Int32
public let kFFTDirection_Forward = 1, kFFTDirection_Inverse = -1, FFT_FORWARD = 1, FFT_INVERSE = -1, kFFTRadix2 = 0, kFFTRadix3 = 1, kFFTRadix5 = 2, FFT_RADIX2 = 0, FFT_RADIX3 = 1, FFT_RADIX5 = 2

public struct DSPComplex: Sendable { public var real: Float, imag: Float; public init() { (real, imag) = (0, 0) }; public init(real: Float, imag: Float) { (self.real, self.imag) = (real, imag) } }
public struct DSPDoubleComplex: Sendable { public var real: Double, imag: Double; public init() { (real, imag) = (0, 0) }; public init(real: Double, imag: Double) { (self.real, self.imag) = (real, imag) } }
public struct DSPSplitComplex: vDSP_FourierTransformable { public var realp: UnsafeMutablePointer<Float>, imagp: UnsafeMutablePointer<Float>; public init(realp: UnsafeMutablePointer<Float>, imagp: UnsafeMutablePointer<Float>) { (self.realp, self.imagp) = (realp, imagp) } }
public struct DSPDoubleSplitComplex: vDSP_FourierTransformable { public var realp: UnsafeMutablePointer<Double>, imagp: UnsafeMutablePointer<Double>; public init(realp: UnsafeMutablePointer<Double>, imagp: UnsafeMutablePointer<Double>) { (self.realp, self.imagp) = (realp, imagp) } }
public protocol vDSP_FourierTransformable { associatedtype Number: BinaryFloatingPoint; var realp: UnsafeMutablePointer<Number> { get }; var imagp: UnsafeMutablePointer<Number> { get } }

/// The turns that waves of a length are made with.
final class Turns<T: BinaryFloatingPoint> {
    let count: Int, c: [T], s: [T]
    init(_ n: Int) { count = n; c = (0..<max(1, n)).map { T(cos(2 * Double.pi * Double($0) / Double(n))) }; s = (0..<max(1, n)).map { T(sin(2 * Double.pi * Double($0) / Double(n))) } }
    /// By halves, or by whatever else divides the length. Nothing is scaled. `back`: turns go the other way.
    func waves(_ re: inout [T], _ im: inout [T], back: Bool) {
        let n = re.count, step = count / n
        if n & (n - 1) != 0 { mixed(&re, &im, back); return }
        var j = 0
        for i in 1..<max(1, n) { var bit = n >> 1; while j & bit != 0 { j ^= bit; bit >>= 1 }; j |= bit; if i < j { re.swapAt(i, j); im.swapAt(i, j) } }
        re.withUnsafeMutableBufferPointer { re in im.withUnsafeMutableBufferPointer { im in
            var half = 1
            while half < n {
                let by = n / (2 * half) * step
                for k in 0..<half {
                    let wr = c[k * by], wi = back ? s[k * by] : -s[k * by]
                    var a = k
                    while a < n { let b = a + half, x = re[b] * wr - im[b] * wi, y = re[b] * wi + im[b] * wr; (re[b], im[b]) = (re[a] - x, im[a] - y); re[a] += x; im[a] += y; a += 2 * half }
                }
                half *= 2
            }
        } }
    }
    private func mixed(_ re: inout [T], _ im: inout [T], _ back: Bool) {
        let n = re.count, p = [2, 3, 5].first { n % $0 == 0 } ?? n, m = n / p
        if n == 1 { return }
        let parts = (0..<p).map { r in var a = (0..<m).map { re[$0 * p + r] }, b = (0..<m).map { im[$0 * p + r] }; if m > 1 { waves(&a, &b, back: back) }; return (a, b) }
        for k in 0..<n {
            var x: T = 0, y: T = 0
            for r in 0..<p { let t = k * r % n * (count / n), wr = c[t], wi = back ? s[t] : -s[t], a = parts[r].0[k % m], b = parts[r].1[k % m]; x += a * wr - b * wi; y += a * wi + b * wr }
            (re[k], im[k]) = (x, y)
        }
    }
}
private func held<T>(_ s: OpaquePointer, _: T.Type) -> Turns<T> { Unmanaged<Turns<T>>.fromOpaque(UnsafeRawPointer(s)).takeUnretainedValue() }
private func hold<T>(_ t: Turns<T>) -> OpaquePointer { OpaquePointer(Unmanaged.passRetained(t).toOpaque()) }

private func whole<S: vDSP_FourierTransformable>(_ t: Turns<S.Number>, _ a: S, _ ia: Int, _ o: S, _ io: Int, _ n: Int, back: Bool) {
    var re = (0..<n).map { a.realp[$0 * ia] }, im = (0..<n).map { a.imagp[$0 * ia] }
    t.waves(&re, &im, back: back)
    for k in 0..<n { o.realp[k * io] = re[k]; o.imagp[k * io] = im[k] }
}
/// Numbers without a second part, the even ones as the first parts and the odd ones as the second. Half of the waves say all; the highest lies where the second part of the lowest would.
private func real<S: vDSP_FourierTransformable>(_ t: Turns<S.Number>, _ a: S, _ ia: Int, _ o: S, _ io: Int, _ n: Int, back: Bool) {
    let h = n / 2, step = t.count / n
    var re = (0..<h).map { a.realp[$0 * ia] }, im = (0..<h).map { a.imagp[$0 * ia] }
    /// The even ones and the odd ones were mixed into one line of numbers with two parts, and come apart by what lies opposite.
    func parts() {
        (re[0], im[0]) = (re[0] + im[0], re[0] - im[0])
        for k in stride(from: 1, through: h / 2, by: 1) {
            let j = h - k, c = t.c[k * step], s = t.s[k * step], er = re[k] + re[j], ei = im[k] - im[j], dr = re[k] - re[j], di = im[k] + im[j]
            if back { let x = c * dr - s * di, y = c * di + s * dr; (re[k], im[k], re[j], im[j]) = (er - y, ei + x, er + y, x - ei) } else {
                let x = c * di - s * dr, y = -c * dr - s * di
                (re[k], im[k], re[j], im[j]) = ((er + x) / 2, (ei + y) / 2, (er - x) / 2, (y - ei) / 2)
            }
        }
    }
    if back { parts(); t.waves(&re, &im, back: true) } else { t.waves(&re, &im, back: false); parts(); for k in 0..<h { re[k] *= 2; im[k] *= 2 } }
    for k in 0..<h { o.realp[k * io] = re[k]; o.imagp[k * io] = im[k] }
}

public func vDSP_create_fftsetup(_ n: vDSP_Length, _ radix: FFTRadix) -> FFTSetup? { radix == 0 ? hold(Turns<Float>(1 << Int(n))) : hold(Turns<Float>((radix == 1 ? 3 : 5) << Int(n))) }
public func vDSP_create_fftsetupD(_ n: vDSP_Length, _ radix: FFTRadix) -> FFTSetupD? { radix == 0 ? hold(Turns<Double>(1 << Int(n))) : hold(Turns<Double>((radix == 1 ? 3 : 5) << Int(n))) }
public func vDSP_destroy_fftsetup(_ s: FFTSetup?) { if let s { Unmanaged<Turns<Float>>.fromOpaque(UnsafeRawPointer(s)).release() } }
public func vDSP_destroy_fftsetupD(_ s: FFTSetupD?) { if let s { Unmanaged<Turns<Double>>.fromOpaque(UnsafeRawPointer(s)).release() } }
public func vDSP_fft_zip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ i: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { whole(held(s, Float.self), c.pointee, i, c.pointee, i, 1 << Int(n), back: d < 0) }
public func vDSP_fft_zipD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ i: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { whole(held(s, Double.self), c.pointee, i, c.pointee, i, 1 << Int(n), back: d < 0) }
public func vDSP_fft_zop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { whole(held(s, Float.self), a.pointee, ia, c.pointee, ic, 1 << Int(n), back: d < 0) }
public func vDSP_fft_zopD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { whole(held(s, Double.self), a.pointee, ia, c.pointee, ic, 1 << Int(n), back: d < 0) }
public func vDSP_fft_zrip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ i: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { real(held(s, Float.self), c.pointee, i, c.pointee, i, 1 << Int(n), back: d < 0) }
public func vDSP_fft_zripD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ i: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { real(held(s, Double.self), c.pointee, i, c.pointee, i, 1 << Int(n), back: d < 0) }
public func vDSP_fft_zrop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ n: vDSP_Length, _ d: FFTDirection) { real(held(s, Float.self), a.pointee, ia, c.pointee, ic, 1 << Int(n), back: d < 0) }

// MARK: Two parts of each number

/// Steps of what lies as pairs are counted in halves of them.
public func vDSP_ctoz(_ c: UnsafePointer<DSPComplex>, _ ic: vDSP_Stride, _ z: UnsafePointer<DSPSplitComplex>, _ iz: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { let v = c[k * ic / 2]; z.pointee.realp[k * iz] = v.real; z.pointee.imagp[k * iz] = v.imag } }
public func vDSP_ztoc(_ z: UnsafePointer<DSPSplitComplex>, _ iz: vDSP_Stride, _ c: UnsafeMutablePointer<DSPComplex>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic / 2] = DSPComplex(real: z.pointee.realp[k * iz], imag: z.pointee.imagp[k * iz]) } }
public func vDSP_ctozD(_ c: UnsafePointer<DSPDoubleComplex>, _ ic: vDSP_Stride, _ z: UnsafePointer<DSPDoubleSplitComplex>, _ iz: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { let v = c[k * ic / 2]; z.pointee.realp[k * iz] = v.real; z.pointee.imagp[k * iz] = v.imag } }
public func vDSP_ztocD(_ z: UnsafePointer<DSPDoubleSplitComplex>, _ iz: vDSP_Stride, _ c: UnsafeMutablePointer<DSPDoubleComplex>, _ ic: vDSP_Stride, _ n: vDSP_Length) { for k in 0..<Int(n) { c[k * ic / 2] = DSPDoubleComplex(real: z.pointee.realp[k * iz], imag: z.pointee.imagp[k * iz]) } }
public func vDSP_zvmags(_ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let a = a.pointee; for k in 0..<Int(n) { c[k * ic] = a.realp[k * ia] * a.realp[k * ia] + a.imagp[k * ia] * a.imagp[k * ia] } }
public func vDSP_zvmagsD(_ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let a = a.pointee; for k in 0..<Int(n) { c[k * ic] = a.realp[k * ia] * a.realp[k * ia] + a.imagp[k * ia] * a.imagp[k * ia] } }
public func vDSP_zvabs(_ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let a = a.pointee; for k in 0..<Int(n) { c[k * ic] = hypot(a.realp[k * ia], a.imagp[k * ia]) } }
public func vDSP_zvabsD(_ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Double>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let a = a.pointee; for k in 0..<Int(n) { c[k * ic] = hypot(a.realp[k * ia], a.imagp[k * ia]) } }
public func vDSP_zvphas(_ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafeMutablePointer<Float>, _ ic: vDSP_Stride, _ n: vDSP_Length) { let a = a.pointee; for k in 0..<Int(n) { c[k * ic] = atan2(a.imagp[k * ia], a.realp[k * ia]) } }

// MARK: Waves of other lengths

public typealias vDSP_DFT_Setup = OpaquePointer
public typealias vDSP_DFT_SetupD = OpaquePointer
public struct vDSP_DFT_Direction: RawRepresentable, Equatable, Sendable { public var rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public init(_ v: Int32) { rawValue = v }; public static let FORWARD = vDSP_DFT_Direction(1), INVERSE = vDSP_DFT_Direction(-1) }
private final class Plan<T: BinaryFloatingPoint> {
    let turns: Turns<T>, n: Int, back: Bool, real: Bool
    /// Lengths that it may have: 1, 3, 5 or 15 times a power of two, from 8 on (16 if it is of numbers without a second part).
    init?(_ n: Int, _ d: vDSP_DFT_Direction, real: Bool) { var o = n; while o > 0 && o & 1 == 0 { o >>= 1 }; guard [1, 3, 5, 15].contains(o), n >= (real ? 16 : 8) else { return nil }; (turns, self.n, back, self.real) = (Turns(n), n, d == .INVERSE, real) }
    func run(_ ar: UnsafePointer<T>, _ ai: UnsafePointer<T>, _ or: UnsafeMutablePointer<T>, _ oi: UnsafeMutablePointer<T>) {
        if !real { var re = (0..<n).map { ar[$0] }, im = (0..<n).map { ai[$0] }; turns.waves(&re, &im, back: back); for k in 0..<n { or[k] = re[k]; oi[k] = im[k] }; return }
        let h = n / 2
        var re = [T](repeating: 0, count: n), im = re
        if back {
            (re[0], re[h]) = (ar[0], ai[0])
            for k in 1..<h { (re[k], im[k], re[n - k], im[n - k]) = (ar[k], ai[k], ar[k], -ai[k]) }
            turns.waves(&re, &im, back: true)
            for k in 0..<h { or[k] = re[2 * k]; oi[k] = re[2 * k + 1] }
        } else {
            for k in 0..<h { re[2 * k] = ar[k]; re[2 * k + 1] = ai[k] }
            turns.waves(&re, &im, back: false)
            for k in 0..<h { or[k] = 2 * re[k]; oi[k] = 2 * im[k] }
            oi[0] = 2 * re[h]
        }
    }
}
private func keep<T>(_ p: Plan<T>?) -> OpaquePointer? { p.map { OpaquePointer(Unmanaged.passRetained($0).toOpaque()) } }
public func vDSP_DFT_zop_CreateSetup(_ previous: vDSP_DFT_Setup?, _ n: vDSP_Length, _ d: vDSP_DFT_Direction) -> vDSP_DFT_Setup? { keep(Plan<Float>(Int(n), d, real: false)) }
public func vDSP_DFT_zrop_CreateSetup(_ previous: vDSP_DFT_Setup?, _ n: vDSP_Length, _ d: vDSP_DFT_Direction) -> vDSP_DFT_Setup? { keep(Plan<Float>(Int(n), d, real: true)) }
public func vDSP_DFT_zop_CreateSetupD(_ previous: vDSP_DFT_SetupD?, _ n: vDSP_Length, _ d: vDSP_DFT_Direction) -> vDSP_DFT_SetupD? { keep(Plan<Double>(Int(n), d, real: false)) }
public func vDSP_DFT_zrop_CreateSetupD(_ previous: vDSP_DFT_SetupD?, _ n: vDSP_Length, _ d: vDSP_DFT_Direction) -> vDSP_DFT_SetupD? { keep(Plan<Double>(Int(n), d, real: true)) }
public func vDSP_DFT_Execute(_ s: OpaquePointer, _ ar: UnsafePointer<Float>, _ ai: UnsafePointer<Float>, _ or: UnsafeMutablePointer<Float>, _ oi: UnsafeMutablePointer<Float>) { Unmanaged<Plan<Float>>.fromOpaque(UnsafeRawPointer(s)).takeUnretainedValue().run(ar, ai, or, oi) }
public func vDSP_DFT_ExecuteD(_ s: OpaquePointer, _ ar: UnsafePointer<Double>, _ ai: UnsafePointer<Double>, _ or: UnsafeMutablePointer<Double>, _ oi: UnsafeMutablePointer<Double>) { Unmanaged<Plan<Double>>.fromOpaque(UnsafeRawPointer(s)).takeUnretainedValue().run(ar, ai, or, oi) }
public func vDSP_DFT_DestroySetup(_ s: vDSP_DFT_Setup?) { if let s { Unmanaged<Plan<Float>>.fromOpaque(UnsafeRawPointer(s)).release() } }
public func vDSP_DFT_DestroySetupD(_ s: vDSP_DFT_SetupD?) { if let s { Unmanaged<Plan<Double>>.fromOpaque(UnsafeRawPointer(s)).release() } }

extension vDSP {
    public enum Radix: Sendable { case radix2, radix3, radix5 }
    public enum FourierTransformDirection: Sendable { case forward, inverse; var flag: vDSP_DFT_Direction { self == .forward ? .FORWARD : .INVERSE } }
    public enum DCTTransformType: Sendable { case II, III, IV }
    /// Cosines alone. Each is a sum over all of them, out of one table.
    public class DCT {
        private let kind: DCTTransformType, table: [Float], n: Int
        public init?(previous: DCT? = nil, count: Int, transformType: DCTTransformType) {
            var odd = count, twos = 0
            while odd > 0, odd % 2 == 0 { odd /= 2; twos += 1 }
            guard twos >= 4, [1, 3, 5, 15].contains(odd) else { return nil }
            (kind, n, table) = (transformType, count, previous?.n == count ? previous!.table : (0..<8 * count).map { Float(cos(.pi * Double($0) / Double(4 * count))) })
        }
        public func transform(_ a: some AccelerateBuffer<Float>) -> [Float] {
            precondition(a.count == n)
            return a.withUnsafeBufferPointer { a in table.withUnsafeBufferPointer { t in
                let n = n, kind = kind
                return (0..<n).map { k in
                    var sum: Float = 0
                    for i in 0..<n {
                        let at = switch kind { case .II: 2 * k * (2 * i + 1); case .III: 2 * i * (2 * k + 1); case .IV: (2 * k + 1) * (2 * i + 1) }
                        sum += a[i] * t[at % (8 * n)] * (kind == .III && i == 0 ? 0.5 : 1)
                    }
                    return sum
                }
            } }
        }
        public func transform(_ a: some AccelerateBuffer<Float>, result: inout some AccelerateMutableBuffer<Float>) { let o = transform(a); result.withUnsafeMutableBufferPointer { r in for i in o.indices { r[i] = o[i] } } }
    }
    public enum DFTTransformType: Sendable { case complexComplex, complexReal }
    /// Waves of numbers without a second part.
    public class FFT<T: vDSP_FourierTransformable> {
        private let turns: Turns<T.Number>, n: Int
        public init?(log2n: vDSP_Length, radix: Radix, ofType: T.Type) { guard log2n < 32, radix == .radix2 else { return nil }; n = 1 << Int(log2n); turns = Turns(n) }
        public func transform(input: T, output: inout T, direction: FourierTransformDirection) { real(turns, input, 1, output, 1, n, back: direction == .inverse) }
        public func forward(input: T, output: inout T) { transform(input: input, output: &output, direction: .forward) }
        public func inverse(input: T, output: inout T) { transform(input: input, output: &output, direction: .inverse) }
    }
    public class DFT<T: vDSPNumber> {
        private let plan: Plan<T>, n: Int
        public init?(previous: DFT<T>? = nil, count: Int, direction: FourierTransformDirection, transformType: DFTTransformType, ofType: T.Type) { guard let p = Plan<T>(count, direction.flag, real: transformType == .complexReal) else { return nil }; (plan, n) = (p, p.real ? count / 2 : count) }
        public func transform(inputReal: some AccelerateBuffer<T>, inputImaginary: some AccelerateBuffer<T>, outputReal: inout some AccelerateMutableBuffer<T>, outputImaginary: inout some AccelerateMutableBuffer<T>) {
            let o = transform(inputReal: inputReal, inputImaginary: inputImaginary)
            outputReal.withUnsafeMutableBufferPointer { b in for k in 0..<n { b[k] = o.real[k] } }
            outputImaginary.withUnsafeMutableBufferPointer { b in for k in 0..<n { b[k] = o.imaginary[k] } }
        }
        public func transform(inputReal: some AccelerateBuffer<T>, inputImaginary: some AccelerateBuffer<T>) -> (real: [T], imaginary: [T]) {
            var re = [T](repeating: 0, count: n), im = re
            inputReal.withUnsafeBufferPointer { a in inputImaginary.withUnsafeBufferPointer { b in plan.run(a.baseAddress!, b.baseAddress!, &re, &im) } }
            return (re, im)
        }
    }
    public final class DiscreteFourierTransform<T: vDSPNumber>: DFT<T> {
        public init(previous: DiscreteFourierTransform<T>? = nil, count: Int, direction: FourierTransformDirection, transformType: DFTTransformType, ofType: T.Type) throws { guard Plan<T>(count, direction.flag, real: transformType == .complexReal) != nil else { throw DiscreteTransformError.initializationError }; super.init(count: count, direction: direction, transformType: transformType, ofType: ofType)! }
        public func transform(real: some AccelerateBuffer<T>, imaginary: some AccelerateBuffer<T>) -> (real: [T], imaginary: [T]) { transform(inputReal: real, inputImaginary: imaginary) }
    }
    public enum DiscreteTransformError: Error { case initializationError }
}
