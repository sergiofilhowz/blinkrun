// NetworkConnection, NetworkListener and what goes over them, all within this program over 127.0.0.1
import Foundation
import Network

struct Say: Codable, Sendable, Equatable { var n: Int; var s: String }
func text(_ d: Data) -> String { String(decoding: d, as: UTF8.self) }
actor Kept { private(set) var all: [String] = []; func keep(_ s: String) { all.append(s) }; func wait(_ n: Int) async -> [String] { while all.count < n { await Task.yield() }; return all } }
struct Served { let at: NWEndpoint, port: NWEndpoint.Port, task: Task<Void, Never>; func stop() async { task.cancel(); await task.value } }
func serve<P: OneToOneProtocol>(_ l: NetworkListener<P>, _ body: @escaping @Sendable (NetworkConnection<P>) async throws -> Void) async -> Served {
    let (s, k) = AsyncStream<NWEndpoint.Port>.makeStream()
    l.onStateUpdate { l, s in if s == .ready { k.yield(l.port!) } }
    let t = Task { do { try await l.run(body) } catch {} }
    var i = s.makeAsyncIterator()
    let p = await i.next()!
    return Served(at: .hostPort(host: "127.0.0.1", port: p), port: p, task: t)
}

// A stream: bytes, numbers and its end
let kept = Kept(), states = AsyncStream<String>.makeStream()
let stream = await serve(try NetworkListener { TCP() }) { c in
    await kept.keep(text(try await c.receive(exactly: 5).content))
    await kept.keep("\(try await c.receive(as: UInt32.self).content)")
    try await c.send(Data("answer".utf8))
    try await c.send(UInt16(0x1234), endOfStream: true)
    _ = try await c.receive(atLeast: 1, atMost: 10)
}
do {
    let c = NetworkConnection(to: stream.at) { TCP() }
    print(c.state, c == c)
    c.onStateUpdate { _, s in states.continuation.yield("\(s)") }
    try await c.send(Data("hello".utf8))
    try await c.send(UInt32(7))
    print(text(try await c.receive(exactly: 6).content), try await c.receive(as: UInt16.self).content, c.state)
    var told = states.stream.makeAsyncIterator()
    print(await kept.wait(2), await told.next()!, await told.next()!, try await c.establishmentReport().attemptStartedAfterInterval >= 0)
}

// Messages: a kind and a length before each, things, datagrams, and a WebSocket
let typed = await serve(try NetworkListener { TLV(type: UInt8.self, length: UInt16.self) { TCP() } }) { c in
    do { for try await m in c.messages { try await c.send(m.content + Data([33]), type: m.metadata.type + 1) } } catch { await kept.keep("no more") }
}
do {
    let c = NetworkConnection(to: typed.at) { TLV(type: UInt8.self, length: UInt16.self) { TCP() } }
    try await c.send(Data("abc".utf8), type: 5)
    let (one, about) = try await c.receive()
    print(text(one), about.type)
    try await c.send(Data(), type: 8, lastMessage: true)
    let two = try await c.receive()
    print(text(two.content), two.metadata.type, await kept.wait(3))
}
let things = await serve(try NetworkListener { Coder(Say.self, using: .json) { TCP() } }) { c in for try await (say, _) in c.messages { try await c.send(Say(n: say.n + 1, s: say.s + "!")) } }
do {
    let c = NetworkConnection(to: things.at) { Coder(Say.self, using: .json) { TCP() } }
    for i in 0..<3 { try await c.send(Say(n: i, s: "a")) }
    for _ in 0..<3 { print(try await c.receive().content) }
}
let lists = await serve(try NetworkListener { Coder(sending: [Int].self, receiving: Say.self, using: .propertyList) { UDP() } }) { c in let m = try await c.receive().content; try await c.send([m.n, m.n]) ; _ = try await c.receive() }
try await withNetworkConnection(to: lists.at) { Coder(sending: Say.self, receiving: [Int].self, using: .propertyList) { UDP() } } _: { c in
    try await c.send(Say(n: 4, s: "u"))
    print(try await c.receive().content)
}
let single = await serve(try NetworkListener(using: .parameters { UDP() }.localOnly(true))) { c in for try await m in c.messages { try await c.send(m.content + Data([1])) } }
try await withNetworkConnection(to: single.at, using: .parameters { UDP { IP().hopLimit(3) } }) { c in
    try await c.send(Data("one".utf8))
    print(try await c.receive().content.count)
}
let socket = await serve(try NetworkListener { WebSocket { TCP() } }) { c in for try await m in c.messages { try await c.send(m.content); try await c.send("text") } }
do {
    let c = NetworkConnection(to: .url(URL(string: "ws://127.0.0.1:\(socket.port)/x")!)) { WebSocket { TCP() }.autoReplyPing(true) }
    try await c.startSend("first ") { more in try await more("second ", false); try await more("third", true) }
    print(text(try await c.receive().content), text(try await c.receive().content))
    try await c.close(reason: "done")
}

// What a stack comes to: what it is made of isn't seen in its parameters, on Apple's either
let p = NWParametersBuilder.parameters { TLS { TCP { IP().version(.v4) }.noDelay(true) }.applicationProtocols(["h2"]) }.expensivePathsProhibited(true).parameters
print(p.defaultProtocolStack.applicationProtocols.count, p.defaultProtocolStack.transportProtocol as Any, (p.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options)?.version as Any, p.prohibitExpensivePaths)
for s in [stream, typed, things, lists, single, socket] { await s.stop() }
print("over")
