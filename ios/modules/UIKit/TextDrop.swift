import CoreGraphics

// Words that are let go over a field or a text go into it there, without the keyboard.

@MainActor final class TextDrop: NSObject, DropPlace, UITextDropRequest {
    private let own: any Choosable
    let dropSession: any UIDropSession
    /// Where the words are in this text, if they were taken up in it.
    private let home: NSRange?
    private var droppable: (UIView & UITextDroppable)? { own as? UIView & UITextDroppable }
    init?(_ v: any Choosable, _ d: Dragging) {
        guard v.takesCaret, (v as? UIControl)?.isEnabled != false else { return nil }
        (own, dropSession, home) = (v, d, d.words.flatMap { $0.own === v ? $0.range : nil })
        super.init()
    }
    var placeID: ObjectIdentifier { ObjectIdentifier(own) }
    /// The words go to a place over the finger, that it doesn't cover.
    private func index(_ d: any UIDropSession) -> Int { let p = d.location(in: own); return (own.closestPosition(to: CGPoint(x: p.x, y: p.y - 20)) as? Place)?.at ?? own.whole.length }
    var dropPosition: UITextPosition { Place(index(dropSession)) }
    var suggestedProposal: UITextDropProposal { UITextDropProposal(operation: home == nil ? .copy : .move) }
    var isSameView: Bool { home != nil }
    private var proposal: UITextDropProposal { droppable.flatMap { v in v.textDropDelegate?.textDroppableView(v, proposalForDrop: self) } ?? suggestedProposal }

    func takes(_ d: Dragging) -> Bool { d.canLoadObjects(ofClass: NSString.self) }
    func entered(_ d: Dragging) { if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidEnter: d) } }
    func left(_ d: Dragging) { d.figure?.marks(nil, Looks.caretInk(own)); if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidExit: d) } }
    func over(_ d: Dragging) { if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidEnd: d) } }
    func goes(_ d: Dragging) -> UIDropOperation {
        let what = proposal.operation
        d.figure?.marks(what == .copy || what == .move ? caret(index(d)) : nil, Looks.caretInk(own))
        return what
    }
    private func inWindow(_ r: CGRect) -> CGRect { own.convert(r, to: nil) }
    private func caret(_ i: Int) -> CGRect { inWindow(own.caretRect(for: Place(i))) }
    func gets(_ d: Dragging) {
        let how = proposal, i = index(d)
        if let v = droppable { v.textDropDelegate?.textDroppableView(v, willPerformDrop: self) }
        guard how.dropPerformer == .view else { return }
        d.figure?.sinks(at: caret(i))
        d.loadObjects(ofClass: NSString.self) { [own, home] all in
            var to: NSRange
            switch how.dropAction { case .insert: to = NSRange(location: min(i, own.whole.length), length: 0); case .replaceSelection: to = own.chosen; case .replaceAll: to = NSRange(location: 0, length: own.whole.length) }
            if how.operation == .move, let home {
                // They leave their place first. Who lets them go over it leaves them there.
                if i >= home.location, i <= NSMaxRange(home) { return }
                own.chosen = home
                own.insertText("")
                if to.location > home.location { to.location -= home.length }
            }
            own.chosen = to
            let words = all.map { $0 as String }.joined(separator: " "), set = Self.apart(words, to, in: own.whole, own.smartInsertDeleteType != .no)
            own.insertText(set)
            let here = NSRange(location: to.location + (set as NSString).range(of: words).location, length: words.utf16.count)
            if NSMaxRange(here) <= own.whole.length, let r = own.parts(here).first { d.figure?.rests(in: self.inWindow(r)) }
        }
    }
    /// Words don't run into the ones beside them.
    private static func apart(_ s: String, _ r: NSRange, in all: NSString, _ smart: Bool) -> String {
        func isWord(_ c: Character?) -> Bool { c.map { $0.isLetter || $0.isNumber } ?? false }
        guard smart else { return s }
        let before = all.substring(to: r.location).last, after = all.substring(from: NSMaxRange(r)).first
        return (isWord(before) && isWord(s.first) ? " " : "") + s + (isWord(after) && isWord(s.last) ? " " : "")
    }
}
