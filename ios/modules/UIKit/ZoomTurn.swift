import CoreGraphics
@_spi(Modules) import QuartzCore

// A screen that grows out of a view, and goes back into it, by itself or with a finger; and the other ways that it can say it wants to come. Where all is on its way was measured picture by picture on Apple's simulator (iOS 27.2).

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
            return (v, options?.alignmentRectProvider?(ZoomAlignmentRectContext(near, far, v)), options)
        }
    }
    /// Its own word counts for more than the older one.
    var change: UIModalTransitionStyle {
        if case .plain(let s) = preferredTransition?.way { return s }
        // Measured: `providesPresentationContextTransitionStyle` of who it stays within changes nothing.
        return modalTransitionStyle
    }
    /// Who makes it grow, if it is to
    @_spi(Modules) open func grower(goes: Bool, over near: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { zooms ? Seed(self, goes: goes, near) : nil }
    /// Grows out of a view that somebody names now, or comes as it would anyway.
    @_spi(Modules) public final func grows(from v: UIView?) { if let v { preferredTransition = .zoom { [weak v] _ in v } } }
    var zooms: Bool { if case .zoom = preferredTransition?.way { return true }; return false }
    /// Whether a finger may begin to take it back, for one that would or wouldn't
    func mayGoBack(at p: CGPoint, _ v: CGPoint, _ would: Bool) -> Bool {
        guard case .zoom(let o, _) = preferredTransition?.way, let ask = o?.interactiveDismissShouldBegin else { return would }
        return ask(Transition.ZoomInteractionContext(p, CGVector(dx: v.x, dy: v.y), would))
    }
}
extension PageTurn.Zoom {
    /// Out of a view, as it is now. It isn't seen in its own place meanwhile.
    init(_ s: (view: UIView, part: CGRect?, options: UIViewController.Transition.ZoomOptions?), in v: UIView, scale: CGFloat) {
        let l = DisplayList()
        s.view.layer.writeOwn(into: l, scale: scale)
        self.init(room: s.view.convert(s.view.bounds, to: v), radius: s.view.layer.cornerRadius, source: l)
        part = s.part
        dims = s.options?.dimmingColor.map { Looks.ink($0, v.traitCollection) }
        veil = s.options?.dimmingVisualEffect.map { ($0, v.traitCollection) }
    }
}

/// Where all is at one moment of the way.
struct Flight {
    /// How long it takes, until nobody sees any more that it moves
    static let there = 0.6, back = 0.65
    /// So large is the other screen while this one covers it.
    private static let behind: CGFloat = 0.9142
    /// The piece of the large screen that is there, where the places of that screen are, how round it is; and how much there is of what comes in it
    let piece: CGRect, page: CGAffineTransform, round: CGFloat, fresh: CGFloat
    /// How large the other screen is, how much of what lies over that is there, and how much of the shadow
    let near: CGFloat, dim: CGFloat, shade: CGFloat

    /// How much smaller it is once a finger took it so far: at one and a half times the screen it would be gone.
    static func share(_ far: CGFloat, _ g: PagePull.Grip, _ size: CGSize) -> CGFloat { max(0, far) / max(1, 1.5 * (g.side.y == 0 ? size.width : size.height)) }
    /// How much of its way a spring has gone that began at rest so long ago.
    private static func spring(_ speed: Double, _ damping: Double, _ t: Double) -> CGFloat {
        guard t > 0 else { return 0 }
        guard damping < 1 else { return 1 - exp(-speed * t) * (1 + speed * t) }
        let w = speed * (1 - damping * damping).squareRoot()
        return 1 - exp(-damping * speed * t) * (cos(w * t) + damping * speed / w * sin(w * t))
    }
    /// How large it is, how much of the large screen is in it, and where its middle is
    private struct Place {
        var scale: CGFloat, seen: CGRect, mid: CGPoint
        func to(_ b: Place, size: CGFloat, part: CGFloat, way: CGFloat, across: CGFloat? = nil) -> Place { Place(scale: mix(scale, b.scale, size), seen: mix(seen, b.seen, part), mid: CGPoint(x: mix(mid.x, b.mid.x, way), y: mix(mid.y, b.mid.y, across ?? way))) }
    }
    private static func mix(_ a: CGFloat, _ b: CGFloat, _ p: CGFloat) -> CGFloat { a + (b - a) * p }
    private static func mix(_ a: CGRect, _ b: CGRect, _ p: CGFloat) -> CGRect { CGRect(x: mix(a.minX, b.minX, p), y: mix(a.minY, b.minY, p), width: max(1, mix(a.width, b.width, p)), height: max(1, mix(a.height, b.height, p))) }

