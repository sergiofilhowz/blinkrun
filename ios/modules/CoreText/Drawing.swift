import CoreGraphics

// Letters on their way to the painter. Those of a file go as the numbers of its glyphs, the system's as text: Kova has the letters
// that stand in for them.

extension CTFont: SizedFont {
    /// How fonts that differ in no more than their size are the same for the painter.
    public var listName: String {
        if let file { return "\(file.postScript) \(ObjectIdentifier(file).hashValue) \(cut?.key ?? []) \(slant)" }
        if let face { return "\(face.postScript) \(slant)" }
        // Small letters with serifs are higher in small sizes.
        return "\(system) \(cssWeight.rounded()) \(slant)" + (width == 0 ? "" : " \(width)") + (isPlaced && evenDigits ? " even" : "") + (system == .serif ? " \((smallOnes * 1000).rounded())" : "")
    }
    public var listTitle: String { file?.postScript ?? "SFUI-Regular" }
    public func listPicture(_ text: String) -> CGRect? {
        guard file == nil, let c = text.unicodeScalars.first?.value, c > 0x20, isPicture(c, then: text.unicodeScalars.dropFirst().first?.value ?? 0) else { return nil }
        return pictureBox
    }
    public var listKind: UInt32 { file != nil ? 0 : face != nil ? System.serif.rawValue : system.rawValue }
    public var listWeight: CGFloat { file == nil ? cssWeight.rounded() : 400 }
    /// Those of the system's font lean in the painter, where an iPhone's do.
    public var listSlant: CGFloat { matrix.c + (leans && !leansByItself && !isPlaced ? Self.lean : 0) }
    private var isPlaced: Bool { file == nil && face == nil && system != .serif }
    public var listAxes: [(tag: UInt32, value: CGFloat)] {
        if let file { return zip(file.axes, cut?.key ?? []).map { ($0.tag, CGFloat($1)) } }
        if isPlaced { return (leans ? [(0x6974_616C, 1)] : []) + (width != 0 ? [(0x7764_7468, width)] : []) + (evenDigits ? [(0x746E_756D, 1)] : []) }
        // How high its capitals are, "capH", that its letters lean by themselves, "ital", that they have serifs, "serf", and how many times
        // as high an x is as in ours, "smal", and a d where it is another, "tall". How much of a width is only space, "trak".
        return listKind == System.serif.rawValue ? [(0x6361_7048, capHeightOfFile / max(size, 0.001)), (0x6974_616C, leansByItself ? 1 : 0), (0x7365_7266, face?.hasSerifs != false ? 1 : 0), (0x736D_616C, smallOnes)] + (face?.family == "Georgia" ? [(0x7461_6C6C, 1.059)] : face?.postScript == "TimesNewRomanPS-BoldMT" ? [(0x7461_6C6C, 0.944)] : []) + (face == nil ? [(0x7472_616B, Letters.tracked(size, Letters.serifSizes))] : []) : []
    }
    /// The file, or the name of a family that the painter finds something like.
    public var listFile: [UInt8] { file?.bytes ?? (listKind == System.serif.rawValue ? Array((face?.family ?? "New York").utf8) : []) }
    public var listSize: CGFloat { size }
    public func listAdvance(_ glyph: CGGlyph) -> CGFloat { advance(ofGlyph: glyph) }

