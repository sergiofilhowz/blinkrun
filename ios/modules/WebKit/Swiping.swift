import UIKit

/// From the edges of a web view a finger pulls in the page before, or the one after. Both are pictures until the finger lets go; then the page goes there,
/// and the picture stands in for it until it is drawn.
@MainActor final class PageSwipe: NSObject, UIGestureRecognizerDelegate {
    private unowned let web: WKWebView
    private let back = UIScreenEdgePanGestureRecognizer(), ahead = UIScreenEdgePanGestureRecognizer()
    private let stage = UIView(), near = UIImageView(), far = UIImageView(), shade = UIView()
    private var goesBack = true
    /// It waits for the page that it has gone to.
    private var waits = false, isThere = false
    init(_ w: WKWebView) {
        web = w
        super.init()
        for g in [back, ahead] { g.delegate = self; g.addTarget(self, action: #selector(pulls)); w.addGestureRecognizer(g) }
        shade.backgroundColor = .black
        for v in [far, shade, near] { stage.addSubview(v) }
        stage.clipsToBounds = true
        turns()
    }
    func ends() { for g in [back, ahead] { web.removeGestureRecognizer(g) }; stage.removeFromSuperview() }
    private var isTurned: Bool { web.effectiveUserInterfaceLayoutDirection == .rightToLeft }
    private func turns() { (back.edges, ahead.edges) = isTurned ? (.right, .left) : (.left, .right) }
    private func item(_ g: UIGestureRecognizer) -> WKBackForwardListItem? { g === back ? web.backForwardList.backItem : web.backForwardList.forwardItem }
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { item(g) != nil && !waits }

    /// What is seen of the page now, for when it is the one before
    func picture() -> UIImage? {
        guard web.window != nil, web.bounds.width > 0, web.bounds.height > 0 else { return nil }
        return UIGraphicsImageRenderer(bounds: web.bounds).image { c in web.layer.render(in: c.cgContext) }
    }
    /// The upper one comes from the edge, or goes there; the lower one follows at a third of its way and lies in the dark as long as it is covered.
    private func place(_ part: CGFloat) {
        let w = web.bounds.width, side: CGFloat = isTurned ? -1 : 1, out = goesBack ? part : 1 - part
        near.frame = web.bounds.offsetBy(dx: side * w * out, dy: 0)
        far.frame = web.bounds.offsetBy(dx: -side * w * 0.3 * (1 - out), dy: 0)
        shade.frame = web.bounds
        shade.alpha = 0.1 * (1 - out)
    }
    @objc private func pulls(_ g: UIScreenEdgePanGestureRecognizer) {
        let w = max(1, web.bounds.width), side: CGFloat = (g.edges == .left ? 1 : -1), part = min(1, max(0, g.translation(in: web).x * side / w))
        switch g.state {
        case .began:
            goesBack = g === back
            web.content.fingers.drops()
            let (now, then) = (picture(), item(g)?.picture)
            (near.image, far.image) = goesBack ? (now, then) : (then, now)
            for v in [near, far] { v.backgroundColor = web.underPageBackgroundColor }
            stage.frame = web.bounds
            place(part)
            web.addSubview(stage)
        case .changed: place(part)
        case .ended, .cancelled, .failed:
            let speed = g.velocity(in: web).x * side, goes = g.state == .ended && part + speed / w * 0.2 > 0.5
            waits = goes
            UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut) { self.place(goes ? 1 : 0) } completion: { _ in
                guard goes else { return self.stage.removeFromSuperview() }
                // It stands there no longer than somebody waits for a page that doesn't come.
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.leaves() }
                if self.goesBack { self.web.goBack() } else { self.web.goForward() }
            }
        default: break
        }
    }
    /// The page has come to another place of its history, and is drawn next.
    func came() { isThere = waits }
    func isDrawn() { if isThere { leaves() } }
    func leaves() {
        guard waits else { return }
        (waits, isThere) = (false, false)
        stage.removeFromSuperview()
    }
}
