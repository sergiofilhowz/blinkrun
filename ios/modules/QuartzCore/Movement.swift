import CoreGraphics

// What the animations of a layer make of it at a moment. The layer's own values are where it is going: they stay as they are, and
// what shows is put in their place only while a picture is made.

extension Frame {
    /// The moment that pictures are of, when it isn't now: for the same picture every time.
    nonisolated(unsafe) public static var stands: CFTimeInterval?
    /// Whether something was on its way in the last picture, so that the next one will be another.
    nonisolated(unsafe) public static var moves = false
    /// Whether what goes round for ever stands still: a test that waits until nothing moves doesn't wait for that, as Apple's doesn't.
    nonisolated(unsafe) public static var spinsNot = false
    public static var time: CFTimeInterval { stands ?? held ?? CACurrentMediaTime() }
    /// All that is laid out together is laid out for one moment.
    nonisolated(unsafe) private static var held: CFTimeInterval?
    public static func atOnce(_ body: () -> Void) { let was = held; held = time; body(); held = was }
    /// Who has something that says at every picture how it is on its way, and the moment that they said it of.
    nonisolated(unsafe) private static var beating: [() -> Bool] = [], beaten = 0.0
    /// `beat` says whether there is still something.
    public static func beats(_ beat: @escaping () -> Bool) { beating.append(beat) }
    public static func beat() { beaten = time; let all = beating; beating = []; beating += all.filter { $0() } }
    /// Before a picture, where the last time is too long ago for it.
    public static func beatsIfLate() { if !beating.isEmpty, abs(time - beaten) > 1 / 90 { beat() } }
}

/// A bow from 0 to 1, by the two points that pull at it.
@_spi(Modules) public func bow(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, at x: Double) -> Double {
    if x <= 0 { return 0 }
    if x >= 1 { return 1 }
    if x1 == y1 && x2 == y2 { return x }
    func along(_ t: Double, _ p: Double, _ q: Double) -> Double { let u = 1 - t; return 3 * u * u * t * p + 3 * u * t * t * q + t * t * t }
    var (lo, hi) = (0.0, 1.0)
    for _ in 0..<40 { let m = (lo + hi) / 2; if along(m, x1, x2) < x { lo = m } else { hi = m } }
    return along((lo + hi) / 2, y1, y2)
}
extension CAMediaTimingFunction {
    @_spi(Modules) public func value(at x: Double) -> Double { bow(Double(points.0), Double(points.1), Double(points.2), Double(points.3), at: x) }
    public func getControlPoint(at i: Int, values: UnsafeMutablePointer<Float>) { (values[0], values[1]) = i <= 0 ? (0, 0) : i == 1 ? (points.0, points.1) : i == 2 ? (points.2, points.3) : (1, 1) }
}

/// A mass on a spring: how far it has gone of 1 after some seconds, with a push at the start.
@_spi(Modules) public func springs(_ t: Double, mass: Double, stiffness: Double, damping: Double, push: Double, over: Bool = false) -> Double {
    guard t > 0 else { return 0 }
    // One that is held back more than it takes not to swing isn't slower for it, unless that is asked for.
    let w = (stiffness / mass).squareRoot(), all = damping / (2 * (stiffness * mass).squareRoot()), z = over ? all : min(1, all)
    if z < 1 { let d = w * (1 - z * z).squareRoot(); return 1 - exp(-z * w * t) * (cos(d * t) + (z * w - push) / d * sin(d * t)) }
    if z == 1 { return 1 - exp(-w * t) * (1 + (w - push) * t) }
    let s = w * (z * z - 1).squareRoot(), a = -z * w + s, b = -z * w - s
    // Both ways to rest at once, a slow and a quick one.
    let p = (-push - b) / (a - b)
    return 1 - (p * exp(a * t) + (1 - p) * exp(b * t))
}

// MARK: Values

/// What another module has for values that lie between two others: places and turns in a room, for one.
@_spi(Modules) public protocol Mixable {
    func mixed(_ other: Any, _ t: Double) -> Any
    func added(_ other: Any) -> Any
}
/// A value as numbers that can be between two others, and what makes the value of them again.
struct Parts {
    var all: [Double]
    let back: ([Double]) -> Any
    init(_ all: [Double], _ back: @escaping ([Double]) -> Any) { (self.all, self.back) = (all, back) }

