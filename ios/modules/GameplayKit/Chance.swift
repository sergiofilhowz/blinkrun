@_exported import UIKit
@_exported import simd

// Chance, where a seed gives the same numbers each time. The generators are the well-known ones that Apple names: RC4's stream, a linear
// congruence and the Mersenne twister. That each gives what it gives on a phone wasn't compared yet.

@objc public protocol GKRandom { func nextInt() -> Int; func nextInt(upperBound: Int) -> Int; func nextUniform() -> Float; func nextBool() -> Bool }

open class GKRandomSource: NSObject, GKRandom, NSCopying, NSSecureCoding, @unchecked Sendable {
    private static let shared = GKRandomSource()
    open class func sharedRandom() -> GKRandomSource { shared }
    public override init() { super.init() }
    /// The next 32 bits. Those of the source of the system can't be told before.
    func bits() -> UInt32 { UInt32.random(in: .min ... .max) }
    open func nextInt() -> Int { Int(Int32(bitPattern: bits())) }
    open func nextInt(upperBound n: Int) -> Int {
        guard n > 1 else { return 0 }
        // What is left over at the end of the range is thrown away, so that each is as likely.
        let n = UInt32(clamping: n), most = UInt32.max - UInt32.max % n
        while true { let b = bits(); if b < most { return Int(b % n) } }
    }
    open func nextUniform() -> Float { Float(bits()) / Float(UInt32.max) }
    open func nextBool() -> Bool { nextInt(upperBound: 2) == 1 }
    open func arrayByShufflingObjects(in a: [Any]) -> [Any] {
        var a = a
        for i in stride(from: a.count - 1, to: 0, by: -1) { a.swapAt(i, nextInt(upperBound: i + 1)) }
        return a
    }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with: NSCoder) {}
    public required init?(coder: NSCoder) {}
    public func copy(with: NSZone? = nil) -> Any { self }
}
extension NSArray {
    public func shuffled(using s: GKRandomSource) -> [Any] { s.arrayByShufflingObjects(in: map { $0 }) }
    public func shuffled() -> [Any] { shuffled(using: .sharedRandom()) }
}
open class GKARC4RandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: Data { didSet { begin() } }
    private var s: [UInt8] = [], i: UInt8 = 0, j: UInt8 = 0
    public override init() { seed = Data((0..<16).map { _ in UInt8.random(in: 0...255) }); super.init(); begin() }
    public init(seed: Data) { self.seed = seed; super.init(); begin() }
    public required init?(coder: NSCoder) { seed = Data([0]); super.init(coder: coder); begin() }
    private func begin() {
        (s, i, j) = (Array(0...255), 0, 0)
        let key = seed.isEmpty ? [0] : Array(seed)
        var k: UInt8 = 0
        for n in 0..<256 { k = k &+ s[n] &+ key[n % key.count]; s.swapAt(n, Int(k)) }
    }
    private func byte() -> UInt8 { i = i &+ 1; j = j &+ s[Int(i)]; s.swapAt(Int(i), Int(j)); return s[Int(s[Int(i)] &+ s[Int(j)])] }
    override func bits() -> UInt32 { var r: UInt32 = 0; for _ in 0..<4 { r = r << 8 | UInt32(byte()) }; return r }
    open func dropValues(_ n: Int) { for _ in 0..<n { _ = bits() } }
}
open class GKLinearCongruentialRandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: UInt64
    public override init() { seed = .random(in: .min ... .max); super.init() }
    public init(seed: UInt64) { self.seed = seed; super.init() }
    public required init?(coder: NSCoder) { seed = 0; super.init(coder: coder) }
    override func bits() -> UInt32 { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return UInt32(truncatingIfNeeded: seed >> 32) }
}
open class GKMersenneTwisterRandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: UInt64 { didSet { begin() } }
    private var m: [UInt32] = [], at = 0
    public override init() { seed = .random(in: .min ... .max); super.init(); begin() }
    public init(seed: UInt64) { self.seed = seed; super.init(); begin() }
    public required init?(coder: NSCoder) { seed = 0; super.init(coder: coder); begin() }
    private func begin() {
        m = [UInt32(truncatingIfNeeded: seed)]
        for i in 1..<624 { m.append(1812433253 &* (m[i - 1] ^ m[i - 1] >> 30) &+ UInt32(i)) }
        at = 624
    }
    override func bits() -> UInt32 {
        if at == 624 {
            for i in 0..<624 { let y = m[i] & 0x8000_0000 | m[(i + 1) % 624] & 0x7FFF_FFFF; m[i] = m[(i + 397) % 624] ^ y >> 1 ^ (y & 1 == 0 ? 0 : 0x9908_B0DF) }
            at = 0
        }
        var y = m[at]
        at += 1
        y ^= y >> 11; y ^= y << 7 & 0x9D2C_5680; y ^= y << 15 & 0xEFC6_0000; y ^= y >> 18
        return y
    }
}

