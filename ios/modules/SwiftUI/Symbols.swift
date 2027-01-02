@_spi(Modules) import Symbols
@_spi(Modules) import UIKit

// The system's symbols and an app's own in SwiftUI: which one a variant takes, in what colours, and where a move of it comes to rest.

public struct SymbolRenderingMode: Hashable, Sendable { let own: Int; public static let monochrome = Self(own: 0), multicolor = Self(own: 1), hierarchical = Self(own: 2), palette = Self(own: 3) }
public struct SymbolColorRenderingMode: Hashable, Sendable { let own: Int; public static let flat = Self(own: 0), gradient = Self(own: 1) }
public struct SymbolVariableValueMode: Hashable, Sendable { let own: Int; public static let color = Self(own: 0), draw = Self(own: 1) }

public struct SymbolVariants: Hashable, Sendable {
    private(set) var shape = "", fills = false, strikes = false
    private func with(_ change: (inout Self) -> Void) -> Self { var v = self; change(&v); return v }
    public static let none = Self()
    public static let circle = none.circle, square = none.square, rectangle = none.rectangle, fill = none.fill, slash = none.slash
    public var circle: Self { with { $0.shape = ".circle" } }
    public var square: Self { with { $0.shape = ".square" } }
    public var rectangle: Self { with { $0.shape = ".rectangle" } }
    public var fill: Self { with { $0.fills = true } }
    public var slash: Self { with { $0.strikes = true } }
    public func contains(_ o: Self) -> Bool { (o.shape.isEmpty || o.shape == shape) && (fills || !o.fills) && (strikes || !o.strikes) }
    /// Said inside of another: both hold, and the shape is the later one's.
    func over(_ o: Self) -> Self { with { $0.shape = shape.isEmpty ? o.shape : shape; $0.fills = fills || o.fills; $0.strikes = strikes || o.strikes } }
    /// The name with as much of it as there is a symbol for.
    func name(_ n: String) -> String {
        let slash = strikes ? ".slash" : "", fill = fills ? ".fill" : ""
        for more in [shape + slash + fill, shape + slash, shape + fill, slash + fill, shape, slash, fill] where !more.isEmpty && Symbol.isKnown(n + more) { return n + more }
        return n
    }
}

