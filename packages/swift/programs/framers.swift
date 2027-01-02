// A framer of one's own: what it is asked, in which order, and what who sends and receives through it hears. All is within this program, over 127.0.0.1.
import Foundation
import Network
/// What was told, by who tells and of what; which of two queues comes first is nobody's to say.
final class Notes: @unchecked Sendable {
    let lock = NSLock()
    var all: [String] = []
    func add(_ s: String) { lock.withLock { all.append(s) } }
    /// Waits for as many as are to come, and a little for what isn't.
    func show(_ t: String, _ n: Int) {
        for _ in 0..<1000 where lock.withLock({ all.count }) < n { usleep(5000) }
        usleep(10_000)
        let now = lock.withLock { defer { all = [] }; return all }
        print("--", t)
        for who in ["client", "server"] { for k in ["state", "framer", "sent", "got", "own"] { for l in now where l.hasPrefix("\(who) \(k) ") { print(l) } } }
    }
}
let notes = Notes()
func hex(_ d: Data?) -> String { d.map { String(decoding: $0, as: UTF8.self) } ?? "nil" }
func text(_ e: NWError?) -> String { e.map { "\($0)" } ?? "nil" }
/// A letter for the kind, a digit for the length, then the bytes
final class Lines: NWProtocolFramerImplementation {
    static let definition = NWProtocolFramer.Definition(implementation: Lines.self)
    static var label: String { "Lines" }
    nonisolated(unsafe) static var late = false, tells = true, chops = false
    let who: String
    init(framer: NWProtocolFramer.Instance) { who = (framer.parameters?.requiredLocalEndpoint != nil) ? "server" : "client"; note("init options \(framer.options["name"] as Any)") }
    func note(_ s: String) { if Lines.tells { notes.add("\(who) framer \(s)") } }
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult {
        note("start"); if Lines.late { framer.writeOutput(data: Data("!".utf8)); return .willMarkReady }; return .ready }
    func handleInput(framer: NWProtocolFramer.Instance) -> Int {
        if Lines.late { var ok = false; _ = framer.parseInput(minimumIncompleteLength: 1, maximumLength: 1) { b, end in note("greets \(b?.count ?? -1) \(end)"); ok = b?.first == 33; return 1 }; if ok { Lines.late = false; framer.markReady() } else { return 1 } }
        while true {
            var kind: UInt8?, n = 0
            let did = framer.parseInput(minimumIncompleteLength: 2, maximumLength: 2) { b, end in
                note("sees \(b?.count ?? -1) \(end)")
                guard let b, b.count >= 2 else { return 0 }
                kind = b[0]; n = Int(b[1]) - 48; return 2 }
            note("parsed \(did) \(kind != nil)")
            guard did, let kind else { return 2 }
            if kind == UInt8(ascii: "x") { framer.markFailed(error: .posix(.EBADMSG)); return 0 }
            let m = NWProtocolFramer.Message(definition: Lines.definition); m["kind"] = Character(UnicodeScalar(kind))
            if Lines.chops { _ = framer.parseInput(minimumIncompleteLength: n, maximumLength: n) { b, _ in framer.deliverInput(data: Data(b!.prefix(1)), message: m, isComplete: false); framer.deliverInput(data: Data(b!.dropFirst(1)), message: m, isComplete: true); return n }; continue }
            let all = framer.deliverInputNoCopy(length: n, message: m, isComplete: true)
            note("delivered \(n) \(all)")
            if !all { return 0 }
        }
    }
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {
        note("out \(message["kind"] as Any) \(messageLength) \(isComplete)")
        if message["kind"] as? Character == "r" { framer.writeOutput(data: [UInt8](repeating: 82, count: 1)); _ = framer.parseOutput(minimumIncompleteLength: 1, maximumLength: 2) { b, end in note("out sees \(b?.count ?? -1) \(end)"); return b?.count ?? 0 }; return }
        framer.writeOutput(data: Data("\(message["kind"] as? Character ?? "?")\(messageLength)".utf8))
        do { try framer.writeOutputNoCopy(length: messageLength) } catch { note("no copy \(error)") }
        if message["kind"] as? Character == "w" { framer.scheduleWakeup(wakeupTime: .milliseconds(20)); framer.async { self.note("async") } }
    }
    func wakeup(framer: NWProtocolFramer.Instance) { note("wakeup") }
    func stop(framer: NWProtocolFramer.Instance) -> Bool { note("stop"); return true }
    func cleanup(framer: NWProtocolFramer.Instance) { note("cleanup") }
}
func parameters(_ server: Bool, framed: Bool = true) -> NWParameters {
    let p = NWParameters.tcp, o = NWProtocolFramer.Options(definition: Lines.definition); o["name"] = "given"
    if framed { p.defaultProtocolStack.applicationProtocols.insert(o, at: 0) }
    if server { p.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any) }
    return p
}
final class Side: @unchecked Sendable {
    let who: String, c: NWConnection, q: DispatchQueue, byMessage: Bool, goesOn: Bool
    init(_ w: String, _ c: NWConnection, byMessage: Bool = true, goesOn: Bool = true) { (who, self.c, self.byMessage, self.goesOn, q) = (w, c, byMessage, goesOn, DispatchQueue(label: w)); c.stateUpdateHandler = { notes.add("\(w) state \($0)") }; if goesOn { take() }; c.start(queue: q) }
    func take() {
        let got: @Sendable (Data?, NWConnection.ContentContext?, Bool, NWError?) -> Void = { d, x, whole, e in
            let m = x?.protocolMetadata(definition: Lines.definition) as? NWProtocolFramer.Message
            notes.add("\(self.who) got \(hex(d)) \(x?.identifier ?? "nil") \(x?.isFinal ?? false) \(m?["kind"] as? Character ?? "-") \(x?.protocolMetadata.count ?? -1) \(whole) \(text(e))")
            if e == nil, self.goesOn, !(d == nil && x?.isFinal == true) { self.take() } }
        if byMessage { c.receiveMessage(completion: got) } else { c.receive(minimumIncompleteLength: 1, maximumLength: 3, completion: got) }
    }
    func send(_ s: String, _ k: Character?, whole: Bool = true, context: NWConnection.ContentContext? = nil) {
        let m = NWProtocolFramer.Message(definition: Lines.definition); if let k { m["kind"] = k }
        c.send(content: Data(s.utf8), contentContext: context ?? .init(identifier: "say", metadata: k == nil ? [] : [m]), isComplete: whole, completion: .contentProcessed { notes.add("\(self.who) sent \(s) \(text($0))") })
    }
}
func meet(_ framed: Bool = true, byMessage: Bool = true) throws -> (NWListener, Side, Side) {
    let l = try NWListener(using: parameters(true)), ready = DispatchSemaphore(value: 0), came = DispatchSemaphore(value: 0); nonisolated(unsafe) var other: Side!
    l.stateUpdateHandler = { if $0 == .ready { ready.signal() } }; l.newConnectionHandler = { other = Side("server", $0, byMessage: byMessage); came.signal() }
    l.start(queue: .global()); ready.wait(); let c = Side("client", NWConnection(host: "127.0.0.1", port: l.port!, using: parameters(false, framed: framed))); came.wait(); return (l, c, other)
}
func first() throws {
    do { let (l, a, b) = try meet(); notes.show("ready", 8); a.send("hello", "a"); notes.show("one", 8); a.send("", "b"); notes.show("empty", 8); a.send("xy", nil); notes.show("without a message", 8); a.send("de", "d", context: .defaultMessage); notes.show("default context", 8)
        a.send("ab", "p", whole: false); notes.show("part", 8); a.send("cd", "p"); notes.show("rest", 0); a.send("w", "w"); notes.show("wakeup", 0); b.send("back", "b"); notes.show("back", 8)
        print(a.c.metadata(definition: Lines.definition) as? NWProtocolFramer.Message == nil, (a.c.metadata(definition: Lines.definition) as? NWProtocolFramer.Message)?["kind"] as Any)
        a.c.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { notes.add("client sent the end \(text($0))") }); notes.show("end", 0); a.c.cancel(); notes.show("client cancels", 8); b.c.cancel(); notes.show("server cancels", 3); l.cancel() }
    do { let (l, a, b) = try meet(false); notes.show("who calls has no framer", 6); a.send("a", nil); notes.show("a byte", 3); a.send("5he", nil); notes.show("more", 4); a.send("llob1zc0", nil); notes.show("rest and two", 12); a.send("r9", nil); notes.show("begins", 4); a.c.cancel(); notes.show("goes in the middle", 3); b.c.cancel(); notes.show("over", 3); l.cancel() }
    do { let (l, a, b) = try meet(false, byMessage: false); a.send("a5hel", nil); notes.show("by bytes, part", 11); a.send("lob1z", nil); notes.show("by bytes, rest", 8); a.send("x0", nil); notes.show("fails", 6); b.c.cancel(); a.c.cancel(); notes.show("over", 3); l.cancel() }
    do { Lines.chops = true; let (l, a, b) = try meet(false); a.send("a5hello", nil); notes.show("two pieces of one", 12); Lines.chops = false; a.c.cancel(); b.c.cancel(); notes.show("over", 6); l.cancel() }
    do { Lines.late = true; let (l, a, b) = try meet(false); notes.show("waits for a greeting", 5); a.send("!a1z", nil); notes.show("greeted", 9); a.c.cancel(); b.c.cancel(); notes.show("over", 7); l.cancel(); Lines.late = false }
    do { let (l, a, b) = try meet(); notes.add("client own \(a.c.parameters.defaultProtocolStack.applicationProtocols.count) \(type(of: a.c.parameters.defaultProtocolStack.applicationProtocols[0]))"); a.send("read", "r"); notes.show("parses what goes out", 14); b.c.forceCancel(); notes.show("server throws it out", 7); a.c.cancel(); notes.show("over", 1); l.cancel() }
    print(Lines.definition, Lines.definition.name, NWProtocolFramer.Definition(implementation: Lines.self) == Lines.definition, NWProtocolFramer.Message(definition: Lines.definition)["none"] as Any)
}
func second() throws {
    let (l, a, b) = try meet(); notes.show("ready", 8)
    let m = NWProtocolFramer.Message(definition: Lines.definition); m["kind"] = Character("p"); let one = NWConnection.ContentContext(identifier: "parts", metadata: [m])
    a.send("ab", nil, whole: false, context: one); notes.show("part", 8); a.send("cd", nil, context: one); notes.show("rest", 8); a.send("w", "w"); notes.show("wakeup", 10); b.send("back", "b"); notes.show("back", 8)
    a.send("much", "a"); a.send("at", "b"); a.send("once", "c"); notes.show("three", 20)
    a.c.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { notes.add("client sent the end \(text($0))") }); notes.show("end", 2); a.send("late", "a"); notes.show("after the end", 2); b.send("still", "b"); notes.show("the other goes on", 8); b.c.cancel(); notes.show("server cancels", 6); a.c.cancel(); notes.show("client cancels", 1); l.cancel()
    do { let (l, a, b) = try meet(); let last = NWProtocolFramer.Message(definition: Lines.definition); last["kind"] = Character("z"); a.send("bye", nil, context: .init(identifier: "last", isFinal: true, metadata: [last])); notes.show("a last message with content", 17); a.c.cancel(); b.c.cancel(); notes.show("over", 7); l.cancel() }
    do { let (l, a, b) = try meet(); a.send("1234567", "l"); b.send("x", "x"); notes.show("who calls is sent what fails", 23); a.c.cancel(); b.c.cancel(); notes.show("over", 5); l.cancel() }
}
try first()
try second()
