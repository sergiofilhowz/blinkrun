@_spi(Modules) import QuartzCore
import CoreGraphics
@_spi(Modules) import Foundation

/// The words that a finger chooses in a text that is no view itself, as SwiftUI's aren't. It lies over the text from when the first is chosen until nothing is any more.
@_spi(Modules) public final class ChosenWords: UIView, Choice {
    private var text: NSAttributedString, lines: TextLines
    /// Nothing is chosen any more.
    public var goes: (() -> Void)?
    private lazy var choosing = Choosing(self)
    public init(_ t: NSAttributedString, _ l: TextLines) {
        (text, lines) = (t, l)
        super.init(frame: .zero)
        isOpaque = false
        accessibilityIdentifier = "_UITextSelectionRangeAdjustmentContainerView"
    }
    public required init?(coder: NSCoder) { unready() }
    /// The text was laid out anew, or is another one: of that the letters at the same places are chosen.
    public func takes(_ t: NSAttributedString, _ l: TextLines) {
        (text, lines) = (t, l)
        if NSMaxRange(chosen) > t.length { chosen = NSIntersectionRange(chosen, NSRange(location: 0, length: t.length)) }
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
    /// What is chosen is a little larger for a finger than it looks.
    func covers(_ p: CGPoint) -> Bool { parts(chosen).contains { $0.insetBy(dx: -20, dy: -14).contains(p) } }
    public func twice(at p: CGPoint) { choosing.takes(wordAt: p) }

    var field: UIView { self }
    var keeper: UIResponder { self }
    var whole: NSString { text.string as NSString }
    var chosen = NSRange(location: 0, length: 0) { didSet { setNeedsDisplay(); choosing.shows(); if chosen.length == 0, oldValue.length > 0 { ebbs() } } }
    /// It stays for a second tap, which may choose another word.
    private func ebbs() { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in if let self, self.chosen.length == 0 { self.leaves() } } }
    public var isChosen: Bool { window != nil && chosen.length > 0 }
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
        guard p.y > -20, let line = lines.lines.first(where: { p.y < $0.top + $0.height }) ?? lines.lines.last else { return 0 }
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
    /// The ground of the lines from one to another: a point over the first and a little under the last, and what lies between two lines is the lower one's. Measured with the system's font at 13, 17 and 34 pt.
    private func room(_ l: TextLines.Line, _ all: Range<Int>) -> (top: CGFloat, height: CGFloat) {
        let before = lines.lines.last { $0.top < l.top && $0.range.upperBound > all.lowerBound }, top = before.map { $0.top + $0.height } ?? l.top - 1
        let low = l.top + l.height + (l.range.upperBound < all.upperBound && lines.lines.contains { $0.top > l.top } ? 0 : 0.63)
        let a = px(top), b = px(low)
        return (a, b - a)
    }
    func edge(_ i: Int) -> CGRect { line(i).map { l in let r = room(l, l.range); return CGRect(x: l.x + lines.caret(i, in: l) - 1, y: r.top, width: 2, height: r.height) } ?? .zero }
    func parts(_ r: NSRange) -> [CGRect] {
        guard let all = Range(r), !all.isEmpty else { return [] }
        return lines.lines.flatMap { l -> [CGRect] in
            let own = l.range.clamped(to: all), at = room(l, all)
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
