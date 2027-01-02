import Foundation

/// A font that an iPhone has by name. Its measures are Apple's, as the simulator tells them (tools/faces.py); its letters are those of a
/// free font that looks like it, set as far apart as Apple's.
public final class Face: @unchecked Sendable {
    public let family: String, postScript: String, full: String, style: String
    /// Its units, and its heights as parts of its size.
    public let unitsPerEm: Int, up: CGFloat, down: CGFloat, lead: CGFloat, capitals: CGFloat, small: CGFloat, under: (position: CGFloat, thickness: CGFloat)
    /// How far it leans, in degrees: below zero to the right.
    public let angle: CGFloat
    public let weight: CGFloat, width: CGFloat, lean: CGFloat, traits: UInt32
    /// It is found by its name alone: no list has it.
    public let isHidden: Bool
    private let letters: Int, pairs: Int
    init(_ line: Substring) {
        let all = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init), n = all[4].split(separator: " ").map { Double($0) ?? 0 }
        (family, postScript, full, style) = (all[0], all[1], all[2], all[3])
        unitsPerEm = Int(n[0])
        (up, down, lead, capitals, small) = (n[1] / 1000, n[2] / 1000, n[3] / 1000, n[4] / 1000, n[5] / 1000)
        (angle, under, weight, width, lean) = (n[6], (n[7] / 1000, n[8] / 1000), n[9], n[10], n[11])
        traits = UInt32(max(0, n[12]))
        (letters, pairs, isHidden) = (Int(all[5]) ?? 0, Int(all[6]) ?? 0, all.count > 7)
    }
    public var isItalic: Bool { traits & 1 != 0 }
    /// Whether letters stay in pairs where only one of the two may be written as one with others: it is an old font, and knows nothing of that.
    var isOld: Bool { family == "Helvetica" }
    /// Whether it is a font of the writing that a letter is of, among those that aren't Latin, Greek or Cyrillic: then the letter stands as the font says.
    func writes(_ c: UInt32) -> Bool { writings.contains { $0.contains(c) } }
    private lazy var writings: [Range<UInt32>] = {
        let ideographs: [Range<UInt32>] = [0x2E80..<0x3130, 0x3190..<0xA000, 0xF900..<0xFB00, 0xFF00..<0xFFF0, 0x20000..<0x40000]
        for (start, all) in [("Hiragino", ideographs), ("PingFang", ideographs), ("Apple SD Gothic", ideographs + [0x1100..<0x1200, 0x3130..<0x3190, 0xAC00..<0xD7B0]), ("Arial Hebrew", [0x590..<0x600, 0xFB1D..<0xFB50]), ("Thonburi", [0xE00..<0xE80]), ("Lao ", [0xE80..<0xF00]),
            ("Kailasa", [0xF00..<0x1000]), ("Khmer", [0x1780..<0x1800, 0x19E0..<0x1A00]), ("Myanmar", [0x1000..<0x10A0]), ("Noto Serif Myanmar", [0x1000..<0x10A0]), ("Kefa", [0x1200..<0x13A0]), ("Devanagari", [0x900..<0x980]), ("Kohinoor Devanagari", [0x900..<0x980]), ("Kohinoor Bangla", [0x980..<0xA00]),
            ("Mukta Mahee", [0xA00..<0xA80]), ("Kohinoor Gujarati", [0xA80..<0xB00]), ("Noto Sans Oriya", [0xB00..<0xB80]), ("Tamil", [0xB80..<0xC00]), ("Kohinoor Telugu", [0xC00..<0xC80]), ("Noto Sans Kannada", [0xC80..<0xD00]), ("Malayalam", [0xD00..<0xD80]), ("Sinhala", [0xD80..<0xE00])] as [(String, [Range<UInt32>])] where family.hasPrefix(start) { return all }
        return ["Al Nile", "Damascus", "Farah", "Geeza Pro", "Mishafi", "Noto Nastaliq Urdu"].contains(family) ? [0x600..<0x700, 0x750..<0x780, 0x8A0..<0x900, 0xFB50..<0xFE00, 0xFE70..<0xFEFF] : []
    }()
    public var isWide: Bool { traits & 1024 != 0 }
    /// The four bits above say what kind of letters it has: up to 7 with serifs, but for 6.
    public var hasSerifs: Bool { (1...7).contains(traits >> 28) }
    /// How far the pen goes on after each letter that it has, as a part of its size.
    private lazy var wide: [UInt32: CGFloat] = {
        let data = [UInt8](Data(base64Encoded: FaceTables.wide[letters]) ?? Data()), count = FaceTables.bases.count
        var at = (count + 7) / 8, all = [UInt16](repeating: 0xFFFF, count: count)
        for i in 0..<count where data[i / 8] >> UInt8(i % 8) & 1 != 0 { all[i] = UInt16(data[at]) | UInt16(data[at + 1]) << 8; at += 2 }
        for i in 0..<count where data[i / 8] >> UInt8(i % 8) & 1 == 0 { all[i] = all[Int(FaceTables.bases[i])] }
        var out: [UInt32: CGFloat] = [:], i = 0
        for k in stride(from: 0, to: FaceTables.ranges.count, by: 2) { for c in FaceTables.ranges[k]..<FaceTables.ranges[k + 1] { if all[i] != 0xFFFF { out[c] = CGFloat(all[i]) / 16_384 }; i += 1 } }
        return out
    }()
    private lazy var near: [UInt32: CGFloat] = {
        let data = [UInt8](Data(base64Encoded: FaceTables.near[pairs]) ?? Data()), close = FaceTables.close
        // Helvetica's were made for a thousand units, and the rest was cut off when it got more.
        let cut = family == "Helvetica" ? CGFloat(unitsPerEm) : 0
        var out: [UInt32: CGFloat] = [:], at = 0
        while at + 1 < data.count {
            let a = UInt32(close[Int(data[at])]), n = Int(data[at + 1])
            at += 2
            for _ in 0..<n {
                var by = Int(Int8(bitPattern: data[at + 1]))
                let b = UInt32(close[Int(data[at])])
                at += 2
                if by == -128 { by = Int(Int16(bitPattern: UInt16(data[at]) | UInt16(data[at + 1]) << 8)); at += 2 }
                out[a << 16 | b] = cut > 0 ? (CGFloat(by) * cut / 1000).rounded(.towardZero) / cut : CGFloat(by) / 1000
            }
        }
        return out
    }()
    private let lock = NSLock()
    /// Nil for a letter that it lacks.
    func advance(_ c: UInt32) -> CGFloat? { lock.withLock { wide[c] ?? Blanks.place(c).flatMap { isWide ? wide[0x20] : Blanks.part($0, hasSerifs ? Blanks.serif : Blanks.plain) } } }
    func kern(_ a: UInt32, _ b: UInt32) -> CGFloat { a < 0x1_0000 && b < 0x1_0000 ? lock.withLock { near[a << 16 | b] ?? 0 } : 0 }
}

