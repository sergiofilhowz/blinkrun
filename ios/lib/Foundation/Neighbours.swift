import Native

// The local net, as Bonjour has it: services that programs offer under a name, and who looks for them. The net is this machine: the
// programs that run on it at the same time, and the parts of one of them. They hear of each other over 127.0.0.1, and nothing of it
// leaves the machine or is said as multicast DNS. Begun without a network, a program finds only its own.

/// A service, as who finds it sees it. Its type has no dot at the end.
public struct _Offer: Hashable, Sendable {
    public var name: String, type: String, port: UInt16, text: [UInt8], host = _Offer.phone
    public init(name: String, type: String, port: UInt16, text: [UInt8]) { (self.name, self.type, self.port, self.text) = (name, _Offer.bare(type), port, text) }
    /// What a phone is called in its local net
    public static let called = getenv("SIMULATOR_DEVICE_NAME").map { String(cString: $0) } ?? "iPhone"
    static let phone = called.split { !($0.isLetter || $0.isNumber) }.joined(separator: "-") + ".local."
    /// `_http._tcp`, of `_http._tcp.` and of `_http._tcp,_printer`; nil if it is no type
    public static func bare(_ s: String) -> String { let t = s.split(separator: ",", omittingEmptySubsequences: false)[0]; return String(t.hasSuffix(".") ? t.dropLast() : t) }
    public static func isType(_ s: String) -> Bool {
        let p = bare(s).split(separator: ".", omittingEmptySubsequences: false)
        return p.count == 2 && ["_tcp", "_udp"].contains(p[1].lowercased()) && p[0].first == "_" && (2...16).contains(p[0].utf8.count) && p[0].dropFirst().utf8.allSatisfy { $0 == 45 || $0 == 95 || $0 >= 48 && $0 <= 57 || $0 | 32 >= 97 && $0 | 32 <= 122 }
    }
    /// The local net is the only one there is.
    public static func isNear(_ domain: String?) -> Bool { ["", "local", "local."].contains(domain?.lowercased() ?? "") }
    fileprivate var key: [String] { [name.lowercased(), type.lowercased()] }
    fileprivate func isAt(_ type: String) -> Bool { self.type.lowercased() == type }
}

public enum _Nearby {
    public enum Event { case came(_Offer), changed(_Offer, _Offer), went(_Offer) }
    private struct Look { let type: String, heard: ([Event]) -> Void }
    nonisolated(unsafe) private static var last: UInt64 = 0, offers: [UInt64: _Offer] = [:], coming: Set<UInt64> = [], others: [UInt16: Other] = [:], looks: [UInt64: Look] = [:]
    nonisolated(unsafe) private static var air: _Air?, door: Door?, leaving: [[String]: Gone] = [:]
    private final class Gone { let offer: _Offer, who: Set<UInt64>; init(_ o: _Offer, _ w: Set<UInt64>) { (offer, who) = (o, w) } }

    /// Offers a service, under a name with a number after it if there is one of that name; where that isn't allowed, `done` hears nil.
    public static func offer(_ o: _Offer, renames: Bool, _ done: @escaping (_Offer?) -> Void) -> UInt64 {
        last += 1
        let n = last
        coming.insert(n)
        _ = _spawn {
            // Who else has that name? All that are there have answered by then.
            if reach(["who"]) { _rest(until: _now(0) + 120_000_000) }
            guard coming.remove(n) != nil else { return }
            var o = o
            let names = Set((Array(offers.values) + others.values.flatMap { $0.offers.values }).filter { $0.isAt(o.type.lowercased()) }.map { $0.name.lowercased() })
            if names.contains(o.name.lowercased()) {
                if !renames { tidy(); return done(nil) }
                o.name += " (\((2...).first { !names.contains("\(o.name.lowercased()) (\($0))") }!))"
            }
            _localNames.insert(String(o.host.dropLast()).lowercased())
            offers[n] = o
            if !_isOffline, door == nil { door = Door(); if let door { _ = reach(["here", "\(door.port)"]) } } else { door?.say(record(1, n, o)) }
            tell([.came(o)])
            tidy()
            done(o)
        }
        return n
    }
    public static func change(_ n: UInt64, text: [UInt8]) {
        guard let was = offers[n], was.text != text else { return }
        offers[n]!.text = text
        door?.say(record(1, n, offers[n]!))
        tell([.changed(was, offers[n]!)])
    }
    public static func withdraw(_ n: UInt64) {
        coming.remove(n)
        guard let o = offers.removeValue(forKey: n) else { return }
        door?.say(record(2, n, nil))
        tell([.went(o)])
        tidy()
    }
    /// Hears of all services of a type, those first that are there, until `leave`.
    public static func look(_ type: String, _ heard: @escaping ([Event]) -> Void) -> UInt64 {
        last += 1
        let t = _Offer.bare(type).lowercased(), now = (offers.sorted { $0.key < $1.key }.map(\.value) + others.values.flatMap { $0.offers.values }).filter { $0.isAt(t) }
        looks[last] = Look(type: t, heard: heard)
        if !now.isEmpty { heard(now.map { .came($0) }) }
        _ = reach(["who"])
        return last
    }
    public static func leave(_ n: UInt64) { looks[n] = nil; tidy() }
    /// Waits on this stack until there is a service of that name; whoever lets `stopped` be true wakes it.
    public static func find(_ name: String, _ type: String, until: UInt64 = .max, stopped: () -> Bool = { false }) -> _Offer? {
        var found: _Offer?
        let me = _currentStack(), n = look(type) { for e in $0 { if case .came(let o) = e, o.name.lowercased() == name.lowercased() { found = o; _wake(me) } } }
        if until != .max { _wakeAt(me, until) }
        while found == nil, !stopped(), _now(0) < until { _park() }
        if until != .max { _wakeAt(me, 0) }
        leave(n)
        return found
    }

