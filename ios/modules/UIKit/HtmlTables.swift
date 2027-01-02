import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

// How wide the columns of a page's table are: as browsers have it that look at all cells first.

/// A column: how wide it has to be, how wide it likes to be, and what the page says of it, in points or as a part of the table.
nonisolated struct HtmlColumn {
    var least: CGFloat = 0, most: CGFloat = 0, fixed: CGFloat?, share: CGFloat?

    /// Cells in several columns make those wider, each by how wide it likes to be: first the ones that nobody has given a width.
    static func widen(_ all: inout [HtmlColumn], _ own: Range<Int>, _ cell: HtmlColumn, spacing: CGFloat) {
        var least = cell.least - spacing * CGFloat(own.count - 1), most = cell.most - spacing * CGFloat(own.count - 1)
        var sumLeast = own.reduce(0) { $0 + all[$1].least }, sumMost = own.reduce(0) { $0 + all[$1].most }
        let isLoose = own.contains { all[$0].fixed == nil && all[$0].share == nil }, wanted = most
        if let share = cell.share, !own.contains(where: { all[$0].share == nil && !isLoose }) {
            let said = own.reduce(0) { $0 + (all[$1].share ?? 0) }, rest = own.filter { all[$0].share == nil }
            if share > said { for i in rest { all[i].share = (share - said) / CGFloat(rest.count) } }
        }
        func isSet(_ i: Int) -> Bool { all[i].fixed.map { isLoose && $0 <= cell.least } ?? false }
        if least > sumLeast {
            var max = sumMost
            for i in own where isSet(i) { let now = Swift.max(all[i].least, all[i].fixed!); max -= all[i].most; sumLeast -= all[i].least; least -= now; all[i].least = now }
            for i in own where !isSet(i) && sumLeast < least {
                let now = min(all[i].least + least - sumLeast, Swift.max(all[i].least, max > 0 ? part(least * all[i].most / max) : least))
                max -= all[i].most; sumLeast -= all[i].least; least -= now; all[i].least = now
            }
        }
        if most > sumMost {
            for i in own { let now = Swift.max(all[i].most, i == own.upperBound - 1 ? most : sumMost > 0 ? part(most * all[i].most / sumMost) : wanted / CGFloat(own.count)); sumMost -= all[i].most; most -= now; all[i].most = now }
        }
        for i in own { all[i].most = Swift.max(all[i].most, all[i].least) }
    }
    /// Browsers count in parts of a sixty-fourth.
    static func part(_ x: CGFloat) -> CGFloat { (x * 64 + 0.0001).rounded(.down) / 64 }
    static func over(_ x: CGFloat) -> CGFloat { (x * 64 - 0.0001).rounded(.up) / 64 }

    /// How wide they like to be together, so that each has its part of it.
    static func whole(_ all: [HtmlColumn]) -> CGFloat {
        let sum = all.reduce(0) { $0 + $1.most }, shares = min(100, all.reduce(0) { $0 + ($1.share ?? 0) }), rest = all.reduce(0) { $0 + ($1.share == nil ? $1.most : 0) }
        return max(sum, all.reduce(0) { max($0, $1.share.map { s in s > 0 ? min(1e5, $1.most * 100 / s) : 0 } ?? 0) }, shares > 0 && rest > 0 ? min(1e5, rest * 100 / max(1, 100 - shares)) : 0)
    }
    /// The widths in so much room.
    static func widths(_ all: [HtmlColumn], _ room: CGFloat) -> [CGFloat] {
        var out = all.map(\.least), left = room - out.reduce(0, +)
        let shared = all.indices.filter { all[$0].share != nil }, fixed = all.indices.filter { all[$0].share == nil && all[$0].fixed != nil }, loose = all.indices.filter { all[$0].share == nil && all[$0].fixed == nil }
        func grow(_ i: Int, _ to: CGFloat) { left += out[i] - to; out[i] = to }
        if left > 0 { for i in shared { grow(i, max(all[i].least, room * all[i].share! / 100)) } }
        if left > 0 { for i in fixed where all[i].fixed! > out[i] { grow(i, all[i].fixed!) } }
        if left > 0, !loose.isEmpty {
            left += loose.reduce(0) { $0 + all[$1].least }
            var sum = loose.reduce(0) { $0 + all[$1].most }
            for i in loose { let w = max(out[i], sum > 0 ? left * all[i].most / sum : left / CGFloat(loose.count)); left -= w; sum -= all[i].most; out[i] = w }
        }
        if left > 0, !fixed.isEmpty {
            var sum = fixed.reduce(0) { $0 + all[$1].most }
            for i in fixed where sum > 0 { let w = left * all[i].most / sum; left -= w; sum -= all[i].most; out[i] += w }
        }
        if left > 0, !shared.isEmpty, case let said = shared.reduce(0, { $0 + all[$1].share! }), said > 0 {
            var sum = said
            for i in shared where sum > 0 { let w = left * all[i].share! / sum; left -= w; sum -= all[i].share!; out[i] += w }
        }
        if left > 0 { for (n, i) in all.indices.reversed().enumerated() { let w = left / CGFloat(all.count - n); left -= w; out[i] += w } }
        // What is too much is taken from those that have more than they need, in the same order.
        for some in [loose, fixed, shared] where left < 0 {
            var more = some.reduce(0) { $0 + out[$1] - all[$1].least }
            for i in some.reversed() where more > 0 { let own = out[i] - all[i].least, w = left * own / more; out[i] += w; left -= w; more -= own }
        }
        return out
    }
}

