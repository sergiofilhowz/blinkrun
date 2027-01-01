import CoreGraphics
@_spi(Modules) import CoreText
@_spi(Modules) import QuartzCore

// The lines of a text: where each one breaks, how long it is and where it sits.

@_spi(Modules) public nonisolated struct TextLines: @unchecked Sendable {
    /// Letters one after the other that are written alike. `room` is what a picture among the letters takes.
    public struct Run {
        public var count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect?
        /// Another font, whose letters a line is high enough for.
        public var tall: CTFont?
        /// The language that words are cut in, and whether a word is that is too long for a line of its own though no paragraph asks for it.
        public var language: String?, hyphenates = false
        public init(count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect? = nil, tall: CTFont? = nil, language: String? = nil, hyphenates: Bool = false) { (self.count, self.font, self.kern, self.lift, self.room, self.tall, self.language, self.hyphenates) = (count, font, kern, lift, room, tall, language, hyphenates) }
    }
    /// `width` is without the spaces it was broken at, `full` with them. `hyphen` is where the one stands that a cut word ends in; `ending` how a paragraph ends
    /// that has one line because its style says so.
    public struct Line { public var range: Range<Int>, x: CGFloat = 0, top: CGFloat, height: CGFloat, ascent: CGFloat, descent: CGFloat, width: CGFloat, below: CGFloat, gap: CGFloat, full: CGFloat, space: Space?, hyphen: CGFloat?, ending: NSLineBreakMode?; public var baseline: CGFloat { top + height - below } }
    /// A part of a row that no shape is in, from one x to another.
    public struct Space { public var from: CGFloat, to: CGFloat; public init(from: CGFloat, to: CGFloat) { (self.from, self.to) = (from, to) } }
    /// How high a text says that its lines are, whatever its fonts do: so many points, or so many times the size of the letters and so much more.
    public enum Pitch { case exact(CGFloat), sizes(CGFloat, more: CGFloat) }
    public struct Way {
        public var width = CGFloat.infinity, lines = 0, spacing: CGFloat = 0, multiple: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, before: CGFloat = 0, after: CGFloat = 0, start: UInt32 = 0, byLetter = false, alignment = NSTextAlignment.natural, pitch: Pitch?
        /// Where text may be around shapes: for a row at so much from the top and so high, the first place from there on where there is room, and its spaces.
        public var around: ((_ top: CGFloat, _ height: CGFloat) -> (top: CGFloat, spaces: [Space]))?
        /// What each space keeps free at both its ends, and whether a row may have the end of a paragraph and the next one.
        public var pad: CGFloat = 0, sharesRows = false
        /// Whether a paragraph that is read from the right stands there, as where one writes. Words that are only shown stand where others do.
        public var sides = false
        /// Where letters after a tab stand: at the next of these places, or after the last of them at so many times a width.
        public var stops: [(at: CGFloat, alignment: NSTextAlignment, ends: CharacterSet?)] = Self.usual, interval: CGFloat = 0
        /// How much of a line has words when the next one isn't cut in two, for paragraphs that don't say it themselves and for this one.
        public var usualHyphens: CGFloat = 0, hyphens: CGFloat = 0
        public var strategy: NSParagraphStyle.LineBreakStrategy = []
        /// What a paragraph of one line ends in that had more. Labels have a mode of their own, and break lines by `standard` where no style says.
        public var ending: NSLineBreakMode?, isLabel = false
        /// What somebody says of a line that isn't the style's: whether it may end before a letter, by a word or with a hyphen, and what is under it
        /// and, of the first and the last line of a paragraph, over it and under it.
        public var mayEnd: ((Int, Bool) -> Bool)?, gaps: ((Range<Int>, CGRect) -> (line: CGFloat?, before: CGFloat?, after: CGFloat?))?
        /// As TextKit 2 does it, and not the old one: a blank that doesn't fit begins the next line where lines end at any letter.
        public var isNewer = false
        private static let usual = (1...12).map { (CGFloat($0) * 28, NSTextAlignment.left, CharacterSet?.none) }
        public init() {}
        public init(_ p: NSParagraphStyle?) {
            guard let p else { return }
            (spacing, multiple, least, most, first, head, tail, before, after, alignment) = (p.lineSpacing, p.lineHeightMultiple, p.minimumLineHeight, p.maximumLineHeight, p.firstLineHeadIndent, p.headIndent, p.tailIndent, p.paragraphSpacingBefore, p.paragraphSpacing, p.alignment)
            byLetter = p.lineBreakMode == .byCharWrapping
            start = p.baseWritingDirection == .rightToLeft ? 2 : p.baseWritingDirection == .leftToRight ? 1 : 0
            (interval, strategy, hyphens) = (p.defaultTabInterval, p.lineBreakStrategy, p.usesDefaultHyphenation ? 1 : CGFloat(p.hyphenationFactor))
            ending = [.byWordWrapping, .byCharWrapping].contains(p.lineBreakMode) ? nil : p.lineBreakMode
            if let own = p.ownTabs { stops = own.map { ($0.location, $0.alignment, $0.options[.columnTerminators] as? CharacterSet) }.sorted { $0.0 < $1.0 } }
        }
        /// As a paragraph says that isn't the first, in the same room.
        func of(_ p: NSParagraphStyle?) -> Way {
            var w = Way(p)
            (w.width, w.lines, w.pitch, w.around, w.pad, w.sharesRows, w.sides, w.isLabel, w.isNewer, w.usualHyphens, w.mayEnd, w.gaps) = (width, lines, pitch, around, pad, sharesRows, sides, isLabel, isNewer, usualHyphens, mayEnd, gaps)
            if w.hyphens == 0 { w.hyphens = usualHyphens }
            if isLabel { w.ending = nil; if p == nil { w.strategy = .standard } }
            return w
        }
    }
    public private(set) var lines: [Line] = [], truncated = false, size = CGSize.zero
    /// How wide it is with the spaces that lines were broken at.
    public private(set) var wide: CGFloat = 0
    public var whole: CGSize { CGSize(width: max(wide, size.width), height: size.height) }
    /// Where each UTF-16 unit starts, from the start of its line; and one more, for the end. What goes to the left has its left end there.
    public private(set) var pens: [CGFloat] = []
    public private(set) var advances: [CGFloat]
    /// Which way the letters go, where some go to the left.
    public private(set) var ways: Ways?
    /// Of such a text, the units that end a line.
    private var ends: Set<Int> = []

    /// `styles` has how paragraphs are laid out that start before each of these places, if not all are as `way` says.
    public init(_ units: [UInt16], _ runs: [Run], _ way: Way, hidden: [Bool]? = nil, styles: [(end: Int, way: Way)] = []) {
        var way = way
        /// The place among the styles of the one that holds where a paragraph starts.
        func styled(_ i: Int) -> Int { var (low, high) = (0, styles.count - 1); while low < high { let mid = (low + high) / 2; if styles[mid].end > i { high = mid } else { low = mid + 1 } }; return low }
        ways = styles.isEmpty ? Ways(units, way: way.start) : Ways(units, ways: { styles[styled($0)].way.start }, turned: styles.contains { $0.way.start == 2 })
        advances = Self.advances(units, runs, ways)
        if let hidden { for i in units.indices where hidden[i] { advances[i] = 0 } }
        pens = [CGFloat](repeating: 0, count: units.count + 1)
        var fonts: [(end: Int, ascent: CGFloat, descent: CGFloat, leading: CGFloat, size: CGFloat)] = [], end = 0
        for r in runs { end += r.count; let f = r.tall ?? r.font; fonts.append((end, max(f.ascentOfFile + r.lift, r.room.map { $0.maxY } ?? 0), max(f.descentOfFile - r.lift, r.room.map { -$0.minY } ?? 0), f.leadingOfFile, f.size)) }
        var at = 0, start = 0, top: CGFloat = 0, widest: CGFloat = 0, run = 0, fresh = true, room = CGFloat.infinity, row: [Space] = [], rowTop: CGFloat = 0, bottom: CGFloat = 0
        /// How each line lies in its room, whose right end is at `edge`.
        var lying: [(alignment: NSTextAlignment, edge: CGFloat, last: Bool)] = []
        func close(_ from: Int, _ to: Int, _ width: CGFloat, _ indent: CGFloat, last: Bool, cut: Bool = false, hyphen: CGFloat? = nil, ending: NSLineBreakMode? = nil) {
            var end = to
            while last, end > from, units[end - 1] == 10 || units[end - 1] == 13 { end -= 1 }
            let more = cut || end == from ? width : max(width, pens[end])
            // Of several lines, the blanks at the end of a paragraph count for nothing; those of the only line count as its letters do.
            wide = max(wide, min(way.width, indent + (last && !(from == 0 && end == units.count) ? width : more)))
            while run < fonts.count - 1, fonts[run].end <= from { run += 1 }
            var (up, down, lead, size): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, fonts.isEmpty ? 0 : -.infinity, 0), i = run
            while i < fonts.count { up = max(up, fonts[i].ascent); down = max(down, fonts[i].descent); lead = max(lead, fonts[i].leading); size = max(size, fonts[i].size); if fonts[i].end >= to { break }; i += 1 }
            var h = up + down, below = down
            if way.multiple > 0 { h *= way.multiple }
            if way.least > 0 { h = max(h, way.least) }
            if way.most > 0 { h = min(h, way.most) }
            // The letters stand as far from the top as they are large, and what is under them gets smaller or larger.
            if let pitch = way.pitch {
                switch pitch { case .exact(let p): h = p; case .sizes(let k, let more): h = k * size + more }
                (below, lead) = (h - size, 0)
            }
            let said = way.gaps?(from..<to, CGRect(x: way.pad, y: top, width: way.width, height: h))
            if fresh, from > 0 { top += said?.before ?? way.before }
            // What a paragraph says is between its lines takes the place of what the font does.
            let gap = said?.line ?? (way.spacing > 0 ? max(lead, way.spacing) : lead) + (last ? said?.after ?? way.after : 0)
            lines.append(Line(range: from..<to, x: indent + (row.first?.from ?? 0), top: top, height: h, ascent: up, descent: down, width: width, below: below, gap: gap, full: max(width, min(more, room)), space: row.first, hyphen: hyphen, ending: ending))
            lying.append((way.alignment, (row.first?.from ?? 0) + indent + room - 0.001, last))
            widest = max(widest, lines.last!.x + width)
            bottom = max(bottom, top + h)
            rowTop = max(rowTop, top + h + gap)
            if row.count > 1, way.sharesRows || !last { row.removeFirst(); return }
            (top, row, rowTop) = (rowTop, [], 0)
        }
        /// As high as the letters at a place are, before it is known what else the row has.
        func height(_ i: Int) -> CGFloat { let f = fonts.first { $0.end > i } ?? fonts.last; return f.map { $0.ascent + $0.descent } ?? 0 }
        func begin() { if let around = way.around, row.isEmpty { (top, row) = around(top, height(at)) } }
        let n = units.count, may = (styles.isEmpty ? way.byLetter : styles.allSatisfy { $0.way.byLetter }) || way.width == .infinity && way.around == nil ? [] : Breaks.all(units)
        /// The last place before `i` where the word at `from` may be cut with a hyphen that there is still room for, and how wide the hyphen is.
        func cut(_ from: Int, _ i: Int, asked: Bool) -> (at: Int, width: CGFloat)? {
            guard ways == nil, !may.isEmpty, from < n, let run = one(at: from), asked || run.hyphenates || one(at: start)?.hyphenates == true else { return nil }
            var end = from + 1
            while end < n, !may[end] || units[end - 1] == 0xAD, ![9, 10, 13, 0x20, 0x2028, 0x2029].contains(units[end]) { end += 1 }
            let cuts = run.language.flatMap { Breaks.hyphens(Array(units[from..<end]), $0) } ?? []
            for k in stride(from: min(i, end - 1), to: from, by: -1) where units[k - 1] == 0xAD || !cuts.isEmpty && cuts[k - from] && way.mayEnd?(k, true) != false {
                let w = sign(k)
                if pens[k] + w <= room { return (k, w) }
            }
            return nil
        }
        /// How wide the hyphen is that would stand before the unit at `k`.
        func sign(_ k: Int) -> CGFloat { one(at: k - 1).map { $0.font.advance(0x2D) + $0.font.kern(UInt32(units[k - 1]), 0x2D) + $0.kern } ?? 0 }
        func one(at i: Int) -> Run? { var end = 0; return runs.first { end += $0.count; return i < end } }
        /// Where the letters begin after the tab at `i`, for a pen at so much from the edge that tabs are counted from.
        func tab(_ i: Int, _ pen: CGFloat) -> CGFloat {
            guard let stop = way.stops.first(where: { $0.at > pen + 0.01 }) else {
                let step = way.interval > 0 ? way.interval : 28
                return (pen / step + 1).rounded(.down) * step
            }
            guard stop.alignment == .right || stop.alignment == .center else { return stop.at }
            // As much as comes before the next tab ends there, or has its middle there; numbers meet at their point.
            var wide: CGFloat = 0, k = i + 1
            while k < n, ![9, 10, 13, 0x2028, 0x2029].contains(units[k]), !(stop.ends.flatMap { s in UnicodeScalar(units[k]).map(s.contains) } ?? false) { wide += advances[k]; k += 1 }
            return max(pen, stop.at - (stop.alignment == .center ? wide / 2 : wide))
        }
        /// What there was before the first line of a paragraph, for the case that it is to end earlier.
        var before: (at: Int, spot: Int, top: CGFloat, widest: CGFloat, wide: CGFloat, rowTop: CGFloat, bottom: CGFloat, run: Int)?, first = 0, pushed = -1
        /// A last word alone under one line gets the word before it for company. Takes the first line back, and says where it ends then.
        func pushes(_ from: Int, _ to: Int) -> Int? {
            guard way.strategy.contains(.pushOut), lines.count == first + 1, let b = before, pushed != b.at, way.around == nil, !may.isEmpty, from < to, !(from + 1..<max(from + 1, to)).contains(where: { may[$0] && breaks($0) }) else { return nil }
            guard let end = (b.at + 1..<max(b.at + 1, b.spot)).last(where: { may[$0] && breaks($0) }), pens[b.spot] - pens[end] + pens[to] <= room else { return nil }
            (top, widest, wide, rowTop, bottom, run, row, fresh) = (b.top, b.widest, b.wide, b.rowTop, b.bottom, b.run, [], true)
            lines.removeLast(); lying.removeLast()
            return end
        }
        /// Words of Korean stay whole where a paragraph says so.
        func breaks(_ i: Int) -> Bool {
            func korean(_ u: UInt16) -> Bool { u >= 0x1100 && ((0xAC00...0xD7FB).contains(u) || (0x1100...0x11FF).contains(u) || (0xA960...0xA97C).contains(u)) }
            return !(way.strategy.contains(.hangulWordPriority) && korean(units[i]) && korean(units[i - 1]))
        }
        var least = -1
        while true {
            // One line: as many letters as fit, back to the last place where it may break.
            if fresh, !styles.isEmpty { way = styles[styled(at)].way }
            begin()
            let indent = fresh ? way.first : way.head, whole = row.first.map { $0.to - $0.from - 2 * way.pad } ?? way.width
            room = (way.tail <= 0 ? whole + way.tail : min(way.tail, whole)) - indent + 0.001
            var pen: CGFloat = 0, i = at, seen: CGFloat = 0, spot = -1, spotWidth: CGFloat = 0, soft = -1, ended = false, wrapped = false
            if fresh { (first, start) = (lines.count, at) }
            while i < n {
                let c = units[i]
                pens[i] = pen
                if c == 10 || c == 0x2029 || c == 13 || c == 0x2028 { ended = true; break }
                if c == 9 { let to = tab(i, indent + pen) - indent; advances[i] = to - pen; pen = to; i += 1; spot = i; spotWidth = seen; continue }
                pen += advances[i]
                let blank = c == 0x20 && !(way.byLetter && way.isNewer)
                if !blank {
                    if pen > room, i > at { wrapped = true; break }
                    seen = pen
                }
                i += 1
                // A soft hyphen ends a line where there is room for the hyphen that is seen then.
                if c == 0xAD, i < may.count, !way.byLetter { if pen + sign(i) <= room { soft = i }; continue }
                if i < may.count, !way.byLetter, may[i], breaks(i) { spot = i; spotWidth = seen; if i == least { wrapped = true; pens[i] = pen; break } }
            }
            if wrapped, let mode = way.ending {
                // A paragraph of one line, whatever it has.
                var end = i
                while end < n, ![10, 13, 0x2028, 0x2029].contains(units[end]) { pens[end] = pen; end += 1 }
                if end < n { pens[end] = pen; end += units[end] == 13 && end + 1 < n && units[end + 1] == 10 ? 2 : 1 }
                let dots = mode == .byClipping ? 0 : one(at: i)?.font.advance(0x2026) ?? 0
                var w = pen - advances[i], to = i
                while to > at, w + dots > room { to -= 1; w -= advances[to] }
                close(at, end, mode == .byClipping ? room : w + dots, indent, last: true, cut: true, ending: mode)
                let more = end < n, line = end == n && [10, 13, 0x2028, 0x2029].contains(units[n - 1])
                (at, fresh) = (end, true)
                if more { continue }
                if line { begin(); close(at, at, 0, way.first, last: true) }
                break
            }
            if !wrapped { pens[i] = pen }
            if way.lines > 0, lines.count == way.lines - 1, wrapped || (ended && i + 1 < n) {
                // The last line there is room for: what is left out ends in "…".
                truncated = true
                let font = runs.last?.font, dots = font?.advance(0x2026) ?? 0
                var w = wrapped ? pen - advances[i] : seen, to = i
                while wrapped, to > at, w + dots > room { to -= 1; w -= advances[to] }
                close(at, n, min(room, w + dots), indent, last: true, cut: true)
                break
            }
            if wrapped, spot > at, let asks = way.mayEnd, !may.isEmpty, !asks(spot, false), let k = (at + 1..<spot).last(where: { may[$0] && breaks($0) && asks($0, false) }) {
                // Somebody wants the line to end earlier.
                var end = k
                while end > at, units[end - 1] == 0x20 { end -= 1 }
                (spot, spotWidth) = (k, pens[end])
            }
            if wrapped {
                let asked = way.hyphens > 0 || soft > max(spot, at), sparse = asked && spot > at && spot != least && (soft > spot || pens[spot] < way.hyphens * room)
                if fresh { before = spot > at && !sparse ? (at, spot, top, widest, wide, rowTop, bottom, run) : nil }
                least = -1
                if let c = spot <= at || sparse ? cut(spot > at ? spot : at, i, asked: asked) : nil { close(at, c.at, pens[c.at] + c.width, indent, last: false, hyphen: pens[c.at]); at = c.at }
                else if spot > at { close(at, spot, spotWidth, indent, last: false); at = spot }
                else { while i < n, i > at, advances[i] == 0 { i -= 1 }; i = max(i, at + 1); close(at, i, seen, indent, last: false); at = i }
                fresh = false
                continue
            }
            if let end = pushes(at, i) { at = before!.at; pushed = at; least = end; continue }
            if ended { let two = units[i] == 13 && i + 1 < n && units[i + 1] == 10; close(at, i + (two ? 2 : 1), seen, indent, last: true); at = i + (two ? 2 : 1); fresh = true; if at < n { continue }; begin(); close(at, at, 0, way.first, last: true); break }
            close(at, n, seen, indent, last: true)
            break
        }
        for (i, one) in lying.enumerated() where one.alignment == .justified && !one.last && way.width.isFinite { spread(i, to: one.edge, units) }
        if ways != nil { ends = Set(units.indices.filter { [10, 13, 0x2028, 0x2029].contains(units[$0]) }); for one in lines where !(truncated && one.range.upperBound == n) { turn(one, units) } }
        size = CGSize(width: widest, height: bottom)
        for (i, one) in lying.enumerated() {
            let rest = one.alignment == .center ? 0.5 : one.alignment == .right || way.sides && (one.alignment == .natural || one.alignment == .justified && one.last) && ways != nil && ways!.level(ofParagraphAt: lines[i].range.lowerBound) & 1 == 1 ? 1 : CGFloat(0)
            if rest > 0 { lines[i].x += ((way.width.isFinite ? one.edge : widest) - lines[i].x - lines[i].width) * rest }
        }
    }
    /// A line of a justified paragraph fills its room: its blanks take what is left.
    private mutating func spread(_ i: Int, to edge: CGFloat, _ units: [UInt16]) {
        let line = lines[i], rest = edge - line.x - line.width
        var end = line.range.upperBound
        while end > line.range.lowerBound, units[end - 1] == 0x20 { end -= 1 }
        // What is before a tab stays where it is.
        let from = units[line.range.lowerBound..<end].lastIndex(of: 9).map { $0 + 1 } ?? line.range.lowerBound, blanks = (from..<end).filter { units[$0] == 0x20 }
        guard rest > 0, !blanks.isEmpty else { return }
        for b in blanks { advances[b] += rest / CGFloat(blanks.count) }
        var pen = pens[from]
        for k in from..<line.range.upperBound { pens[k] = pen; pen += advances[k] }
        lines[i].width += rest
        lines[i].full = max(lines[i].width, min(line.full + rest, edge - line.x))
        if let h = line.hyphen { lines[i].hyphen = h + rest }
    }

    /// Puts the letters of a line where they are seen. The spaces that it was broken at are past its end, which may be the left one.
    private mutating func turn(_ line: Line, _ units: [UInt16]) {
        guard let ways else { return }
        var end = line.range.upperBound
        while end > line.range.lowerBound, [10, 13, 0x20, 0x2028, 0x2029].contains(units[end - 1]) { end -= 1 }
        var x: CGFloat = 0
        func put(_ r: Range<Int>, leftward: Bool) {
            guard leftward else { for i in r { pens[i] = x; x += advances[i] }; return }
            let from = x
            for i in r { x += advances[i] }
            var at = x
            for i in r { at -= advances[i]; pens[i] = at }
            x = max(from, x)
        }
        for r in ways.seen(line.range.lowerBound..<end) { put(r, leftward: ways.isLeftward(r.lowerBound)) }
        guard end < line.range.upperBound else { return }
        if ways.level(ofParagraphAt: line.range.lowerBound) & 1 == 0 { put(end..<line.range.upperBound, leftward: false); return }
        x = 0
        for i in end..<line.range.upperBound { x -= advances[i]; pens[i] = x }
    }
    /// The parts of a stretch of one line that go the same way, each with its left and its right end.
    public func parts(_ r: Range<Int>) -> [(range: Range<Int>, from: CGFloat, to: CGFloat)] {
        guard let ways, !r.isEmpty else { return [] }
        var out: [(range: Range<Int>, from: CGFloat, to: CGFloat)] = [], at = r.lowerBound
        while at < r.upperBound {
            var end = at + 1
            while end < r.upperBound, ways.levels[end] == ways.levels[at] { end += 1 }
            out.append((at..<end, (at..<end).reduce(CGFloat.infinity) { min($0, pens[$1]) }, (at..<end).reduce(-CGFloat.infinity) { max($0, pens[$1] + advances[$1]) }))
            at = end
        }
        return out
    }
    /// Where the caret is before the unit at `i` of a line: at the end where a letter is read from.
    public func caret(_ i: Int, in line: Line) -> CGFloat {
        guard let ways else { return i == line.range.lowerBound ? 0 : pens[min(i, pens.count - 1)] }
        guard !line.range.isEmpty else { return 0 }
        func after(_ i: Int) -> CGFloat { ways.isLeftward(i) ? pens[i] : pens[i] + advances[i] }
        // Between two that go different ways it stays with the one that goes as the line does; what ends a line isn't seen.
        if i > line.range.lowerBound, i == line.range.upperBound || ends.contains(i) || ways.levels[i - 1] < ways.levels[i] { return after(i - 1) }
        return i < line.range.upperBound && ways.isLeftward(i) ? pens[i] + advances[i] : pens[i]
    }

    /// The same lines, each put in a width: 0 at its start, 0.5 in the middle, 1 at its end. They were broken for `room`, past whose end no blank is seen.
    public func aligned(_ width: CGFloat, _ at: CGFloat, room: CGFloat? = nil) -> Self {
        guard at > 0 else { return self }
        var l = self
        for i in l.lines.indices { let one = l.lines[i]; l.lines[i].x = (width - one.width) * at; if let room, room.isFinite { l.lines[i].full = max(one.width, min(one.full, one.width + (room - one.width) * (1 - at))) } }
        return l
    }
    fileprivate func lean(to end: Int) -> Self {
        var l = self
        (l.pens, l.advances) = ([], [])
        if truncated, let last = l.lines.last { l.lines[l.lines.count - 1].range = last.range.lowerBound..<end }
        return l
    }
    static func advances(_ given: [UInt16], _ runs: [Run], _ ways: Ways? = nil) -> [CGFloat] {
        var units = given, out = [CGFloat](repeating: 0, count: units.count), at = 0, after = false, flag = false
        for run in runs {
            let end = min(units.count, at + run.count), kerned = run.room == nil
            if kerned { units = run.font.composed(units, at..<end) }
            let joined = run.room == nil ? run.font.joined(units[at..<end], spaced: run.kern != 0, ways) : [], arabic = ways == nil || run.room != nil ? [:] : run.font.arabic(units, at..<end)
            var last: Int?
            while at < end {
                let c = units[at]
                if let room = run.room { out[at] = room.width; at += 1; continue }
                if c == CTFont.taken { at += 1; continue }
                if let w = arabic[at] { out[at] = w == 0 ? 0 : w + run.kern; (last, after, flag) = (nil, false, false); at += 1; continue }
                if c & 0xFC00 == 0xD800, at + 1 < units.count, units[at + 1] & 0xFC00 == 0xDC00 {
                    let letter = 0x10000 + (UInt32(c & 0x3FF) << 10 | UInt32(units[at + 1] & 0x3FF)), pair = (0x1F1E6...0x1F1FF).contains(letter)
                    out[at] = after || pair && flag ? 0 : run.font.advance(letter) + run.kern
                    flag = pair && !flag; after = false; at += 2; last = nil
                    continue
                }
                let w = run.font.advance(UInt32(c), then: at + 1 < units.count ? UInt32(units[at + 1]) : 0)
                out[at] = after ? 0 : w == 0 ? 0 : w + run.kern
                if kerned, let last { out[last] += run.font.kern(UInt32(units[last]), UInt32(c)) }
                last = at
                after = c == 0x200D; flag = false; at += 1
            }
            for j in joined { for (i, w) in zip(j.range, j.advances) { out[i] = w == 0 ? 0 : w + run.kern } }
        }
        return out
    }
}

