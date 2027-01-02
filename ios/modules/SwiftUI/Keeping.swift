@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// What a view of boxes wrote is kept for as long as nothing of its tree is another. What a picture costs while somebody scrolls is then
// what has moved, and not all there is.

/// What one view wrote the last time. Some of it is always written anew: views of UIKit, which change without the tree, and what
/// depends on how far something is scrolled.
@MainActor final class Written {
    private struct Hole { let at: Int, pen: Pen, body: (Pen) -> Void }
    private var list: DisplayList?, holes: [Hole] = [], changes = -1, scale: CGFloat = 0, room: CGRect?, moves = false
    /// The one that is being written.
    private static var now: Written?
    func drop() { (list, holes) = (nil, []) }

    /// `seen`: the part of the view that isn't cut off. More than that is written, so that some of the way is there already.
    func write(into out: DisplayList, _ scale: CGFloat, seen: CGRect?, _ host: Host, _ view: UIView, _ body: (Pen) -> Void) { view.seen { Box.drawn { put(into: out, scale, seen: seen, host, body) } } }
    private func put(into out: DisplayList, _ scale: CGFloat, seen: CGRect?, _ host: Host, _ body: (Pen) -> Void) {
        let old = list != nil && changes == host.changes && self.scale == scale && (seen.map { s in room.map { $0.contains(s) } ?? true } ?? (room == nil)) ? list : nil
        if old == nil || KeptLists.checks {
            let wide = seen.map { $0.insetBy(dx: -$0.width / 2, dy: -$0.height / 2) }
            let own = DisplayList(), room = old == nil ? wide : self.room
            let before = (Self.now, Frame.moves), was = holes
            (Self.now, Frame.moves, holes, list) = (self, false, [], own)
            body(Pen(list: own, scale: scale, seen: room))
            let moves = Frame.moves
            (Self.now, Frame.moves) = (before.0, before.1 || moves)
            if let old, !old.isSame(as: own) || was.map(\.at) != holes.map(\.at) { KeptLists.wrong.append("\(type(of: host.shown)) at \(old.difference(own))") }
            (changes, self.scale, self.room, self.moves) = (host.changes, scale, room, moves)
        }
        let own = list!
        var at = 0
        for h in holes {
            out.append(own, from: at, to: h.at)
            at = h.at
            var pen = h.pen
            pen.list = out
            h.body(pen)
        }
        out.append(own, from: at, to: own.count)
        // What is under way is another the next time.
        if moves { drop() }
    }
    fileprivate static func hole(_ pen: Pen, _ body: @escaping (Pen) -> Void) {
        if let now, now.list === pen.list { now.holes.append(Hole(at: pen.list.count, pen: pen, body: body)) } else { body(pen) }
    }
}
/// For tests: all that is kept is written again and compared. `wrong`: what was different then, and would have been an old picture. With
/// BLINKRUN_CHECK_KEPT=1 an app is told so, with `stop` it ends there.
@_spi(Modules) @MainActor public enum KeptLists {
    private static let how = ProcessInfo.processInfo.environment["BLINKRUN_CHECK_KEPT"]
    public static var checks = how != nil
    public static var wrong: [String] = [] {
        didSet {
            guard let one = wrong.last, wrong.count > oldValue.count else { return }
            print("kept and not the same: \(one)")
            if how == "stop" { fatalError("an old picture") }
        }
    }
}
extension Pen {
    /// Something that can be another without a change in the tree: it is written each time, where it comes among the rest.
    func live(_ body: @escaping (Pen) -> Void) {
        // What a screen grows out of isn't there in what is written later either.
        let away = ZoomSource.away
        Written.hole(self, away == nil ? body : { pen in ZoomSource.without(away) { body(pen) } })
    }
}
