import CoreGraphics
import Foundation

// Particles. Nothing of one is left to its frames: where it is and how it looks follows from when it was born and from numbers that its
// layer's seed and its place in the row give, so that the same moment always looks the same.

@_foreign public struct CAEmitterLayerEmitterShape: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let point = Self(rawValue: "point"), line = Self(rawValue: "line"), rectangle = Self(rawValue: "rectangle"), cuboid = Self(rawValue: "cuboid"), circle = Self(rawValue: "circle"), sphere = Self(rawValue: "sphere")
}
@_foreign public struct CAEmitterLayerEmitterMode: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let points = Self(rawValue: "points"), outline = Self(rawValue: "outline"), surface = Self(rawValue: "surface"), volume = Self(rawValue: "volume")
}
@_foreign public struct CAEmitterLayerRenderMode: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let unordered = Self(rawValue: "unordered"), oldestFirst = Self(rawValue: "oldestFirst"), oldestLast = Self(rawValue: "oldestLast"), backToFront = Self(rawValue: "backToFront"), additive = Self(rawValue: "additive")
}

/// One kind of particle.
open class CAEmitterCell: NSObject, NSCopying, CAMediaTiming, @unchecked Sendable {
    open var name: String?, isEnabled = true
    open var birthRate: Float = 0, lifetime: Float = 0, lifetimeRange: Float = 0
    open var emissionLatitude: CGFloat = 0, emissionLongitude: CGFloat = 0, emissionRange: CGFloat = 0
    open var velocity: CGFloat = 0, velocityRange: CGFloat = 0, xAcceleration: CGFloat = 0, yAcceleration: CGFloat = 0, zAcceleration: CGFloat = 0
    open var scale: CGFloat = 1, scaleRange: CGFloat = 0, scaleSpeed: CGFloat = 0, spin: CGFloat = 0, spinRange: CGFloat = 0
    open var color: CGColor? = .white { didSet { tinted = nil } }
    open var redRange: Float = 0, greenRange: Float = 0, blueRange: Float = 0, alphaRange: Float = 0
    open var redSpeed: Float = 0, greenSpeed: Float = 0, blueSpeed: Float = 0, alphaSpeed: Float = 0
    open var contents: Any? { didSet { tinted = nil } }
    open var contentsRect = CGRect(x: 0, y: 0, width: 1, height: 1), contentsScale: CGFloat = 1
    open var minificationFilter = CALayerContentsFilter.linear.rawValue, magnificationFilter = CALayerContentsFilter.linear.rawValue, minificationFilterBias: Float = 0
    open var emitterCells: [CAEmitterCell]?, style: [AnyHashable: Any]?
    open var beginTime: CFTimeInterval = 0, duration: CFTimeInterval = .infinity, speed: Float = 1, timeOffset: CFTimeInterval = 0
    open var repeatCount: Float = 0, repeatDuration: CFTimeInterval = 0, autoreverses = false, fillMode = CAMediaTimingFillMode.removed
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(); take(from: coder) }
    open class func defaultValue(forKey key: String) -> Any? { self.init().shown(key) }
    open func shouldArchiveValue(forKey key: String) -> Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any {
        let c = type(of: self).init()
        for k in Self.numbers { if let v = shown(k) { c.show(v, k) } }
        (c.name, c.isEnabled, c.color, c.contents, c.contentsRect, c.emitterCells, c.style) = (name, isEnabled, color, contents, contentsRect, emitterCells, style)
        (c.minificationFilter, c.magnificationFilter, c.minificationFilterBias) = (minificationFilter, magnificationFilter, minificationFilterBias)
        (c.repeatCount, c.repeatDuration, c.autoreverses, c.fillMode) = (repeatCount, repeatDuration, autoreverses, fillMode)
        return c
    }
    /// It and all that it gives off, as they are now: what is changed in a cell after its layer has been seen isn't noticed, unless the layer is told by the cell's name.
    fileprivate var still: CAEmitterCell { let c = copy() as! CAEmitterCell; c.emitterCells = emitterCells?.map(\.still); return c }
    /// Whether another one says the same, as a copy does.
    fileprivate func isLike(_ o: CAEmitterCell) -> Bool {
        func one(_ c: CAEmitterCell, _ k: String) -> Double? { number(c.shown(k)) }
        return name == o.name && isEnabled == o.isEnabled && color == o.color && contents as AnyObject? === o.contents as AnyObject? && contentsRect == o.contentsRect && Self.numbers.allSatisfy { one(self, $0) == one(o, $0) }
            && (emitterCells ?? []).count == (o.emitterCells ?? []).count && zip(emitterCells ?? [], o.emitterCells ?? []).allSatisfy { $0.isLike($1) }
    }

    static let numbers = ["birthRate", "lifetime", "lifetimeRange", "emissionLatitude", "emissionLongitude", "emissionRange", "velocity", "velocityRange", "xAcceleration", "yAcceleration", "zAcceleration", "scale", "scaleRange", "scaleSpeed", "spin", "spinRange", "redRange", "greenRange", "blueRange", "alphaRange", "redSpeed", "greenSpeed", "blueSpeed", "alphaSpeed", "contentsScale", "beginTime", "duration", "speed", "timeOffset"]
    /// Its values by their names, for a layer that is asked for `emitterCells.name.birthRate`.
    func shown(_ key: String) -> Any? {
        switch key {
        case "birthRate": birthRate
        case "lifetime": lifetime
        case "lifetimeRange": lifetimeRange
        case "emissionLatitude": emissionLatitude
        case "emissionLongitude": emissionLongitude
        case "emissionRange": emissionRange
        case "velocity": velocity
        case "velocityRange": velocityRange
        case "xAcceleration": xAcceleration
        case "yAcceleration": yAcceleration
        case "zAcceleration": zAcceleration
        case "scale": scale
        case "scaleRange": scaleRange
        case "scaleSpeed": scaleSpeed
        case "spin": spin
        case "spinRange": spinRange
        case "redRange": redRange
        case "greenRange": greenRange
        case "blueRange": blueRange
        case "alphaRange": alphaRange
        case "redSpeed": redSpeed
        case "greenSpeed": greenSpeed
        case "blueSpeed": blueSpeed
        case "alphaSpeed": alphaSpeed
        case "contentsScale": contentsScale
        case "beginTime": beginTime
        case "duration": duration
        case "speed": speed
        case "timeOffset": timeOffset
        case "color": color
        case "contents": contents
        case "enabled", "isEnabled": isEnabled
        case "name": name
        default: nil
        }
    }
    func show(_ v: Any?, _ key: String) {
        switch key {
        case "color": color = v as! CGColor?; return
        case "contents": contents = v; return
        case "enabled", "isEnabled": if let b = v as? Bool { isEnabled = b }; return
        case "name": name = v as? String; return
        default: break
        }
        guard let d = number(v) else { return }
        let f = Float(d), c = CGFloat(d)
        switch key {
        case "birthRate": birthRate = f
        case "lifetime": lifetime = f
        case "lifetimeRange": lifetimeRange = f
        case "emissionLatitude": emissionLatitude = c
        case "emissionLongitude": emissionLongitude = c
        case "emissionRange": emissionRange = c
        case "velocity": velocity = c
        case "velocityRange": velocityRange = c
        case "xAcceleration": xAcceleration = c
        case "yAcceleration": yAcceleration = c
        case "zAcceleration": zAcceleration = c
        case "scale": scale = c
        case "scaleRange": scaleRange = c
        case "scaleSpeed": scaleSpeed = c
        case "spin": spin = c
        case "spinRange": spinRange = c
        case "redRange": redRange = f
        case "greenRange": greenRange = f
        case "blueRange": blueRange = f
        case "alphaRange": alphaRange = f
        case "redSpeed": redSpeed = f
        case "greenSpeed": greenSpeed = f
        case "blueSpeed": blueSpeed = f
        case "alphaSpeed": alphaSpeed = f
        case "contentsScale": contentsScale = c
        case "beginTime": beginTime = d
        case "duration": duration = d
        case "speed": speed = f
        case "timeOffset": timeOffset = d
        default: unready("an emitter's cell with \(key)")
        }
    }
    open override func value(forKey key: String) -> Any? { shown(key) ?? super.value(forKey: key) }
    open override func setValue(_ v: Any?, forKey key: String) { show(v, key) }

    /// How long ago one may have been born of which there is still something.
    fileprivate var reach: Double { Double(lifetime) + Double(abs(lifetimeRange)) + (emitterCells ?? []).map(\.reach).reduce(0, max) }
    /// All of its particles have one colour for as long as they live.
    private var isPlain: Bool { redRange == 0 && greenRange == 0 && blueRange == 0 && redSpeed == 0 && greenSpeed == 0 && blueSpeed == 0 }
    private var tinted: CGImage?
    /// The image in the colour that all have; or as it is, if each has its own.
    fileprivate func picture() -> (image: CGImage, done: Bool)? {
        guard let contents else { return nil }
        guard let image = contents as? CGImage else { unready("an emitter's contents of the kind \(type(of: contents))") }
        guard isPlain else { return (image, false) }
        let c = (color ?? .white).rgba
        if c.0 == 1, c.1 == 1, c.2 == 1 { return (image, true) }
        if let tinted { return (tinted, true) }
        let list = DisplayList(), r = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        list.layer(filters: [Self.times(c.0, c.1, c.2)])
        list.image(image, to: r, by: .nearest)
        list.restore()
        let new = list.image(width: image.width, height: image.height, scale: 1)
        tinted = new
        return (new, true)
    }
    fileprivate static func times(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> ListFilter { .colors([r, 0, 0, 0, 0, 0, g, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, 1, 0]) }
}

