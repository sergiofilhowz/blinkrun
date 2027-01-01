// JSON5: JSON as people write it, with comments, names without quotes, single quotes, commas at the end, and numbers in hexadecimal or with a `+` or a `.` at either end.

/// Reads it into the table of a `JSONText`. What JSON writes otherwise is put in JSON's words behind the text, in `more`, so that whoever reads the table afterwards needs to know of one language only.
struct JSON5Scan {
    let b: UnsafeBufferPointer<UInt8>, n: Int, old: Bool
    var i = 0, depth = 0, more: [UInt8] = []

    private func fault(_ text: String, _ at: Int?) -> JSONFault { JSONFault(text: text, at: at, old: old) }
    private var end: JSONFault { old ? fault("Unexpected end of file during JSON parse.", max(n - 1, 0)) : fault("Unexpected end of file", nil) }
    private func odd(_ place: String = "") -> JSONFault { fault("Unexpected character '\(here?.0.description ?? "")'\(place)", i) }
    /// The character that is next, and how many bytes it has
    private var here: (Character, Int)? {
        guard i < n else { return nil }
        let size = b[i] < 0x80 ? 1 : b[i] < 0xe0 ? 2 : b[i] < 0xf0 ? 3 : 4
        guard i + size <= n, JSONScan.badUTF8(b, i, i + size) == nil else { return ("\u{fffd}", 1) }
        return (String(decoding: b[i..<i + size], as: UTF8.self).first!, size)
    }

    /// Blanks, ends of lines and comments
    private mutating func space() throws {
        while i < n {
            switch b[i] {
            case 9...13, 32: i += 1
            case 47:
                guard i + 1 < n else { i += 1; throw end }
                if b[i + 1] == 47 {
                    while i < n, b[i] != 10, b[i] != 13 { i += 1 }
                } else if b[i + 1] == 42 {
                    let from = i
                    i += 2
                    while i + 1 < n, b[i] != 42 || b[i + 1] != 47 { i += 1 }
                    guard i + 1 < n else { throw fault("Unterminated comment", from) }
                    i += 2
                } else { throw odd() }
            case 0x80...:
                guard let (c, size) = here, let u = c.unicodeScalars.first, u.value == 0xa0 || u.value == 0xfeff || u.value == 0x2028 || u.value == 0x2029 || u.properties.generalCategory == .spaceSeparator else { return }
                i += size
            default: return
            }
        }
    }

    mutating func all(_ t: inout [Int], fragments: Bool, top: Bool) throws {
        try space()
        if top, i == n || b[i] != 123 {
            // An object whose brackets were left out
            try members(&t, closed: false)
            return
        }
        guard i < n else { throw old && n > 0 ? fault("JSON text did not have any content", n) : old ? fault("Unable to parse empty data.", nil) : end }
        if !fragments, b[i] != 91, b[i] != 123 { throw fault("JSON text did not start with array or object and option to allow fragments not set.", i) }
        try value(&t)
        try space()
        if i < n { throw old ? fault("Garbage at end", i) : odd(" after top-level value") }
    }
    private mutating func value(_ t: inout [Int]) throws {
        try space()
        guard i < n else { throw end }
        switch b[i] {
        case 34, 39: try string(&t)
        case 123: try members(&t, closed: true)
        case 91: try list(&t)
        case 116 where word("true"): t.append(JSONText.yes)
        case 102 where word("false"): t.append(JSONText.no)
        case 110 where word("null"): t.append(JSONText.null)
        case 43, 45, 46, 48...57, 73, 78: try number(&t)
        default: throw old ? fault("Invalid value", i) : odd()
        }
    }
    private mutating func word(_ w: StaticString) -> Bool {
        let size = w.utf8CodeUnitCount
        guard i + size <= n else { return false }
        for k in 0..<size where b[i + k] != w.utf8Start[k] { return false }
        i += size
        return true
    }
    private mutating func deeper() throws { depth += 1; if depth > 512 { throw fault("Too many nested arrays or dictionaries", i) } }

