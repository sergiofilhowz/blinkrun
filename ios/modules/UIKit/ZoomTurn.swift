import CoreGraphics
@_spi(Modules) import QuartzCore

// A screen that grows out of a view, and goes back into it; and the other ways that it can say it wants to come. How it looks on its way isn't measured.

extension UIViewController {
    /// How a screen comes that is pushed or presented, in its own words
    @MainActor @preconcurrency public class Transition: NSObject {
        enum Way { case plain(UIModalTransitionStyle), zoom(ZoomOptions?, (ZoomSourceViewProviderContext) -> UIView?) }
        let way: Way
        init(_ w: Way) { way = w; super.init() }
        public class var coverVertical: Transition { Transition(.plain(.coverVertical)) }
        public class var flipHorizontal: Transition { Transition(.plain(.flipHorizontal)) }
        public class var crossDissolve: Transition { Transition(.plain(.crossDissolve)) }
        public class var partialCurl: Transition { Transition(.plain(.partialCurl)) }
        /// `sourceViewProvider` is asked again for the way back: by then it may be another view.
        public class func zoom(options: ZoomOptions? = nil, sourceViewProvider: @escaping (ZoomSourceViewProviderContext) -> UIView?) -> Transition { Transition(.zoom(options, sourceViewProvider)) }

        @MainActor @preconcurrency public final class ZoomOptions: NSObject {
            public override init() { super.init() }
            /// Which part of the large screen is where the source is
            public var alignmentRectProvider: ((ZoomAlignmentRectContext) -> CGRect?)?
            /// Whether a finger may begin to lead it back
            public var interactiveDismissShouldBegin: ((ZoomInteractionContext) -> Bool)?
            public var dimmingColor: UIColor?, dimmingVisualEffect: UIVisualEffect?
        }
        @MainActor @preconcurrency public final class ZoomSourceViewProviderContext: NSObject {
            public let sourceViewController: UIViewController, zoomedViewController: UIViewController
            init(_ a: UIViewController, _ b: UIViewController) { (sourceViewController, zoomedViewController) = (a, b); super.init() }
        }
        @MainActor @preconcurrency public final class ZoomAlignmentRectContext: NSObject {
            public let sourceViewController: UIViewController, zoomedViewController: UIViewController, sourceView: UIView
            init(_ a: UIViewController, _ b: UIViewController, _ v: UIView) { (sourceViewController, zoomedViewController, sourceView) = (a, b, v); super.init() }
        }
        @MainActor @preconcurrency public final class ZoomInteractionContext: NSObject {
            public let location: CGPoint, velocity: CGVector, willBegin: Bool
            init(_ p: CGPoint, _ v: CGVector, _ b: Bool) { (location, velocity, willBegin) = (p, v, b); super.init() }
        }
        /// The view that one screen grows out of on another, if it is there to be seen; and the part of the large one that it stands for
        func source(on near: UIViewController, of far: UIViewController) -> (view: UIView, part: CGRect?, options: ZoomOptions?)? {
            guard case .zoom(let options, let ask) = way, let v = ask(ZoomSourceViewProviderContext(near, far)), v.window != nil else { return nil }
            if options?.dimmingVisualEffect != nil { unready("what a screen that grows lays over the one under it") as Void }
            return (v, options?.alignmentRectProvider?(ZoomAlignmentRectContext(near, far, v)), options)
        }
    }
    /// Its own word counts for more than the older one.
    var change: UIModalTransitionStyle {
        if case .plain(let s) = preferredTransition?.way { return s }
        // Who it stays within may say it for all that it shows.
        if let from = presentingViewController, from.definesPresentationContext, from.providesPresentationContextTransitionStyle, modalPresentationStyle == .currentContext || modalPresentationStyle == .overCurrentContext { return from.modalTransitionStyle }
        return modalTransitionStyle
    }
    /// Who makes it grow, if it is to
    func grower(goes: Bool, over near: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { if case .zoom = preferredTransition?.way { return Grower(goes, near) }; return nil }
}
extension PageTurn.Zoom {
    /// Out of a view, as it is now. It isn't seen in its own place meanwhile.
    init(_ s: (view: UIView, part: CGRect?, options: UIViewController.Transition.ZoomOptions?), in v: UIView, scale: CGFloat) {
        let l = DisplayList()
        s.view.layer.writeOwn(into: l, scale: scale)
        self.init(room: s.view.convert(s.view.bounds, to: v), radius: s.view.layer.cornerRadius, source: l)
        part = s.part
        dims = s.options?.dimmingColor.map { Looks.ink($0, v.traitCollection) }
    }
}
/// The same for one that is presented
private final class Grower: NSObject, UIViewControllerAnimatedTransitioning {
    private let goes: Bool, near: UIViewController
    init(_ g: Bool, _ n: UIViewController) { (goes, near) = (g, n) }
    func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { Swing.page.lasts }
    func animateTransition(using c: any UIViewControllerContextTransitioning) {
        guard let who = c.viewController(forKey: goes ? .from : .to), let v = c.view(forKey: goes ? .from : .to) ?? who.viewIfLoaded else { return c.completeTransition(true) }
        let full = goes ? v.frame : c.finalFrame(for: who)
        if !goes { UIView.performWithoutAnimation { v.frame = full; c.containerView.addSubview(v); c.containerView.layoutIfNeeded() } }
        guard let s = who.preferredTransition?.source(on: near, of: who) else {
            // Without anything to grow out of it comes from below.
            let at = v.center, far = CGPoint(x: at.x, y: at.y + c.containerView.bounds.maxY - v.frame.minY)
            UIView.performWithoutAnimation { if !goes { v.center = far } }
            return Swing.sheet.moves({ v.center = self.goes ? far : at }) { c.completeTransition(!c.transitionWasCancelled) }
        }
        let small = s.view.convert(s.view.bounds, to: c.containerView), all = CGRect(origin: .zero, size: full.size), part = s.part ?? CGRect(x: 0, y: 0, width: full.width, height: small.height * full.width / max(small.width, 1)), k = small.width / max(part.width, 1)
        // It is seen through a window as large as the source at first, made larger with all that is in it.
        let hole = UIView(frame: all), mask = v.mask, radius = s.view.layer.cornerRadius, seen = s.view.layer
        hole.backgroundColor = .black
        let away = CGAffineTransform(translationX: small.minX - part.minX * k + full.width * k / 2 - full.midX, y: small.minY - part.minY * k + full.height * k / 2 - full.midY).scaledBy(x: k, y: k)
        func state(small: Bool) { v.transform = small ? away : .identity; hole.frame = small ? part : all; hole.layer.cornerRadius = small ? radius / max(k, 0.001) : 62 }
        UIView.performWithoutAnimation { v.mask = hole; state(small: !goes) }
        if goes { seen.away = true }
        Swing.page.moves({ state(small: self.goes) }) { seen.away = false; v.transform = .identity; v.mask = mask; c.completeTransition(!c.transitionWasCancelled) }
    }
}
