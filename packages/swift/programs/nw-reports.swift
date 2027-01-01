// What a connection says of itself (how it was established, what went over it), what the parameters refuse, and how all of them are written; all within this program, over 127.0.0.1. The Mac's output.
import Network
let q = DispatchQueue(label: "q")
func at(_ p: NWParameters) -> NWParameters { p.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any); return p }
func serve(_ p: NWParameters = .tcp) throws -> NWListener {
    let l = try NWListener(using: at(p)), ready = DispatchSemaphore(value: 0); l.stateUpdateHandler = { if $0 == .ready { ready.signal() } }
    l.newConnectionHandler = { c in c.start(queue: q); func go() { c.receive(minimumIncompleteLength: 1, maximumLength: 100_000) { d, _, end, e in if let d { c.send(content: d, completion: .contentProcessed { _ in }) }; if e == nil, !end { go() } } }; go() }
    l.start(queue: .global()); ready.wait(); return l
}
func tries(_ n: String, _ l: NWListener, _ change: (NWParameters) -> Void) {
    let p = NWParameters.tcp; change(p); let c = NWConnection(host: "127.0.0.1", port: l.port!, using: p), lock = NSLock(); nonisolated(unsafe) var said: [String] = []
    c.stateUpdateHandler = { s in lock.withLock { said.append("\(s)") } }; c.pathUpdateHandler = { p in lock.withLock { said.append("path \(p.status) \(p.availableInterfaces.map(\.name)) \(p.unsatisfiedReason)") } }
    c.start(queue: q); usleep(300_000); let now = lock.withLock { said }; print(n, now); print("   ", c.currentPath.map { "\($0.status) \($0.isExpensive) \($0.usesInterfaceType(.loopback))" } ?? "nil", p); c.cancel()
}
func asks() async throws {
    let l = try serve()
    print("-- what the parameters refuse")
    tries("plain", l) { _ in }; tries("loopback", l) { $0.requiredInterfaceType = .loopback }; tries("wifi", l) { $0.requiredInterfaceType = .wifi }; tries("cellular", l) { $0.requiredInterfaceType = .cellular }; tries("no loopback", l) { $0.prohibitedInterfaceTypes = [.loopback] }; tries("no wifi", l) { $0.prohibitedInterfaceTypes = [.wifi, .cellular] }
    tries("no expensive", l) { $0.prohibitExpensivePaths = true }; tries("no constrained", l) { $0.prohibitConstrainedPaths = true }; tries("local only", l) { $0.acceptLocalOnly = true }; tries("peer to peer", l) { $0.includePeerToPeer = true }
    tries("a port of its own", l) { $0.requiredLocalEndpoint = .hostPort(host: .ipv4(.any), port: 47313); $0.allowLocalEndpointReuse = true }; tries("an address that isn't here", l) { $0.requiredLocalEndpoint = .hostPort(host: "192.0.2.1", port: .any) }; tries("another family", l) { $0.requiredLocalEndpoint = .hostPort(host: .ipv6(.loopback), port: .any) }
    print("-- how they are written")
    for p in [NWParameters.tcp, .udp, .tls, .dtls, NWParameters()] { print(p) }
    let w = NWParameters.tcp; w.defaultProtocolStack.applicationProtocols.insert(NWProtocolWebSocket.Options(), at: 0); w.serviceClass = .background; w.preferNoProxies = true; w.allowFastOpen = true; w.expiredDNSBehavior = .allow; w.multipathServiceType = .handover; w.attribution = .user; print(w); print(w.copy())
    let own = at(.tcp); own.acceptLocalOnly = true; own.includePeerToPeer = true; own.allowLocalEndpointReuse = true; print(own)
    print(NWProtocolTCP.definition, NWProtocolTLS.definition, NWProtocolIP.definition, NWProtocolUDP.definition, NWProtocolWebSocket.definition, NWProtocolTCP.definition.name, NWProtocolTCP.definition == NWProtocolTCP.definition)
    print("-- what a connection says of itself")
    let c = NWConnection(host: "127.0.0.1", port: l.port!, using: .tcp), ready = DispatchSemaphore(value: 0); c.stateUpdateHandler = { if $0 == .ready { ready.signal() } }
    let gate = DispatchSemaphore(value: 0)
    c.requestEstablishmentReport(queue: q) { print("before the start", $0 == nil); gate.signal() }; usleep(200_000)
    let early = c.startDataTransferReport(); c.start(queue: q); ready.wait()
    c.requestEstablishmentReport(queue: q) { r in
        guard let r else { print("nothing"); gate.signal(); return }
        print(r.duration > 0, r.duration < 1, r.attemptStartedAfterInterval == 0, r.previousAttemptCount, r.usedProxy, r.proxyConfigured, r.proxyEndpoint as Any, r.handshakes.map { "\($0.definition) \($0.handshakeDuration > 0) \($0.handshakeRTT > 0)" }, r.resolutions.count)
        print("\(r)".count > 20); gate.signal() }
    gate.wait()
    let pending = c.startDataTransferReport()
    c.send(content: Data(repeating: 1, count: 1000), completion: .contentProcessed { _ in }); var got = 0
    while got < 1000 { got += await withCheckedContinuation { k in c.receive(minimumIncompleteLength: 1, maximumLength: 5000) { d, _, _, _ in k.resume(returning: d?.count ?? 1000) } } }
    func tell(_ r: NWConnection.DataTransferReport) { let p = r.aggregatePathReport; print(r.duration > 0, r.pathReports.count, p.interface.name, p.receivedApplicationByteCount, p.sentApplicationByteCount, p.receivedTransportByteCount, p.sentTransportByteCount, p.receivedIPPacketCount > 0, p.sentIPPacketCount > 0, p.retransmittedTransportByteCount, p.receivedTransportDuplicateByteCount, p.receivedTransportOutOfOrderByteCount, p.transportSmoothedRTT > 0, p.transportMinimumRTT > 0, p.transportRTTVariance > 0, r.pathReports.first?.interface.name ?? "none") }
    await withCheckedContinuation { k in pending.collect(queue: q) { tell($0); k.resume() } }; await withCheckedContinuation { k in early.collect(queue: q) { tell($0); k.resume() } }
    c.cancel(); usleep(100_000); await withCheckedContinuation { k in c.requestEstablishmentReport(queue: q) { print("after the end", $0 == nil); k.resume() } }
    let named = NWConnection(host: "localhost", port: l.port!, using: .tcp); let up = DispatchSemaphore(value: 0); named.stateUpdateHandler = { if $0 == .ready { up.signal() } }; named.start(queue: q); up.wait()
    await withCheckedContinuation { k in named.requestEstablishmentReport(queue: q) { r in print(r!.previousAttemptCount, r!.resolutions.map { "\($0.source) \($0.duration >= 0) \($0.endpointCount) \($0.successfulEndpoint == $0.preferredEndpoint)" }); k.resume() } }; named.cancel(); l.cancel()
}
try await asks()