    /// How far its letters lean to the right on their way up.
    public var slant: CGFloat { matrix.c + (leans ? Self.lean : 0) }
    private static let lean: CGFloat = 0.176
    /// How many times as high an x is as in our letters with serifs, which are those of the system's font at 17 points. That one calls its own lower than it draws
    /// them in large sizes.
    private var smallOnes: CGFloat {
        guard let face else { return system == .serif ? Self.between(size, [(11, 1.002), (17, 1), (28, 0.994), (48, 0.985)]) : 1 }
        guard face.capitals > 0 else { return 1 }
        // For Times there are others, whose small letters are all as high.
        return face.family == "Times New Roman" ? face.small / face.capitals / 0.701 : face.small / face.capitals / (0.692 + (face.weight >= 0.4 ? 0.014 : 0) + (face.isItalic ? 0.0145 : 0))
    }
    /// Whether its slanted letters are of another shape than the upright ones.
    private var leansByItself: Bool { face?.isItalic ?? (leans && system == .serif) }
    /// The same letters without what its matrix does to them.
    public var upright: CTFont { CTFont(descriptor.matrix == nil ? descriptor : descriptor.adding([kCTFontMatrixAttribute: NSNull()]), size: size) }
    /// What draws its letters where its matrix makes them wider or higher, before that is done to them. Nil where it does no more than make them lean.
    public var loose: CTFont? { matrix.a == 1 && matrix.d == 1 || matrix.a == 0 ? nil : CTFont(upright.descriptor, size: size, matrix: CGAffineTransform(a: 1, b: 0, c: matrix.c / matrix.a, d: 1, tx: 0, ty: 0)) }
    /// How wide a glyph is. Those of the system's font have the number of their letter.
    public func advance(ofGlyph g: CGGlyph) -> CGFloat { if let file { return cut.map { CGFloat($0.width(g)) * size * matrix.a / CGFloat(file.unitsPerEm) } ?? 0 }; return Clusters.text(g) == nil ? advance(UInt32(g)) : picture.advance }
    func isPicture(ofGlyph g: CGGlyph) -> Bool { file == nil && (Clusters.text(g) != nil || isPicture(UInt32(g))) }
    /// The font that has a letter: this one, the ones it names for what it lacks, or the system's.
    public func having(_ c: UInt32) -> CTFont {
        guard !isSystem, !has(c), !Self.isUnseen(c) else { return self }
        if let one = rest.first(where: { !$0.isSystem && $0.has(c) }) ?? instead(c) { return one }
        if fallback == nil { fallback = makeFallback() }
        return fallback!
    }
    private static let other = NSLock()
    /// The font by name that writes a letter which this one by name lacks.
    func instead(_ c: UInt32) -> CTFont? {
        guard let face, c >= 0x20, c < 0x2E80, let other = Faces.instead(of: face, c) else { return nil }
        return Self.other.withLock {
            if let one = others[other.postScript] { return one }
            let one = CTFont(CTFontDescriptor([kCTFontNameAttribute: other.postScript]), size: size, matrix: matrix)
            others[other.postScript] = one
            return one
        }
    }
    func has(_ c: UInt32) -> Bool { file.map { $0.glyphs[c] != nil } ?? face.map { f in c < 0x20 || f.advance(c) != nil || Self.plain(c).map { f.advance($0) != nil } == true } ?? true }
    private func makeFallback() -> CTFont {
        let f = CTFont(.system(weight, mono: isWide), size: size)
        (f.isForeign, f.hasSerifs) = (true, face?.hasSerifs == true)
        return f
    }
    /// Whether every letter of it is as wide as the others, which its stand-in should then be too.
    private var isWide: Bool { if let face { return face.isWide }; guard let i = file?.glyphs[0x69], let m = file?.glyphs[0x4D], let cut else { return false }; return cut.width(i) == cut.width(m) }

