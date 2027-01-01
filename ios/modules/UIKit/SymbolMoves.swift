@_spi(Modules) import CoreGraphics
@_spi(Modules) import QuartzCore
@_spi(Modules) import Symbols

// How a symbol moves. What is asked for is kept with the moment that it began; whoever draws the symbol asks what is made of each of its
// layers now. How long each move takes, by what curve and how far it goes was measured in films of Apple's, sixty frames to the second.

/// What becomes of one layer of a symbol at a moment.
struct SymbolPose {
    /// About the middle of the symbol, by an angle to the right, and in parts of the letters' size
    var scale: CGFloat = 1, turn: CGFloat = 0, move = CGPoint.zero
    /// How much of it is there to see
    var share: CGFloat = 1
    /// From where to where its lines are drawn, which is past the end for a stroke that goes too far, and how much there is meanwhile of what isn't a line
    var line: (from: CGFloat, to: CGFloat, rest: CGFloat)?
    /// Two at once grow by what each grows.
    static func + (a: Self, b: Self) -> Self {
        SymbolPose(scale: max(0, a.scale + b.scale - 1), turn: a.turn + b.turn, move: CGPoint(x: a.move.x + b.move.x, y: a.move.y + b.move.y), share: a.share * b.share, line: b.line ?? a.line)
    }
}

/// A number on its way: where it begins, and of each stretch when it is over, what the number is then, and by what curve it gets there.
nonisolated struct SymbolWay {
    typealias Curve = (Double, Double, Double, Double)
    static let soft: Curve = (1 / 3, 0, 2 / 3, 1)
    let from: CGFloat, stretches: [(until: Double, to: CGFloat, by: Curve)]
    init(_ from: CGFloat, _ s: (until: Double, to: CGFloat, by: Curve)...) { (self.from, stretches) = (from, s) }
    var length: Double { stretches.last!.until }
    /// What begins later is as much later all the way, but comes to rest with the others.
    func now(_ t: Double, late: Double = 0) -> CGFloat {
        let late = min(late, stretches[0].until * 0.8)
        var a = late, v = from
        for (i, s) in stretches.enumerated() {
            let b = s.until + (i == stretches.count - 1 ? 0 : late)
            if t < b { return v + (s.to - v) * CGFloat(bow(s.by.0, s.by.1, s.by.2, s.by.3, at: (t - a) / (b - a))) }
            (a, v) = (b, s.to)
        }
        return v
    }
    /// How one gets to its size from half of it
    static let rises: Curve = (0.2022, -0.0272, 0.2468, 0.9947)
    static func between(_ a: CGFloat, _ b: CGFloat, _ u: Double, _ c: Curve = soft) -> CGFloat { a + (b - a) * CGFloat(bow(c.0, c.1, c.2, c.3, at: u)) }

    static let bounces = [Self(1, (0.218, 1.25, (0.555, 0, 0.671, 1)), (0.435, 1 / 1.1, (0.452, 0, 0.668, 1)), (0.7, 1, (0.248, 0, 0.553, 1))),
                          Self(1, (0.218, 0.75, (0.555, 0, 0.671, 1)), (0.435, 1 / 0.9, (0.452, 0, 0.668, 1)), (0.7, 1, (0.248, 0, 0.553, 1)))]
    /// To and fro in parts of the letters' size, and in degrees
    static let shakes = Self(0, (1 / 6, 0.06, (0.56, 0, 0.67, 1)), (1 / 3, -0.04, soft), (1 / 2, 0.03, soft), (2 / 3, -0.025, soft), (0.937, 0, soft))
    static let rocks = Self(0, (1 / 6, 10, (0.56, 0, 0.67, 1)), (1 / 3, -8, soft), (1 / 2, 6, soft), (2 / 3, -5, soft), (0.937, 0, soft))
    static let breath = Self(1, (1.5, 1.2, (0.4, 0, 0.6, 1)), (3, 1, (0.4, 0, 0.6, 1))), fades = Self(1, (1.5, 0.3, soft), (3, 1, soft))
    static let pulse = Self(1, (1, 0.3, soft), (2, 1, soft))
    static let round = Self(0, (2, 1, (0.246, 0.219, 0.244, 1)))
    /// The first round of one that goes on: it is a little faster at its end than it is from then on.
    static let sets = Self(0, (2.5, 1, (0.3376, 0.0021, 0.8986, 0.8611)))
    /// What a badge that becomes another does, and with it the whole symbol
    static let badge = Self(1, (0.25, 0.5, (0.758, 0, 0.655, 1)), (0.47, 1.04, soft), (0.73, 1, soft)), around = Self(1, (0.25, 0.957, soft), (0.47, 1.05, soft), (0.73, 1, soft))
}

