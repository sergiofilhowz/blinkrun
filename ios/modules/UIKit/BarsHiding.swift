@_spi(Modules) import QuartzCore

// The bars of a stack go and come: by the app's word, and by themselves as somebody swipes, taps or writes. And where the view of a screen lies under them.

extension UIViewController {
    /// Whose word counts for where its view goes: that of the screen that a stack shows.
    private var said: UIViewController { (self as? UINavigationController)?.topViewController?.said ?? self }
    /// Whether its view goes on under a bar at that edge. A bar that nobody sees through ends it, unless the screen says otherwise.
    func goesUnder(_ e: UIRectEdge, clear: Bool) -> Bool { let c = said; return c.edgesForExtendedLayout.contains(e) && (clear || c.extendedLayoutIncludesOpaqueBars) }
    func edgesChanged() { for c in sequence(first: self as UIViewController, next: \.parent) { c.viewIfLoaded?.setNeedsLayout() } }
}

/// The fingers that take the bars of a stack away and bring them back, and what else does.
final class BarHands: NSObject, UIGestureRecognizerDelegate {
    private unowned let own: UINavigationController
    let pan = UIPanGestureRecognizer(), tap = UITapGestureRecognizer()
    var swipes = false { didSet { if swipes != oldValue { puts(pan, swipes) } } }
    /// The finger for it stays when nobody asks for it any more, and does nothing: measured.
    var taps = false { didSet { if taps { puts(tap, true) } } }
    var low = false { didSet { if low != oldValue { if low { puts(tap, true) }; turned() } } }
    var keys = false
    private var heard: (any NSObjectProtocol)?
    init(_ n: UINavigationController) {
        own = n
        super.init()
        for g in [pan, tap] as [UIGestureRecognizer] { g.delegate = self; g.cancelsTouchesInView = false }
        pan.addTarget(self, action: #selector(panned))
        tap.addTarget(self, action: #selector(tapped))
        heard = NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { if let self, self.keys, self.own.viewIfLoaded?.window != nil { self.hides(true) } } }
    }
    deinit { if let heard { NotificationCenter.default.removeObserver(heard) } }
    private func puts(_ g: UIGestureRecognizer, _ on: Bool) { if on { own.view.addGestureRecognizer(g) } else { g.view?.removeGestureRecognizer(g) } }
    func hides(_ h: Bool) {
        guard h != own.isNavigationBarHidden else { return }
        // The one at the bottom stays: measured.
        UIScrollView.isByHand = true
        defer { UIScrollView.isByHand = false }
        own.setNavigationBarHidden(h, animated: true)
        own.view.layoutIfNeeded()
    }
    /// A phone that lies has little room.
    func turned() { if low, let v = own.viewIfLoaded { let l = v.traitCollection.verticalSizeClass == .compact; if l != own.isNavigationBarHidden { own.isNavigationBarHidden = l } } }
    /// What the finger that is down has done: where it was when the bar began to go, whether that goes with it, and where the page was.
    private var took: (from: CGFloat, slow: Bool, page: CGFloat?)?
    private var page: UIScrollView? { own.navigationBar.page }
    /// Up it goes as soon as the finger has moved: with it if that is slow, and by itself if it isn't (by 236 points a second, and not by
    /// 220). Let go slowly it comes back from less than half of its way, and the page is where it was. Down it comes only by a quick swipe,
    /// when the finger lifts (by 384 points a second, and not by 308). All measured.
    @objc private func panned() {
        let y = pan.translation(in: nil).y, v = pan.velocity(in: nil).y
        switch pan.state {
        case .began: took = nil
        case .changed:
            if let t = took { if t.slow { own.lifts(by: y - t.from) }; return }
            guard y < -10, !own.isNavigationBarHidden else { return }
            took = (y, abs(v) < 228, page?.contentOffset.y)
            if took!.slow { own.lifts(by: 0) } else { hides(true) }
            // What was at the top goes on from under the bar.
            own.view.layoutIfNeeded()
            if let p = page { p.contentOffset.y = max(p.contentOffset.y, -p.adjustedContentInset.top); if p.going == .held { p.rehold() } }
        case .ended, .cancelled:
            let t = took
            took = nil
            if v > 350 {
                hides(false)
                guard let p = page else { return }
                DispatchQueue.main.async { let top = -p.adjustedContentInset.top; if p.contentOffset.y < top { p.setContentOffset(CGPoint(x: p.contentOffset.x, y: top), animated: false) } }
            } else if let t, t.slow {
                let back = v > -350 && t.from - y < 31
                UIScrollView.isByHand = true
                defer { UIScrollView.isByHand = false }
                own.drops(back: back)
                own.view.layoutIfNeeded()
                if back, let was = t.page, let p = page, was < p.contentOffset.y, p.contentOffset.y < 0 { Frame.after(0.1) { if p.going != .held { p.setContentOffset(CGPoint(x: p.contentOffset.x, y: was), animated: false) } } }
            }
        default: break
        }
    }
    @objc private func tapped() { if tap.state == .ended, taps || low && own.view.traitCollection.verticalSizeClass == .compact { hides(!own.isNavigationBarHidden) } }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }
    /// A button is pressed, and so is a bar.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive t: UITouch) -> Bool {
        guard g === tap, let v = t.view else { return true }
        return !sequence(first: v, next: \.superview).contains { $0 is UIControl || $0 is UINavigationBar || $0 is UIToolbar }
    }
}
extension UINavigationController {
    public class var hideShowBarDuration: CGFloat { 0.2 }
    public var hidesBarsOnSwipe: Bool { get { hands?.swipes ?? false } set { needHands().swipes = newValue } }
    public var hidesBarsOnTap: Bool { get { hands?.taps ?? false } set { needHands().taps = newValue } }
    public var hidesBarsWhenKeyboardAppears: Bool { get { hands?.keys ?? false } set { needHands().keys = newValue } }
    public var hidesBarsWhenVerticallyCompact: Bool { get { hands?.low ?? false } set { needHands().low = newValue } }
    public var barHideOnSwipeGestureRecognizer: UIPanGestureRecognizer { needHands().pan }
    public var barHideOnTapGestureRecognizer: UITapGestureRecognizer { needHands().tap }
    private func needHands() -> BarHands { let h = hands ?? BarHands(self); hands = h; return h }
}
