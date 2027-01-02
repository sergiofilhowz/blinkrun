// Core Foundation's types are Foundation's own, as on an iPhone, where one is the other for free.

public typealias CFString = NSString
public typealias CFMutableString = NSMutableString
public typealias CFData = NSData
public typealias CFCharacterSet = NSCharacterSet
public typealias CFMutableCharacterSet = NSMutableCharacterSet
public typealias CFAttributedString = NSAttributedString
public typealias CFMutableAttributedString = NSMutableAttributedString
public typealias CFMutableData = NSMutableData
public typealias CFDictionary = NSDictionary
public typealias CFMutableDictionary = NSMutableDictionary
public typealias CFArray = NSArray
public typealias CFMutableArray = NSMutableArray
public typealias CFSet = NSSet
public typealias CFMutableSet = NSMutableSet
public typealias CFURL = NSURL
public typealias CFDate = NSDate
public typealias CFNumber = NSNumber
public typealias CFBoolean = NSNumber
public typealias CFTypeRef = AnyObject
public typealias CFError = NSError
public typealias CFTypeID = UInt
public typealias CFHashCode = UInt
public typealias CFOptionFlags = UInt
public typealias CFIndex = Int
public typealias CFTimeInterval = Double
public typealias CFAbsoluteTime = Double
public final class CFAllocator: @unchecked Sendable {}
public let kCFAllocatorDefault: CFAllocator? = nil
/// Who allocates is one and the same; the last frees nothing.
public let kCFAllocatorSystemDefault: CFAllocator! = CFAllocator(), kCFAllocatorMalloc: CFAllocator! = CFAllocator(), kCFAllocatorNull: CFAllocator! = CFAllocator()
public typealias CFNull = NSNull
nonisolated(unsafe) public let kCFNull: CFNull! = NSNull()
public let kCFBooleanTrue: CFBoolean! = NSNumber(value: true)
public let kCFBooleanFalse: CFBoolean! = NSNumber(value: false)
public let kCFErrorDomainCFNetwork = "kCFErrorDomainCFNetwork" as CFString
public let kCFHTTPVersion1_0 = "HTTP/1.0" as CFString, kCFHTTPVersion1_1 = "HTTP/1.1" as CFString, kCFHTTPVersion2_0 = "HTTP/2.0" as CFString, kCFHTTPVersion3_0 = "HTTP/3.0" as CFString

public struct CFRange: Equatable, Sendable {
    public var location: Int, length: Int
    public init() { (location, length) = (0, 0) }
    public init(location: Int, length: Int) { (self.location, self.length) = (location, length) }
}
public func CFRangeMake(_ location: Int, _ length: Int) -> CFRange { CFRange(location: location, length: length) }

