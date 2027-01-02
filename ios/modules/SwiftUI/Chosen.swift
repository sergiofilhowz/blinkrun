@_spi(Modules) import UIKit

// Words of a Text that a finger chooses, where the app lets it. Nothing of this is there until a finger stays on them.

/// A text that has words chosen, and what shows them over it.
@MainActor final class ChosenText {
    private static weak var now: ChosenText?
    private weak var node: Node?, board: Board?
    private let words: ChosenWords
    init?(_ t: TextBox) {
        guard let n = t.node, let b = t.canvas else { return nil }
        Self.now?.words.leaves()
        let (text, lines) = t.shown
        (node, board, words) = (n, b, ChosenWords(text, lines))
        if let c = t.env.dye(TintShapeStyle()).color, UIColor(cgColor: c) != UIColor.tintColor.resolvedColor(with: b.view.traitCollection) { words.tintColor = UIColor(cgColor: c) }
        words.frame = t.ground
        b.view.addSubview(words)
        b.chosen = self
        Self.now = self
        words.goes = { [weak b] in b?.chosen = nil }
        words.stays = { [weak n] p in
            guard let n, let top = n.host?.shown, let v = top.canvas?.view, let b = top.hit(v.convert(p, from: nil)) else { return false }
            return sequence(first: b, next: \.over).contains { $0 is PressBox || ($0 as? Marked).map { $0.name == "onTapGesture" || $0.name.hasSuffix("esture") } == true }
        }
    }
    /// The text was put in its place again, or is no more.
    func follows() {
        guard let t = node?.boxes.first as? TextBox, t.canvas === board, t.isChoosable, let v = board?.view else { return DispatchQueue.main.async { self.words.leaves() } }
        if words.frame != t.ground { words.frame = t.ground }
        if words.superview !== v || v.subviews.last !== words { v.addSubview(words) }
        let (text, lines) = t.shown
        words.takes(text, lines)
    }
    /// What is chosen has the fingers on its text from then on.
    func hit(_ p: CGPoint, _ v: UIView, _ e: UIEvent?) -> UIView? { words.superview === v ? words.hitTest(words.convert(p, from: v), with: e) : nil }
    /// What a test finds over the text, if that is in there
    func told(by b: Box) -> NSObject? {
        guard words.window != nil, let t = node?.boxes.first, sequence(first: t, next: \.over).contains(where: { $0 === b }) else { return nil }
        return b.shell(words.convert(words.bounds, to: nil), [words])
    }
    func finger(_ s: UIGestureRecognizer.State, at p: CGPoint) { words.finger(s, at: words.convert(p, from: nil)) }
    func twice(at p: CGPoint) { words.twice(at: words.convert(p, from: nil)) }
}
extension TextBox {
    /// Whether a finger may choose words of it. Those of a button are the button's, one that is a whole row of a list is the row's, and one
    /// with a link in it has that.
    var isChoosable: Bool {
        guard let s: any TextSelectability = env.told("textSelection"), type(of: s).allowsSelection, !env.isBlank, string.length > 0, links.isEmpty else { return false }
        var isAlone = true, around = over
        while let b = around {
            if b is PressBox { return false }
            if b is RowBox { return !isAlone }
            if b.inside.count > 1 { isAlone = false }
            around = b.over
        }
        return true
    }
    /// The words as they are seen, and where.
    fileprivate var shown: (NSAttributedString, TextLines) { let (t, l) = drawn(proposal); return (t, l.aligned(frame.width, env, turned)) }
    fileprivate var ground: CGRect { let k = env.displayScale; return CGRect(x: (frame.minX * k).rounded() / k, y: (frame.minY * k).rounded() / k, width: frame.width, height: frame.height) }
    /// A finger that stays takes the word under it, and all that it goes over from there; two taps take the word.
    var choosing: [any Gesture] { [HoldsWords(text: self), SpatialTapGesture(count: 2, coordinateSpace: .global).onEnded { [weak self] v in if let self { ChosenText(self)?.twice(at: v.location) } }] }
}
private struct HoldsWords: BasicGesture, Felt {
    typealias Value = Void
    weak var text: TextBox?
    func feel() -> Feel<Void> {
        var on: ChosenText?
        return Following(wants: { on == nil ? 0.5 : nil }, sure: { on != nil }, end: { on?.finger(.cancelled, at: .zero) }) { p in
            let at = p.place(p.at, .global)
            if let now = on {
                if p.phase == .up || p.phase == .cancelled { on = nil; now.finger(.ended, at: at); return .ended(()) }
                if p.phase == .moved { now.finger(.changed, at: at) }
                return .changed(())
            }
            if p.phase == .up || p.phase == .cancelled || hypot(p.at.x - p.start.x, p.at.y - p.start.y) > 10 { return .failed }
            guard p.time.timeIntervalSince(p.began) >= 0.499, let text else { return .waiting }
            guard let new = ChosenText(text) else { return .failed }
            on = new
            new.finger(.began, at: at)
            return .changed(())
        }
    }
}
