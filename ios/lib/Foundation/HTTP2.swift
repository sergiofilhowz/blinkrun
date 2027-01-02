// HTTP/2 (RFC 9113): many requests at once over one connection, each in a lane of its own.
//
// Whoever wants something sent writes it himself. What comes may be for anybody, so one stack reads it all and wakes who it is for; it
// waits in the scheduler with the others, and ends with the connection.

/// The fields that went before, which both ends remember, and how a head is written with them (HPACK, RFC 7541).
struct PackedHeads {
    typealias Field = (name: String, value: String)
    /// The oldest first
    private var kept: [Field] = [], size = 0, most = 4096, says = false
    private static let known: [Field] = [(":authority", ""), (":method", "GET"), (":method", "POST"), (":path", "/"), (":path", "/index.html"), (":scheme", "http"), (":scheme", "https")] + ["200", "204", "206", "304", "400", "404", "500"].map { (":status", $0) } + [("accept-charset", ""), ("accept-encoding", "gzip, deflate")]
        + "accept-language accept-ranges accept access-control-allow-origin age allow authorization cache-control content-disposition content-encoding content-language content-length content-location content-range content-type cookie date etag expect expires from host if-match if-modified-since if-none-match if-range if-unmodified-since last-modified link location max-forwards proxy-authenticate proxy-authorization range referer refresh retry-after server set-cookie strict-transport-security transfer-encoding user-agent vary via www-authenticate".split(separator: " ").map { (String($0), "") }
    private static let places: [String: Int] = { var all: [String: Int] = [:]; for (i, f) in known.enumerated() where all[f.name] == nil { all[f.name] = i + 1 }; return all }()

    private subscript(i: Int) -> Field? { i < 1 ? nil : i <= 61 ? PackedHeads.known[i - 1] : i - 61 <= kept.count ? kept[kept.count - (i - 61)] : nil }
    private mutating func fit(_ n: Int) { var i = 0; while size > n { size -= PackedHeads.weight(kept[i]); i += 1 }; if i > 0 { kept.removeFirst(i) } }
    private static func weight(_ f: Field) -> Int { f.name.utf8.count + f.value.utf8.count + 32 }
    private mutating func keep(_ f: Field) {
        let n = PackedHeads.weight(f)
        fit(max(0, most - n))
        if n <= most { kept.append(f); size += n }
    }
    /// The other end remembers no more than this.
    mutating func limit(_ n: Int) { let n = min(n, 4096); if n != most { most = n; fit(n); says = true } }

    // MARK: Writing

    mutating func pack(_ all: [Field]) -> [UInt8] {
        var out: [UInt8] = []
        if says { PackedHeads.number(most, 5, 32, &out); says = false }
        for f in all {
            let place = PackedHeads.places[f.name] ?? 0
            if place > 0, let i = (place..<min(place + 7, 62)).first(where: { PackedHeads.known[$0 - 1] == f }) { PackedHeads.number(i, 7, 128, &out); continue }
            if let i = kept.lastIndex(where: { $0 == f }) { PackedHeads.number(61 + kept.count - i, 7, 128, &out); continue }
            let name = place > 0 ? place : kept.lastIndex { $0.name == f.name }.map { 61 + kept.count - $0 } ?? 0
            // Nobody on the way is to remember a secret, and what is another each time isn't worth it.
            let secret = f.name == "authorization", once = secret || f.name == ":path" || f.name == "content-length"
            PackedHeads.number(name, once ? 4 : 6, secret ? 16 : once ? 0 : 64, &out)
            if name == 0 { PackedHeads.text(f.name, &out) }
            PackedHeads.text(f.value, &out)
            if !once { keep(f) }
        }
        return out
    }
    private static func number(_ n: Int, _ bits: Int, _ first: UInt8, _ out: inout [UInt8]) {
        let top = 1 << bits - 1
        if n < top { out.append(first | UInt8(n)); return }
        out.append(first | UInt8(top))
        var n = n - top
        while n > 127 { out.append(UInt8(n & 127 | 128)); n >>= 7 }
        out.append(UInt8(n))
    }
    private static func text(_ s: String, _ out: inout [UInt8]) {
        let b = Array(s.utf8), n = (b.reduce(0) { $0 + code.sizes[Int($1)] } + 7) / 8
        if n >= b.count { number(b.count, 7, 0, &out); out += b; return }
        number(n, 7, 128, &out)
        var held = 0, bits = 0
        for c in b {
            let k = code.sizes[Int(c)]
            (held, bits) = (held << k | code.codes[Int(c)], bits + k)
            while bits >= 8 { bits -= 8; out.append(UInt8(truncatingIfNeeded: held >> bits)) }
            held &= 1 << bits - 1
        }
        if bits > 0 { out.append(UInt8(truncatingIfNeeded: held << (8 - bits) | (1 << (8 - bits) - 1))) }
    }