    /// A transform, however it was given
    static func turn(_ v: Any?) -> CATransform3D? {
        if let t = v as? CATransform3D { return t }
        if let t = v as? CGAffineTransform { return CATransform3D(t) }
        return (v as? NSValue).flatMap { $0 is NSNumber ? nil : turn($0.held) }
    }
    init?(_ v: Any?) {
        if let n = number(v) { self.init([n]) { CGFloat($0[0]) }; return }
        switch v {
        case let p as CGPoint: self.init([p.x, p.y]) { CGPoint(x: $0[0], y: $0[1]) }
        case let s as CGSize: self.init([s.width, s.height]) { CGSize(width: $0[0], height: $0[1]) }
        case let r as CGRect: self.init([r.minX, r.minY, r.width, r.height]) { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) }
        case let c as CGColor: let c = c.rgba; self.init([c.red, c.green, c.blue, c.alpha]) { CGColor(red: $0[0], green: $0[1], blue: $0[2], alpha: $0[3]) }
        case let t as CGAffineTransform: self.init(CATransform3D(t))
        case let t as CATransform3D: let n = t.taken; self.init(n) { CATransform3D(taken: $0) }
        case let p as CGPath:
            var n: [Double] = []
            for s in p.steps { switch s { case .move(let a), .line(let a): n += [a.x, a.y]; case .quad(let a, let c): n += [a.x, a.y, c.x, c.y]; case .curve(let a, let b, let c): n += [a.x, a.y, b.x, b.y, c.x, c.y]; case .close: break } }
            self.init(n) { n in
                var i = 0
                func next() -> CGPoint { defer { i += 2 }; return CGPoint(x: n[i], y: n[i + 1]) }
                return CGPath(steps: p.steps.map { s in
                    switch s {
                    case .move: return .move(next())
                    case .line: return .line(next())
                    case .quad: let a = next(); return .quad(a, control: next())
                    case .curve: let a = next(), b = next(); return .curve(a, b, next())
                    case .close: return .close
                    }
                })
            }
        case let list as [Any]:
            let parts = list.compactMap { Parts($0) }
            guard parts.count == list.count else { return nil }
            self.init(parts.flatMap(\.all)) { n in var i = 0; return parts.map { p -> Any in defer { i += p.all.count }; return p.back(Array(n[i..<i + p.all.count])) } }
        case let v as NSValue where v.held is CGPoint || v.held is CGSize || v.held is CGRect || v.held is CATransform3D || v.held is CGAffineTransform: self.init(v.held)
        default: return nil
        }
    }
    /// What an NSValue holds, and all else as it is
    static func open(_ v: Any) -> Any { v is NSNumber ? v : (v as? NSValue)?.held ?? v }
    /// Two paths of as many steps, where a line in one is a curve in the other: each such line becomes a curve whose control points lie on its ends.
    private static func alike(_ a: CGPath, _ b: CGPath) -> (CGPath, CGPath)? {
        func kind(_ s: PathStep) -> Int { switch s { case .move: return 0; case .line: return 1; case .quad: return 2; case .curve: return 3; case .close: return 4 } }
        guard a.steps.count == b.steps.count, a.steps.map(kind) != b.steps.map(kind) else { return nil }
        func curved(_ p: CGPath, _ other: [PathStep]) -> CGPath? {
            var at = CGPoint.zero, start = CGPoint.zero, out: [PathStep] = []
            for (s, o) in zip(p.steps, other) {
                let from = at, same = kind(s) == kind(o)
                switch s {
                case .move(let p): (at, start) = (p, p); guard same else { return nil }; out.append(s)
                case .close: at = start; guard same else { return nil }; out.append(s)
                case .line(let p): at = p; out.append(same ? s : .curve(from, p, p))
                case .quad(let p, let c): at = p; out.append(same ? s : .curve(CGPoint(x: (from.x + 2 * c.x) / 3, y: (from.y + 2 * c.y) / 3), CGPoint(x: (p.x + 2 * c.x) / 3, y: (p.y + 2 * c.y) / 3), p))
                case .curve(_, _, let p): at = p; out.append(s)
                }
            }
            return CGPath(steps: out)
        }
        guard let p = curved(a, b.steps), let q = curved(b, a.steps), p.steps.map(kind) == q.steps.map(kind) else { return nil }
        return (p, q)
    }
    static func mix(_ a: Any, _ b: Any, _ t: Double) -> Any {
        let a = open(a), b = open(b)
        if let a = a as? CGImage, let b = b as? CGImage { return Fade(from: a, to: b, at: t) }
        if let a = a as? Mixable { return a.mixed(b, t) }
        if let p = a as? CGPath, let q = b as? CGPath, let (p, q) = alike(p, q) { return Parts(q)!.back(Parts(p)!.turned(to: Parts(q)!, t, isTurn: false)) }
        // Two that aren't made alike have nothing between them.
        guard let p = Parts(a), let q = Parts(b), p.all.count == q.all.count else { return t < 1 && t <= 0 ? a : b }
        return q.back(p.turned(to: q, t, isTurn: a is CATransform3D))
    }
    static func add(_ a: Any, _ b: Any) -> Any {
        let a = open(a), b = open(b)
        if let a = a as? CATransform3D, let b = b as? CATransform3D { return b.then(a) }
        if let a = a as? Mixable { return a.added(b) }
        guard let p = Parts(a), let q = Parts(b), p.all.count == q.all.count else { return b }
        return p.back(zip(p.all, q.all).map { $0 + $1 })
    }
    static func far(_ a: Any, _ b: Any) -> Double {
        guard let p = Parts(a), let q = Parts(b) else { return 0 }
        return zip(p.all, q.all).reduce(0) { $0 + ($1.0 - $1.1) * ($1.0 - $1.1) }.squareRoot()
    }
    private func turned(to q: Parts, _ t: Double, isTurn: Bool) -> [Double] {
        var out = zip(all, q.all).map { $0 + ($1 - $0) * t }
        guard isTurn else { return out }
        // The turn goes along the shorter way around, at an even speed.
        let a = Array(all[9..<13]), b = Array(q.all[9..<13])
        var c = zip(a, b).reduce(0) { $0 + $1.0 * $1.1 }
        let sign = c < 0 ? -1.0 : 1
        c = min(1, abs(c))
        let whole = acos(c), s = sin(whole), (ka, kb) = s < 1e-6 ? (1 - t, t) : (sin((1 - t) * whole) / s, sin(t * whole) / s)
        for i in 0..<4 { out[9 + i] = ka * a[i] + kb * sign * b[i] }
        return out
    }
}
/// One picture on its way to being another.
struct Fade { let from: CGImage, to: CGImage, at: Double }

