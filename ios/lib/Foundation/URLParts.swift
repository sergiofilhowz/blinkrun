/// Where each part of a URL is in its bytes, by RFC 3986.
struct URLParts {
    var scheme, user, password, host, port, query, fragment: Range<Int>?
    var path = 0..<0
    /// Whether its path and its question were taken from it
    var isBare = false

    /// What a byte may be in: 1 user, 2 host, 4 path, 8 query and fragment, 16 the scheme, 32 the user's password.
    static let kinds: [UInt8] = {
        var t = [UInt8](repeating: 0, count: 256)
        for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".utf8 { t[Int(c)] = 63 }
        for c in "-.".utf8 { t[Int(c)] = 63 }
        for c in "_~!$&'()*+,;=".utf8 { t[Int(c)] = 47 }
        t[43] = 63
        t[58] = 46
        t[64] = 12
        t[47] = 12
        t[63] = 8
        return t
    }()
    static func allowed(_ c: UInt8, _ kind: UInt8) -> Bool { kinds[Int(c)] & kind != 0 }

    /// Takes the bytes apart, without a word on whether they are fine. Nothing when no URL can be read there.
    init?(_ b: UnsafeBufferPointer<UInt8>) {
        var i = 0, end = b.count
        for k in 0..<end where b[k] == 35 { fragment = k + 1..<end; end = k; break }
        for k in 0..<end where b[k] == 63 { query = k + 1..<end; end = k; break }
        if end > 0, b[0] | 32 >= 97, b[0] | 32 <= 122 {
            var k = 1
            while k < end, URLParts.allowed(b[k], 16) { k += 1 }
            if k < end, b[k] == 58 { scheme = 0..<k; i = k + 1 }
        } else if end > 0, b[0] == 58 { scheme = 0..<0; i = 1 }
        if i + 1 < end, b[i] == 47, b[i + 1] == 47 {
            i += 2
            var stop = i
            while stop < end, b[stop] != 47 { stop += 1 }
            let after = stop
            if let at = (i..<stop).last(where: { b[$0] == 64 }) {
                if let colon = (i..<at).first(where: { b[$0] == 58 }) { user = i..<colon; password = colon + 1..<at } else { user = i..<at }
                i = at + 1
            }
            if i < stop, b[i] == 91 {
                guard let close = (i..<stop).first(where: { b[$0] == 93 }) else { return nil }
                host = i..<close + 1
                if close + 1 < stop { guard b[close + 1] == 58 else { return nil }; port = close + 2..<stop }
            } else {
                if let colon = (i..<stop).last(where: { b[$0] == 58 }) { port = colon + 1..<stop; stop = colon }
                host = i..<stop
            }
            if let port, !port.allSatisfy({ b[$0] >= 48 && b[$0] <= 57 }) { return nil }
            i = after
        }
        path = i..<end
    }

