// Sockets, over the kernel's own calls. None of them ever holds up the process: whoever waits for one leaves their stack. What fails
// gives a negative number, -errno, with the numbers that Apple's systems have.

/// Where a socket is, as the kernel is told it: `struct sockaddr_in`, `sockaddr_in6` or `sockaddr_un`, with Linux's families.
public struct _Address: Hashable, Sendable {
    public var raw: [UInt8]
    public init(raw: [UInt8]) { self.raw = raw }
    public init(v4 a: [UInt8], port: UInt16 = 0) { raw = [2, 0, UInt8(port >> 8), UInt8(port & 255)] + a + [0, 0, 0, 0, 0, 0, 0, 0] }
    public init(v6 a: [UInt8], port: UInt16 = 0, scope: UInt32 = 0) {
        raw = [10, 0, UInt8(port >> 8), UInt8(port & 255), 0, 0, 0, 0] + a + (0..<4).map { UInt8(truncatingIfNeeded: scope >> UInt32($0 * 8)) }
    }
    public var family: Int { return raw.count < 2 ? 0 : Int(raw[0]) }
    public var isV6: Bool { return family == 10 }
    public var port: UInt16 {
        get { return family == 1 || raw.count < 4 ? 0 : UInt16(raw[2]) << 8 | UInt16(raw[3]) }
        set { raw[2] = UInt8(newValue >> 8); raw[3] = UInt8(newValue & 255) }
    }
    /// Its bytes, without port or zone
    public var host: [UInt8] { return isV6 ? Array(raw[8..<24]) : family == 2 ? Array(raw[4..<8]) : [] }
    public var scope: UInt32 { return isV6 ? (0..<4).reduce(0) { $0 | UInt32(raw[24 + $1]) << UInt32($1 * 8) } : 0 }
    public var isLoopback: Bool { return isV6 ? host == [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1] : raw[4] == 127 }
    public var text: String {
        guard isV6 else { return host.map { "\($0)" }.joined(separator: ".") }
        let all = host, parts = (0..<8).map { Int(all[$0 * 2]) << 8 | Int(all[$0 * 2 + 1]) }
        // The longest run of zeros, of two at least, goes; the first of those of one length.
        var best = 0, length = 1, at = 0
        while at < 8 {
            var end = at
            while end < 8, parts[end] == 0 { end += 1 }
            if end - at > length { (best, length) = (at, end - at) }
            at = max(end, at + 1)
        }
        let zone = scope == 0 ? "" : "%\(scope)"
        // Those with one of IPv4 within show it.
        if best == 0, length == 6 { return "::" + all[12...].map { "\($0)" }.joined(separator: ".") + zone }
        if all[..<12] == [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255] { return "::ffff:" + all[12...].map { "\($0)" }.joined(separator: ".") + zone }
        func hex(_ r: Range<Int>) -> String { return parts[r].map { String($0, radix: 16) }.joined(separator: ":") }
        return (length < 2 ? hex(0..<8) : hex(0..<best) + "::" + hex((best + length)..<8)) + zone
    }
    /// What is written as an address, `127.0.0.1` or `fe80::1%2`; nil for a name.
    public init?(_ text: String, port: UInt16 = 0) {
        if let four = _Address.four(text) { self.init(v4: four, port: port); return }
        let cut = text.split(separator: "%", maxSplits: 1, omittingEmptySubsequences: false), body = cut[0]
        guard body.contains(":") else { return nil }
        var scope: UInt32 = 0
        if cut.count == 2 { guard let n = UInt32(cut[1]) ?? _Address.zone(String(cut[1])) else { return nil }; scope = n }
        func words(_ s: Substring) -> [UInt8]? {
            if s.isEmpty { return [] }
            var out: [UInt8] = []
            let all = s.split(separator: ":", omittingEmptySubsequences: false)
            for (i, w) in all.enumerated() {
                if i == all.count - 1, w.contains(".") { guard let four = _Address.four(String(w)) else { return nil }; out += four; continue }
                guard !w.isEmpty, w.utf8.count <= 4, !w.hasPrefix("+"), !w.hasPrefix("-"), let n = UInt16(w, radix: 16) else { return nil }
                out += [UInt8(n >> 8), UInt8(n & 255)]
            }
            return out
        }
        var at = body.startIndex, gap: String.Index?
        while at < body.endIndex {
            let next = body.index(after: at)
            if body[at] == ":", next < body.endIndex, body[next] == ":" { gap = at; break }
            at = next
        }
        if let gap {
            guard let a = words(body[..<gap]), let b = words(body[body.index(gap, offsetBy: 2)...]), a.count + b.count <= 14 else { return nil }
            self.init(v6: a + [UInt8](repeating: 0, count: 16 - a.count - b.count) + b, port: port, scope: scope)
        } else {
            guard let a = words(body), a.count == 16 else { return nil }
            self.init(v6: a, port: port, scope: scope)
        }
    }
    private static func four(_ s: String) -> [UInt8]? {
        let all = s.split(separator: ".", omittingEmptySubsequences: false)
        guard all.count == 4 else { return nil }
        var out: [UInt8] = []
        for p in all { guard p.utf8.count <= 3, p.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }), let n = UInt8(p) else { return nil }; out.append(n) }
        return out
    }
    /// The number of an interface by its name
    static func zone(_ name: String) -> UInt32? {
        let n = _interfaceIndex(name)
        return n == 0 ? nil : n
    }
}
/// A small file of the system's, or nil if there is none.
public func _wholeFile(_ path: String) -> [UInt8]? {
    let f = _native_open(path, 0o2000000, 0)
    guard f >= 0 else { return nil }
    defer { _ = _native_close(f) }
    var out: [UInt8] = [], piece = [UInt8](repeating: 0, count: 4096)
    while true {
        let n = _native_read(f, &piece, 4096)
        if n <= 0 { return out }
        out += piece[..<n]
    }
}

