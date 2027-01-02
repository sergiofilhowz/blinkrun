@_spi(Modules) import QuartzCore
import CoreGraphics
@_spi(Modules) import Foundation

/// The words that a finger chooses in a text that is no view itself, as SwiftUI's aren't. It lies over the text from when the first is chosen until nothing is any more.
@_spi(Modules) public final class ChosenWords: UIView, Choice {
    private var text: NSAttributedString, lines: TextLines
    /// Nothing is chosen any more.
    public var goes: (() -> Void)?
    /// Whether a tap there is somebody's, as a button's is, which leaves what is chosen.
    public var stays: (CGPoint) -> Bool = { _ in false }
    private lazy var choosing = Choosing(self)
    /// A tap elsewhere is the end of it.
    private lazy var away: UITapGestureRecognizer = {
        let t = UITapGestureRecognizer(target: nil, action: nil)
        t.cancelsTouchesInView = false
        t.ear = { [weak self, weak t] in
            guard let self, let w = self.window, let p = t?.location(in: w), !self.convert(self.bounds, to: w).contains(p), let hit = w.hitTest(p, with: nil), !(hit is ChoiceEnds || hit is UIControl), !Menus.holds(hit), !self.stays(p) else { return }
            self.leaves()
        }
        return t
    }()
    public override func willMove(toWindow w: UIWindow?) { super.willMove(toWindow: w); window?.removeGestureRecognizer(away) }
    public override func didMoveToWindow() { super.didMoveToWindow(); window?.addGestureRecognizer(away) }
    public init(_ t: NSAttributedString, _ l: TextLines) {
        (text, lines) = (t, l)
        super.init(frame: .zero)
        isOpaque = false
        accessibilityIdentifier = "_UITextSelectionRangeAdjustmentContainerView"
    }
    public required init?(coder: NSCoder) { unready() }
    /// The same text, laid out anew. Another one has nothing chosen.
    public func takes(_ t: NSAttributedString, _ l: TextLines) {
        guard t.string == text.string else { return leaves() }
        (text, lines) = (t, l)
        setNeedsDisplay()
        choosing.shows()
    }
    public func leaves() {
        chosen = NSRange(location: 0, length: 0)
        choosing.close()
        if isFirstResponder { resignFirstResponder() }
        choosing.goes()
        removeFromSuperview()
        goes?()
        goes = nil
    }
    /// The finger that began it, which is the text's and not this one's.
    public func finger(_ s: UIGestureRecognizer.State, at p: CGPoint) { choosing.holds(s, at: p) }
    public func twice(at p: CGPoint) { choosing.takes(wordAt: p) }

    var field: UIView { self }
    var keeper: UIResponder { self }
    var whole: NSString { text.string as NSString }
    var chosen = NSRange(location: 0, length: 0) { didSet { setNeedsDisplay(); choosing.shows(); if chosen.length == 0, oldValue.length > 0 { DispatchQueue.main.async { [weak self] in if let self, self.chosen.length == 0 { self.leaves() } } } } }
    var takesCaret: Bool { false }
    var takesChoice: Bool { true }
    var isSecret: Bool { false }
    public override var canBecomeFirstResponder: Bool { true }
    public override func resignFirstResponder() -> Bool {
        let gone = super.resignFirstResponder()
        if gone, chosen.length > 0 { chosen.length = 0 }
        return gone
    }
    func index(_ p: CGPoint) -> Int {
        guard let line = lines.lines.first(where: { p.y < $0.top + $0.height }) ?? lines.lines.last else { return 0 }
        var best = (far: CGFloat.infinity, at: line.range.lowerBound), i = line.range.lowerBound
        while i <= line.range.upperBound {
            let far = abs(line.x + lines.caret(i, in: line) - p.x)
            if far < best.far { best = (far, i) }
            guard i < line.range.upperBound else { break }
            i = max(i + 1, NSMaxRange(whole.rangeOfComposedCharacterSequence(at: i)))
        }
        return best.at
    }
    private func line(_ i: Int) -> TextLines.Line? { lines.lines.last { $0.range.lowerBound <= i } ?? lines.lines.first }
    /// A line has half of what lies between it and the next one above it, and half below; the first and the last too.
    private func room(_ l: TextLines.Line) -> (top: CGFloat, height: CGFloat) { ((l.top - l.gap / 2).rounded(), (l.height + l.gap - 0.001).rounded(.up)) }
    func edge(_ i: Int) -> CGRect { line(i).map { l in let r = room(l); return CGRect(x: l.x + lines.caret(i, in: l) - 1, y: r.top, width: 2, height: r.height) } ?? .zero }
    func parts(_ r: NSRange) -> [CGRect] {
        guard let all = Range(r), !all.isEmpty else { return [] }
        return lines.lines.flatMap { l -> [CGRect] in
            let own = l.range.clamped(to: all), at = room(l)
            guard !own.isEmpty else { return [] }
            if case let some = lines.parts(own), !some.isEmpty { return some.map { CGRect(x: l.x + $0.from, y: at.top, width: $0.to - $0.from, height: at.height) } }
            let a = lines.pens[own.lowerBound], b = own.upperBound == l.range.upperBound ? lines.pens[own.upperBound - 1] + lines.advances[own.upperBound - 1] : lines.pens[own.upperBound]
            return [CGRect(x: l.x + a, y: at.top, width: b - a, height: at.height)]
        }
    }
    func moves(to r: NSRange) { chosen = r }
    func tells(change: Bool) {}
    func menu(_ usual: [UIMenuElement]) -> UIMenu? { UIMenu(children: usual) }
    public override func canPerformAction(_ a: Selector, withSender s: Any?) -> Bool { a == Selector("copy:") ? chosen.length > 0 : !UIResponder.edits.contains(a.name) && super.canPerformAction(a, withSender: s) }
    public override func copy(_ sender: Any?) { UIPasteboard.general.string = whole.substring(with: chosen).replacingOccurrences(of: "\u{FFFC}", with: "") }

    public override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { for r in parts(chosen) { list.fill(.rect(r), .color(Looks.choice(self))) } }
    public override var part: AskedPart? {
        func one(_ r: CGRect?, _ name: String, first: Bool) -> [NSObject] {
            guard let r else { return [] }
            let k = traitCollection.displayScale, x = frame.minX + (first ? r.minX : r.maxX - 1), l = CGRect(x: (x * k).rounded() / k - frame.minX, y: r.minY, width: 2, height: r.height), dot = CGRect(x: l.midX - 8.25, y: first ? l.minY - 13.5 : l.maxY - 3, width: 16.5, height: 16.5)
            let o = AskedPiece(self, .other, CGRect(x: l.minX, y: l.minY, width: 16.5, height: l.height), in: first ? [AskedPiece(self, .other, dot, in: []), AskedPiece(self, .other, l, in: [])] : [AskedPiece(self, .other, l, in: []), AskedPiece(self, .other, dot, in: [])])
            o.accessibilityIdentifier = name
            return [o]
        }
        let all = parts(chosen)
        return AskedPart(.other, one(all.first, "com.apple.text.grabber.leading", first: true) + one(all.last, "com.apple.text.grabber.trailing", first: false))
    }
}
