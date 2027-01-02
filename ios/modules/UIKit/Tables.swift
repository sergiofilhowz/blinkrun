import CoreGraphics
@_spi(Modules) import CoreText
@_spi(Modules) import QuartzCore

// Tables in a text: every cell has paragraphs of its own, whose style says which cell it is. No app makes them by hand, they come of pages and files.

/// What a table or a cell keeps free around what is in it, and how that looks: at its top, right, bottom and left.
nonisolated struct TableFrame {
    var margin: [CGFloat] = [0, 0, 0, 0], border: [CGFloat] = [0, 0, 0, 0], padding: [CGFloat] = [0, 0, 0, 0]
    var inks = [CGColor](repeating: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), count: 4), ground: CGColor?
    /// All three are a whole number of points together: the margin has what is added.
    func side(_ i: Int) -> CGFloat { (margin[i] + border[i] + padding[i]).rounded(.up) }
}
nonisolated extension TableFrame {
    /// From an archive, as numbers after each other.
    init(_ c: NSCoder) {
        self.init()
        let all = (c.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "frame") as? [NSNumber] ?? []).map { CGFloat(truncating: $0) }
        guard all.count == 28 || all.count == 32 else { return }
        (margin, border, padding) = (Array(all[0..<4]), Array(all[4..<8]), Array(all[8..<12]))
        func ink(_ i: Int) -> CGColor { CGColor(srgbRed: all[i], green: all[i + 1], blue: all[i + 2], alpha: all[i + 3]) }
        inks = stride(from: 12, to: 28, by: 4).map(ink)
        if all.count == 32 { ground = ink(28) }
    }
    func write(_ c: NSCoder) {
        let colors = (inks + (ground.map { [$0] } ?? [])).flatMap { one -> [CGFloat] in
            var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
            UIColor(cgColor: one).getRed(&r, green: &g, blue: &b, alpha: &a)
            return [r, g, b, a]
        }
        c.encode((margin + border + padding + colors).map { NSNumber(value: Double($0)) } as NSArray, forKey: "frame")
    }
}
nonisolated final class TextTable: NSObject, NSSecureCoding, @unchecked Sendable {
    static var supportsSecureCoding: Bool { true }
    /// `isEven`: all columns are as wide as each other, and the table as its room, whatever its cells say.
    var frame: TableFrame
    let collapses: Bool, isEven: Bool
    init(_ f: TableFrame, collapses c: Bool, isEven e: Bool = false) { (frame, collapses, isEven) = (f, c, e) }
    init?(coder c: NSCoder) { (frame, collapses, isEven) = (TableFrame(c), c.decodeBool(forKey: "collapses"), c.decodeBool(forKey: "even")) }
    func encode(with c: NSCoder) { frame.write(c); c.encode(collapses, forKey: "collapses"); c.encode(isEven, forKey: "even") }
}
nonisolated final class TextCell: NSObject, NSSecureCoding, @unchecked Sendable {
    static var supportsSecureCoding: Bool { true }
    enum Lies: Int { case top, middle, bottom }
    let table: TextTable, row: Int, rows: Int, column: Int, columns: Int, width: CGFloat, frame: TableFrame, lies: Lies
    init(_ t: TextTable, row: Int, rows: Int = 1, column: Int, columns: Int = 1, width w: CGFloat, frame f: TableFrame, lies l: Lies = .middle) {
        (table, self.row, self.rows, self.column, self.columns, width, frame, lies) = (t, row, rows, column, columns, w, f, l)
    }
    init?(coder c: NSCoder) {
        guard let t = c.decodeObject(of: TextTable.self, forKey: "table") else { return nil }
        (table, row, rows, column, columns) = (t, c.decodeInteger(forKey: "row"), max(1, c.decodeInteger(forKey: "rows")), c.decodeInteger(forKey: "column"), max(1, c.decodeInteger(forKey: "columns")))
        (width, frame, lies) = (CGFloat(c.decodeDouble(forKey: "width")), TableFrame(c), Lies(rawValue: c.decodeInteger(forKey: "lies")) ?? .middle)
    }
    func encode(with c: NSCoder) {
        c.encode(table, forKey: "table")
        for (k, v) in [("row", row), ("rows", rows), ("column", column), ("columns", columns), ("lies", lies.rawValue)] { c.encode(v, forKey: k) }
        c.encode(Double(width), forKey: "width")
        frame.write(c)
    }
    /// Cells whose borders are one have the one at their right and the one under them from their neighbour.
    func side(_ i: Int) -> CGFloat { table.collapses ? frame.padding[i] + (i == 0 || i == 3 ? frame.border[i] : 0) : frame.side(i) }
    var sides: CGFloat { side(1) + side(3) }
}