/// One that never blocks and that no other program gets. `kind`: 1 a stream, 2 datagrams. The numbers are Linux's.
public func _socket(_ family: Int, _ kind: Int, _ protocol: Int = 0) -> Int32 { return Int32(system(41, family, kind | 0o2004000, `protocol`)) }
public func _socketPair(_ family: Int, _ kind: Int) -> (Int32, Int32)? {
    var two: [Int32] = [0, 0]
    let r = two.withUnsafeMutableBytes { system(53, family, kind | 0o2004000, 0, Int(bitPattern: $0.baseAddress!)) }
    return r < 0 ? nil : (two[0], two[1])
}
private func at(_ a: _Address, _ call: (Int, Int) -> Int) -> Int { return a.raw.withUnsafeBytes { call(Int(bitPattern: $0.baseAddress), $0.count) } }
public func _bind(_ s: Int32, _ a: _Address) -> Int32 { return Int32(at(a) { system(49, Int(s), $0, $1) }) }
public func _listen(_ s: Int32, _ most: Int32) -> Int32 { return Int32(system(50, Int(s), Int(most))) }
/// -36, EINPROGRESS: it is told by `_waitFile(s, 4)` and `_problem(s)`.
public func _beginConnect(_ s: Int32, _ a: _Address) -> Int32 { return Int32(at(a) { system(42, Int(s), $0, $1) }) }
private func whose(_ call: (Int, Int) -> Int) -> (Int, _Address) {
    var room = [UInt8](repeating: 0, count: 128), size: Int32 = 128
    let r = room.withUnsafeMutableBytes { b in withUnsafeMutablePointer(to: &size) { call(Int(bitPattern: b.baseAddress!), Int(bitPattern: $0)) } }
    return (r, _Address(raw: Array(room[..<max(0, min(128, Int(size)))])))
}
/// The next that connects, or -35 when nobody has.
public func _accept(_ s: Int32) -> (file: Int32, from: _Address) { let (r, a) = whose { system(288, Int(s), $0, $1, 0o2004000) }; return (Int32(r), a) }
public func _ownAddress(_ s: Int32) -> _Address? { let (r, a) = whose { system(51, Int(s), $0, $1) }; return r < 0 ? nil : a }
public func _peerAddress(_ s: Int32) -> _Address? { let (r, a) = whose { system(52, Int(s), $0, $1) }; return r < 0 ? nil : a }
/// 1 nothing more comes, 2 nothing more goes: `how` is 0, 1 or 2 for both.
public func _shutdown(_ s: Int32, _ how: Int32) -> Int32 { return Int32(system(48, Int(s), Int(how))) }
/// Who has gone doesn't end the process with a signal.
private let quietly = 0x4000
public func _send(_ s: Int32, _ from: UnsafeRawPointer, _ count: Int, _ flags: Int = 0, to: _Address? = nil) -> Int {
    guard let to else { return apple(_ask(44, Int(s), Int(bitPattern: from), count, flags | quietly, 0, 0, 0)) }
    return at(to) { apple(_ask(44, Int(s), Int(bitPattern: from), count, flags | quietly, $0, $1, 0)) }
}
/// 0: the other side has ended.
public func _receive(_ s: Int32, _ into: UnsafeMutableRawPointer, _ count: Int, _ flags: Int = 0) -> Int { return apple(_ask(45, Int(s), Int(bitPattern: into), count, flags, 0, 0, 0)) }
public func _receiveFrom(_ s: Int32, _ into: UnsafeMutableRawPointer, _ count: Int, _ flags: Int = 0) -> (Int, _Address) {
    return whose { apple(_ask(45, Int(s), Int(bitPattern: into), count, flags, $0, $1, 0)) }
}
public func _setOption(_ s: Int32, _ level: Int, _ name: Int, _ value: UnsafeRawPointer, _ size: Int) -> Int32 { return Int32(system(54, Int(s), level, name, Int(bitPattern: value), size)) }
public func _setOption(_ s: Int32, _ level: Int, _ name: Int, _ value: Int32) -> Int32 { var v = value; return withUnsafeMutablePointer(to: &v) { _setOption(s, level, name, UnsafeRawPointer($0), 4) } }
public func _option(_ s: Int32, _ level: Int, _ name: Int, _ value: UnsafeMutableRawPointer, _ size: UnsafeMutablePointer<UInt32>) -> Int32 {
    return Int32(system(55, Int(s), level, name, Int(bitPattern: value), Int(bitPattern: size)))
}
/// What went wrong with a socket since it was last asked, or 0
public func _problem(_ s: Int32) -> Int32 {
    var e: Int32 = 0, n: UInt32 = 4
    let r = withUnsafeMutablePointer(to: &e) { a in withUnsafeMutablePointer(to: &n) { _option(s, 1, 4, UnsafeMutableRawPointer(a), $0) } }
    return r < 0 ? -r : Int32(-apple(-Int(e)))
}
/// What is there for each file now, as `poll` has it.
public func _look(_ files: [(file: Int32, events: UInt16)]) -> [UInt16] {
    var all: [UInt64] = files.map { UInt64(UInt32(bitPattern: $0.file)) | UInt64($0.events) << 32 }
    let r = all.withUnsafeMutableBytes { system(7, Int(bitPattern: $0.baseAddress), files.count, 0) }
    return all.map { r <= 0 ? 0 : UInt16($0 >> 48) }
}
public func _nonblocking(_ file: Int32) {
    let was = system(72, Int(file), 3)
    if was >= 0, was & 0o4000 == 0 { _ = system(72, Int(file), 4, was | 0o4000) }
}
public func _pipe() -> (Int32, Int32)? {
    var two: [Int32] = [0, 0]
    return two.withUnsafeMutableBytes { system(293, Int(bitPattern: $0.baseAddress!), 0o2000000) } < 0 ? nil : (two[0], two[1])
}
/// Bytes that nobody can guess
public func _chance(_ into: UnsafeMutableRawPointer, _ count: Int) {
    var at = 0
    while at < count { let n = system(318, Int(bitPattern: into + at), min(count - at, 256), 0); if n > 0 { at += n } }
}
public func _hostName() -> String {
    var all = [UInt8](repeating: 0, count: 390)
    _ = all.withUnsafeMutableBytes { system(63, Int(bitPattern: $0.baseAddress!)) }
    return String(decoding: all[65..<130].prefix { $0 != 0 }, as: UTF8.self)
}
public func _flagsOf(_ file: Int32) -> Int32 { return Int32(system(72, Int(file), 3)) }

