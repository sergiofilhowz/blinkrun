// Property lists: XML, binary, and the old one of NeXT's, which is only read.

/// Strings are String, numbers NSNumber, and the rest Date, Data, [Any], [String: Any] and, in an archive, ArchiveID.
struct ArchiveID: Hashable, CustomStringConvertible { var index: Int; var description: String { "<CFKeyedArchiverUID>{value = \(index)}" } }

enum PlistText {
    static func failed(_ s: String) -> NSError { NSError(domain: NSCocoaErrorDomain, code: 3840, userInfo: [NSDebugDescriptionErrorKey: s]) }

    static func read(_ data: Data, coder: Bool = false) throws -> (Any, PropertyListSerialization.PropertyListFormat) {
        let b = data.array
        if b.isEmpty { throw failed("Cannot parse a NULL or zero-length data") }
        // Bytes that aren't one after all are read as if they were text.
        if b.starts(with: "bplist".utf8), let v = try? PlistBinary(b).top() { return (v, .binary) }
        var text = b
        if b.starts(with: [0xff, 0xfe]) || b.starts(with: [0xfe, 0xff]) { text = Array((String(data: data, encoding: .utf16) ?? "").utf8) }
        // Apple's reads all of it as XML first, and what it says when neither way does is what was wrong with that.
        let said: any Error
        do {
            if let e = try encoding(text) { text = Array((String(data: Data(text), encoding: e) ?? "").utf8) }
            var r = PlistXML(b: text)
            return (try r.top(), .xml)
        } catch { said = error }
        var old = PlistOld(b: text)
        do { return (try old.top(), .openStep) } catch { throw (said as NSError).userInfo[NSDebugDescriptionErrorKey] as? String == PlistXML.cut || coder ? error : said }
    }
    /// What `<?xml encoding="…"?>` says, or nil when it is UTF-8.
    private static func encoding(_ b: [UInt8]) throws -> String.Encoding? {
        guard b.starts(with: "<?xml".utf8), let end = b.firstIndex(of: 62) else { return nil }
        if end + 1 == b.count { throw failed("End of buffer while looking for encoding name") }
        let s = String(decoding: b[..<end], as: UTF8.self)
        guard let r = s.range(of: "encoding="), let q = s[r.upperBound...].first, q == "\"" || q == "'" else { return nil }
        let name = s[r.upperBound...].dropFirst().prefix { $0 != q }.lowercased()
        switch name {
        // UTF-16 has been read by now.
        case "utf-8", "utf8", "utf-16", "us-ascii", "ascii": return nil
        case "iso-8859-1", "latin1": return .isoLatin1
        case "windows-1252": return .windowsCP1252
        case "macintosh": return .macOSRoman
        default: throw failed("Encountered unknown encoding (\(name))")
        }
    }
}

struct PlistXML {
    let b: [UInt8]
    var i = 0
    init(b: [UInt8]) { self.b = b; if b.starts(with: [0xef, 0xbb, 0xbf]) { i = 3 } }

