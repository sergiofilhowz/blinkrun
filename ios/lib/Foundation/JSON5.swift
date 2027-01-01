// JSON5, for who allows it: with comments, names without quotes, commas at the end and numbers written in more ways.
// The table is that of `JSONText`. What its readers wouldn't understand as it is written is written anew after the text.

@_mayTurn struct JSON5Scan: JSONWords {
    let b: UnsafeBufferPointer<UInt8>, n: Int, old: Bool
    var i = 0, depth = 0, more: [UInt8] = [], written: [Int: Range<Int>] = [:], wrong: [Int: JSONFault] = [:]

    init(b: UnsafeBufferPointer<UInt8>, n: Int, old: Bool) { (self.b, self.n, self.old) = (b, n, old) }

    private func end(_ text: String, _ at: Int) -> JSONFault { fault(text, at, "Unexpected end of file", nil) }
    private func cut() -> JSONFault { end("Unexpected end of file during JSON parse.", n - 1) }

    private mutating func space() throws {
        while i < n {
            if b[i] == 32 || b[i] >= 9 && b[i] <= 13 { i += 1; continue }
            guard b[i] == 47, i + 1 < n, b[i + 1] == 47 || b[i + 1] == 42 else { return }
            let block = b[i + 1] == 42
            i += 2
            if !block { while i < n, b[i] != 10, b[i] != 13 { i += 1 }; continue }
            while i + 1 < n, b[i] != 42 || b[i + 1] != 47 { i += 1 }
            guard i + 1 < n else { throw fault("Unterminated block comment", n, "Unterminated block comment", nil) }
            i += 2
        }
    }

    mutating func all(_ t: inout [Int], _ fragments: Bool, _ top: Bool) throws {
        if n == 0, !top { throw fault(old ? "Unable to parse empty data." : "Unexpected end of file", nil) }
        do { try space() } catch { throw old ? fault("JSON text did not have any content", n) : error }
        if top, i == n || b[i] != 123 { return try pairs(&t, bare: true) }
        if i == n { throw end("JSON text did not have any content", n) }
        if !fragments, b[i] != 91, b[i] != 123 { throw fault("JSON text did not start with array or object and option to allow fragments not set.", i) }
        try value(&t)
        try space()
        if i < n { throw fault("Garbage at end", i, odd(i, " after top-level value"), i) }
    }
    private mutating func value(_ t: inout [Int]) throws {
        try space()
        guard i < n else { throw cut() }
        switch b[i] {
        case 34, 39: try string(&t)
        case 123: try pairs(&t, bare: false)
        case 91: try list(&t)
        // Too short for a word, whatever it is: `nan`
        case 110 where n - i < 4, 116 where n - i < 4, 102 where n - i < 5: throw end("Unexpected end of file during JSON parse.", i)
        case 116: try word("true", JSONText.yes, &t)
        case 102: try word("false", JSONText.no, &t)
        case 110: try word("null", JSONText.null, &t)
        case 43, 45, 46, 48...57, 73, 78: try number(&t)
        default: throw fault("Invalid value", i, odd(i), i)
        }
    }
    private mutating func list(_ t: inout [Int]) throws {
        let head = t.count
        try deeper()
        t.append(JSONText.list); t.append(0)
        i += 1
        var count = 0
        try space()
        if i == n { throw cut() }
        while b[i] != 93 {
            try value(&t)
            count += 1
            try space()
            guard i < n else { throw end("Unexpected end of file", n) }
            if b[i] == 44 {
                i += 1; try space()
                guard i < n else { throw cut() }
            } else if b[i] != 93 { throw fault("Badly formed array", i, odd(i, " in array"), i) }
        }
        i += 1; depth -= 1
        t[head] = JSONText.list | count << 4; t[head + 1] = t.count
    }
    /// What an object has; `bare`: one without its braces, up to the end of the text.
    private mutating func pairs(_ t: inout [Int], bare: Bool) throws {
        let head = t.count
        try deeper()
        t.append(JSONText.object); t.append(0)
        if !bare { i += 1 }
        var count = 0
        try space()
        if i == n, !bare { throw cut() }
        while bare ? i < n : b[i] != 125 {
            if b[i] == 34 || b[i] == 39 { try string(&t) } else { try name(&t) }
            try space()
            guard i < n else { throw end("Unexpected end of file", n) }
            guard b[i] == 58 else { throw fault("No value for key in object", i, odd(i, " in object"), i) }
            i += 1
            try value(&t)
            count += 1
            try space()
            if i == n, bare { break }
            guard i < n else { throw end("Unexpected end of file", n) }
            if b[i] == 44 {
                i += 1; try space()
                guard i < n || bare else { throw cut() }
            } else if bare || b[i] != 125 { throw fault("Badly formed object", i, odd(i, b[i] == 125 ? "" : " in object"), i) }
        }
        if !bare { i += 1 }
        depth -= 1
        t[head] = JSONText.object | count << 4; t[head + 1] = t.count
    }
    private mutating func deeper() throws { depth += 1; if depth > 512 { throw fault("Too many nested arrays or dictionaries", i) } }