    // MARK: Reading

    /// What a head says; nil when it can't be: then nothing that comes after can be read either.
    mutating func unpack(_ b: [UInt8]) -> [Field]? {
        var at = 0, out: [Field] = []
        func number(_ bits: Int) -> Int? {
            let top = 1 << bits - 1
            var n = Int(b[at]) & top, by = 0
            at += 1
            if n < top { return n }
            while at < b.count, by < 28 { let c = Int(b[at]); at += 1; n += (c & 127) << by; by += 7; if c < 128 { return n } }
            return nil
        }
        func text() -> String? {
            guard at < b.count else { return nil }
            let short = b[at] & 128 != 0
            guard let n = number(7), n <= b.count - at else { return nil }
            defer { at += n }
            return short ? PackedHeads.long(b[at..<(at + n)]) : String(decoding: b[at..<(at + n)], as: UTF8.self)
        }
        while at < b.count {
            let c = b[at]
            if c & 128 != 0 {
                guard let i = number(7), let f = self[i] else { return nil }
                out.append(f)
            } else if c & 224 == 32 {
                guard out.isEmpty, let n = number(5), n <= 4096 else { return nil }
                most = n
                fit(n)
            } else {
                let stays = c & 64 != 0
                guard let i = number(stays ? 6 : 4), let name = i == 0 ? text() : self[i]?.name, let value = text() else { return nil }
                out.append((name, value))
                if stays { keep((name, value)) }
            }
        }
        return out
    }
    /// The code of Huffman's that texts are made shorter with. How many bits each byte has says it all: those of one length follow each other.
    private static let code: (sizes: [Int], codes: [Int], first: [Int], from: [Int], order: [UInt8]) = {
        let sizes = "isxxxxxxxtzxxzxxxxxxxxzxxxxxxxxxbffhibdgffdgdbbbaaabbbbbbbcdkbhfibccccccccccccccccccccccdcdioijbkabababbbaccbbbabcbaabccccckgjixprpprrrsrssssststrtstssssqrsrsstrqprrssqsrrtqrssqqrqsrssprrrsrrsvvporsruvvvwwvtuoqvwwvwtqqvvxwwwptpqrqqsrruuttvsvwvvwwwwwxwwwwwv".utf8.map { Int($0) - 92 }
        var codes = [Int](repeating: 0, count: 256), first = [Int](repeating: 0, count: 32), from = first, order: [UInt8] = [], next = 0
        for n in 1...30 {
            next <<= 1
            (first[n], from[n]) = (next, order.count)
            for s in 0..<256 where sizes[s] == n { codes[s] = next; order.append(UInt8(s)); next += 1 }
        }
        from[31] = order.count
        return (sizes, codes, first, from, order)
    }()
    private static func long(_ b: ArraySlice<UInt8>) -> String? {
        let code = code
        var out: [UInt8] = [], held = 0, bits = 0
        out.reserveCapacity(b.count * 8 / 5)
        for c in b {
            for i in 0..<8 {
                held = held << 1 | Int(c >> UInt8(7 - i) & 1)
                bits += 1
                if bits > 30 { return nil }
                let k = held - code.first[bits]
                if k >= 0, k < code.from[bits + 1] - code.from[bits] { out.append(code.order[code.from[bits] + k]); (held, bits) = (0, 0) }
            }
        }
        // What is left over is the beginning of a code that stands for nothing: ones, and fewer than eight.
        return bits < 8 && held == 1 << bits - 1 ? String(decoding: out, as: UTF8.self) : nil
    }
}

