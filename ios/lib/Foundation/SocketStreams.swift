// Streams to another computer, a pair for each connection, and Core Foundation's names for them: what old code for sockets is written with.

/// The connection that two streams share. Nothing of it is there before one of them is opened, and it goes when both are closed or gone.
final class Wire: @unchecked Sendable {
    let host: String, port: Int, come = Pair(1 << 17), go = Pair(1 << 17), opened = _Line()
    /// How it is to be made secure, if it is
    var secure = false, rules: [String: Any] = [:]
    fileprivate(set) var trust: SecTrust?
    /// That bytes may be sent: with TLS, once both have agreed
    private(set) var isReady = false
    /// That the other side threw the connection away: who reads sees an end, and who writes hears of it.
    private(set) var isLost = false
    /// The same, seen before anything more is written
    var isCut: Bool { !secure && state == .open && task?.file.map { _look([($0, 0)])[0] & 8 != 0 } ?? false }
    private var isLeft = (read: false, write: false)
    private var state = Stream.Status.notOpen, wrong: NSError?, session: URLSession?, task: URLSessionStreamTask?, reading = false, writing = false

    init(_ host: String, _ port: Int) {
        (self.host, self.port) = (host, port)
        come.taken = { [weak self] in self?.read() }
        go.given = { [weak self] in self?.write() }
    }
    /// Of a connection that a task had before
    convenience init(_ l: Link, _ host: String, _ port: Int) { self.init(host, port); (given, secure) = (l, l.secure != nil) }
    private var given: Link?
    private var between: One?
    /// The server of SOCKS that it goes by way of, as the property has it. UNMEASURED
    private struct One: _BetweenChoice {
        let way: _Between?
        init(_ d: [String: Any]) {
            let old = ((d["kCFStreamPropertySOCKSVersion"] as? StreamSOCKSProxyVersion)?.rawValue ?? d["kCFStreamPropertySOCKSVersion"] as? String) == "kCFStreamSocketSOCKSVersion4"
            way = (d["SOCKSProxy"] as? String).map { _Between(old ? .socks4 : .socks, $0, (d["SOCKSPort"] as? NSNumber)?.intValue ?? 1080, user: d["kCFStreamPropertySOCKSUser"] as? String, password: d["kCFStreamPropertySOCKSPassword"] as? String) }
        }
        func _way(to: String) -> _Between? { way }
        var _isOptional: Bool { false }
    }
    deinit { task?.cancel(); session?.finishTasksAndInvalidate() }

    func open(_ s: Stream) {
        switch state {
        case .notOpen:
            state = .opening
            let c = URLSessionConfiguration.ephemeral
            c.timeoutIntervalForRequest = 1e9
            if let between { c._proxies = [between] }
            session = URLSession(configuration: c, delegate: Judge(self), delegateQueue: nil)
            task = session!.streamTask(withHostName: host, port: port)
            task!.name = rules[kCFStreamSSLPeerName as String] as? String
            task!.begun = { [weak self] e, all in self?.begun(e, all) }
            let had = given != nil
            if let given { task!.given = given; self.given = nil } else if secure { task!.startSecureConnection() }
            task!.resume()
            // What was a task's is open already.
            if had { state = .open; s.connected() }
        case .open: s.connected(); read()
        case .error: s.broke(wrong!)
        default: break
        }
    }
    /// Is called once there is a connection, and once more when nobody else can read it, where that is asked for.
    private func begun(_ e: (any Error)?, _ all: Bool) {
        if let e { return loses(e) ? () : fail(e) }
        if all { isReady = true }
        if state == .opening {
            state = .open
            come.input?.connected()
            go.output?.connected()
            opened.callAll()
        } else if all { go.writes.callAll(); go.output?.tell([]) }
        read()
        write()
    }
    private func loses(_ e: any Error) -> Bool {
        guard !secure, state == .open, Wire.told(e as NSError).code == 54 else { return false }
        isLost = true
        return true
    }
    /// `setProperty` once it is open: it goes on as TLS.
    func becomeSecure() { secure = true; if state == .open { isReady = false; task?.startSecureConnection() } }

