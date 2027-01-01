@_exported import UIKit
import Native
import Network

// Phones near each other. Near are the programs that run on this machine at the same time, and the parts of one program: they find and
// reach each other over 127.0.0.1, and nothing of it leaves the machine. Begun without a network, a program finds only its own.
//
// In which order and on which queue Apple's says what is from its documentation, and wasn't compared with a phone: see UNMEASURED below.
//
// UNMEASURED: the delegates of an advertiser and a browser are called on the main queue, a session's on one of its own; who calls
// `disconnect` hears `notConnected` of each peer too; who is declined, or waits too long, hears `notConnected` without a `connecting`;
// a browser isn't told of an advertiser with its own peer; what the errors say, and what the sheet and the question look like.

/// A phone, or whoever speaks for one. Two are the same if one came from the other, by whatever way: not by the name.
open class MCPeerID: NSObject, NSCopying, NSSecureCoding {
    let number: UInt64
    public let displayName: String
    public init(displayName name: String) {
        if name.isEmpty || name.utf8.count > 63 { _raise(.invalidArgumentException, "Invalid displayName passed: \(name)") }
        (number, displayName) = (.random(in: 1 ... .max), name)
    }
    init(_ n: UInt64, _ name: String) { (number, displayName) = (n, name) }
    public class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) {
        guard let name = c.decodeObject(of: NSString.self, forKey: "displayName") as String?, let n = UInt64(c.decodeObject(of: NSString.self, forKey: "identifier") as String? ?? "") else { return nil }
        (number, displayName) = (n, name)
    }
    open func encode(with c: NSCoder) { c.encode(displayName as NSString, forKey: "displayName"); c.encode("\(number)" as NSString, forKey: "identifier") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? MCPeerID)?.number == number }
    open override var hash: Int { Int(truncatingIfNeeded: number) }
    open override var description: String { "<MCPeerID: \(Unmanaged.passUnretained(self).toOpaque()) DisplayName = \(displayName)>" }
}

public let MCErrorDomain = "MCErrorDomain"
public struct MCError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("MCErrorCode") public enum Code: Int, _ErrorCodeProtocol, Sendable { public typealias _ErrorType = MCError; case unknown, notConnected, invalidParameter, unsupported, timedOut, cancelled, unavailable }
    public static var errorDomain: String { MCErrorDomain }
    public static let unknown = Code.unknown, notConnected = Code.notConnected, invalidParameter = Code.invalidParameter, unsupported = Code.unsupported, timedOut = Code.timedOut, cancelled = Code.cancelled, unavailable = Code.unavailable
    init(_ c: Code, _ text: String) { _nsError = NSError(domain: MCErrorDomain, code: c.rawValue, userInfo: [NSLocalizedDescriptionKey: text]) }
}

// MARK: What goes over the wire

/// Some pieces of bytes as one, each with its length before it
func pack(_ all: [Data]) -> Data { var d = Data(); for a in all { d.append(bytes(UInt64(a.count))); d.append(a) }; return d }
func unpack(_ d: Data) -> [Data]? {
    var all: [Data] = [], at = d.startIndex
    while at < d.endIndex {
        guard d.endIndex - at >= 8, let n = Int(exactly: number(d[at..<(at + 8)])), n <= d.endIndex - at - 8 else { return nil }
        all.append(Data(d[(at + 8)..<(at + 8 + n)]))
        at += 8 + n
    }
    return all
}
func bytes(_ n: UInt64) -> Data { Data((0..<8).map { UInt8(truncatingIfNeeded: n >> (56 - 8 * $0)) }) }
func number(_ d: Data) -> UInt64 { d.reduce(0) { $0 << 8 | UInt64($1) } }
func text(_ d: Data) -> String { String(decoding: d, as: UTF8.self) }
extension MCPeerID {
    var packed: Data { pack([bytes(number), Data(displayName.utf8)]) }
    static func of(_ d: Data) -> MCPeerID? { unpack(d).flatMap { $0.count == 2 ? MCPeerID(MultipeerConnectivity.number($0[0]), text($0[1])) : nil } }
}

