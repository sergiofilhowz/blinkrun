import Foundation

// The fonts of a file of PDF: which glyph, which letter and what width the bytes of a text stand for. The shapes are the painter's to draw, so
// what isn't a font as it knows them (the older kinds of PostScript's) becomes one here.

/// A font's file at a size, as lists know one.
final class PDFFace: SizedFont {
    let listName: String, listFile: [UInt8], listSize: CGFloat
    let listKind: UInt32, listWeight: CGFloat, listSlant: CGFloat = 0, listAxes: [(tag: UInt32, value: CGFloat)]
    private init(_ n: String, _ f: [UInt8], _ s: CGFloat, _ k: UInt32, _ w: CGFloat, _ a: [(tag: UInt32, value: CGFloat)]) { (listName, listFile, listSize, listKind, listWeight, listAxes) = (n, f, s, k, w, a) }
    nonisolated(unsafe) private static var made = 0
    convenience init(file: [UInt8]) { Self.made += 1; self.init("pdf \(Self.made)", file, 1, 0, 400, []) }
    /// The letters that stand in for a font that isn't in the file: those of Courier, Times or Helvetica, as the painter finds them by name. Said of them is what CoreText's
    /// fonts say: how high the capitals are, whether they lean by themselves and, of those with serifs, how high an x is and a d.
    convenience init(fixed: Bool, serif: Bool, bold: Bool, italic: Bool) {
        let family = fixed ? "Courier" : serif ? "Times New Roman" : "Helvetica", small: CGFloat = bold ? italic ? 0.439 : 0.4565 : italic ? 0.4302 : 0.4473
        var a: [(tag: UInt32, value: CGFloat)] = [(0x6361_7048, fixed ? 0.5869 : serif ? 0.6621 : bold ? 0.7197 : 0.7173), (0x6974_616C, italic ? 1 : 0)]
        if serif, !fixed { a += [(0x7365_7266, 1), (0x736D_616C, small / 0.6621 / 0.701)]; if bold, !italic { a.append((0x7461_6C6C, 0.944)) } }
        self.init("pdf \(family) \(bold) \(italic)", Array(family.utf8), 1, 4, bold ? 700 : 400, a)
    }
    func sized(_ s: CGFloat) -> PDFFace { if s == listSize { return self }; let f = PDFFace(listName, listFile, s, listKind, listWeight, listAxes); (f.spoken, f.listTitle) = (spoken, listTitle); return f }
    /// What its glyphs say, for who writes another file with them.
    private final class Says { var all: [CGGlyph: String] = [:] }
    private var spoken = Says()
    var says: [CGGlyph: String] { get { spoken.all } set { spoken.all = newValue } }
    var listTitle = "Font"
    func listPicture(_ text: String) -> CGRect? { nil }
    func listAdvance(_ glyph: CGGlyph) -> CGFloat { 0 }
}

