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
        /// The language whose letters a line of a text style makes room for.
        public var typeset: String?
        /// Whether its letters stand in pairs with those before it too, as those of a line that is drawn together do.
        public var follows = false
        /// Whether its letters stand nearer or further by pairs: not where somebody says that they are moved by nothing.
        public var pairs = true
        /// Whether they are dots that stand for words that had no room, which nothing comes nearer to.
        var stands = false
        /// The font before its letters were made to lean or wider; and whether they are kept from being written as one, which those beside them aren't.
        var plain: CTFont?, isApart = false
        public init(count: Int, font: CTFont, kern: CGFloat = 0, lift: CGFloat = 0, room: CGRect? = nil, tall: CTFont? = nil, language: String? = nil, hyphenates: Bool = false, typeset: String? = nil, follows: Bool = false) { (self.count, self.font, self.kern, self.lift, self.room, self.tall, self.language, self.hyphenates, self.typeset, self.follows) = (count, font, kern, lift, room, tall, language, hyphenates, typeset, follows) }
    }
    /// `width` is without the spaces it was broken at, `full` with them as far as there is room, `whole` with all. `hyphen` is where the one stands that a cut word ends in; `ending` how a paragraph ends
    /// that has one line because its style says so. `named` is the room that a font by name wants under it. `uncut` is how wide a line with dots would be that broke as others do. `hang` is how far the blanks of a line that is read from the right go out past its left end.
    public struct Line { public var page = 0, range: Range<Int>, x: CGFloat = 0, top: CGFloat, height: CGFloat, ascent: CGFloat, descent: CGFloat, width: CGFloat, below: CGFloat, gap: CGFloat, after: CGFloat, full: CGFloat, whole: CGFloat, hang: CGFloat = 0, space: Space?, hyphen: CGFloat?, ending: NSLineBreakMode?, gone: Range<Int>?, indent: CGFloat, named: CGFloat, edge: CGFloat?, lead: CGFloat, uncut: CGFloat = 0; public var baseline: CGFloat { top + height - below } }
    /// The ground and the borders of a table or a cell, `deep` ones in others. `whole` is a table with its margins.
    struct Box { var rect: CGRect, whole: CGRect?, border: [CGFloat], inks: [UIColor?], ground: UIColor?, deep: Int }
    private(set) var boxes: [Box] = []
    /// A part of a row that no shape is in, from one x to another.
    public struct Space { public var from: CGFloat, to: CGFloat; public init(from: CGFloat, to: CGFloat) { (self.from, self.to) = (from, to) } }
    /// How high a text says that its lines are, whatever its fonts do: so many points, or so many times the size of the letters and so much more.
    public enum Pitch: Equatable { case exact(CGFloat), sizes(CGFloat, more: CGFloat) }
    /// A container: its room between its paddings, and how many lines it may have.
    public struct Page {
        public var width: CGFloat, height: CGFloat, pad: CGFloat, lines: Int, cutting: NSLineBreakMode, around: ((_ top: CGFloat, _ height: CGFloat) -> (top: CGFloat, spaces: [Space]))?
        public init(width: CGFloat, height: CGFloat, pad: CGFloat, lines: Int, cutting: NSLineBreakMode, around: ((_ top: CGFloat, _ height: CGFloat) -> (top: CGFloat, spaces: [Space]))?) { (self.width, self.height, self.pad, self.lines, self.cutting, self.around) = (width, height, pad, lines, cutting, around) }
    }
    public struct Way {
        public var width = CGFloat.infinity, lines = 0, spacing: CGFloat = 0, multiple: CGFloat = 0, least: CGFloat = 0, most: CGFloat = 0, first: CGFloat = 0, head: CGFloat = 0, tail: CGFloat = 0, before: CGFloat = 0, after: CGFloat = 0, start: UInt32 = 0, byLetter = false, alignment = NSTextAlignment.natural, pitch: Pitch?
        /// Where text may be around shapes: for a row at so much from the top and so high, the first place from there on where there is room, and its spaces.
        public var around: ((_ top: CGFloat, _ height: CGFloat) -> (top: CGFloat, spaces: [Space]))?
        /// What each space keeps free at both its ends, and whether a row may have the end of a paragraph and the next one.
        public var pad: CGFloat = 0, sharesRows = false
        /// What a picture or a view in the text is told that it stands in.
        var container: NSTextContainer?
        /// The containers of a text that goes on in the next one where one is full.
        public var pages: [Page] = []
        mutating func turn(to n: Int) { guard pages.indices.contains(n) else { return }; let p = pages[n]; (width, around, pad, lines, cutting) = (p.width, p.around, p.pad, n == pages.count - 1 ? p.lines : 0, p.cutting) }
        /// Whether a paragraph that is read from the right stands there, as where one writes. Words that are only shown stand where others do.
        public var sides = false
        /// Whether all of them stand at the right, as in a label that one reads from there.
        public var ends = false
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
        /// As the old one does it: numbers at a tab end before their point, and don't have its middle there.
        public var isOlder = false
        /// As the old one does it: a line is as high as the fonts that its letters come from, and not only as the one that was asked for.
        public var asLettersAre = false
        /// What becomes of a last line that there is no more room for: it ends after a word or a letter, or has dots somewhere.
        public var cutting = NSLineBreakMode.byTruncatingTail
        /// A label that may have more lines than it has room for
        public var keepsWords = false
        /// The room that a font wants under its letters: between two lines, which that of a font by name isn't, or under every line whatever its font is, or nowhere.
        public enum Leading { case between, all, none }
        public var leading = Leading.between
        /// Which way the letters go and how wide they are, where a longer text says it that they were a part of.
        var ways: Ways?, wide: [CGFloat]?
        private static let usual = (1...12).map { (CGFloat($0) * 28, NSTextAlignment.left, CharacterSet?.none) }
        /// How much more room some letters take, for small words that stand over them.
        var widened: [Int: CGFloat] = [:]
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
        private(set) var listed: CGFloat = 0
        /// The items of lists stand 36 points further in for each list that they are in, whatever their style says, where the newer layout puts
        /// them, but not the empty line under the last one; the old one knows no lists, nor do labels.
        /// Words that are drawn have what their style says too, and no more is told of their width.
        mutating func indent(_ p: NSParagraphStyle?) {
            guard !isOlder, !isLabel, let n = p?.textLists.count, n > 0 else { return }
            listed = 36 * CGFloat(n)
            (first, head) = (listed + (isNewer ? 0 : first), listed + (isNewer ? 0 : head))
        }
        func of(_ p: NSParagraphStyle?) -> Way {
            var w = Way(p)
            w.pages = pages
            (w.width, w.lines, w.pitch, w.around, w.pad, w.sharesRows, w.sides, w.ends, w.isLabel, w.isNewer, w.usualHyphens, w.mayEnd, w.gaps, w.asLettersAre, w.leading, w.cutting, w.isOlder, w.keepsWords) = (width, lines, pitch, around, pad, sharesRows, sides, ends, isLabel, isNewer, usualHyphens, mayEnd, gaps, asLettersAre, leading, cutting, isOlder, keepsWords)
            w.widened = widened
            if w.hyphens == 0 { w.hyphens = usualHyphens }
            if isLabel { w.ending = nil; if p == nil { w.strategy = .standard } }
            w.indent(p)
            return w
        }
    }
    public private(set) var lines: [Line] = [], truncated = false, breaksWords = false, size = CGSize.zero
    /// The first unit that no container had room for, or the end of the text.
    public private(set) var unlaid = 0
    /// How wide it is with the spaces that lines were broken at.
    public private(set) var wide: CGFloat = 0
    public var whole: CGSize { CGSize(width: max(wide, size.width), height: size.height) }
    /// The column that lines are cut at which have more than it has room for.
    public private(set) var column: CGFloat?
    /// How wide it is without what all lines keep free where they begin, and without that of lists.
    public private(set) var bare: CGFloat = 0
    /// What stands before the items of lists, by where they begin: 25 points before their words.
    public fileprivate(set) var marks: [Int: String] = [:]
    /// The room that each attachment wants around its place on the baseline, by where it is.
    public fileprivate(set) var rooms: [Int: CGRect] = [:]
    /// Small words that stand over letters, by where those begin.
    var rubies: [Int: [RubyWord]] = [:]
    /// Where each UTF-16 unit starts, from the start of its line; and one more, for the end. What goes to the left has its left end there.
    public private(set) var pens: [CGFloat] = []
    public private(set) var advances: [CGFloat]
    /// At which side paragraphs stand that say one themselves, by where they end: 0 is the left one, 1 the right one.
    public fileprivate(set) var sides: [(end: Int, side: CGFloat?)] = []
    public func side(of l: Line) -> CGFloat? { sides.first { $0.end > l.range.lowerBound }?.side }
    /// Which way the letters go, where some go to the left.
    public private(set) var ways: Ways?
    /// Of such a text, the units that end a line.
    private var ends: Set<Int> = []
    /// Where a lam has an alef that is written as one with it, and whether a line's last caret stays with its last letter.
    private var joints: Set<Int> = [], staysAtEnd = false

    /// `styles` has how paragraphs are laid out that start before each of these places, if not all are as `way` says.
    public init(_ units: [UInt16], _ runs: [Run], _ way: Way, hidden: [CGFloat?]? = nil, styles: [(end: Int, way: Way)] = []) {
        var way = way
        /// The place among the styles of the one that holds where a paragraph starts.
        func styled(_ i: Int) -> Int { var (low, high) = (0, styles.count - 1); while low < high { let mid = (low + high) / 2; if styles[mid].end > i { high = mid } else { low = mid + 1 } }; return low }
        ways = way.ways ?? (styles.isEmpty ? Ways(units, way: way.start) : Ways(units, ways: { styles[styled($0)].way.start }, turned: styles.contains { $0.way.start == 2 }))
        advances = way.wide ?? Self.advances(units, runs, ways, second: way.isOlder || way.isNewer || way.isLabel)
        if way.wide == nil { for (i, w) in way.widened where i < advances.count { advances[i] += w } }
        var units = units
        // The end of a page is the end of a line in a text view.
        if way.isOlder || way.isNewer { for i in units.indices where units[i] == 12 { units[i] = 0x2028 } }
        if let hidden { for i in units.indices { if let w = hidden[i] { if w.isNaN { units[i] = 9 } else { advances[i] = w } } } }
        pens = [CGFloat](repeating: 0, count: units.count + 1)
        var fonts: [(end: Int, ascent: CGFloat, descent: CGFloat, leading: CGFloat, isSystem: Bool, size: CGFloat)] = [], end = 0
        // In the older layout a picture stands for its letter in all: nothing of the font is over or under it, but for the room between lines.
        for r in runs { end += r.count; let f = r.tall ?? r.font, more = r.typeset.map(f.room(instead:)) ?? (0, 0), alone = way.isOlder && r.room.map { $0.size != .zero } == true; fonts.append((end, alone ? max(0, r.room!.maxY) : max(f.ascentOfFile + more.up + r.lift, r.room.map { $0.maxY } ?? 0), alone ? max(0, -r.room!.minY) : max(f.descentOfFile + more.down - r.lift, r.room.map { -$0.minY } ?? 0), f.isSystem || way.leading == .all ? f.leadingOfFile : 0, f.isSystem, f.size)) }
        var at = 0, start = 0, top: CGFloat = 0, widest: CGFloat = 0, run = 0, fresh = true, room = CGFloat.infinity, row: [Space] = [], rowTop: CGFloat = 0, bottom: CGFloat = 0
        /// How each line lies in its room, whose right end is at `edge`.
        var lying: [(alignment: NSTextAlignment, edge: CGFloat, last: Bool, from: CGFloat, leftward: Bool, right: Bool)] = [], under: CGFloat = 0, free = CGFloat.infinity
        /// Which container is being filled, the first line in it, and where a line begins that it has no more room for.
        /// Whether a paragraph is read from the right, and whether what its style keeps free at its start is at the right then. The newer layout
        /// does so where the style says which way it goes, and the others wherever it goes that way.
        var leftward = false, swapped = false
        var page = 0, turned = 0, refused: (at: Int, fresh: Bool)?
        way.turn(to: 0)
        let foreign = way.asLettersAre && units.contains { $0 >= 0x590 }
        /// How high the letters of a stretch are, where some are of other fonts than the one they have.
        func heights(_ r: Range<Int>) -> (CGFloat, CGFloat, CGFloat) {
            var up: CGFloat = 0, down: CGFloat = 0, low: CGFloat = 0, end = run > 0 ? fonts[run - 1].end : 0
            for run in runs[run...] {
                if end >= r.upperBound { break }
                let part = max(end, r.lowerBound)..<max(end, r.lowerBound, min(end + run.count, r.upperBound))
                end += run.count
                if part.isEmpty { continue }
                if way.isOlder, let r = run.room, r.size != .zero { (up, down, low) = (max(up, r.maxY), max(down, -r.minY), max(low, down, run.font.leadingOfFile - r.minY)); continue }
                let one = run.room != nil ? (up: run.font.ascentOfFile, down: run.font.descentOfFile, lead: run.font.leadingOfFile, low: run.font.descentOfFile + run.font.leadingOfFile) : run.font.heights(of: String(decoding: units[part], as: UTF16.self).unicodeScalars.lazy.map(\.value), up: run.font.ascentOfFile)
                up = max(up, one.up + run.lift, run.room.map { $0.maxY } ?? 0); down = max(down, one.down - run.lift, run.room.map { -$0.minY } ?? 0); low = max(low, down, one.low - run.lift)
            }
            return (up, down, low - down)
        }
        func close(_ from: Int, _ to: Int, _ width: CGFloat, _ indent: CGFloat, last: Bool, cut: Bool = false, hyphen: CGFloat? = nil, ending: NSLineBreakMode? = nil, gone: Range<Int>? = nil) {
            // A picture that is too wide takes no more than there is.
            var end = to, width = from < to && units[from] == 0xFFFC ? min(width, room - 0.001) : width
            if refused != nil { return }
            while last, end > from, units[end - 1] == 10 || units[end - 1] == 13 { end -= 1 }
            let more = cut || end == from ? width : max(width, pens[end])
            // The blanks at the end of a text of several lines count for nothing; others count as its letters do.
            let own = last && from > 0 && end == units.count ? width : more
            while run < fonts.count - 1, fonts[run].end <= from { run += 1 }
            let stop = way.isOlder && end > from && units[end - 1] == 0xFFFC ? end : to
            var (up, down, lead, named, size): (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, fonts.isEmpty ? 0 : -.infinity, 0, 0), i = run
            while i < fonts.count { up = max(up, fonts[i].ascent); down = max(down, fonts[i].descent); lead = max(lead, fonts[i].leading); if !fonts[i].isSystem { named = max(named, fonts[i].leading) }; size = max(size, fonts[i].size); if fonts[i].end >= stop { break }; i += 1 }
            if way.leading == .none { (lead, named) = (0, 0) }
            if foreign, units[from..<to].contains(where: { $0 >= 0x590 }) { (up, down, lead) = heights(from..<stop) }
            under = max(0, lead)
            var h = up + down, below = down
            if way.multiple > 0 { h *= way.multiple }
            if way.least > 0 { h = max(h, way.least) }
            if way.most > 0 { h = min(h, way.most) }
            // The letters stand as far from the top as they are large, and what is under them gets smaller or larger.
            if let pitch = way.pitch {
                switch pitch { case .exact(let p): h = p; case .sizes(let k, let more): h = k * size + more }
                (below, lead, named, under) = (h - size, 0, 0, 0)
            }
            let said = way.gaps?(from..<to, CGRect(x: 0, y: top, width: way.width + 2 * way.pad, height: h))
            // In the newer layout what a paragraph says is between such lines is over each of them.
            let ahead = way.pitch != nil && way.isNewer ? way.spacing : 0, over = (fresh && (from > 0 || said?.before != nil) ? said?.before ?? way.before : 0) + ahead
            if !way.pages.isEmpty, lines.count > turned, case let p = way.pages[page], top + over + h > p.height + 0.001 || p.lines > 0 && page + 1 < way.pages.count && lines.count - turned >= p.lines { refused = (from, fresh); return }
            (wide, free, bare) = (max(wide, min(way.width, indent + own)), min(free, max(0, indent - way.listed)), max(bare, min(way.width, indent + own) - way.listed))
            top += over
            // What somebody puts under a line is a part of it, under the last one too.
            if let more = said?.line { h += more; below += more }
            // What a paragraph says is between its lines takes the place of what the system's font does, and comes to what another one does.
            let after = last ? said?.after ?? way.after : 0, gap = (said?.line != nil || ahead > 0 ? 0 : way.spacing > 0 ? max(lead, named + way.spacing) : lead) + after
            lines.append(Line(page: page, range: from..<to, x: indent + (row.first?.from ?? 0), top: top, height: h, ascent: up, descent: down, width: width, below: below, gap: gap, after: after, full: max(width, min(gone == nil ? more : width, room - 0.001)), whole: gone == nil ? more : width, space: row.first, hyphen: hyphen, ending: ending, gone: gone, indent: indent, named: named, lead: way.spacing > 0 || said?.line != nil ? 0 : max(0, lead)))
            lying.append((way.alignment, (row.first?.from ?? 0) + indent + room - 0.001, last, (row.first?.from ?? 0) + indent, leftward, way.sides || way.isOlder && way.start == 2))
            if leftward, gone == nil { lines[lines.count - 1].hang = max(0, more - width) }
            widest = max(widest, lines.last!.x + width)
            if way.width.isFinite, cut ? gone == nil && width > room - 0.002 : width > room, units[from] != 0xFFFC, !way.isOlder, !way.isNewer { column = way.width }
            bottom = max(bottom, top + h)
            rowTop = max(rowTop, top + h + gap)
            if row.count > 1, way.sharesRows || !last { row.removeFirst(); return }
            (top, row, rowTop) = (rowTop, [], 0)
        }
        /// As high as the letters at a place are, before it is known what else the row has.
        func height(_ i: Int) -> CGFloat { let f = fonts.first { $0.end > i } ?? fonts.last; return f.map { $0.ascent + $0.descent } ?? 0 }
        func begin() { if let around = way.around, row.isEmpty { (top, row) = around(top, height(at)) } }
        let n = units.count, may = (styles.isEmpty ? way.byLetter : styles.allSatisfy { $0.way.byLetter }) || way.width == .infinity && way.around == nil ? [] : Breaks.all(units)
        /// The word that was looked at last, from where on it was: one of many lines is looked for once.
        var word = 0..<0
        /// The last place before `i` where the word at `from` may be cut with a hyphen that there is still room for, and how wide the hyphen is.
        func cut(_ from: Int, _ i: Int, asked: Bool) -> (at: Int, sign: CGFloat, end: CGFloat)? {
            guard ways == nil, !may.isEmpty, from < n, let run = one(at: from), asked || run.hyphenates || one(at: start)?.hyphenates == true else { return nil }
            if !word.contains(from) {
                var end = from + 1
                while end < n, !may[end] || units[end - 1] == 0xAD, ![9, 10, 13, 0x20, 0x2028, 0x2029].contains(units[end]) { end += 1 }
                word = from..<end
            }
            let end = word.upperBound
            // What comes long after the line's end says nothing of where the word is cut in it.
            let cuts = run.language.flatMap { Breaks.hyphens(Array(units[from..<min(end, max(i, from + 1) + 64)]), $0) } ?? []
            for k in stride(from: min(i, end - 1), to: from, by: -1) where units[k - 1] == 0xAD || !cuts.isEmpty && cuts[k - from] && way.mayEnd?(k, true) != false {
                let w = sign(k)
                if pens[k] + w.from + w.width <= room { return (k, pens[k] + w.from, pens[k] + w.from + w.width) }
            }
            return nil
        }
        /// How wide the hyphen is that would stand before the unit at `k`, and how far from there: its last letter stands to it as to any other, and no more to the one
        /// that went to the next line. The old layout leaves the letters as they were.
        func sign(_ k: Int) -> (from: CGFloat, width: CGFloat) {
            var p = k - 1
            while p > 0, units[p] == 0xAD { p -= 1 }
            guard let r = one(at: p) else { return (0, 0) }
            return (way.isOlder ? 0 : r.font.kern(UInt32(units[p]), 0x2D) - advances[p] + r.font.advance(UInt32(units[p])) + r.kern, r.font.advance(0x2D) + r.kern)
        }
        func one(at i: Int) -> Run? { var end = 0; return runs.first { end += $0.count; return i < end } }
        /// Where the letters begin after the tab at `i`, for a pen at so much from the edge that tabs are counted from.
        func tab(_ i: Int, _ pen: CGFloat) -> CGFloat {
            guard let stop = way.stops.first(where: { $0.at > pen + 0.01 }) else {
                let step = way.interval > 0 ? way.interval : 28
                return (pen / step + 1).rounded(.down) * step
            }
            guard stop.alignment == .center || stop.alignment == (leftward ? way.isOlder ? .left : .justified : .right) else { return stop.at }
            // As much as comes before the next tab ends there, or has its middle there; numbers meet at their point.
            var wide: CGFloat = 0, k = i + 1
            func ends(_ k: Int) -> Bool { stop.ends.flatMap { s in UnicodeScalar(units[k]).map(s.contains) } ?? false }
            while k < n, ![9, 10, 13, 0x2028, 0x2029].contains(units[k]), !ends(k) { wide += advances[k]; k += 1 }
            if !way.isOlder, k < n, ends(k) { wide += advances[k] / 2 }
            return max(pen, stop.at - (stop.alignment == .center ? wide / 2 : wide))
        }
        /// What there was before the first line of a paragraph, for the case that it is to end earlier.
        var before: (at: Int, spot: Int, top: CGFloat, widest: CGFloat, wide: CGFloat, rowTop: CGFloat, bottom: CGFloat, run: Int)?, first = 0, pushed = -1
        /// Whether some letters of Chinese or Japanese are one word or less, by where words begin in what stands before them.
        func isWord(_ from: Int, _ to: Int) -> Bool {
            guard to - from <= 6, units[from..<to].allSatisfy({ (0x3000...0x9FFF).contains($0) || (0xFF00...0xFF60).contains($0) }) else { return false }
            let start = max(0, from - 24), s = NSString(string: String(decoding: units[start..<to], as: UTF16.self))
            var begins = false
            s.enumerateSubstrings(in: NSRange(location: 0, length: s.length), options: [.byWords, .substringNotRequired]) { _, r, _, _ in if r.location > from - start { begins = true } }
            return !begins
        }
        /// A last word alone under one line gets the word before it for company, or a letter of it in Chinese and Japanese. Takes the first line back, and says where it ends then.
        func pushes(_ from: Int, _ to: Int) -> Int? {
            guard way.strategy.contains(.pushOut), lines.count == first + 1, let b = before, pushed != b.at, way.around == nil, !may.isEmpty, from < to, !(from + 1..<max(from + 1, to)).contains(where: { may[$0] && breaks($0) }) || isWord(from, to) else { return nil }
            guard let end = (b.at + 1..<max(b.at + 1, b.spot)).last(where: { may[$0] && breaks($0) }), pens[b.spot] - pens[end] + pens[to] <= room else { return nil }
            (top, widest, wide, rowTop, bottom, run, row, fresh) = (b.top, b.widest, b.wide, b.rowTop, b.bottom, b.run, [], true)
            lines.removeLast(); lying.removeLast()
            return end
        }
        /// Whether the lines of a paragraph fill their room, and may have a word more than fits, whose room comes from the blanks.
        func fills() -> Bool { way.alignment == .justified && !way.isOlder }
        /// How large the letters are, for the lines that are to fill their room.
        var sizes: [CGFloat] = []
        func sized() -> [CGFloat] { if sizes.isEmpty { sizes = runs.flatMap { [CGFloat](repeating: $0.font.size, count: $0.count) } }; return sizes }
        /// Where the lines of the paragraph that begins at `from` end, if its language or its side has them chosen all at once.
        func evened(_ from: Int, _ first: CGFloat, _ rest: CGFloat) -> [Int] {
            guard !may.isEmpty, !way.isOlder, !way.byLetter, way.ending == nil, way.around == nil, way.mayEnd == nil, rest > 0, rest.isFinite, let run = one(at: from) else { return [] }
            let hyphens = run.hyphenates || way.hyphens >= 1, language = run.language ?? "", fills = fills()
            guard fills || ways == nil && run.hyphenates && language.hasPrefix("de") else { return [] }
            var end = from, far: [CGFloat] = [0]
            while end < n, ![10, 13, 0x2028, 0x2029].contains(units[end]) { if units[end] == 9 { return [] }; far.append(far[end - from] + advances[end]); end += 1 }
            guard far[end - from] > first, !fills || !units[from..<end].contains(where: { Spread.kind($0) == .ideograph || (0xE00...0x109F).contains($0) || (0x1780...0x17FF).contains($0) || (0x3040...0x30FF).contains($0) }) else { return [] }
            var cuts = [Bool](repeating: false, count: end - from), word = from
            if !fills || hyphens && ways == nil { for k in from + 1..<end + 1 where k == end || may[k] && units[k - 1] != 0xAD {
                for (i, c) in (Breaks.allHyphens(Array(units[word..<k]), language) ?? []).enumerated() where c { cuts[word - from + i] = true }
                word = k
            } }
            let one = Evened(units: units, range: from..<end, first: first, rest: rest, isJustified: fills, keepsWords: way.alignment == .center, isHeavy: run.font.weight >= 0.3)
            return one.ends(far, may: { may[$0] && breaks($0) }, cuts: { cuts[$0 - from] || units[$0 - 1] == 0xAD }, hyphen: { let w = sign($0); return w.from + w.width })
        }
        /// Words of Korean stay whole where a paragraph says so.
        func breaks(_ i: Int) -> Bool {
            func korean(_ u: UInt16) -> Bool { u >= 0x1100 && ((0xAC00...0xD7FB).contains(u) || (0x1100...0x11FF).contains(u) || (0xA960...0xA97C).contains(u)) }
            return !(way.strategy.contains(.hangulWordPriority) && korean(units[i]) && korean(units[i - 1]))
        }
        /// What a line loses for dots to stand there, and how wide it is then: an end keeps as much as fits, of both the first one half, or a hair
        /// more, and the other one what is left. The letters stand beside each other as they did, and no blank is beside the dots.
        /// Where not even the dots fit there are none: the letters go on, and what is drawn stops at the edge.
        func dotted(_ i: Int) -> Bool { way.isOlder || (one(at: i)?.font.advance(0x2026) ?? 0) <= room }
        func shorter(_ r: Range<Int>, _ mode: NSLineBreakMode) -> (gone: Range<Int>, width: CGFloat, asked: CGFloat) {
            let end = r.first { [10, 13, 0x2028, 0x2029].contains(units[$0]) } ?? r.upperBound, font = one(at: max(r.lowerBound, end - 1))?.font
            // They stand for the first letter that is gone, and come from the font that wrote it. Room for them is kept by the first letter that is past the edge,
            // or past the middle, and it is this room that a view asks for.
            func broad(_ i: Int) -> CGFloat { font.map { f in (i < end ? Self.dots(of: f, for: units[i]) : nil) ?? f.advance(0x2026) } ?? 0 }
            /// Whether a letter begins there: a syllable of an Indian script is one, with all its consonants.
            func begins(_ i: Int) -> Bool {
                guard i > r.lowerBound, i < end, units[i] >= 0x900, units[i] < 0x1100 else { return true }
                var from = i; while from > r.lowerBound, units[from - 1] >= 0x900, units[from - 1] < 0x1100 { from -= 1 }
                var at = from; for c in String(decoding: units[from..<min(end, i + 16)], as: UTF16.self) where at < i { at += c.utf16.count }
                return at == i
            }
            var alone = false, front = r.lowerBound, back = end, wide: CGFloat = 0, rest: CGFloat = 0, kept = broad(r.lowerBound)
            if mode != .byTruncatingHead {
                var i = front, pen: CGFloat = 0
                while i < end, pen + advances[i] <= (mode == .byTruncatingMiddle ? room / 2 : room) { pen += advances[i]; i += 1 }
                // A blank that fits before it is the first that is gone.
                while i > front, units[i - 1] == 0x20 || units[i - 1] == 9 { i -= 1 }
                kept = broad(i)
                let isKit = way.isOlder || way.isNewer || way.isLabel
                var most = room - kept
                if mode == .byTruncatingMiddle { most = most / 2 + (isKit ? 0.25 : 0.6) }
                while front < end, wide + advances[front] <= most { wide += advances[front]; front += 1 }
                while !begins(front) { front -= 1; wide -= advances[front] }
                // The middle has a letter before the dots where there is room for one; SwiftUI has only the dots then.
                if !isKit, mode == .byTruncatingMiddle, front == r.lowerBound { alone = true } else if mode == .byTruncatingMiddle, front == r.lowerBound, front < end, advances[front] + broad(front + 1) <= room { repeat { wide += advances[front]; front += 1 } while front < end && (advances[front] == 0 || !begins(front)) }
                while mode == .byTruncatingTail, front > r.lowerBound, wide + broad(front) > room { front -= 1; wide -= advances[front] }
                while front > r.lowerBound, units[front - 1] == 0x20 || units[front - 1] == 9 { front -= 1; wide -= advances[front] }
            }
            let dots = broad(front)
            if mode != .byTruncatingTail, !alone {
                while back > front, wide + rest + advances[back - 1] <= room - dots { back -= 1; rest += advances[back] }
                // An accent isn't parted from its letter.
                while back < end, advances[back] == 0 || units[back] == 0x20 || units[back] == 9 || !begins(back) { rest -= advances[back]; back += 1 }
            }
            // The dots stand for the first letter that is gone, and the others are behind them.
            for k in front..<back { advances[k] = k == front ? dots : 0 }
            var pen: CGFloat = 0
            for k in r { pens[k] = pen; pen += advances[k] }
            return (front..<back, wide + dots + rest, wide + kept + rest)
        }
        /// Where the container that is being filled began.
        var opened = (at: 0, fresh: true)
        var least = -1, chosen: [Int] = []
        unlaid = n
        while true {
            // A container that ends in dots has as many lines as fit, and its last one has them.
            if refused != nil, page == way.pages.count - 1, way.pages[page].lines == 0 || way.pages[page].lines > lines.count - turned, ![.byWordWrapping, .byCharWrapping].contains(way.cutting) {
                way.pages[page].lines = lines.count - turned
                lines.removeSubrange(turned...); lying.removeSubrange(turned...)
                (refused, at, fresh, top, rowTop, row, before, run) = (nil, opened.at, opened.fresh, 0, 0, [], nil, 0)
                way.turn(to: page)
            }
            if let back = refused {
                (page, unlaid) = (page + 1, back.at)
                guard page < way.pages.count else { break }
                (refused, at, fresh, top, rowTop, row, before, turned, unlaid, opened) = (nil, back.at, back.fresh, 0, 0, [], nil, lines.count, n, back)
                way.turn(to: page)
            }
            // One line: as many letters as fit, back to the last place where it may break.
            if fresh, !styles.isEmpty { way = styles[styled(at)].way; way.turn(to: page) }
            begin()
            if fresh { leftward = ways.map { $0.level(ofParagraphAt: at) & 1 == 1 } ?? false; swapped = leftward && (!way.isNewer || way.start == 2) }
            var indent = fresh ? way.first : way.head, whole = row.first.map { $0.to - $0.from - 2 * way.pad } ?? way.width
            room = (way.tail <= 0 ? whole + way.tail : whole.isFinite ? min(way.tail, whole) : whole) - indent + 0.001
            if swapped { indent = whole.isFinite ? whole - indent - (room - 0.001) : max(0, -way.tail) }
            // Tabs are counted from the edge; from the right, from where the line begins.
            let origin = !swapped ? indent : way.isNewer ? max(0, -way.tail) : way.isOlder ? fresh ? way.first : way.head : 0
            var pen: CGFloat = 0, i = at, seen: CGFloat = 0, spot = -1, spotWidth: CGFloat = 0, soft = -1, ended = false, wrapped = false
            if fresh || fills() && !chosen.isEmpty && !chosen.contains(where: { $0 > at }) {
                if fresh { (first, start) = (lines.count, at) }
                let other = (way.tail <= 0 ? whole + way.tail : min(way.tail, whole)) - way.head + 0.001
                chosen = evened(at, room, other)
            }
            // The last line that there is room for has what fits, where dots end it.
            let isLast = way.lines > 0 && lines.count - turned == way.lines - 1 && ![.byWordWrapping, .byCharWrapping].contains(way.cutting)
            let aim = isLast ? nil : chosen.first { $0 > at }, goesOn = aim.map { $0 < n && ![10, 13, 0x2028, 0x2029].contains(units[$0]) } ?? false, cuts = goesOn && aim.map { !may[$0] || units[$0 - 1] == 0xAD } ?? false
            if let aim, goesOn, !cuts { least = aim }
            let held = fills() ? aim ?? 0 : 0
            while i < n {
                let c = units[i]
                pens[i] = pen
                if cuts, i == aim { wrapped = true; break }
                if c == 10 || c == 0x2029 || c == 13 || c == 0x2028 { ended = true; break }
                if c == 9 { let to = tab(i, origin + pen) - origin; advances[i] = to - pen; pen = to; i += 1; spot = i; spotWidth = seen; continue }
                pen += advances[i]
                let blank = c == 0x20 && !(way.byLetter && way.isNewer)
                if !blank {
                    if pen > room, i > at, i >= held { wrapped = true; break }
                    seen = pen
                }
                i += 1
                // A soft hyphen ends a line where there is room for the hyphen that is seen then.
                if c == 0xAD, i < may.count, !way.byLetter { if case let w = sign(i), pen + w.from + w.width <= room { soft = i }; continue }
                if i < may.count, !way.byLetter, may[i], breaks(i) { spot = i; spotWidth = seen; if i == least { wrapped = true; pens[i] = pen; break } }
            }
            // What a line is too wide comes from its blanks, and there is its hyphen too.
            if held > 0, refused == nil, case let hyphen = cuts && wrapped && i == aim ? sign(i) : (from: 0, width: 0), case let over = (hyphen.width > 0 ? pens[i] + hyphen.from + hyphen.width : seen) - room + 0.001, over > 0.001 {
                share(at..<i, -over, units, sized())
                if hyphen.width > 0 { pens[i] -= over }
                (seen, spotWidth) = (min(seen, room - 0.001), min(spotWidth, room - 0.001))
            }
            if wrapped, let mode = way.ending {
                // A paragraph of one line, whatever it has.
                var end = i
                while end < n, ![10, 13, 0x2028, 0x2029].contains(units[end]) { end += 1; pens[end] = pen; if end < n { pen += advances[end] } }
                if end < n { pens[end] = min(pens[end], room - 0.001); end += units[end] == 13 && end + 1 < n && units[end + 1] == 10 ? 2 : 1 }
                let uncut = min(room - 0.001, spot > at ? pens[spot] : seen), kept = mode == .byClipping || !dotted(at) ? nil : shorter(at..<end, mode)
                close(at, end, kept?.width ?? room - 0.001, indent, last: true, cut: true, ending: mode, gone: kept?.gone)
                if kept != nil, refused == nil { lines[lines.count - 1].uncut = uncut }
                let more = end < n, line = end == n && [10, 13, 0x2028, 0x2029].contains(units[n - 1])
                (at, fresh) = (end, true)
                if more { continue }
                if line { begin(); close(at, at, 0, way.first, last: true) }
                if refused != nil { continue }
                break
            }
            if !wrapped { pens[i] = pen }
            if way.lines > 0, lines.count - turned == way.lines - 1, wrapped || (ended && i + 1 < n) {
                // The last line there is room for. In TextKit it has the rest of its paragraph, elsewhere that of the text.
                truncated = true
                var end = way.isOlder || way.isNewer ? (at..<n).first { [10, 13, 0x2028, 0x2029].contains(units[$0]) } ?? n : n
                if end < n { end += units[end] == 13 && end + 1 < n && units[end + 1] == 10 ? 2 : 1 }
                switch way.cutting {
                case _ where cuts && wrapped && i == aim: let w = sign(i); close(at, i, pens[i] + w.from + w.width, indent, last: true, hyphen: pens[i] + w.from)
                // The only line of a label keeps the letters that fit.
                case .byWordWrapping where wrapped && spot > at && !way.byLetter && !(way.isLabel && way.lines == 1 && !way.keepsWords): close(at, spot, spotWidth, indent, last: true)
                case .byWordWrapping, .byCharWrapping: close(at, i, seen, indent, last: true)
                case .byClipping:
                    // What begins past the edge stands at it.
                    if wrapped { for k in i + 1..<max(i + 1, end) { pens[k] = room - 0.001 } }
                    close(at, end, wrapped ? room - 0.001 : seen, indent, last: true, cut: true)
                case _ where wrapped && !dotted(at):
                    while i < end { i += 1; pens[i] = way.isNewer ? pen : room - 0.001; if i < end { pen += advances[i] } }
                    close(at, end, room - 0.001, indent, last: true, cut: true)
                case let mode:
                    var uncut = min(room - 0.001, wrapped && spot > at ? pens[spot] : seen)
                    let kept = shorter(at..<end, mode), isView = !way.isOlder && !way.isNewer
                    if way.isNewer, kept.gone.lowerBound == at { uncut = kept.width }
                    close(at, end, min(room, isView ? kept.asked : kept.width), indent, last: true, cut: true, gone: kept.gone)
                    if refused == nil { lines[lines.count - 1].uncut = uncut; if isView { (lines[lines.count - 1].width, lines[lines.count - 1].full, lines[lines.count - 1].whole) = (kept.width, kept.width, kept.width) } }
                }
                unlaid = way.isOlder || way.isNewer ? lines.last?.range.upperBound ?? n : n
                if refused != nil { continue }
                break
            }
            if wrapped, spot > at, let asks = way.mayEnd, !may.isEmpty, !asks(spot, false), let k = (at + 1..<spot).last(where: { may[$0] && breaks($0) && asks($0, false) }) {
                // Somebody wants the line to end earlier.
                var end = k
                while end > at, units[end - 1] == 0x20 { end -= 1 }
                (spot, spotWidth) = (k, pens[end])
            }
            // What is left of a word, or a short one, that would have to be too wide goes on with the letters of the next word, if that is too wide for any line.
            if wrapped, held > 0, spot > at, i < n, room - spotWidth > 5 * spotWidth || (at..<spot).filter({ units[$0] != 0x20 && advances[$0] != 0 }).count < 2 {
                let end = (spot + 1..<n + 1).first { $0 == n || may[$0] || [10, 13, 0x2028, 0x2029].contains(units[$0]) } ?? n
                if advances[spot..<end].reduce(0, +) - (units[end - 1] == 0x20 ? advances[end - 1] : 0) > way.width - way.head { while i < end, pen + advances[i] <= room { pens[i] = pen; pen += advances[i]; i += 1; seen = pen }; pens[i] = pen; spot = -1 }
            }
            if wrapped, cuts, i == aim {
                let w = sign(i)
                close(at, i, pens[i] + w.from + w.width, indent, last: false, hyphen: pens[i] + w.from)
                (at, fresh) = (i, false)
                continue
            }
            if wrapped {
                let asked = way.hyphens > 0 || soft > max(spot, at), sparse = asked && spot > at && spot != least && (soft > spot || pens[spot] < way.hyphens * room)
                if fresh { before = spot > at && !sparse && chosen.isEmpty ? (at, spot, top, widest, wide, rowTop, bottom, run) : nil }
                least = -1
                if let c = spot <= at || sparse ? cut(spot > at ? spot : at, i, asked: asked) : nil { close(at, c.at, c.end, indent, last: false, hyphen: c.sign); at = c.at }
                else if spot > at { close(at, spot, spotWidth, indent, last: false); at = spot }
                else { breaksWords = breaksWords || !way.byLetter; while i < n, i > at, advances[i] == 0 || Breaks.belongs(units[i]) { i -= 1 }; i = max(i, at + 1); close(at, i, seen, indent, last: false); at = i }
                fresh = false
                continue
            }
            if let end = pushes(at, i) { at = before!.at; pushed = at; least = end; continue }
            if ended { let two = units[i] == 13 && i + 1 < n && units[i + 1] == 10; close(at, i + (two ? 2 : 1), seen, indent, last: true); at = i + (two ? 2 : 1); fresh = true; if at < n { continue }; begin(); close(at, at, 0, way.listed > 0 ? 0 : way.first, last: true); if refused != nil { continue }; break }
            close(at, n, seen, indent, last: true)
            if refused != nil { continue }
            break
        }
        if way.width.isFinite, lying.contains(where: { $0.alignment == .justified && !$0.last }) {
            let sizes = sized()
            for (i, one) in lying.enumerated() where one.alignment == .justified && !one.last { spread(i, to: one.edge, units, sizes); widest = max(widest, lines[i].x + lines[i].width); bare = max(bare, lines[i].x + lines[i].width) }
        }
        staysAtEnd = way.isNewer
        if ways != nil { joints = Set(units.indices.dropFirst().filter { [0x622, 0x623, 0x625, 0x627].contains(units[$0]) && units[$0 - 1] == 0x644 && advances[$0] == 0 }); ends = Set(units.indices.filter { [10, 13, 0x2028, 0x2029].contains(units[$0]) }); for (i, one) in lines.enumerated() where !(truncated && i == lines.count - 1 && ![.byWordWrapping, .byCharWrapping].contains(way.cutting)) { turn(one, units) } }
        if way.leading == .all, under > 0 { lines[lines.count - 1].height += under; lines[lines.count - 1].below += under; bottom += under }
        size = CGSize(width: widest, height: bottom)
        if free.isFinite { bare -= free }
        for (i, one) in lying.enumerated() {
            let rest = one.alignment == .center ? 0.5 : one.alignment == .right || (one.leftward && one.right || way.ends) && (one.alignment == .natural || one.alignment == .justified && one.last) ? 1 : CGFloat(0)
            if rest > 0 { lines[i].x += ((way.width.isFinite ? one.edge : widest) - lines[i].x - lines[i].width) * rest; if way.width.isFinite { lines[i].full = max(lines[i].width, min(lines[i].full, one.edge - lines[i].x)) } }
            if lines[i].hang > 0 { lines[i].hang = one.alignment == .justified && !one.last ? 0 : max(0, min(lines[i].hang, lines[i].x - (way.isOlder ? one.from : lines[i].space?.from ?? 0))) }
        }
        // A label whose text is read from the right has as much as its lines take, from the first left end to the last right one, and what its style keeps free where none was broken.
        if way.isLabel, lying.contains(where: \.leftward) {
            wide = lines.reduce(0) { max($0, $1.x + $1.width) } - lines.reduce(CGFloat.infinity) { min($0, $1.x - $1.hang) } + (lying.allSatisfy(\.last) ? way.first : 0)
            size.width = wide
        }
    }
    /// A line of a justified paragraph fills its room: its blanks take what is left, and its letters what is too much for them.
    private mutating func spread(_ i: Int, to edge: CGFloat, _ units: [UInt16], _ sizes: [CGFloat]) {
        let line = lines[i], rest = edge - line.x - line.width
        guard rest > 0 else { return }
        // A letter alone can't fill it. The blank after it counts for nothing, as in the lines that are full.
        guard share(line.range, rest, units, sizes) else { lines[i].full = line.width; return }
        lines[i].width += rest
        lines[i].full = max(lines[i].width, min(line.full + rest, edge - line.x))
        if let h = line.hyphen { lines[i].hyphen = h + rest }
    }

    /// Gives the blanks and letters of a line so much more room, or less.
    @discardableResult private mutating func share(_ r: Range<Int>, _ rest: CGFloat, _ units: [UInt16], _ sizes: [CGFloat]) -> Bool {
        var end = r.upperBound
        while end > r.lowerBound, units[end - 1] == 0x20 { end -= 1 }
        // What is before a tab stays where it is.
        let from = units[r.lowerBound..<end].lastIndex(of: 9).map { $0 + 1 } ?? r.lowerBound
        let seen = ways.map { ways in ways.seen(from..<end).flatMap { ways.isLeftward($0.lowerBound) ? Array($0.reversed()) : Array($0) } } ?? Array(from..<end), cells = seen.filter { advances[$0] != 0 }
        guard cells.count > 1 else { return false }
        for (k, room) in zip(cells, Spread.rooms(cells.map { (Spread.kind(units[$0]), sizes[$0]) }, rest)) { advances[k] += room }
        var pen = pens[from]
        for k in from..<r.upperBound { pens[k] = pen; pen += advances[k] }
        return true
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
        let leftward = ways.level(ofParagraphAt: line.range.lowerBound) & 1 == 1, isEnd = i == line.range.upperBound || ends.contains(i)
        func after(_ i: Int) -> CGFloat { ways.isLeftward(i) ? pens[i] : pens[i] + advances[i] }
        // A line begins at its side and ends at the other, whichever way its first and its last word go. In the newer layout its end is its last letter's.
        if i == line.range.lowerBound || isEnd {
            if isEnd, staysAtEnd, i > line.range.lowerBound { return after(i - 1) }
            let seen = line.range.lazy.filter { !ends.contains($0) }
            return leftward == isEnd ? seen.reduce(0) { min($0, pens[$1]) } : seen.reduce(0) { max($0, pens[$1] + advances[$1]) }
        }
        // Between two that go different ways it stays with the one that goes as the line does.
        if ways.isLeftward(i) != leftward { return after(i - 1) }
        if joints.contains(i) { return pens[i] + advances[i - 1] / 2 }
        return leftward ? pens[i] + advances[i] : pens[i]
    }

    /// One line whose letters are as wide as they were in another, which it has a part of.
    mutating func take(_ all: [CGFloat]) {
        guard ways == nil, lines.count == 1, all.count == advances.count else { return }
        advances = all
        var pen: CGFloat = 0
        for i in all.indices { pens[i] = pen; pen += all[i] }
        pens[all.count] = pen
        (lines[0].width, lines[0].full, size.width, wide) = (pen, pen, pen, pen)
    }
    /// The same lines, each put in a width: 0 at its start, 0.5 in the middle, 1 at its end. They were broken for `room`, past whose end no blank is seen.
    public func aligned(_ width: CGFloat, _ at: CGFloat, room: CGFloat? = nil) -> Self { at > 0 ? aligned(width, room: room) { _ in at } : self }
    public func aligned(_ width: CGFloat, room: CGFloat? = nil, at: (Line) -> CGFloat) -> Self {
        var l = self
        for i in l.lines.indices { let one = l.lines[i], at = at(one); guard at > 0 else { continue }; l.lines[i].x = (width - one.width) * at; if let room, room.isFinite { l.lines[i].full = max(one.width, min(one.full, one.width + (room - one.width) * (1 - at))) } }
        return l
    }
    /// Whether a line is of a paragraph that is read from the right.
    public func isLeftward(_ l: Line) -> Bool { ways.map { $0.level(ofParagraphAt: l.range.lowerBound) & 1 == 1 } ?? false }
    /// Some of its lines, which are all that count, and begin at the top.
    mutating func keep(_ r: Range<Int>) { let from = r.isEmpty ? 0 : lines[r.lowerBound].top; lines = lines[r].map { var l = $0; l.top -= from; return l } }
    /// A text with tables, from parts that were laid out by themselves. `right` is where the last table ends.
    init(_ units: [UInt16], _ parts: [Tabling.Part], _ all: Ways?, boxes b: [Box], pad: CGFloat, right: CGFloat, isCut: Bool) {
        (ways, boxes, truncated, advances, pens) = (all, b.sorted { $0.deep < $1.deep }, isCut, [CGFloat](repeating: 0, count: units.count), [CGFloat](repeating: 0, count: units.count + 1))
        for one in parts {
            let l = one.lines, count = min(l.advances.count, units.count - one.at)
            if l.lines.contains(where: { !$0.range.isEmpty }) {
                advances.replaceSubrange(one.at..<one.at + count, with: l.advances[..<count])
                pens.replaceSubrange(one.at..<one.at + count, with: l.pens[..<count])
                if one.at + count == units.count { pens[units.count] = l.pens[count] }
            }
            breaksWords = breaksWords || l.breaksWords
            for (i, line) in l.lines.enumerated() {
                var line = line
                line.range = line.range.lowerBound + one.at..<line.range.upperBound + one.at
                line.gone = line.gone.map { $0.lowerBound + one.at..<$0.upperBound + one.at }
                line.x += one.x
                // The first of several parts under each other begins where that is, and not where the last one ends.
                if let room = one.room { line.space = Space(from: one.x, to: one.x + room + 2 * pad) } else if i == 0 { line.edge = one.top }
                line.top += one.top
                lines.append(line)
            }
        }
        let low = lines.reduce(0) { max($0, $1.top + $1.height) }, top = b.reduce(lines.first?.top ?? 0) { min($0, $1.whole?.minY ?? $0) }
        (unlaid, size) = (units.count, CGSize(width: max(right, lines.reduce(0) { max($0, $1.x + $1.width) }), height: low - max(0, top)))
        (wide, bare) = (size.width, size.width)
        if all != nil {
            joints = Set(units.indices.dropFirst().filter { [0x622, 0x623, 0x625, 0x627].contains(units[$0]) && units[$0 - 1] == 0x644 && advances[$0] == 0 })
            ends = Set(units.indices.filter { [10, 13, 0x2028, 0x2029].contains(units[$0]) })
        }
    }
    /// What begins at the line `n` has no room.
    mutating func end(at n: Int) { unlaid = lines[n].range.lowerBound; lines.removeSubrange(n...) }
    fileprivate func lean(to end: Int) -> Self {
        var l = self
        (l.pens, l.advances) = ([], [])
        if truncated, let last = l.lines.last { l.lines[l.lines.count - 1].range = last.range.lowerBound..<end }
        return l
    }
    /// How wide dots are that stand for a letter of a font with dots of its own: as wide as it is where it fills a square. Nil where they are the usual ones.
    static func dots(of f: CTFont, for c: UInt16) -> CGFloat? {
        switch c {
        case 0x3400...0x9FFF, 0xF900...0xFAFF: f.advance(0x4E00)
        case 0xAC00...0xD7A3, 0x1100...0x11FF, 0x3131...0x318E: f.advance(0xAC00)
        case 0x620...0x64A, 0x671...0x6D5: f.size * 1318 / 2048
        case 0x3000...0x312F, 0xFF00...0xFFEF: Writers.name(of: UInt32(c)) == Writers.name(of: 0x4E00) ? f.advance(0x4E00) : nil
        default: nil
        }
    }
    static func advances(_ given: [UInt16], _ runs: [Run], _ ways: Ways? = nil, second: Bool = true) -> [CGFloat] {
        var units = given, out = [CGFloat](repeating: 0, count: units.count), at = 0, after = false, flag = false, picture = false, last: Int?, near: Run?
        for run in runs {
            let end = min(units.count, at + run.count), kerned = run.room == nil
            if kerned { units = run.font.composed(units, at..<end) }
            let joined = run.room == nil ? run.font.joined(units[at..<end], spaced: run.kern != 0, ways) : [], arabic = ways == nil || run.room != nil ? [:] : run.font.arabic(units, at..<end)
            // Two stand nearer whatever else changes between them, as long as the font doesn't.
            if !run.follows, run.room != nil || run.stands || near.map({ $0.isApart != run.isApart || !$0.pairs || ($0.plain ?? $0.font) !== (run.plain ?? run.font) && ($0.plain ?? $0.font) != (run.plain ?? run.font) }) ?? true { last = nil }
            near = run.room == nil && !run.stands ? run : nil
            while at < end {
                let c = units[at]
                if let room = run.room { out[at] = room.width; at += 1; continue }
                if c == CTFont.taken { at += 1; continue }
                if let w = arabic[at] { out[at] = w == 0 ? 0 : w + run.kern; (last, after, flag, picture) = (nil, false, false, false); at += 1; continue }
                if c & 0xFC00 == 0xD800, at + 1 < units.count, units[at + 1] & 0xFC00 == 0xDC00 {
                    let letter = 0x10000 + (UInt32(c & 0x3FF) << 10 | UInt32(units[at + 1] & 0x3FF)), pair = (0x1F1E6...0x1F1FF).contains(letter)
                    out[at] = after || pair && flag ? 0 : run.font.advance(letter, then: at + 2 < units.count ? UInt32(units[at + 2]) : 0) + run.kern
                    flag = pair && !flag; after = false; picture = run.font.isPicture(letter); at += 2; last = nil
                    continue
                }
                let w = run.font.advance(UInt32(c), then: at + 1 < units.count ? UInt32(units[at + 1]) : 0)
                out[at] = after ? 0 : w == 0 ? 0 : w + run.kern
                // What isn't seen doesn't keep two letters apart. Pictures are made one by what joins them.
                if c >= 0xAD, CTFont.isUnseen(UInt32(c)) { after = c == 0x200D && picture; picture = picture || c == 0xFE0F; at += 1; continue }
                // Of two letters that go to the left UIKit's views move the second one.
                if kerned, c >= 0x900, c < 0x1800, let last, last > 0, units[last] >= 0x94D {
                    let more = run.font.joint(UInt32(units[last - 1]), UInt32(units[last]), UInt32(c), joiner: last + 1 < at ? UInt32(units[last + 1]) : 0)
                    if out[at] + more >= 0 { out[at] += more } else { out[last - 1] += out[at] + more; out[at] = 0 }
                }
                if kerned, run.pairs, let last { out[second && ways?.isLeftward(at) == true && ways!.isLeftward(last) ? at : last] += run.font.kern(UInt32(units[last]), UInt32(c)) }
                last = at
                picture = c >= 0x2000 && run.font.isPicture(UInt32(c)); after = false; flag = false; at += 1
            }
            if kerned, units[end - run.count..<end].contains(where: { $0 >= 0x900 && $0 < 0x1800 }) { run.font.syllables(units, end - run.count..<end) { out[$0] += $1 } }
            for j in joined { for (i, w) in zip(j.range, j.advances) { out[i] = w == 0 ? 0 : w + run.kern } }
        }
        return out
    }
}