/// A connection with one program, in which records go both ways, each with what it is and some pieces of bytes. A stream or a file
/// has one for itself, where nothing but its bytes come after the first record.
final class Line: @unchecked Sendable {
    enum Kind: UInt8 { case look = 1, here, invite, yes, no, join, sure, data, meet, stream, file, done }
    static let queue = DispatchQueue(label: "com.apple.MultipeerConnectivity")
    let wire: NWConnection
    /// Who hears what comes, and that nothing comes any more
    var heard: ((Kind, [Data]) -> Void)?, ended: (() -> Void)?
    /// From now on somebody else reads what comes.
    var isBare = false
    private var over = false

    init(_ w: NWConnection) {
        wire = w
        w.stateUpdateHandler = { [weak self] s in switch s { case .waiting, .failed: self?.close(); default: break } }
        w.start(queue: Line.queue)
    }
    convenience init(to port: UInt16) { self.init(NWConnection(host: .ipv4(.loopback), port: .init(integerLiteral: port), using: .tcp)) }
    func listen(_ h: @escaping (Kind, [Data]) -> Void) { heard = h; next() }
    private func next() {
        wire.receive(minimumIncompleteLength: 9, maximumLength: 9) { [self] d, _, _, _ in
            guard let d, d.count == 9, let kind = Kind(rawValue: d[0]), let n = Int(exactly: number(d[1...])), n < 1 << 31 else { return close() }
            if n == 0 { return take(kind, []) }
            wire.receive(minimumIncompleteLength: n, maximumLength: n) { [self] d, _, _, _ in
                guard let d, d.count == n, let all = unpack(d) else { return close() }
                take(kind, all)
            }
        }
    }
    private func take(_ k: Kind, _ all: [Data]) { if !over { heard?(k, all); if !isBare, !over { next() } } }
    func say(_ k: Kind, _ all: [Data] = [], _ sent: (() -> Void)? = nil) {
        let d = pack(all)
        wire.send(content: Data([k.rawValue]) + bytes(UInt64(d.count)) + d, completion: .contentProcessed { _ in sent?() })
    }
    func close() {
        guard !over else { return }
        over = true
        // What was said before still goes.
        if wire.state == .ready { wire.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { [wire] _ in wire.cancel() }) } else { wire.cancel() }
        let e = ended
        (heard, ended) = (nil, nil)
        e?()
    }
}

// MARK: Who is there

struct Weak<T: AnyObject> { weak var it: T? }

/// Where the others reach what this program has: one port for all of it, which is open as long as there is something to be reached.
enum Door {
    nonisolated(unsafe) static var advertisers: [UInt64: Weak<MCNearbyServiceAdvertiser>] = [:], sessions: [UInt64: Weak<MCSession>] = [:], browsers: [UInt64: Weak<MCNearbyServiceBrowser>] = [:]
    nonisolated(unsafe) private static var listener: NWListener?, air: Air?, watches = false