/// What the bytes of a text are numbers of, as a file says it in a little language.
final class PDFMap {
    /// Where codes of one, two, three and four bytes lie.
    private var spaces: [(low: [UInt8], high: [UInt8])] = []
    private var ranges: [(low: Int, high: Int, to: Int)] = [], single: [Int: Int] = [:], texts: [Int: String] = [:], textRanges: [(low: Int, high: Int, to: [UInt16])] = [], sorted = false
    private(set) var isDown = false
    /// The code itself is its number; or, in the second kind, the letter.
    private(set) var isPlain = false
    var isLetters = false
    init() {}
    static func named(_ n: String) -> PDFMap {
        let m = PDFMap()
        m.isDown = n.hasSuffix("-V") || n == "V"
        if n.hasPrefix("Identity") { m.isPlain = true; m.spaces = [([0, 0], [255, 255])]; return m }
        guard n.contains("UCS2") || n.contains("UTF16") else { unready("the character map \(n) of a PDF") }
        m.isLetters = true
        m.spaces = [([0, 0], [0xD7, 255]), ([0xE0, 0], [255, 255]), ([0xD8, 0, 0xDC, 0], [0xDB, 255, 0xDF, 255])]
        return m
    }
    init(_ s: PDFStream) {
        if let t = s.dict["UseCMap"] { take(t.name.map(Self.named) ?? { if case .stream(let o) = t { PDFMap(o) } else { PDFMap() } }()) }
        isDown = s.dict.whole("WMode") == 1
        guard let b = s.bytes else { return }
        var r = PDFReader(PDFBytes(Data(b)), file: nil), held: [PDFThing] = []
        func code(_ t: PDFThing) -> (Int, Int)? { if case .text(let b) = t { (b.reduce(0) { $0 << 8 | Int($1) }, b.count) } else { nil } }
        func units(_ t: PDFThing) -> [UInt16]? { if case .text(let b) = t { b.count == 1 ? [UInt16(b[0])] : stride(from: 0, to: b.count - 1, by: 2).map { UInt16(b[$0]) << 8 | UInt16(b[$0 + 1]) } } else if let n = t.name { PDFFont.letter(n).map { Array($0.utf16) } } else { nil } }
        func text(_ u: [UInt16]) -> String { String(decoding: u, as: UTF16.self) }
        while true {
            switch r.next() {
            case .end: return
            case .thing(let t): held.append(t); if held.count > 4096 { held.removeFirst(1024) }
            case .word(let w):
                switch w {
                case "endcodespacerange": for i in stride(from: 0, to: held.count - 1, by: 2) { if case .text(let a) = held[i], case .text(let b) = held[i + 1], a.count == b.count, !a.isEmpty { spaces.append((a, b)) } }
                case "endcidchar": for i in stride(from: 0, to: held.count - 1, by: 2) { if let (c, n) = code(held[i]), let to = held[i + 1].whole { single[c | n << 32] = to } }
                case "endcidrange": for i in stride(from: 0, to: held.count - 2, by: 3) { if let (a, n) = code(held[i]), let (b, _) = code(held[i + 1]), let to = held[i + 2].whole { ranges.append((a | n << 32, b | n << 32, to)) } }
                case "endbfchar": for i in stride(from: 0, to: held.count - 1, by: 2) { if let (c, _) = code(held[i]), let u = units(held[i + 1]) { texts[c] = text(u) } }
                case "endbfrange":
                    for i in stride(from: 0, to: held.count - 2, by: 3) {
                        guard let (a, _) = code(held[i]), let (b, _) = code(held[i + 1]), b >= a else { continue }
                        if let l = held[i + 2].list { for (k, t) in l.items.enumerated() where a + k <= b { if let u = units(t) { texts[a + k] = text(u) } } }
                        else if let u = units(held[i + 2]) { textRanges.append((a, b, u)) }
                    }
                case "usecmap": if let n = held.last?.name { take(.named(n)) }
                case "def": if held.count > 1, held[held.count - 2].name == "WMode" { isDown = held.last?.whole == 1 }
                default: break
                }
                held = []
            }
        }
    }
    private func take(_ o: PDFMap) { (spaces, ranges, single, isPlain, isLetters, isDown) = (o.spaces, o.ranges, o.single, o.isPlain, o.isLetters, o.isDown) }
    var hasTexts: Bool { !texts.isEmpty || !textRanges.isEmpty }
    /// The next code from here on, and how many bytes it has.
    func next(_ b: [UInt8], _ at: Int) -> (code: Int, count: Int) {
        for n in 1...4 where at + n <= b.count {
            for s in spaces where s.low.count == n {
                if (0..<n).allSatisfy({ b[at + $0] >= s.low[$0] && b[at + $0] <= s.high[$0] }) { return ((0..<n).reduce(0) { $0 << 8 | Int(b[at + $1]) }, n) }
            }
        }
        let n = min(b.count - at, spaces.map(\.low.count).min() ?? 2)
        return ((0..<n).reduce(0) { $0 << 8 | Int(b[at + $1]) }, n)
    }
    func cid(_ c: Int, _ n: Int) -> Int {
        if isPlain { return c }
        let k = c | n << 32
        if let one = single[k] { return one }
        if !sorted { ranges.sort { $0.low < $1.low }; sorted = true }
        var a = 0, b = ranges.count
        while a < b { let m = (a + b) / 2; if ranges[m].high < k { a = m + 1 } else { b = m } }
        return a < ranges.count && ranges[a].low <= k ? ranges[a].to + k - ranges[a].low : 0
    }
    func text(_ c: Int) -> String? {
        if let t = texts[c] { return t }
        guard let r = textRanges.first(where: { $0.low <= c && c <= $0.high }), var u = Optional(r.to), let last = u.popLast() else { return nil }
        // The last unit counts on, and carries over into the letter beyond the first plane.
        if let high = u.last, high & 0xFC00 == 0xD800 { let v = (Int(high & 0x3FF) << 10 | Int(last & 0x3FF)) + c - r.low; u[u.count - 1] = 0xD800 | UInt16(truncatingIfNeeded: v >> 10); u.append(0xDC00 | UInt16(v & 0x3FF)) }
        else { u.append(UInt16(truncatingIfNeeded: Int(last) + c - r.low)) }
        return String(decoding: u, as: UTF16.self)
    }
}

