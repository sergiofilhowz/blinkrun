// NetworkConnection and NetworkListener: how messages end, who hears of a connection that nobody takes, a second run, a port that is taken, the last bytes and the end; as Apple's
import Foundation
import Network
let lock = NSRecursiveLock()
nonisolated(unsafe) var over = 0
/// As long as it takes whoever listens to hear of the end
func heard(_ n: Int) async throws { for _ in 0..<250 where lock.withLock({ over < n }) { try await Task.sleep(for: .milliseconds(20)) } }
@Sendable func tell(_ all: Any..., separator: String = " ") { lock.withLock { print(all.map { "\($0)" }.joined(separator: separator)) } }
// NetworkConnection, NetworkListener and what goes over them: states, what is thrown, what the metadata are, which bytes go over the wire; all within this program over 127.0.0.1
@Sendable func shape(_ x: Any) -> String { "\(type(of: x)) {" + Mirror(reflecting: x).children.map { "\($0.label ?? "-"): \(type(of: $0.value))" }.joined(separator: ", ") + "}" }
@Sendable func hex(_ d: Data) -> String { "\(d.count): " + d.prefix(60).map { String($0, radix: 16) }.joined(separator: " ") }
@Sendable func part(_ name: String, _ body: @escaping @Sendable () async throws -> Void) async {
    tell("--", name); let (s, k) = AsyncStream<Bool>.makeStream()
    let t = Task { do { try await body(); k.yield(true) } catch { tell("threw", type(of: error), error); k.yield(true) } }
    let l = Task { try await Task.sleep(for: .seconds(6)); tell("… late"); k.yield(false) }
    var i = s.makeAsyncIterator(); _ = await i.next(); l.cancel(); t.cancel(); try? await Task.sleep(for: .milliseconds(150))
}
@Sendable func tries(_ name: String, _ body: () async throws -> Any) async { do { let x = try await body(); tell(name, x) } catch { tell(name, "threw", type(of: error), error) } }
struct Served { let port: NWEndpoint.Port, task: Task<Void, Never>; var at: NWEndpoint { .hostPort(host: "127.0.0.1", port: port) } }
func serve<P: OneToOneProtocol>(_ l: NetworkListener<P>, quiet: Bool = true, _ body: @escaping @Sendable (NetworkConnection<P>) async throws -> Void) async -> Served {
    let (s, k) = AsyncStream<NWEndpoint.Port>.makeStream()
    l.onStateUpdate { l, s in if !quiet { tell("listener", s, l.port == nil) }; if s == .ready { k.yield(l.port!) } }
    let t = Task { do { try await l.run(body); tell("run is over") } catch { if !quiet { tell("run threw", type(of: error), error) } } }
    var i = s.makeAsyncIterator(); return Served(port: await i.next()!, task: t)
}
func asks() async throws {
    await part("ends") {
        let s = await serve(try NetworkListener { TLV { TCP() } }) { c in do { for try await m in c.messages { tell("tlv got", hex(m.content)) }; tell("tlv no more") } catch { tell("tlv threw", type(of: error), "\(error)") } }
        for w in ["last", "gone", "cancelled"] { do { let c = NetworkConnection(to: s.at) { TLV { TCP() } }; try await c.send(Data(w.utf8), type: 1, lastMessage: w == "last"); if w == "last" { try await Task.sleep(for: .milliseconds(200)) } }; try await Task.sleep(for: .milliseconds(200)) }
        s.task.cancel()
        let t = await serve(try NetworkListener { Coder(Int.self, using: .json) { TCP() } }) { c in do { for try await m in c.messages { tell("coder got", m.content) }; tell("coder no more") } catch { tell("coder threw", type(of: error)) } }
        do { let c = NetworkConnection(to: t.at) { Coder(Int.self, using: .json) { TCP() } }; try await c.send(7) }; try await Task.sleep(for: .milliseconds(200))
        do { let c = NetworkConnection(to: t.at) { TCP() }; try await c.send(Data([0, 0, 0, 0, 0, 0, 0, 2, 65, 65])); try await Task.sleep(for: .milliseconds(200)) }; t.task.cancel()
        let u = await serve(try NetworkListener { WebSocket { TCP() } }) { c in do { for try await m in c.messages { tell("words got", hex(m.content)) }; tell("words no more") } catch { tell("words threw", type(of: error), "\(error)") }; lock.withLock { over += 1 } }
        for w in ["gone", "closed"] { do { let c = NetworkConnection(to: .url(URL(string: "ws://127.0.0.1:\(u.port)/x")!)) { WebSocket { TCP() } }; try await c.send(w); if w == "closed" { try await c.close(); try await Task.sleep(for: .milliseconds(100)); await tries("client after") { hex(try await c.receive().content) } } }; try await heard(w == "gone" ? 1 : 2) }; u.task.cancel() }
    await part("nobody") {
        let at = NWEndpoint.hostPort(host: "127.0.0.1", port: 9)
        let a = NetworkConnection(to: at) { TCP() }; a.onStateUpdate { _, s in tell("a", s) }; await tries("receive") { hex(try await a.receive(exactly: 1).content) }; await tries("again") { hex(try await a.receive(exactly: 1).content) }; await tries("then send") { try await a.send(Data([1])); return "sent" }
        let c = NetworkConnection(to: at) { TCP() }; c.sendIdempotent(Data([1])); try await Task.sleep(for: .milliseconds(200)); tell("idempotent", c.state)
        let d = NetworkConnection(to: at) { TCP() }; await tries("report") { try await d.establishmentReport() }
        await tries("with") { try await withNetworkConnection(to: at) { TCP() } _: { c in try await c.send(Data([1])) }; return "over" } }
    await part("legacy") {
        let q = DispatchQueue(label: "q"), c = NWConnection(host: "127.0.0.1", port: 9, using: .tcp); c.stateUpdateHandler = { tell("c", $0) }
        c.send(content: Data([1]), completion: .contentProcessed { tell("sent", $0 as Any) }); c.receive(minimumIncompleteLength: 1, maximumLength: 9) { d, _, e, w in tell("got", d as Any, e, w as Any) }
        c.start(queue: q); try await Task.sleep(for: .milliseconds(300)); c.send(content: Data([2]), completion: .contentProcessed { tell("second sent", $0 as Any) }); try await Task.sleep(for: .milliseconds(300)); c.cancel(); try await Task.sleep(for: .milliseconds(200)) }
    await part("again") {
        let l = try NetworkListener { TCP() }; let s = await serve(l) { c in tell("first has one") }
        let t = Task { await tries("run again") { try await l.run { _ in tell("second has one") }; return "over" } }; try await Task.sleep(for: .milliseconds(300))
        for _ in 0..<2 { let c = NetworkConnection(to: s.at) { TCP() }; try await c.send(Data([1])); try await Task.sleep(for: .milliseconds(100)) }
        t.cancel(); try await Task.sleep(for: .milliseconds(200)); tell("cancelled the second"); s.task.cancel(); try await Task.sleep(for: .milliseconds(200)); tell(l.port != nil, l.newConnectionLimit == NWListener.InfiniteConnectionLimit)
        await tries("a third") { try await withThrowingTaskGroup(of: Void.self) { g in g.addTask { try await l.run { _ in } }; g.addTask { try await Task.sleep(for: .seconds(1)); throw CancellationError() }; try await g.next(); g.cancelAll() }; return "over" } }
    await part("taken") {
        let a = await serve(try NetworkListener(using: .parameters { TCP() }.localPort(47411))) { _ in }; let b = try NetworkListener(using: .parameters { TCP() }.localPort(47411)); b.onStateUpdate { _, s in tell("second", s) }
        await tries("a port that is taken") { try await b.run { _ in }; return "over" }; a.task.cancel(); try await Task.sleep(for: .milliseconds(200)) }
    await part("framer") {
        let s = await serve(try NetworkListener { Framer<Lines> { TCP() } }) { c in do { while true { let m = try await c.receive(); tell("server got", hex(m.content), shape(m.metadata), m.metadata); try await c.send(m.content) } } catch { tell("server threw", type(of: error), "\(error)") } }
        let c = NetworkConnection(to: s.at) { Framer<Lines> { TCP() } }; try await c.send(Data("one".utf8)); let m = try await c.receive(); tell("client got", hex(m.content), m.metadata); try await c.send(Data("two".utf8), lastMessage: true); let n = try await c.receive(); tell("client got", hex(n.content), n.metadata); await tries("then") { hex(try await c.receive().content) }; s.task.cancel() }
    await part("last") {
        let s = await serve(try NetworkListener { TCP() }) { c in var all = ""; do { while true { let m = try await c.receive(atLeast: 1, atMost: 200); all += "\(m.content.count)\(m.metadata.endOfStream ? "!" : "") "; if m.content.isEmpty { break } } } catch { all += "\(error)" }; tell(all) }
        for _ in 0..<5 { do { let c = NetworkConnection(to: s.at) { TCP() }; try await c.send(Data("abc".utf8), endOfStream: true); try await Task.sleep(for: .milliseconds(50)) }; try await Task.sleep(for: .milliseconds(50)) }
        for _ in 0..<5 { do { let c = NetworkConnection(to: s.at) { TLV { TCP() } }; try await c.send(Data("abc".utf8), type: 1, lastMessage: true); try await Task.sleep(for: .milliseconds(50)) }; try await Task.sleep(for: .milliseconds(50)) }
        for _ in 0..<5 { do { let c = NetworkConnection(to: s.at) { Framer<Lines> { TCP() } }; try await c.send(Data("abc".utf8), lastMessage: true); try await Task.sleep(for: .milliseconds(50)) }; try await Task.sleep(for: .milliseconds(50)) }
        s.task.cancel() }
    await part("lengths") {
        let s = await serve(try NetworkListener { TLV { TCP() } }) { c in let a = try await c.receive(); tell("server receive", a.metadata); for try await m in c.messages { tell("server messages", m.metadata); try await c.send(m.content, type: 9); try await c.send(m.content, type: 8) } }
        let c = NetworkConnection(to: s.at) { TLV { TCP() } }; try await c.send(Data("abc".utf8), type: 5); try await c.send(Data("abcd".utf8), type: 6); let m = try await c.receive(); tell("client receive", m.metadata); for try await n in c.messages { tell("client messages", n.metadata); break }; s.task.cancel() }
    await part("datagrams") {
        let s = await serve(try NetworkListener { UDP() }) { c in do { for try await m in c.messages { tell("server got", hex(m.content)); try await c.send(m.content + Data([1])) }; tell("no more") } catch { tell("server threw", type(of: error), "\(error)") } }
        let c = NetworkConnection(to: s.at) { UDP() }; try await c.send(Data("one".utf8)); tell(hex(try await c.receive().content)); s.task.cancel(); try await Task.sleep(for: .milliseconds(500)); tell("half a second later")
        let t = Task { await tries("receive") { hex(try await c.receive().content) } }; try await Task.sleep(for: .milliseconds(100)); t.cancel(); try await Task.sleep(for: .milliseconds(300)); tell(c.state) }
    await part("closed") {
        let s = await serve(try NetworkListener { WebSocket { TCP() } }) { c in _ = try await c.receive(); try await c.close(code: .protocolCode(.goingAway), reason: "bye"); await tries("server then") { let m = try await c.receive(); return hex(m.content) + " \(m.metadata.opcode) \(m.metadata.closeCode as Any)" }; await tries("server sends") { try await c.send("x"); return "sent" } }
        let c = NetworkConnection(to: .url(URL(string: "ws://127.0.0.1:\(s.port)/x")!)) { WebSocket { TCP() } }; nonisolated(unsafe) var states: [Any] = []; c.onStateUpdate { _, s in states.append(s) }; try await c.send("hello"); for _ in 0..<2 { await tries("client") { let m = try await c.receive(); return hex(m.content) + " \(m.metadata.opcode) \(m.metadata.closeCode as Any)" } }; await tries("client sends") { try await c.send("x"); return "sent" }; try await Task.sleep(for: .milliseconds(300)); tell("client was", states); s.task.cancel() }
}
/// Lines, as their bytes and an end
final class Lines: NWProtocolFramerImplementation, FramerProtocol {
    static let label = "Lines"; static let definition = NWProtocolFramer.Definition(implementation: Lines.self)
    required init(framer: NWProtocolFramer.Instance) {}
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult { .ready }
    func wakeup(framer: NWProtocolFramer.Instance) {}
    func stop(framer: NWProtocolFramer.Instance) -> Bool { true }
    func cleanup(framer: NWProtocolFramer.Instance) {}
    func handleInput(framer f: NWProtocolFramer.Instance) -> Int {
        while true {
            var n: Int?
            guard f.parseInput(minimumIncompleteLength: 1, maximumLength: 1000, parse: { b, _ in n = b?.firstIndex(of: 10); return 0 }), let n else { return 1 }
            if !f.deliverInputNoCopy(length: n, message: .init(instance: f), isComplete: true) { return 0 }
            _ = f.parseInput(minimumIncompleteLength: 1, maximumLength: 1, parse: { _, _ in 1 })
        }
    }
    func handleOutput(framer f: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) { try? f.writeOutputNoCopy(length: messageLength); f.writeOutput(data: [10]) }
}
func question() async throws { try await asks() }
try await question()
