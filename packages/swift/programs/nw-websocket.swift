// with Server Secure
import Foundation
import Network
// What each side says is shown side by side, as the two don't wait for each other; nor does the end of one for what is asked of it.
let lock = NSLock()
nonisolated(unsafe) var said: [(String, String)] = []
func say(_ s: String) { let w = s.split(separator: " "); lock.withLock { said.append((w.count > 1 && ["udp", "ws", "tls"].contains(w[0]) ? "\(w[0]) \(w[1])" : w.count > 1 && ["failed", "cancelled"].contains(w[1].prefix { $0 != "(" }) ? "\(w[0]) ends" : String(w.first ?? ""), s)) } }
func print(_ s: String) { var n = -1; while n != lock.withLock({ said.count }) { n = lock.withLock { said.count }; Thread.sleep(forTimeInterval: 0.04) }; let all = lock.withLock { let a = said; said = []; return a }; for k in Set(all.map { $0.0 }).sorted() { for (_, l) in all.filter({ $0.0 == k }) { Swift.print(l) } }; Swift.print(s) }
func show(_ all: Any...) { print(all.map { String(describing: $0) }.joined(separator: " ")) }
let q = DispatchQueue(label: "q")
func hold(_ body: (@escaping @Sendable () -> Void) -> Void) { let s = DispatchSemaphore(value: 0); body { s.signal() }; if s.wait(timeout: .now() + 0.4) != .success { show("   nothing came") } }
func text(_ e: NWError?) -> String { e.map { "\($0)" } ?? "nil" }
func ctx(_ c: NWConnection.ContentContext?) -> String { c.map { "\($0.identifier)/\($0.isFinal)/\($0.protocolMetadata.map { m in if let w = m as? NWProtocolWebSocket.Metadata { return "ws \(w.opcode) \(w.closeCode)" }; return "\(type(of: m))" })" } ?? "nil" }
func text(_ d: Data?) -> String { d.map { $0.count > 100 ? "\($0.count) bytes" : String(decoding: $0, as: UTF8.self) } ?? "nil" }
func get(_ c: NWConnection, _ n: String) { hold { done in c.receiveMessage { d, x, whole, e in say("\(n) got \(text(d)) \(ctx(x)) whole \(whole) \(text(e))"); done() } } }
func put(_ c: NWConnection, _ s: String?, _ n: String, _ x: NWConnection.ContentContext = .defaultMessage, _ whole: Bool = true) { hold { done in c.send(content: s.map { Data($0.utf8) }, contentContext: x, isComplete: whole, completion: .contentProcessed { e in say("\(n) put \(s?.prefix(20) ?? "nil") \(text(e))"); done() }) } }
final class Box: @unchecked Sendable { var c: NWConnection? }
func rest(_ t: Double = 0.1) { Thread.sleep(forTimeInterval: t) }
func listener(_ p: NWParameters, _ box: Box, _ n: String) -> NWListener {
    let l = try! NWListener(using: p, on: .any)
    l.newConnectionHandler = { c in box.c = c; c.stateUpdateHandler = { say("\(n) \($0)") }; c.start(queue: q) }
    hold { done in l.stateUpdateHandler = { if $0 == .ready { done() } }; l.start(queue: q) }
    return l
}
func client(_ c: NWConnection, _ n: String, _ wait: Bool = true) { hold { done in c.stateUpdateHandler = { say("\(n) \($0)"); switch $0 { case .ready, .failed, .waiting: done(); default: break } }; c.start(queue: q) }; rest() }
func ws(_ auto: Bool = false) -> NWParameters { let p = NWParameters.tcp, o = NWProtocolWebSocket.Options(); o.autoReplyPing = auto; p.defaultProtocolStack.applicationProtocols.insert(o, at: 0); return p }
func meta(_ o: NWProtocolWebSocket.Opcode, _ c: NWProtocolWebSocket.CloseCode? = nil, _ id: String = "x") -> NWConnection.ContentContext { let m = NWProtocolWebSocket.Metadata(opcode: o); if let c { m.closeCode = c }; return .init(identifier: id, metadata: [m]) }
let wb = Box(), wl = listener(ws(true), wb, "ws server")