    private func read() {
        guard state == .open, !reading, !come.over, come.held.count < come.room, let i = come.input, i.streamStatus != .notOpen, i.streamStatus != .closed else { return }
        reading = true
        task!.readData(ofMinLength: 1, maxLength: come.room - come.held.count, timeout: 0) { [weak self] d, end, e in
            guard let self else { return }
            reading = false
            if let e, !loses(e) { return fail(e) }
            if let d { come.held += d.array }
            if end || isLost { come.over = true }
            come.reads.callAll()
            come.input?.tell([])
            read()
        }
    }
    private func write() {
        guard isReady, state == .open || state == .closed, !writing else { return }
        if go.held.isEmpty {
            if state == .closed { task!.closeWrite(); session!.finishTasksAndInvalidate() }
            return
        }
        writing = true
        let now = go.held
        go.held = []
        // It stays until all is sent, whoever lets go of the streams before.
        task!.write(Data(now), timeout: 0) { [self] e in
            writing = false
            if let e { return secure ? fail(e) : broke() }
            go.writes.callAll()
            go.output?.tell([])
            write()
        }
    }
    /// One end was closed. The other side hears of it once both are.
    func close(_ s: Stream) {
        if s is InputStream { isLeft.read = true; come.over = true; task?.closeRead() } else { isLeft.write = true; go.over = true }
        guard isLeft.read, isLeft.write, state != .error, state != .closed else { return }
        state = .closed
        opened.callAll()
        given?.close()
        given = nil
        if isReady { write() } else { task?.cancel(); session?.finishTasksAndInvalidate() }
    }
    /// Something was written to who isn't there any more.
    func broke() { fail(NSError(domain: NSPOSIXErrorDomain, code: 32, userInfo: ["_kCFStreamErrorCodeKey": NSNumber(value: 32), "_kCFStreamErrorDomainKey": NSNumber(value: 1)])) }
    private func fail(_ e: any Error) {
        guard state == .open || state == .opening else { return }
        (state, wrong) = (.error, Wire.told(e as NSError))
        for s in [come.input, go.output] as [Stream?] { s?.broke(wrong!) }
        for l in [opened, come.reads, go.writes] { l.callAll() }
        session?.invalidateAndCancel()
    }
    /// What a stream says of it: what the system said, and not what a session makes of that
    private static func told(_ e: NSError) -> NSError {
        func made(_ domain: String, _ code: Int, _ said: Int, _ of: Int, _ more: [String: Any] = [:]) -> NSError { NSError(domain: domain, code: code, userInfo: more.merging(["_kCFStreamErrorCodeKey": NSNumber(value: said), "_kCFStreamErrorDomainKey": NSNumber(value: of)]) { a, _ in a }) }
        let info = e.userInfo
        guard let code = (info["_kCFStreamErrorCodeKey"] as? NSNumber)?.intValue, let domain = (info["_kCFStreamErrorDomainKey"] as? NSNumber)?.intValue else { let n = e.domain == NSPOSIXErrorDomain ? e.code : 54; return made(NSPOSIXErrorDomain, n, n, 1) }
        switch domain {
        case 3: return made(NSOSStatusErrorDomain, code, code, 3)
        case 12: return made(kCFErrorDomainCFNetwork as String, 2, code, 12, ["kCFGetAddrInfoFailureKey": NSNumber(value: code)])
        case 1: return made(NSPOSIXErrorDomain, code, code, 1)
        default: let n = code == -2102 ? 60 : 54; return made(NSPOSIXErrorDomain, n, n, 1)
        }
    }

    // MARK: What can be asked of it and said to it