// MARK: How often which

open class GKRandomDistribution: NSObject, GKRandom, @unchecked Sendable {
    let source: any GKRandom
    public let lowestValue: Int, highestValue: Int
    open var numberOfPossibleOutcomes: Int { highestValue - lowestValue + 1 }
    public init(randomSource: any GKRandom, lowestValue: Int, highestValue: Int) { (source, self.lowestValue, self.highestValue) = (randomSource, lowestValue, highestValue) }
    public convenience init(lowestValue: Int, highestValue: Int) { self.init(randomSource: GKARC4RandomSource(), lowestValue: lowestValue, highestValue: highestValue) }
    public convenience init(forDieWithSideCount n: Int) { self.init(lowestValue: 1, highestValue: n) }
    open class func d6() -> Self { make(6) }
    open class func d20() -> Self { make(20) }
    private class func make(_ n: Int) -> Self { (self == GKShuffledDistribution.self ? GKShuffledDistribution(forDieWithSideCount: n) : self == GKGaussianDistribution.self ? GKGaussianDistribution(forDieWithSideCount: n) : GKRandomDistribution(forDieWithSideCount: n)) as! Self }
    open func nextInt() -> Int { lowestValue + source.nextInt(upperBound: numberOfPossibleOutcomes) }
    open func nextInt(upperBound n: Int) -> Int { guard n > lowestValue else { return lowestValue }; while true { let v = nextInt(); if v < n { return v } } }
    open func nextUniform() -> Float { numberOfPossibleOutcomes < 2 ? 1 : Float(nextInt() - lowestValue) / Float(numberOfPossibleOutcomes - 1) }
    open func nextBool() -> Bool { nextUniform() >= 0.5 }
}
/// Most are near the middle, and nearly all within three deviations.
open class GKGaussianDistribution: GKRandomDistribution, @unchecked Sendable {
    public let mean: Float, deviation: Float
    public override init(randomSource: any GKRandom, lowestValue: Int, highestValue: Int) { (mean, deviation) = (Float(lowestValue + highestValue) / 2, Float(highestValue - lowestValue) / 6); super.init(randomSource: randomSource, lowestValue: lowestValue, highestValue: highestValue) }
    public init(randomSource: any GKRandom, mean: Float, deviation: Float) { (self.mean, self.deviation) = (mean, deviation); super.init(randomSource: randomSource, lowestValue: Int((mean - 3 * deviation).rounded()), highestValue: Int((mean + 3 * deviation).rounded())) }
    open override func nextInt() -> Int {
        while true {
            let u = max(source.nextUniform(), .leastNonzeroMagnitude), v = source.nextUniform(), x = mean + deviation * sqrt(-2 * log(u)) * cos(2 * .pi * v), n = Int(x.rounded())
            if n >= lowestValue, n <= highestValue { return n }
        }
    }
}
/// None comes again before all the others were there.
open class GKShuffledDistribution: GKRandomDistribution, @unchecked Sendable {
    private var left: [Int] = [], last: Int?
    open override func nextInt() -> Int {
        if left.isEmpty {
            left = Array(lowestValue...highestValue)
            for i in stride(from: left.count - 1, to: 0, by: -1) { left.swapAt(i, source.nextInt(upperBound: i + 1)) }
            if left.count > 1, left.last == last { left.swapAt(0, left.count - 1) }
        }
        last = left.removeLast()
        return last!
    }
}