    static let cut = "Encountered unexpected EOF"
    private var line: Int { b[..<min(i, b.count)].reduce(1) { $1 == 10 ? $0 + 1 : $0 } }
    private func failed(_ s: String) -> NSError { PlistText.failed(s) }
    private func at(_ s: StaticString) -> Bool { let n = s.utf8CodeUnitCount; guard i + n <= b.count else { return false }; for k in 0..<n where b[i + k] != s.utf8Start[k] { return false }; return true }
    /// Goes past what isn't an element.
    private mutating func skip() throws {
        while i < b.count {
            if b[i] <= 32 { i += 1; continue }
            if at("<!--") { i += 4; while !at("-->") { i += 1; if i >= b.count { throw failed("Unterminated comment started on line \(line)") } }; i += 3; continue }
            if at("<?") { while !at("?>") { i += 1; if i >= b.count { throw failed("Encountered unexpected EOF while parsing the processing instruction") } }; i += 2; continue }
            if at("<!DOCTYPE") {
                while i < b.count, b[i] != 62, b[i] != 91 { i += 1 }
                if i >= b.count { throw failed("Encountered unexpected EOF while parsing DTD") }
                if b[i] == 91 { throw failed("Encountered unexpected character [ on line \(line) while parsing DTD") }
                i += 1; continue
            }
            return
        }
    }
    /// The name of an element that opens or closes here; `empty` when it is both.
    private mutating func tag() throws -> (name: String, closes: Bool, empty: Bool) {
        guard i < b.count else { throw failed("Encountered unexpected EOF") }
        guard b[i] == 60 else { throw failed("Encountered unexpected character \(Character(UnicodeScalar(b[i]))) on line \(line) while looking for open tag") }
        i += 1
        var closes = false
        if i < b.count, b[i] == 47 { closes = true; i += 1 }
        let from = i
        while i < b.count, b[i] > 32, b[i] != 62, b[i] != 47 { i += 1 }
        let name = String(decoding: b[from..<i], as: UTF8.self)
        var quote: UInt8 = 0
        while i < b.count, b[i] != 62 || quote != 0 { if b[i] == 34 || b[i] == 39 { quote = quote == b[i] ? 0 : quote == 0 ? b[i] : quote }; i += 1 }
        guard i < b.count else { throw failed("Encountered unexpected EOF") }
        i += 1
        return (name, closes, b[i - 2] == 47)
    }
    /// What is between an element's two tags.
    private mutating func inside(_ name: String) throws -> String {
        var out: [UInt8] = []
        while true {
            let from = i
            while i < b.count, b[i] != 60, b[i] != 38 { i += 1 }
            out += b[from..<i]
            guard i < b.count else { throw failed("Encountered unexpected EOF") }
            if at("<![CDATA["), name != "integer" {
                i += 9
                let k = i
                while !at("]]>") { i += 1; if i >= b.count { throw failed("Encountered unexpected EOF") } }
                out += b[k..<i]; i += 3
            } else if at("<!"), name == "integer" { throw failed("Encountered unexpected character ! on line \(line) while looking for close tag") } else if at("<!") { throw failed("Encountered improper CDATA opening at line \(line)") } else if b[i] == 38 { try entity(&out) } else { break }
        }
        let end = try tag()
        guard end.closes, end.name == name else { throw failed("Close tag on line \(line) does not match open tag \(name)") }
        return String(decoding: out, as: UTF8.self)
    }
    private mutating func entity(_ out: inout [UInt8]) throws {
        let from = i + 1
        while i < b.count, b[i] != 59 { i += 1 }
        guard i < b.count else { throw failed("Encountered unexpected EOF while parsing &") }
        let name = String(decoding: b[from..<i], as: UTF8.self)
        i += 1
        switch name {
        case "lt": out.append(60)
        case "gt": out.append(62)
        case "amp": out.append(38)
        case "quot": out.append(34)
        case "apos": out.append(39)
        default:
            let hex = name.hasPrefix("#x")
            guard name.hasPrefix("#"), let v = UInt32(name.dropFirst(hex ? 2 : 1), radix: hex ? 16 : 10), let c = UnicodeScalar(v) else { throw failed("Encountered unknown ampersand-escape sequence at line \(line)") }
            out += String(Character(c)).utf8
        }
    }