    /// That one has gone is heard a second later, as in every local net (RFC 6762, 10.1): whoever is back by then never went.
    private static func tell(_ all: [Event]) {
        for (n, l) in looks {
            let own = all.compactMap { (e: Event) -> Event? in
                switch e {
                case .changed(_, let o): return o.isAt(l.type) ? e : nil
                case .came(let o):
                    guard o.isAt(l.type) else { return nil }
                    if let was = leaving[o.key], was.who.contains(n) { return was.offer == o ? nil : .changed(was.offer, o) }
                    return e
                case .went: return nil
                }
            }
            if !own.isEmpty { l.heard(own) }
        }
        for case .came(let o) in all { leaving[o.key] = nil }
        for case .went(let o) in all {
            let who = Set(looks.filter { o.isAt($0.value.type) }.keys)
            if who.isEmpty { continue }
            let g = Gone(o, who)
            leaving[o.key] = g
            _ = _spawn {
                _rest(until: _now(0) + 1_000_000_000)
                guard leaving[o.key] === g else { return }
                leaving[o.key] = nil
                for (n, l) in looks where g.who.contains(n) { l.heard([.went(o)]) }
            }
        }
    }
    /// Says something to all programs of this machine; false if none can be reached.
    private static func reach(_ words: [String]) -> Bool {
        if _isOffline { return false }
        if air == nil { air = _Air("blinkrun services 1", heard) }
        air?.say(words)
        return air != nil
    }
    private static func heard(_ w: [String]) {
        if w == ["who"] { if let door { _ = reach(["here", "\(door.port)"]) } }
        if w.count == 2, w[0] == "here", let p = UInt16(w[1]), others[p] == nil, !looks.isEmpty || !coming.isEmpty { others[p] = Other(p) }
    }
    /// What nobody needs any more goes.
    private static func tidy() {
        if offers.isEmpty { door?.close(); door = nil }
        if looks.isEmpty, coming.isEmpty { for o in others.values { o.close() }; others = [:] }
        if offers.isEmpty, looks.isEmpty, coming.isEmpty { air?.close(); air = nil }
    }

    // MARK: From program to program

