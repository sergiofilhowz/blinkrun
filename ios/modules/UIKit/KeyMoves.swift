import Foundation

/// What a keyboard with a wire does to a text beside writing in it: where its arrows go with each of the keys that are held, and what it takes away.
@MainActor enum KeyMoves {
    /// The end of what is chosen that goes with the arrows, and the one that stays. Who went up or down goes on from as far to the right as they first were.
    private struct Hold { weak var input: UIResponder?; var stays: Int, goes: Int, x: CGFloat? }
    private static var hold: Hold?
    private enum Far { case letter, word, line, paragraph, all }

    /// Whether the key was one of these.
    static func take(_ k: UIKey, in input: UIResponder & UITextInput) -> Bool {
        let held = k.modifierFlags.subtracting([.alphaShift, .numericPad]), shift = held.contains(.shift), far: Far
        switch held.subtracting(.shift) {
        case []: far = .letter
        case .alternate: far = .word
        case .command: far = .line
        default: return false
        }
        switch k.keyCode {
        case .keyboardLeftArrow: go(.left, far, shift, input)
        case .keyboardRightArrow: go(.right, far, shift, input)
        case .keyboardUpArrow: go(.up, far == .word ? .paragraph : far == .line ? .all : .letter, shift, input)
        case .keyboardDownArrow: go(.down, far == .word ? .paragraph : far == .line ? .all : .letter, shift, input)
        case .keyboardDeleteOrBackspace: erase(.left, far, input)
        case .keyboardDeleteForward: erase(.right, far, input)
        default: return false
        }
        return true
    }
    private static func chosen(_ i: UIResponder & UITextInput) -> NSRange? {
        guard let r = i.selectedTextRange else { return nil }
        let from = i.offset(from: i.beginningOfDocument, to: r.start)
        return NSRange(location: from, length: i.offset(from: i.beginningOfDocument, to: r.end) - from)
    }
    private static func place(_ at: Int, _ i: UIResponder & UITextInput) -> UITextPosition? { i.position(from: i.beginningOfDocument, offset: at) }

