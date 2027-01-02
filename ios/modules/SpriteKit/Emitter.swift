import UIKit
@_spi(Modules) import CoreGraphics

// Many small pictures that come, go their way and are gone. Where one is at some time follows from how it began, so that nothing has to be done for those that nobody looks at.

@_foreign public enum SKInterpolationMode: Int, Sendable { case linear, spline, step }
@_foreign public enum SKRepeatMode: Int, Sendable { case clamp, loop }

/// Values at times between 0 and 1, and what lies between them
open class SKKeyframeSequence: NSObject, NSCopying, NSSecureCoding {
    private var all: [(at: CGFloat, value: Any)] = []
    open var interpolationMode = SKInterpolationMode.linear, repeatMode = SKRepeatMode.clamp
    public init(keyframeValues v: [Any], times t: [NSNumber]) { all = zip(t, v).map { (CGFloat($0.0.doubleValue), $0.1) } }
    public convenience init(capacity: Int) { self.init(keyframeValues: [], times: []) }
    public required init?(coder c: NSCoder) {
        let t = c.decodeObject(forKey: "_times") as? [Any] ?? [], v = c.decodeObject(forKey: "_values") as? [Any] ?? []
        all = zip(t, v).map { (CGFloat(($0.0 as? NSNumber)?.doubleValue ?? $0.0 as? Double ?? 0), $0.1) }
        (interpolationMode, repeatMode) = (SKInterpolationMode(rawValue: c.decodeInteger(forKey: "_interpolationMode")) ?? .linear, SKRepeatMode(rawValue: c.decodeInteger(forKey: "_repeatMode")) ?? .clamp)
    }
    public func encode(with c: NSCoder) { c.encode(all.map { NSNumber(value: Double($0.at)) } as Any?, forKey: "_times"); c.encode(all.map(\.value) as Any?, forKey: "_values"); c.encode(interpolationMode.rawValue, forKey: "_interpolationMode"); c.encode(repeatMode.rawValue, forKey: "_repeatMode") }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { let s = SKKeyframeSequence(capacity: 0); (s.all, s.interpolationMode, s.repeatMode) = (all, interpolationMode, repeatMode); return s }
    open func count() -> Int { all.count }
    open func addKeyframeValue(_ v: Any, time t: CGFloat) { all.append((t, v)) }
    open func removeLastKeyframe() { if !all.isEmpty { all.removeLast() } }
    open func removeKeyframe(at i: Int) { all.remove(at: i) }
    open func setKeyframeValue(_ v: Any, for i: Int) { all[i].value = v }
    open func setKeyframeTime(_ t: CGFloat, for i: Int) { all[i].at = t }
    open func setKeyframeValue(_ v: Any, time t: CGFloat, for i: Int) { all[i] = (t, v) }
    open func getKeyframeValue(for i: Int) -> Any { all[i].value }
    open func getKeyframeTime(for i: Int) -> CGFloat { all[i].at }
    open func sample(atTime t: CGFloat) -> Any? {
        guard let first = all.first, let last = all.last else { return nil }
        let t = repeatMode == .loop && last.at > 0 ? t.truncatingRemainder(dividingBy: last.at) : t
        guard t > first.at else { return first.value }
        guard t < last.at, let i = all.firstIndex(where: { $0.at > t }) else { return last.value }
        let a = all[i - 1], b = all[i]
        if interpolationMode == .step { return a.value }
        var k = (t - a.at) / (b.at - a.at)
        if interpolationMode == .spline { k = k * k * (3 - 2 * k) }
        if let x = Self.number(a.value), let y = Self.number(b.value) { return x + (y - x) * k }
        if let x = a.value as? UIColor, let y = b.value as? UIColor { let (p, q) = (x.cgColor.parts, y.cgColor.parts); return UIColor(red: p.0 + (q.0 - p.0) * k, green: p.1 + (q.1 - p.1) * k, blue: p.2 + (q.2 - p.2) * k, alpha: p.3 + (q.3 - p.3) * k) }
        return a.value
    }
    private static func number(_ v: Any) -> CGFloat? { v as? CGFloat ?? (v as? Double).map { CGFloat($0) } ?? (v as? NSNumber).map { CGFloat($0.doubleValue) } ?? (v as? Int).map { CGFloat($0) } }
    func number(_ t: CGFloat) -> CGFloat? { sample(atTime: t).flatMap(Self.number) }
}

@_foreign public enum SKParticleRenderOrder: UInt, Sendable { case oldestLast, oldestFirst, dontCare }

