@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// What a test finds around the rows of a list: the ground of each section, what fades out under the bars, the lines between rows, and in
// each row what Apple's has around its content. Only who asks from another process is told.

extension Box {
    /// Something that is nothing but a place
    func shell(_ r: CGRect, _ inside: [NSObject] = [], byPlace: Bool = false) -> Voiced {
        let v = piece(.other, at: r, in: inside, byPlace: byPlace)
        v.isAccessibilityElement = false
        return v
    }
    /// The pixels that it touches
    func around(_ r: CGRect) -> CGRect {
        let k = max(1, env.displayScale), x = (r.minX * k + 0.01).rounded(.down) / k, y = (r.minY * k + 0.01).rounded(.down) / k
        return CGRect(x: x, y: y, width: (r.maxX * k - 0.01).rounded(.up) / k - x, height: (r.maxY * k - 0.01).rounded(.up) / k - y)
    }
    /// Some of them, one in the other
    func shells(_ n: Int, _ r: CGRect, _ inside: [NSObject], byPlace: Bool = false) -> Voiced { (1..<n).reduce(shell(r, inside, byPlace: byPlace)) { one, _ in shell(r, [one]) } }
}
extension ScreenBox {
    /// A view of the app's own for a title is in one of the bar's.
    func inOne(_ all: [NSObject]) -> [NSObject] { Asked.isDeep && !all.isEmpty ? [shell(all.reduce(.null) { $0.union(($1 as? Voiced)?.more?.frame ?? $1.accessibilityFrame) }, all, byPlace: true)] : all }
    /// What is around a button on its glass: nothing in the bar at the top, if the glass isn't its own; in the one at the bottom the glass, its
    /// room there, and what the button is made of.
    func shelled(_ p: Piece, low: Bool, _ cells: [(Box, CGRect, [NSObject])]) -> [NSObject] {
        guard Asked.isDeep else { return cells.flatMap(\.2) }
        let all: [NSObject] = cells.flatMap { c, r, all -> [NSObject] in
            // What a test can't ask anything of is there all the same.
            guard !all.isEmpty else { let at = seen(r.isNull ? c.frame : CGRect(x: r.minX, y: c.frame.minY, width: r.width, height: c.frame.height)); return low ? [] : [shells(2, at, [])] }
            let button = all.count == 1 ? (all[0] as? Voiced)?.more.flatMap { $0.kind == .button ? $0.frame : nil } : nil
            // The button for what had no room is as large as others that stand together, also alone on its glass.
            if c === more_, button != nil, !r.isNull { (all[0] as? Voiced)?.more?.frame = seen(CGRect(x: c.frame.midX - 19, y: c.frame.midY - 18, width: 38, height: 36)); return all }
            guard low else {
                if p.isField || isEnd(p, c) || button != nil && !Self.says(c) && !Self.isPicture(c) { return all }
                // Something else on the glass is as wide as the glass is there.
                var at = c.frame
                if at.width < 36, p.glass { at = at.insetBy(dx: (at.width - 36) / 2, dy: 0) }
                let r = button == nil || r.isNull ? button ?? seen(c.around(at)) : seen(r.insetBy(dx: 0, dy: (r.height - 36) / 2)), inner = shell(r, all)
                // A finger gets hold of the outer one and of the button, but not of the one between them.
                inner.more?.isCovered = button != nil
                return [shell(r, [inner])]
            }
            let room = r.isNull ? p.frame : r, isField = (all.first as? Voiced)?.more?.kind == .searchField, isLabel = button != nil && (isEnd(p, c) || !Self.says(c) && !Self.isPicture(c)), side: CGFloat = isField || p.isFlush ? 0 : p.frame.height == 48 ? 5 : 4
            let high = isField ? 28 : button == nil ? c.whole(c.frame).height : isLabel ? room.height - 2 * side : 36
            return [shell(seen(r.isNull ? room : r.insetBy(dx: -side, dy: 0)), [shells(isField ? 1 : isLabel ? 2 : 4, seen((r.isNull ? room.insetBy(dx: side, dy: 0) : r).insetBy(dx: 0, dy: (room.height - high) / 2)), all)])]
        }
        // The button that a field is as long as nobody searches has something empty on its glass too.
        return low && !all.isEmpty ? [shell(seen(p.frame), (p === tiny ? [shell(seen(p.frame))] : []) + all)] : all
    }
    /// What is between the bar at the bottom, which is as large as the screen, and what lies on it
    func shelled(low: [NSObject], _ whole: CGRect) -> Voiced {
        guard !low.isEmpty, let v = canvas?.view else { return shell(whole) }
        let top = v.safeAreaInsets.top, r = CGRect(x: whole.minX, y: whole.minY + top, width: whole.width, height: whole.height - top)
        return shell(whole, [shells(2, r, [shell(CGRect(origin: r.origin, size: .zero), low)])])
    }
}
extension RowBox {
    /// What the buttons at a side of it are in: a place as large as the row, the room that they have there, and a place for each.
    func shelled(_ buttons: [NSObject], _ side: RowSide) -> Voiced {
        let r = seen(whole(frame)), wide = side.aside.to, room = CGRect(x: side.right ? r.maxX - wide : r.minX, y: r.minY, width: wide, height: r.height)
        return shell(r, [shells(2, room, buttons.map { b in shell(CGRect(x: b.asked.minX, y: r.minY, width: b.asked.width, height: r.height), [b]) })])
    }
}
extension ListNode {
    func shelled(_ cells: [NSObject], _ s: HostingScrollView) -> [NSObject] {
        guard let top = s.top else { return cells }
        let high = s.bounds.height, seen = s.bounds, width = s.bounds.width, onGlass = env.told["onGlass"] != nil
        // The first ground goes on above the list, and the last one under it, for two heights of the screen.
        let grounds: [CGRect] = sections.enumerated().map { (n, all) -> CGRect in
            let r = all.boxes.reduce(CGRect.null) { $0.union($1.frame) }, side = isCards ? all.free : EdgeInsets()
            guard !r.isNull else { return .null }
            let from = n == 0 ? -2 * high : r.minY + all.free.top, to = n == sections.count - 1 ? s.contentSize.height + 2 * high : r.maxY - all.free.bottom
            return CGRect(x: -side.leading, y: from, width: width + side.leading + side.trailing, height: to - from)
        }
        // A test is told whole px of what is there only for the looks: of where it is and of how large it is.
        func px(_ r: CGRect) -> CGRect { let k = max(1, env.displayScale); func to(_ v: CGFloat) -> CGFloat { (v * k + 0.01).rounded() / k }; return CGRect(x: to(r.minX), y: to(r.minY), width: to(r.width), height: to(r.height)) }
        var out: [NSObject] = [], lines: [NSObject] = [], now = -1
        func add(_ o: NSObject) { out.append(o); out += lines; lines = [] }
        func begin(_ n: Int) {
            now = n
            add(top.shell(px(top.seen(grounds[n]))))
        }
        for one in cells {
            guard let v = one as? Voiced, let box = v.box, box is RowBox || box is HeadBox, var more = v.more, more.kind == .cell, let r = more.frame else { add(one); continue }
            if let n = grounds.firstIndex(where: { $0.minY <= box.frame.midY && box.frame.midY < $0.maxY }), n != now { begin(n) }
            let row = box as? RowBox
            var inside = more.inside ?? [], room = r, marks: [NSObject] = []
            // The circle that says whether it is chosen has a place beside what is in it; the sign that takes it away has two, and the handle none.
            if let row, row.side.map({ $0.aside.to > 0 }) != true {
                let n = (row.handle == nil ? 0 : 1) + (row.sign == nil && row.circle == nil ? 0 : 1), turned = env.layoutDirection == .rightToLeft
                marks = inside.suffix(n).enumerated().flatMap { i, m in row.handle != nil && i == 0 ? [m] : (0..<(row.sign == nil ? 1 : 2)).map { _ in box.shell(m.asked, [m]) } }
                inside.removeLast(min(n, inside.count))
                let before: CGFloat = row.sign == nil && row.circle == nil ? 0 : 44, after: CGFloat = row.handle == nil ? 0 : 44
                room = CGRect(x: r.minX + (turned ? after : before), y: r.minY, width: r.width - before - after, height: r.height)
            }
            let moved = row?.side.map { $0.aside.to > 0 } == true ? [box.shell(r)] : []
            let words = box.canvas?.chosen?.told(by: box)
            let own = words.map { box.shells(2, room, [$0, box.shell(room, inside, byPlace: true)]) } ?? box.shells(inside.isEmpty ? 4 : 3, room, inside, byPlace: true)
            more.inside = moved + [box.shell(r, row.map { $0.kind == .table && !$0.isChosen ? [] : [onGlass || $0.under != nil ? box.shell(r, [box.shells($0.under != nil ? 2 : 1, r, [])]) : box.shell(r)] } ?? []), own] + marks
            more.byPlace = false
            v.more = more
            add(v)
            // A line under it comes after what is next, and the one over a plain list after the first row.
            if let row = box as? RowBox {
                func made(_ l: CGRect) -> NSObject { onGlass ? row.shells(2, px(row.seen(l)), []) : row.shell(px(row.seen(l))) }
                let all = row.lines(row.frame, first: row.first, last: row.last, told: true).filter { $0.intersects(seen) }, over = all.filter { row.kind == .plain && $0.minY == row.frame.minY }
                out += over.map(made)
                lines += all.filter { !over.contains($0) }.map(made)
            }
        }
        return out + lines
    }
}
extension Box {
    private func only(_ f: (Box) -> Bool) -> Bool { f(self) || inside.count == 1 && inside[0].only(f) }
    /// A page of a tab, in views as large as the screen. A controller of UIKit's is in two of them less.
    func page(_ whole: CGRect) -> Voiced {
        let isKit = only { $0 is HostedBox }, all = spoken()
        // But for one thing that scrolls, what is on a page is in one more, which is as large as all that.
        let fills = all.count == 1 && all[0] is HostingScrollView
        let on = isKit || fills || all.isEmpty ? all : [shell(only { $0 is ScreenBox } ? whole : all.reduce(.null) { $0.union($1.asked) }, all, byPlace: true)]
        return shells(isKit ? 1 : 3, whole, [shell(whole, on, byPlace: true)])
    }
}
extension TabsBox {
    /// The page that shows and the row. What the row has no room for is in a stack of UIKit's.
    func shelled(_ tabs: [NSObject], _ r: CGRect) -> Voiced {
        let whole = canvas.map { $0.view.convert($0.view.bounds, to: nil) } ?? frame, box: Shells.Box = { self.shell($0, $1) }
        let page = own.env.told["stackName"] == nil ? own.page(whole) : shells(2, whole, own.spoken())
        let places = tabs.map { ($0 as? Voiced)?.more?.frame ?? $0.accessibilityFrame }, on = tabs.firstIndex { $0.accessibilityTraits.contains(.selected) }
        var inBar: [NSObject], from = r
        if isApart {
            // The tab to search in has a piece of glass of its own, and none of its row is under it while somebody searches.
            let n = isSeeking ? tabs.count : tabs.count - 1
            inBar = Shells.tabs(Array(tabs.prefix(n)), Array(places.prefix(n)), on: on.flatMap { $0 < n ? $0 : nil }, box)
            let place = isSeeking ? lies ? CGRect(x: r.maxX - 82, y: r.minY, width: 44, height: 44) : CGRect(x: r.maxX - 83, y: r.minY, width: 62, height: 62) : places[n]
            inBar.append(shell(place, isSeeking ? [] : Shells.tabs([tabs[n]], [place], on: nil, box)))
        } else {
            inBar = Shells.tabs(tabs, places, on: on, box)
            // One that doesn't stand apart has an empty place where it would.
            if !isSmall, places.count < 5, hasSearch { inBar.append(shell(CGRect(x: r.maxX - 76, y: r.minY + 7, width: 48, height: 48))) }
        }
        var bar: [NSObject] = [piece(.tabBar, String(system: "Tab Bar"), at: r, in: inBar)]
        var screen = own
        while isSeeking, !(screen is ScreenBox), screen.inside.count == 1 { screen = screen.inside[0] }
        if let b = (screen as? ScreenBox)?.beside { bar = b.frame.minY < r.minY ? b.all + bar : bar + b.all; from = CGRect(x: r.minX, y: b.frame.minY, width: r.width, height: r.maxY - b.frame.minY) }
        let over = accessory.map { [shells(3, seen($0.frame), $0.spoken())] } ?? []
        return shell(whole, [page, Shells.row(isSmall && !isSeeking ? bar + over : over + bar, from, whole, over: accessory != nil, isSmall: isSmall && !isSeeking && !(lies && isApart), high: isSeeking ? r.height : nil, box)])
    }
}
