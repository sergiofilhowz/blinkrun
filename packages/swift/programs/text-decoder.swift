// Text records decoded, the reports of a connection, what one is called and what the builder's parameters come to; the output is the Mac's, but for
// the lines of Apple's own source that an error names
import Foundation
import Network
@Sendable func shape(_ x: Any) -> String { "\(type(of: x)) {" + Mirror(reflecting: x).children.map { "\($0.label ?? "-"): \(type(of: $0.value))" }.joined(separator: ", ") + "}" }
@Sendable func tries(_ name: String, _ body: () async throws -> Any) async { do { let x = try await body(); print(name, x) } catch { print(name, "threw", type(of: error), "\(error)".components(separatedBy: ", file:")[0]) } }
struct Text: Codable { var s: String; var n: Int; var b: Bool; var d: Double; var o: String?; var e: Int? }
struct Bytes: Codable { var s: Data }
struct List: Codable { var l: [Int] }
enum Kind: String, Codable { case one, two }
struct Named: Codable { var k: Kind; var big: UInt8 }
func asks() async throws {
    var r = NWTXTRecord(["s": "text", "n": "12", "b": "true", "d": "2.5", "k": "two", "big": "300", "l": "1,2"])
    await tries("text", { let t = try TXTRecordDecoder().decode(Text.self, from: r); return [t.s, "\(t.n)", "\(t.b)", "\(t.d)", "\(t.o as Any)", "\(t.e as Any)"] })
    for b in ["1", "0", "false", "TRUE", "yes", ""] { r["b"] = b; await tries("bool \(b)", { try TXTRecordDecoder().decode(Text.self, from: r).b }) }
    r["b"] = "true"; r["n"] = "0x10"; await tries("number", { try TXTRecordDecoder().decode(Text.self, from: r).n }); r["n"] = nil; await tries("none", { try TXTRecordDecoder().decode(Text.self, from: r).n }); r["n"] = "1"; r.setEntry(.none, for: "o"); r.setEntry(.empty, for: "e"); await tries("no value", { let t = try TXTRecordDecoder().decode(Text.self, from: r); return ["\(t.o as Any)", "\(t.e as Any)"] })
    await tries("bytes", { try TXTRecordDecoder().decode(Bytes.self, from: r).s.count }); await tries("list", { try TXTRecordDecoder().decode(List.self, from: r).l }); await tries("dictionary", { try TXTRecordDecoder().decode([String: String].self, from: r).count }); await tries("kind", { r["big"] = "200"; return try TXTRecordDecoder().decode(Named.self, from: r).k }); r["big"] = "300"; await tries("too big", { try TXTRecordDecoder().decode(Named.self, from: r).big }); await tries("single", { try TXTRecordDecoder().decode(String.self, from: r) })
    let l = try NetworkListener { TCP() }; let (s, k) = AsyncStream<NWEndpoint.Port>.makeStream(); l.onStateUpdate { l, s in if s == .ready { k.yield(l.port!) } }
    let t = Task { try? await l.run { c in let m = try await c.receive(exactly: 5); try await c.send(m.content); _ = try await c.receive(atLeast: 1, atMost: 9) } }; var i = s.makeAsyncIterator(); let at = NWEndpoint.hostPort(host: "127.0.0.1", port: await i.next()!)
    let c = NetworkConnection(to: at) { TCP() }; print("state", c.state)
    await tries("establishment", { let r = try await c.establishmentReport(); return ["\(c.state)", "\(r.previousAttemptCount)", "\(r.usedProxy)", "\(r.handshakes.count)", "\(r.resolutions.count)"] })
    try await c.send(Data("hello".utf8)); _ = try await c.receive(exactly: 5)
    await tries("transfer", { let r = try await c.dataTransferReport(); return ["\(r.pathReports.count)", "\(r.aggregatePathReport.sentApplicationByteCount)", "\(r.aggregatePathReport.receivedApplicationByteCount)", "\(r.duration < 1)"] })
    print("id", c.id.count, c.id.contains("-"), c.id == NetworkConnection(to: at) { TCP() }.id, c.debugDescription.hasPrefix("[")); print(shape(NWParametersBuilder.parameters { TCP() }), type(of: NWParametersBuilder.parameters { TCP(); IP() })); t.cancel(); try await Task.sleep(for: .milliseconds(200)); print("after the listener", c.state)
    let p = NWParametersBuilder.parameters { TLS { TCP { IP().version(.v4).hopLimit(7) }.noDelay(true).keepalive(idleTimeInSeconds: 3, count: 2, intervalInSeconds: 1) } }.localPort(4711).localOnly(true).expensivePathsProhibited(true).parameters
    print(p.defaultProtocolStack.applicationProtocols.count, p.requiredLocalEndpoint as Any, p.acceptLocalOnly, p.prohibitExpensivePaths, (p.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options)?.hopLimit as Any, (p.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options)?.keepaliveIdle as Any)
    let base = NWParameters.tcp; base.acceptLocalOnly = true; let q = NWParametersBuilder.parameters(initialParameters: base) { UDP() }; print(q.parameters === base, q.parameters.acceptLocalOnly, q.parameters.defaultProtocolStack.transportProtocol is NWProtocolUDP.Options); _ = q.localOnly(false); print(q.parameters.acceptLocalOnly, base.acceptLocalOnly)
}
try await asks()
