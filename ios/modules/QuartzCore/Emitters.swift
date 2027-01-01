import CoreGraphics
import Foundation

// Particles. Nothing of one is left to its frames: where it is and how it looks follows from when it was born and from numbers that its
// layer's seed and its place in the row give, so that the same moment always looks the same.

@_foreign public struct CAEmitterLayerEmitterShape: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let point = Self(rawValue: "point"), line = Self(rawValue: "line"), rectangle = Self(rawValue: "rectangle"), cuboid = Self(rawValue: "cuboid"), circle = Self(rawValue: "circle"), sphere = Self(rawValue: "sphere")
}
@_foreign public struct CAEmitterLayerEmitterMode: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let points = Self(rawValue: "points"), outline = Self(rawValue: "outline"), surface = Self(rawValue: "surface"), volume = Self(rawValue: "volume")
}
@_foreign public struct CAEmitterLayerRenderMode: Hashable, Sendable {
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
    public required override init() { super.init() }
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

    private static let numbers = ["birthRate", "lifetime", "lifetimeRange", "emissionLatitude", "emissionLongitude", "emissionRange", "velocity", "velocityRange", "xAcceleration", "yAcceleration", "zAcceleration", "scale", "scaleRange", "scaleSpeed", "spin", "spinRange", "redRange", "greenRange", "blueRange", "alphaRange", "redSpeed", "greenSpeed", "blueSpeed", "alphaSpeed", "contentsScale", "beginTime", "duration", "speed", "timeOffset"]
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
        list.image(image, to: r, quality: .none)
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
}
private final class Particle {
    let born: Double, life: Double, from: Spot, way: Spot, size: CGFloat, spin: CGFloat, ink: [CGFloat], kids: [Emission]
    init(born: Double, life: Double, from: Spot, way: Spot, size: CGFloat, spin: CGFloat, ink: [CGFloat], kids: [Emission]) { (self.born, self.life, self.from, self.way, self.size, self.spin, self.ink, self.kids) = (born, life, from, way, size, spin, ink, kids) }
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
    let cell: CAEmitterCell, seed: UInt64
    private var count = 0.0, last: Double?
    private(set) var all: [Particle] = []
    init(_ c: CAEmitterCell, _ s: UInt64) { (cell, seed) = (c, s) }
    /// A cell makes no more than this at a time, whatever its rate.
    private static let most = 20_000.0
    /// Goes on to a time of whoever has the cell. `until` is when he is no more.
    func step(to time: Double, until: Double = .infinity, rate more: Double, life: Double, _ make: (Double, Int, Double) -> Particle) {
        func own(_ t: Double) -> Double { (t - cell.beginTime) * Double(cell.speed) + cell.timeOffset }
        let t = own(time)
        if let last, t < last { (self.last, count, all) = (nil, 0, []) }
        let rate = cell.isEnabled ? Double(cell.birthRate) * more : 0, end = min(t, own(until), cell.duration)
        let from = last ?? max(0, t - cell.reach * max(1, life) - (rate > 0 ? 1 / rate : 0))
        if last == nil { count = from * rate }
        if rate > 0, end >= from {
            let to = count + (end - from) * rate
            var i = max(count.rounded(.down) + 1, (to - Self.most).rounded(.up))
            while i <= to { all.append(make(from + (i - count) / rate, Int(i), t)); i += 1 }
            count = to
        }
        last = max(t, from)
        all.removeAll { p in t - p.born >= p.life && p.kids.allSatisfy(\.all.isEmpty) }
    }
    /// The time by its own clock.
    var now: Double { last ?? 0 }
}

/// A layer that gives off particles.
@MainActor @preconcurrency open class CAEmitterLayer: CALayer, @unchecked Sendable {
    open var emitterCells: [CAEmitterCell]? { didSet { rows = []; Frame.ask() } }
    open var birthRate: Float = 1 { didSet { turned("birthRate", oldValue) } }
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