/// One request's part of such a connection: to who uses it, a connection like any other.
final class Lane: Link {
    let id: Int, shared: Shared, stack = _currentStack()
    /// Heads that came and nobody has read: a status, the fields, and how much came for them
    private var heads: [(Int, [(String, String)], Int)] = []
    private var had: [UInt8] = [], eaten = 0
    /// Whether the other end has said all of it, or why it never will: a number of the protocol's. `isRefused`: it was never looked at.
    fileprivate(set) var ended = false, wrong: Int?, isRefused = false, isGone = false
    /// The connection ended, and nobody said why.
    static let cut = -1
    /// How much may be sent, and how much is still to be, where that is known
    fileprivate var window: Int
    var left: Int?
    private var closed = false, hasHead = false, came = 0, said: Int?, bare = false
    /// What frames took besides what is in them
    private(set) var around = (sent: 0, came: 0)

    fileprivate init(_ s: Shared, _ n: Int) {
        (shared, id, window) = (s, n, s.first)
        super.init(s.key, -1)
        (own, peer) = (s.link.own, s.link.peer)
    }
    override var lane: Lane? { self }
    override var carrier: Link { shared.link }
    override var count: Int { had.count }
    override var owes: Bool { false }
    override var isEnded: Bool { ended }
    override func fill() -> Int { !had.isEmpty ? had.count : ended ? 0 : wrong != nil ? -5 : -35 }
    override func piece(_ n: Int) -> [UInt8] {
        var all: [UInt8] = []
        if n == had.count { swap(&all, &had) } else { all = Array(had[..<n]); had.removeFirst(n) }
        eaten += n
        if !ended, eaten >= Shared.room / 2 { shared.grant(id, eaten); eaten = 0 }
        return all
    }
    /// Whether what somebody waits for is there: something to read (1), or room to send (4)
    func may(_ events: UInt16) -> UInt16 {
        let over = wrong != nil || isOver, reads = !had.isEmpty || !heads.isEmpty || ended || over, gives = over || window > 0 && shared.window > 0 && !shared.isFull
        return events & ((reads ? 1 : 0) | (gives ? 4 : 0))
    }
    var isOver: Bool { ended && closed }

    func ask(_ fields: [(String, String)], ends: Bool, bare: Bool) -> Int {
        self.bare = bare
        closed = ends
        return shared.say(1, 4 | (ends ? 1 : 0), id, shared.pack(fields))
    }
    override func give(_ at: UnsafeRawPointer, _ n: Int) -> Int {
        if wrong != nil || closed { return -32 }
        let n = min(n, window, shared.window, 1 << 17)
        if n <= 0 || shared.isFull { return -35 }
        window -= n
        shared.window -= n
        left = left.map { $0 - n }
        closed = left == 0
        around.sent += shared.say(id, UnsafeRawBufferPointer(start: at, count: n), ends: closed) - n
        return n
    }
    /// All was sent, where nobody knew how much it would be.
    func endSending() { if !closed, wrong == nil { closed = true; around.sent += shared.say(0, 1, id, []) } }
    /// What the next head says of how it went
    var coming: Int? { heads.first?.0 }
    func head() -> (Int, [(String, String)], Int)? { heads.isEmpty ? nil : heads.removeFirst() }
    /// Nobody wants more of it.
    override func close() { if !isGone { isGone = true; if wrong == nil, !isOver { _ = shared.say(3, 0, id, Shared.four(ended ? 0 : 8)) }; shared.left(self) } }

    // MARK: What the other end says

