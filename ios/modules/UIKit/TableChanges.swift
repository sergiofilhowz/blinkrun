import CoreGraphics

// What comes, goes and moves in a table, or in a collection, while somebody looks at it. What goes is named by where it was, what
// comes by where it is then.

@MainActor struct Changes {
    typealias Row = (at: IndexPath, how: UITableView.RowAnimation)
    typealias Part = (at: Int, how: UITableView.RowAnimation)
    var gone: [Row] = [], new: [Row] = [], fresh: [Row] = [], again: [IndexPath] = [], moved: [(from: IndexPath, to: IndexPath)] = []
    var goneParts: [Part] = [], newParts: [Part] = [], freshParts: [Part] = [], movedParts: [(from: Int, to: Int)] = []
    var isEmpty: Bool { gone.isEmpty && new.isEmpty && fresh.isEmpty && again.isEmpty && moved.isEmpty && goneParts.isEmpty && newParts.isEmpty && freshParts.isEmpty && movedParts.isEmpty }
}
/// Where all rows are after changes, and where they were before.
@MainActor struct Passage {
    let parts: Shift, goneParts: Set<Int>
    private var rows: [Int: Shift] = [:], moved: [IndexPath: IndexPath] = [:], back: [IndexPath: IndexPath] = [:]
    /// How many rows came into a section, or went out of it, and how many of them only moved: by where the section was
    private(set) var counts: [Int: (new: Int, gone: Int, into: Int, out: Int)] = [:]
    init(_ c: Changes) {
        goneParts = Set(c.goneParts.map(\.at))
        parts = Shift(gone: c.goneParts.map(\.at), new: c.newParts.map(\.at), moved: Dictionary(c.movedParts.map { ($0.from, $0.to) }, uniquingKeysWith: { a, _ in a }))
        var gone: [Int: [Int]] = [:], new: [Int: [Int]] = [:], within: [Int: [Int: Int]] = [:]
        for g in c.gone { gone[g.at.section, default: []].append(g.at.row); counts[g.at.section, default: (0, 0, 0, 0)].gone += 1 }
        for n in c.new { if let s = parts.from(n.at.section) { new[s, default: []].append(n.at.row); counts[s, default: (0, 0, 0, 0)].new += 1 } }
        for m in c.moved {
            (moved[m.from], back[m.to]) = (m.to, m.from)
            let s = parts.from(m.to.section)
            if s == m.from.section { within[m.from.section, default: [:]][m.from.row] = m.to.row; continue }
            gone[m.from.section, default: []].append(m.from.row)
            counts[m.from.section, default: (0, 0, 0, 0)].out += 1
            if let s { new[s, default: []].append(m.to.row); counts[s, default: (0, 0, 0, 0)].into += 1 }
        }
        for s in Set(gone.keys).union(new.keys).union(within.keys) { rows[s] = Shift(gone: gone[s] ?? [], new: new[s] ?? [], moved: within[s] ?? [:]) }
    }
    /// The rows of a section that was this one
    func rows(_ s: Int) -> Shift? { rows[s] }
    func to(_ i: IndexPath) -> IndexPath? {
        if let m = moved[i] { return m }
        guard !goneParts.contains(i.section), let s = parts.to(i.section) else { return nil }
        guard let r = rows[i.section] else { return IndexPath(row: i.row, section: s) }
        return r.to(i.row).map { IndexPath(row: $0, section: s) }
    }
    func from(_ i: IndexPath) -> IndexPath? {
        if let m = back[i] { return m }
        guard let s = parts.from(i.section) else { return nil }
        guard let r = rows[s] else { return IndexPath(row: i.row, section: s) }
        return r.from(i.row).map { IndexPath(row: $0, section: s) }
    }
}