    /// Where one begins, and which way is out of the shape there.
    private func origin(_ c: inout Chance) -> (Spot, CGFloat) {
        let w = emitterSize.width, h = emitterSize.height, a = c.next(), b = c.next(), d = c.next()
        var p = Spot(x: 0, y: 0, z: 0), turn: CGFloat = 0
        func edge(_ w: CGFloat, _ h: CGFloat) -> (CGFloat, CGFloat) {
            // Along the four sides, from a corner on.
            var s = (a + 1) / 2 * 2 * (w + h)
            if s < w { return (s - w / 2, -h / 2) }
            s -= w
            if s < h { return (w / 2, s - h / 2) }
            s -= h
            return s < w ? (w / 2 - s, h / 2) : (-w / 2, h / 2 - (s - w))
        }
        switch emitterShape {
        case .line: p.x = emitterMode == .points ? (a < 0 ? -w / 2 : w / 2) : a * w / 2
        case .rectangle, .cuboid:
            switch emitterMode {
            case .points: (p.x, p.y) = (a < 0 ? -w / 2 : w / 2, b < 0 ? -h / 2 : h / 2)
            case .outline: (p.x, p.y) = edge(w, h)
            default: (p.x, p.y) = (a * w / 2, b * h / 2)
            }
            if emitterShape == .cuboid { p.z = (emitterMode == .points || emitterMode == .outline ? (d < 0 ? -1 : 1) : d) * emitterDepth / 2 }
        case .circle, .sphere:
            turn = a * .pi
            if emitterMode == .points { (p, turn) = (Spot(x: 0, y: 0, z: 0), 0); break }
            var r = w / 2
            if emitterShape == .sphere { let up = b; (r, p.z) = (r * (1 - up * up).squareRoot(), r * up) }
            if emitterMode == .volume || emitterMode == .surface && emitterShape == .circle { let k = ((d + 1) / 2).squareRoot(); (r, p.z) = (r * k, p.z * k) }
            (p.x, p.y) = (cos(turn) * r, sin(turn) * r)
        default: break
        }
        return (Spot(x: emitterPosition.x, y: emitterPosition.y, z: emitterZPosition) + p, turn)
    }
    private func make(_ row: Emission, _ born: Double, _ i: Int, top: Bool, _ from: Spot?) -> Particle {
        let c = row.cell
        var chance = Chance(row.seed, i)
        func some(_ v: CGFloat, _ range: CGFloat) -> CGFloat { range == 0 ? v : v + range / 2 * chance.next() }
        let (spot, turn) = from.map { ($0, 0) } ?? origin(&chance)
        let life = Double(some(CGFloat(c.lifetime), CGFloat(c.lifetimeRange))) * (top ? Double(lifetime) : 1)
        let speed = some(c.velocity, c.velocityRange) * (top ? CGFloat(velocity) : 1), across = some(c.emissionLongitude, c.emissionRange) + turn, up = c.emissionLatitude
        let way = Spot(x: cos(up) * cos(across), y: cos(up) * sin(across), z: sin(up)) * speed
        let size = some(c.scale, c.scaleRange) * (top ? CGFloat(scale) : 1), spin = some(c.spin, c.spinRange) * (top ? CGFloat(self.spin) : 1), k = (c.color ?? .white).rgba
        let ink = [some(k.0, CGFloat(c.redRange)), some(k.1, CGFloat(c.greenRange)), some(k.2, CGFloat(c.blueRange)), some(k.3, CGFloat(c.alphaRange))]
        let kids = (c.emitterCells ?? []).enumerated().map { n, one in Emission(one, row.seed &* 31 &+ UInt64(i) &* 7 &+ UInt64(n) &+ 1) }
        return Particle(born: born, life: life, from: spot, way: way, size: size, spin: spin, ink: ink, kids: kids)
    }
    private func goOn(_ row: Emission) {
        for p in row.all where !p.kids.isEmpty {
            let age = row.now - p.born
            for k in p.kids {
                k.step(to: age, until: p.life, rate: 1, life: 1) { born, i, _ in make(k, born, i, top: false, p.place(born, row.cell)) }
                goOn(k)
            }
        }
    }
    private func draw(_ row: Emission, into list: DisplayList) {
        let c = row.cell, order = renderMode == .oldestLast ? Array(row.all.reversed()) : row.all, blend: CGBlendMode = renderMode == .additive ? .plusLighter : .normal
        if let (image, done) = c.picture() {
            let w = CGFloat(image.width), h = CGFloat(image.height), part = CGRect(x: c.contentsRect.minX * w, y: c.contentsRect.minY * h, width: c.contentsRect.width * w, height: c.contentsRect.height * h)
            let s = CGSize(width: part.width / c.contentsScale, height: part.height / c.contentsScale), r = CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height)
            for p in order {
                let age = row.now - p.born, a = CGFloat(age)
                guard age > 0, age < p.life else { continue }
                func shade(_ i: Int, _ by: Float) -> CGFloat { max(0, min(1, p.ink[i] + CGFloat(by) * a)) }
                let at = p.place(age, c), k = p.size + c.scaleSpeed * a, alpha = shade(3, c.alphaSpeed)
                guard k > 0, alpha > 0 else { continue }
                list.save()
                list.transform(CGAffineTransform(translationX: at.x, y: at.y).rotated(by: p.spin * a).scaledBy(x: k, y: k))
                if done { list.image(image, from: part, to: r, blend: blend, opacity: alpha, smooth: false) } else {
                    list.layer(opacity: alpha, blend: blend, bounds: r.insetBy(dx: -1, dy: -1), filters: [CAEmitterCell.times(shade(0, c.redSpeed), shade(1, c.greenSpeed), shade(2, c.blueSpeed))])
                    list.image(image, from: part, to: r, smooth: false)
                    list.restore()
                }
                list.restore()
            }
        }
        for p in order { for k in p.kids { draw(k, into: list) } }
    }
    override func writeLayers(into list: DisplayList, scale: CGFloat, under: CATransform3D?) {
        if under == nil, let cells = emitterCells, !cells.isEmpty {
            let t = clock(Frame.time)
            if rows.isEmpty { rows = cells.enumerated().map { Emission($1, UInt64(seed) &* 0x1_0000_0001 &+ UInt64($0) &* 0x1_0001) } }
            for row in rows {
                row.step(to: t, rate: Double(birthRate), life: Double(lifetime)) { born, i, _ in make(row, born, i, top: true, nil) }
                goOn(row)
                draw(row, into: list)
            }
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
        if let (c, k) = cell(key) { return c.show(v, k) }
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
    open override func setValue(_ v: Any?, forKeyPath path: String) { if let (c, k) = cell(path) { c.show(v, k) } else { super.setValue(v, forKeyPath: path) } }
    override func take(from o: CALayer) {
        super.take(from: o)
        guard let o = o as? CAEmitterLayer else { return }
        (emitterCells, emitterPosition, emitterZPosition, emitterSize, emitterDepth) = (o.emitterCells, o.emitterPosition, o.emitterZPosition, o.emitterSize, o.emitterDepth)
        (emitterShape, emitterMode, renderMode, preservesDepth, seed) = (o.emitterShape, o.emitterMode, o.renderMode, o.preservesDepth, o.seed)
        (birthRate, lifetime, velocity, scale, spin) = (o.birthRate, o.lifetime, o.velocity, o.scale, o.spin)
    }
}
