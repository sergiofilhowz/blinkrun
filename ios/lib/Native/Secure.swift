// A connection that nobody else can read, over one that anybody can: TLS 1.2 and 1.3.
//
// The runtime knows what is to be said (`rt.tls`), and neither reads nor writes: bytes go in and come out of it, and the waiting is the
// stack's that wants them, as for any other socket. So there is no thread for it, no second pair of sockets that everything would go
// through, and nothing at all before the first connection of this kind.

@_native("rt.tls") func _tls(_ what: Int, _ one: Int, _ at: Int, _ count: Int) -> Int

public final class _Secure {
    public enum Phase: Int { case shaking, judging, open, over, failed, signing }
    public enum Key: UInt8 { case p256, p384, p521, rsa }
    private let one: Int
    private var file: Int32
    /// Whether there is something to send that the socket hasn't taken yet
    public private(set) var owes = true
    /// What signs for this side where it has shown a certificate: by the number that TLS has for the way, and nothing where it can't
    public var sign: ((UInt16, [UInt8]) -> [UInt8]?)?
    /// Begins with who is called `name`, and offers what may be spoken inside, the best first; or as the server, with who speaks first, and
    /// then `asks` is for a certificate of the other end, and `needs` is for who goes no further without one.
    public init(_ file: Int32, _ name: String, _ protocols: [String] = [], suites: [UInt16] = [], old: Bool = true, new: Bool = true, serves: Bool = false, asks: Bool = false, needs: Bool = false) {
        self.file = file
        let flags: UInt8 = (old ? 1 : 0) | (new ? 2 : 0) | (serves ? 4 : 0) | (asks ? 8 : 0) | (needs ? 16 : 0)
        let all = [flags, UInt8(suites.count)] + suites.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] } + Array(([name] + protocols).joined(separator: "\0").utf8)
        one = all.withUnsafeBytes { _tls(0, 0, Int(bitPattern: $0.baseAddress), all.count) }
    }
    deinit { _ = _tls(9, one, 0, 0) }
    /// The socket is closed, and its number may be another's: nothing more is read or sent.
    public func leave() { file = -1 }
    private func tell(_ what: Int, _ b: [UInt8]) { _ = b.withUnsafeBytes { _tls(what, one, Int(bitPattern: $0.baseAddress), b.count) } }
    /// Who this side is: its certificates, its own first. It has to be known before the handshake needs it.
    public func show(_ key: Key, _ chain: [[UInt8]]) { tell(11, [key.rawValue] + chain.flatMap { [UInt8($0.count >> 16), UInt8($0.count >> 8 & 255), UInt8($0.count & 255)] + $0 }) }
    /// A key that the other end has too
    public func share(_ name: [UInt8], _ key: [UInt8]) { tell(12, [UInt8(name.count >> 8), UInt8(name.count & 255)] + name + key) }

    private func fact(_ n: Int) -> Int { return _tls(7, one, n, 0) }
    public var phase: Phase { return Phase(rawValue: fact(0))! }
    public var version: UInt16 { return UInt16(fact(1)) }
    public var suite: UInt16 { return UInt16(fact(2)) }
    /// Why it failed, in the numbers of Apple's systems: what the other end's alert is for them, or what was wrong with what came.
    public var problem: Int {
        if phase != .failed { return -9816 }
        let n = fact(3)
        return fact(4) != 0 ? _Secure.heard[n] ?? -9802 : _Secure.found[n] ?? -9838
    }
    private static let heard = [0: -9805, 10: -9819, 20: -9820, 21: -9821, 22: -9822, 30: -9823, 40: -9824, 41: -9825, 42: -9808, 43: -9826, 44: -9827, 45: -9828, 46: -9825, 47: -9830, 48: -9831, 49: -9832, 50: -9833, 51: -9834, 60: -9835, 70: -9836, 71: -9837, 80: -9838, 86: -9860, 90: -9839, 100: -9840, 110: -9800, 111: -9800, 112: -9800, 113: -9800, 114: -9808, 115: -9864, 116: -9829]
    private static let found = [10: -9856, 20: -9846, 22: -9847, 40: -9858, 47: -9830, 50: -9859, 51: -9845, 70: -9836, 80: -9810, 109: -9858, 115: -9864, 116: -9863]
    private func name(_ what: Int) -> [UInt8] {
        let n = _tls(what, one, 0, 0)
        return [UInt8](unsafeUninitializedCapacity: n) { room, count in count = n == 0 ? 0 : _tls(what, one, Int(bitPattern: room.baseAddress), n) }
    }
    /// What is spoken inside, if the other end chose that
    public var `protocol`: String { return String(decoding: name(10), as: UTF8.self) }
    /// The certificates that the other end showed, its own first
    public var certificates: [[UInt8]] { return (0..<fact(5)).map { name(32 + $0) } }
    /// Whether the other end would like one of ours
    public var isAsked: Bool { return fact(6) != 0 }
    /// Whom the other end believes, each as its certificates have it, where it says so as it asks
    public var authorities: [[UInt8]] {
        let all = name(16)
        var out: [[UInt8]] = [], i = 0
        while i + 2 <= all.count { let n = Int(all[i]) << 8 | Int(all[i + 1]); out.append(Array(all[(i + 2)..<min(all.count, i + 2 + n)])); i += 2 + n }
        return out
    }
    /// The ways to sign that the other end said it knows
    public var verifies: [UInt16] { let all = name(17); return stride(from: 0, to: all.count - 1, by: 2).map { UInt16(all[$0]) << 8 | UInt16(all[$0 + 1]) } }
    /// Bytes that only the two ends know (RFC 5705). Nothing before there are keys.
    public func secret(_ label: [UInt8], _ context: [UInt8]?, _ count: Int) -> [UInt8]? {
        var room = [UInt8(label.count >> 8), UInt8(label.count & 255)] + label
        if let context { room += [1, UInt8(context.count >> 8), UInt8(context.count & 255)] + context } else { room += [0, 0, 0] }
        let head = room.count
        room += [UInt8](repeating: 0, count: max(0, count - head))
        let n = room.withUnsafeMutableBytes { _tls(18, one, Int(bitPattern: $0.baseAddress), count) }
        return n == 0 ? nil : Array(room[..<n])
    }
    /// What the client asked for, by name
    public var host: String { return String(decoding: name(15), as: UTF8.self) }

    /// Goes as far as it gets with what has come and what may go: its phase, or what the socket has against it.
    public func shake() -> (Phase, Int) {
        while true {
            let sent = flush()
            if sent < 0, sent != -35 { return (phase, sent) }
            let p = phase
            if p == .signing { tell(14, sign?(UInt16(fact(7)), name(13)) ?? []); owes = true; continue }
            if p != .shaking { return (p, 0) }
            let n = withUnsafeTemporaryAllocation(byteCount: 16384, alignment: 16) { take($0.baseAddress!, 16384) }
            if n <= 0 { return (phase, n) }
        }
    }
    /// What becomes of it when the certificates have been judged, by us or by who was asked
    public func trust(_ good: Bool, asked: Bool = false) { _ = _tls(6, one, good ? 1 : 0, asked ? 1 : 0); owes = true }

    /// Sends what there is to send: 0 when all has gone.
    public func flush() -> Int {
        while owes {
            let n = withUnsafeTemporaryAllocation(byteCount: 32768, alignment: 16) { room in
                let have = _tls(2, one, Int(bitPattern: room.baseAddress!), 32768)
                return have == 0 ? 0 : _send(file, room.baseAddress!, have)
            }
            if n < 0 { return n }
            if n == 0 { owes = false } else { _ = _tls(3, one, 0, n) }
        }
        return 0
    }
    private func take(_ at: UnsafeMutableRawPointer, _ n: Int) -> Int {
        let n = _receive(file, at, n)
        if n > 0 { _ = _tls(1, one, Int(bitPattern: at), n); owes = true }
        return n
    }
    /// What the other end said, as `_receive` gives it: how much, 0 at the end, -35 when there is nothing yet.
    public func read(_ at: UnsafeMutableRawPointer, _ n: Int) -> Int {
        while true {
            var have = 0
            while have < n { let k = _tls(4, one, Int(bitPattern: at) + have, n - have); if k <= 0 { break }; have += k }
            if have > 0 { return have }
            switch phase { case .over: return 0; case .failed: _ = flush(); return -_Secure.broken; default: break }
            // What it is when nobody can read it goes where it will be when somebody can.
            let k = take(at, n)
            if k > 0 { let f = flush(); if f < 0, f != -35 { return f } } else { return k }
        }
    }
    /// Takes up to `n` bytes to send: how many, or -35 while what it took before hasn't gone. They have gone when it owes nothing.
    public func write(_ at: UnsafeRawPointer, _ n: Int) -> Int {
        let f = flush()
        if f < 0 { return f }
        if phase == .failed { return -_Secure.broken }
        let n = min(n, 1 << 17)
        _ = _tls(5, one, Int(bitPattern: at), n)
        owes = true
        let g = flush()
        return g < 0 && g != -35 ? g : n
    }
    /// Nothing more comes from here.
    public func close() { guard phase == .open else { return }; _ = _tls(8, one, 0, 0); owes = true; _ = flush() }
    /// What is read or written when what came was no good: no number of the system's
    public static let broken = 9800
}
