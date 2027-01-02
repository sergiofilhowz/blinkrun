@_spi(Modules) import Foundation
import CoreGraphics

// The letters at the side of a long list: a finger on one of them goes to its section, and along them to one after the other.

@_spi(Modules) public final class SideIndex: UIControl {
    /// Measured: letters of 11 points, each in a room of this height, in the middle of what the bars leave; and how wide all of it is
    private static let step: CGFloat = 13.75, wide: CGFloat = 15
    public let titles: [String]
    private let goes: (String, Int) -> Void
    private var last: Int?
    /// Of its letters, behind them, and behind them while a finger is on it
    var colours: (letters: UIColor?, back: UIColor?, held: UIColor?) = (nil, nil, nil) { didSet { setNeedsDisplay() } }
    private var isHeld = false { didSet { setNeedsDisplay() } }
    public init(_ all: [String], _ goes: @escaping (String, Int) -> Void) { (titles, self.goes) = (all, goes); super.init(frame: .zero); isOpaque = false }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not for this one") }
    /// Where it is in a list that has scrolled so far
    public func stands(in s: UIScrollView) {
        let e = s.adjustedContentInset, b = s.bounds, left = s.effectiveUserInterfaceLayoutDirection == .rightToLeft && !s.layer.isMirrored
        let r = CGRect(x: left ? b.minX + s.safeAreaInsets.left : b.maxX - s.safeAreaInsets.right - Self.wide, y: b.minY + e.top, width: Self.wide, height: max(0, b.height - e.top - e.bottom))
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
    private var top: CGFloat { (bounds.height - CGFloat(seen.count) * Self.step) / 2 }
    public override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        if let g = isHeld ? colours.held ?? colours.back : colours.back { list.fill(.rect(bounds), .color(Looks.ink(g, traitCollection))) }
        let f = UIFont.systemFont(ofSize: 11, weight: .semibold), c = (colours.letters ?? tintColor).resolvedColor(with: traitCollection), top = top
        for (k, i) in seen.enumerated() {
            let mid = CGPoint(x: bounds.midX, y: top + (CGFloat(k) + 0.5) * Self.step)
            if let i, titles[i] == UITableView.indexSearch {
                if let p = UIImage(systemName: "magnifyingglass", withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)) { p.write(into: list, in: CGRect(x: mid.x - p.size.width / 2, y: mid.y - p.size.height / 2, width: p.size.width, height: p.size.height), tint: c.cgColor) }
                continue
            }
            let s = NSAttributedString(string: i.map { titles[$0] } ?? "\u{2022}", attributes: [.font: f]), t = s.lines(width: 1000, atMost: 1, font: f)
            s.write(t, at: CGPoint(x: mid.x - t.size.width / 2, y: mid.y - t.size.height / 2), font: f, color: c.cgColor, into: list)
        }
    }
    private func to(_ t: UITouch) {
        guard !titles.isEmpty else { return }
        let k = (t.location(in: self).y - top) / (CGFloat(seen.count) * Self.step), i = max(0, min(titles.count - 1, Int((k * CGFloat(titles.count)).rounded(.down))))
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
