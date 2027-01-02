import Foundation
import Native

// Many ends that are spoken to at once: groups of multicast. Written from the documentation and not compared with Apple's: see NET-FINDINGS.
// A group stays on this machine only where its parameters say so; where there is no network, others wait for one.

public protocol NWGroupDescriptor: AnyObject, Sendable { var members: [NWEndpoint] { get } }
public class NWMulticastGroup: NWGroupDescriptor, @unchecked Sendable {
    public private(set) var members: [NWEndpoint]
    public let sourceFilter: NWEndpoint?, isUnicastDisabled: Bool
    fileprivate let places: [_Address]
    public init(for groupAddresses: [NWEndpoint], from: NWEndpoint? = nil, disableUnicast: Bool = false) throws {
        (members, sourceFilter, isUnicastDisabled) = (groupAddresses, from, disableUnicast)
        places = groupAddresses.compactMap { address($0) }
        // Each is a group's, and all are heard at one port.
        guard !places.isEmpty, places.count == groupAddresses.count, places.allSatisfy({ ($0.isV6 ? $0.host[0] == 0xFF : $0.host[0] & 0xF0 == 0xE0) && $0.port == places[0].port }) else { throw posix(22) }
    }
}
/// The streams of one QUIC connection
public class NWMultiplexGroup: NWGroupDescriptor, @unchecked Sendable {
    public private(set) var members: [NWEndpoint]
    public init(to e: NWEndpoint) { members = [e] }
}
private func address(_ e: NWEndpoint?) -> _Address? {
    switch e {
    case .hostPort(.ipv4(let i), let p)?: _Address(v4: Array(i.rawValue), port: p.rawValue)
    case .hostPort(.ipv6(let i), let p)?: _Address(v6: Array(i.rawValue), port: p.rawValue)
    default: nil
    }
}

