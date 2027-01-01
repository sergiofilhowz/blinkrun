// JSON read once, into a flat table of where things are. Strings and numbers are only made when somebody asks for them.

/// What is wrong with a text. Apple has two readers, each with its own words: `old` is JSONSerialization's.
struct JSONFault: Error {
    var text: String, at: Int?, old = false
    /// Who wants another number than a whole one hears only that it is none.
    var forWhole = false
    func error(_ bytes: UnsafeBufferPointer<UInt8>) -> NSError {
        guard let at else { return NSError(domain: NSCocoaErrorDomain, code: 3840, userInfo: [NSDebugDescriptionErrorKey: text]) }
        var line = 1, start = 0
        for i in 0..<min(at, bytes.count) where bytes[i] == 10 || bytes[i] == 13 && !(i + 1 < bytes.count && bytes[i + 1] == 10) { line += 1; start = i + 1 }
        // JSONDecoder counts a line that ends right there.
        if !old, at < bytes.count, bytes[at] == 10 || bytes[at] == 13 { line += 1; start = at + 1 }
        return NSError(domain: NSCocoaErrorDomain, code: 3840, userInfo: [NSDebugDescriptionErrorKey: "\(text) around line \(line), column \(at - start + (old ? 0 : 1)).", "NSJSONSerializationErrorIndex": at])
    }
}

/// A value takes one place in the table (null, true, false) or two: its kind with its length above it, then where it starts.
/// For an array or an object the length is how many are in it, the second is where what follows it is, and what is in it comes next.
final class JSONText {
    static let null = 0, no = 1, yes = 2, text = 3, escaped = 4, whole = 5, real = 6, list = 7, object = 8
    private(set) var bytes: [UInt8]
    /// Of JSON5, by the place in the table: where numbers stand that are kept in other words, and what is wrong with those that are none
    private(set) var written: [Int: Range<Int>] = [:], wrong: [Int: JSONFault] = [:]
    private(set) var table: [Int] = []

    init(_ data: Data, old: Bool, fragments: Bool = true, five: Bool = false, top: Bool = false) throws {
        bytes = try JSONText.utf8(data)
        var made: [Int] = []
        // As much as most need; what is mostly one long text needs next to nothing.
        made.reserveCapacity(min(bytes.count / 4, 1 << 16) + 4)
        var more: [UInt8] = []
        try bytes.withUnsafeBufferPointer { b in
            let first = b.count >= 3 && b[0] == 0xef && b[1] == 0xbb && b[2] == 0xbf ? 3 : 0
            do {
                if five {
                    var r = JSON5Scan(b: b, n: b.count, old: old)
                    r.i = first
                    try r.all(&made, fragments, top)
                    (more, written, wrong) = (r.more, r.written, r.wrong)
                } else {
                    var r = JSONScan(b: b, n: b.count, old: old)
                    r.i = first
                    try r.all(&made, fragments, top)
                }
            } catch let fault as JSONFault { throw fault.error(b) }
        }
        bytes += more
        table = made
    }
    /// JSON may come in UTF-16 or UTF-32; its first bytes tell, as at least one of them is ASCII.
    private static func utf8(_ data: Data) throws -> [UInt8] {
        let b = data.prefix(4).array
        var kind: String.Encoding?
        if b.count >= 4, b[0] == 0, b[1] == 0, b[2] == 0xfe && b[3] == 0xff || b[2] == 0 && b[3] != 0 { kind = b[2] == 0 ? .utf32BigEndian : .utf32 }
        else if b.count >= 4, b[2] == 0, b[3] == 0, b[0] == 0xff && b[1] == 0xfe || b[0] != 0 && b[1] == 0 { kind = b[1] == 0 ? .utf32LittleEndian : .utf32 }
        else if b.count >= 2, b[0] == 0xfe && b[1] == 0xff || b[0] == 0xff && b[1] == 0xfe { kind = .utf16 }
        else if b.count >= 2, b[0] == 0, b[1] != 0 { kind = .utf16BigEndian } else if b.count >= 2, b[1] == 0, b[0] != 0 { kind = .utf16LittleEndian }
        guard let kind else { return data.array }
        guard let s = String(data: data, encoding: kind) else { throw JSONFault(text: "Unable to convert data to a string using the detected encoding. The data may be corrupt.", at: nil).error(UnsafeBufferPointer(start: nil, count: 0)) }
        return Array(s.utf8)
    }

