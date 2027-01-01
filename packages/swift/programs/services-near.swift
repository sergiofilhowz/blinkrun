import Foundation
import Network
// In one program: a listener with a service, a browser that finds it, a connection by its name; then the old names of it
func line(_ s: String) { print(s) }
let q = DispatchQueue(label: "net")
let l = try NWListener(service: .init(name: "Table", type: "_game._tcp", txtRecord: NWTXTRecord(["level": "3"])), using: .tcp)
l.stateUpdateHandler = { line("listener \($0)") }
l.serviceRegistrationUpdateHandler = { line("registered \($0)") }
l.newConnectionHandler = { c in c.start(queue: q); c.receive(minimumIncompleteLength: 1, maximumLength: 100) { d, _, _, _ in line("got \(String(decoding: d ?? Data(), as: UTF8.self))"); c.send(content: Data("hello".utf8), completion: .contentProcessed { _ in }) } }
let b = NWBrowser(for: .bonjourWithTXTRecord(type: "_game._tcp", domain: nil), using: .tcp)
b.stateUpdateHandler = { line("browser \($0)") }
let met = DispatchSemaphore(value: 0)
b.browseResultsChangedHandler = { all, changes in
    line("\(all.count) results"); for c in changes { switch c { case .added(let r): line("added \(r.endpoint) \(r.metadata)"); case .removed(let r): line("removed \(r.endpoint)"); case .changed(_, let n, let f): line("changed \(n.metadata) \(f == .metadataChanged)"); case .identical: break } }
    met.signal()
}
b.start(queue: q); usleep(100_000); l.start(queue: q); met.wait()
let c = NWConnection(to: b.browseResults.first!.endpoint, using: .tcp), back = DispatchSemaphore(value: 0)
c.stateUpdateHandler = { line("connection \($0)") }
c.start(queue: q); c.send(content: Data("who".utf8), completion: .contentProcessed { _ in }); c.receive(minimumIncompleteLength: 1, maximumLength: 100) { d, _, _, _ in line("back \(String(decoding: d ?? Data(), as: UTF8.self))"); back.signal() }; back.wait(); c.cancel()
l.service = .init(name: "Table", type: "_game._tcp", txtRecord: NWTXTRecord(["level": "4"])); met.wait()
let twin = try NWListener(service: .init(name: "Table", type: "_game._tcp"), using: .tcp); twin.newConnectionHandler = { _ in }; twin.serviceRegistrationUpdateHandler = { line("twin \($0)") }; twin.start(queue: q); met.wait(); twin.cancel(); met.wait()
final class Ear: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    var found: [NetService] = [], done = false
    func netServiceBrowserWillSearch(_ b: NetServiceBrowser) { line("will search") }
    func netServiceBrowser(_ b: NetServiceBrowser, didFind s: NetService, moreComing: Bool) { line("found \(s.name) \(s.type) \(s.domain) \(s.port) \(moreComing)"); found.append(s); s.delegate = self; if s.name == "Table" { s.resolve(withTimeout: 2) } }
    func netServiceBrowser(_ b: NetServiceBrowser, didRemove s: NetService, moreComing: Bool) { line("lost \(s.name) \(found.contains(s))"); done = true }
    func netServiceBrowser(_ b: NetServiceBrowser, didNotSearch e: [String: NSNumber]) { line("not \(e.values.map(\.intValue).sorted())") }
    func netServiceBrowserDidStopSearch(_ b: NetServiceBrowser) { line("stopped") }
    func netServiceWillResolve(_ s: NetService) { line("will resolve") }
    func netServiceDidResolveAddress(_ s: NetService) { line("resolved \(s.port == Int(l.port!.rawValue)) \(s.hostName!) \(s.addresses!.count) \(NetService.dictionary(fromTXTRecord: s.txtRecordData()!).mapValues { String(decoding: $0, as: UTF8.self) })"); done = true }
    func netService(_ s: NetService, didNotResolve e: [String: NSNumber]) { line("no \(e.values.map(\.intValue).sorted())"); done = true }
    func netServiceWillPublish(_ s: NetService) { line("will publish") }
    func netServiceDidPublish(_ s: NetService) { line("published \(s.name)"); done = true }
    func netService(_ s: NetService, didNotPublish e: [String: NSNumber]) { line("no \(e.values.map(\.intValue).sorted())"); done = true }
    func netServiceDidStop(_ s: NetService) { line("service stopped") }
}
let ear = Ear(); func loop() { while !ear.done { RunLoop.current.run(mode: .default, before: Date() + 0.05) }; ear.done = false }
let nb = NetServiceBrowser(); nb.delegate = ear; nb.searchForServices(ofType: "_game._tcp.", inDomain: ""); loop()
let own = NetService(domain: "", type: "_game._tcp.", name: "Chair", port: 9); own.delegate = ear; own.publish(); loop()
let same = NetService(domain: "", type: "_game._tcp.", name: "Chair", port: 9); same.delegate = ear; same.publish(options: .noAutoRename); loop()
let none = NetService(domain: "local.", type: "_game._tcp.", name: "Nobody"); none.delegate = ear; none.resolve(withTimeout: 0.2); loop()
own.stop(); loop(); nb.stop(); RunLoop.current.run(until: Date() + 0.05)
b.cancel(); l.cancel(); usleep(50_000)