    /// The shapes of glyphs, y up, at the font's size. Those of the system's font are our letters', as wide as its own; an emoji has none.
    @_spi(Modules) public func outlines(_ all: [CGGlyph]) -> [CGPath] {
        if let loose { return loose.outlines(all).map { p in let out = CGMutablePath(); out.addPath(p, transform: CGAffineTransform(scaleX: matrix.a, y: matrix.d)); return out } }
        return file != nil ? DisplayList.outlines(self, size: size, all) : DisplayList.outlines(self, size: size, all.map { Clusters.text($0) == nil ? $0 : 0x20 }, wide: all.map { advance(ofGlyph: $0) })
    }
    /// How wide a letter with all that belongs to it is.
    func advance(ofLetter text: String) -> CGFloat {
        if text.utf16.count == 1 { return advance(text.unicodeScalars.first!.value) }
        if let c = text.unicodeScalars.first, Self.mayBePicture(c.value), text.unicodeScalars.contains(where: { $0.value == 0xFE0F }) { return picture.advance }
        if let c = text.unicodeScalars.first?.value, text.unicodeScalars.dropFirst().first?.value == 0xFE0E { return advance(c, then: 0xFE0E) }
        return text.precomposedStringWithCanonicalMapping.unicodeScalars.reduce(0) { max($0, advance($1.value)) }
    }
    /// The line under words: how far its middle is below the one they stand on, as a number below zero, and how thick it is.
    var underline: (position: CGFloat, thickness: CGFloat) {
        if let face { return (face.under.position * size, face.under.thickness * size) }
        guard let file, let post = file.tables["post"] else { return ownUnderline }
        func i16(_ at: Int) -> CGFloat { at + 1 < file.bytes.count ? CGFloat(Int16(bitPattern: UInt16(file.bytes[at]) << 8 | UInt16(file.bytes[at + 1]))) : 0 }
        return (i16(post + 8) * size / CGFloat(file.unitsPerEm), i16(post + 10) * size / CGFloat(file.unitsPerEm))
    }

    /// That of the system's fonts, as an iPhone tells it: with serifs it is thinner for its size the larger the letters are, and where all letters are as wide it is the same for every weight.
    private var ownUnderline: (position: CGFloat, thickness: CGFloat) {
        switch system {
        case .mono: return (-size * 0.09766, size * 0.04883)
        case .serif:
            let bold = Self.between(weight, [(0, 0), (0.23, 0.18), (0.3, 0.315), (0.4, 0.512), (0.56, 0.767), (0.62, 1)])
            let thin = Self.between(size, [(11, 0.04639), (20, 0.0434), (28, 0.0409), (48, 0.03508), (80, 0.02705), (200, 0.01084)]), fat = Self.between(size, [(11, 0.0703), (20, 0.0659), (28, 0.06229), (48, 0.05379), (80, 0.04203), (200, 0.01836)])
            let up = Self.between(size, [(11, 0.1162), (20, 0.11555), (28, 0.11504), (48, 0.11377), (80, 0.11201), (200, 0.1085)]), low = Self.between(size, [(11, 0.1058), (20, 0.1075), (28, 0.10893), (48, 0.11229), (80, 0.11694), (200, 0.12628)])
            return (-size * (up + (low - up) * bold), size * (thin + (fat - thin) * bold))
        default:
            return (-size * Self.between(weight, [(-0.8, 0.16944), (-0.6, 0.16553), (-0.4, 0.15752), (0, 0.15137), (0.23, 0.146), (0.3, 0.14209), (0.4, 0.13672), (0.56, 0.12891), (0.62, 0.12207)]),
                size * Self.between(weight, [(-0.8, 0.02156), (-0.6, 0.02957), (-0.4, 0.04599), (0, 0.05859), (0.23, 0.07113), (0.3, 0.08024), (0.4, 0.09277), (0.56, 0.111), (0.62, 0.12695)]))
        }
    }

    /// The line through words: how far its middle is above the one they stand on.
    public var strike: CGFloat { xHeightOfFile / 2 }

