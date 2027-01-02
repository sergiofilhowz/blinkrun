@_exported import CoreGraphics

/// A font file's own words: its names, its vertical measures and how wide its letters are (`FontCut`). Their shapes are Kova's business.
public final class FontFile: @unchecked Sendable {
    public let family: String, subfamily: String, postScript: String, full: String
    public let unitsPerEm: Int, ascent: Int, descent: Int, lineGap: Int, xHeight: Int, capHeight: Int, italicAngle: Double
    /// All that it says of itself, by the numbers that font files have for it
    let said: [Int: String]
    /// The axes that can be changed: each one's tag, with its smallest, usual and largest value.
    public let axes: [(tag: UInt32, min: Double, usual: Double, max: Double)], axisNames: [String]
    /// The glyph of each letter, and how wide each glyph is.
    public let glyphs: [UInt32: UInt16], widths: [UInt16]
    let bytes: [UInt8], tables: [String: Int], lock = NSLock()
    var cuts: [[Double]: FontCut] = [:], swaps: [String: [[UInt16: UInt16]]] = [:], joins: [String: Set<UInt16>] = [:]

    public init?(_ data: Data) {
        let bytes = [UInt8](data)
        func u16(_ at: Int) -> Int { at + 1 < bytes.count ? Int(bytes[at]) << 8 | Int(bytes[at + 1]) : 0 }
        func i16(_ at: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(at))) }
        func u32(_ at: Int) -> Int { u16(at) << 16 | u16(at + 2) }
        func fixed(_ at: Int) -> Double { Double(Int32(truncatingIfNeeded: u32(at))) / 65_536 }
        guard [0x0001_0000, 0x4F54_544F, 0x7472_7565].contains(u32(0)) else { return nil }
        var tables: [String: Int] = [:]
        for i in 0..<u16(4) { let at = 12 + 16 * i; if at + 16 <= bytes.count { tables[String(decoding: bytes[at..<at + 4], as: UTF8.self)] = u32(at + 8) } }
        (self.bytes, self.tables) = (bytes, tables)
        guard let head = tables["head"], let hhea = tables["hhea"], let name = tables["name"] else { return nil }
        var names: [Int: String] = [:]
        // American English of Windows comes first, then the Mac's, and then what there is.
        var ranks: [Int: Int] = [:]
        for i in 0..<u16(name + 2) {
            let at = name + 6 + 12 * i, from = name + u16(name + 4) + u16(at + 10), count = u16(at + 8), (platform, encoding, tongue, what) = (u16(at), u16(at + 2), u16(at + 4), u16(at + 6))
            let isWide = platform == 3 || platform == 0, rank = platform == 3 ? (tongue == 0x409 ? 4 : tongue & 0x3FF == 9 ? 3 : 1) : platform == 0 ? 2 : encoding == 0 ? (tongue == 0 ? 3 : 0) : -1
            guard from + count <= bytes.count, rank >= 0, rank > ranks[what] ?? -1 else { continue }
            ranks[what] = rank
            names[what] = isWide ? String(decoding: stride(from: from, to: from + count - 1, by: 2).map { UInt16(u16($0)) }, as: UTF16.self) : String(data: Data(bytes[from..<from + count]), encoding: .macOSRoman) ?? ""
        }
        said = names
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
        axisNames = tables["fvar"].map { at in (0..<u16(at + 8)).map { let a = at + u16(at + 4) + $0 * u16(at + 10); return names[u16(a + 18)] ?? String(decoding: bytes[a..<(a + 4)], as: UTF8.self) } } ?? []
        var glyphs: [UInt32: UInt16] = [:]
        if let cmap = tables["cmap"] {
            let all = (0..<u16(cmap + 2)).map { cmap + u32(cmap + 8 + 8 * $0) }
            if let at = all.first(where: { u16($0) == 12 }) {
                for i in 0..<u32(at + 12) { let g = at + 16 + 12 * i, from = u32(g), to = u32(g + 4); if from <= to, to - from < 0x11_0000 { for c in from...to { glyphs[UInt32(c)] = UInt16(truncatingIfNeeded: u32(g + 8) + c - from) } } }
            } else if let at = all.first(where: { u16($0) == 4 }) {
                let n = u16(at + 6) / 2, ends = at + 14, starts = ends + 2 * n + 2, deltas = starts + 2 * n, offsets = deltas + 2 * n
                for i in 0..<n where u16(starts + 2 * i) <= u16(ends + 2 * i) {
                    for c in u16(starts + 2 * i)...u16(ends + 2 * i) where c != 0xFFFF {
                        let off = u16(offsets + 2 * i), g = off == 0 ? c : u16(offsets + 2 * i + off + 2 * (c - u16(starts + 2 * i)))
                        if g != 0 { glyphs[UInt32(c)] = UInt16(truncatingIfNeeded: g + u16(deltas + 2 * i)) }
                    }
                }
            }
        }
        self.glyphs = glyphs
        let long = u16(hhea + 34)
        widths = tables["hmtx"].map { at in (0..<long).map { UInt16(u16(at + 4 * $0)) } } ?? []
    }
}

extension FontFile {
    /// The fonts of a file: one, or those of a collection (.ttc), each with its tables in a file of its own.
    static func all(in data: Data) -> [FontFile] {
        let b = [UInt8](data)
        func u32(_ at: Int) -> Int { at + 3 < b.count ? Int(b[at]) << 24 | Int(b[at + 1]) << 16 | Int(b[at + 2]) << 8 | Int(b[at + 3]) : 0 }
        guard u32(0) == 0x7474_6366 else { return FontFile(data).map { [$0] } ?? [] }
        return (0..<min(u32(8), 256)).compactMap { n in
            let from = u32(12 + 4 * n), count = u32(from + 4) >> 16, head = from + 12
            guard from > 0, head + 16 * count <= b.count else { return nil }
            var out = Array(b[from..<head + 16 * count])
            for i in 0..<count {
                let (at, size) = (u32(head + 16 * i + 8), u32(head + 16 * i + 12)), to = out.count
                guard at + size <= b.count else { return nil }
                for k in 0..<4 { out[12 + 16 * i + 8 + k] = UInt8(to >> (24 - 8 * k) & 255) }
                out += b[at..<at + size]
                out += [UInt8](repeating: 0, count: (4 - size % 4) % 4)
            }
            return FontFile(Data(out))
        }
    }
    /// How heavy it says to be, as traits count it
    var weight: CGFloat { tables["OS/2"].map { CTFont.weight(css: $0 + 5 < bytes.count ? CGFloat(Int(bytes[$0 + 4]) << 8 + Int(bytes[$0 + 5])) : 400) } ?? 0 }
    /// Whether it is bold (2) and whether it leans (1), by what it calls itself
    var signs: UInt32 { let s = subfamily.lowercased(); return (s.contains("bold") ? 2 : 0) | (s.contains("italic") || s.contains("oblique") ? 1 : 0) }
}

