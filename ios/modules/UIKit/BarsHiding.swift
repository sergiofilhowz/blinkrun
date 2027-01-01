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
    @objc private func panned() { if pan.state == .changed || pan.state == .ended, abs(pan.translation(in: nil).y) > 20 { let up = pan.velocity(in: nil).y; if up != 0 { hides(up < 0) } } }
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