/// Which layer each part of a symbol is of. Of each layer: its place in the row in which they begin, which step of a variable value it is, and how long its longest line is, in letters
nonisolated struct SymbolLayers {
    var of: [Int] = [], place: [Int] = [], step: [Int?] = [], long: [CGFloat] = []
    var steps: Int { max(1, step.compactMap { $0 }.count) }
}

/// The moves of one symbol that are on, and those that are still on their way out.
@_spi(Modules) @MainActor public final class SymbolMoving {
    /// One that holds: the symbol is larger, smaller or gone for as long as it is on. It goes from where it was to there, and back.
    struct Hold {
        var effect: SymbolEffectConfiguration, options: SymbolEffectOptions
        var isOn: Bool, since: Double, from: SymbolPose
        var pace: Double { max(0.01, options.pace) }
        var isGone: Bool { effect.rest == .gone || effect.name == "appear" }
        var isDrawn: Bool { effect.name.hasPrefix("draw") }
        /// What it is where it holds
        var end: SymbolPose {
            switch effect.rest {
            case .larger: SymbolPose(scale: 1.25)
            case .smaller: SymbolPose(scale: 0.5)
            // It comes from below and goes down, unless that is said otherwise.
            case .gone, .none: isDrawn ? SymbolPose(line: (0, 0, 0)) : SymbolPose(scale: effect.last(of: ["up", "down"]) == (effect.name == "appear" ? "down" : "up") ? 1.25 : 0.75, share: 0)
            }
        }
        /// Without the time that its layers are late
        var length: Double { (isDrawn ? isOn ? 0.75 : 0.5 : isGone && isOn ? 1 / 6 : 0.25) / pace }
        func rests(_ t: Double) -> Bool { t - since > length + (isDrawn ? 1 : 0) }
        func pose(_ layer: Int, _ all: SymbolLayers, _ t: Double) -> SymbolPose? {
            let t = (t - since) * pace, to = isOn ? end : SymbolPose()
            if isDrawn { return drawn(layer, all, t) }
            if t >= length * pace { return isOn && isGone ? nil : to }
            // What goes and comes begins one layer after the other and is there together; what gets larger or smaller begins together, and the first layer is there first.
            let all1 = length * pace, place = SymbolMoving.place(effect, layer, all, back: from.scale > to.scale)
            let late = min(0.8, (isGone ? Double(place.at) : Double(place.of - 1 - place.at)) / 5) * all1, u = isGone ? max(0, (t - late) / (all1 - late)) : min(1, t / (all1 - late))
            let by: SymbolWay.Curve = isGone ? isOn ? (0.3888, 0.0172, 0.8998, 0.8804) : (0.3064, -0.0483, 0.2001, 1.0263) : effect.rest == .larger ? SymbolWay.soft : isOn ? (0.75, 0, 0.655, 1) : SymbolWay.rises
            return SymbolPose(scale: SymbolWay.between(from.scale, to.scale, u, by), share: SymbolWay.between(from.share, to.share, u))
        }
        /// Its lines are written one after the other, a long one more slowly, and what isn't a line comes meanwhile. They go the way that they came, or back.
        private func drawn(_ layer: Int, _ all: SymbolLayers, _ t: Double) -> SymbolPose? {
            let off = effect.name == "drawOff" && isOn, back = effect.last(of: ["reversed", "nonReversed"]) == "reversed"
            guard off == isOn else { return nil }
            func row(_ i: Int) -> Int { (off && back ? -1 : 1) * (all.step[i] ?? all.place[i]) }
            func lasts(_ i: Int) -> Double { all.long[i] > 0 ? min(0.5, 0.14 + 0.22 * Double(all.long[i])) : 0.14 }
            let apart: Double = switch effect.last(of: ["byLayer", "wholeSymbol", "individually"]) { case "wholeSymbol": 0; case "individually": 0.8; default: 0.35 }
            let t = t - apart * all.long.indices.filter { row($0) < row(layer) }.reduce(0) { $0 + lasts($1) }
            if !off { return SymbolPose(line: (0, SymbolWay.between(0, 1, t / lasts(layer), (1 / 3, 2 / 3, 2 / 3, 1)), SymbolWay.between(0, 1, t * 4))) }
            guard t < 1.5 * lasts(layer) else { return nil }
            let k = SymbolWay.between(0, 1, t / lasts(layer) / 1.5, (0.42, 0, 0.75, 0.75)), rest = SymbolWay.between(1, 0, t * 6)
            return SymbolPose(line: back ? (0, 1 - k, rest) : (k, 1, rest))
        }
    }
    /// One that comes back to where it was, once, some times or over and over.
    struct Round {
        let effect: SymbolEffectConfiguration, options: SymbolEffectOptions
        /// It doesn't come to rest between two rounds, as one does that is on for as long as something is.
        let flows: Bool, times: Int?, steps: Int
        let began: Double
        var ended: Double?
        /// Who is told when one that has no end was ended, and whether it came to rest by itself then
        var told: ((Bool) -> Void)?
        init(_ e: SymbolEffectConfiguration, _ o: SymbolEffectOptions, lasts: Bool?, steps: Int, began: Double) {
            (effect, options, self.steps, self.began) = (e, o, steps, began)
            let over = !o.once && (o.often.map { $0.times == nil } ?? (lasts ?? (e.name == "pulse" || e.name == "variableColor")))
            flows = over && (o.often?.flows ?? lasts ?? false) && ["bounce", "wiggle", "rotate"].contains(e.name)
            times = over ? nil : o.often?.times ?? 1
        }
        private var pace: Double { max(0.01, options.pace) }
        /// Half of one to and fro, where it flows
        private var half: Double { effect.name == "bounce" ? 13 / 60 : 1 / 6 }
        private var one: Double {
            switch effect.name {
            case "bounce": flows ? half : SymbolWay.bounces[0].length
            case "wiggle": flows ? half : SymbolWay.shakes.length
            case "rotate", "pulse": 2
            case "breathe": 3
            default: Double(Self.turns(effect, steps)) / 3
            }
        }
        /// Before the first round, and after the last
        private var ahead: Double { effect.name == "variableColor" ? 1 / 3 : effect.name == "rotate" && flows ? 0.5 : 0 }
        private var after: Double { effect.name == "variableColor" && Self.comesBack(effect) && steps > 1 ? 1 / 3 : 0 }
        private var gap: Double { flows ? 0 : options.often?.wait ?? 0 }
        var length: Double { times.map { (ahead + Double($0) * (one + gap) - gap + after) / pace } ?? .infinity }
        /// One that is ended goes on to where it began.
        var over: Double {
            let all = began + length
            guard let ended, ended < all else { return all }
            return min(all, began + (ahead + max(0, ((ended - began) * pace - ahead) / (one + gap)).rounded(.up) * (one + gap) + after) / pace)
        }
        func rests(_ t: Double) -> Bool { t >= over }