extension UITableView {
    open func beginUpdates() { depth += 1 }
    open func endUpdates() { guard depth > 0 else { return }; depth -= 1; if depth == 0 { let c = batch ?? Changes(); batch = nil; change(c, nil) } }
    open func performBatchUpdates(@_noescape _ updates: (() -> Void)?, completion: ((Bool) -> Void)? = nil) {
        known()
        depth += 1
        updates?()
        depth -= 1
        guard depth == 0 else { if let completion { DispatchQueue.main.async { completion(true) } }; return }
        let c = batch ?? Changes()
        batch = nil
        change(c, completion)
    }
    private func add(_ body: (inout Changes) -> Void) {
        var c = batch ?? Changes()
        body(&c)
        if depth > 0 { batch = c } else { change(c, nil) }
    }
    open func insertRows(at i: [IndexPath], with a: RowAnimation) { add { $0.new += i.map { ($0, a) } } }
    open func deleteRows(at i: [IndexPath], with a: RowAnimation) { add { $0.gone += i.map { ($0, a) } } }
    open func reloadRows(at i: [IndexPath], with a: RowAnimation) { add { $0.fresh += i.map { ($0, a) } } }
    open func reconfigureRows(at i: [IndexPath]) { add { $0.again += i } }
    open func moveRow(at i: IndexPath, to: IndexPath) { add { $0.moved.append((i, to)) } }
    open func insertSections(_ s: IndexSet, with a: RowAnimation) { add { $0.newParts += s.map { ($0, a) } } }
    open func deleteSections(_ s: IndexSet, with a: RowAnimation) { add { $0.goneParts += s.map { ($0, a) } } }
    open func reloadSections(_ s: IndexSet, with a: RowAnimation) { add { $0.freshParts += s.map { ($0, a) } } }
    open func moveSection(_ s: Int, toSection to: Int) { add { $0.movedParts.append((s, to)) } }

