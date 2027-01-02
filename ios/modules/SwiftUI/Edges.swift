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
        let at = pen.snap(ends), r = low ? CGRect(x: frame.minX, y: at, width: frame.width, height: max(0, whole.maxY - at)) : CGRect(x: frame.minX, y: whole.minY, width: frame.width, height: max(0, at - whole.minY)), dark = env.colorScheme == .dark
        switch s.env.edges[low ? .bottom : .top] {
        case .hidden: break
        case .soft: pen.list.softened(under: r, far: 40, dark: dark, low: low)
        default: pen.list.scrolled(under: CGRect(x: r.minX - 2, y: low ? r.minY : r.minY - 40, width: r.width + 4, height: r.height + 40), share, dark: dark, low: low, scale: pen.scale)
        }
    }
}
extension Box {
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
        let r = frame, all = CGRect(x: r.minX - past_.left, y: r.minY - past_.top, width: r.width + past_.left + past_.right, height: r.height + past_.top + past_.bottom)
        if all != r { pen.list.echoes(r, over: all) { self.own.write(pen) } }
        own.write(pen)
    }
}
final class Echoes: Doing { nonisolated override init() {}; override func wrap(_ b: Box, _ n: Node) -> Box { EchoBox(b, n) } }
extension View {
    public nonisolated func backgroundExtensionEffect() -> some View { kept("backgroundExtensionEffect", Echoes()) }
    @ViewBuilder public nonisolated func backgroundExtensionEffect(isEnabled: Bool) -> some View { if isEnabled { backgroundExtensionEffect() } else { self } }
}
