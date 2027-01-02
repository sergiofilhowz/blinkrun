import Native

// Core Foundation's services of the local net: a service that is offered or asked for, a search, and a watch over the text of one.
// What has a client and is scheduled in a run loop tells it there, and what hasn't waits. Which net that is stands in Neighbours.swift.

public struct CFNetServiceClientContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: CFAllocatorRetainCallBack?, release: CFAllocatorReleaseCallBack?, copyDescription: CFAllocatorCopyDescriptionCallBack?
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer?, retain: CFAllocatorRetainCallBack?, release: CFAllocatorReleaseCallBack?, copyDescription: CFAllocatorCopyDescriptionCallBack?) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public struct CFNetServiceBrowserFlags: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue v: CFOptionFlags) { rawValue = v }
    public static let moreComing = Self(rawValue: 1), isDomain = Self(rawValue: 2), isDefault = Self(rawValue: 4), isRegistrationDomain = Self(rawValue: 4), remove = Self(rawValue: 8)
}
public struct CFNetServiceRegisterFlags: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue v: CFOptionFlags) { rawValue = v }
    public static let noAutoRename = Self(rawValue: 1)
}
@_foreign public enum CFNetServiceMonitorType: Int32, Sendable { case TXT = 1 }
public typealias CFNetServiceClientCallBack = @convention(c) (CFNetService, UnsafeMutablePointer<CFStreamError>?, UnsafeMutableRawPointer?) -> Void
public typealias CFNetServiceBrowserClientCallBack = @convention(c) (CFNetServiceBrowser, CFOptionFlags, CFTypeRef?, UnsafeMutablePointer<CFStreamError>?, UnsafeMutableRawPointer?) -> Void
public typealias CFNetServiceMonitorClientCallBack = @convention(c) (CFNetServiceMonitor, CFNetService?, CFNetServiceMonitorType, CFData?, UnsafeMutablePointer<CFStreamError>?, UnsafeMutableRawPointer?) -> Void

private func fault(_ c: CFNetServicesError) -> CFStreamError { CFStreamError(domain: Int(kCFStreamErrorDomainNetServices), error: c.rawValue) }

/// What the three have in common: whom they tell, where, and what goes on until it is ended
public class _CFNearby: NSObject, @unchecked Sendable {
    fileprivate var context = CFNetServiceClientContext(), loops: [(RunLoop, RunLoop.Mode)] = []
    /// The one thing that goes on: how it is let go, and who waits for its end
    fileprivate var ends: (() -> Void)?, waits: Int?, last = CFStreamError()
    fileprivate override init() {}
    deinit { ends?(); if let i = context.info { context.release?(i) } }
    fileprivate func has(_ c: CFNetServiceClientContext?) {
        if let i = context.info { context.release?(i) }
        context = c ?? CFNetServiceClientContext()
        if let i = context.info, let keep = context.retain { context.info = UnsafeMutableRawPointer(mutating: keep(i)) }
    }
    fileprivate func say(_ body: @escaping (UnsafeMutableRawPointer?) -> Void) { if let (l, m) = loops.first { l.perform(inModes: [m]) { [self] in body(context.info) } } else if waits != nil { body(context.info) } }
    /// Who isn't scheduled waits here until it has been ended, which is never a success.
    fileprivate func wait(_ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        if !loops.isEmpty { return true }
        waits = _currentStack()
        while ends != nil { _park() }
        waits = nil
        e?.pointee = last
        return false
    }
    fileprivate func end(_ why: CFStreamError) {
        guard let e = ends else { return }
        (ends, last) = (nil, why)
        e()
        if let waits { _wake(waits) }
    }
}
private func schedule(_ n: _CFNearby, _ l: CFRunLoop, _ m: CFString) { n.loops.append((l.own, RunLoop.Mode(m as String))) }
private func unschedule(_ n: _CFNearby, _ l: CFRunLoop, _ m: CFString) { n.loops.removeAll { $0.0 === l.own && $0.1.rawValue == m as String } }

