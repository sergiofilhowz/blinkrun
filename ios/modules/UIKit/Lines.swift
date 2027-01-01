import CoreGraphics
@_spi(Modules) import CoreText
@_spi(Modules) import QuartzCore

// The lines of a text: where each one breaks, how long it is and where it sits.

@_spi(Modules) public nonisolated struct TextLines: @unchecked Sendable {
    /// Letters one after the other that are written alike. `room` is what a picture among the letters takes.
    public struct Run {
        public var count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect?
        /// The language that a word is cut in which is too long for a line of its own; with none it ends at any letter.
        public var language: String?
        public init(count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect? = nil, language: String? = nil) { (self.count, self.font, self.kern, self.lift, self.room, self.language) = (count, font, kern, lift, room, language) }
    }
    /// `width` is without the spaces it was broken at, `full` with them. `hyphen` is where the one stands that a cut word ends in.
    public struct Line { public var range: Range<Int>, x: CGFloat = 0, top: CGFloat, height: CGFloat, ascent: CGFloat, descent: CGFloat, width: CGFloat, below: CGFloat, gap: CGFloat, full: CGFloat, under: CGFloat, space: Space?, hyphen: CGFloat?; public var baseline: CGFloat { top + height - below } }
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
        /// Whether the room counts that a font by name wants between lines, which is then under the last one too. It does where one writes, not in words that are only shown.
        public var leads = false
        /// Where letters after a tab stand: at the next of these places, or after the last of them at so many times a width.
        public var stops: [(at: CGFloat, alignment: NSTextAlignment, ends: CharacterSet?)] = Self.usual, interval: CGFloat = 0
        private static let usual = (1...12).map { (CGFloat($0) * 28, NSTextAlignment.left, CharacterSet?.none) }
        public init() {}
        public init(_ p: NSParagraphStyle?) {
            guard let p else { return }
            (spacing, multiple, least, most, first, head, tail, before, after, alignment) = (p.lineSpacing, p.lineHeightMultiple, p.minimumLineHeight, p.maximumLineHeight, p.firstLineHeadIndent, p.headIndent, p.tailIndent, p.paragraphSpacingBefore, p.paragraphSpacing, p.alignment)
            byLetter = p.lineBreakMode == .byCharWrapping
            start = p.baseWritingDirection == .rightToLeft ? 2 : p.baseWritingDirection == .leftToRight ? 1 : 0
            interval = p.defaultTabInterval
            if let own = p.ownTabs { stops = own.map { ($0.location, $0.alignment, $0.options[.columnTerminators] as? CharacterSet) }.sorted { $0.0 < $1.0 } }
        }
        /// As a paragraph says that isn't the first, in the same room.
        func of(_ p: NSParagraphStyle?) -> Way {
            var w = Way(p)
            (w.width, w.lines, w.pitch, w.around, w.pad, w.sharesRows, w.sides, w.leads) = (width, lines, pitch, around, pad, sharesRows, sides, leads)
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
        var fonts: [(end: Int, ascent: CGFloat, descent: CGFloat, leading: CGFloat, isSystem: Bool, size: CGFloat)] = [], end = 0
        for r in runs { end += r.count; fonts.append((end, max(r.font.ascentOfFile + r.lift, r.room.map { $0.maxY } ?? 0), max(r.font.descentOfFile - r.lift, r.room.map { -$0.minY } ?? 0), r.font.isSystem || way.leads ? r.font.leadingOfFile : 0, r.font.isSystem, r.font.size)) }
        var at = 0, top: CGFloat = 0, widest: CGFloat = 0, run = 0, fresh = true, room = CGFloat.infinity, row: [Space] = [], rowTop: CGFloat = 0, bottom: CGFloat = 0
        /// How each line lies in its room, whose right end is at `edge`.
        var lying: [(alignment: NSTextAlignment, edge: CGFloat, last: Bool)] = []
        func close(_ from: Int, _ to: Int, _ width: CGFloat, _ indent: CGFloat, last: Bool, cut: Bool = false, hyphen: CGFloat? = nil) {
            var end = to
            while last, end > from, units[end - 1] == 10 || units[end - 1] == 13 { end -= 1 }
            let more = cut || end == from ? width : max(width, pens[end])
            // Of several lines, the blanks at the end of a paragraph count for nothing; those of the only line count as its letters do.
            wide = max(wide, min(way.width, indent + (last && !(from == 0 && end == units.count) ? width : more)))
            while run < fonts.count - 1, fonts[run].end <= from { run += 1 }
            var (up, down, lead, under, size): (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0, 0), i = run
            while i < fonts.count { up = max(up, fonts[i].ascent); down = max(down, fonts[i].descent); lead = max(lead, fonts[i].leading); if !fonts[i].isSystem { under = max(under, fonts[i].leading) }; size = max(size, fonts[i].size); if fonts[i].end >= to { break }; i += 1 }
            var h = up + down, below = down
            if way.multiple > 0 { h *= way.multiple }
            if way.least > 0 { h = max(h, way.least) }
            if way.most > 0 { h = min(h, way.most) }
            // The letters stand as far from the top as they are large, and what is under them gets smaller or larger.
            if let pitch = way.pitch {
                switch pitch { case .exact(let p): h = p; case .sizes(let k, let more): h = k * size + more }
                (below, lead, under) = (h - size, 0, 0)
            }
            if fresh, from > 0 { top += way.before }
            // What a paragraph says is between its lines takes the place of what the font does.
            let gap = max(lead, way.spacing) + (last ? way.after : 0)
            lines.append(Line(range: from..<to, x: indent + (row.first?.from ?? 0), top: top, height: h, ascent: up, descent: down, width: width, below: below, gap: gap, full: max(width, min(more, room)), under: under, space: row.first, hyphen: hyphen))
            lying.append((way.alignment, (row.first?.from ?? 0) + indent + room - 0.001, last))
            widest = max(widest, lines.last!.x + width)
            bottom = max(bottom, top + h + under)
            rowTop = max(rowTop, top + h + gap)
            if row.count > 1, way.sharesRows || !last { row.removeFirst(); return }
            (top, row, rowTop) = (rowTop, [], 0)
        }
        /// As high as the letters at a place are, before it is known what else the row has.
        func height(_ i: Int) -> CGFloat { let f = fonts.first { $0.end > i } ?? fonts.last; return f.map { $0.ascent + $0.descent } ?? 0 }
        func begin() { if let around = way.around, row.isEmpty { (top, row) = around(top, height(at)) } }
        let n = units.count, may = (styles.isEmpty ? way.byLetter : styles.allSatisfy { $0.way.byLetter }) || way.width == .infinity && way.around == nil ? [] : Breaks.all(units)
        /// The last place before `i` where the word at `from` may be cut with a hyphen that there is still room for, and how wide the hyphen is.
        func cut(_ from: Int, _ i: Int) -> (at: Int, width: CGFloat)? {
            guard ways == nil, !may.isEmpty, let language = one(at: from)?.language else { return nil }
            var end = from + 1
            while end < n, !may[end], ![9, 10, 13, 0x20, 0x2028, 0x2029].contains(units[end]) { end += 1 }
            guard let cuts = Breaks.hyphens(Array(units[from..<end]), language) else { return nil }
            for k in stride(from: min(i, end - 1), to: from, by: -1) where cuts[k - from] {
                let font = one(at: k - 1)!.font, w = font.advance(0x2D) + font.kern(UInt32(units[k - 1]), 0x2D)
                if pens[k] + w <= room { return (k, w) }
            }
            return nil
        }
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
        while true {
            // One line: as many letters as fit, back to the last place where it may break.
            if fresh, !styles.isEmpty { way = styles[styled(at)].way }
            begin()
            let indent = fresh ? way.first : way.head, whole = row.first.map { $0.to - $0.from - 2 * way.pad } ?? way.width
            room = (way.tail <= 0 ? whole + way.tail : min(way.tail, whole)) - indent + 0.001
            var pen: CGFloat = 0, i = at, seen: CGFloat = 0, spot = -1, spotWidth: CGFloat = 0, ended = false, wrapped = false
            while i < n {
                let c = units[i]
                pens[i] = pen
                if c == 10 || c == 0x2029 || c == 13 || c == 0x2028 { ended = true; break }
                if c == 9 { let to = tab(i, indent + pen) - indent; advances[i] = to - pen; pen = to; i += 1; spot = i; spotWidth = seen; continue }
                pen += advances[i]
                let blank = c == 0x20
                if !blank {
                    if pen > room, i > at { wrapped = true; break }
                    seen = pen
                }
                i += 1
                if i < may.count, !way.byLetter, may[i] { spot = i; spotWidth = seen }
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
            if wrapped {
                if spot > at { close(at, spot, spotWidth, indent, last: false); at = spot }
                else if let c = cut(at, i) { close(at, c.at, pens[c.at] + c.width, indent, last: false, hyphen: pens[c.at]); at = c.at }
                else { while i < n, i > at, advances[i] == 0 { i -= 1 }; i = max(i, at + 1); close(at, i, seen, indent, last: false); at = i }
                fresh = false
                continue
            }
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

    /// The same lines, each put in a width: 0 at its start, 0.5 in the middle, 1 at its end.
    public func aligned(_ width: CGFloat, _ at: CGFloat) -> Self { var l = self; if at > 0 { for i in l.lines.indices { l.lines[i].x = (width - l.lines[i].width) * at } }; return l }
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
    /// The language whose hyphens words have that don't fit in a line, if their font is that of a text style.
    @_spi(Modules) public static let hyphens = NSAttributedString.Key("BlinkrunHyphens")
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
    /// The lines of this text in a width, by what its letters say of themselves.
    @_spi(Modules) @MainActor public func lines(width: CGFloat = .infinity, atMost: Int = 0, font usual: CTFont = .bare, hidden: [Bool]? = nil, _ more: (inout TextLines.Way) -> Void = { _ in }) -> TextLines {
        let units = Array(string.utf16)
        var runs: [TextLines.Run] = [], styles: [(end: Int, style: NSParagraphStyle?)] = [], at = 0, way = TextLines.Way(units.isEmpty ? nil : attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        while at < units.count {
            var r = NSRange()
            let a = attributes(at: at, effectiveRange: &r), end = max(at + 1, min(units.count, NSMaxRange(r)))
            let room = (a[.attachment] as? NSTextAttachment).map { $0.attachmentBounds(for: nil, proposedLineFragment: CGRect(x: 0, y: 0, width: width.isFinite ? width : 1e7, height: 0), glyphPosition: .zero, characterIndex: at) }
            let font = a[.font] as? CTFont ?? usual
            runs.append(.init(count: end - at, font: font, kern: CGFloat(number(a[.tracking]) ?? number(a[.kern]) ?? 0), lift: CGFloat(number(a[.baselineOffset]) ?? 0), room: room, language: font.isOfStyle ? a[.hyphens] as? String : nil))
            let style = a[.paragraphStyle] as? NSParagraphStyle
            if let last = styles.last, last.style === style || last.style == style { styles[styles.count - 1].end = end } else { styles.append((end, style)) }
            at = end
        }
        if runs.isEmpty { runs = [.init(count: 0, font: usual)] }
        (way.width, way.lines) = (width, atMost)
        way.pitch = units.isEmpty ? nil : (attribute(.pitch, at: 0, effectiveRange: nil) as? HeldPitch)?.pitch
        more(&way)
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