/// Lays out a text that has tables: what is between them as any other, and each cell as a text of its own.
@MainActor struct Tabling {
    /// What of a text is laid out by itself: its first unit, its lines, and where they are; `room` is how wide its rows are, if they have only a part of the container.
    struct Part { var at: Int, lines: TextLines, x: CGFloat, top: CGFloat, room: CGFloat? }
    /// How low some paragraphs go: their last line, what comes after that, and all of it.
    struct Below { var words: CGFloat, next: CGFloat, all: CGFloat }
    private struct Paragraph { let range: Range<Int>, cells: [TextCell] }

    private let text: NSAttributedString, paragraphs: [Paragraph], lay: (NSRange, CGFloat, Int) -> TextLines, isOlder: Bool, pad: CGFloat
    private(set) var parts: [Part] = [], boxes: [TextLines.Box] = []
    /// How many lines there may still be, and whether some had no place.
    private var left: Int, isLimited: Bool, isCut = false
    private var right: CGFloat = 0, high: CGFloat = 0

    init(_ t: NSAttributedString, _ way: TextLines.Way, atMost: Int, lay l: @escaping (NSRange, CGFloat, Int) -> TextLines) {
        (text, lay, isOlder, pad, left, isLimited) = (t, l, way.isOlder, way.pad, atMost, atMost > 0)
        let units = Array(t.string.utf16)
        var all: [Paragraph] = [], at = 0
        while at < units.count {
            var end = at
            while end < units.count, ![10, 13, 0x2029].contains(units[end]) { end += 1 }
            end = min(units.count, end + (end + 1 < units.count && units[end] == 13 && units[end + 1] == 10 ? 2 : 1))
            all.append(Paragraph(range: at..<end, cells: (t.attribute(.paragraphStyle, at: at, effectiveRange: nil) as? NSParagraphStyle)?.cells ?? []))
            at = end
        }
        paragraphs = all
    }