    @MainActor init(_ t: PageTurn, _ z: PageTurn.Zoom, _ whole: CGRect) {
        let size = whole.size, age = Frame.time - t.swing.from, part = z.part ?? CGRect(x: 0, y: 0, width: size.width, height: z.room.height * size.width / max(z.room.width, 1))
        let small = Place(scale: z.room.width / max(part.width, 1), seen: part, mid: CGPoint(x: z.room.midX, y: z.room.midY)), large = Place(scale: 1, seen: CGRect(origin: .zero, size: size), mid: CGPoint(x: whole.midX, y: whole.midY))
        // What it goes back into is where that is in the smaller screen behind, and the way there begins as much off.
        let off = CGPoint(x: (small.mid.x - large.mid.x) * (Self.behind - 1), y: (small.mid.y - large.mid.y) * (Self.behind - 1))
        var at: Place, on: CGFloat, piece: CGRect?, near: CGFloat, shade: CGFloat
        if let pull = t.pull, let g = pull.grip {
            at = Self.held(pull.way, g, large)
            (on, near, shade) = (0, Self.behind, 1)
            if let left = pull.left {
                let age = Frame.time - left
                if pull.goes == true {
                    at.mid = CGPoint(x: at.mid.x + off.x, y: at.mid.y + off.y)
                    on = Self.spring(15.7, 1, age)
                    at = at.to(small, size: Self.spring(14.35, 0.79, age + 0.0126), part: on, way: Self.spring(13.37, 0.812, age + 0.0126), across: g.side.y == 0 ? Self.spring(15, 0.854, age + 0.0126) : nil)
                    (near, shade) = (Self.mix(Self.behind, 1, on), Self.lift(age))
                } else { let p = Self.spring(25.13, 1, age); at = at.to(large, size: p, part: p, way: p) }
            }
        } else if t.back {
            on = Self.spring(18.86, 0.937, age)
            at = Place(scale: 1, seen: large.seen, mid: CGPoint(x: large.mid.x + off.x, y: large.mid.y + off.y)).to(small, size: on, part: on, way: on)
            // It is as high as the two say, whatever of it is in there.
            let s = CGSize(width: Self.mix(size.width, z.room.width, on), height: Self.mix(size.height, z.room.height, on))
            piece = CGRect(x: at.mid.x - s.width / 2, y: at.mid.y - s.height / 2, width: max(1, s.width), height: max(1, s.height))
            (near, shade) = (Self.mix(Self.behind, 1, on), Self.lift(age))
        } else {
            on = Self.spring(18.93, 1, age)
            at = small.to(large, size: on, part: on, way: on)
            (near, shade) = (Self.mix(1, Self.behind, on), Self.spring(60.9, 1, age))
        }
        let k = max(at.scale, 0.001), r = piece ?? CGRect(x: at.mid.x - at.seen.width * k / 2, y: at.mid.y - at.seen.height * k / 2, width: at.seen.width * k, height: at.seen.height * k)
        (self.piece, self.near, self.shade) = (r, near, shade)
        // It is as dark there as that is smaller.
        dim = max(0, min(1, (1 - near) / (1 - Self.behind))) * shade
        page = CGAffineTransform(translationX: r.minX - at.seen.minX * k, y: r.minY - at.seen.minY * k).scaledBy(x: k, y: k)
        fresh = max(0, min(1, on / 0.65))
        round = t.pull != nil && on == 0 ? 62 * k : Self.mix(t.back ? 62 * k : z.radius, t.back ? z.radius : 62, max(0, min(1, on)))
    }
    /// It is still dark behind it for the most of its way back.
    private static func lift(_ age: Double) -> CGFloat { 1 - spring(60.9, 1, age - 0.215) }
    /// It gets smaller about where the finger took it, and goes along with that. What would be under the lower end of the screen isn't there, and it stands higher by half of that.
    private static func held(_ d: CGPoint, _ g: PagePull.Grip, _ large: Place) -> Place {
        let size = large.seen.size, k = 1 - share(g.along(d), g, size), end = large.mid.y + size.height / 2
        let mid = CGPoint(x: large.mid.x * k + g.at.x * (1 - k) + d.x, y: large.mid.y * k + g.at.y * (1 - k) + d.y), cut = max(0, min(size.height - 1, (mid.y + size.height * k / 2 - end) / k))
        return Place(scale: k, seen: CGRect(x: 0, y: 0, width: size.width, height: size.height - cut), mid: CGPoint(x: mid.x, y: mid.y - cut / 2))
    }
}
extension PageTurn {
    func grows(into list: DisplayList, _ whole: CGRect, ground: CGColor, _ z: Zoom, _ page: () -> Void) {
        let f = Flight(self, z, whole), edge = Outline.rounded(f.piece, f.round)
        if isMoving { Frame.moves = true }
        list.fill(.rect(whole), .color(ground))
        list.save()
        list.transform(CGAffineTransform(translationX: whole.midX * (1 - f.near), y: whole.midY * (1 - f.near)).scaledBy(x: f.near, y: f.near))
        if back { page() } else { list.append(self.page) }
        list.restore()
        if let (e, t) = z.veil { list.layer(opacity: f.dim); e.draw(into: list, .rect(whole), t); list.restore() }
        if z.veil == nil || z.dims != nil { list.fill(.rect(whole), .color(z.dims.map { $0.copy(alpha: $0.alpha * f.dim)! } ?? CGColor(gray: 0, alpha: 0.15 * f.dim))) }
        list.shadow(edge, CGSize(width: 0, height: 10 * f.page.a), sigma: 40 * f.page.a, CGColor(gray: 0, alpha: 0.4 * f.shade))
        /// What it grows out of is as wide as that part of the large screen which stands for it.
        func source() {
            let at = (z.part ?? CGRect(x: 0, y: 0, width: whole.width, height: whole.height)).applying(f.page), s = at.width / max(z.room.width, 1)
            list.save()
            list.transform(CGAffineTransform(translationX: at.minX, y: at.minY).scaledBy(x: s, y: s))
            list.append(z.source)
            list.restore()
        }
        func large() {
            list.fill(.rect(f.piece), .color(ground))
            list.save()
            list.transform(CGAffineTransform(translationX: -whole.minX, y: -whole.minY).concatenating(f.page))
            if back { list.append(self.page) } else { page() }
            list.restore()
        }
        list.save()
        list.clip(edge)
        for (one, share) in back ? [(large, 1), (source, f.fresh)] : [(source, f.fresh < 1 ? 1 : 0), (large, f.fresh)] as [(() -> Void, CGFloat)] where share > 0 {
            if share < 1 { list.layer(opacity: share) }
            one()
            if share < 1 { list.restore() }
        }
        list.restore()
    }
}

