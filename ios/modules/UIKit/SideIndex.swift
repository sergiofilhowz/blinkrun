@_spi(Modules) import Foundation
import CoreGraphics

// The letters at the side of a long list: a finger on one of them goes to its section, and along them to one after the other.

@_spi(Modules) public final class SideIndex: UIControl {
    /// Measured: letters of 11 points in the middle of what the bars leave, how high the room of each is, and that of a dot of 6 points
    private static let font = UIFont.systemFont(ofSize: 11, weight: .semibold), step: CGFloat = 13.787, dot: CGFloat = 12.176
    /// As wide as the widest of them, and two points at each side
    public let wide: CGFloat
    public let titles: [String]
    private let goes: (String, Int) -> Void
    private var last: Int?
    /// Of its letters, behind them, and behind them while a finger is on it
    var colours: (letters: UIColor?, back: UIColor?, held: UIColor?) = (nil, nil, nil) { didSet { setNeedsDisplay() } }
    private var isHeld = false { didSet { setNeedsDisplay() } }
    public init(_ all: [String], _ goes: @escaping (String, Int) -> Void) {
        (titles, self.goes) = (all, goes)
        wide = max(15, (all.reduce(0) { max($0, $1 == UITableView.indexSearch ? 11 : NSAttributedString(string: $1, attributes: [.font: Self.font]).size().width) } + 4).rounded(.up))
        super.init(frame: .zero)
        isOpaque = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not for this one") }
    /// Where it is in a list that has scrolled so far
    public func stands(in s: UIScrollView) {
        let e = s.adjustedContentInset, b = s.bounds, left = s.effectiveUserInterfaceLayoutDirection == .rightToLeft && !s.layer.isMirrored
        let r = CGRect(x: left ? b.minX + s.safeAreaInsets.left : b.maxX - s.safeAreaInsets.right - wide, y: b.minY + e.top, width: wide, height: max(0, b.height - e.top - e.bottom))
        if frame != r { if frame.size != r.size { setNeedsDisplay() }; frame = r }
        if superview !== s || s.subviews.last !== self { s.addSubview(self) }
    }
    /// Which of them are there: where not all have room, every other is a dot that stands for those between.
    private var seen: [Int?] {
        let n = titles.count, most = Int(bounds.height / Self.step)
        guard n > most, most > 2 else { return Array(0..<n) }
        let shown = (most + 1) / 2
        return (0..<2 * shown - 1).map { $0 % 2 == 1 ? nil : ($0 / 2 * (n - 1) + (shown - 1) / 2) / (shown - 1) }
    }
    /// The middle of the first of them and of the last
    private func ends(_ all: [Int?]) -> (CGFloat, CGFloat) {
        let long = all.dropFirst().reduce(0) { $0 + ($1 == nil ? Self.dot : Self.step) }
        return ((bounds.height - long) / 2, (bounds.height + long) / 2)
    }
    public override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        if let g = isHeld ? colours.held ?? colours.back : colours.back { list.fill(.rect(bounds), .color(Looks.ink(g, traitCollection))) }
        let f = Self.font, c = (colours.letters ?? tintColor).resolvedColor(with: traitCollection), all = seen
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        var mid = CGPoint(x: bounds.midX, y: ends(all).0)
        for (k, i) in all.enumerated() {
            if k > 0 { mid.y += (Self.step + Self.dot) / 2 + (i != nil && all[k - 1] != nil ? (Self.step - Self.dot) / 2 : 0) }
            guard let i else { list.fill(.ellipse(CGRect(x: snap(mid.x - 3), y: snap(mid.y - 3), width: 6, height: 6)), .color(c.cgColor)); continue }
            if titles[i] == UITableView.indexSearch {
                if let p = UIImage(systemName: "magnifyingglass", withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)) { p.write(into: list, in: CGRect(x: mid.x - p.size.width / 2, y: mid.y - p.size.height / 2, width: p.size.width, height: p.size.height), tint: c.cgColor) }
                continue
            }
            let s = NSAttributedString(string: titles[i], attributes: [.font: f]), t = s.lines(width: 1000, atMost: 1, font: f)
            s.write(t, at: CGPoint(x: snap(mid.x - t.size.width / 2), y: snap(mid.y - t.size.height / 2)), font: f, color: c.cgColor, into: list)
        }
    }
    private func to(_ t: UITouch) {
        guard !titles.isEmpty else { return }
        let (a, b) = ends(seen), k = b > a ? (t.location(in: self).y - a) / (b - a) : 0, i = max(0, min(titles.count - 1, Int((k * CGFloat(titles.count - 1)).rounded())))
        if i != last { last = i; goes(titles[i], i) }
    }
    /// A finger on it is its own, and scrolls nothing.
    public override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { false }
    public override func beginTracking(_ t: UITouch, with event: UIEvent?) -> Bool { isHeld = true; to(t); return true }
    public override func continueTracking(_ t: UITouch, with event: UIEvent?) -> Bool { to(t); return true }
    public override func endTracking(_ t: UITouch?, with event: UIEvent?) { (isHeld, last) = (false, nil) }
    public override func cancelTracking(with event: UIEvent?) { (isHeld, last) = (false, nil) }
    public override var part: AskedPart? { AskedPart(.other, []) }
    public override var accessibilityLabel: String? { get { super.accessibilityLabel ?? String(system: "Section index") } set { super.accessibilityLabel = newValue } }
}
