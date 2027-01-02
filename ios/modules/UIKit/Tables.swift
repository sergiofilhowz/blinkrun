import CoreGraphics
@_spi(Modules) import CoreText
@_spi(Modules) import QuartzCore

// How tables in a text are laid out: every cell has paragraphs of its own, whose style says which cell it is.

/// Lays out a text that has tables: what is between them as any other, and each cell as a text of its own.
@MainActor struct Tabling {
    /// What of a text is laid out by itself: its first unit, its lines, and where they are; `room` is how wide its rows are, if they have only a part of the container.
    struct Part { var at: Int, lines: TextLines, x: CGFloat, top: CGFloat, room: CGFloat? }
    /// How low some paragraphs go: their last line, what comes after that, and all of it.
    struct Below { var words: CGFloat, next: CGFloat, all: CGFloat }
    private struct Paragraph { let range: Range<Int>, cells: [NSTextTableBlock] }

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
        var one = lay(NSRange(r), inCell ? max(0.001, width) : width, left)
        if !isLast, let last = one.lines.last, last.range.isEmpty, one.lines.count > 1 { one.keep(0..<one.lines.count - 1) }
        left -= one.lines.count
        if one.truncated { isCut = true }
        parts.append(Part(at: r.lowerBound, lines: one, x: x, top: top, room: inCell ? max(0.001, width) : nil))
        right = max(right, x + one.whole.width)
        guard let last = one.lines.last else { return (top, top) }
        return (top + last.top + last.height + last.gap - last.after, top + last.top + last.height + last.gap)
    }
    private mutating func table(_ r: Range<Int>, _ deep: Int, _ x: CGFloat, _ width: CGFloat, _ top: CGFloat) -> Below {
        var cells: [(cell: NSTextTableBlock, range: Range<Int>)] = []
        for i in r { let c = paragraphs[i].cells[deep]; if let last = cells.last, last.cell === c { cells[cells.count - 1].range = last.range.lowerBound..<i + 1 } else { cells.append((c, i..<i + 1)) } }
        let table = cells[0].cell.table, f = table.frame.within(width), own = width - f.side(1) - f.side(3), whole = min(own, table.size(.width, of: own) ?? .infinity), isEven = !table.isAlone && cells.allSatisfy { $0.cell.sizes[.width] == nil }
        for i in cells.indices { cells[i].cell = cells[i].cell.within(whole) }
        func wide(_ one: (cell: NSTextTableBlock, range: Range<Int>)) -> CGFloat { one.range.reduce(0) { max($0, lay(NSRange(paragraphs[$1].range), .infinity, 0).whole.width) } }
        // As wide as somebody said, with what it keeps free, in whole points. A block of which nobody said it has no width of its own, and then each letter stands in a line.
        func outer(_ c: NSTextTableBlock) -> CGFloat? {
            guard c.sizes[.width] != nil || table.isAlone else { return nil }
            var w = c.size(.width, of: whole) ?? 0
            if let most = c.size(.maximumWidth, of: whole) { w = min(w, most) }
            if let least = c.size(.minimumWidth, of: whole) { w = max(w, least) }
            return (w - 0.001).rounded(.up) + c.sides
        }
        // Each row stands by itself, beside what comes down into it from those above. Cells without a width have what the others leave, each as much for every column that it goes over.
        // Where all is too much, each gives as much of it, but not of what it keeps free.
        var spans = [(x: CGFloat, width: CGFloat)](repeating: (0, 0), count: cells.count), all: CGFloat = 0
        for k in Set(cells.map(\.cell.row)).sorted() {
            let here = cells.indices.filter { cells[$0].cell.row == k }, high = cells.indices.filter { cells[$0].cell.row < k && cells[$0].cell.row + cells[$0].cell.rows > k }, taken = high.reduce(0) { $0 + spans[$1].width }
            var said = here.map { outer(cells[$0].cell) }
            let open = here.indices.filter { said[$0] == nil }, parts = CGFloat(open.reduce(0) { $0 + cells[here[$1]].cell.columns }), rest = max(0, whole - taken - said.reduce(0) { $0 + ($1 ?? 0) })
            // Without an end to its room a column is as wide as what is in it.
            let most = whole.isFinite ? 0 : open.reduce(0) { max($0, wide(cells[here[$1]]).rounded(.up) + cells[here[$1]].cell.sides) }
            for i in open { let n = CGFloat(cells[here[i]].cell.columns); said[i] = whole.isFinite ? (rest * n / parts).rounded(.down) : most * n }
            let sum = said.reduce(0) { $0 + $1! }, room = whole - taken
            var x: CGFloat = 0
            for i in (here + high).sorted(by: { cells[$0].cell.column < cells[$1].cell.column }) {
                if let n = here.firstIndex(of: i) {
                    let free = cells[i].cell.sides, w = said[n]!
                    spans[i] = (x, sum > room && sum > 0 ? max(1, (w * room / sum - free).rounded(.down)) + free : max(w, free))
                }
                x = max(x, spans[i].x + spans[i].width)
            }
            all = max(all, x)
        }
        let from = x + (width.isFinite ? min(f.side(3), max(0, width - all)) : f.side(3))
        // Each cell is laid out at the top first: where its words are is known once all of its row are there.
        var rows: [Int: (top: CGFloat, height: CGFloat)] = [:], laid: [(cell: NSTextTableBlock, x: CGFloat, width: CGFloat, parts: Range<Int>, boxes: Range<Int>, height: CGFloat)] = []
        for ((c, own), span) in zip(cells, spans) {
            let left = from + span.x + c.side(3), room = max(table.isAlone ? 0.001 : 1, span.width - c.sides), a = parts.count, b = boxes.count
            let low = flow(own, deep + 1, left, room, 0)
            // No lower than it is to be, whatever is in it. Apple goes by a height, and not by the least or the most that somebody said.
            let high = max(low.words, c.size(.height, of: .infinity) ?? 0)
            laid.append((c, left, room, a..<parts.count, b..<boxes.count, low.words))
            for k in c.row..<c.row + c.rows where rows[k] == nil { rows[k] = (0, 0) }
            if c.rows == 1 { rows[c.row]!.height = max(rows[c.row]!.height, c.side(0) + high + c.side(2)) }
        }
        for one in laid where one.cell.rows > 1 {
            let c = one.cell, lacks = c.side(0) + one.height + c.side(2) - (c.row..<c.row + c.rows).reduce(0) { $0 + rows[$1]!.height }
            if lacks > 0 { rows[c.row + c.rows - 1]!.height += lacks }
        }
        var y = top + f.side(0), words = y
        for k in rows.keys.sorted() { rows[k]!.top = y; y += rows[k]!.height }
        if isLimited, isCut, laid.allSatisfy(\.parts.isEmpty) { return Below(words: top, next: top, all: top) }
        let edge = table.collapsesBorders ? laid.reduce(0) { max($0, $1.cell.frame.border[2]) } / 2 : 0, side = table.collapsesBorders ? laid.reduce(0) { max($0, $1.cell.frame.border[1]) } / 2 : 0
        let box = CGRect(x: from - f.padding[3] - f.border[3], y: top + f.margin[0], width: all + side + f.padding[1] + f.padding[3] + f.border[1] + f.border[3], height: y + edge + f.padding[2] + f.border[2] - top - f.margin[0])
        // One whose cells have neither widths nor borders of their own isn't counted but for its words.
        let isBare = isEven && table.collapsesBorders && f.border == [0, 0, 0, 0]
        // Of a border that cells have together half is outside, and at the top nobody counts that half.
        boxes.append(TextLines.Box(rect: box, whole: isBare ? nil : CGRect(x: box.minX - f.margin[3], y: top + edge, width: box.width + f.margin[1] + f.margin[3], height: box.maxY + f.margin[2] - top - edge), border: f.border, inks: f.inks, ground: f.ground, deep: 2 * deep))
        for one in laid {
            let c = one.cell, last = rows[c.row + c.rows - 1]!, first = rows[c.row]!.top + c.side(0), high = last.top + last.height - c.side(2) - first
            let down = first + (c.verticalAlignment == .top || c.verticalAlignment == .baseline ? 0 : c.verticalAlignment == .middle ? (high - one.height) / 2 : high - one.height)
            words = down + one.height + (c.column + c.columns < table.numberOfColumns ? c.side(2) : 0)
            for i in one.parts { parts[i].top += down }
            for i in one.boxes { boxes[i].rect.origin.y += down; boxes[i].whole?.origin.y += down }
            let p = c.frame.padding, b = c.frame.border
            boxes.append(TextLines.Box(rect: CGRect(x: one.x - p[3] - b[3], y: first - p[0] - b[0], width: one.width + p[1] + p[3] + b[1] + b[3], height: high + p[0] + p[2] + b[0] + b[2]), border: b, inks: c.frame.inks, ground: c.frame.ground, deep: 2 * deep + 1))
        }
        if !isBare { right = max(right, from + all + f.side(1) + side) }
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
        func ink(_ i: Int) -> CGColor { (inks[i] ?? .black).cgColor }
        ctx.saveGState()
        if let ground { fill(r.minX, r.minY, r.maxX, r.maxY, ground.cgColor) }
        fill(r.minX, r.minY, r.maxX, r.minY + border[0], ink(0))
        fill(r.minX, r.maxY - border[2], r.maxX, r.maxY, ink(2))
        fill(r.minX, r.minY, r.minX + border[3], r.maxY, ink(3))
        fill(r.maxX - border[1], r.minY, r.maxX, r.maxY, ink(1))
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
