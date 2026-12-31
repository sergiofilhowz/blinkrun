import Darwin
import Dispatch
import Foundation

// A socket, and the frames of a WebSocket on it: for Network's connections and for URLSession's.

/// A socket's work, all on one queue: `out` waits to go, `got` has come and wasn't asked for yet.
@_spi(Modules) public final class Wire: @unchecked Sendable {
    public let fd: Int32, queue: DispatchQueue
    private var reads: DispatchSourceRead?, writes: DispatchSourceWrite?, writing = false, open = 2
    private var out: [(data: Data, done: (Int32?) -> Void)] = []
    /// What came, or nil at its end; and once it is connected, or the number of what went wrong.
    public var heard: (Data?) -> Void = { _ in }, connected: ((Int32?) -> Void)?
    public init(_ fd: Int32, _ q: DispatchQueue) { (self.fd, queue) = (fd, q); _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK) }
    public func start() {
        let r = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue), w = DispatchSource.makeWriteSource(fileDescriptor: fd, queue: queue)
        r.setEventHandler { [weak self] in self?.read() }
        w.setEventHandler { [weak self] in self?.write() }
        // The number is closed once both have let go of it: another socket may be given the same one.
        for s in [r, w] as [any DispatchSourceProtocol] { s.setCancelHandler { [self] in open -= 1; if open == 0 { close(fd) } } }
        (reads, writes) = (r, w)
        if connected == nil { r.resume() } else { writing = true; w.resume() }
    }
    private func read() {
        var b = [UInt8](repeating: 0, count: 65_536)
        while reads != nil {
            let n = recv(fd, &b, b.count, 0)
            if n > 0 { heard(Data(b[..<n])); continue }
            if n < 0, errno == EAGAIN || errno == EINTR { return }
            reads?.suspend(); eof = true
            return heard(nil)
        }
    }
    private var eof = false
    private func write() {
        if let c = connected {
            var e: Int32 = 0, n = socklen_t(4)
            getsockopt(fd, SOL_SOCKET, Int32(SO_ERROR), &e, &n)
            connected = nil
            if e == 0 { reads?.resume() } else { eof = true }
            c(e == 0 ? nil : e)
        }
        while let first = out.first, writes != nil {
            if first.data.isEmpty { out.removeFirst(); first.done(nil); continue }
            let n = first.data.withUnsafeBytes { Darwin.send(fd, $0.baseAddress, $0.count, Int32(MSG_NOSIGNAL)) }
            if n < 0 { if errno == EAGAIN || errno == EINTR { return }; let e = errno, all = out; out = []; all.forEach { $0.done(e) }; break }
            if n == first.data.count { out.removeFirst(); first.done(nil) } else { out[0].data = Data(first.data.dropFirst(n)) }
        }
        if writing, writes != nil { writing = false; writes?.suspend() }
    }
    public func send(_ d: Data, _ done: @escaping (Int32?) -> Void) { guard writes != nil else { return done(ECANCELED) }; out.append((d, done)); if !writing { writing = true; writes?.resume() } }
    public func finish() { shutdown(fd, SHUT_WR) }
    public func end() {
        guard let r = reads, let w = writes else { return }
        (reads, writes) = (nil, nil)
        let all = out; out = []
        // A source that waits is woken to be let go.
        r.cancel(); if eof || connected != nil { r.resume() }
        w.cancel(); if !writing { w.resume() }
        all.forEach { $0.done(ECANCELED) }
    }
}

/// Finds where a name is and connects to it, each address in its turn. The number of what went wrong: getaddrinfo's own, or a
/// socket's.
@_spi(Modules) public enum DialError: Error { case name(Int32), socket(Int32) }
@_spi(Modules) public func dial(_ host: String, _ port: UInt16, on queue: DispatchQueue, _ done: @escaping (Result<Wire, DialError>) -> Void) {
    func next(_ all: ArraySlice<(Int32, Data)>, _ last: DialError) {
        guard let (family, address) = all.first else { return done(.failure(last)) }
        let fd = Darwin.socket(family, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0), w = Wire(fd, queue)
        let r = address.withUnsafeBytes { connect(fd, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t($0.count)) }
        if r != 0, errno != EINPROGRESS { let e = errno; close(fd); return next(all.dropFirst(), .socket(e)) }
        w.connected = { e in
            if let e { w.end(); return next(all.dropFirst(), .socket(e)) }
            var one: Int32 = 1
            setsockopt(w.fd, IPPROTO_TCP, Int32(TCP_NODELAY), &one, 4)
            done(.success(w))
        }
        w.start()
    }
    DispatchQueue.global().async {
        var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?
        hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
        let e = getaddrinfo(host, "\(port)", &hints, &list)
        let found = sequence(first: list, next: { $0?.pointee.ai_next }).prefix { $0 != nil }.compactMap { p in p.map { (Int32($0.pointee.ai_family), Data(bytes: $0.pointee.ai_addr, count: Int($0.pointee.ai_addrlen))) } }
        if let list { freeaddrinfo(list) }
        queue.async { next(found[...], .name(e)) }
    }
}

/// The frames of a WebSocket (RFC 6455): what has come is put together, and what goes is wrapped.
@_spi(Modules) public struct WebSocketFrames {
    public struct Wrong: Error {}
    public var got = Data()
    /// A client masks what it sends, and a server doesn't.
    public let client: Bool
    private var part: (Int, Data)?
    public init(client c: Bool) { client = c }