    func property(_ k: Stream.PropertyKey) -> Any? {
        switch k.rawValue {
        case "kCFStreamPropertySocketRemoteHostName": return host as NSString
        case "kCFStreamPropertySocketRemotePortNumber": return NSNumber(value: port)
        case "kCFStreamPropertySSLPeerTrust":
            if secure, trust == nil, state == .open { unready("whom the other end of a stream is, where a task had it before") }
            return trust
        case "kCFStreamPropertySocketSecurityLevel": return secure ? StreamSocketSecurityLevel.negotiatedSSL.rawValue as NSString : nil
        case "kCFStreamPropertySocketNativeHandle": return task?.file.map { var f = $0; return Data(bytes: &f, count: 4) }
        default: return nil
        }
    }
    func set(_ v: Any?, _ k: Stream.PropertyKey) -> Bool {
        switch k.rawValue {
        case "kCFStreamPropertySocketSecurityLevel":
            guard let l = (v as? StreamSocketSecurityLevel)?.rawValue ?? v as? String else { return false }
            if l == StreamSocketSecurityLevel.none.rawValue { if state == .notOpen { secure = false }; return state == .notOpen }
            becomeSecure()
            return true
        case "kCFStreamPropertySSLSettings":
            guard let d = v as? [String: Any] else { return false }
            for k in [kCFStreamSSLCertificates, kCFStreamSSLIsServer] where d[k as String] != nil { unready("\(k) of a stream") }
            rules = d
            task?.name = d[kCFStreamSSLPeerName as String] as? String
            becomeSecure()
            return true
        case "kCFStreamPropertySOCKSProxy":
            guard state == .notOpen, let d = v as? [AnyHashable: Any] else { return false }
            var all: [String: Any] = [:]
            for (k, v) in d { all["\((k.base as? StreamSOCKSProxyConfiguration)?.rawValue ?? k.base)"] = v }
            between = One(all)
            return true
        case "kCFStreamNetworkServiceType", "kCFStreamPropertyShouldCloseNativeSocket", "kCFStreamPropertyNoCellular", "kCFStreamPropertyConnectionIsCellular": return true
        default: return false
        }
    }
}
/// Says whether who answers is believed. (A session keeps its delegate, so the wire isn't that itself.)
private final class Judge: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    weak var wire: Wire?
    init(_ w: Wire) { wire = w }
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard let wire, let t = c.protectionSpace.serverTrust else { return completionHandler(.performDefaultHandling, nil) }
        wire.trust = t
        if (wire.rules[kCFStreamSSLValidatesCertificateChain as String] as? Bool) == false { completionHandler(.useCredential, URLCredential(trust: t)) } else { completionHandler(.performDefaultHandling, nil) }
    }
}

/// Which server of SOCKS a connection goes by way of: the keys of what `.socksProxyConfigurationKey` is set to
public struct StreamSOCKSProxyConfiguration: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue s: String) { rawValue = s }
    init(_ s: String) { rawValue = s }
    public static let hostKey = Self("SOCKSProxy"), portKey = Self("SOCKSPort"), versionKey = Self("kCFStreamPropertySOCKSVersion"), userKey = Self("kCFStreamPropertySOCKSUser"), passwordKey = Self("kCFStreamPropertySOCKSPassword")
}
public let NSStreamSOCKSErrorDomain = "NSStreamSOCKSErrorDomain", NSStreamSocketSSLErrorDomain = "NSStreamSocketSSLErrorDomain"
public struct StreamSOCKSProxyVersion: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue s: String) { rawValue = s }
    init(_ s: String) { rawValue = s }
    public static let version4 = Self("kCFStreamSocketSOCKSVersion4"), version5 = Self("kCFStreamSocketSOCKSVersion5")
}
public struct StreamSocketSecurityLevel: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue s: String) { rawValue = s }
    public static let none = Self(rawValue: "kCFStreamSocketSecurityLevelNone"), ssLv2 = Self(rawValue: "kCFStreamSocketSecurityLevelSSLv2"), ssLv3 = Self(rawValue: "kCFStreamSocketSecurityLevelSSLv3"), tlSv1 = Self(rawValue: "kCFStreamSocketSecurityLevelTLSv1"), negotiatedSSL = Self(rawValue: "kCFStreamSocketSecurityLevelNegotiatedSSL")
}
public struct StreamNetworkServiceTypeValue: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue s: String) { rawValue = s }
    public static let voIP = Self(rawValue: "kCFStreamNetworkServiceTypeVoIP"), video = Self(rawValue: "kCFStreamNetworkServiceTypeVideo"), background = Self(rawValue: "kCFStreamNetworkServiceTypeBackground"), voice = Self(rawValue: "kCFStreamNetworkServiceTypeVoice"), callSignaling = Self(rawValue: "kCFStreamNetworkServiceTypeCallSignaling")
}

// MARK: Core Foundation's names