    mutating func top() throws -> Any {
        try skip()
        if i + 1 >= b.count { throw failed("No XML content found") }
        if b[i] != 60 { throw failed("Unexpected character \(Character(UnicodeScalar(b[i]))) at line \(line)") }
        let open = try tag()
        if open.name != "plist" { guard let v = try value(open) else { throw failed("Encountered unknown tag \(open.name) on line \(line)") }; return v }
        if open.empty { throw failed("Encountered empty plist tag") }
        try skip()
        let first = try tag()
        guard !first.closes, let v = try value(first) else { throw failed("Encountered empty plist tag") }
        try skip()
        guard i < b.count else { throw failed("Encountered unexpected EOF") }
        let end = try tag()
        guard end.closes, end.name == "plist" else { throw failed("Encountered unexpected element at line \(line) (plist can only include one object)") }
        return v
    }
    private mutating func value(_ t: (name: String, closes: Bool, empty: Bool)) throws -> Any? {
        if t.closes { return nil }
        switch t.name {
        case "dict":
            var out: [String: Any] = [:]
            if t.empty { return out }
            while true {
                try skip()
                let k = try tag()
                if k.closes, k.name == "dict" { break }
                guard k.name == "key", !k.closes else { throw failed("Found non-key inside <dict> at line \(line)") }
                let key = k.empty ? "" : try inside("key")
                try skip()
                let open = try tag()
                guard let v = try value(open) else { throw failed("Value missing for key inside <dict> at line \(line)") }
                out[key] = v
            }
            // An archive in XML has its references as dictionaries of one number.
            if out.count == 1, let n = out["CF$UID"] as? NSNumber { return ArchiveID(index: n.intValue) }
            return out
        case "array":
            var out: [Any] = []
            if t.empty { return out }
            while true {
                try skip()
                let open = try tag()
                if open.closes, open.name == "array" { return out }
                guard let v = try value(open) else { throw failed("Close tag on line \(line) does not match open tag array") }
                out.append(v)
            }
        case "string", "key": return t.empty ? "" : try inside(t.name)
        case "true": if !t.empty { try nothing("true") }; return NSNumber(value: true)
        case "false": if !t.empty { try nothing("false") }; return NSNumber(value: false)
        case "integer":
            return try t.empty ? { throw failed("Encountered empty <integer> on line \(line)") }() : integer(Array(inside("integer").utf8))
        case "real":
            if t.empty { throw failed("Encountered empty <real> on line \(line)") }
            let s = try inside("real")
            let low = s.lowercased()
            if ["nan"].contains(low) { return NSNumber(value: Double.nan) }
            if ["inf", "+inf", "infinity", "+infinity"].contains(low) { return NSNumber(value: Double.infinity) }
            if ["-inf", "-infinity"].contains(low) { return NSNumber(value: -Double.infinity) }
            guard !low.contains("x"), let v = Double(s) else { throw failed("Encountered misformatted real on line \(line)") }
            return NSNumber(value: v)
        case "date":
            guard let d = PlistXML.date(try t.empty ? [] : Array(inside("date").utf8)) else { throw failed("Could not interpret <date> at line \(line)") }
            return d
        case "data":
            if t.empty { throw failed("Encountered empty <data> on line \(line)") }
            // What doesn't make a whole group at the end is left out, and others may follow one that ends.
            let s = Array(try inside("data").utf8.filter { $0 >= 48 && $0 <= 57 || $0 | 32 >= 97 && $0 | 32 <= 122 || $0 == 43 || $0 == 47 || $0 == 61 })
            var d = Data(), k = 0
            while k + 4 <= s.count {
                var e = k
                while e + 4 <= s.count, e == k || s[e - 1] != 61 { e += 4 }
                guard let one = Data(base64Encoded: Data(s[k..<e])) else { throw failed("Could not interpret <data> at line \(line) (should be base64-encoded)") }
                d += one; k = e
            }
            return d
        default: throw failed("Encountered unknown tag \(t.name) on line \(line)")
        }
    }

    private mutating func nothing(_ name: String) throws { if try inside(name) != "" { throw failed("Encountered non-empty <\(name)> on line \(line)") } }
    private func integer(_ s: [UInt8]) throws -> NSNumber {
        var k = 0, hex = false, minus = false, zero = false, v: UInt64 = 0
        while k < s.count, s[k] <= 32 { k += 1 }
        guard k < s.count else { throw failed("Encountered empty <integer> on line \(line)") }
        if s[k] == 45 || s[k] == 43 { minus = s[k] == 45; k += 1; while k < s.count, s[k] <= 32 { k += 1 } }
        if k + 1 < s.count, s[k] == 48, s[k + 1] | 32 == 120 { hex = true; k += 2 }
        while k < s.count, s[k] == 48 { zero = true; k += 1 }
        guard k < s.count || zero else { throw failed("Incomplete <integer> on line \(line)") }
        while k < s.count {
            guard let d = hexDigit(s[k]) else { throw failed("Unknown character '\(Character(UnicodeScalar(s[k])))' (0x\(String(s[k], radix: 16))) in <integer> on line \(line)") }
            if !hex, d > 9 { throw failed("Hex digit in non-hex <integer> on line \(line)") }
            let (a, over) = v.multipliedReportingOverflow(by: hex ? 16 : 10), (b, more) = a.addingReportingOverflow(UInt64(d))
            if over || more { throw failed("Integer overflow in <integer> on line \(line)") }
            if minus, b > 1 << 63 { throw failed("Integer underflow in <integer> on line \(line)") }
            v = b; k += 1
        }
        if v == 0 { return NSNumber(value: Int32(0)) }
        return minus ? NSNumber(value: Int64(bitPattern: 0 &- v)) : v <= UInt64(Int64.max) ? NSNumber(value: Int64(v)) : NSNumber(value: v)
    }
    /// Only `2024-07-01T12:34:56Z`, with a year of any length.
    private static func date(_ s: [UInt8]) -> Date? {
        var k = 0, year = 0
        let minus = s.first == 45
        if minus { k = 1 }
        while k < s.count, s[k] >= 48, s[k] <= 57, k < 10 { year = year * 10 + Int(s[k] - 48); k += 1 }
        guard s.count == k + 16 else { return nil }
        var parts: [Int] = []
        for mark in [45, 45, 84, 58, 58] as [UInt8] {
            guard s[k] == mark, s[k + 1] >= 48, s[k + 1] <= 57, s[k + 2] >= 48, s[k + 2] <= 57 else { return nil }
            parts.append(Int(s[k + 1] - 48) * 10 + Int(s[k + 2] - 48)); k += 3
        }
        guard s[k] == 90 else { return nil }
        // A month past the last goes on into the next year, and so for the rest.
        let y = (minus ? -year : year) + (parts[0] - 1) / 12, m = (parts[0] + 11) % 12 + 1
        return Date(timeIntervalSinceReferenceDate: Double((Civil.day(y, m, 1, julian: false) + parts[1] - 1) * 86400 + parts[2] * 3600 + parts[3] * 60 + parts[4]))
    }

