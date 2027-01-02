import CoreGraphics
import Foundation

// What a font says about itself: its tables, the names of its glyphs, its axes, its features and the languages it is for. Of a font that is a file all of
// it is read there; the iPhone's own aren't here, and say so where nothing else is known of them.

public typealias CTFontTableTag = FourCharCode
@_foreign public struct CTFontTableOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let excludeSynthetic = Self(rawValue: 1) }
@_foreign public struct CTFontOptions: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let preventAutoActivation = Self(rawValue: 1), preventAutoDownload = Self(rawValue: 2), preferSystemFont = Self(rawValue: 4)
}
@_foreign public enum CTFontFormat: UInt32, Sendable { case unrecognized, openTypePostScript, openTypeTrueType, trueType, postScript, bitmap }

nonisolated(unsafe) public let kCTFontVariationAxisIdentifierKey = "NSCTVariationAxisIdentifier" as CFString, kCTFontVariationAxisMinimumValueKey = "NSCTVariationAxisMinimumValue" as CFString
nonisolated(unsafe) public let kCTFontVariationAxisMaximumValueKey = "NSCTVariationAxisMaximumValue" as CFString, kCTFontVariationAxisDefaultValueKey = "NSCTVariationAxisDefaultValue" as CFString
nonisolated(unsafe) public let kCTFontVariationAxisNameKey = "NSCTVariationAxisName" as CFString, kCTFontVariationAxisHiddenKey = "NSCTVariationAxisHidden" as CFString

