@_exported import Foundation
import Native
import Network

// Whether there is a way to an address or a name: the network's state is the one that NWPathMonitor tells.

public struct SCNetworkReachabilityFlags: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let transientConnection = Self(rawValue: 1), reachable = Self(rawValue: 2), connectionRequired = Self(rawValue: 4), connectionOnTraffic = Self(rawValue: 8), interventionRequired = Self(rawValue: 16), connectionOnDemand = Self(rawValue: 32)
    public static let isLocalAddress = Self(rawValue: 1 << 16), isDirect = Self(rawValue: 1 << 17), isWWAN = Self(rawValue: 1 << 18), connectionAutomatic = Self(rawValue: 8)
}
public typealias SCNetworkReachabilityCallBack = @convention(c) (SCNetworkReachability, SCNetworkReachabilityFlags, UnsafeMutableRawPointer?) -> Void
public struct SCNetworkReachabilityContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer?
    public var retain: (@convention(c) (UnsafeRawPointer) -> UnsafeRawPointer)?, release: (@convention(c) (UnsafeRawPointer) -> Void)?, copyDescription: (@convention(c) (UnsafeRawPointer) -> Unmanaged<CFString>)?
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer?, retain: (@convention(c) (UnsafeRawPointer) -> UnsafeRawPointer)?, release: (@convention(c) (UnsafeRawPointer) -> Void)?, copyDescription: (@convention(c) (UnsafeRawPointer) -> Unmanaged<CFString>)?) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}

public final class SCNetworkReachability: Hashable, _CFKind, CustomStringConvertible, @unchecked Sendable {
    fileprivate enum Target { case name(String), address(_Address) }
    fileprivate let target: Target
    fileprivate init(_ t: Target) { target = t }
    public static func == (a: SCNetworkReachability, b: SCNetworkReachability) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
    public var _cfType: CFTypeID { SCNetworkReachabilityGetTypeID() }
    public var description: String {
        let what = switch target { case .name(let n): "name = \(n)"; case .address(let a): "address = \(a.text)" }
        return "<SCNetworkReachability \(Unmanaged.passUnretained(self).toOpaque()) [0x0]> {\(what)}"
    }

    /// What is so with the network as it is; a name is looked up by who is told of changes, and not by who only asks.
    fileprivate func flags(_ p: NWPath) -> SCNetworkReachabilityFlags {
        if case .address(let a) = target, a.isLoopback { return .reachable }
        if case .name("localhost") = target { return .reachable }
        guard p.status == .satisfied else { return [] }
        if case .address(let a) = target, !a.isV6, a.host[0] == 169, a.host[1] == 254 { return [.reachable, .isDirect] }
        return p.usesInterfaceType(.cellular) ? [.reachable, .isWWAN] : .reachable
    }

    // MARK: Who is told