    // MARK: Writing

    static func write(_ v: Any) throws -> [UInt8] {
        var out = Array("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n".utf8)
        try put(v, 0, &out)
        out += "</plist>\n".utf8
        return out
    }
    private static func escaped(_ s: String, _ out: inout [UInt8]) {
        var s = s
        s.withUTF8 { u in for c in u { switch c { case 38: out += "&amp;".utf8; case 60: out += "&lt;".utf8; case 62: out += "&gt;".utf8; default: out.append(c) } } }
    }
    private static func put(_ v: Any, _ depth: Int, _ out: inout [UInt8]) throws {
        func tabs(_ n: Int) { for _ in 0..<n { out.append(9) } }
        tabs(depth)
        switch try PlistBinary.Part(v) {
        case let .text(s): out += "<string>".utf8; escaped(s, &out); out += "</string>\n".utf8
        case let .bool(b): out += (b ? "<true/>\n" : "<false/>\n").utf8
        case let .int(v): out += "<integer>\(v)</integer>\n".utf8
        case let .uint(v): out += "<integer>\(v)</integer>\n".utf8
        case let .real(d, _): out += "<real>\(d.isNaN ? "nan" : d.isInfinite ? d > 0 ? "+infinity" : "-infinity" : String(format: "%.17g", d))</real>\n".utf8
        case let .date(d): out += "<date>\(ISODate.text(d))</date>\n".utf8
        case let .data(d):
            out += "<data>\n".utf8
            // As wide as 76 less the tabs, each of which counts as 8.
            let line = max(4, (76 - depth * 8) / 4 * 4), text = Array(d.base64EncodedData())
            var i = 0
            while i < text.count { tabs(depth); out += text[i..<min(i + line, text.count)]; out.append(10); i += line }
            tabs(depth); out += "</data>\n".utf8
        case let .list(a):
            if a.isEmpty { out += "<array/>\n".utf8; return }
            out += "<array>\n".utf8
            for x in a { try put(x, depth + 1, &out) }
            tabs(depth); out += "</array>\n".utf8
        case let .dict(d):
            if d.isEmpty { out += "<dict/>\n".utf8; return }
            out += "<dict>\n".utf8
            for k in d.keys.sorted() { tabs(depth + 1); out += "<key>".utf8; escaped(k, &out); out += "</key>\n".utf8; try put(d[k]!, depth + 1, &out) }
            tabs(depth); out += "</dict>\n".utf8
        case let .id(n): out += "<dict>\n".utf8; tabs(depth + 1); out += "<key>CF$UID</key>\n".utf8; tabs(depth + 1); out += "<integer>\(n)</integer>\n".utf8; tabs(depth); out += "</dict>\n".utf8
        }
    }
}