extension FontFile {
    func u16(_ at: Int) -> Int { at >= 0 && at + 1 < bytes.count ? Int(bytes[at]) << 8 | Int(bytes[at + 1]) : 0 }
    func i16(_ at: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(at))) }
    func u32(_ at: Int) -> Int { u16(at) << 16 | u16(at + 2) }
    /// The tags in the order of the file, and where each table is.
    var directory: [(tag: UInt32, place: Range<Int>)] { (0..<u16(4)).map { let at = 12 + 16 * $0, from = min(bytes.count, u32(at + 8)); return (UInt32(u32(at)), from..<min(bytes.count, from + u32(at + 12))) } }
    func table(_ tag: UInt32) -> Range<Int>? { directory.first { $0.tag == tag }?.place }
    var count: Int { tables["maxp"].map { u16($0 + 4) } ?? widths.count }
    var box: CGRect { let h = tables["head"]!; return CGRect(x: i16(h + 36), y: i16(h + 38), width: i16(h + 40) - i16(h + 36), height: i16(h + 42) - i16(h + 38)) }
    var format: CTFontFormat { tables["CFF "] != nil || tables["CFF2"] != nil ? .openTypePostScript : u32(0) == 0x7472_7565 ? .trueType : tables["glyf"] != nil ? .openTypeTrueType : .bitmap }
    /// A text of its name table, in English or else as it comes
    func name(_ id: Int) -> String? {
        guard let t = tables["name"] else { return nil }
        var best: (rank: Int, text: String)?
        for i in 0..<u16(t + 2) {
            let at = t + 6 + 12 * i
            guard u16(at + 6) == id else { continue }
            let from = t + u16(t + 4) + u16(at + 10), part = bytes[min(bytes.count, from)..<min(bytes.count, from + u16(at + 8))], platform = u16(at), rank = platform == 3 && u16(at + 4) == 0x409 ? 3 : platform == 0 ? 2 : platform == 1 && u16(at + 4) == 0 ? 1 : 0
            guard rank > best?.rank ?? -1 else { continue }
            best = (rank, platform == 1 ? String(decoding: part, as: Unicode.ASCII.self) : String(decoding: stride(from: part.startIndex, to: part.endIndex - 1, by: 2).map { UInt16(part[$0]) << 8 | UInt16(part[$0 + 1]) }, as: UTF16.self))
        }
        return best?.text
    }
    /// What its glyphs are called, from the table for printers. A font with curves of PostScript's has them elsewhere, and is asked by letters.
    func glyphNames() -> [String]? {
        guard let t = tables["post"] else { return nil }
        if u32(t) == 0x10000 { return GlyphNames.old }
        guard u32(t) == 0x20000 else { return nil }
        let n = u16(t + 32), end = table(0x706F_7374)?.upperBound ?? bytes.count
        var own: [String] = [], at = t + 34 + 2 * n
        while at < end { let m = Int(bytes[at]); own.append(String(decoding: bytes[min(end, at + 1)..<min(end, at + 1 + m)], as: UTF8.self)); at += 1 + m }
        return (0..<n).map { let i = u16(t + 34 + 2 * $0); return i < 258 ? GlyphNames.old[i] : i - 258 < own.count ? own[i - 258] : "" }
    }
}
/// What letters are called in fonts: the 258 that every Macintosh font had, and the rest by their number.
enum GlyphNames {
    static let old = (".notdef .null nonmarkingreturn space exclam quotedbl numbersign dollar percent ampersand quotesingle parenleft parenright asterisk plus comma hyphen period slash zero one two three four five six seven eight nine colon semicolon less equal greater question at "
        + "A B C D E F G H I J K L M N O P Q R S T U V W X Y Z bracketleft backslash bracketright asciicircum underscore grave a b c d e f g h i j k l m n o p q r s t u v w x y z braceleft bar braceright asciitilde "
        + "Adieresis Aring Ccedilla Eacute Ntilde Odieresis Udieresis aacute agrave acircumflex adieresis atilde aring ccedilla eacute egrave ecircumflex edieresis iacute igrave icircumflex idieresis ntilde oacute ograve ocircumflex odieresis otilde uacute ugrave ucircumflex udieresis "
        + "dagger degree cent sterling section bullet paragraph germandbls registered copyright trademark acute dieresis notequal AE Oslash infinity plusminus lessequal greaterequal yen mu partialdiff summation product pi integral ordfeminine ordmasculine Omega ae oslash "
        + "questiondown exclamdown logicalnot radical florin approxequal Delta guillemotleft guillemotright ellipsis nonbreakingspace Agrave Atilde Otilde OE oe endash emdash quotedblleft quotedblright quoteleft quoteright divide lozenge ydieresis Ydieresis fraction currency guilsinglleft guilsinglright "
        + "fi fl daggerdbl periodcentered quotesinglbase quotedblbase perthousand Acircumflex Ecircumflex Aacute Edieresis Egrave Iacute Icircumflex Idieresis Igrave Oacute Ocircumflex apple Ograve Uacute Ucircumflex Ugrave dotlessi circumflex tilde macron breve dotaccent ring cedilla hungarumlaut ogonek caron "
        + "Lslash lslash Scaron scaron Zcaron zcaron brokenbar Eth eth Yacute yacute Thorn thorn minus multiply onesuperior twosuperior threesuperior onehalf onequarter threequarters franc Gbreve gbreve Idotaccent Scedilla scedilla Cacute cacute Ccaron ccaron dcroat").split(separator: " ").map(String.init)
    /// The letters of the first 128 glyphs and of those after them, as the Macintosh had them
    private static let letters: [UInt32] = [0, 0, 13] + Array(32...126) + "ÄÅÇÉÑÖÜáàâäãåçéèêëíìîïñóòôöõúùûü†°¢£§•¶ß®©™´¨≠ÆØ∞±≤≥¥µ∂∑∏π∫ªºΩæø¿¡¬√ƒ≈∆«»…\u{A0}ÀÃÕŒœ–—“”‘’÷◊ÿŸ⁄¤‹›ﬁﬂ‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔ\u{F8FF}ÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇŁłŠšŽž¦ÐðÝýÞþ−×¹²³½¼¾₣ĞğİŞşĆćČčđ".unicodeScalars.map(\.value)
    static let byLetter = Dictionary(zip(letters, old).dropFirst(3), uniquingKeysWith: { a, _ in a })
    static let byName = Dictionary(zip(old, letters).dropFirst(3), uniquingKeysWith: { a, _ in a })
    static func name(_ c: UInt32) -> String { byLetter[c] ?? (c < 0x10000 ? "uni" + hex(c, 4) : "u" + hex(c, 5)) }
    static func letter(_ n: String) -> UInt32? { byName[n] ?? (n.hasPrefix("uni") && n.count == 7 ? UInt32(n.dropFirst(3), radix: 16) : n.hasPrefix("u") && n.count > 4 ? UInt32(n.dropFirst(), radix: 16) : nil) }
    private static func hex(_ c: UInt32, _ n: Int) -> String { let s = String(c, radix: 16, uppercase: true); return String(repeating: "0", count: max(0, n - s.count)) + s }
}
extension CTFont {
    /// Its file, which those of the iPhone's don't have here.
    func needed(_ what: String) -> FontFile { guard let file else { unready("\(what) of the font \(names.postScript), which isn't here") }; return file }
}