    private static func fine(_ b: UnsafeBufferPointer<UInt8>, _ r: Range<Int>?, _ kind: UInt8) -> Bool {
        guard let r else { return true }
        var i = r.lowerBound
        while i < r.upperBound {
            if b[i] == 37 { guard i + 2 < r.upperBound, hexDigit(b[i + 1]) != nil, hexDigit(b[i + 2]) != nil else { return false }; i += 3; continue }
            guard allowed(b[i], kind) else { return false }
            i += 1
        }
        return true
    }
    /// The text as a URL can be, and where its parts are. What can't be in one is written as %41 when that is asked for.
    static func read(_ text: String, encoding: Bool, colons: Bool = false) -> (String, URLParts)? {
        let first: (URLParts, Bool)? = withBytes(text) { b in
            guard let p = URLParts(b) else { return nil }
            // The first name of a path can't have a colon, which would make a scheme of it.
            if !colons, p.scheme == nil, p.host == nil, let i = b[p.path].firstIndex(where: { $0 == 47 || $0 == 58 }), b[i] == 58, i != p.path.lowerBound { return nil }
            let literal = p.host.map { !$0.isEmpty && b[$0.lowerBound] == 91 } ?? false
            return (p, fine(b, p.user, 1) && fine(b, p.password, 32) && (literal || fine(b, p.host, 2)) && fine(b, p.path, 4) && fine(b, p.query, 8) && fine(b, p.fragment, 8))
        }
        guard let (p, good) = first else { return nil }
        if good { return (text, p) }
        guard encoding else { return nil }
        let bytes = Array(text.utf8)
        var out: [UInt8] = []
        func add(_ r: Range<Int>, _ kind: UInt8) { escape(bytes[r], kind, &out, percent: !bytes.withUnsafeBufferPointer { percentsAreFine($0, r) }) }
        if let s = p.scheme { out += bytes[s] + [58] }
        if let host = p.host {
            out += [47, 47]
            if let u = p.user { add(u, 1); if let w = p.password { out.append(58); add(w, 32) }; out.append(64) }
            let said = bytes[host]
            if said.first == 91 { out += said } else if said.allSatisfy({ allowed($0, 2) || $0 == 37 }) { add(host, 2) } else {
                guard let name = Punycode.host(String(decoding: said, as: UTF8.self)) else { return nil }
                out += Array(name.utf8)
            }
            if let port = p.port { out.append(58); out += bytes[port] }
        }
        add(p.path, 4)
        if let q = p.query { out.append(63); add(q, 8) }
        if let f = p.fragment { out.append(35); add(f, 8) }
        let done = String(decoding: out, as: UTF8.self)
        return out.withUnsafeBufferPointer { URLParts($0) }.map { (done, $0) }
    }
    private static func percentsAreFine(_ b: UnsafeBufferPointer<UInt8>, _ r: Range<Int>) -> Bool { r.allSatisfy { b[$0] != 37 || $0 + 2 < r.upperBound && hexDigit(b[$0 + 1]) != nil && hexDigit(b[$0 + 2]) != nil } }
    /// Escapes what isn't allowed. A `%` that already escapes something stays, unless every one of them is to be escaped.
    static func escape<C: RandomAccessCollection>(_ bytes: C, _ kind: UInt8, _ out: inout [UInt8], percent: Bool = true, but: (UInt8) -> Bool = { _ in false }) where C.Element == UInt8, C.Index == Int {
        for i in bytes.indices {
            let c = bytes[i]
            if allowed(c, kind) && !but(c) || c == 37 && !percent && i + 2 < bytes.endIndex && hexDigit(bytes[i + 1]) != nil && hexDigit(bytes[i + 2]) != nil { out.append(c) } else { out += [37, upperHex(c >> 4), upperHex(c & 15)] }
        }
    }
    static func escaped(_ s: String, _ kind: UInt8, but: (UInt8) -> Bool = { _ in false }) -> String {
        if s.utf8.allSatisfy({ allowed($0, kind) && !but($0) }) { return s }
        var out: [UInt8] = []
        escape(Array(s.utf8), kind, &out, but: but)
        return String(decoding: out, as: UTF8.self)
    }
    /// `.` and `..` taken out of a path, as RFC 3986 does it in 5.2.4.
    static func withoutDots(_ path: String) -> String {
        guard path.utf8.contains(46) else { return path }
        var out: [UInt8] = []
        var rest = Array(path.utf8)[...]
        func starts(_ s: String) -> Bool { rest.starts(with: s.utf8) }
        while !rest.isEmpty {
            if starts("../") { rest = rest.dropFirst(3) } else if starts("./") { rest = rest.dropFirst(2) }
            else if starts("/./") { rest = rest.dropFirst(2) } else if rest.elementsEqual("/.".utf8) { rest = [47] }
            else if starts("/../") || rest.elementsEqual("/..".utf8) {
                rest = rest.count == 3 ? [47] : rest.dropFirst(3)
                while let c = out.popLast(), c != 47 {}
            } else if rest.elementsEqual(".".utf8) || rest.elementsEqual("..".utf8) { rest = [] } else {
                let end = rest.dropFirst().firstIndex(of: 47) ?? rest.endIndex
                out += rest[..<end]; rest = rest[end...]
            }
        }
        return String(decoding: out, as: UTF8.self)
    }
}

