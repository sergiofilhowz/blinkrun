// with Server
// WebSocket tasks, against a little server that says what it hears.
func sha1(_ m: [UInt8]) -> [UInt8] {
    var h: [UInt32] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0], b = m + [0x80]
    while b.count % 64 != 56 { b.append(0) }
    for i in 0..<8 { b.append(UInt8(truncatingIfNeeded: (m.count * 8) >> (56 - 8 * i))) }
    func r(_ x: UInt32, _ n: UInt32) -> UInt32 { x << n | x >> (32 - n) }
    for at in stride(from: 0, to: b.count, by: 64) {
        var w = (0..<16).map { i in (0..<4).reduce(UInt32(0)) { $0 << 8 | UInt32(b[at + i * 4 + $1]) } }
        for i in 16..<80 { w.append(r(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)) }
        var (a, c, d, e, f) = (h[0], h[1], h[2], h[3], h[4])
        for i in 0..<80 {
            let (g, k): (UInt32, UInt32) = i < 20 ? ((c & d) | (~c & e), 0x5A827999) : i < 40 ? (c ^ d ^ e, 0x6ED9EBA1) : i < 60 ? ((c & d) | (c & e) | (d & e), 0x8F1BBCDC) : (c ^ d ^ e, 0xCA62C1D6)
            let t = r(a, 5) &+ g &+ f &+ k &+ w[i]
            (f, e, d, c, a) = (e, d, r(c, 30), a, t)
        }
        h[0] = h[0] &+ a; h[1] = h[1] &+ c; h[2] = h[2] &+ d; h[3] = h[3] &+ e; h[4] = h[4] &+ f
    }
    return h.flatMap { v in (0..<4).map { UInt8(truncatingIfNeeded: v >> UInt32(24 - 8 * $0)) } }
}
extension Peer {
    func take(_ n: Int) -> [UInt8]? { while had.count < n { if !more() { return nil } }; let x = Array(had[..<n]); had.removeFirst(n); return x }
    func frame() -> (first: UInt8, masked: Bool, body: [UInt8])? {
        guard let h = take(2) else { return nil }
        var n = Int(h[1] & 127)
        if n == 126 { n = take(2)!.reduce(0) { $0 << 8 | Int($1) } } else if n == 127 { n = take(8)!.reduce(0) { $0 << 8 | Int($1) } }
        let mask = h[1] & 128 != 0 ? take(4)! : [0, 0, 0, 0]
        guard let b = take(n) else { return nil }
        return (h[0], h[1] & 128 != 0, b.enumerated().map { $0.element ^ mask[$0.offset % 4] })
    }
    func frame(_ first: UInt8, _ b: [UInt8]) {
        var h = [first]
        if b.count < 126 { h.append(UInt8(b.count)) } else if b.count < 65536 { h += [126, UInt8(b.count >> 8), UInt8(b.count & 255)] } else { h.append(127); for i in 0..<8 { h.append(UInt8(truncatingIfNeeded: b.count >> (56 - 8 * i))) } }
        send(h + b)
    }
}
// The server, the delegate and who asks run side by side: what each says is shown by itself, when all have said it.
let lock = NSLock()
nonisolated(unsafe) var said: [[String]] = [[], [], []]
@Sendable func say(_ items: Any...) {
    let line = items.map { "\($0)" }.joined(separator: " "), who = line.hasPrefix("  server") ? 0 : ["  open", "  close", "  complete"].contains { line.hasPrefix($0) } ? 1 : 2
    lock.lock(); said[who].append(line); lock.unlock()
}
func show() { Thread.sleep(forTimeInterval: 0.15); lock.lock(); for l in said.flatMap({ $0 }) { print(l) }; said = [[], [], []]; lock.unlock() }
let server = Server { peer, k in
    guard let r = peer.request() else { return }
    let h = r.head.components(separatedBy: "\r\n"), path = String(h[0].split(separator: " ")[1])
    say("  server:", h[0], h.dropFirst().filter { !$0.hasPrefix("User-Agent") && !$0.hasPrefix("Host") && !$0.hasPrefix("Accept-Language") }.map { $0.hasPrefix("Sec-WebSocket-Key: ") ? "Sec-WebSocket-Key: \($0.count)" : $0 }.sorted())
    if path == "/plain" { peer.answer("200 OK", "", "no"); return }
    if path == "/refuse" { peer.answer("403 Forbidden", "", "no"); return }
    let key = String(h.first { $0.hasPrefix("Sec-WebSocket-Key: ") }!.dropFirst(19)), wrong = path == "/wrong"
    peer.send("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(wrong ? "x" : Data(sha1(Array((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString())\r\n\(h.contains { $0.hasPrefix("Sec-WebSocket-Protocol") } ? "Sec-WebSocket-Protocol: two\r\n" : "")\r\n")
    if path == "/pieces" { peer.frame(0x01, Array("on".utf8)); peer.frame(0x89, Array("hi".utf8)); peer.frame(0x00, Array("e, ".utf8)); peer.frame(0x80, Array("two".utf8)) }
    if path == "/close" { peer.frame(0x88, [0x0F, 0xA1] + Array("bye".utf8)) }
    if path == "/drop" { return }
    if path == "/badtext" { peer.frame(0x81, [0xFF, 0xFE]) }
    if path == "/large" { peer.frame(0x82, [UInt8](repeating: 7, count: 2_000_000)) }
    while let f = peer.frame() {
        if f.first & 15 == 8 { say("  server: closed", f.body.count > 1 ? Int(f.body[0]) << 8 | Int(f.body[1]) : 0, String(decoding: f.body.dropFirst(2), as: UTF8.self), f.masked); if path != "/close" { peer.frame(0x88, f.body) }; return }
        if f.first & 15 == 9 { peer.frame(0x8A, f.body) } else if f.first & 15 == 10 { say("  server: pong", String(decoding: f.body, as: UTF8.self)) } else { peer.frame(f.first, f.body) }
    }
    say("  server: gone")
}
let done = DispatchSemaphore(value: 0)
final class D: NSObject, URLSessionWebSocketDelegate, @unchecked Sendable {
    func urlSession(_ s: URLSession, webSocketTask t: URLSessionWebSocketTask, didOpenWithProtocol p: String?) { say("  open", p ?? "nil", (t.response as? HTTPURLResponse)?.statusCode ?? -1, t.state.rawValue) }
    func urlSession(_ s: URLSession, webSocketTask t: URLSessionWebSocketTask, didCloseWith c: URLSessionWebSocketTask.CloseCode, reason: Data?) { say("  close", c.rawValue, reason.map { String(decoding: $0, as: UTF8.self) } ?? "nil", t.closeCode.rawValue) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { say("  complete", (e as NSError?).map { "\($0.domain) \($0.code) \($0.localizedDescription)" } ?? "nil", (t as! URLSessionWebSocketTask).closeCode.rawValue, t.state.rawValue, (t.response as? HTTPURLResponse)?.statusCode ?? -1); done.signal() }
}
func show(_ m: URLSessionWebSocketTask.Message) -> String { switch m { case .string(let s): "text \(s.count) \(s.prefix(20))"; case .data(let d): "data \(d.count)"; @unknown default: "?" } }
func tell(_ e: any Error) { let n = e as NSError; say("  threw", n.domain, n.code, e.localizedDescription) }
let s = URLSession(configuration: .ephemeral, delegate: D(), delegateQueue: nil)
func url(_ p: String) -> URL { URL(string: "ws://127.0.0.1:\(server.port)\(p)")! }
func ping(_ t: URLSessionWebSocketTask) async { await withCheckedContinuation { (k: CheckedContinuation<Void, Never>) in t.sendPing { say("  pong", ($0 as NSError?).map { "\($0.domain) \($0.code)" } ?? "nil"); k.resume() } } }
say("talk")
let t = s.webSocketTask(with: url("/echo"), protocols: ["one", "two"])
say(t.maximumMessageSize, t.closeCode.rawValue, t.closeReason == nil, t.originalRequest!.url!.scheme!, t.currentRequest!.url!.scheme!)
t.resume()
do {
    try await t.send(.string("hello")); say("  got", show(try await t.receive()))
    try await t.send(.data(Data(count: 300))); say("  got", show(try await t.receive()))
    try await t.send(.string(String(repeating: "é", count: 70_000))); say("  got", show(try await t.receive()))
    await ping(t)
} catch { tell(error) }
t.cancel(with: .goingAway, reason: Data("done".utf8)); done.wait()
say("  after", t.closeCode.rawValue, t.closeReason.map { String(decoding: $0, as: UTF8.self) } ?? "nil", t.state.rawValue)
do { try await t.send(.string("late")) } catch { tell(error) }
do { _ = try await t.receive() } catch { tell(error) }
await ping(t)
show()
for p in ["/pieces", "/close", "/drop", "/badtext", "/large", "/plain", "/refuse", "/wrong"] {
    say(p)
    let t = s.webSocketTask(with: url(p)); t.resume()
    do { say("  got", show(try await t.receive())) } catch { tell(error) }
    try? await Task.sleep(nanoseconds: 50_000_000)
    if p == "/pieces" { t.cancel(with: .normalClosure, reason: nil) }
    if t.state != .completed || p != "" { done.wait() }
    say("  after", t.closeCode.rawValue, t.closeReason.map { String(decoding: $0, as: UTF8.self) } ?? "nil")
    do { say("  got", show(try await t.receive())) } catch { tell(error) }
    show()
}
say("cancel"); let u = s.webSocketTask(with: url("/echo")); u.resume(); try await u.send(.string("x")); let w = Task { try await u.receive() }; _ = try await w.value; let v = Task { try await u.receive() }; try await Task.sleep(nanoseconds: 50_000_000); u.cancel(); do { _ = try await v.value } catch { tell(error) }; done.wait(); show()
say("refused"); let x = s.webSocketTask(with: URL(string: "ws://127.0.0.1:1/")!); x.resume(); do { _ = try await x.receive() } catch { tell(error) }; done.wait(); show()
say("with a handler"); let y = s.webSocketTask(with: URLRequest(url: URL(string: "http://127.0.0.1:\(server.port)/echo")!)); y.send(.string("before")) { say("  sent", $0 == nil) }; y.receive { r in switch r { case .success(let m): say("  got", show(m)); case .failure(let e): tell(e) }; done.signal() }; y.resume(); done.wait(); y.cancel(with: .normalClosure, reason: nil); done.wait(); show()