public typealias CFReadStream = InputStream
public typealias CFWriteStream = OutputStream
@_foreign public enum CFStreamStatus: Int, Sendable { case notOpen, opening, open, reading, writing, atEnd, closed, error }
@_foreign public struct CFStreamPropertyKey: RawRepresentable, Hashable, @unchecked Sendable {
    public let rawValue: CFString
    public init(rawValue s: CFString) { rawValue = s }
    public init(_ s: CFString) { rawValue = s }
    public static let dataWritten = Self("kCFStreamPropertyDataWritten" as CFString), fileCurrentOffset = Self("kCFStreamPropertyFileCurrentOffset" as CFString), socketNativeHandle = Self("kCFStreamPropertySocketNativeHandle" as CFString), socketRemoteHostName = Self("kCFStreamPropertySocketRemoteHostName" as CFString), socketRemotePortNumber = Self("kCFStreamPropertySocketRemotePortNumber" as CFString)
}
public let kCFStreamPropertySocketSecurityLevel = "kCFStreamPropertySocketSecurityLevel" as CFString, kCFStreamPropertySSLSettings = "kCFStreamPropertySSLSettings" as CFString, kCFStreamPropertySSLPeerTrust = "kCFStreamPropertySSLPeerTrust" as CFString, kCFStreamPropertyShouldCloseNativeSocket = "kCFStreamPropertyShouldCloseNativeSocket" as CFString, kCFStreamPropertySOCKSProxy = "kCFStreamPropertySOCKSProxy" as CFString, kCFStreamNetworkServiceType = "kCFStreamNetworkServiceType" as CFString, kCFStreamNetworkServiceTypeVoIP = "kCFStreamNetworkServiceTypeVoIP" as CFString
public let kCFStreamPropertySOCKSProxyHost = "SOCKSProxy" as CFString, kCFStreamPropertySOCKSProxyPort = "SOCKSPort" as CFString, kCFStreamPropertySOCKSVersion = "kCFStreamPropertySOCKSVersion" as CFString, kCFStreamPropertySOCKSUser = "kCFStreamPropertySOCKSUser" as CFString, kCFStreamPropertySOCKSPassword = "kCFStreamPropertySOCKSPassword" as CFString, kCFStreamSocketSOCKSVersion4 = "kCFStreamSocketSOCKSVersion4" as CFString, kCFStreamSocketSOCKSVersion5 = "kCFStreamSocketSOCKSVersion5" as CFString
public let kCFStreamSocketSecurityLevelNone = "kCFStreamSocketSecurityLevelNone" as CFString, kCFStreamSocketSecurityLevelTLSv1 = "kCFStreamSocketSecurityLevelTLSv1" as CFString, kCFStreamSocketSecurityLevelNegotiatedSSL = "kCFStreamSocketSecurityLevelNegotiatedSSL" as CFString
public let kCFStreamSSLLevel = "kCFStreamSSLLevel" as CFString, kCFStreamSSLValidatesCertificateChain = "kCFStreamSSLValidatesCertificateChain" as CFString, kCFStreamSSLPeerName = "kCFStreamSSLPeerName" as CFString, kCFStreamSSLCertificates = "kCFStreamSSLCertificates" as CFString, kCFStreamSSLIsServer = "kCFStreamSSLIsServer" as CFString