struct PlistBinary {
    let b: [UInt8]
    private var size = 0, refs = 0, count = 0, root = 0, table = 0
    init(_ b: [UInt8]) throws {
        self.b = b
        guard b.count >= 40, b[6] == 48 else { throw PlistText.failed("Unexpected or corrupt binary property list") }
        let t = b.count - 32
        (size, refs) = (Int(b[t + 6]), Int(b[t + 7]))
        (count, root, table) = (int(t + 8, 8), int(t + 16, 8), int(t + 24, 8))
        guard size > 0, size <= 8, refs > 0, refs <= 8, count > 0, root < count, root >= 0, table >= 8, count <= b.count, table + count * size <= t else { throw PlistText.failed("Unexpected or corrupt binary property list") }
    }
    private func int(_ at: Int, _ n: Int) -> Int { var v: UInt = 0; for k in 0..<n { v = v << 8 | UInt(b[at + k]) }; return Int(truncatingIfNeeded: v) }
    private var broken: NSError { PlistText.failed("Unexpected or corrupt binary property list") }

    func top() throws -> Any { var depth = 0; return try object(root, &depth) }
    /// Those of an archive, each by its number.
    private func object(_ n: Int, _ depth: inout Int) throws -> Any {
        guard n >= 0, n < count, depth < 512 else { throw broken }
        var at = int(table + n * size, size)
        guard at >= 8, at < table else { throw broken }
        let kind = b[at] >> 4, low = Int(b[at] & 15)
        at += 1
        func need(_ k: Int) throws { guard k >= 0, at + k <= table else { throw broken } }
        func length() throws -> Int {
            guard low == 15 else { return low }
            try need(1)
            let k = 1 << Int(b[at] & 15)
            at += 1
            try need(k)
            defer { at += k }
            return int(at, min(k, 8))
        }
        switch kind {
        case 0:
            switch low { case 8: return NSNumber(value: false); case 9: return NSNumber(value: true); case 0: return NSNull(); default: throw broken }
        case 1:
            let k = 1 << low
            try need(k)
            if k == 16 { let high = int(at, 8), v = UInt64(bitPattern: Int64(int(at + 8, 8))); return high == 0 ? NSNumber(value: v) : NSNumber(value: Int64(bitPattern: v)) }
            return NSNumber(value: Int64(int(at, k)))
        case 2:
            let k = 1 << low
            try need(k)
            if k == 4 { return NSNumber(value: Float(bitPattern: UInt32(int(at, 4)))) }
            return NSNumber(value: Double(bitPattern: UInt64(bitPattern: Int64(int(at, 8)))))
        case 3: try need(8); return Date(timeIntervalSinceReferenceDate: Double(bitPattern: UInt64(bitPattern: Int64(int(at, 8)))))
        case 4: let n = try length(); try need(n); return Data(b[at..<at + n])
        case 5: let n = try length(); try need(n); return String(decoding: b[at..<at + n], as: UTF8.self)
        case 6:
            let n = try length()
            try need(n * 2)
            var u: [UInt16] = []
            u.reserveCapacity(n)
            for k in 0..<n { u.append(UInt16(b[at + 2 * k]) << 8 | UInt16(b[at + 2 * k + 1])) }
            return String(decoding: u, as: UTF16.self)
        case 8: try need(low + 1); return ArchiveID(index: int(at, low + 1))
        case 10, 12:
            let n = try length()
            try need(n * refs)
            depth += 1
            defer { depth -= 1 }
            var out: [Any] = []
            out.reserveCapacity(n)
            for k in 0..<n { out.append(try object(int(at + k * refs, refs), &depth)) }
            return out
        case 13:
            let n = try length()
            try need(2 * n * refs)
            depth += 1
            defer { depth -= 1 }
            var out = [String: Any](minimumCapacity: n)
            for k in 0..<n {
                guard let key = try object(int(at + k * refs, refs), &depth) as? String else { throw broken }
                out[key] = try object(int(at + (n + k) * refs, refs), &depth)
            }
            return out
        default: throw broken
        }
    }

    // MARK: Writing

