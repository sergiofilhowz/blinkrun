// Where a machine is by its name, and the way there: /etc/hosts, then the servers of /etc/resolv.conf, asked for both kinds of
// address at once; then a connection to whichever address answers first, as RFC 8305 has it and Apple's systems do.

/// The numbers are those that `getaddrinfo` has there.
public enum _NameError: Int32, Error { case tryAgain = 2, failed = 4, unknown = 8 }

private struct Asking {
    var servers: [_Address] = [], search: [String] = [], dots = 1, timeout: UInt64 = 5, attempts = 2
    /// The file is read again when it has changed: a laptop goes from net to net.
    private static var last: (stamp: [Int], own: Asking)?
    static var now: Asking {
        let stamp = _native_stat("/etc/resolv.conf", true)
        if let last, last.stamp == stamp { return last.own }
        var a = Asking()
        for line in (_wholeFile("/etc/resolv.conf") ?? []).split(separator: 10) {
            let words = String(decoding: line, as: UTF8.self).split { $0 == " " || $0 == "\t" }.map(String.init)
            guard words.count > 1 else { continue }
            switch words[0] {
            case "nameserver": if a.servers.count < 3, let one = _Address(words[1], port: 53) { a.servers.append(one) }
            case "domain": a.search = [words[1]]
            case "search": a.search = Array(words[1...]).filter { $0 != "." }
            case "options":
                for w in words[1...] {
                    let p = w.split(separator: ":")
                    guard p.count == 2, let n = Int(p[1]) else { continue }
                    if p[0] == "ndots" { a.dots = n } else if p[0] == "timeout" { a.timeout = UInt64(max(1, min(30, n))) } else if p[0] == "attempts" { a.attempts = max(1, min(5, n)) }
                }
            default: break
            }
        }
        if a.servers.isEmpty { a.servers = [_Address(v4: [127, 0, 0, 1], port: 53)] }
        last = (stamp, a)
        return a
    }
}

/// The lines of /etc/hosts, as an address and its names
private func hosts() -> [(_Address, [String])] {
    return (_wholeFile("/etc/hosts") ?? []).split(separator: 10).compactMap { line in
        let words = String(decoding: line.prefix { $0 != 35 }, as: UTF8.self).split { $0 == " " || $0 == "\t" || $0 == "\r" }
        guard words.count > 1, let a = _Address(String(words[0])) else { return nil }
        return (a, words[1...].map { $0.lowercased() })
    }
}

/// Names of the local net (`iPhone.local`) that programs of this machine go by, this one's too
nonisolated(unsafe) public var _localNames: Set<String> = []

public func _addresses(of host: String, v4: Bool = true, v6: Bool = true, until: UInt64 = .max, stopped: () -> Bool = { false }) -> Result<[_Address], _NameError> {
    if let a = _Address(host) { return .success([a]) }
    var name = host.lowercased()
    let whole = name.hasSuffix(".")
    if whole { name.removeLast() }
    if name.isEmpty || name.utf8.count > 253 { return .failure(.unknown) }
    if name == "localhost" || name.hasSuffix(".localhost") {
        return .success((v6 ? [_Address(v6: [UInt8](repeating: 0, count: 15) + [1])] : []) + (v4 ? [_Address(v4: [127, 0, 0, 1])] : []))
    }
    // Nobody has such a name, and nobody is asked for one (RFC 6761).
    if name == "invalid" || name.hasSuffix(".invalid") { return .failure(.unknown) }
    if _localNames.contains(name) { return v4 ? .success([_Address(v4: [127, 0, 0, 1])]) : .failure(.unknown) }
    // Nobody is asked, and what this machine's own list says of its net isn't so for a phone without one.
    if _isOffline { return .failure(.unknown) }
    let known = hosts().filter { $0.1.contains(name) }.map(\.0).filter { $0.isV6 ? v6 : v4 }
    if !known.isEmpty { return .success(inOrder(known)) }
    let asking = Asking.now, types: [Int] = v6 && v4 ? [28, 1] : v6 ? [28] : [1]
    let more = whole ? [] : asking.search.map { name + "." + $0 }
    var worst = _NameError.unknown
    for one in name.utf8.filter({ $0 == 46 }).count >= asking.dots ? [name] + more : more + [name] {
        switch ask(one, types, asking, until, stopped) {
        case .success(let found): if !found.isEmpty { return .success(inOrder(found.map(\.0))) }
        case .failure(let e): if e != .unknown { worst = e }
        }
        if stopped() || _now(0) >= until { break }
    }
    return .failure(worst)
}
/// The name of an address, or nil if nobody gives it one
public func _name(of a: _Address) -> String? {
    if let line = hosts().first(where: { $0.0.host == a.host }) { return line.1[0] }
    if _isOffline { return nil }
    let name = a.isV6 ? a.host.reversed().map { String($0 & 15, radix: 16) + "." + String($0 >> 4, radix: 16) }.joined(separator: ".") + ".ip6.arpa" : a.host.reversed().map { "\($0)" }.joined(separator: ".") + ".in-addr.arpa"
    guard case .success(let all) = ask(name, [12], Asking.now, .max, { false }) else { return nil }
    return all.first?.1
}