    /// Where there is ink of glyphs and letters that are written, y down. An accent is no wider than its letter.
    private func inks(_ glyphs: [(CGGlyph, CGPoint)], _ letters: [ListLetter]) -> [CGRect] {
        var names = glyphs.map(\.0), at = glyphs.map(\.1), out: [CGRect] = []
        for one in letters {
            if let b = listPicture(one.text) { out.append(CGRect(x: one.x + b.minX, y: one.y - b.maxY, width: b.width, height: b.height)); continue }
            for c in one.text.unicodeScalars where !Self.isUnseen(c.value) { if let g = file == nil ? c.utf16.count == 1 ? c.utf16.first : nil : glyph(c.value) { names.append(g); at.append(CGPoint(x: one.x, y: one.y)) } }
        }
        for (i, p) in (names.isEmpty ? [] : outlines(names)).enumerated() where !p.isEmpty { let b = p.boundingBoxOfPath; out.append(CGRect(x: at[i].x + b.minX, y: at[i].y - b.maxY, width: b.width, height: b.height)) }
        return out
    }
    /// Writes letters into a list. `pens`: where each UTF-16 unit starts, from `x` on; `y` is the line that they stand on, and goes down.
    public func write(_ given: ArraySlice<UInt16>, pens: (Int) -> CGFloat, x: CGFloat, y: CGFloat, ink: Ink, line: CGFloat? = nil, opacity: CGFloat = 1, spaced: Bool = false, into list: DisplayList) {
        if let loose {
            let was = list.inked, by = CGAffineTransform(a: matrix.a, b: 0, c: 0, d: matrix.d, tx: x, ty: y)
            if was != nil { list.inked = .null } else { list.save(); list.transform(by) }
            loose.write(given, pens: { pens($0) / matrix.a }, x: 0, y: 0, ink: ink, line: line, opacity: opacity, spaced: spaced, into: list)
            if let was { list.inked = was.union(list.inked!.applying(by)) } else { list.restore() }
            return
        }
        let units = raised(given) ?? given, joined = line == nil ? joined(units, spaced: spaced) : []
        var next = 0, done = 0, i = units.startIndex, glyphs: [(CGGlyph, CGPoint)] = [], letters: [ListLetter] = [], font = self
        func flush() {
            if let all = list.inked { list.inked = font.inks(glyphs, letters).reduce(all) { $0.union($1) }; (glyphs, letters) = ([], []); return }
            if !glyphs.isEmpty { list.glyphs(font, size: font.size, glyphs, ink, opacity: opacity) }
            if !letters.isEmpty { list.letters(font, size: font.size, letters, ink, line: line, opacity: opacity) }
            (glyphs, letters) = ([], [])
        }
        for one in String(decoding: units, as: UTF16.self) {
            let text = String(one), count = text.utf16.count
            defer { i += count }
            if next < joined.count, i >= joined[next].range.lowerBound {
                if i == joined[next].range.lowerBound {
                    if font !== self { flush(); font = self }
                    for g in joined[next].glyphs { glyphs.append((g.glyph, CGPoint(x: x + pens(g.unit) + g.x, y: y - g.y))) }
                }
                if i + count >= joined[next].range.upperBound { next += 1 }
                continue
            }
            guard let first = text.unicodeScalars.first?.value, first > 0x20, first != 0xA0, first != 0xAD, first != 0xFFFC, first != 0x2028, first != 0x2029 else { continue }
            guard i >= done, !Self.isUnseen(first) else { continue }
            let has = having(first)
            if has !== font { flush(); font = has }
            let end = has.file == nil ? has.word(units, i) : i
            if end > i {
                // The letters of a word of Arabic are joined: it is one for the painter.
                let all = Array(units[i..<end])
                letters.append(ListLetter(String(decoding: all, as: UTF16.self), x: x + (i..<end).reduce(CGFloat.infinity) { min($0, pens($1)) }, y: y, advance: has.arabic(all, 0..<all.count).values.reduce(0, +)))
                done = end
            } else if has.file == nil, case let to = has.syllable(units, i), to > i + 1 {
                let all = units[i..<to]
                letters.append(ListLetter(String(decoding: all, as: UTF16.self), x: x + pens(i), y: y, advance: has.advance(ofSyllable: all)))
                done = to
            } else if has.file != nil, line == nil {
                var at = i
                for c in text.unicodeScalars { if !Self.isUnseen(c.value), let g = has.glyph(c.value) { glyphs.append((g, CGPoint(x: x + pens(at), y: y))) }; at += c.utf16.count }
            } else { letters.append(ListLetter(text, x: x + pens(i), y: y, advance: has.advance(ofLetter: text))) }
        }
        flush()
    }
}
