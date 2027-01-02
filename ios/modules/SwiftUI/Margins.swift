@_spi(Modules) import UIKit

// The room that a screen of the system keeps at its sides, for views that keep the same.

public struct ContentMarginGuide: Sendable { public static var container: Self { Self() } }

extension Host {
    /// What UIKit keeps at the sides of the controller that all this is in
    var margins: EdgeInsets {
        let c = controller ?? sequence(first: view as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first { _ in true }
        return c.map { let m = $0.systemMinimumLayoutMargins; return EdgeInsets(top: m.top, leading: m.leading, bottom: m.bottom, trailing: m.trailing) } ?? EdgeInsets()
    }
}
extension EdgeInsets {
    fileprivate func of(_ e: Edge.Set) -> EdgeInsets { EdgeInsets(top: e.contains(.top) ? top : 0, leading: e.contains(.leading) ? leading : 0, bottom: e.contains(.bottom) ? bottom : 0, trailing: e.contains(.trailing) ? trailing : 0) }
}
final class Guided: Padded {
    private let edges: Edge.Set
    init(_ e: Edge.Set, _ own: Box, _ n: Node) { edges = e; super.init(EdgeInsets(), own, n) }
    override var by: EdgeInsets { node?.host?.margins.of(edges) ?? given }
}
extension View {
    /// With an alignment it has all the room that is left, and the view is at that place of it.
    @ViewBuilder public nonisolated func contentMargins(for guide: ContentMarginGuide, edges: Edge.Set = .all, alignment: Alignment? = nil) -> some View {
        if let alignment { frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment).kept("marginGuide", edges) } else { kept("marginGuide", edges) }
    }
}
extension GeometryProxy {
    public func contentMargins(for guide: ContentMarginGuide, edges: Edge.Set = .all) -> EdgeInsets { let own = own; return MainActor.assumeIsolated { own.box?.node?.host?.margins.of(edges) } ?? EdgeInsets() }
}