/// The fonts an app registered, by each name they answer to: the one for programs, the whole one, and that of their family.
public enum FontShelf {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var files: [String: FontFile] = [:], whole: [String: FontFile] = [:], kin: [String: [FontFile]] = [:]
    /// Where each was registered from, and whether apps may have it.
    nonisolated(unsafe) private static var places: [URL: (files: [FontFile], on: Bool)] = [:]
    /// Those that the app says it has (UIAppFonts) are there before its first line runs. They aren't counted as registered, and stay.
    private static let own: Void = {
        let b = Bundle.main
        for one in b.object(forInfoDictionaryKey: "UIAppFonts") as? [String] ?? [] { let u = b.bundleURL.appendingPathComponent(one); if put(u, enabled: true) == nil { listed.insert(u.standardizedFileURL) } }
    }()
    nonisolated(unsafe) private static var listed: Set<URL> = []
    static func add(_ url: URL, enabled: Bool = true) -> CTFontManagerError? { _ = own; return put(url, enabled: enabled) }
    private static func put(_ url: URL, enabled: Bool) -> CTFontManagerError? {
        guard let data = try? Data(contentsOf: url) else { return .fileNotFound }
        let all = FontFile.all(in: data)
        guard !all.isEmpty else { return .unrecognizedFormat }
        return lock.withLock {
            guard places[url.standardizedFileURL] == nil else { return .alreadyRegistered }
            places[url.standardizedFileURL] = (all, enabled)
            if enabled { for f in all { name(f) } }
            return nil
        }
    }
    /// By its names: the whole one as it is written, the others in large letters or small ones. Of two with one name the first has it.
    private static func name(_ f: FontFile) {
        if files[f.postScript.lowercased()] == nil { files[f.postScript.lowercased()] = f }
        if whole[f.full] == nil { whole[f.full] = f }
        kin[f.family.lowercased(), default: []].append(f)
    }
    private static func forget(_ f: FontFile) -> Bool {
        let was = files.count
        files = files.filter { $0.value !== f }
        whole = whole.filter { $0.value !== f }
        for (k, v) in kin where v.contains(where: { $0 === f }) { let rest = v.filter { $0 !== f }; kin[k] = rest.isEmpty ? nil : rest }
        return files.count != was
    }
    static func registered(_ on: Bool) -> [(URL, FontFile)] { _ = own; return lock.withLock { places.filter { $0.value.on == on && !listed.contains($0.key) }.flatMap { p in p.value.files.map { (p.key, $0) } }.sorted { $0.0.path < $1.0.path } } }
    static func place(_ f: FontFile) -> URL? { lock.withLock { places.first { $0.value.files.contains { $0 === f } }?.key } }
    /// One that an app opened by itself: it answers to its names like the others.
    static func add(_ f: FontFile) -> CTFontManagerError? {
        _ = own
        return lock.withLock {
            if files[f.postScript.lowercased()] != nil { return .alreadyRegistered }
            name(f)
            return nil
        }
    }
    static func remove(_ f: FontFile) -> Bool { lock.withLock { files[f.postScript.lowercased()].map(forget) ?? false } }
    /// Those that nobody registered: only who has the font itself finds them.
    nonisolated(unsafe) private static var loose: [String: FontFile] = [:]
    static func hold(_ f: FontFile) { lock.withLock { if files[f.postScript.lowercased()] !== f { loose[f.postScript] = f } } }
    static func held(_ name: String) -> FontFile? { named(name) ?? lock.withLock { loose[name] } }
    static func remove(_ url: URL) -> Bool {
        _ = own
        return lock.withLock {
            guard !listed.contains(url.standardizedFileURL), let was = places.removeValue(forKey: url.standardizedFileURL)?.files else { return false }
            for f in was { _ = forget(f) }
            return true
        }
    }
    public static func named(_ name: String) -> FontFile? {
        _ = own
        let n = name.lowercased()
        return lock.withLock { files[n] ?? whole[name] } ?? like(name, weight: 0, signs: 0)
    }
    /// The one of a family that is nearest to a weight, upright or leaning.
    static func like(_ family: String, weight: CGFloat, signs: UInt32) -> FontFile? {
        _ = own
        func far(_ f: FontFile) -> CGFloat { abs(f.weight - weight) + (f.signs & 1 == signs & 1 ? 0 : 10) }
        return lock.withLock { kin[family.lowercased()]?.min { far($0) < far($1) } }
    }
    public static var families: [String] { _ = own; return lock.withLock { kin.values.compactMap { $0.first?.family }.sorted() } }
    /// The light ones first, and of one weight the upright one.
    public static func members(of family: String) -> [String] {
        _ = own
        var seen: Set<String> = []
        func place(_ f: FontFile) -> CGFloat { f.weight + (f.signs & 1 == 1 ? 0.01 : 0) }
        return lock.withLock { kin[family.lowercased()] ?? [] }.sorted { (place($0), $0.postScript) < (place($1), $1.postScript) }.map(\.postScript).filter { seen.insert($0).inserted }
    }
}

/// How wide the letters of the system's font are, for the pages of WebKit
@_spi(Modules) public enum SystemLetters {
    public static var ranges: [UInt32] { Letters.ranges }
    public static var widths: [UInt16] { Letters.system }
    /// At every quarter of a point, where what comes to a letter is known.
    public static var sizes: [(size: CGFloat, large: CGFloat, more: CGFloat)] { (stride(from: 6, to: 40, by: 0.25) + [40, 44, 48, 60, 72, 80, 96, 120]).map { let p = Letters.placed($0, Letters.systemSizes); return ($0, p.large, p.more) } }
    public static var pairs: [UInt32: [Int16]] { Pairs.system.latin.mapValues { Array($0.prefix(4)) }.merging([0x2C_0020, 0x2E_0020].map { ($0, [0, -100, 0, -120]) }) { a, _ in a } }
}

