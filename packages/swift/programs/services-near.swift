import Foundation
import Network
// In one program: a listener with a service, a browser that finds it, a connection by its name; then the old names of it
nonisolated(unsafe) var said: [String] = []; let lock = NSLock()
func line(_ s: String) { lock.withLock { said.append(s) } }
/// Does something and shows what was said by it, in the order of the alphabet, once `count` lines have come (who says what first is up to the queues).
func step(_ count: Int, _ act: () throws -> Void) rethrows {
    try act()
    for _ in 0..<2000 where lock.withLock({ said.count < count }) { RunLoop.current.run(mode: .default, before: Date() + 0.005) }
    let all = lock.withLock { let all = said; said = []; return all }
    print("--"); for l in all.sorted() { print(l) }
}
let q = DispatchQueue(label: "net")
let l = try NWListener(service: .init(name: "Table", type: "_game._tcp", txtRecord: NWTXTRecord(["level": "3"])), using: .tcp)
l.stateUpdateHandler = { line("listener \($0)") }
l.serviceRegistrationUpdateHandler = { line("registered \($0)") }
l.newConnectionHandler = { c in c.start(queue: q); c.receive(minimumIncompleteLength: 1, maximumLength: 100) { d, _, _, _ in line("got \(String(decoding: d ?? Data(), as: UTF8.self))"); c.send(content: Data("hello".utf8), completion: .contentProcessed { _ in }) } }
let b = NWBrowser(for: .bonjourWithTXTRecord(type: "_game._tcp", domain: nil), using: .tcp)
b.stateUpdateHandler = { line("browser \($0)") }
b.browseResultsChangedHandler = { all, changes in
    line("\(all.count) results"); for c in changes { switch c { case .added(let r): line("added \(r.endpoint) \(r.metadata)"); case .removed(let r): line("removed \(r.endpoint)"); case .changed(_, let n, let f): line("changed \(n.metadata) \(f == .metadataChanged)"); case .identical: break } }
}
step(1) { b.start(queue: q) }; step(4) { l.start(queue: q) }
let c = NWConnection(to: b.browseResults.first!.endpoint, using: .tcp)
c.stateUpdateHandler = { line("connection \($0)") }
step(4) { c.start(queue: q); c.send(content: Data("who".utf8), completion: .contentProcessed { _ in }); c.receive(minimumIncompleteLength: 1, maximumLength: 100) { d, _, _, _ in line("back \(String(decoding: d ?? Data(), as: UTF8.self))") } }; step(1) { c.cancel() }
step(2) { l.service = .init(name: "Table", type: "_game._tcp", txtRecord: NWTXTRecord(["level": "4"])) }
let twin = try NWListener(service: .init(name: "Table", type: "_game._tcp"), using: .tcp); twin.newConnectionHandler = { _ in }; twin.serviceRegistrationUpdateHandler = { line("twin \($0)") }; step(3) { twin.start(queue: q) }; step(2) { twin.cancel() }; step(1) { b.cancel() }
final class Ear: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    var found: [NetService] = []
    func netServiceBrowserWillSearch(_ b: NetServiceBrowser) { line("will search") }
    func netServiceBrowser(_ b: NetServiceBrowser, didFind s: NetService, moreComing: Bool) { line("found \(s.name) \(s.type) \(s.domain) \(s.port) \(moreComing)"); found.append(s); s.delegate = self; if s.name == "Table" { s.resolve(withTimeout: 2) } }
    func netServiceBrowser(_ b: NetServiceBrowser, didRemove s: NetService, moreComing: Bool) { line("lost \(s.name) \(found.contains(s))") }
    func netServiceBrowser(_ b: NetServiceBrowser, didNotSearch e: [String: NSNumber]) { line("not \(e.values.map(\.intValue).sorted())") }
    func netServiceBrowserDidStopSearch(_ b: NetServiceBrowser) { line("stopped") }
    func netServiceWillResolve(_ s: NetService) { line("will resolve") }
    func netServiceDidResolveAddress(_ s: NetService) { line("resolved \(s.port == Int(l.port!.rawValue)) \(s.hostName!) \(s.addresses!.count) \(NetService.dictionary(fromTXTRecord: s.txtRecordData()!).mapValues { String(decoding: $0, as: UTF8.self) })") }
    func netService(_ s: NetService, didNotResolve e: [String: NSNumber]) { line("no \(e.values.map(\.intValue).sorted())") }
    func netServiceWillPublish(_ s: NetService) { line("will publish") }
    func netServiceDidPublish(_ s: NetService) { line("published \(s.name)") }
    func netService(_ s: NetService, didNotPublish e: [String: NSNumber]) { line("no \(e.values.map(\.intValue).sorted())") }
    func netServiceDidStop(_ s: NetService) { line("service stopped") }
}
let ear = Ear()
let nb = NetServiceBrowser(); nb.delegate = ear; step(4) { nb.searchForServices(ofType: "_game._tcp.", inDomain: "") }
let own = NetService(domain: "", type: "_game._tcp.", name: "Chair", port: 9); own.delegate = ear; step(3) { own.publish() }
let same = NetService(domain: "", type: "_game._tcp.", name: "Chair", port: 9); same.delegate = ear; step(2) { same.publish(options: .noAutoRename) }
let none = NetService(domain: "local.", type: "_game._tcp.", name: "Nobody"); none.delegate = ear; step(2) { none.resolve(withTimeout: 0.2) }
step(2) { own.stop() }; step(1) { nb.stop() }; step(1) { l.cancel() }
