import Native

// Services of the local net by their old names. Which net that is stands in Neighbours.swift.

/// What both tell their delegates comes by the run loop they were made on, or are scheduled in.
private final class Told {
    var loops: [(RunLoop, RunLoop.Mode)] = [(.current, .default)]
    func say(_ body: @escaping () -> Void) { if let (l, m) = loops.first { l.perform(inModes: [m]) { body() } } }
    func add(_ l: RunLoop, _ m: RunLoop.Mode) { if !loops.contains(where: { $0.0 === l && $0.1 == m }) { loops.append((l, m)) } }
    func drop(_ l: RunLoop, _ m: RunLoop.Mode) { loops.removeAll { $0.0 === l && $0.1 == m } }
}
private func fault(_ c: NetService.ErrorCode) -> [String: NSNumber] { [NetService.errorCode: NSNumber(value: c.rawValue), NetService.errorDomain: 10] }

@objc public protocol NetServiceDelegate: NSObjectProtocol {
    @objc optional func netServiceWillPublish(_ sender: NetService)
    @objc optional func netServiceDidPublish(_ sender: NetService)
    @objc optional func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber])
    @objc optional func netServiceWillResolve(_ sender: NetService)
    @objc optional func netServiceDidResolveAddress(_ sender: NetService)
    @objc optional func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber])
    @objc optional func netServiceDidStop(_ sender: NetService)
    @objc optional func netService(_ sender: NetService, didUpdateTXTRecord data: Data)
    @objc optional func netService(_ sender: NetService, didAcceptConnectionWith inputStream: InputStream, outputStream: OutputStream)
}
open class NetService: NSObject, @unchecked Sendable {
    public class var errorCode: String { "NSNetServicesErrorCode" }
    public class var errorDomain: String { "NSNetServicesErrorDomain" }
    @_foreign("NSNetServicesError") public enum ErrorCode: Int, Sendable { case unknownError = -72000, collisionError = -72001, notFoundError = -72002, activityInProgress = -72003, badArgumentError = -72004, cancelledError = -72005, invalidError = -72006, timeoutError = -72007, missingRequiredConfigurationError = -72008 }
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let noAutoRename = Self(rawValue: 1), listenForConnections = Self(rawValue: 2)
    }
    open private(set) var name: String, type: String, domain: String, port: Int, hostName: String?, addresses: [Data]? = []
    open weak var delegate: (any NetServiceDelegate)?
    open var includesPeerToPeer = false
    private let told = Told()
    private var text: Data?, offered: UInt64?, asks = 0, watched: UInt64?
    public init(domain d: String, type t: String, name n: String, port p: Int32) { (domain, type, name, port) = (d, t, n, Int(p)) }
    public convenience init(domain d: String, type t: String, name n: String) { self.init(domain: d, type: t, name: n, port: -1) }
    deinit { end() }
    private func end() {
        if let offered { _Nearby.withdraw(offered) }
        if let watched { _Nearby.leave(watched) }
        (offered, watched) = (nil, nil)
        asks += 1
    }
    open override func isEqual(_ o: Any?) -> Bool { guard let o = o as? NetService else { return false }; return (name, type, domain) == (o.name, o.type, o.domain) }
    open override var hash: Int { name.hashValue }
    open override var description: String { "<NSNetService 0x\(String(UInt(bitPattern: ObjectIdentifier(self).hashValue), radix: 16))> \(domain) \(type) \(name) \(port)" }
    open func schedule(in l: RunLoop, forMode m: RunLoop.Mode) { told.add(l, m) }
    open func remove(from l: RunLoop, forMode m: RunLoop.Mode) { told.drop(l, m) }

    open func publish() { publish(options: []) }
    open func publish(options o: Options) {
        func no(_ c: ErrorCode) { told.say { [self] in delegate?.netService?(self, didNotPublish: fault(c)) } }
        if offered != nil { return no(.activityInProgress) }
        if o.contains(.listenForConnections) { unready("NetService.publish(options: .listenForConnections)") }
        guard _Offer.isType(type), (0...65535).contains(port), _Offer.isNear(domain) else { return no(.badArgumentError) }
        delegate?.netServiceWillPublish?(self)
        offered = _Nearby.offer(_Offer(name: name.isEmpty ? _Offer.called : name, type: type, port: UInt16(port), text: text?.array ?? [0]), renames: !o.contains(.noAutoRename)) { [weak self] made in
            guard let self else { return }
            guard let made else { offered = nil; return no(.collisionError) }
            (name, hostName) = (made.name, made.host)
            told.say { self.delegate?.netServiceDidPublish?(self) }
        }
    }
    open func resolve() { resolve(withTimeout: 5) }
    open func resolve(withTimeout t: TimeInterval) {
        if offered != nil { told.say { [self] in delegate?.netService?(self, didNotResolve: fault(.activityInProgress)) }; return }
        delegate?.netServiceWillResolve?(self)
        asks += 1
        let n = asks, until = t > 0 ? _now(0) + UInt64(t * 1e9) : .max, name = name, type = type
        _ = _spawn { [weak self] in
            let o = _Nearby.find(name, type, until: until, stopped: { self == nil || self!.asks != n })
            guard let self, asks == n else { return }
            guard let o else { return told.say { self.delegate?.netService?(self, didNotResolve: fault(.timeoutError)) } }
            told.say { if self.asks == n { self.know(o); self.delegate?.netServiceDidResolveAddress?(self) } }
        }
    }
    private func know(_ o: _Offer) {
        (port, hostName, text) = (Int(o.port), o.host, Data(o.text))
        addresses = [Data([16, 2, UInt8(o.port >> 8), UInt8(o.port & 255), 127, 0, 0, 1] + [UInt8](repeating: 0, count: 8))]
    }
    open func stop() {
        end()
        told.say { [self] in delegate?.netServiceDidStop?(self) }
    }
    open func getInputStream(_ i: UnsafeMutablePointer<InputStream?>?, outputStream o: UnsafeMutablePointer<OutputStream?>?) -> Bool {
        if port <= 0, let found = _Nearby.find(name, type, until: _now(0) + 1_000_000_000) { know(found) }
        guard port > 0 else { return false }
        Stream.getStreamsToHost(withName: "127.0.0.1", port: port, inputStream: i, outputStream: o)
        return true
    }

    // MARK: What is said of it

    open func setTXTRecord(_ d: Data?) -> Bool { text = d; if let offered { _Nearby.change(offered, text: d?.array ?? [0]) }; return true }
    open func txtRecordData() -> Data? { text ?? Data() }
    open func startMonitoring() {
        guard watched == nil else { return }
        let name = name
        watched = _Nearby.look(type) { [weak self] all in
            for e in all {
                switch e {
                case .came(let o), .changed(_, let o):
                    if let self, o.name == name { told.say { self.text = Data(o.text); self.delegate?.netService?(self, didUpdateTXTRecord: Data(o.text)) } }
                case .went: break
                }
            }
        }
    }
    open func stopMonitoring() { if let watched { _Nearby.leave(watched) }; watched = nil }
    /// Each is its length and `key=value`; without a `=` it is only there.
    open class func dictionary(fromTXTRecord d: Data) -> [String: Data] {
        var out: [String: Data] = [:]
        for p in _textParts(d.array) {
            let i = p.firstIndex(of: 61) ?? p.count
            guard i > 0, let k = String(validating: p[..<i], as: UTF8.self), out[k] == nil else { continue }
            // One without a `=` has nothing there, not even no bytes, and a dictionary of data can't hold that: it is the end of the program on Apple's too.
            if i == p.count { fatalError("Could not cast value of type 'NSNull' to 'NSData'.") }
            out[k] = Data(p[(i + 1)...])
        }
        return out
    }
    open class func data(fromTXTRecord all: [String: Data]) -> Data {
        var out: [UInt8] = []
        for (k, v) in all { let one = Array(k.utf8) + (v.isEmpty ? [] : [61] + v.array); if one.count < 256 { out += [UInt8(one.count)] + one } }
        return Data(out)
    }
}
/// The pieces of a TXT record, up to one that isn't whole
public func _textParts(_ b: [UInt8]) -> [[UInt8]] {
    var at = 0, out: [[UInt8]] = []
    while at < b.count, case let n = Int(b[at]), at + 1 + n <= b.count { out.append(Array(b[(at + 1)..<(at + 1 + n)])); at += 1 + n }
    return out
}

