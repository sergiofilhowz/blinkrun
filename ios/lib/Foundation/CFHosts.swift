import Darwin
import Native

// Core Foundation's hosts: the addresses of a name and the names of an address, at once or as a run loop tells; and its errors of streams.

@_foreign public struct CFStreamError: Sendable {
    public var domain: CFIndex, error: Int32
    public init() { (domain, error) = (0, 0) }
    public init(domain: CFIndex, error: Int32) { (self.domain, self.error) = (domain, error) }
}
@_foreign public enum CFStreamErrorDomain: CFIndex, Sendable { case custom = -1, POSIX = 1, macOSStatus = 2 }
public let kCFStreamErrorDomainSSL: Int32 = 3
public let kCFStreamErrorDomainHTTP = 4, kCFStreamErrorDomainSOCKS: Int32 = 5, kCFStreamErrorDomainFTP: Int32 = 6, kCFStreamErrorDomainNetServices: Int32 = 10, kCFStreamErrorDomainMach: Int32 = 11, kCFStreamErrorDomainNetDB: Int32 = 12, kCFStreamErrorDomainSystemConfiguration: Int32 = 13
private func error(of s: Stream) -> CFStreamError {
    guard let e = s.streamError as NSError? else { return CFStreamError() }
    if let c = e.userInfo["_kCFStreamErrorCodeKey"] as? NSNumber, let d = e.userInfo["_kCFStreamErrorDomainKey"] as? NSNumber { return CFStreamError(domain: d.intValue, error: c.int32Value) }
    return CFStreamError(domain: e.domain == NSPOSIXErrorDomain ? 1 : -1, error: Int32(e.code))
}
public func CFReadStreamGetError(_ s: CFReadStream!) -> CFStreamError { error(of: s) }
public func CFWriteStreamGetError(_ s: CFWriteStream!) -> CFStreamError { error(of: s) }

@_foreign public enum CFHostInfoType: Int32, Sendable { case addresses = 0, names = 1, reachability = 2 }
public typealias CFAllocatorRetainCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFAllocatorReleaseCallBack = @convention(c) (UnsafeRawPointer?) -> Void
public typealias CFAllocatorCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?
public struct CFHostClientContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: CFAllocatorRetainCallBack?, release: CFAllocatorReleaseCallBack?, copyDescription: CFAllocatorCopyDescriptionCallBack?
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer?, retain: CFAllocatorRetainCallBack?, release: CFAllocatorReleaseCallBack?, copyDescription: CFAllocatorCopyDescriptionCallBack?) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public typealias CFHostClientCallBack = @convention(c) (CFHost, CFHostInfoType, UnsafePointer<CFStreamError>?, UnsafeMutableRawPointer?) -> Void