    func kind(_ i: Int) -> Int { table[i] & 15 }
    func count(_ i: Int) -> Int { table[i] >> 4 }
    func after(_ i: Int) -> Int { let k = table[i] & 15; return k <= 2 ? i + 1 : k >= 7 ? table[i + 1] : i + 2 }
    /// The bytes of a string or a number, as they are written.
    func range(_ i: Int) -> Range<Int> { let s = table[i + 1]; return s..<s + table[i] >> 4 }

    func string(_ i: Int) throws -> String {
        let r = range(i)
        return try bytes.withUnsafeBufferPointer { b in
            if kind(i) == JSONText.text { return String(decoding: UnsafeBufferPointer(rebasing: b[r]), as: UTF8.self) }
            do { return String(decoding: try JSONScan(b: b, n: b.count, old: false).opened(r.lowerBound, r.upperBound), as: UTF8.self) } catch let fault as JSONFault { throw fault.error(b) }
        }
    }
    func digits(_ i: Int) -> String { String(decoding: bytes[range(i)], as: UTF8.self) }
    /// Whether it is written in hexadecimal
    func isHex(_ i: Int) -> Bool { written[i].map { bytes[$0].contains { $0 | 32 == 120 } } ?? false }
    /// One in hexadecimal that no `Double` is exactly: Apple's makes none of it.
    func isBetween(_ i: Int) -> Bool { guard isHex(i), wrong[i] == nil, let v = UInt64(digits(i).drop { $0 == "-" }) else { return false }; return Double(exactly: v) == nil }
    /// Infinity or NaN, which only JSON5 has
    func odd(_ i: Int) -> Double? {
        guard kind(i) == JSONText.real else { return nil }
        let b = bytes[range(i)], minus = b.first == 45
        switch minus ? b.dropFirst().first : b.first {
        case 105: return minus ? -.infinity : .infinity
        case 110: return .nan
        default: return nil
        }
    }
    /// Whether a string is this one, without making it.
    func isSaid(_ i: Int, _ name: String) -> Bool {
        guard kind(i) == JSONText.text else { return (try? string(i)) == name }
        let r = range(i)
        var name = name
        return bytes.withUnsafeBufferPointer { b in name.withUTF8 { n in n.count == r.count && (n.count == 0 || sameBytes(b.baseAddress! + r.lowerBound, n.baseAddress!, n.count)) } }
    }

    /// nil when it isn't a whole number that fits.
    func int(_ i: Int) -> Int64? {
        let r = range(i)
        let minus = bytes[r.lowerBound] == 45
        guard kind(i) == JSONText.whole, r.count <= (minus ? 20 : 19) else { return nil }
        return bytes.withUnsafeBufferPointer { b in
            var at = r.lowerBound, v: UInt64 = 0
            if minus { at += 1 }
            while at < r.upperBound { v = v &* 10 &+ UInt64(b[at] &- 48); at += 1 }
            if minus { return v <= 1 << 63 ? Int64(bitPattern: 0 &- v) : nil }
            return v < 1 << 63 ? Int64(v) : nil
        }
    }
    func double(_ i: Int) -> Double? {
        let r = range(i)
        if bytes[r.upperBound - 1] > 57 { return odd(i) }
        // Up to 15 digits and a power of ten up to 22 are both exact in a Double, and so one operation on them rounds right.
        let quick: Double? = bytes.withUnsafeBufferPointer { b in
            var at = r.lowerBound, v = 0, digits = 0, power = 0, point = false
            let minus = b[at] == 45
            if minus { at += 1 }
            while at < r.upperBound {
                let c = b[at]
                if c == 46 { point = true } else if c == 101 || c == 69 { break } else { v = v &* 10 &+ Int(c &- 48); digits += v == 0 ? 0 : 1; if point { power -= 1 }; if digits > 15 { return nil } }
                at += 1
            }
            if at < r.upperBound {
                at += 1
                let down = b[at] == 45
                if down || b[at] == 43 { at += 1 }
                var e = 0
                while at < r.upperBound { e = e * 10 + Int(b[at] &- 48); if e > 400 { return nil }; at += 1 }
                power += down ? -e : e
            }
            if v == 0 { return minus ? -0.0 : 0 }
            guard power >= -22, power <= 22 else { return nil }
            let d = power < 0 ? Double(v) / JSONText.tens[-power] : Double(v) * JSONText.tens[power]
            return minus ? -d : d
        }
        if let quick { return quick }
        guard let d = Double(digits(i)), d.isFinite, d != 0 else { return nil }
        return d
    }
    static let tens: [Double] = [1, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11, 1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22]
}