    /// What it said makes no sense: it hears so.
    private func refuse() { wrong = 1; _ = shared.say(3, 0, id, Shared.four(1)); _wake(stack) }
    fileprivate func heard(_ fields: [(name: String, value: String)], _ n: Int, ends: Bool) {
        if wrong != nil || ended { return }
        let own = fields.prefix { $0.name.hasPrefix(":") }, rest = fields[own.count...]
        let odd = rest.contains { f in f.name.utf8.contains { $0 == 58 || $0 >= 65 && $0 <= 90 } || ["connection", "keep-alive", "proxy-connection", "transfer-encoding", "upgrade"].contains(f.name) }
        if hasHead {
            // What comes after the body is heard by nobody.
            if odd || !own.isEmpty || !ends { return refuse() }
            return end()
        }
        guard !odd, own.count == 1, own[0].name == ":status", own[0].value.utf8.count == 3, let status = Int(own[0].value), status >= 100, status != 101, status >= 200 || !ends else { return refuse() }
        heads.append((status, rest.map { ($0.name, $0.value) }, n))
        if status >= 200 {
            hasHead = true
            bare = bare || status == 204 || status == 304
            said = bare ? nil : rest.first { $0.name == "content-length" }.flatMap { Int($0.value) }
            if ends { return end() }
        }
        _wake(stack)
    }
    fileprivate func heard(_ b: UnsafeRawBufferPointer, _ whole: Int, ends: Bool) {
        if wrong != nil || ended { return }
        around.came += whole + 9 - b.count
        eaten += whole - b.count
        came += b.count
        if !hasHead || bare && !b.isEmpty || came > said ?? .max { return refuse() }
        had += b
        if ends { return end() }
        _wake(stack)
    }
    private func end() { if let said, came != said { return refuse() }; ended = true; _wake(stack) }
    /// It ends here, for a reason of the protocol's.
    fileprivate func fail(_ why: Int, refused: Bool = false) {
        if wrong != nil || ended && closed { return }
        // All was said, and the rest of the question isn't wanted any more; or what there is was all.
        if why == 0, hasHead { (ended, closed) = (true, true) } else if !ended { (wrong, isRefused) = (why, refused) } else { closed = true }
        _wake(stack)
    }
}

/// A connection that many requests share.
final class Shared {
    let link: Link, key: String
    private var lanes: [Int: Lane] = [:], next = 1, most = Int.max
    /// How much all may send together, and each at first; how much each may be sent, and all together
    fileprivate var window = 65535, first = 65535
    static let room = 4 << 20
    private static let all = 10 << 20
    private var eaten = 0, mine = PackedHeads(), theirs = PackedHeads(), out: [UInt8] = [], stack = 0
    /// A head that comes in parts: whose it is, whether it is the last of it, and what there is of it
    private var part: (id: Int, ends: Bool, b: [UInt8])?
    /// Nobody may ask anything more over it, or it is over altogether.
    private(set) var isLeaving = false, isOver = false
    private var why = 0
    private final class Place { let stack: Int, priority: Float; var called = false; init(_ s: Int, _ p: Float) { (stack, priority) = (s, p) } }
    private var line: [Place] = []
    var idle: UInt64 = 0, rested: ((Shared) -> Void)?

    init(_ l: Link) {
        (link, key) = (l, l.key)
        // Nothing unasked for, 4 MB for each and 10 more for all, a hundred at once, and no priorities of the old kind: as Apple's.
        put(Array("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n".utf8) + Shared.frame(4, 0, 0, [0, 2, 0, 0, 0, 0, 0, 4, 0, 64, 0, 0, 0, 3, 0, 0, 0, 100, 0, 9, 0, 0, 0, 1]) + Shared.frame(8, 0, 0, Shared.four(Shared.all)))
        stack = _spawn { [self] in read() }
    }
    static func four(_ n: Int) -> [UInt8] { [UInt8(truncatingIfNeeded: n >> 24), UInt8(truncatingIfNeeded: n >> 16), UInt8(truncatingIfNeeded: n >> 8), UInt8(truncatingIfNeeded: n)] }
    private static func head(_ n: Int, _ kind: UInt8, _ flags: UInt8, _ id: Int) -> [UInt8] { four(n << 8 | Int(kind)) + [flags] + four(id) }
    private static func frame(_ kind: UInt8, _ flags: UInt8, _ id: Int, _ b: [UInt8]) -> [UInt8] { head(b.count, kind, flags, id) + b }

    // MARK: Lanes

