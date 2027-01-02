import CoreGraphics
@_spi(Modules) import UIKit

// A screen that grows out of what led to it, and goes back into it, as in UIKit's ZoomTurn.swift.

struct ZoomKey: Hashable { let id: AnyHashable, space: Namespace.ID }
@MainActor @preconcurrency public protocol NavigationTransition {}
public struct AutomaticNavigationTransition: NavigationTransition { public nonisolated init() {} }
public struct ZoomNavigationTransition: NavigationTransition { let key: ZoomKey }
extension NavigationTransition where Self == AutomaticNavigationTransition { public nonisolated static var automatic: Self { Self() } }
extension NavigationTransition where Self == ZoomNavigationTransition { public nonisolated static func zoom(sourceID id: some Hashable, in space: Namespace.ID) -> Self { Self(key: ZoomKey(id: AnyHashable(id), space: space)) } }

/// The screen that comes is seen ever more, and the other one ever less.
public struct CrossFadeNavigationTransition: NavigationTransition { public nonisolated init() {} }
extension NavigationTransition where Self == CrossFadeNavigationTransition { public nonisolated static var crossFade: Self { Self() } }
public struct AnyNavigationTransition: NavigationTransition { let own: any NavigationTransition; public nonisolated init(_ t: some NavigationTransition) { own = t } }
extension NavigationTransition {
    /// What it grows out of, or that it fades
    fileprivate nonisolated var way: Any? { switch self { case let a as AnyNavigationTransition: a.own.way; case let z as ZoomNavigationTransition: z.key; case is CrossFadeNavigationTransition: self; default: nil } }
}

/// What a source looks like on its way
public protocol MatchedTransitionSourceConfiguration {}
struct SourceLook: MatchedTransitionSourceConfiguration { var ground: AnyShapeStyle?, shape: RoundedRectangle?, shade: (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat)? }
public struct EmptyMatchedTransitionSourceConfiguration: MatchedTransitionSourceConfiguration {}
extension MatchedTransitionSourceConfiguration {
    private nonisolated func with(_ f: (inout SourceLook) -> Void) -> SourceLook { var s = self as? SourceLook ?? SourceLook(); f(&s); return s }
    public nonisolated func background<S: ShapeStyle>(_ style: S) -> some MatchedTransitionSourceConfiguration { with { $0.ground = AnyShapeStyle(style) } }
    public nonisolated func clipShape(_ shape: RoundedRectangle) -> some MatchedTransitionSourceConfiguration { with { $0.shape = shape } }
    public nonisolated func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some MatchedTransitionSourceConfiguration { with { $0.shade = (color, radius, x, y) } }
}
extension View {
    public nonisolated func navigationTransition(_ t: some NavigationTransition) -> some View { kept("navigationTransition", t.way as Any) }
    public nonisolated func matchedTransitionSource(id: some Hashable, in space: Namespace.ID) -> some View { kept("matchedTransitionSource", ZoomKey(id: AnyHashable(id), space: space), SourceLook()) }
    public nonisolated func matchedTransitionSource(id: some Hashable, in space: Namespace.ID, configuration: (EmptyMatchedTransitionSourceConfiguration) -> some MatchedTransitionSourceConfiguration) -> some View {
        kept("matchedTransitionSource", ZoomKey(id: AnyHashable(id), space: space), configuration(EmptyMatchedTransitionSourceConfiguration()) as? SourceLook ?? SourceLook())
    }
}

/// What a screen grows out of
@MainActor struct ZoomSource {
    /// It isn't drawn where it was as long as the screen is on its way.
    static var away: ZoomKey?
    static func without<T>(_ k: ZoomKey?, _ f: () -> T) -> T { let was = away; away = k; defer { away = was }; return f() }
    let box: Marked, look: SourceLook
    init?(_ k: ZoomKey, under n: Node?) {
        guard let n else { return nil }
        var found: Marked?
        n.each { if found == nil, let b = $0.boxes.first as? Marked, b.name == "matchedTransitionSource", b.node === $0, b.values.first as? ZoomKey == k, b.canvas != nil { found = b } }
        guard let found else { return nil }
        (box, look) = (found, found.values[1] as? SourceLook ?? SourceLook())
    }
    func room(in v: UIView) -> CGRect? { guard let c = box.canvas?.view, c === v || c.window != nil else { return nil }; return c === v ? box.frame : c.convert(box.frame, to: v) }
    var radius: CGFloat { look.shape.map { min($0.cornerSize.width, box.frame.width / 2, box.frame.height / 2) } ?? 0 }
    /// It alone, from a corner of its own
    func picture(_ scale: CGFloat) -> DisplayList {
        let l = DisplayList(), r = box.frame
        l.transform(CGAffineTransform(translationX: -r.minX, y: -r.minY))
        let pen = Pen(list: l, scale: scale)
        if let g = look.ground { pen.fill(.rect(r), in: r, box.env.dye(g), box.env) }
        Self.without(nil) { box.own.write(pen) }
        return l
    }
    func zoom(in v: UIView, _ scale: CGFloat) -> PageTurn.Zoom? { room(in: v).map { PageTurn.Zoom(room: $0, radius: radius, source: picture(scale)) } }
}
extension Node {
    /// What this screen says that it grows out of. Those under another one of its own aren't asked.
    var zooms: ZoomKey? { comes as? ZoomKey }
    var fades: Bool { comes is CrossFadeNavigationTransition }
    private var comes: Any? {
        if let t = self as? any Told, t.toldName == "navigationTransition" { return t.toldValues.first }
        if self is any Navigates { return nil }
        for k in kids { if let z = k.comes { return z } }
        return nil
    }
}

/// The same for a sheet or a cover.
final class ZoomMover: NSObject, UIViewControllerTransitioningDelegate {
    private let root: WeakNode
    private var key: ZoomKey?
    init(_ n: Node) { root = WeakNode(node: n) }
    func animationController(forPresented who: UIViewController, presenting: UIViewController, source: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? {
        who.loadViewIfNeeded()
        key = (who.view as? HostView)?.host.root.zooms
        if (who.view as? HostView)?.host.root.fades == true { who.modalTransitionStyle = .crossDissolve }
        return grows(who, goes: false)
    }
    func animationController(forDismissed who: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { grows(who, goes: true) }
    private func grows(_ who: UIViewController, goes: Bool) -> Grows? { key.flatMap { ZoomSource($0, under: root.node) == nil ? nil : Grows(who, goes: goes, $0, root) } }
}
private final class Grows: Grower {
    private let key: ZoomKey, root: WeakNode
    init(_ w: UIViewController, goes: Bool, _ k: ZoomKey, _ r: WeakNode) { (key, root) = (k, r); super.init(w, goes: goes) }
    override func seed(in v: UIView) -> PageTurn.Zoom? { ZoomSource(key, under: root.node)?.zoom(in: v, v.traitCollection.displayScale) }
    override func without(_ f: () -> Void) { ZoomSource.without(key, f) }
    override func may(_ p: CGPoint) -> Bool { (who.view as? HostView).map { !$0.host.drags(10) && $0.host.said(["interactiveDismissDisabled"])["interactiveDismissDisabled"]?[0] as? Bool != true } != false }
}