extension CTFont {
    /// How much nearer than usual a letter may come to the one before it: as measured. The system's own font says it for itself, by its size.
    fileprivate var nearer: CGFloat {
        let size = size, name = CTFontCopyPostScriptName(self) as String
        guard name.hasPrefix(".") else { return name == "Courier" ? 0 : 0.03 * size }
        if name.contains("Mono") { return 0.03 * size }
        if name.contains("Serif") || name.contains("NewYork") { return 0 }
        let more: [CGFloat] = [0.01367, 0.014, 0.0143, 0.0146, 0.0156, 0.0166, 0.0181, 0.0195, 0.0178, 0.0166, 0.0149, 0.01367], at = size - 17
        guard at > 0, at < 11, !name.contains("Rounded") else { return 0.01367 * size }
        return (more[Int(at)] + (more[Int(at) + 1] - more[Int(at)]) * (at - at.rounded(.down))) * size
    }
}

/// What SwiftUI says of a paragraph, among what its letters say of themselves: how high its lines are, if that is said, at which side they stand and which way it is read.
@_spi(Modules) public final class HeldParagraph: NSObject, @unchecked Sendable {
    public let pitch: TextLines.Pitch?, isPitched: Bool, side: CGFloat?, way: NSWritingDirection?
    public init(_ p: TextLines.Pitch?, isPitched: Bool = true, side: CGFloat? = nil, way: NSWritingDirection? = nil) { (pitch, self.isPitched, self.side, self.way) = (p, isPitched, side, way); super.init() }
    public override func isEqual(_ o: Any?) -> Bool { (o as? HeldParagraph).map { $0.pitch == pitch && $0.isPitched == isPitched && $0.side == side && $0.way == way } == true }
    public override var hash: Int { isPitched ? 1 : 0 }
}
extension NSAttributedString.Key {
    @_spi(Modules) public static let paragraph = NSAttributedString.Key("BlinkrunParagraph")
    /// The language whose hyphens words have that don't fit in a line; and the font whose letters a line has room for though these are smaller.
    @_spi(Modules) public static let language = NSAttributedString.Key("NSLanguage"), tall = NSAttributedString.Key("BlinkrunTall"), typeset = NSAttributedString.Key("BlinkrunTypeset")
    /// A letter that is nearer to the next one than it asked for, which is this.
    @_spi(Modules) public static let tightened = NSAttributedString.Key("BlinkrunTightened")
}

