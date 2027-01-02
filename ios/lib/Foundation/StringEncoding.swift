// Text to bytes and back.

extension String {
    public struct Encoding: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
        public var rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let ascii = Encoding(rawValue: 1), nextstep = Encoding(rawValue: 2), japaneseEUC = Encoding(rawValue: 3), utf8 = Encoding(rawValue: 4), isoLatin1 = Encoding(rawValue: 5)
        public static let symbol = Encoding(rawValue: 6), nonLossyASCII = Encoding(rawValue: 7), shiftJIS = Encoding(rawValue: 8), isoLatin2 = Encoding(rawValue: 9), unicode = Encoding(rawValue: 10)
        public static let windowsCP1251 = Encoding(rawValue: 11), windowsCP1252 = Encoding(rawValue: 12), windowsCP1253 = Encoding(rawValue: 13), windowsCP1254 = Encoding(rawValue: 14), windowsCP1250 = Encoding(rawValue: 15)
        public static let iso2022JP = Encoding(rawValue: 21), macOSRoman = Encoding(rawValue: 30), utf16 = Encoding(rawValue: 10)
        public static let utf16BigEndian = Encoding(rawValue: 0x90000100), utf16LittleEndian = Encoding(rawValue: 0x94000100)
        public static let utf32 = Encoding(rawValue: 0x8C000100), utf32BigEndian = Encoding(rawValue: 0x98000100), utf32LittleEndian = Encoding(rawValue: 0x9C000100)
        /// Code page 437, which only Core Foundation has a name for
        static let dosLatinUS = Encoding(rawValue: 0x80000400)
        public var description: String { String.localizedName(of: self) }
        /// What the list of IANA calls it, the name that a page or a mail has for it
        public var ianaName: String? { Self.known.first { $0.0 == self }?.1[0] }
        public init?(ianaName n: String) {
            let n = n.lowercased()
            guard let e = Self.known.first(where: { $0.1.contains { $0.lowercased() == n } })?.0 else { return nil }
            self = e
        }
        private static let known: [(Encoding, [String])] = [
            (.utf8, ["UTF-8", "csUTF8"]), (.ascii, ["US-ASCII", "iso-ir-6", "ANSI_X3.4-1968", "ANSI_X3.4-1986", "ISO_646.irv:1991", "ISO646-US", "us", "IBM367", "cp367", "csASCII"]),
            (.utf16, ["UTF-16", "csUTF16"]), (.utf16BigEndian, ["UTF-16BE", "csUTF16BE"]), (.utf16LittleEndian, ["UTF-16LE", "csUTF16LE"]), (.utf32, ["UTF-32", "csUTF32"]), (.utf32BigEndian, ["UTF-32BE", "csUTF32BE"]), (.utf32LittleEndian, ["UTF-32LE", "csUTF32LE"]),
            (.isoLatin1, ["ISO-8859-1", "iso-ir-100", "ISO_8859-1:1987", "ISO_8859-1", "latin1", "l1", "IBM819", "CP819", "csISOLatin1"]), (.isoLatin2, ["ISO-8859-2", "iso-ir-101", "ISO_8859-2:1987", "ISO_8859-2", "latin2", "l2", "csISOLatin2"]),
            (.windowsCP1250, ["windows-1250", "cswindows1250"]), (.windowsCP1251, ["windows-1251", "cswindows1251"]), (.windowsCP1252, ["windows-1252", "cswindows1252"]), (.windowsCP1253, ["windows-1253", "cswindows1253"]), (.windowsCP1254, ["windows-1254", "cswindows1254"]),
            (.japaneseEUC, ["EUC-JP", "Extended_UNIX_Code_Packed_Format_for_Japanese", "csEUCPkdFmtJapanese"]), (.shiftJIS, ["Shift_JIS", "MS_Kanji", "csShiftJIS"]), (.iso2022JP, ["ISO-2022-JP", "csISO2022JP"]), (.macOSRoman, ["macintosh", "mac", "csMacintosh"]),
        ]
    }
    public static func localizedName(of e: Encoding) -> String {
        switch e {
        case .ascii: return "Western (ASCII)"
        case .utf8: return "Unicode (UTF-8)"
        case .isoLatin1: return "Western (ISO Latin 1)"
        case .utf16: return "Unicode (UTF-16)"
        case .utf16BigEndian: return "Unicode (UTF-16BE)"
        case .utf16LittleEndian: return "Unicode (UTF-16LE)"
        case .utf32: return "Unicode (UTF-32)"
        case .utf32BigEndian: return "Unicode (UTF-32BE)"
        case .utf32LittleEndian: return "Unicode (UTF-32LE)"
        case .windowsCP1252: return "Western (Windows Latin 1)"
        case .macOSRoman: return "Western (Mac OS Roman)"
        case .isoLatin2: return "Central European (ISO Latin 2)"
        case .shiftJIS: return "Japanese (Windows, DOS)"
        case .japaneseEUC: return "Japanese (EUC)"
        default: return "\(e.rawValue)"
        }
    }
    public static var defaultCStringEncoding: Encoding { .utf8 }
    public static var availableStringEncodings: [Encoding] { [.ascii, .utf8, .isoLatin1, .windowsCP1252, .macOSRoman, .utf16, .utf16BigEndian, .utf16LittleEndian, .utf32, .utf32BigEndian, .utf32LittleEndian] }

    public init?(data: Data, encoding: Encoding) {
        guard let text = data.withUnsafeBytes({ textOf($0.assumingMemoryBound(to: UInt8.self), encoding) }) else { return nil }
        self = text
    }
    public init?<S: Sequence>(bytes: S, encoding: Encoding) where S.Element == UInt8 {
        guard let text = bytes.withContiguousStorageIfAvailable({ textOf($0, encoding) }) ?? Array(bytes).withUnsafeBufferPointer({ textOf($0, encoding) }) else { return nil }
        self = text
    }
    public init?(bytesNoCopy bytes: UnsafeMutableRawPointer, length: Int, encoding: Encoding, freeWhenDone: Bool) {
        defer { if freeWhenDone { bytes.deallocate() } }
        self.init(bytes: UnsafeRawBufferPointer(start: bytes, count: length), encoding: encoding)
    }
    public init?(cString: UnsafePointer<CChar>, encoding: Encoding) {
        var n = 0
        while cString[n] != 0 { n += 1 }
        self.init(bytes: UnsafeRawBufferPointer(start: cString, count: n), encoding: encoding)
    }
    public init?(cString: [CChar], encoding: Encoding) { self.init(bytes: cString.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, encoding: encoding) }
    public init?(utf8String: UnsafePointer<CChar>) { self.init(cString: utf8String, encoding: .utf8) }
    public init?(utf8String: [CChar]) { self.init(cString: utf8String, encoding: .utf8) }
    public init(utf16CodeUnits: UnsafePointer<unichar>, count: Int) { self.init(decoding: UnsafeBufferPointer(start: utf16CodeUnits, count: count), as: UTF16.self) }
    public init(utf16CodeUnitsNoCopy units: UnsafePointer<unichar>, count: Int, freeWhenDone: Bool) {
        self.init(utf16CodeUnits: units, count: count)
        if freeWhenDone { units.deallocate() }
    }
}
public typealias unichar = UInt16