public final class CFHost: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFHostGetTypeID() }
    fileprivate var names: [String]?, addresses: [Data]?, reach: Data?
    fileprivate var client: CFHostClientCallBack?, context = CFHostClientContext(), loops: [(RunLoop, RunLoop.Mode)] = [], going: [CFHostInfoType: Int] = [:], count = 0
    /// Who asks for them doesn't hold them: the host does.
    fileprivate var lentNames: CFArray?, lentAddresses: CFArray?, lentReach: CFData?
    fileprivate init() {}
    deinit { letGo() }
    fileprivate func letGo() { if client != nil, let i = context.info { context.release?(i) }; client = nil }
    fileprivate func listens(_ f: CFHostClientCallBack?, _ c: CFHostClientContext) {
        letGo()
        (client, context) = (f, c)
        if f != nil, let i = c.info, let keep = c.retain { context.info = UnsafeMutableRawPointer(mutating: keep(i)) }
    }
    private func find(_ what: CFHostInfoType, _ stopped: () -> Bool) -> CFStreamError {
        switch what {
        case .addresses:
            guard let n = names?.first else { return CFStreamError(domain: Int(kCFStreamErrorDomainNetDB), error: 8) }
            switch _addresses(of: n, stopped: stopped) {
            case .success(let all): addresses = all.map(CFHost.data); return CFStreamError()
            case .failure(let e): return CFStreamError(domain: Int(kCFStreamErrorDomainNetDB), error: Int32(e == .unknown ? 8 : e.rawValue))
            }
        case .names:
            guard let a = addresses?.first else { return CFStreamError(domain: Int(kCFStreamErrorDomainNetDB), error: 8) }
            var n = [CChar](repeating: 0, count: 1025)
            let r = a.withUnsafeBytes { getnameinfo($0.baseAddress!.assumingMemoryBound(to: sockaddr.self), UInt32(a.count), &n, 1025, nil, 0, NI_NAMEREQD) }
            if r != 0 { return CFStreamError(domain: Int(kCFStreamErrorDomainNetDB), error: r) }
            names = [String(cString: n)]
            return CFStreamError()
        case .reachability:
            // Reachable; or an address of this phone's own
            guard let n = names?.first, case .success(let all) = _addresses(of: n, stopped: stopped) else { reach = Data([0, 0, 0, 0]); return CFStreamError() }
            reach = Data([2, 0, all.allSatisfy(\.isLoopback) ? 3 : 0, 0])
            return CFStreamError()
        }
    }
    fileprivate func start(_ what: CFHostInfoType, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
        if going[what] != nil { return false }
        // Who waits for it has it when this returns.
        guard client != nil, !loops.isEmpty else { let r = find(what) { false }; e?.pointee = r; return r.domain == 0 }
        e?.pointee = CFStreamError()
        count += 1
        let mine = count
        going[what] = mine
        _ = _spawn { [self] in
            let r = find(what) { self.going[what] != mine }
            guard going[what] == mine, let (loop, mode) = loops.first else { return }
            loop.perform(inModes: [mode]) { [self] in
                guard going[what] == mine else { return }
                going[what] = nil
                var r = r
                client?(self, what, &r, context.info)
            }
        }
        return true
    }
    /// As an app's own functions for addresses have it
    static func data(_ a: _Address) -> Data {
        let port = [UInt8(a.port >> 8), UInt8(a.port & 255)], s = a.scope
        return Data(a.isV6 ? [28, 30] + port + [0, 0, 0, 0] + a.host + [UInt8(s & 255), UInt8(s >> 8 & 255), UInt8(s >> 16 & 255), UInt8(s >> 24)] : [16, 2] + port + a.host + [0, 0, 0, 0, 0, 0, 0, 0])
    }
}
public func CFHostGetTypeID() -> CFTypeID { 80 }
public func CFHostCreateWithName(_ a: CFAllocator?, _ name: CFString) -> Unmanaged<CFHost> { let h = CFHost(); h.names = [name as String]; return .passRetained(h) }
public func CFHostCreateWithAddress(_ a: CFAllocator?, _ address: CFData) -> Unmanaged<CFHost> { let h = CFHost(); h.addresses = [address as Data]; return .passRetained(h) }
public func CFHostCreateCopy(_ a: CFAllocator?, _ host: CFHost) -> Unmanaged<CFHost> { let h = CFHost(); (h.names, h.addresses) = (host.names, host.addresses); return .passRetained(h) }
public func CFHostStartInfoResolution(_ h: CFHost, _ what: CFHostInfoType, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { h.start(what, e) }
public func CFHostCancelInfoResolution(_ h: CFHost, _ what: CFHostInfoType) { h.going[what] = nil }
public func CFHostGetAddressing(_ h: CFHost, _ done: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? { done?.pointee = DarwinBoolean(h.addresses != nil); return h.addresses.map { h.lentAddresses = $0 as CFArray; return .passUnretained(h.lentAddresses!) } }
public func CFHostGetNames(_ h: CFHost, _ done: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? { done?.pointee = DarwinBoolean(h.names != nil); return h.names.map { h.lentNames = $0 as CFArray; return .passUnretained(h.lentNames!) } }
public func CFHostGetReachability(_ h: CFHost, _ done: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFData>? { done?.pointee = DarwinBoolean(h.reach != nil); return h.reach.map { h.lentReach = $0 as CFData; return .passUnretained(h.lentReach!) } }
public func CFHostSetClient(_ h: CFHost, _ f: CFHostClientCallBack?, _ c: UnsafeMutablePointer<CFHostClientContext>?) -> Bool { h.listens(f, c?.pointee ?? CFHostClientContext()); return true }
public func CFHostScheduleWithRunLoop(_ h: CFHost, _ loop: CFRunLoop, _ mode: CFString) { h.loops.append((loop.own, RunLoop.Mode(mode as String))) }
public func CFHostUnscheduleFromRunLoop(_ h: CFHost, _ loop: CFRunLoop, _ mode: CFString) { h.loops.removeAll { $0.0 === loop.own && $0.1.rawValue == mode as String } }
public func CFStreamCreatePairWithSocketToCFHost(_ a: CFAllocator?, _ h: CFHost, _ port: Int32, _ i: UnsafeMutablePointer<Unmanaged<CFReadStream>?>?, _ o: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>?) {
    CFStreamCreatePairWithSocketToHost(a, (h.names?.first ?? "") as CFString, UInt32(port), i, o)
}