    private mutating func list(_ t: inout [Int]) throws {
        let head = t.count
        try deeper()
        t.append(JSONText.list); t.append(0)
        i += 1
        var count = 0
        try space()
        while i < n, b[i] != 93 {
            try value(&t)
            count += 1
            try space()
            guard i < n else { break }
            if b[i] == 44 { i += 1; try space() } else if b[i] != 93 { throw old ? fault("Badly formed array", i) : odd(" in array") }
        }
        guard i < n else { throw end }
        i += 1; depth -= 1
        t[head] = JSONText.list | count << 4; t[head + 1] = t.count
    }
    private mutating func members(_ t: inout [Int], closed: Bool) throws {
        let head = t.count
        try deeper()
        t.append(JSONText.object); t.append(0)
        if closed { i += 1 }
        var count = 0
        try space()
        while i < n, !closed || b[i] != 125 {
            if b[i] == 34 || b[i] == 39 { try string(&t) } else { try name(&t) }
            try space()
            guard i < n else { throw end }
            guard b[i] == 58 else { throw old ? fault("No value for key in object", i) : odd(" in object") }
            i += 1
            try value(&t)
            count += 1
            try space()
            guard i < n else { break }
            if b[i] == 44 { i += 1; try space() } else if !closed || b[i] != 125 { throw old ? fault("Badly formed object", i) : odd(" in object") }
        }
        if closed { guard i < n else { throw end }; i += 1 }
        depth -= 1
        t[head] = JSONText.object | count << 4; t[head + 1] = t.count
    }