/// The marks at the start that say how a text is written.
private func markOf(_ b: UnsafeBufferPointer<UInt8>) -> (String.Encoding, Int)? {
    func starts(_ m: [UInt8]) -> Bool { b.count >= m.count && b.prefix(m.count).elementsEqual(m) }
    if starts([0xEF, 0xBB, 0xBF]) { return (.utf8, 3) }
    if starts([0, 0, 0xFE, 0xFF]) { return (.utf32BigEndian, 4) }
    if starts([0xFF, 0xFE, 0, 0]) { return (.utf32LittleEndian, 4) }
    if starts([0xFE, 0xFF]) { return (.utf16BigEndian, 2) }
    if starts([0xFF, 0xFE]) { return (.utf16LittleEndian, 2) }
    return nil
}

func isASCII(_ b: UnsafeBufferPointer<UInt8>) -> Bool {
    guard let p = b.baseAddress.map({ UnsafeRawPointer($0) }) else { return true }
    var i = 0
    while i + 8 <= b.count { if p.loadUnaligned(fromByteOffset: i, as: UInt64.self) & 0x8080808080808080 != 0 { return false }; i += 8 }
    while i < b.count { if b[i] & 0x80 != 0 { return false }; i += 1 }
    return true
}

private func textOf(_ b: UnsafeBufferPointer<UInt8>, _ encoding: String.Encoding) -> String? {
    switch encoding {
    case .utf8:
        let from = b.count >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF ? 3 : 0
        return String(validating: UnsafeBufferPointer(rebasing: b[from...]), as: UTF8.self)
    case .ascii: return isASCII(b) ? String(decoding: b, as: UTF8.self) : nil
    case .nonLossyASCII: return isASCII(b) ? unescaped(String(decoding: b, as: UTF8.self)) : nil
    case .isoLatin1: return isASCII(b) ? String(decoding: b, as: UTF8.self) : String(String.UnicodeScalarView(b.map { Unicode.Scalar($0) }))
    case .windowsCP1252, .macOSRoman, .nextstep, .dosLatinUS:
        return singles(b, encoding)
    case .utf16:
        guard let (e, n) = markOf(b), e == .utf16BigEndian || e == .utf16LittleEndian else { return units(b, big: true) }
        return units(UnsafeBufferPointer(rebasing: b[n...]), big: e == .utf16BigEndian)
    case .utf16BigEndian: return units(b, big: true)
    case .utf16LittleEndian: return units(b, big: false)
    case .utf32:
        guard let (e, n) = markOf(b), e == .utf32BigEndian || e == .utf32LittleEndian else { return scalars(b, big: false) }
        return scalars(UnsafeBufferPointer(rebasing: b[n...]), big: e == .utf32BigEndian)
    case .utf32BigEndian: return scalars(b, big: true)
    case .utf32LittleEndian: return scalars(b, big: false)
    default:
        guard let (name, isWide) = olderNames[encoding.rawValue] else { unready("text in the encoding \(encoding)") }
        if isWide { return _recoded(UnsafeRawBufferPointer(b), name).map { String(decoding: $0, as: UTF8.self) } }
        return singles(b, encoding)
    }
}
private func singles(_ b: UnsafeBufferPointer<UInt8>, _ encoding: String.Encoding) -> String? {
    if isASCII(b) { return String(decoding: b, as: UTF8.self) }
    let high = highHalf(encoding)
    var out = String.UnicodeScalarView()
    for c in b { if c < 0x80 { out.append(Unicode.Scalar(c)) } else if let s = high[Int(c) - 0x80] { out.append(s) } else { return nil } }
    return String(out)
}
/// The older encodings that the web knows too, by the name that it has for them, and whether a letter can take more than a byte. Those from 0x80000000 up
/// have only Core Foundation's number.
private let olderNames: [UInt: (String, Bool)] = [
    9: ("iso-8859-2", false), 11: ("windows-1251", false), 13: ("windows-1253", false), 14: ("windows-1254", false), 15: ("windows-1250", false),
    3: ("euc-jp", true), 8: ("shift_jis", true), 21: ("iso-2022-jp", true),
    0x80000203: ("iso-8859-3", false), 0x80000204: ("iso-8859-4", false), 0x80000205: ("iso-8859-5", false), 0x80000206: ("iso-8859-6", false), 0x80000207: ("iso-8859-7", false), 0x80000208: ("iso-8859-8", false),
    0x80000209: ("windows-1254", false), 0x8000020A: ("iso-8859-10", false), 0x8000020B: ("windows-874", false), 0x8000020D: ("iso-8859-13", false), 0x8000020E: ("iso-8859-14", false), 0x8000020F: ("iso-8859-15", false),
    0x80000210: ("iso-8859-16", false), 0x80000505: ("windows-1255", false), 0x80000506: ("windows-1256", false), 0x80000507: ("windows-1257", false), 0x80000508: ("windows-1258", false), 0x8000041D: ("windows-874", false),
    0x80000419: ("ibm866", false), 0x80000A02: ("koi8-r", false), 0x80000A08: ("koi8-u", false), 0x80000007: ("x-mac-cyrillic", false),
    0x80000A01: ("shift_jis", true), 0x80000420: ("shift_jis", true), 0x80000920: ("euc-jp", true), 0x80000820: ("iso-2022-jp", true), 0x80000422: ("euc-kr", true), 0x80000940: ("euc-kr", true),
    0x80000421: ("gbk", true), 0x80000930: ("gbk", true), 0x80000631: ("gbk", true), 0x80000632: ("gb18030", true), 0x80000423: ("big5", true), 0x80000A03: ("big5", true), 0x80000A06: ("big5", true),
]
private func units(_ b: UnsafeBufferPointer<UInt8>, big: Bool) -> String? {
    guard b.count % 2 == 0 else { return nil }
    let all = (0..<b.count / 2).map { i in big ? UInt16(b[2 * i]) << 8 | UInt16(b[2 * i + 1]) : UInt16(b[2 * i + 1]) << 8 | UInt16(b[2 * i]) }
    return String(validating: all, as: UTF16.self)
}
private func scalars(_ b: UnsafeBufferPointer<UInt8>, big: Bool) -> String? {
    guard b.count % 4 == 0 else { return nil }
    var out = String.UnicodeScalarView()
    for i in 0..<b.count / 4 {
        let one = (0..<4).reduce(UInt32(0)) { $0 << 8 | UInt32(b[4 * i + (big ? $1 : 3 - $1)]) }
        guard let s = Unicode.Scalar(one) else { return nil }
        out.append(s)
    }
    return String(out)
}
private func unescaped(_ s: String) -> String? {
    var out: [UInt16] = [], units = Array(s.utf16)[...]
    while let c = units.popFirst() {
        guard c == 92 else { out.append(c); continue }
        guard let next = units.popFirst() else { return nil }
        if next == 92 { out.append(92) } else if next == 117, units.count >= 4, let v = UInt16(String(decoding: units.prefix(4), as: UTF16.self), radix: 16) { out.append(v); units = units.dropFirst(4) }
        else if next >= 48, next < 56, units.count >= 2, let v = UInt16(String(decoding: [next] + units.prefix(2), as: UTF16.self), radix: 8) { out.append(v); units = units.dropFirst(2) } else { return nil }
    }
    return String(decoding: out, as: UTF16.self)
}
/// The characters from 0x80 up.
private func highHalf(_ e: String.Encoding) -> [Unicode.Scalar?] {
    HighHalves.lock.withLock { if let all = HighHalves.known[e.rawValue] { return all }; let all = workedOut(e); HighHalves.known[e.rawValue] = all; return all }
}
private enum HighHalves { nonisolated(unsafe) static var known: [UInt: [Unicode.Scalar?]] = [:]; static let lock = NSLock() }
private func workedOut(_ e: String.Encoding) -> [Unicode.Scalar?] {
    if let (name, _) = olderNames[e.rawValue] {
        // ISO's have nothing but controls below 0xA0, where Windows' has letters.
        let isISO = e.rawValue >> 4 == 0x8000020 || e.rawValue >> 4 == 0x8000021
        return (0x80...0xFF).map { c in isISO && c < 0xA0 ? Unicode.Scalar(UInt8(c)) : withUnsafeBytes(of: UInt8(c)) { _recoded($0, name).flatMap { String(decoding: $0, as: UTF8.self).unicodeScalars.first } } }
    }
    if e == .dosLatinUS { return "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■\u{A0}".unicodeScalars.map { $0 } }
    if e == .macOSRoman { return "ÄÅÇÉÑÖÜáàâäãåçéèêëíìîïñóòôöõúùûü†°¢£§•¶ß®©™´¨≠ÆØ∞±≤≥¥µ∂∑∏π∫ªºΩæø¿¡¬√ƒ≈∆«»…\u{A0}ÀÃÕŒœ–—“”‘’÷◊ÿŸ⁄€‹›ﬁﬂ‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔ\u{F8FF}ÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇ".unicodeScalars.map { $0 } }
    if e == .nextstep { return "\u{A0}ÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖÙÚÛÜÝÞµ×÷©¡¢£⁄¥ƒ§¤’“«‹›ﬁﬂ®–†‡·¦¶•‚„”»…‰¬¿¹ˋ´ˆ˜¯˘˙¨²˚¸³˝˛ˇ—±¼½¾àáâãäåçèéêëìÆíªîïðñŁØŒºòóôõöæùúûıüýłøœßþÿ\0\0".unicodeScalars.map { $0 == "\0" ? nil : $0 } }
    return "€\0‚ƒ„…†‡ˆ‰Š‹Œ\0Ž\0\0‘’“”•–—˜™š›œ\0žŸ".unicodeScalars.map { $0 == "\0" ? nil : $0 } + (0xA0...0xFF).map { Unicode.Scalar(UInt8($0)) }
}