@_spi(Modules) public final class PDFFont {
    /// One code of a text.
    struct Sign { var code: Int, count: Int, glyph: CGGlyph?, text: String?, wide: CGFloat; var down: (CGFloat, CGFloat, CGFloat)? }
    let dict: PDFDict
    public let name: String
    private var parts: PDFDict, map: PDFMap?, letters: PDFMap?, wide: [Int: CGFloat] = [:], usual: CGFloat = 0, downs: [Int: (CGFloat, CGFloat, CGFloat)] = [:], usualDown: (CGFloat, CGFloat) = (880, -1000)
    private var names: [Int: String] = [:], glyphs: [Int: CGGlyph] = [:], known: [Int: Sign] = [:], toGlyph: [UInt8]?
    /// The font to draw with, if it is in the file; else one that stands in, whose glyphs are letters.
    private(set) var face: PDFFace
    private(set) var isStand = true
    /// A font whose glyphs are little drawings: what each says, and the way from them to the text.
    private(set) var drawings: [String: PDFStream]?, matrix = CGAffineTransform(scaleX: 0.001, y: 0.001), has: PDFDict?
    private let marks: Int
    var isDown: Bool { map?.isDown ?? false }
    var isComposite: Bool { map != nil }
    public var ascent: CGFloat, descent: CGFloat

    /// What a glyph's name says.
    static func letter(_ n: String) -> String? {
        if let c = PDFNames.letters[n], let u = Unicode.Scalar(c) { return String(u) }
        let bare = n.split(separator: ".", omittingEmptySubsequences: false).first.map(String.init) ?? n
        if bare.isEmpty { return nil }
        if bare != n { return letter(bare) }
        if bare.contains("_") { let all = bare.split(separator: "_").map { letter(String($0)) }; return all.contains { $0 == nil } ? nil : all.compactMap { $0 }.joined() }
        func hex(_ s: Substring) -> String? { UInt32(s, radix: 16).flatMap(Unicode.Scalar.init).map { String($0) } }
        if n.hasPrefix("uni"), n.utf8.count >= 7 { let u = n.dropFirst(3); return (u.utf8.count % 4 == 0 && u.utf8.count > 4 ? stride(from: 0, to: u.utf8.count, by: 4).map { hex(u.dropFirst($0).prefix(4)) ?? "" }.joined() : hex(u.prefix(4))) }
        if let i = PDFNames.ofSigns[n], let u = Unicode.Scalar(PDFNames.dingbats[i]) { return String(u) }
        if n.hasPrefix("u"), (5...7).contains(n.utf8.count) { return hex(n.dropFirst()) }
        return nil
    }
    private static func page(_ n: String?) -> [UInt32]? { switch n { case "WinAnsiEncoding": PDFNames.windows; case "MacRomanEncoding": PDFNames.mac; case "StandardEncoding": PDFNames.standard; default: nil } }