public let kCFAbsoluteTimeIntervalSince1970: CFTimeInterval = 978307200, kCFAbsoluteTimeIntervalSince1904: CFTimeInterval = 3061152000
public func CFAbsoluteTimeGetCurrent() -> CFAbsoluteTime { Date().timeIntervalSinceReferenceDate }
public typealias CFErrorDomain = CFString
public func CFErrorCreate(_ a: CFAllocator!, _ domain: CFErrorDomain!, _ code: CFIndex, _ userInfo: CFDictionary!) -> CFError! { NSError(domain: domain as String, code: code, userInfo: userInfo.map { $0 as NSDictionary } as? [String: Any] ?? [:]) }
public let kCFBundleVersionKey: CFString! = "CFBundleVersion" as CFString, kCFBundleIdentifierKey: CFString! = "CFBundleIdentifier" as CFString, kCFBundleNameKey: CFString! = "CFBundleName" as CFString, kCFBundleExecutableKey: CFString! = "CFBundleExecutable" as CFString
public let kCFBundleInfoDictionaryVersionKey: CFString! = "CFBundleInfoDictionaryVersion" as CFString, kCFBundleDevelopmentRegionKey: CFString! = "CFBundleDevelopmentRegion" as CFString, kCFBundleLocalizationsKey: CFString! = "CFBundleLocalizations" as CFString
public func CFErrorGetCode(_ error: CFError) -> Int { error.code }
public func CFErrorGetDomain(_ error: CFError) -> CFErrorDomain! { error.domain as CFString }
public func CFErrorCopyUserInfo(_ error: CFError) -> CFDictionary! { error.userInfo as CFDictionary }
public func CFErrorCopyFailureReason(_ error: CFError) -> CFString! { error.localizedFailureReason.map { $0 as CFString } }
public func CFErrorCopyRecoverySuggestion(_ error: CFError) -> CFString! { error.localizedRecoverySuggestion.map { $0 as CFString } }
public func CFErrorCopyDescription(_ error: CFError) -> CFString { error.localizedDescription as CFString }
public func CFDataCreate(_ a: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) -> CFData! { length > 0 ? NSData(bytes: bytes, length: length) : NSData() }
public func CFDataCreateCopy(_ a: CFAllocator!, _ d: CFData!) -> CFData! { NSData(data: d as Data) }
/// As many bytes as one likes: `capacity` is no more than a word of advice.
public func CFDataCreateMutable(_ a: CFAllocator!, _ capacity: CFIndex) -> CFMutableData! { NSMutableData() }
public func CFDataCreateMutableCopy(_ a: CFAllocator!, _ capacity: CFIndex, _ d: CFData!) -> CFMutableData! { NSMutableData(data: d as Data) }
public func CFDataGetLength(_ d: CFData!) -> CFIndex { d.length }
public func CFDataSetLength(_ d: CFMutableData!, _ length: CFIndex) { d.length = length }
/// Good for as long as the data is there.
public func CFDataGetBytePtr(_ d: CFData!) -> UnsafePointer<UInt8>! { d.length == 0 ? nil : d.bytes.assumingMemoryBound(to: UInt8.self) }
public func CFDataGetMutableBytePtr(_ d: CFMutableData!) -> UnsafeMutablePointer<UInt8>! { d.length == 0 ? nil : d.mutableBytes.assumingMemoryBound(to: UInt8.self) }
public func CFDataGetBytes(_ d: CFData!, _ r: CFRange, _ to: UnsafeMutablePointer<UInt8>!) { d.getBytes(to, range: NSRange(location: r.location, length: r.length)) }
public func CFDataAppendBytes(_ d: CFMutableData!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) { d.append(bytes, length: length) }
public func CFStringGetLength(_ s: CFString!) -> CFIndex { s.length }
public typealias UniChar = UInt16
public func CFStringGetCharacterAtIndex(_ s: CFString!, _ i: CFIndex) -> UniChar { s.character(at: i) }
public func CFStringGetCharacters(_ s: CFString!, _ r: CFRange, _ to: UnsafeMutablePointer<UniChar>!) { s.getCharacters(to, range: NSRange(location: r.location, length: r.length)) }
public func CFStringGetRangeOfComposedCharactersAtIndex(_ s: CFString!, _ i: CFIndex) -> CFRange { let r = s.rangeOfComposedCharacterSequence(at: i); return CFRange(location: r.location, length: r.length) }
/// Its own letters, if they happen to lie there so: those of ASCII do, and are the same in every code of bytes. Nobody may count on them.
public func CFStringGetCStringPtr(_ s: CFString!, _ encoding: CFStringEncoding) -> UnsafePointer<CChar>? {
    guard let code = CFStringBuiltInEncodings(rawValue: encoding), ![.unicode, .UTF16BE, .UTF16LE, .UTF32, .UTF32BE, .UTF32LE].contains(code), (s as String).utf8.allSatisfy({ $0 > 0 && $0 < 128 }) else { return nil }
    return s.utf8String
}
public func CFStringGetCharactersPtr(_ s: CFString!) -> UnsafePointer<UniChar>? { nil }
public func CFEqual(_ a: CFTypeRef!, _ b: CFTypeRef!) -> Bool {
    if a === b { return true }
    if let a = a as? NSObject { return a.isEqual(b) }
    if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }
    return false
}
public func CFHash(_ of: CFTypeRef!) -> CFHashCode { CFHashCode(bitPattern: (of as? NSObject)?.hash ?? (of as? AnyHashable)?.hashValue ?? ObjectIdentifier(of).hashValue) }
/// One that isn't bridged to `UUID`
public final class CFUUID: Hashable, @unchecked Sendable {
    fileprivate let id: UUID
    fileprivate init(_ i: UUID) { id = i }
    public static func == (a: CFUUID, b: CFUUID) -> Bool { a.id == b.id }
    public func hash(into h: inout Hasher) { h.combine(id) }
}
public func CFUUIDCreate(_: CFAllocator?) -> CFUUID! { CFUUID(UUID()) }
public func CFUUIDCreateString(_: CFAllocator?, _ u: CFUUID!) -> CFString! { u.id.uuidString as CFString }
public func CFUUIDCreateFromString(_: CFAllocator?, _ s: CFString!) -> CFUUID! { UUID(uuidString: s as String).map(CFUUID.init) }