protocol JSONWords {
    var b: UnsafeBufferPointer<UInt8> { get }
    var n: Int { get }
    var old: Bool { get }
    var i: Int { get set }
}
extension JSONWords {
    func fault(_ new: String, _ at: Int?) -> JSONFault { JSONFault(text: new, at: at, old: old) }
    /// What one reader calls so, the other calls otherwise and has it elsewhere.
    func fault(_ oldText: String, _ oldAt: Int, _ new: String, _ at: Int?) -> JSONFault { old ? JSONFault(text: oldText, at: oldAt, old: true) : JSONFault(text: new, at: at) }
    func odd(_ at: Int, _ place: String = "") -> String { "Unexpected character '\(Character(UnicodeScalar(b[at])))'\(place)" }

    mutating func word(_ w: StaticString, _ kind: Int, _ t: inout [Int]) throws {
        for k in 0..<w.utf8CodeUnitCount {
            guard i + k < n else { throw fault("Unexpected end of file during JSON parse.", i, "Unexpected end of file", nil) }
            if b[i + k] != w.utf8Start[k] { throw fault("Something looked like a '\(w)' but wasn't", i, odd(i + k, " in expected \(kind == JSONText.null ? "null" : "boolean") value"), i + k) }
        }
        i += w.utf8CodeUnitCount
        t.append(kind)
    }
}
@_mayTurn struct JSONScan: JSONWords {
    let b: UnsafeBufferPointer<UInt8>, n: Int, old: Bool
    var i = 0, depth = 0

    private mutating func space() { while i < n, b[i] == 32 || b[i] == 10 || b[i] == 13 || b[i] == 9 { i += 1 } }