extension View {
    public nonisolated func symbolRenderingMode(_ m: SymbolRenderingMode?) -> some View { kept("symbolRenderingMode", m as Any) }
    public nonisolated func symbolVariant(_ v: SymbolVariants) -> some View { kept("symbolVariant", v) }
    public nonisolated func symbolVariableValueMode(_ m: SymbolVariableValueMode?) -> some View { kept("symbolVariableValueMode", m as Any) }
    public nonisolated func symbolColorRenderingMode(_ m: SymbolColorRenderingMode?) -> some View { kept("symbolColorRenderingMode", m as Any) }
    public nonisolated func symbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, isActive: Bool = true) -> some View { kept("symbolEffect", SymbolCall(effect: effect.configuration, options: options, isOn: isActive, value: nil)) }
    public nonisolated func symbolEffect<T: DiscreteSymbolEffect & SymbolEffect, U: Equatable>(_ effect: T, options: SymbolEffectOptions = .default, value: U) -> some View { kept("symbolEffect", SymbolCall(effect: effect.configuration, options: options, isOn: nil, value: value)) }
    public nonisolated func symbolEffectsRemoved(_ on: Bool = true) -> some View { kept("symbolEffectsRemoved", on) }
}
extension Image {
    public nonisolated func symbolRenderingMode(_ m: SymbolRenderingMode?) -> Image { look("symbolRenderingMode", m as Any) }
    public nonisolated func symbolVariableValueMode(_ m: SymbolVariableValueMode?) -> Image { look("symbolVariableValueMode", m as Any) }
    public nonisolated func symbolColorRenderingMode(_ m: SymbolColorRenderingMode?) -> Image { look("symbolColorRenderingMode", m as Any) }
}
/// A move that was asked for, of all the symbols inside.
struct SymbolCall: Equatable, @unchecked Sendable {
    let effect: SymbolEffectConfiguration, options: SymbolEffectOptions
    /// For as long as it is on; or once each time that a value is another
    let isOn: Bool?, value: Any?
    static func == (a: Self, b: Self) -> Bool { a.effect == b.effect && a.options == b.options && a.isOn == b.isOn && (a.value == nil) == (b.value == nil) && (a.value.map { equals($0, b.value!) } ?? true) }
}
extension LeafNode where V == Image {
    /// Sets going and ends what is asked for now and wasn't before. What a symbol is to be like when it is first seen needs no way there.
    func move(_ was: EnvironmentValues?, _ e: EnvironmentValues, _ name: String?) {
        let new = e.told["symbolEffect"] ?? [], old = was.map { $0.told["symbolEffect"] ?? [] }
        if new.isEmpty, old?.isEmpty != false { return }
        if old.map({ $0.count != new.count }) ?? true { moving = nil }
        let first = moving == nil, m = moving ?? SymbolMoving(), still = host?.isStill(for: self) == true
        moving = m
        m.name = name.map(e.varied)
        for (i, v) in new.enumerated() {
            guard let c = v as? SymbolCall else { continue }
            let before = first ? nil : old?[i] as? SymbolCall
            guard let on = c.isOn else { if let b = before?.value, let v = c.value, !equals(b, v) { m.begin(c.effect, c.options, lasts: false, still: still) }; continue }
            guard on != (before?.isOn ?? false) else { continue }
            // One that is to appear isn't there while that is on.
            let appears = c.effect.name == "appear", e = appears ? SymbolEffectConfiguration.gone : c.effect
            if on { m.begin(e, c.options, lasts: true, still: still || first && e.rest != .none) } else { m.end(e, as: appears ? (c.effect, c.options) : nil, still: still) }
        }
    }
}
public struct SymbolEffectTransition: Transition {
    private let effect: SymbolEffectConfiguration, options: SymbolEffectOptions
    public init<T: TransitionSymbolEffect & SymbolEffect>(effect: T, options: SymbolEffectOptions = .default) { (self.effect, self.options) = (effect.configuration, options) }
    /// Symbols inside are gone before and after, and all else comes and goes as it does by itself.
    public func body(content: Content, phase: TransitionPhase) -> some View { content.kept("symbolEffect", SymbolCall(effect: effect.rest == .gone ? effect : .gone, options: options, isOn: !phase.isIdentity, value: nil)) }
}
extension Transition where Self == SymbolEffectTransition {
    public static var symbolEffect: Self { Self(effect: .automatic) }
    public static func symbolEffect<T: TransitionSymbolEffect & SymbolEffect>(_ e: T, options: SymbolEffectOptions = .default) -> Self { Self(effect: e, options: options) }
}
extension ContentTransition {
    public static var symbolEffect: Self { symbolEffect(.automatic) }
    public static func symbolEffect<T: ContentTransitionSymbolEffect & SymbolEffect>(_ e: T, options: SymbolEffectOptions = .default) -> Self { var t = Self(own: 4); t.symbol = SymbolCall(effect: e.configuration, options: options, isOn: nil, value: nil); return t }
}

extension EnvironmentValues {
    public var symbolRenderingMode: SymbolRenderingMode? { get { told("symbolRenderingMode") } set { self[told: "symbolRenderingMode"] = newValue.map { [$0] } } }
    public var symbolVariants: SymbolVariants { get { told("symbolVariant") ?? .none } set { self[told: "symbolVariant"] = newValue == .none ? nil : [newValue] } }
    public var symbolVariableValueMode: SymbolVariableValueMode? { get { told("symbolVariableValueMode") } set { self[told: "symbolVariableValueMode"] = newValue.map { [$0] } } }
    public var symbolColorRenderingMode: SymbolColorRenderingMode? { get { told("symbolColorRenderingMode") } set { self[told: "symbolColorRenderingMode"] = newValue.map { [$0] } } }

    var symbolLook: Symbol.Look { if told["inSegment"] != nil { return Symbol.Look(size: 17, weight: UIFont.Weight.regular.rawValue, scale: .medium) }; let f = words, s: Image.Scale = told("imageScale") ?? .medium; return Symbol.Look(size: f.pointSize, weight: f.weight, scale: s == .small ? .small : s == .large ? .large : .medium) }
    /// The symbol's name with what `symbolVariant` adds to it.
    func varied(_ name: String) -> String { guard let v: SymbolVariants = told("symbolVariant") else { return name }; return v.name(name) }
    /// What is said of symbols goes together with what was said around it.
    mutating func tell(symbol name: String, _ v: [Any]) -> Bool {
        switch name {
        case "symbolVariant": let v = v[0] as! SymbolVariants; symbolVariants = v == .none ? .none : v.over(symbolVariants)
        case "symbolEffect": self[told: name] = (told[name] ?? []) + v
        case "symbolEffectsRemoved": if v[0] as? Bool == true { self[told: "symbolEffect"] = nil }
        default: return false
        }
        return true
    }
}