public func CFStringUppercase(_ s: CFMutableString!, _ l: CFLocale!) { s.setString(Tongue.core(s as String, l as Locale?)) }
public func CFStringLowercase(_ s: CFMutableString!, _ l: CFLocale!) { s.setString((s as String).lowercased(with: l as Locale?)) }
public func CFStringCapitalize(_ s: CFMutableString!, _ l: CFLocale!) { s.setString(Tongue.coreTitle(s as String, l as Locale?)) }
public func CFStringGetTypeID() -> CFTypeID { 7 }
private func named(_ t: StringTransform) -> CFString? { t.rawValue as CFString }
public let kCFStringTransformStripCombiningMarks = named(.stripCombiningMarks), kCFStringTransformStripDiacritics = named(.stripDiacritics), kCFStringTransformToLatin = named(.toLatin), kCFStringTransformMandarinLatin = named(.mandarinToLatin)
public let kCFStringTransformFullwidthHalfwidth = named(.fullwidthToHalfwidth), kCFStringTransformToXMLHex = named(.toXMLHex), kCFStringTransformToUnicodeName = named(.toUnicodeName)
public let kCFStringTransformLatinKatakana = named(.latinToKatakana), kCFStringTransformLatinHiragana = named(.latinToHiragana), kCFStringTransformHiraganaKatakana = named(.hiraganaToKatakana), kCFStringTransformLatinHangul = named(.latinToHangul)
public let kCFStringTransformLatinArabic = named(.latinToArabic), kCFStringTransformLatinHebrew = named(.latinToHebrew), kCFStringTransformLatinThai = named(.latinToThai), kCFStringTransformLatinCyrillic = named(.latinToCyrillic), kCFStringTransformLatinGreek = named(.latinToGreek)
/// The range becomes that of the new text; without one it is the whole.
@discardableResult public func CFStringTransform(_ s: CFMutableString!, _ range: UnsafeMutablePointer<CFRange>!, _ t: CFString!, _ reverse: Bool) -> Bool {
    var now = NSRange(location: 0, length: 0)
    guard s.applyTransform(StringTransform(t as String), reverse: reverse, range: range.map { NSRange(location: $0.pointee.location, length: $0.pointee.length) } ?? NSRange(location: 0, length: s.length), updatedRange: &now) else { return false }
    range?.pointee = CFRange(location: now.location, length: now.length)
    return true
}
public func CFNullGetTypeID() -> CFTypeID { 16 }
public func CFSetGetTypeID() -> CFTypeID { 17 }
public func CFDictionaryGetTypeID() -> CFTypeID { 18 }
public func CFArrayGetTypeID() -> CFTypeID { 19 }
public func CFDataGetTypeID() -> CFTypeID { 20 }
public func CFBooleanGetTypeID() -> CFTypeID { 21 }
public func CFNumberGetTypeID() -> CFTypeID { 22 }
public func CFErrorGetTypeID() -> CFTypeID { 27 }
public func CFURLGetTypeID() -> CFTypeID { 29 }
public func CFDateGetTypeID() -> CFTypeID { 42 }
/// One of a module that stands on this one
public protocol _CFKind: AnyObject { var _cfType: CFTypeID { get } }
public func CFGetTypeID(_ of: CFTypeRef) -> CFTypeID {
    switch of {
    case let n as NSNumber: n.isBool ? CFBooleanGetTypeID() : CFNumberGetTypeID()
    case is NSString: CFStringGetTypeID()
    case is NSNull: CFNullGetTypeID()
    case is NSSet: CFSetGetTypeID()
    case is NSDictionary: CFDictionaryGetTypeID()
    case is NSArray: CFArrayGetTypeID()
    case is NSData: CFDataGetTypeID()
    case is NSError: CFErrorGetTypeID()
    case is NSURL: CFURLGetTypeID()
    case is NSDate: CFDateGetTypeID()
    case is InputStream: CFReadStreamGetTypeID()
    case is OutputStream: CFWriteStreamGetTypeID()
    case is SecTrust: SecTrustGetTypeID()
    case is SecCertificate: SecCertificateGetTypeID()
    case is SecIdentity: SecIdentityGetTypeID()
    case is SecPolicy: SecPolicyGetTypeID()
    case is SecAccessControl: SecAccessControlGetTypeID()
    case is SecKey: SecKeyGetTypeID()
    case let k as any _CFKind: k._cfType
    // Any other object is no more than that to Core Foundation.
    default: 1
    }
}
/// How many hold an object, which is beside its class in what is kept of it.
public func CFGetRetainCount(_ cf: CFTypeRef!) -> CFIndex {
    CFIndex(UnsafeRawPointer(Unmanaged.passUnretained(cf!).toOpaque()).load(fromByteOffset: 8, as: UInt32.self))
}
/// A bundle, which isn't a `Bundle` by itself.
public final class CFBundle: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { 304 }
    let own: Bundle
    init(_ b: Bundle) { own = b }
}
public func CFBundleGetTypeID() -> CFTypeID { 304 }
public func CFBundleGetMainBundle() -> CFBundle! { CFBundle(.main) }
public func CFBundleGetBundleWithIdentifier(_ id: CFString!) -> CFBundle! { Bundle(identifier: id as String).map(CFBundle.init) }
public func CFBundleGetIdentifier(_ b: CFBundle!) -> CFString! { b.own.bundleIdentifier.map { $0 as CFString } }
public func CFBundleGetInfoDictionary(_ b: CFBundle!) -> CFDictionary! { (b.own.infoDictionary ?? [:]) as NSDictionary as CFDictionary }
public func CFBundleGetValueForInfoDictionaryKey(_ b: CFBundle!, _ key: CFString!) -> CFTypeRef! { b.own.object(forInfoDictionaryKey: key as String).map { $0 as AnyObject } }
public func CFBundleCopyBundleURL(_ b: CFBundle!) -> CFURL! { b.own.bundleURL as CFURL }
public func CFCopyTypeIDDescription(_ id: CFTypeID) -> CFString! {
    let names: [CFTypeID: String] = [260: "CTFont", 261: "CTFontDescriptor", 262: "CTGlyphInfo", 263: "CTFontCollection", 264: "CTFrame", 265: "CTFramesetter", 266: "CTLine", 267: "CTRun", 268: "CTRunDelegate", 269: "CTTextTab",
        301: "CTParagraphStyle", 302: "CTTypesetter", 303: "CTRubyAnnotation", 304: "CFBundle", 7: "CFString", 16: "CFNull", 17: "CFSet", 18: "CFDictionary", 19: "CFArray", 20: "CFData", 21: "CFBoolean", 22: "CFNumber", 27: "CFError", 29: "CFURL", 42: "CFDate", 72: "SecTrust", 73: "SecCertificate", 74: "SecPolicy", 75: "SecKey", 76: "SecAccessControl", 78: "SCNetworkReachability", 31: "CFReadStream", 32: "CFWriteStream", 80: "CFHost", 81: "CFSocket", 84: "CFNetService", 85: "CFNetServiceBrowser", 86: "CFNetServiceMonitor"]
    guard let n = names[id] else { unready("CFCopyTypeIDDescription of \(id)") }
    return n as CFString
}
public let kCFNumberNaN: CFNumber! = NSNumber(value: Double.nan), kCFNumberPositiveInfinity: CFNumber! = NSNumber(value: Double.infinity), kCFNumberNegativeInfinity: CFNumber! = NSNumber(value: -Double.infinity)
public func CFNumberIsFloatType(_ n: CFNumber) -> Bool { ["d", "f"].contains(String(cString: n.objCType)) }
@_foreign public enum CFNumberType: CFIndex, Sendable {
    case sInt8Type = 1, sInt16Type, sInt32Type, sInt64Type, float32Type, float64Type, charType, shortType, intType, longType, longLongType, floatType, doubleType, cfIndexType, nsIntegerType, cgFloatType
    public static var maxType: CFNumberType { .cgFloatType }
    /// The one of those with a width that it is the same as
    fileprivate var plain: CFNumberType {
        switch self {
        case .charType: .sInt8Type
        case .shortType: .sInt16Type
        case .intType: .sInt32Type
        case .longType, .longLongType, .cfIndexType, .nsIntegerType: .sInt64Type
        case .floatType: .float32Type
        case .doubleType, .cgFloatType: .float64Type
        default: self
        }
    }
}
/// What it is kept as: one without a sign has room for it in the next larger type.
public func CFNumberGetType(_ n: CFNumber!) -> CFNumberType {
    if n.isBool { return .charType }
    if n is NSDecimalNumber { return .doubleType }
    return switch String(cString: n.objCType) {
    case "c": .sInt8Type
    case "s", "C": .sInt16Type
    case "i", "S": .sInt32Type
    case "f": .float32Type
    case "d": .float64Type
    default: .sInt64Type
    }
}
public func CFNumberGetByteSize(_ n: CFNumber!) -> CFIndex { [1, 2, 4, 8, 4, 8][CFNumberGetType(n).plain.rawValue - 1] }
public func CFNumberCreate(_ a: CFAllocator!, _ type: CFNumberType, _ from: UnsafeRawPointer!) -> CFNumber! {
    switch type.plain {
    case .sInt8Type: NSNumber(value: from.loadUnaligned(as: Int8.self))
    case .sInt16Type: NSNumber(value: from.loadUnaligned(as: Int16.self))
    case .sInt32Type: NSNumber(value: from.loadUnaligned(as: Int32.self))
    case .float32Type: NSNumber(value: from.loadUnaligned(as: Float.self))
    case .float64Type: NSNumber(value: from.loadUnaligned(as: Double.self))
    default: NSNumber(value: from.loadUnaligned(as: Int64.self))
    }
}
/// Whether the number is the same in the type that is asked for
@discardableResult public func CFNumberGetValue(_ n: CFNumber!, _ type: CFNumberType, _ to: UnsafeMutableRawPointer!) -> Bool {
    // One without a sign may also be taken for the one with a sign that has its bits; of a decimal one nobody hears that it was cut.
    func put<T: Equatable>(_ x: T, _ back: NSNumber) -> Bool {
        to.copyMemory(from: [x], byteCount: MemoryLayout<T>.size)
        if n.isDecimal { return true }
        if let x = x as? Double, !n.isReal { return n.hasSign ? Int64(exactly: x) == n.int64Value : UInt64(exactly: x) == n.uint64Value }
        if back == n { return true }
        guard !back.isReal else { return false }
        let (own, size): (Int64, Int) = switch n.kind {
        case 67: (Int64(n.int8Value), 1)
        case 83: (Int64(n.int16Value), 2)
        case 73: (Int64(n.int32Value), 4)
        default: (n.int64Value, n.isReal ? 0 : 8)
        }
        return MemoryLayout<T>.size <= size && back.int64Value == own
    }
    return switch type.plain {
    case .sInt8Type: put(n.int8Value, NSNumber(value: n.int8Value))
    case .sInt16Type: put(n.int16Value, NSNumber(value: n.int16Value))
    case .sInt32Type: put(n.int32Value, NSNumber(value: n.int32Value))
    case .float32Type: put(n.floatValue, NSNumber(value: n.floatValue))
    case .float64Type: put(n.doubleValue, NSNumber(value: n.doubleValue))
    default: put(n.int64Value, NSNumber(value: n.int64Value))
    }
}
public enum CFComparisonResult: CFIndex, Sendable { case compareLessThan = -1, compareEqualTo, compareGreaterThan }
public func CFNumberCompare(_ a: CFNumber!, _ b: CFNumber!, _ context: UnsafeMutableRawPointer!) -> CFComparisonResult { CFComparisonResult(rawValue: a.compare(b).rawValue)! }