        func pose(_ layer: Int, _ all: SymbolLayers, _ name: String, _ t: Double, front: Bool) -> SymbolPose {
            var p = SymbolPose()
            guard t > began, t < over else { return p }
            let t = (t - began) * pace, down = effect.name == "bounce" && effect.last(of: ["up", "down"]) == "down", place = SymbolMoving.place(effect, layer, all, back: down), late = Double(place.at) * 0.05, u = (t - ahead).truncatingRemainder(dividingBy: one + gap)
            switch effect.name {
            case "bounce":
                p.scale = flows ? 1 + 0.05 * (down ? -1 : 1) * sways(t - late) : SymbolWay.bounces[down ? 1 : 0].now(u, late: late)
            // Of one with a badge only that gets weaker.
            case "pulse": if front || !name.contains(".badge") { p.share = SymbolWay.pulse.now(u) }
            case "breathe":
                // Each layer breathes by itself, and a little faster where there are more.
                let lag = 0.5 / Double(place.of + 1), own = max(0, u - Double(place.at) * lag) * 3 / (3 - Double(place.of - 1) * lag)
                p.scale = SymbolWay.breath.now(own)
                if effect.last(of: ["plain", "pulse"]) != "plain", front || !name.contains(".badge") { p.share = SymbolWay.fades.now(own) }
            case "rotate":
                let first = SymbolWay.sets, r = !flows ? SymbolWay.round.now(u) : t < first.length ? first.now(t) : 1 + CGFloat((t - first.length) / 2)
                p.turn = (effect.last(of: ["clockwise", "counterClockwise"]) == "counterClockwise" ? -1 : 1) * 2 * .pi * r.truncatingRemainder(dividingBy: 1)
            case "wiggle":
                let way = Self.way(effect, name), k = flows ? sways(t - late) / 2 : 0
                if let a = way.angle { let d = flows ? 0.06 * k : SymbolWay.shakes.now(u, late: late); p.move = CGPoint(x: d * cos(a), y: d * sin(a)) } else { p.turn = way.turn * (flows ? 10 * k : SymbolWay.rocks.now(u, late: late)) * .pi / 180 }
            case "variableColor": if let s = all.step[layer] ?? (all.step.contains { $0 != nil } ? nil : 0) { p.share = Self.colour(effect, s, all.steps, t * 3, times) }
            default: break
            }
            return p
        }
        /// From the middle to one side, and then from side to side; the last time back to the middle.
        private func sways(_ t: Double) -> CGFloat {
            guard t > 0 else { return 0 }
            let n = Int(t / half), last = over.isFinite && Double(n + 1) * half >= (over - began) * pace - 0.001
            return SymbolWay.between(n == 0 ? 0 : n % 2 == 0 ? -1 : 1, last ? 0 : n % 2 == 0 ? 1 : -1, t / half - Double(n))
        }
        /// Where a symbol goes that is shaken: as is said, or else as what it shows would. An arrow goes its own way, what hangs or turns is rocked, and all else goes sideways.
        private static func way(_ e: SymbolEffectConfiguration, _ name: String) -> (angle: CGFloat?, turn: CGFloat) {
            let angles: [String: CGFloat] = ["right": 0, "forward": 0, "down": .pi / 2, "left": .pi, "backward": .pi, "up": -.pi / 2]
            if let a = e.angle { return (a * .pi / 180, 0) }
            if let w = e.last(of: ["clockwise", "counterClockwise"] + angles.keys) { return (angles[w], w == "counterClockwise" ? -1 : 1) }
            let words = name.split(separator: ".").map(String.init)
            if words.contains("counterclockwise") { return (nil, -1) }
            if words.contains(where: { ["clockwise", "bell", "gear", "gearshape", "gearshape2", "fan", "fanblades", "key"].contains($0) }) { return (nil, 1) }
            return (words.first { angles[$0] != nil }.flatMap { angles[$0] } ?? 0, 0)
        }