/// Names of hosts that aren't ASCII, by RFC 3492.
enum Punycode {
    static func host(_ name: String) -> String? {
        var name = _native_normalize(name.removingPercentEncoding ?? name, 3).lowercased().replacingOccurrences(of: "。", with: ".")
        // What only says how a letter looks or where a line may break isn't part of a name.
        name.unicodeScalars.removeAll { switch $0.value { case 0xAD, 0x34F, 0x180B...0x180D, 0x200B, 0x2060, 0xFE00...0xFE0F, 0xFEFF: true; default: false } }
        var out: [String] = []
        for label in name.split(separator: ".", omittingEmptySubsequences: false) {
            if withBytes(label, isASCII) {
                guard label.utf8.allSatisfy({ URLParts.allowed($0, 2) }) else { return nil }
                out.append(String(label))
            } else {
                // No name begins with what belongs to the letter before it.
                switch label.unicodeScalars.first!.properties.generalCategory { case .nonspacingMark, .spacingMark, .enclosingMark: return nil; default: out.append("xn--" + encode(Array(label.unicodeScalars))) }
            }
        }
        return out.joined(separator: ".")
    }
    static func shown(_ host: String) -> String {
        guard host.contains("xn--") else { return host }
        return host.split(separator: ".", omittingEmptySubsequences: false).map { $0.hasPrefix("xn--") ? decode($0.utf8.dropFirst(4)) ?? String($0) : String($0) }.joined(separator: ".")
    }
    private static func adapt(_ delta: Int, _ n: Int, _ first: Bool) -> Int {
        var d = first ? delta / 700 : delta / 2, k = 0
        d += d / n
        while d > 455 { d /= 35; k += 36 }
        return k + 36 * d / (d + 38)
    }
    private static func encode(_ all: [Unicode.Scalar]) -> String {
        var out = all.filter { $0.isASCII }.map { UInt8($0.value) }
        let basic = out.count
        if basic > 0 { out.append(45) }
        var n = 128, delta = 0, bias = 72, done = basic
        while done < all.count {
            let m = Int(all.lazy.filter { $0.value >= UInt32(n) }.min()!.value)
            delta += (m - n) * (done + 1); n = m
            for c in all {
                if c.value < UInt32(n) { delta += 1 }
                guard c.value == UInt32(n) else { continue }
                var q = delta, k = 36
                while true {
                    let t = k <= bias ? 1 : k >= bias + 26 ? 26 : k - bias
                    if q < t { break }
                    out.append(digit(t + (q - t) % (36 - t))); q = (q - t) / (36 - t); k += 36
                }
                out.append(digit(q))
                bias = adapt(delta, done + 1, done == basic); delta = 0; done += 1
            }
            delta += 1; n += 1
        }
        return String(decoding: out, as: UTF8.self)
    }
    private static func digit(_ d: Int) -> UInt8 { UInt8(d < 26 ? d + 97 : d + 22) }
    private static func decode(_ s: Substring.UTF8View) -> String? {
        let all = Array(s)
        var out: [Unicode.Scalar] = [], at = 0
        if let dash = all.lastIndex(of: 45) { out = all[..<dash].map { Unicode.Scalar($0) }; at = dash + 1 }
        var n = 128, i = 0, bias = 72
        while at < all.count {
            let old = i
            var w = 1, k = 36
            while true {
                guard at < all.count else { return nil }
                let c = all[at]; at += 1
                let d = c >= 48 && c <= 57 ? Int(c) - 22 : c | 32 >= 97 && c | 32 <= 122 ? Int(c | 32) - 97 : 99
                guard d < 36, i < 1 << 40 else { return nil }
                i += d * w
                let t = k <= bias ? 1 : k >= bias + 26 ? 26 : k - bias
                if d < t { break }
                w *= 36 - t; k += 36
            }
            bias = adapt(i - old, out.count + 1, old == 0)
            n += i / (out.count + 1); i %= out.count + 1
            guard let c = Unicode.Scalar(UInt32(n)) else { return nil }
            out.insert(c, at: i); i += 1
        }
        return String(String.UnicodeScalarView(out))
    }
}