/// All of them, by each name they answer to.
public enum Faces {
    private static let all: [Face] = FaceTables.faces.split(separator: "\n").map { Face($0) }
    /// What fonts that aren't there any more find, and the names of families that mean another one than its usual font.
    private static let older = ["chalkboard se": "chalkboardse-light", "avenir next condensed": "avenirnextcondensed-italic", "hiragino sans": "hiraginosans-w4", "times": "times new roman", "times-roman": "timesnewromanpsmt", "times-bold": "timesnewromanps-boldmt", "times-italic": "timesnewromanps-italicmt", "times-bolditalic": "timesnewromanps-bolditalicmt",
                                "heiti sc": "pingfangsc-regular", "stheitisc-light": "pingfangsc-light", "stheitisc-medium": "pingfangsc-medium", "heiti tc": "pingfangtc-regular", "stheititc-light": "pingfangtc-light", "stheititc-medium": "pingfangtc-medium"]
    private static let byName: [String: Face] = {
        var out: [String: Face] = [:]
        for f in all { out[f.postScript.lowercased()] = f }
        for f in all where out[f.full.lowercased()] == nil { out[f.full.lowercased()] = f }
        for f in all where out[f.family.lowercased()] == nil { out[f.family.lowercased()] = usual(f.family) }
        for (old, new) in older { out[old] = out[new] }
        return out
    }()
    public static func named(_ name: String) -> Face? { byName[name.lowercased()] }
    /// A family by its own name.
    public static func family(_ name: String) -> Face? { usual(name) ?? (name == "Times" ? named("Times New Roman") : nil) }
    public static let families: [String] = Set(all.lazy.filter { !$0.isHidden }.map(\.family)).sorted { $0.lowercased() < $1.lowercased() }
    public static func members(of family: String) -> [Face] { all.filter { $0.family == family } }
    /// The one of a family that is meant where nothing else is said.
    public static func usual(_ family: String) -> Face? { members(of: family).min { far($0, 0) < far($1, 0) } }
    /// The one of a family that is nearest to a weight, with these traits.
    public static func like(_ f: Face, weight: CGFloat, traits: UInt32) -> Face? { members(of: f.family).filter { $0.traits & 0x61 == traits & 0x61 }.min { far($0, weight) < far($1, weight) } }
    /// The one that a description means: a narrow one is taken for a wide one only where that brings it much nearer to the weight.
    static func meant(_ f: Face, weight: CGFloat, traits: UInt32) -> Face? {
        let wide = traits & 0x60 != 0 ? traits & 0x60 : f.traits & 0x60
        func far(_ o: Face) -> CGFloat { Self.far(o, weight) + (o.traits & 1 == traits & 1 ? 0 : 10) + (o.traits & 0x60 == wide ? 0 : 0.15) }
        return members(of: f.family).min { far($0) < far($1) }
    }
    /// One that is called bold is, also where its numbers don't say so.
    private static func far(_ f: Face, _ weight: CGFloat) -> CGFloat { abs(f.weight - weight) + (f.style == "Bold" && f.traits & 2 == 0 ? 0.01 : 0) }
    /// The families that write what one lacks: of the same kind, or else any that has the letter.
    static func others(of f: Face?) -> [String] { [f?.isWide == true ? "Courier New" : f?.hasSerifs == true ? "Times New Roman" : "Helvetica", "Hiragino Sans", "PingFang SC", "Apple SD Gothic Neo", "Arial Hebrew", "Geeza Pro", "Zapf Dingbats"] }
    /// The one among those that has a letter.
    static func instead(of f: Face, _ c: UInt32) -> Face? {
        for name in others(of: f).prefix(2) {
            guard let one = usual(name), let it = meant(one, weight: f.weight, traits: f.traits & 1), it !== f, it.advance(c) != nil else { continue }
            return it
        }
        return nil
    }
}
extension CTFont {
    /// What it is called.
    public var names: (postScript: String, family: String, full: String, style: String) {
        if let file { return (file.postScript, file.family, file.full, file.subfamily) }
        if let lentName { let parts = lentName.split(separator: "-").map(String.init), style = parts.count > 1 ? parts[1] : "Regular"; return (lentName, parts[0], parts[0] + " " + style, style) }
        if let face { return (face.postScript, face.family, face.full, face.style) }
        return ownNames
    }
}
extension CTFontDescriptor {
    /// The one of a family by its style's name.
    public static let style: NSString = "NSFontFaceAttribute"
    /// What it is like, a bit for each: leaning, bold, and so on.
    public var signs: UInt32 {
        if let file { return file.signs }
        if let face { return face.traits }
        return ownSigns
    }
    /// The one of the same family that is like this. Nil where there is none.
    public func with(signs s: UInt32) -> CTFontDescriptor? {
        func one(_ name: String) -> CTFontDescriptor { CTFontDescriptor(attributes.filter { ![kCTFontTraitsAttribute, kCTFontFamilyNameAttribute, Self.style].contains($0.key) }).adding([kCTFontNameAttribute: name]) }
        if let face {
            // As heavy as the family's usual font or its bold one, however light or heavy this one is.
            return Faces.like(face, weight: s & 2 != 0 ? 0.4 : 0, traits: s).flatMap { $0.traits & 2 == s & 2 ? one($0.postScript) : nil }
        }
        guard let file else { return own(signs: s) }
        return FontShelf.like(file.family, weight: s & 2 != 0 ? 0.4 : 0, signs: s).flatMap { $0.signs & 3 == s & 3 ? one($0.postScript) : nil }
    }
    /// The fonts that it may mean, the best first.
    public var found: [CTFontDescriptor] {
        let named = name ?? "", all = FontShelf.named(named).map { [$0.postScript] } ?? Faces.named(named).map { $0.postScript.caseInsensitiveCompare(named) != .orderedSame && $0.family == named ? Faces.members(of: $0.family).map(\.postScript) : [$0.postScript] }
            ?? family.map { f in let own = FontShelf.members(of: f); return own.isEmpty ? (face.map { a in [a.postScript] + Faces.members(of: f).map(\.postScript).filter { $0 != a.postScript } } ?? []) : own } ?? []
        return all.map { CTFontDescriptor([kCTFontNameAttribute: $0]) }
    }
}

