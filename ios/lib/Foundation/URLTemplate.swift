// Addresses with holes in them, as RFC 6570 has them: `https://example.com/foo{?query,number}`.

extension URL {
    public struct Template: Hashable, Sendable, CustomStringConvertible {
        public struct VariableName: Hashable, Sendable, CustomStringConvertible {
            let key: String
            public init(_ key: String) { self.key = key }
            public var description: String { key }
        }
        public struct Value: Hashable, Sendable, CustomStringConvertible, ExpressibleByStringLiteral, ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral {
            enum Kind: Hashable, Sendable { case text(String), list([String]), pairs([Pair]) }
            struct Pair: Hashable, Sendable { let key: String, value: String }
            let kind: Kind
            public static func text(_ s: String) -> Value { Value(kind: .text(s)) }
            public static func list(_ all: some Sequence<String>) -> Value { Value(kind: .list(Array(all))) }
            public static func associativeList(_ all: some Sequence<(key: String, value: String)>) -> Value { Value(kind: .pairs(all.map { Pair(key: $0.key, value: $0.value) })) }
            init(kind: Kind) { self.kind = kind }
            public init(stringLiteral s: String) { kind = .text(s) }
            public init(arrayLiteral all: String...) { kind = .list(all) }
            public init(dictionaryLiteral all: (String, String)...) { kind = .pairs(all.map { Pair(key: $0.0, value: $0.1) }) }
            public var description: String {
                switch kind { case .text(let s): s; case .list(let all): "\(all)"; case .pairs(let all): "[\(all.map { "\"\($0.key)\": \"\($0.value)\"" }.joined(separator: ", "))]" }
            }
        }
        /// One name in a hole: `{name:3}` is its beginning, `{name*}` each of its parts by itself.
        struct Hole: Hashable, Sendable { var name: String, most: Int?, apart = false }
        /// Between what it writes as it is there are holes, each with the sign that says what it is for.
        enum Part: Hashable, Sendable { case plain(String), holes(UInt8?, [Hole]) }
        let text: String, parts: [Part]
        public var description: String { text }
        public init?(_ template: String) {
            var all: [Part] = [], rest = template[...]
            while let open = rest.firstIndex(where: { $0 == "{" || $0 == "}" }) {
                guard rest[open] == "{", let shut = rest[open...].firstIndex(of: "}"), let holes = Self.holes(rest[rest.index(after: open)..<shut]) else { return nil }
                if open > rest.startIndex { guard Self.fits(rest[..<open]) else { return nil }; all.append(.plain(Self.kept(String(rest[..<open]), reserved: true))) }
                all.append(holes)
                rest = rest[rest.index(after: shut)...]
            }
            if !rest.isEmpty { guard Self.fits(rest) else { return nil }; all.append(.plain(Self.kept(String(rest), reserved: true))) }
            (text, parts) = (template, all)
        }
        /// What may not stand in an address, not even between the holes
        private static func fits(_ s: Substring) -> Bool { !s.unicodeScalars.contains { $0.value <= 32 || $0.value == 127 || "\"'<>\\^`|".unicodeScalars.contains($0) } }
        private static func holes(_ s: Substring) -> Part? {
            var s = s, sign: UInt8?
            if let c = s.utf8.first, "+#./;?&".utf8.contains(c) { sign = c; s = s.dropFirst() }
            var all: [Hole] = []
            for one in s.split(separator: ",", omittingEmptySubsequences: false) {
                var one = one, h = Hole(name: "")
                if one.last == "*" { h.apart = true; one = one.dropLast() } else if let colon = one.lastIndex(of: ":") {
                    let n = one[one.index(after: colon)...]
                    guard (1...4).contains(n.count), n.utf8.allSatisfy({ (48...57).contains($0) }), n.first != "0" else { return nil }
                    h.most = Int(n); one = one[..<colon]
                }
                // Letters, digits, `_` and `%20`, with dots between them but not two together
                let u = Array(one.utf8)
                guard !u.isEmpty, u.first != 46, u.last != 46 else { return nil }
                var i = 0
                while i < u.count {
                    switch u[i] {
                    case 48...57, 65...90, 97...122, 95: i += 1
                    case 46 where u[i - 1] != 46: i += 1
                    case 37 where i + 2 < u.count && isHex(u[i + 1]) && isHex(u[i + 2]): i += 3
                    default: return nil
                    }
                }
                h.name = String(one)
                all.append(h)
            }
            return .holes(sign, all)
        }
        private static func isHex(_ c: UInt8) -> Bool { (48...57).contains(c) || (65...70).contains(c) || (97...102).contains(c) }
        /// With `%` for all but letters, digits and `-._~`, and where the sign allows it what an address is made of, which has its own `%20` too.
        private static func kept(_ s: String, reserved: Bool) -> String {
            let u = Array(s.precomposedStringWithCanonicalMapping.utf8)
            var out: [UInt8] = []
            for (i, c) in u.enumerated() {
                switch c {
                case 48...57, 65...90, 97...122, 45, 46, 95, 126: out.append(c)
                case 37 where reserved && i + 2 < u.count && isHex(u[i + 1]) && isHex(u[i + 2]): out.append(c)
                case _ where reserved && ":/?#[]@!$&'()*+,;=".utf8.contains(c): out.append(c)
                default: let hex = Array("0123456789ABCDEF".utf8); out += [37, hex[Int(c >> 4)], hex[Int(c & 15)]]
                }
            }
            return String(decoding: out, as: UTF8.self)
        }
        func filled(_ given: [VariableName: Value]) -> String {
            parts.map { p in
                guard case .holes(let sign, let holes) = p else { if case .plain(let s) = p { return s }; return "" }
                let c = sign.map { Character(Unicode.Scalar($0)) }
                let gap = [".": ".", "/": "/", ";": ";", "?": "&", "&": "&"][c] ?? ",", named = c == ";" || c == "?" || c == "&", reserved = c == "+" || c == "#", bare = c == ";" ? "" : "="
                func write(_ s: String) -> String { Self.kept(s, reserved: reserved) }
                func name(_ n: String, _ v: String) -> String { v.isEmpty ? n + bare : "\(n)=\(v)" }
                let all: [String] = holes.compactMap { h in
                    switch given[VariableName(h.name)]?.kind {
                    case nil: return nil
                    case .text(let s)?: let v = write(h.most.map { String(s.precomposedStringWithCanonicalMapping.unicodeScalars.prefix($0).map(Character.init)) } ?? s); return named ? name(h.name, v) : v
                    case .list(let l)?:
                        if l.isEmpty { return nil }
                        let l = l.map(write)
                        return h.apart ? l.map { named ? name(h.name, $0) : $0 }.joined(separator: gap) : named ? name(h.name, l.joined(separator: ",")) : l.joined(separator: ",")
                    case .pairs(let l)?:
                        if l.isEmpty { return nil }
                        if h.apart { return l.map { named ? name(write($0.key), write($0.value)) : "\(write($0.key))=\(write($0.value))" }.joined(separator: gap) }
                        let v = l.map { "\(write($0.key)),\(write($0.value))" }.joined(separator: ",")
                        return named ? name(h.name, v) : v
                    }
                }
                return all.isEmpty ? "" : (c.map { $0 == "+" ? "" : String($0) } ?? "") + all.joined(separator: gap)
            }.joined()
        }
    }
    /// The address that is there when the holes are filled; what nothing is said of is left out.
    public init?(template: Template, variables: [Template.VariableName: Template.Value]) { self.init(string: template.filled(variables), encodingInvalidCharacters: false) }
}