    /// A value as a property list sees it.
    enum Part {
        case text(String), bool(Bool), int(Int64), uint(UInt64), real(Double, Bool), date(Date), data(Data), list([Any]), dict([String: Any]), id(Int)
        init(_ v: Any) throws {
            switch v {
            case let s as String: self = .text(s)
            case let n as NSNumber: self = n.isBool ? .bool(n.boolValue) : n.isDecimal ? .real(n.doubleValue, false) : n.isReal ? .real(n.real, n.kind == 102) : n.hasSign ? .int(Int64(bitPattern: n.bits)) : .uint(n.bits)
            case let d as Date: self = .date(d)
            case let d as Data: self = .data(d)
            case let a as [Any]: self = .list(a)
            case let d as [String: Any]: self = .dict(d)
            case let n as ArchiveID: self = .id(n.index)
            case let s as NSString: self = .text(s.held)
            case let a as NSArray: self = .list(a.held)
            case let d as NSDictionary: guard let d = NSDictionary.named(d) else { throw PlistText.failed("Property list dictionaries may only have keys which are CFStrings, not 'CFNumber'") }; self = .dict(d)
            case let d as NSDate: self = .date(d.held)
            case let d as NSData: self = .data(d.held)
            default:
                if let n = boxed(v), !(n is SwiftValue), !(n is NSNull) { self = try Part(n); return }
                throw PlistText.failed("Property list invalid for format: \(PropertyListSerialization.now) (property lists cannot contain objects of type '\(v is NSNull ? "CFNull" : "CFType")')")
            }
        }
    }
    private struct Writer {
        enum Key: Hashable { case text(String), int(Int64), uint(UInt64), real(UInt64, Bool), bool(Bool), date(Double), data(Data), id(Int) }
        var objects: [(Part, [Int])] = [], known: [Key: Int] = [:]
        mutating func add(_ v: Any) throws -> Int {
            let p = try Part(v)
            let key: Key?
            switch p {
            case let .text(s): key = .text(s)
            case let .int(v): key = .int(v)
            case let .uint(v): key = v <= UInt64(Int64.max) ? .int(Int64(v)) : .uint(v)
            case let .real(d, f): key = .real(d.bitPattern, f)
            case let .bool(b): key = .bool(b)
            case let .date(d): key = .date(d.timeIntervalSinceReferenceDate)
            case let .data(d): key = .data(d)
            case let .id(n): key = .id(n)
            default: key = nil
            }
            if let key, let had = known[key] { return had }
            let at = objects.count
            if let key { known[key] = at }
            objects.append((p, []))
            var inside: [Int] = []
            if case let .list(a) = p { for x in a { inside.append(try add(x)) } }
            if case let .dict(d) = p {
                let keys = d.keys.sorted()
                for k in keys { inside.append(try add(k)) }
                for k in keys { inside.append(try add(d[k]!)) }
            }
            objects[at].1 = inside
            return at
        }
    }
    static func write(_ v: Any) throws -> [UInt8] {
        var w = Writer()
        _ = try w.add(v)
        var out = Array("bplist00".utf8), places: [Int] = []
        let n = w.objects.count
        func width(_ v: Int) -> Int { v < 1 << 8 ? 1 : v < 1 << 16 ? 2 : v < 1 << 32 ? 4 : 8 }
        let refs = width(n - 1)
        func big(_ v: UInt64, _ k: Int) { for s in (0..<k).reversed() { out.append(UInt8(truncatingIfNeeded: v >> UInt64(8 * s))) } }
        func whole(_ v: Int64) { let k = v < 0 ? 8 : width(Int(v)); out.append(0x10 | UInt8(k.trailingZeroBitCount)); big(UInt64(bitPattern: v), k) }
        func head(_ kind: UInt8, _ count: Int) { if count < 15 { out.append(kind << 4 | UInt8(count)) } else { out.append(kind << 4 | 15); whole(Int64(count)) } }
        for (p, inside) in w.objects {
            places.append(out.count)
            switch p {
            case let .text(s):
                if s.utf8.allSatisfy({ $0 < 128 }) { head(5, s.utf8.count); out += s.utf8 } else { let u = Array(s.utf16); head(6, u.count); for c in u { big(UInt64(c), 2) } }
            case let .bool(b): out.append(b ? 9 : 8)
            case let .int(v): whole(v)
            case let .uint(v): if v <= UInt64(Int64.max) { whole(Int64(v)) } else { out.append(0x14); big(0, 8); big(v, 8) }
            case let .real(d, float): if float { out.append(0x22); big(UInt64(Float(d).bitPattern), 4) } else { out.append(0x23); big(d.bitPattern, 8) }
            case let .date(d): out.append(0x33); big(d.timeIntervalSinceReferenceDate.bitPattern, 8)
            case let .data(d): head(4, d.count); out += d
            case .list: head(10, inside.count); for r in inside { big(UInt64(r), refs) }
            case .dict: head(13, inside.count / 2); for r in inside { big(UInt64(r), refs) }
            case let .id(v): let k = width(v); out.append(0x80 | UInt8(k - 1)); big(UInt64(v), k)
            }
        }
        let table = out.count, size = width(table)
        for p in places { big(UInt64(p), size) }
        out += [0, 0, 0, 0, 0, 0, UInt8(size), UInt8(refs)]
        big(UInt64(n), 8); big(0, 8); big(UInt64(table), 8)
        return out
    }
}
extension NSDictionary {
    static func named(_ d: NSDictionary) -> [String: Any]? {
        var out = [String: Any](minimumCapacity: d.held.count)
        for (k, v) in d.held { guard let k = k.base as? String ?? (k.base as? NSString)?.held else { return nil }; out[k] = v }
        return out
    }
}

