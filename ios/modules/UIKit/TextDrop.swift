import CoreGraphics

// Words that are let go over a field or a text go into it there, without the keyboard.

@MainActor final class TextDrop: NSObject, DropPlace, UITextDropRequest {
    private let own: any Choosable
    let dropSession: any UIDropSession
    /// What becomes of a text that nobody can write in.
    private var opens = UITextDropEditability.no
    /// Which text a finger is over with words.
    private(set) static weak var over: UIView?
    /// Where the words are in this text, if they were taken up in it.
    private let home: NSRange?
    private var droppable: (UIView & UITextDroppable)? { own as? UIView & UITextDroppable }
    init?(_ v: any Choosable, _ d: Dragging) {
        guard (v as? UIControl)?.isEnabled != false else { return nil }
        (own, dropSession, home) = (v, d, d.words.flatMap { $0.own === v ? $0.range : nil })
        super.init()
        if !v.takesCaret {
            guard let t = droppable, let d = t.textDropDelegate else { return nil }
            opens = d.textDroppableView(t, willBecomeEditableForDrop: self)
            if opens == .no { return nil }
        }
    }
    var placeID: ObjectIdentifier { ObjectIdentifier(own) }
    /// The words go to a place over the finger, that it doesn't cover.
    private func index(_ d: any UIDropSession) -> Int { let p = d.location(in: own); return (own.closestPosition(to: CGPoint(x: p.x, y: p.y - 20)) as? Place)?.at ?? own.whole.length }
    var dropPosition: UITextPosition { Place(index(dropSession)) }
    var suggestedProposal: UITextDropProposal { UITextDropProposal(operation: home == nil ? .copy : .move) }
    var isSameView: Bool { home != nil }
    private var proposal: UITextDropProposal { droppable.flatMap { v in v.textDropDelegate?.textDroppableView(v, proposalForDrop: self) } ?? suggestedProposal }

    func takes(_ d: Dragging) -> Bool { d.canLoadObjects(ofClass: NSString.self) }
    func entered(_ d: Dragging) { Self.over = own; if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidEnter: d) } }
    func left(_ d: Dragging) { Self.over = nil; d.figure?.marks(nil, Looks.caretInk(own)); if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidExit: d) } }
    func over(_ d: Dragging) { Self.over = nil; if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidEnd: d) } }
    func goes(_ d: Dragging) -> UIDropOperation {
        if let v = droppable { v.textDropDelegate?.textDroppableView(v, dropSessionDidUpdate: d) }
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
        if let v = droppable { let usual = UITargetedDragPreview(view: v); if let seen = v.textDropDelegate?.textDroppableView?(v, previewForDroppingAllItemsWithDefault: usual), seen !== usual { unready("a picture of an app's own for words that are let go") as Void } }
        d.figure?.sinks(at: caret(i))
        if opens != .no { (own as? UITextView)?.isEditable = true }
        // For the app the text is written in for a moment. There is no keyboard.
        let wrote = own.isFirstResponder
        Keyboard.moves += 1
        defer { Keyboard.moves -= 1 }
        if how.operation == .move, how.dropAction == .insert, let home {
            if !wrote { own.becomeFirstResponder(); own.resignFirstResponder() }
            // As they are, without a space more or less. Who lets them go over themselves leaves them there.
            let inside = i >= home.location && i <= NSMaxRange(home)
            if inside { own.moves(to: NSRange(location: NSMaxRange(home), length: 0)) } else { own.carry(home, to: i) }
            (moved, d.words) = (!inside, nil)
            shuts()
            rests(NSRange(location: own.chosen.location - home.length, length: home.length), d)
            return
        }
        d.loadObjects(ofClass: NSString.self) { [own, self] all in
            var to: NSRange
            switch how.dropAction { case .insert: to = NSRange(location: min(i, own.whole.length), length: 0); case .replaceSelection: to = own.chosen; case .replaceAll: to = NSRange(location: 0, length: own.whole.length) }
            Keyboard.moves += 1
            defer { Keyboard.moves -= 1 }
            if !wrote { own.becomeFirstResponder() }
            own.chosen = to
            let all = all.map { $0 as! String }, words = all.joined(separator: " "), set = own.apart(all, at: to)
            Writer.person { own.insertText(set) }
            let here = NSRange(location: to.location + (set as NSString).range(of: words).location, length: words.utf16.count)
            if NSMaxRange(here) <= own.whole.length { own.chosen = NSRange(location: NSMaxRange(here), length: 0); self.rests(here, d) }
            if !wrote { own.resignFirstResponder() }
            shuts()
        }
    }
    private func shuts() { if opens == .temporary { (own as? UITextView)?.isEditable = false } }
    /// An app hears of words that were moved within its text once their picture is at rest.
    private var moved: Bool?
    func concludes(_ d: Dragging) {
        guard let moved else { return }
        own.tells(change: false)
        if moved { own.tells(change: true) }
    }
    private func rests(_ r: NSRange, _ d: Dragging) { if let one = own.parts(r).first { d.figure?.rests(in: inWindow(one)) } }
}
extension Choosable {
    /// What comes from elsewhere in the place of some of its words: several things have a space between them, and none runs into the words beside it.
    func apart(_ all: [String], at r: NSRange) -> String {
        func isWord(_ c: Character?) -> Bool { c.map { $0.isLetter || $0.isNumber } ?? false }
        let s = all.joined(separator: " ")
        guard smartInsertDeleteType != .no, !isSecret else { return s }
        let before = whole.substring(to: r.location).last, after = whole.substring(from: NSMaxRange(r)).first
        return (isWord(before) && isWord(s.first) ? " " : "") + s + (isWord(after) && isWord(s.last) ? " " : "")
    }
}