    mutating func all(_ t: inout [Int], _ fragments: Bool, _ top: Bool) throws {
        if top {
            space()
            if i == n || b[i] != 123 { return try object(&t, bare: true) }
        }
        if n == 0 { throw fault(old ? "Unable to parse empty data." : "Unexpected end of file", nil) }
        space()
        if i == n { throw fault("JSON text did not have any content", n, "Unexpected end of file", nil) }
        if !fragments, b[i] != 91, b[i] != 123 { throw fault("JSON text did not start with array or object and option to allow fragments not set.", i) }
        try value(&t)
        space()
        if i < n { throw fault("Garbage at end", i, odd(i, " after top-level value"), i) }
    }
    private mutating func value(_ t: inout [Int]) throws {
        space()
        guard i < n else { throw fault("Unexpected end of file during JSON parse.", n - 1, "Unexpected end of file", nil) }
        switch b[i] {
        case 34: try string(&t)
        case 123: try object(&t)
        case 91: try list(&t)
        case 116: try word("true", JSONText.yes, &t)
        case 102: try word("false", JSONText.no, &t)
        case 110: try word("null", JSONText.null, &t)
        case 45, 48...57: try number(&t)
        default: throw fault("Invalid value", i, b[i] < 128 ? odd(i) : odd(i), i)
        }
    }
    private mutating func list(_ t: inout [Int]) throws {
        let head = t.count, from = i
        try deeper(from)
        t.append(JSONText.list); t.append(0)
        i += 1
        var count = 0
        space()
        if i == n { throw fault("Unexpected end of file during JSON parse.", n - 1, "Unexpected end of file", nil) }
        while b[i] != 93 {
            try value(&t)
            count += 1
            space()
            guard i < n else { throw fault("Unexpected end of file", n, "Unexpected end of file", nil) }
            if b[i] == 44 {
                i += 1; space()
                guard i < n else { throw fault("Unexpected end of file during JSON parse.", n - 1, "Unexpected end of file", nil) }
            } else if b[i] != 93 { throw fault("Badly formed array", i, odd(i, " in array"), i) }
        }
        i += 1; depth -= 1
        t[head] = JSONText.list | count << 4; t[head + 1] = t.count
    }
    /// `bare`: an object without its braces, up to the end of the text
    private mutating func object(_ t: inout [Int], bare: Bool = false) throws {
        let head = t.count
        try deeper(i)
        t.append(JSONText.object); t.append(0)
        if !bare { i += 1 }
        var count = 0
        space()
        if i == n, !bare { throw fault("Unexpected end of file during JSON parse.", n - 1, "Unexpected end of file", nil) }
        while bare ? i < n : b[i] != 125 {
            guard b[i] == 34 else { throw bare && count == 0 ? fault("No string key for value in object", i, odd(i), i + 1) : fault("No string key for value in object", i, odd(i, " in object"), i) }
            try string(&t)
            space()
            guard i < n else { throw fault("Unexpected end of file", n, "Unexpected end of file", nil) }
            guard b[i] == 58 else { throw fault("No value for key in object", i, odd(i, " in object"), i) }
            i += 1
            try value(&t)
            count += 1
            space()
            if i == n, bare { break }
            guard i < n else { throw fault("Unexpected end of file", n, "Unexpected end of file", nil) }
            if b[i] == 44 {
                i += 1; space()
                guard i < n || bare else { throw fault("Unexpected end of file during JSON parse.", n - 1, "Unexpected end of file", nil) }
            } else if bare || b[i] != 125 { throw fault("Badly formed object", i, odd(i, b[i] == 125 ? "" : " in object"), i) }
        }
        if !bare { i += 1 }
        depth -= 1
        t[head] = JSONText.object | count << 4; t[head + 1] = t.count
    }
    private mutating func deeper(_ at: Int) throws { depth += 1; if depth > 512 { throw fault("Too many nested arrays or dictionaries", at) } }