extension CATransform3D {
    /// Taken apart: where it moves (3), how it scales (3) and slants (3), how it turns (a quaternion, 4) and what makes far things small (4).
    var taken: [Double] {
        var r = [[m11, m12, m13], [m21, m22, m23], [m31, m32, m33]].map { $0.map(Double.init) }
        func dot(_ a: [Double], _ b: [Double]) -> Double { a[0] * b[0] + a[1] * b[1] + a[2] * b[2] }
        func size(_ a: [Double]) -> Double { dot(a, a).squareRoot() }
        func less(_ a: [Double], _ b: [Double], _ k: Double) -> [Double] { [a[0] - k * b[0], a[1] - k * b[1], a[2] - k * b[2]] }
        var s = [0.0, 0, 0], slant = [0.0, 0, 0]
        s[0] = size(r[0]); if s[0] > 0 { r[0] = r[0].map { $0 / s[0] } }
        slant[0] = dot(r[0], r[1]); r[1] = less(r[1], r[0], slant[0])
        s[1] = size(r[1]); if s[1] > 0 { r[1] = r[1].map { $0 / s[1] }; slant[0] /= s[1] }
        slant[1] = dot(r[0], r[2]); r[2] = less(r[2], r[0], slant[1])
        slant[2] = dot(r[1], r[2]); r[2] = less(r[2], r[1], slant[2])
        s[2] = size(r[2]); if s[2] > 0 { r[2] = r[2].map { $0 / s[2] }; slant[1] /= s[2]; slant[2] /= s[2] }
        func across(_ a: Int, _ b: Int) -> Double { let one = r[1][a] * r[2][b], two = r[1][b] * r[2][a]; return one - two }
        let cross: [Double] = [across(1, 2), across(2, 0), across(0, 1)]
        if dot(r[0], cross) < 0 { for i in 0..<3 { s[i] = -s[i]; r[i] = r[i].map { -$0 } } }
        func part(_ x: Double, _ y: Double, _ z: Double) -> Double { let all = 1 + x * r[0][0] + y * r[1][1] + z * r[2][2]; return 0.5 * max(all, 0).squareRoot() }
        let q: [Double] = [part(1, -1, -1), part(-1, 1, -1), part(-1, -1, 1), part(1, 1, 1)]
        // Half a turn has no w, and only the largest of them says which way the others go.
        let most = (0..<4).max { q[$0] < q[$1] }!, xy = r[0][1] + r[1][0], xz = r[0][2] + r[2][0], yz = r[1][2] + r[2][1], wx = r[1][2] - r[2][1], wy = r[2][0] - r[0][2], wz = r[0][1] - r[1][0]
        let pairs = [[0, xy, xz, wx], [xy, 0, yz, wy], [xz, yz, 0, wz], [wx, wy, wz, 0]][most]
        var turn = (0..<4).map { $0 == most || pairs[$0] >= 0 ? q[$0] : -q[$0] }
        if turn[3] < 0 { turn = turn.map { -$0 } }
        var all: [Double] = [Double(m41), Double(m42), Double(m43)]
        all += s
        all += slant
        all += turn
        all += [Double(m14), Double(m24), Double(m34), Double(m44)]
        return all
    }
    init(taken n: [Double]) {
        let (x, y, z, w) = (n[9], n[10], n[11], n[12])
        func two(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double { 2 * (a * b + c * d) }
        let r: [[Double]] = [[1 - two(y, y, z, z), two(x, y, z, w), two(x, z, -y, w)], [two(x, y, -z, w), 1 - two(x, x, z, z), two(y, z, x, w)], [two(x, z, y, w), two(y, z, -x, w), 1 - two(x, x, y, y)]]
        func row(_ k: [Double]) -> [Double] {
            var all: [Double] = [0, 0, 0]
            for i in 0..<3 { for c in 0..<3 { all[c] += k[i] * r[i][c] } }
            return all
        }
        let a = row([n[3], 0, 0]), b = row([n[6] * n[4], n[4], 0]), c = row([n[7] * n[5], n[8] * n[5], n[5]])
        let all: [Double] = [a[0], a[1], a[2], n[13], b[0], b[1], b[2], n[14], c[0], c[1], c[2], n[15], n[0], n[1], n[2], n[16]]
        self.init(all.map { CGFloat($0) })
    }
    /// The turns around x, y and z, in this order.
    private var turns: [Double] {
        let r = CATransform3D(taken: ([0, 0, 0, 1, 1, 1, 0, 0, 0] as [Double]) + Array(taken[9..<13]) + ([0, 0, 0, 1] as [Double]))
        return [atan2(Double(r.m23), Double(r.m33)), asin(max(-1, min(1, Double(-r.m13)))), atan2(Double(r.m12), Double(r.m11))]
    }
    func part(_ name: Substring) -> Any? {
        let n = taken
        switch name {
        case "translation": return CGSize(width: n[0], height: n[1])
        case "translation.x": return CGFloat(n[0])
        case "translation.y": return CGFloat(n[1])
        case "translation.z": return CGFloat(n[2])
        case "scale": return CGFloat((n[3] + n[4] + n[5]) / 3)
        case "scale.x": return CGFloat(n[3])
        case "scale.y": return CGFloat(n[4])
        case "scale.z": return CGFloat(n[5])
        case "rotation.x": return CGFloat(turns[0])
        case "rotation.y": return CGFloat(turns[1])
        case "rotation", "rotation.z": return CGFloat(turns[2])
        default: return nil
        }
    }
    func with(_ name: Substring, _ v: Any) -> CATransform3D? {
        var n = taken
        if name == "translation" {
            guard let p = Parts(v), p.all.count == 2 else { return nil }
            (n[0], n[1]) = (p.all[0], p.all[1])
            return CATransform3D(taken: n)
        }
        guard let x = number(v) else { return nil }
        switch name {
        case "translation.x": n[0] = x
        case "translation.y": n[1] = x
        case "translation.z": n[2] = x
        case "scale": (n[3], n[4], n[5]) = (x, x, x)
        case "scale.x": n[3] = x
        case "scale.y": n[4] = x
        case "scale.z": n[5] = x
        case "rotation.x", "rotation.y", "rotation", "rotation.z":
            var t = turns
            t[name == "rotation.x" ? 0 : name == "rotation.y" ? 1 : 2] = x
            let r = CATransform3DMakeRotation(t[0], 1, 0, 0).then(CATransform3DMakeRotation(t[1], 0, 1, 0)).then(CATransform3DMakeRotation(t[2], 0, 0, 1)), q = r.taken
            for i in 9..<13 { n[i] = q[i] }
        default: return nil
        }
        return CATransform3D(taken: n)
    }
}

// MARK: Times

extension CAAnimation {
    /// How long it moves, by its own clock.
    var whole: Double {
        let once = duration * (autoreverses ? 2 : 1)
        return repeatDuration > 0 ? repeatDuration : once * Double(repeatCount > 0 ? repeatCount : 1)
    }
    /// Which part of it there is at a time of the clock it goes by, how often it went before, and the seconds in it. Nothing before and after, if it doesn't say that it holds on.
    func moment(_ outside: Double) -> (part: Double, turns: Double, seconds: Double)? {
        if let meter { let p = meter.part; return (p, 0, p * duration) }
        var t = (outside - beginTime) * Double(speed)
        if t < 0 { guard fillMode == .backwards || fillMode == .both else { return nil }; t = 0 }
        let end = t >= whole
        // At its very end it is still there.
        if end { guard t == whole || fillMode == .forwards || fillMode == .both else { return nil }; t = whole }
        guard duration > 0 else { return (1, 0, 0) }
        // What is left out at the start comes after the end.
        let once = duration * (autoreverses ? 2 : 1), begun = t
        t += timeOffset
        var turns = (t / once).rounded(.down)
        if t > whole, begun < whole { turns = 0; t = t.truncatingRemainder(dividingBy: once) }
        // At its very end it is where the last turn ends, not where another begins.
        if end, turns > 0, turns * once == t { turns -= 1 }
        var s = t - turns * once
        if s > duration { s = once - s }
        return (s / duration, turns, s)
    }
    /// Whether it still has something to say after a time of the clock it goes by.
    @_spi(Modules) public func goes(after t: Double) -> Bool { (t - beginTime) * Double(speed) + timeOffset < whole }
    /// What it says at a time, by the names of what it changes: `now` gives what there is.
    @_spi(Modules) public func say(at t: Double, _ now: (String) -> Any?, _ put: (String, Any) -> Void) {
        guard let m = moment(t) else { return }
        if let g = self as? CAAnimationGroup {
            let part = g.timingFunction.map { $0.value(at: m.part) } ?? m.part
            for one in g.animations ?? [] { if one.duration == 0 { one.duration = g.duration }; one.say(at: part * g.duration, now, put) }
            return
        }
        guard let a = self as? CAPropertyAnimation, let key = a.keyPath, let old = now(key) ?? a.standin else { return }
        let was = a.valueFunction?.numbers(old) ?? old
        guard var v = a.value(m.part, m.seconds, was) else { return }
        if a.isCumulative, m.turns > 0, let last = a.value(1, a.duration, was) { for _ in 0..<Int(m.turns) { v = Parts.add(last, v) } }
        if let f = a.valueFunction { guard let t = f.transform(v) else { return }; v = t }
        if a.isAdditive { v = Parts.add(old, v) }
        put(key, v)
        if let w = a as? CAKeyframeAnimation, let turn = w.turn(m.part) { put("turn", turn) }
    }
}

extension CALayer {
    /// The names of what an animation can change, by what is kept: `position` for `position.x`.
    static func base(_ key: String) -> String { for one in ["position", "bounds", "transform", "sublayerTransform", "anchorPoint", "shadowOffset", "contentsRect"] where key.hasPrefix(one + ".") { return one }; return key }

