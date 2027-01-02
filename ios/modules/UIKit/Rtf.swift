import CoreGraphics
@_spi(Modules) import CoreText
import Foundation

// RTF: words, and among them in groups what their letters and paragraphs look like.

nonisolated struct RtfReader {
    /// What ends with the group that it was said in.
    private struct Look {
        var font: Int?, size: CGFloat = 12, isBold = false, isItalic = false, under = 0, struck = 0, color = 0, ground = 0, lift: CGFloat = 0, kern: CGFloat?, raised = 0, underInk: Int?, struckInk: Int?, stroke: CGFloat = 0, alone = 1, isHidden = false
        /// Whether anything was said of its letters, and of its paragraph: what wasn't isn't among its attributes.
        var hasFont = false, hasStyle = false, isCell = false
        var p = NSMutableParagraphStyle(), link: String?, to = Target.text, tab = NSTextAlignment.left, list = 0, level = 0
    }
    private enum Target { case text, none, fonts, colors, exact, field, info, lists, mark }
    private struct Level { var format = "{decimal}", start = 1 }
    /// What a row says of one of its cells.
    private struct Said { var frame = TableFrame(), ground = 0, lies = NSTextBlock.VerticalAlignment.middle, width: CGFloat?, goesOn = false }
    /// A table that is being read, where in it, what its row says, and the cell that the words go to.
    private struct Grid { var table: NSTextTable?, frame = TableFrame(), row = 0, column = 0, all: [Said] = [], next = Said(), cell: NSTextTableBlock?, isUsed = false }
    private var grids: [Grid] = [], deep = 1, edge = (isTable: false, side: 0), nestEnd: Int?
    private let d: [UInt8]
    private var i = 0, now = Look(), groups: [Look] = [], out = NSMutableAttributedString(), fonts: [Int: (name: String, family: String)] = [:], colors: [UIColor?] = [], own = (r: 0, g: 0, b: 0, isSaid: false), exact: [CGFloat] = [], place = 0, words = "", bytes: [UInt8] = [], skip = 0, font = 0, usual = 0, field = ""
    private var encoding = String.Encoding.windowsCP1252, known: [String: Any] = [:], high: UInt16?, every: CGFloat = 36, paper = CGSize(width: 612, height: 792), margins: [CGFloat] = [72, 90, 72, 90], isCocoa = false, levels: [Level] = [], tables: [Int: [Level]] = [:], table = 0, uses: [Int: [NSTextList]] = [:]

    static func read(_ d: Data) throws -> (NSAttributedString, [String: Any]) {
        var r = RtfReader(d)
        guard d.starts(with: Array("{\\rtf".utf8)) else { throw CocoaError(.fileReadUnknown) }
        r.all()
        guard r.groups.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        return (r.out, r.known)
    }
    private init(_ d: Data) { self.d = Array(d) }

    private mutating func all() {
        while i < d.count {
            switch d[i] {
            case 0x7B: flush(); groups.append(now); now.p = now.p.mutableCopy() as! NSMutableParagraphStyle; i += 1
            case 0x7D:
                flush()
                let was = now
                guard let g = groups.popLast() else { return }
                if was.to == .field, g.to != .field { field = Self.address(field) }
                now = g
                i += 1
                if groups.isEmpty { i = d.count }
            case 0x5C: i += 1; word()
            case 10, 13: i += 1
            case 0x3B where now.to == .colors: colors.append(own.isSaid ? UIColor(red: CGFloat(own.r) / 255, green: CGFloat(own.g) / 255, blue: CGFloat(own.b) / 255, alpha: 1) : nil); own = (0, 0, 0, false); i += 1
            case 0x3B where now.to == .exact:
                // The same table once more, with parts of any size; one that says nothing is no colour.
                flush()
                if colors.indices.contains(place) { colors[place] = exact.count < 3 ? nil : UIColor(red: exact[0], green: exact[1], blue: exact[2], alpha: exact.count > 3 ? exact[3] : 1) }
                (exact, place) = ([], place + 1)
                i += 1
            case 0x3B where now.to == .fonts:
                flush()
                i += 1
            case let c: if skip > 0 { skip -= 1 } else { bytes.append(c) }; i += 1
            }
        }
        flush()
        for (k, v) in zip(["TopMargin", "LeftMargin", "BottomMargin", "RightMargin"], margins) { known[k] = NSNumber(value: Double(v)) }
        (known["PaperSize"], known["DefaultTabInterval"], known["HyphenationFactor"], known["TextScaling"]) = (paper, NSNumber(value: Double(every)), 0, 1)
        if known["CocoaRTFVersion"] == nil { known["CocoaRTFVersion"] = 80 }
        known["PaperMargin"] = UIEdgeInsets(top: margins[0], left: margins[1], bottom: margins[2], right: margins[3])
    }
    /// Words that say where a link leads to.
    private static func address(_ s: String) -> String {
        guard let r = s.range(of: "HYPERLINK", options: .caseInsensitive) else { return "" }
        let rest = s[r.upperBound...].trimmingCharacters(in: .whitespaces)
        return rest.hasPrefix("\"") ? String(rest.dropFirst().prefix { $0 != "\"" }) : String(rest.prefix { $0 != " " })
    }
    private mutating func flush() {
        if !bytes.isEmpty { words += String(data: Data(bytes), encoding: encoding) ?? String(decoding: bytes, as: UTF8.self); bytes = [] }
        guard !words.isEmpty else { return }
        defer { words = "" }
        switch now.to {
        case .text: if !now.isHidden { out.append(NSAttributedString(string: words, attributes: attributes)) }
        case .fonts: fonts[font, default: ("", "")].name += words
        case .field: field += words
        case .mark: if !levels.isEmpty { levels[levels.count - 1].format = words.trimmingCharacters(in: .whitespaces) }
        case .colors, .exact, .none, .info, .lists: break
        }
    }
    private mutating func put(_ s: String) { if !bytes.isEmpty { words += String(data: Data(bytes), encoding: encoding) ?? ""; bytes = [] }; words += s }
    private var attributes: [NSAttributedString.Key: Any] {
        var a: [NSAttributedString.Key: Any] = [:]
        func ink(_ n: Int) -> UIColor { colors.indices.contains(n) ? colors[n] ?? .black : .black }
        // A font that no table has isn't one, however large it is said to be.
        if fonts[now.font ?? usual] != nil { a[.font] = letters }
        if now.hasStyle {
            let p = now.p.mutableCopy() as! NSMutableParagraphStyle
            if let all = uses[now.list] { p.textLists = Array(all.prefix(now.level + 1)) }
            if now.isCell { p.textBlocks = grids.prefix(deep).compactMap(\.cell) }
            a[.paragraphStyle] = p.copy()
        }
        if colors.indices.contains(now.color), let c = colors[now.color] { a[.foregroundColor] = c }
        if colors.indices.contains(now.ground), let c = colors[now.ground] { a[.backgroundColor] = c }
        if now.under != 0 { a[.underlineStyle] = NSNumber(value: now.under) }
        if now.struck != 0 { a[.strikethroughStyle] = NSNumber(value: now.struck) }
        if let n = now.underInk { a[.underlineColor] = ink(n) }
        if let n = now.struckInk { a[.strikethroughColor] = ink(n) }
        if now.lift != 0 { a[.baselineOffset] = NSNumber(value: Double(now.lift)) }
        if now.raised != 0 { a[.superscript] = NSNumber(value: now.raised) }
        if let k = now.kern, k != 0 { a[.kern] = NSNumber(value: Double(k)) }
        if now.stroke != 0 { a[.strokeWidth] = NSNumber(value: Double(now.stroke)) }
        if let l = now.link, !l.isEmpty { a[.link] = URL(string: l) ?? l as Any }
        return a
    }
    private var letters: UIFont {
        let name = fonts[now.font ?? usual].map { $0.name.trimmingCharacters(in: .whitespaces) } ?? "Helvetica"
        var f = name.hasPrefix(".SF") || name.hasPrefix(".AppleSystem") ? UIFont.systemFont(ofSize: now.size, weight: name.contains("Semibold") ? .semibold : name.contains("Bold") ? .bold : name.contains("Medium") ? .medium : name.contains("Light") ? .light : .regular) : UIFont(name: name, size: now.size) ?? UIFont(name: fonts[now.font ?? usual]?.family == "roman" ? "Times New Roman" : "Helvetica", size: now.size)!
        var t = f.fontDescriptor.symbolicTraits
        if now.isBold { t.insert(.traitBold) }
        if now.isItalic { t.insert(.traitItalic) }
        if t != f.fontDescriptor.symbolicTraits, let d = f.fontDescriptor.withSymbolicTraits(t) { f = UIFont(descriptor: d, size: now.size) }
        return f
    }

    private mutating func word() {
        guard i < d.count else { return }
        let c = d[i]
        func isLetter(_ c: UInt8) -> Bool { c >= 97 && c <= 122 || c >= 65 && c <= 90 }
        guard isLetter(c) else {
            i += 1
            switch c {
            case 0x27:
                let x = i + 1 < d.count ? UInt8(String(decoding: d[i...(i + 1)], as: UTF8.self), radix: 16) : nil
                i = min(d.count, i + 2)
                if skip > 0 { skip -= 1 } else if let x { bytes.append(x) }
            case 0x7E: put("\u{A0}")
            case 0x5F: put("\u{2011}")
            // Where a word may be cut isn't kept.
            case 0x2D: break
            case 0x2A: if now.to == .text { now.to = .none }
            case 10, 13: put("\n"); flush()
            case 0x7B, 0x7D, 0x5C: bytes.append(c)
            default: break
            }
            return
        }
        var k = i
        while k < d.count, isLetter(d[k]) { k += 1 }
        let name = String(decoding: d[i..<k], as: UTF8.self)
        var n: Int?
        let from = k
        if k < d.count, d[k] == 0x2D { k += 1 }
        while k < d.count, d[k] >= 48, d[k] <= 57 { k += 1 }
        if k > from { n = Int(String(decoding: d[from..<k], as: UTF8.self)) }
        if k < d.count, d[k] == 0x20 { k += 1 }
        i = k
        say(name, n)
    }
    /// A paragraph of which nothing was said yet.
    /// The cell at the place of the innermost table. One of which no width is said has a thin grey border, and is as wide as all others, whatever else there is of it.
    private mutating func openCell() {
        guard grids.indices.contains(deep - 1) else { return }
        var g = grids[deep - 1]
        let said = g.all.indices.contains(g.column) ? g.all[g.column] : Said()
        if g.table == nil { g.table = NSTextTable(g.frame, collapses: said.width == nil) } else { g.table!.frame = g.frame }
        var f = said.frame
        if said.width == nil {
            (f.margin, f.padding, f.border) = ([0, 0, 0, 0], [0, 5, 0, 5], [1, 1, 1, 1])
            f.inks = [UIColor?](repeating: UIColor(red: 0.75, green: 0.75, blue: 0.75, alpha: 1), count: 4)
        }
        if colors.indices.contains(said.ground) { f.ground = colors[said.ground] }
        let more = g.all.dropFirst(g.column + 1).prefix { $0.goesOn }.count
        g.cell = NSTextTableBlock(g.table!, row: g.row, column: g.column, columns: 1 + more, width: said.width, frame: f, lies: said.lies)
        grids[deep - 1] = g
    }
    private mutating func endCell() {
        // One that the cell before it goes on in has nothing of its own, and one that ends with a table in it has no line after that.
        if words.isEmpty, bytes.isEmpty, nestEnd == out.length {} else if grids.indices.contains(deep - 1), case let g = grids[deep - 1], g.all.indices.contains(g.column), g.all[g.column].goesOn { bytes = []; words = "" } else { put("\n"); flush() }
        guard grids.indices.contains(deep - 1) else { return }
        (grids[deep - 1].column, grids[deep - 1].isUsed) = (grids[deep - 1].column + 1, true)
        if grids[deep - 1].column < grids[deep - 1].all.count { openCell() }
    }
    /// What begins with `cl` is of a cell, and with `tr` of the table. Sides are named by their first letter.
    private mutating func sayOfCell(_ w: String, _ n: Int?) {
        guard let last = grids.indices.last else { return }
        let sides: [Character: Int] = ["t": 0, "r": 1, "b": 2, "l": 3], points = CGFloat(n ?? 0) / 20
        switch w {
        case "clcbpat": grids[last].next.ground = n ?? 0
        case "clvertalt": grids[last].next.lies = .top
        case "clvertalc": grids[last].next.lies = .middle
        case "clvertalb": grids[last].next.lies = .bottom
        case "clwWidth": grids[last].next.width = points
        case "clmrg": grids[last].next.goesOn = true
        case "cellx": grids[last].all.append(grids[last].next); grids[last].next = Said()
        case "brdrw" where edge.isTable: grids[last].frame.border[edge.side] = points
        case "brdrw": grids[last].next.frame.border[edge.side] = points
        case "brdrcf":
            guard let n, colors.indices.contains(n), let c = colors[n] else { return }
            if edge.isTable { grids[last].frame.inks[edge.side] = c } else { grids[last].next.frame.inks[edge.side] = c }
        default:
            guard let end = w.last, let side = sides[end] else { return }
            if w.hasPrefix("clbrdr") || w.hasPrefix("trbrdr") { edge = (w.hasPrefix("t"), side) }
            if w.hasPrefix("clpad"), w.count == 6 { grids[last].next.frame.padding[side] = points }
            if w.hasPrefix("clmar"), w.count == 6 { grids[last].next.frame.margin[side] = points }
        }
    }
    private mutating func begin() {
        now.p = NSMutableParagraphStyle()
        (now.p.tabStops, now.p.defaultTabInterval, now.p.alignment, now.p.baseWritingDirection) = ([], isCocoa ? 0 : every, .left, .leftToRight)
    }
    private static let quiet: Set<String> = ["stylesheet", "pict", "rsidtbl", "header", "footer", "headerl", "headerr", "footerl", "footerr", "themedata", "colorschememapping", "datastore", "latentstyles", "xmlnstbl", "generator", "object", "bkmkstart", "bkmkend", "NeXTGraphic", "listtext", "pntext"]
    private static let ofLetters: Set<String> = ["f", "fs", "fsmilli", "b", "i"], ofParagraphs: Set<String> = ["pard", "ql", "qr", "qc", "qj", "li", "fi", "ri", "sb", "sa", "sl", "slmult", "slleading", "slminimum", "slmaximum", "tx", "pardeftab", "rtlpar", "ltrpar", "ls"]
    private mutating func say(_ w: String, _ n: Int?) {
        let isOn = n != 0, points = CGFloat(n ?? 0) / 20
        if w == "u", let n {
            let unit = UInt16(truncatingIfNeeded: n)
            if unit >= 0xD800, unit < 0xDC00 { high = unit } else if unit >= 0xDC00, unit < 0xE000 { if let h = high { put(String(decoding: [h, unit], as: UTF16.self)) }; high = nil } else { put(String(decoding: [unit], as: UTF16.self)) }
            skip = now.alone
            return
        }
        flush()
        if now.to == .lists || now.to == .mark {
            switch w {
            case "list": levels = []
            case "listlevel": levels.append(Level())
            case "levelnfc", "levelnfcn": if let k = [0: "{decimal}", 1: "{upper-roman}", 2: "{lower-roman}", 3: "{upper-alpha}", 4: "{lower-alpha}", 23: "{disc}"][n ?? 0], !levels.isEmpty { levels[levels.count - 1].format = k }
            case "levelstartat": if !levels.isEmpty { levels[levels.count - 1].start = n ?? 1 }
            case "levelmarker": now.to = .mark
            case "leveltext", "levelnumbers", "listname": now.to = .none
            case "listid": table = n ?? 0; if !levels.isEmpty { tables[table] = levels; levels = [] }
            case "ls": uses[n ?? 0] = tables[table]?.map { let l = NSTextList(markerFormat: .init($0.format), options: 0); l.startingItemNumber = $0.start; return l }
            default: break
            }
            return
        }
        if Self.ofLetters.contains(w) { now.hasFont = true } else if Self.ofParagraphs.contains(w) { if !now.hasStyle { begin() }; now.hasStyle = true }
        switch w {
        case "listtable", "listoverridetable": now.to = .lists
        case "ls": now.list = n ?? 0
        case "ilvl": now.level = n ?? 0
        case "fonttbl": now.to = .fonts
        case "colortbl": now.to = .colors
        case "expandedcolortbl": now.to = .exact
        case "c", "alpha", "csgray": if now.to == .exact, let n { exact.append(CGFloat(n) / 100_000) }
        case "info": now.to = .info
        case "fldinst": (now.to, field) = (.field, "")
        case "fldrslt": (now.to, now.link) = (.text, field)
        case "fs": now.size = CGFloat(n ?? 24) / 2
        case "fsmilli": now.size = CGFloat(n ?? 12000) / 1000
        case "f": if now.to == .fonts { font = n ?? 0; fonts[font] = ("", "") } else { now.font = n ?? 0 }
        case "deff": usual = n ?? 0
        case "froman", "fswiss", "fmodern", "fnil", "fscript", "fdecor", "ftech": if now.to == .fonts { fonts[font, default: ("", "")].family = String(w.dropFirst()) }
        case "red": own.r = n ?? 0; own.isSaid = true
        case "green": own.g = n ?? 0; own.isSaid = true
        case "blue": own.b = n ?? 0; own.isSaid = true
        case "ansicpg": encoding = [1250: .windowsCP1250, 1251: .windowsCP1251, 1253: .windowsCP1253, 1254: .windowsCP1254, 932: .shiftJIS, 65001: .utf8, 10000: .macOSRoman][n ?? 1252] ?? .windowsCP1252
        case "mac": encoding = .macOSRoman
        case "uc": now.alone = n ?? 1
        case "plain": let old = now; now = Look(); (now.p, now.link, now.to, now.alone) = (old.p, old.link, old.to, old.alone)
        case "b": now.isBold = isOn
        case "i": now.isItalic = isOn
        case "ul": now.under = isOn ? 1 : 0
        case "uldb": now.under = isOn ? 9 : 0
        case "ulth": now.under = isOn ? 2 : 0
        case "uld": now.under = isOn ? 0x101 : 0
        case "uldash": now.under = isOn ? 0x201 : 0
        case "ulw": now.under = isOn ? 0x8001 : 0
        case "ulnone": now.under = 0
        case "strike": now.struck = isOn ? 1 : 0
        case "striked": now.struck = isOn ? 9 : 0
        case "v": now.isHidden = isOn
        case "cf": now.color = n ?? 0
        case "cb", "highlight", "chcbpat": now.ground = n ?? 0
        case "super": now.raised = 1
        case "sub": now.raised = -1
        case "nosupersub": now.raised = 0
        case "ulc": now.underInk = n ?? 0
        case "strikec": now.struckInk = n ?? 0
        case "up": now.lift = CGFloat(n ?? 6) / 2
        case "dn": now.lift = -CGFloat(n ?? 6) / 2
        case "expndtw": now.kern = points
        case "expnd": now.kern = CGFloat(n ?? 0) / 4
        case "strokewidth": now.stroke = points
        case "pard":
            begin()
            (now.list, now.level, now.isCell) = (0, 0, false)
        case "ql": now.p.alignment = .left
        case "qr": now.p.alignment = .right
        case "qc": now.p.alignment = .center
        case "qj": now.p.alignment = .justified
        case "pardirnatural": now.p.baseWritingDirection = .natural
        case "rtlpar": now.p.baseWritingDirection = .rightToLeft
        case "ltrpar": now.p.baseWritingDirection = .leftToRight
        case "li": let first = now.p.firstLineHeadIndent - now.p.headIndent; now.p.headIndent = points; now.p.firstLineHeadIndent = points + first
        case "fi": now.p.firstLineHeadIndent = now.p.headIndent + points
        // From the left, as wide as the paper is between its margins.
        case "ri": now.p.tailIndent = points == 0 ? 0 : paper.width - margins[1] - margins[3] - points
        case "slminimum": now.p.minimumLineHeight = points
        case "slmaximum": now.p.maximumLineHeight = points
        case "sb": now.p.paragraphSpacingBefore = points
        case "sa": now.p.paragraphSpacing = points
        case "sl": if let n, n != 0 { (now.p.minimumLineHeight, now.p.maximumLineHeight) = (abs(points), n < 0 ? abs(points) : 0) }
        case "slmult": if n == 1, now.p.minimumLineHeight > 0 { now.p.lineHeightMultiple = now.p.minimumLineHeight / 12; (now.p.minimumLineHeight, now.p.maximumLineHeight) = (0, 0) }
        case "slleading": now.p.lineSpacing = points
        case "tqr": now.tab = .right
        case "tqc": now.tab = .center
        case "tx": now.p.tabStops = (now.p.ownTabs ?? []) + [NSTextTab(textAlignment: now.tab, location: points)]; now.tab = .left
        case "pardeftab": now.p.defaultTabInterval = points
        case "deftab": every = points
        case "paperw": paper.width = points
        case "paperh": paper.height = points
        case "margt": margins[0] = points
        case "margl": margins[1] = points
        case "margb": margins[2] = points
        case "margr": margins[3] = points
        case "viewkind": known["ViewMode"] = n ?? 0
        case "cocoartf": known["CocoaRTFVersion"] = n ?? 0; isCocoa = true
        case "par": put("\n"); flush(); if !now.isCell { grids = [] }
        case "intbl": now.isCell = true; now.hasStyle = true; deep = 1; if grids.first.map({ $0.cell == nil }) ?? false { openCell() }
        case "itap": deep = max(1, n ?? 1); if now.isCell, grids.indices.contains(deep - 1), grids[deep - 1].cell == nil { openCell() }
        case "trowd":
            flush()
            grids.removeLast(max(0, grids.count - deep))
            if grids.count < deep { grids.append(Grid()) } else if grids[deep - 1].isUsed { (grids[deep - 1].row, grids[deep - 1].column, grids[deep - 1].isUsed) = (grids[deep - 1].row + 1, 0, false) }
            (grids[grids.count - 1].all, grids[grids.count - 1].next, grids[grids.count - 1].cell) = ([], Said(), nil)
        case _ where w.hasPrefix("cl") || w.hasPrefix("trbrdr") || w.hasPrefix("brdr") || w == "cellx": sayOfCell(w, n)
        case "nestcell": endCell()
        case "nestrow": flush(); nestEnd = out.length; deep = max(1, deep - 1)
        // The cells of a table are paragraphs; without one around them they are as if they weren't there.
        case "cell": if now.isCell { deep = 1; grids.removeLast(max(0, grids.count - 1)); endCell() } else if !now.hasStyle { begin(); now.hasStyle = true }
        case "row": if !now.isCell { put("\n"); flush() }
        case "line": put("\u{2028}")
        case "page": put("\u{c}")
        case "tab": put("\t")
        case "emdash": put("\u{2014}")
        case "endash": put("\u{2013}")
        case "lquote": put("\u{2018}")
        case "rquote": put("\u{2019}")
        case "ldblquote": put("\u{201C}")
        case "rdblquote": put("\u{201D}")
        case "bullet": put("\u{2022}")
        case "emspace": put("\u{2003}")
        case "enspace": put("\u{2002}")
        default: if Self.quiet.contains(w) { now.to = .none }
        }
    }
}