/// A font at a size. UIKit's `UIFont` is this same class: on an iPhone each is taken for the other.
public final class CTFont: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public private(set) var descriptor: CTFontDescriptor
    public let size: CGFloat, matrix: CGAffineTransform
    /// Nil for the iPhone's own fonts, which aren't on this machine.
    public let file: FontFile?
    /// Which of those that it has by name this is. Nil for the system's.
    public let face: Face?
    /// Whether it is the font that the system writes with.
    public var isSystem: Bool { file == nil && face == nil }
    /// What words are written with that have no font.
    public static let bare = CTFont(CTFontDescriptor([kCTFontNameAttribute: "Helvetica"]), size: 12)
    public init(_ descriptor: CTFontDescriptor, size: CGFloat, matrix: CGAffineTransform = .identity) {
        (self.descriptor, self.size, self.matrix) = (descriptor.sizeless, size == 0 ? descriptor.size ?? 12 : size, matrix.isIdentity ? descriptor.matrix ?? matrix : matrix)
        file = descriptor.file
        face = file == nil ? descriptor.face : nil
        // It says what it found, whatever was asked for.
        if let name = file?.postScript ?? face?.postScript { self.descriptor = self.descriptor.named(name) } else if descriptor.name != nil || descriptor.family != nil { self.descriptor = self.descriptor.nameless }
    }
    /// `UIFont(name: "Mine", size: 17) ?? UIFont()`: a font whose letters have no size
    public override init() { (descriptor, size, matrix, file, face) = (CTFontDescriptor([:]), 0, .identity, nil, nil) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) {
        coder.encode(names.postScript, forKey: "UIFontName")
        coder.encode(Double(size), forKey: "UIFontPointSize")
        coder.encode(descriptor, forKey: "UIFontDescriptor")
        if !matrix.isIdentity { coder.encode([matrix.a, matrix.b, matrix.c, matrix.d, matrix.tx, matrix.ty].map { Double($0) }, forKey: "UIFontMatrix") }
    }
    public convenience init?(coder: NSCoder) {
        guard let d = coder.decodeObject(of: [CTFontDescriptor.self], forKey: "UIFontDescriptor") as? CTFontDescriptor ?? (coder.decodeObject(forKey: "UIFontName") as? String).map({ CTFontDescriptor([kCTFontNameAttribute: $0]) }) else { return nil }
        let m = coder.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "UIFontMatrix") as? [Double] ?? []
        self.init(d, size: CGFloat(coder.decodeDouble(forKey: "UIFontPointSize")), matrix: m.count == 6 ? CGAffineTransform(a: m[0], b: m[1], c: m[2], d: m[3], tx: m[4], ty: m[5]) : .identity)
    }
    public override func isEqual(_ other: Any?) -> Bool { (other as? CTFont).map { $0.descriptor == descriptor && $0.size == size && $0.matrix == matrix } ?? false }
    public override var hash: Int { var h = Hasher(); h.combine(descriptor); h.combine(size); return h.finalize() }
    public override var description: String {
        let s = descriptor.signs, c = Int((size * 100).rounded())
        return "<UICTFont: 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> font-family: \"\(isSystem && descriptor.style != nil ? descriptor.use! : names.postScript)\"; font-weight: \(s & 2 != 0 ? "bold" : "normal"); font-style: \(s & 1 != 0 ? "italic" : "normal"); font-size: \(c / 100).\(c % 100 < 10 ? "0" : "")\(c % 100)pt"
    }
    /// The heights of the iPhone's own fonts, which are numbers that anybody may measure: in 2048ths of the size.
    private func scaled(_ system: Int, _ own: KeyPath<Face, CGFloat>, _ of: (FontFile) -> Int) -> CGFloat {
        if let face { return face[keyPath: own] * size }
        return file.map { CGFloat(of($0)) * size / CGFloat($0.unitsPerEm) } ?? CGFloat(system) * size / 2048
    }
    /// As its file says it, and with what the app's language needs.
    var bare: (up: CGFloat, down: CGFloat) { (scaled(1950, \.up) { $0.ascent }, scaled(494, \.down) { -$0.descent }) }
    public lazy var ascentOfFile: CGFloat = bare.up + roomOfApp().up
    /// Of these Core Text says that they stand lower than UIKit does, and its frames and text layers put them lower still: 15 and 5 hundredths of their height.
    private var isOld: Bool { face.map { ["Helvetica", "Courier", "Times"].contains($0.family) } ?? false }
    public var ascentOfCore: CGFloat { face?.family == "Helvetica" ? ascentOfFile - (ascentOfFile + descentOfFile) * 15 / 115 : ascentOfFile }
    public var ascentOfFrames: CGFloat { isOld ? ascentOfCore + (ascentOfCore + descentOfFile) / 5 : ascentOfFile }
    public lazy var descentOfFile: CGFloat = bare.down + roomOfApp().down
    /// The room between two lines. A font of the system has none, but for those of a text style and those that are told how much.
    public lazy var leadingOfFile: CGFloat = isSystem ? number(descriptor.attributes[Self.leadingKey]).map { CGFloat($0) * size + nearer } ?? ownLeading : scaled(0, \.lead) { $0.lineGap }
    /// How high and how low letters stand that the iPhone takes from another font, and the room under them, in parts of their size: the system's
    /// own fonts have some for them, and those with a name others. Nothing where they stand as this font's own do.
    private func lent(_ c: UInt32) -> (up: CGFloat, down: CGFloat, lead: CGFloat)? {
        let own = isSystem, same = (up: CGFloat(1950) / 2048, down: CGFloat(494) / 2048, lead: CGFloat(0))
        switch c {
        case 0x530..<0x590, 0x10A0..<0x1100, 0x3000..<0x3100: return own ? same : nil
        case 0x590..<0x600, 0xFB1D..<0xFB50: return !own ? (0.73, 0.3353, 0) : system == .mono ? (0.83252, 0.30029, 0) : same
        case 0x600..<0x700, 0x750..<0x780, 0x8A0..<0x900, 0xFB50..<0xFE00, 0xFE70..<0xFEFF: return !own ? (0.8953, 0.3312, 0.1359) : system == .mono ? (0.83252, 0.30029, 0) : (1.001, 0.2412, size == 17 ? 0.0684 : 0)
        case 0x900..<0xD80: return own ? (1.083, 0.451, 0) : c < 0x980 ? (1.05, 0.35, 0.1) : nil
        case 0xD80..<0xE00: return (1.0264, 0.3154, 0.1265)
        case 0xE00..<0xE80: return (1.08171, 0.22806, 0.06678)
        case 0xE80..<0xF00: return (1.002, 0.3154, 0)
        case 0xF00..<0x1000: return (0.84417, 0.44971, 0)
        case 0x1000..<0x10A0: return (1.324, 0.86, 0)
        case 0x1100..<0x1200, 0x3130..<0x3190, 0xAC00..<0xD7B0: return own ? (0.86, 0.14, 0.03) : (0.9, 0.3, 0)
        case 0x1200..<0x13A0: return (0.98, 0.22, 0)
        case 0x16A0..<0x1700: return (0.6666, 0.25, 0.0834)
        case 0x1780..<0x1800: return (1.1201, 0.6802, 0.1855)
        case 0x3400..<0xA000, 0xF900..<0xFB00, 0x20000..<0x40000: return !own ? (1.06, 0.34, 0) : size >= 20 ? (0.86, 0.14, 0) : same
        case 0x2190..<0x2200, 0x2460..<0x2500: return own ? nil : (0.88, 0.12, 0.5)
        case 0x2713: return own ? nil : (0.8141, 0.1765, 0)
        default: return isPicture(c) ? own ? (0.9525, 0.24125, 0) : (1.2059, 0.3771, 0) : nil
        }
    }
    /// How high and how low these letters stand in a line, the room under them, and how low a line is with both, where this font was asked for or stands in for that one.
    @_spi(Modules) public func heights(of letters: some Sequence<UInt32>, up: CGFloat, for asked: CTFont? = nil) -> (up: CGFloat, down: CGFloat, lead: CGFloat, low: CGFloat) {
        var out: (up: CGFloat, down: CGFloat, lead: CGFloat, low: CGFloat)?
        for c in letters where !Self.isUnseen(c) && c & 0xFC00 != 0xDC00 {
            let of = asked ?? self, one = c < 0x590 ? nil : of.face?.writes(c) == true ? (of.ascentOfFile, of.descentOfFile, of.leadingOfFile) : of.lent(c).map { ($0.up * size, $0.down * size, $0.lead * size) }, (u, d, l) = one ?? (up, descentOfFile, leadingOfFile)
            out = out.map { (max($0.up, u), max($0.down, d), max($0.lead, l), max($0.low, d + l)) } ?? (u, d, l, d + l)
        }
        return out ?? (up, descentOfFile, leadingOfFile, descentOfFile + leadingOfFile)
    }
    public static let leadingKey: NSString = "NSCTFontLeadingAttribute"
    /// Whether it is that of a text style, as `.body` is.
    public var isOfStyle: Bool { descriptor.style != nil || descriptor.attributes[Self.leadingKey] != nil }
    /// The style of text whose sizes it follows, how large it is in the usual one, and how large it gets at most
    @_spi(Modules) public var grows: (style: String, from: CGFloat, most: CGFloat)?
    public var xHeightOfFile: CGFloat {
        if let file { return CGFloat(file.xHeight) * size / CGFloat(file.unitsPerEm) }
        if let face { return face.small * size }
        let w = place.light == 1 ? place.between : 0
        switch system {
        case .mono: return size * (1083 + 30 * min(1, w / 0.767)) / 2048
        case .serif: return size * (Self.between(size, [(11, 1001), (17, 955), (28, 866), (48, 722)]) + Self.between(size, [(11, 41), (17, 78), (28, 154), (48, 277)]) * w) / 2048
        default: return size * ((1078 + 46 * w) * (1 - lent.large) + (1040 + 64 * w) * lent.large) / 2048
        }
    }
    public var capHeightOfFile: CGFloat { scaled(system == .serif ? 1444 : 1443, \.capitals) { $0.capHeight } }

    /// Which of the system's own fonts it is, by the name that UIKit gives it.
    public enum System: UInt32, Sendable { case usual = 1, mono, rounded, serif }
    public lazy var system: System = descriptor.own?.design ?? .usual
    public var isMono: Bool { face?.isWide ?? (file == nil && system == .mono) }
    /// One of the system's whose letters lean
    lazy var leans = isSystem && descriptor.ownSigns & 1 != 0
    /// As the traits say it: 0 is regular and 0.4 bold.
    public lazy var weight: CGFloat = {
        let w = face?.weight ?? file?.weight ?? descriptor.ownWeight
        // There are no slanted letters with serifs between regular and semibold.
        return system == .serif && leans && CTFontDescriptor.weights[CTFontDescriptor.near(w)].name == "Medium" ? 0 : w
    }()
    /// How much wider its letters are than usual, a share of them as the traits say it
    public lazy var width: CGFloat = face?.width ?? (isSystem ? descriptor.ownWidth : 0)
    /// The same as style sheets count it, from 100 to 900 with 400 for regular.
    public static func weight(css w: CGFloat) -> CGFloat { between(w, [(100, -0.8), (200, -0.6), (300, -0.4), (400, 0), (500, 0.23), (600, 0.3), (700, 0.4), (800, 0.56), (900, 0.62)]) }
    public var cssWeight: CGFloat { Self.between(weight, [(-0.8, 100), (-0.6, 200), (-0.4, 300), (0, 400), (0.23, 500), (0.3, 600), (0.4, 700), (0.56, 800), (0.62, 900)]) }
    public static func between(_ x: CGFloat, _ all: [(CGFloat, CGFloat)]) -> CGFloat {
        guard x > all[0].0 else { return all[0].1 }
        for i in 1..<all.count where x <= all[i].0 { let (a, b) = (all[i - 1], all[i]); return a.1 + (b.1 - a.1) * (x - a.0) / (b.0 - a.0) }
        return all[all.count - 1].1
    }
    /// Where among the tables of widths this font is: `light` and `light + 1` by weight, and by size how much of the large letters and what comes to each.
    lazy var place = placed(width: 0)
    /// The same for what other fonts write. The letters with serifs go on changing past the large ones and the small ones, which those don't: what a capital gains by it stays.
    lazy var lent: (large: CGFloat, more: CGFloat) = { let l = max(0, min(1, place.large)); return (l, place.more - 35.2 * (place.large - l)) }()
    /// Letters of another width are heavier at the same weight.
    lazy var widePlace = placed(width: width)
    private func placed(width: CGFloat) -> (light: Int, between: CGFloat, large: CGFloat, more: CGFloat) {
        // The letters with serifs have nothing lighter than regular.
        let w = system == .serif ? Self.between(weight, [(0, 1), (0.23, 1.1806), (0.3, 1.3144), (0.4, Self.serifBold), (0.56, 1.766), (0.62, 2)]) : Self.between(weight, width != 0 ? [(-0.8, 0), (-0.6, 0.216), (-0.4, 0.659), (0, 1), (0.23, 1.235), (0.3, 1.407), (0.4, 1.593), (0.56, 1.81), (0.62, 2)] : [(-0.8, 0), (-0.6, 0.216), (-0.4, 0.659), (0, 1), (0.23, 1.183), (0.3, 1.317), (0.4, 1.5), (0.56, 1.767), (0.62, 2)])
        let sizes = system == .serif ? Letters.serifSizes : system == .rounded ? Letters.roundedSizes : Letters.systemSizes
        let i = w >= 1 ? 1 : 0
        let (large, more) = Letters.placed(size, sizes)
        return (i, w - CGFloat(i), large, more)
    }
    lazy var cut: FontCut? = file.map { f in f.cut((descriptor.attributes[kCTFontVariationAttribute] as? NSDictionary).map { d in Dictionary(uniqueKeysWithValues: d.compactMap { k, v in (k as? AnyHashable).map { ($0, v) } }) } ?? descriptor.attributes[kCTFontVariationAttribute] as? [AnyHashable: Any], size: size) }
    /// Whether all digits are as wide as each other.
    lazy var hasEvenDigits = features.contains("tnum")
    /// The features that somebody turned on, by their four letters.
    private lazy var features: [String] = said.filter { $0.value != 0 }.map(\.tag)
    /// The same with those turned off, as numbers.
    lazy var wishes: [(tag: UInt32, value: UInt32)] = said.map { ($0.tag.utf8.reduce(0) { $0 << 8 | UInt32($1) }, $0.value) }
    /// The letters that may look otherwise because of those beside them.
    lazy var joiners: Set<UInt16> = {
        guard let file else { return [] }
        let all = file.joining(["liga", "clig", "calt", "rlig"].filter { tag in !said.contains { $0.tag == tag && $0.value == 0 } }, asked: features)
        return all.isEmpty ? [] : Set(file.glyphs.filter { all.contains($0.value) && $0.key < 0x1_0000 }.map { UInt16($0.key) })
    }()
    private lazy var said: [(tag: String, value: UInt32)] = {
        var on: [(tag: String, value: UInt32)] = []
        for one in descriptor.attributes[kCTFontFeatureSettingsAttribute] as? [[AnyHashable: Any]] ?? [] {
            func value(_ k: CFString) -> Any? { one[AnyHashable(k as NSString)] ?? one[AnyHashable(k as String)] }
            let n = number(value(kCTFontOpenTypeFeatureValue)).map { UInt32(max(0, $0)) }, kind = number(value(kCTFontFeatureTypeIdentifierKey)), which = number(value(kCTFontFeatureSelectorIdentifierKey))
            if let tag = value(kCTFontOpenTypeFeatureTag) as? String ?? (value(kCTFontOpenTypeFeatureTag) as? NSString).map({ $0 as String }) { on.append((tag, n ?? 1)) }
            else if let kind, let which { on += Feature.tags(Int(kind), Int(which)) }
        }
        return on
    }()
    /// Whether its file has other forms of its letters for a feature, by its four letters
    public func has(feature tag: String) -> Bool { file?.others([tag]).isEmpty == false }
    public var evenDigits: Bool { lock.withLock { features.contains("tnum") } }
    private lazy var swaps: [[UInt16: UInt16]] = features.isEmpty ? [] : file?.others(features) ?? []
    /// The glyph for a letter, or the one that a feature has in its place.
    func glyph(_ c: UInt32) -> UInt16? {
        guard let file, var g = file.glyphs[c] else { return nil }
        for one in swaps { if let other = one[g] { g = other } }
        return g
    }
    /// The name of the font that it stands for, in a run of letters that the system's own lacks.
    var lentName: String?
    /// What has the letters that this one lacks.
    var fallback: CTFont?, others: [String: CTFont] = [:]
    lazy var rest: [CTFont] = (descriptor.attributes[kCTFontCascadeListAttribute] as? [CTFontDescriptor] ?? []).map { CTFont($0, size: size) }
    /// Whether letters stay in pairs where only one of the two may be written as one with others: Helvetica is an old font, and knows nothing of that.
    public var staysInPairs: Bool { face?.family == "Helvetica" }
    /// How much farther than its width the pen goes after a letter, for the one that comes next.
    public func kern(_ a: UInt32, _ b: UInt32) -> CGFloat {
        if a == UInt32(Self.raised) || b == UInt32(Self.raised) { return kernRaised(a, b) }
        if a >= 0x530, b >= 0x20, !(0x590..<0x600).contains(a), let w = beside(a, b) { return w }
        if let face { return face.kern(a, b) * size }
        if file == nil {
            if width != 0 { return widerKern(a, b) * size }
            guard system != .mono, a < 0x1_0000, b < 0x1_0000 else { return 0 }
            // Digits of one width are in no pairs, so that they stay in their columns.
            if hasEvenDigits, (0x30...0x39).contains(a) || (0x30...0x39).contains(b) { return 0 }
            // How much of it is large and how much bold; the looks of a table are regular and bold, and of each the small one comes first. Heavier letters go on as
            // the bold ones began, up to twice as far. The large pairs with serifs are those at 34 points.
            let p = place, serif = system == .serif, w = max(0, min(serif ? 1 : 2, (p.light == 1 ? p.between : p.between - 1) / 0.5)), l = serif ? p.large / 1.5172 : p.large, leaning = slant != matrix.c
            // The lightest letters have pairs of their own; those with serifs have none that are lighter than regular.
            let thin = p.light == 0 && !serif ? 1 - p.between : 0
            func part(_ k: Int) -> CGFloat { (k & 1 == 0 ? 1 - l : l) * (k < 2 ? 1 - w - thin : k < 4 ? w : thin) }
            if (0x5BE..<0x5F5).contains(a) || (0x5BE..<0x5F5).contains(b) { return (system == .rounded ? Pairs.hebrewRounded(a, b) { _ in 1 } : serif ? 0 : Pairs.hebrew(a, b) { ($0 & 1 == 0 ? 1 - l : l) * ($0 < 2 ? 1 - min(1, w) : min(1, w)) }) * size / 2048 }
            // A blank is nearer to the point or the comma before it, which the tables have no room for, but not where letters lean.
            if b == 0x20, a == 0x2C || a == 0x2E || a == 0x2026 { return serif || leaning ? 0 : -(system == .rounded ? 100 + 93 * thin : l * (100 + 20 * w + 92.5 * thin)) * size / 2048 }
            if system == .rounded { return Pairs.rounded(a, b) { $0 == 0 ? 1 - w - thin : $0 == 1 ? w : thin } * size / 2048 }
            return (serif ? Pairs.serif : leaning ? Pairs.leaning : Pairs.system)(a, b, part) * size / 2048
        }
        guard let file, let (g, h, cut) = lock.withLock({ () -> (UInt16, UInt16, FontCut)? in guard let g = glyph(a), let h = glyph(b), let cut else { return nil }; return (g, h, cut) }) else { return 0 }
        return CGFloat(cut.kern(g, h)) * size / CGFloat(file.unitsPerEm)
    }
    /// Letters that this font hasn't are the same in all that lack them.
    private func beside(_ a: UInt32, _ b: UInt32, _ sign: UInt32 = 0) -> CGFloat? {
        guard a < 0x1AB0, b < 0x1AB0, !isMono, file?.glyphs[a] == nil, face?.advance(a) == nil else { return nil }
        // An Armenian accent stands over the vowel before it, and takes no room of its own.
        if b == 0x55B || b == 0x55C || b == 0x55E { return [0x561, 0x565, 0x567, 0x568, 0x56B, 0x578, 0x582, 0x585].contains(a < 0x561 ? a + 0x30 : a) ? -advance(b) : a == 0x587 && b == 0x55B ? size * -600 / 2048 : 0 }
        if a >= 0x660, a < 0x700, let w = Scripts.pair(a, b, large: arabic.large, bold: arabicBolder) { return hasEvenDigits ? 0 : w * size / 2048 }
        return Beside.width(a, b, sign: sign, bold: bolder(b)) * size / 2048
    }
    /// How much of the bold letters is in those that come from elsewhere.
    var larger: CGFloat { lent.large }
    var bolder: CGFloat { (place.light == 1 ? place.between : 0) / (system == .serif ? 0.3253 : 0.317) }
    /// The same for a letter of a script whose fonts are regular or bold and nothing between: Sinhala, Burmese, Khmer.
    func bolder(_ c: UInt32) -> CGFloat { (0xD80..<0xE00).contains(c) || (0x1000..<0x10A0).contains(c) || (0x1780..<0x1800).contains(c) ? bolder < 0.3 ? 0 : 1 : bolder }
    /// How much farther the pen goes after a consonant that a sign makes one of with the one before it; nothing if the two don't join. `joiner` is what stands after the
    /// sign, if it says how it is to be written.
    public func joint(_ a: UInt32, _ sign: UInt32, _ b: UInt32, joiner: UInt32 = 0) -> CGFloat {
        guard sign >= 0x94D, Beside.signs.contains(sign) || sign == 0xDCA else { return 0 }
        if joiner == 0x200C || isMono { return 0 }
        // Sinhala joins only what a joiner tells it to. Burmese writes a final nga over what comes after it, and Malayalam a letter that has no vowel over its rra.
        if sign == 0xDCA { return joiner != 0x200D ? 0 : b == 0xDBB ? -advance(b) : b == 0xDBA ? size * -173 / 2048 : a == 0xD9A && b == 0xDC2 ? size * -410 / 2048 : 0 }
        if sign == 0x1039, a == 0x103A { return -advance(0x1004) }
        if sign == 0xD4D, a == 0xD7B { return b == 0xD31 ? size * -1138 / 2048 : 0 }
        if joiner == 0x200D { return Beside.half(a, sign, bold: bolder(a)) * size / 2048 }
        guard let w = beside(a, b, sign), w != 0 else { return 0 }
        // One letter has one letter's space beside it.
        if Self.standsApart(b) { return w - apart * size / 2048 }
        guard let near = Scripts.width(b, large: 0, bold: 0), near.own, let far = Scripts.width(b, large: lent.large, bold: 0) else { return w }
        return w - (far.width - near.width + lent.more) * size / 2048
    }
    private var known: [UInt32: CGFloat] = [:]
    private let lock = NSLock()
    /// Whether it writes what an app's own font lacks: squares and emoji have other widths there than among the system's letters.
    public internal(set) var isForeign = false
    var hasSerifs = false
    /// How far the pen goes on for an emoji, and how far from it the picture is.
    lazy var picture = picture(!isSystem || isForeign)
    private func picture(_ other: Bool) -> (advance: CGFloat, from: CGFloat) {
        let all = Signs.pictures, k = all.firstIndex { $0.size >= size } ?? all.count - 1, b = all[k], a = b.size == size || k == 0 || size > b.size ? b : all[k - 1]
        // In whole points at the sizes that were measured; those beyond them keep what the last has for its size.
        guard a.size != b.size else { let s = size / b.size, w = (other ? b.other : b.system) * s; return (size < b.size ? w.rounded(.down) : w, (other ? b.fromOther : b.from) * s) }
        let t = (size - a.size) / (b.size - a.size)
        return other ? ((a.other + (b.other - a.other) * t).rounded(.up), a.fromOther + (b.fromOther - a.fromOther) * t) : ((a.system + (b.system - a.system) * t).rounded(.up), a.from + (b.from - a.from) * t)
    }
    /// Where an emoji's picture is, y up.
    var pictureBox: CGRect {
        let side = size < 16 ? size * 1.25 : max(size, 12 + size / 2)
        return CGRect(x: picture.from, y: size < 16 ? size * -0.275 : min(0.1 * size - 6, size * -0.15), width: side, height: side)
    }
    /// A part of the size that is measured for some sizes.
    private func part(_ all: [(size: CGFloat, part: CGFloat)]) -> CGFloat {
        guard isSystem, !isForeign else { return 1 }
        let k = all.firstIndex { $0.size >= size } ?? all.count - 1
        return k == 0 || size >= all[k].size ? all[k].part : all[k - 1].part + (all[k].part - all[k - 1].part) * (size - all[k - 1].size) / (all[k].size - all[k - 1].size)
    }
    /// Whether a letter is an emoji wherever nothing else is said of it.
    @_spi(Modules) public func isPicture(_ c: UInt32) -> Bool {
        if c >= 0x2000, let w = Written.all[c] { return w.pictures & 1 << stance.rawValue != 0 }
        if (0x1F000..<0x20000).contains(c) { return !Scripts.has(c) }
        guard c >= Signs.first, c < 0x2C00, glyph(c) == nil, system != .serif || !Scripts.has(c, .serif) else { return false }
        return (isMono ? Signs.mono : Signs.signs)[Int(c - Signs.first)] == Signs.emoji
    }
    /// Whether a letter is an emoji where `next` comes after it, which may say so or the other thing.
    @_spi(Modules) public func isPicture(_ c: UInt32, then next: UInt32) -> Bool { next == 0xFE0F && Self.mayBePicture(c) || isPicture(c) && (next != 0xFE0E || Written.all[c] == nil) }
    /// How wide an emoji is that is to be a letter.
    func written(_ c: UInt32) -> CGFloat? { Written.all[c].map { $0.widths[stance.rawValue] }.map { $0 == 2030 ? size * part(Signs.squares) : $0 * size / 2048 } }
    private var stance: Written.Place { isForeign || !isSystem ? .other : system == .serif ? .serif : isMono ? .mono : .usual }
    /// How far the pen goes on for a letter that another follows: a sign may be said to be a picture, or none.
    public func advance(_ letter: UInt32, then next: UInt32) -> CGFloat {
        guard next == 0xFE0F ? Self.mayBePicture(letter) : next == 0xFE0E && isPicture(letter) else { return advance(letter) }
        return lock.withLock { next == 0xFE0E ? written(letter) ?? picture.advance : picture.advance }
    }
    /// How far the pen goes on for a letter.
    public func advance(_ letter: UInt32) -> CGFloat { lock.withLock { if let w = known[letter] { return w }; let c = letter == UInt32(Self.raised) ? 0x3A : letter, w = (freshAdvance(c) + leaningSerif(c)) * matrix.a; known[letter] = w; return w } }
    /// Whether a letter is a picture where it is told to be one: digits and some signs are, others take no notice.
    static func mayBePicture(_ c: UInt32) -> Bool { c > 0x20 && UnicodeScalar(c)?.properties.isEmoji == true }
    /// What only says something of the letters around it: joiners, soft hyphens, marks of direction. No font shows it.
    @_spi(Modules) public static func isUnseen(_ c: UInt32) -> Bool { c == 0xAD || c == 0x34F || c == 0x61C || c == 0x115F || c == 0x1160 || c == 0x3164 || c == 0xFFA0 || (0x180B...0x180D).contains(c) || c == 0x180F || c >= 0x200B && ((0x200B...0x200F).contains(c) || (0x202A...0x202E).contains(c) || (0x2060...0x206F).contains(c) || (0xFE00...0xFE0F).contains(c) || c == 0xFEFF || (0xFFF0...0xFFFB).contains(c) || (0x1BCA0...0x1BCA3).contains(c) || (0x1D173...0x1D17A).contains(c) || (0xE0000...0xE0FFF).contains(c)) }
    /// What is written over, under or around the letter before it in the scripts of India, Southeast Asia and others.
    @_spi(Modules) public static func isMark(_ c: UInt32) -> Bool {
        guard c >= 0x700, c < 0x3400 || (0xA66F..<0xAC00).contains(c) || (0xFE20..<0xFE30).contains(c) || (0x10000..<0x20000).contains(c), let kind = UnicodeScalar(c)?.properties.generalCategory else { return false }
        return kind == .nonspacingMark || kind == .enclosingMark
    }
    /// The letter that one with accents is as wide as: the one without, but for a horn.
    static func plain(_ c: UInt32) -> UInt32? {
        guard (0x1E00..<0x2000).contains(c) || (0x180..<0x250).contains(c), case let parts = String(UnicodeScalar(c) ?? " ").decomposedStringWithCanonicalMapping.unicodeScalars.map(\.value), parts.count > 1 else { return nil }
        guard parts.contains(0x31B), let horned = [0x4F: 0x1A0, 0x6F: 0x1A1, 0x55: 0x1AF, 0x75: 0x1B0][parts[0]] as UInt32? else { return parts[0] }
        return horned == c ? nil : horned
    }
    private func freshAdvance(_ c: UInt32) -> CGFloat {
        if Self.isUnseen(c) { return 0 }
        if let file, let g = glyph(c), !file.widths.isEmpty, let cut { return CGFloat(cut.width(g)) * size / CGFloat(file.unitsPerEm) }
        // Of two vowels in one letter, of Thai and of Lao, the first stands over the consonant.
        if file == nil, c == 0xE33 || c == 0xEB3 { return freshAdvance(c - 1) }
        if !isSystem, let other = rest.first(where: { !$0.isSystem && $0.has(c) }) { return other.advance(c) }
        if let face, let w = face.advance(c) ?? Self.plain(c).flatMap({ face.advance($0) }) { return w * size }
        if let w = signOfDesign(c, even: hasEvenDigits) { return w * size }
        if file == nil, let w = blank(c) { return w * size }
        if let one = instead(c) { return one.advance(c) }
        if file == nil, (0x30...0x39).contains(c), hasEvenDigits { return system == .usual && !isForeign ? blank(0x2007)! * size : usualAdvance(0x30) }
        return usualAdvance(c)
    }
    private func usualAdvance(_ c: UInt32) -> CGFloat {
        if hasEvenDigits, !isMono, (0x660...0x669).contains(c) || (0x6F0...0x6F9).contains(c) { return size * 1211 / 2048 }
        // What joins the letter before it, or says how to show it, has no width of its own.
        if (0x300..<0x370).contains(c) || (0x20D0..<0x2100).contains(c) || (0x591..<0x5C8).contains(c) && c != 0x5BE && c != 0x5C0 && c != 0x5C3 && c != 0x5C6 || c < 0x700 && Arabic.join(UInt16(c)) == .through || (0x1F3FB...0x1F3FF).contains(c) || c < 0x20 || Self.isMark(c) { return 0 }
        // The serif font has the old ones from where other fonts have them.
        if isPicture(c) { return isSystem && !isForeign && system != .usual && system != .rounded && UnicodeScalar(c)?.properties.isEmojiPresentation == false ? picture(true).advance : picture.advance }
        if isForeign, let w = written(c) { return w }
        // Two that are whole names
        if c == 0xFDF2 || c == 0xFDFA, !isMono { return (c == 0xFDF2 ? 2449 + 141 * bolder - 55 * lent.large : 2163 + 21 * bolder - 27 * lent.large) * size / 2048 }
        let sign = c >= Signs.first && c < 0x2C00 ? (isMono ? Signs.mono : Signs.signs)[Int(c - Signs.first)] : 0
        // Letters for code are all as wide in Hebrew, Arabic and Georgian too; of other scripts the system's stand there.
        if isMono, (0x5BE..<0x780).contains(c) || (0x10D0..<0x1100).contains(c) { return (c < 0x780 ? 1229 : 1233) / 2048 * size }
        // Narrow kana are nearly half as wide as wide ones; only small black ones are wider than others.
        let blacker: CGFloat = weight >= 0.6 && size < 20 && !isForeign ? 67.7 : 0
        var kana: CGFloat { part(Signs.kana) + blacker / 2048 }
        if (0x3041..<0x3100).contains(c) && !Self.rareKana.contains(c) || (0xFF66..<0xFFA0).contains(c), isSystem, !isForeign, system != .serif || c >= 0xFF66 {
            return size * (kana - (c < 0xFF66 ? 0 : blacker / 2 + 963) / 2048)
        }
        // Bold is here as the system calls it, a little lighter than a bold font; other fonts have nothing between it and the regular one.
        // Dashes, quotes and squares aren't among them, and most texts have no other letters than those.
        if c >= 0x180, system == .rounded || !(0x2012..<0x2015).contains(c) && !(0x2018..<0x201B).contains(c) && !(0x201C..<0x201F).contains(c) && c != 0x2022 && c != 0x2026, !(0x3400..<0xA000).contains(c), !(0xAC00..<0xD7A4).contains(c) {
            let isArabic = Self.isArabic(c), bold = isArabic ? arabicBolder : bolder, large = isArabic ? arabic.large : Self.standsApart(c) ? 0 : lent.large, more = isArabic ? -5 * large : Self.standsApart(c) ? apart : lent.more
            let at = isArabic ? arabic : place, light = at.light == 0 ? 1 - at.between : 0
            if system == .mono, let w = Scripts.width(c, large: 0, bold: bold, .code)?.width { return w / 2048 * size }
            // The rounded ones have a width for small letters and one for large ones, as the system's do; what is the same in all sizes is in the system's table.
            if system == .rounded, let one = Scripts.width(c, large: Self.between(size, [(17, 0), (28, 1)]), bold: bold, .rounded) { return (one.width + (one.own ? more : 0)) / 2048 * size }
            if system == .serif, !isForeign, let w = Serifs.upright.width(c, large: place.large, bold: serifBolder) { return (w + place.more) / 2048 * size }
            // Those with serifs were asked at 34 points, where there is half as much again of the large letters as at 28.
            if system == .serif, !isForeign, let one = Scripts.width(c, large: place.large / 1.5172, bold: bold, light: light, .serif), one.own { return (one.width + place.more - 12 * place.large) / 2048 * size }
            if let one = (isForeign ? Scripts.width(c, large: 0, bold: bold, light: light, .foreign) : system == .serif ? Scripts.width(c, large: large, bold: bold, light: light, .serif) : nil) ?? Scripts.width(c, large: large, bold: bold, light: light), !isMono || !one.own || (0x530..<0x1D00).contains(c) || c >= 0x2E80 { return (one.width + (one.own ? more : 0)) / 2048 * size }
            if !isMono || c >= 0x2E80, Scripts.isLikeKana(c) { return size * kana }
        }
        // The bold letters have no Greek ones with a breathing: those come from a font for code.
        if (0x1F00..<0x1F70).contains(c) || (0x1F74..<0x1FB0).contains(c), isSystem, system != .serif, place.light == 1, place.between > 0.3 { return 1233 / 2048 * size }
        if let plain = Self.plain(c) ?? [0x1A0: 0x4F, 0x1A1: 0x6F, 0x1AF: 0x55, 0x1B0: 0x75][c] { return freshAdvance(plain) }
        if isMono, c < 0x2E80 { return sign != 0 ? CGFloat(sign) / 16_384 * size : size * 1266 / 2048 }
        if c == 0xA0 { return freshAdvance(0x20) }
        if let w = Self.width(c, system == .serif ? Letters.serif : Letters.system, system == .serif ? Letters.latin : Letters.ranges, place) ?? (system == .serif ? Self.width(c, Letters.system, Letters.ranges, place) : nil) { return (wider(c, w) + leaning(c)) * size }
        if let w = Self.width(c, Forms.hebrew, [0x5D0, 0x5F5], place) { return w * size }
        if (0x60C..<0x6D6).contains(c) { return formed(Int(c - 0x60C)) }
        if sign != 0 { return CGFloat(sign) / 16_384 * size }
        // Chinese, Japanese and Korean fill a square; other scripts are about as wide as a Latin letter.
        if (0xAC00..<0xD7B0).contains(c) || (0x1100..<0x1113).contains(c) || (0x1161..<0x1176).contains(c) || (0x11A8..<0x11C3).contains(c) { return size * 0.865 }
        if (0x3041..<0x3100).contains(c) { return size * part(Signs.kana) }
        if (0x2E80..<0xA4D0).contains(c) || (0xF900..<0xFB00).contains(c) || (0xFE10..<0xFE70).contains(c) || (0xFF00..<0xFFF0).contains(c) || (0x1F200..<0x1F300).contains(c) || (0x20000..<0x40000).contains(c) { return size * part(Signs.squares) }
        // No font has it, as far as is known: a box stands there.
        return size * 1.1
    }
    /// The white ones between letters, and what has no letter of its own, by what each is a part of: the em, a digit, a full stop, the usual space. What comes to each
    /// letter of the system's font at a size comes to them too.
    private func blank(_ c: UInt32) -> CGFloat? {
        switch c {
        // Other fonts have these, and keep them as they are.
        case 0x1680: return 922 / 2048
        case 0x180E: return 0.389
        case 0x2800: return 1400 / 2048
        case 0x7F...0x9F: return 0
        default: break
        }
        let i = Blanks.place(c)
        guard i != nil || c == 0xFFFC || c == 0xFFFD else { return nil }
        let serifs = isForeign ? hasSerifs : system == .serif
        if serifs, c == 0xFFFC { return 1 }
        if (isForeign || serifs) && c >= 0xFFFC || !isForeign && system == .mono { return 1233 / 2048 }
        if isForeign || serifs { return isForeign && isMono ? 1229 / 2048 : Blanks.part(i!, serifs ? Blanks.serif : Blanks.plain) }
        // The tables have in them what comes to small letters at 17 points and to large ones at 28.
        let large = lent.large, more = (lent.more - 52 * (1 - large) + 28 * large) / 2048, heavy = place.light == 1 ? place.between : 0
        guard let i else { return c == 0xFFFC ? 0 : (system == .rounded ? 2117 : 2117 + 124 * heavy) / 2048 + more }
        // A digit that is as wide as the others, which are wider the heavier they are. Those of the system's font are as wide themselves where somebody wants them all to be.
        if i == 7 { return (place.light == 1 ? (1290 + 170 * place.between) * (1 - large) + (1238 + 174 * place.between) * large : 1290 - 52 * large + (place.between - 1) * (37 - 1.9 * large)) / 2048 + more }
        if system == .rounded { return Blanks.part(i, Blanks.rounded) + more }
        func like(_ c: UInt32) -> CGFloat { freshAdvance(c) / size }
        return i == 8 ? like(0x2E) : i == 9 || i == 11 ? (like(0x20) - more) / 2 + more : i == 10 ? (like(0x20) - more) / 4 + more : Blanks.part(i, Blanks.usual) + more
    }
    /// Where bold is between the regular letters with serifs and the black ones.
    private static let serifBold: CGFloat = 1.5131
    private func leaningSerif(_ c: UInt32) -> CGFloat {
        guard system == .serif, file == nil, face == nil, leans, !isForeign, signOfDesign(c, even: hasEvenDigits) == nil else { return 0 }
        let all = Serifs.leaning
        // One that isn't known leans as what it is made of does.
        func more(_ c: UInt32) -> CGFloat? { all.width(c, large: place.large, bold: serifBolder) }
        return (more(c) ?? UnicodeScalar(c).flatMap { String($0).decomposedStringWithCanonicalMapping.unicodeScalars.first }.flatMap { more($0.value) } ?? 0) * size / 2048
    }
    var serifBolder: CGFloat { place.light == 1 ? place.between / (Self.serifBold - 1) : 0 }
    /// How much wider a letter is because it leans, as a part of the size. Only the usual letters are others then.
    private func leaning(_ c: UInt32) -> CGFloat {
        guard system == .usual, slant != matrix.c, (0x20..<0x180).contains(c) else { return 0 }
        let many = Forms.slanted.count / 6, i = Int(c - 0x20), p = place
        func at(_ table: Int) -> CGFloat { CGFloat(Int16(bitPattern: Forms.slanted[table * many + i])) }
        func of(_ t: Int) -> CGFloat { at(t + p.light) * (1 - p.between) + (p.between == 0 ? 0 : at(t + p.light + 1) * p.between) }
        return (of(0) * (1 - p.large) + of(3) * p.large) / 16_384
    }
    /// How wide an Arabic letter is, by its place in the table. They have small letters and large ones too, and no more space at small sizes.
    func formed(_ i: Int) -> CGFloat { (Self.width(UInt32(i), Forms.arabic, [0, UInt32(Forms.arabic.count / 6)], arabic) ?? 0) * size }
    /// Where Arabic letters are among their tables, which are a little heavier than others at the same weight.
    lazy var arabic: (light: Int, between: CGFloat, large: CGFloat, more: CGFloat) = {
        let w = Self.between(weight, [(-0.8, 0), (-0.6, 0.249), (-0.4, 0.665), (0, 1), (0.23, 1.185), (0.3, 1.3703), (0.4, 1.5183), (0.56, 1.7404), (0.62, 2)]), i = w >= 1 ? 1 : 0
        return (i, w - CGFloat(i), max(0, min(1, (size - 17) / 11)), max(0, min(80, size) - 28) * -0.425)
    }()
    var arabicBolder: CGFloat { (arabic.light == 1 ? arabic.between : 0) / 0.3705 }
    /// The scripts of India that stand farther from each other the smaller they are, all letters by as much; those of the south that aren't here don't.
    private static func standsApart(_ c: UInt32) -> Bool { (0x900..<0xB80).contains(c) || (0xC00..<0xD00).contains(c) }
    /// By how much more than at 17 points.
    private lazy var apart = (Self.between(size, zip(12...34, [48, 44, 40, 37, 33, 30, 28, 26, 24, 22, 20, 19, 17, 15, 13, 11, 10, 9, 7, 5, 4, 2, 0] as [CGFloat]).map { (CGFloat($0), $1) }) - 30) * 2.048
    /// Kana that another font has.
    private static let rareKana: Set<UInt32> = [0x3094, 0x3095, 0x3096, 0x309F, 0x30A0, 0x30F7, 0x30F8, 0x30F9, 0x30FA, 0x30FF]
    private static func isArabic(_ c: UInt32) -> Bool { (0x600..<0x700).contains(c) || (0x750..<0x780).contains(c) || (0x8A0..<0x900).contains(c) || (0xFB50..<0xFE00).contains(c) || (0xFE70..<0xFEFF).contains(c) }
    /// Out of the six tables, one after the other: small letters, then large ones, each ultra light, regular and black.
    static func width(_ c: UInt32, _ all: [UInt16], _ ranges: [UInt32], _ p: (light: Int, between: CGFloat, large: CGFloat, more: CGFloat)) -> CGFloat? {
        let count = all.count / 6
        var before = 0
        for i in stride(from: 0, to: ranges.count, by: 2) {
            let from = ranges[i], to = ranges[i + 1]
            if c >= from, c < to {
                let at = before + Int(c - from)
                guard all[count + at] != 0 else { return nil }
                func of(_ table: Int) -> CGFloat { CGFloat(all[(table + p.light) * count + at]) * (1 - p.between) + (p.between == 0 ? 0 : CGFloat(all[(table + p.light + 1) * count + at]) * p.between) }
                return (of(0) * (1 - p.large) + of(3) * p.large) / 16_384 + p.more / 2048
            }
            before += Int(to - from)
        }
        return nil
    }
}

