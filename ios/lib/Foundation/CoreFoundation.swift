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
public func CFErrorGetCode(_ error: CFError) -> Int { error.code }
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
public func CFGetTypeID(_ of: CFTypeRef) -> CFTypeID {
    switch of {
    case let n as NSNumber: ["c", "B"].contains(String(cString: n.objCType)) ? CFBooleanGetTypeID() : CFNumberGetTypeID()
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
    default: unready("CFGetTypeID of a \(type(of: of))")
    }
}
public func CFCopyTypeIDDescription(_ id: CFTypeID) -> CFString! {
    let names: [CFTypeID: String] = [7: "CFString", 16: "CFNull", 17: "CFSet", 18: "CFDictionary", 19: "CFArray", 20: "CFData", 21: "CFBoolean", 22: "CFNumber", 27: "CFError", 29: "CFURL", 42: "CFDate", 72: "SecTrust", 73: "SecCertificate", 74: "SecPolicy", 75: "SecKey", 76: "SecAccessControl"]
    guard let n = names[id] else { unready("CFCopyTypeIDDescription of \(id)") }
    return n as CFString
}
public func CFNumberIsFloatType(_ n: CFNumber) -> Bool { ["d", "f"].contains(String(cString: n.objCType)) }

@discardableResult public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result { try body() }