extension StringProtocol {
    public func data(using encoding: String.Encoding, allowLossyConversion lossy: Bool = false) -> Data? { bytesOf(self, encoding, lossy).map { Data(whole: $0) } }
    public func canBeConverted(to encoding: String.Encoding) -> Bool { bytesOf(self, encoding, false) != nil }
    public func lengthOfBytes(using encoding: String.Encoding) -> Int { encoding == .utf8 ? utf8.count : encoding == .utf16 ? utf16.count * 2 : bytesOf(self, encoding, false).map { $0.count - (encoding == .utf32 ? 4 : 0) } ?? 0 }
    public func maximumLengthOfBytes(using encoding: String.Encoding) -> Int {
        switch encoding {
        case .utf8: return utf16.count * 3
        case .utf16, .utf16BigEndian, .utf16LittleEndian: return utf16.count * 2
        case .utf32, .utf32BigEndian, .utf32LittleEndian: return utf16.count * 4
        default: return utf16.count
        }
    }
    public var fastestEncoding: String.Encoding { withBytes(self, isASCII) ? .ascii : .utf16 }
    public var smallestEncoding: String.Encoding { withBytes(self, isASCII) ? .ascii : canBeConverted(to: .macOSRoman) ? .macOSRoman : .utf8 }
    public func cString(using encoding: String.Encoding) -> [CChar]? { bytesOf(self, encoding, false).map { $0.map { CChar(bitPattern: $0) } + [0] } }
    public func getCString(_ buffer: inout [CChar], maxLength: Int, encoding: String.Encoding) -> Bool {
        guard let all = cString(using: encoding), all.count <= Swift.min(maxLength, buffer.count) else { return false }
        buffer.replaceSubrange(0..<all.count, with: all)
        return true
    }
}