/// Those that there is a way to come first, and of these IPv6.
private func inOrder(_ all: [_Address]) -> [_Address] {
    func reached(_ a: _Address) -> Bool {
        if a.isLoopback { return true }
        let s = _socket(a.family, 2)
        guard s >= 0 else { return false }
        defer { _ = _native_close(s) }
        var a = a
        a.port = 53
        return _beginConnect(s, a) == 0
    }
    var seen = Set<_Address>()
    let once = all.filter { seen.insert($0).inserted }
    guard once.contains(where: \.isV6), once.contains(where: { !$0.isV6 }) else { return once }
    let six = once.filter(\.isV6), four = once.filter { !$0.isV6 }
    return reached(six[0]) ? six + four : four + six
}

// MARK: Questions and answers (RFC 1035)

private func question(_ name: String, _ type: Int, _ id: UInt16) -> [UInt8]? {
    // The answer comes from a server that goes on asking; it may be larger than 512 bytes.
    var q: [UInt8] = [UInt8(id >> 8), UInt8(id & 255), 1, 0, 0, 1, 0, 0, 0, 0, 0, 1]
    for label in name.utf8.split(separator: 46, omittingEmptySubsequences: false) {
        guard (1...63).contains(label.count) else { return nil }
        q.append(UInt8(label.count))
        q += label
    }
    return q + [0, 0, UInt8(type), 0, 1, 0, 0, 41, 0x04, 0xD0, 0, 0, 0, 0, 0, 0]
}
/// What an answer says: its code, whether it was cut short, and what is there of the type that was asked for; nil if it isn't one to `q`.
private func answer(_ b: [UInt8], _ q: [UInt8], _ type: Int) -> (code: Int, cut: Bool, found: [(_Address, String)])? {
    let end = q.count - 11
    guard b.count >= end, b[0] == q[0], b[1] == q[1], b[2] & 0x80 != 0, b[4] == 0, b[5] == 1 else { return nil }
    for i in 12..<end where b[i] | (b[i] >= 65 && b[i] <= 90 ? 32 : 0) != q[i] { return nil }
    func two(_ i: Int) -> Int { return i + 1 < b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
    func name(_ from: Int) -> (String, Int) {
        var at = from, after = -1, parts: [String] = [], steps = 0
        while at < b.count, b[at] != 0, steps < 128 {
            steps += 1
            if b[at] >= 0xC0 { if after < 0 { after = at + 2 }; at = two(at) & 0x3FFF; continue }
            let to = at + 1 + Int(b[at])
            if to > b.count { break }
            parts.append(String(decoding: b[(at + 1)..<to], as: UTF8.self))
            at = to
        }
        return (parts.joined(separator: "."), after < 0 ? at + 1 : after)
    }
    var at = end, found: [(_Address, String)] = []
    for _ in 0..<two(6) {
        at = name(at).1
        let kind = two(at), size = two(at + 8), from = at + 10
        guard from + size <= b.count else { break }
        if kind == type {
            if type == 1, size == 4 { found.append((_Address(v4: Array(b[from..<(from + 4)])), "")) }
            if type == 28, size == 16 { found.append((_Address(v6: Array(b[from..<(from + 16)])), "")) }
            if type == 12 { found.append((_Address(v4: [0, 0, 0, 0]), name(from).0)) }
        }
        at = from + size
    }
    return (Int(b[3] & 15), b[2] & 2 != 0, found)
}

/// Asks each server in turn. When one kind of address is there, the other is waited for 50 ms more.
private func ask(_ name: String, _ types: [Int], _ asking: Asking, _ limit: UInt64, _ stopped: () -> Bool) -> Result<[(_Address, String)], _NameError> {
    var worst = _NameError.tryAgain
    for _ in 0..<asking.attempts {
        for server in asking.servers {
            var left: [(type: Int, q: [UInt8])] = [], found: [(_Address, String)] = [], none = 0
            for t in types {
                var id: UInt16 = 0
                withUnsafeMutableBytes(of: &id) { _chance($0.baseAddress!, 2) }
                guard let q = question(name, t, id) else { return .failure(.unknown) }
                left.append((t, q))
            }
            let s = _socket(server.family, 2)
            guard s >= 0 else { continue }
            defer { _ = _native_close(s) }
            if _beginConnect(s, server) < 0 { continue }
            for one in left { _ = one.q.withUnsafeBytes { _send(s, $0.baseAddress!, $0.count) } }
            var until = min(limit, _now(0) + asking.timeout * 1_000_000_000), room = [UInt8](repeating: 0, count: 4096), refused = false
            while !left.isEmpty, !refused {
                if stopped() { return .failure(.tryAgain) }
                let n = room.withUnsafeMutableBytes { _receive(s, $0.baseAddress!, 4096) }
                if n == -35 {
                    if _now(0) >= until { break }
                    _ = _waitFiles([(s, 1)], until: until)
                    continue
                }
                if n < 0 { refused = true; break }
                let bytes = Array(room[..<n])
                guard let i = left.firstIndex(where: { answer(bytes, $0.q, $0.type) != nil }) else { continue }
                var said = answer(bytes, left[i].q, left[i].type)!
                if said.cut, let whole = byStream(server, left[i].q, until, stopped), let more = answer(whole, left[i].q, left[i].type) { said = more }
                switch said.code {
                case 0: found += said.found
                case 3: none += 1
                default: refused = true; worst = said.code == 2 ? .tryAgain : .failed
                }
                left.remove(at: i)
                if !found.isEmpty { until = min(until, _now(0) + 50_000_000) }
            }
            if !found.isEmpty { return .success(found) }
            if none > 0 { return .failure(.unknown) }
            if left.isEmpty, !refused { return .failure(.unknown) }
            if _now(0) >= limit { return .failure(.tryAgain) }
        }
    }
    return .failure(worst)
}
/// The same question over TCP, for an answer that didn't fit.
private func byStream(_ server: _Address, _ q: [UInt8], _ until: UInt64, _ stopped: () -> Bool) -> [UInt8]? {
    guard case .success(let s) = _dial([server], until: until, stopped: stopped) else { return nil }
    defer { _ = _native_close(s) }
    let out = [UInt8(q.count >> 8), UInt8(q.count & 255)] + q
    guard out.withUnsafeBytes({ _send(s, $0.baseAddress!, $0.count) }) == out.count else { return nil }
    var got: [UInt8] = [], piece = [UInt8](repeating: 0, count: 4096)
    while got.count < 2 || got.count < 2 + Int(got[0]) << 8 | Int(got[1]) {
        let n = piece.withUnsafeMutableBytes { _receive(s, $0.baseAddress!, 4096) }
        if n > 0 { got += piece[..<n]; continue }
        if n != -35 || stopped() || _now(0) >= until { return nil }
        _ = _waitFiles([(s, 1)], until: until)
    }
    return Array(got[2...])
}

// MARK: Connecting

public enum _DialError: Error { case name(_NameError), system(Int32), late, stopped }

/// A connection to the first of these that answers: a next one is tried when the last has failed, or hasn't answered for a quarter of
/// a second, IPv6 and IPv4 by turns. Who stops it wakes the stack. `from` says where a socket begins, and what is against that.
public func _dial(_ all: [_Address], from: (Int32, _Address) -> Int32 = { _, _ in 0 }, until: UInt64 = .max, stopped: () -> Bool = { false }) -> Result<Int32, _DialError> {
    let firsts = all.filter { $0.isV6 == all.first?.isV6 }, others = all.filter { $0.isV6 != all.first?.isV6 }
    var order: [_Address] = [], going: [Int32] = [], next = 0, at: UInt64 = 0, last: Int32 = 65
    for i in 0..<max(firsts.count, others.count) { if i < firsts.count { order.append(firsts[i]) }; if i < others.count { order.append(others[i]) } }
    func end(_ r: Result<Int32, _DialError>) -> Result<Int32, _DialError> {
        for one in going { if case .success(one) = r { continue }; _ = _native_close(one) }
        if case .success(let s) = r { _ = _setOption(s, 6, 1, 1) }
        return r
    }
    while true {
        if stopped() { return end(.failure(.stopped)) }
        let now = _now(0)
        if now >= until { return end(.failure(.late)) }
        if next < order.count, going.isEmpty || now >= at {
            let a = order[next], s = _socket(a.family, 1)
            next += 1
            if s < 0 { last = -s; continue }
            let own = from(s, a), r = own < 0 ? own : _beginConnect(s, a)
            if r < 0, r != -36 { last = -r; _ = _native_close(s); continue }
            going.append(s)
            if r == 0 { return end(.success(s)) }
            at = now + 250_000_000
        }
        if going.isEmpty { return end(.failure(.system(last))) }
        _ = _waitFiles(going.map { ($0, 4) }, until: next < order.count ? min(at, until) : until)
        for (i, came) in _look(going.map { ($0, 4) }).enumerated().reversed() where came != 0 {
            let s = going[i], wrong = _problem(s)
            if wrong == 0 { return end(.success(s)) }
            last = wrong
            _ = _native_close(s)
            going.remove(at: i)
        }
    }
}
