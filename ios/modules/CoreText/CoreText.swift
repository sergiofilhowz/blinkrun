import CoreGraphics

nonisolated(unsafe) public let kCTFontNameAttribute = "NSFontNameAttribute" as CFString, kCTFontFamilyNameAttribute = "NSFontFamilyAttribute" as CFString, kCTFontSizeAttribute = "NSFontSizeAttribute" as CFString
nonisolated(unsafe) public let kCTFontVariationAttribute = "NSCTFontVariationAttribute" as CFString, kCTFontCascadeListAttribute = "NSCTFontCascadeListAttribute" as CFString, kCTFontTraitsAttribute = "NSCTFontTraitsAttribute" as CFString
nonisolated(unsafe) public let kCTFontFeatureSettingsAttribute = "NSCTFontFeatureSettingsAttribute" as CFString, kCTFontOpenTypeFeatureTag = "CTFeatureOpenTypeTag" as CFString, kCTFontOpenTypeFeatureValue = "CTFeatureOpenTypeValue" as CFString
nonisolated(unsafe) public let kCTFontFeatureTypeIdentifierKey = "CTFeatureTypeIdentifier" as CFString, kCTFontFeatureSelectorIdentifierKey = "CTFeatureSelectorIdentifier" as CFString
nonisolated(unsafe) public let kCTFontMatrixAttribute = "NSCTFontMatrixAttribute" as CFString, kCTFontWeightTrait = "NSCTFontWeightTrait" as CFString, kCTFontSymbolicTrait = "NSCTFontSymbolicTrait" as CFString

@_foreign public enum CTFontOrientation: UInt32, Sendable { case `default`, horizontal, vertical }
@_foreign public enum CTFontManagerScope: UInt32, Sendable { case none, process, persistent, session }
@_foreign public enum CTFontManagerError: Int, Sendable { case fileNotFound = 101, insufficientPermissions, unrecognizedFormat, invalidFontData, alreadyRegistered, exceededResourceLimit, assetNotFound, notRegistered = 201, inUse, systemRequired }