    fileprivate var callback: SCNetworkReachabilityCallBack?, context = SCNetworkReachabilityContext()
    fileprivate var loops: [(loop: CFRunLoop, mode: CFString)] = [], queue: DispatchQueue?
    private var monitor: NWPathMonitor?, last: SCNetworkReachabilityFlags?
    private func hold(_ info: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer? { guard let info, let retain = context.retain else { return info }; return UnsafeMutableRawPointer(mutating: retain(info)) }
    private func drop(_ info: UnsafeMutableRawPointer?) { if let info, let release = context.release { release(info) } }
    fileprivate func set(_ f: SCNetworkReachabilityCallBack?, _ c: SCNetworkReachabilityContext?) {
        drop(context.info)
        context = c ?? SCNetworkReachabilityContext()
        context.info = hold(context.info)
        callback = f
    }
    deinit { monitor?.cancel(); drop(context.info) }

    /// One that is an address is told when something changes; one that is a name, also when it was found or not.
    fileprivate func begin() {
        guard monitor == nil else { return }
        if case .address = target { last = flags(NWPathMonitor.network) } else { last = nil }
        let m = NWPathMonitor()
        m.pathUpdateHandler = { [weak self] p in self?.changed(p) }
        m.start(queue: DispatchQueue(label: "SCNetworkReachability"))
        monitor = m
    }
    fileprivate func end() { if loops.isEmpty, queue == nil { monitor?.cancel(); monitor = nil } }
    private func changed(_ p: NWPath) {
        var f = flags(p)
        if case .name(let n) = target, !f.isEmpty, case .failure = _addresses(of: n) { f = [] }
        guard f != last, monitor != nil else { return }
        last = f
        if let queue { queue.async { self.tell(f) }; return }
        // It is told once, in whichever of its modes the loop comes to first.
        var told = false
        for (loop, mode) in loops { CFRunLoopPerformBlock(loop, mode) { if !told { told = true; self.tell(f) } }; CFRunLoopWakeUp(loop) }
    }
    private func tell(_ f: SCNetworkReachabilityFlags) {
        guard let callback, monitor != nil else { return }
        let info = hold(context.info)
        callback(self, f, info)
        drop(info)
    }
}

public func SCNetworkReachabilityGetTypeID() -> CFTypeID { 78 }
public func SCNetworkReachabilityCreateWithName(_ allocator: CFAllocator?, _ nodename: UnsafePointer<CChar>) -> SCNetworkReachability? {
    let n = String(cString: nodename)
    if n.isEmpty { return wrong(nil) }
    return SCNetworkReachability(_Address(n).map { .address($0) } ?? .name(n))
}
public func SCNetworkReachabilityCreateWithAddress(_ allocator: CFAllocator?, _ address: UnsafePointer<sockaddr>) -> SCNetworkReachability? {
    let a = UnsafeRawPointer(address)
    switch (Int32(address.pointee.sa_family), address.pointee.sa_len) {
    case (AF_INET, 16...): return SCNetworkReachability(.address(_Address(v4: Array(UnsafeRawBufferPointer(start: a + 4, count: 4)))))
    case (AF_INET6, 28...): return SCNetworkReachability(.address(_Address(v6: Array(UnsafeRawBufferPointer(start: a + 8, count: 16)))))
    default: return wrong(nil)
    }
}
public func SCNetworkReachabilityCreateWithAddressPair(_ allocator: CFAllocator?, _ localAddress: UnsafePointer<sockaddr>?, _ remoteAddress: UnsafePointer<sockaddr>?) -> SCNetworkReachability? {
    if localAddress != nil { unready("SCNetworkReachabilityCreateWithAddressPair with an address of this side") }
    return remoteAddress.flatMap { SCNetworkReachabilityCreateWithAddress(allocator, $0) } ?? wrong(nil)
}
@discardableResult public func SCNetworkReachabilityGetFlags(_ target: SCNetworkReachability, _ flags: UnsafeMutablePointer<SCNetworkReachabilityFlags>) -> Bool { flags.pointee = target.flags(NWPathMonitor.network); return true }
@discardableResult public func SCNetworkReachabilitySetCallback(_ target: SCNetworkReachability, _ callout: SCNetworkReachabilityCallBack?, _ context: UnsafeMutablePointer<SCNetworkReachabilityContext>?) -> Bool { target.set(callout, context?.pointee); return true }
@discardableResult public func SCNetworkReachabilityScheduleWithRunLoop(_ target: SCNetworkReachability, _ runLoop: CFRunLoop, _ runLoopMode: CFString) -> Bool {
    if target.queue != nil { return wrong(false) }
    if !target.loops.contains(where: { $0.loop === runLoop && $0.mode == runLoopMode }) { target.loops.append((runLoop, runLoopMode)) }
    target.begin()
    return true
}
@discardableResult public func SCNetworkReachabilityUnscheduleFromRunLoop(_ target: SCNetworkReachability, _ runLoop: CFRunLoop, _ runLoopMode: CFString) -> Bool {
    guard let i = target.loops.firstIndex(where: { $0.loop === runLoop && $0.mode == runLoopMode }) else { return wrong(false) }
    target.loops.remove(at: i)
    target.end()
    return true
}
@discardableResult public func SCNetworkReachabilitySetDispatchQueue(_ target: SCNetworkReachability, _ queue: DispatchQueue?) -> Bool {
    guard target.loops.isEmpty, (queue == nil) != (target.queue == nil) else { return wrong(false) }
    target.queue = queue
    if queue == nil { target.end() } else { target.begin() }
    return true
}

// MARK: What went wrong

private let key = "SCError"
/// Each thread has its own.
private func wrong<T>(_ x: T) -> T { Thread.current.threadDictionary[key] = Int32(kSCStatusInvalidArgument); return x }
public func SCError() -> Int32 { Thread.current.threadDictionary[key] as? Int32 ?? 0 }
public func SCCopyLastError() -> CFError { NSError(domain: kCFErrorDomainSystemConfiguration as String, code: Int(SCError()), userInfo: [NSLocalizedDescriptionKey: String(cString: SCErrorString(SCError()))]) }
private let words: [Int32: String] = [
    0: "Success!", 1000: "(server/netname) name is not yours", 1001: "Failed!", 1002: "Invalid argument", 1003: "Permission denied", 1004: "No such key", 1005: "Key already defined", 1006: "Lock already held", 1007: "Lock required for this operation",
    2001: "Configuration daemon session not active", 2002: "Configuration daemon not (no longer) available", 2003: "Notifier is currently active", 3001: "Preference session not active", 3002: "Preferences update currently in progress", 3003: "Configuration file not found",
    3004: "No such link", 3005: "Write attempted on stale version of object", 3006: "Maximum link count exceeded", 4001: "Network reachability cannot be determined",
]
private nonisolated(unsafe) var given: [Int32: UnsafePointer<CChar>] = [:]
public func SCErrorString(_ status: Int32) -> UnsafePointer<CChar> {
    if let p = given[status] { return p }
    let p = UnsafePointer<CChar>(strdup(words[status] ?? (status > 106 ? "unknown error code" : String(cString: strerror(status)))))!
    given[status] = p
    return p
}
public let kCFErrorDomainSystemConfiguration = "com.apple.SystemConfiguration" as CFString
public let kSCStatusOK = 0, kSCStatusFailed = 1001, kSCStatusInvalidArgument = 1002, kSCStatusAccessError = 1003, kSCStatusNoKey = 1004, kSCStatusKeyExists = 1005, kSCStatusLocked = 1006, kSCStatusNeedLock = 1007
public let kSCStatusNoStoreSession = 2001, kSCStatusNoStoreServer = 2002, kSCStatusNotifierActive = 2003, kSCStatusNoPrefsSession = 3001, kSCStatusPrefsBusy = 3002, kSCStatusNoConfigFile = 3003, kSCStatusNoLink = 3004, kSCStatusStale = 3005, kSCStatusMaxLink = 3006, kSCStatusReachabilityUnknown = 4001
