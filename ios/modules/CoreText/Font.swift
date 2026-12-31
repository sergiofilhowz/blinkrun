@_exported import CoreGraphics

/// A font file's own words: its names and its vertical measures. The shapes and widths of its letters aren't read yet.
public final class FontFile: @unchecked Sendable {
    public let family: String, subfamily: String, postScript: String, full: String
    public let unitsPerEm: Int, ascent: Int, descent: Int, lineGap: Int, xHeight: Int, capHeight: Int, italicAngle: Double
    /// The axes that can be changed: each one's tag, with its smallest, usual and largest value.
    public let axes: [(tag: UInt32, min: Double, usual: Double, max: Double)]

    public init?(_ data: Data) {
        let bytes = [UInt8](data)
        func u16(_ at: Int) -> Int { at + 1 < bytes.count ? Int(bytes[at]) << 8 | Int(bytes[at + 1]) : 0 }
        func i16(_ at: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(at))) }
        func u32(_ at: Int) -> Int { u16(at) << 16 | u16(at + 2) }
        func fixed(_ at: Int) -> Double { Double(Int32(truncatingIfNeeded: u32(at))) / 65_536 }
        guard [0x0001_0000, 0x4F54_544F, 0x7472_7565].contains(u32(0)) else { return nil }
        var tables: [String: Int] = [:]
        for i in 0..<u16(4) { let at = 12 + 16 * i; if at + 16 <= bytes.count { tables[String(decoding: bytes[at..<at + 4], as: UTF8.self)] = u32(at + 8) } }
        guard let head = tables["head"], let hhea = tables["hhea"], let name = tables["name"] else { return nil }
        var names: [Int: String] = [:]
        for i in 0..<u16(name + 2) {
            let at = name + 6 + 12 * i, from = name + u16(name + 4) + u16(at + 10), count = u16(at + 8), platform = u16(at)
            guard from + count <= bytes.count, platform == 3 && u16(at + 4) == 0x409 || platform == 1 && names[u16(at + 6)] == nil else { continue }
            names[u16(at + 6)] = platform == 3 ? String(decoding: stride(from: from, to: from + count - 1, by: 2).map { UInt16(u16($0)) }, as: UTF16.self) : String(decoding: bytes[from..<from + count], as: UTF8.self)
        }
        family = names[16] ?? names[1] ?? ""
        subfamily = names[17] ?? names[2] ?? ""
        (full, postScript) = (names[4] ?? family, names[6] ?? family)
        unitsPerEm = max(1, u16(head + 18))
        let os2 = tables["OS/2"], typo = os2.map { u16($0 + 62) & 0x80 != 0 } ?? false
        (ascent, descent, lineGap) = typo ? (i16(os2! + 68), i16(os2! + 70), i16(os2! + 72)) : (i16(hhea + 4), i16(hhea + 6), i16(hhea + 8))
        xHeight = os2.map { u16($0) >= 2 ? i16($0 + 86) : 0 } ?? 0
        capHeight = os2.map { u16($0) >= 2 ? i16($0 + 88) : 0 } ?? 0
        italicAngle = tables["post"].map { fixed($0 + 4) } ?? 0
        axes = tables["fvar"].map { at in (0..<u16(at + 8)).map { let a = at + u16(at + 4) + $0 * u16(at + 10); return (UInt32(u32(a)), fixed(a + 4), fixed(a + 8), fixed(a + 12)) } } ?? []
    }
}

/// The fonts an app registered, by each name they answer to.
public enum FontShelf {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var files: [String: FontFile] = [:]
    nonisolated(unsafe) private static var urls: Set<URL> = []
    static func add(_ url: URL) -> CTFontManagerError? {
        guard let data = try? Data(contentsOf: url) else { return .fileNotFound }
        guard let file = FontFile(data) else { return .unrecognizedFormat }
        return lock.withLock {
            guard urls.insert(url.standardizedFileURL).inserted else { return .alreadyRegistered }
            for name in [file.postScript, file.full, file.family] where files[name] == nil { files[name] = file }
            return nil
        }
    }
    static func remove(_ url: URL) { lock.withLock { _ = urls.remove(url.standardizedFileURL) } }
    public static func named(_ name: String) -> FontFile? { lock.withLock { files[name] } }
    public static var families: [String] { lock.withLock { Set(files.values.map(\.family)).sorted() } }
    public static func members(of family: String) -> [String] { lock.withLock { Set(files.values.filter { $0.family == family }.map(\.postScript)).sorted() } }
}

/// A font at a size. UIKit's `UIFont` is this same class: on an iPhone each is taken for the other.
public final class CTFont: NSObject, NSSecureCoding, @unchecked Sendable {
    public let descriptor: CTFontDescriptor, size: CGFloat, matrix: CGAffineTransform
    /// Nil for the system's own font, which isn't on this machine.
    public let file: FontFile?
    public init(_ descriptor: CTFontDescriptor, size: CGFloat, matrix: CGAffineTransform = .identity) {
        (self.descriptor, self.size, self.matrix) = (descriptor, size == 0 ? descriptor.size ?? 12 : size, matrix)
        file = descriptor.name.flatMap(FontShelf.named) ?? descriptor.family.flatMap(FontShelf.named)
    }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { unready("encoding a font") }
    public init?(coder: NSCoder) { unready("decoding a font") }
    public override func isEqual(_ other: Any?) -> Bool { (other as? CTFont).map { $0.descriptor == descriptor && $0.size == size && $0.matrix == matrix } ?? false }
    public override var hash: Int { var h = Hasher(); h.combine(descriptor); h.combine(size); return h.finalize() }
    public func needed(_ what: String) -> FontFile {
        guard let file else { unready("\(what) of the font \(descriptor.name ?? descriptor.family ?? "of the system")") }
        return file
    }
    func scaled(_ units: Int, _ file: FontFile) -> CGFloat { CGFloat(units) * size / CGFloat(file.unitsPerEm) }
    public var ascentOfFile: CGFloat { let f = needed("the ascent"); return scaled(f.ascent, f) }
    public var descentOfFile: CGFloat { let f = needed("the descent"); return -scaled(f.descent, f) }
    public var leadingOfFile: CGFloat { let f = needed("the leading"); return scaled(f.lineGap, f) }
    public var xHeightOfFile: CGFloat { let f = needed("the x-height"); return scaled(f.xHeight, f) }
    public var capHeightOfFile: CGFloat { let f = needed("the cap height"); return scaled(f.capHeight, f) }
}

public final class CTFontDescriptor: NSObject, NSSecureCoding, @unchecked Sendable {
    public let attributes: [NSString: Any]
    public init(_ attributes: [NSString: Any]) { self.attributes = attributes }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { unready("encoding a font") }
    public init?(coder: NSCoder) { unready("decoding a font") }
    public var name: String? { attributes[kCTFontNameAttribute] as? String }
    public var family: String? { attributes[kCTFontFamilyNameAttribute] as? String }
    public var size: CGFloat? { (attributes[kCTFontSizeAttribute] as? NSNumber).map { CGFloat($0.doubleValue) } }
    public func adding(_ more: [NSString: Any]) -> CTFontDescriptor { CTFontDescriptor(attributes.merging(more) { $1 }) }
    public override func isEqual(_ other: Any?) -> Bool { (other as? CTFontDescriptor).map { ($0.attributes as NSDictionary).isEqual(attributes as NSDictionary) } ?? false }
    public override var hash: Int { Set(attributes.keys).hashValue ^ (name ?? family ?? "").hashValue }
}
