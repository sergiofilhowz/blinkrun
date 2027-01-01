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
    public nonisolated func glassEffectID<ID: Hashable & Sendable>(_ id: ID?, in space: Namespace.ID) -> some View { self }
    /// Glasses of one union are one piece, as large as all of them.
    public nonisolated func glassEffectUnion<ID: Hashable & Sendable>(id: ID?, namespace: Namespace.ID) -> some View { kept("glassUnion", id.map { [AnyHashable($0), AnyHashable(namespace)] } as Any) }
}
/// Glasses inside of it flow into each other where they are near, and lie below all else that is in it.
@MainActor @preconcurrency public struct GlassEffectContainer<Content: View>: View {
    let content: Content, spacing: CGFloat?
    public nonisolated init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (self.content, self.spacing) = (content(), spacing) }
    /// How near is near where nobody says it isn't measured yet.
    public var body: some View { content.kept("glassPool", spacing ?? 8) }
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
