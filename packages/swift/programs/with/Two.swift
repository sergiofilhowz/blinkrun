/// A server that speaks HTTP/2, as small as it may be: behind `Secured`, with "h2" for its protocol.
final class Two: @unchecked Sendable {
    var server: Server!, settings: [(Int, Int)] = [(3, 100)]
    private let lock = NSLock()
    private var heard: [String] = []
    /// What came and isn't a request: what it is, for which stream, and what is in it
    var notes: [String] { lock.withLock { heard } }
    func note(_ s: String) { lock.withLock { heard.append(s) } }
    func forget() { lock.withLock { heard = [] } }

    /// One request, and where its answer goes
    final class Ask: @unchecked Sendable {
        let line: Line, id: Int, head: [(String, String)], k: Int
        fileprivate(set) var body: [UInt8] = [], ended = false
        init(_ l: Line, _ i: Int, _ h: [(String, String)], _ k: Int) { (line, id, head, self.k) = (l, i, h, k) }
        subscript(_ n: String) -> String? { head.first { $0.0 == n }?.1 }
        var path: String { self[":path"]! }
        func start(_ status: Int, _ fields: [(String, String)] = [], end: Bool = false) { line.frame(1, 4 | (end ? 1 : 0), id, Two.pack([(":status", "\(status)")] + fields)) }
        func send(_ b: [UInt8], end: Bool = false) {
            var at = 0
            repeat { let n = line.room(id, b.count - at); line.frame(0, end && at + n == b.count ? 1 : 0, id, Array(b[at..<(at + n)])); at += n } while at < b.count
        }
        func answer(_ status: Int, _ fields: [(String, String)] = [], _ text: String = "") { let none = text.isEmpty || self[":method"] == "HEAD"; start(status, [("content-length", "\(text.utf8.count)")] + fields, end: none); if !none { send(Array(text.utf8), end: true) } }
        func reset(_ why: Int) { line.frame(3, 0, id, Two.four(why)) }
    }
    final class Line: @unchecked Sendable {
        let peer: Peer, k: Int
        private let lock = NSCondition()
        private var first = 65535, windows: [Int: Int] = [0: 65535], gone: Set<Int> = []
        var table: [(String, String)] = [], over = false
        init(_ p: Peer, _ k: Int) { (peer, self.k) = (p, k) }
        func frame(_ kind: UInt8, _ flags: UInt8, _ id: Int, _ b: [UInt8]) { lock.withLock { peer.send(Array(Two.four(b.count)[1...]) + [kind, flags] + Two.four(id) + b) } }
        func away(_ last: Int, _ why: Int, _ words: String = "") { frame(7, 0, 0, Two.four(last) + Two.four(why) + Array(words.utf8)) }
        /// Waits until some of this may be sent: how much
        func room(_ id: Int, _ want: Int) -> Int {
            lock.withLock {
                if want == 0 { return 0 }
                while true {
                    let n = min(want, 16384, windows[0]!, windows[id] ?? first)
                    if n > 0 || over || gone.contains(id) { let n = max(0, n); windows[0]! -= n; windows[id] = (windows[id] ?? first) - n; return n > 0 ? n : want }
                    lock.wait()
                }
            }
        }
        func may(_ id: Int, _ n: Int) { lock.withLock { windows[id] = (windows[id] ?? first) + n; lock.broadcast() } }
        func begin(_ n: Int) { lock.withLock { for k in windows.keys where k != 0 { windows[k]! += n - first }; first = n; lock.broadcast() } }
        func end(_ id: Int?) { lock.withLock { if let id { gone.insert(id) } else { over = true }; lock.broadcast() } }
    }

    static func four(_ n: Int) -> [UInt8] { [24, 16, 8, 0].map { UInt8(n >> $0 & 255) } }
    private static func number(_ b: ArraySlice<UInt8>) -> Int { b.reduce(0) { $0 << 8 | Int($1) } }

    /// `early`: what it does with a connection before it answers anything. `whole`: whether requests are given with their bodies.
    init(early: @escaping @Sendable (Line) -> Void = { _ in }, whole: Bool = true, _ serve: @escaping @Sendable (Ask) -> Void) {
        server = Server { [unowned self] peer, k in
            let line = Line(peer, k)
            func need(_ n: Int) -> Bool { while peer.had.count < n { if !peer.more() { return false } }; return true }
            guard need(24), peer.had[..<24].elementsEqual("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n".utf8) else {
                while peer.request() != nil { peer.answer("200 OK", "", "the old way") }
                return
            }
            peer.had.removeFirst(24)
            line.frame(4, 0, 0, settings.flatMap { [UInt8($0.0 >> 8), UInt8($0.0 & 255)] + Two.four($0.1) })
            early(line)
            var asks: [Int: Ask] = [:]
            func go(_ a: Ask) { Thread.detachNewThread { serve(a) } }
            while need(9) {
                let n = Two.number(peer.had[..<3])
                guard need(9 + n) else { break }
                let kind = peer.had[3], flags = peer.had[4], id = Two.number(peer.had[5..<9]) & 0x7FFF_FFFF, b = Array(peer.had[9..<(9 + n)])
                peer.had.removeFirst(9 + n)
                switch kind {
                case 0:
                    guard let a = asks[id] else { break }
                    a.body += b
                    if n > 0 { line.frame(8, 0, 0, Two.four(n)); if flags & 1 == 0 { line.frame(8, 0, id, Two.four(n)) } }
                    if flags & 1 != 0 { a.ended = true; if whole { go(a) } }
                case 1:
                    let a = Ask(line, id, Two.unpack(Array(b[(flags & 32 != 0 ? 5 : 0)...]), &line.table), k)
                    if flags & 32 != 0 { note("priority \(Two.number(b[..<4])) \(b[4])") }
                    asks[id] = a
                    a.ended = flags & 1 != 0
                    if a.ended || !whole { go(a) }
                case 3: note("reset \(Two.number(b[...]))"); line.end(id)
                case 4: if flags & 1 == 0 {
                    let all = stride(from: 0, to: n, by: 6).map { (Two.number(b[$0..<($0 + 2)]), Two.number(b[($0 + 2)..<($0 + 6)])) }
                    note("settings " + all.map { "\($0.0)=\($0.1)" }.joined(separator: " "))
                    for (k, v) in all where k == 4 { line.begin(v) }
                    line.frame(4, 1, 0, [])
                }
                case 6: if flags & 1 == 0 { line.frame(6, 1, 0, b) } else { note("pong") }
                case 7: note("away \(Two.number(b[..<4])) \(Two.number(b[4..<8]))")
                case 8: if id == 0, line.k > 0, !notes.contains(where: { $0.hasPrefix("window") }) { note("window \(Two.number(b[...]))") }; line.may(id, Two.number(b[...]))
                default: note("frame \(kind)")
                }
            }
            line.end(nil)
        }
    }

