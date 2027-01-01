import Foundation
import Network
// What each side says is shown side by side, as the two don't wait for each other.
let lock = NSLock()
nonisolated(unsafe) var said: [(String, String)] = []
func say(_ s: String) { let w = s.split(separator: " "); lock.withLock { said.append((w.count > 1 && ["udp", "ws", "tls"].contains(w[0]) ? "\(w[0]) \(w[1])" : String(w.first ?? ""), s)) } }
func print(_ s: String) { Thread.sleep(forTimeInterval: 0.03); let all = lock.withLock { let a = said; said = []; return a }; for k in Set(all.map { $0.0 }).sorted() { for (_, l) in all.filter({ $0.0 == k }) { Swift.print(l) } }; Swift.print(s) }
func show(_ all: Any...) { print(all.map { String(describing: $0) }.joined(separator: " ")) }
let q = DispatchQueue(label: "q")
nonisolated(unsafe) var bag: [Any] = []
func hold(_ body: (@escaping @Sendable () -> Void) -> Void) { let s = DispatchSemaphore(value: 0); body { s.signal() }; if s.wait(timeout: .now() + 0.4) != .success { show("   nothing came") } }
func ctx(_ c: NWConnection.ContentContext?) -> String { c.map { "\($0.identifier)/\($0.isFinal)/\($0.expirationMilliseconds)/\($0.relativePriority)/\($0.protocolMetadata.count)" } ?? "nil" }
show("-- a listener and who calls it")
let l = try! NWListener(using: .tcp, on: .any)
show(l.state, l.port as Any, l.debugDescription.prefix(10), l.newConnectionLimit)
final class Box: @unchecked Sendable { var c: NWConnection? }
let server = Box()
l.stateUpdateHandler = { say("listener \($0) \(l.port != nil && l.port != .any)") }
l.newConnectionHandler = { c in
    say("new \(c.state) \(String(describing: c.endpoint).hasPrefix("127.0.0.1:") || String(describing: c.endpoint).hasPrefix("::1."))")
    server.c = c
    c.stateUpdateHandler = { say("server \($0)") }
    c.start(queue: q)
}
hold { done in let was = l.stateUpdateHandler; l.stateUpdateHandler = { was!($0); if $0 == .ready { done() } }; l.start(queue: q) }
let c = NWConnection(host: "127.0.0.1", port: l.port!, using: .tcp)
show(c.state, c.queue as Any, c.currentPath as Any, c.endpoint == .hostPort(host: "127.0.0.1", port: l.port!))
hold { done in
    c.stateUpdateHandler = { say("client \($0)"); if $0 == .ready { done() } }
    c.pathUpdateHandler = { say("path \($0.status) \($0.localEndpoint != nil) \($0.remoteEndpoint.map { "\($0)" == "127.0.0.1:\(l.port!)" } as Any) \($0.usesInterfaceType(.loopback)) \($0.availableInterfaces.map { "\($0) \($0.type)" }) \($0.isExpensive) \($0.supportsIPv4) \($0.supportsIPv6) \($0.supportsDNS) \($0.unsatisfiedReason)") }
    c.viabilityUpdateHandler = { say("viable \($0)") }
    c.betterPathUpdateHandler = { say("better \($0)") }
    c.start(queue: q)
}
Thread.sleep(forTimeInterval: 0.1)
func get(_ c: NWConnection, _ least: Int, _ most: Int, _ n: String) { hold { done in c.receive(minimumIncompleteLength: least, maximumLength: most) { d, x, whole, e in say("\(n) got \(d.map { String(decoding: $0, as: UTF8.self) } ?? "nil") \(ctx(x)) whole \(whole) \(e.map { "\($0)" } ?? "nil")"); done() } } }
func put(_ c: NWConnection, _ s: String?, _ n: String, _ x: NWConnection.ContentContext = .defaultMessage, _ whole: Bool = true) { hold { done in c.send(content: s.map { Data($0.utf8) }, contentContext: x, isComplete: whole, completion: .contentProcessed { e in say("\(n) put \(s ?? "nil") \(e.map { "\($0)" } ?? "nil")"); done() }) } }
let s = server.c!
put(c, "hello", "client"); get(s, 1, 100, "server"); put(c, "hello", "client"); get(s, 2, 3, "server"); get(s, 1, 100, "server")
put(s, "one", "server", .defaultMessage, false); put(s, "two", "stream", .defaultStream, false); get(c, 6, 100, "client")
put(s, nil, "server"); put(s, "", "server")
show(ctx(.defaultMessage), ctx(.finalMessage), ctx(.defaultStream), ctx(.init(identifier: "x", expiration: 5, priority: 0.7, isFinal: true)))
put(c, "last", "client", .finalMessage); get(s, 1, 100, "server"); get(s, 1, 100, "server"); get(s, 1, 100, "server")
put(c, "more", "client")
put(s, "back", "server"); hold { done in c.receiveMessage { d, x, w, e in say("message \(d?.count ?? -1) \(ctx(x)) \(w) \(e.map { "\($0)" } ?? "nil")"); done() }; q.asyncAfter(deadline: .now() + 0.1) { s.cancel() } }
get(c, 1, 100, "client")
Thread.sleep(forTimeInterval: 0.1)
show(c.state, s.state)
put(s, "x", "server"); get(s, 1, 10, "server")
c.cancel(); Thread.sleep(forTimeInterval: 0.1); show(c.state); put(c, "x", "client"); get(c, 1, 10, "client")
show("-- one that waits when it is cancelled")
let c2 = NWConnection(host: "127.0.0.1", port: l.port!, using: .tcp)
c2.stateUpdateHandler = { say("second \($0)") }
c2.receive(minimumIncompleteLength: 1, maximumLength: 5) { d, x, w, e in say("early receive \(d as Any) \(ctx(x)) \(w) \(e.map { "\($0)" } ?? "nil")") }
c2.send(content: Data("early".utf8), completion: .contentProcessed { say("early send \($0.map { "\($0)" } ?? "nil")") })
c2.start(queue: q)
Thread.sleep(forTimeInterval: 0.2)
get(server.c!, 1, 100, "server")
c2.cancel(); c2.cancel(); Thread.sleep(forTimeInterval: 0.1); get(server.c!, 1, 100, "server"); server.c!.forceCancel(); Thread.sleep(forTimeInterval: 0.1)
l.cancel(); Thread.sleep(forTimeInterval: 0.1); show(l.state, l.port != nil)
show("-- nobody there")
func nobody(_ n: String, _ h: NWEndpoint.Host, _ p: NWEndpoint.Port) { let c = NWConnection(host: h, port: p, using: .tcp); c.stateUpdateHandler = { say("\(n) \($0)") }; c.viabilityUpdateHandler = { say("\(n) viable \($0)") }; c.pathUpdateHandler = { say("\(n) path \($0.status)") }; c.start(queue: q); Thread.sleep(forTimeInterval: 0.6); show(c.state); c.restart(); Thread.sleep(forTimeInterval: 0.3); c.cancel(); Thread.sleep(forTimeInterval: 0.1) }
nobody("refused", "127.0.0.1", 9); 
let a = try! NWListener(using: .tcp, on: .any); hold { done in a.stateUpdateHandler = { if $0 == .ready { done() } }; a.newConnectionHandler = { $0.cancel() }; a.start(queue: q) }
do { let b = try NWListener(using: .tcp, on: a.port!); b.stateUpdateHandler = { say("taken \($0)") }; b.newConnectionHandler = { $0.cancel() }; b.start(queue: q); Thread.sleep(forTimeInterval: 0.3); b.cancel() } catch { show("taken", error) }
let early = NWConnection(host: "127.0.0.1", port: 9, using: .tcp); early.stateUpdateHandler = { say("never started \($0)") }; early.cancel(); Thread.sleep(forTimeInterval: 0.1); show(early.state)
exit(0)