    /// Its clock: that of its superlayer, faster or slower, or standing.
    func clock(_ t: CFTimeInterval) -> CFTimeInterval { ((superlayer?.below(t) ?? t) - beginTime) * Double(speed) + timeOffset }
    func unclock(_ t: CFTimeInterval) -> CFTimeInterval { let up = speed == 0 ? beginTime : (t - timeOffset) / Double(speed) + beginTime; return superlayer?.unclock(up) ?? up }

    /// The next picture that somebody waits for.
    nonisolated(unsafe) private static var due = Double.infinity
    private static func wakes(in t: Double) {
        let at = CACurrentMediaTime() + t
        guard at < due - 1e-3 else { return }
        due = at
        Frame.after(t) { if due == at { due = .infinity }; Frame.ask() }
    }
    /// A layer has a time too: before it begins and after its `duration` there is nothing of it, unless it is to be filled. A mask is always there.
    var hasTime: Bool {
        guard beginTime != 0 || duration < .infinity, superlayer?.mask !== self else { return true }
        let t = Frame.time, since = (superlayer?.below(t) ?? t) - beginTime, gone = since < 0 ? since * max(1e-9, Double(speed)) : since * Double(speed), all = repeatDuration > 0 ? repeatDuration : duration * (autoreverses ? 2 : 1) * Double(repeatCount > 0 ? repeatCount : 1)
        let next = gone < 0 ? -gone : all - gone
        if next > 0, next < .infinity, speed != 0 { Self.wakes(in: next / Double(abs(speed))) }
        return gone < 0 ? fillMode == .backwards || fillMode == .both : gone <= all || fillMode == .forwards || fillMode == .both
    }
    /// Puts what its animations say in the place of its values. Gives back what brings those back, or nothing if none is on its way.
    func enact(_ time: CFTimeInterval) -> (() -> Void)? {
        let t = clock(time)
        var was: [(String, Any?)] = [], any = false
        func put(_ a: CAAnimation, _ t: Double) {
            a.say(at: t, { shown($0) }) { key, v in
                // What goes along a path turns with it.
                let turn = key == "turn", base = turn ? "transform" : Self.base(key)
                if !was.contains(where: { $0.0 == base }) { was.append((base, shown(base))) }
                Self.quietly { if turn { transform = CATransform3DMakeRotation(v as! Double, 0, 0, 1).then(transform) } else { show(v, key) } }
            }
        }
        for (_, a) in animations {
            if a is CATransition || Self.isPast && a.isNew { continue }
            if let m = a.meter { any = any || m.isMoving; put(a, t); continue }
            any = any || a.speed != 0 && a.goes(after: t)
            put(a, t)
        }
        if any, speed != 0 { Frame.moves = true }
        guard !was.isEmpty else { return nil }
        return { Self.quietly { for (key, v) in was { self.show(v, key) } } }
    }
    static func quietly(_ body: () -> Void) { let was = isQuiet; isQuiet = true; body(); isQuiet = was }