/// Who makes one grow that is presented, and go back. What it grows out of is the view that it names itself, unless somebody else knows better.
@_spi(Modules) @MainActor open class Grower: NSObject, UIViewControllerAnimatedTransitioning, UIViewControllerInteractiveTransitioning {
    public let who: UIViewController, goes: Bool
    private let pull: PagePull?
    public init(_ w: UIViewController, goes: Bool) { (who, self.goes, pull) = (w, goes, w.zoomHand?.pull) }
    /// What it grows out of, by the places of `v`
    open func seed(in v: UIView) -> PageTurn.Zoom? { nil }
    /// That isn't seen in its own place while it is on its way; and the same only while `f` draws the screen that it is in.
    open func takes(_ on: Bool) {}
    open func without(_ f: () -> Void) { f() }
    /// Whether a finger may take it back
    open func may(_ p: CGPoint) -> Bool { true }

    var hand: (any UIViewControllerInteractiveTransitioning)? { pull == nil ? nil : self }
    public func startInteractiveTransition(_ c: any UIViewControllerContextTransitioning) { animateTransition(using: c) }
    public func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { goes ? Flight.back : Flight.there }
    public func animateTransition(using c: any UIViewControllerContextTransitioning) {
        let room = c.containerView
        guard let v = c.view(forKey: goes ? .from : .to) ?? who.viewIfLoaded else { return c.completeTransition(true) }
        let full = goes ? v.frame : c.finalFrame(for: who)
        UIView.performWithoutAnimation {
            if !goes { v.frame = full; room.addSubview(v) } else if let n = c.view(forKey: .to), n.window == nil { n.frame = c.viewController(forKey: .to).map(c.finalFrame) ?? room.bounds; room.insertSubview(n, at: 0) }
            room.layoutIfNeeded()
        }
        // A finger has it all the same if there is nothing any more that it goes back into: then that is the middle of the screen.
        guard let s = seed(in: room) ?? (pull == nil ? nil : PageTurn.Zoom(room: full.insetBy(dx: full.width * 0.35, dy: full.height * 0.35), radius: 0, source: DisplayList())) else {
            // Without anything to grow out of it comes from below.
            let at = v.center, far = CGPoint(x: at.x, y: at.y + room.bounds.maxY - v.frame.minY)
            UIView.performWithoutAnimation { if !goes { v.center = far } }
            return Swing.sheet.moves({ v.center = self.goes ? far : at }) { c.completeTransition(!c.transitionWasCancelled) }
        }
        guard !(room is Stage), let near = c.viewController(forKey: goes ? .to : .from)?.viewIfLoaded else { return sheet(c, v, s, full) }
        takes(true)
        let flight = ZoomStage(frame: room.bounds), scale = v.traitCollection.displayScale
        flight.draws(goes ? v : near, goes ? near : v, back: goes, s, pull, scale) { [self] f in if goes { without(f) } else { f() } }
        without { flight.keeps() }
        for l in [v.layer, near.layer] { l.away = true }
        room.addSubview(flight)
        let over: (Bool) -> Void = { [self] done in
            for l in [v.layer, near.layer] { l.away = false }
            flight.removeFromSuperview()
            takes(false)
            if let hand = who.zoomHand { (hand.moves, hand.over) = (nil, nil) }
            if !goes, who.zoomHand == nil { who.zoomHand = ZoomHand(who, self) }
            c.completeTransition(done && !c.transitionWasCancelled)
        }
        guard let pull, let hand = who.zoomHand else { return Frame.after(goes ? Flight.back : Flight.there) { over(true) } }
        (hand.moves, hand.over) = ({ [weak flight] in flight?.setNeedsDisplay() }, over)
        pull.hears = { [weak pull] _ in if pull?.goes == true { c.finishInteractiveTransition() } else { c.cancelInteractiveTransition() } }
    }
    /// A sheet is seen through a window as large as the source at first, made larger with all that is in it.
    private func sheet(_ c: any UIViewControllerContextTransitioning, _ v: UIView, _ s: PageTurn.Zoom, _ full: CGRect) {
        let small = s.room, all = CGRect(origin: .zero, size: full.size), part = s.part ?? CGRect(x: 0, y: 0, width: full.width, height: small.height * full.width / max(small.width, 1)), k = small.width / max(part.width, 1)
        let hole = UIView(frame: all), mask = v.mask, radius = s.radius
        hole.backgroundColor = .black
        let away = CGAffineTransform(translationX: small.minX - part.minX * k + full.width * k / 2 - full.midX, y: small.minY - part.minY * k + full.height * k / 2 - full.midY).scaledBy(x: k, y: k)
        func state(small: Bool) { v.transform = small ? away : .identity; hole.frame = small ? part : all; hole.layer.cornerRadius = small ? radius / max(k, 0.001) : 62 }
        UIView.performWithoutAnimation { v.mask = hole; state(small: !goes) }
        if goes { takes(true) }
        Swing.page.moves({ state(small: self.goes) }) { [self] in takes(false); v.transform = .identity; v.mask = mask; c.completeTransition(!c.transitionWasCancelled) }
    }
}
/// What is seen in place of the two screens meanwhile
private final class ZoomStage: UIView {
    private var turn: PageTurn?, keep: () -> Void = {}, live: (DisplayList, CGFloat) -> Void = { _, _ in }
    /// `was` is drawn once, and `now` as it is then. `around`: what has to be so while the smaller one is drawn.
    func draws(_ was: UIView, _ now: UIView, back: Bool, _ z: PageTurn.Zoom, _ pull: PagePull?, _ scale: CGFloat, _ around: @escaping (() -> Void) -> Void) {
        keep = { [unowned self] in
            let list = DisplayList()
            was.seen { was.layer.writeOwn(into: list, scale: scale) }
            turn = PageTurn(page: list, buttons: [], back: back, pull: pull)
            turn!.zoom = z
        }
        live = { list, scale in around { now.layer.writeOwn(into: list, scale: scale) } }
    }
    func keeps() { keep(); keep = {}; isOpaque = false }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { turn?.look(into: list, bounds, ground: Looks.ink(.systemBackground, traitCollection), scale: scale, turned: false, buttons: []) { live(list, scale) } }
}
/// The finger that takes a cover back into what it grew out of
final class ZoomHand {
    private(set) var pull: PagePull?
    fileprivate var moves: (() -> Void)?, over: ((Bool) -> Void)?
    private var finger: PageFinger?
    @MainActor fileprivate init(_ who: UIViewController, _ by: Grower) {
        let f = PageFinger(on: who.view, may: { [weak who] p in who.map { !$0.isModalInPresentation && $0.presentedViewController == nil && by.may(p) } == true }, zooms: { true }) { [weak self, weak who] grip in
            guard let self, let who, let from = who.presentingViewController, pull == nil else { return nil }
            let p = PagePull(width: who.view.bounds.width, grip: grip) { [weak self] in self?.moves?() } over: { [weak self] in let f = self?.over; self?.pull = nil; f?($0) }
            pull = p
            from.dismiss(animated: true)
            return p
        }
        f.asks = { [weak who] p, v, would in who?.mayGoBack(at: p, v, would) ?? would }
        finger = f
    }
}
/// What UIKit knows of it: the view that the screen names itself.
private final class Seed: Grower {
    private let near: UIViewController
    private var seen: CALayer?
    init(_ w: UIViewController, goes: Bool, _ n: UIViewController) { near = n; super.init(w, goes: goes) }
    override func seed(in v: UIView) -> PageTurn.Zoom? { who.preferredTransition?.source(on: near, of: who).map { seen = $0.view.layer; return PageTurn.Zoom($0, in: v, scale: v.traitCollection.displayScale) } }
    override func takes(_ on: Bool) { seen?.away = on }
}