// MARK: Words, and what languages do with them

public let kCFNotFound = -1
public typealias CFLocale = NSLocale
public struct CFLocaleIdentifier: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(_ s: CFString) { rawValue = s }; public init(rawValue s: CFString) { rawValue = s } }
public func CFLocaleGetTypeID() -> CFTypeID { 55 }
public func CFLocaleCopyCurrent() -> CFLocale! { Locale.current as NSLocale }
public func CFLocaleGetSystem() -> CFLocale! { NSLocale(localeIdentifier: "") }
public func CFLocaleCreate(_ a: CFAllocator!, _ id: CFLocaleIdentifier!) -> CFLocale! { NSLocale(localeIdentifier: id.rawValue as String) }
public func CFLocaleGetIdentifier(_ l: CFLocale!) -> CFLocaleIdentifier! { CFLocaleIdentifier(l.localeIdentifier as CFString) }
public func CFLocaleCopyPreferredLanguages() -> CFArray! { Locale.preferredLanguages as CFArray }
public func CFStringIsHyphenationAvailableForLocale(_ l: CFLocale!) -> Bool { _native_hyphen_cuts([0x61], l.localeIdentifier) != nil }
public typealias UTF32Char = UInt32
/// The last place before `at` where its word may be cut; what is outside of `limit` is no part of the word.
public func CFStringGetHyphenationLocationBeforeIndex(_ s: CFString!, _ at: CFIndex, _ limit: CFRange, _ options: CFOptionFlags, _ l: CFLocale!, _ sign: UnsafeMutablePointer<UInt32>!) -> CFIndex {
    let end = min(s.length, limit.location + limit.length)
    guard at > limit.location, at <= end else { return kCFNotFound }
    func apart(_ i: Int) -> Bool { let c = s.character(at: i); return c == 0x20 || c == 0xA0 || (9...13).contains(c) || c == 0x2028 || c == 0x2029 || c == 0x3000 }
    var (from, to) = (at - 1, at)
    while from > limit.location, !apart(from - 1) { from -= 1 }
    while to < end, !apart(to) { to += 1 }
    guard let cuts = _native_hyphen_cuts((from..<to).map { s.character(at: $0) }, l.localeIdentifier), let k = (from..<at).last(where: { cuts[$0 - from] }) else { return kCFNotFound }
    sign?.pointee = 0x2D
    return k
}