public func CTFontManagerRegisterFontsForURL(_ url: CFURL, _ scope: CTFontManagerScope, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool {
    guard let why = FontShelf.add(url as URL) else { return true }
    error?.pointee = .passRetained(NSError(domain: "com.apple.CoreText.CTFontManagerErrorDomain", code: why.rawValue))
    return false
}
public func CTFontManagerUnregisterFontsForURL(_ url: CFURL, _ scope: CTFontManagerScope, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { FontShelf.remove(url as URL); return true }

private func named(_ d: CFDictionary) -> [NSString: Any] { var out: [NSString: Any] = [:]; for (k, v) in d { out[(k as? NSString) ?? (k as! String) as NSString] = v }; return out }
public func CTFontDescriptorCreateWithAttributes(_ a: CFDictionary) -> CTFontDescriptor { CTFontDescriptor(named(a)) }
public func CTFontDescriptorCreateWithNameAndSize(_ name: CFString, _ size: CGFloat) -> CTFontDescriptor { CTFontDescriptor([kCTFontNameAttribute: name, kCTFontSizeAttribute: size]) }
public func CTFontDescriptorCreateCopyWithAttributes(_ d: CTFontDescriptor, _ a: CFDictionary) -> CTFontDescriptor { d.adding(named(a)) }
public func CTFontDescriptorCopyAttribute(_ d: CTFontDescriptor, _ key: CFString) -> CFTypeRef? { d.attributes[key].map { $0 as AnyObject } }
public func CTFontDescriptorCopyAttributes(_ d: CTFontDescriptor) -> CFDictionary { d.attributes as CFDictionary }

public func CTFontCreateWithName(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { CTFont(CTFontDescriptor([kCTFontNameAttribute: name]), size: size, matrix: matrix?.pointee ?? .identity) }
public func CTFontCreateWithFontDescriptor(_ d: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { CTFont(d, size: size, matrix: matrix?.pointee ?? .identity) }
public func CTFontCreateCopyWithAttributes(_ f: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ d: CTFontDescriptor?) -> CTFont { CTFont(d.map { f.descriptor.adding($0.attributes) } ?? f.descriptor, size: size == 0 ? f.size : size, matrix: matrix?.pointee ?? f.matrix) }
public func CTFontCopyFontDescriptor(_ f: CTFont) -> CTFontDescriptor { f.descriptor }
public func CTFontCopyAttribute(_ f: CTFont, _ key: CFString) -> CFTypeRef? { CTFontDescriptorCopyAttribute(f.descriptor, key) }
public func CTFontCopyPostScriptName(_ f: CTFont) -> CFString { f.needed("the PostScript name").postScript as CFString }
public func CTFontCopyFamilyName(_ f: CTFont) -> CFString { f.needed("the family").family as CFString }
public func CTFontCopyFullName(_ f: CTFont) -> CFString { f.needed("the full name").full as CFString }
/// The axes that aren't where the file has them by itself, each by its number.
public func CTFontCopyVariation(_ f: CTFont) -> CFDictionary? {
    guard let file = f.file, let cut = f.cut else { return nil }
    let own = NSMutableDictionary()
    for (a, v) in zip(file.axes, cut.key) where v != a.usual { own[NSNumber(value: a.tag)] = NSNumber(value: v) }
    return own.count == 0 ? nil : own
}
public func CTFontGetSize(_ f: CTFont) -> CGFloat { f.size }
public func CTFontGetAscent(_ f: CTFont) -> CGFloat { f.ascentOfFile }
public func CTFontGetDescent(_ f: CTFont) -> CGFloat { f.descentOfFile }
public func CTFontGetLeading(_ f: CTFont) -> CGFloat { f.leadingOfFile }
public func CTFontGetXHeight(_ f: CTFont) -> CGFloat { f.xHeightOfFile }
public func CTFontGetCapHeight(_ f: CTFont) -> CGFloat { f.capHeightOfFile }
public func CTFontGetMatrix(_ f: CTFont) -> CGAffineTransform { f.matrix }

public func CTFontCreateForString(_ f: CTFont, _ s: CFString, _ r: CFRange) -> CTFont { let t = (s as NSString).substring(with: NSRange(location: r.location, length: r.length)); return t.unicodeScalars.lazy.map { f.having($0.value) }.first { $0 !== f } ?? f }
/// A letter that takes two units has its glyph at the first of them, and 0 at the second.
@discardableResult public func CTFontGetGlyphsForCharacters(_ f: CTFont, _ letters: UnsafePointer<UniChar>, _ out: UnsafeMutablePointer<CGGlyph>, _ count: Int) -> Bool {
    var all = true, i = 0
    while i < count {
        let two = letters[i] & 0xFC00 == 0xD800 && i + 1 < count && letters[i + 1] & 0xFC00 == 0xDC00
        let c = two ? 0x10000 + (UInt32(letters[i] & 0x3FF) << 10 | UInt32(letters[i + 1] & 0x3FF)) : UInt32(letters[i])
        out[i] = f.file == nil ? two ? Clusters.number(String(Character(Unicode.Scalar(c)!))) : letters[i] : f.glyph(c) ?? 0
        if out[i] == 0 { all = false }
        i += 1
        if two { out[i] = 0; i += 1 }
    }
    return all
}
@discardableResult public func CTFontGetBoundingRectsForGlyphs(_ f: CTFont, _ way: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ out: UnsafeMutablePointer<CGRect>?, _ count: Int) -> CGRect {
    let paths = f.outlines(Array(UnsafeBufferPointer(start: glyphs, count: count)))
    var whole = CGRect.null
    for (i, p) in paths.enumerated() { let r = f.isPicture(ofGlyph: glyphs[i]) ? f.pictureBox : p.isEmpty ? .zero : p.boundingBoxOfPath; out?[i] = r; if r != .zero { whole = whole.union(r) } }
    return whole.isNull ? .zero : whole
}
@discardableResult public func CTFontGetAdvancesForGlyphs(_ f: CTFont, _ way: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ out: UnsafeMutablePointer<CGSize>?, _ count: Int) -> Double {
    var sum: CGFloat = 0
    for i in 0..<count { let w = f.advance(ofGlyph: glyphs[i]); out?[i] = CGSize(width: w, height: 0); sum += w }
    return Double(sum)
}
public func CTFontCreatePathForGlyph(_ f: CTFont, _ glyph: CGGlyph, _ t: UnsafePointer<CGAffineTransform>?) -> CGPath? { let p = f.outlines([glyph])[0]; guard !p.isEmpty else { return nil }; guard let t else { return p }; return p.copy(using: t) }
public func CTFontDrawGlyphs(_ f: CTFont, _ glyphs: UnsafePointer<CGGlyph>, _ at: UnsafePointer<CGPoint>, _ count: Int, _ ctx: CGContext) { ctx.add(.glyphs(Array(UnsafeBufferPointer(start: glyphs, count: count)), Array(UnsafeBufferPointer(start: at, count: count)), font: f)) }
public typealias UniChar = UInt16

/// One line, whatever its text says of breaks. Its runs are letters written alike with one font.
public final class CTLine: @unchecked Sendable {
    public let text: NSAttributedString
    public private(set) var runs: [CTRun] = []
    /// How wide it is, and where it begins in the text that it was taken from.
    var width: CGFloat = 0, from = 0
    /// How much of that text it stands for, if it says less than all.
    var stands: Int?
    init(_ text: NSAttributedString) {
        self.text = text
        var units = Array(text.string.utf16)
        let ways = Ways(units)
        var at = 0, last: (CTRun, UInt32)?
        func turns(_ i: Int) -> Bool { ways != nil && i > 0 && ways!.levels[i] != ways!.levels[i - 1] }
        defer { if let ways { arrange(ways, units) } }
        while at < units.count {
            var r = NSRange()
            let a = text.attributes(at: at, effectiveRange: &r), end = max(at + 1, min(units.count, NSMaxRange(r)))
            let font = (a[.init(kCTFontAttributeName as String)] as? CTFont) ?? CTFont(CTFontDescriptor([kCTFontNameAttribute: "Helvetica"]), size: 12)
            let kern = (number(a[NSAttributedString.Key(rawValue: "CTTracking")]) ?? number(a[.init(kCTKernAttributeName as String)])).map { CGFloat($0) } ?? 0
            units = font.composed(units, at..<end)
            let joined = font.joined(units[at..<end], spaced: kern != 0, ways), arabic = ways == nil ? [:] : font.arabic(units, at..<end)
            var next = 0
            while at < end {
                if next < joined.count, joined[next].range.lowerBound == at {
                    let j = joined[next]
                    if runs.last?.font !== font || runs.last!.start < r.location || turns(at) { runs.append(CTRun(font, font, a, at)) }
                    let run = runs[runs.count - 1]
                    for (k, g) in j.glyphs.enumerated() {
                        let here = j.advances[g.unit - at], lasts = k + 1 == j.glyphs.count || j.glyphs[k + 1].unit != g.unit, from = width + j.advances[0..<g.unit - at].reduce(0) { $0 + ($1 == 0 ? 0 : $1 + kern) }
                        run.glyphs.append(g.glyph); run.texts.append(""); run.indices.append(g.unit)
                        run.places.append(from + g.x); run.ups.append(g.y)
                        run.advances.append(lasts && here != 0 ? here + kern : 0)
                    }
                    width += j.advances.reduce(0) { $0 + ($1 == 0 ? 0 : $1 + kern) }
                    (at, next, last) = (j.range.upperBound, next + 1, nil)
                    continue
                }
                if font.file == nil, units[at] == CTFont.taken { at += 1; continue }
                let two = units[at] & 0xFC00 == 0xD800 && at + 1 < units.count && units[at + 1] & 0xFC00 == 0xDC00
                var n = two ? 2 : 1
                let c = two ? 0x10000 + (UInt32(units[at] & 0x3FF) << 10 | UInt32(units[at + 1] & 0x3FF)) : UInt32(units[at]), has = font.having(c)
                if runs.last?.font !== has || runs.last?.source !== font || runs.last!.start < r.location || turns(at) { var b = a; b[.init(kCTFontAttributeName as String)] = has; runs.append(CTRun(has, font, b, at)); last = nil }
                let run = runs[runs.count - 1]
                // An emoji is one glyph with all that belongs to it.
                let isPicture = has.file == nil && (has.isPicture(c) || at + n < end && units[at + n] == 0xFE0F)
                if isPicture { n = String(decoding: units[at..<min(end, at + 40)], as: UTF16.self).first!.utf16.count }
                let text = ways?.turned[at].map { String(decoding: [$0], as: UTF16.self) } ?? String(decoding: units[at..<at + n], as: UTF16.self)
                if let (_, before) = last, arabic[at] == nil { let k = has.kern(before, c); run.advances[run.advances.count - 1] += k; width += k }
                run.glyphs.append(has.file == nil ? n > 1 || isPicture ? Clusters.number(text) : units[at] : has.glyph(c) ?? 0)
                run.texts.append(text)
                run.indices.append(at)
                run.places.append(width)
                run.ups.append(0)
                let w = isPicture ? has.picture.advance : arabic[at] ?? has.advance(c)
                run.advances.append(w == 0 ? 0 : w + kern)
                width += run.advances.last!
                last = (run, c)
                at += n
            }
        }
    }
}
extension CTLine {
    /// Puts the runs where they are seen, from the left; the glyphs of one that is read from the right come in that order too.
    private func arrange(_ ways: Ways, _ units: [UInt16]) {
        var pen: CGFloat = 0, starts: [ObjectIdentifier: CGFloat] = [:]
        for run in runs {
            starts[ObjectIdentifier(run)] = pen
            defer { pen += run.advances.reduce(0, +) }
            guard ways.isLeftward(run.start) else { continue }
            run.isLeftward = true
            // The letters of a word of Arabic are joined: the last of them has them all.
            var k = 0
            while run.font.file == nil, k < run.glyphs.count {
                let i = run.indices[k], end = run.font.word(units[...], i)
                guard end > i else { k += 1; continue }
                var m = k
                while m + 1 < run.glyphs.count, run.indices[m + 1] < end { m += 1 }
                for q in k..<m { run.texts[q] = "" }
                run.texts[m] = String(decoding: units[i..<end], as: UTF16.self)
                run.words[m] = run.advances[k...m].reduce(0, +)
                k = m + 1
            }
            // How far from the pen each is, and from the last letter to the first.
            var wide: [Int: CGFloat] = [:], at: [Int: CGFloat] = [:], p = pen
            for (k, i) in run.indices.enumerated() { wide[i, default: 0] += run.advances[k] }
            for i in wide.keys.sorted() { at[i] = p; p += wide[i]! }
            let all = run.glyphs.indices.sorted { run.indices[$0] != run.indices[$1] ? run.indices[$0] > run.indices[$1] : $0 < $1 }, off = all.map { run.places[$0] - at[run.indices[$0]]! }
            p = pen
            for i in wide.keys.sorted(by: >) { at[i] = p; p += wide[i]! }
            (run.glyphs, run.texts, run.ups, run.advances) = (all.map { run.glyphs[$0] }, all.map { run.texts[$0] }, all.map { run.ups[$0] }, all.map { run.advances[$0] })
            run.words = Dictionary(uniqueKeysWithValues: all.enumerated().compactMap { k, was in run.words[was].map { (k, $0) } })
            run.indices = all.map { run.indices[$0] }
            run.places = run.indices.enumerated().map { at[$1]! + off[$0] }
        }
        var x: CGFloat = 0, out: [CTRun] = []
        for r in ways.seen(0..<units.count) {
            let own = runs.filter { r.contains($0.start) }
            for run in ways.isLeftward(r.lowerBound) ? own.reversed() : own {
                let by = x - starts[ObjectIdentifier(run)]!
                run.places = run.places.map { $0 + by }
                x += run.advances.reduce(0, +)
                out.append(run)
            }
        }
        runs = out
    }
}
public final class CTRun: @unchecked Sendable {
    let font: CTFont, source: CTFont, looks: [NSAttributedString.Key: Any], start: Int
    /// Whether it is read from the right, and words in it that are written as one: the glyph farthest to the left has all the letters.
    var isLeftward = false, words: [Int: CGFloat] = [:]
    var glyphs: [CGGlyph] = [], texts: [String] = [], indices: [Int] = [], places: [CGFloat] = [], ups: [CGFloat] = [], advances: [CGFloat] = []
    init(_ font: CTFont, _ source: CTFont, _ looks: [NSAttributedString.Key: Any], _ start: Int) { (self.font, self.source, self.looks, self.start) = (font, source, looks, start) }
    fileprivate func part(_ r: CFRange) -> Range<Int> { r.location..<(r.length == 0 ? glyphs.count : r.location + r.length) }
    func draw(_ ctx: CGContext, _ r: Range<Int>) {
        ctx.saveGState()
        // Without a colour they are black, whatever the context has, unless they say that they want its own.
        if let c = looks[.init(kCTForegroundColorAttributeName as String)] { ctx.setFillColor(c as! CGColor) }
        else if (looks[.init(kCTForegroundColorFromContextAttributeName as String)] as? NSNumber)?.boolValue != true { ctx.setFillColor(.black) }
        let at = ctx.textPosition
        if font.file != nil { ctx.add(.glyphs(r.map { glyphs[$0] }, r.map { CGPoint(x: places[$0], y: ups[$0]) }, font: font)) }
        else { ctx.concatenate(ctx.textMatrix); ctx.add(.letters(font, font.size, r.map { ListLetter(texts[$0], x: places[$0], y: 0, advance: words[$0] ?? font.advance(ofLetter: texts[$0])) }, line: nil, up: true)) }
        ctx.restoreGState()
        ctx.textPosition = at
    }
}
public func CTLineCreateWithAttributedString(_ s: NSAttributedString) -> CTLine { CTLine(s) }
public func CTLineGetGlyphRuns(_ l: CTLine) -> CFArray { l.runs as NSArray as CFArray }
public func CTLineDraw(_ l: CTLine, _ ctx: CGContext) { for r in l.runs { r.draw(ctx, 0..<r.glyphs.count) } }
public func CTLineGetTypographicBounds(_ l: CTLine, _ a: UnsafeMutablePointer<CGFloat>?, _ d: UnsafeMutablePointer<CGFloat>?, _ g: UnsafeMutablePointer<CGFloat>?) -> Double {
    a?.pointee = l.runs.map(\.font.ascentOfFile).max() ?? 0
    d?.pointee = l.runs.map(\.font.descentOfFile).max() ?? 0
    g?.pointee = l.runs.map(\.font.leadingOfFile).max() ?? 0
    return Double(l.width)
}
public func CTRunGetGlyphCount(_ r: CTRun) -> Int { r.glyphs.count }
public func CTRunGetGlyphs(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGGlyph>) { for (i, k) in r.part(range).enumerated() { out[i] = r.glyphs[k] } }

/// Where a line under the words goes, and how thick it is. Those of the system's font were measured.
public func CTFontGetUnderlineThickness(_ f: CTFont) -> CGFloat { f.underline.thickness }
public func CTFontGetUnderlinePosition(_ f: CTFont) -> CGFloat { f.underline.position }
@_foreign public struct CTRunStatus: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let rightToLeft = Self(rawValue: 1), nonMonotonic = Self(rawValue: 2), hasNonIdentityMatrix = Self(rawValue: 4) }
public func CTRunGetStatus(_ r: CTRun) -> CTRunStatus { r.isLeftward ? .rightToLeft : [] }
public func CTRunGetAttributes(_ r: CTRun) -> CFDictionary { Dictionary(uniqueKeysWithValues: r.looks.map { ($0.key.rawValue as NSString, $0.value) }) as NSDictionary as CFDictionary }
public func CTRunGetStringIndices(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CFIndex>) { for (i, k) in r.part(range).enumerated() { out[i] = r.indices[k] } }
public func CTRunGetPositions(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGPoint>) { for (i, k) in r.part(range).enumerated() { out[i] = CGPoint(x: r.places[k], y: r.ups[k]) } }
public func CTRunGetAdvances(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGSize>) { for (i, k) in r.part(range).enumerated() { out[i] = CGSize(width: r.advances[k], height: 0) } }
public func CTRunDraw(_ r: CTRun, _ ctx: CGContext, _ range: CFRange) { r.draw(ctx, r.part(range)) }
public final class CTTypesetter: @unchecked Sendable { let text: NSAttributedString; lazy var units = Array(text.string.utf16); init(_ t: NSAttributedString) { text = t } }
public func CTTypesetterCreateWithAttributedString(_ s: NSAttributedString) -> CTTypesetter { CTTypesetter(s) }
public func CTTypesetterCreateLine(_ t: CTTypesetter, _ r: CFRange) -> CTLine { t.line(r.location, r.length == 0 ? t.text.length - r.location : r.length) }
extension CTTypesetter {
    func line(_ start: Int, _ length: Int) -> CTLine { let l = CTLine(text.attributedSubstring(from: NSRange(location: start, length: length))); l.from = start; return l }
    /// How many letters from `start` a line has that is so wide: to the last place where it may end, or else as many as fit, and one at least.
    func letters(_ start: Int, _ width: Double, byLetter: Bool) -> Int {
        let u = units
        guard start < u.count else { return 0 }
        // Not much more of the text is laid out than could be needed.
        var most = start
        while true {
            most = min(u.count, start + max(256, (most - start) * 2))
            var wide = [CGFloat](repeating: 0, count: most - start)
            for r in CTLine(text.attributedSubstring(from: NSRange(location: start, length: most - start))).runs { for (i, k) in r.indices.enumerated() where k < wide.count { wide[k] += r.advances[i] } }
            var pen: CGFloat = 0, i = start, spot = start
            while i < most {
                let c = u[i]
                if LineEnds.ends(c) { return i + (c == 13 && i + 1 < u.count && u[i + 1] == 10 ? 2 : 1) - start }
                pen += wide[i - start]
                if c != 0x20, pen > CGFloat(width) + 0.001 { break }
                i += 1
                if i < u.count, !byLetter, Breaks.may(u, i) { spot = i }
            }
            if i == most, most < u.count { continue }
            if i == u.count || byLetter || spot == start { spot = i }
            while spot > start, spot < most, wide[spot - start] == 0, u[spot] != 0x20 { spot -= 1 }
            return max(1, spot - start)
        }
    }
}
public func CTTypesetterSuggestLineBreak(_ t: CTTypesetter, _ start: CFIndex, _ width: Double) -> CFIndex { t.letters(start, width, byLetter: false) }
public func CTTypesetterSuggestLineBreakWithOffset(_ t: CTTypesetter, _ start: CFIndex, _ width: Double, _ offset: Double) -> CFIndex { t.letters(start, width - offset, byLetter: false) }
public func CTTypesetterSuggestClusterBreak(_ t: CTTypesetter, _ start: CFIndex, _ width: Double) -> CFIndex { t.letters(start, width, byLetter: true) }
public func CTTypesetterSuggestClusterBreakWithOffset(_ t: CTTypesetter, _ start: CFIndex, _ width: Double, _ offset: Double) -> CFIndex { t.letters(start, width - offset, byLetter: true) }
@_foreign public enum CTWritingDirection: Int8, Sendable { case natural = -1, leftToRight, rightToLeft }
@_foreign public enum CTParagraphStyleSpecifier: UInt32, Sendable { case alignment, firstLineHeadIndent, headIndent, tailIndent, tabStops, defaultTabInterval, lineBreakMode, lineHeightMultiple, maximumLineHeight, minimumLineHeight, lineSpacing, paragraphSpacing, paragraphSpacingBefore, baseWritingDirection }
@_foreign public struct CTParagraphStyleSetting { public var spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer; public init(spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer) { (self.spec, self.valueSize, self.value) = (spec, valueSize, value) } }
public final class CTParagraphStyle: @unchecked Sendable { public let settings: [CTParagraphStyleSpecifier: Data]; init(_ s: [CTParagraphStyleSpecifier: Data]) { settings = s } }
public func CTParagraphStyleCreate(_ s: UnsafePointer<CTParagraphStyleSetting>?, _ n: Int) -> CTParagraphStyle { CTParagraphStyle(Dictionary(UnsafeBufferPointer(start: s, count: n).map { ($0.spec, Data(bytes: $0.value, count: $0.valueSize)) }) { $1 }) }
nonisolated(unsafe) public let kCTFontAttributeName = "NSFont" as CFString, kCTParagraphStyleAttributeName = "NSParagraphStyle" as CFString, kCTLigatureAttributeName = "NSLigature" as CFString, kCTForegroundColorAttributeName = "CTForegroundColor" as CFString, kCTForegroundColorFromContextAttributeName = "CTForegroundColorFromContext" as CFString, kCTWritingDirectionAttributeName = "NSWritingDirection" as CFString, kCTKernAttributeName = "NSKern" as CFString
