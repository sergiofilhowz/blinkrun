@_spi(Modules) import CoreGraphics
@_spi(Modules) import QuartzCore
@_spi(Modules) import Symbols

// How a symbol moves. What is asked for is kept with the moment that it began; whoever draws the symbol asks what is made of each of its
// layers now.

/// What becomes of one layer of a symbol at a moment.
struct SymbolPose {
    /// About the middle of the symbol, by an angle to the right, and in parts of the symbol's size
    var scale: CGFloat = 1, turn: CGFloat = 0, move = CGPoint.zero
    /// How much of it is there to see, and from where to where its lines are drawn
    var share: CGFloat = 1, line: (from: CGFloat, to: CGFloat)?
    static func + (a: Self, b: Self) -> Self {
        SymbolPose(scale: a.scale * b.scale, turn: a.turn + b.turn, move: CGPoint(x: a.move.x + b.move.x, y: a.move.y + b.move.y), share: a.share * b.share, line: b.line ?? a.line)
    }
}

/// The moves of one symbol that are on, and those that are still on their way out.
@_spi(Modules) @MainActor public final class SymbolMoving {
    /// One that holds: the symbol is larger, smaller or gone for as long as it is on. It goes from where it was to there, and back.
    struct Hold {
        var effect: SymbolEffectConfiguration, options: SymbolEffectOptions
        var isOn: Bool, since: Double, from: Double
        var pace: Double { max(0.01, options.pace) }
        /// How far each layer is: 0 as the symbol is by itself, 1 where it holds
        func part(_ layer: Int, _ t: Double) -> Double {
            let to = isOn ? 1.0 : 0
            return since == -.infinity ? to : from + (to - from) * springs((t - since) * pace - SymbolMoving.delay(effect, layer), mass: 1, stiffness: 300, damping: 28, push: 0)
        }
        var length: Double { 0.5 / pace }
        func rests(_ t: Double) -> Bool { t - since > 1 / pace }
    }
    /// One that comes back to where it was, once, some times or over and over.
    struct Round {
        let effect: SymbolEffectConfiguration, options: SymbolEffectOptions
        /// For as long as it is on, and not when something changes
        let isHeld: Bool
        let began: Double
        var ended: Double?
        private static let lengths: [String: Double] = ["bounce": 0.6, "pulse": 1.5, "breathe": 2, "rotate": 1, "wiggle": 0.8, "variableColor": 1.2]
        var one: Double { (Self.lengths[effect.name] ?? 0.5) / max(0.01, options.pace) }
        var gap: Double { options.often?.wait ?? 0 }
        /// Nil for ever
        var times: Int? { options.often.map(\.times) ?? (!isHeld || options.once || effect.name == "bounce" || effect.name == "wiggle" ? 1 : nil) }
        var length: Double { times.map { Double($0) * one + Double($0 - 1) * gap } ?? .infinity }
        /// One that is ended goes on to where it began.
        var over: Double { let all = began + length; guard let ended, ended < all else { return all }; return began + ((ended - began) / (one + gap)).rounded(.down) * (one + gap) + one }
        /// How far a layer is on its way round
        func part(_ layer: Int, _ t: Double) -> Double? {
            let u = t - began - SymbolMoving.delay(effect, layer), n = (u / (one + gap)).rounded(.down)
            guard u > 0, one > 0, began + n * (one + gap) < over - 1e-6 else { return nil }
            let k = (u - n * (one + gap)) / one
            return k < 1 ? k : nil
        }
        func rests(_ t: Double) -> Bool { t > over + 0.3 }
    }
    private var holds: [Hold] = [], rounds: [Round] = []
    public init() {}
    public var isEmpty: Bool { holds.isEmpty && rounds.isEmpty }

