import CoreGraphics

// The rows of a table that aren't on the screen, as a test of the interface sees them. Measured: Xcode's tests find each row there is with all that is in it, and the
// app is asked for them. One that isn't made lies where it would be, and what is in it at the beginning of the table's content, as large as it would be. A finger that is
// sent to one of them scrolls it to the top first.

/// What is told of a row that isn't there
final class FarRow: UIAccessibilityElement {
    let path: IndexPath
    private unowned let table: UITableView
    private let told: Thing, near: [Thing], far: [Thing], lies: [(Thing, CGRect)]
    init(_ c: UITableViewCell, _ i: IndexPath, _ t: UITableView) {
        let all = Thing.told(of: c), near = all.kids
        // Its sign and its line come before its words.
        if near.count > 1, let line = near.indices.dropFirst().last(where: { near[$0].kind == .other && near[$0].frame.height <= 1 }) { far = [near[0]] + near[(line + 1)...] + [near[line]] + near[1..<line] } else { far = near }
        var lies: [(Thing, CGRect)] = []
        func go(_ t: Thing) { lies.append((t, t.frame)); t.kids.forEach(go) }
        near.forEach(go)
        (path, table, told, self.near, self.lies) = (i, t, all, near, lies)
        super.init(accessibilityContainer: t)
        all.who = self
        for (one, _) in lies { one.who = self }
    }
    /// As things are now. The one after the last that is seen is made already, and is where it is.
    func now(isNext: Bool) -> Thing {
        let r = table.convert(table.place(path), to: nil), start = table.convert(CGPoint.zero, to: nil)
        told.frame = r
        told.kids = isNext ? near : far
        for (one, at) in lies { one.frame = CGRect(origin: isNext ? CGPoint(x: r.minX + at.minX, y: r.minY + at.minY) : start, size: at.size) }
        return told
    }
    var isNext: Bool { table.isNext(path) }
    func reveal() { table.scrollToRow(at: path, at: .top, animated: false) }
}

extension UITableView {
    /// So many at most: of a table that has more, those that are nearest.
    private static let mostFar = 5000
    /// What was told at this place, as long as nothing changes
    struct Far { var at = CGPoint.zero, rows: [IndexPath: FarRow] = [:] }

    /// The rows of each section: those that are made, and what is told of the others.
    func askedRows() -> [[NSObject]] {
        known()
        var near: [IndexPath] = [], n = 0
        let total = numbers.reduce(0, +), first = cells.keys.min(), before = first.map { f in numbers[..<f.section].reduce(0, +) + f.row } ?? 0, low = total > Self.mostFar ? before - Self.mostFar / 2 : 0, end = total > Self.mostFar ? before + Self.mostFar / 2 : total
        for (s, count) in numbers.enumerated() { let a = max(0, low - n), b = min(count, end - n); if a < b { near += (a..<b).map { IndexPath(row: $0, section: s) } }; n += count }
        if far.at != contentOffset { far = Far(at: contentOffset) }
        let new = near.filter { cells[$0] == nil && far.rows[$0] == nil }
        if !new.isEmpty {
            far.rows.merge(tell(new)) { $1 }
            far.at = contentOffset
        }
        var out = [[NSObject]](repeating: [], count: numbers.count)
        for i in near { if let c = cells[i] ?? far.rows[i] { out[i.section].append(c) } }
        return out
    }
    func isNext(_ i: IndexPath) -> Bool {
        guard let last = cells.keys.max() else { return false }
        if i.section == last.section { return i.row == last.row + 1 }
        return i.row == 0 && i.section > last.section && last.row == numbers[last.section] - 1 && numbers[(last.section + 1)..<i.section].allSatisfy { $0 == 0 }
    }
    /// A header or a footer that isn't made: at the edge of what is seen for as long as its section is there, however the table looks.
    func askedEnd(_ s: Int, head: Bool) -> NSObject? {
        let r = head ? rectForHeader(inSection: s) : rectForFooter(inSection: s), all = rect(forSection: s), i = adjustedContentInset
        guard r.height > 0, let t = words(s, head: head) else { return nil }
        let y = head ? max(r.minY, min(bounds.minY + i.top, all.maxY - r.height)) : max(rectForHeader(inSection: s).maxY, min(r.minY, bounds.maxY - i.bottom - r.height)), at = CGRect(x: 0, y: y, width: bounds.width, height: r.height)
        return AskedPiece(self, .other, at, in: [AskedPiece(self, .staticText, t, at)])
    }
}