public func CTFontGetGlyphCount(_ f: CTFont) -> CFIndex { f.needed("how many glyphs").count }
public func CTFontGetBoundingBox(_ f: CTFont) -> CGRect {
    let file = f.needed("the box"), k = f.size / CGFloat(file.unitsPerEm), r = file.box
    return CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k)
}
public func CTFontCopyNameForGlyph(_ f: CTFont, _ g: CGGlyph) -> CFString? {
    guard let file = f.file else { return GlyphNames.name(UInt32(g)) as CFString }
    guard Int(g) < file.count else { return nil }
    if let all = file.glyphNames() { return Int(g) < all.count ? all[Int(g)] as CFString : nil }
    return g == 0 ? ".notdef" as CFString : file.glyphs.filter { $0.value == g }.keys.min().map { GlyphNames.name($0) as CFString }
}
public func CTFontGetGlyphWithName(_ f: CTFont, _ name: CFString) -> CGGlyph {
    let n = name as String
    if let file = f.file, let all = file.glyphNames() { return CGGlyph(all.firstIndex(of: n) ?? 0) }
    guard let c = GlyphNames.letter(n) else { return 0 }
    return f.file == nil ? f.has(c) && c < 0x10000 ? CGGlyph(c) : 0 : f.glyph(c) ?? 0
}
public func CTFontHasTable(_ f: CTFont, _ tag: CTFontTableTag) -> Bool { f.needed("the tables").table(tag) != nil }
public func CTFontCopyAvailableTables(_ f: CTFont, _ options: CTFontTableOptions) -> CFArray? { f.needed("the tables").directory.map { NSNumber(value: $0.tag) } as NSArray as CFArray }
public func CTFontCopyTable(_ f: CTFont, _ tag: CTFontTableTag, _ options: CTFontTableOptions) -> CFData? { let file = f.needed("the tables"); return file.table(tag).map { Data(file.bytes[$0]) as CFData } }
public func CTFontCopyCharacterSet(_ f: CTFont) -> CFCharacterSet {
    var all = CharacterSet()
    if let file = f.file { for c in file.glyphs.keys { if let u = Unicode.Scalar(c) { all.insert(u) } } } else { for c in UInt32(32)..<0x3_0000 where !(0xD800..<0xE000).contains(c) && f.has(c) { all.insert(Unicode.Scalar(c)!) } }
    return all as CFCharacterSet
}
public func CTFontGetStringEncoding(_ f: CTFont) -> CFStringEncoding { CFStringBuiltInEncodings.macRoman.rawValue }
/// The languages whose letters it has: all that their own alphabets are made of.
public func CTFontCopySupportedLanguages(_ f: CTFont) -> CFArray {
    Locale.LanguageCode.isoLanguageCodes.map(\.identifier).filter { l in
        guard l.count == 2, let set = Locale(identifier: l).exemplarCharacterSet else { return false }
        return set.scalars.allSatisfy { f.has($0) }
    } as NSArray as CFArray
}
extension CharacterSet {
    /// Each of its letters up to the end of the first plane, where all alphabets are
    fileprivate var scalars: [UInt32] { (UInt32(33)..<0x1_0000).filter { Unicode.Scalar($0).map { contains($0) } ?? false } }
}
/// Its axes, each with its number, name and ends.
public func CTFontCopyVariationAxes(_ f: CTFont) -> CFArray? {
    guard let file = f.file else { return f.isSystem ? unready("the axes of the system's font") : nil }
    guard let at = file.tables["fvar"], !file.axes.isEmpty else { return nil }
    return file.axes.enumerated().map { i, a -> NSDictionary in
        let one = at + file.u16(at + 4) + i * file.u16(at + 10)
        return [kCTFontVariationAxisIdentifierKey: NSNumber(value: a.tag), kCTFontVariationAxisMinimumValueKey: a.min, kCTFontVariationAxisMaximumValueKey: a.max, kCTFontVariationAxisDefaultValueKey: a.usual, kCTFontVariationAxisNameKey: file.name(file.u16(one + 18)) ?? "", kCTFontVariationAxisHiddenKey: file.u16(one + 16) & 1 != 0]
    } as NSArray as CFArray
}
public func CTFontCopyFeatureSettings(_ f: CTFont) -> CFArray? { (f.descriptor.attributes[kCTFontFeatureSettingsAttribute] as? [Any]).flatMap { $0.isEmpty ? nil : $0 as NSArray as CFArray } }
public func CTFontCopyFeatures(_ f: CTFont) -> CFArray? { unready("the list of a font's features (CTFontCopyFeatures)") }
public func CTFontGetTypeID() -> CFTypeID { 260 }
/// No font that an app brings says where a caret stands in a ligature, and then Core Text asks nobody.
public func CTFontGetLigatureCaretPositions(_ f: CTFont, _ g: CGGlyph, _ out: UnsafeMutablePointer<CGFloat>?, _ most: CFIndex) -> CFIndex { 0 }
@discardableResult public func CTFontGetOpticalBoundsForGlyphs(_ f: CTFont, _ glyphs: UnsafePointer<CGGlyph>, _ out: UnsafeMutablePointer<CGRect>?, _ count: CFIndex, _ options: CFOptionFlags) -> CGRect {
    // As wide as the glyph goes on and as high as the line; only a table that hardly a font has moves the sides.
    var whole = CGRect.null
    for i in 0..<count { let r = CGRect(x: 0, y: -f.descentOfFile, width: f.advance(ofGlyph: glyphs[i]), height: f.ascentOfFile + f.descentOfFile); out?[i] = r; whole = whole.union(r) }
    return whole.isNull ? .zero : whole
}
/// Where a glyph is moved to if it is written downwards: its middle comes under the pen, and its top too.
public func CTFontGetVerticalTranslationsForGlyphs(_ f: CTFont, _ glyphs: UnsafePointer<CGGlyph>, _ out: UnsafeMutablePointer<CGSize>, _ count: CFIndex) {
    for i in 0..<count { out[i] = CGSize(width: -f.advance(ofGlyph: glyphs[i]) / 2, height: -f.ascentOfFile) }
}