public let kCFStringTokenizerUnitWord: CFOptionFlags = 0, kCFStringTokenizerUnitSentence: CFOptionFlags = 1, kCFStringTokenizerUnitParagraph: CFOptionFlags = 2, kCFStringTokenizerUnitLineBreak: CFOptionFlags = 3, kCFStringTokenizerUnitWordBoundary: CFOptionFlags = 4
public let kCFStringTokenizerAttributeLatinTranscription: CFOptionFlags = 1 << 16, kCFStringTokenizerAttributeLanguage: CFOptionFlags = 1 << 17
public struct CFStringTokenizerTokenType: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let normal = Self(rawValue: 1), hasSubTokensMask = Self(rawValue: 2), hasDerivedSubTokensMask = Self(rawValue: 4), hasHasNumbersMask = Self(rawValue: 8), hasNonLettersMask = Self(rawValue: 16), isCJWordMask = Self(rawValue: 32) }
/// Goes from one word, sentence, paragraph or piece of a line to the next.
public final class CFStringTokenizer: NSObject {
    fileprivate var units: [UInt16] = [], tokens: [Range<Int>] = [], at = -1
    fileprivate let kind: CFOptionFlags, language: String
    fileprivate init(_ s: CFString, _ r: CFRange, _ options: CFOptionFlags, _ l: CFLocale?) { (kind, language) = (options & 0xFFFF, l?.localeIdentifier ?? ""); super.init(); set(s, r) }
    fileprivate func set(_ s: CFString, _ r: CFRange) {
        let text = s.substring(with: NSRange(location: r.location, length: r.length))
        (units, at) = (Array(text.utf16), -1)
        var ends: [Int] = []
        switch kind {
        case kCFStringTokenizerUnitSentence: ends = _native_breaks(text, 1).map { abs($0) }
        case kCFStringTokenizerUnitParagraph: ends = units.indices.filter { [10, 0x2029].contains(units[$0]) || units[$0] == 13 && ($0 + 1 == units.count || units[$0 + 1] != 10) }.map { $0 + 1 }
        case kCFStringTokenizerUnitLineBreak: let may = _native_line_breaks(units); ends = units.indices.dropFirst().filter { may[$0] }
        default: ends = _native_breaks(text, 0)
        }
        if ends.last.map({ abs($0) }) != units.count { ends.append(units.count) }
        var from = 0
        tokens = []
        // What is no word is passed over, unless the edges of everything are asked for.
        for e in ends { if abs(e) > from, kind != kCFStringTokenizerUnitWord && kind != kCFStringTokenizerUnitWordBoundary || e < 0 || kind == kCFStringTokenizerUnitWordBoundary { tokens.append(r.location + from..<r.location + abs(e)) }; from = abs(e) }
    }
    fileprivate var type: CFStringTokenizerTokenType { tokens.indices.contains(at) ? .normal : [] }
}
public func CFStringTokenizerGetTypeID() -> CFTypeID { 313 }
public func CFStringTokenizerCreate(_ a: CFAllocator!, _ s: CFString!, _ r: CFRange, _ options: CFOptionFlags, _ l: CFLocale!) -> CFStringTokenizer! { CFStringTokenizer(s, r, options, l) }
public func CFStringTokenizerSetString(_ t: CFStringTokenizer!, _ s: CFString!, _ r: CFRange) { t.set(s, r) }
@discardableResult public func CFStringTokenizerAdvanceToNextToken(_ t: CFStringTokenizer!) -> CFStringTokenizerTokenType { t.at = min(t.at + 1, t.tokens.count); return t.type }
@discardableResult public func CFStringTokenizerGoToTokenAtIndex(_ t: CFStringTokenizer!, _ i: CFIndex) -> CFStringTokenizerTokenType { t.at = t.tokens.firstIndex { $0.contains(i) } ?? -1; return t.type }
public func CFStringTokenizerGetCurrentTokenRange(_ t: CFStringTokenizer!) -> CFRange { t.tokens.indices.contains(t.at) ? CFRangeMake(t.tokens[t.at].lowerBound, t.tokens[t.at].count) : CFRangeMake(kCFNotFound, 0) }
public func CFStringTokenizerCopyCurrentTokenAttribute(_ t: CFStringTokenizer!, _ what: CFOptionFlags) -> CFTypeRef! { unready("what a CFStringTokenizer says of a word besides where it is") }