    /// How long it takes.
    @discardableResult public func begin(_ e: SymbolEffectConfiguration, _ o: SymbolEffectOptions = .default, held: Bool, still: Bool = false) -> Double {
        let t = Frame.time
        clear(t)
        // To appear is the end of having gone.
        if e.name == "appear" { return end(.gone, as: (e, o), still: still) }
        if e.rest == .none {
            guard !still else { return 0 }
            rounds.removeAll { $0.effect.name == e.name }
            rounds.append(Round(effect: e, options: o, isHeld: held, began: t))
            return rounds.last!.length
        }
        let i = holds.firstIndex { Self.same($0.effect, e) }, h = Hold(effect: e, options: o, isOn: true, since: still ? -.infinity : t, from: i.map { holds[$0].part(0, t) } ?? 0)
        if let i { holds[i] = h } else { holds.append(h) }
        return still ? 0 : h.length
    }
    /// Those that take the place of each other: a symbol is gone or not, and larger or smaller.
    private static func same(_ a: SymbolEffectConfiguration, _ b: SymbolEffectConfiguration) -> Bool { a.rest == .none || b.rest == .none ? a.name == b.name : (a.rest == .gone) == (b.rest == .gone) }
    /// Ends one, or all. `as` says how it is to come back where it was another way that it went.
    @discardableResult public func end(_ e: SymbolEffectConfiguration?, as back: (SymbolEffectConfiguration, SymbolEffectOptions)? = nil, still: Bool = false) -> Double {
        let t = Frame.time
        var last = 0.0
        for i in holds.indices where holds[i].isOn && e.map({ Self.same($0, holds[i].effect) }) ?? true {
            let from = holds[i].part(0, t)
            if let back { (holds[i].effect, holds[i].options) = back }
            (holds[i].isOn, holds[i].from, holds[i].since) = (false, from, still ? -.infinity : t)
            if !still { last = max(last, holds[i].length) }
        }
        for i in rounds.indices where rounds[i].ended == nil && e.map({ $0.name == rounds[i].effect.name }) ?? true {
            rounds[i].ended = still ? -.infinity : t
            if !still { last = max(last, rounds[i].over - t) }
        }
        clear(t)
        return last
    }
    private func clear(_ t: Double) { holds.removeAll { !$0.isOn && $0.rests(t) }; rounds.removeAll { $0.ended == -.infinity || $0.rests(t) } }

    // MARK: What is made of a layer

    /// The layers of a symbol move one after the other, or all at once if that is asked for.
    private nonisolated static func delay(_ e: SymbolEffectConfiguration, _ layer: Int) -> Double { e.last(of: ["byLayer", "wholeSymbol"]) == "wholeSymbol" ? 0 : Double(layer) * 0.08 }

    /// Nil where nothing of it is to be seen.
    func pose(_ layer: Int, of count: Int) -> SymbolPose? {
        let t = Frame.time
        if holds.contains(where: { !$0.rests(t) }) || rounds.contains(where: { !$0.rests(t) }) { Frame.moves = true }
        var out = SymbolPose()
        for h in holds {
            let k = CGFloat(h.part(layer, t))
            switch h.effect.rest {
            case .larger: out.scale *= 1 + 0.25 * k
            case .smaller: out.scale *= 1 - 0.5 * k
            case .gone, .none: if k > 0.999 { return nil }; out.scale *= 1 - 0.5 * k; out.share *= 1 - max(0, k)
            }
        }
        for r in rounds { if let u = r.part(layer, t) { out = out + Self.round(r.effect, CGFloat(u), layer, count) } }
        return out
    }
    private static func round(_ e: SymbolEffectConfiguration, _ u: CGFloat, _ layer: Int, _ count: Int) -> SymbolPose {
        var p = SymbolPose()
        let hill = (1 - cos(2 * .pi * u)) / 2
        switch e.name {
        case "bounce": p.scale = 1 + (e.last(of: ["up", "down"]) == "down" ? -0.2 : 0.2) * hill
        case "pulse": p.share = 1 - 0.6 * hill
        case "breathe": p.scale = 1 + 0.1 * hill; if e.last(of: ["plain", "pulse"]) != "plain" { p.share = 1 - 0.4 * hill }
        case "rotate": p.turn = (e.last(of: ["clockwise", "counterClockwise"]) == "counterClockwise" ? -1 : 1) * 2 * .pi * u * u * (3 - 2 * u)
        case "wiggle": p.turn = 0.2 * sin(4 * .pi * u) * (1 - u)
        case "variableColor": p.share = Int(u * CGFloat(count)) == layer ? 1 : 0.3
        default: break
        }
        return p
    }
}

/// One symbol that goes while another comes in its place.
@_spi(Modules) @MainActor public final class SymbolSwap {
    public let goes = SymbolMoving(), comes = SymbolMoving(), length: Double
    private let began = Frame.time
    public init(_ e: SymbolEffectConfiguration, _ options: SymbolEffectOptions) {
        comes.begin(.gone, held: true, still: true)
        length = max(goes.begin(.gone, options, held: true), comes.begin(.comes, options, held: true))
    }
    public var isOver: Bool { Frame.time >= began + length }
}