    /// The character at `at`, which may be of several bytes
    private func scalar(_ at: Int) -> (UnicodeScalar, Int)? {
        let c = b[at], size = c < 0x80 ? 1 : c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4
        guard at + size <= n, JSONScan.badUTF8(b, at, at + size) == nil else { return nil }
        return String(decoding: b[at..<at + size], as: UTF8.self).unicodeScalars.first.map { ($0, size) }
    }
    /// A name without quotes. JSONSerialization looks only at how it begins; JSONDecoder leaves what is escaped in it as it is, and wants
    /// no more of what follows the backslash than that it could stand there by itself.
    private mutating func name(_ t: inout [Int]) throws {
        let from = i
        guard let (first, _) = scalar(i), first == "$" || first == "_" || first == "\\" || first.properties.isIDStart else {
            throw fault("Disallowed first character in JSON5 object key", i, odd(i, " at beginning of JSON5 unquoted key"), i)
        }
        var plain = true
        while i < n {
            if b[i] == 92 {
                plain = false
                guard i + 1 < n else { throw end("Unterminated string", from) }
                if old { i += 2; continue }
                i += 1
                if b[i] == 117 { _ = try hex(i + 1, 4, n, from); i += 5; continue }
                guard let (c, size) = scalar(i), c.properties.isIDContinue else { throw fault(odd(i), i) }
                i += size
            } else if old {
                // Without quotes it goes up to a colon, a space, a new line or a comment; 0xA0 is a space too, be it in the middle of a character.
                if b[i] == 58 || b[i] == 32 || b[i] == 10 || b[i] == 13 || b[i] == 0xa0 || b[i] == 47 && i + 1 < n && (b[i + 1] == 47 || b[i + 1] == 42) { break }
                if b[i] < 32 { throw fault("Unescaped control character", i) }
                i += 1
            } else {
                guard let (c, size) = scalar(i), c == "$" || c == "\u{200C}" || c == "\u{200D}" || c.properties.isIDContinue else { break }
                i += size
            }
        }
        if i >= n { throw end("Unterminated string", from) }
        if let bad = JSONScan.badUTF8(b, from, i) { throw fault("Unable to convert data to string", from, "Unable to convert data to a string", bad) }
        if plain || !old { t.append(JSONText.text | (i - from) << 4); t.append(from) } else { write(try opened(from, i, from), JSONText.text, &t) }
    }
    private mutating func write(_ bytes: [UInt8], _ kind: Int, _ t: inout [Int]) {
        t.append(kind | bytes.count << 4); t.append(n + more.count)
        more += bytes
    }

