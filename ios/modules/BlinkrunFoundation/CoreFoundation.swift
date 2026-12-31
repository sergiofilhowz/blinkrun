import Foundation

// Core Foundation's types are Foundation's own, as on an iPhone, where one bridges to the other for free.
public typealias CFString = NSString
public typealias CFData = NSData
public typealias CFMutableData = NSMutableData
public typealias CFDictionary = NSDictionary
public typealias CFMutableDictionary = NSMutableDictionary
public typealias CFArray = NSArray
public typealias CFURL = NSURL
public typealias CFNumber = NSNumber
public typealias CFBoolean = NSNumber
public typealias CFTypeRef = AnyObject
public typealias CFError = NSError
public typealias CFTypeID = UInt
public typealias CFIndex = Int
public typealias CFTimeInterval = Double
public typealias CFAbsoluteTime = Double
public final class CFAllocator: @unchecked Sendable {}
public let kCFAllocatorDefault: CFAllocator? = nil
nonisolated(unsafe) public let kCFBooleanTrue: CFBoolean! = true
nonisolated(unsafe) public let kCFBooleanFalse: CFBoolean! = false

public struct CFRange: Equatable, Sendable {
    public var location: Int, length: Int
    public init() { (location, length) = (0, 0) }
    public init(location: Int, length: Int) { (self.location, self.length) = (location, length) }
}

public func CFAbsoluteTimeGetCurrent() -> CFAbsoluteTime { Date().timeIntervalSinceReferenceDate }
public func CFErrorGetCode(_ error: CFError) -> Int { error.code }
public func CFErrorCopyDescription(_ error: CFError) -> CFString { error.localizedDescription as CFString }
public func CFArrayGetCount(_ array: CFArray) -> Int { array.count }
public func CFArrayGetValueAtIndex(_ array: CFArray, _ at: Int) -> UnsafeRawPointer! {
    guard let own = array as? CFObjects else { unready("CFArrayGetValueAtIndex of an array that isn't a system's own") }
    return UnsafeRawPointer(Unmanaged.passUnretained(own.all[at]).toOpaque())
}
/// An array whose objects stay the ones they are: Linux's own gives a new dictionary of Swift's for each that it holds.
public final class CFObjects: NSArray, @unchecked Sendable {
    let all: [AnyObject]
    public init(own: [AnyObject]) { all = own; super.init(objects: nil, count: 0) }
    public required init(objects: UnsafePointer<AnyObject>?, count: Int) { all = Array(UnsafeBufferPointer(start: objects, count: count)); super.init(objects: nil, count: 0) }
    public required init?(coder: NSCoder) { unready("an array out of an archive") }
    public required convenience init(arrayLiteral all: Any...) { self.init(own: all.map { $0 as AnyObject }) }
    public override var count: Int { all.count }
    public override func object(at: Int) -> Any { all[at] }
}
public func CFDictionarySetValue(_ to: CFMutableDictionary, _ key: UnsafeRawPointer?, _ value: UnsafeRawPointer?) {
    guard let key, let value else { return }
    to.setObject(Unmanaged<AnyObject>.fromOpaque(value).takeUnretainedValue(), forKey: Unmanaged<NSString>.fromOpaque(key).takeUnretainedValue())
}

public func CFBooleanGetTypeID() -> CFTypeID { 21 }
public func CFNumberGetTypeID() -> CFTypeID { 22 }
public func CFStringGetTypeID() -> CFTypeID { 7 }
public func CFGetTypeID(_ of: CFTypeRef) -> CFTypeID {
    switch of {
    case let n as NSNumber: ["c", "B"].contains(String(cString: n.objCType)) ? CFBooleanGetTypeID() : CFNumberGetTypeID()
    case is NSString: CFStringGetTypeID()
    default: unready("CFGetTypeID of a \(type(of: of))")
    }
}
public func CFNumberIsFloatType(_ n: CFNumber) -> Bool { ["d", "f"].contains(String(cString: n.objCType)) }

// MARK: The run loop

public struct CFRunLoopActivity: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let entry = Self(rawValue: 1), beforeTimers = Self(rawValue: 2), beforeSources = Self(rawValue: 4), beforeWaiting = Self(rawValue: 32)
    public static let afterWaiting = Self(rawValue: 64), exit = Self(rawValue: 128), allActivities = Self(rawValue: 0x0FFF_FFFF)
}
public struct CFRunLoopMode: Hashable, Sendable {
    public let rawValue: String
    public static let defaultMode = Self(rawValue: "kCFRunLoopDefaultMode"), commonModes = Self(rawValue: "kCFRunLoopCommonModes")
}
public final class CFRunLoop: @unchecked Sendable {
    let own: RunLoop
    init(_ own: RunLoop) { self.own = own }
    static let main = CFRunLoop(.main)
    /// The observers of the main run loop, for whoever turns it.
    nonisolated(unsafe) public fileprivate(set) static var observers: [CFRunLoopObserver] = []
}
public final class CFRunLoopObserver: @unchecked Sendable {
    public let activities: CFRunLoopActivity, repeats: Bool, order: Int, told: (CFRunLoopObserver?, CFRunLoopActivity) -> Void
    init(_ activities: CFRunLoopActivity, _ repeats: Bool, _ order: Int, _ told: @escaping (CFRunLoopObserver?, CFRunLoopActivity) -> Void) {
        (self.activities, self.repeats, self.order, self.told) = (activities, repeats, order, told)
    }
}
public func CFRunLoopGetMain() -> CFRunLoop! { .main }
public func CFRunLoopGetCurrent() -> CFRunLoop! { Thread.isMainThread ? .main : CFRunLoop(.current) }
public func CFRunLoopObserverCreateWithHandler(_ allocator: CFAllocator?, _ activities: UInt, _ repeats: Bool, _ order: Int, _ told: ((CFRunLoopObserver?, CFRunLoopActivity) -> Void)!) -> CFRunLoopObserver! {
    CFRunLoopObserver(CFRunLoopActivity(rawValue: activities), repeats, order, told)
}
public func CFRunLoopAddObserver(_ loop: CFRunLoop!, _ observer: CFRunLoopObserver!, _ mode: CFRunLoopMode!) {
    if !CFRunLoop.observers.contains(where: { $0 === observer }) { CFRunLoop.observers.append(observer) }
}
public func CFRunLoopRemoveObserver(_ loop: CFRunLoop!, _ observer: CFRunLoopObserver!, _ mode: CFRunLoopMode!) { CFRunLoop.observers.removeAll { $0 === observer } }
public func CFRunLoopWakeUp(_ loop: CFRunLoop!) { loop.own.perform {} }

@discardableResult public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result { try body() }

public func CFStringGetLength(_ s: CFString) -> CFIndex { s.length }
nonisolated(unsafe) public let kCFErrorDomainCFNetwork = "kCFErrorDomainCFNetwork" as CFString
