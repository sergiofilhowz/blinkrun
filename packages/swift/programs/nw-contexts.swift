// NWConnection: a message in parts holds up those of other contexts, a batch sends the most important first, what a context comes after, the end with nothing before it, parts over WebSocket and datagrams. As Apple's.
import Foundation
import Network
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
func tell(_ s: String) { lock.withLock { Swift.print(s) } }
func part(_ n: String, _ f: () async throws -> Void) async { if only == "" || only == n { tell("== \(n)"); do { try await f() } catch { tell("threw \(error)") } } }
func breathe(_ ms: Int) async { try? await Task.sleep(nanoseconds: UInt64(ms) * 1_000_000) }
func err(_ e: NWError?) -> String { e.map { "\($0)" } ?? "nil" }
final class Two: @unchecked Sendable {
    let l: NWListener, c: NWConnection, server = DispatchQueue(label: "server"), client = DispatchQueue(label: "client")
    var other: NWConnection?, heard: [String] = [], sent: [String] = []
    init(_ p: NWParameters, messages: Bool = false) async throws {
        p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        l = try NWListener(using: p)
        let l = l, server = server; await withCheckedContinuation { k in l.newConnectionHandler = { _ in }; l.stateUpdateHandler = { if $0 == .ready { l.stateUpdateHandler = nil; k.resume() } }; l.start(queue: server) }
        let q = p.copy(); q.requiredLocalEndpoint = nil
        c = NWConnection(to: q.defaultProtocolStack.applicationProtocols.isEmpty ? .hostPort(host: "127.0.0.1", port: l.port!) : .url(URL(string: "ws://127.0.0.1:\(l.port!)")!), using: q)
        l.newConnectionHandler = { [self] o in other = o; o.start(queue: server); if messages { whole(o) } else { some(o) } }
        let c = c; await withCheckedContinuation { k in c.stateUpdateHandler = { if $0 == .ready { c.stateUpdateHandler = nil; k.resume() } }; c.start(queue: client) }
    }
    func some(_ o: NWConnection) { o.receive(minimumIncompleteLength: 1, maximumLength: 999) { [self] d, c, end, e in
        heard.append("\(d.map { String(decoding: $0, as: UTF8.self) } ?? "nil")\(end ? " whole" : "")\(c?.isFinal == true ? " final" : "")\(e.map { " \($0)" } ?? "")"); if !end, e == nil { some(o) } } }
    func whole(_ o: NWConnection) { o.receiveMessage { [self] d, c, end, e in
        let m = c?.protocolMetadata.first as? NWProtocolWebSocket.Metadata
        heard.append("\(d.map { String(decoding: $0, as: UTF8.self) } ?? "nil") \(c?.identifier ?? "no context") \(m.map { "\($0.opcode)" } ?? "") \(end)\(c?.isFinal == true ? " final" : "")\(e.map { " \($0)" } ?? "")"); if d != nil, e == nil { whole(o) } } }
    func send(_ s: String?, _ x: NWConnection.ContentContext, _ whole: Bool, _ name: String? = nil) { let n = name ?? "\(s ?? "nil") \(x.identifier)"; c.send(content: s.map { Data($0.utf8) }, contentContext: x, isComplete: whole, completion: .contentProcessed { [self] e in lock.withLock { sent.append("\(n)\(e.map { " \($0)" } ?? "")") } }) }
    func look(_ s: String) async { await breathe(60); server.sync { tell("\(s): heard [\(heard.joined(separator: " | "))]"); heard = [] }; lock.withLock { tell("  sent [\(sent.joined(separator: ", "))]"); sent = [] } }
    func stop() { c.cancel(); other?.cancel(); l.cancel() }
}
func context(_ n: String, _ p: Double = 0.5, final: Bool = false, _ m: [NWProtocolMetadata]? = nil) -> NWConnection.ContentContext { .init(identifier: n, priority: p, isFinal: final, metadata: m) }
func asks() async throws {
    await part("final") {
        let t = try await Two(.tcp); t.send("a", .defaultMessage, false); await t.look("a part"); t.send(nil, .finalMessage, true); await t.look("nothing, the last"); t.send("b", .defaultMessage, true); await t.look("after the last"); t.stop()
        let u = try await Two(.tcp); u.send("a", .defaultMessage, false); u.send("b", .finalMessage, true); await u.look("at once"); u.stop()
        let v = try await Two(.tcp); v.send("a", .defaultMessage, false); v.send("b", .finalMessage, false); await v.look("the last in part"); v.send("c", .finalMessage, true); await v.look("the rest of it"); v.stop()
        let w = try await Two(.tcp); w.send("a", .defaultMessage, false); w.send("b", context("own", final: true), true); await w.look("one's own last"); w.stop()
    }
    await part("other") {
        let t = try await Two(.tcp); let x = context("x"), y = context("y")
        t.send("a", .defaultMessage, false); await t.look("a part of the default"); t.send("b", x, true); await t.look("another whole"); t.send("c", .defaultMessage, true); await t.look("the rest")
        t.send("d", x, false); t.send("e", y, false); t.send("f", x, true); t.send("g", y, true); await t.look("two in turns")
        t.send("h", x, false); await t.look("a part of x"); t.send("i", .defaultMessage, true); await t.look("the default then"); t.send("j", y, true); await t.look("y then")
        t.stop()
    }
    await part("priorities") {
        let t = try await Two(.tcp); let low = context("low", 0), high = context("high", 1)
        t.c.batch { t.send("a", low, true); t.send("b", high, true); t.send("c", .defaultMessage, true); t.send("d", low, true); t.send("e", high, true) }; await t.look("whole ones"); t.stop()
        let u = try await Two(.tcp); u.c.batch { u.send("a", low, false); u.send("b", high, true); u.send("c", low, true) }; await u.look("a part first"); u.stop()
    }
    await part("batch") {
        let t = try await Two(.tcp); t.c.batch { t.send("a", .defaultMessage, false); t.send("b", .defaultMessage, false); t.send("c", .finalMessage, true) }; await t.look("with the last"); t.stop()
        let u = try await Two(.tcp); u.c.batch { u.send("a", .finalMessage, true); u.send("b", .defaultMessage, true) }; await u.look("the last first"); u.stop()
    }
    await part("order") {
        let first = context("first"), second = NWConnection.ContentContext(identifier: "second", antecedent: first)
        let t = try await Two(.tcp); t.send("b", second, true); await t.look("the second"); t.send("a", first, true); await t.look("the first"); t.stop()
        let u = try await Two(.tcp); u.send("a", first, false); u.send("b", second, true); await u.look("a part of the first"); u.send("c", first, true); await u.look("the rest"); u.stop()
    }
    await part("after") {
        let t = try await Two(.tcp); t.send("a", .defaultStream, true); await t.look("a stream"); t.send("b", .defaultStream, false); await t.look("more of it"); t.send("c", .defaultMessage, true); await t.look("a message"); t.send("d", .finalMessage, true); await t.look("the last"); t.stop()
        let u = try await Two(.tcp); u.send("a", .defaultMessage, false); u.c.cancel(); await u.look("cancelled after a part"); u.stop()
    }
    func web() -> NWParameters { let p = NWParameters.tcp; p.defaultProtocolStack.applicationProtocols.insert(NWProtocolWebSocket.Options(), at: 0); return p }
    func text(_ n: String, final: Bool = false) -> NWConnection.ContentContext { context(n, final: final, [NWProtocolWebSocket.Metadata(opcode: .text)]) }
    await part("websocket") {
        let t = try await Two(web(), messages: true); let x = text("x"), y = text("y")
        t.send("a", x, false); await t.look("a part of x"); t.send("b", y, true); await t.look("y"); t.send("c", x, true); await t.look("the rest of x"); t.stop()
    }
    await part("websocketfinal") {
        let t = try await Two(web(), messages: true); t.send("a", text("x"), false); await t.look("a part"); t.send(nil, .finalMessage, true); await t.look("the last"); t.stop()
        let u = try await Two(web(), messages: true); u.send("a", text("x"), true); u.send(nil, .finalMessage, true); await u.look("one and the last"); u.stop()
    }
    await part("udp") {
        let t = try await Two(.udp, messages: true); let x = context("x")
        t.send("a", x, false); await t.look("a part"); t.send("b", .defaultMessage, true); await t.look("another"); t.send("c", x, true); await t.look("the rest"); t.send("d", .finalMessage, true); await t.look("the last"); t.send("e", x, true); await t.look("after it"); t.stop()
    }
}
func question() async throws { try await asks() }
try await question()