public final class CFNetService: _CFNearby, _CFKind {
    public var _cfType: CFTypeID { CFNetServiceGetTypeID() }
    /// The same one is the same name, wherever it is found.
    public override func isEqual(_ o: Any?) -> Bool { guard let o = o as? CFNetService else { return false }; return CFEqual(domain, o.domain) && CFEqual(type, o.type) && CFEqual(name, o.name) }
    public override var hash: Int { "\(name).\(type).\(domain)".hashValue }
    fileprivate let domain: CFString, type: CFString
    fileprivate var name: CFString, port: Int32, host: CFString?, addresses: CFArray?, text: CFData?, client: CFNetServiceClientCallBack?, offered: UInt64?
    fileprivate init(_ d: CFString, _ t: CFString, _ n: CFString, _ p: Int32) { (domain, type, name, port) = (d, t, n, p); super.init() }
    fileprivate convenience init(_ o: _Offer) { self.init("local." as CFString, o.type + "." as CFString, o.name as CFString, 0) }
    private func tell(_ e: CFStreamError) { say { [self] i in var e = e; client?(self, &e, i) } }
    private func begins(_ good: Bool, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        e?.pointee = CFStreamError()
        if ends == nil, good, _Offer.isType(type as String), _Offer.isNear(domain as String) { return true }
        e?.pointee = fault(ends != nil ? .inProgress : .badArgument)
        return false
    }
    fileprivate func register(_ f: CFNetServiceRegisterFlags, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        guard begins((0...65535).contains(port), e) else { return false }
        let n = name as String
        offered = _Nearby.offer(_Offer(name: n.isEmpty ? _Offer.called : n, type: type as String, port: UInt16(port), text: (text as Data?)?.array ?? [0]), renames: !f.contains(.noAutoRename)) { [weak self] made in
            guard let self, ends != nil else { return }
            guard let made else { offered = nil; tell(fault(.collision)); return end(fault(.collision)) }
            (name, host) = (made.name as CFString, made.host as CFString)
            tell(CFStreamError())
        }
        ends = { [unowned self] in if let offered { _Nearby.withdraw(offered) }; offered = nil }
        return wait(e)
    }
    fileprivate func resolve(_ t: Double, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        guard begins(CFStringGetLength(name) > 0, e) else { return false }
        var goes = true, stack: Int?
        func look() -> Bool {
            stack = _currentStack()
            let o = _Nearby.find(name as String, type as String, until: t > 0 ? _now(0) + UInt64(t * 1e9) : .max) { !goes }
            guard goes else { return false }
            // It is over, without anybody having ended it.
            ends = nil
            last = CFStreamError()
            guard let o else { last = fault(.timeout); return false }
            (port, host, text) = (Int32(o.port), o.host as CFString, Data(o.text) as CFData)
            addresses = [Data([16, 2, UInt8(o.port >> 8), UInt8(o.port & 255), 127, 0, 0, 1] + [UInt8](repeating: 0, count: 8))] as CFArray
            return true
        }
        ends = { goes = false; if let stack { _wake(stack) } }
        if client != nil, !loops.isEmpty { _ = _spawn { if look() || goes { self.tell(self.last) } }; return true }
        let found = look()
        if !found { e?.pointee = last }
        return found
    }
    fileprivate func listens(_ f: CFNetServiceClientCallBack?, _ c: CFNetServiceClientContext?) { client = f; has(f == nil ? nil : c) }
}
public func CFNetServiceGetTypeID() -> CFTypeID { 84 }
public func CFNetServiceCreate(_ a: CFAllocator?, _ domain: CFString, _ type: CFString, _ name: CFString, _ port: Int32) -> Unmanaged<CFNetService> { .passRetained(CFNetService(domain, type, name, port)) }
public func CFNetServiceCreateCopy(_ a: CFAllocator?, _ s: CFNetService) -> Unmanaged<CFNetService> { let n = CFNetService(s.domain, s.type, s.name, 0); (n.host, n.addresses, n.text) = (s.host, s.addresses, s.text); return .passRetained(n) }
public func CFNetServiceGetDomain(_ s: CFNetService) -> Unmanaged<CFString> { .passUnretained(s.domain) }
public func CFNetServiceGetType(_ s: CFNetService) -> Unmanaged<CFString> { .passUnretained(s.type) }
public func CFNetServiceGetName(_ s: CFNetService) -> Unmanaged<CFString> { .passUnretained(s.name) }
public func CFNetServiceGetPortNumber(_ s: CFNetService) -> Int32 { s.port }
public func CFNetServiceGetTargetHost(_ s: CFNetService) -> Unmanaged<CFString>? { s.host.map { .passUnretained($0) } }
public func CFNetServiceGetAddressing(_ s: CFNetService) -> Unmanaged<CFArray>? { s.addresses.map { .passUnretained($0) } }
public func CFNetServiceGetTXTData(_ s: CFNetService) -> Unmanaged<CFData>? { s.text.map { .passUnretained($0) } }
public func CFNetServiceSetTXTData(_ s: CFNetService, _ text: CFData) -> Bool {
    if s.ends != nil, s.offered == nil { return false }
    s.text = text
    if let n = s.offered { _Nearby.change(n, text: (text as Data).array) }
    return true
}
public func CFNetServiceSetClient(_ s: CFNetService, _ f: CFNetServiceClientCallBack?, _ c: UnsafeMutablePointer<CFNetServiceClientContext>?) -> Bool { s.listens(f, c?.pointee); return true }
public func CFNetServiceScheduleWithRunLoop(_ s: CFNetService, _ loop: CFRunLoop, _ mode: CFString) { schedule(s, loop, mode) }
public func CFNetServiceUnscheduleFromRunLoop(_ s: CFNetService, _ loop: CFRunLoop, _ mode: CFString) { unschedule(s, loop, mode) }
public func CFNetServiceRegisterWithOptions(_ s: CFNetService, _ o: CFOptionFlags, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { s.register(CFNetServiceRegisterFlags(rawValue: o), e) }
public func CFNetServiceResolveWithTimeout(_ s: CFNetService, _ t: CFTimeInterval, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { s.resolve(t, e) }
public func CFNetServiceCancel(_ s: CFNetService) { s.end(fault(.cancel)) }

public func CFNetServiceCreateTXTDataWithDictionary(_ a: CFAllocator?, _ d: CFDictionary) -> Unmanaged<CFData>? {
    guard let all = d as? [String: Any] else { return nil }
    var out: [String: Data] = [:]
    for (k, v) in all { if let s = v as? String { out[k] = Data(s.utf8) } else if let b = v as? Data { out[k] = b } else { return nil } }
    // (Unlike a NetService's: a word without a value keeps its `=`, and where one of them can't be written nothing is.)
    var bytes: [UInt8] = []
    for (k, v) in out { let one = Array(k.utf8) + [61] + v.array; if k.isEmpty || one.count > 255 { return nil }; bytes += [UInt8(one.count)] + one }
    return bytes.isEmpty ? nil : .passRetained(Data(bytes) as CFData)
}
public func CFNetServiceCreateDictionaryWithTXTData(_ a: CFAllocator?, _ text: CFData) -> Unmanaged<CFDictionary>? {
    if CFDataGetLength(text) == 0 { return nil }
    var out: [String: Any] = [:]
    for p in _textParts((text as Data).array) {
        let i = p.firstIndex(of: 61) ?? p.count
        guard i > 0, let k = String(validating: p[..<i], as: UTF8.self), out[k] == nil else { continue }
        out[k] = i == p.count ? NSNull() : Data(p[(i + 1)...])
    }
    return .passRetained(out as CFDictionary)
}

public final class CFNetServiceBrowser: _CFNearby, _CFKind {
    public var _cfType: CFTypeID { CFNetServiceBrowserGetTypeID() }
    private let client: CFNetServiceBrowserClientCallBack
    fileprivate var valid = true
    fileprivate init(_ f: CFNetServiceBrowserClientCallBack, _ c: CFNetServiceClientContext) { client = f; super.init(); has(c) }
    private func tell(_ f: CFNetServiceBrowserFlags, _ what: CFTypeRef?, _ e: CFStreamError = CFStreamError()) { say { [self] i in var e = e; if valid { client(self, f.rawValue, what, &e, i) } } }
    private func begins(_ good: Bool, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        e?.pointee = CFStreamError()
        if ends == nil, good, valid { return true }
        e?.pointee = fault(ends != nil ? .inProgress : good ? .invalid : .badArgument)
        return false
    }
    fileprivate func domains(_ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        guard begins(true, e) else { return false }
        ends = {}
        if loops.isEmpty { waits = _currentStack() }
        tell([.isDomain, .isDefault], "local." as CFString)
        return wait(e)
    }
    fileprivate func services(_ domain: String, _ type: String, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        guard begins(_Offer.isType(type), e) else { return false }
        if loops.isEmpty { waits = _currentStack() }
        // There is no other net where anything could be.
        guard _Offer.isNear(domain) else { ends = {}; return wait(e) }
        var n: UInt64?
        ends = { if let n { _Nearby.leave(n) } }
        n = _Nearby.look(type) { [weak self] all in
            let all = all.filter { if case .changed = $0 { false } else { true } }
            for (i, e) in all.enumerated() {
                let more: CFNetServiceBrowserFlags = i + 1 < all.count ? .moreComing : []
                switch e {
                case .came(let o): self?.tell(more, CFNetService(o))
                case .went(let o): self?.tell(more.union(.remove), CFNetService(o))
                case .changed: break
                }
            }
        }
        return wait(e)
    }
    fileprivate func stop(_ why: CFStreamError) {
        guard ends != nil else { return }
        if !loops.isEmpty { tell([], nil, why) }
        end(why)
    }
}
public func CFNetServiceBrowserGetTypeID() -> CFTypeID { 85 }
public func CFNetServiceBrowserCreate(_ a: CFAllocator?, _ f: CFNetServiceBrowserClientCallBack, _ c: UnsafeMutablePointer<CFNetServiceClientContext>) -> Unmanaged<CFNetServiceBrowser> { .passRetained(CFNetServiceBrowser(f, c.pointee)) }
public func CFNetServiceBrowserInvalidate(_ b: CFNetServiceBrowser) { b.valid = false; b.end(fault(.cancel)); b.loops = [] }
public func CFNetServiceBrowserSearchForDomains(_ b: CFNetServiceBrowser, _ registration: Bool, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { b.domains(e) }
public func CFNetServiceBrowserSearchForServices(_ b: CFNetServiceBrowser, _ domain: CFString, _ type: CFString, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { b.services(domain as String, type as String, e) }
public func CFNetServiceBrowserStopSearch(_ b: CFNetServiceBrowser, _ e: UnsafeMutablePointer<CFStreamError>?) { b.stop(e?.pointee ?? fault(.cancel)) }
public func CFNetServiceBrowserScheduleWithRunLoop(_ b: CFNetServiceBrowser, _ loop: CFRunLoop, _ mode: CFString) { if b.valid { schedule(b, loop, mode) } }
public func CFNetServiceBrowserUnscheduleFromRunLoop(_ b: CFNetServiceBrowser, _ loop: CFRunLoop, _ mode: CFString) { unschedule(b, loop, mode) }

public final class CFNetServiceMonitor: _CFNearby, _CFKind {
    public var _cfType: CFTypeID { CFNetServiceMonitorGetTypeID() }
    private let client: CFNetServiceMonitorClientCallBack, service: CFNetService
    fileprivate var valid = true
    fileprivate init(_ s: CFNetService, _ f: CFNetServiceMonitorClientCallBack, _ c: CFNetServiceClientContext) { (service, client) = (s, f); super.init(); has(c) }
    private func tell(_ text: CFData?, _ e: CFStreamError = CFStreamError()) { say { [self] i in var e = e; if valid { client(self, service, .TXT, text, &e, i) } } }
    fileprivate func start(_ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        guard ends == nil, valid else { e?.pointee = fault(valid ? .inProgress : .invalid); return false }
        e?.pointee = CFStreamError()
        if loops.isEmpty { waits = _currentStack() }
        var n: UInt64?
        let name = (service.name as String).lowercased()
        ends = { if let n { _Nearby.leave(n) } }
        n = _Nearby.look(service.type as String) { [weak self] all in
            for e in all { switch e { case .came(let o), .changed(_, let o): if o.name.lowercased() == name { self?.tell(Data(o.text) as CFData) }; case .went: break } }
        }
        return wait(e)
    }
    fileprivate func stop(_ why: CFStreamError) {
        guard ends != nil else { return }
        if !loops.isEmpty { tell(nil, why) }
        end(why)
    }
}
public func CFNetServiceMonitorGetTypeID() -> CFTypeID { 86 }
public func CFNetServiceMonitorCreate(_ a: CFAllocator?, _ s: CFNetService, _ f: CFNetServiceMonitorClientCallBack, _ c: UnsafeMutablePointer<CFNetServiceClientContext>) -> Unmanaged<CFNetServiceMonitor> { .passRetained(CFNetServiceMonitor(s, f, c.pointee)) }
public func CFNetServiceMonitorInvalidate(_ m: CFNetServiceMonitor) { m.valid = false; m.end(fault(.cancel)); m.loops = [] }
public func CFNetServiceMonitorStart(_ m: CFNetServiceMonitor, _ t: CFNetServiceMonitorType, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { m.start(e) }
public func CFNetServiceMonitorStop(_ m: CFNetServiceMonitor, _ e: UnsafeMutablePointer<CFStreamError>?) { m.stop(e?.pointee ?? fault(.cancel)) }
public func CFNetServiceMonitorScheduleWithRunLoop(_ m: CFNetServiceMonitor, _ loop: CFRunLoop, _ mode: CFString) { if m.valid { schedule(m, loop, mode) } }
public func CFNetServiceMonitorUnscheduleFromRunLoop(_ m: CFNetServiceMonitor, _ loop: CFRunLoop, _ mode: CFString) { unschedule(m, loop, mode) }