/// Each look is said where it begins, as it differs from the one before it.
nonisolated struct RtfWriter {
    private var fonts: [String] = [], colors: [(Int, Int, Int, Int)] = [(255, 255, 255, 100_000)], lists: [[NSTextList]] = []
    private(set) var page = ""

    init(_ t: NSAttributedString, _ a: [NSAttributedString.DocumentAttributeKey: Any]) {
        let s = t.string as NSString
        var body = "", at = 0, style: String?, was: [String: String] = [:], item = 0, inside: [NSTextTableBlock] = []
        // The cells that each row of a table has.
        var rows: [ObjectIdentifier: [Int: [NSTextTableBlock]]] = [:]
        t.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: s.length), options: []) { p, _, _ in
            for c in (p as? NSParagraphStyle)?.cells ?? [] where rows[ObjectIdentifier(c.table)]?[c.row]?.contains(where: { $0 === c }) != true { rows[ObjectIdentifier(c.table), default: [:]][c.row, default: []].append(c) }
        }
        while at < s.length {
            let r = s.paragraphRange(for: NSRange(location: at, length: 0)), own = t.attribute(.paragraphStyle, at: r.location, effectiveRange: nil) as? NSParagraphStyle
            let cells = own?.cells ?? []
            for (k, c) in cells.enumerated() where k >= inside.count || inside[k].table !== c.table || inside[k].row != c.row { body += row(c, k + 1, rows[ObjectIdentifier(c.table)]!) }
            if inside != cells { style = nil }
            inside = cells
            let list = own?.textLists.last, p = Self.rule(own) + (list == nil ? "" : place(own!.textLists))
            at = NSMaxRange(r)
            if p != style { body += p; (was["color"], was["strokeInk"]) = (nil, nil); if list == nil || style == nil || !p.contains("\\ls") || p != style { item = 0 }; style = p }
            item += 1
            // Who doesn't know lists reads what stands before an item here.
            var before = list.map { "{\\listtext\t\(Self.plain($0.marker(forItemNumber: $0.startingItemNumber + item - 1)))\t}" } ?? ""
            t.enumerateAttributes(in: r, options: []) { a, r, _ in
                let now = look(a), words = before + Self.plain(s.substring(with: r)), new = now.filter { was[$0.key] != $0.value }, gone = was.keys.filter { now[$0] == nil }, held = was
                (was, before) = (now, "")
                func says(_ some: ArraySlice<String>) -> String { some.compactMap { k in new[k] ?? (gone.contains(k) ? Self.ends[k] : nil) }.joined() }
                let letters = says(Self.order[..<4]), rest = says(Self.order[4...]), one = (letters.isEmpty ? "" : "\n" + letters + " ") + rest + words
                // What is said in a group is over after it.
                if let to = (a[.link] as? URL)?.absoluteString ?? a[.link] as? String { body += "{\\field{\\*\\fldinst{HYPERLINK \"\(Self.plain(to))\"}}{\\fldrslt \(one)}}"; was = held } else { body += one }
            }
            guard !cells.isEmpty else { continue }
            // The last paragraph of a cell ends with it, and with the last cell its row.
            let next = at < s.length ? (t.attribute(.paragraphStyle, at: at, effectiveRange: nil) as? NSParagraphStyle)?.cells ?? [] : []
            for (k, c) in cells.enumerated().reversed() where k >= next.count || next[k] !== c {
                if k == cells.count - 1, body.hasSuffix("\\\n") { body.removeLast(2) }
                body += k > 0 ? "\\nestcell " : "\\cell "
                let all = rows[ObjectIdentifier(c.table)]!, more = k < next.count && next[k].table === c.table
                for _ in 1..<max(1, c.columns) { body += "\n\\pard\\intbl\\itap\(k + 1)\(k > 0 ? "\\nestcell" : "\\cell") " }
                if !more || next[k].row != c.row { body += (c.row == all.keys.max() ? "\\lastrow" : "") + (k > 0 ? "\\nestrow" : "\\row\n") } else { body += "\n" }
            }
        }
        let table = fonts.enumerated().map { i, f in (i > 0 && i % 3 == 0 ? "\n" : "") + "\\f\(i)\\\(f.hasPrefix(".") ? "fnil" : f.hasPrefix("Times") ? "froman" : f.hasPrefix("Courier") || f.hasPrefix("Menlo") ? "fmodern" : f.hasPrefix("Helvetica") || f.hasPrefix("Arial") ? "fswiss" : "fnil")\\fcharset0 \(f);" }.joined()
        let known = lists.isEmpty ? "" : "{\\*\\listtable" + lists.enumerated().map { i, l in "{\\list\\listtemplateid\(i + 1)\\listhybrid" + l.enumerated().map { Self.level($1, $0, 100 * i + $0 + 1) }.joined() + "{\\listname ;}\\listid\(i + 1)}" }.joined() + "}\n{\\*\\listoverridetable" + lists.indices.map { "{\\listoverride\\listid\($0 + 1)\\listoverridecount0\\ls\($0 + 1)}" }.joined() + "}\n"
        if !rows.isEmpty { body = "\\deftab720\n" + body }
        page = "{\\rtf1\\ansi\\ansicpg1252\\cocoartf2908\n\\cocoatextscaling1\\cocoaplatform1{\\fonttbl\(table)}\n{\\colortbl;" + colors.map { "\\red\($0.0)\\green\($0.1)\\blue\($0.2);" }.joined() + "}\n{\\*\\expandedcolortbl;" + colors.enumerated().map { i, c in i == 0 ? ";" : "\\cssrgb\\c\(Self.part(c.0))\\c\(Self.part(c.1))\\c\(Self.part(c.2))" + (c.3 < 100_000 ? "\\c\(c.3)" : "") + ";" }.joined() + "}\n" + known + body + "}"
    }
    /// What a row says of its cells before it has them.
    private mutating func row(_ first: NSTextTableBlock, _ deep: Int, _ all: [Int: [NSTextTableBlock]]) -> String {
        func edge(_ name: String, _ f: TableFrame, _ side: Int) -> String { "\\\(name)" + (f.border[side] > 0 ? "\\brdrs\\brdrw\(Self.twips(f.border[side]))\\brdrcf\(ink(f.inks[side] ?? .black)) " : "\\brdrnil ") }
        let f = first.table.frame, rows = all.keys.sorted(), hasEdge = f.border.contains { $0 > 0 }, count = all.values.joined().reduce(1) { max($0, $1.column + $1.columns) }
        var s = "\n\\itap\(deep)\\trowd \\taflags0 \\trgaph108\\trleft-108 "
        // The table has its upper edge in the first row and its lower one in the last.
        if !hasEdge || first.row == rows[0] { s += edge("trbrdrt", f, 0) }
        s += edge("trbrdrl", f, 3)
        if !hasEdge { s += edge("trbrdrt", f, 0) } else if first.row == rows.last { s += edge("trbrdrb", f, 2) }
        s += edge("trbrdrr", f, 1) + "\n"
        for c in all[first.row] ?? [] {
            let b = c.frame
            for k in 0..<c.columns {
                s += (c.columns > 1 ? k == 0 ? "\\clmgf " : "\\clmrg " : "") + "\\clvertal\(c.verticalAlignment == .top ? "t" : c.verticalAlignment == .middle ? "c" : "b") " + (b.ground.map { "\\clcbpat\(ink($0)) " } ?? "\\clshdrawnil ")
                if c.contentWidth > 0 { s += "\\clwWidth\(Int(c.contentWidth * 20))\\clftsWidth3 " }
                for (n, i) in [("t", 0), ("l", 3), ("b", 2), ("r", 1)] { s += "\\clmar\(n)\(Self.twips(b.margin[i])) " }
                for (n, i) in [("t", 0), ("l", 3), ("b", 2), ("r", 1)] { s += edge("clbrdr" + n, b, i) }
                for (n, i) in [("t", 0), ("l", 3), ("b", 2), ("r", 1)] { s += "\\clpad\(n)\(Self.twips(b.padding[i])) " }
                s += "\\gaph\\cellx\(8640 / count * (c.column + k + 1))\n"
            }
        }
        return s
    }
    private static func twips(_ x: CGFloat) -> Int { Int((x * 20).rounded()) }
    private static func part(_ x: Int) -> Int { Int((Double(x) / 255 * 100_000).rounded()) }
    /// What a paragraph says of the list that it is in: one that begins as another one did is that one.
    private mutating func place(_ all: [NSTextList]) -> String {
        let n = lists.firstIndex { $0[0] === all[0] || $0[0] == all[0] } ?? lists.count
        if n == lists.count { lists.append(all) } else if lists[n].count < all.count { lists[n] = all }
        return "\\ls\(n + 1)\\ilvl\(all.count - 1)"
    }
    private static func level(_ l: NSTextList, _ deep: Int, _ id: Int) -> String {
        let kind = ["{decimal}": 0, "{upper-roman}": 1, "{lower-roman}": 2, "{upper-alpha}": 3, "{upper-latin}": 3, "{lower-alpha}": 4, "{lower-latin}": 4].first { l.markerFormat.rawValue.hasPrefix($0.key) }?.value
        let words = kind == nil ? "\\'01\\uc0\\u\(l.marker(forItemNumber: 1).utf16.first ?? 8226) ;" : "\\'01\\'0\(deep);", to = 720 * (deep + 1)
        return "{\\listlevel\\levelnfc\(kind ?? 23)\\levelnfcn\(kind ?? 23)\\leveljc0\\leveljcn0\\levelfollow0\\levelstartat\(l.startingItemNumber)\\levelspace360\\levelindent0{\\*\\levelmarker \(plain(l.markerFormat.rawValue))}{\\leveltext\\leveltemplateid\(id)\(words)}{\\levelnumbers\(kind == nil ? "" : "\\'01");}\\fi-360\\li\(to)\\lin\(to) }"
    }
    private static let order = ["font", "italic", "bold", "size", "color", "ground", "kern", "lift", "raised", "under", "struck", "stroke", "strokeInk"]
    private static let ends = ["bold": "\\b0", "italic": "\\i0", "color": "\\cf0 ", "ground": "\\cb1 ", "lift": "\\up0 ", "raised": "\\nosupersub ", "kern": "\\kerning1\\expnd0\\expndtw0 ", "under": "\\ulnone ", "struck": "\\strike0\\striked0 ", "stroke": "\\outl0\\strokewidth0 "]
    private mutating func look(_ a: [NSAttributedString.Key: Any]) -> [String: String] {
        let f = a[.font] as? UIFont ?? HtmlWriter.plain, signs = f.fontDescriptor.symbolicTraits
        func number(_ k: NSAttributedString.Key) -> Double { (a[k] as? NSNumber)?.doubleValue ?? 0 }
        if !fonts.contains(f.fontName) { fonts.append(f.fontName) }
        var o = ["font": "\\f\(fonts.firstIndex(of: f.fontName)!)", "size": "\\fs\(Int((f.pointSize * 2).rounded()))" + ((f.pointSize * 2).rounded() == f.pointSize * 2 ? "" : "\\fsmilli\(Int((f.pointSize * 1000).rounded()))")]
        if signs.contains(.traitBold) { o["bold"] = "\\b" }
        if signs.contains(.traitItalic) { o["italic"] = "\\i" }
        o["color"] = "\\cf\(a[.foregroundColor].map { ink($0) } ?? 0) "
        if let g = a[.backgroundColor] { let n = ink(g); o["ground"] = "\\cb\(n) " }
        let lift = number(.baselineOffset), kern = number(.kern)
        if lift != 0 { o["lift"] = lift > 0 ? "\\up\(Int((lift * 2).rounded())) " : "\\dn\(Int((-lift * 2).rounded())) " }
        if kern == 0, a[.kern] != nil { o["kern"] = "\\expnd0\\expndtw0\\kerning0\n" }
        if kern != 0 { o["kern"] = "\\kerning1\\expnd\(Int((kern * 4).rounded()))\\expndtw\(Int((kern * 20).rounded()))\n" }
        if number(.superscript) != 0 { o["raised"] = number(.superscript) > 0 ? "\\super " : "\\sub " }
        func line(_ key: NSAttributedString.Key) -> Int { a[key].map { ink($0) } ?? 0 }
        if number(.underlineStyle) != 0 { o["under"] = "\\\([2: "ulth", 9: "uldb", 0x101: "uld", 0x201: "uldash", 0x8001: "ulw"][Int(number(.underlineStyle))] ?? "ul") \\ulc\(line(.underlineColor)) " }
        if number(.strikethroughStyle) != 0 { o["struck"] = "\\strike \\strikec\(line(.strikethroughColor)) " }
        if number(.strokeWidth) == 0, a[.strokeWidth] != nil { o["stroke"] = "\\outl0\\strokewidth0 "; o["strokeInk"] = "\\strokec\(line(.strokeColor)) " }
        if number(.strokeWidth) != 0 { o["stroke"] = "\\outl\\strokewidth\(Int((number(.strokeWidth) * 20).rounded())) \\strokec\(line(.strokeColor)) " }
        return o
    }
    private mutating func ink(_ x: Any) -> Int {
        guard let c = x as? UIColor else { return 0 }
        var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ x: CGFloat) -> Int { Int((max(0, min(1, x)) * 255).rounded()) }
        let one = (byte(r), byte(g), byte(b), Int((a * 100_000).rounded()))
        if let i = colors.dropFirst().firstIndex(where: { $0 == one }) { return i + 1 }
        colors.append(one)
        return colors.count
    }
    private static func rule(_ given: NSParagraphStyle?) -> String {
        let p = given ?? .default
        var s = "\\pard" + (p.cells.isEmpty ? "" : "\\intbl\\itap\(p.cells.count)")
        let tabs = p.ownTabs ?? p.tabStops ?? []
        for t in tabs { s += (t.alignment == .right ? "\\tqr" : t.alignment == .center ? "\\tqc" : "") + "\\tx\(twips(t.location))" }
        if p.defaultTabInterval > 0 { s += "\\pardeftab\(twips(p.defaultTabInterval))" }
        if p.headIndent != 0 { s += "\\li\(twips(p.headIndent))" }
        if p.firstLineHeadIndent != p.headIndent { s += "\\fi\(twips(p.firstLineHeadIndent - p.headIndent))" }
        if p.tailIndent < 0 { s += "\\ri\(twips(-p.tailIndent))" }
        if p.lineHeightMultiple > 0 { s += "\\sl\(Int((p.lineHeightMultiple * 240).rounded()))\\slmult1" } else if p.minimumLineHeight > 0 { s += "\\slminimum\(twips(p.minimumLineHeight))" }
        if p.lineSpacing > 0 { s += "\\slleading\(twips(p.lineSpacing))" }
        if p.paragraphSpacingBefore > 0 { s += "\\sb\(twips(p.paragraphSpacingBefore))" }
        if p.paragraphSpacing > 0 { s += "\\sa\(twips(p.paragraphSpacing))" }
        switch p.baseWritingDirection { case .rightToLeft: s += "\\rtlpar"; case .leftToRight: break; default: s += "\\pardirnatural" }
        switch p.alignment { case .left: s += "\\ql"; case .right: s += "\\qr"; case .center: s += "\\qc"; case .justified: s += "\\qj"; default: break }
        return s + "\\partightenfactor0\n"
    }
    private static func plain(_ s: String) -> String {
        var out = "", isOpen = false
        for c in s.unicodeScalars {
            switch c {
            case "\\": out += "\\\\"
            case "{": out += "\\{"
            case "}": out += "\\}"
            case "\n": out += "\\\n"
            case "\t": out += "\t"
            case "\u{2028}": out += "\\line "
            case "\u{A0}": out += "\\'a0"
            case _ where c.value < 128: out.unicodeScalars.append(c)
            default:
                if let b = String(c).data(using: .windowsCP1252)?.first { out += String(format: "\\'%02x", b) } else { out += (isOpen ? "" : "\\uc0") + String(c).utf16.map { "\\u\($0) " }.joined(); isOpen = true }
            }
        }
        return out
    }
}