    private mutating func string(_ t: inout [Int]) throws {
        let quote = i, mark = b[i]
        i += 1
        let from = i
        var plain = true
        while true {
            guard i < n else { throw end("Unterminated string", quote) }
            let c = b[i]
            if c == mark { break }
            if c == 92 { plain = false; i += i + 2 < n && b[i + 1] == 13 && b[i + 2] == 10 ? 3 : 2; continue }
            if c < 32 { throw fault("Unescaped control character", i, "Unescaped control character '0x\(String(c, radix: 16))'", i) }
            i += 1
        }
        if let bad = JSONScan.badUTF8(b, from, i) { throw fault("Unable to convert data to string", quote, "Unable to convert data to a string", bad) }
        if plain { t.append(JSONText.text | (i - from) << 4); t.append(from) } else { write(try opened(from, i, quote), JSONText.text, &t) }
        i += 1
    }
    private func hex(_ at: Int, _ count: Int, _ to: Int, _ quote: Int) throws -> UInt32 {
        guard at + count <= (old ? to : n) else { throw end("Unterminated string", quote) }
        var v: UInt32 = 0
        for k in at..<at + count {
            guard let d = hexDigit(b[k]) else {
                let new = "Invalid hex digit in unicode escape sequence '\(String(decoding: b[at..<at + count], as: UTF8.self))'"
                throw count == 2 ? fault("Unable to convert hex ('x') escape sequence character", at - 2, new, at) : fault("Invalid hex digit in unicode escape sequence", k, new, at)
            }
            v = v << 4 | UInt32(d)
        }
        return v
    }
    /// The bytes of a string with its escapes undone. An escaped end of a line stays one.
    private func opened(_ from: Int, _ to: Int, _ quote: Int) throws -> [UInt8] {
        var out: [UInt8] = [], i = from
        out.reserveCapacity(to - from)
        while i < to {
            if b[i] != 92 { out.append(b[i]); i += 1; continue }
            let slash = i, c = b[i + 1]
            i += 2
            switch c {
            case 34, 39, 92, 47: out.append(c)
            case 110, 10: out.append(10)
            case 116: out.append(9)
            case 114: out.append(13)
            case 98: out.append(8)
            case 102: out.append(12)
            case 13:
                let both = i < to && b[i] == 10
                if both { i += 1 }
                if old { out.append(10) } else { out.append(13); if both { out.append(10) } }
            case 48 where old: throw fault("Unsupported escaped null", slash)
            case 120:
                let v = try hex(i, 2, to, quote)
                if v == 0 { throw fault("Unsupported escaped (hex) null", slash, "Unsupported escaped null", i) }
                if old, v >= 0x80 { throw fault("Unable to convert data to string", quote) }
                i += 2
                out += String(Character(UnicodeScalar(v)!)).utf8
            case 117:
                let at = i
                var v = try hex(i, 4, to, quote)
                i += 4
                if v == 0 { throw fault("Unsupported escaped (unicode) null", quote, "Unsupported escaped null", at) }
                if v >= 0xdc00, v < 0xe000 { throw fault("Unable to convert hex escape sequence (no high character) to UTF8-encoded character.", slash, "Invalid unicode scalar value '0x\(String(v, radix: 16))'", at) }
                if v >= 0xd800, v < 0xdc00 {
                    guard i + 1 < to, b[i] == 92, b[i + 1] == 117 else { throw fault("Unexpected end of file during string parse (expected low-surrogate code point but did not find one).", slash, "Missing low code point in surrogate pair", i) }
                    let low = try hex(i + 2, 4, to, quote)
                    guard low >= 0xdc00, low < 0xe000 else { throw fault("Unable to convert hex escape sequence (no low character) to UTF8-encoded character.", slash, "Missing low code point in surrogate pair", i) }
                    v = 0x10000 + (v - 0xd800) << 10 + (low - 0xdc00)
                    i += 6
                }
                out += String(Character(UnicodeScalar(v)!)).utf8
            default: throw fault("Invalid escape sequence", slash, "Invalid escape sequence '\(Character(UnicodeScalar(c)))'", slash + 1)
            }
        }
        return out
    }

