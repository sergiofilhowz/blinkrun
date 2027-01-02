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
/// How a piece of glass in a container comes and goes, whatever is done to the views that it is in: out of another one that is near and back into it, in the place of one that goes as it
/// comes, or where nobody is near, out of nothing.
final class GlassWay: @unchecked Sendable {
    enum How { case out, instead, pale, atOnce }
    let how: How
    weak var other: Marked?
    /// Where the other one is, in the space of this one
    var at: CGRect
    init(_ h: How, _ o: Marked? = nil, _ r: CGRect = .zero) { (how, other, at) = (h, o, r) }

    /// The glass and what lies on it, `p` of the way in. Each is drawn by itself: what lies on it is pale and blurred, and has sizes of its own.
    @MainActor func write(_ b: Marked, _ pen: Pen, _ p: CGFloat, goes: Bool) {
        if how == .atOnce { return goes ? () : b.own.write(pen) }
        let r = b.frame, left = 1 - p, list = pen.list, plate = (b.own as? Layered)?.other ?? [], words = (b.own as? Layered)?.own ?? b.own
        // Out of nothing it comes a little larger, out of another one from a fifth of its size.
        let k = how == .pale ? 1 + 0.2 * left : 0.2 + 0.8 * p
        func put(_ mid: CGPoint, _ k: CGFloat, _ body: () -> Void) {
            guard k > 1e-4 else { return }
            list.save()
            list.transform(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: mid.x - r.midX * k, ty: mid.y - r.midY * k))
            body()
            list.restore()
        }
        var glass = pen, on = pen, mid = CGPoint(x: r.midX + (at.midX - r.midX) * left, y: r.midY + (at.midY - r.midY) * left), word = mid
        switch how {
        case .pale:
            (mid, word) = (CGPoint(x: r.midX, y: r.midY), CGPoint(x: r.midX, y: r.midY))
            glass.fade *= max(0, min(1, p * p * p))
            on.fade = glass.fade
        case .instead:
            // One room that goes from that of the one to that of the other, and both stand at its upper left corner.
            func part(_ a: CGFloat, _ b: CGFloat) -> CGFloat { b + (a - b) * left }
            let room = CGRect(x: part(at.minX, r.minX), y: part(at.minY, r.minY), width: part(at.width, r.width), height: part(at.height, r.height))
            word = CGPoint(x: room.minX + r.width / 2, y: room.minY + r.height / 2)
            glass.glassAt = room
            on.fade *= max(0, min(1, p))
        default:
            // It begins in the lower right corner of a larger one; one that is larger itself as far to the left, and what lies on it to the right.
            func beside(_ d: CGFloat) -> (CGFloat, CGFloat) { let d = d / 2 * left; return d < 0 ? (d * k, -d * k) : (d, d) }
            let x = beside(at.width - r.width), y = beside(at.height - r.height)
            (mid, word) = (CGPoint(x: mid.x + x.0, y: mid.y + y.0), CGPoint(x: mid.x + x.1, y: mid.y + y.1))
            glass.glassTint = max(0, min(1, p))
            on.fade *= max(0, min(1, p))
        }
        if how == .instead { if !goes { for one in plate { one.write(glass) } } } else { put(mid, k) { for one in plate { one.write(glass) } } }
        put(word, k) { on.layer(filters: left > 0 ? [.blur(9 * left)] : []) { words.write($0) } }
    }
}
extension Box {
    /// Each glass of a container in it: what lies on one doesn't count.
    final func glasses(_ f: (Marked) -> Void) { if let m = self as? Marked, m.name == "glassed" { return f(m) }; for one in inside { one.glasses(f) } }
    /// What comes or goes of it, each with its animation. A glass that is there at once is no longer there at once, too.
    final func ways(goes: Bool, _ a: Animation?) -> [(how: AnyTransition.Own, by: Animation?)] {
        var at: Box? = self
        while let b = at {
            if let m = b as? Marked { if m.name == "transition" { break }; if m.name == "glassed" { if m.pool != nil, m.glassKind == 0 { return [] }; break } }
            at = (b as? Around)?.own
        }
        return transition.parts(goes: goes, a)
    }
}
extension Marked {
    /// The container of glass that it lies in.
    var pool: Marked? { var at = over; while let b = at { if let m = b as? Marked, m.name == "glassPool" { return m }; at = b.over }; return nil }
    /// What was said around it, as far as that is around nothing else
    private func around(_ what: String) -> Marked? { var at: Box = self; while let b = at.over as? Around, b.own === at { if let m = b as? Marked, m.name == what { return m }; at = b }; return nil }
    fileprivate var glassName: AnyHashable? { around("glassID")?.values[0] as? [AnyHashable] as AnyHashable? }
    /// What its `glassEffectTransition` is; out of nothing where the app has a transition of its own for it.
    fileprivate var glassKind: Int { (env.told["glassTransition"]?.first as? GlassEffectTransition)?.own ?? (around("transition") == nil ? 1 : 2) }
    func here(_ r: CGRect) -> CGRect { r.offsetBy(dx: frame.minX - spot.minX, dy: frame.minY - spot.minY) }
}
/// Glasses of containers that come or go in one turn, and how each does.
@MainActor struct Pouring {
    struct One { let box: Marked, pool: Node, near: CGFloat, by: Animation?; var at: CGRect { box.spot } }
    var fresh: [One] = [], gone: [One] = []
    static func glasses(_ b: Box, _ a: Animation?) -> [One] {
        var all: [One] = []
        b.glasses { m in if let p = m.pool, let n = p.node { all.append(One(box: m, pool: n, near: p.values[0] as? CGFloat ?? 0, by: a)) } }
        return all
    }
    /// How far one is from another, if they know of each other: they are near, and both have names or neither has.
    private func away(_ one: One, _ o: Marked, _ q: CGRect) -> CGFloat? {
        let r = one.at, near = one.near
        guard one.box !== o, one.box.canvas === o.canvas, (one.box.glassName == nil) == (o.glassName == nil) else { return nil }
        let d = hypot(max(0, max(r.minX, q.minX) - min(r.maxX, q.maxX)), max(0, max(r.minY, q.minY) - min(r.maxY, q.maxY)))
        return d < near ? d : nil
    }
    func go() {
        var left = fresh, going: [One] = []
        for g in gone {
            // One that was on its way in goes out from where it is.
            if let c = g.box.coming, !c.goes { g.box.coming = Coming(back: c, g.by); continue }
            func go(_ w: GlassWay) { g.box.coming = Coming([(.glass(w), g.by)], goes: true) }
            // One by the same name is that one, and nobody comes or goes.
            if let n = g.box.glassName, let i = left.firstIndex(where: { $0.pool === g.pool && $0.box.glassName == n }) { left.remove(at: i); go(GlassWay(.atOnce)); continue }
            if g.box.glassKind == 0 { go(GlassWay(.atOnce)); continue }
            if g.box.glassKind == 1, let i = left.firstIndex(where: { $0.pool === g.pool && $0.box.glassKind == 1 && away($0, g.box, g.at) != nil }) {
                let f = left.remove(at: i)
                go(GlassWay(.instead, f.box, g.box.here(f.at)))
                f.box.coming = Coming([(.glass(GlassWay(.instead, g.box, f.box.here(g.at))), f.by)], goes: false)
                continue
            }
            going.append(g)
        }
        func flow(_ one: One, goes: Bool) -> GlassWay {
            guard one.box.glassKind == 1, let pool = one.pool.boxes.first else { return GlassWay(.pale) }
            var best: (d: CGFloat, box: Marked, at: CGRect)?
            // Out of one that is much smaller nothing flows.
            func look(_ m: Marked, _ r: CGRect, _ to: CGRect) { if min(one.at.width, one.at.height) <= 1.5 * min(r.width, r.height), let d = away(one, m, r), d < best?.d ?? .infinity { best = (d, m, to) } }
            // Those that stay were where they were as all this began; who goes goes to where they will be.
            pool.glasses { m in
                let isNew = fresh.contains { $0.box === m }, was = isNew ? m.spot : m.before ?? m.spot
                if goes || !isNew { look(m, was, goes ? m.spot : was) }
            }
            if !goes { for g in gone where g.pool === one.pool { look(g.box, g.at, g.at) } }
            return best.map { GlassWay(.out, $0.box, one.box.here($0.at)) } ?? GlassWay(.pale)
        }
        for g in going { g.box.coming = Coming([(.glass(flow(g, goes: true)), g.by)], goes: true) }
        for f in left where f.box.glassKind != 0 { let c = Coming([(.glass(flow(f, goes: false)), f.by)], goes: false); if c.isMoving { f.box.coming = c } }
    }
}
struct GlassPlate: Leaf, Painted {
    let glass: Glass, shape: AnyShape
    func box(_ n: Node) -> Box { Filling(n) { $0.replacingUnspecifiedDimensions() } }
    func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) {
        guard glass.kind != .identity else { return }
        // As one comes out of another it has its tint by and by.
        let tint = glass.color.map { $0.seen(in: e) }.map { c in pen.glassTint.map { c.copy(alpha: c.alpha * $0) ?? c } ?? c }
        Looks.glass(into: pen.list, shape.lies(in: pen.glassAt ?? pen.snap(r), e.layoutDirection, by: pen.node?.boxes.first).outline, clear: glass.kind == .clear, tint: tint, dark: e.colorScheme == .dark)
    }
}

