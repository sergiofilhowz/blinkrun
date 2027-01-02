@_spi(Modules) import UIKit

// The system's glass: what `glassEffect` puts under a view, and the buttons that are made of it.

public struct Glass: Equatable, Sendable {
    enum Kind: Sendable { case regular, clear, identity }
    var kind = Kind.regular, color: Color?, moves = false
    public static let regular = Glass(), clear = Glass(kind: .clear), identity = Glass(kind: .identity)
    public func tint(_ c: Color?) -> Glass { var g = self; g.color = c; return g }
    public func interactive(_ on: Bool = true) -> Glass { var g = self; g.moves = on; return g }
}
/// A capsule, unless somebody says another shape.
public struct DefaultGlassEffectShape: Shape { public nonisolated init() {}; public nonisolated func path(in r: CGRect) -> Path { Capsule().path(in: r) } }
extension View {
    public nonisolated func glassEffect(_ g: Glass = .regular, in s: some Shape = DefaultGlassEffectShape()) -> some View { background(GlassPlate(glass: g, shape: AnyShape(s))).kept("glassed") }
    public nonisolated func glassEffectID<ID: Hashable & Sendable>(_ id: ID?, in space: Namespace.ID) -> some View { kept("glassID", id.map { [AnyHashable($0), AnyHashable(space)] } as Any) }
    /// Glasses of one union are one piece, as large as all of them.
    public nonisolated func glassEffectUnion<ID: Hashable & Sendable>(id: ID?, namespace: Namespace.ID) -> some View { kept("glassUnion", id.map { [AnyHashable($0), AnyHashable(namespace)] } as Any) }
}
/// Glasses inside of it flow into each other where they are near, and lie below all else that is in it.
@MainActor @preconcurrency public struct GlassEffectContainer<Content: View>: View {
    let content: Content, spacing: CGFloat?
    public nonisolated init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (self.content, self.spacing) = (content(), spacing) }
    public var body: some View { content.kept("glassPool", spacing ?? 8) }
}
/// How a piece of glass with a name comes and goes among others: out of the nearest and back into it, or where none is near, out of nothing.
final class GlassWay: @unchecked Sendable {
    let name: AnyHashable, isNear: Bool
    weak var other: Node?
    /// From its own middle to that of the other
    var way = CGSize.zero
    init(_ n: AnyHashable, near: Node?) { (name, isNear, other) = (n, near != nil, near) }
}
extension Box {
    /// The container of glass that it lies in.
    private var pool: Marked? { var at = over; while let b = at { if let m = b as? Marked, m.name == "glassPool" { return m }; at = b.over }; return nil }
    private func glasses(_ f: (Marked) -> Void) { if let m = self as? Marked, m.name == "glassed" { f(m) }; for one in inside { one.glasses(f) } }
    /// What comes or goes of it, each with its animation: as its transition says, and a glass with a name by the others around it.
    final func ways(goes: Bool, _ a: Animation?) -> [(how: AnyTransition.Own, by: Animation?)] {
        var at: Box? = self, name: AnyHashable?, glass: Marked?
        while let b = at {
            if let m = b as? Marked { if m.name == "transition" { return transition.parts(goes: goes, a) }; if m.name == "glassID" { name = m.values[0] as? [AnyHashable] as AnyHashable? }; if m.name == "glassed" { glass = m; break } }
            at = (b as? Around)?.own
        }
        guard let name, let glass, let pool else { return transition.parts(goes: goes, a) }
        let how = (glass.env.told["glassTransition"]?.first as? GlassEffectTransition)?.own
        if how == 0 { return [] }
        // Who is near is asked before anything moves: the one that comes where it will be, the others where they were.
        var near: (away: CGFloat, one: Marked, at: CGRect)?
        let r = glass.spot
        if how != 2 { pool.glasses { m in
            guard m !== glass, m.canvas === canvas, let o = goes ? m.spot : m.before else { return }
            let d = hypot(max(0, max(r.minX, o.minX) - min(r.maxX, o.maxX)), max(0, max(r.minY, o.minY) - min(r.maxY, o.maxY)))
            if d < pool.values[0] as? CGFloat ?? 0, d < near?.away ?? .infinity { near = (d, m, o) }
        } }
        let w = GlassWay(name, near: near?.one.node)
        if let o = near?.at { w.way = CGSize(width: o.midX - r.midX, height: o.midY - r.midY) }
        return [(.glass(w), a)]
    }
}
struct GlassPlate: Leaf, Painted {
    let glass: Glass, shape: AnyShape
    func box(_ n: Node) -> Box { Filling(n) { $0.replacingUnspecifiedDimensions() } }
    func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) {
        guard glass.kind != .identity else { return }
        Looks.glass(into: pen.list, shape.lies(in: pen.snap(r), e.layoutDirection, by: pen.node?.boxes.first).outline, clear: glass.kind == .clear, tint: glass.color.map { $0.resolve(in: e).cgColor }, dark: e.colorScheme == .dark)
    }
}

nonisolated public struct GlassButtonStyle: PrimitiveButtonStyle { let glass: Glass; public nonisolated init(_ g: Glass = .regular) { glass = g }; public func makeBody(configuration c: Configuration) -> some View { c.label } }
nonisolated public struct GlassProminentButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
extension PrimitiveButtonStyle where Self == GlassButtonStyle { public nonisolated static var glass: Self { Self() }; public nonisolated static func glass(_ g: Glass) -> Self { Self(g) } }
extension PrimitiveButtonStyle where Self == GlassProminentButtonStyle { public nonisolated static var glassProminent: Self { Self() } }
extension Plate {
    static func glassy(_ e: EnvironmentValues, _ role: ButtonRole?, _ g: Glass, prominent: Bool, down: Bool) -> Plate {
        var p = bordered(e, role, prominent: prominent, down: false), g = g
        let ink = e.isEnabled ? prominent ? AnyShapeStyle(Color.white) : role == .destructive ? EnvironmentValues.system(.systemRed) : e.ownTint ?? EnvironmentValues.system(.label) : EnvironmentValues.system(.tertiaryLabel)
        if prominent, e.isEnabled { g.color = Color(cgColor: e.tintInk) }
        (p.glass, p.ground, p.ink) = (g, nil, ink)
        return p
    }
}