/// U+2000 to U+200A, U+202F and U+205F in 2048ths of the size: in the system's font, in the one of it that is rounded, and in Times New Roman and Helvetica, which write them for fonts that lack them.
/// Digits, full stops and parts of a space are as the letters are and stand as 0.
enum Blanks {
    static let usual = [1024, 2048, 1024, 2048, 682, 512, 340, 0, 0, 0, 0, 0, 455], rounded = [1024, 2048, 1166, 2008, 683, 512, 341, 0, 520, 410, 114, 410, 512]
    static let serif = [1024, 2048, 1024, 2048, 683, 512, 341, 1024, 512, 410, 171, 410, 569], plain = [1024, 2048, 569, 1706, 682, 569, 341, 1139, 215, 90, 30, 285, 569]
    static func place(_ c: UInt32) -> Int? { (0x2000...0x200A).contains(c) ? Int(c - 0x2000) : c == 0x202F ? 11 : c == 0x205F ? 12 : nil }
    static func part(_ i: Int, _ all: [Int]) -> CGFloat { CGFloat(all[i]) / 2048 }
}

public final class CTFontDescriptor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public let attributes: [NSString: Any]
    public init(_ attributes: [NSString: Any]) { self.attributes = attributes }
    public override convenience init() { self.init([:]) }
    public convenience init(name n: String, matrix m: CGAffineTransform) { self.init([kCTFontNameAttribute: n, kCTFontMatrixAttribute: NSValue(cgAffineTransform: m)]) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) {
        func plain(_ v: Any) -> Any {
            if let d = v as? [NSString: Any] { return Dictionary(uniqueKeysWithValues: d.map { ($0.key as String, plain($0.value)) }) }
            // The axes of a font have numbers for names.
            if let d = v as? [Int: Any] { return Dictionary(uniqueKeysWithValues: d.map { ("#\($0.key)", plain($0.value)) }) }
            if let a = v as? [Any] { return a.map(plain) }
            if let s = v as? String { return s }
            if let n = CoreGraphics.number(v) { return Double(n) }
            unready("an archive of a font with \(type(of: v))")
        }
        coder.encode(plain(attributes), forKey: "UIFontDescriptorAttributes")
    }
    public convenience init?(coder: NSCoder) {
        guard let all = coder.decodeObject(of: [NSDictionary.self, NSArray.self, NSNumber.self], forKey: "UIFontDescriptorAttributes") as? [String: Any] else { return nil }
        func known(_ v: Any) -> Any {
            if let d = v as? [String: Any] {
                let axes = d.compactMap { k, v in k.hasPrefix("#") ? Int(k.dropFirst()).map { ($0, known(v)) } : nil }
                return !d.isEmpty && axes.count == d.count ? Dictionary(uniqueKeysWithValues: axes) as Any : Dictionary(uniqueKeysWithValues: d.map { ($0.key as NSString, known($0.value)) })
            }
            if let a = v as? [Any] { return a.map(known) }
            return v
        }
        self.init(known(all) as! [NSString: Any])
    }
    public var name: String? { attributes[kCTFontNameAttribute] as? String }
    public var family: String? { attributes[kCTFontFamilyNameAttribute] as? String }
    public var file: FontFile? {
        if let f = name.flatMap(FontShelf.held) { return f }
        guard let family, name == nil || face == nil else { return nil }
        let t = attributes[kCTFontTraitsAttribute] as? [NSString: Any], signs = UInt32(number(t?[kCTFontSymbolicTrait]) ?? 0)
        if let style = attributes[Self.style] as? String, let it = FontShelf.members(of: family).lazy.compactMap(FontShelf.named).first(where: { $0.subfamily == style }) { return it }
        return FontShelf.like(family, weight: number(t?[kCTFontWeightTrait]).map { CGFloat($0) } ?? (signs & 2 != 0 ? 0.4 : 0), signs: signs)
    }
    /// Which font of the system's own it is.
    lazy var own: (design: CTFont.System, weight: CGFloat)? = foundOwn
    /// A name that nothing has is Helvetica's, and one that begins with a dot Times New Roman's.
    public var face: Face? {
        guard file == nil, own == nil else { return nil }
        if let name { return name.hasPrefix(".") ? Faces.named("TimesNewRomanPSMT") : Faces.named(name) ?? family.flatMap(Faces.family) ?? Faces.named("Helvetica") }
        guard let one = Faces.family(family ?? "Helvetica") else { return Faces.named("Helvetica") }
        if let style = attributes[Self.style] as? String, let it = Faces.members(of: one.family).first(where: { $0.style == style }) { return it }
        guard let t = attributes[kCTFontTraitsAttribute] as? [NSString: Any] else { return one }
        let signs = UInt32(number(t[kCTFontSymbolicTrait]) ?? 0), w = number(t[kCTFontWeightTrait]).map { CGFloat($0) }
        return Faces.meant(one, weight: w ?? (signs & 2 != 0 ? 0.4 : 0), traits: signs) ?? one
    }
    public var size: CGFloat? { number(attributes[kCTFontSizeAttribute]).map { CGFloat($0) } }
    /// How the letters are turned, as a value or as its bytes.
    var matrix: CGAffineTransform? {
        let v = attributes[kCTFontMatrixAttribute]
        if let d = v as? NSData, d.length == MemoryLayout<CGAffineTransform>.size { return (d as Data).withUnsafeBytes { $0.loadUnaligned(as: CGAffineTransform.self) } }
        return (v as? NSValue)?.held as? CGAffineTransform
    }
    /// The same of the font that it found
    func named(_ n: String) -> CTFontDescriptor {
        let other: Set<NSString> = [kCTFontFamilyNameAttribute, kCTFontTraitsAttribute, Self.style]
        return name == n && !attributes.keys.contains(where: other.contains) ? self : CTFontDescriptor(attributes.filter { !other.contains($0.key) }).adding([kCTFontNameAttribute: n])
    }
    /// A font has its size beside its descriptor, and gives one that has it in it.
    var sizeless: CTFontDescriptor { attributes[kCTFontSizeAttribute] == nil ? self : CTFontDescriptor(attributes.filter { $0.key != kCTFontSizeAttribute }) }
    public func adding(_ more: [NSString: Any]) -> CTFontDescriptor { CTFontDescriptor(attributes.merging(more) { $1 }) }
    public override var description: String { "UICTFontDescriptor <0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> = \((attributes as NSDictionary).description)" }
    public override func isEqual(_ other: Any?) -> Bool { (other as? CTFontDescriptor).map { ($0.attributes as NSDictionary).isEqual(attributes as NSDictionary) } ?? false }
    public override var hash: Int { Set(attributes.keys).hashValue ^ (name ?? family ?? "").hashValue }
}