public typealias CFStringEncoding = UInt32
public enum CFStringEncodings: CFIndex, Sendable {
    case dosLatinUS = 0x400, dosGreek = 0x405, dosBalticRim, dosLatin1 = 0x410, dosGreek1, dosLatin2, dosCyrillic, dosTurkish, dosPortuguese, dosIcelandic, dosHebrew, dosCanadianFrench, dosArabic, dosNordic, dosRussian, dosGreek2, dosThai
    case dosJapanese = 0x420, dosChineseSimplif, dosKorean, dosChineseTrad, windowsLatin2 = 0x501, windowsCyrillic, windowsGreek, windowsLatin5, windowsHebrew, windowsArabic, windowsBalticRim, windowsVietnamese
    case isoLatin2 = 0x202, isoLatin3, isoLatin4, isoLatinCyrillic, isoLatinArabic, isoLatinGreek, isoLatinHebrew, isoLatin5, isoLatin6, isoLatinThai
    case GB_2312_80 = 0x630, GBK_95, GB_18030_2000, ISO_2022_JP = 0x820, EUC_JP = 0x920, EUC_CN = 0x930, EUC_TW, EUC_KR = 0x940, shiftJIS = 0xA01, KOI8_R, big5, macRomanLatin1, HZ_GB_2312, big5_HKSCS_1999, VISCII, KOI8_U, big5_E
}
/// Those that Foundation has a number of its own for.
private let encodings: [(CFStringEncoding, UInt)] = [(0, 30), (0x500, 12), (0x201, 5), (0xB01, 2), (0x600, 1), (0x08000100, 4), (0xBFF, 7), (0x100, 10), (0x202, 9), (0x920, 3), (0x420, 8), (0x501, 15), (0x502, 11), (0x503, 13), (0x504, 14), (0x820, 21), (0x21, 6)]
public func CFStringConvertEncodingToNSStringEncoding(_ e: CFStringEncoding) -> UInt { encodings.first { $0.0 == e }?.1 ?? UInt(e) | 0x80000000 }
public func CFStringConvertNSStringEncodingToEncoding(_ e: UInt) -> CFStringEncoding { encodings.first { $0.1 == e }?.0 ?? CFStringEncoding(truncatingIfNeeded: e & 0x7FFFFFFF) }
public enum CFStringBuiltInEncodings: CFStringEncoding, Sendable {
    case macRoman = 0, windowsLatin1 = 0x500, isoLatin1 = 0x201, nextStepLatin = 0xB01, ASCII = 0x600, unicode = 0x100, UTF8 = 0x8000100, nonLossyASCII = 0xBFF
    case UTF16BE = 0x10000100, UTF16LE = 0x14000100, UTF32 = 0xC000100, UTF32BE = 0x18000100, UTF32LE = 0x1C000100
    public static var UTF16: CFStringBuiltInEncodings { .unicode }
}

// ---- the parts of a URL, as bytes ----

public enum CFURLComponentType: CFIndex, Sendable {
    case scheme = 1, netLocation, path, resourceSpecifier, user, password, userInfo, host, port, parameterString, query, fragment
}
public func CFURLGetString(_ url: CFURL) -> CFString! { url.relativeString as CFString }
@_foreign public enum CFURLPathStyle: CFIndex, Sendable { case cfurlposixPathStyle, cfurlhfsPathStyle, cfurlWindowsPathStyle }
public func CFURLCreateWithString(_ allocator: CFAllocator!, _ text: CFString!, _ baseURL: CFURL!) -> CFURL! { URL(string: text as String, relativeTo: baseURL.map { $0 as URL }) as CFURL? }
public func CFURLCreateWithFileSystemPath(_ allocator: CFAllocator!, _ path: CFString!, _ style: CFURLPathStyle, _ isDirectory: Bool) -> CFURL! {
    if style != .cfurlposixPathStyle { unready("a path of another system than this") }
    return URL(fileURLWithPath: path as String, isDirectory: isDirectory) as CFURL
}
public func CFURLCopyFileSystemPath(_ url: CFURL, _ style: CFURLPathStyle) -> CFString! {
    if style != .cfurlposixPathStyle { unready("a path of another system than this") }
    return (url as URL).path as CFString
}
public func CFURLGetBaseURL(_ url: CFURL) -> CFURL! { url.baseURL.map { $0 as CFURL } }
public func CFURLCopyAbsoluteURL(_ url: CFURL) -> CFURL! { url.absoluteURL.map { $0 as CFURL } }
public func CFURLGetBytes(_ url: CFURL, _ buffer: UnsafeMutablePointer<UInt8>!, _ bufferLength: CFIndex) -> CFIndex {
    let all = Array(url.relativeString.utf8)
    guard let buffer else { return all.count }
    if all.count > bufferLength { return -1 }
    buffer.update(from: all, count: all.count)
    return all.count
}
public func CFURLCreateAbsoluteURLWithBytes(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ encoding: CFStringEncoding, _ baseURL: CFURL!, _ useCompatibilityMode: Bool) -> CFURL! {
    guard encoding == CFStringBuiltInEncodings.ASCII.rawValue || encoding == CFStringBuiltInEncodings.UTF8.rawValue else { unready("a URL of bytes in the encoding \(encoding)") }
    guard let text = String(validating: UnsafeBufferPointer(start: bytes, count: length), as: UTF8.self) else { return nil }
    return URL(string: text, relativeTo: baseURL.map { $0 as URL })?.absoluteURL as CFURL?
}
// Who calls a function of C gives it bytes of no type too.
@_disfavoredOverload public func CFURLCreateAbsoluteURLWithBytes(_ allocator: CFAllocator!, _ bytes: UnsafeRawPointer?, _ length: CFIndex, _ encoding: CFStringEncoding, _ baseURL: CFURL!, _ useCompatibilityMode: Bool) -> CFURL! {
    CFURLCreateAbsoluteURLWithBytes(allocator, bytes?.assumingMemoryBound(to: UInt8.self), length, encoding, baseURL, useCompatibilityMode)
}
/// Where a part is, and with what separates it from the others: where that would be if there is none. What has no `/` after its scheme has but that and the rest.
public func CFURLGetByteRangeForComponent(_ url: CFURL, _ component: CFURLComponentType, _ rangeIncludingSeparators: UnsafeMutablePointer<CFRange>!) -> CFRange {
    let all = Array(url.relativeString.utf8), end = all.count
    func first(of these: String, from: Int, to: Int) -> Int? { all[from..<to].firstIndex { these.utf8.contains($0) } }
    func tell(_ part: Range<Int>?, _ whole: Range<Int>?) -> CFRange {
        rangeIncludingSeparators?.pointee = whole.map { CFRange(location: $0.lowerBound, length: $0.count) } ?? CFRange(location: kCFNotFound, length: 0)
        return part.map { CFRange(location: $0.lowerBound, length: $0.count) } ?? CFRange(location: kCFNotFound, length: 0)
    }
    var scheme = 0
    if let at = first(of: ":/?#", from: 0, to: end), at > 0, all[at] == UInt8(ascii: ":") { scheme = at }
    let after = scheme > 0 ? scheme + 1 : 0
    if scheme > 0, after == end || all[after] != UInt8(ascii: "/") {
        switch component {
        case .scheme: return tell(0..<scheme, 0..<after)
        case .resourceSpecifier: return after == end ? tell(nil, end..<end) : tell(after..<end, scheme..<end)
        default: return tell(nil, nil)
        }
    }
    let hasNet = all[after...].starts(with: "//".utf8), net = hasNet ? after + 2 : after
    let path = hasNet ? first(of: "/?#", from: net, to: end) ?? end : net
    let query = first(of: "?#", from: path, to: end) ?? end
    let fragment = first(of: "#", from: query, to: end) ?? end
    let info = all[net..<path].lastIndex(of: UInt8(ascii: "@")), host = info.map { $0 + 1 } ?? net
    let user = info.map { first(of: ":", from: net, to: $0) ?? $0 } ?? net
    var port = path
    if let at = all[host..<path].lastIndex(of: UInt8(ascii: ":")), all[at..<path].firstIndex(of: UInt8(ascii: "]")) == nil { port = at }
    switch component {
    case .scheme: return scheme > 0 ? tell(0..<scheme, 0..<net) : tell(nil, 0..<0)
    case .netLocation: return path > net ? tell(net..<path, scheme..<path) : tell(nil, net..<net)
    case .path:
        if path == net, path == query { return tell(nil, path..<path) }
        return tell(path..<query, (path > net ? path : scheme)..<(query < end ? query + 1 : query))
    case .resourceSpecifier: return query < end ? tell(query + 1..<end, query..<end) : tell(nil, end..<end)
    case .user: return info != nil ? tell(net..<user, scheme..<user + 1) : tell(nil, net..<net)
    case .password:
        guard let info, user < info else { return tell(nil, user..<user) }
        return tell(user + 1..<info, user..<info + 1)
    case .userInfo: return info.map { tell(net..<$0, scheme..<$0 + 1) } ?? tell(nil, net..<net)
    case .host: return path > net ? tell(host..<port, (info ?? scheme)..<(port < path ? port + 1 : port)) : tell(nil, net..<net)
    case .port: return port < path ? tell(port + 1..<path, port..<path) : tell(nil, path..<path)
    case .parameterString: return tell(nil, nil)
    case .query:
        guard query < end, all[query] == UInt8(ascii: "?") else { return tell(nil, query..<query) }
        return tell(query + 1..<fragment, query..<(fragment < end ? fragment + 1 : fragment))
    case .fragment: return fragment < end ? tell(fragment + 1..<end, fragment..<end) : tell(nil, end..<end)
    }
}
// MARK: Notifications


