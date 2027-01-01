import Foundation
import Network
setvbuf(stdout, nil, _IOLBF, 0)
let q = DispatchQueue(label: "q")
func rest(_ t: Double = 0.1) { Thread.sleep(forTimeInterval: t) }
nonisolated(unsafe) var held: [NWConnection] = []
let l = try! NWListener(using: .tcp, on: .any)
l.newConnectionHandler = { c in held.append(c); let n = held.count; c.start(queue: q)
    func more() { c.receive(minimumIncompleteLength: 1, maximumLength: 100) { [weak c] d, x, w, e in print("server", n, d.map { String(decoding: $0, as: UTF8.self) } ?? "nil", w, e as Any); if !w, e == nil, c != nil { more() } } }; more() }
l.start(queue: q); rest()
final class Seen: Sendable { let n: String; init(_ n: String) { self.n = n }; deinit { print("gone", n) } }
func drop(_ n: String, _ cancel: Bool, _ body: (NWConnection) -> Void) {
    print("--", n); let c = NWConnection(host: "127.0.0.1", port: l.port!, using: .tcp), s = Seen(n)
    c.stateUpdateHandler = { [s] in print(s.n, $0) }; c.start(queue: q); body(c); rest(); if cancel { c.cancel() }
}
drop("sends", false) { $0.send(content: Data("a".utf8), completion: .idempotent) }; rest(0.3)
drop("receives", false) { $0.receive(minimumIncompleteLength: 1, maximumLength: 5) { print("got", $0 as Any, $2, $3 as Any) } }; rest(0.3)
drop("cancelled", true) { $0.send(content: Data("b".utf8), completion: .idempotent) }; rest(0.3)
do { let s = Seen("never started"); let c = NWConnection(host: "127.0.0.1", port: l.port!, using: .tcp); c.stateUpdateHandler = { [s] in print(s.n, $0) } }; rest()
do { let s = Seen("waiting"); let c = NWConnection(host: "127.0.0.1", port: 9, using: .tcp); c.stateUpdateHandler = { [s] in print(s.n, $0) }; c.start(queue: q); rest() }; rest()
do { let s = Seen("listener"); let m = try! NWListener(using: .tcp, on: .any); m.newConnectionHandler = { _ in }; m.stateUpdateHandler = { [s] in print(s.n, $0) }; m.start(queue: q); rest() }; rest()
do { let s = Seen("monitor"); let m = NWPathMonitor(); m.pathUpdateHandler = { [s] in print(s.n, $0.status) }; m.start(queue: q); rest() }; rest()
do { let s = Seen("monitor cancelled"); let m = NWPathMonitor(); m.pathUpdateHandler = { [s] in print(s.n, $0.status) }; m.start(queue: q); rest(); m.cancel() }; rest()
print("-- failed and dropped")
held = []; rest(0.2); print("end")
exit(0)