@objc public protocol NetServiceBrowserDelegate: NSObjectProtocol {
    @objc optional func netServiceBrowserWillSearch(_ browser: NetServiceBrowser)
    @objc optional func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser)
    @objc optional func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber])
    @objc optional func netServiceBrowser(_ browser: NetServiceBrowser, didFindDomain domainString: String, moreComing: Bool)
    @objc optional func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool)
    @objc optional func netServiceBrowser(_ browser: NetServiceBrowser, didRemoveDomain domainString: String, moreComing: Bool)
    @objc optional func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool)
}
open class NetServiceBrowser: NSObject, @unchecked Sendable {
    open weak var delegate: (any NetServiceBrowserDelegate)?
    open var includesPeerToPeer = false
    private let told = Told()
    private var looks: UInt64?, runs = false
    public override init() {}
    deinit { if let looks { _Nearby.leave(looks) } }
    open func schedule(in l: RunLoop, forMode m: RunLoop.Mode) { told.add(l, m) }
    open func remove(from l: RunLoop, forMode m: RunLoop.Mode) { told.drop(l, m) }
    private func begins(_ good: Bool) -> Bool {
        if runs || !good { let c = runs ? NetService.ErrorCode.activityInProgress : .badArgumentError; told.say { [self] in delegate?.netServiceBrowser?(self, didNotSearch: fault(c)) }; return false }
        runs = true
        delegate?.netServiceBrowserWillSearch?(self)
        return true
    }
    private func domains() { if begins(true) { told.say { [self] in if runs { delegate?.netServiceBrowser?(self, didFindDomain: "local.", moreComing: false) } } } }
    open func searchForBrowsableDomains() { domains() }
    open func searchForRegistrationDomains() { domains() }
    open func searchForServices(ofType t: String, inDomain d: String) {
        guard begins(_Offer.isType(t)) else { return }
        // There is no other net where anything could be.
        guard _Offer.isNear(d) else { return }
        looks = _Nearby.look(t) { [weak self] all in
            self?.told.say {
                guard let self, self.runs else { return }
                let all = all.filter { if case .changed = $0 { false } else { true } }
                for (i, e) in all.enumerated() {
                    func service(_ o: _Offer) -> NetService { NetService(domain: "local.", type: o.type + ".", name: o.name) }
                    switch e {
                    case .came(let o): self.delegate?.netServiceBrowser?(self, didFind: service(o), moreComing: i + 1 < all.count)
                    case .went(let o): self.delegate?.netServiceBrowser?(self, didRemove: service(o), moreComing: i + 1 < all.count)
                    case .changed: break
                    }
                }
            }
        }
    }
    open func stop() {
        guard runs else { return }
        if let looks { _Nearby.leave(looks) }
        (looks, runs) = (nil, false)
        told.say { [self] in delegate?.netServiceBrowserDidStopSearch?(self) }
    }
}