        // MARK: Steps that light up

        private static func comesBack(_ e: SymbolEffectConfiguration) -> Bool { goesAlone(e) && turnsBack(e) }
        private static func goesAlone(_ e: SymbolEffectConfiguration) -> Bool { e.last(of: ["cumulative", "iterative"]) == "iterative" }
        private static func turnsBack(_ e: SymbolEffectConfiguration) -> Bool { e.last(of: ["reversing", "nonReversing"]) == "reversing" }
        /// How many thirds of a second one round has
        private static func turns(_ e: SymbolEffectConfiguration, _ n: Int) -> Int { goesAlone(e) ? turnsBack(e) ? max(2, 2 * (n - 1)) : n + 2 : turnsBack(e) ? 2 * n + 2 : n + 3 }
        /// How strong a step of `n` is after so many thirds of a second. First all of them fade; then they come one by one and stay, or each goes as the next one comes.
        private static func colour(_ e: SymbolEffectConfiguration, _ i: Int, _ n: Int, _ t: Double, _ times: Int?) -> CGFloat {
            let low: CGFloat = e.last(of: ["dimInactiveLayers", "hideInactiveLayers"]) == "hideInactiveLayers" ? 0 : 0.3, k = Int(t), u = t - Double(k), c = turns(e, n)
            let up = SymbolWay.between(low, 1, u), down = SymbolWay.between(1, low, u)
            if k == 0 { return n == 1 ? 1 : down }
            if let times, k > c * times { return up }
            let m = (k - 1) % c
            if goesAlone(e) {
                if turnsBack(e) { if n == 1 { return m == 0 ? down : up }; let (a, b) = m < n - 1 ? (m, m + 1) : (2 * (n - 1) - m, 2 * (n - 1) - m - 1); return i == a ? down : i == b ? up : low }
                return m == n ? down : m > n ? low : i == m ? up : i == m - 1 ? down : low
            }
            if m <= n { return i < m ? 1 : i == m ? up : low }
            if turnsBack(e) { let j = 2 * n - m; return i < j ? 1 : i == j ? down : low }
            return m == n + 1 ? down : low
        }
    }
    private var holds: [Hold] = [], rounds: [Round] = []
    /// What of it goes, or comes, as another symbol takes its place
    fileprivate var swap: (way: SymbolSwap.Way, comes: Bool, began: Double, pace: Double)?
    /// The symbol, of which it has to be known how many steps of a variable value it has
    @_spi(Modules) public var name: String?
    public init() {}
    public var isEmpty: Bool { holds.isEmpty && rounds.isEmpty && swap == nil }

