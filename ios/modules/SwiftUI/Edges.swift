import CoreGraphics
@_spi(Modules) import UIKit

// What becomes of a page where it goes on under something: a bar of the system's, one of the app's, or the edge of the screen.

public struct ScrollEdgeEffectStyle: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), hard = Self(own: 1), soft = Self(own: 2) }
/// What was said of each edge
struct EdgeLooks: Equatable {
    enum Look { case usual, hard, soft, hidden }
    private var styles: [Edge: ScrollEdgeEffectStyle] = [:], hidden: Set<Edge> = []
    subscript(_ e: Edge) -> Look { hidden.contains(e) ? .hidden : styles[e] == .hard ? .hard : styles[e] == .soft ? .soft : .usual }
    mutating func say(_ s: ScrollEdgeEffectStyle?, _ on: Edge.Set) { for e in Edge.allCases where on.contains(Edge.Set(e)) { styles[e] = s } }
    mutating func hide(_ h: Bool, _ on: Edge.Set) { for e in Edge.allCases where on.contains(Edge.Set(e)) { if h { hidden.insert(e) } else { hidden.remove(e) } } }
}
extension EnvironmentValues { var edges: EdgeLooks { get { told("edgeLooks") ?? EdgeLooks() } set { self[told: "edgeLooks"] = [newValue] } } }
extension View {
    public nonisolated func scrollEdgeEffectStyle(_ s: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> some View { transformEnvironment(\.edges) { $0.say(s, edges) } }
    public nonisolated func scrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View { transformEnvironment(\.edges) { $0.hide(hidden, edges) } }
    /// A bar of the app's own: as `safeAreaInset` with nothing between the two, and what scrolls under it is seen as under one of the system's.
    public nonisolated func safeAreaBar<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View { kept("safeAreaBar", edge, alignment, spacing ?? 0, content()) }
    public nonisolated func safeAreaBar<V: View>(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View { kept("safeAreaBar", edge, alignment, spacing ?? 0, content()) }
}
extension Inset {
    /// Where the bar begins, as seen from what is inside
    private var ends: CGFloat { let r = bar.reduce(CGRect.null) { $0.union($1.frame) }; return edge == .top ? r.maxY : r.minY }
    func veil(_ pen: Pen) {
        guard edge == .top || edge == .bottom, let s = own.node?.firstScroll, let v = s.scroll, let whole = canvas?.view.bounds else { return }
        let gone = edge == .top ? v.contentOffset.y + v.contentInset.top : v.contentSize.height + v.contentInset.bottom - v.contentOffset.y - v.bounds.height, share = max(0, min(1, gone / 16)), low = edge == .bottom
        guard share > 0 else { return }
        // One in which nothing is ever seen is none.
        guard bar.contains(where: { !$0.inked.isNull }) else { if !low { (s.boxes.first as? ScrollNode.ScrollBox)?.fades(pen, isAlone: true) }; return }
        let at = pen.snap(ends), r = low ? CGRect(x: frame.minX, y: at, width: frame.width, height: max(0, whole.maxY - at)) : CGRect(x: frame.minX, y: whole.minY, width: frame.width, height: max(0, at - whole.minY)), dark = env.colorScheme == .dark, safe = canvas?.view.window.map { low ? $0.safeAreaInsets.bottom : $0.safeAreaInsets.top } ?? 0
        switch s.env.edges[low ? .bottom : .top] {
        case .hidden: break
        case .soft:
            // It goes by what is seen in the bar, not by the room around that.
            let seen = bar.reduce(CGRect.null) { $0.union($1.inked) }, to = pen.snap(low ? seen.minY : seen.maxY)
            pen.list.softened(under: low ? CGRect(x: r.minX, y: to, width: r.width, height: max(0, r.maxY - to)) : CGRect(x: r.minX, y: r.minY, width: r.width, height: max(0, to - r.minY)), dark: dark, low: low, by: .words, ground: s.veilGround, safe: safe)
        case .hard: pen.list.scrolled(under: r, 1, dark: dark, low: low, ground: s.veilGround, safe: safe, scale: pen.scale)
        default: pen.list.scrolled(under: r, share, dark: dark, low: low, ground: s.veilGround, safe: safe, scale: pen.scale)
        }
    }
}
extension Box {
    /// Where there is something to see in it: all but clear colours, and the room that is around the rest
    fileprivate var inked: CGRect {
        switch self {
        case let f as Filling: f.clear ? .null : frame
        case is SpacerBox: .null
        case is Fixed, is Flexible, is Padded, is SafePadded, is Said, is Arranged: inside.reduce(.null) { $0.union($1.inked) }
        default: frame.isEmpty ? .null : frame
        }
    }
    /// Whether a bar of the app's begins where the system's ends: both are over the page as one.
    static func goesOn(_ own: [Box], _ end: CGFloat) -> Bool {
        func has(_ b: Box) -> Bool { if let i = b as? Inset, i.isBar, i.edge == .top, i.frame.minY <= end + 0.5 { return true }; return !(b is ScrollNode.ScrollBox) && b.inside.contains { has($0) } }
        return own.contains { has($0) }
    }
}

/// Goes on past_ its edges where that isn't safe: as in a mirror, and less and less sharp.
final class EchoBox: Around, Drawn {
    private var past_ = (top: CGFloat(0), left: CGFloat(0), bottom: CGFloat(0), right: CGFloat(0))
    override func place(_ g: Ground) {
        let r = g.covered(frame, false)
        past_ = (r.top, r.leading, r.bottom, r.trailing)
        super.place(g)
    }
    func look(_ pen: Pen) {
        let r = frame
        func echo(_ to: CGRect, _ t: CGAffineTransform, _ a: CGPoint, _ b: CGPoint) {
            func own() { pen.list.save(); pen.list.transform(t); self.own.write(pen); pen.list.restore() }
            pen.list.save()
            pen.list.clip(.rect(to))
            own()
            pen.list.layer(bounds: to)
            pen.list.layer(bounds: to, filters: [.firmBlur(7)])
            own()
            pen.list.restore()
            pen.list.fill(.rect(to), .linear([(CGColor(gray: 0, alpha: 0), 0), (CGColor(gray: 0, alpha: 1), 1)], a, b), blend: .destinationIn)
            pen.list.restore()
            pen.list.restore()
        }
        if past_.top > 0 { echo(CGRect(x: r.minX, y: r.minY - past_.top, width: r.width, height: past_.top), CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 2 * r.minY), CGPoint(x: 0, y: r.minY), CGPoint(x: 0, y: r.minY - past_.top)) }
        if past_.bottom > 0 { echo(CGRect(x: r.minX, y: r.maxY, width: r.width, height: past_.bottom), CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 2 * r.maxY), CGPoint(x: 0, y: r.maxY), CGPoint(x: 0, y: r.maxY + past_.bottom)) }
        if past_.left > 0 { echo(CGRect(x: r.minX - past_.left, y: r.minY, width: past_.left, height: r.height), CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * r.minX, ty: 0), CGPoint(x: r.minX, y: 0), CGPoint(x: r.minX - past_.left, y: 0)) }
        if past_.right > 0 { echo(CGRect(x: r.maxX, y: r.minY, width: past_.right, height: r.height), CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * r.maxX, ty: 0), CGPoint(x: r.maxX, y: 0), CGPoint(x: r.maxX + past_.right, y: 0)) }
        own.write(pen)
    }
}
final class Echoes: Doing { nonisolated override init() {}; override func wrap(_ b: Box, _ n: Node) -> Box { EchoBox(b, n) } }
extension View {
    public nonisolated func backgroundExtensionEffect() -> some View { kept("backgroundExtensionEffect", Echoes()) }
    @ViewBuilder public nonisolated func backgroundExtensionEffect(isEnabled: Bool) -> some View { if isEnabled { backgroundExtensionEffect() } else { self } }
}
