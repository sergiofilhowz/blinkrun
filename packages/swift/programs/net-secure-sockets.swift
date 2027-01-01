// with Server Secure
import CryptoKit
/// A server that says back what it hears, in WebSocket's frames; and one that speaks lines
let echo = Server { peer, k in
    guard let r = peer.request() else { return }
    if !r.head.lowercased().contains("upgrade: websocket") { return }
    let key = r.head.split(separator: "\r\n").first { $0.lowercased().hasPrefix("sec-websocket-key:") }!.dropFirst(18).trimmingCharacters(in: .whitespaces)
    let accept = Data(Insecure.SHA1.hash(data: Data((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString()
    peer.send("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(accept)\r\n\r\n")
    func need(_ n: Int) -> Bool { while peer.had.count < n { if !peer.more() { return false } }; return true }
    while need(2) {
        let b0 = peer.had[0], short = Int(peer.had[1] & 127), head = short == 126 ? 4 : short == 127 ? 10 : 2
        guard need(head + 4) else { return }
        let n = head == 2 ? short : peer.had[2..<head].reduce(0) { $0 << 8 | Int($1) }
        guard need(head + 4 + n) else { return }
        let mask = Array(peer.had[head..<(head + 4)]), body = peer.had[(head + 4)..<(head + 4 + n)].enumerated().map { $1 ^ mask[$0 % 4] }
        peer.had.removeFirst(head + 4 + n)
        let size: [UInt8] = n < 126 ? [UInt8(n)] : n < 65536 ? [126, UInt8(n >> 8), UInt8(n & 255)] : [127, 0, 0, 0, 0, 0, UInt8(n >> 16 & 255), UInt8(n >> 8 & 255), UInt8(n & 255)]
        peer.send([b0 & 15 == 9 ? 0x8A : b0] + size + body)
        if b0 & 15 == 8 { return }
    }
}
let lines = Server { peer, k in
    peer.send("hello\r\n")
    while peer.more() { let t = peer.had; peer.had = []; peer.send(t.reversed()); if t.starts(with: Array("quit".utf8)) { return } }
}
let wss = Secured(echo.port), old = Secured(echo.port, .old), safe = Secured(lines.port), refuses = Secured(lines.port, .refuses)
final class Watch: NSObject, URLSessionWebSocketDelegate, URLSessionStreamDelegate, @unchecked Sendable {
    let good: Bool
    init(_ g: Bool) { good = g }
    func urlSession(_ session: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { let s = c.protectionSpace; print("  asked", s.host, s.protocol ?? "nil", s.authenticationMethod); h(good ? .useCredential : .performDefaultHandling, good ? URLCredential(trust: s.serverTrust!) : nil) }
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol p: String?) { print("  open", p ?? "nil") }
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith c: URLSessionWebSocketTask.CloseCode, reason: Data?) { print("  closed", c.rawValue, reason.map { String(decoding: $0, as: UTF8.self) } ?? "nil") }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) { let n = e as NSError?; print("  over", n.map { "\($0.domain) \($0.code) \($0.localizedDescription) \($0.userInfo.keys.sorted()) \(($0.userInfo[NSUnderlyingErrorKey] as? NSError)?.userInfo.keys.filter { !$0.contains("NWPath") }.sorted() ?? [])" } ?? "nil"); done.signal() }
    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) { print("  measured", m.transactionMetrics.count); for t in m.transactionMetrics { print("  metrics", t.networkProtocolName ?? "nil", t.negotiatedTLSProtocolVersion?.rawValue ?? 0, t.secureConnectionEndDate != nil) } }
    func urlSession(_ session: URLSession, readClosedFor t: URLSessionStreamTask) { print("  read closed") }
    func urlSession(_ session: URLSession, writeClosedFor t: URLSessionStreamTask) { print("  write closed") }
}
let done = DispatchSemaphore(value: 0)
func session(_ good: Bool) -> URLSession { let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 3; return URLSession(configuration: c, delegate: Watch(good), delegateQueue: nil) }
func say(_ e: (any Error)?) { if let n = e as NSError? { print("   error", n.domain, n.code, n.localizedDescription, n.userInfo.keys.sorted()) } }
func talk(_ u: URL, _ good: Bool = true, plain: Bool = false) {
    print("WS", u.scheme!)
    let u = plain ? URL(string: u.absoluteString.replacingOccurrences(of: "http", with: "ws"))! : u
    let t = session(good).webSocketTask(with: u)
    t.receive { r in
        switch r {
        case .failure(let e): say(e)
        case .success(let m):
            print("  ", m)
            t.send(.data(Data((0..<200_000).map { UInt8(truncatingIfNeeded: $0 &* 13) }))) { e in
                say(e)
                t.receive { r in
                    if case .success(.data(let d)) = r { print("  ", d.count, d.enumerated().allSatisfy { $1 == UInt8(truncatingIfNeeded: $0 &* 13) }) }
                    t.sendPing { e in
                        print("   pong", e == nil)
                        t.cancel(with: .normalClosure, reason: Data("bye".utf8))
                    }
                }
            }
        }
    }
    t.send(.string("héllo")) { say($0) }
    t.resume()
    done.wait()
}
func stream(_ port: UInt16, _ good: Bool = true, secure: Bool = true) {
    print("stream")
    let t = session(good).streamTask(withHostName: "localhost", port: Int(port)), s = DispatchSemaphore(value: 0)
    if secure { t.startSecureConnection() }
    t.resume()
    func read(_ n: Int) { t.readData(ofMinLength: n, maxLength: 100, timeout: 2) { d, end, e in print("  ", d.map { String(decoding: $0, as: UTF8.self).debugDescription } ?? "nil", end, e == nil); say(e); s.signal() }; s.wait() }
    func write(_ b: String) { t.write(Data(b.utf8), timeout: 2) { say($0); s.signal() }; s.wait() }
    read(7); write("abc"); read(3); write("quit"); read(100); read(1); read(0); read(5); write("more"); write("again")
    t.closeWrite(); t.closeRead()
    while done.wait(timeout: .now() + 1) != .success { print("   not over"); t.cancel() }
}
setvbuf(stdout, nil, _IOLBF, 0)
talk(echo.url("/"), plain: true); talk(wss.url("/", scheme: "wss")); talk(old.url("/", scheme: "wss")); talk(wss.url("/", scheme: "wss"), false)
talk(URL(string: "http://127.0.0.1:9")!, plain: true); talk(refuses.url("/", scheme: "wss"))
stream(safe.port); stream(lines.port, secure: false); stream(safe.port, false); stream(refuses.port)

exit(0)