    public func frame(_ opcode: Int, _ d: Data) -> Data {
        var f = Data(capacity: d.count + 14), n = d.count
        f.append(0x80 | UInt8(opcode))
        let mask: UInt8 = client ? 0x80 : 0
        switch n {
        case ..<126: f.append(mask | UInt8(n))
        case ..<65_536: f += [mask | 126, UInt8(n >> 8), UInt8(n & 255)]
        default: f.append(mask | 127); for i in stride(from: 56, through: 0, by: -8) { f.append(UInt8(n >> i & 255)) }
        }
        guard client else { return f + d }
        let key = (0..<4).map { _ in UInt8.random(in: 0...255) }
        n = f.count + 4
        f += key
        f += d
        Self.mask(&f, from: n, key)
        return f
    }
    private static func mask(_ d: inout Data, from: Int, _ key: [UInt8]) {
        d.withUnsafeMutableBytes { b in for i in from..<b.count { b[i] ^= key[(i - from) & 3] } }
    }
    /// The next whole message (1 a text, 2 bytes, 8 a goodbye, 9 a ping, 10 its answer), if all of it is here.
    public mutating func next(most: Int = .max) throws -> (opcode: Int, data: Data)? {
        while got.count >= 2 {
            let b = [UInt8](got.prefix(14)), masked = b[1] & 0x80 != 0, final = b[0] & 0x80 != 0, o = Int(b[0] & 0x0F)
            var n = Int(b[1] & 0x7F), at = 2
            if n == 126 { guard b.count >= 4 else { return nil }; n = Int(b[2]) << 8 | Int(b[3]); at = 4 }
            else if n == 127 { guard b.count >= 10 else { return nil }; n = b[2..<10].reduce(0) { $0 << 8 | Int($1) }; at = 10 }
            guard n >= 0, n + (part?.1.count ?? 0) <= most, [0, 1, 2, 8, 9, 10].contains(o) else { throw Wrong() }
            let head = at + (masked ? 4 : 0)
            guard got.count >= head + n else { return nil }
            var d = Data(got[got.startIndex + head..<got.startIndex + head + n])
            if masked { Self.mask(&d, from: 0, Array(b[at..<at + 4])) }
            got = got.count == head + n ? Data() : Data(got[(got.startIndex + head + n)...])
            if o >= 8 { return (o, d) }
            guard (part == nil) == (o != 0) else { throw Wrong() }
            let whole = part.map { ($0.0, $0.1 + d) } ?? (o, d)
            if final { part = nil; return whole }
            part = whole
        }
        return nil
    }

    /// The greeting: what a client asks with, and the word that answers its key.
    public static func hello(_ host: String, _ path: String, _ key: String, _ more: [String: String] = [:]) -> Data {
        let own = ["Host": host, "Upgrade": "websocket", "Connection": "Upgrade", "Sec-WebSocket-Key": key, "Sec-WebSocket-Version": "13"]
        return Data(("GET \(path) HTTP/1.1\r\n" + own.merging(more) { a, _ in a }.sorted { $0.key < $1.key }.map { "\($0): \($1)\r\n" }.joined() + "\r\n").utf8)
    }
    public static func key() -> String { Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString() }
    public static func word(_ key: String) -> String { Data(sha1([UInt8]((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString() }
    /// The other side's greeting, taken off what has come once all of it is here: its first line, and its headers by their names in small letters.
    public mutating func greeting() -> (line: String, headers: [String: String])? {
        guard let r = got.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let lines = String(decoding: got[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
        got = Data(got[r.upperBound...])
        return (lines[0], Dictionary(lines.dropFirst().compactMap { l in l.firstIndex(of: ":").map { (l[..<$0].lowercased(), l[l.index(after: $0)...].trimmingCharacters(in: .whitespaces)) } }, uniquingKeysWith: { a, _ in a }))
    }
}

private func sha1(_ m: [UInt8]) -> [UInt8] {
    var h: [UInt32] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0], b = m + [0x80]
    while b.count % 64 != 56 { b.append(0) }
    for i in stride(from: 56, through: 0, by: -8) { b.append(UInt8(m.count * 8 >> i & 255)) }
    func turn(_ x: UInt32, _ n: UInt32) -> UInt32 { x << n | x >> (32 - n) }
    for s in stride(from: 0, to: b.count, by: 64) {
        var w = (0..<16).map { i in (0..<4).reduce(UInt32(0)) { $0 << 8 | UInt32(b[s + i * 4 + $1]) } }
        for i in 16..<80 { w.append(turn(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)) }
        var (a, c1, c, d, e) = (h[0], h[1], h[2], h[3], h[4])
        for i in 0..<80 {
            let (f, k): (UInt32, UInt32) = i < 20 ? (c1 & c | ~c1 & d, 0x5A827999) : i < 40 ? (c1 ^ c ^ d, 0x6ED9EBA1) : i < 60 ? (c1 & c | c1 & d | c & d, 0x8F1BBCDC) : (c1 ^ c ^ d, 0xCA62C1D6)
            (a, c1, c, d, e) = (turn(a, 5) &+ f &+ e &+ k &+ w[i], a, turn(c1, 30), c, d)
        }
        h = zip(h, [a, c1, c, d, e]).map { $0 &+ $1 }
    }
    return h.flatMap { x in stride(from: UInt32(24), through: 0, by: -8).map { UInt8(x >> $0 & 255) } }
}

