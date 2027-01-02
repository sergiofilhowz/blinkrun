import Foundation
import Network

// Groups of multicast that stay on this machine. Not compared with Apple's.

let q = DispatchQueue(label: "groups")
nonisolated(unsafe) var said: [String] = []
func say(_ s: String) { q.async { said.append(s) } }
func show(_ n: String) async { try? await Task.sleep(for: .milliseconds(120)); print("== \(n)"); q.sync { print(said.joined(separator: "\n")); said = [] } }
let place = NWEndpoint.hostPort(host: "239.255.77.7", port: 47171), other = NWEndpoint.hostPort(host: "239.255.77.8", port: 47171)
func near(_ udp: Bool = true) -> NWParameters { let p: NWParameters = udp ? .udp : .tcp; p.requiredInterfaceType = .loopback; return p }
func group(_ n: String, _ all: [NWEndpoint] = [place], most: Int = .max, rejects: Bool = true, answers: Bool = false) throws -> NWConnectionGroup {
    let g = NWConnectionGroup(with: try NWMulticastGroup(for: all), using: near())
    g.stateUpdateHandler = { say("\(n) \($0)") }
    g.setReceiveHandler(maximumMessageSize: most, rejectOversizedMessages: rejects) { m, d, whole in
        say("\(n) got \(d.map { String(decoding: $0.prefix(20), as: UTF8.self) } ?? "nil") \(d?.count ?? 0) \(whole) at \(m.localEndpoint.map { "\($0)" } ?? "nil") \(m.metadata(definition: NWProtocolUDP.definition) != nil)")
        if answers, m.localEndpoint == place { m.reply(content: Data("answer".utf8)) }
    }
    return g
}

for (n, all) in [("none", []), ("one that is no group", [NWEndpoint.hostPort(host: "127.0.0.1", port: 9)]), ("a name", [.hostPort(host: "a.test", port: 9)]), ("two ports", [place, .hostPort(host: "239.255.77.8", port: 9)]), ("a service", [.service(name: "a", type: "_a._udp", domain: "local.", interface: nil)])] as [(String, [NWEndpoint])] {
    do { _ = try NWMulticastGroup(for: all); print("\(n): taken") } catch { print("\(n): \(error)") }
}
let m = try NWMulticastGroup(for: [place, other], from: .hostPort(host: "127.0.0.1", port: 0), disableUnicast: true)
print(m.members, m.sourceFilter!, m.isUnicastDisabled)

// What is said before it stands goes then. All of a group hear it, the one that says it too.
let a = try group("a"), b = try group("b", [place, other])
print(a.state, a.queue == nil, a.descriptor.members)
a.send(content: Data("early".utf8)) { say("early went \($0.map { "\($0)" } ?? "well")") }
b.start(queue: q)
a.start(queue: q)
await show("to all")
b.send(content: Data("to one of two".utf8), to: other) { _ in }
await show("to one group")
a.cancel()
a.cancel()
a.send(content: Data("late".utf8)) { say("late \($0.map { "\($0)" } ?? "well")") }
await show("after the end")
b.cancel()
await show("the other's end")

// What is too long
let c = try group("c", most: 5), d = try group("d", most: 5, rejects: false)
c.start(queue: q); d.start(queue: q)
c.send(content: Data("123456789".utf8)) { _ in }
c.send(content: Data("1234".utf8)) { _ in }
await show("too long")
c.cancel(); d.cancel()
await show("their end")

// Somebody who is no member writes to the group, hears the answer, and is then spoken to alone.
func at(_ host: String, _ port: UInt16) -> sockaddr_in { var a = sockaddr_in(); a.sin_len = 16; a.sin_family = UInt8(AF_INET); a.sin_port = port.bigEndian; inet_pton(AF_INET, host, &a.sin_addr); return a }
let f = socket(AF_INET, SOCK_DGRAM, 0)
var near4 = at("127.0.0.1", 0).sin_addr
setsockopt(f, IPPROTO_IP, IP_MULTICAST_IF, &near4, 4)
func write(_ s: String, to host: String) { var a = at(host, 47171); _ = withUnsafePointer(to: &a) { p in p.withMemoryRebound(to: sockaddr.self, capacity: 1) { p in s.withCString { sendto(f, $0, strlen($0), 0, p, 16) } } } }
func hear() -> String { var b = [UInt8](repeating: 0, count: 99); let n = recv(f, &b, 99, 0); return n < 0 ? "nothing" : String(decoding: b[..<n], as: UTF8.self) }
let e = NWConnectionGroup(with: try NWMulticastGroup(for: [place]), using: near())
nonisolated(unsafe) var alone: NWConnection?
e.stateUpdateHandler = { say("e \($0)") }
e.setReceiveHandler { m, d, _ in
    say("e got \(String(decoding: d!, as: UTF8.self)) from \(m.remoteEndpoint == nil ? "nobody" : "somebody")")
    m.reply(content: Data("answer".utf8))
    guard alone == nil else { return }
    alone = m.extractConnection()
    say("again \(m.extractConnection() == nil)")
    alone!.stateUpdateHandler = { say("alone \($0)") }
    alone!.start(queue: q)
    alone!.receiveMessage { d, _, _, _ in say("alone got \(String(decoding: d ?? Data(), as: UTF8.self))") }
}
e.start(queue: q)
await show("begun")
write("hello", to: "239.255.77.7")
print(hear())
await show("from outside")
write("only you", to: "127.0.0.1")
await show("to the one")
alone!.send(content: Data("and you".utf8), completion: .contentProcessed { _ in })
print(hear())
print(e.reinsert(connection: alone!), e.reinsert(connection: alone!))
write("all", to: "127.0.0.1")
print(hear())
await show("back in the group")
e.cancel()
await show("its end")
close(f)

let t = NWConnectionGroup(with: m, using: near(false))
t.stateUpdateHandler = { say("t \($0)") }
t.start(queue: q)
await show("no datagrams")

do { let gone = try group("gone"); gone.start(queue: q); await show("let go") }
await show("nobody")

// What kind of address one is
for s in ["2002:c000:204::", "::1.2.3.4", "::", "::1", "::ffff:1.2.3.4", "fe80::1"] { let a = IPv6Address(s)!; print(s, a.is6to4, a.isIPv4Compatabile, a.isIPv4Mapped) }