/// `{ a = 1; b = (1, "two", <0f>); }`, and `"a" = "b";` of a table of words.
struct PlistOld {
    let b: [UInt8]
    var i = 0
    init(b: [UInt8]) { self.b = b }
    private var line: Int { b[..<min(i, b.count)].reduce(1) { $1 == 10 ? $0 + 1 : $0 } }
    private func failed(_ s: String) -> NSError { PlistText.failed("\(s) at line \(line)") }
    private mutating func skip() {
        while i < b.count {
            if b[i] <= 32 { i += 1 } else if b[i] == 0xe2, i + 2 < b.count, b[i + 1] == 0x80, b[i + 2] == 0xa8 || b[i + 2] == 0xa9 { i += 3 }
            else if b[i] == 47, i + 1 < b.count, b[i + 1] == 47 { while i < b.count, b[i] != 10, b[i] != 13 { i += 1 } }
            else if b[i] == 47, i + 1 < b.count, b[i + 1] == 42 { i += 2; while i + 1 < b.count, !(b[i] == 42 && b[i + 1] == 47) { i += 1 }; i += 2 } else { return }
        }
    }
    static func plain(_ c: UInt8) -> Bool { c >= 97 && c <= 122 || c >= 65 && c <= 90 || c >= 48 && c <= 57 || c == 95 || c == 36 || c == 47 || c == 58 || c == 46 || c == 45 }

