import CoreGraphics
import QuartzCore

// Two fingers on what scrolls make it larger and smaller: what is between them stays between them.

/// What a scroll view knows while it is made larger.
@MainActor final class Zoom {
    var scale: CGFloat = 1
    /// What of the view is between the fingers, from its corner, as large as it is at 1.
    var point = CGPoint.zero
    /// Where that was last, from the corner of what is seen.
    var last = CGPoint.zero
    /// Whether fingers have it, whether it does what they say, and how many steps it let pass before that.
    var held = false, goes = false, waited = 0, ready = false
    /// It goes back to where it may be.
    var back = false
}

extension UIScrollView {
    open var zoomScale: CGFloat { get { zoom?.scale ?? 1 } set { setZoomScale(newValue, animated: false) } }
    open var isZooming: Bool { zoom?.held ?? false }
    open var isZoomBouncing: Bool { zoom?.back ?? false }
    /// Whether two fingers zoom it at all.
    var zooms: Bool { minimumZoomScale < maximumZoomScale && isScrollEnabled }
    private var middle: CGPoint { CGPoint(x: bounds.width / 2, y: bounds.height / 2) }
    private func known() -> Zoom { if let zoom { return zoom }; let z = Zoom(); zoom = z; return z }
    private func allowed(_ k: CGFloat) -> CGFloat { max(minimumZoomScale, min(k, maximumZoomScale)) }

    // MARK: By a word

    /// What is in the middle stays there.
    open func setZoomScale(_ k: CGFloat, animated: Bool) {
        let to = allowed(k)
        guard let o = delegate?.viewForZooming(in: self)?.frame.origin else { return known().scale = to }
        let by = to / zoomScale, c = CGPoint(x: middle.x - o.x, y: middle.y - o.y)
        rescale(to, CGPoint(x: (contentOffset.x + c.x) * by - c.x, y: (contentOffset.y + c.y) * by - c.y), animated ? 0.3 : 0)
    }
    /// What is in `r` comes to the middle, as large as it can be.
    open func zoom(to r: CGRect, animated: Bool) {
        let to = allowed(min(bounds.width / r.width, bounds.height / r.height))
        let o = delegate?.viewForZooming(in: self)?.frame.origin ?? .zero
        rescale(to, CGPoint(x: r.midX * to + o.x - middle.x, y: r.midY * to + o.y - middle.y), animated ? 0.3 : 0)
    }
    private func rescale(_ to: CGFloat, _ p: CGPoint, _ seconds: Double) {
        guard let v = delegate?.viewForZooming(in: self), to != zoomScale else { return }
        guard seconds > 0, window != nil, UIView.areAnimationsEnabled else { return settle(to, p, v) }
        delegate?.scrollViewWillBeginZooming(self, with: v)
        UIView.animate(withDuration: seconds, delay: 0, options: .curveEaseInOut, animations: { self.settle(to, p, v) }) { _ in self.delegate?.scrollViewDidEndZooming(self, with: v, atScale: self.zoomScale) }
    }
    /// So large, and as near to `p` as it may be.
    private func settle(_ to: CGFloat, _ p: CGPoint, _ v: UIView) {
        stops()
        resize(to, v)
        func put(_ p: CGPoint) { if p != contentOffset { contentOffset = p } }
        func inside(_ p: CGPoint) -> CGPoint { let e = ends; return CGPoint(x: max(e.x.lowerBound, min(p.x, e.x.upperBound)), y: max(e.y.lowerBound, min(p.y, e.y.upperBound))) }
        put(inside(contentOffset))
        put(within(p, gives: goes))
        put(inside(snap(contentOffset)))
        delegate?.scrollViewDidZoom(self)
    }
    /// The view's corner stays where it is, and the content is as large as the view.
    private func resize(_ to: CGFloat, _ v: UIView) {
        let at = v.frame.origin
        known().scale = to
        v.transform = CGAffineTransform(scaleX: to, y: to)
        v.frame.origin = at
        contentSize = v.frame.size
    }

    // MARK: By fingers

    private func between(_ g: UIPinchGestureRecognizer) -> CGPoint { let p = g.between(self); return CGPoint(x: p.x - bounds.minX, y: p.y - bounds.minY) }
    /// Past its largest it grows less and less, and never to twice of that; and the other way at its smallest.
    private func given(_ k: CGFloat) -> CGFloat {
        guard bouncesZoom else { return allowed(k) }
        if k > maximumZoomScale { return maximumZoomScale * (2 - maximumZoomScale / k) }
        if k < minimumZoomScale { return minimumZoomScale / (2 - k / minimumZoomScale) }
        return k
    }
    func pinched(_ g: UIPinchGestureRecognizer, _ step: UIGestureRecognizer.State) {
        switch step {
        case .began:
            guard let v = delegate?.viewForZooming(in: self) else { return }
            let z = known(), c = between(g), o = v.frame.origin
            (z.held, z.goes, z.waited, z.ready, z.back) = (true, false, 0, g.isFar, false)
            z.last = c
            z.point = CGPoint(x: (contentOffset.x + c.x - o.x) / z.scale, y: (contentOffset.y + c.y - o.y) / z.scale)
            g.scale = z.scale
            stops()
            delegate?.scrollViewWillBeginZooming(self, with: v)
        case .changed:
            guard let z = zoom, z.held, let v = delegate?.viewForZooming(in: self) else { return }
            if g.numberOfTouches < 2 { return freed() }
            if !z.goes {
                guard z.ready else { z.waited += 1; z.ready = g.isFar; return }
                z.goes = true
                // It begins with where the fingers are now.
                if z.waited > 0 { g.scale = z.scale }
            }
            let k = given(g.scale), c = between(g), o = v.frame.origin
            z.last = c
            resize(k, v)
            contentOffset = within(CGPoint(x: z.point.x * k + o.x - c.x, y: z.point.y * k + o.y - c.y), gives: (true, true), snaps: false)
            delegate?.scrollViewDidZoom(self)
        default: freed()
        }
    }
    /// The fingers are gone, or one of them.
    private func freed() {
        guard let z = zoom, z.held, let v = delegate?.viewForZooming(in: self) else { return }
        let to = allowed(z.scale), scale = z.scale
        if to == scale { let p = snap(contentOffset); if p != contentOffset { contentOffset = p } }
        z.held = false
        func ends() { delegate?.scrollViewDidEndZooming(self, with: v, atScale: zoomScale) }
        if to != scale {
            // As far as it is past its end, it takes longer to come back.
            let c = z.last, o = v.frame.origin
            z.back = true
            let back = CGPoint(x: z.point.x * to + o.x - c.x, y: z.point.y * to + o.y - c.y), long = 0.119 + 0.291 * abs(log(scale / to))
            UIView.animate(withDuration: long, delay: 0, options: [.curveEaseInOut, .allowUserInteraction], animations: { self.settle(to, back, v) }) { _ in z.back = false; ends() }
        } else {
            ends()
            let e = self.ends, p = CGPoint(x: max(e.x.lowerBound, min(contentOffset.x, e.x.upperBound)), y: max(e.y.lowerBound, min(contentOffset.y, e.y.upperBound)))
            if p != contentOffset { UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseInOut, .allowUserInteraction], animations: { self.contentOffset = p }, completion: nil) }
        }
        rehold()
    }
}