    public init(_ d: PDFDict) {
        dict = d
        let kind = d.name("Subtype") ?? "", below = kind == "Type0" ? d.list("DescendantFonts")?.first?.dict : nil
        parts = below ?? d
        let looks = parts.dict("FontDescriptor"), full = d.name("BaseFont") ?? looks?.name("FontName") ?? ""
        name = full.utf8.count > 7 && Array(full.utf8)[6] == 43 ? String(full.dropFirst(7)) : full
        marks = looks?.whole("Flags") ?? 0
        let low = name.lowercased(), bold = low.contains("bold") || low.contains("black") || low.contains("heavy") || (looks?.number("StemV") ?? 0) > 140, italic = low.contains("italic") || low.contains("oblique") || marks & 64 != 0
        let fixed = low.contains("courier") || low.contains("mono") || marks & 1 != 0, sans = ["helvetica", "arial", "sans", "verdana", "tahoma", "calibri", "myriad"].contains { low.contains($0) }, serif = !sans && (marks & 2 != 0 || ["times", "serif", "georgia", "garamond", "palatino", "roman"].contains { low.contains($0) })
        face = PDFFace(fixed: fixed, serif: serif || low.hasPrefix("symbol"), bold: bold, italic: italic)
        // Those of Helvetica, Times New Roman, Courier, Symbol and Zapf Dingbats
        let (up, down): (CGFloat, CGFloat) = low.hasPrefix("symbol") ? (701.17, 298.83) : low.contains("dingbats") ? (813.96, 176.76) : fixed ? (753.91, 246.09) : serif ? (891.11, 216.31) : (770.02, 229.98)
        (ascent, descent) = (looks?.number("Ascent").flatMap { $0 == 0 ? nil : $0 } ?? up, looks?.number("Descent").flatMap { $0 == 0 ? nil : -abs($0) } ?? -down)
        if case .stream(let s)? = d["ToUnicode"] { letters = PDFMap(s) } else if d.name("ToUnicode")?.hasPrefix("Identity") == true { letters = PDFMap(); letters!.isLetters = true }
        if kind == "Type0" {
            switch d["Encoding"] { case .name(let n)?: map = .named(n); case .stream(let s)?: map = PDFMap(s); default: map = .named("Identity-H") }
            usual = parts.number("DW") ?? 1000
            read(parts.list("W") ?? [], 1) { wide[$0] = $1[0] }
            if let d = parts.numbers("DW2"), d.count == 2 { usualDown = (d[0], d[1]) }
            read(parts.list("W2") ?? [], 3) { downs[$0] = ($1[0], $1[1], $1[2]) }
            toGlyph = parts.stream("CIDToGIDMap")?.bytes
            load(looks)
            return
        }
        let first = d.whole("FirstChar") ?? 0
        for (i, w) in (d.list("Widths") ?? []).enumerated() { if let w = w.number { wide[first + i] = w } }
        usual = looks?.number("MissingWidth") ?? 0
        // The names of its codes: those of a page, and what differs from them.
        let says = d["Encoding"], base = says?.name ?? says?.dict?.name("BaseEncoding")
        let symbol = low.contains("symbol") && !low.contains("segoe"), dingbats = low.contains("dingbat")
        let none = ["FontFile", "FontFile2", "FontFile3"].allSatisfy { looks?.all[$0] == nil }
        let page = Self.page(base) ?? (none || says != nil && marks & 4 == 0 ? none && symbol ? PDFNames.symbol : none && dingbats ? PDFNames.dingbats : PDFNames.standard : nil)
        if let page { for (i, c) in page.enumerated() where c != 0 { names[i + 32] = symbol && none || dingbats && none ? "u" + String(c, radix: 16, uppercase: true).padded(4) : PDFNames.names[c] } }
        if let d = says?.dict?.list("Differences") { var c = 0; for t in d { if let n = t.whole { c = n } else if let n = t.name { names[c] = n; c += 1 } } }
        if kind == "Type3" {
            drawings = [:]
            for (n, t) in d.dict("CharProcs")?.all ?? [:] { if case .stream(let s)? = d.file?.real(t) ?? PDFFile.bare(t) { drawings![n] = s } }
            (matrix, has) = (d.matrix("FontMatrix") ?? matrix, d.dict("Resources"))
            if let b = d.box("FontBBox"), b.height > 0 { (ascent, descent) = (b.maxY * matrix.d * 1000, b.minY * matrix.d * 1000) }
            return
        }
        load(looks)
        // One of those that every reader has to know.
        if wide.isEmpty, isStand || usual == 0 {
            if fixed { usual = 600 }
            else if symbol || dingbats { for (i, w) in (symbol ? PDFNames.ofSymbol : PDFNames.ofDingbats).enumerated() { wide[i + 32] = w } }
            else { let all = serif ? bold ? italic ? PDFNames.serifBoldItalic : PDFNames.serifBold : italic ? PDFNames.serifItalic : PDFNames.serif : bold ? PDFNames.sansBold : PDFNames.sans; for (c, n) in names { if let u = PDFNames.letters[n], let w = all[u] { wide[c] = w } } }
        }
    }
    /// Widths as composite fonts have them: a first number and a list, or a first and a last one and what all between have.
    private func read(_ all: [PDFThing], _ n: Int, _ put: (Int, [CGFloat]) -> Void) {
        var i = 0
        while i + 1 < all.count, let a = all[i].whole {
            if let l = all[i + 1].list {
                let v = l.items.compactMap { (dict.file?.real($0) ?? $0).number }
                for k in 0..<(v.count / n) { put(a + k, Array(v[(k * n)..<(k * n + n)])) }
                i += 2
            } else if i + 1 + n < all.count, let b = all[i + 1].whole {
                let v = all[(i + 2)..<(i + 2 + n)].compactMap(\.number)
                if v.count == n, b >= a, b - a < 65_536 { for c in a...b { put(c, v) } }
                i += 2 + n
            } else { return }
        }
    }
    private func load(_ looks: PDFDict?) {
        guard let looks else { return }
        let bytes: [UInt8]
        if case .stream(let s)? = looks["FontFile3"] ?? looks["FontFile2"] ?? looks["FontFile"], let b = s.bytes, b.count > 32 { bytes = b } else { return }
        let start = Array(bytes[0..<4])
        func take(_ f: [UInt8]) { (face, isStand) = (PDFFace(file: f), false) }
        if start == [0, 1, 0, 0] || start == Array("true".utf8) || start == Array("OTTO".utf8) || start == Array("ttcf".utf8) {
            let f = OldFont.Tables(bytes)
            guard f.isWhole else { return }
            take(bytes)
            if let r = f["CFF "], let c = OldFont(compact: Array(bytes[r])) { number(c) } else if map == nil { number(f) }
        } else if start[0] == 1, let c = OldFont(compact: bytes) {
            take(OldFont.wrapped(bytes, c.count, c.units))
            number(c)
        } else if let c = OldFont(typeOne: bytes) {
            take(OldFont.wrapped(OldFont.compact(c.shapes, c.units), c.count, c.units))
            number(c)
        }
    }
    /// Which glyph each code has: by its name, or as the font itself numbers them.
    private func number(_ f: OldFont) {
        if map != nil { if f.isNumbered { for (g, c) in f.numbers.enumerated() { glyphs[c] = CGGlyph(g) } } else if toGlyph == nil { for g in 0..<f.count { glyphs[g] = CGGlyph(g) } }; return }
        var of: [String: Int] = [:]
        for (g, n) in f.names.enumerated() where of[n] == nil { of[n] = g }
        for (c, n) in f.codes where names[c] == nil || marks & 4 != 0 && dict["Encoding"] == nil { names[c] = n }
        for (c, n) in names { if let g = of[n] ?? (n == "nbspace" ? of["space"] : n == "sfthyphen" ? of["hyphen"] : nil) { glyphs[c] = CGGlyph(g) } }
        for (c, g) in f.direct where glyphs[c] == nil { glyphs[c] = CGGlyph(g) }
    }
    private func number(_ f: OldFont.Tables) {
        let all = f.letters(), posts = f.posts(), none = f["cmap"] == nil && posts.isEmpty
        func unicode(_ c: Int) -> Int? { names[c].flatMap { n in PDFFont.letter(n).flatMap { all.windows[Int($0.unicodeScalars.first!.value)] } } }
        func old(_ c: Int) -> Int? { names[c].flatMap { PDFNames.letters[$0] }.flatMap { u in PDFNames.mac.firstIndex(of: u) }.flatMap { all.mac[$0 + 32] } }
        func own(_ c: Int) -> Int? { all.symbol[c] ?? all.symbol[0xF000 + c] ?? all.symbol[0xF100 + c] ?? all.mac[c] }
        let signs = marks & 4 != 0 && marks & 32 == 0, plain = PDFNames.standard
        for c in 0..<256 {
            let named = names[c] == nil ? nil : unicode(c) ?? old(c) ?? names[c].flatMap { posts[$0] ?? ($0.hasPrefix("g") ? Int($0.dropFirst()) : nil) }
            let g = dict["Encoding"] == nil || signs && !all.symbol.isEmpty ? own(c) ?? named : named ?? own(c)
            if let g = g ?? (none ? c : nil) ?? all.windows[c >= 32 && plain[c - 32] != 0 ? Int(plain[c - 32]) : c], g != 0 { glyphs[c] = CGGlyph(truncatingIfNeeded: g) }
        }
        // What nothing leads to a letter from, the font itself does.
        if letters == nil { for (u, g) in all.windows.sorted(by: { $0.key < $1.key }) { if backwards[g] == nil { backwards[g] = UInt32(u) } } }
        if wide.isEmpty { let w = f.widths(); for (c, g) in glyphs where Int(g) < w.count { wide[c] = w[Int(g)] } }
    }
    private var backwards: [Int: UInt32] = [:]