    private mutating func string(_ t: inout [Int]) throws {
        let quote = i
        i += 1
        let from = i
        var plain = true, ascii = true
        while true {
            i = said(from: i, &ascii)
            guard i < n else { throw fault("Unterminated string", quote, "Unexpected end of file", nil) }
            let c = b[i]
            if c == 34 { break }
            if c == 92 { plain = false; i += 2; continue }
            if c < 32 {
                if old { throw fault("Unescaped control character", i) }
                // JSONDecoder says so only to who asks for that string.
                plain = false
            }
            if c >= 128 { ascii = false }
            i += 1
        }
        if !ascii, let bad = JSONScan.badUTF8(b, from, i) { throw fault("Unable to convert data to string", quote, "Unable to convert data to a string", bad) }
        if old, !plain { _ = try opened(from, i) }
        t.append((plain ? JSONText.text : JSONText.escaped) | (i - from) << 4); t.append(from)
        i += 1
    }
    /// Goes on eight at a time, up to a byte that says something: a quote, a backslash or one under 32.
    private func said(from: Int, _ ascii: inout Bool) -> Int {
        guard n - from >= 8 else { return from }
        let p = UnsafeRawPointer(b.baseAddress!), last = n - 8
        let one: UInt64 = 0x0101_0101_0101_0101, high: UInt64 = 0x8080_8080_8080_8080, low: UInt64 = 0x2020_2020_2020_2020, quote: UInt64 = 0x2222_2222_2222_2222, slash: UInt64 = 0x5c5c_5c5c_5c5c_5c5c
        var i = from, all: UInt64 = 0
        while i <= last {
            let x = p.loadUnaligned(fromByteOffset: i, as: UInt64.self), q = x ^ quote, s = x ^ slash
            let found = ((x &- low) & ~x | (q &- one) & ~q | (s &- one) & ~s) & high
            if found != 0 {
                let k = found.trailingZeroBitCount
                // Of these eight only what comes before it counts.
                if (all | x & ((1 << UInt64(k - 7)) &- 1)) & high != 0 { ascii = false }
                return i + k >> 3
            }
            all |= x
            i &+= 8
        }
        if all & high != 0 { ascii = false }
        return i
    }
    private mutating func number(_ t: inout [Int]) throws {
        let from = i
        var kind = JSONText.whole
        if b[i] == 45 {
            i += 1
            guard i < n else { throw fault("Number with minus sign but no digits", i, "Unexpected end of file", nil) }
            guard b[i] >= 48, b[i] <= 57 else { throw fault("Number with minus sign but no digits", i, odd(i, " in number"), i) }
        }
        if b[i] == 48, i + 1 < n, b[i + 1] >= 48, b[i + 1] <= 57 { throw fault("Number with leading zero", i + 1) }
        digits()
        if i < n, b[i] == 46 {
            i += 1; kind = JSONText.real
            let k = i
            digits()
            if i == k { throw i < n || old ? fault("Number with decimal point but no additional digits", i, odd(i - 1, " at end of number"), i - 1) : fault("Unexpected end of file", nil) }
        }
        if i < n, b[i] == 101 || b[i] == 69 {
            i += 1; kind = JSONText.real
            if i < n, b[i] == 43 || b[i] == 45 { i += 1 }
            let k = i
            digits()
            if i == k { throw i < n || old ? fault("Number with 'e' but no additional digits", i, odd(i - 1, " at end of number"), i - 1) : fault("Unexpected end of file", nil) }
        }
        t.append(kind | (i - from) << 4); t.append(from)
    }
    private mutating func digits() { while i < n, b[i] >= 48, b[i] <= 57 { i += 1 } }

    /// The bytes of a string with its escapes undone.
    func opened(_ from: Int, _ to: Int) throws -> [UInt8] {
        var out: [UInt8] = [], i = from
        out.reserveCapacity(to - from)
        func hex(_ at: Int, _ slash: Int) throws -> UInt32 {
            guard at + 4 <= to else { throw fault("Unterminated string", from - 1, "Unexpected end of file", nil) }
            var v: UInt32 = 0
            for k in at..<at + 4 { guard let d = hexDigit(b[k]) else { throw fault("Invalid hex digit in unicode escape sequence", k, "Invalid hex encoded sequence in \"\(String(decoding: b[at..<at + 4], as: UTF8.self))\"", at) }; v = v << 4 | UInt32(d) }
            return v
        }
        while i < to {
            let run = i
            while i < to, b[i] != 92 {
                if b[i] < 32 { throw fault("Unescaped control character '0x\(String(b[i], radix: 16))'", i) }
                i += 1
            }
            if i > run { out += b[run..<i] }
            guard i < to else { break }
            let slash = i, c = b[i + 1]
            i += 2
            switch c {
            case 34, 92, 47: out.append(c)
            case 110: out.append(10)
            case 116: out.append(9)
            case 114: out.append(13)
            case 98: out.append(8)
            case 102: out.append(12)
            case 117:
                var v = try hex(i, slash)
                i += 4
                if v >= 0xdc00, v < 0xe000 { throw fault("Unable to convert hex escape sequence (no high character) to UTF8-encoded character.", slash, "Unable to convert unicode escape sequence (no high-surrogate code point before low-surrogate code point)", slash) }
                if v >= 0xd800, v < 0xdc00 {
                    guard i + 1 < to, b[i] == 92, b[i + 1] == 117 else { throw fault("Unexpected end of file during string parse (expected low-surrogate code point but did not find one).", slash) }
                    let low = try hex(i + 2, i)
                    guard low >= 0xdc00, low < 0xe000 else { throw fault("Unable to convert hex escape sequence (no low character) to UTF8-encoded character.", slash, "Unexpected end of file during string parse (expected low-surrogate code point but did not find one).", slash) }
                    v = 0x10000 + (v - 0xd800) << 10 + (low - 0xdc00)
                    i += 6
                }
                out += String(Character(UnicodeScalar(v)!)).utf8
            default: throw fault("Invalid escape sequence", slash, "Invalid escape sequence '\(Character(UnicodeScalar(c)))'", slash)
            }
        }
        return out
    }
    /// Where a stretch isn't UTF-8.
    static func badUTF8(_ b: UnsafeBufferPointer<UInt8>, _ from: Int, _ to: Int) -> Int? {
        var i = from
        while i < to {
            let c = b[i]
            if c < 0x80 { i += 1; continue }
            let more = c >= 0xc2 && c < 0xe0 ? 1 : c >= 0xe0 && c < 0xf0 ? 2 : c >= 0xf0 && c < 0xf5 ? 3 : 0
            guard more > 0, i + more < to else { return i }
            let d = b[i + 1]
            let fine = c == 0xe0 ? d >= 0xa0 && d < 0xc0 : c == 0xed ? d >= 0x80 && d < 0xa0 : c == 0xf0 ? d >= 0x90 && d < 0xc0 : c == 0xf4 ? d >= 0x80 && d < 0x90 : d & 0xc0 == 0x80
            guard fine else { return i }
            if more > 1, b[i + 2] & 0xc0 != 0x80 { return i }
            if more > 2, b[i + 3] & 0xc0 != 0x80 { return i }
            i += more + 1
        }
        return nil
    }
}