// MARK: Made with more asked for

/// Nothing is switched on or fetched by itself here, so what an app doesn't want of that doesn't happen anyway.
public func CTFontCreateWithNameAndOptions(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ options: CTFontOptions) -> CTFont { CTFontCreateWithName(name, size, matrix) }
public func CTFontCreateWithFontDescriptorAndOptions(_ d: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ options: CTFontOptions) -> CTFont { CTFontCreateWithFontDescriptor(d, size, matrix) }
public func CTFontCreateForStringWithLanguage(_ f: CTFont, _ s: CFString, _ r: CFRange, _ language: CFString?) -> CTFont { CTFontCreateForString(f, s, r) }
extension CTFont {
    public convenience init(_ type: CTFontUIFontType, size: CGFloat, language: CFString? = nil) { let f = CTFontCreateUIFontForLanguage(type, size, language)!; self.init(f.descriptor, size: f.size, matrix: f.matrix) }
    public convenience init(_ name: CFString, size: CGFloat) { self.init(CTFontDescriptor([kCTFontNameAttribute: name]), size: size) }
    public convenience init(_ name: CFString, transform: CGAffineTransform) { self.init(CTFontDescriptor([kCTFontNameAttribute: name]), size: 1, matrix: transform) }
    public convenience init(_ d: CTFontDescriptor, transform: CGAffineTransform) { self.init(d, size: 1, matrix: transform) }
    public convenience init(font: CTFont, string: CFString, range: CFRange, language: CFString? = nil) { let f = CTFontCreateForStringWithLanguage(font, string, range, language); self.init(f.descriptor, size: f.size, matrix: f.matrix) }
}
public func CTFontGetUIFontType(_ f: CTFont) -> CTFontUIFontType { unready("which of the system's fonts one is (CTFontGetUIFontType)") }