    /// One that `lasts` goes on for as long as it is on. Where that isn't said only those do that have no end by themselves. `then` is told when it is over, and whether anything came of it.
    public func begin(_ e: SymbolEffectConfiguration, _ o: SymbolEffectOptions = .default, lasts: Bool? = nil, still: Bool = false, then: ((Bool) -> Void)? = nil) {
        let t = Frame.time
        clear(t)
        // To appear, or to be drawn, is the end of having gone.
        if e.name == "appear" || e.name == "drawOn" && lasts == nil { return end(.gone, as: (e, o), still: still, then: then) }
        if e.rest == .none {
            guard !still else { return Self.tell(then, 0, false) }
            // What moves already in this way comes to its end first.
            var r = Round(e, o, lasts: lasts, steps: e.name == "variableColor" ? name.map { Symbol($0).steps } ?? 1 : 1, began: rounds.filter { $0.effect.name == e.name && $0.over < .infinity }.map(\.over).max() ?? t)
            rounds.removeAll { if $0.effect.name == e.name, $0.over == .infinity { Self.tell($0.told, 0, false); return true }; return false }
            if r.length == .infinity { r.told = then } else { Self.tell(then, r.over - t, true) }
            return rounds.append(r)
        }
        let i = holds.firstIndex { Self.same($0.effect, e) }, h = Hold(effect: e, options: o, isOn: true, since: still ? -.infinity : t, from: i.map { first(holds[$0], t) } ?? SymbolPose())
        if let i { holds[i] = h } else { holds.append(h) }
        Self.tell(then, still ? 0 : h.length, true)
    }
    private static func tell(_ then: ((Bool) -> Void)?, _ after: Double, _ v: Bool) { if let then { Frame.after(max(0, after)) { then(v) } } }
    private func first(_ h: Hold, _ t: Double) -> SymbolPose { h.pose(0, SymbolLayers(of: [0], place: [0], step: [nil], long: [0]), t) ?? h.end }
    /// Those that take the place of each other: a symbol is gone or not, and larger or smaller.
    private static func same(_ a: SymbolEffectConfiguration, _ b: SymbolEffectConfiguration) -> Bool { a.rest == .none || b.rest == .none ? a.name == b.name : (a.rest == .gone) == (b.rest == .gone) }
    /// Ends one, or all. `as` says how it is to come back where it was another way that it went.
    public func end(_ e: SymbolEffectConfiguration?, as back: (SymbolEffectConfiguration, SymbolEffectOptions)? = nil, still: Bool = false, then: ((Bool) -> Void)? = nil) {
        let t = Frame.time
        var last = 0.0, done = false
        for i in holds.indices where holds[i].isOn && e.map({ Self.same($0, holds[i].effect) }) ?? true {
            var from = first(holds[i], t)
            if let back { (holds[i].effect, holds[i].options) = back; if from.share == 0 { from = holds[i].end } }
            (holds[i].isOn, holds[i].from, holds[i].since) = (false, from, still ? -.infinity : t)
            (last, done) = (max(last, still ? 0 : holds[i].length), true)
        }
        for i in rounds.indices where rounds[i].ended == nil && e.map({ $0.name == rounds[i].effect.name }) ?? true {
            rounds[i].ended = still ? -.infinity : t
            if !still { (last, done) = (max(last, rounds[i].over - t), true) }
            Self.tell(rounds[i].told, still ? 0 : rounds[i].over - t, !still)
        }
        clear(t)
        Self.tell(then, last, done)
    }
    private func clear(_ t: Double) { holds.removeAll { !$0.isOn && $0.rests(t) }; rounds.removeAll { $0.ended == -.infinity || $0.rests(t) } }

    // MARK: What is made of a layer

    /// The layers of a symbol move one after the other, from the front, or from the back where they get smaller; or all at once if that is asked for.
    private nonisolated static func place(_ e: SymbolEffectConfiguration, _ layer: Int, _ all: SymbolLayers, back: Bool) -> (at: Int, of: Int) {
        if e.last(of: ["byLayer", "wholeSymbol"]) == "wholeSymbol" { return (0, 1) }
        let n = all.place.count
        return (back ? n - 1 - all.place[layer] : all.place[layer], n)
    }