    mutating func top() throws -> Any {
        skip()
        if i >= b.count { return [String: Any]() }
        let from = i
        let v = try value()
        skip()
        if i >= b.count { return v }
        // More than one thing: it has to be a dictionary without its braces.
        guard v is String else { throw PlistText.failed("Junk after plist at line \(line)") }
        i = from
        let d = try pairs(end: nil)
        return d
    }
    private mutating func value() throws -> Any {
        skip()
        guard i < b.count else { throw PlistText.failed("Encountered unexpected EOF") }
        switch b[i] {
        case 123: i += 1; return try pairs(end: 125)
        case 40:
            i += 1
            var out: [Any] = []
            while true {
                skip()
                guard i < b.count else { throw failed("Expected ')' for array") }
                if b[i] == 41 { i += 1; return out }
                out.append(try value())
                skip()
                if i < b.count, b[i] == 44 { i += 1 } else if i >= b.count || b[i] != 41 { throw failed("Expected ')' for array") }
            }
        case 60:
            i += 1
            var out: [UInt8] = [], half: UInt8?
            while i < b.count, b[i] != 62 {
                if b[i] <= 32 { i += 1; continue }
                guard let d = hexDigit(b[i]) else { throw PlistText.failed("Malformed data byte group at line \(line); invalid hex") }
                if let h = half { out.append(h << 4 | d); half = nil } else { half = d }
                i += 1
            }
            guard i < b.count, half == nil else { throw failed("Expected terminating '>' for data") }
            i += 1
            return Data(out)
        case 34, 39: return try quoted()
        default:
            let from = i
            while i < b.count, PlistOld.plain(b[i]) { i += 1 }
            guard i > from else { throw PlistText.failed("Unexpected character '0x\(String(b[i], radix: 16))' at line \(line)") }
            return String(decoding: b[from..<i], as: UTF8.self)
        }
    }
    private mutating func pairs(end: UInt8?) throws -> [String: Any] {
        var out: [String: Any] = [:]
        while true {
            skip()
            if i >= b.count { if end == nil { return out }; throw failed("Expected terminating '}' for dictionary") }
            if b[i] == end { i += 1; return out }
            guard let k = try value() as? String else { throw failed("Expected a string key") }
            skip()
            if i < b.count, b[i] == 59 { i += 1; out[k] = k; continue }
            guard i < b.count, b[i] == 61 else { throw PlistText.failed("Unexpected ';' or '=' after key at line \(line)") }
            i += 1
            out[k] = try value()
            skip()
            if i < b.count, b[i] == 59 { i += 1 } else { throw PlistText.failed("Missing ';' on line \(line)") }
        }
    }
    private mutating func quoted() throws -> String {
        let q = b[i]
        i += 1
        var out: [UInt8] = []
        while i < b.count, b[i] != q {
            if b[i] != 92 { out.append(b[i]); i += 1; continue }
            i += 1
            guard i < b.count else { break }
            let c = b[i]
            i += 1
            switch c {
            case 97: out.append(7)
            case 98: out.append(8)
            case 102: out.append(12)
            case 110: out.append(10)
            case 114: out.append(13)
            case 116: out.append(9)
            case 118: out.append(11)
            case 48...55:
                var v = Int(c - 48), k = 0
                while k < 2, i < b.count, b[i] >= 48, b[i] <= 55 { v = v * 8 + Int(b[i] - 48); i += 1; k += 1 }
                out += String(data: Data([UInt8(v & 255)]), encoding: .nextstep)?.utf8.map { $0 } ?? []
            case 85, 117:
                func unit() -> UInt32 { var v: UInt32 = 0, k = 0; while k < 4, i < b.count, let d = hexDigit(b[i]) { v = v << 4 | UInt32(d); i += 1; k += 1 }; return v }
                var v = unit()
                if v >= 0xd800, v < 0xdc00, i + 1 < b.count, b[i] == 92, b[i + 1] == 85 || b[i + 1] == 117 { i += 2; v = 0x10000 + (v - 0xd800) << 10 + (unit() &- 0xdc00) }
                out += String(Character(UnicodeScalar(v) ?? "\u{FFFD}")).utf8
            default: out.append(c)
            }
        }
        guard i < b.count else { throw PlistText.failed("Unterminated quoted string starting on line \(line)") }
        i += 1
        return String(decoding: out, as: UTF8.self)
    }
}

open class PropertyListSerialization: NSObject {
    @_foreign("NSPropertyListFormat") public enum PropertyListFormat: UInt, Sendable { case openStep = 1, xml = 100, binary = 200 }
    public struct MutabilityOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let mutableContainers = Self(rawValue: 1), mutableContainersAndLeaves = Self(rawValue: 2)
    }
    public typealias ReadOptions = MutabilityOptions
    public typealias WriteOptions = Int
    nonisolated(unsafe) static var now = 200

    open class func propertyList(from data: Data, options: ReadOptions = [], format: UnsafeMutablePointer<PropertyListFormat>?) throws -> Any {
        let (v, f) = try PlistText.read(data)
        format?.pointee = f
        return options.isEmpty ? v : open(v)
    }
    private static func open(_ v: Any) -> Any {
        if let a = v as? [Any] { return NSMutableArray(array: a.map(open)) }
        if let d = v as? [String: Any] { return NSMutableDictionary(dictionary: d.mapValues(open)) }
        return v
    }
    open class func data(fromPropertyList v: Any, format: PropertyListFormat, options: WriteOptions) throws -> Data {
        now = Int(format.rawValue)
        do {
            switch format {
            case .xml: return Data(try PlistXML.write(v))
            case .binary: return Data(try PlistBinary.write(v))
            case .openStep: throw PlistText.failed("Property list format kCFPropertyListOpenStepFormat not supported for writing")
            }
        } catch let e as NSError { throw NSError(domain: e.domain, code: 3851, userInfo: e.userInfo) }
    }
    open class func propertyList(_ v: Any, isValidFor format: PropertyListFormat) -> Bool {
        guard let p = try? PlistBinary.Part(v) else { return false }
        switch p {
        case let .list(a): return a.allSatisfy { propertyList($0, isValidFor: format) }
        case let .dict(d): return d.values.allSatisfy { propertyList($0, isValidFor: format) }
        default: return true
        }
    }
}