    private static func go(_ d: UITextLayoutDirection, _ far: Far, _ shift: Bool, _ i: UIResponder & UITextInput) {
        guard let r = chosen(i) else { return }
        let onward = isOnward(d, r.location, i), old = hold.flatMap { $0.input === i && min($0.stays, $0.goes) == r.location && max($0.stays, $0.goes) == NSMaxRange(r) ? $0 : nil }
        // Without the key for large letters, what is chosen is let go at the end that the arrow points to.
        if !shift, r.length > 0, far == .letter, d == .left || d == .right { return put(onward ? NSMaxRange(r) : r.location, nil, nil, i) }
        let from = shift ? old?.goes ?? (onward ? NSMaxRange(r) : r.location) : onward ? NSMaxRange(r) : r.location
        let stays = shift ? old?.stays ?? (onward ? r.location : NSMaxRange(r)) : nil
        guard far == .letter, d == .up || d == .down else {
            let to = end(from, d, far, i)
            put(to, stays, nil, i)
            // The end of a line that goes on in the next is a place at its own end, not at the start of that one.
            if far == .line, onward, stays == nil { (i as? UITextView)?.selectionAffinity = .backward }
            return
        }
        guard let p = place(from, i) else { return }
        let c = i.caretRect(for: p), x = old?.x ?? c.midX
        var to = i.position(from: p, in: d, offset: 1).map { i.offset(from: i.beginningOfDocument, to: $0) } ?? from
        if let v = i as? UITextView, let p = place(to, i), to != 0, to != length(i) {
            let there = v.caretRect(for: p)
            to = v.closestPosition(to: CGPoint(x: x, y: there.midY)).map { v.offset(from: v.beginningOfDocument, to: $0) } ?? to
        }
        put(to, stays, x, i)
    }
    private static func put(_ to: Int, _ stays: Int?, _ x: CGFloat?, _ i: UIResponder & UITextInput) {
        guard let a = place(min(to, stays ?? to), i), let b = place(max(to, stays ?? to), i) else { return }
        i.selectedTextRange = i.textRange(from: a, to: b)
        hold = Hold(input: i, stays: stays ?? to, goes: to, x: x)
        (i as? UITextView)?.scrollRangeToVisible(NSRange(location: to, length: 0))
    }
    private static func length(_ i: UIResponder & UITextInput) -> Int { i.offset(from: i.beginningOfDocument, to: i.endOfDocument) }
    /// Whether an arrow goes on in the text, which in a paragraph from the right is that to the left.
    private static func isOnward(_ d: UITextLayoutDirection, _ at: Int, _ i: UIResponder & UITextInput) -> Bool {
        guard d == .left || d == .right, let p = place(at, i) else { return d == .down || d == .right }
        if let to = i.position(from: p, in: d, offset: 1) { return i.offset(from: p, to: to) > 0 }
        if let to = i.position(from: p, in: d == .left ? .right : .left, offset: 1) { return i.offset(from: p, to: to) < 0 }
        return d == .right
    }
    private static func end(_ at: Int, _ d: UITextLayoutDirection, _ far: Far, _ i: UIResponder & UITextInput) -> Int {
        end(at, isOnward(d, at, i), far, i)
    }
    /// Where the letter, word, line or paragraph ends that a place is in, or begins.
    private static func end(_ at: Int, _ onward: Bool, _ far: Far, _ i: UIResponder & UITextInput) -> Int {
        let s = (i.textRange(from: i.beginningOfDocument, to: i.endOfDocument).flatMap { i.text(in: $0) } ?? "") as NSString, n = s.length
        switch far {
        case .all: return onward ? n : 0
        case .letter: return onward ? at < n ? NSMaxRange(s.letter(at: at)) : n : at > 0 ? s.letter(at: at - 1).location : 0
        case .line:
            var from = at
            // At the end of a line that goes on in the next, that one is meant.
            if let v = i as? UITextView, v.selectionAffinity == .backward, chosen(i) == NSRange(location: at, length: 0), at > 0 { if onward { return at }; from = at - 1 }
            guard let p = place(from, i), let to = i.tokenizer.position(from: p, toBoundary: .line, inDirection: .storage(onward ? .forward : .backward)) else { return at }
            return i.offset(from: i.beginningOfDocument, to: to)
        case .paragraph:
            let r = s.paragraphRange(for: NSRange(location: at, length: 0)), stop = TextBits.ending(s, r)
            if onward { let end = NSMaxRange(r) - stop; return at < end || NSMaxRange(r) == n ? end : { let r = s.paragraphRange(for: NSRange(location: NSMaxRange(r), length: 0)); return NSMaxRange(r) - TextBits.ending(s, r) }() }
            return at > r.location || at == 0 ? r.location : s.paragraphRange(for: NSRange(location: at - 1, length: 0)).location
        case .word:
            // A picture in a text is a word of its own.
            var all = TextBits.all(s, NSRange(location: 0, length: n), .word)
            for j in 0..<n where s.character(at: j) == 0xFFFC { all.append(NSRange(location: j, length: 1)) }
            return onward ? all.map { NSMaxRange($0) }.filter { $0 > at }.min() ?? n : all.map(\.location).filter { $0 < at }.max() ?? 0
        }
    }
    /// What is chosen goes, or else what is between here and there. A letter or a line that stands alone takes its space with it, and a word doesn't.
    private static func erase(_ d: UITextLayoutDirection, _ far: Far, _ i: UIResponder & UITextInput) {
        guard let r = chosen(i), r.length == 0, i.markedTextRange == nil, d == .right || far != .letter else { return Writer.erases(in: i) }
        let to = end(r.location, d == .right, far, i)
        if to == r.location { if d == .left { Writer.erases(in: i) }; return }
        let gone = NSRange(location: min(to, r.location), length: abs(to - r.location))
        Writer.person {
            if let v = i as? UITextView { v.erases(gone, apart: far != .word) } else if let f = i as? UITextField { f.erases(gone, apart: far != .word) } else if let a = place(gone.location, i), let b = place(NSMaxRange(gone), i) {
                i.selectedTextRange = i.textRange(from: a, to: b)
                i.deleteBackward()
            }
        }
    }
}