    /// Nil where nothing of it is to be seen. `front` is a badge, or the stroke through a symbol, where there is one.
    func pose(_ layer: Int, _ all: SymbolLayers, of name: String, front: Bool) -> SymbolPose? {
        let t = Frame.time
        if swap != nil || holds.contains(where: { !$0.rests(t) }) || rounds.contains(where: { !$0.rests(t) }) { Frame.moves = true }
        var out = SymbolPose()
        for h in holds { guard let p = h.pose(layer, all, t) else { return nil }; out = out + p }
        for r in rounds { out = out + r.pose(layer, all, name, t, front: front) }
        if let s = swap { guard let p = s.way.pose(s.comes, (t - s.began) * s.pace, front) else { return nil }; out = out + p }
        return out
    }
}

/// One symbol that goes while another comes in its place.
@_spi(Modules) @MainActor public final class SymbolSwap {
    enum Way {
        /// One gets smaller and the other larger, or one gets larger as it fades; or one is gone at once
        case downUp, upUp, offUp
        /// The same symbol, but for a stroke through it that is drawn or taken away, for its being full, or for its badge
        case stroke(Bool), full, badge
        var length: Double { switch self { case .stroke, .badge: 0.73; case .full: 0.08; default: 0.5 } }

        /// What is made of the one that comes, or goes, after so long
        func pose(_ comes: Bool, _ t: Double, _ front: Bool) -> SymbolPose? {
            switch self {
            case .downUp: return comes ? t < 0.25 ? nil : SymbolPose(scale: SymbolWay.between(0.5, 1, t * 4 - 1, SymbolWay.rises)) : t < 0.25 ? SymbolPose(scale: SymbolWay.between(1, 0.5, t * 4, (0.75, 0, 0.655, 1))) : nil
            case .upUp: return comes ? SymbolPose(scale: SymbolWay.between(0.5, 1, (t - 0.207) / 0.293, (0.0316, 0, 0.62, 1)), share: SymbolWay.between(0, 1, (t - 0.083) * 2.4)) : t < 0.25 ? SymbolPose(scale: SymbolWay.between(1, 1.25, t * 4, (0.42, 0, 0.9, 0.88)), share: SymbolWay.between(1, 0, t * 3.3)) : nil
            case .offUp: return comes ? SymbolPose(scale: SymbolWay.between(0.5, 1, t * 4, SymbolWay.rises), share: SymbolWay.between(0, 1, t * 4)) : nil
            case .stroke(let on):
                guard comes == on else { return nil }
                let k = CGFloat(springs(t, mass: 1, stiffness: 126, damping: 13.9, push: 0))
                return front ? SymbolPose(line: (0, on ? k : max(0, 1 - k), 1)) : SymbolPose()
            case .full: let u = CGFloat(min(1, t / 0.08)); return comes ? SymbolPose(share: u) : u < 1 ? SymbolPose(share: 1 - u) : nil
            case .badge:
                guard comes == (t >= 0.25) else { return nil }
                return SymbolPose(scale: SymbolWay.around.now(t) * (front ? SymbolWay.badge.now(t) : 1))
            }
        }
        init(_ e: SymbolEffectConfiguration, from a: String?, to b: String?) {
            let plain = e.last(of: ["downUp", "upUp", "offUp"])
            let way: Way = plain == "upUp" ? .upUp : plain == "offUp" ? .offUp : .downUp
            // Two that are nearly the same symbol change in what they differ, unless another way is said and nothing of this.
            guard plain == nil || e.says("magic"), let a, let b else { self = way; return }
            func without(_ n: String, _ w: String) -> String { n.split(separator: ".").filter { $0 != w }.joined(separator: ".") }
            func base(_ n: String) -> Substring? { n.range(of: ".badge").map { n[..<$0.lowerBound] } }
            let (sa, sb) = (without(a, "slash"), without(b, "slash")), (fa, fb) = (without(a, "fill"), without(b, "fill"))
            if sa == sb { self = .stroke(sb != b) } else if fa == fb { self = .full } else if let x = base(a), x == base(b) { self = .badge } else { self = way }
        }
    }
    public let goes = SymbolMoving(), comes = SymbolMoving(), length: Double
    private let began = Frame.time
    public init(_ e: SymbolEffectConfiguration, _ options: SymbolEffectOptions, from a: String?, to b: String?) {
        let way = Way(e, from: a, to: b), pace = max(0.01, options.pace)
        length = way.length / pace
        goes.swap = (way, false, began, pace)
        comes.swap = (way, true, began, pace)
    }
    public var isOver: Bool { Frame.time >= began + length }
}
