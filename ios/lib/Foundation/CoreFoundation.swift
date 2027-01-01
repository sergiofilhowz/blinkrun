// Core Foundation's types are Foundation's own, as on an iPhone, where one is the other for free.

public typealias CFString = NSString
public typealias CFData = NSData
public typealias CFMutableData = NSMutableData
public typealias CFDictionary = NSDictionary
public typealias CFMutableDictionary = NSMutableDictionary
public typealias CFArray = NSArray
public typealias CFMutableArray = NSMutableArray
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

public let kCFNotFound: CFIndex = -1
public typealias CFStringEncoding = UInt32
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