public final class NWConnectionGroup: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public class Message: NWConnection.ContentContext, @unchecked Sendable {
        public static let `default` = Message(identifier: "Default Message", priority: 0)
        public fileprivate(set) var remoteEndpoint: NWEndpoint?, localEndpoint: NWEndpoint?
        public var path: NWPath? { group == nil ? nil : NWPathMonitor.network }
        fileprivate weak var group: NWConnectionGroup?
        fileprivate var from: _Address?
        /// What a context of C is
        public convenience init(nw: nw_content_context_t) {
            let c = (nw as! CContext).v
            self.init(identifier: c.identifier, expiration: c.expirationMilliseconds, priority: c.relativePriority, isFinal: c.isFinal, antecedent: c.antecedent, metadata: c.protocolMetadata)
            if let m = c as? Message { (remoteEndpoint, localEndpoint, group, from) = (m.remoteEndpoint, m.localEndpoint, m.group, m.from) }
        }
        public func reply(content: Data?, message: Message = .default) { if let group, let from { group.put(Out(content, from) { _ in }) } }
        public func extractConnection() -> NWConnection? { from.flatMap { group?.apart($0) } }
        public func metadata(definition d: NWProtocolDefinition) -> NWProtocolMetadata? { protocolMetadata(definition: d) }
    }
    public let descriptor: any NWGroupDescriptor, parameters: NWParameters
    public private(set) var state = State.setup, queue: DispatchQueue?
    public var stateUpdateHandler: (@Sendable (State) -> Void)?, newConnectionHandler: (@Sendable (NWConnection) -> Void)?
    private var hears: (most: Int, rejects: Bool, tell: (Message, Data?, Bool) -> Void)?
    private struct Out { let bytes: [UInt8], to: _Address?, done: (NWError?) -> Void; init(_ d: Data?, _ t: _Address?, _ f: @escaping (NWError?) -> Void) { (bytes, to, done) = (d.map { [UInt8]($0) } ?? [], t, f) } }
    /// Who listens for what is sent to one alone, which is also where all that is sent comes from; and who listens for each group
    private var own: Hub?, groups: [Int32] = [], stacks: [Int] = [], outs: [Out] = []
    public init(with d: any NWGroupDescriptor, using p: NWParameters) { (descriptor, parameters) = (d, p) }
    public var debugDescription: String { "[G \(state)]" }
    deinit { shut() }

    public func setReceiveHandler(maximumMessageSize: Int = .max, rejectOversizedMessages: Bool = true, handler: (@Sendable (Message, Data?, Bool) -> Void)?) { hears = handler.map { (maximumMessageSize, rejectOversizedMessages, $0) } }
    private func become(_ s: State) { state = s; queue?.async { self.stateUpdateHandler?(s) } }
    public func start(queue q: DispatchQueue) {
        guard queue == nil else { return }
        queue = q
        if !(descriptor is NWMulticastGroup) { unready("QUIC") }
        guard parameters.udp else { return become(.failed(posix(22))) }
        join()
    }
    private var isNear: Bool { parameters.requiredInterfaceType == .loopback || parameters.requiredInterface?.type == .loopback || parameters.acceptLocalOnly }
    private nonisolated(unsafe) static var waiting: [ObjectIdentifier: NWConnectionGroup] = [:]
    static func networkIsBack() { let all = waiting.values; waiting = [:]; for g in all { g.join() } }
    private func join() {
        if !isNear, NWPathMonitor.network.status != .satisfied { NWConnectionGroup.waiting[ObjectIdentifier(self)] = self; return become(.waiting(posix(50))) }
        let group = descriptor as! NWMulticastGroup
        do { try open(group) } catch { shut(); return become(.failed(error as! NWError)) }
        become(.ready)
        let all = outs
        outs = []
        for o in all { put(o) }
    }
    private func open(_ g: NWMulticastGroup) throws {
        func check(_ r: Int32) throws { if r < 0 { throw posix(Int(-r)) } }
        func socket(_ a: _Address) throws -> Int32 {
            let f = _socket(a.family, 2)
            try check(f)
            do {
                try check(_setOption(f, 1, 2, 1))
                // Only what this one joined, and not what anybody on this machine did.
                try check(a.isV6 ? _setOption(f, 41, 29, 0) : _setOption(f, 0, 49, 0))
                try check(_bind(f, a))
            } catch { _ = _native_close(f); throw error }
            return f
        }
        let first = g.places[0], all = [UInt8](repeating: 0, count: first.host.count), on: Int32 = isNear ? 1 : 0
        let hub = Hub(try socket(first.isV6 ? _Address(v6: all, port: first.port) : _Address(v4: all, port: first.port)))
        own = hub
        for a in g.places {
            let f = try socket(a)
            groups.append(f)
            // `struct ip_mreqn` and `struct ipv6_mreq`
            let index = withUnsafeBytes(of: on) { Array($0) }, asked = a.isV6 ? a.host + index : a.host + [0, 0, 0, 0] + index
            try check(asked.withUnsafeBytes { _setOption(f, a.isV6 ? 41 : 0, a.isV6 ? 20 : 35, $0.baseAddress!, $0.count) })
            if on != 0 { try check(a.isV6 ? _setOption(hub.file, 41, 17, on) : asked.withUnsafeBytes { _setOption(hub.file, 0, 32, $0.baseAddress!, $0.count) }) }
            listen(f, endpoint(a), g)
        }
        if let n = (parameters.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options)?.hopLimit, n > 0 { _ = first.isV6 ? _setOption(hub.file, 41, 18, Int32(n)) : _setOption(hub.file, 0, 33, Int32(n)) }
        listen(hub.file, nil, g)
    }
    private func listen(_ f: Int32, _ place: NWEndpoint?, _ g: NWMulticastGroup) {
        let only = address(g.sourceFilter), hub = own!
        stacks.append(_spawn { [weak self] in
            var room = [UInt8](repeating: 0, count: 1 << 16)
            // What was taken out of a group goes on without it.
            while self?.own === hub || place == nil && !hub.peers.isEmpty {
                if _waitFiles([(f, 1)], until: self?.own === hub ? .max : _now(0) + 1_000_000_000)[0] & 1 == 0 { continue }
                while true {
                    let (n, from) = room.withUnsafeMutableBytes { _receiveFrom(f, $0.baseAddress!, 1 << 16) }
                    if n < 0 { break }
                    if place == nil, let c = hub.peers[from] { c.came(Array(room[..<n])); continue }
                    guard let self, own === hub else { continue }
                    if place == nil && g.isUnicastDisabled || only.map({ $0.host != from.host || $0.port != 0 && $0.port != from.port }) ?? false { continue }
                    came(Data(room[..<n]), from, place ?? _ownAddress(f).map { endpoint($0) })
                }
            }
        })
    }
    private func came(_ d: Data, _ from: _Address, _ at: NWEndpoint?) {
        queue!.async { [self] in
            guard state == .ready, let h = hears else { return }
            if d.count > h.most, h.rejects { return }
            let m = Message(identifier: "socket", priority: 0, metadata: [NWProtocolUDP.Metadata()])
            (m.remoteEndpoint, m.localEndpoint, m.group, m.from) = (endpoint(from), at, self, from)
            h.tell(m, d.count > h.most ? d.prefix(h.most) : d, d.count <= h.most)
        }
    }
    public func send(content: Data?, to e: NWEndpoint? = nil, message: Message = .default, completion: @escaping (NWError?) -> Void) {
        let to = address(e)
        if e != nil, to == nil { return tell(completion, posix(22)) }
        put(Out(content, to, completion))
    }
    private func tell(_ f: @escaping (NWError?) -> Void, _ e: NWError?) { (queue ?? .global()).async { f(e) } }
    private func put(_ o: Out) {
        switch state {
        case .setup, .waiting: return outs.append(o)
        case .cancelled: return tell(o.done, posix(89))
        case .failed: return tell(o.done, posix(57))
        case .ready: break
        }
        var wrong: NWError?
        for a in o.to.map({ [$0] }) ?? (descriptor as! NWMulticastGroup).places {
            let n = o.bytes.withUnsafeBytes { b in _send(own!.file, b.baseAddress ?? UnsafeRawPointer(bitPattern: 16)!, b.count, to: a) }
            if n < 0, n != -35 { wrong = posix(-n) }
        }
        tell(o.done, wrong)
    }
    public func cancel() {
        guard state != .cancelled else { return }
        NWConnectionGroup.waiting[ObjectIdentifier(self)] = nil
        shut()
        become(.cancelled)
        for o in outs { tell(o.done, posix(89)) }
        outs = []
    }
    private func shut() {
        own = nil
        for f in groups { _ = _native_close(f) }
        for s in stacks { _wake(s) }
        (groups, stacks) = ([], [])
    }
    /// From now on what this one sends to this end alone is its connection's.
    private func apart(_ a: _Address) -> NWConnection? { NWConnection(self, a) }
    fileprivate func way(_ a: _Address?) -> (Hub, _Address)? { if state == .ready, let own, let a, own.peers[a] == nil { (own, a) } else { nil } }
    public func extract(connectionTo e: NWEndpoint? = nil, using: NWProtocolOptions? = nil) -> NWConnection? { address(e).flatMap { apart($0) } }
    public func reinsert(connection c: NWConnection) -> Bool {
        guard let own, let i = own.peers.first(where: { $0.value === c }) else { return false }
        own.peers[i.key] = nil
        return true
    }
    public func metadata(definition d: NWProtocolDefinition) -> NWProtocolMetadata? { nil }
}
extension NWConnection {
    /// What comes from there and goes there doesn't go by the group from here on.
    fileprivate convenience init?(_ g: NWConnectionGroup, _ a: _Address?) {
        guard let (own, a) = g.way(a) else { return nil }
        self.init(Wire(own, a), g.parameters)
        own.peers[a] = self
    }
    public convenience init?(from g: NWConnectionGroup, to e: NWEndpoint? = nil, using: NWProtocolOptions? = nil) {
        guard g.descriptor is NWMulticastGroup else { return nil }
        // Of one that wasn't started it is a connection like others.
        if g.queue == nil, let e, address(e) != nil { self.init(to: e, using: g.parameters) } else { self.init(g, address(e)) }
    }
    public convenience init?(message m: NWConnectionGroup.Message) { guard let g = m.group else { return nil }; self.init(g, m.from) }
}