    var isIdle: Bool { lanes.isEmpty && line.isEmpty }
    /// A lane for who asks; waits while there are as many as may be. Nil: there will be none here.
    func open(_ priority: Float, _ wait: () throws -> Void) throws -> Lane? {
        while !isLeaving, !isOver {
            if lanes.count < most, next < 1 << 31 - 1 {
                let l = Lane(self, next)
                next += 2
                lanes[l.id] = l
                return l
            }
            let me = Place(_currentStack(), priority)
            line.append(me)
            do { while !me.called { try wait() } } catch {
                line.removeAll { $0 === me }
                if me.called { callNext() }
                throw error
            }
        }
        return nil
    }
    private func callNext() {
        guard !line.isEmpty else { return }
        var best = 0
        for i in line.indices where line[i].priority > line[best].priority { best = i }
        let one = line.remove(at: best)
        one.called = true
        _wake(one.stack)
    }
    fileprivate func left(_ l: Lane) {
        lanes[l.id] = nil
        callNext()
        if isIdle { idle = _now(0); if isLeaving { close() } else { rested?(self) } }
    }
    /// New ones go elsewhere; it ends with the last that is here.
    func leave() {
        isLeaving = true
        while !line.isEmpty { callNext() }
        if lanes.isEmpty { close() }
    }
    func close() { if !isOver { end(0, tell: true) } }
    /// It is over: the other end hears why, and so does everybody here.
    private func end(_ code: Int, tell: Bool) {
        if isOver { return }
        if tell { put(Shared.frame(7, 0, 0, Shared.four(0) + Shared.four(code))) }
        (isOver, isLeaving) = (true, true)
        let all = lanes.values
        for l in all { l.fail(code == 0 ? Lane.cut : code) }
        while !line.isEmpty { callNext() }
        link.close()
        _wake(stack)
    }

    // MARK: Saying

    /// Whether the socket hasn't taken all that it was given
    var isFull: Bool { !out.isEmpty || link.owes }
    private func put(_ b: [UInt8]) {
        if isOver { return }
        if out.isEmpty, !link.owes {
            let n = b.withUnsafeBytes { link.give($0.baseAddress!, $0.count) }
            if n == b.count { if link.owes { _wake(stack) }; return }
            out = n > 0 ? Array(b[n...]) : b
        } else { out += b }
        _wake(stack)
    }
    fileprivate func pack(_ f: [(String, String)]) -> [UInt8] { mine.pack(f.map { (name: $0.0, value: $0.1) }) }
    /// Says one thing: how much that took.
    fileprivate func say(_ kind: UInt8, _ flags: UInt8, _ id: Int, _ b: [UInt8]) -> Int {
        if b.count <= 16384 { put(Shared.frame(kind, flags, id, b)); return b.count + 9 }
        // A head that is too long for one goes in parts, with nothing between them.
        var all = Shared.frame(kind, flags & ~4, id, Array(b[..<16384])), at = 16384
        while at < b.count { let n = min(16384, b.count - at); all += Shared.frame(9, at + n == b.count ? 4 : 0, id, Array(b[at..<(at + n)])); at += n }
        put(all)
        return all.count
    }
    fileprivate func say(_ id: Int, _ b: UnsafeRawBufferPointer, ends: Bool) -> Int {
        var all: [UInt8] = [], at = 0
        all.reserveCapacity(b.count + (b.count / 16384 + 1) * 9)
        while at < b.count {
            let n = min(16384, b.count - at)
            all += Shared.head(n, 0, ends && at + n == b.count ? 1 : 0, id)
            all += UnsafeRawBufferPointer(rebasing: b[at..<(at + n)])
            at += n
        }
        put(all)
        return all.count
    }
    fileprivate func grant(_ id: Int, _ n: Int) { put(Shared.frame(8, 0, id, Shared.four(n))) }
    /// Sends what is still to go. False: it can't.
    private func flush() -> Bool {
        if let s = link.secure { let n = s.flush(); if n != 0 { return n == -35 } }
        if out.isEmpty { return true }
        let n = out.withUnsafeBytes { link.give($0.baseAddress!, $0.count) }
        if n < 0 { return n == -35 }
        out.removeFirst(n)
        if !isFull { callSenders() }
        return true
    }
    private func callSenders() { for l in lanes.values where l.left != 0 { _wake(l.stack) } }

    // MARK: Hearing