func withBytes<S: StringProtocol, R>(_ s: S, _ f: (UnsafeBufferPointer<UInt8>) -> R) -> R {
    s.utf8.withContiguousStorageIfAvailable(f) ?? Array(s.utf8).withUnsafeBufferPointer(f)
}

func bytesOf<S: StringProtocol>(_ s: S, _ encoding: String.Encoding, _ lossy: Bool) -> [UInt8]? {
    func each(_ of: (Unicode.Scalar) -> UInt8?) -> [UInt8]? {
        var out: [UInt8] = []
        out.reserveCapacity(s.utf8.count)
        let all = s.unicodeScalars
        var i = all.startIndex
        while i < all.endIndex {
            var c = all[i]
            i = all.index(after: i)
            // A letter and its mark are one where there is one for both.
            if i < all.endIndex, isMark(all[i]) { let both = _native_normalize(String(String.UnicodeScalarView([c, all[i]])), 1).unicodeScalars; if both.count == 1, of(both.first!) != nil { c = both.first!; i = all.index(after: i) } }
            if let b = of(c) { out.append(b); continue }
            guard lossy else { return nil }
            // One mark for each, or for each half of it.
            if encoding == .ascii { out.append(255) } else { out += c.value > 0xFFFF ? [63, 63] : [63] }
        }
        return out
    }
    func bytesOfSingles() -> [UInt8]? {
        if withBytes(s, isASCII) { return Array(s.utf8) }
        var back: [Unicode.Scalar: UInt8] = [:]
        for (i, c) in highHalf(encoding).enumerated() { if let c { back[c] = UInt8(0x80 + i) } }
        return each { $0.isASCII ? UInt8($0.value) : back[$0] }
    }
    func units(_ mark: [UInt8], big: Bool) -> [UInt8] {
        var out = mark
        out.reserveCapacity(mark.count + s.utf8.count * 2)
        for u in s.utf16 { let a = UInt8(u >> 8), b = UInt8(truncatingIfNeeded: u); out.append(big ? a : b); out.append(big ? b : a) }
        return out
    }
    func scalars(_ mark: [UInt8], big: Bool) -> [UInt8] {
        var out = mark
        for c in s.unicodeScalars { for i in 0..<4 { out.append(UInt8(truncatingIfNeeded: c.value >> UInt32(big ? 24 - 8 * i : 8 * i))) } }
        return out
    }
    switch encoding {
    case .utf8: return Array(s.utf8)
    case .ascii: return withBytes(s, isASCII) ? Array(s.utf8) : each { $0.isASCII ? UInt8($0.value) : nil }
    case .isoLatin1: return withBytes(s, isASCII) ? Array(s.utf8) : each { $0.value < 256 ? UInt8($0.value) : nil }
    case .windowsCP1252, .macOSRoman, .nextstep, .dosLatinUS:
        return bytesOfSingles()
    // What isn't ASCII would be written with escapes, and Apple's gives nothing.
    case .nonLossyASCII: return withBytes(s, isASCII) ? Array(s.utf8) : nil
    case .utf16: return units([0xFF, 0xFE], big: false)
    case .utf16LittleEndian: return units([], big: false)
    case .utf16BigEndian: return units([], big: true)
    case .utf32: return scalars([0xFF, 0xFE, 0, 0], big: false)
    case .utf32LittleEndian: return scalars([], big: false)
    case .utf32BigEndian: return scalars([], big: true)
    default:
        guard let (name, isWide) = olderNames[encoding.rawValue] else { unready("text in the encoding \(encoding)") }
        if !isWide { return bytesOfSingles() }
        return Array(_native_normalize(String(s), 1).utf8).withUnsafeBytes { _recoded($0, name, back: true, lossy: lossy) }
    }
}

