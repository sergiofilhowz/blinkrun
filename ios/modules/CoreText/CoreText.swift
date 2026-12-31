import CoreGraphics

nonisolated(unsafe) public let kCTFontNameAttribute = "NSFontNameAttribute" as CFString, kCTFontFamilyNameAttribute = "NSFontFamilyAttribute" as CFString, kCTFontSizeAttribute = "NSFontSizeAttribute" as CFString
nonisolated(unsafe) public let kCTFontVariationAttribute = "NSCTFontVariationAttribute" as CFString, kCTFontCascadeListAttribute = "NSCTFontCascadeListAttribute" as CFString, kCTFontTraitsAttribute = "NSCTFontTraitsAttribute" as CFString
nonisolated(unsafe) public let kCTFontFeatureSettingsAttribute = "NSCTFontFeatureSettingsAttribute" as CFString, kCTFontOpenTypeFeatureTag = "CTFeatureOpenTypeTag" as CFString, kCTFontOpenTypeFeatureValue = "CTFeatureOpenTypeValue" as CFString
nonisolated(unsafe) public let kCTFontFeatureTypeIdentifierKey = "CTFeatureTypeIdentifier" as CFString, kCTFontFeatureSelectorIdentifierKey = "CTFeatureSelectorIdentifier" as CFString
nonisolated(unsafe) public let kCTFontMatrixAttribute = "NSCTFontMatrixAttribute" as CFString, kCTFontWeightTrait = "NSCTFontWeightTrait" as CFString, kCTFontSymbolicTrait = "NSCTFontSymbolicTrait" as CFString

public enum CTFontOrientation: UInt32, Sendable { case `default`, horizontal, vertical }
public enum CTFontManagerScope: UInt32, Sendable { case none, process, persistent, session }
public enum CTFontManagerError: Int, Sendable { case fileNotFound = 101, insufficientPermissions, unrecognizedFormat, invalidFontData, alreadyRegistered, exceededResourceLimit, assetNotFound, notRegistered = 201, inUse, systemRequired }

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
public func CTFontCopyVariation(_ f: CTFont) -> CFDictionary? { f.descriptor.attributes[kCTFontVariationAttribute].map { $0 as! NSDictionary } }
public func CTFontGetSize(_ f: CTFont) -> CGFloat { f.size }
public func CTFontGetAscent(_ f: CTFont) -> CGFloat { f.ascentOfFile }
public func CTFontGetDescent(_ f: CTFont) -> CGFloat { f.descentOfFile }
public func CTFontGetLeading(_ f: CTFont) -> CGFloat { f.leadingOfFile }
public func CTFontGetXHeight(_ f: CTFont) -> CGFloat { f.xHeightOfFile }
public func CTFontGetCapHeight(_ f: CTFont) -> CGFloat { f.capHeightOfFile }
public func CTFontGetMatrix(_ f: CTFont) -> CGAffineTransform { f.matrix }

public func CTFontCreateForString(_ f: CTFont, _ s: CFString, _ r: CFRange) -> CTFont { unready() }
@discardableResult public func CTFontGetGlyphsForCharacters(_ f: CTFont, _ letters: UnsafePointer<UniChar>, _ out: UnsafeMutablePointer<CGGlyph>, _ count: Int) -> Bool { unready() }
@discardableResult public func CTFontGetBoundingRectsForGlyphs(_ f: CTFont, _ way: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ out: UnsafeMutablePointer<CGRect>?, _ count: Int) -> CGRect { unready() }
@discardableResult public func CTFontGetAdvancesForGlyphs(_ f: CTFont, _ way: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ out: UnsafeMutablePointer<CGSize>?, _ count: Int) -> Double { unready() }
public func CTFontCreatePathForGlyph(_ f: CTFont, _ glyph: CGGlyph, _ t: UnsafePointer<CGAffineTransform>?) -> CGPath? { unready() }
public func CTFontDrawGlyphs(_ f: CTFont, _ glyphs: UnsafePointer<CGGlyph>, _ at: UnsafePointer<CGPoint>, _ count: Int, _ ctx: CGContext) { ctx.add(.glyphs(Array(UnsafeBufferPointer(start: glyphs, count: count)), Array(UnsafeBufferPointer(start: at, count: count)), font: f)) }
public typealias UniChar = UInt16