    mutating func all(_ width: CGFloat, _ way: TextLines.Way, _ ways: Ways?) -> TextLines {
        let units = Array(text.string.utf16), below = flow(paragraphs.indices, 0, 0, width, 0)
        // Under a table that is the last there is an empty line, as under any last line break.
        if let last = paragraphs.last, !last.cells.isEmpty, !isCut {
            var one = lay(NSRange(location: units.count - 1, length: 1), width, 0)
            one.keep(1..<one.lines.count)
            parts.append(Part(at: units.count - 1, lines: one, x: 0, top: below.next, room: nil))
        }
        // Words that are read from the right stand at the end of their room, and that is all of it.
        let isLeftward = width.isFinite && !isOlder && paragraphs.contains { !$0.cells.isEmpty && (ways?.level(ofParagraphAt: $0.range.lowerBound) ?? 0) & 1 == 1 }
        return TextLines(units, parts, ways, boxes: boxes, pad: pad, right: isLeftward ? max(right, width) : right, isCut: isCut)
    }
    /// Paragraphs under each other, in tables that are `deep` ones inside each other.
    private mutating func flow(_ all: Range<Int>, _ deep: Int, _ x: CGFloat, _ width: CGFloat, _ top: CGFloat) -> Below {
        var at = all.lowerBound, y = Below(words: top, next: top, all: top)
        while at < all.upperBound {
            var end = at + 1
            guard paragraphs[at].cells.count > deep else {
                while end < all.upperBound, paragraphs[end].cells.count <= deep { end += 1 }
                let r = paragraphs[at].range.lowerBound..<paragraphs[end - 1].range.upperBound, low = add(r, x, width, y.next, inCell: deep > 0, isLast: end == paragraphs.count && deep == 0)
                (y, at) = (Below(words: low.words, next: low.next, all: low.next), end)
                continue
            }
            let table = paragraphs[at].cells[deep].table
            while end < all.upperBound, paragraphs[end].cells.count > deep, paragraphs[end].cells[deep].table === table { end += 1 }
            y = self.table(at..<end, deep, x, width, y.all)
            // The older layout goes on right under the words of the last cell, whatever the table has there.
            if isOlder, end < all.upperBound, paragraphs[end].cells.count <= deep { y.next = y.words }
            at = end
        }
        return y
    }
    /// A text without tables. What ends in a line break has no empty line there, if more comes.
    private mutating func add(_ r: Range<Int>, _ x: CGFloat, _ width: CGFloat, _ top: CGFloat, inCell: Bool, isLast: Bool) -> (words: CGFloat, next: CGFloat) {
        if isLimited, left <= 0 { isCut = true; return (top, top) }
        var one = lay(NSRange(r), inCell ? max(1, width) : width, left)
        if !isLast, let last = one.lines.last, last.range.isEmpty, one.lines.count > 1 { one.keep(0..<one.lines.count - 1) }
        left -= one.lines.count
        if one.truncated { isCut = true }
        parts.append(Part(at: r.lowerBound, lines: one, x: x, top: top, room: inCell ? max(1, width) : nil))
        right = max(right, x + one.whole.width)
        guard let last = one.lines.last else { return (top, top) }
        return (top + last.top + last.height + last.gap - last.after, top + last.top + last.height + last.gap)
    }
    private mutating func table(_ r: Range<Int>, _ deep: Int, _ x: CGFloat, _ width: CGFloat, _ top: CGFloat) -> Below {
        var cells: [(cell: TextCell, range: Range<Int>)] = []
        for i in r { let c = paragraphs[i].cells[deep]; if let last = cells.last, last.cell === c { cells[cells.count - 1].range = last.range.lowerBound..<i + 1 } else { cells.append((c, i..<i + 1)) } }
        let table = cells[0].cell.table, f = table.frame
        // A column is as wide as its widest cell with what that keeps free, in whole points. Where that is too much, all give as much of it, but not of what is kept free.
        var columns = [CGFloat](repeating: 0, count: cells.reduce(0) { max($0, $1.cell.column + $1.cell.columns) }), free = columns
        func outer(_ c: TextCell) -> CGFloat { (c.width - 0.001).rounded(.up) + c.sides }
        for one in cells.map(\.cell) where one.columns == 1 { columns[one.column] = max(columns[one.column], outer(one)); free[one.column] = max(free[one.column], one.sides) }
        for one in cells.map(\.cell) where one.columns > 1 {
            let own = one.column..<one.column + one.columns, lacks = outer(one) - columns[own].reduce(0, +)
            if lacks > 0 { columns[own.upperBound - 1] += lacks }
        }
        if table.isEven {
            // Without an end to its room a column is as wide as what is in it.
            let most = width.isFinite ? (width / CGFloat(columns.count)).rounded(.down) : cells.reduce(0) { most, one in
                max(most, one.range.reduce(0) { max($0, lay(NSRange(paragraphs[$1].range), .infinity, 0).whole.width) }.rounded(.up) + one.cell.sides)
            }
            for i in columns.indices { columns[i] = most }
        }
        let whole = columns.reduce(0, +), room = width - f.side(1) - f.side(3)
        if whole > room, whole > 0 { for i in columns.indices { columns[i] = max(1, (columns[i] * room / whole - free[i]).rounded(.down)) + free[i] } }
        let wide = columns.reduce(0, +), from = x + (width.isFinite ? min(f.side(3), max(0, width - wide)) : f.side(3))
        // Each cell is laid out at the top first: where its words are is known once all of its row are there.
        var rows: [Int: (top: CGFloat, height: CGFloat)] = [:], laid: [(cell: TextCell, x: CGFloat, width: CGFloat, parts: Range<Int>, boxes: Range<Int>, height: CGFloat)] = []
        for (c, own) in cells {
            let left = from + columns[..<c.column].reduce(0, +) + c.side(3), room = max(1, columns[c.column..<c.column + c.columns].reduce(0, +) - c.sides), a = parts.count, b = boxes.count
            let low = flow(own, deep + 1, left, room, 0)
            laid.append((c, left, room, a..<parts.count, b..<boxes.count, low.words))
            for k in c.row..<c.row + c.rows where rows[k] == nil { rows[k] = (0, 0) }
            if c.rows == 1 { rows[c.row]!.height = max(rows[c.row]!.height, c.side(0) + low.words + c.side(2)) }
        }
        for one in laid where one.cell.rows > 1 {
            let c = one.cell, lacks = c.side(0) + one.height + c.side(2) - (c.row..<c.row + c.rows).reduce(0) { $0 + rows[$1]!.height }
            if lacks > 0 { rows[c.row + c.rows - 1]!.height += lacks }
        }
        var y = top + f.side(0), words = y
        for k in rows.keys.sorted() { rows[k]!.top = y; y += rows[k]!.height }
        if isLimited, isCut, laid.allSatisfy(\.parts.isEmpty) { return Below(words: top, next: top, all: top) }
        let edge = table.collapses ? laid.reduce(0) { max($0, $1.cell.frame.border[2]) } / 2 : 0, side = table.collapses ? laid.reduce(0) { max($0, $1.cell.frame.border[1]) } / 2 : 0
        let box = CGRect(x: from - f.padding[3] - f.border[3], y: top + f.margin[0], width: wide + side + f.padding[1] + f.padding[3] + f.border[1] + f.border[3], height: y + edge + f.padding[2] + f.border[2] - top - f.margin[0])
        // Of a border that cells have together half is outside, and at the top nobody counts that half.
        boxes.append(TextLines.Box(rect: box, whole: table.isEven ? nil : CGRect(x: box.minX - f.margin[3], y: top + edge, width: box.width + f.margin[1] + f.margin[3], height: box.maxY + f.margin[2] - top - edge), border: f.border, inks: f.inks, ground: f.ground, deep: 2 * deep))
        for one in laid {
            let c = one.cell, last = rows[c.row + c.rows - 1]!, first = rows[c.row]!.top + c.side(0), high = last.top + last.height - c.side(2) - first
            let down = first + (c.lies == .top ? 0 : c.lies == .middle ? (high - one.height) / 2 : high - one.height)
            words = down + one.height
            for i in one.parts { parts[i].top += down }
            for i in one.boxes { boxes[i].rect.origin.y += down; boxes[i].whole?.origin.y += down }
            let p = c.frame.padding, b = c.frame.border
            boxes.append(TextLines.Box(rect: CGRect(x: one.x - p[3] - b[3], y: first - p[0] - b[0], width: one.width + p[1] + p[3] + b[1] + b[3], height: high + p[0] + p[2] + b[0] + b[2]), border: b, inks: c.frame.inks, ground: c.frame.ground, deep: 2 * deep + 1))
        }
        if !table.isEven { right = max(right, from + wide + f.side(1) + side) }
        return Below(words: words, next: y + edge, all: y + edge + f.side(2))
    }
}