    func signs(_ b: [UInt8]) -> [Sign] {
        guard let map else { return b.map { sign(Int($0), 1) } }
        var out: [Sign] = [], at = 0
        while at < b.count { let (c, n) = map.next(b, at); out.append(sign(c, max(1, n))); at += max(1, n) }
        return out
    }
    private func sign(_ c: Int, _ n: Int) -> Sign {
        let key = c | n << 32
        if let k = known[key] { return k }
        var s = Sign(code: c, count: n, glyph: nil, text: letters?.text(c), wide: usual)
        if let map {
            let cid = map.cid(c, n)
            s.wide = map.isLetters ? c < 0x100 ? 500 : 1000 : wide[cid] ?? usual
            if map.isLetters { s.text = s.text ?? String(decoding: c > 0xFFFF ? [UInt16(c >> 16), UInt16(c & 0xFFFF)] : [UInt16(c)], as: UTF16.self) }
            if let toGlyph { s.glyph = 2 * cid + 1 < toGlyph.count ? CGGlyph(toGlyph[2 * cid]) << 8 | CGGlyph(toGlyph[2 * cid + 1]) : 0 } else { s.glyph = glyphs.isEmpty ? CGGlyph(truncatingIfNeeded: cid) : glyphs[cid] ?? 0 }
            if map.isDown { s.down = downs[cid] ?? (usualDown.1, s.wide / 2, usualDown.0) }
        } else {
            s.glyph = glyphs[c]
            s.wide = wide[c] ?? usual
            if s.text == nil { s.text = names[c].flatMap(Self.letter) ?? s.glyph.flatMap { backwards[Int($0)] }.flatMap(Unicode.Scalar.init).map { String($0) } }
        }
        known[key] = s
        return s
    }
    func drawing(_ c: Int) -> PDFStream? { names[c].flatMap { drawings?[$0] } }
}
extension String { func padded(_ n: Int) -> String { String(repeating: "0", count: max(0, n - utf8.count)) + self } }
