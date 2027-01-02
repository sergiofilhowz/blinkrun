@_exported import UIKit
@_exported import simd

// Chance, where a seed gives the same numbers each time, and the same as on a phone: the twister is that of 64 bits, of which each number
// has the upper half, and the congruence that of `drand48`. RC4's stream is as on a phone but for one seed, whose 16th number isn't; why isn't known yet.

@objc public protocol GKRandom { func nextInt() -> Int; func nextInt(upperBound: Int) -> Int; func nextUniform() -> Float; func nextBool() -> Bool }

open class GKRandomSource: NSObject, GKRandom, NSCopying, NSSecureCoding, @unchecked Sendable {
    private static let shared = GKRandomSource()
    open class func sharedRandom() -> GKRandomSource { shared }
    public override init() { super.init() }
    /// The next 32 bits. Those of the source of the system can't be told before.
    func bits() -> UInt32 { UInt32.random(in: .min ... .max) }
    open func nextInt() -> Int { Int(Int32(bitPattern: bits())) }
    /// The upper bits for a power of two, and else what is left over: so some come a little more often than others.
    open func nextInt(upperBound n: Int) -> Int {
        guard n > 0 else { return 0 }
        let b = UInt64(bits()), n = UInt64(UInt32(clamping: n))
        return Int(n & (n - 1) == 0 ? (b * n) >> 32 : b % n)
    }
    open func nextUniform() -> Float { Float(bits() >> 8) * (1 / Float(0xFFFFFF)) }
    open func nextBool() -> Bool { bits() >> 31 == 1 }
    open func arrayByShufflingObjects(in a: [Any]) -> [Any] {
        var a = a
        for i in a.indices { a.swapAt(i, nextInt(upperBound: i + 1)) }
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
        // Apple's leaves out the last of the 256 steps that others have.
        for n in 0..<255 { k = k &+ s[n] &+ key[n % key.count]; s.swapAt(n, Int(k)) }
    }
    private func byte() -> UInt8 { i = i &+ 1; j = j &+ s[Int(i)]; s.swapAt(Int(i), Int(j)); return s[Int(s[Int(i)] &+ s[Int(j)])] }
    override func bits() -> UInt32 { var r: UInt32 = 0; for _ in 0..<4 { r = r << 8 | UInt32(byte()) }; return r }
    // It takes no more bytes than it needs: none to choose from one, one for yes or no, three for a part of one.
    open override func nextInt(upperBound n: Int) -> Int { n < 2 ? 0 : super.nextInt(upperBound: n) }
    open override func nextUniform() -> Float { var r: UInt32 = 0; for _ in 0..<3 { r = r << 8 | UInt32(byte()) }; return Float(r) * (1 / Float(0xFFFFFF)) }
    open override func nextBool() -> Bool { byte() & 1 == 1 }
    /// A value is a byte here.
    open func dropValues(_ n: Int) { for _ in 0..<n { _ = byte() } }
}
open class GKLinearCongruentialRandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: UInt64
    public override init() { seed = .random(in: .min ... .max); super.init() }
    public init(seed: UInt64) { self.seed = seed; super.init() }
    public required init?(coder: NSCoder) { seed = 0; super.init(coder: coder) }
    override func bits() -> UInt32 { seed = (seed &* 0x5DEE_CE66D &+ 11) & 0xFFFF_FFFF_FFFF; return UInt32(truncatingIfNeeded: seed >> 16) }
}
open class GKMersenneTwisterRandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: UInt64 { didSet { begin() } }
    private var m: [UInt64] = [], at = 0
    public override init() { seed = .random(in: .min ... .max); super.init(); begin() }
    public init(seed: UInt64) { self.seed = seed; super.init(); begin() }
    public required init?(coder: NSCoder) { seed = 0; super.init(coder: coder); begin() }
    private func begin() {
        m = [seed]
        for i in 1..<312 { m.append(6364136223846793005 &* (m[i - 1] ^ m[i - 1] >> 62) &+ UInt64(i)) }
        at = 312
    }
    override func bits() -> UInt32 {
        if at == 312 {
            for i in 0..<312 { let y = m[i] & 0xFFFF_FFFF_8000_0000 | m[(i + 1) % 312] & 0x7FFF_FFFF; m[i] = m[(i + 156) % 312] ^ y >> 1 ^ (y & 1 == 0 ? 0 : 0xB502_6F5A_A966_19E9) }
            at = 0
        }
        var y = m[at]
        at += 1
        y ^= y >> 29 & 0x5555_5555_5555_5555; y ^= y << 17 & 0x71D6_7FFF_EDA6_0000; y ^= y << 37 & 0xFFF7_EEE0_0000_0000; y ^= y >> 43
        return UInt32(truncatingIfNeeded: y >> 32)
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
    /// Each below is as likely, whatever the distribution; so is either answer.
    open func nextInt(upperBound n: Int) -> Int { lowestValue + source.nextInt(upperBound: min(n, highestValue + 1) - lowestValue) }
    /// The share that the next one has of the highest.
    open func nextUniform() -> Float { Float(nextInt()) / Float(highestValue) }
    open func nextBool() -> Bool { source.nextBool() }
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
/// None comes again before all the others were there; the last of them may be the first of the next time.
open class GKShuffledDistribution: GKRandomDistribution, @unchecked Sendable {
    private var left: [Int] = []
    open override func nextInt() -> Int {
        if left.isEmpty {
            left = Array(lowestValue...highestValue)
            for i in left.indices { left.swapAt(i, source.nextInt(upperBound: i + 1)) }
        }
        return left.removeLast()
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