/// What the system has counted of a stream: bytes without headers, packets with them, times in seconds.
public struct _Traffic: Sendable {
    public var sent: UInt64 = 0, came: UInt64 = 0, again: UInt64 = 0, packetsOut: UInt64 = 0, packetsIn: UInt64 = 0, disordered: UInt64 = 0
    public var trip = 0.0, varies = 0.0, least = 0.0
    public init() {}
}
public func _traffic(_ s: Int32) -> _Traffic? {
    var b = [UInt64](repeating: 0, count: 32), n: UInt32 = 256
    let r = b.withUnsafeMutableBytes { b in withUnsafeMutablePointer(to: &n) { _option(s, 6, 11, b.baseAddress!, $0) } }
    if r < 0 { return nil }
    // `struct tcp_info`: what an older system doesn't count stays 0.
    return b.withUnsafeBytes { b in
        func small(_ at: Int) -> UInt64 { UInt64(b.load(fromByteOffset: at, as: UInt32.self)) }
        func large(_ at: Int) -> UInt64 { b.load(fromByteOffset: at, as: UInt64.self) }
        func time(_ at: Int) -> Double { let t = small(at); return t == UInt64(UInt32.max) ? 0 : Double(t) / 1e6 }
        var t = _Traffic()
        (t.again, t.came, t.packetsOut, t.packetsIn, t.disordered) = (large(208), large(128), small(136), small(140), small(224) * small(20))
        (t.sent, t.trip, t.varies, t.least) = (large(200) - t.again, time(68), time(72), time(148))
        return t
    }
}