    /// Among others: what shows of a part of it, by its name, and to put another in its place.
    @_spi(Modules) public func look(_ key: String) -> Any? { shown(key) }
}

extension CAPropertyAnimation {
    /// What takes the place of nothing, for a colour or a path that comes out of none.
    var standin: Any? {
        if let a = self as? CABasicAnimation { return a.fromValue ?? a.toValue ?? a.byValue }
        return (self as? CAKeyframeAnimation)?.values?.first
    }
    /// What it says after a part of its time, on a layer that has `old`.
    func value(_ part: Double, _ seconds: Double, _ old: Any) -> Any? {
        if let k = self as? CAKeyframeAnimation { return k.at(timingFunction.map { $0.value(at: part) } ?? part) }
        guard let b = self as? CABasicAnimation else { return nil }
        let p: Double
        if let s = self as? CASpringAnimation { p = springs(seconds, mass: s.mass, stiffness: s.stiffness, damping: s.damping, push: s.initialVelocity, over: s.allowsOverdamping) }
        else { p = timingFunction.map { $0.value(at: part) } ?? part }
        switch (b.fromValue, b.toValue, b.byValue) {
        case (let a?, let z?, _): return Parts.mix(a, z, p)
        case (let a?, nil, let d?): return Parts.mix(a, Parts.add(a, d), p)
        case (nil, let z?, let d?): return Parts.mix(Parts.add(z, Parts.mix(d, Parts.add(d, d), -2)), z, p)
        case (let a?, nil, nil): return Parts.mix(a, old, p)
        case (nil, let z?, nil): return Parts.mix(old, z, p)
        case (nil, nil, let d?): return Parts.mix(old, Parts.add(old, d), p)
        default: return nil
        }
    }
}

@_foreign public struct CAAnimationRotationMode: NamedText, Hashable, Sendable { public let rawValue: String; public static let rotateAuto = Self(rawValue: "auto"), rotateAutoReverse = Self(rawValue: "autoReverse") }
extension CAKeyframeAnimation {
    private var isPaced: Bool { calculationMode == .paced || calculationMode == .cubicPaced }
    private var isCubic: Bool { calculationMode == .cubic || calculationMode == .cubicPaced }
    /// In which piece it is, and how far.
    private func piece(_ t: Double, _ n: Int, far: (Int) -> Double) -> (Int, Double) { var none: [Double] = []; return piece(t, n, times: &none, far: far) }
    /// `times` becomes how long each of them lasts.
    private func piece(_ t: Double, _ n: Int, times all: inout [Double], far: (Int) -> Double) -> (Int, Double) {
        guard n > 0 else { return (0, 0) }
        var times: [Double]
        if isPaced { var sum = 0.0; times = [0]; for i in 0..<n { sum += far(i); times.append(sum) }; times = times.map { sum > 0 ? $0 / sum : 0 } }
        else if let k = keyTimes, k.count >= n { times = k.map(\.doubleValue); if times.count == n { times.append(1) } }
        else { times = (0...n).map { Double($0) / Double(n) } }
        all = (0..<n).map { times[$0 + 1] - times[$0] }
        var i = 0
        while i < n - 1, t >= times[i + 1] { i += 1 }
        let long = times[i + 1] - times[i], u = long > 0 ? max(0, min(1, (t - times[i]) / long)) : 1
        return (i, (timingFunctions.flatMap { i < $0.count ? $0[i] : nil })?.value(at: u) ?? u)
    }
    func at(_ t: Double) -> Any? {
        if let path { return way(path, t).map { CGPoint(x: $0.0.x, y: $0.0.y) } }
        // Of a single value it has nothing to say, also where nothing is between two.
        guard let values, values.count > 1 else { return nil }
        let n = values.count
        if calculationMode == .discrete { return values[piece(t, n) { _ in 1 }.0] }
        var long: [Double] = []
        let (i, u) = piece(t, n - 1, times: &long) { Parts.far(values[$0], values[$0 + 1]) }
        guard isCubic, let a = Parts(values[i]), let b = Parts(values[i + 1]), a.all.count == b.all.count else { return Parts.mix(values[i], values[i + 1], u) }
        // A curve through all of them: at each it goes along the line from the one before to the one after, by how long the two pieces last, and at both ends straight.
        let before = i > 0 ? Parts(values[i - 1])?.all : nil, after = i + 2 < n ? Parts(values[i + 2])?.all : nil
        let coming = i > 0 && long[i - 1] + long[i] > 0 ? long[i] / (long[i - 1] + long[i]) : 0, going = i + 2 < n && long[i + 1] + long[i] > 0 ? long[i] / (long[i + 1] + long[i]) : 0
        let u2 = u * u, u3 = u2 * u
        // How much of the piece before a value and of the one after it there is in the way the curve goes there, by what Kochanek and Bartels made of three numbers.
        func shares(_ at: Int, leaving: Bool) -> (Double, Double) {
            func own(_ all: [NSNumber]?) -> Double { all.flatMap { at < $0.count ? $0[at].doubleValue : nil } ?? 0 }
            let t = 1 - own(tensionValues), c = own(continuityValues) * (leaving ? 1 : -1), b = own(biasValues)
            return (t * (1 + b) * (1 + c), t * (1 - b) * (1 - c))
        }
        let (a1, a2) = shares(i, leaving: true), (b1, b2) = shares(i + 1, leaving: false)
        return a.back((0..<a.all.count).map { k in
            let p = a.all[k], q = b.all[k], v = before.map { ((p - $0[k]) * a1 + (q - p) * a2) * coming } ?? (q - p) * (a1 + a2) / 2, w = after.map { ((q - p) * b1 + ($0[k] - q) * b2) * going } ?? (q - p) * (b1 + b2) / 2
            return (2 * u3 - 3 * u2 + 1) * p + (u3 - 2 * u2 + u) * v + (3 * u2 - 2 * u3) * q + (u3 - u2) * w
        })
    }
    func turn(_ part: Double) -> Double? {
        guard let path, let mode = rotationMode, let (_, d) = way(path, timingFunction.map { $0.value(at: part) } ?? part) else { return nil }
        return atan2(d.y, d.x) + (mode == .rotateAutoReverse ? .pi : 0)
    }
    /// Where it is along a path, and which way it goes there. Each piece of the path takes the same time, if it isn't paced.
    private func way(_ path: CGPath, _ t: Double) -> (CGPoint, CGPoint)? {
        var all: [[CGPoint]] = [], from = CGPoint.zero, start = CGPoint.zero
        func mix(_ a: CGPoint, _ b: CGPoint, _ k: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }
        for s in path.steps {
            switch s {
            case .move(let p): (from, start) = (p, p)
            case .line(let p): all.append([from, mix(from, p, 1 / 3), mix(from, p, 2 / 3), p]); from = p
            case .quad(let p, let c): all.append([from, mix(from, c, 2 / 3), mix(p, c, 2 / 3), p]); from = p
            case .curve(let a, let b, let p): all.append([from, a, b, p]); from = p
            case .close: if from != start { all.append([from, mix(from, start, 1 / 3), mix(from, start, 2 / 3), start]) }; from = start
            }
        }
        // It stops where the last of the times is, and doesn't go along the line that closes the path if none is given for that.
        if !isPaced, let k = keyTimes, k.count > 1, k.count <= all.count { all.removeLast(all.count + 1 - k.count) }
        guard !all.isEmpty else { return nil }
        // In a piece that the path doesn't have, for which there is a time, it is nowhere.
        if !isPaced, let k = keyTimes, k.count > all.count + 1, t >= k[all.count].doubleValue { return (.zero, .zero) }
        func point(_ c: [CGPoint], _ t: CGFloat) -> CGPoint { let u = 1 - t, k = [u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t]; return CGPoint(x: k[0] * c[0].x + k[1] * c[1].x + k[2] * c[2].x + k[3] * c[3].x, y: k[0] * c[0].y + k[1] * c[1].y + k[2] * c[2].y + k[3] * c[3].y) }
        func lengths(_ c: [CGPoint]) -> [CGFloat] { var sum: CGFloat = 0, was = c[0], out: [CGFloat] = [0]; for k in 1...32 { let p = point(c, CGFloat(k) / 32); sum += hypot(p.x - was.x, p.y - was.y); was = p; out.append(sum) }; return out }
        if calculationMode == .discrete {
            // It is where each piece begins, and never at the end of the last.
            let c = all[piece(t, all.count) { _ in 1 }.0]
            return (c[0], CGPoint(x: c[3].x - c[0].x, y: c[3].y - c[0].y))
        }
        var (i, u) = piece(t, all.count) { Double(lengths(all[$0])[32]) }
        if isPaced {
            // An even speed within the piece as well.
            let l = lengths(all[i]), to = CGFloat(u) * l[32]
            var k = 0
            while k < 31, l[k + 1] < to { k += 1 }
            u = l[k + 1] > l[k] ? (Double(k) + Double((to - l[k]) / (l[k + 1] - l[k]))) / 32 : u
        }
        let h: CGFloat = 1e-3, c = all[i], a = point(c, max(0, CGFloat(u) - h)), b = point(c, min(1, CGFloat(u) + h))
        return (point(c, CGFloat(u)), CGPoint(x: b.x - a.x, y: b.y - a.y))
    }
}
