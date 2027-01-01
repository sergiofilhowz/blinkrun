import Foundation

// The moves that a symbol can make. What one is told with is kept here; SwiftUI and UIKit say what of it is seen: where a move comes to
// rest. A move that goes on without an end, and one that comes back to where it was, leave the symbol as it is.

public protocol SymbolEffect: Sendable { var configuration: SymbolEffectConfiguration { get } }
/// One that plays once, when something changes
public protocol DiscreteSymbolEffect {}
/// One that holds for as long as it is on
public protocol IndefiniteSymbolEffect {}
public protocol TransitionSymbolEffect {}
public protocol ContentTransitionSymbolEffect {}

public struct SymbolEffectConfiguration: Hashable, Sendable {
    @_spi(Modules) public enum Rest: Hashable, Sendable { case none, larger, smaller, gone }
    /// What is left to see while it is on
    @_spi(Modules) public var rest: Rest
    /// What it is called, and how it was asked to be
    private var said: [String]
    @_spi(Modules) public func says(_ s: String) -> Bool { said.contains(s) }
    /// The last of these that was said
    @_spi(Modules) public func last(of some: [String]) -> String? { said.last { some.contains($0) } }
    /// The angle that it was asked to go by, in degrees
    @_spi(Modules) public var angle: Double? { said.last { $0.hasPrefix("custom ") }.flatMap { Double($0.dropFirst(7)) } }
    init(_ name: String, rest: Rest = .none) { (said, self.rest) = ([name], rest) }
    @_spi(Modules) public static let gone = Self("disappear", rest: .gone), comes = Self("appear")
    func with(_ more: String, rest r: Rest? = nil) -> Self { var c = self; c.said.append(more); if let r { c.rest = r }; return c }
    @_spi(Modules) public var name: String { said[0] }
}

public struct SymbolEffectOptions: Hashable, Sendable {
    public struct RepeatBehavior: Hashable, Sendable {
        @_spi(Modules) public private(set) var times: Int?, wait: Double?, flows = false
        public static var continuous: Self { var b = Self(); b.flows = true; return b }
        public static var periodic: Self { Self() }
        public static func periodic(_ count: Int? = nil, delay: Double? = nil) -> Self { var b = Self(); (b.times, b.wait) = (count, delay); return b }
    }
    @_spi(Modules) public private(set) var often: RepeatBehavior?, once = false, pace = 1.0
    public static var `default`: Self { Self() }
    public static var repeating: Self { Self().repeating }
    public static var nonRepeating: Self { Self().nonRepeating }
    public static func `repeat`(_ count: Int?) -> Self { Self().repeat(count) }
    public static func `repeat`(_ b: RepeatBehavior) -> Self { Self().repeat(b) }
    public static func speed(_ v: Double) -> Self { Self().speed(v) }
    public var repeating: Self { var o = self; o.often = .periodic; return o }
    public var nonRepeating: Self { var o = self; (o.often, o.once) = (nil, true); return o }
    public func `repeat`(_ count: Int?) -> Self { self.repeat(.periodic(count)) }
    public func `repeat`(_ b: RepeatBehavior) -> Self { var o = self; o.often = b; return o }
    public func speed(_ v: Double) -> Self { var o = self; o.pace = v; return o }
}