/// How high SwiftUI says that lines are, among what letters say of themselves.
@_spi(Modules) public final class HeldPitch: @unchecked Sendable { let pitch: TextLines.Pitch; public init(_ p: TextLines.Pitch) { pitch = p } }
extension NSAttributedString.Key {
    @_spi(Modules) public static let pitch = NSAttributedString.Key("BlinkrunPitch")
    /// The language whose hyphens words have that don't fit in a line; and the font whose letters a line has room for though these are smaller.
    @_spi(Modules) public static let language = NSAttributedString.Key("NSLanguage"), tall = NSAttributedString.Key("BlinkrunTall")
}

extension NSAttributedString {
    /// Its lines, for who only wants to know how large they are: where each letter is isn't kept, and of a long text no more is measured than
    /// the lines it may have can hold.
    @_spi(Modules) @MainActor public func measured(width: CGFloat, atMost: Int, font usual: CTFont) -> TextLines {
        var many = atMost > 0 && width.isFinite ? 4096 * min(atMost, length) : length
        while many < length {
            let l = attributedSubstring(from: NSRange(location: 0, length: many)).lines(width: width, atMost: atMost, font: usual)
            if l.truncated { return l.lean(to: length) }
            many *= 4
        }
        return lines(width: width, atMost: atMost, font: usual).lean(to: length)
    }
    /// The language whose hyphens words have that say none.
    @MainActor private static let spoken = Locale.preferredLanguages.first ?? "en"
    /// The lines of this text in a width, by what its letters say of themselves.
    @_spi(Modules) @MainActor public func lines(width: CGFloat = .infinity, atMost: Int = 0, font usual: CTFont = .systemFont(ofSize: 12), hidden: [Bool]? = nil, _ more: (inout TextLines.Way) -> Void = { _ in }) -> TextLines {
        let units = Array(string.utf16)
        var runs: [TextLines.Run] = [], styles: [(end: Int, style: NSParagraphStyle?)] = [], at = 0, way = TextLines.Way(units.isEmpty ? nil : attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        while at < units.count {
            var r = NSRange()
            let a = attributes(at: at, effectiveRange: &r), end = max(at + 1, min(units.count, NSMaxRange(r)))
            let room = (a[.attachment] as? NSTextAttachment).map { $0.room(a, at, width.isFinite ? width : 1e7) }
            let font = a[.font] as? CTFont ?? usual
            runs.append(.init(count: end - at, font: font, kern: CGFloat(number(a[.tracking]) ?? number(a[.kern]) ?? 0), lift: CGFloat(number(a[.baselineOffset]) ?? 0), room: room, tall: a[.tall] as? CTFont, language: a[.language] as? String ?? Self.spoken, hyphenates: font.isOfStyle))
            let style = a[.paragraphStyle] as? NSParagraphStyle
            if let last = styles.last, last.style === style || last.style == style { styles[styles.count - 1].end = end } else { styles.append((end, style)) }
            at = end
        }
        if runs.isEmpty { runs = [.init(count: 0, font: usual)] }
        (way.width, way.lines) = (width, atMost)
        way.pitch = units.isEmpty ? nil : (attribute(.pitch, at: 0, effectiveRange: nil) as? HeldPitch)?.pitch
        more(&way)
        if way.isLabel || way.usualHyphens > 0 { way = way.of(styles.first?.style) }
        return TextLines(units, runs, way, hidden: hidden, styles: styles.count < 2 ? [] : styles.map { ($0.end, way.of($0.style)) })
    }
}

/// What the lines of Core Text and a layer of words make of UIKit's things.
extension NSParagraphStyle: ParagraphSaying {
    @_spi(Modules) public nonisolated var look: ParagraphLook {
        var l = ParagraphLook()
        l.alignment = switch alignment { case .left: .left; case .right: .right; case .center: .center; case .justified: .justified; default: .natural }
        l.wrap = CTLineBreakMode(rawValue: UInt8(lineBreakMode.rawValue)) ?? .byWordWrapping
        l.isLeftward = baseWritingDirection == .rightToLeft
        (l.first, l.head, l.tail, l.multiple) = (firstLineHeadIndent, headIndent, tailIndent, lineHeightMultiple)
        (l.least, l.most, l.spacing, l.after, l.before) = (minimumLineHeight, maximumLineHeight, lineSpacing, paragraphSpacing, paragraphSpacingBefore)
        l.tabs = tabStops.map { $0.alignment == .right || $0.alignment == .center ? nil : $0.location }
        l.every = defaultTabInterval
        return l
    }
}
extension UIColor: CoreColored {}
extension NSShadow: CoreShaded { @_spi(Modules) public nonisolated var cast: (offset: CGSize, blur: CGFloat, color: CGColor) { (shadowOffset, shadowBlurRadius, (shadowColor as? UIColor)?.cgColor ?? shadowColor.map { $0 as! CGColor } ?? CGColor(gray: 0, alpha: 1 / 3)) } }