// MARK: Arrays, dictionaries and texts by function

public func CFArrayGetCount(_ a: CFArray) -> CFIndex { a.count }
public func CFArrayGetValueAtIndex(_ a: CFArray, _ i: CFIndex) -> UnsafeRawPointer! { UnsafeRawPointer(Unmanaged.passUnretained(a.object(at: i) as AnyObject).toOpaque()) }
public func CFDictionaryGetCount(_ d: CFDictionary) -> CFIndex { d.count }
public func CFDictionaryGetValue(_ d: CFDictionary, _ key: UnsafeRawPointer!) -> UnsafeRawPointer! { d.object(forKey: Unmanaged<AnyObject>.fromOpaque(key).takeUnretainedValue()).map { UnsafeRawPointer(Unmanaged.passUnretained($0 as AnyObject).toOpaque()) } }
private func _looks(_ d: CFDictionary?) -> [NSAttributedString.Key: Any] { var out: [NSAttributedString.Key: Any] = [:]; for (k, v) in d ?? NSDictionary() { out[NSAttributedString.Key(rawValue: (k as? NSString).map { $0 as String } ?? k as! String)] = v }; return out }
public func CFAttributedStringCreate(_ a: CFAllocator?, _ s: CFString!, _ looks: CFDictionary!) -> CFAttributedString! { NSAttributedString(string: s as String, attributes: _looks(looks)) }
public func CFAttributedStringCreateMutable(_ a: CFAllocator?, _ most: CFIndex) -> CFMutableAttributedString! { NSMutableAttributedString() }
public func CFAttributedStringCreateMutableCopy(_ a: CFAllocator?, _ most: CFIndex, _ s: CFAttributedString!) -> CFMutableAttributedString! { NSMutableAttributedString(attributedString: s) }
public func CFAttributedStringGetLength(_ s: CFAttributedString!) -> CFIndex { s.length }
public func CFAttributedStringGetString(_ s: CFAttributedString!) -> CFString! { s.string as CFString }
public func CFAttributedStringReplaceString(_ s: CFMutableAttributedString!, _ r: CFRange, _ with: CFString!) { s.replaceCharacters(in: NSRange(location: r.location, length: r.length), with: with as String) }
public func CFAttributedStringSetAttribute(_ s: CFMutableAttributedString!, _ r: CFRange, _ key: CFString!, _ v: CFTypeRef!) { s.addAttribute(NSAttributedString.Key(rawValue: key as String), value: v!, range: NSRange(location: r.location, length: r.length)) }
public func CFAttributedStringSetAttributes(_ s: CFMutableAttributedString!, _ r: CFRange, _ looks: CFDictionary!, _ clears: Bool) { let range = NSRange(location: r.location, length: r.length); if clears { s.setAttributes(_looks(looks), range: range) } else { s.addAttributes(_looks(looks), range: range) } }
public func CFAttributedStringRemoveAttribute(_ s: CFMutableAttributedString!, _ r: CFRange, _ key: CFString!) { s.removeAttribute(NSAttributedString.Key(rawValue: key as String), range: NSRange(location: r.location, length: r.length)) }
public func CFAttributedStringBeginEditing(_ s: CFMutableAttributedString!) { s.beginEditing() }
public func CFAttributedStringEndEditing(_ s: CFMutableAttributedString!) { s.endEditing() }
public struct CFNotificationName: Hashable, RawRepresentable, @unchecked Sendable { public let rawValue: CFString; public init(_ s: CFString) { rawValue = s }; public init(rawValue s: CFString) { rawValue = s } }
public enum CFNotificationSuspensionBehavior: Int, Sendable { case drop = 1, coalesce, hold, deliverImmediately }
public typealias CFNotificationCallback = @convention(c) (CFNotificationCenter?, UnsafeMutableRawPointer?, CFNotificationName?, UnsafeRawPointer?, CFDictionary?) -> Void
/// Those between processes have a name and nothing else, and are told of on the main run loop. Here they stay in the process, and go
/// between a test of the interface and its app.
public final class CFNotificationCenter: NSObject, @unchecked Sendable {
    fileprivate static let darwin = CFNotificationCenter(), local = CFNotificationCenter()
    fileprivate struct Who { let observer: UnsafeRawPointer?, name: String?, object: UnsafeRawPointer?, call: CFNotificationCallback }
    private let lock = NSLock()
    private var all: [Who] = []
    fileprivate func add(_ w: Who) { lock.withLock { all.append(w) } }
    fileprivate func remove(_ which: (Who) -> Bool) { lock.withLock { all.removeAll(where: which) } }
    fileprivate func tell(_ name: String, _ object: UnsafeRawPointer?, _ info: CFDictionary?) {
        for w in lock.withLock({ all }) where (w.name == nil || w.name == name) && (w.object == nil || w.object == object) { w.call(self, UnsafeMutableRawPointer(mutating: w.observer), CFNotificationName(name as CFString), object, info) }
    }
}
public enum _DarwinNotes {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var counts: [String: Int] = [:], ears: [Int32: (String, DispatchQueue, (Int32) -> Void)] = [:], last: Int32 = 0
    /// Who tells other processes of them
    nonisolated(unsafe) public static var also: ((String) -> Void)?
    /// Asks the others for what they have posted, where nobody else brings it.
    nonisolated(unsafe) public static var pull: (() -> Void)?
    nonisolated(unsafe) private static var own: [String: Int] = [:]
    /// How often each was posted in this process, for the others
    public static var posted: [String: Int] { lock.withLock { own } }
    /// How often one of this name was posted
    public static func count(_ name: String) -> Int { lock.withLock { counts[name] ?? 0 } }
    public static func post(_ name: String, here: Bool = false) {
        let who = lock.withLock { counts[name, default: 0] += 1; if !here { own[name, default: 0] += 1 }; return ears.filter { $0.value.0 == name } }
        for (token, w) in who { w.1.async { w.2(token) } }
        RunLoop.main.perform(inModes: [.common]) { CFNotificationCenter.darwin.tell(name, nil, nil) }
        if !here { also?(name) }
    }
    static func add(_ name: String, _ q: DispatchQueue, _ f: @escaping (Int32) -> Void) -> Int32 { lock.withLock { last += 1; ears[last] = (name, q, f); return last } }
    static func remove(_ t: Int32) -> Bool { lock.withLock { ears.removeValue(forKey: t) != nil } }
}
public func CFNotificationCenterGetDarwinNotifyCenter() -> CFNotificationCenter! { .darwin }
public func CFNotificationCenterGetLocalCenter() -> CFNotificationCenter! { .local }
public func CFNotificationCenterAddObserver(_ c: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ call: CFNotificationCallback!, _ name: CFString!, _ object: UnsafeRawPointer!, _ how: CFNotificationSuspensionBehavior) { c.add(.init(observer: observer, name: name.map { $0 as String }, object: object, call: call)) }
public func CFNotificationCenterRemoveObserver(_ c: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!) { c.remove { $0.observer == observer && (name == nil || $0.name == name.rawValue as String) && (object == nil || $0.object == object) } }
public func CFNotificationCenterRemoveEveryObserver(_ c: CFNotificationCenter!, _ observer: UnsafeRawPointer!) { c.remove { $0.observer == observer } }
public func CFNotificationCenterPostNotification(_ c: CFNotificationCenter!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!, _ info: CFDictionary!, _ now: Bool) { if c === CFNotificationCenter.darwin { _DarwinNotes.post(name.rawValue as String) } else { c.tell(name.rawValue as String, object, info) } }
public func CFNotificationCenterPostNotificationWithOptions(_ c: CFNotificationCenter!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!, _ info: CFDictionary!, _ options: CFOptionFlags) { CFNotificationCenterPostNotification(c, name, object, info, true) }
@discardableResult public func notify_post(_ name: UnsafePointer<CChar>!) -> UInt32 { _DarwinNotes.post(String(cString: name)); return 0 }
public typealias notify_handler_t = @convention(block) (Int32) -> Void
public func notify_register_dispatch(_ name: UnsafePointer<CChar>!, _ token: UnsafeMutablePointer<Int32>!, _ q: DispatchQueue!, _ f: notify_handler_t!) -> UInt32 { token.pointee = _DarwinNotes.add(String(cString: name), q, f); return 0 }
@discardableResult public func notify_cancel(_ token: Int32) -> UInt32 { _DarwinNotes.remove(token) ? 0 : 2 }
