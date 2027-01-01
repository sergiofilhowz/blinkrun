import CoreGraphics
import Foundation

// A font without a size, as Core Graphics has it: a file that an app opens by itself, or one of those it registered.

public typealias CGFontIndex = UInt16
public final class CGFont: Hashable, @unchecked Sendable {
    let file: FontFile?, name: String
    public init?(_ p: CGDataProvider) { guard let d = p.data, let f = FontFile(d as Data) else { return nil }; (file, name) = (f, f.postScript) }
    /// Any name that isn't an app's own is one of the phone's, whose files aren't here.
    public init?(_ n: CFString) { file = FontShelf.named(n as String); name = file?.postScript ?? n as String }
    init(_ f: FontFile?, _ n: String) { (file, name) = (f, n) }
    public static func == (a: CGFont, b: CGFont) -> Bool { a === b || a.name == b.name && a.file === b.file }
    public func hash(into h: inout Hasher) { h.combine(name) }
    private func needed(_ what: String) -> FontFile { guard let file else { unready("\(what) of the font \(name)") }; return file }

    public var postScriptName: CFString? { name as CFString }
    public var fullName: CFString? { (file?.full ?? name) as CFString }
    public var unitsPerEm: Int32 { Int32(file?.unitsPerEm ?? 2048) }
    public var numberOfGlyphs: Int { let f = needed("how many glyphs"); return f.tables["maxp"].map { Int(f.bytes[$0 + 4]) << 8 | Int(f.bytes[$0 + 5]) } ?? 0 }
    public var ascent: Int32 { Int32(needed("the ascent").ascent) }
    public var descent: Int32 { Int32(needed("the descent").descent) }
    public var leading: Int32 { Int32(needed("the leading").lineGap) }
    public var capHeight: Int32 { Int32(needed("the height of capitals").capHeight) }
    public var xHeight: Int32 { Int32(needed("the height of an x").xHeight) }
    public var italicAngle: CGFloat { needed("the angle").italicAngle }
    public var stemV: CGFloat { 0 }
    public var fontBBox: CGRect {
        let f = needed("the box")
        guard let h = f.tables["head"] else { return .zero }
        func i16(_ at: Int) -> CGFloat { CGFloat(Int16(bitPattern: UInt16(f.bytes[h + at]) << 8 | UInt16(f.bytes[h + at + 1]))) }
        return CGRect(x: i16(36), y: i16(38), width: i16(40) - i16(36), height: i16(42) - i16(38))
    }
    /// The font as large as its own grid, so that what is measured are its units.
    private func sized() -> CTFont { CTFontCreateWithGraphicsFont(self, CGFloat(unitsPerEm), nil, nil) }
    public func getGlyphAdvances(glyphs: UnsafePointer<CGGlyph>, count: Int, advances: UnsafeMutablePointer<Int32>) -> Bool { let f = sized(); for i in 0..<count { advances[i] = Int32(f.advance(ofGlyph: glyphs[i]).rounded()) }; return true }
    public func getGlyphBBoxes(glyphs: UnsafePointer<CGGlyph>, count: Int, bboxes: UnsafeMutablePointer<CGRect>) -> Bool { CTFontGetBoundingRectsForGlyphs(sized(), .default, glyphs, bboxes, count); return true }
    /// By the names of the letters, which most files have no other for.
    public func getGlyphWithGlyphName(name n: CFString) -> CGGlyph { let n = n as String; guard n.unicodeScalars.count == 1 || n == "space", let g = needed("the names of glyphs").glyphs[n == "space" ? 32 : n.unicodeScalars.first!.value] else { unready("the glyph named \(n)") }; return g }
    public var tableTags: CFArray? { needed("the tables").tables.keys.sorted().map { $0.utf8.reduce(UInt32(0)) { $0 << 8 | UInt32($1) } } as CFArray }
    public func table(for tag: UInt32) -> CFData? {
        let f = needed("the tables"), n = (f.bytes[4], f.bytes[5])
        for i in 0..<(Int(n.0) << 8 | Int(n.1)) {
            func u32(_ at: Int) -> Int { (0..<4).reduce(0) { $0 << 8 | Int(f.bytes[at + $1]) } }
            let at = 12 + 16 * i
            if u32(at) == Int(tag) { let from = u32(at + 8); return Data(f.bytes[from..<min(f.bytes.count, from + u32(at + 12))]) as CFData }
        }
        return nil
    }
}
extension CGContext {
    public func setFont(_ f: CGFont) { font.font = f }
    public func showGlyphs(_ g: [CGGlyph], at p: [CGPoint]) {
        guard let f = font.font as? CGFont, font.size != 0 else { return }
        add(.glyphs(g, p, font: CTFontCreateWithGraphicsFont(f, font.size, nil, nil)))
    }
}
public func CTFontCreateWithGraphicsFont(_ f: CGFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ d: CTFontDescriptor?) -> CTFont {
    if let file = f.file { FontShelf.hold(file) }
    let own = CTFontDescriptor([kCTFontNameAttribute: f.name])
    return CTFont(d.map { own.adding($0.attributes) } ?? own, size: size, matrix: matrix?.pointee ?? .identity)
}
public func CTFontCopyGraphicsFont(_ f: CTFont, _ d: UnsafeMutablePointer<Unmanaged<CTFontDescriptor>?>?) -> CGFont { CGFont(f.file, f.file?.postScript ?? f.descriptor.name ?? ".SFUI-Regular") }
private func say(_ e: CTFontManagerError, _ to: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { to?.pointee = .passRetained(NSError(domain: "com.apple.CoreText.CTFontManagerErrorDomain", code: e.rawValue)); return false }
public func CTFontManagerRegisterGraphicsFont(_ f: CGFont, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { guard let file = f.file else { return say(.alreadyRegistered, error) }; return FontShelf.add(file).map { say($0, error) } ?? true }
public func CTFontManagerUnregisterGraphicsFont(_ f: CGFont, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { guard let file = f.file, FontShelf.remove(file) else { return say(.notRegistered, error) }; return true }
