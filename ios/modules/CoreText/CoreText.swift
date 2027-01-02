import CoreGraphics

nonisolated(unsafe) public let kCTFontNameAttribute = "NSFontNameAttribute" as CFString, kCTFontFamilyNameAttribute = "NSFontFamilyAttribute" as CFString, kCTFontSizeAttribute = "NSFontSizeAttribute" as CFString
nonisolated(unsafe) public let kCTFontVariationAttribute = "NSCTFontVariationAttribute" as CFString, kCTFontCascadeListAttribute = "NSCTFontCascadeListAttribute" as CFString, kCTFontTraitsAttribute = "NSCTFontTraitsAttribute" as CFString
nonisolated(unsafe) public let kCTFontFeatureSettingsAttribute = "NSCTFontFeatureSettingsAttribute" as CFString, kCTFontOpenTypeFeatureTag = "CTFeatureOpenTypeTag" as CFString, kCTFontOpenTypeFeatureValue = "CTFeatureOpenTypeValue" as CFString
nonisolated(unsafe) public let kCTFontFeatureTypeIdentifierKey = "CTFeatureTypeIdentifier" as CFString, kCTFontFeatureSelectorIdentifierKey = "CTFeatureSelectorIdentifier" as CFString
nonisolated(unsafe) public let kCTFontMatrixAttribute = "NSCTFontMatrixAttribute" as CFString, kCTFontWeightTrait = "NSCTFontWeightTrait" as CFString, kCTFontSymbolicTrait = "NSCTFontSymbolicTrait" as CFString

@_foreign public enum CTFontOrientation: UInt32, Sendable { case `default`, horizontal, vertical }
@_foreign public enum CTFontManagerScope: UInt32, Sendable { case none, process, persistent, session; public static var user: Self { .persistent } }
@_foreign public enum CTFontManagerError: Int, Sendable { case fileNotFound = 101, insufficientPermissions, unrecognizedFormat, invalidFontData, alreadyRegistered, exceededResourceLimit, assetNotFound, notRegistered = 201, inUse, systemRequired, registrationFailed = 301, missingEntitlement, insufficientInfo, cancelledByUser, duplicatedName, invalidFilePath, unsupportedScope }