// MARK: Files of text

extension String {
    public init(contentsOf url: URL, encoding: Encoding) throws { self = try Self.read(Data(contentsOf: url), encoding) }
    public init(contentsOfFile path: String, encoding: Encoding) throws { self = try Self.read(Data(contentsOf: URL(fileURLWithPath: path)), encoding) }
    private static func read(_ data: Data, _ encoding: Encoding) throws -> String {
        guard let text = String(data: data, encoding: encoding) else { throw CocoaError(.fileReadCorruptFile) }
        return text
    }
    public init(contentsOf url: URL, usedEncoding: inout Encoding) throws {
        // Another address than a file's is taken for one.
        guard url.isFileURL else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: url.path, NSURLErrorKey: url, NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: 2)]) }
        self = try String.guessed(try Data(contentsOf: url), &usedEncoding, [NSFilePathErrorKey: url.path, NSURLErrorKey: url])
    }
    /// The text that bytes are, by what stands before them
    static func guessed(_ data: Data, _ usedEncoding: inout Encoding, _ info: [String: Any]) throws -> String {
        let marked = data.withUnsafeBytes { markOf($0.assumingMemoryBound(to: UInt8.self)) }
        let encoding = marked?.0 ?? .utf8
        guard let text = String(data: data.dropFirst(marked?.1 ?? 0), encoding: encoding) else { throw CocoaError(.fileReadUnknownStringEncoding, userInfo: info) }
        // The order of the bytes isn't said, only that it is of 16 or of 32 bits.
        usedEncoding = [.utf16LittleEndian, .utf16BigEndian].contains(encoding) ? .utf16 : [.utf32LittleEndian, .utf32BigEndian].contains(encoding) ? .utf32 : encoding
        return text
    }
    public init(contentsOfFile path: String, usedEncoding: inout Encoding) throws { try self.init(contentsOf: URL(fileURLWithPath: path), usedEncoding: &usedEncoding) }
    public init(contentsOf url: URL) throws { var e = Encoding.utf8; try self.init(contentsOf: url, usedEncoding: &e) }
    public init(contentsOfFile path: String) throws { var e = Encoding.utf8; try self.init(contentsOfFile: path, usedEncoding: &e) }
}
extension StringProtocol {
    public func write(to url: URL, atomically: Bool, encoding: String.Encoding) throws {
        guard let data = data(using: encoding) else { throw CocoaError(.fileWriteInapplicableStringEncoding) }
        try data.write(to: url, options: atomically ? .atomic : [])
    }
    public func write<S: StringProtocol>(toFile path: S, atomically: Bool, encoding: String.Encoding) throws { try write(to: URL(fileURLWithPath: String(path)), atomically: atomically, encoding: encoding) }
}
