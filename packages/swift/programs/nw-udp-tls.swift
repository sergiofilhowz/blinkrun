// with Server Secure
import Foundation
import Network
// What each side says is shown side by side, as the two don't wait for each other.
let lock = NSLock()
nonisolated(unsafe) var said: [(String, String)] = []
func say(_ s: String) { let w = s.split(separator: " "); lock.withLock { said.append((w.count > 1 && ["udp", "ws", "tls"].contains(w[0]) ? "\(w[0]) \(w[1])" : String(w.first ?? ""), s)) } }
func print(_ s: String) { Thread.sleep(forTimeInterval: 0.03); let all = lock.withLock { let a = said; said = []; return a }; for k in Set(all.map { $0.0 }).sorted() { for (_, l) in all.filter({ $0.0 == k }) { Swift.print(l) } }; Swift.print(s) }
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
show("-- UDP")
let ub = Box(), ul = listener(.udp, ub, "udp server"), u = NWConnection(host: "127.0.0.1", port: ul.port!, using: .udp)
client(u, "udp client"); put(u, "one", "udp client"); rest(); put(u, "two", "udp client"); get(ub.c!, "udp server"); get(ub.c!, "udp server"); put(ub.c!, "back", "udp server")
hold { done in u.receive(minimumIncompleteLength: 1, maximumLength: 2) { d, x, w, e in say("udp part \(text(d)) \(ctx(x)) \(w) \(text(e))"); done() } }
put(u, String(repeating: "x", count: 9000), "udp client"); get(ub.c!, "udp server"); put(u, String(repeating: "x", count: 70000), "udp client"); show("largest", u.maximumDatagramSize > 9000)
u.batch { u.send(content: Data("b1".utf8), completion: .idempotent); u.send(content: Data("b2".utf8), completion: .idempotent) }; get(ub.c!, "udp server"); get(ub.c!, "udp server")
u.cancel(); rest(); show(ub.c!.state); ub.c!.cancel(); rest(); ul.cancel()
let none = NWConnection(host: "127.0.0.1", port: 9, using: .udp); client(none, "udp nobody"); put(none, "x", "udp nobody"); rest(); put(none, "y", "udp nobody"); get(none, "udp nobody"); rest(); none.cancel(); rest()
show("-- WebSocket")
func ws(_ auto: Bool = false) -> NWParameters { let p = NWParameters.tcp, o = NWProtocolWebSocket.Options(); o.autoReplyPing = auto; p.defaultProtocolStack.applicationProtocols.insert(o, at: 0); return p }
func meta(_ o: NWProtocolWebSocket.Opcode, _ c: NWProtocolWebSocket.CloseCode? = nil, _ id: String = "x") -> NWConnection.ContentContext { let m = NWProtocolWebSocket.Metadata(opcode: o); if let c { m.closeCode = c }; return .init(identifier: id, metadata: [m]) }
let wb = Box(), wl = listener(ws(true), wb, "ws server")
for (n, e) in [("url", NWEndpoint.url(URL(string: "ws://127.0.0.1:\(wl.port!)/path?q=1")!)), ("host", .hostPort(host: "127.0.0.1", port: wl.port!))] {
    show(n)
    let w = NWConnection(to: e, using: ws()); client(w, "ws client")
    let s = wb.c!
    put(w, "text", "ws client", meta(.text)); get(s, "ws server"); put(w, "raw", "ws client"); get(s, "ws server"); put(s, "answer", "ws server", meta(.binary)); get(w, "ws client")
    put(w, String(repeating: "y", count: 70000), "ws client", meta(.text)); get(s, "ws server")
    let p = meta(.ping); if let m = p.protocolMetadata.first as? NWProtocolWebSocket.Metadata { m.setPongHandler(q) { say("pong \(text($0))") } }; put(w, "", "ws client", p); rest()
    put(s, "hi", "ws server", meta(.ping)); get(w, "ws client"); put(w, "hi", "ws client", meta(.pong)); rest()
    put(w, nil, "ws client", meta(.close, .protocolCode(.goingAway))); get(s, "ws server"); get(w, "ws client"); get(s, "ws server"); get(w, "ws client"); show(w.state, s.state); w.cancel(); rest(); s.cancel(); rest()
}
let plain = Server { peer, k in while let r = peer.request() { show(" head", r.head.split(separator: "\r\n").map { $0.hasPrefix("Sec-WebSocket-Key") ? "key" : $0.hasPrefix("Host") || $0.hasPrefix("User-Agent") ? "\($0.split(separator: ":")[0])" : "\($0)" }); peer.answer("200 OK", "", "x") } }
let bad = NWConnection(to: .url(URL(string: "ws://127.0.0.1:\(plain.port)/path?q=1")!), using: ws()); client(bad, "ws to http"); rest(); show(bad.state); bad.cancel(); rest()
show("-- TLS")
let echo = Server { peer, k in while peer.more() { let t = peer.had; peer.had = []; peer.send(t.reversed()) } }, safe = Secured(echo.port), old = Secured(echo.port, .old), refuses = Secured(echo.port, .refuses)
for (n, port) in [("new", safe.port), ("old", old.port), ("refuses", refuses.port)] {
    for good in [true, false] {
        show(n, good)
        let o = NWProtocolTLS.Options()
        sec_protocol_options_set_verify_block(o.securityProtocolOptions, { m, t, done in
            let trust = sec_trust_copy_ref(t).takeRetainedValue()
            say("verify \(SecTrustGetCertificateCount(trust)) \(sec_protocol_metadata_get_server_name(m).map { String(cString: $0) } ?? "nil")"); done(good) }, q)
        sec_protocol_options_add_tls_application_protocol(o.securityProtocolOptions, "echo")
        sec_protocol_options_set_tls_server_name(o.securityProtocolOptions, "localhost")
        let c = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: NWParameters(tls: o)); client(c, "tls client")
        if c.state == .ready {
            put(c, "abc", "tls client"); hold { done in c.receive(minimumIncompleteLength: 1, maximumLength: 100) { d, x, w, e in say("tls got \(text(d)) \(ctx(x)) \(w) \(text(e))"); done() } }
            if let m = c.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata { show("metadata", sec_protocol_metadata_get_negotiated_tls_protocol_version(m.securityProtocolMetadata).rawValue, sec_protocol_metadata_get_negotiated_tls_ciphersuite(m.securityProtocolMetadata).rawValue, sec_protocol_metadata_get_negotiated_protocol(m.securityProtocolMetadata).map { String(cString: $0) } ?? "nil") }
        }
        rest(); show(c.state); c.cancel(); rest()
    }
}
let d = NWConnection(host: "localhost", port: NWEndpoint.Port(rawValue: safe.port)!, using: .tls); client(d, "tls unknown root"); d.cancel(); rest()
show(Array(Set(safe.seen)).sorted())
let w = NWParameters.tls; w.defaultProtocolStack.applicationProtocols.insert(NWProtocolWebSocket.Options(), at: 0); show(w.debugDescription.isEmpty, NWParameters.udp.defaultProtocolStack.transportProtocol is NWProtocolUDP.Options, NWParameters.tls.defaultProtocolStack.applicationProtocols.count, NWParameters.tcp.defaultProtocolStack.internetProtocol as Any is NWProtocolIP.Options)
show((-65573 ... -65536).map { "\(NWError.dns(Int32($0)))" }.joined(separator: "; "))
show([-9800, -9810, -9824, -9858, -1, -67843].map { "\(NWError.tls(OSStatus($0)))" }.joined(separator: "; "))
exit(0)