public func CTFontManagerRegisterFontsForURL(_ url: CFURL, _ scope: CTFontManagerScope, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool {
    guard let why = FontShelf.add(url as URL) else { return true }
    error?.pointee = .passRetained(why.told())
    return false
}
public func CTFontManagerUnregisterFontsForURL(_ url: CFURL, _ scope: CTFontManagerScope, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool {
    if FontShelf.remove(url as URL) { return true }
    error?.pointee = .passRetained(CTFontManagerError.notRegistered.told())
    return false
}

private func named(_ d: CFDictionary) -> [NSString: Any] { var out: [NSString: Any] = [:]; for (k, v) in d { out[(k as? NSString) ?? (k as! String) as NSString] = v }; return out }
public func CTFontDescriptorCreateWithAttributes(_ a: CFDictionary) -> CTFontDescriptor { CTFontDescriptor(named(a)) }
public func CTFontDescriptorCreateWithNameAndSize(_ name: CFString, _ size: CGFloat) -> CTFontDescriptor { CTFontDescriptor([kCTFontNameAttribute: name, kCTFontSizeAttribute: size]) }
public func CTFontDescriptorCreateCopyWithAttributes(_ d: CTFontDescriptor, _ a: CFDictionary) -> CTFontDescriptor { d.adding(named(a)) }
public func CTFontDescriptorCopyAttribute(_ d: CTFontDescriptor, _ key: CFString) -> CFTypeRef? { d.attributes[key].map { $0 as AnyObject } }
public func CTFontDescriptorCopyAttributes(_ d: CTFontDescriptor) -> CFDictionary { d.attributes as CFDictionary }

public func CTFontCreateWithName(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { CTFont(CTFontDescriptor([kCTFontNameAttribute: name]), size: size, matrix: matrix?.pointee ?? .identity) }
@_foreign public enum CTFontUIFontType: UInt32, Sendable {
    case none = 0xFFFF_FFFF, user = 0, userFixedPitch, system, emphasizedSystem, smallSystem, smallEmphasizedSystem, miniSystem, miniEmphasizedSystem, views, application, label, menuTitle, menuItem, menuItemMark, menuItemCmdKey, windowTitle, pushButton, utilityWindowTitle, alertHeader, systemDetail, emphasizedSystemDetail, toolbar, smallToolbar, message, palette, toolTip, controlContent
}
public func CTFontCreateUIFontForLanguage(_ type: CTFontUIFontType, _ size: CGFloat, _ language: CFString?) -> CTFont? {
    guard size > 0, type != .user, type != .userFixedPitch, type != .none else { unready("the font \(type) of \(size) points") }
    return CTFontCreateWithName([.emphasizedSystem, .smallEmphasizedSystem, .miniEmphasizedSystem, .emphasizedSystemDetail].contains(type) ? ".SFUI-Semibold" as CFString : ".SFUI-Regular" as CFString, size, nil)
}
public func CTFontCreateWithFontDescriptor(_ d: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { CTFont(d, size: size, matrix: matrix?.pointee ?? .identity) }
public func CTFontCreateCopyWithAttributes(_ f: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ d: CTFontDescriptor?) -> CTFont { CTFont(d.map { f.descriptor.adding($0.attributes) } ?? f.descriptor, size: size == 0 ? f.size : size, matrix: matrix?.pointee ?? f.matrix) }
public func CTFontCopyFontDescriptor(_ f: CTFont) -> CTFontDescriptor { f.descriptor.adding([kCTFontSizeAttribute: f.size]) }
public func CTFontCopyAttribute(_ f: CTFont, _ key: CFString) -> CFTypeRef? { CTFontDescriptorCopyAttribute(CTFontCopyFontDescriptor(f), key) }
public func CTFontCopyPostScriptName(_ f: CTFont) -> CFString { f.names.postScript as CFString }
public func CTFontCopyFamilyName(_ f: CTFont) -> CFString { f.names.family as CFString }
public func CTFontCopyFullName(_ f: CTFont) -> CFString { f.names.full as CFString }
/// The axes that aren't where the file has them by itself, each by its number.
public func CTFontCopyVariation(_ f: CTFont) -> CFDictionary? {
    guard let file = f.file, let cut = f.cut else { return nil }
    let own = NSMutableDictionary()
    for (a, v) in zip(file.axes, cut.key) where v != a.usual { own[NSNumber(value: a.tag)] = NSNumber(value: v) }
    return own.count == 0 ? nil : own
}
public func CTFontGetSize(_ f: CTFont) -> CGFloat { f.size }
public func CTFontGetAscent(_ f: CTFont) -> CGFloat { f.ascentOfCore }
public func CTFontGetDescent(_ f: CTFont) -> CGFloat { f.descentOfFile }
public func CTFontGetLeading(_ f: CTFont) -> CGFloat { f.leadingOfFile }
public func CTFontGetXHeight(_ f: CTFont) -> CGFloat { f.xHeightOfFile }
public func CTFontGetCapHeight(_ f: CTFont) -> CGFloat { f.capHeightOfFile }
public func CTFontGetMatrix(_ f: CTFont) -> CGAffineTransform { f.matrix }

public func CTFontCreateForString(_ f: CTFont, _ s: CFString, _ r: CFRange) -> CTFont { let t = (s as NSString).substring(with: NSRange(location: r.location, length: r.length)); return t.unicodeScalars.lazy.map { let one = f.having($0.value); return one.isSystem ? one.lent(as: one.isPicture($0.value) ? Writers.pictures : Writers.name(of: $0.value) ?? "") : one }.first { $0 !== f } ?? f }
/// A letter that takes two units has its glyph at the first of them, and 0 at the second.
@discardableResult public func CTFontGetGlyphsForCharacters(_ f: CTFont, _ letters: UnsafePointer<UniChar>, _ out: UnsafeMutablePointer<CGGlyph>, _ count: Int) -> Bool {
    var all = true, i = 0
    while i < count {
        let two = letters[i] & 0xFC00 == 0xD800 && i + 1 < count && letters[i + 1] & 0xFC00 == 0xDC00
        let c = two ? 0x10000 + (UInt32(letters[i] & 0x3FF) << 10 | UInt32(letters[i + 1] & 0x3FF)) : UInt32(letters[i])
        out[i] = !f.has(c) ? 0 : f.file == nil ? two ? Clusters.number(String(Character(Unicode.Scalar(c)!))) : letters[i] : f.glyph(c) ?? 0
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

/// The things of Core Text are the same where they are one, or where all that they are made of is the same.
public protocol _CTKind: _CFKind, Hashable { var _values: AnyHashable? { get } }
extension _CTKind {
    public var _values: AnyHashable? { nil }
    public static func == (a: Self, b: Self) -> Bool { a === b || a._values.map { $0 == b._values } ?? false }
    public func hash(into h: inout Hasher) { if let v = _values { h.combine(v) } else { h.combine(ObjectIdentifier(self)) } }
}
/// One line, whatever its text says of breaks. Its runs are letters written alike with one font.
public final class CTLine: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 266 }
    public let text: NSAttributedString
    public internal(set) var runs: [CTRun] = []
    /// What it takes of a text layer.
    public var room: (up: CGFloat, down: CGFloat, lead: CGFloat) { let (_, down, lead) = heights; return (high, down, lead) }
    /// How wide it is, and where it begins in the text that it was taken from.
    public internal(set) var width: CGFloat = 0
    var from = 0
    /// Whether its paragraph goes from the right to the left.
    private(set) var isLeftward = false
    /// Which way its letters go, if not all go to the right.
    private(set) var ways: Ways?
    /// How much of that text it stands for, if it says less than all, and then how wide the blanks at its end are.
    var stands: Int?, blanks: CGFloat?
    /// Parts of lines one after the other, from the left. The numbers of their letters are those of `text`.
    init(_ text: NSAttributedString, _ parts: [[CTRun]]) {
        self.text = text
        for run in parts.joined() {
            var pen: CGFloat = 0
            for k in run.glyphs.indices { run.places[k] += width + pen - run.pens[k]; pen += run.advances[k] }
            run.pens = []
            width += pen
            if !run.glyphs.isEmpty { runs.append(run) }
        }
    }
    /// `edge`: how far from where tabs are counted from it begins.
    init(_ text: NSAttributedString, edge: CGFloat = 0, forced: Int? = nil) {
        self.text = text
        var units = Array(text.string.utf16)
        /// 1 and 2 where a paragraph says itself that it goes to the right or to the left.
        func way(_ i: Int) -> UInt32 { forced.map { $0 & 1 == 1 ? 2 : 1 } ?? (text.attribute(.init(kCTParagraphStyleAttributeName as String), at: i, effectiveRange: nil) as? any ParagraphSaying)?.way ?? 0 }
        let first = units.isEmpty ? 0 : way(0), ways = Ways(units, ways: way, turned: first == 2)
        isLeftward = ways.map { $0.level(ofParagraphAt: 0) & 1 == 1 } ?? false
        self.ways = ways
        var at = 0, last: (CTRun, UInt32)?, wasApart = false, tab: (run: CTRun, glyph: Int, at: CGFloat, room: CGFloat, part: CGFloat)?
        /// What stands after a tab that words end at, or have their middle at, goes back before it, as far as there is room.
        func settle() {
            guard let t = tab, let first = runs.firstIndex(where: { $0 === t.run }) else { return }
            let back = min(t.room, (width - t.at) * t.part)
            t.run.advances[t.glyph] -= back
            for r in runs[first...] { for k in (r === t.run ? t.glyph + 1 : 0)..<r.places.count { r.places[k] -= back } }
            width -= back
            tab = nil
        }
        func turns(_ i: Int) -> Bool { ways != nil && i > 0 && ways!.levels[i] != ways!.levels[i - 1] }
        defer {
            if units.contains(where: { $0 >= 0x900 && $0 < 0x1800 }) { spaceSyllables(units); joinSyllables(units) }
            settle()
            if text.length > 0 { annotate() }
            if let ways { arrange(ways, units) }
        }
        while at < units.count {
            var r = NSRange()
            let a = text.attributes(at: at, effectiveRange: &r), end = max(at + 1, min(units.count, NSMaxRange(r)))
            var font = (a[.init(kCTFontAttributeName as String)] as? CTFont) ?? .bare, lift: CGFloat = 0
            // Small letters over the line or under it.
            if let n = number(a[.init(kCTSuperscriptAttributeName as String)]), n != 0 { lift = font.size * (n > 0 ? 0.376 : -0.14); font = CTFont(font.descriptor, size: font.size * 0.65, matrix: font.matrix) }
            let kern = (number(a[NSAttributedString.Key(rawValue: "CTTracking")]) ?? number(a[.init(kCTKernAttributeName as String)])).map { CGFloat($0) } ?? 0
            units = font.composed(units, at..<end)
            // Nothing at all between the letters is not even what the font has between some.
            // Nothing comes nearer to dots that stand for words that had no room.
            let isDots = a[NSAttributedString.Key("BlinkrunDots")] != nil
            let apart = !font.staysInPairs && (number(a[.init(kCTLigatureAttributeName as String)]) == 0 || number(a[NSAttributedString.Key(rawValue: "CTTracking")]) ?? 0 != 0)
            if isDots || apart != wasApart { last = nil }
            wasApart = apart
            defer { if isDots { last = nil } }
            let pairs = number(a[NSAttributedString.Key(rawValue: "CTTracking")]) != nil || number(a[.init(kCTKernAttributeName as String)]) != 0
            if !pairs { last = nil }
            defer { if !pairs { last = nil } }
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
                        run.places.append(from + g.x); run.ups.append(g.y + lift)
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
                // An emoji is one glyph with all that belongs to it.
                let said = at + n < end ? UInt32(units[at + n]) : 0, isPicture = has.file == nil && has.isPicture(c, then: said)
                let writer = !has.isSystem ? nil : isPicture ? Writers.pictures : Writers.name(of: c)
                if runs.last?.font !== has || runs.last?.source !== font || runs.last!.start < r.location || turns(at) || writer != nil && runs.last!.writer != nil && runs.last!.writer != writer { var b = a; b[.init(kCTFontAttributeName as String)] = has; if last.map({ turns(at) || $0.0.font != has || writer != nil && $0.0.writer != nil && $0.0.writer != writer }) ?? true { last = nil }; runs.append(CTRun(has, font, b, at)) }
                let run = runs[runs.count - 1]
                if run.writer == nil { run.writer = writer }
                // Nor is one that is told to be a letter two.
                if said == 0xFE0E, has.file == nil, has.isPicture(c), !isPicture { n += 1 }
                if isPicture { n = String(decoding: units[at..<min(end, at + 40)], as: UTF16.self).first!.utf16.count }
                let text = ways?.turned[at].map { String(decoding: [$0], as: UTF16.self) } ?? (c == UInt32(CTFont.raised) ? ":" : String(decoding: units[at..<at + n], as: UTF16.self))
                var nearer: CGFloat = 0
                // Two stand nearer whatever else changes between them, as long as the font doesn't.
                if let (by, before) = last, arabic[at] == nil {
                    var k = pairs ? has.kern(before, c) : 0
                    if before >= 0x94D, c < 0x1800, run.texts.count > 1 {
                        let sign = run.texts.lastIndex { $0.utf16.first.map { UInt32($0) == before } ?? false } ?? 0
                        if sign > 0 { k += has.joint(run.texts[sign - 1].unicodeScalars.first?.value ?? 0, before, c, joiner: sign + 1 < run.texts.count ? run.texts[sign + 1].unicodeScalars.first?.value ?? 0 : 0) }
                    }
                    // Read from the right, it is the letter to the left that is nearer.
                    if k != 0, let ways, ways.isLeftward(at) { nearer = k; run.closes[run.glyphs.count] = k } else {
                        if k != 0 { by.pairs[by.advances.count - 1] = k }
                        by.advances[by.advances.count - 1] += k
                        width += k
                    }
                }
                if c == 9 { settle() }
                run.glyphs.append(has.file == nil ? n > 1 || isPicture ? Clusters.number(text) : units[at] : has.glyph(CTFont.isUnseen(c) ? 0x20 : c) ?? 0)
                run.texts.append(text)
                run.indices.append(at)
                run.places.append(width)
                run.ups.append(lift)
                let stop = c == 9 ? ((a[.init(kCTParagraphStyleAttributeName as String)] as? any ParagraphSaying)?.look ?? ParagraphLook()).stop(after: edge + width) : nil
                if let stop, stop.part > 0 { tab = (run, run.glyphs.count - 1, stop.at - edge, stop.at - edge - width, stop.part) }
                let w = stop.map { $0.at - edge - width } ?? run.delegate.map { $0.calls.getWidth($0.ref) } ?? (isPicture && said == 0xFE0F ? has.picture.advance : arabic[at] ?? has.advance(c, then: said))
                run.advances.append(w == 0 ? nearer : w + kern + nearer)
                width += run.advances.last!
                if !CTFont.isUnseen(c) { last = (run, c) }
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
            (run.isLeftward, run.pairs) = (true, [:])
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
            run.closes = Dictionary(uniqueKeysWithValues: all.enumerated().compactMap { k, was in run.closes[was].map { (k, $0) } })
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
public final class CTRun: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 267 }
    let font: CTFont, source: CTFont, looks: [NSAttributedString.Key: Any], start: Int
    /// Which of an iPhone's fonts writes it, as `Writers` say, until its first letter nil.
    var writer: String?
    /// Whether it is read from the right, and words in it that are written as one: the glyph farthest to the left has all the letters.
    var isLeftward = false, words: [Int: CGFloat] = [:]
    var glyphs: [CGGlyph] = [], texts: [String] = [], indices: [Int] = [], places: [CGFloat] = [], ups: [CGFloat] = [], advances: [CGFloat] = []
    init(_ font: CTFont, _ source: CTFont, _ looks: [NSAttributedString.Key: Any], _ start: Int) { (self.font, self.source, self.looks, self.start) = (font, source, looks, start) }
    /// How much of a glyph's advance is the font's pair of it and the next one; a caret between them stands in the middle of that.
    var pairs: [Int: CGFloat] = [:]
    /// The same of a run that is read from the right, where it is the pair of a glyph and the one to its right.
    var closes: [Int: CGFloat] = [:]
    /// Such a run with those pairs in the advance of the one to the right: a line that is cut goes by that.
    var toCut: CTRun {
        guard !closes.isEmpty else { return self }
        let out = part { _ in true }
        out.pens = []
        for (k, near) in closes where k + 1 < glyphs.count { out.advances[k] -= near; out.advances[k + 1] += near; out.places[k + 1] -= near }
        return out
    }
    /// The small words over its letters and beside them, if it is the first that they belong to. How much higher or lower it is for them.
    var notes: [RubyLine] = [], over: CGFloat = 0, under: CGFloat = 0
    /// How much of its first advance is before the glyph, where a line begins, and how much of its last one lies under small words of the next run.
    var opens: CGFloat = 0, cedes: CGFloat = 0
    /// How far its letters are over the line that they stand on
    var raised: CGFloat { number(looks[.init(kCTBaselineOffsetAttributeName as String)]).map { CGFloat($0) } ?? 0 }
    /// What is told of how far a glyph takes the pen
    func told(_ k: Int) -> CGFloat { advances[k] - (k == 0 ? opens : 0) - (k + 1 == advances.count ? cedes : 0) }
    /// How many letters that aren't there it stands for, where a line was cut.
    var covers: Int?
    /// Where its line begins in the text that this one was cut from: who asks for letters' places is told those of the text.
    var base = 0
    /// Where the pen was before each glyph, in a part of a run that finds its place in another line.
    fileprivate var pens: [CGFloat] = []
    /// The glyphs of these letters, with other numbers.
    func part(_ keep: (Int) -> Bool, by: Int = 0) -> CTRun {
        let out = CTRun(font, source, looks, start + by)
        out.writer = writer
        out.isLeftward = isLeftward
        (out.over, out.under) = (over, under)
        var pen = (places.first ?? 0) - opens
        for k in glyphs.indices {
            defer { pen += advances[k] }
            guard keep(indices[k]) else { continue }
            if let w = words[k] { out.words[out.glyphs.count] = w }
            out.pairs[out.glyphs.count] = pairs[k]
            if k == 0 { (out.notes, out.opens) = (notes, opens) }
            out.cedes = k + 1 == advances.count ? cedes : 0
            out.glyphs.append(glyphs[k]); out.texts.append(texts[k]); out.indices.append(indices[k] + by); out.places.append(places[k]); out.ups.append(ups[k]); out.advances.append(advances[k]); out.pens.append(pen)
        }
        return out
    }
    func part(_ r: CFRange) -> Range<Int> { r.location..<(r.length == 0 ? glyphs.count : r.location + r.length) }
    /// How high it stands and how low it hangs, and what is left free under it.
    var heights: (up: CGFloat, down: CGFloat, lead: CGFloat) { let h = bare; return (h.up + over, h.down + under, h.lead) }
    private var bare: (up: CGFloat, down: CGFloat, lead: CGFloat) { delegate.map { ($0.calls.getAscent($0.ref), $0.calls.getDescent($0.ref), 0) } ?? { let h = font.heights(of: letters, up: font.ascentOfCore, for: source); return (h.up, h.down, h.lead) }() }
    private var letters: [UInt32] { texts.flatMap { $0.unicodeScalars.map(\.value) } }
    /// How high it stands in a frame or a text layer.
    var high: CGFloat { delegate == nil ? font.heights(of: letters, up: font.ascentOfFrames, for: source).up + over : heights.up }
    var delegate: CTRunDelegate? { looks[.init(kCTRunDelegateAttributeName as String)] as? CTRunDelegate }
    /// A colour of Core Text's own, or of UIKit under the name that it uses.
    private func ink(_ own: CFString, _ kits: String) -> CGColor? { (looks[.init(own as String)] ?? looks[.init(kits)]).map { ($0 as? any CoreColored)?.cgColor ?? ($0 as! CGColor) } }
    func draw(_ ctx: CGContext, _ r: Range<Int>) {
        guard let first = r.first, delegate == nil else { return }
        ctx.saveGState()
        let at = ctx.textPosition, left = places[first], wide = r.reduce(0) { $0 + advances[$1] }
        // What lies under the letters, and how far they are off their line, goes by where y goes up here, whichever way up the letters are.
        let off = raised
        if off != 0 { ctx.textPosition.y += off }
        if let c = ink(kCTBackgroundColorAttributeName, "NSBackgroundColor") { let (up, down, _) = heights; ctx.saveGState(); ctx.setFillColor(c); ctx.fill(CGRect(x: at.x + left, y: at.y + off - down, width: wide, height: up + down)); ctx.restoreGState() }
        if let s = (looks[.init("NSShadow")] as? any CoreShaded)?.cast { ctx.setShadow(offset: s.offset, blur: s.blur, color: s.color) }
        // Without a colour they are black, whatever the context has, unless they say that they want its own.
        if let c = ink(kCTForegroundColorAttributeName, "NSColor") { ctx.setFillColor(c); ctx.setStrokeColor(c) }
        else if (looks[.init(kCTForegroundColorFromContextAttributeName as String)] as? NSNumber)?.boolValue != true { ctx.setFillColor(.black); ctx.setStrokeColor(.black) }
        func rule(_ style: String, _ color: CGColor?, _ middle: CGFloat) {
            let s = Int(number(looks[.init(style)]) ?? 0)
            guard s & 0xF != 0 else { return }
            let t = source.underline.thickness
            ctx.saveGState()
            if let color { ctx.setFillColor(color) }
            ctx.concatenate(ctx.textMatrix)
            for (m, h) in s & 8 != 0 ? [(middle + 1.5 * t, t * 2 / 3), (middle - 2.5 * t, t * 2 / 3)] : [(middle, s & 2 != 0 ? 2 * t : t)] { ctx.fill(ctx.onPixels(CGRect(x: left, y: m - h / 2, width: wide.rounded(.up), height: h)), dashes: [0: [], 1: [3, 3], 2: [10, 5], 3: [10, 3, 3, 3], 4: [10, 3, 3, 3, 3, 3]][s >> 8 & 7] ?? []) }
            ctx.restoreGState()
        }
        rule("NSUnderline", ink(kCTUnderlineColorAttributeName, "NSUnderlineColor"), source.underline.position)
        let line = number(looks[.init(kCTStrokeWidthAttributeName as String)]).map { CGFloat($0) } ?? 0, edge = ink(kCTStrokeColorAttributeName, "NSStrokeColor")
        if let edge { ctx.setStrokeColor(edge) }
        // With a line along them letters are where the line is.
        if line != 0 { ctx.setLineWidth(abs(line) * source.size / 100); ctx.setShouldSubpixelQuantizeFonts(false) }
        if font.file != nil {
            let glyphs = r.map { self.glyphs[$0] }, spots = r.map { CGPoint(x: places[$0], y: ups[$0]) }
            if line <= 0 { ctx.add(.glyphs(glyphs, spots, font: font)) }
            if line != 0 { ctx.concatenate(ctx.textMatrix); for (g, p) in zip(glyphs, spots) { if let path = CTFontCreatePathForGlyph(font, g, nil) { var t = CGAffineTransform(translationX: p.x, y: p.y); ctx.addPath(path.copy(using: &t) ?? path); ctx.strokePath() } } }
        } else {
            ctx.concatenate(ctx.textMatrix)
            let letters = r.map { ListLetter(texts[$0], x: places[$0], y: -ups[$0], advance: words[$0] ?? font.advance(ofLetter: texts[$0])) }
            if line <= 0 { ctx.add(.letters(font, font.size, letters, line: nil, up: true)) }
            if line != 0 { ctx.add(.letters(font, font.size, letters, line: abs(line) * source.size / 100, up: true)) }
        }
        ctx.restoreButClips()
        if looks[.init("NSStrikethrough")] != nil { ctx.saveGState(); if off != 0 { ctx.textPosition.y += off }; ctx.setFillColor(ink(kCTForegroundColorAttributeName, "NSColor") ?? .black); rule("NSStrikethrough", ink("NSStrikethroughColor" as CFString, "NSStrikethroughColor"), source.strike); ctx.restoreGState() }
        if first == 0 { for n in notes { ctx.textPosition = CGPoint(x: at.x + left, y: at.y + n.up); for run in n.runs { run.draw(ctx, run.glyphs.indices) } } }
        ctx.textPosition = at
    }
}
extension CGContext {
    /// A bar whose edges lie between px, a whole number of them high and at least one; its lower edge is the nearest under it.
    fileprivate func onPixels(_ r: CGRect) -> CGRect {
        let t = ctm
        guard t.b == 0, t.c == 0, t.a != 0, t.d != 0 else { return r }
        let d = r.applying(t), high = max(1, d.height.rounded()), x = d.minX.rounded(), foot = (d.maxY - 0.001).rounded(.up)
        return CGRect(x: x, y: foot - high, width: d.maxX.rounded() - x, height: high).applying(t.inverted())
    }
    fileprivate func fill(_ r: CGRect, dashes: [CGFloat]) {
        if dashes.isEmpty { return fill(r) }
        var x = r.minX, k = 0
        while x < r.maxX { let w = dashes[k % dashes.count] * r.height; if k % 2 == 0 { fill(CGRect(x: x, y: r.minY, width: min(w, r.maxX - x), height: r.height)) }; x += w; k += 1 }
    }
}
/// A colour and a shadow of a module above this one.
@_spi(Modules) public protocol CoreColored { var cgColor: CGColor { get } }
@_spi(Modules) public protocol CoreShaded { var cast: (offset: CGSize, blur: CGFloat, color: CGColor) { get } }

// MARK: Room in a line for what isn't a letter

@_foreign public struct CTRunDelegateCallbacks {
    public typealias Measure = @convention(c) (UnsafeMutableRawPointer) -> CGFloat
    public var version: CFIndex, dealloc: @convention(c) (UnsafeMutableRawPointer) -> Void, getAscent: Measure, getDescent: Measure, getWidth: Measure
    public init(version: CFIndex, dealloc: @escaping @convention(c) (UnsafeMutableRawPointer) -> Void, getAscent: @escaping Measure, getDescent: @escaping Measure, getWidth: @escaping Measure) { (self.version, self.dealloc, self.getAscent, self.getDescent, self.getWidth) = (version, dealloc, getAscent, getDescent, getWidth) }
}
public let kCTRunDelegateVersion1 = 1, kCTRunDelegateCurrentVersion = 1
public typealias CTRunDelegateDeallocateCallback = @convention(c) (UnsafeMutableRawPointer) -> Void
public typealias CTRunDelegateGetAscentCallback = CTRunDelegateCallbacks.Measure
public typealias CTRunDelegateGetDescentCallback = CTRunDelegateCallbacks.Measure
public typealias CTRunDelegateGetWidthCallback = CTRunDelegateCallbacks.Measure
public final class CTRunDelegate: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 268 }
    let calls: CTRunDelegateCallbacks, ref: UnsafeMutableRawPointer
    private static let nothing = UnsafeMutableRawPointer.allocate(byteCount: 8, alignment: 8)
    init(_ c: CTRunDelegateCallbacks, _ r: UnsafeMutableRawPointer?) { (calls, ref) = (c, r ?? Self.nothing) }
    deinit { calls.dealloc(ref) }
}
public func CTRunDelegateCreate(_ c: UnsafePointer<CTRunDelegateCallbacks>, _ ref: UnsafeMutableRawPointer?) -> CTRunDelegate? { CTRunDelegate(c.pointee, ref) }
public func CTRunDelegateGetRefCon(_ d: CTRunDelegate) -> UnsafeMutableRawPointer { d.ref }
public func CTLineCreateWithAttributedString(_ s: NSAttributedString) -> CTLine { CTLine(s) }
public func CTLineGetGlyphRuns(_ l: CTLine) -> CFArray { for r in l.runs { r.base = l.from }; return l.runs as NSArray as CFArray }
public func CTLineDraw(_ l: CTLine, _ ctx: CGContext) { for r in l.runs { r.draw(ctx, 0..<r.glyphs.count) } }
public func CTLineGetTypographicBounds(_ l: CTLine, _ a: UnsafeMutablePointer<CGFloat>?, _ d: UnsafeMutablePointer<CGFloat>?, _ g: UnsafeMutablePointer<CGFloat>?) -> Double {
    let (up, down, lead) = l.heights
    a?.pointee = up
    d?.pointee = down
    g?.pointee = lead
    return Double(l.width)
}
public func CTRunGetGlyphCount(_ r: CTRun) -> Int { r.glyphs.count }
public func CTRunGetGlyphs(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGGlyph>) { for (i, k) in r.part(range).enumerated() { out[i] = r.glyphs[k] } }

/// Where a line under the words goes, and how thick it is. Those of the system's font were measured.
public func CTFontGetUnderlineThickness(_ f: CTFont) -> CGFloat { f.underline.thickness }
public func CTFontGetUnderlinePosition(_ f: CTFont) -> CGFloat { f.underline.position }
@_foreign public struct CTRunStatus: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let rightToLeft = Self(rawValue: 1), nonMonotonic = Self(rawValue: 2), hasNonIdentityMatrix = Self(rawValue: 4) }
public func CTRunGetStatus(_ r: CTRun) -> CTRunStatus { r.isLeftward ? .rightToLeft : [] }
public func CTRunGetAttributes(_ r: CTRun) -> CFDictionary { Dictionary(uniqueKeysWithValues: r.looks.map { ($0.key.rawValue as NSString, $0.key.rawValue == kCTFontAttributeName as String && !(r.writer ?? "").isEmpty ? r.font.lent(as: r.writer!) : $0.value) }) as NSDictionary as CFDictionary }
public func CTRunGetStringIndices(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CFIndex>) { for (i, k) in r.part(range).enumerated() { out[i] = r.base + r.indices[k] } }
public func CTRunGetPositions(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGPoint>) { for (i, k) in r.part(range).enumerated() { out[i] = CGPoint(x: r.places[k], y: r.ups[k] + r.raised) } }
public func CTRunGetAdvances(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGSize>) { for (i, k) in r.part(range).enumerated() { out[i] = CGSize(width: r.told(k), height: 0) } }
public func CTRunDraw(_ r: CTRun, _ ctx: CGContext, _ range: CFRange) { r.draw(ctx, r.part(range)) }
public final class CTTypesetter: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 302 }
    /// Which way all of it goes, if somebody says so
    let text: NSAttributedString, forced: Int?
    lazy var units = Array(text.string.utf16)
    lazy var mays = Breaks.all(units)
    init(_ t: NSAttributedString, forced f: Int? = nil) { (text, forced) = (t, f) }
}
public func CTTypesetterCreateWithAttributedStringAndOptions(_ s: CFAttributedString, _ options: CFDictionary?) -> CTTypesetter? { CTTypesetter(s as NSAttributedString, forced: ((options as NSDictionary?)?[kCTTypesetterOptionForcedEmbeddingLevel] as? NSNumber)?.intValue) }
public func CTTypesetterCreateLineWithOffset(_ t: CTTypesetter, _ r: CFRange, _ offset: Double) -> CTLine { t.line(r.location, r.length == 0 ? t.text.length - r.location : r.length, edge: CGFloat(offset)) }
public func CTTypesetterCreateWithAttributedString(_ s: NSAttributedString) -> CTTypesetter { CTTypesetter(s) }
public func CTTypesetterCreateLine(_ t: CTTypesetter, _ r: CFRange) -> CTLine { t.line(r.location, r.length == 0 ? t.text.length - r.location : r.length) }
extension CTTypesetter {
    func line(_ start: Int, _ length: Int, edge: CGFloat = 0) -> CTLine { let l = CTLine(text.attributedSubstring(from: NSRange(location: start, length: length)), edge: edge, forced: forced); l.from = start; return l }
    /// How many letters from `start` a line has that is so wide: to the last place where it may end, or else as many as fit, and one at least.
    func letters(_ start: Int, _ width: Double, byLetter: Bool, edge: CGFloat = 0) -> Int {
        let u = units
        guard start < u.count else { return 0 }
        let may = byLetter ? [] : mays
        // Not much more of the text is laid out than could be needed.
        var most = start
        while true {
            most = min(u.count, start + max(256, (most - start) * 2))
            var wide = [CGFloat](repeating: 0, count: most - start)
            for r in CTLine(text.attributedSubstring(from: NSRange(location: start, length: most - start)), edge: edge).runs { for (i, k) in r.indices.enumerated() where k < wide.count { wide[k] += r.advances[i] } }
            var pen: CGFloat = 0, i = start, spot = start
            while i < most {
                let c = u[i]
                if LineEnds.ends(c) { return i + (c == 13 && i + 1 < u.count && u[i + 1] == 10 ? 2 : 1) - start }
                pen += wide[i - start]
                if c != 0x20 && c != 9 || byLetter, pen > CGFloat(width) + 0.001 { break }
                i += 1
                if i < u.count, !byLetter, may[i] { spot = i }
            }
            if i == most, most < u.count { continue }
            if i == u.count || byLetter || spot == start { spot = i }
            while spot > start, spot < most, wide[spot - start] == 0 || Breaks.belongs(u[spot]), u[spot] != 0x20 { spot -= 1 }
            return max(1, spot - start)
        }
    }
}
public func CTTypesetterSuggestLineBreak(_ t: CTTypesetter, _ start: CFIndex, _ width: Double) -> CFIndex { t.letters(start, width, byLetter: false) }
public func CTTypesetterSuggestLineBreakWithOffset(_ t: CTTypesetter, _ start: CFIndex, _ width: Double, _ offset: Double) -> CFIndex { t.letters(start, width - offset, byLetter: false) }
public func CTTypesetterSuggestClusterBreak(_ t: CTTypesetter, _ start: CFIndex, _ width: Double) -> CFIndex { t.letters(start, width, byLetter: true) }
public func CTTypesetterSuggestClusterBreakWithOffset(_ t: CTTypesetter, _ start: CFIndex, _ width: Double, _ offset: Double) -> CFIndex { t.letters(start, width - offset, byLetter: true) }
@_foreign public enum CTWritingDirection: Int8, Sendable { case natural = -1, leftToRight, rightToLeft }
@_foreign public enum CTParagraphStyleSpecifier: UInt32, Sendable { case alignment, firstLineHeadIndent, headIndent, tailIndent, tabStops, defaultTabInterval, lineBreakMode, lineHeightMultiple, maximumLineHeight, minimumLineHeight, _lineSpacing, paragraphSpacing, paragraphSpacingBefore, baseWritingDirection, maximumLineSpacing, minimumLineSpacing, lineSpacingAdjustment, lineBoundsOptions, count
    /// Still there by its number, but no name for a phone's apps.
    @available(iOS, unavailable, message: "See documentation for replacements") public static var lineSpacing: Self { ._lineSpacing }
}
@_foreign public struct CTParagraphStyleSetting { public var spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer; public init(spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer) { (self.spec, self.valueSize, self.value) = (spec, valueSize, value) } }
public final class CTParagraphStyle: _CTKind, @unchecked Sendable { public var _cfType: CFTypeID { 301 }; public let settings: [CTParagraphStyleSpecifier: Data]; let stops: [CTTextTab]?; public var _values: AnyHashable? { [settings, stops] as [AnyHashable?] }; init(_ s: [CTParagraphStyleSpecifier: Data], _ tabs: [CTTextTab]?) { (settings, stops) = (s, tabs) } }
public func CTParagraphStyleGetTypeID() -> CFTypeID { 301 }
/// What it was made with, or how it is where nobody said; false where there is less room than it takes.
public func CTParagraphStyleGetValueForSpecifier(_ p: CTParagraphStyle, _ s: CTParagraphStyleSpecifier, _ room: Int, _ value: UnsafeMutableRawPointer) -> Bool {
    if s == .tabStops {
        guard room >= MemoryLayout<CFArray>.size else { return false }
        value.storeBytes(of: Unmanaged.passRetained((p.stops ?? []) as NSArray).toOpaque(), as: UnsafeMutableRawPointer.self)
        return true
    }
    let plain: Data = switch s {
    case .alignment: Data([CTTextAlignment.natural.rawValue])
    case .lineBreakMode: Data([CTLineBreakMode.byWordWrapping.rawValue])
    case .baseWritingDirection: Data([0xFF])
    case .maximumLineSpacing: withUnsafeBytes(of: 1e7) { Data($0) }
    default: Data(count: 8)
    }
    let d = p.settings[s] ?? plain
    guard room >= d.count else { return false }
    d.withUnsafeBytes { value.copyMemory(from: $0.baseAddress!, byteCount: d.count) }
    return true
}
public func CTParagraphStyleCreate(_ s: UnsafePointer<CTParagraphStyleSetting>?, _ n: Int) -> CTParagraphStyle {
    let all = UnsafeBufferPointer(start: s, count: n)
    return CTParagraphStyle(Dictionary(all.map { ($0.spec, Data(bytes: $0.value, count: $0.valueSize)) }) { $1 }, all.first { $0.spec == .tabStops }.map { ($0.value.load(as: CFArray.self) as NSArray).compactMap { $0 as? CTTextTab } })
}
nonisolated(unsafe) public let kCTFontAttributeName = "NSFont" as CFString, kCTParagraphStyleAttributeName = "NSParagraphStyle" as CFString, kCTLigatureAttributeName = "NSLigature" as CFString, kCTForegroundColorAttributeName = "CTForegroundColor" as CFString, kCTForegroundColorFromContextAttributeName = "CTForegroundColorFromContext" as CFString, kCTWritingDirectionAttributeName = "NSWritingDirection" as CFString, kCTKernAttributeName = "NSKern" as CFString, kCTTrackingAttributeName = "CTTracking" as CFString
nonisolated(unsafe) public let kCTUnderlineStyleAttributeName = "NSUnderline" as CFString, kCTUnderlineColorAttributeName = "NSUnderlineColor" as CFString, kCTBackgroundColorAttributeName = "CTBackgroundColor" as CFString, kCTStrokeWidthAttributeName = "NSStrokeWidth" as CFString, kCTStrokeColorAttributeName = "CTStrokeColor" as CFString
nonisolated(unsafe) public let kCTSuperscriptAttributeName = "CTSuperscript" as CFString, kCTBaselineOffsetAttributeName = "NSBaselineOffset" as CFString, kCTRunDelegateAttributeName = "CTRunDelegate" as CFString, kCTLanguageAttributeName = "NSLanguage" as CFString
@_foreign public struct CTUnderlineStyle: OptionSet, Sendable { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public static let single = Self(rawValue: 1), thick = Self(rawValue: 2), double = Self(rawValue: 9) }
@_foreign public struct CTUnderlineStyleModifiers: OptionSet, Sendable { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public static let patternSolid = Self([]), patternDot = Self(rawValue: 0x100), patternDash = Self(rawValue: 0x200), patternDashDot = Self(rawValue: 0x300), patternDashDotDot = Self(rawValue: 0x400) }