    /// The port; 0 if there can't be one
    static var port: UInt16 {
        if listener == nil {
            let p = NWParameters.tcp
            p.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
            guard let l = try? NWListener(using: p) else { return 0 }
            l.newConnectionHandler = { greet(Line($0)) }
            l.start(queue: Line.queue)
            if case .failed = l.state { return 0 }
            listener = l
        }
        return listener?.port?.rawValue ?? 0
    }
    /// Something came or went: closes what nobody needs any more.
    static func tidy() {
        advertisers = advertisers.filter { $0.value.it != nil }
        browsers = browsers.filter { $0.value.it != nil }
        sessions = sessions.filter { $0.value.it != nil }
        if advertisers.isEmpty, sessions.isEmpty { listener?.cancel(); listener = nil }
        if advertisers.isEmpty, browsers.isEmpty { air?.close(); air = nil }
    }
    /// What goes to all programs of this machine, if they can be reached
    static func call(_ words: [String]) {
        if _isOffline { return }
        if air == nil { air = Air() }
        air?.say(words)
    }
    static func began(_ a: MCNearbyServiceAdvertiser) {
        advertisers[a.number] = Weak(it: a)
        watch()
        for b in browsers.values { b.it?.consider(a.serviceType, port, a.number) }
        call(["here", a.serviceType, "\(port)", "\(a.number)"])
    }
    static func began(_ b: MCNearbyServiceBrowser) {
        browsers[b.number] = Weak(it: b)
        watch()
        for a in advertisers.values { if let a = a.it { b.consider(a.serviceType, port, a.number) } }
        call(["who", b.serviceType])
    }
    static func heard(_ w: [String]) {
        if w.count == 2, w[0] == "who" { for a in advertisers.values { if let a = a.it, a.serviceType == w[1] { call(["here", a.serviceType, "\(port)", "\(a.number)"]) } } }
        if w.count == 4, w[0] == "here", let p = UInt16(w[2]), let n = UInt64(w[3]) { for b in browsers.values { b.it?.consider(w[1], p, n) } }
    }
    /// Somebody came. What they say first is what they came for.
    private static func greet(_ l: Line) {
        l.listen { k, all in
            switch k {
            case .look where all.count == 1: if let a = advertisers[number(all[0])]?.it { a.met(l) } else { l.close() }
            case .invite where all.count == 3: if let a = advertisers[number(all[0])]?.it, let from = Card(all[1]) { a.invited(l, from, all[2]) } else { l.close() }
            case .join where all.count == 2: if let s = sessions[number(all[0])]?.it, let from = Card(all[1]) { s.joined(l, from) } else { l.close() }
            case .stream where all.count == 3: if let s = sessions[number(all[0])]?.it { s.streamed(l, number(all[1]), text(all[2])) } else { l.close() }
            case .file where all.count == 4: if let s = sessions[number(all[0])]?.it { s.sent(l, number(all[1]), text(all[2]), Int64(number(all[3]))) } else { l.close() }
            default: l.close()
            }
        }
    }
    /// An app in the background isn't there for others; what was open then doesn't come back by itself.
    private static func watch() {
        if watches { return }
        watches = true
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: nil) { _ in
            for s in sessions.values { s.it?.disconnect() }
            for a in advertisers.values { a.it?.pause() }
            for b in browsers.values { b.it?.pause() }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: nil) { _ in
            for a in advertisers.values { a.it?.goOn() }
            for b in browsers.values { b.it?.goOn() }
        }
    }
}

/// Words to every program of this machine that listens for them, over the address of 127.0.0.0/8 that is everybody's. They say who is
/// there and where; that one has gone is known by its connection, which ends with it however that came about.
private final class Air {
    private static let port: UInt16 = 27353, greeting = "blinkrun nearby 1"
    private let file = _socket(2, 2), me = "\(UInt64.random(in: 1 ... .max))"
    private var stack = 0, over = false
    init?() {
        let all = _Address(v4: [127, 255, 255, 255], port: Air.port)
        guard file >= 0, _setOption(file, 1, 2, 1) == 0, _setOption(file, 1, 6, 1) == 0, _bind(file, all) == 0 else { if file >= 0 { _ = _native_close(file) }; return nil }
        stack = _spawn { [self] in
            var room = [UInt8](repeating: 0, count: 1024)
            while !over {
                let n = room.withUnsafeMutableBytes { _receive(file, $0.baseAddress!, 1024) }
                if n < 0 { _ = _waitFiles([(file, 1)]); continue }
                let w = String(decoding: room[..<n], as: UTF8.self).split(separator: "\n").map(String.init)
                if w.count > 2, w[0] == Air.greeting, w[1] != me { Line.queue.async { Door.heard(Array(w[2...])) } }
            }
            _ = _native_close(file)
        }
    }
    func say(_ words: [String]) {
        let b = Array(([Air.greeting, me] + words).joined(separator: "\n").utf8)
        _ = b.withUnsafeBytes { _send(file, $0.baseAddress!, b.count, to: _Address(v4: [127, 255, 255, 255], port: Air.port)) }
    }
    func close() { over = true; _wake(stack) }
}
