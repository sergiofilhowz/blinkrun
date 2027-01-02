import CoreGraphics
@_spi(Modules) import QuartzCore

// What goes on beyond its edges as in a mirror, and less and less sharp: behind bars, under what lies at the sides.

extension DisplayList {
    /// Fills `all` around `r` with what `own` draws there, turned over at each edge. How much it is blurred grows with how far away that is as a part of how
    /// large it is the way it goes on, up to what goes by both ways. Fitted to Apple's, where the two are never more than 3 of 255 apart.
    @_spi(Modules) public func echoes(_ r: CGRect, over all: CGRect, _ own: @escaping () -> Void) {
        guard r.width > 1, r.height > 1 else { return }
        let most = min(11, 7000 / (r.width + r.height)), steps = max(2, Int((most / 0.9).rounded(.up)))
        func turned(_ n: Int, _ from: CGFloat, _ wide: CGFloat) -> (CGFloat, CGFloat) { n.isMultiple(of: 2) ? (1, CGFloat(n) * wide) : (-1, 2 * from + CGFloat(n + 1) * wide) }
        /// It and its mirror pictures, as many as `part` has room for
        func draw(_ part: CGRect) {
            func span(_ a: CGFloat, _ b: CGFloat, _ from: CGFloat, _ wide: CGFloat) -> ClosedRange<Int> { let x = Int(((a - from) / wide).rounded(.down)), y = Int(((b - from) / wide).rounded(.up)) - 1; return x...max(x, y) }
            for j in span(part.minY, part.maxY, r.minY, r.height) { for i in span(part.minX, part.maxX, r.minX, r.width) {
                let (a, x) = turned(i, r.minX, r.width), (d, y) = turned(j, r.minY, r.height)
                save(); transform(CGAffineTransform(a: a, b: 0, c: 0, d: d, tx: x, ty: y)); clip(.rect(r)); own(); restore()
            } }
        }
        let wide = [(all.minX, r.minX), (r.minX, r.maxX), (r.maxX, all.maxX)], high = [(all.minY, r.minY), (r.minY, r.maxY), (r.maxY, all.maxY)]
        for (i, x) in wide.enumerated() { for (j, y) in high.enumerated() where (i, j) != (1, 1) && x.1 > x.0 && y.1 > y.0 {
            let box = CGRect(x: x.0, y: y.0, width: x.1 - x.0, height: y.1 - y.0)
            for n in 0..<steps {
                // From where it is that much blurred to where it is so more than that
                let s = (CGFloat(n) + 0.5) * most / CGFloat(steps)
                func ring(_ n: Int) -> CGRect { let k = CGFloat(n) * most / CGFloat(steps) / 100; return r.insetBy(dx: -k * r.width, dy: -k * r.height) }
                let inner = ring(n), outer = n == steps - 1 ? all : ring(n + 1), part = box.intersection(outer)
                guard !part.isEmpty, !inner.contains(part) else { continue }
                let p = CGMutablePath(); p.addRect(part); p.addRect(inner.intersection(part))
                let seen = i == 1 ? CGRect(x: part.minX, y: j == 0 ? part.minY : max(part.minY, inner.maxY), width: part.width, height: j == 0 ? min(part.maxY, inner.minY) - part.minY : part.maxY - max(part.minY, inner.maxY))
                    : j == 1 ? CGRect(x: i == 0 ? part.minX : max(part.minX, inner.maxX), y: part.minY, width: i == 0 ? min(part.maxX, inner.minX) - part.minX : part.maxX - max(part.minX, inner.maxX), height: part.height) : part
                let room = seen.insetBy(dx: -3 * s, dy: -3 * s)
                save()
                clip(.path(p), .evenOdd, smooth: false)
                if s > 0.3 { layer(bounds: room, filters: [.firmBlur(s)]) }
                draw(s > 0.3 ? room : seen)
                if s > 0.3 { restore() }
                restore()
            }
        } }
    }
}

/// Shows one view where the screen is safe, and its mirror pictures around that as far as it goes itself.
@MainActor @preconcurrency open class UIBackgroundExtensionView: UIView {
    private final class Echo: UIView {
        weak var of: UIView?
        override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
            super.paint(layer, into: list, scale: scale)
            guard let of, !of.isHidden else { return }
            let one = DisplayList()
            of.layer.write(into: one, scale: scale)
            list.echoes(of.frame, over: bounds) { list.append(one) }
        }
    }
    private let echo = Echo()
    public override init(frame: CGRect) { super.init(frame: frame); begins() }
    public required init?(coder: NSCoder) { super.init(coder: coder); begins() }
    private func begins() { echo.isUserInteractionEnabled = false; addSubview(echo) }
    open var contentView: UIView? { didSet {
        guard contentView !== oldValue else { return }
        oldValue?.removeFromSuperview()
        echo.of = contentView
        if let contentView { insertSubview(contentView, at: 0) }
        setNeedsLayout()
    } }
    /// False where the app says itself where it is
    open var automaticallyPlacesContentView = true { didSet { setNeedsLayout() } }
    open override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); setNeedsLayout() }
    open override func layoutSubviews() {
        super.layoutSubviews()
        echo.frame = bounds
        if automaticallyPlacesContentView { contentView?.frame = bounds.inset(by: safeAreaInsets) }
    }
}
