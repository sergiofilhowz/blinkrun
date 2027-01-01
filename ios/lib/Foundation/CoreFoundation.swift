// Core Foundation's types are Foundation's own, as on an iPhone, where one is the other for free.

public typealias CFString = NSString
public typealias CFData = NSData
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
public let kCFBooleanTrue: CFBoolean! = NSNumber(value: true)
public let kCFBooleanFalse: CFBoolean! = NSNumber(value: false)
public let kCFErrorDomainCFNetwork = "kCFErrorDomainCFNetwork" as CFString

public struct CFRange: Equatable, Sendable {
    public var location: Int, length: Int
    public init() { (location, length) = (0, 0) }
    public init(location: Int, length: Int) { (self.location, self.length) = (location, length) }
}
public func CFRangeMake(_ location: Int, _ length: Int) -> CFRange { CFRange(location: location, length: length) }

public func CFAbsoluteTimeGetCurrent() -> CFAbsoluteTime { Date().timeIntervalSinceReferenceDate }
public typealias CFErrorDomain = CFString
public func CFErrorGetCode(_ error: CFError) -> Int { error.code }
public func CFErrorGetDomain(_ error: CFError) -> CFErrorDomain! { error.domain as CFString }
public func CFErrorCopyUserInfo(_ error: CFError) -> CFDictionary! { error.userInfo as CFDictionary }
public func CFErrorCopyFailureReason(_ error: CFError) -> CFString! { error.localizedFailureReason.map { $0 as CFString } }
public func CFErrorCopyRecoverySuggestion(_ error: CFError) -> CFString! { error.localizedRecoverySuggestion.map { $0 as CFString } }
public func CFErrorCopyDescription(_ error: CFError) -> CFString { error.localizedDescription as CFString }
public func CFStringGetLength(_ s: CFString) -> CFIndex { s.length }
public func CFEqual(_ a: CFTypeRef!, _ b: CFTypeRef!) -> Bool { a === b || (a as? NSObject)?.isEqual(b) ?? false }

public func CFStringGetTypeID() -> CFTypeID { 7 }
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
    case is SecTrust: SecTrustGetTypeID()
    case is SecCertificate: SecCertificateGetTypeID()
    case is SecPolicy: SecPolicyGetTypeID()
    case is SecAccessControl: SecAccessControlGetTypeID()
    case is SecKey: SecKeyGetTypeID()
    case let k as any _CFKind: k._cfType
    default: unready("CFGetTypeID of a \(type(of: of))")
    }
}
public func CFCopyTypeIDDescription(_ id: CFTypeID) -> CFString! {
    let names: [CFTypeID: String] = [7: "CFString", 16: "CFNull", 17: "CFSet", 18: "CFDictionary", 19: "CFArray", 20: "CFData", 21: "CFBoolean", 22: "CFNumber", 27: "CFError", 29: "CFURL", 42: "CFDate", 72: "SecTrust", 73: "SecCertificate", 74: "SecPolicy", 75: "SecKey", 76: "SecAccessControl", 78: "SCNetworkReachability"]
    guard let n = names[id] else { unready("CFCopyTypeIDDescription of \(id)") }
    return n as CFString
}
public func CFNumberIsFloatType(_ n: CFNumber) -> Bool { ["d", "f"].contains(String(cString: n.objCType)) }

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
public func CFStringGetHyphenationLocationBeforeIndex(_ s: CFString!, _ at: CFIndex, _ limit: CFRange, _ options: CFOptionFlags, _ l: CFLocale!, _ sign: UnsafeMutablePointer<UTF32Char>!) -> CFIndex {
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

// MARK: Notifications


// MARK: Arrays, dictionaries and texts by function

public func CFArrayGetCount(_ a: CFArray) -> CFIndex { a.count }
public func CFArrayGetValueAtIndex(_ a: CFArray, _ i: CFIndex) -> UnsafeRawPointer! { UnsafeRawPointer(Unmanaged.passUnretained(a.object(at: i) as AnyObject).toOpaque()) }
public func CFDictionaryGetCount(_ d: CFDictionary) -> CFIndex { d.count }
public func CFDictionaryGetValue(_ d: CFDictionary, _ key: UnsafeRawPointer!) -> UnsafeRawPointer! { d.object(forKey: Unmanaged<AnyObject>.fromOpaque(key).takeUnretainedValue()).map { UnsafeRawPointer(Unmanaged.passUnretained($0 as AnyObject).toOpaque()) } }
public typealias CFAttributedString = NSAttributedString
public typealias CFMutableAttributedString = NSMutableAttributedString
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
