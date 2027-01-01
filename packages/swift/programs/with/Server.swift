import Foundation
#if canImport(Darwin)
import Darwin
#endif
setvbuf(stdout, nil, _IOLBF, 0)

/// A connection of the little server: what has come, and what to answer.
final class Peer: @unchecked Sendable {
    let file: Int32
    var had: [UInt8] = []
    init(_ file: Int32) { self.file = file; var on: Int32 = 1; setsockopt(file, Int32(IPPROTO_TCP), TCP_NODELAY, &on, 4) }
    func more() -> Bool {
        var piece = [UInt8](repeating: 0, count: 65536)
        let n = recv(file, &piece, piece.count, 0)
        if n <= 0 { return false }
        had += piece[..<n]
        return true
    }
    /// The next request: its head, and its body by its length or its chunks.
    func request() -> (head: String, body: [UInt8])? {
        var end = 0
        while true {
            if had.count >= 4 { while end + 4 <= had.count, !(had[end] == 13 && had[end + 1] == 10 && had[end + 2] == 13 && had[end + 3] == 10) { end += 1 } }
            if end + 4 <= had.count, had.count >= 4 { break }
            if !more() { return nil }
        }
        let head = String(decoding: had[..<end], as: UTF8.self), low = head.lowercased()
        had.removeFirst(end + 4)
        var body: [UInt8] = []
        if low.contains("expect: 100-continue") { send("HTTP/1.1 100 Continue\r\n\r\n") }
        if let r = low.range(of: "content-length: ") {
            let n = Int(low[r.upperBound...].prefix { $0.isNumber })!
            while had.count < n { if !more() { return nil } }
            body = Array(had[..<n]); had.removeFirst(n)
        } else if low.contains("transfer-encoding: chunked") {
            while true {
                var at = 0
                while true { while at + 1 < had.count, !(had[at] == 13 && had[at + 1] == 10) { at += 1 }; if at + 1 < had.count { break }; if !more() { return nil } }
                let n = Int(String(decoding: had[..<at], as: UTF8.self), radix: 16)!
                while had.count < at + 2 + n + 2 { if !more() { return nil } }
                body += had[(at + 2)..<(at + 2 + n)]
                had.removeFirst(at + 2 + n + 2)
                if n == 0 { break }
            }
        }
        return (head, body)
    }
    func send(_ bytes: [UInt8]) {
        var at = 0
        while at < bytes.count {
            let n = bytes.withUnsafeBytes { Darwin.send(file, $0.baseAddress! + at, bytes.count - at, 0) }
            if n <= 0 { return }
            at += n
        }
    }
    func send(_ text: String) { send(Array(text.utf8)) }
    func answer(_ status: String, _ headers: String = "", _ body: String = "") { send("HTTP/1.1 \(status)\r\n\(headers)Content-Length: \(body.utf8.count)\r\n\r\n\(body)") }
    /// Who ends it later than it was over doesn't end another one, which has its number by then.
    private let lock = NSLock()
    private var isOver = false
    func end() { lock.withLock { if !isOver { shutdown(file, SHUT_RDWR) } } }
    func over() { lock.withLock { isOver = true; close(file) } }
}
/// Listens on a port of its own; each connection has a thread.
final class Server: @unchecked Sendable {
    let file: Int32, port: UInt16
    nonisolated(unsafe) var connections = 0
    init(_ serve: @escaping @Sendable (Peer, Int) -> Void) {
        signal(SIGPIPE, SIG_IGN)
        let file = socket(AF_INET, SOCK_STREAM, 0)
        self.file = file
        var a = sockaddr_in(), n = socklen_t(MemoryLayout<sockaddr_in>.size)
        a.sin_family = sa_family_t(AF_INET)
        a.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian
        withUnsafeMutablePointer(to: &a) { p in
            p.withMemoryRebound(to: sockaddr.self, capacity: 1) { q in
                _ = bind(file, q, n)
                _ = listen(file, 64)
                _ = getsockname(file, q, &n)
            }
        }
        port = UInt16(bigEndian: a.sin_port)
        Thread.detachNewThread { [self] in
            while true {
                let one = accept(file, nil, nil)
                if one < 0 { return }
                connections += 1
                let k = connections
                Thread.detachNewThread { let p = Peer(one); serve(p, k); p.over() }
            }
        }
    }
    func url(_ path: String) -> URL { URL(string: "http://127.0.0.1:\(port)\(path)")! }
}
func wait(_ body: (@escaping @Sendable () -> Void) -> Void) { let s = DispatchSemaphore(value: 0); body { s.signal() }; s.wait() }