extension Image {
    public nonisolated init(systemName: String) { self.init(own: .symbol(systemName)) }
    public nonisolated init(systemName: String, variableValue v: Double?) { self.init(own: .symbol(systemName)); if let v { self = look("variableValue", v) } }
    public nonisolated init(_ name: String, variableValue v: Double?, bundle: Bundle? = nil) { self.init(name, bundle: bundle); if let v { self = look("variableValue", v) } }
    public nonisolated init(_ name: String, variableValue v: Double?, bundle: Bundle? = nil, label: Text) { self.init(name, bundle: bundle, label: label); if let v { self = look("variableValue", v) } }
    public nonisolated init(decorative name: String, variableValue v: Double?, bundle: Bundle? = nil) { self.init(decorative: name, bundle: bundle); if let v { self = look("variableValue", v) } }

    /// The symbol that it shows, by the name that `Symbol` knows it by: for one of an app's catalogue that is its folder.
    var symbolName: String? { switch own { case .symbol(let n): n; case .ui(let i): i.symbolName; case .named: kept?.symbolName; default: nil } }
    /// The one that is drawn where this holds. Nil for a name that there is no symbol for; the console is told, as an iPhone's is.
    func sign(_ e: EnvironmentValues) -> Symbol? {
        guard let n = symbolName else { return nil }
        let name = e.varied(n)
        if name.hasPrefix("/") || Symbol.isKnown(name) { return Symbol(name) }
        Self.lacks(name)
        return nil
    }
    nonisolated(unsafe) private static var told: Set<String> = []
    private static func lacks(_ n: String) { if told.insert(n).inserted { FileHandle.standardError.write(Data("[Invalid Configuration] No symbol named '\(n)' found in system symbol set\n".utf8)) } }

    /// Draws it in the colours that were asked for.
    @MainActor func paintSymbol(_ s: Symbol, _ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) {
        // One that is stretched fills its room with what is painted, and nothing stays free around that.
        let room = stretches ? s.room(filling: r, e.symbolLook) : r
        let value: Double? = look("variableValue"), ink = pen.dye(ForegroundStyle(), e), original: Bool = (look("renderingMode") as TemplateRenderingMode?) == .original
        let way: SymbolVariableValueMode? = look("symbolVariableValueMode") ?? e.symbolVariableValueMode
        let soft = (look("symbolColorRenderingMode") ?? e.symbolColorRenderingMode) == .gradient
        let mode: SymbolRenderingMode? = look("symbolRenderingMode") ?? e.symbolRenderingMode ?? (original ? .multicolor : e.foregrounds.count > 1 ? .palette : s.wish.map { $0 == .multicolor ? .multicolor : $0 == .hierarchical ? .hierarchical : .monochrome })
        // What is painted has its place from the corner of the room on, and its ink spans no more than its lines fill.
        let dye: SymbolDye, share: CGFloat, at = s.drawn(in: CGRect(origin: .zero, size: s.even(room.size, e.symbolLook)), look: e.symbolLook), last = max(0, e.foregrounds.count - 1)
        switch mode {
        case .hierarchical: (dye, share) = (.tiers(ink.words(at)), ink.share)
        case .multicolor: (dye, share) = (.own(ink.words(at)), ink.share)
        // The last style that is said is also for what stands further back.
        case .palette: (dye, share) = (.each((0...min(2, last)).map { let d = pen.dye(Deeper(level: $0, of: e.foregrounds), e); return (d.words(at), d.share) }), 1)
        default: (dye, share) = (.one(ink.words(at)), ink.share)
        }
        if !ink.shadows.isEmpty { pen.list.layer(filters: ink.shadows.filters(e)) }
        defer { if !ink.shadows.isEmpty { pen.list.restore() } }
        func write() { s.write(into: pen.list, in: room, look: e.symbolLook, dye, value: value.map { CGFloat($0) }, draws: way.map { $0 == .draw }, opacity: share, blend: ink.blend.core, turned: e.isTurned, moving: pen.moving, soft: soft) }
        // Its own colours are those of what is light or dark around it.
        if case .own = dye { e.traits.performAsCurrent(write) } else { write() }
    }
}