// MARK: Writing

struct JSONOutput {
    var bytes: [UInt8] = []
    var pretty = false, slashes = true, depth = 0

    init(_ options: JSONEncoder.OutputFormatting) { pretty = options.contains(.prettyPrinted); slashes = !options.contains(.withoutEscapingSlashes) }
    mutating func line() { bytes.append(10); for _ in 0..<depth { bytes.append(32); bytes.append(32) } }
    mutating func open(_ c: UInt8) { bytes.append(c); if pretty { depth += 1; bytes.append(10) } }
    mutating func close(_ c: UInt8) { if pretty { depth -= 1; line() }; bytes.append(c) }
    mutating func next(first: Bool) { if !first { bytes.append(44); if pretty { bytes.append(10) } }; if pretty { for _ in 0..<depth { bytes.append(32); bytes.append(32) } } }
    mutating func colon() { if pretty { bytes += [32, 58, 32] } else { bytes.append(58) } }
    mutating func string(_ s: String) {
        var s = s
        let slashes = slashes
        bytes.append(34)
        s.withUTF8 { u in
            var from = 0
            for i in 0..<u.count {
                let c = u[i]
                if c >= 32, c != 34, c != 92, c != 47 || !slashes { continue }
                if i > from { bytes += u[from..<i] }
                from = i + 1
                bytes.append(92)
                switch c {
                case 34, 92, 47: bytes.append(c)
                case 10: bytes.append(110)
                case 13: bytes.append(114)
                case 9: bytes.append(116)
                case 8: bytes.append(98)
                case 12: bytes.append(102)
                default: bytes += [117, 48, 48, 48 + c >> 4, lowerHex(c & 15)]
                }
            }
            if from < u.count { bytes += u[from...] }
        }
        bytes.append(34)
    }
    mutating func raw(_ s: String) { bytes += s.utf8 }
    mutating func int(_ v: Int64) {
        if v >= 0, v < 10 { bytes.append(48 + UInt8(v)); return }
        var left = v.magnitude, digits = 1, size: UInt64 = 10
        while digits < 19, left >= size { digits += 1; size *= 10 }
        if v < 0 { bytes.append(45) }
        let from = bytes.count
        for _ in 0..<digits { bytes.append(48) }
        var i = from + digits - 1
        while left > 0 { bytes[i] = 48 + UInt8(left % 10); left /= 10; i -= 1 }
    }
}

