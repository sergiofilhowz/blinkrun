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