// MARK: What CoreText says of a font

nonisolated(unsafe) public let kCTFontFullNameKey = "CTFontFullName" as CFString, kCTFontFamilyNameKey = "CTFontFamilyName" as CFString, kCTFontSubFamilyNameKey = "CTFontSubFamilyName" as CFString, kCTFontStyleNameKey = "CTFontSubFamilyName" as CFString, kCTFontPostScriptNameKey = "CTFontPostScriptName" as CFString
nonisolated(unsafe) public let kCTFontWidthTrait = "NSCTFontProportionTrait" as CFString, kCTFontSlantTrait = "NSCTFontSlantTrait" as CFString, kCTFontStyleNameAttribute = "NSFontFaceAttribute" as CFString, kCTFontDisplayNameAttribute = "NSFontVisibleNameAttribute" as CFString
@_foreign public struct CTFontSymbolicTraits: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let traitItalic = Self(rawValue: 1), traitBold = Self(rawValue: 2), traitExpanded = Self(rawValue: 1 << 5), traitCondensed = Self(rawValue: 1 << 6), traitMonoSpace = Self(rawValue: 1 << 10), traitVertical = Self(rawValue: 1 << 11)
    public static let traitUIOptimized = Self(rawValue: 1 << 12), traitColorGlyphs = Self(rawValue: 1 << 13), traitComposite = Self(rawValue: 1 << 14), traitClassMask = Self(rawValue: 15 << 28)
    public static let italicTrait = traitItalic, boldTrait = traitBold, expandedTrait = traitExpanded, condensedTrait = traitCondensed, monoSpaceTrait = traitMonoSpace
}
public func CTFontCopyName(_ f: CTFont, _ key: CFString) -> CFString? {
    let n = f.names
    return ([kCTFontFullNameKey: n.full, kCTFontFamilyNameKey: n.family, kCTFontStyleNameKey: n.style, kCTFontPostScriptNameKey: n.postScript] as [NSString: String])[key].map { $0 as CFString }
        ?? [kCTFontCopyrightNameKey: 0, kCTFontUniqueNameKey: 3, kCTFontVersionNameKey: 5, kCTFontTrademarkNameKey: 7, kCTFontManufacturerNameKey: 8, kCTFontDesignerNameKey: 9, kCTFontDescriptionNameKey: 10, kCTFontVendorURLNameKey: 11,
            kCTFontDesignerURLNameKey: 12, kCTFontLicenseNameKey: 13, kCTFontLicenseURLNameKey: 14, kCTFontSampleTextNameKey: 19, kCTFontPostScriptCIDNameKey: 20][key].flatMap { f.file?.said[$0] }.map { $0 as CFString }
}
public func CTFontCopyDefaultCascadeListForLanguages(_ f: CTFont, _ languages: CFArray?) -> CFArray? { Faces.others(of: f.face).compactMap { Faces.usual($0) }.map { CTFontDescriptor([kCTFontNameAttribute: $0.postScript]) } as NSArray }
public func CTFontCopyDisplayName(_ f: CTFont) -> CFString { f.names.full as CFString }
public func CTFontCopyLocalizedName(_ f: CTFont, _ key: CFString, _ language: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> CFString? { CTFontCopyName(f, key) }
public func CTFontGetSymbolicTraits(_ f: CTFont) -> CTFontSymbolicTraits { CTFontSymbolicTraits(rawValue: f.signs) }
extension CTFont {
    /// What Core Text says of a font, which isn't all that its description says: the system's own are made of several.
    fileprivate var signs: UInt32 {
        if lentName == Writers.pictures { return 0xC000_2000 }
        guard isSystem else { return descriptor.signs }
        return (lentName == nil ? descriptor.signs : descriptor.signs & ~(1 << 10)) | 1 << 14 | (spread < 0 ? 1 << 15 : spread > 0 ? 1 << 16 : 0)
    }
}
public func CTFontCopyTraits(_ f: CTFont) -> CFDictionary { [kCTFontSymbolicTrait: f.signs, kCTFontWeightTrait: NSNumber(value: f.isSystem ? Double(Float(f.weight)) : Double(f.weight)), kCTFontWidthTrait: f.width, kCTFontSlantTrait: f.face?.lean ?? (f.descriptor.signs & 1 != 0 ? 0.07 : 0)] as [NSString: Any] as CFDictionary }
public func CTFontGetUnitsPerEm(_ f: CTFont) -> UInt32 { UInt32(f.file?.unitsPerEm ?? f.face?.unitsPerEm ?? 2048) }
public func CTFontGetSlantAngle(_ f: CTFont) -> CGFloat { f.file.map { CGFloat($0.italicAngle) } ?? f.face?.angle ?? (f.descriptor.signs & 1 != 0 ? -10 : 0) }
public func CTFontCreateCopyWithSymbolicTraits(_ f: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ traits: CTFontSymbolicTraits, _ mask: CTFontSymbolicTraits) -> CTFont? {
    f.descriptor.with(signs: f.descriptor.signs & ~mask.rawValue | traits.rawValue & mask.rawValue).map { CTFont($0, size: size == 0 ? f.size : size, matrix: matrix?.pointee ?? f.matrix) }
}
public func CTFontCreateCopyWithFamily(_ f: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ family: CFString) -> CTFont? {
    let d = CTFontDescriptor([kCTFontFamilyNameAttribute: family, kCTFontTraitsAttribute: [kCTFontWeightTrait: f.weight, kCTFontSymbolicTrait: f.descriptor.signs] as [NSString: Any]])
    return d.found.isEmpty ? nil : CTFont(d, size: size == 0 ? f.size : size, matrix: matrix?.pointee ?? f.matrix)
}
public func CTFontDescriptorCreateMatchingFontDescriptors(_ d: CTFontDescriptor, _ keys: CFSet?) -> CFArray? { let all = d.found; return all.isEmpty ? nil : all as NSArray as CFArray }
public func CTFontDescriptorCreateMatchingFontDescriptor(_ d: CTFontDescriptor, _ keys: CFSet?) -> CTFontDescriptor? { d.found.first }
public func CTFontDescriptorCreateCopyWithSymbolicTraits(_ d: CTFontDescriptor, _ traits: CTFontSymbolicTraits, _ mask: CTFontSymbolicTraits) -> CTFontDescriptor? { d.with(signs: d.signs & ~mask.rawValue | traits.rawValue & mask.rawValue) }
public func CTFontManagerCopyAvailableFontFamilyNames() -> CFArray { Set(FontShelf.families + Faces.families).sorted() as NSArray as CFArray }
public func CTFontManagerCopyAvailablePostScriptNames() -> CFArray { (FontShelf.families.flatMap(FontShelf.members) + Faces.families.flatMap { Faces.members(of: $0).map(\.postScript) }) as NSArray as CFArray }
