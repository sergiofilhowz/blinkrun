import Darwin

/// Closes a file that the program may know the number of, by way of what minds those: another that gets the number isn't to be taken for it.
func leaveFile(_ file: Int32) { let e = errno; close(file); errno = e }

// Core Foundation's sockets: a file of the system's, whose news a run loop tells; and streams on a file that is there already.
// UNMEASURED: in which order several news are told, what a stream at its end tells.

public typealias CFSocketNativeHandle = Int32
@_foreign public enum CFSocketError: CFIndex, Sendable { case success = 0, error = -1, timeout = -2 }
@_foreign public struct CFSocketCallBackType: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue r: CFOptionFlags) { rawValue = r }
    public static let readCallBack = Self(rawValue: 1), acceptCallBack = Self(rawValue: 2), dataCallBack = Self(rawValue: 3), connectCallBack = Self(rawValue: 4), writeCallBack = Self(rawValue: 8)
}
public let kCFSocketAutomaticallyReenableReadCallBack: CFOptionFlags = 1, kCFSocketAutomaticallyReenableAcceptCallBack: CFOptionFlags = 2, kCFSocketAutomaticallyReenableDataCallBack: CFOptionFlags = 3
public let kCFSocketAutomaticallyReenableWriteCallBack: CFOptionFlags = 8, kCFSocketLeaveErrors: CFOptionFlags = 64, kCFSocketCloseOnInvalidate: CFOptionFlags = 128
public typealias CFSocketCallBack = @convention(c) (CFSocket?, CFSocketCallBackType, CFData?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CFSocketInvalidationCallBack = @convention(c) (CFSocket?, UnsafeMutableRawPointer?) -> Void
public struct CFSocketContext {
    public var version: CFIndex = 0, info: UnsafeMutableRawPointer!
    public var retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!
    public init() {}
    public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)!, release: (@convention(c) (UnsafeRawPointer?) -> Void)!, copyDescription: (@convention(c) (UnsafeRawPointer?) -> Unmanaged<CFString>?)!) { (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription) }
}
public struct CFSocketSignature {
    public var protocolFamily: Int32, socketType: Int32, `protocol`: Int32, address: Unmanaged<CFData>!
    public init() { (protocolFamily, socketType, self.protocol, address) = (0, 0, 0, nil) }
    public init(protocolFamily: Int32, socketType: Int32, protocol p: Int32, address: Unmanaged<CFData>!) { (self.protocolFamily, self.socketType, self.protocol, self.address) = (protocolFamily, socketType, p, address) }
}