extension NSAttributedString {
    /// Its lines, for who only wants to know how large they are: where each letter is isn't kept, and of a long text no more is measured than
    /// the lines it may have can hold.
    @_spi(Modules) @MainActor public func measured(width: CGFloat, atMost: Int, font usual: CTFont, _ more: (inout TextLines.Way) -> Void = { _ in }) -> TextLines {
        var way = TextLines.Way()
        more(&way)
        var many = atMost > 0 && width.isFinite && way.cutting == .byTruncatingTail ? 4096 * min(atMost, length) : length
        while many < length {
            let l = attributedSubstring(from: NSRange(location: 0, length: many)).lines(width: width, atMost: atMost, font: usual, more)
            if l.truncated { return l.lean(to: length) }
            many *= 4
        }
        return lines(width: width, atMost: atMost, font: usual, more).lean(to: length)
    }
    /// The letters of the last line come nearer to each other for all of it to fit, or, where that isn't enough, as near as they may for
    /// more of them to be there before it is cut off. No word comes up from the next line for that.
    @_spi(Modules) @MainActor public func tightened(_ all: TextLines, _ width: CGFloat, _ usual: CTFont) -> NSAttributedString? {
        guard all.truncated, let from = all.lines.last?.range.lowerBound, from < length else { return nil }
        let rest = NSRange(location: from, length: length - from), words = attributedSubstring(from: rest), one = words.lines(font: usual), letters = (0..<rest.length).filter { one.advances[$0] > 0 }
        guard one.lines.count == 1, let end = letters.last else { return nil }
        let units = Array(words.string.utf16), sizes = letters.map { ((attribute(.font, at: from + $0, effectiveRange: nil) as? CTFont) ?? usual).nearer }
        // The last letter of a word gives nothing; the one before it and the blank behind it give half as much again, and a blank that is both gives twice as much.
        var gives = [CGFloat](repeating: 0, count: letters.count)
        for (n, i) in letters.enumerated() where i != end {
            let isBlank = units[i] == 0x20, isLast = !isBlank && units[letters[n + 1]] == 0x20
            gives[n] = sizes[n] * (isLast ? 0 : 1 + (isBlank ? 0.5 : 0) + (n + 2 < letters.count && units[letters[n + 1]] != 0x20 && units[letters[n + 2]] == 0x20 ? 0.5 : 0))
        }
        let over = one.size.width - width + 0.002, can = gives.reduce(0, +), part = can > 0 ? min(1, over / can) : 0
        guard part > 0 else { return nil }
        let m = NSMutableAttributedString(attributedString: self)
        for (n, i) in letters.enumerated() {
            let a = attributes(at: from + i, effectiveRange: nil), r = NSRange(location: from + i, length: 1)
            let own = number(a[.tracking]) ?? number(a[.kern]) ?? 0
            if i != end { m.addAttribute(a[.tracking] == nil ? .kern : .tracking, value: NSNumber(value: own - Double(gives[n] * part)), range: r) }
            m.addAttribute(.tightened, value: NSNumber(value: own), range: r)
        }
        return m
    }
    /// The language whose hyphens words have that say none.
    @MainActor private static let spoken = Locale.preferredLanguages.first ?? "en"
    /// The lines of this text in a width, by what its letters say of themselves.
    @_spi(Modules) @MainActor public func lines(width: CGFloat = .infinity, atMost: Int = 0, font usual: CTFont = .bare, hidden: [CGFloat?]? = nil, _ more: (inout TextLines.Way) -> Void = { _ in }) -> TextLines {
        let units = Array(string.utf16)
        var hasRuby = false
        var runs: [TextLines.Run] = [], stands: [(run: Int, at: Int, one: NSTextAttachment, looks: [NSAttributedString.Key: Any])] = [], styles: [(end: Int, style: NSParagraphStyle?)] = [], held: [(end: Int, one: HeldParagraph?)] = [], at = 0, way = TextLines.Way(units.isEmpty ? nil : attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        while at < units.count {
            var r = NSRange()
            let a = attributes(at: at, effectiveRange: &r), end = max(at + 1, min(units.count, NSMaxRange(r)))
            let one = a[.attachment] as? NSTextAttachment
            if a[.ruby] != nil { hasRuby = true }
            if let one { stands.append((runs.count, at, one, a)) } else if units[at] == 0xFFFC, a[.adaptiveImageGlyph] != nil { unready("a picture that stands for a letter (NSAdaptiveImageGlyph)") as Void }
            let font = NSAttributedString.Key.shaped(a[.font] as? CTFont ?? usual, a)
            runs.append(.init(count: end - at, font: font, kern: CGFloat(number(a[.tracking]) ?? number(a[.kern]) ?? 0), lift: NSAttributedString.Key.lift(a, font), room: one == nil ? nil : .zero, tall: a[.tall] as? CTFont, language: a[.language] as? String ?? Self.spoken, hyphenates: font.isOfStyle, typeset: a[.typeset] as? String, follows: a[.tightened] != nil && at > 0 && runs.last?.font == font))
            if a[.tracking] == nil, let k = number(a[.kern]), k == 0 { runs[runs.count - 1].pairs = false }
            if a[.dots] != nil { runs[runs.count - 1].stands = true }
            if a[.obliqueness] != nil || a[.expansion] != nil { runs[runs.count - 1].plain = a[.font] as? CTFont ?? usual }
            runs[runs.count - 1].isApart = !font.staysInPairs && (number(a[.ligature]) == 0 || number(a[.tracking]) ?? 0 != 0)
            let style = a[.paragraphStyle] as? NSParagraphStyle
            if let last = styles.last, last.style === style || last.style == style { styles[styles.count - 1].end = end } else { styles.append((end, style)) }
            let own = a[.paragraph] as? HeldParagraph
            if let last = held.last, last.one == own { held[held.count - 1].end = end } else { held.append((end, own)) }
            at = end
        }
        if runs.isEmpty { runs = [.init(count: 0, font: usual)] }
        (way.width, way.lines) = (width, atMost)
        way.pitch = held.first?.one?.pitch
        more(&way)
        var rooms: [Int: CGRect] = [:]
        func take(_ s: (run: Int, at: Int, one: NSTextAttachment, looks: [NSAttributedString.Key: Any]), _ x: CGFloat, _ top: CGFloat) {
            var r = s.one.room(s.looks, s.at, width, in: way.container, font: runs[s.run].font, x: x, top: way.isOlder ? top : nil)
            rooms[s.at] = r
            // The room that it asks for at both sides it has where there is a container, and not in a label.
            if way.container != nil { r.size.width += 2 * s.one.lineLayoutPadding }
            runs[s.run].room = r
        }
        for s in stands { take(s, 0, 0) }
        let rubies = hasRuby && !way.isOlder ? self.rubies(usual, units) : nil
        if let rubies { way.widened = rubies.more }
        if way.isLabel || way.usualHyphens > 0 { way = way.of(styles.first?.style) } else { way.indent(styles.first?.style) }
        if !way.isNewer, styles.contains(where: { $0.style?.cells.isEmpty == false }) {
            let ways = Ways(units, ways: { i in way.of(styles.first { $0.end > i }?.style).start }, turned: styles.contains { $0.style?.baseWritingDirection == .rightToLeft })
            return withoutActuallyEscaping(more) { tabled(width, atMost, usual, hidden, way, ways, $0) }
        }
        var ways = styles.count < 2 ? [] : styles.map { (end: $0.end, way: way.of($0.style)) }
        if held.count > 1 {
            // Where either of them changes there is another way.
            ways = Set(styles.map(\.end) + held.map(\.end)).sorted().map { end in
                var w = way.of(styles.first { $0.end >= end }!.style)
                w.pitch = held.first { $0.end >= end }!.one?.pitch
                return (end, w)
            }
        }
        var all = TextLines(units, runs, way, hidden: hidden, styles: ways)
        // Where an app's own attachment stands is known once there are lines: it is asked again then, and if it wants another room there, lines are made once more.
        let own = stands.filter { $0.one.isAsked }
        for _ in own.isEmpty ? 0..<0 : 0..<2 {
            let was = rooms
            for s in own {
                guard let l = all.lines.first(where: { $0.range.contains(s.at) }) else { continue }
                let p = styles.first { $0.end > s.at }?.style, from = l.range.lowerBound
                take(s, (all.ways == nil ? all.pens[s.at] : 0) + ((from == 0 || [10, 13, 0x2029].contains(units[from - 1]) ? p?.firstLineHeadIndent : p?.headIndent) ?? 0), l.top)
            }
            if rooms == was { break }
            all = TextLines(units, runs, way, hidden: hidden, styles: ways)
        }
        all.rooms = rooms
        if let rubies { all.rubies = rubies.words }
        if held.contains(where: { $0.one?.side != nil }) { all.sides = held.map { ($0.end, $0.one?.side) } }
        if !way.isOlder, !way.isLabel, styles.contains(where: { $0.style?.textLists.isEmpty == false }) { all.marks = Self.marks(units, styles) }
        return all
    }
    /// Small words over letters need room beside them, which goes by what stands there.
    private func rubies(_ usual: CTFont, _ units: [UInt16]) -> (more: [Int: CGFloat], words: [Int: [RubyWord]]) {
        var more: [Int: CGFloat] = [:], words: [Int: [RubyWord]] = [:]
        enumerateAttribute(.ruby, in: NSRange(location: 0, length: length)) { v, r, _ in
            guard v is CTRubyAnnotation else { return }
            func goes(_ i: Int) -> Bool { units.indices.contains(i) && ![10, 13, 0x2028, 0x2029].contains(units[i]) }
            let from = goes(r.location - 1) ? r.location - 1 : r.location, to = goes(NSMaxRange(r)) ? NSMaxRange(r) + 1 : NSMaxRange(r), part = NSMutableAttributedString(attributedString: attributedSubstring(from: NSRange(location: from, length: to - from)))
            part.enumerateAttribute(.font, in: NSRange(location: 0, length: part.length)) { f, r, _ in if f == nil { part.addAttribute(.font, value: usual, range: r) } }
            let one = CTRubyAnnotation.set(part, NSRange(location: r.location - from, length: r.length))
            for (i, w) in one.more.enumerated() where w != 0 && from + i < NSMaxRange(r) { more[from + i, default: 0] += w }
            words[r.location] = one.words
        }
        return (more, words)
    }
    /// Tables are laid out cell by cell, each one as a text of its own.
    @MainActor private func tabled(_ width: CGFloat, _ atMost: Int, _ usual: CTFont, _ hidden: [CGFloat?]?, _ way: TextLines.Way, _ ways: Ways?, _ more: @escaping (inout TextLines.Way) -> Void) -> TextLines {
        if way.pages.count > 1 { unready("a table in a text that goes on in another container") }
        if way.around != nil { unready("a table in a text that goes around a shape") }
        let bare = NSMutableAttributedString(attributedString: self), page = way.pages.first
        bare.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: length)) { v, r, _ in
            guard let p = v as? NSParagraphStyle, !p.cells.isEmpty else { return }
            let own = p.mutableCopy() as! NSMutableParagraphStyle
            own.textBlocks = []
            bare.addAttribute(.paragraphStyle, value: own, range: r)
        }
        var all = Tabling(self, way, atMost: atMost) { r, width, most in
            bare.attributedSubstring(from: r).lines(width: width, atMost: most, font: usual, hidden: hidden.map { Array($0[r.location..<NSMaxRange(r)]) }) { one in
                more(&one)
                one.pages = []
                if let asks = one.mayEnd { one.mayEnd = { asks($0 + r.location, $1) } }
                if let asks = one.gaps { one.gaps = { asks($0.lowerBound + r.location..<$0.upperBound + r.location, $1) } }
            }
        }
        var out = all.all(width, way, ways)
        if let page, let n = out.lines.firstIndex(where: { $0.top + $0.height > page.height + 0.001 }) { out.end(at: n) }
        return out
    }
    /// The items of a list are counted for as long as no paragraph comes that isn't in it.
    private static func marks(_ units: [UInt16], _ styles: [(end: Int, style: NSParagraphStyle?)]) -> [Int: String] {
        var out: [Int: String] = [:], at = 0, n = 0, open: [(list: NSTextList, count: Int)] = []
        while at < units.count {
            while styles[n].end <= at { n += 1 }
            let lists = styles[n].style?.textLists ?? []
            open = Array(open.prefix(zip(open, lists).prefix { $0.list == $1 }.count))
            if let last = lists.last {
                for l in lists.dropFirst(open.count) { open.append((l, l.startingItemNumber - 1)) }
                open[open.count - 1].count += 1
                var all = open[(open.count - 1)...]
                while let one = all.first, one.list.listOptions.contains(.prependEnclosingMarker), all.startIndex > 0 { all = open[(all.startIndex - 1)...] }
                out[at] = all.map { $0.list.marker(forItemNumber: max($0.count, $0.list === last ? $0.count : $0.list.startingItemNumber)) }.joined()
            }
            while at < units.count, ![10, 13, 0x2029].contains(units[at]) { at += 1 }
            at += at + 1 < units.count && units[at] == 13 && units[at + 1] == 10 ? 2 : 1
        }
        return out
    }
}