nonisolated public struct GlassButtonStyle: PrimitiveButtonStyle { let glass: Glass; public nonisolated init(_ g: Glass = .regular) { glass = g }; public func makeBody(configuration c: Configuration) -> some View { c.label } }
nonisolated public struct GlassProminentButtonStyle: PrimitiveButtonStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { c.label } }
extension PrimitiveButtonStyle where Self == GlassButtonStyle { public nonisolated static var glass: Self { Self() }; public nonisolated static func glass(_ g: Glass) -> Self { Self(g) } }
extension PrimitiveButtonStyle where Self == GlassProminentButtonStyle { public nonisolated static var glassProminent: Self { Self() } }
extension Plate {
    static func glassy(_ e: EnvironmentValues, _ role: ButtonRole?, _ g: Glass, prominent: Bool, down: Bool) -> Plate {
        var p = bordered(e, role, prominent: prominent, down: false), g = g
        let dark = e.colorScheme == .dark, off = dark ? Color(white: 1, opacity: prominent ? 0.244 : 0.229) : Color(white: 0, opacity: prominent ? 0.392 : 0.31)
        let ink = e.isEnabled ? prominent ? AnyShapeStyle(Color.white) : e.ownTint ?? EnvironmentValues.system(.label) : AnyShapeStyle(off)
        if prominent { g.color = !e.isEnabled ? dark ? Color(white: 1, opacity: 0.065) : Color(white: 0, opacity: 0.233) : role == .destructive && e.ownTint == nil ? .red : Color(cgColor: e.tintInk) }
        (p.glass, p.ground, p.ink) = (g, nil, ink)
        return p
    }
}