let e = NWEndpoint.url(URL(string: "ws://127.0.0.1:\(wl.port!)/path?q=1")!)
func pair(_ n: String, _ p: NWParameters = ws()) -> (NWConnection, NWConnection) { show(n); let w = NWConnection(to: e, using: p); client(w, "client"); return (w, wb.c!) }
func end(_ w: NWConnection, _ s: NWConnection) { rest(); show(w.state, s.state); w.cancel(); rest(); show(s.state); s.cancel(); rest() }
var (w, s) = pair("talk")
put(w, "text", "client", meta(.text)); get(s, "server"); put(w, "bin", "client", meta(.binary)); get(s, "server"); put(s, "answer", "server", meta(.binary)); get(w, "client")
put(w, String(repeating: "y", count: 70000), "client", meta(.text)); get(s, "server"); put(w, "", "client", meta(.text)); get(s, "server"); put(w, nil, "client", meta(.text)); get(s, "server")
hold { done in s.receive(minimumIncompleteLength: 1, maximumLength: 3) { d, x, w, e in say("server part \(text(d)) \(ctx(x)) \(w) \(text(e))"); done() }; w.send(content: Data("abcdef".utf8), contentContext: meta(.text), completion: .idempotent) }; get(s, "server")
let p = meta(.ping); (p.protocolMetadata.first as! NWProtocolWebSocket.Metadata).setPongHandler(q) { say("pong \(text($0))") }; put(w, "", "client", p); rest()
put(w, "pi", "client", meta(.ping)); put(w, "after ping", "client", meta(.text)); get(s, "server")
put(s, "hi", "server", meta(.ping)); get(w, "client"); put(w, "hi", "client", meta(.pong)); rest(); put(w, "after pong", "client", meta(.text)); get(s, "server")
end(w, s)
(w, s) = pair("client closes"); put(w, nil, "client", meta(.close, .protocolCode(.goingAway))); get(s, "server"); get(s, "server"); get(w, "client"); get(w, "client"); put(w, "x", "client", meta(.text)); end(w, s)
(w, s) = pair("with words"); put(w, "why", "client", meta(.close, .applicationCode(4001))); get(s, "server"); put(s, "why not", "server", meta(.close, .protocolCode(.normalClosure))); get(w, "client"); end(w, s)
(w, s) = pair("server closes"); put(s, nil, "server", meta(.close, .protocolCode(.normalClosure))); get(w, "client"); get(w, "client"); end(w, s)
(w, s) = pair("server goes"); s.cancel(); get(w, "client"); get(w, "client"); end(w, s)
(w, s) = pair("server is thrown out"); s.forceCancel(); get(w, "client"); end(w, s)
(w, s) = pair("no word"); put(w, "raw", "client"); get(w, "client"); get(s, "server"); end(w, s)
let small = ws(); (small.defaultProtocolStack.applicationProtocols[0] as! NWProtocolWebSocket.Options).maximumMessageSize = 10
(w, s) = pair("too much", small); put(s, String(repeating: "z", count: 11), "server", meta(.text)); get(w, "client"); get(s, "server"); end(w, s)
let more = ws(), mo = more.defaultProtocolStack.applicationProtocols[0] as! NWProtocolWebSocket.Options; mo.setSubprotocols(["a", "b"]); mo.setAdditionalHeaders([("X-One", "1")])
(w, s) = pair("with protocols", more); show((w.metadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata)?.selectedSubprotocol ?? "nil", (w.metadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata)?.additionalServerHeaders.map { "\($0)" } ?? []); end(w, s)
show("by host"); let h = NWConnection(host: "127.0.0.1", port: wl.port!, using: ws()); client(h, "client"); rest(); show(h.state, wb.c!.state); h.cancel(); rest()
let lo = ws(true); (lo.defaultProtocolStack.applicationProtocols[0] as! NWProtocolWebSocket.Options).setClientRequestHandler(q) { subs, heads in say("asked \(subs) \(heads.map { $0.name }.sorted())"); return NWProtocolWebSocket.Response(status: subs.contains("b") ? .accept : .reject, subprotocol: "b", additionalHeaders: [("X-Two", "2")]) }
let lb = Box(), ll = listener(lo, lb, "choosy"), ce = NWEndpoint.url(URL(string: "ws://127.0.0.1:\(ll.port!)/")!)
for o in [more, ws()] { let c = NWConnection(to: ce, using: o); client(c, "client"); rest(); if let m = c.metadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata { show(m.selectedSubprotocol ?? "nil", m.additionalServerHeaders ?? []) }; show(c.state, lb.c!.state); c.cancel(); rest() }
exit(0)