    /// Its length, what it is (1 a service as it is now, 2 one that went), which one, and of the first its parts
    private static func record(_ kind: UInt8, _ n: UInt64, _ o: _Offer?) -> [UInt8] {
        func four(_ n: Int) -> [UInt8] { (0..<4).map { UInt8(truncatingIfNeeded: n >> (8 * $0)) } }
        let parts = o.map { [Array($0.name.utf8), Array($0.type.utf8), Array("\($0.port)".utf8), $0.text, Array($0.host.utf8)] } ?? []
        let body = [kind] + (0..<8).map { UInt8(truncatingIfNeeded: n >> (8 * $0)) } + parts.flatMap { four($0.count) + $0 }
        return four(body.count) + body
    }
    /// A port at which the others hear which services this program has, as long as it has any. That the program has gone they know by the
    /// connection, which ends with it however that came about.
    private final class Door {
        private let file = _socket(2, 1)
        let port: UInt16
        private final class Line { let file: Int32; var isOver = false; init(_ f: Int32) { file = f }; func close() { isOver = true; _ = _native_close(file) } }
        private var stack = 0, lines: [Line] = [], over = false
        init?() {
            guard file >= 0, _bind(file, _Address(v4: [127, 0, 0, 1], port: 0)) == 0, _listen(file, 64) == 0, let p = _ownAddress(file)?.port else { if file >= 0 { _ = _native_close(file) }; return nil }
            port = p
            stack = _spawn { [self] in
                while !over {
                    let now = lines, there = _waitFiles([(file, 1)] + now.map { ($0.file, 1) })
                    if over { break }
                    for (i, l) in now.enumerated() where there[i + 1] != 0 {
                        // Nobody says anything here: it has ended.
                        lines.removeAll { $0 === l }
                        l.close()
                    }
                    while there[0] != 0, case let (one, _) = _accept(file), one >= 0 {
                        let l = Line(one)
                        lines.append(l)
                        for (n, o) in offers.sorted(by: { $0.key < $1.key }) { give(l, record(1, n, o)) }
                    }
                }
                for l in lines { l.close() }
                _ = _native_close(file)
            }
        }
        func say(_ r: [UInt8]) { for l in lines { give(l, r) } }
        private func give(_ l: Line, _ r: [UInt8]) {
            var at = 0
            // While this waits for room the line may end, and its number be another's.
            while at < r.count, !l.isOver {
                let n = r.withUnsafeBytes { _send(l.file, $0.baseAddress! + at, r.count - at) }
                if n >= 0 { at += n } else if n != -35 || _waitFile(l.file, 4, until: _now(0) + 1_000_000_000) == 0 { return }
            }
        }
        func close() { over = true; _wake(stack) }
    }
    /// Another program, and what it offers
    private final class Other {
        private(set) var offers: [UInt64: _Offer] = [:]
        private var stack = 0, over = false
        init(_ port: UInt16) {
            stack = _spawn { [self] in
                let f = _socket(2, 1)
                defer { _ = _native_close(f) }
                if _beginConnect(f, _Address(v4: [127, 0, 0, 1], port: port)) == 0 || _waitFile(f, 4, until: _now(0) + 1_000_000_000) != 0 && _problem(f) == 0 {
                    var all: [UInt8] = [], room = [UInt8](repeating: 0, count: 4096)
                    while !over {
                        let n = room.withUnsafeMutableBytes { _receive(f, $0.baseAddress!, 4096) }
                        if n == -35 { _ = _waitFile(f, 1); continue }
                        if n <= 0 { break }
                        all += room[..<n]
                        tell(take(&all))
                    }
                }
                if over { return }
                others[port] = nil
                let gone = offers.values.map { Event.went($0) }
                offers = [:]
                if !gone.isEmpty { tell(gone) }
            }
        }
        func close() { over = true; _wake(stack) }
        private func take(_ all: inout [UInt8]) -> [Event] {
            var at = 0, out: [Event] = []
            func number(_ i: Int, _ n: Int) -> UInt64 { (0..<n).reduce(0) { $0 | UInt64(all[i + $1]) << (8 * $1) } }
            while all.count - at >= 4, case let n = Int(number(at, 4)), n >= 9, all.count - at - 4 >= n {
                let end = at + 4 + n, one = number(at + 5, 8)
                if all[at + 4] == 1 {
                    var i = at + 13, parts: [[UInt8]] = []
                    while end - i >= 4, case let m = Int(number(i, 4)), end - i - 4 >= m { parts.append(Array(all[(i + 4)..<(i + 4 + m)])); i += 4 + m }
                    if parts.count == 5, let p = UInt16(String(decoding: parts[2], as: UTF8.self)) {
                        var o = _Offer(name: String(decoding: parts[0], as: UTF8.self), type: String(decoding: parts[1], as: UTF8.self), port: p, text: parts[3])
                        o.host = String(decoding: parts[4], as: UTF8.self)
                        _localNames.insert(String(o.host.dropLast()).lowercased())
                        if let was = offers.updateValue(o, forKey: one) { out.append(.changed(was, o)) } else { out.append(.came(o)) }
                    }
                } else if let o = offers.removeValue(forKey: one) { out.append(.went(o)) }
                at = end
            }
            all.removeFirst(at)
            return out
        }
    }
}

/// Words to every program of this machine that listens for them, over the address of 127.0.0.0/8 that is everybody's. They say who is
/// there and where.
public final class _Air: @unchecked Sendable {
    private static let port: UInt16 = 27353
    private let file = _socket(2, 2), greeting: String, me = "\(UInt64.random(in: 1 ... .max))"
    private var stack = 0, over = false
    /// Who begins with another greeting isn't heard, nor is what one said oneself.
    public init?(_ g: String, _ heard: @escaping ([String]) -> Void) {
        greeting = g
        let all = _Address(v4: [127, 255, 255, 255], port: _Air.port)
        guard file >= 0, _setOption(file, 1, 2, 1) == 0, _setOption(file, 1, 6, 1) == 0, _bind(file, all) == 0 else { if file >= 0 { _ = _native_close(file) }; return nil }
        stack = _spawn { [self] in
            var room = [UInt8](repeating: 0, count: 1024)
            while !over {
                let n = room.withUnsafeMutableBytes { _receive(file, $0.baseAddress!, 1024) }
                if n < 0 { _ = _waitFiles([(file, 1)]); continue }
                let w = String(decoding: room[..<n], as: UTF8.self).split(separator: "\n").map(String.init)
                if w.count > 2, w[0] == greeting, w[1] != me { heard(Array(w[2...])) }
            }
            _ = _native_close(file)
        }
    }
    public func say(_ words: [String]) {
        let b = Array(([greeting, me] + words).joined(separator: "\n").utf8)
        _ = b.withUnsafeBytes { _send(file, $0.baseAddress!, b.count, to: _Address(v4: [127, 255, 255, 255], port: _Air.port)) }
    }
    public func close() { over = true; _wake(stack) }
}