/// Where something is, or goes, in space.
private struct Spot {
    var x: CGFloat, y: CGFloat, z: CGFloat
    static func + (a: Spot, b: Spot) -> Spot { Spot(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
    static func * (a: Spot, k: CGFloat) -> Spot { Spot(x: a.x * k, y: a.y * k, z: a.z * k) }
    /// A way as it is when what lay to the right (1, 0, 0) is turned here, by the shortest turn there is.
    func turned(_ w: Spot) -> Spot {
        guard self.x > -0.999_999 else { return Spot(x: -w.x, y: -w.y, z: w.z) }
        // Around what stands on both
        let k = Spot(x: 0, y: -z, z: y), c = Spot(x: k.y * w.z - k.z * w.y, y: k.z * w.x - k.x * w.z, z: k.x * w.y - k.y * w.x), d = (k.y * w.y + k.z * w.z) / (1 + x)
        return w * x + c + k * d
    }
    /// A way turned to somewhere in a cone around it, as much as half as wide as the range on each side, and every part of its end as likely.
    func within(_ range: CGFloat, _ a: CGFloat, _ b: CGFloat) -> Spot {
        let c = 1 - (a + 1) / 2 * (1 - cos(min(range / 2, .pi))), s = max(0, 1 - c * c).squareRoot(), f = b * .pi
        // Two ways across it
        let u = abs(z) < 0.9 ? Spot(x: y, y: -x, z: 0) : Spot(x: 0, y: z, z: -y), l = (u.x * u.x + u.y * u.y + u.z * u.z).squareRoot(), p = u * (1 / l)
        let q = Spot(x: y * p.z - z * p.y, y: z * p.x - x * p.z, z: x * p.y - y * p.x)
        return self * c + p * (s * cos(f)) + q * (s * sin(f))
    }
}
private final class Particle {
    let born: Double, life: Double, from: Spot, way: Spot, size: CGFloat, turn: CGFloat, spin: CGFloat, ink: [CGFloat], kids: [Emission]
    init(born: Double, life: Double, from: Spot, way: Spot, size: CGFloat, turn: CGFloat, spin: CGFloat, ink: [CGFloat], kids: [Emission]) { (self.born, self.life, self.from, self.way, self.size, self.turn, self.spin, self.ink, self.kids) = (born, life, from, way, size, turn, spin, ink, kids) }
    /// How large it is after some seconds, how far it is turned then and in what colour.
    func size(_ age: Double, _ c: CAEmitterCell) -> CGFloat { size + c.scaleSpeed * CGFloat(age) }
    func angle(_ age: Double) -> CGFloat { turn + spin * CGFloat(age) }
    func shade(_ i: Int, _ age: Double, _ c: CAEmitterCell) -> CGFloat { max(0, min(1, ink[i] + CGFloat([c.redSpeed, c.greenSpeed, c.blueSpeed, c.alphaSpeed][i]) * CGFloat(age))) }
    func place(_ age: Double, _ c: CAEmitterCell) -> Spot { let a = CGFloat(age); return from + way * a + Spot(x: c.xAcceleration, y: c.yAcceleration, z: c.zAcceleration) * (a * a / 2) }
}
/// Numbers between -1 and 1 that are the same for the same one of a row.
private struct Chance {
    private var state: UInt64
    init(_ seed: UInt64, _ i: Int) { state = seed &* 0x9E37_79B9_7F4A_7C15 &+ UInt64(truncatingIfNeeded: i) &* 0xD1B5_4A32_D192_ED03 }
    mutating func next() -> CGFloat {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z = z ^ (z >> 31)
        return CGFloat(z >> 11) / CGFloat(1 << 53) * 2 - 1
    }
}
/// The particles of one cell that there are, and how many there were.
private final class Emission {
    /// As it was when the layer got it, and the one that it was made of.
    let cell: CAEmitterCell, of: CAEmitterCell, seed: UInt64
    private var count = 0.0, last: Double?
    /// Of a layer that is seen already: there is nothing of it from before.
    var isNew = false
    /// The layer has other cells now. Those that it gave off live on.
    var isOver = false
    private(set) var all: [Particle] = []
    init(_ c: CAEmitterCell, _ s: UInt64, still: Bool = false) { (cell, of, seed) = (still ? c : c.still, c, s) }
    /// A cell makes no more than this at a time, whatever its rate.
    private static let most = 20_000.0
    /// Goes on to a time of whoever has the cell. `until` is when he is no more.
    func step(to time: Double, until: Double = .infinity, rate more: Double, life: Double, runs: Bool, _ make: (Double, Int, Double) -> Particle) {
        // The cell's speed says how fast they come and go, not how they move. With a `timeOffset` a clock that goes looks for who is to be born at another time than it is:
        // behind, each comes so much later and is as old then; ahead, nobody is born yet, but for the one of the beginning.
        let off = runs ? cell.timeOffset : 0, lag = max(0, -off), t = time - cell.beginTime, pace = Double(cell.speed)
        if let last, t < last { (self.last, count, all) = (nil, 0, []) }
        // Who comes when its time is over finds none, unless it is to be filled. That time may be many times its duration, in the first of which all are born.
        let long = cell.duration / max(pace, 1e-9), stays = cell.fillMode == .forwards || cell.fillMode == .both
        guard t < long * max(1, Double(cell.repeatCount)) || stays || last != nil || until < .infinity else { return }
        let rate = cell.isEnabled && !isOver ? Double(cell.birthRate) * more * pace : 0, close = min(until - cell.beginTime, long), end = min(t - lag, close)
        // One that has given nothing off yet has no past: once it does, it is as if it always had.
        if rate == 0, last == nil { return }
        let from = max(0, last.map { $0 - lag } ?? (isNew ? t : t - cell.reach * max(1, life) - (rate > 0 ? 1 / rate : 0)))
        // One that begins at a moment of its own gives off the first at once, the others after the time that one takes.
        let first = cell.beginTime == 0 ? 1.0 : 0
        if last == nil { count = from * rate }
        if rate > 0, end >= from {
            let to = count + (end - from) * rate
            var i = max(from == 0 ? first : count.rounded(.down) + 1, (to - Self.most).rounded(.up))
            while i <= to {
                let born = from + (i - count) / rate
                // Not at the very end of its time
                if born < close - 1e-6, off <= 0 || i == 0 { all.append(make(born, Int(i), t)) }
                i += 1
            }
            count = to
        }
        last = max(t, from + lag)
        // The last one takes the place of one that goes: measured.
        var at = 0
        while at < all.count { if t - all[at].born >= all[at].life, all[at].kids.allSatisfy(\.all.isEmpty) { let end = all.removeLast(); if at < all.count { all[at] = end } } else { at += 1 } }
    }
    /// The time by its own clock.
    var now: Double { last ?? 0 }
}

/// A layer that gives off particles.
@MainActor @preconcurrency open class CAEmitterLayer: CALayer, @unchecked Sendable {
    open var emitterCells: [CAEmitterCell]? { didSet {
        let old = rows
        rows = []
        // Without cells there is nothing left; given others, those that were given off live on.
        if !old.isEmpty, emitterCells?.isEmpty == false {
            for (i, c) in (emitterCells ?? []).enumerated() { let r = old.first { r in !r.isOver && !rows.contains { $0 === r } && (r.of === c || r.cell.isLike(c)) } ?? row(c, i); if old.contains(where: { $0 === r }) == false { r.isNew = true }; rows.append(r) }
            for r in old where !rows.contains(where: { $0 === r }) { r.isOver = true; rows.append(r) }
        }
        Frame.ask()
    } }
    private func row(_ c: CAEmitterCell, _ i: Int) -> Emission { Emission(c, UInt64(seed) &* 0x1_0000_0001 &+ UInt64(i) &* 0x1_0001) }
    /// One that gave nothing off gives off as many as it is to at once.
    open var birthRate: Float = 1 { didSet { if oldValue != 0 { turned("birthRate", oldValue) } else { Frame.ask() } } }
    open var lifetime: Float = 1 { didSet { turned("lifetime", oldValue) } }
    open var emitterPosition = CGPoint.zero { didSet { turned("emitterPosition", oldValue) } }
    open var emitterZPosition: CGFloat = 0 { didSet { turned("emitterZPosition", oldValue) } }
    open var emitterSize = CGSize.zero { didSet { turned("emitterSize", oldValue) } }
    open var emitterDepth: CGFloat = 0 { didSet { turned("emitterDepth", oldValue) } }
    open var emitterShape = CAEmitterLayerEmitterShape.point, emitterMode = CAEmitterLayerEmitterMode.volume, renderMode = CAEmitterLayerRenderMode.unordered
    open var preservesDepth = false
    open var velocity: Float = 1 { didSet { turned("velocity", oldValue) } }
    open var scale: Float = 1 { didSet { turned("scale", oldValue) } }
    open var spin: Float = 1 { didSet { turned("spin", oldValue) } }
    open var seed: UInt32 = 0
    private var rows: [Emission] = []

    /// Where one begins, and the way out of the shape there, to which all ways are turned.
    private func origin(_ c: inout Chance) -> (Spot, Spot?) {
        let w = emitterSize.width, h = emitterSize.height, a = c.next(), b = c.next(), d = c.next()
        var p = Spot(x: 0, y: 0, z: 0), out: Spot?
        func edge() -> (CGFloat, CGFloat, Spot) {
            // Along the four sides, from a corner on, and away from each.
            var s = (a + 1) / 2 * 2 * (w + h)
            if s < w { return (s - w / 2, -h / 2, Spot(x: 0, y: -1, z: 0)) }
            s -= w
            if s < h { return (w / 2, s - h / 2, Spot(x: 1, y: 0, z: 0)) }
            s -= h
            return s < w ? (w / 2 - s, h / 2, Spot(x: 0, y: 1, z: 0)) : (-w / 2, h / 2 - (s - w), Spot(x: -1, y: 0, z: 0))
        }
        switch emitterShape {
        case .line:
            p.x = emitterMode == .points ? (a < 0 ? -w / 2 : w / 2) : a * w / 2
            if emitterMode != .points { out = Spot(x: 0, y: -1, z: 0) }
        case .rectangle:
            switch emitterMode {
            case .points: (p.x, p.y) = (a < 0 ? -w / 2 : w / 2, b < 0 ? -h / 2 : h / 2)
            case .outline: (p.x, p.y, out) = edge()
            default: (p.x, p.y) = (a * w / 2, b * h / 2)
            }
        case .cuboid:
            var n = Spot(x: a, y: b, z: d)
            let side = CGFloat(c.next())
            // One of its twelve edges or six sides, whatever their size
            func end(_ v: CGFloat) -> CGFloat { v < 0 ? -1 : 1 }
            if emitterMode == .points { n = Spot(x: end(a), y: end(b), z: end(d)) } else if emitterMode != .volume {
                let along = min(2, Int((side + 1) / 2 * 3)), outline = emitterMode == .outline
                if (along == 0) != outline { n.x = end(a) }
                if (along == 1) != outline { n.y = end(b) }
                if (along == 2) != outline { n.z = end(d) }
                let k: CGFloat = outline ? 0.5.squareRoot() : 1
                out = Spot(x: (along == 0) != outline ? n.x * k : 0, y: (along == 1) != outline ? n.y * k : 0, z: (along == 2) != outline ? n.z * k : 0)
            }
            p = Spot(x: n.x * w / 2, y: n.y * h / 2, z: n.z * emitterDepth / 2)
        case .circle, .sphere:
            if emitterMode == .points { break }
            let ball = emitterShape == .sphere, up = ball ? b : 0, flat = (1 - up * up).squareRoot(), n = Spot(x: cos(a * .pi) * flat, y: sin(a * .pi) * flat, z: up)
            let full = emitterMode == .volume || emitterMode == .surface && !ball
            p = n * (w / 2 * (full ? pow((d + 1) / 2, ball ? 1 / 3 : 1 / 2) : 1))
            if !full { out = n }
        default: break
        }
        return (Spot(x: emitterPosition.x, y: emitterPosition.y, z: emitterZPosition) + p, out)
    }
    /// One that another gives off begins where that is, and is as much larger, turned and coloured as it is then.
    private func make(_ row: Emission, _ born: Double, _ i: Int, of up: (one: Particle, cell: CAEmitterCell)? = nil) -> Particle {
        let c = row.cell, then = born + c.beginTime, parent = up.map { u in (at: u.one.place(then, u.cell), size: u.one.size(then, u.cell), turn: u.one.angle(then), ink: (0..<4).map { u.one.shade($0, then, u.cell) }) }
        var chance = Chance(row.seed, i)
        func some(_ v: CGFloat, _ range: CGFloat) -> CGFloat { range == 0 ? v : v + range / 2 * chance.next() }
        let (spot, out) = parent.map { ($0.at, nil) } ?? origin(&chance)
        let life = Double(some(CGFloat(c.lifetime), CGFloat(c.lifetimeRange))) * Double(lifetime) / max(Double(c.speed), 1e-9)
        let speed = some(c.velocity, c.velocityRange) * CGFloat(velocity), across = c.emissionLongitude, up = c.emissionLatitude
        var way = Spot(x: cos(up) * cos(across), y: cos(up) * sin(across), z: sin(up))
        if let out { way = out.turned(way) }
        // Twice, as Apple's: near the middle there are more, and some are as far from it as the whole range.
        if c.emissionRange != 0 { for _ in 0..<2 { let a = chance.next(), b = chance.next(); way = way.within(abs(c.emissionRange), a, b) } }
        way = way * speed
        let size = some(c.scale, c.scaleRange) * (parent?.size ?? CGFloat(scale)), spin = some(c.spin, c.spinRange) * CGFloat(self.spin), k = (c.color ?? .white).rgba
        var ink = [some(k.0, CGFloat(c.redRange)), some(k.1, CGFloat(c.greenRange)), some(k.2, CGFloat(c.blueRange)), some(k.3, CGFloat(c.alphaRange))]
        if let parent { for i in 0..<4 { ink[i] *= parent.ink[i] } }
        let kids = (c.emitterCells ?? []).enumerated().map { n, one in Emission(one, row.seed &* 31 &+ UInt64(i) &* 7 &+ UInt64(n) &+ 1, still: true) }
        return Particle(born: born, life: life, from: spot, way: way, size: size, turn: parent?.turn ?? 0, spin: spin, ink: ink, kids: kids)
    }
    private func goOn(_ row: Emission) {
        for p in row.all where !p.kids.isEmpty {
            let age = row.now - p.born
            for k in p.kids {
                k.step(to: age, until: p.life, rate: 1, life: 1, runs: speed != 0) { born, i, _ in make(k, born, i, of: (p, row.cell)) }
                goOn(k)
            }
        }
    }
    private func draw(_ row: Emission, into list: DisplayList) {
        let c = row.cell, order = renderMode == .oldestLast ? Array(row.all.reversed()) : row.all, blend: CGBlendMode = renderMode == .additive ? .plusLighter : .normal
        if let (image, done) = c.picture() {
            let plain = (c.color ?? .white).rgba
            let w = CGFloat(image.width), h = CGFloat(image.height), part = CGRect(x: c.contentsRect.minX * w, y: c.contentsRect.minY * h, width: c.contentsRect.width * w, height: c.contentsRect.height * h)
            let s = CGSize(width: part.width / c.contentsScale, height: part.height / c.contentsScale), r = CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height)
            for p in order {
                let age = row.now - p.born
                guard age > 0, age < p.life else { continue }
                let at = p.place(age, c), k = p.size(age, c), alpha = p.shade(3, age, c), (r0, g0, b0) = (p.shade(0, age, c), p.shade(1, age, c), p.shade(2, age, c))
                // One that got smaller than nothing is there again, the other way round.
                guard k != 0, alpha > 0 else { continue }
                list.save()
                list.transform(CGAffineTransform(translationX: at.x, y: at.y).rotated(by: p.angle(age)).scaledBy(x: k, y: k))
                // One that another gave off may have got its colour from that.
                if done, r0 == plain.0, g0 == plain.1, b0 == plain.2 { list.image(image, from: part, to: r, blend: blend, opacity: alpha, smooth: false) } else {
                    list.layer(opacity: alpha, blend: blend, bounds: r.insetBy(dx: -1, dy: -1), filters: [CAEmitterCell.times(r0, g0, b0)])
                    list.image(c.contents as! CGImage, from: part, to: r, smooth: false)
                    list.restore()
                }
                list.restore()
            }
        }
        for p in order { for k in p.kids { draw(k, into: list) } }
    }
    override func writeLayers(into list: DisplayList, scale: CGFloat, under: CATransform3D?) {
        let cells = emitterCells ?? []
        if under == nil, !cells.isEmpty || !rows.isEmpty {
            let t = clock(Frame.time)
            if rows.isEmpty { rows = cells.enumerated().map { row($1, $0) } }
            for row in rows {
                row.step(to: t, rate: Double(birthRate), life: Double(lifetime), runs: speed != 0) { born, i, _ in make(row, born, i) }
                goOn(row)
                draw(row, into: list)
            }
            rows.removeAll { $0.isOver && $0.all.isEmpty }
            if speed != 0, !Self.isStill { Frame.moves = true }
        }
        super.writeLayers(into: list, scale: scale, under: under)
    }

    override var movesAlone: Set<String> { super.movesAlone.union(["birthRate", "lifetime", "emitterPosition", "emitterZPosition", "emitterSize", "emitterDepth", "velocity", "scale", "spin"]) }
    /// A cell by the name that it was given, and what of it is meant.
    private func cell(_ key: String) -> (CAEmitterCell, String)? {
        let parts = key.split(separator: ".", maxSplits: 2).map(String.init)
        guard parts.count == 3, parts[0] == "emitterCells", let c = emitterCells?.first(where: { $0.name == parts[1] }) else { return nil }
        return (c, parts[2])
    }
    override func shown(_ key: String) -> Any? {
        if let (c, k) = cell(key) { return c.shown(k) }
        switch key {
        case "birthRate": return birthRate
        case "lifetime": return lifetime
        case "emitterPosition": return emitterPosition
        case "emitterPosition.x": return emitterPosition.x
        case "emitterPosition.y": return emitterPosition.y
        case "emitterZPosition": return emitterZPosition
        case "emitterSize": return emitterSize
        case "emitterDepth": return emitterDepth
        case "velocity": return velocity
        case "scale": return scale
        case "spin": return spin
        default: return super.shown(key)
        }
    }
    override func show(_ v: Any?, _ key: String) {
        if let (c, k) = cell(key) { c.show(v, k); for r in rows where r.of === c { r.cell.show(v, k) }; return }
        func n(_ change: (Double) -> Void) { if let d = number(v) { change(d) } }
        switch key {
        case "birthRate": n { birthRate = Float($0) }
        case "lifetime": n { lifetime = Float($0) }
        case "emitterPosition": if let p = (v as? NSValue)?.cgPointValue ?? v as? CGPoint { emitterPosition = p }
        case "emitterPosition.x": n { emitterPosition.x = $0 }
        case "emitterPosition.y": n { emitterPosition.y = $0 }
        case "emitterZPosition": n { emitterZPosition = $0 }
        case "emitterSize": if let s = (v as? NSValue)?.cgSizeValue ?? v as? CGSize { emitterSize = s }
        case "emitterDepth": n { emitterDepth = $0 }
        case "velocity": n { velocity = Float($0) }
        case "scale": n { scale = Float($0) }
        case "spin": n { spin = Float($0) }
        default: super.show(v, key)
        }
    }
    open override func value(forKeyPath path: String) -> Any? { cell(path).map { $0.0.shown($0.1) } ?? super.value(forKeyPath: path) }
    open override func setValue(_ v: Any?, forKeyPath path: String) { if cell(path) != nil { show(v, path) } else { super.setValue(v, forKeyPath: path) } }
    override func take(from o: CALayer) {
        super.take(from: o)
        guard let o = o as? CAEmitterLayer else { return }
        (emitterCells, emitterPosition, emitterZPosition, emitterSize, emitterDepth) = (o.emitterCells, o.emitterPosition, o.emitterZPosition, o.emitterSize, o.emitterDepth)
        (emitterShape, emitterMode, renderMode, preservesDepth, seed) = (o.emitterShape, o.emitterMode, o.renderMode, o.preservesDepth, o.seed)
        (birthRate, lifetime, velocity, scale, spin) = (o.birthRate, o.lifetime, o.velocity, o.scale, o.spin)
    }
}