    /// Where a row comes from, or goes to, that wasn't there before, or isn't any more.
    private static func away(_ r: CGRect, _ how: RowAnimation, new: Bool, wide: CGFloat) -> (CGRect, CGFloat) {
        switch how {
        case .fade: (r, 0)
        case .right: (r.offsetBy(dx: wide, dy: 0), 0)
        case .left: (r.offsetBy(dx: -wide, dy: 0), 0)
        case .top: (r.offsetBy(dx: 0, dy: -r.height), 1)
        case .bottom: (r.offsetBy(dx: 0, dy: r.height), 1)
        case .middle: (r.offsetBy(dx: 0, dy: new ? -r.height / 2 : -r.height / 2), 0)
        case .none: (r, 1)
        case .automatic: (new ? r.offsetBy(dx: 0, dy: -r.height) : r, 1)
        }
    }
    private func change(_ c: Changes, _ done: ((Bool) -> Void)?) { if isLanding, UIView.areAnimationsEnabled { UIView.performWithoutAnimation { changes(c, done) } } else { changes(c, done) } }
    private func changes(_ c: Changes, _ done: ((Bool) -> Void)?) {
        far = Far()
        // A table that nobody has looked at yet has nothing to change.
        guard var was = parts, source != nil else { setNeedsLayout(); if let done { DispatchQueue.main.async { done(true) } }; return }
        let way = Passage(c), freshParts = Dictionary(c.freshParts.map { ($0.at, $0.how) }, uniquingKeysWith: { a, _ in a })
        let n = max(0, source!.numberOfSections(in: self))
        guard n == was.count - c.goneParts.count + c.newParts.count else {
            fatalError("Invalid update: invalid number of sections. The number of sections contained in the table view after the update (\(n)) must be equal to the number of sections contained in the table view before the update (\(was.count)), plus or minus the number of sections inserted or deleted (\(c.newParts.count) inserted, \(c.goneParts.count) deleted).")
        }
        sides.settle()
        // What is as high as it was, and what is read anew
        line()
        was = parts!
        let old = cells, oldHeads = heads, oldFeet = feet
        var now: [Part] = []
        for s in 0..<n {
            guard let o = way.parts.from(s), freshParts[o] == nil else { now.append(read(s)); continue }
            var p = was[o]
            let count = max(0, source!.tableView(self, numberOfRowsInSection: s)), k = way.counts[o] ?? (0, 0, 0, 0)
            guard count == p.rows.count + k.new - k.gone + k.into - k.out else {
                fatalError("Invalid update: invalid number of rows in section \(s). The number of rows contained in an existing section after the update (\(count)) must be equal to the number of rows contained in that section before the update (\(p.rows.count)), plus or minus the number of rows inserted or deleted from that section (\(k.new) inserted, \(k.gone) deleted) and plus or minus the number of rows moved into or out of that section (\(k.into) moved in, \(k.out) moved out).")
            }
            if let r = way.rows(o) { p.rows = p.rows.moved(count: count, r.to) }
            if (s == 0) != (o == 0) || c.isEmpty { dress(&p, s) }
            now.append(p)
        }
        // One that moved to another section is as high as it was there.
        for m in c.moved where way.parts.from(m.to.section) != m.from.section && was[m.from.section].rows.isSure(m.from.row) { now[m.to.section].rows.set(m.to.row, was[m.from.section].rows.high(m.from.row)) }
        // Without any change, all heights are asked again, and go where they are then.
        if c.isEmpty { for s in now.indices { now[s].rows.doubt() } }
        var gone: [(UIView, CGRect, RowAnimation, () -> Void)] = [], starts: [IndexPath: (CGRect, CGFloat)] = [:]
        let wide = bounds.width, fresh = Dictionary(c.fresh.map { ($0.at, $0.how) }, uniquingKeysWith: { a, _ in a })
        for f in c.fresh { if let t = way.to(f.at) { now[t.section].rows.doubt(t.row) } }
        for i in c.again { if let t = way.to(i) { now[t.section].rows.doubt(t.row) } }
        parts = now
        moved(from: 0)
        line()
        cells = [:]; heads = [:]; feet = [:]
        let leaves = Dictionary(c.gone.map { ($0.at, $0.how) }, uniquingKeysWith: { a, _ in a }), partLeaves = Dictionary(c.goneParts.map { ($0.at, $0.how) }, uniquingKeysWith: { a, _ in a })
        for (i, cell) in old {
            sides.drop(cell)
            if freshParts[i.section] == nil, fresh[i] == nil, let t = way.to(i) { cells[t] = cell; continue }
            gone.append((cell, cell.frame, leaves[i] ?? fresh[i] ?? freshParts[i.section] ?? partLeaves[i.section] ?? .automatic, { [weak self] in self?.gone(cell, i) }))
        }
        for (all, head) in [(oldHeads, true), (oldFeet, false)] {
            for (s, v) in all {
                if freshParts[s] == nil, !way.goneParts.contains(s), let t = way.parts.to(s), now[t].title != nil || now[t].asksHead || !head { if head { heads[t] = v } else { feet[t] = v }; continue }
                let how = freshParts[s] ?? partLeaves[s] ?? .automatic
                gone.append((v, v.frame, how == .automatic ? .fade : how, { [weak self] in self?.gone(v, head: head, s) }))
            }
        }
        picked = Set(picked.compactMap { i in fresh[i] == nil && freshParts[i.section] == nil ? way.to(i) : nil })
        for i in c.again { if let t = way.to(i), let cell = cells[t] { renew(cell, t) } }
        // Rows that come to be seen start where they were, or where new ones come from.
        let new = Dictionary(c.new.map { ($0.at, $0.how) }, uniquingKeysWith: { a, _ in a }), newParts = Dictionary(c.newParts.map { ($0.at, $0.how) }, uniquingKeysWith: { a, _ in a })
        func start(_ i: IndexPath) -> (CGRect, CGFloat) {
            let r = place(i)
            if let how = new[i] ?? newParts[i.section] { return Self.away(r, how, new: true, wide: wide) }
            guard let o = way.from(i) else { return (r, 1) }
            if let how = fresh[o] ?? freshParts[o.section] { let a = Self.away(r, how == .automatic ? .fade : how, new: true, wide: wide); return (CGRect(origin: CGPoint(x: a.0.minX, y: a.0.minY + Self.place(o, in: was, r).minY - r.minY), size: a.0.size), a.1) }
            return (Self.place(o, in: was, r), 1)
        }
        let moves = window != nil && UIView.areAnimationsEnabled
        guard moves else {
            tile()
            for g in gone { g.3() }
            setNeedsLayout()
            if let done { DispatchQueue.main.async { done(true) } }
            return
        }
        for (v, _, how, _) in gone where how == .automatic || how == .top || how == .middle { v.superview?.sendSubviewToBack(v) }
        if let backgroundView { sendSubviewToBack(backgroundView) }
        _ = starts
        starts = [:]
        parting += 1
        UIView.animate(springDuration: 0.3, bounce: 0, animations: {
            self.entering = { start($0) }
            self.tile()
            self.entering = nil
            for (v, r, how, _) in gone { let (to, a) = Self.away(r, how, new: false, wide: wide); if how == .none { v.isHidden = true }; if v.frame != to { v.frame = to }; if v.alpha != a { v.alpha = a } }
        }) { all in
            self.parting -= 1
            for g in gone { g.0.isHidden = false; g.3() }
            self.setNeedsLayout()
            self.layoutIfNeeded()
            done?(all)
        }
    }
    private static func place(_ i: IndexPath, in parts: [Part], _ like: CGRect) -> CGRect {
        var p = parts[i.section]
        return CGRect(x: like.minX, y: p.top + p.gap + p.head + p.rows.y(i.row), width: like.width, height: p.rows.high(i.row))
    }
}