extension TextLines.Box {
    /// On whole px, and never less than there is.
    @MainActor func draw(at p: CGPoint, in ctx: CGContext) {
        let k = max(1, UITraitCollection.current.displayScale), r = rect.offsetBy(dx: p.x, dy: p.y)
        func fill(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ c: CGColor) {
            guard x2 > x, y2 > y else { return }
            let a = CGPoint(x: (x * k + 0.01).rounded(.down) / k, y: (y * k + 0.01).rounded(.down) / k)
            ctx.setFillColor(c)
            ctx.fill(CGRect(x: a.x, y: a.y, width: (x2 * k - 0.01).rounded(.up) / k - a.x, height: (y2 * k - 0.01).rounded(.up) / k - a.y))
        }
        ctx.saveGState()
        if let ground { fill(r.minX, r.minY, r.maxX, r.maxY, ground) }
        fill(r.minX, r.minY, r.maxX, r.minY + border[0], inks[0])
        fill(r.minX, r.maxY - border[2], r.maxX, r.maxY, inks[2])
        fill(r.minX, r.minY, r.minX + border[3], r.maxY, inks[3])
        fill(r.maxX - border[1], r.minY, r.maxX, r.maxY, inks[1])
        ctx.restoreGState()
    }
}
extension NSAttributedString {
    /// Whether some of it is in a table.
    func hasTable(in r: NSRange) -> Bool {
        var has = false
        enumerateAttribute(.paragraphStyle, in: NSIntersectionRange(r, NSRange(location: 0, length: length))) { v, _, stop in if (v as? NSParagraphStyle)?.cells.isEmpty == false { has = true; stop.pointee = true } }
        return has
    }
}