/// What the lines of Core Text and a layer of words make of UIKit's things.
extension NSParagraphStyle: ParagraphSaying {
    @_spi(Modules) public nonisolated var way: UInt32 { baseWritingDirection == .leftToRight ? 1 : baseWritingDirection == .rightToLeft ? 2 : 0 }
    @_spi(Modules) public nonisolated var look: ParagraphLook {
        var l = ParagraphLook()
        l.alignment = CTTextAlignment(alignment)
        l.wrap = CTLineBreakMode(rawValue: UInt8(lineBreakMode.rawValue)) ?? .byWordWrapping
        l.isLeftward = baseWritingDirection == .rightToLeft
        (l.first, l.head, l.tail, l.multiple) = (firstLineHeadIndent, headIndent, tailIndent, lineHeightMultiple)
        (l.least, l.most, l.spacing, l.after, l.before) = (minimumLineHeight, maximumLineHeight, lineSpacing, paragraphSpacing, paragraphSpacingBefore)
        l.tabs = tabStops.map { ($0.location, $0.alignment == .right ? 1 : $0.alignment == .center ? 0.5 : 0) }
        l.every = defaultTabInterval
        return l
    }
}
extension UIColor: CoreColored {}
extension NSShadow: CoreShaded { @_spi(Modules) public nonisolated var cast: (offset: CGSize, blur: CGFloat, color: CGColor) { (shadowOffset, shadowBlurRadius, (shadowColor as? UIColor)?.cgColor ?? shadowColor.map { $0 as! CGColor } ?? CGColor(gray: 0, alpha: 1 / 3)) } }