// MARK: Noise

/// The kinds of noise are known by name; none is made here.
open class GKNoiseSource: NSObject, @unchecked Sendable { public override init() {} }
open class GKCoherentNoiseSource: GKNoiseSource, @unchecked Sendable { open var frequency = 1.0, octaveCount = 6, lacunarity = 2.0, seed: Int32 = 0 }
open class GKPerlinNoiseSource: GKCoherentNoiseSource, @unchecked Sendable { open var persistence = 0.5; public init(frequency: Double = 1, octaveCount: Int = 6, persistence: Double = 0.5, lacunarity: Double = 2, seed: Int32 = 0) { super.init(); (self.frequency, self.octaveCount, self.persistence, self.lacunarity, self.seed) = (frequency, octaveCount, persistence, lacunarity, seed) } }
open class GKBillowNoiseSource: GKCoherentNoiseSource, @unchecked Sendable { open var persistence = 0.5; public init(frequency: Double = 1, octaveCount: Int = 6, persistence: Double = 0.5, lacunarity: Double = 2, seed: Int32 = 0) { super.init(); (self.frequency, self.octaveCount, self.persistence, self.lacunarity, self.seed) = (frequency, octaveCount, persistence, lacunarity, seed) } }
open class GKRidgedNoiseSource: GKCoherentNoiseSource, @unchecked Sendable { public init(frequency: Double = 1, octaveCount: Int = 6, lacunarity: Double = 2, seed: Int32 = 0) { super.init(); (self.frequency, self.octaveCount, self.lacunarity, self.seed) = (frequency, octaveCount, lacunarity, seed) } }
open class GKVoronoiNoiseSource: GKNoiseSource, @unchecked Sendable { open var frequency: Double, displacement: Double, isDistanceEnabled: Bool, seed: Int32; public init(frequency: Double = 1, displacement: Double = 1, distanceEnabled: Bool = false, seed: Int32 = 0) { (self.frequency, self.displacement, isDistanceEnabled, self.seed) = (frequency, displacement, distanceEnabled, seed) } }
open class GKConstantNoiseSource: GKNoiseSource, @unchecked Sendable { open var value: Double; public init(value: Double) { self.value = value } }
open class GKNoise: NSObject, @unchecked Sendable {
    private let source: GKNoiseSource
    open var gradientColors: [NSNumber: UIColor] = [:]
    public init(_ s: GKNoiseSource = GKConstantNoiseSource(value: 0), gradientColors: [NSNumber: UIColor] = [:]) { source = s; self.gradientColors = gradientColors }
    public convenience init(_ s: GKNoiseSource) { self.init(s, gradientColors: [:]) }
    open func value(atPosition p: SIMD2<Float>) -> Float { (source as? GKConstantNoiseSource).map { Float($0.value) } ?? unready("the values of a noise (GKNoise)") }
}
open class GKNoiseMap: NSObject, @unchecked Sendable {
    public let size: SIMD2<Double>, origin: SIMD2<Double>, sampleCount: SIMD2<Int32>, isSeamless: Bool
    private let noise: GKNoise
    public init(_ n: GKNoise = GKNoise(), size: SIMD2<Double> = [1, 1], origin: SIMD2<Double> = [0, 0], sampleCount: SIMD2<Int32> = [100, 100], seamless: Bool = false) { (noise, self.size, self.origin, self.sampleCount, isSeamless) = (n, size, origin, sampleCount, seamless) }
    open func value(at p: SIMD2<Int32>) -> Float { noise.value(atPosition: [Float(origin.x + size.x * Double(p.x) / Double(sampleCount.x)), Float(origin.y + size.y * Double(p.y) / Double(sampleCount.y))]) }
    open func interpolatedValue(at p: SIMD2<Float>) -> Float { value(at: [Int32(p.x), Int32(p.y)]) }
}