@MainActor @preconcurrency open class SKEmitterNode: SKNode {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var particleTexture: SKTexture?, particleBlendMode = SKBlendMode.alpha, particleSize = CGSize.zero, particleZPosition: CGFloat = 0, particleZPositionRange: CGFloat = 0, particleZPositionSpeed: CGFloat = 0
    open var particleBirthRate: CGFloat = 0, numParticlesToEmit = 0, particleLifetime: CGFloat = 0, particleLifetimeRange: CGFloat = 0
    open var particlePosition = CGPoint.zero, particlePositionRange = CGVector.zero, particleSpeed: CGFloat = 0, particleSpeedRange: CGFloat = 0
    open var emissionAngle = CGFloat(Float(Double.pi / 2)), emissionAngleRange: CGFloat = 0, xAcceleration: CGFloat = 0, yAcceleration: CGFloat = 0
    open var particleAlpha: CGFloat = 1, particleAlphaRange: CGFloat = 0, particleAlphaSpeed: CGFloat = 0, particleScale: CGFloat = 1, particleScaleRange: CGFloat = 0, particleScaleSpeed: CGFloat = 0
    open var particleRotation: CGFloat = 0, particleRotationRange: CGFloat = 0, particleRotationSpeed: CGFloat = 0
    open var particleColor = UIColor.unseen, particleColorBlendFactor: CGFloat = 0, particleColorBlendFactorRange: CGFloat = 0, particleColorBlendFactorSpeed: CGFloat = 0
    open var particleColorRedRange: CGFloat = 0, particleColorGreenRange: CGFloat = 0, particleColorBlueRange: CGFloat = 0, particleColorAlphaRange: CGFloat = 0
    open var particleColorRedSpeed: CGFloat = 0, particleColorGreenSpeed: CGFloat = 0, particleColorBlueSpeed: CGFloat = 0, particleColorAlphaSpeed: CGFloat = 0
    open var particleAlphaSequence: SKKeyframeSequence?, particleScaleSequence: SKKeyframeSequence?, particleColorSequence: SKKeyframeSequence?, particleColorBlendFactorSequence: SKKeyframeSequence?
    open var particleAction: SKAction? { didSet { if particleAction != nil { unready("particles with an action (particleAction)") as Void } } }
    open var fieldBitMask: UInt32 = 0, particleRenderOrder = SKParticleRenderOrder.oldestLast
    open weak var targetNode: SKNode?
    open var shader: SKShader? { didSet { shader?.isUsed() } }