nonisolated extension HtmlText {
    private struct Cell { let node: HtmlNode, look: HtmlLook, row: Int, rows: Int, column: Int, columns: Int, ground: CGColor?, lies: NSTextBlock.VerticalAlignment }
    private struct Grid {
        var cells: [Cell] = [], columns: [HtmlColumn] = [], spacing: CGFloat = 0
        /// What the table itself and the spaces between its cells take.
        var around: CGFloat = 0
    }
    private func sides(_ l: HtmlLook) -> CGFloat { l.padding[1] + l.padding[3] + l.borders[1] + l.borders[3] }

    private func grid(_ n: HtmlNode, _ l: HtmlLook) -> Grid {
        var g = Grid(), rows: [(HtmlNode, HtmlLook, CGColor?)] = [], said: [CGFloat?] = []
        func find(_ n: HtmlNode, _ l: HtmlLook, _ ground: CGColor?) {
            for one in n.under where !one.name.isEmpty {
                let look = sheet.look(of: one, in: l)
                if one.name == "col" { for _ in 0..<max(1, one.values["span"].flatMap { Int($0) } ?? 1) { said.append(look.width ?? one.values["width"].flatMap { $0.hasSuffix("%") ? nil : HtmlSheet.length($0, l.size, bare: true) }) } }
                else if one.name == "colgroup" { find(one, look, nil) }
                else if look.display == "table-row" { rows.append((one, look, look.ground ?? ground)) }
                else if ["table-row-group", "table-header-group", "table-footer-group"].contains(look.display) { find(one, look, look.ground) }
            }
        }
        find(n, l, nil)
        g.spacing = l.collapses ? 0 : l.spacing ?? 2
        var taken: [Int: Int] = [:], spread: [(Range<Int>, HtmlColumn)] = []
        for (y, row) in rows.enumerated() {
            var x = 0
            for one in row.0.under where !one.name.isEmpty {
                let look = sheet.look(of: one, in: row.1)
                guard look.display == "table-cell" else { continue }
                while taken[x, default: 0] > y { x += 1 }
                let wide = max(1, min(1000, one.values["colspan"].flatMap { Int($0) } ?? 1)), high = max(1, min(rows.count - y, one.values["rowspan"].flatMap { Int($0) } ?? 1)), own = x..<x + wide
                for k in own { taken[k] = y + high }
                while g.columns.count < own.upperBound { g.columns.append(HtmlColumn(fixed: g.columns.count < said.count ? said[g.columns.count] : nil)) }
                let lies: NSTextBlock.VerticalAlignment = switch look.lies { case "top", "baseline", "text-top": .top; case "bottom", "text-bottom": .bottom; default: .middle }
                g.cells.append(Cell(node: one, look: look, row: y, rows: high, column: x, columns: wide, ground: look.ground ?? row.2, lies: lies))
                let inside = extent(of: one, look), side = sides(look), fixed = look.width ?? one.values["width"].flatMap { $0.hasSuffix("%") ? nil : HtmlSheet.length($0, look.size, bare: true) }
                let share = look.share ?? one.values["width"].flatMap { $0.hasSuffix("%") ? Double($0.dropLast()).map { CGFloat($0) } : nil }
                let c = HtmlColumn(least: inside.least + side, most: max(inside.least, fixed ?? inside.most) + side, fixed: fixed.map { $0 + side }, share: share)
                if wide == 1 {
                    g.columns[x].least = max(g.columns[x].least, c.least)
                    g.columns[x].most = max(g.columns[x].most, c.most)
                    if let w = c.fixed { g.columns[x].fixed = max(g.columns[x].fixed ?? 0, w) }
                    if let w = c.share { g.columns[x].share = max(g.columns[x].share ?? 0, w) }
                } else { spread.append((own, c)) }
                x += wide
            }
        }
        for (i, c) in g.columns.enumerated() { if let w = c.fixed { g.columns[i].most = max(c.most, w) } }
        for (own, c) in spread.sorted(by: { $0.0.count < $1.0.count }) { HtmlColumn.widen(&g.columns, own, c, spacing: g.spacing) }
        g.around = (l.collapses ? 0 : sides(l)) + g.spacing * CGFloat(g.columns.count + 1)
        return g
    }
    /// A table by what it has and by what the page says, in so much room.
    private func width(_ n: HtmlNode, _ l: HtmlLook, _ g: Grid, _ room: CGFloat) -> CGFloat {
        let said = l.width ?? l.share.map { $0 * room / 100 } ?? n.values["width"].flatMap { HtmlSheet.length($0, l.size, of: room, bare: true) }, least = g.columns.reduce(0) { $0 + $1.least } + g.around
        return max(least, said ?? min(room, HtmlColumn.whole(g.columns) + g.around))
    }
    /// The cells of a table that stands in so much room.
    func cells(_ n: HtmlNode, _ l: HtmlLook, _ room: CGFloat) -> [(HtmlNode, NSTextTableBlock)] {
        let g = grid(n, l)
        guard !g.cells.isEmpty else { return [] }
        let whole = width(n, l, g, room), widths = HtmlColumn.widths(g.columns, whole - g.around)
        var f = TableFrame(margin: l.margin, border: l.borders, padding: l.collapses ? [0, 0, 0, 0] : l.padding, inks: l.inks.map(UIColor.init(cgColor:)), ground: l.ground.map(UIColor.init(cgColor:)))
        if l.centres { f.margin[3] = max(0, HtmlColumn.part((room - whole) / 2)) }
        let table = NSTextTable(f, collapses: l.collapses)
        return g.cells.map { c in
            let outer = widths[c.column..<c.column + c.columns].reduce(0, +) + g.spacing * CGFloat(c.columns - 1), m = l.collapses ? 0 : l.spacing.map { $0 / 2 } ?? 0.5
            let own = TableFrame(margin: [m, m, m, m], border: c.look.borders, padding: c.look.padding, inks: c.look.inks.map(UIColor.init(cgColor:)), ground: c.ground.map(UIColor.init(cgColor:)))
            return (c.node, NSTextTableBlock(table, row: c.row, rows: c.rows, column: c.column, columns: c.columns, width: max(0, HtmlColumn.over(outer - sides(c.look))), frame: own, lies: c.lies))
        }
    }
    /// How wide what is in an element is: at least, where every line ends as soon as it may, and at most, where none ends by itself.
    private func extent(of n: HtmlNode, _ l: HtmlLook) -> (least: CGFloat, most: CGFloat) {
        var out: (least: CGFloat, most: CGFloat) = (0, 0), line = NSMutableAttributedString(), least: CGFloat = 0
        func measure(_ s: NSAttributedString) -> CGFloat { HtmlColumn.over(CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(s), nil, nil, nil))) }
        func end() {
            let s = line.string as NSString
            var to = s.length
            while to > 0, s.character(at: to - 1) == 32 { to -= 1 }
            if to > 0 { out.most = max(out.most, measure(line.attributedSubstring(from: NSRange(location: 0, length: to)))) }
            out.least = max(out.least, least)
            (line, least) = (NSMutableAttributedString(), 0)
        }
        func add(_ s: String, _ l: HtmlLook) {
            var a: [NSAttributedString.Key: Any] = [.font: Self.font(l)]
            if l.kern != 0 { a[.kern] = NSNumber(value: Double(l.kern)) }
            var t = "", isBlank = line.length == 0 || line.string.hasSuffix(" ")
            let keeps = if case .pre = l.space { true } else { false }
            for c in s.unicodeScalars {
                let blank = c == " " || c == "\n" || c == "\t" || c == "\r"
                if keeps { t.unicodeScalars.append(blank ? " " : c); continue }
                if blank, isBlank { continue }
                t.unicodeScalars.append(blank ? " " : c)
                isBlank = blank
            }
            if t.isEmpty { return }
            line.append(NSAttributedString(string: t, attributes: a))
            let bare = if case .normal = l.space { true } else { false }
            for w in bare ? t.split(separator: " ").map(String.init) : [t] { least = max(least, measure(NSAttributedString(string: w, attributes: a))) }
        }
        func go(_ n: HtmlNode, _ l: HtmlLook) {
            for one in n.under {
                if one.name.isEmpty { add(one.words, l); continue }
                let look = sheet.look(of: one, in: l)
                if look.display == "none" { continue }
                if one.name == "br" { end(); continue }
                if one.name == "img" {
                    let w = look.width ?? one.values["width"].flatMap { HtmlSheet.length($0, look.size, bare: true) } ?? 0
                    (out.least, out.most) = (max(out.least, w), max(out.most, w))
                    continue
                }
                if look.display == "table" || look.display == "inline-table" {
                    end()
                    let g = grid(one, look), low = g.columns.reduce(0) { $0 + $1.least } + g.around, side = look.margin[1] + look.margin[3], own = look.width ?? one.values["width"].flatMap { $0.hasSuffix("%") ? nil : HtmlSheet.length($0, look.size, bare: true) }
                    (out.least, out.most) = (max(out.least, max(low, own ?? 0) + side), max(out.most, max(low, own ?? HtmlColumn.whole(g.columns) + g.around) + side))
                    continue
                }
                if look.display.hasPrefix("inline") || look.display == "contents" { go(one, look); continue }
                end()
                let own = extent(of: one, look), side = sides(look) + look.margin[1] + look.margin[3]
                (out.least, out.most) = (max(out.least, (look.width ?? own.least) + side), max(out.most, (look.width ?? own.most) + side))
            }
        }
        go(n, l)
        end()
        return out
    }
}