public func CTFontDescriptorCreateCopyWithVariation(_ d: CTFontDescriptor, _ axis: CFNumber, _ value: CGFloat) -> CTFontDescriptor {
    let all = NSMutableDictionary(dictionary: d.attributes[kCTFontVariationAttribute] as? NSDictionary ?? [:])
    all[axis] = NSNumber(value: Double(value))
    return d.adding([kCTFontVariationAttribute: all])
}
/// One selector of a feature is on at a time; the last that was asked for wins.
public func CTFontDescriptorCreateCopyWithFeature(_ d: CTFontDescriptor, _ type: CFNumber, _ selector: CFNumber) -> CTFontDescriptor {
    d.adding([kCTFontFeatureSettingsAttribute: (d.attributes[kCTFontFeatureSettingsAttribute] as? [Any] ?? []) + [[kCTFontFeatureTypeIdentifierKey: type, kCTFontFeatureSelectorIdentifierKey: selector] as NSDictionary]])
}
public func CTFontDescriptorCreateCopyWithFamily(_ d: CTFontDescriptor, _ family: CFString) -> CTFontDescriptor? { let f = CTFontCreateCopyWithFamily(CTFont(d, size: 12), 0, nil, family); return f.map { CTFontCopyFontDescriptor($0) } }
public func CTFontDescriptorCopyLocalizedAttribute(_ d: CTFontDescriptor, _ key: CFString, _ language: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> CFTypeRef? {
    let all = [kCTFontNameAttribute: kCTFontPostScriptNameKey, kCTFontDisplayNameAttribute: kCTFontFullNameKey, kCTFontFamilyNameAttribute: kCTFontFamilyNameKey, kCTFontStyleNameAttribute: kCTFontStyleNameKey]
    guard let name = all[key] else { return CTFontDescriptorCopyAttribute(d, key) }
    return CTFontCopyLocalizedName(CTFont(d, size: 12), name, language)
}
public func CTFontDescriptorGetTypeID() -> CFTypeID { 261 }

// MARK: A glyph that stands for other letters

@_foreign public enum CTCharacterCollection: UInt16, Sendable { case identityMapping, adobeCNS1, adobeGB1, adobeJapan1, adobeJapan2, adobeKorea1 }
/// Which glyph is written for letters, whatever the font has for them by itself.
public final class CTGlyphInfo: _CTKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 262 }
    public var _values: AnyHashable? { [glyph, font, words, number, collection] as [AnyHashable?] }
    let glyph: CGGlyph, font: CTFont?, words: String, number: CGFontIndex, collection: CTCharacterCollection
    init(_ g: CGGlyph, _ f: CTFont?, _ s: String, _ n: CGFontIndex = 0, _ c: CTCharacterCollection = .identityMapping) { (glyph, font, words, number, collection) = (g, f, s, n, c) }
}
public func CTGlyphInfoCreateWithGlyph(_ g: CGGlyph, _ f: CTFont, _ s: CFString) -> CTGlyphInfo? { CTGlyphInfo(g, f, s as String) }
public func CTGlyphInfoCreateWithGlyphName(_ n: CFString, _ f: CTFont, _ s: CFString) -> CTGlyphInfo? { let g = CTFontGetGlyphWithName(f, n); return g == 0 ? nil : CTGlyphInfo(g, f, s as String) }
public func CTGlyphInfoCreateWithCharacterIdentifier(_ n: CGFontIndex, _ c: CTCharacterCollection, _ s: CFString) -> CTGlyphInfo? { CTGlyphInfo(0, nil, s as String, n, c) }
public func CTGlyphInfoGetGlyphName(_ i: CTGlyphInfo) -> CFString? { i.font.flatMap { CTFontCopyNameForGlyph($0, i.glyph) } }
public func CTGlyphInfoGetGlyph(_ i: CTGlyphInfo) -> CGGlyph { i.glyph }
public func CTGlyphInfoGetCharacterIdentifier(_ i: CTGlyphInfo) -> CGFontIndex { i.number }
public func CTGlyphInfoGetCharacterCollection(_ i: CTGlyphInfo) -> CTCharacterCollection { i.collection }
public func CTGlyphInfoGetTypeID() -> CFTypeID { 262 }