@_mayTurn open class JSONSerialization: NSObject {
    @_foreign("NSJSONReadingOptions") public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let mutableContainers = Self(rawValue: 1), mutableLeaves = Self(rawValue: 2), fragmentsAllowed = Self(rawValue: 4), allowFragments = Self(rawValue: 4), json5Allowed = Self(rawValue: 8), topLevelDictionaryAssumed = Self(rawValue: 16)
    }
    @_foreign("NSJSONWritingOptions") public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let prettyPrinted = Self(rawValue: 1), sortedKeys = Self(rawValue: 2), fragmentsAllowed = Self(rawValue: 4), withoutEscapingSlashes = Self(rawValue: 8)
    }

    open class func jsonObject(with data: Data, options: ReadingOptions = []) throws -> Any {
        if options.isSuperset(of: [.fragmentsAllowed, .topLevelDictionaryAssumed]) { fatalError("NSJSONReadingAssumeTopLevelDictionary and NSJSONReadingAllowFragments cannot be set at the same time") }
        let text = try JSONText(data, old: true, fragments: options.contains(.fragmentsAllowed), five: options.contains(.json5Allowed), top: options.contains(.topLevelDictionaryAssumed))
        return try value(text, 0, options.contains(.mutableContainers))
    }
    private static func value(_ t: JSONText, _ i: Int, _ open: Bool) throws -> Any {
        switch t.kind(i) {
        case JSONText.null: return NSNull()
        case JSONText.no: return NSNumber(value: false)
        case JSONText.yes: return NSNumber(value: true)
        case JSONText.text, JSONText.escaped: return NSString(holding: try t.string(i))
        case JSONText.whole, JSONText.real: return try number(t, i)
        case JSONText.list:
            var out: [Any] = [], at = i + 2
            let n = t.count(i)
            out.reserveCapacity(n)
            for _ in 0..<n { out.append(try value(t, at, open)); at = t.after(at) }
            return open ? NSMutableArray(array: out) : NSArray(array: out)
        default:
            let n = t.count(i)
            var out = [String: Any](minimumCapacity: n), at = i + 2
            for _ in 0..<n {
                let key = try t.string(at)
                at = t.after(at)
                if out[key] == nil { out[key] = try value(t, at, open) }
                at = t.after(at)
            }
            return open ? NSMutableDictionary(plain: out) : NSDictionary(plain: out)
        }
    }
    private static func number(_ t: JSONText, _ i: Int) throws -> NSNumber {
        if let v = t.int(i) { return NSNumber(value: v) }
        if let v = t.odd(i) { return NSNumber(value: v) }
        let said = t.digits(i)
        if t.kind(i) == JSONText.whole, let v = UInt64(said) { return NSNumber(value: v) }
        // More digits than a Double keeps stay, as a decimal.
        if said.utf8.count > 18, let d = Decimal(string: said, locale: nil), !d.isNaN, d.digits.0.count > 17 { return NSDecimalNumber(decimal: d) }
        guard let d = Double(said), d.isFinite || d < 0 else { throw t.bytes.withUnsafeBufferPointer { JSONFault(text: "Number wound up as NaN", at: t.range(i).lowerBound, old: true).error($0) } }
        return NSNumber(value: d)
    }

    open class func isValidJSONObject(_ v: Any) -> Bool {
        guard v is [Any] || v is [String: Any] || v is NSArray || v is NSDictionary else { return false }
        return fits(v)
    }
    private static func fits(_ v: Any) -> Bool {
        switch v {
        case is String, is NSNull, is NSString: return true
        case let n as NSNumber: return n.isDecimal ? n.doubleValue.isFinite : !n.isReal || n.real.isFinite
        case let d as Double: return d.isFinite
        case let f as Float: return f.isFinite
        case is Bool, is Int, is UInt, is Int32, is Int64, is UInt8, is Int8, is Int16, is UInt16, is UInt32, is UInt64, is Decimal: return true
        case let a as [Any]: return a.allSatisfy(fits)
        case let d as [String: Any]: return d.values.allSatisfy(fits)
        case let a as NSArray: return a.held.allSatisfy(fits)
        case let d as NSDictionary: return d.held.allSatisfy { ($0.key.base is String || $0.key.base is NSString) && fits($0.value) }
        default: if let inner = (v as? any OptionalValue)?.inner { return inner.map(fits) ?? true }; return false
        }
    }
    open class func data(withJSONObject v: Any, options: WritingOptions = []) throws -> Data {
        guard options.contains(.fragmentsAllowed) || v is [Any] || v is [String: Any] || v is NSArray || v is NSDictionary else { fatalError("Invalid top-level type in JSON write") }
        var o = JSONOutput(JSONEncoder.OutputFormatting(rawValue: options.rawValue & 1 | options.rawValue & 8))
        try write(v, &o, options.contains(.sortedKeys))
        return Data(o.bytes)
    }
    @discardableResult open class func writeJSONObject(_ v: Any, toFileHandle f: FileHandle, options: WritingOptions = []) throws -> Int { let d = try data(withJSONObject: v, options: options); try f.write(contentsOf: d); return d.count }

    private static func write(_ v: Any, _ o: inout JSONOutput, _ sorted: Bool) throws {
        switch v {
        case let s as String: o.string(s)
        case let n as NSNumber: try number(n, &o)
        case is NSNull: o.raw("null")
        case let a as [Any]: try list(a, &o, sorted)
        case let d as [String: Any]: try object(d.map { ($0.key, $0.value) }, &o, sorted)
        case let s as NSString: o.string(s.held)
        case let a as NSArray: try list(a.held, &o, sorted)
        case let d as NSDictionary:
            try object(d.held.map { k, v in guard let k = k.base as? String ?? (k.base as? NSString)?.held else { throw failed("NSDictionary key must be NSString") }; return (k, v) }, &o, sorted)
        default:
            if let inner = (v as? any OptionalValue)?.inner { if let inner { try write(inner, &o, sorted) } else { o.raw("null") }; return }
            if let n = boxed(v) as? NSNumber { try number(n, &o); return }
            fatalError("Invalid type in JSON write (\(className(type(of: v))))")
        }
    }
    private static func failed(_ s: String) -> any Error { CocoaError(.propertyListReadCorrupt, userInfo: [NSDebugDescriptionErrorKey: s]) }
    private static func list(_ a: [Any], _ o: inout JSONOutput, _ sorted: Bool) throws {
        o.open(91)
        var first = true
        for v in a { o.next(first: first); first = false; try write(v, &o, sorted) }
        o.close(93)
    }
    private static func object(_ all: [(String, Any)], _ o: inout JSONOutput, _ sorted: Bool) throws {
        o.open(123)
        var first = true
        for (k, v) in sorted ? all.sorted(by: { inOrder($0.0, $1.0) }) : all { o.next(first: first); first = false; o.string(k); o.colon(); try write(v, &o, sorted) }
        o.close(125)
    }
    /// The order that Finder has, and not that of the bytes.
    static func inOrder(_ a: String, _ b: String) -> Bool { a.compare(b, options: [.caseInsensitive, .numeric, .widthInsensitive, .forcedOrdering], locale: Locale(identifier: "en_US")) == .orderedAscending }
    private static func number(_ n: NSNumber, _ o: inout JSONOutput) throws {
        if n.isBool { o.raw(n.boolValue ? "true" : "false"); return }
        if n.isDecimal { o.raw(n.description); return }
        guard n.isReal else { if n.hasSign { o.int(Int64(bitPattern: n.bits)) } else { o.raw(n.description) }; return }
        guard n.real.isFinite else { throw failed("Invalid number value (NaN) in JSON write") }
        o.raw(String(format: "%.17g", n.real))
    }
}
/// What is in an Optional that was put in an `Any`.
protocol OptionalValue { var inner: Any?? { get } }
extension Optional: OptionalValue { var inner: Any?? { .some(map { $0 as Any }) } }