    private func read() {
        while !isOver {
            while !isOver, let n = frame() { if !isOver { link.drop(n) } }
            if isOver { break }
            let n = link.fill()
            if n > 0 { continue }
            if n != -35 { end(why, tell: false); break }
            // Nobody waits for it: it needs no memory.
            if lanes.isEmpty, link.count == 0 { link.rest() }
            let full = isFull
            _ = _waitFiles([(link.file, full ? 5 : 1)], until: .max)
            if full, !isOver { if !flush() { end(why, tell: false) } else if !isFull { callSenders() } }
        }
    }
    private static func number(_ b: UnsafeRawBufferPointer, _ at: Int, _ n: Int) -> Int { var v = 0; for i in at..<(at + n) { v = v << 8 | Int(b[i]) }; return v }
    /// Reads one frame, when all of it is here: how long it was.
    private func frame() -> Int? {
        let b = link.bytes
        guard b.count >= 9 else { return nil }
        let n = Shared.number(b, 0, 3), kind = b[3], flags = b[4], id = Shared.number(b, 5, 4) & 0x7FFF_FFFF
        if n > 16384 { end(6, tell: true); return nil }
        guard b.count >= 9 + n else { return nil }
        if let code = heard(kind, flags, id, UnsafeRawBufferPointer(rebasing: b[9..<(9 + n)])) { end(code, tell: true); return nil }
        return 9 + n
    }
    /// What a frame says; gives a number of the protocol's when nobody may say that.
    private func heard(_ kind: UInt8, _ flags: UInt8, _ id: Int, _ b: UnsafeRawBufferPointer) -> Int? {
        let n = b.count
        if let p = part, kind != 9 || id != p.id { return 1 }
        /// Without what was put around it to hide how long it is
        func inside(_ from: Int) -> UnsafeRawBufferPointer? {
            let extra = flags & 8 != 0 ? 1 : 0, at = extra + from
            guard n >= at else { return nil }
            let after = extra == 1 ? Int(b[0]) : 0
            return n - at >= after ? UnsafeRawBufferPointer(rebasing: b[at..<(n - after)]) : nil
        }
        switch kind {
        case 0:
            guard id & 1 == 1, id < next, let d = inside(0) else { return 1 }
            eaten += n
            if eaten >= Shared.all / 2 { grant(0, eaten); eaten = 0 }
            lanes[id]?.heard(d, n, ends: flags & 1 != 0)
        case 1:
            guard id & 1 == 1, id < next, let h = inside(flags & 32 != 0 ? 5 : 0) else { return 1 }
            part = (id, flags & 1 != 0, Array(h))
            if flags & 4 != 0 { return whole() }
        case 9:
            guard part != nil else { return 1 }
            part!.b += b
            if part!.b.count > 1 << 20 { return 11 }
            if flags & 4 != 0 { return whole() }
        case 2: if n != 5 { return 6 }
        case 3:
            guard id & 1 == 1, id < next else { return 1 }
            if n != 4 { return 6 }
            let why = Shared.number(b, 0, 4)
            lanes[id]?.fail(why, refused: why == 7)
        case 4:
            if id != 0 { return 1 }
            if flags & 1 != 0 { return n == 0 ? nil : 6 }
            if n % 6 != 0 { return 6 }
            for at in stride(from: 0, to: n, by: 6) {
                let v = Shared.number(b, at + 2, 4)
                switch Shared.number(b, at, 2) {
                case 1: mine.limit(v)
                case 3: most = v; for _ in 0..<max(0, min(line.count, most - lanes.count)) { callNext() }
                case 4:
                    if v > 0x7FFF_FFFF { return 3 }
                    for l in lanes.values { l.window += v - first }
                    first = v
                    callSenders()
                default: break
                }
            }
            put(Shared.frame(4, 1, 0, []))
        case 5: return 1
        case 6:
            if id != 0 { return 1 }
            if n != 8 { return 6 }
            if flags & 1 == 0 { put(Shared.frame(6, 1, 0, Array(b))) }
        case 7:
            if id != 0 { return 1 }
            if n < 8 { return 6 }
            let last = Shared.number(b, 0, 4) & 0x7FFF_FFFF
            why = Shared.number(b, 4, 4)
            for l in lanes.values where l.id > last { l.fail(7, refused: true) }
            isLeaving = true
            while !line.isEmpty { callNext() }
            if lanes.isEmpty { close() }
        case 8:
            if n != 4 { return 6 }
            let more = Shared.number(b, 0, 4) & 0x7FFF_FFFF
            if id == 0 {
                if more == 0 { return 1 }
                window += more
                if window > 0x7FFF_FFFF { return 3 }
                callSenders()
            } else if let l = lanes[id] {
                if more == 0 { l.fail(1); return nil }
                l.window += more
                if l.window > 0x7FFF_FFFF { return 3 }
                _wake(l.stack)
            }
        default: break
        }
        return nil
    }
    private func whole() -> Int? {
        let p = part!
        part = nil
        guard let f = theirs.unpack(p.b) else { return 9 }
        lanes[p.id]?.heard(f, p.b.count + 9, ends: p.ends)
        return nil
    }
}