    // MARK: What heads are packed in

    /// Nothing is kept for later, and nothing is made shorter.
    static func pack(_ all: [(String, String)]) -> [UInt8] { all.flatMap { [0, UInt8($0.0.utf8.count)] + Array($0.0.utf8) + number($0.1.utf8.count, 7) + Array($0.1.utf8) } }
    static func number(_ n: Int, _ bits: Int, _ first: UInt8 = 0) -> [UInt8] {
        let most = 1 << bits - 1
        if n < most { return [first | UInt8(n)] }
        var out = [first | UInt8(most)], n = n - most
        while n > 127 { out.append(UInt8(n & 127 | 128)); n >>= 7 }
        return out + [UInt8(n)]
    }
    static let known: [(String, String)] = [(":authority", ""), (":method", "GET"), (":method", "POST"), (":path", "/"), (":path", "/index.html"), (":scheme", "http"), (":scheme", "https")] + ["200", "204", "206", "304", "400", "404", "500"].map { (":status", $0) } + [("accept-charset", ""), ("accept-encoding", "gzip, deflate")]
        + "accept-language accept-ranges accept access-control-allow-origin age allow authorization cache-control content-disposition content-encoding content-language content-length content-location content-range content-type cookie date etag expect expires from host if-match if-modified-since if-none-match if-range if-unmodified-since last-modified link location max-forwards proxy-authenticate proxy-authorization range referer refresh retry-after server set-cookie strict-transport-security transfer-encoding user-agent vary via www-authenticate".split(separator: " ").map { (String($0), "") }
    /// How many bits each byte has, `a` for five; those of one length follow each other.
    private static let codes: [Int: UInt8] = {
        let bits = "isxxxxxxxtzxxzxxxxxxxxzxxxxxxxxxbffhibdgffdgdbbbaaabbbbbbbcdkbhfibccccccccccccccccccccccdcdioijbkabababbbaccbbbabcbaabccccckgjixprpprrrsrssssststtrstssssqrsrsstrqprrssqsrrtqrssqqrqsrssprrrsrrsvvporsruvvvwwvtuoqvwwvwtqqvvxwwwptpqrqqsrruuttvsvwvvwwwwwxwwwwwvz".utf8.map { Int($0) - 92 }
        var out: [Int: UInt8] = [:], code = 0
        for n in 5...30 { code <<= 1; for s in 0..<256 where bits[s] == n { out[1 << n | code] = UInt8(s); code += 1 } }
        return out
    }()
    static func unpack(_ b: [UInt8], _ table: inout [(String, String)]) -> [(String, String)] {
        var at = 0, out: [(String, String)] = []
        func number(_ bits: Int) -> Int {
            let most = 1 << bits - 1
            var n = Int(b[at]) & most, by = 0
            at += 1
            if n < most { return n }
            while true { let c = Int(b[at]); at += 1; n += (c & 127) << by; by += 7; if c < 128 { return n } }
        }
        func text() -> String {
            let short = b[at] & 128 != 0, n = number(7), s = b[at..<(at + n)]
            at += n
            if !short { return String(decoding: s, as: UTF8.self) }
            var code = 1, out: [UInt8] = []
            for c in s { for i in (0..<8).reversed() { code = code << 1 | Int(c >> UInt8(i) & 1); if let d = codes[code] { out.append(d); code = 1 } } }
            return String(decoding: out, as: UTF8.self)
        }
        func one(_ i: Int, _ t: [(String, String)]) -> (String, String) { i <= 61 ? known[i - 1] : t[i - 62] }
        while at < b.count {
            let c = b[at]
            if c & 128 != 0 { out.append(one(number(7), table)) }
            else if c & 224 == 32 { _ = number(5) }
            else { let keep = c & 64 != 0, i = number(keep ? 6 : 4), name = i == 0 ? text() : one(i, table).0, f = (name, text()); out.append(f); if keep { table.insert(f, at: 0) } }
        }
        return out
    }
}