public func CFStreamCreatePairWithSocketToHost(_ a: CFAllocator!, _ host: CFString!, _ port: UInt32, _ i: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ o: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!) {
    var (read, write) = (InputStream?.none, OutputStream?.none)
    Stream.getStreamsToHost(withName: host as String, port: Int(port), inputStream: &read, outputStream: &write)
    i?.pointee = read.map { Unmanaged.passRetained($0) }
    o?.pointee = write.map { Unmanaged.passRetained($0) }
}
public func CFStreamCreateBoundPair(_ a: CFAllocator!, _ i: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ o: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!, _ size: CFIndex) {
    var (read, write) = (InputStream?.none, OutputStream?.none)
    Stream.getBoundStreams(withBufferSize: size, inputStream: &read, outputStream: &write)
    i?.pointee = read.map { Unmanaged.passRetained($0) }
    o?.pointee = write.map { Unmanaged.passRetained($0) }
}
private func open(_ s: Stream) -> Bool { guard s.streamStatus == .notOpen else { return false }; s.open(); return s.streamStatus != .error }
public func CFReadStreamOpen(_ s: CFReadStream!) -> Bool { open(s) }
public func CFWriteStreamOpen(_ s: CFWriteStream!) -> Bool { open(s) }
public func CFReadStreamClose(_ s: CFReadStream!) { s.close() }
public func CFWriteStreamClose(_ s: CFWriteStream!) { s.close() }
public func CFReadStreamRead(_ s: CFReadStream!, _ b: UnsafeMutablePointer<UInt8>!, _ n: CFIndex) -> CFIndex { s.read(b, maxLength: n) }
public func CFWriteStreamWrite(_ s: CFWriteStream!, _ b: UnsafePointer<UInt8>!, _ n: CFIndex) -> CFIndex { s.write(b, maxLength: n) }
public func CFReadStreamHasBytesAvailable(_ s: CFReadStream!) -> Bool { s.hasBytesAvailable }
public func CFWriteStreamCanAcceptBytes(_ s: CFWriteStream!) -> Bool { s.hasSpaceAvailable }
public func CFReadStreamGetStatus(_ s: CFReadStream!) -> CFStreamStatus { CFStreamStatus(rawValue: Int(s.streamStatus.rawValue))! }
public func CFWriteStreamGetStatus(_ s: CFWriteStream!) -> CFStreamStatus { CFStreamStatus(rawValue: Int(s.streamStatus.rawValue))! }
public func CFReadStreamCopyError(_ s: CFReadStream!) -> CFError! { s.streamError.map { $0 as NSError } }
public func CFWriteStreamCopyError(_ s: CFWriteStream!) -> CFError! { s.streamError.map { $0 as NSError } }
private func asked(_ s: Stream, _ k: CFStreamPropertyKey) -> CFTypeRef? { s.property(forKey: .init(k.rawValue as String)).map { $0 as AnyObject } }
public func CFReadStreamCopyProperty(_ s: CFReadStream!, _ k: CFStreamPropertyKey!) -> CFTypeRef! { asked(s, k) }
public func CFWriteStreamCopyProperty(_ s: CFWriteStream!, _ k: CFStreamPropertyKey!) -> CFTypeRef! { asked(s, k) }
public func CFReadStreamSetProperty(_ s: CFReadStream!, _ k: CFStreamPropertyKey!, _ v: CFTypeRef!) -> Bool { s.setProperty(v, forKey: .init(k.rawValue as String)) }
public func CFWriteStreamSetProperty(_ s: CFWriteStream!, _ k: CFStreamPropertyKey!, _ v: CFTypeRef!) -> Bool { s.setProperty(v, forKey: .init(k.rawValue as String)) }
public func CFReadStreamScheduleWithRunLoop(_ s: CFReadStream!, _ loop: CFRunLoop!, _ mode: CFRunLoopMode!) { s.schedule(in: loop.own, forMode: .init(mode.rawValue as String)) }
public func CFWriteStreamScheduleWithRunLoop(_ s: CFWriteStream!, _ loop: CFRunLoop!, _ mode: CFRunLoopMode!) { s.schedule(in: loop.own, forMode: .init(mode.rawValue as String)) }
public func CFReadStreamUnscheduleFromRunLoop(_ s: CFReadStream!, _ loop: CFRunLoop!, _ mode: CFRunLoopMode!) { s.remove(from: loop.own, forMode: .init(mode.rawValue as String)) }
public func CFWriteStreamUnscheduleFromRunLoop(_ s: CFWriteStream!, _ loop: CFRunLoop!, _ mode: CFRunLoopMode!) { s.remove(from: loop.own, forMode: .init(mode.rawValue as String)) }
public func CFReadStreamSetDispatchQueue(_ s: CFReadStream!, _ q: DispatchQueue!) { s.queue = q }
public func CFWriteStreamSetDispatchQueue(_ s: CFWriteStream!, _ q: DispatchQueue!) { s.queue = q }
public func CFReadStreamCopyDispatchQueue(_ s: CFReadStream!) -> DispatchQueue! { s.queue }
public func CFWriteStreamCopyDispatchQueue(_ s: CFWriteStream!) -> DispatchQueue! { s.queue }

/// What Secure Transport would keep of a connection. No stream here has one: its name is in the stream's settings, and its trust a property.
public final class SSLContext: @unchecked Sendable { private init() {} }
public let kCFStreamPropertySSLContext = "kCFStreamPropertySSLContext" as CFString
public func SSLGetPeerDomainNameLength(_ c: SSLContext, _ length: UnsafeMutablePointer<Int>) -> OSStatus { unready("SSLGetPeerDomainNameLength") }
public func SSLGetPeerDomainName(_ c: SSLContext, _ name: UnsafeMutablePointer<Int8>?, _ length: UnsafeMutablePointer<Int>) -> OSStatus { unready("SSLGetPeerDomainName") }