public final class CFSocket: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFSocketGetTypeID() }
    fileprivate let file: Int32, kinds: CFOptionFlags, told: CFSocketCallBack?
    fileprivate var context: CFSocketContext, flags: CFOptionFlags = 128 | 3, isValid = true, gone: CFSocketInvalidationCallBack?
    /// What is waited for now
    private var on: CFOptionFlags, isConnecting = false, isScheduled = 0, watcher = 0
    fileprivate var source: CFRunLoopSource?
    nonisolated(unsafe) fileprivate static var all: [Int32: CFSocket] = [:]

    fileprivate init(_ f: Int32, _ k: CFOptionFlags, _ b: CFSocketCallBack?, _ c: CFSocketContext?) {
        (file, kinds, told, context, on) = (f, k, b, c ?? CFSocketContext(), k)
        if let i = context.info, let keep = context.retain { context.info = UnsafeMutableRawPointer(mutating: keep(i)) }
        CFSocket.all[f] = self
    }
    fileprivate func made(_ order: Int) -> CFRunLoopSource {
        if let source { return source }
        var c = CFRunLoopSourceContext()
        c.info = Unmanaged.passUnretained(self).toOpaque()
        c.schedule = { i, _, _ in let s = Unmanaged<CFSocket>.fromOpaque(i!).takeUnretainedValue(); s.isScheduled += 1; s.watch() }
        c.cancel = { i, _, _ in let s = Unmanaged<CFSocket>.fromOpaque(i!).takeUnretainedValue(); s.isScheduled -= 1; s.watch() }
        c.perform = { i in Unmanaged<CFSocket>.fromOpaque(i!).takeUnretainedValue().perform() }
        source = CFRunLoopSourceCreate(nil, order, &c)
        return source!
    }
    private var events: UInt16 { isConnecting ? 4 : (on & 3 != 0 ? 1 : 0) | (on & 8 != 0 ? 4 : 0) }
    /// A stack of its own waits while there is something to wait for.
    fileprivate func watch() {
        if watcher != 0 { _wake(watcher); return }
        guard isValid, isScheduled > 0, events != 0 else { return }
        watcher = _spawn { [self] in
            while isValid, isScheduled > 0, events != 0 { let came = _waitFiles([(file, events)])[0]; if came & 32 != 0 { break }; if came != 0 { source?.fire(); break } }
            watcher = 0
        }
    }
    private func perform() {
        guard isValid, _look([(file, events)])[0] != 0 || events == 0 else { return watch() }
        let came = _look([(file, 5)])[0], info = context.info
        if isConnecting {
            guard came & ~1 != 0 else { return watch() }
            isConnecting = false
            var e = _problem(file)
            if kinds & 4 != 0 { if e == 0 { told?(self, .connectCallBack, nil, nil, info) } else { told?(self, .connectCallBack, nil, &e, info) } }
            if e != 0 || !isValid { return }
        } else {
            if on & 3 != 0, came & ~4 != 0 { read(info) }
            if isValid, on & 8 != 0, came & 4 != 0 { if flags & 8 == 0 { on &= ~8 }; told?(self, .writeCallBack, nil, nil, info) }
        }
        watch()
    }
    private func read(_ info: UnsafeMutableRawPointer!) {
        let kind = on & 3
        if flags & kind != kind { on &= ~3 }
        switch kind {
        case 1: told?(self, .readCallBack, nil, nil, info)
        case 2:
            var a = [UInt8](repeating: 0, count: 128), n: socklen_t = 128
            var f = a.withUnsafeMutableBytes { accept(file, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), &n) }
            if f >= 0 { told?(self, .acceptCallBack, Data(a[..<Int(n)]) as CFData, &f, info) }
        default:
            var b = [UInt8](repeating: 0, count: 1 << 16), a = [UInt8](repeating: 0, count: 128), n: socklen_t = 128
            let k = b.withUnsafeMutableBytes { b in a.withUnsafeMutableBytes { recvfrom(file, b.baseAddress!, b.count, MSG_DONTWAIT, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), &n) } }
            if k < 0 { if errno == EAGAIN { return }; on &= ~3 }
            let d = Data(b[..<max(0, k)]) as CFData
            // Of a stream it's the other end's address. UNMEASURED but for a pair of sockets.
            told?(self, .dataCallBack, n > 0 ? Data(a[..<Int(n)]) as CFData : CFSocketCopyPeerAddress(self), Unmanaged.passUnretained(d).toOpaque(), info)
            // The end comes as nothing at all, once, and with it goes the socket.
            if k == 0, type == SOCK_STREAM { invalidate() }
        }
    }
    private var type: Int32 { var t: Int32 = 0, n: socklen_t = 4; _ = getsockopt(file, SOL_SOCKET, SO_TYPE, &t, &n); return t }
    fileprivate func connects(_ a: Data, _ t: CFTimeInterval) -> CFSocketError {
        func go() -> Int32 { a.withUnsafeBytes { connect(file, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(a.count)) } }
        let old = fcntl(file, F_GETFL)
        _ = fcntl(file, F_SETFL, old | O_NONBLOCK)
        let r = go(), e = errno
        if t < 0 {
            if r != 0, e != EINPROGRESS { return .error }
            isConnecting = true
            watch()
            return .success
        }
        defer { _ = fcntl(file, F_SETFL, old) }
        if r == 0 { return .success }
        if e != EINPROGRESS { return .error }
        if _waitFiles([(file, 4)], until: t >= 1e9 ? .max : _now(0) + UInt64(t * 1e9))[0] == 0 { return .timeout }
        return _problem(file) == 0 ? .success : .error
    }
    fileprivate func enable(_ k: CFOptionFlags) { on = on & ~(k & 3 != 0 ? 3 : 0) | k & kinds; if k & 3 != 0 { on |= kinds & 3 }; watch() }
    fileprivate func disable(_ k: CFOptionFlags) { on &= ~k; if k & 3 != 0 { on &= ~3 }; watch() }
    fileprivate func invalidate() {
        guard isValid else { return }
        isValid = false
        CFSocket.all[file] = nil
        if watcher != 0 { _wake(watcher) }
        if let source { CFRunLoopSourceInvalidate(source) }
        source = nil
        gone?(self, context.info)
        if flags & kCFSocketCloseOnInvalidate != 0 { _ = close(file) }
        if let i = context.info { context.release?(i) }
        context.info = nil
    }
}
public func CFSocketGetTypeID() -> CFTypeID { 81 }
public func CFSocketCreate(_ a: CFAllocator!, _ family: Int32, _ type: Int32, _ proto: Int32, _ kinds: CFOptionFlags, _ f: CFSocketCallBack!, _ c: UnsafePointer<CFSocketContext>!) -> CFSocket! {
    let family = family <= 0 ? PF_INET : family, type = family == PF_INET && type <= 0 ? SOCK_STREAM : type, proto = family == PF_INET && proto <= 0 ? (type == SOCK_STREAM ? IPPROTO_TCP : type == SOCK_DGRAM ? IPPROTO_UDP : proto) : proto
    let s = socket(family, type, proto)
    return s < 0 ? nil : CFSocket(s, kinds, f, c?.pointee)
}
public func CFSocketCreateWithNative(_ a: CFAllocator!, _ file: CFSocketNativeHandle, _ kinds: CFOptionFlags, _ f: CFSocketCallBack!, _ c: UnsafePointer<CFSocketContext>!) -> CFSocket! {
    if let s = CFSocket.all[file] { return s }
    return fcntl(file, F_GETFD) < 0 ? nil : CFSocket(file, kinds, f, c?.pointee)
}
public func CFSocketCreateWithSocketSignature(_ a: CFAllocator!, _ s: UnsafePointer<CFSocketSignature>!, _ kinds: CFOptionFlags, _ f: CFSocketCallBack!, _ c: UnsafePointer<CFSocketContext>!) -> CFSocket! {
    let g = s.pointee
    guard let n = CFSocketCreate(a, g.protocolFamily, g.socketType, g.protocol, kinds, f, c) else { return nil }
    if CFSocketSetAddress(n, g.address.takeUnretainedValue()) != .success { n.invalidate(); return nil }
    return n
}
public func CFSocketCreateConnectedToSocketSignature(_ a: CFAllocator!, _ s: UnsafePointer<CFSocketSignature>!, _ kinds: CFOptionFlags, _ f: CFSocketCallBack!, _ c: UnsafePointer<CFSocketContext>!, _ timeout: CFTimeInterval) -> CFSocket! {
    let g = s.pointee
    guard let n = CFSocketCreate(a, g.protocolFamily, g.socketType, g.protocol, kinds, f, c) else { return nil }
    if n.connects(g.address.takeUnretainedValue() as Data, timeout) != .success { n.invalidate(); return nil }
    return n
}
public func CFSocketSetAddress(_ s: CFSocket!, _ a: CFData!) -> CFSocketError {
    let d = a as Data
    guard s.isValid, d.withUnsafeBytes({ bind(s.file, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(d.count)) }) == 0 else { return .error }
    _ = listen(s.file, 256)
    return .success
}
public func CFSocketConnectToAddress(_ s: CFSocket!, _ a: CFData!, _ timeout: CFTimeInterval) -> CFSocketError { s.isValid ? s.connects(a as Data, timeout) : .error }
public func CFSocketInvalidate(_ s: CFSocket!) { s.invalidate() }
public func CFSocketIsValid(_ s: CFSocket!) -> Bool { s.isValid }
private func address(_ s: CFSocket, _ ask: (Int32, UnsafeMutablePointer<sockaddr>?, UnsafeMutablePointer<socklen_t>?) -> Int32) -> CFData? {
    var a = [UInt8](repeating: 0, count: 128), n: socklen_t = 128
    guard s.isValid, a.withUnsafeMutableBytes({ ask(s.file, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), &n) }) == 0, n > 0 else { return nil }
    return Data(a[..<Int(n)]) as CFData
}
public func CFSocketCopyAddress(_ s: CFSocket!) -> CFData! { address(s) { getsockname($0, $1, $2) } }
public func CFSocketCopyPeerAddress(_ s: CFSocket!) -> CFData! { address(s) { getpeername($0, $1, $2) } }
public func CFSocketGetContext(_ s: CFSocket!, _ c: UnsafeMutablePointer<CFSocketContext>!) { c.pointee = s.context }
public func CFSocketGetNative(_ s: CFSocket!) -> CFSocketNativeHandle { s.isValid ? s.file : -1 }
public func CFSocketCreateRunLoopSource(_ a: CFAllocator!, _ s: CFSocket!, _ order: CFIndex) -> CFRunLoopSource! { s.isValid ? s.made(order) : nil }
public func CFSocketGetSocketFlags(_ s: CFSocket!) -> CFOptionFlags { s.flags }
public func CFSocketSetSocketFlags(_ s: CFSocket!, _ f: CFOptionFlags) { s.flags = f }
public func CFSocketEnableCallBacks(_ s: CFSocket!, _ k: CFOptionFlags) { if s.isValid { s.enable(k) } }
public func CFSocketDisableCallBacks(_ s: CFSocket!, _ k: CFOptionFlags) { if s.isValid { s.disable(k) } }
public func CFSocketSetInvalidationCallBack(_ s: CFSocket!, _ f: CFSocketInvalidationCallBack!) { s.gone = f; if !s.isValid { f?(s, s.context.info) } }
public func CFSocketGetInvalidationCallBack(_ s: CFSocket!) -> CFSocketInvalidationCallBack! { s.gone }
public func CFSocketSendData(_ s: CFSocket!, _ a: CFData!, _ d: CFData!, _ timeout: CFTimeInterval) -> CFSocketError {
    guard s.isValid else { return .error }
    let d = d as Data, a = a as Data?, until = timeout > 0 ? _now(0) + UInt64(min(timeout, 1e9) * 1e9) : 0
    var at = 0
    repeat {
        let n = d.withUnsafeBytes { b in
            let from = b.baseAddress.map { $0 + at }
            if let a { return a.withUnsafeBytes { sendto(s.file, from, d.count - at, MSG_DONTWAIT, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(a.count)) } }
            return send(s.file, from, d.count - at, MSG_DONTWAIT)
        }
        if n < 0 {
            guard errno == EAGAIN else { return .error }
            if _waitFiles([(s.file, 4)], until: until)[0] == 0 { return .timeout }
            continue
        }
        at += n
    } while at < d.count
    return .success
}

public func CFStreamCreatePairWithSocket(_ a: CFAllocator!, _ file: CFSocketNativeHandle, _ i: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ o: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!) {
    let (r, w) = Stream.pair(ofSocket: file)
    i?.pointee = .passRetained(r)
    o?.pointee = .passRetained(w)
}