public final class CTLine: @unchecked Sendable { public let text: NSAttributedString; init(_ text: NSAttributedString) { self.text = text } }
public final class CTRun: @unchecked Sendable { init() {} }
public func CTLineCreateWithAttributedString(_ s: NSAttributedString) -> CTLine { CTLine(s) }
public func CTLineGetGlyphRuns(_ l: CTLine) -> CFArray { unready() }
public func CTLineDraw(_ l: CTLine, _ ctx: CGContext) { unready() }
public func CTLineGetTypographicBounds(_ l: CTLine, _ a: UnsafeMutablePointer<CGFloat>?, _ d: UnsafeMutablePointer<CGFloat>?, _ g: UnsafeMutablePointer<CGFloat>?) -> Double { unready() }
public func CTRunGetGlyphCount(_ r: CTRun) -> Int { unready() }
public func CTRunGetGlyphs(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGGlyph>) { unready() }

public func CTFontGetUnderlineThickness(_ f: CTFont) -> CGFloat { unready("the underline of a font") }
public func CTFontGetUnderlinePosition(_ f: CTFont) -> CGFloat { unready("the underline of a font") }
public struct CTRunStatus: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let rightToLeft = Self(rawValue: 1), nonMonotonic = Self(rawValue: 2), hasNonIdentityMatrix = Self(rawValue: 4) }
public func CTRunGetStatus(_ r: CTRun) -> CTRunStatus { unready("the glyphs of a line") }
public func CTRunGetAttributes(_ r: CTRun) -> CFDictionary { unready("the glyphs of a line") }
public func CTRunGetStringIndices(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CFIndex>) { unready("the glyphs of a line") as Void }
public func CTRunGetPositions(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGPoint>) { unready("the glyphs of a line") as Void }
public func CTRunGetAdvances(_ r: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGSize>) { unready("the glyphs of a line") as Void }
public func CTRunDraw(_ r: CTRun, _ ctx: CGContext, _ range: CFRange) { unready("the glyphs of a line") as Void }
public final class CTTypesetter: @unchecked Sendable { let text: NSAttributedString; init(_ t: NSAttributedString) { text = t } }
public func CTTypesetterCreateWithAttributedString(_ s: NSAttributedString) -> CTTypesetter { CTTypesetter(s) }
public func CTTypesetterCreateLine(_ t: CTTypesetter, _ r: CFRange) -> CTLine { CTLine(t.text.attributedSubstring(from: NSRange(location: r.location, length: r.length))) }
public enum CTWritingDirection: Int8, Sendable { case natural = -1, leftToRight, rightToLeft }
public enum CTParagraphStyleSpecifier: UInt32, Sendable { case alignment, firstLineHeadIndent, headIndent, tailIndent, tabStops, defaultTabInterval, lineBreakMode, lineHeightMultiple, maximumLineHeight, minimumLineHeight, lineSpacing, paragraphSpacing, paragraphSpacingBefore, baseWritingDirection }
public struct CTParagraphStyleSetting { public var spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer; public init(spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer) { (self.spec, self.valueSize, self.value) = (spec, valueSize, value) } }
public final class CTParagraphStyle: @unchecked Sendable { public let settings: [CTParagraphStyleSpecifier: Data]; init(_ s: [CTParagraphStyleSpecifier: Data]) { settings = s } }
public func CTParagraphStyleCreate(_ s: UnsafePointer<CTParagraphStyleSetting>?, _ n: Int) -> CTParagraphStyle { CTParagraphStyle(Dictionary(UnsafeBufferPointer(start: s, count: n).map { ($0.spec, Data(bytes: $0.value, count: $0.valueSize)) }) { $1 }) }
nonisolated(unsafe) public let kCTFontAttributeName = "NSFont" as CFString, kCTParagraphStyleAttributeName = "NSParagraphStyle" as CFString, kCTLigatureAttributeName = "NSLigature" as CFString, kCTForegroundColorAttributeName = "CTForegroundColor" as CFString, kCTWritingDirectionAttributeName = "NSWritingDirection" as CFString, kCTKernAttributeName = "NSKern" as CFString