public struct AppearSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, TransitionSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("appear")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var up: Self { with("up") }
    public var down: Self { with("down") }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct DisappearSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, TransitionSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("disappear", rest: .gone)
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var up: Self { with("up") }
    public var down: Self { with("down") }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct DrawOnSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, TransitionSymbolEffect, Hashable {
    /// While it is on, the symbol isn't drawn yet.
    public private(set) var configuration = SymbolEffectConfiguration("drawOn", rest: .gone)
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
    public var individually: Self { with("individually") }
}
public struct DrawOffSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, TransitionSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("drawOff", rest: .gone)
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
    public var individually: Self { with("individually") }
    public var reversed: Self { with("reversed") }
    public var nonReversed: Self { with("nonReversed") }
}
public struct ScaleSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("scale", rest: .larger)
    private func with(_ s: String, _ r: SymbolEffectConfiguration.Rest? = nil) -> Self { var e = self; e.configuration = configuration.with(s, rest: r); return e }
    public var up: Self { with("up", .larger) }
    public var down: Self { with("down", .smaller) }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct BounceSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("bounce")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var up: Self { with("up") }
    public var down: Self { with("down") }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct PulseSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("pulse")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct BreatheSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("breathe")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var plain: Self { with("plain") }
    public var pulse: Self { with("pulse") }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct RotateSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("rotate")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var clockwise: Self { with("clockwise") }
    public var counterClockwise: Self { with("counterClockwise") }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct WiggleSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("wiggle")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var clockwise: Self { with("clockwise") }
    public var counterClockwise: Self { with("counterClockwise") }
    public var left: Self { with("left") }
    public var right: Self { with("right") }
    public var up: Self { with("up") }
    public var down: Self { with("down") }
    public var forward: Self { with("forward") }
    public var backward: Self { with("backward") }
    public func custom(angle: Double) -> Self { with("custom \(angle)") }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
}
public struct VariableColorSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable {
    public private(set) var configuration = SymbolEffectConfiguration("variableColor")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var cumulative: Self { with("cumulative") }
    public var iterative: Self { with("iterative") }
    public var dimInactiveLayers: Self { with("dimInactiveLayers") }
    public var hideInactiveLayers: Self { with("hideInactiveLayers") }
    public var reversing: Self { with("reversing") }
    public var nonReversing: Self { with("nonReversing") }
}
public struct ReplaceSymbolEffect: SymbolEffect, ContentTransitionSymbolEffect, Hashable {
    public struct MagicReplace: SymbolEffect, ContentTransitionSymbolEffect, Hashable { public let configuration: SymbolEffectConfiguration }
    public private(set) var configuration = SymbolEffectConfiguration("replace")
    private func with(_ s: String) -> Self { var e = self; e.configuration = configuration.with(s); return e }
    public var downUp: Self { with("downUp") }
    public var upUp: Self { with("upUp") }
    public var offUp: Self { with("offUp") }
    public static var downUp: Self { Self().downUp }
    public static var upUp: Self { Self().upUp }
    public static var offUp: Self { Self().offUp }
    public var byLayer: Self { with("byLayer") }
    public var wholeSymbol: Self { with("wholeSymbol") }
    public func magic(fallback: Self) -> MagicReplace { MagicReplace(configuration: fallback.configuration.with("magic")) }
}
public struct AutomaticSymbolEffect: SymbolEffect, TransitionSymbolEffect, ContentTransitionSymbolEffect, Hashable { public let configuration = SymbolEffectConfiguration("automatic") }

extension SymbolEffect where Self == AppearSymbolEffect { public static var appear: Self { Self() } }
extension SymbolEffect where Self == DisappearSymbolEffect { public static var disappear: Self { Self() } }
extension SymbolEffect where Self == DrawOnSymbolEffect { public static var drawOn: Self { Self() } }
extension SymbolEffect where Self == DrawOffSymbolEffect { public static var drawOff: Self { Self() } }
extension SymbolEffect where Self == ScaleSymbolEffect { public static var scale: Self { Self() } }
extension SymbolEffect where Self == BounceSymbolEffect { public static var bounce: Self { Self() } }
extension SymbolEffect where Self == PulseSymbolEffect { public static var pulse: Self { Self() } }
extension SymbolEffect where Self == BreatheSymbolEffect { public static var breathe: Self { Self() } }
extension SymbolEffect where Self == RotateSymbolEffect { public static var rotate: Self { Self() } }
extension SymbolEffect where Self == WiggleSymbolEffect { public static var wiggle: Self { Self() } }
extension SymbolEffect where Self == VariableColorSymbolEffect { public static var variableColor: Self { Self() } }
extension SymbolEffect where Self == ReplaceSymbolEffect { public static var replace: Self { Self() } }
extension SymbolEffect where Self == AutomaticSymbolEffect { public static var automatic: Self { Self() } }