    private struct Particle { let born: Double, life: Double, from: CGPoint, way: CGVector, size: CGFloat, turn: CGFloat, alpha: CGFloat, mix: CGFloat, ink: [CGFloat], z: CGFloat, at: CGAffineTransform }
    private var all: [Particle] = [], now = 0.0, due: Double?, made = 0
    override var about: String { "particleTexture:\(particleTexture.map { "\($0)" } ?? "(null)") \(aboutPlace) \(aboutRoom)" }
    open func resetSimulation() { (all, now, due, made) = ([], 0, nil, 0) }
    open func advanceSimulationTime(_ s: TimeInterval) { live(s) }
    override func live(_ seconds: Double) {
        let each = particleBirthRate > 0 ? 1 / Double(particleBirthRate) : 0, most = Double(particleLifetime + abs(particleLifetimeRange) / 2)
        // The first comes when the time of one is over.
        var due = due ?? now + each
        now += seconds
        all.removeAll { now - $0.born >= $0.life }
        guard each > 0 else { self.due = nil; return }
        defer { self.due = due }
        // Those that would be gone by now needn't be made.
        if now - due > most { let skip = ((now - due - most) / each).rounded(.down); if numParticlesToEmit == 0 || made + Int(skip) < numParticlesToEmit { made += Int(skip); due += skip * each } }
        while due < now, numParticlesToEmit == 0 || made < numParticlesToEmit { let p = make(due); if now - p.born < p.life { all.append(p) }; made += 1; due += each }
    }
    private func make(_ t: Double) -> Particle {
        func some(_ v: CGFloat, _ r: CGFloat) -> CGFloat { r == 0 ? v : v + CGFloat.random(in: -0.5...0.5) * r }
        let a = some(emissionAngle, emissionAngleRange), s = some(particleSpeed, particleSpeedRange), c = particleColor.cgColor.parts
        // Seen from the node that they are left in, if there is one
        let here = targetNode.map { matrixToTop.concatenating($0.matrixToTop.inverted()) } ?? .identity
        return Particle(born: t, life: max(0, Double(some(particleLifetime, particleLifetimeRange))), from: CGPoint(x: some(particlePosition.x, particlePositionRange.dx), y: some(particlePosition.y, particlePositionRange.dy)), way: CGVector(dx: cos(a) * s, dy: sin(a) * s), size: some(particleScale, particleScaleRange), turn: some(particleRotation, particleRotationRange), alpha: some(particleAlpha, particleAlphaRange), mix: some(particleColorBlendFactor, particleColorBlendFactorRange),
            ink: [some(c.0, particleColorRedRange), some(c.1, particleColorGreenRange), some(c.2, particleColorBlueRange), some(c.3, particleColorAlphaRange)], z: some(particleZPosition, particleZPositionRange), at: here)
    }
    override var shows: Bool { !all.isEmpty }
    override func paint(_ list: DisplayList, _ alpha: CGFloat) {
        let size = particleSize == .zero ? particleTexture?.size() ?? .zero : particleSize, r = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
        guard size.width > 0, size.height > 0 else { return }
        list.save()
        if let t = targetNode { list.transform(t.matrixToTop.concatenating(matrixToTop.inverted())) }
        let image = particleTexture?.image, piece = particleTexture?.piece
        for p in particleRenderOrder == .oldestFirst ? all : all.reversed() {
            let t = CGFloat(now - p.born), part = CGFloat((now - p.born) / max(p.life, 1e-9))
            guard t >= 0 else { continue }
            let k = particleScaleSequence?.number(part).map { $0 * particleScale } ?? p.size + particleScaleSpeed * t, a = max(0, min(1, particleAlphaSequence?.number(part).map { $0 * particleAlpha } ?? p.alpha + particleAlphaSpeed * t)) * alpha
            guard k != 0, a > 0 else { continue }
            let mix = max(0, min(1, particleColorBlendFactorSequence?.number(part) ?? p.mix + particleColorBlendFactorSpeed * t))
            func ink(_ i: Int, _ s: CGFloat) -> CGFloat { max(0, min(1, p.ink[i] + s * t)) }
            let c = particleColorSequence?.sample(atTime: part) as? UIColor ?? UIColor(red: ink(0, particleColorRedSpeed), green: ink(1, particleColorGreenSpeed), blue: ink(2, particleColorBlueSpeed), alpha: ink(3, particleColorAlphaSpeed))
            list.save()
            list.transform(p.at)
            list.transform(CGAffineTransform(translationX: p.from.x + p.way.dx * t + xAcceleration * t * t / 2, y: p.from.y + p.way.dy * t + yAcceleration * t * t / 2).rotated(by: p.turn + particleRotationSpeed * t).scaledBy(x: k, y: k))
            if let image { list.picture(image, from: piece, in: r, blend: particleBlendMode, a, filter: .dye(c, mix)) } else { list.room(r, c, particleBlendMode, a) }
            list.restore()
        }
        list.restore()
    }
    override func take(_ o: SKNode) {
        super.take(o)
        guard let o = o as? SKEmitterNode else { return }
        (particleTexture, particleBlendMode, particleSize, particleZPosition, particleZPositionRange, particleZPositionSpeed) = (o.particleTexture, o.particleBlendMode, o.particleSize, o.particleZPosition, o.particleZPositionRange, o.particleZPositionSpeed)
        (particleBirthRate, numParticlesToEmit, particleLifetime, particleLifetimeRange, particlePosition, particlePositionRange, particleSpeed, particleSpeedRange) = (o.particleBirthRate, o.numParticlesToEmit, o.particleLifetime, o.particleLifetimeRange, o.particlePosition, o.particlePositionRange, o.particleSpeed, o.particleSpeedRange)
        (emissionAngle, emissionAngleRange, xAcceleration, yAcceleration) = (o.emissionAngle, o.emissionAngleRange, o.xAcceleration, o.yAcceleration)
        (particleAlpha, particleAlphaRange, particleAlphaSpeed, particleScale, particleScaleRange, particleScaleSpeed) = (o.particleAlpha, o.particleAlphaRange, o.particleAlphaSpeed, o.particleScale, o.particleScaleRange, o.particleScaleSpeed)
        (particleRotation, particleRotationRange, particleRotationSpeed) = (o.particleRotation, o.particleRotationRange, o.particleRotationSpeed)
        (particleColor, particleColorBlendFactor, particleColorBlendFactorRange, particleColorBlendFactorSpeed) = (o.particleColor, o.particleColorBlendFactor, o.particleColorBlendFactorRange, o.particleColorBlendFactorSpeed)
        (particleColorRedRange, particleColorGreenRange, particleColorBlueRange, particleColorAlphaRange) = (o.particleColorRedRange, o.particleColorGreenRange, o.particleColorBlueRange, o.particleColorAlphaRange)
        (particleColorRedSpeed, particleColorGreenSpeed, particleColorBlueSpeed, particleColorAlphaSpeed) = (o.particleColorRedSpeed, o.particleColorGreenSpeed, o.particleColorBlueSpeed, o.particleColorAlphaSpeed)
        (particleAlphaSequence, particleScaleSequence, particleColorSequence, particleColorBlendFactorSequence) = (o.particleAlphaSequence, o.particleScaleSequence, o.particleColorSequence, o.particleColorBlendFactorSequence)
        (fieldBitMask, particleRenderOrder, targetNode) = (o.fieldBitMask, o.particleRenderOrder, o.targetNode)
    }
}