    private func isDigit(_ at: Int) -> Bool { at < n && b[at] >= 48 && b[at] <= 57 }
    /// JSONDecoder takes whatever looks like a number for one, and only who asks for it learns that it is none.
    private mutating func number(_ t: inout [Int]) throws {
        let from = i, at = t.count, had = more.count
        if old { try exact(&t) } else {
            var end = i
            while end < n, isDigit(end) || b[end] == 43 || b[end] == 45 || b[end] == 46 || b[end] | 32 >= 97 && b[end] | 32 <= 122 { end += 1 }
            do {
                try exact(&t)
                if i < end {
                    if b[from..<i].contains(where: { $0 | 32 == 120 }), b[i] | 32 > 102, b[i] | 32 != 112 {
                        let digits = b[from..<i].firstIndex { $0 | 32 == 120 }! + 1
                        var f = fault(odd(digits, " in number"), digits)
                        f.forWhole = true
                        throw f
                    }
                    // C's `0x1.8` and `0x1p3`: read as one, and then it is none.
                    if i > from + 2, b[i] == 46 || b[i] | 32 == 112, b[from..<i].contains(where: { $0 | 32 == 120 }) { throw fault("Number \(String(decoding: b[from..<end], as: UTF8.self)) is not representable in Swift.", nil) }
                    throw fault(odd(i, " in number"), i)
                }
            } catch let fault as JSONFault {
                t.removeLast(t.count - at)
                more.removeLast(more.count - had)
                write([120], JSONText.real, &t)
                wrong[at] = fault
            }
            i = end
        }
        if more.count > had { written[at] = from..<i }
    }
    private mutating func exact(_ t: inout [Int]) throws {
        let from = i, plus = b[i] == 43
        func starts(_ at: Int) -> Bool { isDigit(at) || at < n && (b[at] == 46 || b[at] == 73 || b[at] == 78) }
        func nothing(_ text: String) -> JSONFault {
            let more = i < n && (b[i] | 32 >= 97 && b[i] | 32 <= 122 || b[i] == 43 || b[i] == 45)
            return more ? fault(text, i, odd(i, " after '\(Character(UnicodeScalar(b[i - 1])))' in number"), i) : fault(text, i < n ? i : i - 1, odd(i - 1, " at end of number"), i - 1)
        }
        if plus {
            i += 1
            if !old, i < n, b[i] == 45 { throw fault(odd(i, " after '+' in number"), i) }
            guard starts(i) || i < n && b[i] == 45 else { throw nothing("Malformed number") }
        }
        let minus = b[i] == 45
        if minus {
            i += 1
            guard starts(i) else { throw nothing("Number with minus sign but no digits") }
        }
        let sign: [UInt8] = minus ? [45] : [], start = i
        if b[i] == 73 || b[i] == 78 {
            let word: StaticString = b[i] == 73 ? "Infinity" : "NaN", kind = b[i] == 73 ? "infinity" : "NaN"
            for k in 0..<word.utf8CodeUnitCount where i + k >= n || b[i + k] != word.utf8Start[k] {
                throw fault("Partial \(kind) around character %lu (EoF).", i, "Invalid \(word) value", i)
            }
            i += word.utf8CodeUnitCount
            return write(b[start] == 73 ? sign + Array("inf".utf8) : Array("nan".utf8), JSONText.real, &t)
        }
        if b[i] == 48, i + 1 < n, b[i + 1] | 32 == 120 {
            i += 2
            let digits = i
            var v: UInt64 = 0, over = false
            while i < n, let d = hexDigit(b[i]) { over = over || v >> 60 != 0; v = v << 4 | UInt64(d); i += 1 }
            if i == digits {
                let at = i < n && b[i] | 32 >= 97 && b[i] | 32 <= 122 ? i : i - 1
                throw i < n ? fault("Hex number without next digit", i, odd(at, " in number"), at) : fault("Hex number without next digit (EoF)", i - 1, odd(at, " in number"), at)
            }
            if over || minus && v > 1 << 63 { throw fault("Hex number with underflow or overflow", i, "Number \(String(decoding: b[from..<i], as: UTF8.self)) is not representable in Swift.", nil) }
            return write((v == 0 ? [] : sign) + Array(String(v).utf8), JSONText.whole, &t)
        }
        if b[i] == 48, isDigit(i + 1) { throw fault("Number with leading zero", i + 1) }
        while isDigit(i) { i += 1 }
        let whole = i
        if i < n, b[i] | 32 == 120 { throw fault("Hex number without leading zero", start, odd(i, " in number"), i) }
        if i < n, b[i] == 46 {
            i += 1
            while isDigit(i) { i += 1 }
            if i == whole + 1, whole == start {
                let letter = i < n && b[i] | 32 >= 97 && b[i] | 32 <= 122
                throw fault(i < n ? "Decimal point with no digits" : "Decimal point before EoF", whole, letter ? odd(i, " after '.' in number") : odd(whole), i)
            }
        }
        // `5.` is a whole number.
        let broken = i, point = i == whole + 1 ? i : whole
        if i < n, b[i] | 32 == 101 {
            i += 1
            if i < n, b[i] == 43 || b[i] == 45 { i += 1 }
            let digits = i
            while isDigit(i) { i += 1 }
            if i == digits {
                let letter = i < n && b[i] | 32 >= 97 && b[i] | 32 <= 122
                throw i == n ? fault("Number with exponent followed by EoF", i - 1, odd(i - 1, " at end of number"), i - 1) : fault("Number with 'e' but no additional digits", i, letter ? odd(i, " in number") : odd(i - 1, " at end of number"), letter ? i : i - 1)
            }
        }
        let kind = i == broken && point == broken ? JSONText.whole : JSONText.real
        if !plus, whole > start, broken != whole + 1 { t.append(kind | (i - from) << 4); t.append(from); return }
        // `+1`, `.5` and `5.`
        var said = sign + b[start..<whole]
        if whole == start { said.append(48) }
        write(said + b[point..<i], kind, &t)
    }
}