    /// A name without quotes: what JavaScript takes for one.
    private mutating func name(_ t: inout [Int]) throws {
        let from = i
        var made: [UInt8]?
        while i < n {
            let c = b[i]
            if c == 36 || c == 95 || c >= 65 && c <= 90 || c >= 97 && c <= 122 || c >= 48 && c <= 57 && i > from { made?.append(c); i += 1; continue }
            if c == 92, i + 1 < n, b[i + 1] == 117 {
                if made == nil { made = Array(b[from..<i]) }
                i += 2
                made! += String(Character(try scalar(i - 2))).utf8
                continue
            }
            guard c >= 128, let (one, size) = here, let u = one.unicodeScalars.first, JSON5Scan.names(u, first: i == from) else { break }
            made?.append(contentsOf: b[i..<i + size])
            i += size
        }
        guard i > from else { throw old ? fault("No string key for value in object", i) : odd(" in object") }
        if let made { keep(made, JSONText.text, &t) } else { t.append(JSONText.text | (i - from) << 4); t.append(from) }
    }
    private static func names(_ u: UnicodeScalar, first: Bool) -> Bool {
        switch u.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .letterNumber: return true
        case .nonspacingMark, .spacingMark, .decimalNumber, .connectorPunctuation: return !first
        default: return !first && (u.value == 0x200c || u.value == 0x200d)
        }
    }

    private mutating func keep(_ made: [UInt8], _ kind: Int, _ t: inout [Int]) {
        t.append(kind | made.count << 4); t.append(n + more.count)
        more += made
    }

    private mutating func string(_ t: inout [Int]) throws {
        let quote = i, mark = b[i]
        i += 1
        var from = i, made: [UInt8]?
        while true {
            guard i < n else { throw old ? fault("Unterminated string", quote) : end }
            let c = b[i]
            if c == mark { break }
            if c == 10 || c == 13 { throw old ? fault("Unescaped control character", i) : fault("Unescaped control character '0x\(c == 10 ? "0a" : "0d")'", i) }
            guard c == 92 else { i += 1; continue }
            made = (made ?? []) + b[from..<i]
            try escape(&made!)
            from = i
        }
        if let bad = JSONScan.badUTF8(b, quote + 1, i) { throw old ? fault("Unable to convert data to string", quote) : fault("Unable to convert data to a string", bad) }
        if let made { keep(made + b[from..<i], JSONText.text, &t) } else { t.append(JSONText.text | (i - from) << 4); t.append(from) }
        i += 1
    }
    /// What comes after a backslash
    private mutating func escape(_ out: inout [UInt8]) throws {
        let slash = i
        guard i + 1 < n else { i = n; throw end }
        let c = b[i + 1]
        i += 2
        switch c {
        case 110: out.append(10)
        case 116: out.append(9)
        case 114: out.append(13)
        case 98: out.append(8)
        case 102: out.append(12)
        case 118: out.append(11)
        case 48:
            if i < n, b[i] >= 48, b[i] <= 57 { throw fault("Invalid escape sequence", slash) }
            out.append(0)
        case 49...57: throw old ? fault("Invalid escape sequence", slash) : fault("Invalid escape sequence '\(Character(UnicodeScalar(c)))'", slash)
        case 120: out += String(Character(UnicodeScalar(UInt8(try hex(2))))).utf8
        case 117: out += String(Character(try scalar(slash))).utf8
        // The end of a line that goes on in the next
        case 13: if i < n, b[i] == 10 { i += 1 }
        case 10: break
        case 0xe2 where i + 1 < n && b[i] == 0x80 && (b[i + 1] == 0xa8 || b[i + 1] == 0xa9): i += 2
        default: out.append(c)
        }
    }
    private mutating func hex(_ count: Int) throws -> UInt32 {
        guard i + count <= n else { i = n; throw end }
        var v: UInt32 = 0
        for k in i..<i + count {
            guard let d = hexDigit(b[k]) else { throw old ? fault("Invalid hex digit in unicode escape sequence", k) : fault("Invalid hex encoded sequence in \"\(String(decoding: b[i..<i + count], as: UTF8.self))\"", i) }
            v = v << 4 | UInt32(d)
        }
        i += count
        return v
    }
    /// `\u0061`, of which the `\u` is behind; two of them where one isn't enough
    private mutating func scalar(_ slash: Int) throws -> UnicodeScalar {
        let v = try hex(4)
        if let one = UnicodeScalar(v) { return one }
        if v >= 0xdc00 { throw old ? fault("Unable to convert hex escape sequence (no high character) to UTF8-encoded character.", slash) : fault("Unable to convert unicode escape sequence (no high-surrogate code point before low-surrogate code point)", slash) }
        guard i + 1 < n, b[i] == 92, b[i + 1] == 117 else { throw fault("Unexpected end of file during string parse (expected low-surrogate code point but did not find one).", slash) }
        i += 2
        let low = try hex(4)
        guard low >= 0xdc00, low < 0xe000 else { throw old ? fault("Unable to convert hex escape sequence (no low character) to UTF8-encoded character.", slash) : fault("Unexpected end of file during string parse (expected low-surrogate code point but did not find one).", slash) }
        return UnicodeScalar(0x10000 + (v - 0xd800) << 10 + (low - 0xdc00))!
    }

    private mutating func number(_ t: inout [Int]) throws {
        let from = i
        var made: [UInt8] = []
        if b[i] == 43 || b[i] == 45 {
            if b[i] == 45 { made.append(45) }
            i += 1
            guard i < n else { throw old ? fault("Number with minus sign but no digits", i) : end }
        }
        if word("Infinity") || word("NaN") {
            keep(made + (b[i - 1] == 78 ? "NaN" : "Infinity").utf8, JSONText.real, &t)
            return
        }
        if b[i] == 48, i + 1 < n, b[i + 1] | 32 == 120 {
            i += 2
            let digits = i
            var v: UInt64 = 0
            while i < n, let d = hexDigit(b[i]) {
                guard v >> 60 == 0 else { throw old ? fault("Number wound up as NaN", from) : fault("Number \(String(decoding: b[from...i], as: UTF8.self)) is not representable in Swift.", from) }
                v = v << 4 | UInt64(d); i += 1
            }
            guard i > digits else { throw i < n ? odd(" in number") : end }
            keep(made + String(v).utf8, JSONText.whole, &t)
            return
        }
        guard b[i] == 46 || b[i] >= 48 && b[i] <= 57 else { throw old ? fault("Number with minus sign but no digits", i) : odd(" in number") }
        if b[i] == 48, i + 1 < n, b[i + 1] >= 48, b[i + 1] <= 57 { throw fault("Number with leading zero", i + 1) }
        var kind = JSONText.whole
        let before = digits(&made)
        if before == 0 { made.append(48) }
        if i < n, b[i] == 46 {
            i += 1; kind = JSONText.real
            made.append(46)
            let after = digits(&made)
            guard before + after > 0 else { throw i < n ? odd(" in number") : end }
            if after == 0 { made.append(48) }
        }
        if i < n, b[i] | 32 == 101 {
            i += 1; kind = JSONText.real
            made.append(101)
            if i < n, b[i] == 43 || b[i] == 45 { made.append(b[i]); i += 1 }
            guard digits(&made) > 0 else { throw i < n ? odd(" in number") : end }
        }
        keep(made, kind, &t)
    }
    private mutating func digits(_ out: inout [UInt8]) -> Int {
        let from = i
        while i < n, b[i] >= 48, b[i] <= 57 { out.append(b[i]); i += 1 }
        return i - from
    }
}
